#ifndef COMPANIONLOADOUTS_H_
#define COMPANIONLOADOUTS_H_

#include "NamedCompanionParty.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/player/PlayerObject.h"
#include "server/zone/objects/scene/SessionFacadeType.h"
#include "server/zone/objects/scene/TransferErrorCode.h"
#include "server/zone/objects/tangible/weapon/WeaponObject.h"
#include "server/zone/objects/tangible/wearables/ArmorObject.h"
#include "templates/params/creature/CreatureAttribute.h"
#include <map>
#include <set>
#include <sstream>
#include <vector>

// Each slot belongs to the real alt. Never resolve an ID through the zone or
// match by name. Only the alt's equipment and direct inventory are eligible.
class CompanionLoadouts {
	struct Piece {
		uint32 crc;
		int arrangement;
	};
	struct Set {
		String label;
		std::map<uint64, Piece> items;

		String encode() const {
			std::ostringstream out;
			out << "1 " << label.toCharArray() << ' ' << items.size();
			for (const auto& entry : items)
				out << ' ' << entry.first << ' ' << entry.second.crc << ' ' << entry.second.arrangement;
			return String(out.str().c_str());
		}

		bool decode(const String& value) {
			std::istringstream in(value.toCharArray());
			int version, count;
			std::string name;
			if (!(in >> version >> name >> count) || version != 1 || count < 1 || count > 32)
				return false;
			label = name.c_str();
			if (!NamedCompanionParty::validName(label))
				return false;
			for (int i = 0; i < count; ++i) {
				uint64 id;
				Piece part;
				if (!(in >> id >> part.crc >> part.arrangement) || !id || !part.crc || part.arrangement < 4 ||
						!items.emplace(id, part).second)
					return false;
			}
			return encode() == value;
		}
	};

	using Equipment = std::map<uint64, ManagedReference<SceneObject*>>;

	static bool eligible(CreatureObject* alt, SceneObject* item) {
		return item != nullptr && item != alt->getDefaultWeapon() && (item->isArmorObject() || item->isWeaponObject());
	}

	static bool present(SceneObject* parent, SceneObject* item, int arrangement) {
		if (item->getParent().get() != parent)
			return false;
		if (arrangement == -1)
			return parent->hasObjectInContainer(item->getObjectID()) && parent->getContainerObject(item->getObjectID()) == item;
		if (arrangement < 4 || (int)item->getContainmentType() != arrangement ||
				arrangement - 4 >= item->getArrangementDescriptorSize())
			return false;
		auto slots = item->getArrangementDescriptor(arrangement - 4);
		for (int i = 0; i < slots->size(); ++i)
			if (parent->getSlottedObject(slots->get(i)) != item)
				return false;
		return slots->size() != 0;
	}

	// A failed transfer can leave a stale parent after removeObject already
	// ran its callbacks. Do not remove armor bonuses and encumbrance twice.
	static void clearDetachedParent(SceneObject* parent, SceneObject* item) {
		if (item->getParent().get() != parent || parent->hasObjectInContainer(item->getObjectID()))
			return;
		for (int i = 0; i < item->getArrangementDescriptorSize(); ++i) {
			auto slots = item->getArrangementDescriptor(i);
			for (int j = 0; j < slots->size(); ++j)
				if (parent->getSlottedObject(slots->get(j)) == item)
					return;
		}
		item->setParent(nullptr);
	}

	static bool equipped(CreatureObject* alt, Equipment& current) {
		VectorMap<String, ManagedReference<SceneObject*> > slots;
		alt->getSlottedObjects(slots);
		for (int i = 0; i < slots.size(); ++i) {
			SceneObject* item = slots.elementAt(i).getValue();
			if (!eligible(alt, item))
				continue;
			if (!present(alt, item, (int)item->getContainmentType()))
				return false;
			current[item->getObjectID()] = item;
		}
		return true;
	}

	struct Move {
		ManagedReference<SceneObject*> item;
		int from, to;
	};

	// PlayerManager checks each piece against current secondary stats. Also
	// check the sum before removing anything, accounting for armor coming off.
	struct Burden {
		int health = 0, action = 0, mind = 0;
		void add(SceneObject* item, int sign) {
			if (!item->isArmorObject())
				return;
			auto armor = cast<ArmorObject*>(item);
			health += sign * Math::max(0, armor->getHealthEncumbrance());
			action += sign * Math::max(0, armor->getActionEncumbrance());
			mind += sign * Math::max(0, armor->getMindEncumbrance());
		}
		bool fits(CreatureObject* alt) const {
			return (health <= 0 || (health < alt->getHAM(CreatureAttribute::STRENGTH) && health < alt->getHAM(CreatureAttribute::CONSTITUTION))) &&
				(action <= 0 || (action < alt->getHAM(CreatureAttribute::QUICKNESS) && action < alt->getHAM(CreatureAttribute::STAMINA))) &&
				(mind <= 0 || (mind < alt->getHAM(CreatureAttribute::FOCUS) && mind < alt->getHAM(CreatureAttribute::WILLPOWER)));
		}
	};

	// Stable ID order, all removals before additions. Reserve enough room
	// for that peak and for reversal, including the contents of any piece.
	static String plan(CreatureObject* alt, SceneObject* bag, const Equipment& current, const Set& target, std::vector<Move>& moves) {
		Burden burden;
		int64 volume = bag->getCountableObjectsRecursive();
		String why;
		for (const auto& entry : current) {
			if (target.items.count(entry.first))
				continue;
			SceneObject* item = entry.second;
			volume += 1 + item->getCountableObjectsRecursive();
			if (volume > bag->getContainerVolumeLimit() || bag->canAddObject(item, -1, why) != TransferErrorCode::SUCCESS)
				return "Make room in the companion's inventory first.";
			moves.push_back({entry.second, (int)item->getContainmentType(), -1});
			burden.add(item, -1);
		}

		std::set<std::string> reserved;
		for (const auto& entry : target.items) {
			auto held = current.find(entry.first);
			ManagedReference<SceneObject*> item;
			if (held != current.end())
				item = held->second;
			else if (bag->hasObjectInContainer(entry.first))
				item = bag->getContainerObject(entry.first);
			const int arrangement = entry.second.arrangement;
			if (!eligible(alt, item) || item->getObjectID() != entry.first || item->getServerObjectCRC() != entry.second.crc ||
					arrangement - 4 >= item->getArrangementDescriptorSize() ||
					!(held != current.end() ? present(alt, item, arrangement) : present(bag, item, -1)))
				return "A saved item is missing. Return the original to the companion's inventory.";
			if (item->asTangibleObject()->isBroken() || (item->isWeaponObject() && !cast<WeaponObject*>(item.get())->isCertifiedFor(alt)))
				return "A saved item is broken or requires certification.";

			auto slots = item->getArrangementDescriptor(arrangement - 4);
			if (!slots->size())
				return "A saved slot is no longer available.";
			for (int i = 0; i < slots->size(); ++i) {
				SceneObject* other = alt->getSlottedObject(slots->get(i));
				if (!reserved.insert(slots->get(i).toCharArray()).second ||
						(other != nullptr && other != item.get() && !current.count(other->getObjectID())))
					return "A saved slot is blocked. Check the companion's gear.";
			}
			if (held != current.end())
				continue;
			int result = alt->canAddObject(item, arrangement, why);
			if (result != TransferErrorCode::SUCCESS && result != TransferErrorCode::SLOTOCCUPIED)
				return "A saved item cannot be equipped right now.";
			moves.push_back({item, -1, arrangement});
			burden.add(item, 1);
		}
		for (const auto& move : moves)
			if (move.item->containsActiveSession(SessionFacadeType::SLICING) ||
					!move.item->canBeTransferred(alt) || !move.item->canBeTransferred(bag))
				return "A piece of equipment is busy or cannot be moved.";
		if (!burden.fits(alt))
			return "The saved armor is too heavy right now.";
		return "";
	}

	static bool apply(CreatureObject* alt, SceneObject* bag, const std::vector<Move>& moves, bool& restored) {
		SceneObject* wearer = alt;
		size_t attempted = 0;
		for (const auto& move : moves) {
			SceneObject* from = move.from == -1 ? bag : wearer;
			SceneObject* to = move.to == -1 ? bag : wearer;
			String why;
			if (present(from, move.item, move.from) && to->canAddObject(move.item, move.to, why) == TransferErrorCode::SUCCESS) {
				++attempted;
				if (to->transferObject(move.item, move.to, false) && present(to, move.item, move.to))
					continue;
			}
			// ContainerComponent can detach before reporting failure. Include
			// that attempt and verify actual membership rather than parent alone.
			while (attempted) {
				const auto& undo = moves[--attempted];
				SceneObject* original = undo.from == -1 ? bag : wearer;
				if (present(original, undo.item, undo.from))
					continue;
				clearDetachedParent(original, undo.item);
				if (original->transferObject(undo.item, undo.from, false) && present(original, undo.item, undo.from))
					continue;
				restored = false;
				// Never leave a detached item behind if its old slot is blocked.
				if (!present(bag, undo.item, -1)) {
					clearDetachedParent(undo.to == -1 ? bag : wearer, undo.item);
					bag->transferObject(undo.item, -1, false, true);
				}
			}
			return false;
		}
		return true;
	}

public:
	// Manager holds both locks and revalidates the device, stored status and task.
	static void handle(CreatureObject* owner, CreatureObject* alt, const String& action, const String& label) {
		auto ghost = alt->getPlayerObject();
		auto bag = alt->getInventory();
		if (owner == alt || ghost == nullptr || owner->getPlayerObject() == nullptr ||
				ghost->getAccountID() != owner->getPlayerObject()->getAccountID() || !ghost->isOffline() ||
				alt->getZone() != nullptr || alt->getZoneServer() == nullptr || bag == nullptr || bag->getParent().get() != alt ||
				owner->containsActiveSession(SessionFacadeType::TRADE) || alt->containsActiveSession(SessionFacadeType::TRADE)) {
			owner->sendSystemMessage("Loadouts require an offline companion and no active trade.");
			return;
		}
		String verb = action.toLowerCase();
		if ((verb != "list" && verb != "save" && verb != "equip" && verb != "delete") ||
				(verb == "list" ? !label.isEmpty() : !NamedCompanionParty::validName(label))) {
			owner->sendSystemMessage("Use /companion loadout <name> list or save|equip|delete <label>. Use 1-24 letters, digits, _ or -.");
			return;
		}

		const String group = "account_companion";
		String freeKey, key;
		Set selected;
		bool listed = false;
		for (int i = 1; i <= 6; ++i) {
			String slot = "loadout_v1_" + String::valueOf(i);
			String value = ghost->getScreenPlayData(group, slot);
			if (value.isEmpty()) {
				if (freeKey.isEmpty())
					freeKey = slot;
				continue;
			}
			Set saved;
			if (!saved.decode(value)) {
				owner->sendSystemMessage("A loadout could not be read. No changes made.");
				return;
			}
			if (verb == "list") {
				owner->sendSystemMessage("Saved loadout " + saved.label + " for " + alt->getFirstName() +
					" (" + String::valueOf((int)saved.items.size()) + " equipped).");
				listed = true;
			} else if (saved.label.toLowerCase() == label.toLowerCase()) {
				key = slot;
				selected = saved;
			}
		}
		if (verb == "list") {
			if (!listed)
				owner->sendSystemMessage("No saved loadouts for " + alt->getFirstName() + ".");
			return;
		}
		if (verb != "save" && key.isEmpty()) {
			owner->sendSystemMessage("No loadout named " + label + " for " + alt->getFirstName() + ".");
			return;
		}
		if (verb == "delete") {
			ghost->deleteScreenPlayData(group, key);
			owner->sendSystemMessage("Deleted loadout " + selected.label + " for " + alt->getFirstName() + ".");
			return;
		}

		Equipment current;
		if (!equipped(alt, current)) {
			owner->sendSystemMessage("Check the companion's current gear. No changes made.");
			return;
		}
		if (verb == "save") {
			if (key.isEmpty())
				key = freeKey;
			if (key.isEmpty()) {
				owner->sendSystemMessage("Six loadouts already saved. Replace or delete one first.");
				return;
			}
			Set snapshot, checked;
			snapshot.label = label;
			for (const auto& entry : current)
				snapshot.items[entry.first] = {entry.second->getServerObjectCRC(), (int)entry.second->getContainmentType()};
			String value = snapshot.encode();
			if (!checked.decode(value)) {
				owner->sendSystemMessage("Equip armor or hold an item before saving a loadout.");
				return;
			}
			ghost->setScreenPlayData(group, key, value);
			owner->sendSystemMessage("Saved loadout " + label + " for " + alt->getFirstName() + ".");
			return;
		}
		std::vector<Move> moves;
		String error = plan(alt, bag, current, selected, moves);
		if (!error.isEmpty()) {
			owner->sendSystemMessage(error + " No gear changed.");
			return;
		}
		bool restored = true;
		if (!apply(alt, bag, moves, restored)) {
			owner->sendSystemMessage(restored ? "Loadout failed. Previous gear restored." :
				"Loadout failed. Check the companion's gear and inventory.");
			return;
		}
		owner->sendSystemMessage("Equipped loadout " + selected.label + " for " + alt->getFirstName() + ".");
	}
};

#endif
