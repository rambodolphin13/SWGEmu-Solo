/*
		Solo: account companions. See AccountCompanionManager.h.
*/

#include "AccountCompanionManager.h"
#include "NamedCompanionParty.h"
#include "CompanionSummon.h"
#include "server/zone/ZoneClientSession.h"
#include "server/zone/objects/intangible/tasks/CallPetTask.h"
#include "server/zone/objects/group/GroupObject.h"

#include "conf/ConfigManager.h"
#include "server/db/ServerDatabase.h"
#include "server/zone/ZoneServer.h"
#include "server/zone/Zone.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/creature/ai/AiAgent.h"
#include "server/zone/objects/intangible/PetControlDevice.h"
#include "server/zone/objects/player/PlayerObject.h"
#include "server/zone/objects/tangible/weapon/WeaponObject.h"
#include "server/zone/managers/creature/CreatureManager.h"
#include "server/zone/managers/creature/CreatureTemplateManager.h"
#include "server/zone/managers/creature/PetManager.h"
#include "server/zone/managers/collision/CollisionManager.h"
#include "server/zone/objects/cell/CellObject.h"
#include "server/zone/managers/group/GroupManager.h"
#include "server/zone/managers/object/ObjectManager.h"
#include "server/zone/managers/player/PlayerManager.h"
#include "server/zone/objects/intangible/tasks/PetControlDeviceStoreTask.h"
#include "templates/params/creature/CreatureAttribute.h"
#include "server/zone/managers/resource/ResourceManager.h"
#include "server/zone/objects/resource/ResourceSpawn.h"
#include "server/zone/objects/resource/ResourceContainer.h"
#include "server/zone/objects/player/sui/listbox/SuiListBox.h"
#include "server/zone/packets/object/ObjectMenuResponse.h"
#include "server/zone/managers/radial/RadialOptions.h"
#include "server/zone/managers/stringid/StringIdManager.h"
#include "server/zone/managers/objectcontroller/ObjectController.h"
#include "server/zone/objects/creature/commands/CombatQueueCommand.h"
#include "server/zone/objects/player/variables/AbilityList.h"
#include "server/zone/objects/tangible/tool/SurveyTool.h"
#include "server/zone/managers/companion/AccountCompanionSuiCallback.h"
#include "server/zone/managers/companion/CompanionSupportTask.h"
#include "server/zone/managers/companion/CompanionCombat.h"
#include "server/zone/managers/companion/CompanionGearAdvice.h"
#include "server/zone/managers/companion/CompanionCrew.h"
#include "CompanionTaskJournal.h"
#include "server/zone/managers/companion/CompanionLoadouts.h"
#include "server/zone/managers/companion/CompanionGunnerTask.h"
#include "server/zone/managers/companion/CompanionWingmanTask.h"
#include "server/zone/managers/ship/ShipAgentTemplateManager.h"
#include "server/zone/objects/intangible/ShipControlDevice.h"
#include "server/zone/managers/companion/CompanionAbilities.h"
#include "server/ServerCore.h"
#include "server/zone/managers/skill/SkillModManager.h"
#include "server/zone/managers/skill/SkillManager.h"
#include "server/zone/objects/scene/TransferErrorCode.h"
#include "server/chat/StringIdChatParameter.h"

const String AccountCompanionManager::MOBILE_TEMPLATE = "account_companion";
static void payoutBoundary(CreatureObject*, const char*) {}
std::mutex CompanionSummon::mutex;
std::unordered_set<uint64> CompanionSummon::pending;

bool CompanionSummon::reserve(uint64 characterID) {
	return reserve(characterID, [](uint64 id) { return AccountCompanionManager::instance()->isCompanionOut(id); });
}

// Seconds a fallen companion needs before it can be called again.
static const int COMPANION_RECOVERY_SECONDS = 60;

AccountCompanionManager::AccountCompanionManager() : Logger("AccountCompanionManager") {
	panelReturns.setNoDuplicateInsertPlan();
}

bool AccountCompanionManager::isEnabled() const {
	return ConfigManager::instance()->getBool("Core3.AccountCompanions.Enabled", true);
}

Reference<CreatureObject*> AccountCompanionManager::getCompanionCharacter(PetControlDevice* device) {
	if (device == nullptr || !device->isAccountCompanion())
		return nullptr;

	auto zoneServer = device->getZoneServer();

	if (zoneServer == nullptr)
		return nullptr;

	Reference<SceneObject*> object = zoneServer->getObject(device->getCompanionCharacterID());

	if (object == nullptr || !object->isPlayerCreature())
		return nullptr;

	return object->asCreatureObject();
}

bool AccountCompanionManager::isCompanionOut(uint64 characterID) {
	Locker locker(&mutex);
	return outDevices.contains(characterID);
}

void AccountCompanionManager::unpublish(uint64 characterID, uint64 deviceID, uint64 bodyID) {
	Locker locker(&mutex);
	outDevices.remove(characterID, deviceID, bodyID);
}

String AccountCompanionManager::getStandInObjectTemplate(CreatureObject* character) {
	// object/creature/player/human_male.iff -> object/mobile/human_male.iff
	String path = character->getObjectTemplate() != nullptr ? character->getObjectTemplate()->getFullTemplateString() : "";
	int slash = path.lastIndexOf('/');
	String body = slash >= 0 ? path.subString(slash + 1) : path;

	if (body.beginsWith("shared_"))
		body = body.subString(7);

	if (body.endsWith(".iff"))
		body = body.subString(0, body.length() - 4);

	// Companion bodies (bin/scripts/object/mobile/account_companion) use the vendor client
	// templates: object/mobile/<species>.iff has client data that dresses it as a fixed
	// commoner, so the client would ignore the character's looks and gear.
	String result = "object/mobile/account_companion/" + body + ".iff";

	if (TemplateManager::instance()->getTemplate(result.hashCode()) == nullptr) {
		error() << "no companion body " << result << " for " << character->getFirstName() << ", using human_male";
		result = "object/mobile/account_companion/human_male.iff";
	}

	return result;
}

PetControlDevice* AccountCompanionManager::createCompanionDevice(CreatureObject* owner, SceneObject* datapad, uint64 characterID, const String& name) {
	auto zoneServer = owner->getZoneServer();
	auto zone = owner->getZone();

	if (zoneServer == nullptr || zone == nullptr)
		return nullptr;

	Reference<SceneObject*> characterObject = zoneServer->getObject(characterID);

	if (characterObject == nullptr || !characterObject->isPlayerCreature())
		return nullptr;

	CreatureTemplate* mobileTemplate = CreatureTemplateManager::instance()->getTemplate(MOBILE_TEMPLATE.hashCode());

	if (mobileTemplate == nullptr) {
		error() << "mobile template " << MOBILE_TEMPLATE << " is missing";
		return nullptr;
	}

	String bodyTemplate = getStandInObjectTemplate(characterObject->asCreatureObject());

	ManagedReference<PetControlDevice*> device = zoneServer->createObject(STRING_HASHCODE("object/intangible/pet/pet_control.iff"), 1).castTo<PetControlDevice*>();

	if (device == nullptr)
		return nullptr;

	CreatureManager* creatureManager = zone->getCreatureManager();
	ManagedReference<CreatureObject*> creature = creatureManager->createCreature(bodyTemplate.hashCode(), true, MOBILE_TEMPLATE.hashCode());

	if (creature == nullptr || !creature->isAiAgent()) {
		{
			Locker dlock(device, owner);
			device->destroyObjectFromDatabase(true);
		}

		if (creature != nullptr) {
			Locker clock(creature, owner);
			creature->destroyObjectFromDatabase(true);
		}

		return nullptr;
	}

	AiAgent* pet = creature->asAiAgent();

	{
		Locker plock(pet, owner);

		pet->loadTemplateData(mobileTemplate);
		pet->setCustomObjectName(name, false);
	}

	Locker dlock(device, owner);

	device->setControlledObject(pet);
	device->setPetType(PetManager::FACTIONPET);
	device->setCompanionCharacterID(characterID);
	device->setMaxVitality(100);
	device->setVitality(100);
	device->setCustomObjectName(name, false);
	device->setDefaultCommands();

	if (!datapad->transferObject(device, -1, true)) {
		device->destroyObjectFromDatabase(true);
		return nullptr;
	}

	// Like the pet and droid deeds: the transfer alone does not show a new device in an open session.
	datapad->broadcastObject(device, true);

	return device;
}

bool AccountCompanionManager::hasCurrentBody(PetControlDevice* device, uint64 characterID) {
	auto zoneServer = device->getZoneServer();

	if (zoneServer == nullptr)
		return true;

	ManagedReference<TangibleObject*> controlled = device->getControlledObject();
	Reference<SceneObject*> character = zoneServer->getObject(characterID);

	if (controlled == nullptr || character == nullptr || !character->isPlayerCreature())
		return true; // nothing to compare; leave it alone

	auto bodyTemplate = controlled->getObjectTemplate();

	return bodyTemplate != nullptr && bodyTemplate->getFullTemplateString() == getStandInObjectTemplate(character->asCreatureObject());
}

void AccountCompanionManager::syncCompanionDevices(CreatureObject* owner) {
	if (owner == nullptr || !isEnabled())
		return;

	auto zoneServer = owner->getZoneServer();

	if (zoneServer == nullptr)
		return;

	uint32 accountID = 0;

	{
		Locker locker(owner);

		auto ghost = owner->getPlayerObject();

		if (ghost == nullptr || owner->getZone() == nullptr)
			return;

		accountID = ghost->getAccountID();
	}

	// The other characters on this account in this galaxy (deleted characters are not in this table).
	VectorMap<uint64, String> characters;

	try {
		StringBuffer query;
		// A new character sits in characters_dirty until the next save moves it to characters
		// (the login server's CharacterList reads both the same way).
		query << "SELECT character_oid, firstname FROM characters WHERE account_id = " << accountID
			<< " AND galaxy_id = " << zoneServer->getGalaxyID()
			<< " AND " << CompanionRoster::liveRow("characters")
			<< " UNION SELECT character_oid, firstname FROM characters_dirty WHERE account_id = " << accountID
			<< " AND " << CompanionRoster::liveRow("characters_dirty")
			<< " AND galaxy_id = " << zoneServer->getGalaxyID() << " ORDER BY character_oid;";

		UniqueReference<ResultSet*> res(ServerDatabase::instance()->executeQuery(query));

		while (res != nullptr && res->next()) {
			uint64 oid = res->getUnsignedLong(0);

			if (oid != owner->getObjectID())
				characters.put(oid, res->getString(1));
		}
	} catch (const Exception& e) {
		error() << "character query failed: " << e.getMessage();
		return;
	}

	// Tasks: settle the ones that ended while the server was down, time the rest
	for (int i = 0; i < characters.size(); ++i)
		resumeTask(characters.elementAt(i).getKey());

	Locker locker(owner);

	ManagedReference<SceneObject*> datapad = owner->getSlottedObject("datapad");

	if (datapad == nullptr)
		return;

	// Existing companion devices: keep the ones whose character still exists.
	Vector<ManagedReference<PetControlDevice*> > staleDevices;
	SortedVector<uint64> present;

	for (int i = 0; i < datapad->getContainerObjectsSize(); ++i) {
		Reference<SceneObject*> object = datapad->getContainerObject(i);

		if (object == nullptr || !object->isPetControlDevice())
			continue;

		PetControlDevice* device = object.castTo<PetControlDevice*>();

		if (device == nullptr || !device->isAccountCompanion())
			continue;

		uint64 characterID = device->getCompanionCharacterID();

		if (!characters.contains(characterID) || present.contains(characterID)) {
			staleDevices.add(device);
			continue;
		}

		// A stand-in made on an older body is rebuilt (unless it is out right now).
		if (device->getStatus() != 1 && !hasCurrentBody(device, characterID)) {
			staleDevices.add(device);
			continue;
		}

		present.put(characterID);
	}

	for (int i = 0; i < staleDevices.size(); ++i) {
		ManagedReference<PetControlDevice*> device = staleDevices.get(i);

		if (device->getStatus() == 1)
			continue; // out right now; leave it until it is stored

		const uint64 id = device->getCompanionCharacterID();
		ManagedReference<TangibleObject*> controlled = device->getControlledObject();

		// Same order as recall and CallPetTask: owner, pet, device. The pet
		// cross-lock can yield the owner. Only destroy a still-stale device
		// with the original association, never a body shared by two devices.
		auto removeStale = [&]() {
			Locker dlock(device);
			if (owner->getZone() == nullptr || owner->getSlottedObject("datapad") != datapad ||
					device->getParent().get() != datapad || device->getCompanionCharacterID() != id ||
					device->getControlledObject() != controlled || device->getStatus() == 1 ||
					(controlled != nullptr && controlled->getZone() != nullptr))
				return;

			bool duplicate = false;
			bool shared = false;
			auto devices = getCompanionDevices(owner);
			for (int j = 0; j < devices.size(); ++j) {
				auto other = devices.get(j);
				if (other == device)
					continue;
				shared |= other->getControlledObject() == controlled;
				duplicate |= other->getCompanionCharacterID() == id &&
					(other->getStatus() == 1 || hasCurrentBody(other, id));
			}
			if (characters.contains(id) && !duplicate && hasCurrentBody(device, id))
				return;

			// PetControlDevice::destroyObjectFromDatabase also destroys its
			// controlled object. Leave that single delete to the device unless
			// the body still belongs to another device.
			if (shared)
				device->setControlledObject(nullptr);
			device->destroyObjectFromWorld(true);
			device->destroyObjectFromDatabase(true);
		};
		if (controlled != nullptr) {
			Locker clock(controlled, owner);
			removeStale();
		} else {
			removeStale();
		}
	}

	if (owner->getZone() == nullptr || owner->getSlottedObject("datapad") != datapad)
		return;
	// A formerly obsolete body could now be out, or a concurrent sync may
	// already have replaced it while the cross-lock released the owner.
	auto remaining = getCompanionDevices(owner);
	for (int i = 0; i < remaining.size(); ++i)
		present.put(remaining.get(i)->getCompanionCharacterID());

	int added = 0;

	for (int i = 0; i < characters.size(); ++i) {
		uint64 characterID = characters.elementAt(i).getKey();

		if (present.contains(characterID))
			continue;

		const String& name = characters.elementAt(i).getValue();

		if (createCompanionDevice(owner, datapad, characterID, name) != nullptr) {
			added++;
			owner->sendSystemMessage(name + " can now come with you as a companion: use " + name + " in your datapad to call them.");
		} else {
			error() << "could not make a companion device for " << name << " (" << characterID << ") on " << owner->getFirstName();
		}
	}

	if (added > 0)
		info(true) << owner->getFirstName() << ": added " << added << " account companion device(s)";
}

// A logout outside a safe area leaves the character link-dead in the world for 3 minutes. For a character on your
// own account that is only in the way: end the wait now (its next recovery tick unloads it) and say so.
static bool refuseInWorld(CreatureObject* owner, CreatureObject* character) {
	if (character->getZone() == nullptr)
		return false;

	bool finishing = false;

	{
		Locker clock(character, owner);

		auto ghost = character->getPlayerObject();

		if (ghost != nullptr && ghost->isLinkDead()) {
			ghost->setLinkDead(true);
			finishing = true;
		}
	}

	if (finishing)
		owner->sendSystemMessage(character->getFirstName() + " is finishing logging out. Try again in a few seconds.");
	else
		owner->sendSystemMessage(character->getFirstName() + " is in the world right now. Log them out first.");

	return true;
}

// Calls hold owner -> pet -> device. A cross-lock here could release an
// earlier lock while retaining the later ones. A busy alt can be retried.
namespace {
	class TryCompanionLock {
		CreatureObject* acquired = nullptr;
	public:
		explicit TryCompanionLock(CreatureObject* alt) {
			if (!alt->isLockedByCurrentThread() && alt->tryWLock())
				acquired = alt;
		}
		TryCompanionLock(const TryCompanionLock&) = delete;
		TryCompanionLock& operator=(const TryCompanionLock&) = delete;
		~TryCompanionLock() {
			if (acquired != nullptr)
				acquired->unlock();
		}
	};
}

bool AccountCompanionManager::canCallCompanion(CreatureObject* owner, PetControlDevice* device) {
	if (!isEnabled()) {
		owner->sendSystemMessage("Account companions are turned off on this server.");
		return false;
	}

	Reference<CreatureObject*> character = getCompanionCharacter(device);

	if (character == nullptr) {
		owner->sendSystemMessage("That character can no longer be found.");
		return false;
	}

	TryCompanionLock lock(character);
	if (!character->isLockedByCurrentThread()) {
		owner->sendSystemMessage("That character is busy. Try again in a moment.");
		return false;
	}
	if (refuseInWorld(owner, character))
		return false;

	if (getTaskEnd(character) != 0) {
		// Settles the task if it has ended
		String refusal = getPlayRefusal(character);

		if (!refusal.isEmpty()) {
			owner->sendSystemMessage(refusal);
			return false;
		}
	}

	if (CompanionSummon::inProgress(character->getObjectID()) || isCompanionOut(character->getObjectID())) {
		owner->sendSystemMessage(character->getFirstName() + " is already out or being called.");
		return false;
	}

	return true;
}

// The stand-in is in storage (not in a zone) when it is re-dressed, so destroyObjectFromWorld
// does nothing there: take the object out of its slot or container by hand, or the next
// summon's copies cannot go on.
static void detachStandInObject(SceneObject* object) {
	// Out in the world: this also takes it off the stand-in and tells everyone nearby.
	if (object->getZone() != nullptr)
		object->destroyObjectFromWorld(true);

	ManagedReference<SceneObject*> parent = object->getParent().get();

	if (parent != nullptr)
		parent->removeObject(object, nullptr, false);
}

void AccountCompanionManager::clearStandInGear(AiAgent* pet) {
	// Slots still naming copies an earlier summon deleted (before the detach fix) load empty
	// after a restart; drop them so they no longer block the slot.
	{
		Locker contLocker(pet->getContainerLock());

		auto slots = pet->getSlottedObjects();

		for (int i = slots->size() - 1; i >= 0; --i) {
			if (slots->elementAt(i).getValue() == nullptr)
				slots->remove(i);
		}
	}

	ManagedReference<WeaponObject*> defaultWeapon = pet->getDefaultWeapon();

	// Weapons first: put the agent back on its default weapon.
	pet->setCurrentWeapon(defaultWeapon);

	ManagedReference<WeaponObject*> primary = pet->getPrimaryWeapon();

	if (primary != nullptr && primary != defaultWeapon) {
		pet->setPrimaryWeapon(defaultWeapon);

		Locker wlock(primary, pet);
		detachStandInObject(primary);
		primary->destroyObjectFromDatabase(true);
	}

	VectorMap<String, ManagedReference<SceneObject*> > slotted;
	pet->getSlottedObjects(slotted);

	SortedVector<SceneObject*> seen;
	seen.setNoDuplicateInsertPlan();

	Vector<ManagedReference<SceneObject*> > toDestroy;

	for (int i = 0; i < slotted.size(); ++i) {
		const String& slot = slotted.elementAt(i).getKey();
		ManagedReference<SceneObject*> object = slotted.elementAt(i).getValue();

		if (object == nullptr || seen.put(object.get()) == -1)
			continue;

		if (object == defaultWeapon || slot == "inventory" || slot == "datapad" || slot == "default_weapon")
			continue;

		if (object->isWearableObject() || object->isArmorObject() || object->isWeaponObject() || slot == "hair")
			toDestroy.add(object);
	}

	for (int i = 0; i < toDestroy.size(); ++i) {
		ManagedReference<SceneObject*> object = toDestroy.get(i);

		Locker olock(object, pet);
		detachStandInObject(object);
		object->destroyObjectFromDatabase(true);
	}
}

void AccountCompanionManager::copyGear(CreatureObject* character, AiAgent* pet) {
	VectorMap<String, ManagedReference<SceneObject*> > slotted;
	character->getSlottedObjects(slotted);

	SortedVector<SceneObject*> seen;
	seen.setNoDuplicateInsertPlan();

	ObjectManager* objectManager = ObjectManager::instance();
	int copied = 0;

	for (int i = 0; i < slotted.size(); ++i) {
		const String& slot = slotted.elementAt(i).getKey();
		ManagedReference<SceneObject*> object = slotted.elementAt(i).getValue();

		if (object == nullptr || seen.put(object.get()) == -1)
			continue;

		bool isHair = slot == "hair";

		if (!isHair && !object->isWearableObject() && !object->isArmorObject())
			continue;

		// Backpacks and anything else holding items stay with the character.
		if (object->isWearableContainerObject() || object->getContainerObjectsSize() > 0)
			continue;

		ManagedReference<SceneObject*> clone = objectManager->cloneObject(object, false);

		if (clone == nullptr)
			continue;

		Locker clock(clone, pet);

		if (!pet->transferObject(clone, 4, false)) {
			error() << pet->getDisplayedName() << ": stand-in could not wear " << object->getObjectTemplate()->getFullTemplateString() << " (slot " << slot << ")";
			clone->destroyObjectFromDatabase(true);
		} else {
			copied++;
		}
	}

	info(true) << pet->getDisplayedName() << ": stand-in wears " << copied << " cop" << (copied == 1 ? "y" : "ies") << " of " << character->getFirstName() << "'s gear";
}

void AccountCompanionManager::copyWeapon(CreatureObject* character, AiAgent* pet) {
	ManagedReference<WeaponObject*> weapon = character->getWeapon();

	if (weapon == nullptr || weapon == character->getDefaultWeapon())
		return; // unarmed: the stand-in fights with its default weapon

	SceneObject* inventory = pet->getSlottedObject("inventory");

	if (inventory == nullptr)
		return;

	ManagedReference<SceneObject*> clone = ObjectManager::instance()->cloneObject(weapon, false);

	if (clone == nullptr || !clone->isWeaponObject()) {
		if (clone != nullptr)
			clone->destroyObjectFromDatabase(true);
		return;
	}

	WeaponObject* cloneWeapon = clone.castTo<WeaponObject*>();

	Locker clock(clone, pet);

	if (!inventory->transferObject(clone, -1, false, true)) {
		clone->destroyObjectFromDatabase(true);
		return;
	}

	clock.release();

	pet->setPrimaryWeapon(cloneWeapon);
	pet->equipPrimaryWeapon();
}

// Gear, weapon and attacks: copies of what the character wears and holds, so the real items never
// wear out. Rebuilt on every call and whenever the gear window changes the character's gear.
// Pre: pet and character locked.
void AccountCompanionManager::dressStandIn(CreatureObject* character, AiAgent* pet) {
	auto zoneServer = pet->getZoneServer();

	if (zoneServer == nullptr)
		return;

	clearStandInGear(pet);
	copyGear(character, pet);
	copyWeapon(character, pet);

	// Combat role: everything the character has learned, sorted by what it is for (CompanionAbilities).
	// The attack maps get every damaging special; each map keeps only those that suit its weapon.
	CompanionAbilities sorted = CompanionAbilities::sort(character, zoneServer->getObjectController());
	Vector<String> attacks = sorted.getAttacks();

	info("stand-in " + character->getFirstName() + " knows " + String::valueOf(sorted.getAll().size()) + " fighting abilities, " + String::valueOf(attacks.size()) + " attacks", true);

	pet->setCompanionAttacks(attacks);

	{
		Locker locker(&mutex);
		kits.drop(pet->getObjectID());
		kits.put(pet->getObjectID(), sorted);
	}

	// The character's skill mods from the skills it has learned (taunt, accuracy, defenses...):
	// combat reads them from the stand-in as it would from the player.
	pet->removeAllSkillModsOfType(SkillModManager::SKILLBOX, false);

	SkillModList* mods = character->getSkillModList();

	for (int i = 0; mods != nullptr && i < mods->size(); ++i) {
		const String& mod = mods->getKeyAt(i);
		int value = character->getSkillModOfType(mod, SkillModManager::SKILLBOX);

		if (value != 0)
			pet->addSkillMod(SkillModManager::SKILLBOX, mod, value, false);
	}
}

Vector<uint64> AccountCompanionManager::getCompanionsOut(CreatureObject* owner) {
	Vector<uint64> out;

	if (!isEnabled() || owner == nullptr)
		return out;

	// Both ground and space departures take this snapshot before storing pets.
	// Invalidate even a round trip to the same zone between two recall ticks.
	cancelPartyRecall(owner);
	owner->removePendingTask("companion_travel");
	auto timer = owner->getPendingTask("call_pet");
	if (auto call = dynamic_cast<CallPetTask*>(timer.get()))
		call->cancelCompanionTravel();

	SceneObject* datapad = owner->getSlottedObject("datapad");

	for (int i = 0; datapad != nullptr && i < datapad->getContainerObjectsSize(); ++i) {
		SceneObject* object = datapad->getContainerObject(i);

		if (object == nullptr || !object->isPetControlDevice())
			continue;

		PetControlDevice* device = cast<PetControlDevice*>(object);

		if (!device->isAccountCompanion())
			continue;

		ManagedReference<TangibleObject*> controlled = device->getControlledObject();

		if (controlled != nullptr && controlled->getZone() != nullptr)
			out.add(device->getObjectID());
	}

	return out;
}

namespace {
	// Calls the owner's companions again once the owner is in the world after travel.
	class RecallAfterTravelTask : public Task {
		ManagedWeakReference<CreatureObject*> ownerRef;
		Reference<ZoneClientSession*> session;
		Vector<uint64> deviceIDs;
		int tries = 0;
		int next = 0;

		static const int RETRY_MS = 2000;
		static const int MAX_TRIES = 15;

	public:
		RecallAfterTravelTask(CreatureObject* owner, const Vector<uint64>& ids)
			: ownerRef(owner), session(owner->getClient()), deviceIDs(ids) {
		}

		void run() override {
			ManagedReference<CreatureObject*> owner = ownerRef.get();

			if (owner == nullptr)
				return;

			Locker locker(owner);
			if (owner->getPendingTask("companion_travel").get() != this)
				return;
			int delay = recall(owner);
			if (owner->getPendingTask("companion_travel").get() != this)
				return;
			owner->removePendingTask("companion_travel");
			if (delay > 0)
				owner->addPendingTask("companion_travel", this, delay);
		}

	private:
		int recall(CreatureObject* owner) {
			auto ghost = owner->getPlayerObject();

			if (session == nullptr || owner->getClient() != session || ghost == nullptr ||
					!ghost->isOnline() || ghost->isLoggingOut() || !AccountCompanionManager::instance()->isEnabled())
				return 0;

			Zone* arrived = owner->getZone();

			// Launched into space: they come aboard once you are in your seat. (The loading-screen and
			// teleporting flags only clear when you move on foot, which a pilot never does.)
			// Atmospheric flight: a ship over a ground zone takes them aboard the same way.
			ManagedReference<SceneObject*> flying = owner->getRootParent();

			if (arrived != nullptr && (arrived->isSpaceZone() || (flying != nullptr && flying->isShipObject()))) {
				ManagedReference<SceneObject*> root = owner->getRootParent();

				if (root == nullptr || !root->isShipObject())
					return ++tries < MAX_TRIES ? RETRY_MS : 0;

				AccountCompanionManager::instance()->boardShip(owner, deviceIDs);
				return 0;
			}

			// Still on the loading screen: try again shortly
			if (arrived == nullptr || ghost->isOnLoadScreen() || ghost->isTeleporting())
				return ++tries < MAX_TRIES ? RETRY_MS : 0;

			// One outdoor timer and one owner cooldown are shared by every device.
			if (owner->getPendingTask("call_pet") != nullptr || !owner->checkCooldownRecovery("petCallOrStoreCooldown"))
				return ++tries < MAX_TRIES ? RETRY_MS : 0;

			SceneObject* datapad = owner->getSlottedObject("datapad");

			if (datapad == nullptr)
				return 0;

			while (next < deviceIDs.size()) {
				ManagedReference<SceneObject*> object = datapad->getContainerObject(deviceIDs.get(next++));

				if (object == nullptr || !object->isPetControlDevice())
					continue;

				ManagedReference<PetControlDevice*> device = object.castTo<PetControlDevice*>();
				ManagedReference<TangibleObject*> controlled = device->getControlledObject();

				if (controlled == nullptr || controlled->getZone() != nullptr)
					continue;

				Locker petLock(controlled, owner);
				Locker dlock(device);
				if (owner->getPendingTask("companion_travel").get() != this || owner->getClient() != session ||
						ghost->isLoggingOut() || owner->isInCombat())
					return 0;
				if (owner->getZone() != arrived || owner->getPlayerObject() != ghost || !ghost->isOnline() ||
						owner->getSlottedObject("datapad") != datapad || device->getParent().get() != datapad ||
						!device->isAccountCompanion() || device->getControlledObject() != controlled || controlled->getZone() != nullptr)
					continue;
				device->callObject(owner);
				tries = 0;
				return next < deviceIDs.size() ? 1250 : 0;
			}
			return 0;
		}
	};
}

void AccountCompanionManager::recallAfterTravel(CreatureObject* owner, const Vector<uint64>& deviceIDs) {
	if (owner == nullptr || deviceIDs.size() == 0)
		return;

	Reference<RecallAfterTravelTask*> task = new RecallAfterTravelTask(owner, deviceIDs);
	owner->addPendingTask("companion_travel", task, 3000);
}

Vector<ManagedReference<AiAgent*> > AccountCompanionManager::getCompanionsNear(CreatureObject* owner, float range) {
	Vector<ManagedReference<AiAgent*> > out;

	if (!isEnabled() || owner == nullptr || owner->getZone() == nullptr)
		return out;

	auto ghost = owner->getPlayerObject();

	if (ghost == nullptr)
		return out;

	for (int i = 0; i < ghost->getActivePetsSize(); ++i) {
		ManagedReference<AiAgent*> pet = ghost->getActivePet(i);

		if (pet == nullptr || pet->getZone() != owner->getZone() || pet->isDead() || pet->isIncapacitated() || pet->isInCombat())
			continue;

		ManagedReference<PetControlDevice*> device = pet->getControlDevice().get().castTo<PetControlDevice*>();

		if (device == nullptr || !device->isAccountCompanion())
			continue;

		if (!pet->isInRange(owner, range))
			continue;

		out.add(pet);
	}

	return out;
}

Reference<CreatureObject*> AccountCompanionManager::getStandInCharacter(AiAgent* standIn) {
	if (standIn == nullptr)
		return nullptr;

	ManagedReference<PetControlDevice*> device = standIn->getControlDevice().get().castTo<PetControlDevice*>();

	if (device == nullptr || !device->isAccountCompanion())
		return nullptr;

	return getCompanionCharacter(device);
}

int AccountCompanionManager::getCraftingAssist(CreatureObject* crafter, const String& skillMod, String* helperName) {
	if (skillMod.isEmpty())
		return 0;

	Vector<ManagedReference<AiAgent*> > helpers = getCompanionsNear(crafter, CRAFTING_ASSIST_RANGE);

	int best = 0;

	for (int i = 0; i < helpers.size(); ++i) {
		AiAgent* helper = helpers.get(i);
		int bonus = helper->getSkillMod(skillMod) / CRAFTING_ASSIST_SHARE;

		if (bonus > best) {
			best = bonus;

			if (helperName != nullptr)
				*helperName = helper->getDisplayedName();
		}
	}

	return best;
}

void AccountCompanionManager::boardShip(CreatureObject* owner, const Vector<uint64>& deviceIDs) {
	// owner is locked coming in
	SceneObject* datapad = owner->getSlottedObject("datapad");

	if (datapad == nullptr || deviceIDs.size() == 0)
		return;

	Vector<uint64> boarded;
	Vector<String> names; // gunners
	Vector<CompanionWingmanTask::Wingman> wingmen;

	for (int i = 0; i < deviceIDs.size(); ++i) {
		ManagedReference<SceneObject*> object = datapad->getContainerObject(deviceIDs.get(i));

		if (object == nullptr || !object->isPetControlDevice())
			continue;

		PetControlDevice* device = cast<PetControlDevice*>(object.get());
		Reference<CreatureObject*> character = getCompanionCharacter(device);
		String shipTemplate;

		if (character == nullptr)
			continue;

		{
			Locker clock(character, owner);
			auto ghost = owner->getPlayerObject();
			auto server = owner->getZoneServer();
			CompanionSummon boarding;
			// Each seat is a snapshot for this flight. A previous ground
			// body may still be storing, but deletion must not overlap the
			// snapshot. Never turn a missing character into a default gunner.
			if (ghost == nullptr || server == nullptr || getOwnedDevice(owner, deviceIDs.get(i)) != device ||
					!boarding.reserve(character->getObjectID(), [](uint64) { return false; }) ||
					!onAccountRoster(ghost->getAccountID(), server->getGalaxyID(), character->getObjectID()))
				continue;
			shipTemplate = getWingmanShipTemplate(character);
			boarded.add(deviceIDs.get(i));
		}

		if (shipTemplate.isEmpty()) {
			names.add(device->getDisplayedName());
		} else {
			CompanionWingmanTask::Wingman wingman;
			wingman.name = device->getDisplayedName();
			wingman.shipTemplate = shipTemplate;
			wingmen.add(wingman);
		}
	}

	if (names.size() == 0 && wingmen.size() == 0)
		return;

	uint32 token;

	{
		Locker locker(&mutex);

		aboard.drop(owner->getObjectID());
		aboard.put(owner->getObjectID(), boarded);

		token = ++supportCounter;
		gunnerTokens.drop(owner->getObjectID());
		gunnerTokens.put(owner->getObjectID(), token);
	}

	if (wingmen.size() > 0) {
		Reference<CompanionWingmanTask*> wingTask = new CompanionWingmanTask(owner, wingmen, token);
		wingTask->start();
	}

	if (names.size() == 0)
		return;

	String who = names.get(0);

	for (int i = 1; i < names.size(); ++i)
		who += (i == names.size() - 1 ? " and " : ", ") + names.get(i);

	int turrets = 0;
	ManagedReference<SceneObject*> root = owner->getRootParent();

	if (root != nullptr && root->isShipObject()) {
		ShipObject* ship = root->asShipObject();

		for (int i = 0; i < 8; ++i) {
			if (ShipManager::instance()->getShipTurretData(ship->getShipChassisName(), i) != nullptr)
				++turrets;
		}
	}

	String verb = names.size() == 1 ? " comes" : " come";

	AccountCompanionManager::instance()->info(true) << owner->getFirstName() << ": " << who << " aboard, " << turrets << " turret(s)";

	if (turrets > 0)
		owner->sendSystemMessage(who + verb + " aboard and takes " + (turrets == 1 ? "the turret." : "the turrets."));
	else
		owner->sendSystemMessage(who + verb + " aboard. This ship has no turrets to man.");

	Reference<CompanionGunnerTask*> task = new CompanionGunnerTask(owner, names, token);
	task->start();
}

Vector<uint64> AccountCompanionManager::takeAboard(uint64 ownerID) {
	Locker locker(&mutex);

	Vector<uint64> ids;
	int index = aboard.find(ownerID);

	if (index >= 0) {
		ids = aboard.elementAt(index).getValue();
		aboard.drop(ownerID);
	}

	gunnerTokens.drop(ownerID); // stops the gunners

	return ids;
}

void AccountCompanionManager::addWingman(uint64 agentID, uint64 ownerID) {
	Locker locker(&mutex);

	wingmanOwners.drop(agentID);
	wingmanOwners.put(agentID, ownerID);
}

void AccountCompanionManager::removeWingman(uint64 agentID) {
	Locker locker(&mutex);

	wingmanOwners.drop(agentID);
}

uint64 AccountCompanionManager::getWingmanOwner(uint64 agentID) {
	Locker locker(&mutex);

	int index = wingmanOwners.find(agentID);

	return index >= 0 ? wingmanOwners.elementAt(index).getValue() : 0;
}

String AccountCompanionManager::getWingmanShipTemplate(CreatureObject* character) {
	Vector<String> skills;
	character->getSkillList()->getStringList(skills);

	int pilotSkills = 0;

	for (int i = 0; i < skills.size(); ++i) {
		if (skills.get(i).beginsWith("pilot_"))
			++pilotSkills;
	}

	if (pilotSkills == 0)
		return "";

	int tier = Math::clamp(1, 1 + pilotSkills / 4, 5);

	// The character's own ship, if it has one: player_xwing -> xwing
	String chassis = "z95";
	SceneObject* datapad = character->getSlottedObject("datapad");

	for (int i = 0; datapad != nullptr && i < datapad->getContainerObjectsSize(); ++i) {
		SceneObject* object = datapad->getContainerObject(i);

		if (object == nullptr || !object->isShipControlDevice())
			continue;

		ManagedReference<TangibleObject*> controlled = cast<ShipControlDevice*>(object)->getControlledObject();

		if (controlled == nullptr || !controlled->isShipObject())
			continue;

		String name = controlled->asShipObject()->getShipChassisName();

		if (name.beginsWith("player_"))
			name = name.subString(7);

		if (ShipAgentTemplateManager::instance()->getTemplate("account_companion_" + name + "_tier1") != nullptr) {
			chassis = name;
			break;
		}
	}

	return "account_companion_" + chassis + "_tier" + String::valueOf(tier);
}

bool AccountCompanionManager::isCurrentGunner(uint64 ownerID, uint32 token) {
	Locker locker(&mutex);

	int index = gunnerTokens.find(ownerID);

	return index >= 0 && gunnerTokens.elementAt(index).getValue() == token;
}

CompanionSettings AccountCompanionManager::getSettings(uint64 standInID) {
	Locker locker(&mutex);

	int index = settingsCache.find(standInID);

	if (index < 0)
		return CompanionSettings();

	return settingsCache.elementAt(index).getValue();
}

void AccountCompanionManager::cacheSettings(uint64 standInID, const CompanionSettings& settings) {
	Locker locker(&mutex);

	settingsCache.drop(standInID);
	settingsCache.put(standInID, settings);
}

// Party presets and personal preferences never redirect a current assignment.
void AccountCompanionManager::refreshPreferences(uint64 standInID, const CompanionSettings& settings) {
	Locker lock(&mutex);
	int index = settingsCache.find(standInID);
	if (index < 0)
		return;
	auto updated = settings;
	const auto& current = settingsCache.elementAt(index).getValue();
	updated.guardID = current.guardID;
	updated.patientID = current.patientID;
	settingsCache.drop(standInID);
	settingsCache.put(standInID, updated);
}

uint32 AccountCompanionManager::startSupport(uint64 standInID) {
	Locker locker(&mutex);

	uint32 token = ++supportCounter;

	supportTokens.drop(standInID);
	supportTokens.put(standInID, token);

	return token;
}

bool AccountCompanionManager::isCurrentSupport(uint64 standInID, uint32 token) {
	Locker locker(&mutex);

	int index = supportTokens.find(standInID);

	return index >= 0 && supportTokens.elementAt(index).getValue() == token;
}

CompanionAbilities AccountCompanionManager::getKit(uint64 standInID) {
	Locker locker(&mutex);

	int index = kits.find(standInID);

	if (index < 0)
		return CompanionAbilities();

	return kits.elementAt(index).getValue();
}

bool AccountCompanionManager::prepareStandIn(CreatureObject* owner, PetControlDevice* device, AiAgent* pet) {
	Reference<CreatureObject*> character = getCompanionCharacter(device);

	if (character == nullptr)
		return false;

	auto zoneServer = owner->getZoneServer();

	if (zoneServer == nullptr)
		return false;

	TryCompanionLock characterLock(character);
	if (!character->isLockedByCurrentThread())
		return false;

	auto ghost = owner->getPlayerObject();
	auto alt = character->getPlayerObject();
	if (ghost == nullptr || alt == nullptr || alt->getAccountID() != ghost->getAccountID() ||
			character->getZone() != nullptr || alt->isOnline() || getTaskEnd(character) != 0 ||
			device->getControlledObject() != pet || pet->getZone() != nullptr || ghost->hasActivePet(pet) ||
			!onAccountRoster(ghost->getAccountID(), zoneServer->getGalaxyID(), character->getObjectID()))
		return false;

	// Name and looks
	String name = character->getFirstName();
	pet->setCustomObjectName(name, false);

	String customization;
	character->getCustomizationString(customization);
	pet->setCustomizationString(customization);

	info(true) << name << ": stand-in body " << pet->getObjectTemplate()->getFullTemplateString()
		<< " for " << character->getObjectTemplate()->getFullTemplateString()
		<< ", customization " << customization.length() << " bytes";

	pet->setHeight(character->getHeight(), false);

	// Level, then the default weapon's damage scaled to it
	int level = zoneServer->getPlayerManager()->calculatePlayerLevel(character);

	if (level < 1)
		level = 1;

	pet->setLevel(level, false);
	pet->setWeaponStats();

	// The character's own health, action and mind pools
	for (int i = 0; i < 9; ++i) {
		int value = Math::max(character->getBaseHAM(i), character->getMaxHAM(i));

		if (value < 1)
			value = 1;

		pet->setBaseHAM(i, value, false);
		pet->setMaxHAM(i, value, false);
		pet->setHAM(i, value, false);
	}

	dressStandIn(character, pet);
	// New summon, new assignments. Redressing an active member keeps its orders.
	cacheSettings(pet->getObjectID(), readSettings(character, owner->getObjectID()));

	// Its own target tree (bin/scripts/ai/companion.lua): joins the group's fights like a player would.
	pet->setCustomAiMap(String("accountCompanion").hashCode());

	return true;
}

// A pending pet join can be delayed by the task queue. Poll only this
// incarnation, never issue a second invitation or change group membership.
static void checkCompanionGroup(Reference<CreatureObject*> owner, Reference<AiAgent*> pet, uint32 token, int remaining) {
	Core::getTaskManager()->scheduleTask([owner, pet, token, remaining]() {
		Locker lock(owner);
		auto ghost = owner->getPlayerObject();
		bool active = ghost != nullptr && ghost->isOnline() && ghost->hasActivePet(pet)
			&& owner->getZone() != nullptr && pet->getZone() == owner->getZone() && pet->getLinkedCreature() == owner;
		bool current = AccountCompanionManager::instance()->isCurrentSupport(pet->getObjectID(), token);
		if (!NamedCompanionParty::missedGroup(current, active, pet->isGrouped() && pet->getGroup() == owner->getGroup()))
			return;
		if (remaining > 1 && !pet->isGrouped()) {
			checkCompanionGroup(owner, pet, token, remaining - 1);
			return;
		}
		owner->sendSystemMessage(pet->getDisplayedName() + " is out but did not join your group.");
	}, "AccountCompanionGroupResult", 1000);
}

void AccountCompanionManager::onStandInSpawned(CreatureObject* owner, PetControlDevice* device, AiAgent* pet) {
	// A stored stand-in can be reused, including after travel. Orders are for this call only.
	pet->eraseBlackboard("companionRetreat");
	pet->eraseBlackboard("formationOffset");
	uint64 characterID = device->getCompanionCharacterID();

	const auto deviceID = device->getObjectID();
	const auto bodyID = pet->getObjectID();
	{
		Locker locker(&mutex);
		outDevices.publish(characterID, deviceID, bodyID);
	}

	owner->sendSystemMessage(pet->getDisplayedName() + " joins you.");

	// Support brain: heals, cures, revives with the character's own abilities and medicine, and
	// rests between fights. One per stand-in: an older one from an earlier call stops itself.
	const auto token = startSupport(pet->getObjectID());
	Reference<CompanionSupportTask*> support = new CompanionSupportTask(pet, owner, device, token);
	support->start();

	// Join the owner's group (or start one), the same way inviting your own pet works.
	Reference<CreatureObject*> ownerRef = owner;
	Reference<AiAgent*> petRef = pet;

	Core::getTaskManager()->scheduleTask([ownerRef, petRef, token] () {
		Locker locker(ownerRef);

		if (ownerRef->getZone() == nullptr || petRef->getZone() != ownerRef->getZone() || petRef->getLinkedCreature() != ownerRef ||
				!AccountCompanionManager::instance()->isCurrentSupport(petRef->getObjectID(), token))
			return;

		if (!petRef->isGrouped())
			GroupManager::instance()->inviteToGroup(ownerRef, petRef);
		checkCompanionGroup(ownerRef, petRef, token, 6);
	}, "AccountCompanionGroupInvite", 1000);
}

void AccountCompanionManager::onStandInDied(CreatureObject* owner, PetControlDevice* device, AiAgent* pet) {
	pet->updateCooldownTimer("call_cooldown", COMPANION_RECOVERY_SECONDS * 1000);

	if (owner == nullptr)
		return;

	owner->sendSystemMessage(pet->getDisplayedName() + " has fallen and goes home to recover. You can call them again in " + String::valueOf(COMPANION_RECOVERY_SECONDS) + " seconds.");

	Reference<PetControlDeviceStoreTask*> task = new PetControlDeviceStoreTask(device, owner, true);
	task->execute();
}

// ---------------------------------------------------------------------------
// Tasks
// ---------------------------------------------------------------------------

namespace {
	const String TASK_SCREENPLAY = "account_companion";

	const String TASK_HUNT = "hunt";
	const String TASK_SURVEY = "survey";

	// Radial entries on a companion device
	const int MENU_SEND = RadialOptions::SERVER_MENU1;
	const int MENU_STATUS = RadialOptions::SERVER_MENU2;
	const int MENU_RECALL = RadialOptions::SERVER_MENU3;
	const int MENU_ABILITIES = RadialOptions::SERVER_MENU4;
	const int MENU_GEAR = RadialOptions::SERVER_MENU5;
	const int MENU_BEHAVIOR = RadialOptions::SERVER_MENU6;
	const int MENU_ROSTER = RadialOptions::SERVER_MENU7;

	// Rows of one companion's window (the roster's rows are device object ids)
	enum PanelRow { PANEL_ROSTER = 1, PANEL_CALL, PANEL_STORE, PANEL_SEND, PANEL_STATUS, PANEL_RECALL, PANEL_BEHAVIOR, PANEL_GEAR, PANEL_ABILITIES, PANEL_REFRESH, PANEL_TRAINING };

	// Novice skill box -> profession name, for the roster. Elite professions are listed first.
	const char* const PROFESSIONS[][2] = {
		{ "combat_bountyhunter_novice", "Bounty Hunter" }, { "combat_commando_novice", "Commando" },
		{ "combat_smuggler_novice", "Smuggler" }, { "combat_rifleman_novice", "Rifleman" },
		{ "combat_pistol_novice", "Pistoleer" }, { "combat_carbine_novice", "Carbineer" },
		{ "combat_1hsword_novice", "Fencer" }, { "combat_2hsword_novice", "Swordsman" },
		{ "combat_polearm_novice", "Pikeman" }, { "combat_unarmed_novice", "Teras Kasi Artist" },
		{ "science_doctor_novice", "Doctor" }, { "science_combatmedic_novice", "Combat Medic" },
		{ "outdoors_squadleader_novice", "Squad Leader" }, { "outdoors_ranger_novice", "Ranger" },
		{ "outdoors_creaturehandler_novice", "Creature Handler" }, { "outdoors_bio_engineer_novice", "Bio-Engineer" },
		{ "social_musician_novice", "Musician" }, { "social_dancer_novice", "Dancer" },
		{ "social_imagedesigner_novice", "Image Designer" }, { "social_politician_novice", "Politician" },
		{ "crafting_architect_novice", "Architect" }, { "crafting_armorsmith_novice", "Armorsmith" },
		{ "crafting_weaponsmith_novice", "Weaponsmith" }, { "crafting_tailor_novice", "Tailor" },
		{ "crafting_chef_novice", "Chef" }, { "crafting_droidengineer_novice", "Droid Engineer" },
		{ "crafting_merchant_novice", "Merchant" }, { "crafting_shipwright_novice", "Shipwright" },
		{ "pilot_rebel_navy_novice", "Rebel Pilot" }, { "pilot_imperial_navy_novice", "Imperial Pilot" },
		{ "pilot_neutral_novice", "Freelance Pilot" }, { "force_sensitive_novice", "Force Sensitive" },
		{ "combat_brawler_novice", "Brawler" }, { "combat_marksman_novice", "Marksman" },
		{ "science_medic_novice", "Medic" }, { "outdoors_scout_novice", "Scout" },
		{ "crafting_artisan_novice", "Artisan" }, { "social_entertainer_novice", "Entertainer" },
	};

	// Rows of the Behavior window
	enum BehaviorRow { ROW_FIGHT = 1, ROW_TANK, ROW_SPECIALS, ROW_HEAL, ROW_REST, ROW_LEASH, ROW_LOOT, ROW_GATHER,
		ROW_THRESHOLD, ROW_ROLE, ROW_PRIORITY, ROW_CONTROL, ROW_WOUNDS, ROW_STYLE, ROW_RESERVE, ROW_RESTOCK, ROW_BUFF };
	const char* const BUFF_NAMES[] = { "Health", "Strength", "Constitution", "Action", "Quickness", "Stamina" };
	constexpr int BUFF_COUNT = sizeof(BUFF_NAMES) / sizeof(BUFF_NAMES[0]);
	// Device IDs are world objects. These small values are local menu actions.
	enum DashboardRow { DASH_OPEN = 1, DASH_MANAGE, DASH_REFRESH, DASH_ROSTER, DASH_HOLD, DASH_RETREAT, DASH_REGROUP };

	// Rows of the gear window that aren't items
	const uint64 GEAR_GIVE = 1;
	const uint64 GEAR_WEAR = 1;
	const uint64 GEAR_TAKE = 2;

	const int TASK_LENGTHS[] = { 30, 60, 120, 240, 480 };

	struct SurveyClass {
		int type;
		const char* name;
	};

	const SurveyClass SURVEY_CLASSES[] = {
		{ SurveyTool::MINERAL, "Mineral" },
		{ SurveyTool::CHEMICAL, "Chemical" },
		{ SurveyTool::FLORA, "Flora" },
		{ SurveyTool::GAS, "Gas" },
		{ SurveyTool::WATER, "Water" },
	};

	// What a hunt brings back, by resource type prefix
	const char* HUNT_RESOURCES[] = { "meat_", "hide_", "bone_" };

	int64 now() {
		return (int64)time(nullptr);
	}

	String formatDuration(int64 seconds) {
		if (seconds < 60)
			return "less than a minute";

		int64 minutes = (seconds + 59) / 60;

		if (minutes < 60)
			return String::valueOf((int)minutes) + (minutes == 1 ? " minute" : " minutes");

		int64 hours = minutes / 60;
		int64 rest = minutes % 60;

		String result = String::valueOf((int)hours) + (hours == 1 ? " hour" : " hours");

		if (rest > 0)
			result += " " + String::valueOf((int)rest) + (rest == 1 ? " minute" : " minutes");

		return result;
	}

	String planetName(const String& zoneName) {
		String name = StringIdManager::instance()->getStringId("@planet_n:" + zoneName).toString();
		return name.isEmpty() ? zoneName : name;
	}

	String xpName(const String& xpType) {
		String name = StringIdManager::instance()->getStringId("@exp_n:" + xpType).toString();
		return name.isEmpty() ? xpType : name;
	}

	String getTaskValue(PlayerObject* ghost, const String& key) {
		return ghost->getScreenPlayData(TASK_SCREENPLAY, key);
	}

	int64 getTaskNumber(PlayerObject* ghost, const String& key) {
		String value = getTaskValue(ghost, key);
		return value.isEmpty() ? 0 : Long::valueOf(value);
	}
}

int64 AccountCompanionManager::getTaskEnd(CreatureObject* character) {
	auto ghost = character != nullptr ? character->getPlayerObject() : nullptr;

	if (ghost == nullptr)
		return 0;

	// Unlocked UI checks are advisory. Restore under the character lock at
	// login and again before any operation that needs an idle character.
	if (character->isLockedByCurrentThread() && (getTaskNumber(ghost, "task_end") == 0 ||
			(getTaskNumber(ghost, "task_seq") && getTaskNumber(ghost, "task_seq") <= getTaskNumber(ghost, "task_paid")))) {
		try {
			CompanionTasks::Journal(character).restore();
		} catch (...) {
			error() << "Cannot read companion task journal for " << character->getObjectID();
			return -1; // keep the character reserved until the journal can be read
		}
	}
	return getTaskNumber(ghost, "task_end");
}

String AccountCompanionManager::describeTask(CreatureObject* character) {
	auto ghost = character->getPlayerObject();

	if (ghost == nullptr)
		return "";

	String kind = getTaskValue(ghost, "task");
	String planet = planetName(getTaskValue(ghost, "task_zone"));

	if (kind == TASK_HUNT)
		return "hunting on " + planet;

	if (kind == TASK_SURVEY)
		return "surveying for " + getTaskValue(ghost, "task_spawn") + " on " + planet;

	if (auto mission = CompanionCrew::mission(kind))
		return String(mission->title) + " on " + planet;

	return "on a task";
}

namespace {
	String pendingTaskMessage(CreatureObject* character) {
		return character->getFirstName() + "'s task is still pending. Please try again.";
	}
}

String AccountCompanionManager::getPlayRefusal(CreatureObject* character) {
	if (!isEnabled())
		return "";

	if (CompanionSummon::inProgress(character->getObjectID()) || isCompanionOut(character->getObjectID()))
		return character->getFirstName() + " is out as a companion right now. Store them from your other character's datapad first.";

	auto ghost = character->getPlayerObject();
	while (int64 end = getTaskEnd(character)) {
		if (now() < end && getTaskValue(ghost, "task_progress").isEmpty())
			return character->getFirstName() + " is away " + describeTask(character) + " and will be back in " + formatDuration(end - now()) + ".";
		auto report = finishTask(character, false);
		if (!report)
			return pendingTaskMessage(character);
		notifyOwner(getTaskNumber(ghost, "last_owner"), *report);
	}

	return "";
}

PetControlDevice* AccountCompanionManager::getOwnedDevice(CreatureObject* owner, uint64 deviceID) {
	auto zoneServer = owner->getZoneServer();

	if (zoneServer == nullptr)
		return nullptr;

	ManagedReference<SceneObject*> object = zoneServer->getObject(deviceID);

	if (object == nullptr || !object->isPetControlDevice())
		return nullptr;

	PetControlDevice* device = object.castTo<PetControlDevice*>();

	if (device == nullptr || !device->isAccountCompanion())
		return nullptr;

	SceneObject* datapad = owner->getSlottedObject("datapad");

	if (datapad == nullptr || device->getParent().get() != datapad)
		return nullptr;

	return device;
}

void AccountCompanionManager::fillCompanionMenu(CreatureObject* owner, PetControlDevice* device, ObjectMenuResponse* menuResponse) {
	if (!isEnabled())
		return;

	Reference<CreatureObject*> character = getCompanionCharacter(device);

	if (character == nullptr)
		return;

	if (getTaskEnd(character) == 0) {
		if (device->getStatus() != 1)
			menuResponse->addRadialMenuItem(MENU_SEND, 3, "Send on a task");

		menuResponse->addRadialMenuItem(MENU_STATUS, 3, "Last task report");
	} else {
		menuResponse->addRadialMenuItem(MENU_STATUS, 3, "Task status");
		menuResponse->addRadialMenuItem(MENU_RECALL, 3, "Call back early");
	}

	menuResponse->addRadialMenuItem(MENU_ROSTER, 3, "All companions");
	menuResponse->addRadialMenuItem(MENU_BEHAVIOR, 3, "Behavior");
	menuResponse->addRadialMenuItem(MENU_GEAR, 3, "Gear and inventory");
	menuResponse->addRadialMenuItem(MENU_ABILITIES, 3, "Abilities");
}

bool AccountCompanionManager::handleCompanionMenu(CreatureObject* owner, PetControlDevice* device, int selectedID) {
	if (selectedID != MENU_SEND && selectedID != MENU_STATUS && selectedID != MENU_RECALL && selectedID != MENU_ABILITIES && selectedID != MENU_GEAR && selectedID != MENU_BEHAVIOR && selectedID != MENU_ROSTER)
		return false;

	if (!isEnabled()) {
		owner->sendSystemMessage("Account companions are turned off on this server.");
		return true;
	}

	takePanelReturn(owner);

	if (selectedID == MENU_ROSTER) {
		showRoster(owner);
	} else if (selectedID == MENU_BEHAVIOR) {
		showBehavior(owner, device);
	} else if (selectedID == MENU_GEAR) {
		showGear(owner, device);
	} else if (selectedID == MENU_ABILITIES) {
		showAbilities(owner, device);
	} else if (selectedID == MENU_SEND) {
		sendTaskKindMenu(owner, device);
	} else if (selectedID == MENU_STATUS) {
		showTaskStatus(owner, device);
	} else {
		Reference<CreatureObject*> character = getCompanionCharacter(device);

		if (character == nullptr)
			return true;

		Locker clock(character, owner);

		if (getTaskEnd(character) == 0) {
			owner->sendSystemMessage(character->getFirstName() + " is not on a task.");
			return true;
		}

		bool ended = now() >= getTaskEnd(character);
		auto report = finishTask(character, !ended);

		owner->sendSystemMessage(report ? *report : pendingTaskMessage(character));
	}

	return true;
}

void AccountCompanionManager::showTaskStatus(CreatureObject* owner, PetControlDevice* device) {
	Reference<CreatureObject*> character = getCompanionCharacter(device);

	if (character == nullptr)
		return;

	Locker clock(character, owner);

	auto ghost = character->getPlayerObject();

	if (ghost == nullptr)
		return;

	int64 end = getTaskEnd(character);

	if (end != 0 && now() < end && getTaskValue(ghost, "task_progress").isEmpty()) {
		owner->sendSystemMessage(character->getFirstName() + " is away " + describeTask(character) + " and will be back in " + formatDuration(end - now()) + ".");
		return;
	}

	if (end != 0) {
		auto report = finishTask(character, false);
		owner->sendSystemMessage(report ? *report : pendingTaskMessage(character));
		return;
	}

	String report = getTaskValue(ghost, "last_report");
	owner->sendSystemMessage(report.isEmpty() ? character->getFirstName() + " has not been on a task yet." : report);
}

// ---------------------------------------------------------------------------
// Companion window (step 3): the roster and one companion's actions
// ---------------------------------------------------------------------------

static String onOff(bool value) {
	return value ? "On" : "Off";
}

String AccountCompanionManager::describeProfessions(CreatureObject* character) {
	StringBuffer out;
	int found = 0;
	auto skills = character->getSkillList();

	for (const auto& entry : PROFESSIONS) {
		if (found >= 3)
			break;

		if (skills == nullptr || !skills->containsSkill(entry[0]))
			continue;

		out << (found > 0 ? ", " : "") << entry[1];
		++found;
	}

	return found > 0 ? out.toString() : String("no professions");
}

String AccountCompanionManager::describeStatus(CreatureObject* owner, PetControlDevice* device, CreatureObject* character, bool full) {
	String name = character->getFirstName();
	ManagedReference<AiAgent*> standIn = device->getControlledObject() != nullptr ? device->getControlledObject()->asAiAgent() : nullptr;

	int64 end = 0;
	String task;

	{
		Locker clock(character, owner);
		end = getTaskEnd(character);

		if (end != 0)
			task = describeTask(character);
	}

	if (end != 0 && now() < end)
		return full ? name + " is away " + task + " and will be back in " + formatDuration(end - now()) + "." : "Away " + task + ", back in " + formatDuration(end - now());

	if (end != 0)
		return full ? name + " is back from " + task + ". Pick Task report to collect what they brought." : "Back from " + task + " (report waiting)";

	if (device->getStatus() == 1 && standIn != nullptr) {
		CompanionSettings settings = getSettings(standIn->getObjectID());
		int health = standIn->getMaxHAM(CreatureAttribute::HEALTH) > 0 ? standIn->getHAM(CreatureAttribute::HEALTH) * 100 / standIn->getMaxHAM(CreatureAttribute::HEALTH) : 0;

		if (!full)
			return "Out with you: " + String::valueOf(health) + "% health, " + CompanionSettings::getFightName(settings.fight);

		int action = standIn->getMaxHAM(CreatureAttribute::ACTION) > 0 ? standIn->getHAM(CreatureAttribute::ACTION) * 100 / standIn->getMaxHAM(CreatureAttribute::ACTION) : 0;
		int mind = standIn->getMaxHAM(CreatureAttribute::MIND) > 0 ? standIn->getHAM(CreatureAttribute::MIND) * 100 / standIn->getMaxHAM(CreatureAttribute::MIND) : 0;

		return name + " is out with you. Health " + String::valueOf(health) + "%, action " + String::valueOf(action) + "%, mind " + String::valueOf(mind) +
			"%. Fighting: " + CompanionSettings::getFightName(settings.fight) + ". Looting: " + onOff(settings.loot) + ".";
	}

	if (owner->getZone() != nullptr && owner->getZone()->isSpaceZone() && device->getStatus() == 1)
		return full ? name + " is with you in space." : "With you in space";

	if (standIn != nullptr && !standIn->checkCooldownRecovery("call_cooldown"))
		return full ? name + " fell and is recovering; they can be called again shortly." : "Recovering after a fall";

	return full ? name + " is in your datapad, ready to call." : "In the datapad";
}

Vector<ManagedReference<PetControlDevice*> > AccountCompanionManager::getCompanionDevices(CreatureObject* owner) {
	Vector<ManagedReference<PetControlDevice*> > devices;
	SceneObject* datapad = owner->getSlottedObject("datapad");

	if (datapad == nullptr)
		return devices;

	for (int i = 0; i < datapad->getContainerObjectsSize(); ++i) {
		ManagedReference<SceneObject*> object = datapad->getContainerObject(i);

		if (object == nullptr || !object->isPetControlDevice())
			continue;

		PetControlDevice* device = object.castTo<PetControlDevice*>();

		if (device != nullptr && device->isAccountCompanion())
			devices.add(device);
	}

	return devices;
}

PetControlDevice* AccountCompanionManager::findCompanion(CreatureObject* owner, const String& name) {
	String wanted = name.trim().toLowerCase();
	Vector<ManagedReference<PetControlDevice*> > devices = getCompanionDevices(owner);
	Vector<ManagedReference<PetControlDevice*> > matches;
	StringBuffer names;

	for (int i = 0; i < devices.size(); ++i) {
		Reference<CreatureObject*> character = getCompanionCharacter(devices.get(i));

		if (character == nullptr)
			continue;

		String first = character->getFirstName().toLowerCase();

		if (first == wanted)
			return devices.get(i);

		if (first.beginsWith(wanted)) {
			names << (matches.size() > 0 ? ", " : "") << character->getFirstName();
			matches.add(devices.get(i));
		}
	}

	if (matches.size() == 1)
		return matches.get(0);

	if (matches.size() == 0)
		owner->sendSystemMessage("No companion is called \"" + name + "\". /companion status lists them.");
	else
		owner->sendSystemMessage("\"" + name + "\" could be " + names.toString() + ". Type more of the name.");

	return nullptr;
}

bool AccountCompanionManager::callOrStore(CreatureObject* owner, PetControlDevice* device, bool call) {
	if ((device->getStatus() == 1) == call)
		return false;

	// The datapad's own Call (radial 44) or Store (59): the same checks as clicking the device
	Locker clocker(device, owner);
	device->handleObjectMenuSelect(owner, call ? 44 : 59);

	return true;
}

void AccountCompanionManager::setPanelReturn(CreatureObject* owner, PetControlDevice* device) {
	Locker locker(&mutex);
	panelReturns.put(owner->getObjectID(), device->getObjectID());
}

uint64 AccountCompanionManager::takePanelReturn(CreatureObject* owner) {
	Locker locker(&mutex);
	uint64 deviceID = panelReturns.contains(owner->getObjectID()) ? panelReturns.get(owner->getObjectID()) : 0;
	panelReturns.drop(owner->getObjectID());

	return deviceID;
}

void AccountCompanionManager::handleSuiClosed(CreatureObject* owner, uint64 deviceID, int stage) {
	if (!isEnabled() || stage == STAGE_ROSTER || stage == STAGE_PANEL || stage == STAGE_DASHBOARD)
		return;

	uint64 returnTo = takePanelReturn(owner);

	if (returnTo == 0)
		return;

	ManagedReference<PetControlDevice*> device = getOwnedDevice(owner, returnTo);

	if (device != nullptr)
		showPanel(owner, device);
}

static bool isActiveCompanion(CreatureObject* owner, PetControlDevice* device, TangibleObject* body) {
	auto ghost = owner->getPlayerObject();
	if (ghost == nullptr || body == nullptr || !body->isAiAgent() || device->getControlledObject() != body ||
			device->getStatus() != 1 || owner->getZone() == nullptr || body->getZone() != owner->getZone())
		return false;
	auto pet = body->asAiAgent();
	return ghost->hasActivePet(pet) && pet->getLinkedCreature() == owner && pet->getControlDevice().get() == device;
}

// Only a live datapad device and an account roster entry can authorize a call.
// Saved names are for display only. In particular, never substitute a reused name.
class AccountCompanionManager::PartyRecall : public Task {
	ManagedReference<CreatureObject*> owner;
	Reference<PlayerObject*> ghost;
	Reference<ZoneClientSession*> session;
	Reference<Zone*> zone;
	uint32 account;
	int galaxy;
	NamedCompanionParty party;
	size_t index = 0;

	Reference<CallPetTask*> waiting;
	ManagedReference<PetControlDevice*> callingDevice;
	ManagedReference<TangibleObject*> callingPet;

	bool current() const {
		auto server = owner->getZoneServer();
		return owner->getPendingTask("party_recall").get() == this && session != nullptr &&
			owner->getClient() == session && owner->getPlayerObject() == ghost && ghost->isOnline() &&
			!ghost->isLoggingOut() && owner->getZone() == zone && ghost->getAccountID() == account &&
			server != nullptr && server->getGalaxyID() == galaxy;
	}

	void clearCall() {
		if (waiting != nullptr && owner->getPendingTask("call_pet").get() == waiting.get())
			callingDevice->cancelSpawnObject(owner);
		waiting = nullptr;
		callingDevice = nullptr;
		callingPet = nullptr;
	}

	bool matches(AccountCompanionManager* manager, PetControlDevice* device, TangibleObject* pet) const {
		return device->getCompanionCharacterID() == party.members[index].id &&
			device->getControlledObject() == pet && manager->getOwnedDevice(owner, device->getObjectID()) == device;
	}

	bool restore(AccountCompanionManager* manager, PetControlDevice* device, TangibleObject* pet, CreatureObject* character, const CompanionSettings& s) {
		Locker lock(character, owner);
		auto alt = character->getPlayerObject();
		bool active = matches(manager, device, pet) && isActiveCompanion(owner, device, pet);
		if (alt == nullptr || !NamedCompanionParty::canRestore(current(), active, character->getZone() != nullptr,
				alt->isOnline(), alt->getAccountID() == account))
			return false;

		alt->setScreenPlayData(TASK_SCREENPLAY, "set_fight", CompanionSettings::getFightKey(s.fight));
		alt->setScreenPlayData(TASK_SCREENPLAY, "set_leash", String::valueOf(s.leash));
		auto toggle = [&](const String& key, bool value) {
			alt->setScreenPlayData(TASK_SCREENPLAY, key, value ? "on" : "off");
		};
		toggle("set_tank", s.tank);
		toggle("set_specials", s.specials);
		toggle("set_heal", s.heal);
		toggle("set_rest", s.rest);
		toggle("set_loot", s.loot);
		toggle("set_gather", s.gather);
		if (party.hasRoleSettings) {
			alt->setScreenPlayData(TASK_SCREENPLAY, "set_role", String::valueOf(s.role));
			alt->setScreenPlayData(TASK_SCREENPLAY, "set_priority", String::valueOf(s.priority));
			toggle("set_control", s.crowdControl);
		}
		// Old parties have no specialization. Wounds and buffs always use the
		// character's current opt-ins rather than a snapshot of spending choices.
		manager->refreshPreferences(pet->getObjectID(), manager->readSettings(character, owner->getObjectID()));
		owner->sendSystemMessage("Restored " + character->getFirstName() + ": " + CompanionSettings::getFightName(s.fight)
			+ ", tank " + onOff(s.tank) + ", heal " + onOff(s.heal) + ".");
		return true;
	}

	void reschedule(int delay) {
		if (owner->getPendingTask("party_recall").get() != this)
			return;
		owner->removePendingTask("party_recall");
		owner->addPendingTask("party_recall", this, delay);
	}

	// Return true only while this member still owns an outdoor timer.
	bool process(AccountCompanionManager* manager, bool listed) {
		const auto& m = party.members[index];
		auto skip = [&](const String& reason) {
			owner->sendSystemMessage("Skipped " + m.name + ": " + reason);
			return false;
		};

		ManagedReference<PetControlDevice*> device;
		auto devices = manager->getCompanionDevices(owner);
		for (int i = 0; i < devices.size(); ++i) {
			if (devices.get(i)->getCompanionCharacterID() == m.id)
				device = devices.get(i);
		}

		Reference<CreatureObject*> character = manager->getCompanionCharacter(device);
		if (!listed || character == nullptr || character == owner || character->getObjectID() != m.id)
			return skip("character unavailable.");

		ManagedReference<TangibleObject*> pet = device->getControlledObject();
		if (pet == nullptr || !pet->isAiAgent())
			return skip("stand-in unavailable.");

		Locker petLock(pet, owner);
		Locker deviceLock(device);
		if (!current() || !matches(manager, device, pet))
			return skip("stand-in unavailable.");

		auto alt = character->getPlayerObject();
		if (alt == nullptr || alt->getAccountID() != account)
			return skip("character unavailable.");
		if (character->getZone() != nullptr || alt->isOnline())
			return skip("character is logged in or logging out.");

		const bool delayed = waiting != nullptr;
		if (delayed && (device != callingDevice || pet != callingPet || device->getStatus() == 1 ||
				owner->getPendingTask("call_pet").get() != waiting.get() || !waiting->isReady()))
			return skip("call interrupted.");

		if (device->getStatus() != 1) {
			auto group = owner->getGroup();
			if (group != nullptr && !NamedCompanionParty::roomForCall(group->getGroupSize()))
				return skip("group is full.");
			if (delayed) {
				clearCall();
				if (owner->isInCombat() || owner->isDead() || owner->isIncapacitated() || owner->isRidingMount())
					return skip("call interrupted.");
				device->spawnObject(owner);
			} else {
				if (owner->containsPendingTask("call_pet"))
					return skip("another pet call is pending.");
				device->callObject(owner);
				auto task = owner->getPendingTask("call_pet");
				auto call = dynamic_cast<CallPetTask*>(task.get());
				if (call != nullptr && call->bindParty(device)) {
					waiting = call;
					callingDevice = device;
					callingPet = pet;
					return true;
				}
			}
			if (device->getStatus() != 1)
				return skip("could not call this companion.");
		}
		// Restore cross-locks the alt against the owner and rechecks the
		// association. Do not retain either subordinate lock across that wait.
		deviceLock.release();
		petLock.release();
		if (!restore(manager, device, pet, character, m.settings))
			return skip("stand-in unavailable.");
		return false;
	}

public:
	PartyRecall(CreatureObject* player, const NamedCompanionParty& saved)
		: owner(player), ghost(player->getPlayerObject()), session(player->getClient()), zone(player->getZone()),
		  account(ghost->getAccountID()), galaxy(player->getZoneServer()->getGalaxyID()), party(saved) {}

	void cancelRecall() {
		clearCall();
		if (owner->getPendingTask("party_recall").get() == this)
			owner->removePendingTask("party_recall");
	}

	void run() override {
		auto manager = AccountCompanionManager::instance();
		{
			Locker lock(owner);
			if (!current() || !manager->isEnabled())
				return cancelRecall();
			if (waiting != nullptr && owner->getPendingTask("call_pet").get() == waiting.get() && !waiting->isReady())
				return reschedule(1000);
		}

		// SQL can block. Revalidate the exact session and call after reacquiring
		// the player, including on the tick that actually spawns the stand-in.
		bool listed = manager->onAccountRoster(account, galaxy, party.members[index].id);
		Locker lock(owner);
		if (!current() || !manager->isEnabled())
			return cancelRecall();
		bool pending;
		try {
			pending = process(manager, listed);
		} catch (...) {
			// A failed spawn must not strand this recall in the owner's
			// pending tasks after the spawn guard has unwound.
			cancelRecall();
			throw;
		}
		if (!current())
			return cancelRecall();
		if (pending)
			return reschedule(1000);
		clearCall();
		if (++index < party.members.size())
			return reschedule(1500);
		cancelRecall();
		owner->sendSystemMessage("Finished recalling " + party.name + ".");
	}
};

void AccountCompanionManager::cancelPartyRecall(CreatureObject* owner) {
	auto task = owner->getPendingTask("party_recall");
	auto recall = dynamic_cast<PartyRecall*>(task.get());
	if (recall != nullptr)
		recall->cancelRecall();
}

bool AccountCompanionManager::onAccountRoster(uint32 accountID, int galaxyID, uint64 id) {
	try {
		StringBuffer where;
		where << " WHERE account_id = " << accountID
			<< " AND galaxy_id = " << galaxyID << " AND character_oid = " << id;
		StringBuffer query;
		query << "SELECT 1 FROM characters" << where.toString() << " AND " << CompanionRoster::liveRow("characters")
			<< " UNION SELECT 1 FROM characters_dirty" << where.toString() << " AND " << CompanionRoster::liveRow("characters_dirty");
		UniqueReference<ResultSet*> result(ServerDatabase::instance()->executeQuery(query));
		return result != nullptr && result->next();
	} catch (const Exception& e) {
		error() << "party roster lookup failed: " << e.getMessage();
		return false;
	}
}

void AccountCompanionManager::handleParty(CreatureObject* owner, const String& args) {
	auto ghost = owner->getPlayerObject();
	if (ghost == nullptr || owner->getZone() == nullptr || owner->getZoneServer() == nullptr)
		return;

	int space = args.indexOf(" ");
	String action = (space < 0 ? args : args.subString(0, space)).toLowerCase();
	String name = space < 0 ? String("") : args.subString(space + 1).trim();
	bool saving = action == "save";
	if ((action != "list" && action != "recall" && action != "delete" && !saving) ||
			((saving || action == "delete" || !name.isEmpty()) && !NamedCompanionParty::validName(name))) {
		owner->sendSystemMessage("/companion party save <name>, list [name], recall [name], delete <name>. "
			"Up to 5 parties. Reuse a name to update it. Names take 1-24 letters, digits, _ or -.");
		return;
	}

	// Slot one is the original save. Each party remains a single, independent
	// value, so no migration or separately persisted name index is needed.
	String key, emptyKey;
	int saved = 0;
	NamedCompanionParty party;
	for (int slot = 1; slot <= 5; ++slot) {
		String slotKey = "party_v1";
		if (slot > 1)
			slotKey += "_" + String::valueOf(slot);
		String data = ghost->getScreenPlayData(TASK_SCREENPLAY, slotKey);
		if (data.isEmpty()) {
			if (emptyKey.isEmpty())
				emptyKey = slotKey;
			continue;
		}

		NamedCompanionParty candidate;
		if (!candidate.decode(data)) {
			owner->sendSystemMessage("Could not read companion party slot " + String::valueOf(slot) + ". Its save was preserved.");
			continue;
		}
		++saved;
		if (!name.isEmpty() && name.toLowerCase() != candidate.name.toLowerCase())
			continue;
		key = slotKey;
		if (action == "list") {
			owner->sendSystemMessage("Saved party " + candidate.name + ":");
			for (const auto& m : candidate.members)
				owner->sendSystemMessage(m.name + ": " + CompanionSettings::getFightName(m.settings.fight)
					+ ", tank " + onOff(m.settings.tank) + ", heal " + onOff(m.settings.heal) + ".");
		} else if (!saving) {
			party = candidate;
		}
	}

	if (saving) {
		if (key.isEmpty())
			key = emptyKey;
		if (key.isEmpty()) {
			owner->sendSystemMessage("All 5 party slots are in use. Update an existing name or delete a party first.");
			return;
		}
		party.name = name;
		auto devices = getCompanionDevices(owner);
		for (int i = 0; i < devices.size(); ++i) {
			auto device = devices.get(i);
			if (device->getStatus() != 1)
				continue;
			auto character = getCompanionCharacter(device);
			if (character == nullptr || character == owner) {
				owner->sendSystemMessage("Invalid companion. Your saved party is unchanged.");
				return;
			}
			TryCompanionLock lock(character);
			auto alt = character->getPlayerObject();
			ManagedReference<TangibleObject*> body = device->getControlledObject();
			if (!character->isLockedByCurrentThread() || alt == nullptr || alt->getAccountID() != ghost->getAccountID() ||
					!isActiveCompanion(owner, device, body) ||
					getOwnedDevice(owner, device->getObjectID()) != device || device->getCompanionCharacterID() != character->getObjectID()) {
				owner->sendSystemMessage("Invalid companion. Your saved party is unchanged.");
				return;
			}
			party.members.push_back({character->getObjectID(), character->getFirstName(), readSettings(character)});
		}
		if (party.members.empty() || party.members.size() > 10) {
			owner->sendSystemMessage("Call 1 to 10 companions before saving a party.");
			return;
		}
		String candidate;
		if (!party.encodeForSave(candidate)) {
			owner->sendSystemMessage("Duplicate or invalid companion. Your saved party is unchanged.");
			return;
		}
		ghost->setScreenPlayData(TASK_SCREENPLAY, key, candidate);
		owner->sendSystemMessage("Saved party " + name + " with " + String::valueOf((int)party.members.size())
			+ (party.members.size() == 1 ? " companion." : " companions."));
		return;
	}

	if (!saved) {
		owner->sendSystemMessage("No saved companion party.");
	} else if (key.isEmpty()) {
		owner->sendSystemMessage("No saved party named " + name + ". Use /companion party list.");
	} else if (action == "list") {
		return;
	} else if (name.isEmpty() && saved > 1) {
		owner->sendSystemMessage("Choose a party by name. Use /companion party list, then /companion party recall <name>.");
	} else if (action == "delete") {
		ghost->deleteScreenPlayData(TASK_SCREENPLAY, key);
		owner->sendSystemMessage("Deleted party " + party.name + ".");
	} else if (owner->getPendingTask("party_recall") != nullptr) {
		owner->sendSystemMessage("Party recall already in progress.");
	} else {
		owner->addPendingTask("party_recall", new PartyRecall(owner, party), 1200);
		owner->sendSystemMessage("Recalling " + party.name + ".");
	}
}

namespace {
	// Keep formation independent of combat stance. The ordinary pet follow code rotates
	// these local offsets with the owner and uses normal pathfinding.
	void setCompanionFormation(AiAgent* pet, const String& shape, int slot) {
		if (shape == "off") {
			pet->eraseBlackboard("formationOffset");
			return;
		}

		Vector3 offset;
		if (shape == "column") {
			offset.setY(-3.f * (slot + 1));
		} else {
			float distance = 3.f * (slot / 2 + 1);
			offset.setX(slot % 2 == 0 ? distance : -distance);
			offset.setY(-distance);
		}
		pet->writeBlackboard("formationOffset", offset);
	}

	String describeGroundOrder(CreatureObject* owner, AiAgent* pet, PetControlDevice* device) {
		String order = "Follow";
		String focus;
		uint32 command = device->getLastCommand();
		if (command == PetManager::STAY)
			order = "Hold";
		else if (command == PetManager::FOLLOW && pet->peekBlackboard("companionRetreat"))
			order = "Retreat";
		else if (command == PetManager::ATTACK) {
			auto target = device->getLastCommandTarget().get();
			if (target != nullptr && target != owner && target->isCreatureObject() && !target->asCreatureObject()->isDead()) {
				order = "Focus";
				focus = " | Target " + target->getDisplayedName();
			}
		}

		String line = pet->getDisplayedName() + " - " + order + " (" + String::valueOf((int)round(pet->getDistanceTo(owner))) + " m)";
		if (pet->peekBlackboard("formationOffset"))
			line += pet->readBlackboard("formationOffset").get<Vector3>().getX() == 0.f ? " column" : " wedge";
		return line + focus;
	}

	// Mirror the player-side checks of PetAttackCommand. The companion tree still
	// checks attackability and the individual leash each time it chooses a target.
	bool validFocus(CreatureObject* owner, CreatureObject* enemy) {
		if (!enemy || enemy == owner || enemy->getZone() != owner->getZone() ||
				enemy->isDead() || enemy->isIncapacitated() || owner->isSwimming() ||
				!enemy->isInRange(owner, 64.f) || (owner->isGrouped() && enemy->getGroup() == owner->getGroup()) ||
				(enemy->isPet() && enemy->getLinkedCreature().get() == owner) || !enemy->isAttackableBy(owner))
			return false;

		auto controller = owner->getZoneServer()->getObjectController();
		auto command = controller != nullptr ? controller->getQueueCommand("companion") : nullptr;
		return command != nullptr && command->playerEntryCheck(owner, enemy) && CollisionManager::checkLineOfSight(owner, enemy);
	}

	String assignedName(CreatureObject* owner, uint64 id);

	void orderGroundParty(CreatureObject* owner, const Vector<ManagedReference<PetControlDevice*> >& devices,
			const String& verb, const String& option, uint64 targetID, bool individual = false, const String& expectedToken = "") {
		if (!owner->getZone() || owner->getZone()->isSpaceZone() || !owner->getZoneServer())
			return;
		if (verb == "formation" && option != "wedge" && option != "column" && option != "off") {
			owner->sendSystemMessage("Use /companion formation wedge|column|off for the whole party.");
			return;
		}

		const String invalidFocus = "Select an attackable enemy within your companions' range and in sight.";
		ManagedReference<CreatureObject*> enemy;
		if (verb == "focus") {
			uint64 id = targetID != 0 ? targetID : owner->getTargetID();
			if (id != 0)
				enemy = owner->getZoneServer()->getObject(id).castTo<CreatureObject*>();
			if (!validFocus(owner, enemy)) {
				owner->sendSystemMessage(invalidFocus);
				return;
			}
		}

		int active = 0, applied = 0;
		for (int i = 0; i < devices.size(); ++i) {
			auto device = devices.get(i);
			ManagedReference<TangibleObject*> body = device->getControlledObject();
			if (!isActiveCompanion(owner, device, body))
				continue;

			auto pet = body->asAiAgent();
			Locker petLock(pet, owner);
			Locker deviceLock(device);
			if (!device->isAccountCompanion() || !device->isASubChildOf(owner) || !isActiveCompanion(owner, device, body) ||
					pet->isDead() || pet->isIncapacitated() || pet->hasRidingCreature())
				continue;
			// A dashboard can outlive a store and recall of this same device.
			if (!expectedToken.isEmpty() && !AccountCompanionManager::instance()->isCurrentSupport(pet->getObjectID(), Long::valueOf(expectedToken))) {
				owner->sendSystemMessage("That companion was called again. Choose an order from the refreshed dashboard.");
				return;
			}
			++active;
			if (verb == "roles") {
				auto manager = AccountCompanionManager::instance();
				auto settings = manager->getSettings(pet->getObjectID());
				auto kit = manager->getKit(pet->getObjectID());
				auto primary = pet->getPrimaryWeapon();
				int effective = CompanionCombat::effectiveRole(settings, kit, primary != nullptr && primary->isRangedWeapon());
				String role = CompanionSettings::roleName(effective);
				String line = pet->getDisplayedName() + " - " + role;
				if (settings.role != CompanionSettings::AUTO && settings.role != effective)
					line += " (preferred " + CompanionSettings::roleName(settings.role) + ")";
				if (settings.priority != CompanionSettings::BALANCED)
					line += " | " + CompanionSettings::priorityName(settings.priority);
				if (!settings.crowdControl)
					line += " | Crowd control off";
				auto target = pet->getFollowObject().get();
				if (pet->isInCombat() && target != nullptr && target != owner && target->isCreatureObject())
					line += " | Target " + target->getDisplayedName() + " (" + String::valueOf((int)round(pet->getDistanceTo(target))) + " m)";
				if (kit.has(CompanionAbilities::HEAL) || kit.has(CompanionAbilities::CURE) || kit.has(CompanionAbilities::REVIVE)) {
					// Already holding owner, pet and device. Never wait on a gear transfer.
					auto character = manager->getCompanionCharacter(device);
					if (character != nullptr) {
						TryCompanionLock lock(character);
						String supplies = character->isLockedByCurrentThread()
							? CompanionSupportTask::describeMedicine(character, kit, settings.heal)
							: String("Medicine check busy");
						if (!supplies.isEmpty())
							line += " | " + supplies;
					}
				}
				if (settings.guardID)
					line += " | Guard: " + assignedName(owner, settings.guardID);
				if (settings.patientID)
					line += " | Patient: " + assignedName(owner, settings.patientID);
				owner->sendSystemMessage(line);
				continue;
			}
			if (verb == "orders") {
				owner->sendSystemMessage(describeGroundOrder(owner, pet, device));
				continue;
			}
			if (verb == "formation") {
				setCompanionFormation(pet, option, applied++);
				continue;
			}

			if (enemy != nullptr && (pet->isSwimming() || enemy->isDead() ||
					enemy->getZone() != owner->getZone() || !pet->validateTarget(enemy) ||
					!enemy->isInRange(owner, AccountCompanionManager::instance()->getSettings(pet->getObjectID()).leash)))
				continue;

			++applied;
			device->setLastCommander(owner);
			device->setLastCommandTarget(enemy);
			device->setLastCommand(verb == "hold" ? PetManager::STAY : enemy != nullptr ? PetManager::ATTACK : PetManager::FOLLOW);
			deviceLock.release();

			pet->eraseBlackboard("companionRetreat");
			pet->eraseBlackboard("targetProspect");
			pet->clearQueueActions(true);
			pet->clearCurrentPath();
			if (verb == "hold") {
				auto cell = pet->getParent().get().castTo<CellObject*>();
				const auto& pos = pet->getPosition();
				pet->setHomeLocation(pos.getX(), pos.getZ(), pos.getY(), cell);
				pet->setOblivious();
			} else {
				if (verb == "retreat")
					pet->writeBlackboard("companionRetreat", true);
				if (pet->isSitting())
					pet->setPosture(CreaturePosture::UPRIGHT, true);
				pet->setMovementState(AiAgent::FOLLOWING);
				pet->setFollowObject(owner);
			}
			pet->storeFollowObject();
			auto style = AccountCompanionManager::instance()->getSettings(pet->getObjectID()).personality;
			if (style != CompanionSettings::STANDARD && pet->checkCooldownRecovery("crew_banter")) {
				String reply;
				if (style == CompanionSettings::CAUTIOUS && verb == "retreat")
					reply = "The way back is clear. Moving now.";
				if (style == CompanionSettings::AGGRESSIVE_STYLE && verb == "focus")
					reply = "I've got the target. Here we go!";
				if (style == CompanionSettings::PROTECTIVE && verb == "hold")
					reply = "I'll watch this spot. Stay close.";
				if (style == CompanionSettings::INDEPENDENT && verb == "regroup")
					reply = "I found a shortcut. See you there.";
				if (!reply.isEmpty()) {
					owner->sendSystemMessage(pet->getDisplayedName() + ": " + reply);
					pet->updateCooldownTimer("crew_banter", 60000);
				}
			}
			if (individual) {
				owner->sendSystemMessage(describeGroundOrder(owner, pet, device));
				return;
			}
		}

		if (!active)
			owner->sendSystemMessage(individual ? "That companion is unavailable for ground orders." : "No active ground companions.");
		else if (verb == "orders" || verb == "roles")
			return;
		else if (!applied)
			owner->sendSystemMessage(invalidFocus);
		else {
			String message;
			if (verb == "formation") message = "Companion formation " + option;
			else if (verb == "hold") message = "Companions holding position";
			else if (verb == "retreat") message = "Companions retreating";
			else if (verb == "focus") message = "Companions focusing";
			else message = "Companions regrouping";
			owner->sendSystemMessage(message + ": " + String::valueOf(applied) + ".");
		}
	}

	void orderOneCompanion(CreatureObject* owner, PetControlDevice* device, const String& verb, uint64 targetID,
			const String& expectedToken = "") {
		Vector<ManagedReference<PetControlDevice*> > one;
		one.add(device);
		orderGroundParty(owner, one, verb, "", targetID, true, expectedToken);
	}
}

namespace {
	String firstWord(String& rest) {
		int space = rest.indexOf(" ");
		String first = space < 0 ? rest : rest.subString(0, space);
		rest = space < 0 ? String("") : rest.subString(space + 1).trim();
		return first;
	}

	String assignedName(CreatureObject* owner, uint64 id) {
		if (id == owner->getObjectID())
			return owner->getFirstName();
		auto ally = owner->getZoneServer()->getObject(id).castTo<CreatureObject*>();
		if (ally == nullptr || !owner->isGrouped() || ally->getGroup() != owner->getGroup() || ally->getZone() != owner->getZone())
			return "Unavailable";
		return ally->isPlayerCreature() ? ally->getFirstName() : ally->getDisplayedName();
	}
}

void AccountCompanionManager::assignAlly(CreatureObject* owner, PetControlDevice* device, bool guard, const String& ally, uint64 targetID) {
	auto zone = owner->getZone();
	if (zone == nullptr || zone->isSpaceZone())
		return;
	bool clear = ally.toLowerCase() == "off";
	ManagedReference<CreatureObject*> target;
	if (!clear) {
		if (ally.toLowerCase() == "me")
			target = owner;
		else if (ally.isEmpty()) {
			uint64 id = targetID != 0 ? targetID : owner->getTargetID();
			if (id)
				target = owner->getZoneServer()->getObject(id).castTo<CreatureObject*>();
		} else {
			ManagedReference<PetControlDevice*> other = findCompanion(owner, ally);
			if (other == nullptr)
				return;
			ManagedReference<TangibleObject*> body = other->getControlledObject();
			if (isActiveCompanion(owner, other, body))
				target = body->asAiAgent();
		}
	}
	ManagedReference<TangibleObject*> body = device->getControlledObject();
	if (!isActiveCompanion(owner, device, body)) {
		owner->sendSystemMessage("Call that companion before assigning an ally.");
		return;
	}
	auto pet = body->asAiAgent();
	Locker lock(pet, owner);
	if (!isActiveCompanion(owner, device, body) || !device->isASubChildOf(owner) || owner->getZone() != zone)
		return;
	if (!clear && (target == nullptr || target == pet || target->getZone() != zone ||
			(target != owner && (!owner->isGrouped() || target->getGroup() != owner->getGroup() ||
				(!target->isPlayerCreature() && !target->isPet()))))) {
		owner->sendSystemMessage("Select a different group member, or use me, off or another active companion's name.");
		return;
	}

	uint64 id = clear ? 0 : target->getObjectID();
	auto settings = getSettings(pet->getObjectID());
	auto kit = getKit(pet->getObjectID());
	if (guard) {
		if (!clear && CompanionCombat::effectiveRole(settings, kit, pet->hasRangedWeapon()) != CompanionSettings::TANK) {
			owner->sendSystemMessage("Choose a companion currently serving as a tank.");
			return;
		}
		settings.guardID = id;
	} else {
		if (!clear && (!settings.heal || !kit.has(CompanionAbilities::HEAL))) {
			owner->sendSystemMessage("Choose a trained healer with Healing on.");
			return;
		}
		settings.patientID = id;
	}
	cacheSettings(pet->getObjectID(), settings);
	String name = pet->getDisplayedName();
	if (clear)
		owner->sendSystemMessage(name + (guard ? " resumes party protection." : " resumes normal triage."));
	else
		owner->sendSystemMessage(name + (guard ? " now guards " : " prioritizes ") + assignedName(owner, id) + ".");
}

void AccountCompanionManager::manageLoadout(CreatureObject* owner, PetControlDevice* device, const String& request) {
	auto character = getCompanionCharacter(device);
	if (character == nullptr || !canChangeGear(owner, character))
		return;
	Locker lock(character, owner);
	if (getOwnedDevice(owner, device->getObjectID()) != device || device->getCompanionCharacterID() != character->getObjectID() ||
			getTaskEnd(character) != 0 || refuseInWorld(owner, character))
		return;
	if (device->getStatus() == 1 || isCompanionOut(character->getObjectID())) {
		owner->sendSystemMessage("Store " + character->getFirstName() + " before changing loadouts.");
		return;
	}
	CompanionSummon claim;
	if (!claim.reserve(character->getObjectID())) {
		owner->sendSystemMessage("That companion is busy.");
		return;
	}
	String label = request;
	String action = firstWord(label);
	CompanionLoadouts::handle(owner, character, action, label);
}

void AccountCompanionManager::showBond(CreatureObject* owner, PetControlDevice* device, bool talk) {
	auto member = getCompanionCharacter(device);
	if (member == nullptr)
		return;
	Locker lock(member, owner);
	auto player = owner->getPlayerObject();
	auto ghost = member->getPlayerObject();
	if (player == nullptr || ghost == nullptr || ghost->getAccountID() != player->getAccountID() ||
			getOwnedDevice(owner, device->getObjectID()) != device || device->getCompanionCharacterID() != member->getObjectID())
		return;
	uint64 id = owner->getObjectID();
	if (talk && getTaskEnd(member) != 0) {
		owner->sendSystemMessage("Wait for " + member->getFirstName() + " to return.");
		return;
	}
	auto settings = readSettings(member);
	String line = member->getFirstName() + " - " + CompanionSettings::personalityName(settings.personality) + " | " + CompanionCrew::bond(member, id);
	owner->sendSystemMessage(line);
	if (talk)
		owner->sendSystemMessage(member->getFirstName() + ": " + CompanionCrew::conversation(settings.personality,
			CompanionCrew::read(member, id, "trust"), CompanionCrew::read(member, id, "chapter")));
}

void AccountCompanionManager::showReadiness(CreatureObject* owner, PetControlDevice* selected) {
	auto player = owner->getPlayerObject();
	auto server = owner->getZoneServer();
	if (!player || !server)
		return;
	auto devices = getCompanionDevices(owner);
	int count = 0;
	for (int i = 0; i < devices.size(); ++i) {
		auto device = devices.get(i);
		if (selected != nullptr && device != selected)
			continue;
		auto member = getCompanionCharacter(device);
		if (member == nullptr)
			continue;
		String warnings;
		auto warn = [&](const String& reason) {
			if (!reason.isEmpty())
				warnings += (warnings.isEmpty() ? String("") : String(" | ")) + reason;
		};
		auto checkWounds = [&](CreatureObject* subject) {
			for (int pool = 0; pool <= CreatureAttribute::MIND; ++pool)
				if (subject->getWounds(pool) > 0) {
					warn("Wounds need treatment");
					break;
				}
		};
		String name;
		{
			Locker lock(member, owner);
			auto ghost = member->getPlayerObject();
			if (!ghost || ghost->getAccountID() != player->getAccountID() || getOwnedDevice(owner, device->getObjectID()) != device ||
					device->getCompanionCharacterID() != member->getObjectID())
				continue;
			name = member->getFirstName();
			if (getTaskEnd(member) != 0)
				warn(now() < getTaskEnd(member) ? "Away on assignment" : "Collect task report");
			if (ghost->isOnline() || member->getZone() != nullptr)
				warn("Character online");
			auto kit = CompanionAbilities::sort(member, server->getObjectController());
			auto settings = readSettings(member, owner->getObjectID());
			auto weapon = member->getWeapon();
			int role = CompanionCombat::effectiveRole(settings, kit, weapon != nullptr && weapon->isRangedWeapon());
			if (settings.role != CompanionSettings::AUTO && settings.role != role)
				warn(CompanionSettings::roleName(settings.role) + " unavailable, using " + CompanionSettings::roleName(role));
			if (weapon != nullptr && weapon != member->getDefaultWeapon() && (weapon->isBroken() || !weapon->isCertifiedFor(member)))
				warn("Check equipped weapon");
			if (kit.has(CompanionAbilities::HEAL) && !settings.heal)
				warn("Healing off");
			if (settings.heal && kit.knows("healDamage")) {
				auto doses = CompanionSupportTask::usableStimDoses(member);
				if (!doses)
					warn(kit.knows("tendDamage") ? "No stims, Tend Damage available" : "No stims");
				else if (doses <= settings.reserve)
					warn("Emergency stims only");
				else if (doses < settings.restock)
					warn("Below resupply target");
			}
			if (settings.heal)
				warn(CompanionSupportTask::missingDoctorPacks(member, settings));
			if (device->getStatus() != 1)
				checkWounds(member);
		}
		ManagedReference<TangibleObject*> body = device->getControlledObject();
		if (isActiveCompanion(owner, device, body)) {
			auto pet = body->asAiAgent();
			Locker lock(pet, owner);
			if (!isActiveCompanion(owner, device, body))
				continue;
			checkWounds(pet);
			if (pet->isDead() || pet->isIncapacitated())
				warn("Down");
			auto active = getSettings(pet->getObjectID());
			if (active.guardID && assignedName(owner, active.guardID) == "Unavailable")
				warn("Guard target unavailable");
			if (active.patientID && assignedName(owner, active.patientID) == "Unavailable")
				warn("Patient unavailable");
		} else if (device->getStatus() == 1 || isCompanionOut(member->getObjectID()))
			warn("Unavailable here");
		owner->sendSystemMessage(name + " readiness: " + (warnings.isEmpty() ? String("Ready") : warnings));
		++count;
	}
	if (!count)
		owner->sendSystemMessage("No companions to check.");
}

void AccountCompanionManager::handleCompanionCommand(CreatureObject* owner, const String& arguments, uint64 targetID) {
	if (!isEnabled()) {
		owner->sendSystemMessage("Companions are turned off on this server.");
		return;
	}

	String args = arguments.trim();
	int space = args.indexOf(" ");
	String verb = (space < 0 ? args : args.subString(0, space)).toLowerCase();
	String rest = space < 0 ? String("") : args.subString(space + 1).trim();

	if (verb.isEmpty()) {
		showRoster(owner);
		return;
	}

	if (verb == "party") {
		handleParty(owner, rest);
		return;
	}

	if (verb == "help") {
		owner->sendSystemMessage("/companion: all companions. /companion <name>: that companion's window. "
			"/companion call <name>, /companion store [<name>|all], /companion status. Names can be shortened. "
			"/companion party for saved party commands.");
		owner->sendSystemMessage("Use /companion hold, regroup, focus, retreat, orders or roles. Add a companion name for just one member. /companion formation wedge|column|off affects the party.");
		owner->sendSystemMessage("/companion progress <name> shows training choices and earned XP.");
		owner->sendSystemMessage("/companion dashboard [name] reviews the party. /companion advice <name> checks equipment. Choose roles and care under Behavior.");
		owner->sendSystemMessage("/companion guard <tank> or patient <medic> uses your selected ally. Append me, a companion name or off.");
		owner->sendSystemMessage("/companion ready [name], bond <name>, talk <name>, missions <name> or loadout <name> save|equip|list|delete [label].");
		return;
	}

	if (verb == "ready" && rest.isEmpty()) {
		showReadiness(owner, nullptr);
		return;
	}
	if (verb == "guard" || verb == "patient" || verb == "ready" || verb == "missions" ||
			verb == "bond" || verb == "talk" || verb == "loadout") {
		String who = firstWord(rest);
		if (who.isEmpty() || (!rest.isEmpty() && verb != "guard" && verb != "patient" && verb != "loadout")) {
			owner->sendSystemMessage("Specify a companion name. See /companion help.");
			return;
		}
		ManagedReference<PetControlDevice*> member = findCompanion(owner, who);
		if (member == nullptr)
			return;
		if (verb == "ready")
			showReadiness(owner, member);
		else if (verb == "missions")
			sendTaskKindMenu(owner, member);
		else if (verb == "loadout")
			manageLoadout(owner, member, rest);
		else if (verb == "bond" || verb == "talk")
			showBond(owner, member, verb == "talk");
		else
			assignAlly(owner, member, verb == "guard", rest, targetID);
		return;
	}

	if (verb == "dashboard" || verb == "advice") {
		if (rest.isEmpty()) {
			if (verb == "dashboard")
				showDashboard(owner);
			else
				owner->sendSystemMessage("Use /companion advice <name>.");
			return;
		}
		ManagedReference<PetControlDevice*> device = findCompanion(owner, rest);
		if (device == nullptr)
			return;
		if (verb == "dashboard") {
			showDashboard(owner, device);
			return;
		}
		auto character = getCompanionCharacter(device);
		if (character == nullptr)
			return;
		Locker lock(character, owner);
		if (owner->getPlayerObject() == nullptr || getOwnedDevice(owner, device->getObjectID()) != device || character->getPlayerObject() == nullptr
				|| character->getPlayerObject()->getAccountID() != owner->getPlayerObject()->getAccountID())
			return;
		owner->sendSystemMessage(character->getFirstName() + " - " + CompanionGearAdvice::describe(owner, character, readSettings(character)));
		return;
	}

	if (verb == "progress") {
		if (rest.isEmpty()) {
			owner->sendSystemMessage("Use /companion progress <name>.");
			return;
		}
		ManagedReference<PetControlDevice*> device = findCompanion(owner, rest);
		if (device != nullptr) {
			setPanelReturn(owner, device);
			training(owner, device);
		}
		return;
	}

	if (verb == "orders" || verb == "roles" || verb == "hold" || verb == "regroup" || verb == "focus" || verb == "retreat" || verb == "formation") {
		if (verb == "formation" || rest.isEmpty())
			orderGroundParty(owner, getCompanionDevices(owner), verb, rest.toLowerCase(), targetID);
		else {
			ManagedReference<PetControlDevice*> member = findCompanion(owner, rest);
			if (member != nullptr)
				orderOneCompanion(owner, member, verb, targetID);
		}
		return;
	}

	Vector<ManagedReference<PetControlDevice*> > devices = getCompanionDevices(owner);
	if (devices.size() == 0) {
		owner->sendSystemMessage("You have no companions yet: every other character on your account becomes one.");
		return;
	}

	if (verb == "status") {
		for (int i = 0; i < devices.size(); ++i) {
			PetControlDevice* device = devices.get(i);
			Reference<CreatureObject*> character = getCompanionCharacter(device);

			if (character == nullptr)
				continue;

			String professions;

			{
				Locker clock(character, owner);
				professions = describeProfessions(character);
			}

			owner->sendSystemMessage(character->getFirstName() + " (" + professions + "): " + describeStatus(owner, device, character, false));
		}

		return;
	}

	if (verb == "call" || verb == "store") {
		bool call = verb == "call";

		if (!call && (rest.isEmpty() || rest.toLowerCase() == "all")) {
			owner->removePendingTask("companion_travel");
			cancelPartyRecall(owner);
			auto pending = owner->getPendingTask("call_pet");
			if (auto call = dynamic_cast<CallPetTask*>(pending.get()))
				call->cancelCompanionTravel();
			// Store uses the same one-second owner cooldown as Call. Keep the
			// ordinary radial checks and space out the remaining requests.
			int requested = 0;
			const int firstDelay = owner->checkCooldownRecovery("petCallOrStoreCooldown") ? 0 : 1250;
			Reference<CreatureObject*> player = owner;
			Reference<ZoneClientSession*> session = owner->getClient();
			Reference<Zone*> zone = owner->getZone();

			for (int i = 0; i < devices.size(); ++i) {
				auto device = devices.get(i);
				if (device->getStatus() != 1)
					continue;
				ManagedReference<TangibleObject*> body = device->getControlledObject();
				if (!isActiveCompanion(owner, device, body)) {
					// Preserve the device's separate stale-pet repair path.
					callOrStore(owner, device, false);
					continue;
				}
				uint32 token;
				{
					Locker lock(&mutex);
					int index = supportTokens.find(body->getObjectID());
					if (index < 0)
						continue;
					token = supportTokens.elementAt(index).getValue();
				}
				const int delay = firstDelay + 1250 * requested++;
				if (!delay) {
					callOrStore(owner, device, false);
					continue;
				}
				Core::getTaskManager()->scheduleTask([player, session, zone, device, body, token]() {
					Locker lock(player);
					Locker deviceLock(device, player);
					auto ghost = player->getPlayerObject();
					if (session == nullptr || player->getClient() != session || player->getZone() != zone ||
							ghost == nullptr || !ghost->isOnline() || ghost->isLoggingOut() ||
							!device->isASubChildOf(player) || !isActiveCompanion(player, device, body) ||
							!AccountCompanionManager::instance()->isCurrentSupport(body->getObjectID(), token))
						return;
					device->handleObjectMenuSelect(player, 59);
				}, "AccountCompanionStore", delay);
			}

			if (requested == 0)
				owner->sendSystemMessage("None of your companions is out.");

			return;
		}

		ManagedReference<PetControlDevice*> device;

		if (rest.isEmpty()) {
			if (devices.size() == 1) {
				device = devices.get(0);
			} else {
				owner->sendSystemMessage("Which one? /companion call <name> (/companion status lists them).");
				return;
			}
		} else {
			device = findCompanion(owner, rest);
		}

		if (device == nullptr)
			return;

		if (!callOrStore(owner, device, call)) {
			Reference<CreatureObject*> character = getCompanionCharacter(device);
			String name = character != nullptr ? character->getFirstName() : String("That companion");
			owner->sendSystemMessage(call ? name + " is already out with you." : name + " is not out.");
		}

		return;
	}

	// Anything else is a name: that companion's window
	ManagedReference<PetControlDevice*> device = findCompanion(owner, args);

	if (device != nullptr)
		showPanel(owner, device);
}

// One compact row per member. The selected member's inventory and XP are
// read only when requested. Never keep two companion characters locked.
void AccountCompanionManager::showDashboard(CreatureObject* owner, PetControlDevice* selected) {
	auto ghost = owner->getPlayerObject();
	auto server = owner->getZoneServer();
	if (ghost == nullptr || server == nullptr)
		return;

	takePanelReturn(owner);
	auto devices = getCompanionDevices(owner);
	ManagedReference<PetControlDevice*> current = selected;
	ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
	box->setPromptTitle("Party dashboard");
	box->setForceCloseDistance(0);
	box->setCancelButton(true, "@cancel");
	for (int i = 0; i < devices.size(); ++i) {
		auto device = devices.get(i);
		auto character = getCompanionCharacter(device);
		if (character == nullptr)
			continue;
		if (current == nullptr || (selected == nullptr && current->getStatus() != 1 && device->getStatus() == 1))
			current = device;
		String status = describeStatus(owner, device, character, false);
		box->addMenuItem(character->getFirstName() + " | " + status, device->getObjectID());
	}

	auto character = getCompanionCharacter(current);
	if (character == nullptr || getOwnedDevice(owner, current->getObjectID()) != current) {
		showRoster(owner);
		return;
	}

	StringBuffer detail;
	detail << describeStatus(owner, current, character, true) << "\n";
	{
		Locker lock(character, owner);
		auto alt = character->getPlayerObject();
		if (alt == nullptr || alt->getAccountID() != ghost->getAccountID()
				|| getOwnedDevice(owner, current->getObjectID()) != current || current->getCompanionCharacterID() != character->getObjectID())
			return;
		auto settings = readSettings(character, owner->getObjectID());
		auto kit = CompanionAbilities::sort(character, server->getObjectController());
		auto weapon = character->getWeapon();
		auto role = CompanionCombat::effectiveRole(settings, kit, weapon != nullptr && weapon->isRangedWeapon());
		detail << "Role: " << CompanionSettings::roleName(role);
		if (settings.role != CompanionSettings::AUTO && settings.role != role)
			detail << " (preferred " << CompanionSettings::roleName(settings.role) << ")";
		detail << " | " << CompanionSettings::priorityName(settings.priority) << " | Crowd control " << onOff(settings.crowdControl);
		detail << "\n" << CompanionSettings::personalityName(settings.personality) << " | " << CompanionCrew::bond(character, owner->getObjectID());
		if (settings.reserve || settings.restock)
			detail << "\nEmergency reserve: " << settings.reserve << " | Auto resupply: " << (settings.restock ? String::valueOf(settings.restock) : String("Off"));
		String care = CompanionSupportTask::describeMedicine(character, kit, settings.heal);
		if (!care.isEmpty())
			detail << "\n" << care;
		if (settings.wounds || settings.buffMask)
			detail << "\n" << CompanionSupportTask::describeDoctorCare(character, settings);
		VectorMap<String, ManagedReference<SceneObject*> > slotted;
		character->getSlottedObjects(slotted);
		SortedVector<uint64> armor;
		armor.setNoDuplicateInsertPlan();
		for (int i = 0; i < slotted.size(); ++i) {
			auto item = slotted.elementAt(i).getValue();
			if (item != nullptr && item->isArmorObject())
				armor.put(item->getObjectID());
		}
		detail << "\nGear: " << (weapon == nullptr || weapon == character->getDefaultWeapon() ? String("Unarmed") : weapon->getDisplayedName())
			<< " | Armor pieces: " << armor.size();
		detail << "\nSkill points: " << alt->getSkillPoints() << " | Medical XP: " << alt->getExperience("medical");
		auto xp = alt->getExperienceList();
		int best = 0;
		String skill;
		for (int i = 0; i < xp->size(); ++i) {
			auto type = xp->getKeyAt(i);
			int value = alt->getExperience(type);
			if (value > best && type != "medical" && (type.beginsWith("combat_") || type.beginsWith("resource_") || type == "scout" || type == "camp")) {
				best = value;
				skill = type;
			}
		}
		if (best > 0)
			detail << " | " << xpName(skill) << " XP: " << best;
	}
	// Keep the summon identity on the server. A stored member has no order buttons.
	String summonToken;
	ManagedReference<TangibleObject*> body = current->getControlledObject();
	if (isActiveCompanion(owner, current, body) && !owner->getZone()->isSpaceZone()) {
		auto pet = body->asAiAgent();
		Locker petLock(pet, owner);
		Locker deviceLock(current);
		if (isActiveCompanion(owner, current, body) && !pet->isDead() && !pet->isIncapacitated() && !pet->hasRidingCreature()) {
			detail << "\n" << describeGroundOrder(owner, pet, current);
			auto active = getSettings(pet->getObjectID());
			if (active.guardID)
				detail << " | Guard: " << assignedName(owner, active.guardID);
			if (active.patientID)
				detail << " | Patient: " << assignedName(owner, active.patientID);
			Locker lock(&mutex);
			int index = supportTokens.find(pet->getObjectID());
			if (index >= 0)
				summonToken = String::valueOf(supportTokens.elementAt(index).getValue());
		}
	}
	box->setPromptText(detail.toString());
	box->addMenuItem("Manage " + character->getFirstName(), DASH_MANAGE);
	if (!summonToken.isEmpty()) {
		box->addMenuItem("Hold position - " + character->getFirstName(), DASH_HOLD);
		box->addMenuItem("Retreat - " + character->getFirstName(), DASH_RETREAT);
		box->addMenuItem("Regroup - " + character->getFirstName(), DASH_REGROUP);
	}
	box->addMenuItem("Refresh", DASH_REFRESH);
	box->addMenuItem("All companions", DASH_ROSTER);
	box->setCallback(new AccountCompanionSuiCallback(server, current->getObjectID(), STAGE_DASHBOARD, summonToken));
	ghost->addSuiBox(box);
	owner->sendMessage(box->generateMessage());
}

void AccountCompanionManager::showRoster(CreatureObject* owner) {
	auto ghost = owner->getPlayerObject();

	if (ghost == nullptr)
		return;

	takePanelReturn(owner);

	Vector<ManagedReference<PetControlDevice*> > devices = getCompanionDevices(owner);

	ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
	box->setPromptTitle("Companions");
	box->setForceCloseDistance(0);
	box->setCancelButton(true, "@cancel");

	int out = 0;

	for (int i = 0; i < devices.size(); ++i) {
		PetControlDevice* device = devices.get(i);
		Reference<CreatureObject*> character = getCompanionCharacter(device);

		if (character == nullptr)
			continue;

		String professions;

		{
			Locker clock(character, owner);
			professions = describeProfessions(character);
		}

		if (device->getStatus() == 1)
			++out;

		box->addMenuItem(character->getFirstName() + " (" + professions + "): " + describeStatus(owner, device, character, false), device->getObjectID());
	}

	if (box->getMenuSize() == 0) {
		owner->sendSystemMessage("You have no companions yet: every other character on your account becomes one.");
		return;
	}

	box->addMenuItem("Party dashboard", DASH_OPEN);
	box->setPromptText("Your other characters. " + String::valueOf(out) + " out with you now. Pick one to call, store, send on a task or change how they act.");
	box->setCallback(new AccountCompanionSuiCallback(owner->getZoneServer(), 0, STAGE_ROSTER));

	ghost->addSuiBox(box);
	owner->sendMessage(box->generateMessage());
}

void AccountCompanionManager::showPanel(CreatureObject* owner, PetControlDevice* device) {
	Reference<CreatureObject*> character = getCompanionCharacter(device);
	auto ghost = owner->getPlayerObject();

	if (character == nullptr || ghost == nullptr) {
		owner->sendSystemMessage("That character can no longer be found.");
		return;
	}

	int64 end = 0;
	String professions;
	String medicine;
	String advice;

	{
		Locker clock(character, owner);
		end = getTaskEnd(character);
		professions = describeProfessions(character);
		if (end == 0 && owner->getZoneServer() != nullptr) {
			auto kit = CompanionAbilities::sort(character, owner->getZoneServer()->getObjectController());
			auto settings = readSettings(character);
			medicine = CompanionSupportTask::describeMedicine(character, kit, settings.heal);
			advice = CompanionGearAdvice::describe(owner, character, settings);
		}
	}

	String name = character->getFirstName();
	bool isOut = device->getStatus() == 1;

	ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
	box->setPromptTitle(name + " (" + professions + ")");
	String status = describeStatus(owner, device, character, true);
	if (!medicine.isEmpty())
		status += " | " + medicine;
	if (!advice.isEmpty())
		status += " | " + advice;
	box->setPromptText(status);
	box->setUsingObject(device);
	box->setForceCloseDistance(0);
	box->setCancelButton(true, "@cancel");

	box->addMenuItem("<< All companions", PANEL_ROSTER);

	if (end != 0) {
		box->addMenuItem(now() < end ? "Task status" : "Task report (collect what they brought)", PANEL_STATUS);

		if (now() < end)
			box->addMenuItem("Call back early", PANEL_RECALL);
	} else if (isOut) {
		box->addMenuItem("Store " + name, PANEL_STORE);
	} else {
		box->addMenuItem("Call " + name, PANEL_CALL);
		box->addMenuItem("Send on a task", PANEL_SEND);
		box->addMenuItem("Last task report", PANEL_STATUS);
	}

	box->addMenuItem("Behavior", PANEL_BEHAVIOR);

	if (end == 0)
		box->addMenuItem("Gear and inventory", PANEL_GEAR);

	box->addMenuItem("Abilities", PANEL_ABILITIES);
	box->addMenuItem("Progress and training", PANEL_TRAINING);
	box->addMenuItem("Refresh", PANEL_REFRESH);

	box->setCallback(new AccountCompanionSuiCallback(owner->getZoneServer(), device->getObjectID(), STAGE_PANEL));

	ghost->addSuiBox(box);
	owner->sendMessage(box->generateMessage());
}

void AccountCompanionManager::handlePanel(CreatureObject* owner, PetControlDevice* device, uint64 row) {
	switch (row) {
	case PANEL_ROSTER:
		showRoster(owner);
		break;
	case PANEL_REFRESH:
		showPanel(owner, device);
		break;
	case PANEL_CALL:
	case PANEL_STORE: {
		bool isOut = device->getStatus() == 1;

		if ((row == PANEL_CALL) == isOut) {
			showPanel(owner, device); // the state changed since the window opened
			break;
		}

		callOrStore(owner, device, row == PANEL_CALL);

		// Show the window again once the call or store has happened
		ManagedReference<CreatureObject*> ownerRef = owner;
		ManagedReference<PetControlDevice*> deviceRef = device;

		Core::getTaskManager()->scheduleTask([ownerRef, deviceRef]() {
			Locker locker(ownerRef);
			AccountCompanionManager::instance()->showPanel(ownerRef, deviceRef);
		}, "AccountCompanionPanelReopen", 2000);
		break;
	}
	case PANEL_SEND:
		setPanelReturn(owner, device);
		sendTaskKindMenu(owner, device);
		break;
	case PANEL_STATUS:
		// Status and reports go to chat; the window comes back with the new state
		showTaskStatus(owner, device);
		showPanel(owner, device);
		break;
	case PANEL_RECALL:
		handleCompanionMenu(owner, device, MENU_RECALL);
		showPanel(owner, device);
		break;
	case PANEL_BEHAVIOR:
		setPanelReturn(owner, device);
		showBehavior(owner, device);
		break;
	case PANEL_GEAR:
		setPanelReturn(owner, device);
		showGear(owner, device);
		break;
	case PANEL_ABILITIES:
		setPanelReturn(owner, device);
		showAbilities(owner, device);
		break;
	case PANEL_TRAINING:
		setPanelReturn(owner, device);
		training(owner, device);
		break;
	}
}

bool AccountCompanionManager::canSendOnTask(CreatureObject* owner, PetControlDevice* device, CreatureObject* character) {
	if (character == nullptr) {
		owner->sendSystemMessage("That character can no longer be found.");
		return false;
	}

	if (device->getStatus() == 1 || CompanionSummon::inProgress(character->getObjectID()) || isCompanionOut(character->getObjectID())) {
		owner->sendSystemMessage(character->getFirstName() + " is out with you. Store them first.");
		return false;
	}

	if (refuseInWorld(owner, character))
		return false;

	if (getTaskEnd(character) != 0) {
		owner->sendSystemMessage(character->getFirstName() + " is already away " + describeTask(character) + ".");
		return false;
	}

	if (owner->getZone() == nullptr || owner->getZone()->isSpaceZone()) {
		owner->sendSystemMessage("You can only send companions out from the ground.");
		return false;
	}

	return true;
}

void AccountCompanionManager::sendTaskKindMenu(CreatureObject* owner, PetControlDevice* device) {
	Reference<CreatureObject*> character = getCompanionCharacter(device);

	if (!canSendOnTask(owner, device, character))
		return;

	auto ghost = owner->getPlayerObject();

	if (ghost == nullptr)
		return;

	String name = character->getFirstName();

	ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
	box->setPromptTitle("Send " + name + " on a task");
	int trust;
	int chapter;
	{
		Locker lock(character, owner);
		if (!character->getPlayerObject() || getOwnedDevice(owner, device->getObjectID()) != device ||
				character->getObjectID() != device->getCompanionCharacterID())
			return;
		trust = CompanionCrew::read(character, owner->getObjectID(), "trust");
		chapter = CompanionCrew::read(character, owner->getObjectID(), "chapter");
	}
	box->setPromptText("Mission board | Trust " + String::valueOf(trust) + "/100. While away, " + name +
		" can't be called or played. A setback halves XP and earns no trust. Early recall earns partial XP only.");
	box->setUsingObject(device);
	box->setForceCloseDistance(0);
	box->setCancelButton(true, "@cancel");

	box->addMenuItem("Hunting on " + planetName(owner->getZone()->getZoneName()) + " (combat experience, meat, hide, bone)", 1);

	if (character->getSkillMod("surveying") > 0)
		box->addMenuItem("Surveying on " + planetName(owner->getZone()->getZoneName()) + " (a resource of your choice)", 2);
	else
		box->addMenuItem("Surveying (" + name + " needs surveying skill)", 0);

	int row = 10;
	for (const auto& mission : CompanionCrew::missions) {
		StringBuffer label;
		label << mission.title << " - " << mission.brief;
		if (mission.chapter >= 0 && chapter > mission.chapter)
			label << " (completed)";
		else if (trust < mission.trust || (mission.chapter > chapter))
			label << " (needs " << mission.trust << " trust" << (mission.chapter > chapter ? " and previous chapter)" : ")");
		else
			label << " | +" << mission.reward << " trust | " << CompanionCrew::risk(mission, trust) << "% setback";
		box->addMenuItem(label.toString(), row++);
	}
	box->setCallback(new AccountCompanionSuiCallback(owner->getZoneServer(), device->getObjectID(), STAGE_KIND));

	ghost->addSuiBox(box);
	owner->sendMessage(box->generateMessage());
}

namespace {
	// Only offer the regular ground trainers' published lessons. Keep quest,
	// Force, admin and space skills out of this path.
	const std::vector<String>& groundLessons() {
		static const auto lessons = [] {
			std::vector<String> names;
			Lua lua;
			lua.init();
			if (!lua.runFile("scripts/screenplays/trainers/trainerData.lua"))
				return names;
			auto trainers = lua.getGlobalObject("trainerSkills");
			if (trainers.isValidTable()) {
				for (auto profession : {"brawler", "marksman", "medic", "scout", "artisan", "1hsword", "2hsword",
						"bountyhunter", "carbine", "combatmedic", "commando", "creaturehandler", "doctor",
						"pistol", "polearm", "ranger", "rifleman", "smuggler", "squadleader", "unarmed"}) {
					auto list = trainers.getObjectField(String("trainer_") + profession);
					if (list.isValidTable()) {
						for (int i = 1; i <= list.getTableSize(); ++i)
							names.push_back(list.getStringAt(i));
					}
					list.pop();
				}
			}
			trainers.pop();
			return names;
		}();
		return lessons;
	}

	String lessonName(const String& key) {
		String label = StringIdManager::instance()->getStringId("@skl_n:" + key).toString();
		return label.isEmpty() ? key : label;
	}
}

// The selected row is a server-side skill id. Rebuild eligibility and price on
// both selection and confirmation, including when the window outlives a call.
void AccountCompanionManager::training(CreatureObject* owner, PetControlDevice* device, int stage,
		uint64 choice, const String& characterID, const String& lessonQuote) {
	auto ghost = owner->getPlayerObject();
	auto server = owner->getZoneServer();
	auto character = getCompanionCharacter(device);
	if (ghost == nullptr || server == nullptr || character == nullptr || character == owner ||
			!ghost->isOnline() || ghost->isLoggingOut() || owner->getZone() == nullptr || owner->getZone()->isSpaceZone())
		return;

	const uint64 id = character->getObjectID();
	const String identity = String::valueOf(id);
	if (stage && characterID != identity)
		return;

	TryCompanionLock lock(character);
	if (!character->isLockedByCurrentThread()) {
		owner->sendSystemMessage("That companion is busy. Try again in a moment.");
		return;
	}
	auto alt = character->getPlayerObject();
	if (alt == nullptr || alt->getAccountID() != ghost->getAccountID() ||
			getOwnedDevice(owner, device->getObjectID()) != device || device->getCompanionCharacterID() != id)
		return;

	String name = character->getFirstName();
	auto manager = SkillManager::instance();
	ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
	box->setUsingObject(device);
	box->setForceCloseDistance(0);
	box->setCancelButton(true, "@cancel");
	box->setPromptTitle(name + " - Progress and training");
	StringBuffer summary;
	summary << name << " has " << alt->getSkillPoints() << " skill points available.";
	auto experience = alt->getExperienceList();
	for (int i = 0; i < experience->size(); ++i) {
		const auto& type = experience->getKeyAt(i);
		int xp = alt->getExperience(type);
		if (xp > 0 && (type.beginsWith("combat_") || type.beginsWith("resource_") ||
				type == "medical" || type == "scout" || type == "camp"))
			summary << " " << xpName(type) << " XP: " << xp << ".";
	}
	box->setPromptText(summary.toString() + "\nStore " + name + " to train. Choose a skill to review. "
		"Your companion spends XP and skill points. You pay after confirming.");

	int options = 0;
	for (const auto& key : groundLessons()) {
		if (stage && choice != key.hashCode())
			continue;
		auto skill = manager->getSkill(key);
		if (skill == nullptr || skill->getSkillName() != key || skill->isGodOnly() || skill->isHidden() ||
				skill->getXpCost() <= 0 || skill->getMoneyRequired() < 0 || skill->getSkillPointsRequired() < 0 ||
				character->hasSkill(key) || !manager->fulfillsSkillPrerequisites(key, character))
			continue;

		const String& type = skill->getXpType();
		int xp = alt->getExperience(type);
		int cost = skill->getXpCost();
		int points = skill->getSkillPointsRequired();
		int discount = Math::clamp(0, character->getSkillMod("force_persuade"), 100);
		int fee = (int)((int64)skill->getMoneyRequired() * (100 - discount) / 100);
		String lesson = lessonName(key);
		StringBuffer details;
		details << lesson << " - " << xp << "/" << cost << " " << xpName(type) << " XP, "
			<< points << " points, " << fee << " credits";
		bool ready = manager->canLearnSkill(key, character, false);
		if (!stage) {
			box->addMenuItem(String(ready ? "Ready - " : "") + details.toString(), key.hashCode());
			++options;
			continue;
		}

		if (!ready) {
			owner->sendSystemMessage(name + " needs more XP or skill points. " + details.toString());
			return;
		}
		if (device->getStatus() == 1 || getTaskEnd(character) != 0 || character->getZone() != nullptr ||
				alt->isOnline() || owner->isInCombat() || isCompanionOut(id)) {
			owner->sendSystemMessage("Finish combat and store " + name + " before training. They must be off duty.");
			return;
		}
		const String price = key + " " + String::valueOf(fee);
		if (stage == STAGE_TRAINING) {
			box->setPromptTitle("Train " + name + "?");
			box->setPromptText(details.toString() + ". You pay the fee. " + name + " has "
				+ String::valueOf(alt->getSkillPoints()) + " skill points available.");
			box->addMenuItem("Learn " + lesson + " for " + String::valueOf(fee) + " credits", key.hashCode());
			box->setCallback(new AccountCompanionSuiCallback(server, device->getObjectID(), STAGE_LEARN, identity, price));
			ghost->addSuiBox(box);
			owner->sendMessage(box->generateMessage());
			return;
		}
		CompanionSummon reservation;
		if (stage != STAGE_LEARN || price != lessonQuote || !reservation.reserve(id) ||
				!onAccountRoster(ghost->getAccountID(), server->getGalaxyID(), id)) {
			owner->sendSystemMessage("Training is unavailable. Reopen the companion's progress window.");
			return;
		}
		// subtractCredits draws cash first and then the outstanding balance from the bank.
		int cash = Math::clamp(0, owner->getCashCredits(), fee);
		if (fee > 0 && !owner->subtractCredits(fee)) {
			owner->sendSystemMessage("You need " + String::valueOf(fee) + " credits for this lesson.");
			return;
		}
		// The normal skill manager spends XP and points and updates the real
		// character. Never auto-grant a prerequisite or bypass the XP cost.
		if (!manager->awardSkill(key, character, false, false, false)) {
			if (cash > 0)
				owner->addCashCredits(cash);
			if (fee > cash)
				owner->addBankCredits(fee - cash);
			owner->sendSystemMessage("Training failed. No fee was kept.");
			return;
		}
		owner->sendSystemMessage(name + " learned " + lesson + " for " + String::valueOf(cost) + " XP and "
			+ String::valueOf(fee) + " credits. Remaining " + xpName(type) + " XP: " + String::valueOf(alt->getExperience(type)) + ".");
		return;
	}
	if (stage) {
		owner->sendSystemMessage("No matching ground lesson is available for " + name + ".");
		return;
	}
	if (!options) {
		owner->sendSystemMessage(summary.toString() + " No ground lessons available.");
		return;
	}
	box->setCallback(new AccountCompanionSuiCallback(server, device->getObjectID(), STAGE_TRAINING, identity));
	ghost->addSuiBox(box);
	owner->sendMessage(box->generateMessage());
}

void AccountCompanionManager::showAbilities(CreatureObject* owner, PetControlDevice* device) {
	Reference<CreatureObject*> character = getCompanionCharacter(device);
	auto ghost = owner->getPlayerObject();

	if (character == nullptr || ghost == nullptr) {
		owner->sendSystemMessage("That character can no longer be found.");
		return;
	}

	CompanionAbilities sorted;

	{
		Locker clock(character, owner);
		sorted = CompanionAbilities::sort(character, owner->getZoneServer()->getObjectController());
	}

	String name = character->getFirstName();

	ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
	box->setPromptTitle(name + "'s abilities");
	box->setPromptText("How " + name + " reads what they have learned. Marked (later) are not used in fights yet; (Force) needs a Force pool, which companions don't have yet.");
	box->setForceCloseDistance(0);
	box->setCancelButton(false, "");

	const Vector<CompanionAbilities::SortedAbility>& all = sorted.getAll();

	for (int role = 0; role < CompanionAbilities::ROLE_COUNT; ++role) {
		for (int i = 0; i < all.size(); ++i) {
			const CompanionAbilities::SortedAbility& ability = all.get(i);

			if (ability.role != role)
				continue;

			StringBuffer line;
			line << CompanionAbilities::getRoleTitle(role) << ": " << ability.name;

			if (!ability.effects.isEmpty())
				line << " (" << ability.effects << ")";

			if (ability.force)
				line << " (Force)";
			else if (ability.name.toLowerCase() == "healwound" || ability.name.toLowerCase() == "healenhance")
				line << " (after combat, enable in Behavior)";
			else if (!CompanionAbilities::isUsedInFights(role))
				line << " (later)";

			box->addMenuItem(line.toString(), 0);
		}
	}

	if (all.size() == 0)
		box->addMenuItem(name + " has no fighting abilities beyond a basic attack.", 0);

	box->setCallback(new AccountCompanionSuiCallback(owner->getZoneServer(), device->getObjectID(), STAGE_INFO));
	ghost->addSuiBox(box);
	owner->sendMessage(box->generateMessage());
}

// ---------------------------------------------------------------------------
// Gear and inventory: the character's real items, changed from the device.
// The stand-in only ever wears copies, so the real items never lose condition.
// ---------------------------------------------------------------------------

static bool isGearItem(SceneObject* object) {
	return object != nullptr && (object->isWearableObject() || object->isArmorObject() || object->isWeaponObject());
}

static void sendContainerError(CreatureObject* owner, const String& why, const String& fallback) {
	if (why.beginsWith("@")) {
		StringIdChatParameter message(why);
		owner->sendSystemMessage(message);
	} else {
		owner->sendSystemMessage(why.isEmpty() ? fallback : why);
	}
}

bool AccountCompanionManager::canChangeGear(CreatureObject* owner, CreatureObject* character) {
	if (refuseInWorld(owner, character))
		return false;

	Locker clock(character, owner);

	if (getTaskEnd(character) != 0) {
		owner->sendSystemMessage(character->getFirstName() + " is away " + describeTask(character) + ". Their gear goes with them.");
		return false;
	}

	return true;
}

void AccountCompanionManager::showGear(CreatureObject* owner, PetControlDevice* device) {
	Reference<CreatureObject*> character = getCompanionCharacter(device);
	auto ghost = owner->getPlayerObject();

	if (character == nullptr || ghost == nullptr) {
		owner->sendSystemMessage("That character can no longer be found.");
		return;
	}

	if (!canChangeGear(owner, character))
		return;

	String name = character->getFirstName();

	ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
	box->setPromptTitle(name + "'s gear and inventory");
	{
		Locker lock(character, owner);
		box->setPromptText("What " + name + " wears and carries. Pick something worn to take it off, or something carried to wear it or take it. "
			+ CompanionGearAdvice::describe(owner, character, readSettings(character)));
	}
	box->setUsingObject(device);
	box->setForceCloseDistance(0);
	box->setCancelButton(true, "@cancel");

	box->addMenuItem("[ Give " + name + " something from your inventory ]", GEAR_GIVE);

	{
		Locker clock(character, owner);

		ManagedReference<WeaponObject*> weapon = character->getWeapon();

		if (weapon != nullptr && weapon != character->getDefaultWeapon())
			box->addMenuItem("Holding: " + weapon->getDisplayedName(), weapon->getObjectID());

		VectorMap<String, ManagedReference<SceneObject*> > slotted;
		character->getSlottedObjects(slotted);

		SortedVector<uint64> seen;
		seen.setNoDuplicateInsertPlan();

		if (weapon != nullptr)
			seen.put(weapon->getObjectID());

		for (int i = 0; i < slotted.size(); ++i) {
			SceneObject* object = slotted.elementAt(i).getValue();

			if (!isGearItem(object) || object == character->getDefaultWeapon() || seen.put(object->getObjectID()) == -1)
				continue;

			box->addMenuItem("Wearing: " + object->getDisplayedName(), object->getObjectID());
		}

		SceneObject* inventory = character->getInventory();

		for (int i = 0; inventory != nullptr && i < inventory->getContainerObjectsSize(); ++i) {
			SceneObject* object = inventory->getContainerObject(i);

			if (object == nullptr)
				continue;

			StringBuffer line;
			line << "Carrying: " << object->getDisplayedName();

			if (object->isPharmaceuticalObject()) {
				auto charges = object->asTangibleObject()->getUseCount();
				line << " (" << charges << (charges == 1 ? " charge)" : " charges)");
			} else if (object->getContainerObjectsSize() > 0)
				line << " (" << object->getContainerObjectsSize() << " inside)";
			else if (isGearItem(object))
				line << " (can wear)";

			box->addMenuItem(line.toString(), object->getObjectID());
		}
	}

	box->setCallback(new AccountCompanionSuiCallback(owner->getZoneServer(), device->getObjectID(), STAGE_GEAR));

	ghost->addSuiBox(box);
	owner->sendMessage(box->generateMessage());
}

void AccountCompanionManager::chooseGearItem(CreatureObject* owner, PetControlDevice* device, uint64 itemID) {
	Reference<CreatureObject*> character = getCompanionCharacter(device);
	auto zoneServer = owner->getZoneServer();
	auto ghost = owner->getPlayerObject();

	if (character == nullptr || zoneServer == nullptr || ghost == nullptr || !canChangeGear(owner, character))
		return;

	ManagedReference<SceneObject*> item = zoneServer->getObject(itemID);
	bool changed = false;

	{
		Locker clock(character, owner);

		SceneObject* inventory = character->getInventory();
		ManagedReference<SceneObject*> parent = item != nullptr ? item->getParent().get() : nullptr;

		if (item == nullptr || inventory == nullptr || (parent != character && parent != inventory)) {
			owner->sendSystemMessage("That item isn't there any more.");
		} else if (parent == character) {
			// Worn or held: take it off into their inventory
			String why;

			if (inventory->canAddObject(item, -1, why) != 0) {
				sendContainerError(owner, why, character->getFirstName() + "'s inventory is too full to take that off.");
			} else if (!inventory->transferObject(item, -1, false)) {
				owner->sendSystemMessage(character->getFirstName() + " couldn't take that off.");
			} else {
				owner->sendSystemMessage(character->getFirstName() + " takes off " + item->getDisplayedName() + ".");
				changed = true;
			}
		} else {
			// Carried: ask what to do with it
			String name = item->getDisplayedName();

			ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
			box->setPromptTitle(name);
			box->setPromptText("What should " + character->getFirstName() + " do with " + name + "?");
			box->setUsingObject(device);
			box->setForceCloseDistance(0);
			box->setCancelButton(true, "@cancel");

			if (isGearItem(item))
				box->addMenuItem(item->isWeaponObject() ? "Hold it" : "Wear it", GEAR_WEAR);

			box->addMenuItem("Hand it to you", GEAR_TAKE);

			box->setCallback(new AccountCompanionSuiCallback(zoneServer, device->getObjectID(), STAGE_GEAR_ITEM, String::valueOf(itemID)));

			ghost->addSuiBox(box);
			owner->sendMessage(box->generateMessage());
			return;
		}
	}

	if (changed)
		redressIfOut(owner, device);

	showGear(owner, device);
}

bool AccountCompanionManager::wearItem(CreatureObject* character, SceneObject* item, String& why) {
	SceneObject* inventory = character->getInventory();

	if (inventory == nullptr || !isGearItem(item) || item == character->getDefaultWeapon()) {
		why = "That isn't something to wear or hold.";
		return false;
	}

	int result = character->canAddObject(item, 4, why);

	// Something is in the way: put it in their inventory first, every slot the item needs.
	if (result == TransferErrorCode::SLOTOCCUPIED && item->getArrangementDescriptorSize() > 0) {
		const Vector<String>* slots = item->getArrangementDescriptor(0);

		for (int i = 0; i < slots->size(); ++i) {
			ManagedReference<SceneObject*> occupant = character->getSlottedObject(slots->get(i));

			if (occupant == nullptr || occupant == item)
				continue;

			if (!isGearItem(occupant)) {
				why = "Something that can't be taken off is in the way.";
				return false;
			}

			String full;

			if (inventory->canAddObject(occupant, -1, full) != 0 || !inventory->transferObject(occupant, -1, false)) {
				why = character->getFirstName() + "'s inventory is too full to take off " + occupant->getDisplayedName() + ".";
				return false;
			}
		}

		why = "";
		result = character->canAddObject(item, 4, why);
	}

	if (result != 0) {
		if (why.isEmpty())
			why = character->getFirstName() + " can't wear that.";

		return false;
	}

	if (!character->transferObject(item, 4, false)) {
		why = character->getFirstName() + " can't wear that.";
		return false;
	}

	return true;
}

void AccountCompanionManager::useGearItem(CreatureObject* owner, PetControlDevice* device, uint64 itemID, uint64 action) {
	Reference<CreatureObject*> character = getCompanionCharacter(device);
	auto zoneServer = owner->getZoneServer();

	if (character == nullptr || zoneServer == nullptr || !canChangeGear(owner, character))
		return;

	ManagedReference<SceneObject*> item = zoneServer->getObject(itemID);
	bool changed = false;

	{
		Locker clock(character, owner);

		if (getTaskEnd(character) != 0 || CompanionSummon::inProgress(character->getObjectID()))
			return;
		SceneObject* inventory = character->getInventory();
		SceneObject* ownerInventory = owner->getInventory();

		if (item == nullptr || inventory == nullptr || item->getParent().get() != inventory) {
			owner->sendSystemMessage("That item isn't there any more.");
		} else if (action == GEAR_WEAR) {
			String why;

			if (wearItem(character, item, why)) {
				owner->sendSystemMessage(character->getFirstName() + (item->isWeaponObject() ? " now holds " : " now wears ") + item->getDisplayedName() + ".");
				changed = true;
			} else {
				sendContainerError(owner, why, character->getFirstName() + " can't wear that.");
			}
		} else if (action == GEAR_TAKE && ownerInventory != nullptr) {
			String why;

			if (ownerInventory->canAddObject(item, -1, why) != 0) {
				sendContainerError(owner, why, "Your inventory is full.");
			} else if (ownerInventory->transferObject(item, -1, true)) {
				item->sendTo(owner, true);
				owner->sendSystemMessage(character->getFirstName() + " hands you " + item->getDisplayedName() + ".");
			}
		}
	}

	if (changed)
		redressIfOut(owner, device);

	showGear(owner, device);
}

void AccountCompanionManager::showGiveMenu(CreatureObject* owner, PetControlDevice* device) {
	Reference<CreatureObject*> character = getCompanionCharacter(device);
	auto ghost = owner->getPlayerObject();
	SceneObject* ownerInventory = owner->getInventory();

	if (character == nullptr || ghost == nullptr || ownerInventory == nullptr || !canChangeGear(owner, character))
		return;

	String name = character->getFirstName();

	ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
	box->setPromptTitle("Give " + name + " an item");
	box->setPromptText("Pick something from your inventory. It goes into " + name + "'s inventory; open the gear window again to have them wear it.");
	box->setUsingObject(device);
	box->setForceCloseDistance(0);
	box->setCancelButton(true, "@cancel");

	for (int i = 0; i < ownerInventory->getContainerObjectsSize(); ++i) {
		SceneObject* object = ownerInventory->getContainerObject(i);

		if (object == nullptr || !object->isTangibleObject())
			continue;

		StringBuffer line;
		line << object->getDisplayedName();

		if (object->getContainerObjectsSize() > 0)
			line << " (" << object->getContainerObjectsSize() << " inside)";

		box->addMenuItem(line.toString(), object->getObjectID());
	}

	if (box->getMenuSize() == 0) {
		owner->sendSystemMessage("Your inventory is empty.");
		return;
	}

	box->setCallback(new AccountCompanionSuiCallback(owner->getZoneServer(), device->getObjectID(), STAGE_GIVE));

	ghost->addSuiBox(box);
	owner->sendMessage(box->generateMessage());
}

void AccountCompanionManager::giveItem(CreatureObject* owner, PetControlDevice* device, uint64 itemID) {
	Reference<CreatureObject*> character = getCompanionCharacter(device);
	auto zoneServer = owner->getZoneServer();
	SceneObject* ownerInventory = owner->getInventory();

	if (character == nullptr || zoneServer == nullptr || ownerInventory == nullptr || !canChangeGear(owner, character))
		return;

	ManagedReference<SceneObject*> item = zoneServer->getObject(itemID);

	{
		Locker clock(character, owner);

		if (getTaskEnd(character) != 0 || CompanionSummon::inProgress(character->getObjectID()))
			return;
		SceneObject* inventory = character->getInventory();

		if (item == nullptr || inventory == nullptr || item->getParent().get() != ownerInventory) {
			owner->sendSystemMessage("That item isn't in your inventory any more.");
		} else {
			String why;

			if (inventory->canAddObject(item, -1, why) != 0) {
				sendContainerError(owner, why, character->getFirstName() + "'s inventory is full.");
			} else if (inventory->transferObject(item, -1, false)) {
				item->sendDestroyTo(owner);
				owner->sendSystemMessage("You give " + character->getFirstName() + " " + item->getDisplayedName() + ".");
			}
		}
	}

	showGear(owner, device);
}

void AccountCompanionManager::redressIfOut(CreatureObject* owner, PetControlDevice* device) {
	ManagedReference<TangibleObject*> controlled = device->getControlledObject();

	if (controlled == nullptr || !controlled->isAiAgent() || controlled->getZone() == nullptr)
		return;

	ManagedReference<AiAgent*> pet = controlled->asAiAgent();

	Reference<CreatureObject*> character = getCompanionCharacter(device);

	if (character == nullptr)
		return;

	Locker plock(pet, owner);
	Locker clock(character, pet);

	dressStandIn(character, pet);
}

// ---------------------------------------------------------------------------
// Behavior: the companion's settings, saved on its character.
// ---------------------------------------------------------------------------

CompanionSettings AccountCompanionManager::readSettings(CreatureObject* character, uint64 leader) {
	CompanionSettings settings;
	auto ghost = character != nullptr ? character->getPlayerObject() : nullptr;

	if (ghost == nullptr)
		return settings;

	auto read = [&](const String& key) {
		return ghost->getScreenPlayData(TASK_SCREENPLAY, key);
	};

	settings.fight = CompanionSettings::parseFight(read("set_fight"));
	settings.tank = read("set_tank") != "off";
	settings.specials = read("set_specials") != "off";
	settings.heal = read("set_heal") != "off";
	settings.rest = read("set_rest") != "off";
	settings.loot = read("set_loot") == "on";
	settings.gather = read("set_gather") != "off";
	settings.crowdControl = read("set_control") != "off";
	settings.wounds = read("set_wounds") == "on";
	auto choice = [&](const String& key, int count) {
		String value = read(key);
		for (int i = 1; i < count; ++i)
			if (value == String::valueOf(i))
				return i;
		return 0;
	};
	settings.role = choice("set_role", CompanionSettings::ROLE_COUNT);
	settings.priority = choice("set_priority", CompanionSettings::PRIORITY_COUNT);
	settings.personality = choice("set_style", CompanionSettings::PERSONALITY_COUNT);
	for (int n : {1, 2, 5})
		if (read("set_reserve") == String::valueOf(n))
			settings.reserve = n;
	// Taking supplies requires this particular leader's opt-in.
	if (leader) {
		String target = read(CompanionCrew::key(leader, "restock"));
		for (int n : {2, 5, 10})
			if (target == String::valueOf(n))
				settings.restock = n;
	}
	for (int i = 0; i < BUFF_COUNT; ++i)
		if (read("buff_" + String::valueOf(i)) == "on")
			settings.buffMask |= 1 << i;

	String leash = read("set_leash");

	if (!leash.isEmpty()) {
		int value = Integer::valueOf(leash);

		if (value >= 16 && value <= 64)
			settings.leash = value;
	}

	return settings;
}

int AccountCompanionManager::healingThreshold(CreatureObject* character) {
	auto ghost = character->getPlayerObject();
	String value = ghost != nullptr ? ghost->getScreenPlayData(TASK_SCREENPLAY, "heal_at") : String("");
	if (value == "90") return 90;
	if (value == "65") return 65;
	if (value == "50") return 50;
	return 80; // original 20% damage threshold
}

void AccountCompanionManager::showBehavior(CreatureObject* owner, PetControlDevice* device) {
	Reference<CreatureObject*> character = getCompanionCharacter(device);
	auto ghost = owner->getPlayerObject();

	if (character == nullptr || ghost == nullptr) {
		owner->sendSystemMessage("That character can no longer be found.");
		return;
	}

	CompanionSettings settings;
	int threshold;
	CompanionAbilities kit;

	{
		Locker clock(character, owner);
		settings = readSettings(character, owner->getObjectID());
		threshold = healingThreshold(character);
		kit = CompanionAbilities::sort(character, owner->getZoneServer()->getObjectController());
	}

	String name = character->getFirstName();

	ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
	box->setPromptTitle(name + "'s behavior");
	box->setPromptText("How " + name + " acts beside you. Pick a line to change it. Saved on " + name + ", so it stays for next time.");
	box->setUsingObject(device);
	box->setForceCloseDistance(0);
	box->setCancelButton(true, "@cancel");

	String fightHelp;

	switch (settings.fight) {
	case CompanionSettings::DEFENSIVE: fightHelp = "fights only what attacks you, the group or " + name; break;
	case CompanionSettings::PASSIVE: fightHelp = "fights only when you command it"; break;
	default: fightHelp = "joins any fight of yours or the group's"; break;
	}

	box->addMenuItem("Fighting: " + CompanionSettings::getFightName(settings.fight) + " (" + fightHelp + ")", ROW_FIGHT);
	box->addMenuItem("Tanking: " + onOff(settings.tank) + " (taunt enemies attacking allies)", ROW_TANK);
	box->addMenuItem("Specials: " + onOff(settings.specials) + " (use damage specials)", ROW_SPECIALS);
	box->addMenuItem("Healing: " + onOff(settings.heal) + " (heals, cures and revives the group)", ROW_HEAL);
	box->addMenuItem("Resting: " + onOff(settings.rest) + " (sits down to recover between fights)", ROW_REST);
	box->addMenuItem("Stays within: " + String::valueOf(settings.leash) + " m of you", ROW_LEASH);
	box->addMenuItem("Looting: " + onOff(settings.loot) + " (loots your and your group's kills into your inventory)", ROW_LOOT);
	box->addMenuItem("Gathering: " + onOff(settings.gather) + " (harvests corpses and samples beside you, for you)", ROW_GATHER);
	box->addMenuItem("Heal at: " + String::valueOf(threshold) + "% health or action (personal setting for all parties)", ROW_THRESHOLD);
	box->addMenuItem("Preferred role: " + CompanionSettings::roleName(settings.role) + " (uses learned skills and equipped gear)", ROW_ROLE);
	box->addMenuItem("Ability priority: " + CompanionSettings::priorityName(settings.priority), ROW_PRIORITY);
	box->addMenuItem("Crowd control: " + onOff(settings.crowdControl) + " (use learned delays and debuffs)", ROW_CONTROL);
	box->addMenuItem("Personality: " + CompanionSettings::personalityName(settings.personality), ROW_STYLE);
	if (kit.knows("healDamage")) {
		box->addMenuItem("Emergency reserve: " + String::valueOf(settings.reserve) + (settings.reserve == 1 ? " stim dose" : " stim doses"), ROW_RESERVE);
		box->addMenuItem("Auto resupply: " + (settings.restock ? String::valueOf(settings.restock) : String("Off")) +
			" (whole stim packs from your inventory after combat)", ROW_RESTOCK);
	}
	if (kit.knows("healWound") || settings.wounds)
		box->addMenuItem("Wound care: " + onOff(settings.wounds) + " (uses medicine after combat)", ROW_WOUNDS);
	if (kit.knows("healEnhance") || settings.buffMask != 0)
		for (int i = 0; i < BUFF_COUNT; ++i)
			box->addMenuItem(String("Buff ") + BUFF_NAMES[i] + ": " + onOff(settings.buffMask & (1 << i)) + " (uses medicine on you)", ROW_BUFF + i);

	box->setCallback(new AccountCompanionSuiCallback(owner->getZoneServer(), device->getObjectID(), STAGE_BEHAVIOR));

	ghost->addSuiBox(box);
	owner->sendMessage(box->generateMessage());
}

void AccountCompanionManager::changeBehavior(CreatureObject* owner, PetControlDevice* device, uint64 row) {
	Reference<CreatureObject*> character = getCompanionCharacter(device);

	if (character == nullptr)
		return;

	String name = character->getFirstName();
	String message;
	CompanionSettings settings;

	{
		Locker clock(character, owner);

		auto ghost = character->getPlayerObject();

		if (ghost == nullptr)
			return;

		settings = readSettings(character, owner->getObjectID());

		auto write = [&](const String& key, const String& value) {
			ghost->setScreenPlayData(TASK_SCREENPLAY, key, value);
		};

		switch (row) {
		case ROW_STYLE:
			settings.personality = (settings.personality + 1) % CompanionSettings::PERSONALITY_COUNT;
			write("set_style", String::valueOf(settings.personality));
			message = name + "'s personality is now " + CompanionSettings::personalityName(settings.personality) + ".";
			break;
		case ROW_RESERVE:
			settings.reserve = settings.reserve == 0 ? 1 : settings.reserve == 1 ? 2 : settings.reserve == 2 ? 5 : 0;
			write("set_reserve", String::valueOf(settings.reserve));
			message = name + " now reserves " + String::valueOf(settings.reserve) + (settings.reserve == 1 ? " stim dose." : " stim doses.");
			break;
		case ROW_RESTOCK:
			settings.restock = settings.restock == 0 ? 2 : settings.restock == 2 ? 5 : settings.restock == 5 ? 10 : 0;
			write(CompanionCrew::key(owner->getObjectID(), "restock"), String::valueOf(settings.restock));
			message = name + " auto resupply is now " + (settings.restock ? String::valueOf(settings.restock) : String("Off")) + ".";
			break;
		case ROW_ROLE:
			settings.role = (settings.role + 1) % CompanionSettings::ROLE_COUNT;
			write("set_role", String::valueOf(settings.role));
			message = name + "'s preferred role is now " + CompanionSettings::roleName(settings.role) + ".";
			break;
		case ROW_PRIORITY:
			settings.priority = (settings.priority + 1) % CompanionSettings::PRIORITY_COUNT;
			write("set_priority", String::valueOf(settings.priority));
			message = name + "'s ability priority is now " + CompanionSettings::priorityName(settings.priority) + ".";
			break;
		case ROW_CONTROL:
			settings.crowdControl = !settings.crowdControl;
			write("set_control", settings.crowdControl ? "on" : "off");
			message = name + "'s crowd control is now " + onOff(settings.crowdControl) + ".";
			break;
		case ROW_WOUNDS:
			settings.wounds = !settings.wounds;
			write("set_wounds", settings.wounds ? "on" : "off");
			message = name + "'s wound care is now " + onOff(settings.wounds) + ".";
			break;
		case ROW_FIGHT:
			settings.fight = (settings.fight + 1) % CompanionSettings::FIGHT_COUNT;
			write("set_fight", CompanionSettings::getFightKey(settings.fight));
			message = name + "'s fighting is now " + CompanionSettings::getFightName(settings.fight) + ".";
			break;

		case ROW_TANK:
			settings.tank = !settings.tank;
			write("set_tank", settings.tank ? "on" : "off");
			message = name + "'s tanking is now " + onOff(settings.tank) + ".";
			break;

		case ROW_SPECIALS:
			settings.specials = !settings.specials;
			write("set_specials", settings.specials ? "on" : "off");
			message = name + "'s specials are now " + onOff(settings.specials) + ".";
			break;

		case ROW_HEAL:
			settings.heal = !settings.heal;
			write("set_heal", settings.heal ? "on" : "off");
			message = name + "'s healing is now " + onOff(settings.heal) + ".";
			break;

		case ROW_THRESHOLD: {
			int current = healingThreshold(character);
			int next = current == 90 ? 80 : current == 80 ? 65 : current == 65 ? 50 : 90;
			write("heal_at", String::valueOf(next));
			message = name + " will heal at " + String::valueOf(next) + "% health or action.";
			break;
		}

		case ROW_REST:
			settings.rest = !settings.rest;
			write("set_rest", settings.rest ? "on" : "off");
			message = name + "'s resting is now " + onOff(settings.rest) + ".";
			break;

		case ROW_LEASH: {
			int next = 0;

			for (int i = 0; i < CompanionSettings::LEASH_COUNT; ++i) {
				if (CompanionSettings::getLeashOption(i) == settings.leash)
					next = i + 1;
			}

			settings.leash = CompanionSettings::getLeashOption(next);
			write("set_leash", String::valueOf(settings.leash));
			message = name + " now stays within " + String::valueOf(settings.leash) + " m of you.";
			break;
		}

		case ROW_LOOT:
			settings.loot = !settings.loot;
			write("set_loot", settings.loot ? "on" : "off");
			message = name + "'s looting is now " + onOff(settings.loot) + ".";
			break;

		case ROW_GATHER:
			settings.gather = !settings.gather;
			write("set_gather", settings.gather ? "on" : "off");
			message = name + "'s gathering is now " + onOff(settings.gather) + ".";
			break;

		default: {
			if (row < ROW_BUFF || row >= ROW_BUFF + BUFF_COUNT)
				return;
			int index = row - ROW_BUFF;
			settings.buffMask ^= 1 << index;
			bool enabled = settings.buffMask & (1 << index);
			write("buff_" + String::valueOf(index), enabled ? "on" : "off");
			message = name + "'s " + BUFF_NAMES[index] + " buff is now " + onOff(enabled) + ".";
			break;
		}
		}
	}

	// A stand-in that is out follows the change at once
	ManagedReference<TangibleObject*> controlled = device->getControlledObject();

	if (controlled != nullptr && controlled->isAiAgent())
		refreshPreferences(controlled->getObjectID(), settings);

	owner->sendSystemMessage(message);

	showBehavior(owner, device);
}

void AccountCompanionManager::sendSurveyClassMenu(CreatureObject* owner, PetControlDevice* device) {
	auto ghost = owner->getPlayerObject();

	if (ghost == nullptr)
		return;

	ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
	box->setPromptTitle("Survey for");
	box->setPromptText("What kind of resource?");
	box->setUsingObject(device);
	box->setForceCloseDistance(0);
	box->setCancelButton(true, "@cancel");

	for (const auto& surveyClass : SURVEY_CLASSES)
		box->addMenuItem(surveyClass.name, surveyClass.type);

	box->setCallback(new AccountCompanionSuiCallback(owner->getZoneServer(), device->getObjectID(), STAGE_SURVEY_CLASS, TASK_SURVEY));

	ghost->addSuiBox(box);
	owner->sendMessage(box->generateMessage());
}

void AccountCompanionManager::sendSurveySpawnMenu(CreatureObject* owner, PetControlDevice* device, int surveyType) {
	auto ghost = owner->getPlayerObject();
	auto zoneServer = owner->getZoneServer();

	if (ghost == nullptr || zoneServer == nullptr || owner->getZone() == nullptr)
		return;

	Vector<ManagedReference<ResourceSpawn*> > spawns;
	zoneServer->getResourceManager()->getResourceListByType(spawns, surveyType, owner->getZone()->getZoneName());

	if (spawns.size() == 0) {
		owner->sendSystemMessage("There is nothing of that kind to survey for on this planet right now.");
		return;
	}

	ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
	box->setPromptTitle("Survey for");
	box->setPromptText("Which resource? These are in season on " + planetName(owner->getZone()->getZoneName()) + " now.");
	box->setUsingObject(device);
	box->setForceCloseDistance(0);
	box->setCancelButton(true, "@cancel");

	for (int i = 0; i < spawns.size(); ++i) {
		ResourceSpawn* spawn = spawns.get(i);
		box->addMenuItem(spawn->getName() + " (" + spawn->getFinalClass() + ")", spawn->getObjectID());
	}

	box->setCallback(new AccountCompanionSuiCallback(owner->getZoneServer(), device->getObjectID(), STAGE_SURVEY_SPAWN, TASK_SURVEY));

	ghost->addSuiBox(box);
	owner->sendMessage(box->generateMessage());
}

void AccountCompanionManager::sendTaskLengthMenu(CreatureObject* owner, PetControlDevice* device, const String& kind, const String& spawnName) {
	auto ghost = owner->getPlayerObject();

	if (ghost == nullptr)
		return;

	ManagedReference<SuiListBox*> box = new SuiListBox(owner, SuiWindowType::NONE);
	box->setPromptTitle("How long?");
	box->setPromptText("The longer the task, the more they bring back. You can call them back early for part of it.");
	box->setUsingObject(device);
	box->setForceCloseDistance(0);
	box->setCancelButton(true, "@cancel");

	for (int minutes : TASK_LENGTHS)
		box->addMenuItem(formatDuration(minutes * 60), minutes);

	box->setCallback(new AccountCompanionSuiCallback(owner->getZoneServer(), device->getObjectID(), STAGE_LENGTH, kind, spawnName));

	ghost->addSuiBox(box);
	owner->sendMessage(box->generateMessage());
}

void AccountCompanionManager::handleTaskSui(CreatureObject* owner, uint64 deviceID, int stage, uint64 choice, const String& kind, const String& spawnName) {
	if (!isEnabled())
		return;

	// The roster's rows are devices: open that companion's window
	if (stage == STAGE_ROSTER) {
		if (choice == DASH_OPEN) {
			showDashboard(owner);
			return;
		}
		ManagedReference<PetControlDevice*> picked = getOwnedDevice(owner, choice);

		if (picked != nullptr)
			showPanel(owner, picked);

		return;
	}

	ManagedReference<PetControlDevice*> device = getOwnedDevice(owner, deviceID);

	if (device == nullptr)
		return;

	switch (stage) {
	case STAGE_DASHBOARD:
		if (choice == DASH_MANAGE)
			showPanel(owner, device);
		else if (choice == DASH_REFRESH)
			showDashboard(owner, device);
		else if (choice == DASH_ROSTER)
			showRoster(owner);
		else if (choice == DASH_HOLD || choice == DASH_RETREAT || choice == DASH_REGROUP) {
			if (!kind.isEmpty())
				orderOneCompanion(owner, device, choice == DASH_HOLD ? "hold" : choice == DASH_RETREAT ? "retreat" : "regroup", 0, kind);
			showDashboard(owner, device);
		}
		else {
			ManagedReference<PetControlDevice*> picked = getOwnedDevice(owner, choice);
			if (picked != nullptr)
				showDashboard(owner, picked);
		}
		break;
	case STAGE_PANEL:
		handlePanel(owner, device, choice);
		break;

	case STAGE_KIND:
		if (choice == 1)
			sendTaskLengthMenu(owner, device, TASK_HUNT, "");
		else if (choice == 2)
			sendSurveyClassMenu(owner, device);
		else if (choice >= 10 && choice - 10 < sizeof(CompanionCrew::missions) / sizeof(CompanionCrew::Mission)) {
			const auto& mission = CompanionCrew::missions[choice - 10];
			auto member = getCompanionCharacter(device);
			if (member == nullptr)
				return;
			{
				Locker lock(member, owner);
				if (!CompanionCrew::eligible(mission, member, owner->getObjectID())) {
					owner->sendSystemMessage("Mission unavailable. Check training, trust and completed chapters.");
					return;
				}
			}
			sendTaskLengthMenu(owner, device, mission.id, "");
		}
		else
			owner->sendSystemMessage("They need surveying skill (Novice Artisan) to survey.");
		break;

	case STAGE_SURVEY_CLASS:
		sendSurveySpawnMenu(owner, device, (int)choice);
		break;

	case STAGE_SURVEY_SPAWN: {
		auto zoneServer = owner->getZoneServer();
		ManagedReference<SceneObject*> object = zoneServer != nullptr ? zoneServer->getObject(choice) : nullptr;

		if (object == nullptr || !object->isResourceSpawn())
			return;

		sendTaskLengthMenu(owner, device, TASK_SURVEY, object.castTo<ResourceSpawn*>()->getName());
		break;
	}

	case STAGE_LENGTH:
		startTask(owner, device, kind, spawnName, (int)choice);

		if (takePanelReturn(owner) == device->getObjectID())
			showPanel(owner, device);

		break;

	case STAGE_GEAR:
		if (choice == GEAR_GIVE)
			showGiveMenu(owner, device);
		else
			chooseGearItem(owner, device, choice);
		break;

	case STAGE_GEAR_ITEM:
		useGearItem(owner, device, Long::valueOf(kind), choice);
		break;

	case STAGE_GIVE:
		giveItem(owner, device, choice);
		break;

	case STAGE_BEHAVIOR:
		changeBehavior(owner, device, choice);
		break;
	case STAGE_TRAINING:
	case STAGE_LEARN:
		training(owner, device, stage, choice, kind, spawnName);
		break;
	}
}

void AccountCompanionManager::startTask(CreatureObject* owner, PetControlDevice* device, const String& kind, const String& spawnName, int minutes) {
	bool validLength = false;

	for (int length : TASK_LENGTHS)
		validLength |= (length == minutes);

	const auto mission = CompanionCrew::mission(kind);
	if (!validLength || (kind != TASK_HUNT && kind != TASK_SURVEY && !mission))
		return;

	Reference<CreatureObject*> character = getCompanionCharacter(device);

	if (!canSendOnTask(owner, device, character))
		return;

	Locker clock(character, owner);

	// The first check is only a fast refusal. The cross-lock can release
	// the owner. Revalidate both sides and hold the same OID claim as spawn
	// until the task state is fully published.
	auto zone = owner->getZone();
	auto player = owner->getPlayerObject();
	auto ghost = character->getPlayerObject();

	if (zone == nullptr || player == nullptr || !player->isOnline() || player->isLoggingOut() ||
			ghost == nullptr || ghost->isOnline() || ghost->getAccountID() != player->getAccountID() ||
			getOwnedDevice(owner, device->getObjectID()) != device ||
			device->getCompanionCharacterID() != character->getObjectID() ||
			!canSendOnTask(owner, device, character))
		return;

	CompanionSummon claim;
	if (!claim.reserve(character->getObjectID())) {
		owner->sendSystemMessage("That companion is already out or busy.");
		return;
	}
	auto server = owner->getZoneServer();
	if (server == nullptr || !onAccountRoster(player->getAccountID(), server->getGalaxyID(), character->getObjectID()))
		return;

	if (mission && !CompanionCrew::eligible(*mission, character, owner->getObjectID())) {
		owner->sendSystemMessage("Mission unavailable. Check training, trust and completed chapters.");
		return;
	}
	if (kind == TASK_SURVEY && character->getSkillMod("surveying") <= 0) {
		owner->sendSystemMessage(character->getFirstName() + " needs surveying skill to survey.");
		return;
	}

	// TaskTimeScale shortens the real wait (for testing); rewards follow the chosen length.
	float scale = ConfigManager::instance()->getFloat("Core3.AccountCompanions.TaskTimeScale", 1.f);
	int64 seconds = Math::max((int64)10, (int64)(minutes * 60 * scale));
	int64 start = now();
	int64 end = start + seconds;

	try {
		CompanionTasks::Journal ledger(character);
		ledger.append({{"task", kind.toCharArray()}, {"task_spawn", spawnName.toCharArray()},
			{"task_zone", zone->getZoneName().toCharArray()}, {"task_minutes", std::to_string(minutes)},
			{"task_start", std::to_string(start)}, {"task_end", std::to_string(end)},
			{"last_owner", std::to_string(owner->getObjectID())}});
		ledger.commit();
		ledger.restore();
	} catch (...) {
		error() << "Could not confirm assignment for " << character->getObjectID();
		owner->sendSystemMessage("Unable to confirm dispatch. Check task status before trying again.");
		return;
	}

	scheduleTaskTimer(character->getObjectID(), end);

	owner->sendSystemMessage(character->getFirstName() + " heads out " + describeTask(character) + " and will be back in " + formatDuration(seconds) + ".");

	info(true) << owner->getFirstName() << " sent " << character->getFirstName() << " " << describeTask(character) << " for " << minutes << " min";
}

void AccountCompanionManager::scheduleTaskTimer(uint64 characterID, int64 taskEnd) {
	int64 delay = Math::max((int64)1, taskEnd - now()) * 1000;

	Core::getTaskManager()->scheduleTask([characterID, taskEnd] () {
		AccountCompanionManager::instance()->onTaskTimer(characterID, taskEnd);
	}, "AccountCompanionTaskTimer", delay);
}

void AccountCompanionManager::resumeTask(uint64 characterID) {
	auto zoneServer = ServerCore::getZoneServer();

	if (zoneServer == nullptr)
		return;

	Reference<SceneObject*> object = zoneServer->getObject(characterID);

	if (object == nullptr || !object->isPlayerCreature())
		return;

	CreatureObject* character = object->asCreatureObject();

	Locker locker(character);
	int64 end = getTaskEnd(character);
	if (end <= 0)
		return;

	bool started = !getTaskValue(character->getPlayerObject(), "task_progress").isEmpty();
	locker.release();
	if (now() < end && !started)
		scheduleTaskTimer(characterID, end);
	else
		onTaskTimer(characterID, end);
}

void AccountCompanionManager::onTaskTimer(uint64 characterID, int64 taskEnd) {
	auto zoneServer = ServerCore::getZoneServer();

	if (zoneServer == nullptr)
		return;

	Reference<SceneObject*> object = zoneServer->getObject(characterID);

	if (object == nullptr || !object->isPlayerCreature())
		return;

	CreatureObject* character = object->asCreatureObject();

	Locker locker(character);

	if (getTaskEnd(character) != taskEnd)
		return; // settled already, or a different task

	auto ghost = character->getPlayerObject();
	uint64 ownerID = ghost != nullptr ? getTaskNumber(ghost, "last_owner") : 0;

	auto report = finishTask(character, false);
	bool more = report && getTaskEnd(character) > 0;
	if (!report)
		report = pendingTaskMessage(character);

	locker.release();

	notifyOwner(ownerID, *report);
	if (more)
		resumeTask(characterID);
}

void AccountCompanionManager::notifyOwner(uint64 ownerID, const String& message) {
	auto zoneServer = ServerCore::getZoneServer();

	if (zoneServer == nullptr || ownerID == 0)
		return;

	Reference<SceneObject*> object = zoneServer->getObject(ownerID);

	if (object == nullptr || !object->isPlayerCreature())
		return;

	CreatureObject* owner = object->asCreatureObject();

	if (owner->getZone() != nullptr && owner->isOnline())
		owner->sendSystemMessage(message);
}

int AccountCompanionManager::giveResource(CreatureObject* character, ResourceSpawn* spawn, int quantity) {
	ManagedReference<SceneObject*> inventory = character->getSlottedObject("inventory");

	if (inventory == nullptr || spawn == nullptr || quantity <= 0)
		return 0;

	int given = 0;

	Locker slocker(spawn, character);

	while (given < quantity && !inventory->isContainerFullRecursive()) {
		int amount = Math::min(quantity - given, (int)ResourceContainer::MAXSIZE);

		Reference<ResourceContainer*> container = spawn->createResource(amount);

		if (container == nullptr)
			throw std::runtime_error("creating companion resource stack");

		Locker rlocker(container, character);

		try {
			if (!inventory->transferObject(container, -1, false))
				throw std::runtime_error("transferring companion resource stack");
		} catch (...) {
			if (container->getParent().get() != inventory)
				container->destroyObjectFromDatabase(true);
			throw;
		}

		spawn->extractResource("", amount);
		given += amount;
	}

	return given;
}

Optional<String> AccountCompanionManager::finishTask(CreatureObject* character, bool early) {
	auto ghost = character->getPlayerObject();
	auto zoneServer = ServerCore::getZoneServer();

	if (ghost == nullptr || zoneServer == nullptr)
		return {};

	// Deletion forfeits uncollected work. Fail closed without clearing
	// the report on a transient lookup failure, so it can be retried.
	CompanionSummon settlement;
	if (!settlement.reserve(character->getObjectID()) ||
			!onAccountRoster(ghost->getAccountID(), zoneServer->getGalaxyID(), character->getObjectID()))
		return {};

	try {
		using namespace CompanionTasks;
		Journal ledger(character);
		ledger.restore();
		String kind = field(ghost, "task");
		auto mission = CompanionCrew::mission(kind);
		uint64 leader = number(ghost, "last_owner");
		int64 end = number(ghost, "task_end");
		if (!end || (!mission && kind != TASK_HUNT && kind != TASK_SURVEY))
			return {};

		payoutBoundary(character, "entry");
		if (!ledger.pending()) {
			// An assignment saved by the previous server has no sequence yet.
			if (number(ghost, "task_seq"))
				throw std::runtime_error("missing journaled assignment");
			Json old;
			for (const char* k : {"task", "task_spawn", "task_zone", "task_minutes", "task_start", "task_end", "last_owner"})
				old[k] = field(ghost, k).toCharArray();
			ledger.append(std::move(old));
		}

		auto playerManager = zoneServer->getPlayerManager();
		auto resources = zoneServer->getResourceManager();
		auto& job = ledger.current();
		if (!job.count("plan")) {
			// Freeze the recall fraction, risk roll, XP inputs and spawn choices
			// before the first side effect. A retry must not roll a new route.
			int64 start = number(ghost, "task_start");
			float done = early && end > start ? Math::min(1.f, Math::max(0.f, (now() - start) / (float)(end - start))) : 1.f;
			float work = number(ghost, "task_minutes") * done * ConfigManager::instance()->getFloat("Core3.AccountCompanions.TaskRewardScale", 1.f);
			int level = Math::max(1, playerManager->calculatePlayerLevel(character));
			Json plan = {{"early", early}, {"resources", Json::array()}};
			auto addResource = [&](ResourceSpawn* spawn, int amount) {
				if (spawn)
					plan["resources"].push_back({{"name", spawn->getName().toCharArray()}, {"amount", amount},
							{"class", spawn->getFinalClass().toCharArray()}});
			};

			if (work >= 1.f && mission && leader) {
				int risk = CompanionCrew::risk(*mission, CompanionCrew::read(character, leader, "trust"));
				bool setback = risk > 0 && System::random(99) < risk;
				int xp = (int)(work * (10 + 3 * level));
				if (kind == "salvage")
					xp *= 2;
				plan["setback"] = setback;
				plan["xp"] = setback ? xp / 2 : xp;
				plan["type"] = kind == "relief" ? "medical" : "combat_general";
				if (!early && !setback) {
					plan["trust"] = mission->reward;
					if (mission->chapter >= 0)
						plan["chapter"] = mission->chapter + 1;
				}
			} else if (work >= 1.f && kind == TASK_HUNT) {
				int kills = Math::max(1, (int)(work / 4.f));
				ManagedReference<WeaponObject*> weapon = character->getWeapon();
				String type = weapon != nullptr ? weapon->getXpType() : "";
				plan["type"] = type.isEmpty() ? "combat_meleespecialize_unarmed" : type.toCharArray();
				plan["kills"] = kills;
				plan["xp"] = kills * (40 + level * 12);
				for (const char* prefix : HUNT_RESOURCES) {
					ManagedReference<ResourceSpawn*> spawn = resources->getCurrentSpawn(prefix, field(ghost, "task_zone"));
					addResource(spawn, kills * (15 + level));
				}
			} else if (work >= 1.f && kind == TASK_SURVEY) {
				ManagedReference<ResourceSpawn*> spawn = resources->getResourceSpawn(field(ghost, "task_spawn"));
				if (!spawn)
					throw std::runtime_error("survey spawn unavailable");
				addResource(spawn, (int)(work * (10 + character->getSkillMod("surveying") / 2)));
				plan["xp"] = (int)(work * 15);
				plan["type"] = "resource_harvesting_inorganic";
			}
			if (plan.count("xp") && !mission && !early && leader)
				plan["trust"] = 1;
			job["plan"] = std::move(plan);
			ledger.commit();
			ledger.restore();
		}

		const auto& plan = job.at("plan");
		auto saved = field(ghost, "task_progress");
		Json progress = saved.isEmpty() ? Json::object() : Json::parse(saved.toCharArray());
		auto save = [&] { put(ghost, "task_progress", String(progress.dump().c_str())); };
		payoutBoundary(character, "planned");

		// Progress lives in the same world snapshot as the affected objects.
		// A grant may throw after mutation (e.g. from an XP observer). Record
		// its baseline first and reconcile before calling the grant again.
		auto grantXP = [&](const char* key, const String& type, float multiplier) {
			auto& step = progress[key];
			if (!step.count("granted")) {
				int current = ghost->getExperience(type);
				if (!step.count("before")) {
					step["before"] = current;
					save();
				}
				int gained = current - step.at("before").get<int>();
				if (gained < 0)
					throw std::runtime_error("companion experience changed during payout");
				if (gained == 0) {
					gained = playerManager->awardExperience(character, type, plan.at("xp").get<int>(), false, multiplier);
					payoutBoundary(character, "xp");
				}
				step["granted"] = gained;
				save();
			}
			return step.at("granted").get<int>();
		};

		auto grantResource = [&](size_t index) {
			const auto& item = plan.at("resources").at(index);
			auto& step = progress["stack" + std::to_string(index)];
			if (!step.count("granted")) {
				auto name = text(item.at("name"));
				ManagedReference<ResourceSpawn*> spawn = resources->getResourceSpawn(name);
				auto bag = character->getInventory();
				if (!spawn || !bag)
					throw std::runtime_error("companion resource or inventory unavailable");
				int64 current = 0;
				for (int i = 0; i < bag->getContainerObjectsSize(); ++i) {
					SceneObject* object = bag->getContainerObject(i);
					if (!object || !object->isResourceContainer())
						continue;
					auto stack = cast<ResourceContainer*>(object);
					if (stack->getSpawnName() == name)
						current += stack->getQuantity();
				}
				if (!step.count("before")) {
					step["before"] = current;
					save();
				}
				int64 granted = current - step.at("before").get<int64>();
				int amount = item.at("amount").get<int>();
				if (granted < 0 || granted > amount)
					throw std::runtime_error("companion inventory changed during payout");
				if (granted < amount) {
					granted += giveResource(character, spawn, amount - granted);
					payoutBoundary(character, "resource");
				}
				step["granted"] = granted;
				save();
			}
			return step.at("granted").get<int>();
		};

		StringBuffer report;
		report << character->getFirstName() << " is back from " << describeTask(character)
				<< (plan.at("early").get<bool>() ? " (called back early)" : "") << ".";
		if (!plan.count("xp")) {
			report << " They didn't have time to find anything.";
		} else {
			String type = text(plan.at("type"));
			if (mission) {
				int gained = grantXP("primary", type, 1.f);
				if (plan.at("setback").get<bool>())
					report << " A route closure cut the job short. Half XP, no trust.";
				report << " " << gained << " " << xpName(type) << " experience.";
			} else if (kind == TASK_HUNT) {
				int gained = grantXP("primary", type, 1.f);
				grantXP("secondary", "combat_general", 0.1f);
				report << " " << plan.at("kills").get<int>() << " kills, " << gained << " " << xpName(type) << " experience";
				const auto& items = plan.at("resources");
				for (size_t i = 0; i < items.size(); ++i) {
					int amount = grantResource(i);
					if (amount > 0)
						report << ", " << amount << " " << text(items[i].at("name")) << " (" << text(items[i].at("class")) << ")";
				}
				report << ".";
			} else {
				const auto& item = plan.at("resources").at(0);
				int amount = grantResource(0);
				int gained = grantXP("primary", type, 1.f);
				report << " " << amount << " " << text(item.at("name")) << " (" << text(item.at("class")) << ")";
				report << ", " << gained << " " << xpName(type) << " experience.";
				if (amount < item.at("amount").get<int>())
					report << " Their inventory was too full to carry it all.";
			}
		}

		if (plan.count("trust")) {
			if (!progress.count("trust")) {
				progress["trust"] = CompanionCrew::read(character, leader, "trust");
				save();
			}
			int before = progress.at("trust").get<int>();
			int target = Math::min(100, before + plan.at("trust").get<int>());
			put(ghost, CompanionCrew::key(leader, "trust"), String::valueOf(target));
			report << " Trust +" << target - before << ".";
			if (plan.count("chapter")) {
				int chapter = plan.at("chapter").get<int>();
				put(ghost, CompanionCrew::key(leader, "chapter"), String::valueOf(chapter));
				report << (chapter == 1 ? " A voice answered the beacon. Ask me about it." : " Everyone made it home. Let's talk.");
			}
		}

		String result = report.toString();
		put(ghost, "last_report", result);
		payoutBoundary(character, "reported");
		put(ghost, "task_paid", String::valueOf(job.at("seq").get<uint64>()));
		clearTask(ghost);
		payoutBoundary(character, "cleared");
		info(true) << result;
		return result;
	} catch (const std::exception& e) {
		error() << "Companion payout interrupted for " << character->getObjectID() << ": " << e.what();
	} catch (...) {
		error() << "Companion payout interrupted for " << character->getObjectID();
	}

	// Keep the original assignment and all partial receipts for manual
	// collection even if automatic retries are exhausted.
	int64 end = getTaskNumber(ghost, "task_end");
	int attempts = getTaskNumber(ghost, "task_attempts");
	if (end > 0 && attempts < 3) {
		CompanionTasks::put(ghost, "task_attempts", String::valueOf(attempts + 1));
		uint64 id = character->getObjectID();
		Core::getTaskManager()->scheduleTask([id, end] {
			AccountCompanionManager::instance()->onTaskTimer(id, end);
		}, "CompanionPayoutRetry", 2000);
	}
	return {};
}
