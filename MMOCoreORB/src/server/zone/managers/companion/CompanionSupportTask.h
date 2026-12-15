/*
		Solo: account companions. The companion's support brain.

		Every couple of seconds while a stand-in is out it looks after its group the way its
		character would, with the character's real abilities and real medicine:
		  1. stabilize incapacitated or critically injured group members
		  2. revive a dead player (revivePlayer + a resuscitation kit)
		  3. stop bleeding or treat poison and disease with the right cure pack
		  4. treat routine injuries (healDamage + a stimpack, or learned tendDamage)
		  5. after a fight, sit down to rest when tired
		Medicine comes from the character's own inventory and is used up as a player's would be.
		Numbers follow the real commands (HealDamageCommand, TendCommand, FirstAidCommand,
		CurePackCommand, RevivePlayerCommand).
*/

#ifndef COMPANIONSUPPORTTASK_H_
#define COMPANIONSUPPORTTASK_H_

#include <algorithm>
#include <vector>
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/creature/ai/AiAgent.h"
#include "server/zone/objects/group/GroupObject.h"
#include "server/zone/objects/intangible/PetControlDevice.h"
#include "server/zone/objects/player/PlayerObject.h"
#include "server/zone/objects/scene/SessionFacadeType.h"
#include "server/zone/objects/scene/variables/ContainerPermissions.h"
#include "server/zone/managers/companion/CompanionCrew.h"
#include "server/zone/objects/player/sui/SuiWindowType.h"
#include "server/zone/objects/tangible/pharmaceutical/StimPack.h"
#include "server/zone/objects/tangible/pharmaceutical/CurePack.h"
#include "server/zone/objects/tangible/pharmaceutical/RevivePack.h"
#include "server/zone/objects/tangible/pharmaceutical/WoundPack.h"
#include "server/zone/objects/tangible/pharmaceutical/EnhancePack.h"
#include "server/zone/objects/creature/BuffAttribute.h"
#include "server/zone/objects/creature/buffs/BuffCRC.h"
#include "server/zone/managers/skill/SkillModManager.h"
#include "server/zone/managers/collision/CollisionManager.h"
#include "server/zone/managers/player/PlayerManager.h"
#include "server/zone/managers/companion/AccountCompanionManager.h"
#include "server/zone/managers/creature/PetManager.h"
#include "server/zone/Zone.h"
#include "server/zone/objects/creature/ai/Creature.h"
#include "server/zone/managers/resource/ResourceManager.h"
#include "server/zone/objects/resource/ResourceSpawn.h"
#include "server/zone/objects/transaction/TransactionLog.h"
#include "templates/params/creature/CreatureAttribute.h"
#include "templates/params/creature/CreaturePosture.h"
#include "templates/params/creature/CreatureState.h"

class CompanionSupportTask : public Task {
	ManagedWeakReference<AiAgent*> petRef;
	ManagedWeakReference<CreatureObject*> ownerRef;
	ManagedWeakReference<PetControlDevice*> deviceRef;
	uint32 token;

	static const int INTERVAL_MS = 2000;
	static constexpr float RANGE = 32.f;
	static constexpr float REVIVE_RANGE = 10.f;

	// Mind costs of the real commands (bin/scripts/commands and the command classes)
	static const int HEAL_MIND_COST = 50;
	static const int TEND_MIND_COST = 50;
	static const int FIRST_AID_MIND_COST = 50;
	static const int CURE_MIND_COST = 100;
	static const int REVIVE_MIND_COST = 200;

	// How often each kind of help can be given
	static const int HEAL_DELAY_MS = 5000;
	static const int PATIENT_DELAY_MS = 1500;
	static const int CURE_DELAY_MS = 4000;
	static const int REVIVE_DELAY_MS = 10000;

	// Resting: sit when below this share of action or mind, stand again above the other
	static constexpr float REST_BELOW = 0.5f;
	static constexpr float REST_UNTIL = 0.95f;
	static constexpr float REST_LEASH = 8.f;

	// Keeping up: warp to you when left behind (too far, or outside the building you are in)
	static constexpr float CATCH_UP_RANGE = 40.f;
	static const int CATCH_UP_TICKS = 3;

	int behindTicks = 0;

	// Other work: corpses within this range of the companion, each looted or harvested once
	static constexpr float WORK_RANGE = 16.f;
	static constexpr float HARVEST_RANGE = 10.f;

	SortedVector<uint64> looted;
	SortedVector<uint64> harvested;

public:
	CompanionSupportTask(AiAgent* pet, CreatureObject* owner, PetControlDevice* device, uint32 token) : petRef(pet), ownerRef(owner), deviceRef(device), token(token) {
	}

	void start() {
		schedule(INTERVAL_MS);
	}

	void run() {
		ManagedReference<AiAgent*> pet = petRef.get();
		ManagedReference<CreatureObject*> owner = ownerRef.get();
		ManagedReference<PetControlDevice*> device = deviceRef.get();

		if (pet == nullptr || owner == nullptr || device == nullptr || pet->getZone() == nullptr || owner->getZone() == nullptr)
			return;

		if (pet->getLinkedCreature().get() != owner)
			return; // stored, or given to someone else: stop

		if (!AccountCompanionManager::instance()->isCurrentSupport(pet->getObjectID(), token))
			return; // called again: a newer task has taken over

		if (!pet->isDead() && !pet->isIncapacitated()) {
			Reference<CreatureObject*> character = AccountCompanionManager::instance()->getCompanionCharacter(device);
			CompanionAbilities kit = AccountCompanionManager::instance()->getKit(pet->getObjectID());

			CompanionSettings settings = AccountCompanionManager::instance()->getSettings(pet->getObjectID());

			bool helped = false;

			if (character != nullptr && settings.heal) {
				helped = support(pet, owner, character, kit);
				if (settings.restock && kit.knows("healDamage"))
					resupply(pet, owner, character, settings.restock);
			}

			// Resting off: treat it as always busy, so it gets up and never sits
			rest(pet, owner, helped || !settings.rest);

			keepUp(pet, owner);

			work(pet, owner, character, settings);
		}

		reschedule(INTERVAL_MS);
	}

private:
	// --- who needs help ---

	static void getPatients(AiAgent* pet, CreatureObject* owner, Vector<ManagedReference<CreatureObject*> >& out) {
		out.add(owner);
		out.add(pet);

		ManagedReference<GroupObject*> group = owner->getGroup();

		if (group == nullptr)
			return;

		Locker glock(group);

		for (int i = 0; i < group->getGroupSize(); ++i) {
			Reference<CreatureObject*> member = group->getGroupMember(i);

			if (member != nullptr && member != owner && member != pet)
				out.add(member.get());
		}
	}

	static float getHurtFraction(CreatureObject* creature, int pool) {
		// healDamage caps each pool at max minus wounds. Ordinary stims cannot fix wounds.
		int max = creature->getMaxHAM(pool) - creature->getWounds(pool);

		if (max <= 0)
			return 0.f;

		return Math::max(0.f, (max - creature->getHAM(pool)) / (float)max);
	}

	static bool inReach(AiAgent* pet, CreatureObject* patient, float range) {
		return patient->getZone() != nullptr && patient->getZone() == pet->getZone() && pet->isInRange(patient, range)
			&& !patient->isDroidObject() && !patient->isVehicleObject() && !patient->isRidingMount();
	}

	// The party, active device and patient may have changed during inventory lookup or a cross-lock.
	bool canTreat(AiAgent* pet, CreatureObject* owner, CreatureObject* character, CreatureObject* patient, float range, int cost) {
		auto device = deviceRef.get();
		auto manager = AccountCompanionManager::instance();
		return device != nullptr && device->getStatus() == 1 && device->getControlledObject() == pet
			&& device->getCompanionCharacterID() == character->getObjectID() && pet->getLinkedCreature().get() == owner
			&& owner->getZone() == pet->getZone() && !pet->isDead() && !pet->isIncapacitated()
			&& manager->isCurrentSupport(pet->getObjectID(), token) && manager->getSettings(pet->getObjectID()).heal
			&& (patient == owner || patient == pet || (owner->isGrouped() && owner->getGroupID() == patient->getGroupID()))
			&& inReach(pet, patient, range) && hasMind(pet, cost);
	}

	static bool hasMind(AiAgent* pet, int cost) {
		return pet->getHAM(CreatureAttribute::MIND) > pet->calculateCostAdjustment(CreatureAttribute::FOCUS, cost);
	}

	static void payMind(AiAgent* pet, int cost) {
		pet->inflictDamage(pet, CreatureAttribute::MIND, pet->calculateCostAdjustment(CreatureAttribute::FOCUS, cost), false);
	}

	static void tell(AiAgent* pet, CreatureObject* owner, CreatureObject* patient, const String& toPatient, const String& toOwner) {
		if (patient->isPlayerCreature())
			patient->sendSystemMessage(toPatient);

		if (patient != owner)
			owner->sendSystemMessage(toOwner);
	}

	// --- medicine from the character's own inventory ---

	// Callers hold the stored character. Treatment and the supply display
	// both use only directly carried packs within the character's skill.
	static PharmaceuticalObject* usablePack(SceneObject* item, int medicineUse) {
		if (item == nullptr || !item->isPharmaceuticalObject())
			return nullptr;

		auto pack = cast<PharmaceuticalObject*>(item);
		return pack->getUseCount() > 0 && pack->getMedicineUseRequired() <= medicineUse ? pack : nullptr;
	}

	using PackFilter = bool (*)(PharmaceuticalObject*, int);

	template <class T>
	static ManagedReference<T*> findPack(CreatureObject* character, PackFilter matches, int pools = 0) {
		// Callers hold no lock here, so a plain lock: a cross-lock needs the pet held, and with it unheld the engine
		// unlocks and relocks a lock this thread never took (and can leave the pet locked for good).
		Locker clock(character);

		SceneObject* inventory = character->getInventory();

		if (inventory == nullptr)
			return nullptr;

		int medicineUse = character->getSkillMod("healing_ability");

		for (int i = 0; i < inventory->getContainerObjectsSize(); ++i) {
			auto pharma = usablePack(inventory->getContainerObject(i), medicineUse);
			if (pharma != nullptr && matches(pharma, pools))
				return cast<T*>(pharma);
		}

		return nullptr;
	}

	enum { HEALTH_POOL = 1, ACTION_POOL = 2 };

	static bool isStim(PharmaceuticalObject* pharma, int pools) {
		if (!pharma->isStimPack() || pharma->isRangedStimPack() || pharma->isPetStimPack() || pharma->isDroidRepairKit())
			return false;

		auto stim = cast<StimPack*>(pharma);
		if (stim->getEffectiveness() <= 0)
			return false;
		auto attributes = stim->getAttributes();
		return ((pools & HEALTH_POOL) && attributes.contains(CreatureAttribute::HEALTH))
			|| ((pools & ACTION_POOL) && attributes.contains(CreatureAttribute::ACTION));
	}

	static bool isPoisonCure(PharmaceuticalObject* pharma, int) {
		return pharma->isCurePack() && cast<CurePack*>(pharma)->getState() == CreatureState::POISONED;
	}

	static bool isDiseaseCure(PharmaceuticalObject* pharma, int) {
		return pharma->isCurePack() && cast<CurePack*>(pharma)->getState() == CreatureState::DISEASED;
	}

	static bool isRevive(PharmaceuticalObject* pharma, int) {
		return pharma->isRevivePack();
	}

	static bool isWoundMedicine(PharmaceuticalObject* pharma, int attribute) {
		if (!pharma->isWoundPack())
			return false;
		auto pack = cast<WoundPack*>(pharma);
		return !pack->isDroidReconstructionKit() && pack->getAttribute() == attribute && pack->getEffectiveness() > 0;
	}

	static bool isEnhancement(PharmaceuticalObject* pharma, int attribute) {
		if (!pharma->isEnhancePack())
			return false;
		auto pack = cast<EnhancePack*>(pharma);
		return pack->getAttribute() == attribute && pack->getEffectiveness() > 0 && pack->getDuration() > 0;
	}

	static int64 doses(CreatureObject* character, PackFilter matches, int selection = HEALTH_POOL | ACTION_POOL) {
		auto inventory = character->getInventory();
		int medicineUse = character->getSkillMod("healing_ability");
		int64 total = 0;
		for (int i = 0; inventory != nullptr && i < inventory->getContainerObjectsSize(); ++i) {
			auto pack = usablePack(inventory->getContainerObject(i), medicineUse);
			if (pack != nullptr && matches(pack, selection))
				total += pack->getUseCount();
		}
		return total;
	}

public:
	// Caller holds the character lock. Only usable, directly carried doses
	// count toward readiness, emergency reserves or a resupply target.
	static int64 usableStimDoses(CreatureObject* character) {
		return character != nullptr ? doses(character, isStim) : 0;
	}

	// As for usableStimDoses, the caller locks the stored character.
	static String missingDoctorPacks(CreatureObject* character, const CompanionSettings& settings) {
		String missing;
		if (character == nullptr)
			return missing;
		if (settings.wounds) {
			bool stocked = false;
			for (int attr = 0; attr < CreatureAttribute::MIND && !stocked; ++attr)
				stocked = doses(character, isWoundMedicine, attr) > 0;
			if (!stocked)
				missing = "No wound packs";
		}
		for (int attr = 0; attr < CreatureAttribute::MIND; ++attr) {
			if ((settings.buffMask & (1 << attr)) && doses(character, isEnhancement, attr) == 0) {
				missing += missing.isEmpty() ? "No " : ", no ";
				missing += CreatureAttribute::getName(attr, true) + " buff packs";
			}
		}
		return missing;
	}

	// Show the exact packs needed for the enabled treatments, including
	// a zero when a selected enhancement needs resupplying.
	static String describeDoctorCare(CreatureObject* character, const CompanionSettings& settings) {
		String care = settings.wounds ? "Wound care On" : "Wound care Off";
		if (settings.wounds) {
			String stock;
			for (int attr = 0; attr < CreatureAttribute::MIND; ++attr) {
				auto count = doses(character, isWoundMedicine, attr);
				if (count > 0) {
					if (!stock.isEmpty())
						stock += ", ";
					stock += CreatureAttribute::getName(attr, true) + " " + String::valueOf(count);
				}
			}
			care += stock.isEmpty() ? String(" (no packs)") : " (" + stock + ")";
		}
		for (int attr = 0; attr < CreatureAttribute::MIND; ++attr)
			if (settings.buffMask & (1 << attr))
				care += " | Buff " + CreatureAttribute::getName(attr, true) + " " + String::valueOf(doses(character, isEnhancement, attr));
		return care;
	}

	// Called on demand with the stored character locked, never on the support timer.
	static String describeMedicine(CreatureObject* character, const CompanionAbilities& kit, bool healing) {
		String supplies;
		if (kit.knows("healDamage"))
			supplies += " | Stims " + String::valueOf(usableStimDoses(character));
		if (kit.knows("tendDamage"))
			supplies += " | Tend Damage";
		if (kit.knows("firstAid") || kit.knows("stopBleeding"))
			supplies += " | First aid";
		if (kit.knows("curePoison"))
			supplies += " | Poison cures " + String::valueOf(doses(character, isPoisonCure));
		if (kit.knows("cureDisease"))
			supplies += " | Disease cures " + String::valueOf(doses(character, isDiseaseCure));
		if (kit.knows("revivePlayer"))
			supplies += " | Revives " + String::valueOf(doses(character, isRevive));
		if (supplies.isEmpty())
			return "";
		if (!healing)
			return "Healing off" + supplies;
		return "Medic | Heal at " + String::valueOf(AccountCompanionManager::healingThreshold(character)) + "%" + supplies;
	}

private:
	// Gear transfers hold the stored character. Never wait for it or the pack
	// while holding medic and patient. Keep both locked from final check to debit.
	class MedicineLock {
		CreatureObject* siteOwner = nullptr;
		CreatureObject* character = nullptr;
		PharmaceuticalObject* held = nullptr;
	public:
		MedicineLock(CreatureObject* source, PharmaceuticalObject* pack, CreatureObject* owner = nullptr) {
			// A doctor treating someone else also checks the owner's
			// location. Never wait for a third creature under two locks.
			if (owner != nullptr && !owner->isLockedByCurrentThread()) {
				if (!owner->tryWLock())
					return;
				siteOwner = owner;
			}
			if (pack == nullptr || !source->tryWLock())
				return;
			character = source;
			if (pack->tryWLock())
				held = pack;
		}
		MedicineLock(const MedicineLock&) = delete;
		MedicineLock& operator=(const MedicineLock&) = delete;
		~MedicineLock() {
			if (held != nullptr)
				held->unlock();
			if (character != nullptr)
				character->unlock();
			if (siteOwner != nullptr)
				siteOwner->unlock();
		}
		bool locked() const { return held != nullptr; }
		bool usable() const {
			return held != nullptr && held->getUseCount() > 0 && character->getInventory() != nullptr
				&& held->getParent().get() == character->getInventory()
				&& held->getMedicineUseRequired() <= character->getSkillMod("healing_ability");
		}
		// Only scan the other packs at the end of a stack. Decide under the
		// same lock as the debit so swapping supplies can't cause a false alert.
		bool consume(PackFilter matches, int selection = HEALTH_POOL | ACTION_POOL) const {
			bool last = held->getUseCount() == 1 && doses(character, matches, selection) == 1;
			// decreaseUseCount destroys a spent pack, but destroyObjectFromWorld
			// cannot unlink it from an offline character with no zone.
			if (held->getUseCount() == 1 && held->getZone() == nullptr)
				character->getInventory()->removeObject(held, nullptr, false);
			held->decreaseUseCount(1, false);
			return last;
		}
	};

	static bool transferableStim(CreatureObject* owner, SceneObject* inventory, PharmaceuticalObject* pack) {
		return pack != nullptr && pack->getParent().get() == inventory && pack->isASubChildOf(owner)
			&& isStim(pack, HEALTH_POOL | ACTION_POOL) && !pack->isNoTrade() && !pack->isForceNoTrade()
			&& pack->getContainerObjectsSize() == 0 && pack->checkContainerPermission(owner, ContainerPermissions::MOVECONTAINER);
	}

	// Move at most one whole pack per pass. The initial count only avoids
	// searching the owner's inventory when the medic is already stocked.
	void resupply(AiAgent* pet, CreatureObject* owner, CreatureObject* character, int target) {
		if ((target != 2 && target != 5 && target != 10) || character == owner
				|| pet->isInCombat() || owner->isInCombat() || !inReach(pet, owner, 7.f))
			return;

		int64 needed;
		int skill;
		{
			Locker clock(character);
			needed = target - usableStimDoses(character);
			skill = character->getSkillMod("healing_ability");
		}
		if (needed <= 0)
			return;

		Locker plock(pet);
		Locker olock(owner, pet);
		auto manager = AccountCompanionManager::instance();
		auto device = deviceRef.get();
		auto player = owner->getPlayerObject();
		auto source = owner->getInventory();
		auto datapad = owner->getDatapad();
		if (!manager->isEnabled() || player == nullptr || !player->isOnline() || player->isLoggingOut()
				|| owner->isDead() || owner->isIncapacitated() || owner->isInCombat() || owner->containsActiveSession(SessionFacadeType::TRADE)
				|| pet->isDead() || pet->isIncapacitated() || pet->isInCombat() || !inReach(pet, owner, 7.f)
				|| pet->getParentID() != owner->getParentID() || pet->getLinkedCreature().get() != owner
				|| device == nullptr || datapad == nullptr || device->getParent().get() != datapad || !device->isAccountCompanion()
				|| device->getStatus() != 1 || device->getControlledObject() != pet || device->getCompanionCharacterID() != character->getObjectID()
				|| !manager->isCurrentSupport(pet->getObjectID(), token) || !manager->isCompanionOut(character->getObjectID())
				|| source == nullptr || !source->checkContainerPermission(owner, ContainerPermissions::MOVEOUT)
				|| !CollisionManager::checkLineOfSight(pet, owner))
			return;

		// Prefer the largest eligible pack that fits. Never split stacks,
		// open nested containers or take a no-trade item.
		ManagedReference<PharmaceuticalObject*> pack;
		for (int i = 0; i < source->getContainerObjectsSize(); ++i) {
			auto item = usablePack(source->getContainerObject(i), skill);
			if (item == nullptr || item->getUseCount() > needed || (pack != nullptr && item->getUseCount() <= pack->getUseCount())
					|| !transferableStim(owner, source, item))
				continue;
			pack = item;
		}
		if (pack == nullptr)
			return;

		MedicineLock medicine(character, pack);
		if (!medicine.locked())
			return;
		auto alt = character->getPlayerObject();
		auto destination = character->getInventory();
		const auto settings = manager->getSettings(pet->getObjectID());
		if (!settings.heal || settings.restock != target || !manager->getKit(pet->getObjectID()).knows("healDamage")
				|| alt == nullptr || alt->getAccountID() != player->getAccountID() || !alt->isOffline() || character->getZone() != nullptr
				|| character->containsActiveSession(SessionFacadeType::TRADE) || destination == nullptr || destination == source
				|| !destination->checkContainerPermission(character, ContainerPermissions::MOVEIN)
				|| !usablePack(pack, character->getSkillMod("healing_ability")) || !transferableStim(owner, source, pack))
			return;

		const int64 count = usableStimDoses(character);
		const int charges = pack->getUseCount();
		String why;
		if (count + charges > target || destination->canAddObject(pack, -1, why) != 0 || !destination->transferObject(pack, -1, false))
			return;
		pack->sendDestroyTo(owner);
		owner->sendSystemMessage(character->getFirstName() + " resupplied from your inventory: " + pack->getDisplayedName()
			+ " (" + String::valueOf(charges) + (charges == 1 ? " dose). Stims " : " doses). Stims ")
			+ String::valueOf(count + charges) + "/" + String::valueOf(target) + ".");
	}

	static void awardMedicalXp(CreatureObject* character, AiAgent* pet, CreatureObject* patient, int amount) {
		if (amount <= 0)
			return;

		auto zoneServer = pet->getZoneServer();

		if (zoneServer == nullptr)
			return;

		Locker clock(character); // callers released the pet first: plain lock, see findPack
		const int gained = zoneServer->getPlayerManager()->awardExperience(character, "medical", amount, false);
		auto owner = pet->getLinkedCreature().get();
		if (gained > 0 && patient != pet && owner != nullptr)
			CompanionCrew::gain(character, owner->getObjectID(), 1);
	}

	// --- the brain ---

	struct Injury {
		CreatureObject* patient;
		float severity;
		int pools;
		bool urgent() const { return severity >= 0.75f; }
	};

	// Caller holds the patient. A mind-only incap needs other help. Only
	// spend an injury stim on an incap if it restores a depleted pool.
	static Injury assess(CreatureObject* patient, float threshold) {
		Injury result{patient, 0.f, 0};
		if (patient->isDead() || (!patient->isIncapacitated() && !patient->checkCooldownRecovery("companion_treated")))
			return result;

		const float health = getHurtFraction(patient, CreatureAttribute::HEALTH);
		const float action = getHurtFraction(patient, CreatureAttribute::ACTION);
		const float minimum = patient->isIncapacitated() ? 1.f : threshold;
		if (health >= minimum)
			result.pools |= HEALTH_POOL;
		if (action >= minimum)
			result.pools |= ACTION_POOL;
		if (result.pools != 0)
			result.severity = patient->isIncapacitated() ? 2.f : Math::max(health, action);
		return result;
	}

	bool support(AiAgent* pet, CreatureObject* owner, CreatureObject* character, const CompanionAbilities& kit) {
		Vector<ManagedReference<CreatureObject*> > patients;
		getPatients(pet, owner, patients);

		std::vector<Injury> injuries;
		float threshold = 0.f;
		if ((kit.knows("healDamage") || kit.knows("tendDamage")) && pet->checkCooldownRecovery("companion_heal")) {
			// Check the personal preference once per pass. The patients vector
			// keeps every candidate alive until treatment finishes.
			{
				Locker clock(character);
				threshold = (100 - AccountCompanionManager::healingThreshold(character)) / 100.f;
			}
			for (int i = 0; i < patients.size(); ++i) {
				CreatureObject* patient = patients.get(i);
				if (!inReach(pet, patient, RANGE))
					continue;
				Locker tlock(patient);
				auto injury = assess(patient, threshold);
				if (injury.pools != 0)
					injuries.push_back(injury);
			}
			const auto preferred = AccountCompanionManager::instance()->getSettings(pet->getObjectID()).patientID;
			std::stable_sort(injuries.begin(), injuries.end(), [preferred](const Injury& a, const Injury& b) {
				// Incaps and critical injuries always sort by clinical need.
				if (preferred && !a.urgent() && !b.urgent()) {
					const bool first = a.patient->getObjectID() == preferred;
					const bool second = b.patient->getObjectID() == preferred;
					if (first != second)
						return first;
				}
				return a.severity > b.severity;
			});
			for (const auto& injury : injuries) {
				if (!injury.urgent())
					break;
				if (heal(pet, owner, character, kit, injury, threshold))
					return true;
			}
		}

		if (kit.knows("revivePlayer") && pet->checkCooldownRecovery("companion_revive") && revive(pet, owner, character, patients))
			return true;

		if (pet->checkCooldownRecovery("companion_cure") && cure(pet, owner, character, kit, patients))
			return true;

		for (const auto& injury : injuries)
			if (!injury.urgent() && heal(pet, owner, character, kit, injury, threshold))
				return true;

		const auto settings = AccountCompanionManager::instance()->getSettings(pet->getObjectID());
		const bool wounds = settings.wounds && kit.knows("healWound");
		int buffs = settings.buffMask && kit.knows("healEnhance") ? settings.buffMask : 0;
		if (!settings.heal || (!wounds && !buffs) || pet->isInCombat() || !pet->checkCooldownRecovery("companion_doctor"))
			return false;

		// Skip inventory searches in the field. Snapshot under creature
		// locks, then release them before looking for a matching pack.
		uint64 room;
		{
			Locker lock(owner);
			room = owner->getParentID();
			if (owner->isInCombat() || owner->isDead() || owner->isIncapacitated() || !inReach(pet, owner, 7.f)
					|| pet->getParentID() != room || medicalRating(owner) <= 0)
				return false;
			for (int attr = 0; attr < CreatureAttribute::MIND; ++attr)
				if ((buffs & (1 << attr)) && owner->hasBuff(BuffCRC::getMedicalBuff(attr)))
					buffs &= ~(1 << attr);
		}

		// getPatients puts the owner first. Save optional enhancements for
		// the owner, after treating wounds and all more urgent needs.
		if (wounds && pet->isInRange(owner, 6.f)) {
			for (int i = 0; i < patients.size(); ++i) {
				auto patient = patients.get(i).get();
				int needed = 0;
				{
					Locker lock(patient);
					if (!inReach(pet, patient, 6.f) || patient->getParentID() != room || patient->isInCombat()
							|| patient->isDead() || patient->isIncapacitated())
						continue;
					for (int attr = 0; attr < CreatureAttribute::MIND; ++attr)
						if (patient->getWounds(attr) > 0)
							needed |= 1 << attr;
				}
				for (int attr = 0; attr < CreatureAttribute::MIND; ++attr)
					if ((needed & (1 << attr)) && doctor(pet, owner, character, patient, attr, false))
						return true;
			}
		}
		for (int attr = 0; attr < CreatureAttribute::MIND; ++attr)
			if ((buffs & (1 << attr)) && doctor(pet, owner, character, owner, attr, true))
				return true;
		return false;
	}

	// Structures and medical droids grant their rating to players only. Use
	// the owner's location, requiring the doctor and patient in the same
	// room. City bonuses by themselves never qualify as a treatment site.
	static int medicalRating(CreatureObject* owner) {
		const int building = owner->getSkillModOfType("private_medical_rating", SkillModManager::STRUCTURE);
		auto root = owner->getRootParent();
		if (building <= 0 && root != nullptr && root->isClientObject())
			return 0;
		const int site = building > 0 ? building : owner->getSkillModOfType("private_medical_rating", SkillModManager::DROID);
		return site > 0 ? site + owner->getSkillModOfType("private_medical_rating", SkillModManager::CITY) : 0;
	}

	bool doctor(AiAgent* pet, CreatureObject* owner, CreatureObject* character, CreatureObject* patient, int attr, bool enhance) {
		const float range = enhance ? 7.f : 6.f;
		const int cost = enhance ? 150 : 50;
		const auto matches = enhance ? isEnhancement : isWoundMedicine;
		auto pack = findPack<PharmaceuticalObject>(character, matches, attr);
		if (pack == nullptr)
			return false;

		int amount = 0;
		bool depleted = false;
		{
			Locker plock(pet);
			Locker tlock(patient, pet);
			MedicineLock medicine(character, pack, owner);
			if (!medicine.usable() || !matches(pack, attr) || !canTreat(pet, owner, character, patient, range, cost)
					|| owner->isDead() || owner->isIncapacitated() || owner->isInCombat() || pet->isInCombat()
					|| patient->isDead() || patient->isIncapacitated() || patient->isInCombat()
					|| !inReach(pet, owner, range) || pet->getParentID() != owner->getParentID()
					|| patient->getParentID() != owner->getParentID() || !patient->isHealableBy(owner)
					|| !pet->checkCooldownRecovery("companion_doctor") || !patient->checkCooldownRecovery("companion_aftercare")
					|| (patient != pet && !CollisionManager::checkLineOfSight(pet, patient)))
				return false;

			const int rating = medicalRating(owner);
			if (rating <= 0)
				return false;
			const auto settings = AccountCompanionManager::instance()->getSettings(pet->getObjectID());
			if (!settings.heal || (enhance ? !(settings.buffMask & (1 << attr)) : !settings.wounds))
				return false;
			// Match WoundPack / EnhancePack power, using the real doctor's
			// skill and the player's facility without changing either object.
			const float scale = patient->calculateBFRatio() * (100 + character->getSkillMod("healing_wound_treatment")) / 100.f;
			if (enhance) {
				if (patient != owner || patient->hasBuff(BuffCRC::getMedicalBuff(attr)))
					return false;
				auto buff = cast<EnhancePack*>(pack.get());
				const int power = (int)(buff->getEffectiveness() * scale * rating / 100.f);
				if (power <= 0)
					return false;
				amount = pet->getZoneServer()->getPlayerManager()->healEnhance(pet, patient, attr, power, buff->getDuration(), buff->getAbsorption());
			} else {
				if (patient->getWounds(attr) <= 0)
					return false;
				auto wound = cast<WoundPack*>(pack.get());
				const int power = (int)(wound->getEffectiveness() * scale * (1.f + rating / 100.f));
				if (power <= 0)
					return false;
				amount = patient->healWound(pet, attr, power);
			}
			if (amount <= 0)
				return false;

			const int delay = Math::max(3, (int)round(20.f - character->getSkillMod("healing_wound_speed") * 0.08f));
			pet->updateCooldownTimer("companion_doctor", delay * 1000);
			patient->updateCooldownTimer("companion_aftercare", PATIENT_DELAY_MS);
			payMind(pet, cost);
			depleted = medicine.consume(matches, attr);
			pet->doAnimation(patient == pet ? "heal_self" : "heal_other");
			patient->playEffect(enhance ? "clienteffect/healing_healenhance.cef" : "clienteffect/healing_healwound.cef", "");
		}

		awardMedicalXp(character, pet, patient, (int)round(amount * 2.5f));
		const String attribute = CreatureAttribute::getName(attr, true);
		if (enhance) {
			owner->sendSystemMessage(pet->getDisplayedName() + " enhances your " + attribute + " by " + String::valueOf(amount) + ".");
		} else {
			const String suffix = String::valueOf(amount) + " " + attribute + " wound damage.";
			tell(pet, owner, patient, pet->getDisplayedName() + " heals you for " + suffix,
				pet->getDisplayedName() + " heals " + patient->getDisplayedName() + " for " + suffix);
		}
		if (depleted)
			owner->sendSystemMessage(pet->getDisplayedName() + " is out of " + attribute + (enhance ? " enhancement packs." : " wound packs."));
		return true;
	}

	bool revive(AiAgent* pet, CreatureObject* owner, CreatureObject* character, Vector<ManagedReference<CreatureObject*> >& patients) {
		for (int i = 0; i < patients.size(); ++i) {
			CreatureObject* patient = patients.get(i);

			if (patient == pet || !patient->isPlayerCreature() || !inReach(pet, patient, REVIVE_RANGE))
				continue;

			Locker plock(pet);
			Locker tlock(patient, pet);

			if (!patient->isDead() || !patient->isResuscitable() || !hasMind(pet, REVIVE_MIND_COST))
				continue;

			tlock.release();
			plock.release();

			ManagedReference<RevivePack*> pack = findPack<RevivePack>(character, isRevive);

			if (pack == nullptr)
				return false;

			bool depleted;
			{
				Locker plock2(pet);
				Locker tlock2(patient, pet);
				MedicineLock medicine(character, pack);
				if (!patient->isDead() || !patient->isResuscitable() || !medicine.usable()
						|| !canTreat(pet, owner, character, patient, REVIVE_RANGE, REVIVE_MIND_COST))
					continue;

				// Dismiss the patient's pending clone choice, as with a GM revive.
				if (auto ghost = patient->getPlayerObject())
					ghost->removeSuiBoxType(SuiWindowType::CLONE_REQUEST);

				patient->healDamage(pet, CreatureAttribute::HEALTH, Math::max(1, (int) round(pack->getHealthHealed())));
				patient->healDamage(pet, CreatureAttribute::ACTION, Math::max(1, (int) round(pack->getActionHealed())));
				patient->healDamage(pet, CreatureAttribute::MIND, Math::max(1, (int) round(pack->getMindHealed())));
				patient->setPosture(CreaturePosture::UPRIGHT);
				patient->removeFeignedDeath();
				patient->notifyObservers(ObserverEventType::CREATUREREVIVED, pet, 0);
				payMind(pet, REVIVE_MIND_COST);
				pet->doAnimation("heal_other");
				pet->updateCooldownTimer("companion_revive", REVIVE_DELAY_MS);
				depleted = medicine.consume(isRevive);
			}

			awardMedicalXp(character, pet, patient, 250);

			tell(pet, owner, patient, pet->getDisplayedName() + " revives you.", pet->getDisplayedName() + " revives " + patient->getDisplayedName() + ".");
			if (depleted)
				owner->sendSystemMessage(pet->getDisplayedName() + " is out of resuscitation kits.");
			return true;
		}

		return false;
	}

	bool cure(AiAgent* pet, CreatureObject* owner, CreatureObject* character, const CompanionAbilities& kit, Vector<ManagedReference<CreatureObject*> >& patients) {
		bool firstAid = kit.knows("firstAid") || kit.knows("stopBleeding");
		bool poison = kit.knows("curePoison");
		bool disease = kit.knows("cureDisease");

		if (!firstAid && !poison && !disease)
			return false;

		for (int i = 0; i < patients.size(); ++i) {
			CreatureObject* patient = patients.get(i);

			if (!inReach(pet, patient, RANGE) || patient->isDead())
				continue;

			bool bleeding, poisoned, diseased;

			{
				Locker tlock(patient);
				bleeding = patient->isBleeding();
				poisoned = patient->isPoisoned();
				diseased = patient->isDiseased();
			}

			// Bleeding: first aid needs no medicine
			if (bleeding && firstAid) {
				Locker plock(pet);
				Locker tlock(patient, pet);
				int power = pet->getSkillMod("healing_injury_treatment") * 3;
				if (patient->isDead() || !patient->isBleeding() || power <= 0 ||
						!canTreat(pet, owner, character, patient, RANGE, FIRST_AID_MIND_COST))
					continue;

				patient->healDot(CreatureState::BLEEDING, power);
				payMind(pet, FIRST_AID_MIND_COST);
				pet->doAnimation("heal_other");
				pet->updateCooldownTimer("companion_cure", CURE_DELAY_MS);

				tell(pet, owner, patient, pet->getDisplayedName() + " treats your bleeding.", pet->getDisplayedName() + " treats " + patient->getDisplayedName() + "'s bleeding.");
				return true;
			}

			// Poison or disease: a cure pack
			uint64 state = 0;
			ManagedReference<CurePack*> pack;

			if (poisoned && poison) {
				state = CreatureState::POISONED;
				pack = findPack<CurePack>(character, isPoisonCure);
			}

			if (pack == nullptr && diseased && disease) {
				state = CreatureState::DISEASED;
				pack = findPack<CurePack>(character, isDiseaseCure);
			}

			if (pack == nullptr)
				continue;

			bool cleared, depleted;
			{
				Locker plock(pet);
				Locker tlock(patient, pet);
				MedicineLock medicine(character, pack);
				if (patient->isDead() || !medicine.usable()
						|| !(state == CreatureState::POISONED ? patient->isPoisoned() : patient->isDiseased())
						|| !canTreat(pet, owner, character, patient, RANGE, CURE_MIND_COST))
					continue;
				int power = pack->calculatePower(pet);
				if (power <= 0)
					continue;

				cleared = patient->healDot(state, power);
				payMind(pet, CURE_MIND_COST);
				pet->doAnimation("heal_other");
				pet->updateCooldownTimer("companion_cure", CURE_DELAY_MS);
				depleted = medicine.consume(state == CreatureState::POISONED ? isPoisonCure : isDiseaseCure);
			}

			String what = state == CreatureState::POISONED ? "poison" : "disease";
			String treatment = cleared ? " cures " : " reduces ";
			tell(pet, owner, patient, pet->getDisplayedName() + treatment + "your " + what + ".", pet->getDisplayedName() + treatment + patient->getDisplayedName() + "'s " + what + ".");
			if (depleted)
				owner->sendSystemMessage(pet->getDisplayedName() + " is out of " + what + " cures.");
			return true;
		}

		return false;
	}

	bool heal(AiAgent* pet, CreatureObject* owner, CreatureObject* character, const CompanionAbilities& kit, const Injury& injury, float threshold) {
		CreatureObject* target = injury.patient;
		ManagedReference<StimPack*> stim;
		if (kit.knows("healDamage"))
			stim = findPack<StimPack>(character, isStim, injury.pools);

		if (stim == nullptr && !kit.knows("tendDamage"))
			return false;

		int healed = 0;
		bool depleted = false;
		bool useStim = stim != nullptr;
		{
			Locker plock(pet);
			Locker tlock(target, pet);
			MedicineLock medicine(character, stim);
			// A second medic can finish the job between assessment and this lock.
			// Retry the next patient if the original need or medicine disappeared.
			const auto current = assess(target, threshold);
			if (current.pools == 0 || (injury.urgent() && !current.urgent()))
				return false;

			if (useStim) {
				if (!medicine.usable() || !isStim(stim, current.pools))
					return false;
				const int reserve = AccountCompanionManager::instance()->getSettings(pet->getObjectID()).reserve;
				if (!current.urgent() && reserve > 0 && usableStimDoses(character) <= reserve)
					useStim = false;
			}
			const int mindCost = useStim ? HEAL_MIND_COST : TEND_MIND_COST;
			if ((!useStim && !kit.knows("tendDamage")) || !canTreat(pet, owner, character, target, RANGE, mindCost))
				return false;

			int power;
			bool health = true, action = true;
			if (useStim) {
				power = stim->calculatePower(pet, target);
				auto attributes = stim->getAttributes();
				health = attributes.contains(CreatureAttribute::HEALTH);
				action = attributes.contains(CreatureAttribute::ACTION);
			} else {
				power = round((pet->getSkillMod("healing_injury_treatment") / 3.f + 20.f) * target->calculateBFRatio());
			}
			if (power <= 0)
				return false;

			if (health && getHurtFraction(target, CreatureAttribute::HEALTH) > 0.f)
				healed += target->healDamage(pet, CreatureAttribute::HEALTH, power);
			if (action && getHurtFraction(target, CreatureAttribute::ACTION) > 0.f)
				healed += target->healDamage(pet, CreatureAttribute::ACTION, power, true, healed == 0);
			if (healed <= 0)
				return false;

			target->updateCooldownTimer("companion_treated", PATIENT_DELAY_MS);
			payMind(pet, mindCost);
			pet->doAnimation(target == pet ? "heal_self" : "heal_other");
			pet->updateCooldownTimer("companion_heal", HEAL_DELAY_MS);
			if (useStim)
				depleted = medicine.consume(isStim);
		}

		awardMedicalXp(character, pet, target, healed);

		String how = useStim ? " heals " : " tends ";
		tell(pet, owner, target, pet->getDisplayedName() + how + "you for " + String::valueOf(healed) + ".", pet->getDisplayedName() + how + target->getDisplayedName() + " for " + String::valueOf(healed) + ".");
		if (depleted)
			owner->sendSystemMessage(pet->getDisplayedName() + " is out of stimpacks." + (kit.knows("tendDamage") ? " Tend Damage is still available." : ""));
		return true;
	}

	// Left behind out of a fight (owner ran off on a mount, went into a building the pet can't path
	// into, took an elevator): after a few ticks, put it next to the owner and follow on from there.
	void keepUp(AiAgent* pet, CreatureObject* owner) {
		Locker plock(pet);
		Locker olock(owner, pet);

		auto device = deviceRef.get();
		if (device == nullptr || device->getLastCommand() == PetManager::STAY ||
				pet->getZone() != owner->getZone() || pet->isInCombat() || owner->isInCombat() || pet->isSitting()) {
			behindTicks = 0;
			return;
		}

		ManagedReference<SceneObject*> ownerParent = owner->getParent().get();
		bool ownerInCell = ownerParent != nullptr && ownerParent->isCellObject();

		bool behind = !pet->isInRange(owner, CATCH_UP_RANGE);

		if (!behind && ownerInCell) {
			ManagedReference<SceneObject*> ownerBuilding = owner->getRootParent();
			ManagedReference<SceneObject*> petBuilding = pet->getRootParent();
			behind = petBuilding == nullptr || ownerBuilding == nullptr || petBuilding->getObjectID() != ownerBuilding->getObjectID();
		}

		if (!behind) {
			behindTicks = 0;
			return;
		}

		if (++behindTicks < CATCH_UP_TICKS)
			return;

		behindTicks = 0;

		uint64 cellID = ownerInCell ? ownerParent->getObjectID() : 0;
		const Vector3& pos = ownerInCell ? owner->getPosition() : owner->getWorldPosition();

		pet->clearCurrentPath();
		pet->teleport(pos.getX(), pos.getZ(), pos.getY(), cellID);

		if (ownerInCell)
			ownerParent->broadcastObject(pet, true);
	}

	// --- other work: loot and harvest the owner's (or the group's) kills, out of a fight ---

	void work(AiAgent* pet, CreatureObject* owner, CreatureObject* character, const CompanionSettings& settings) {
		if (!settings.loot && !settings.gather)
			return;

		if (pet->isInCombat() || owner->isInCombat() || pet->isSitting())
			return;

		Zone* zone = pet->getZone();

		if (zone == nullptr)
			return;

		auto inRange = SortedVector<ManagedReference<TreeEntry*> >();
		inRange.setAllowDuplicateInsertPlan();

		zone->getInRangeObjects(pet->getWorldPositionX(), pet->getWorldPositionZ(), pet->getWorldPositionY(), WORK_RANGE, &inRange, true);

		for (int i = 0; i < inRange.size(); ++i) {
			SceneObject* object = static_cast<SceneObject*>(inRange.get(i).get());

			if (object == nullptr || !object->isAiAgent() || object == pet)
				continue;

			ManagedReference<AiAgent*> corpse = object->asAiAgent();

			if (corpse == nullptr || !corpse->isDead() || corpse->isPet() || !pet->isInRange(corpse, WORK_RANGE))
				continue;

			if (!isOwnersKill(corpse, owner))
				continue;

			// One job per tick, like a player working through the kills
			if (settings.loot && loot(pet, owner, corpse))
				return;

			if (settings.gather && character != nullptr && harvest(pet, owner, character, corpse))
				return;
		}
	}

	static bool isOwnersKill(AiAgent* corpse, CreatureObject* owner) {
		SceneObject* inventory = corpse->getSlottedObject("inventory");

		if (inventory == nullptr || inventory->getContainerPermissions() == nullptr)
			return false;

		uint64 lootOwnerID = inventory->getContainerPermissions()->getOwnerID();

		return lootOwnerID == owner->getObjectID() || (owner->isGrouped() && owner->getGroupID() == lootOwnerID);
	}

	bool loot(AiAgent* pet, CreatureObject* owner, AiAgent* corpse) {
		uint64 id = corpse->getObjectID();

		if (looted.contains(id))
			return false;

		SceneObject* inventory = corpse->getSlottedObject("inventory");

		if (inventory == nullptr || (inventory->getContainerObjectsSize() == 0 && corpse->getCashCredits() <= 0))
			return false;

		looted.put(id);

		if (looted.size() > 200)
			looted.removeAll();

		auto zoneServer = pet->getZoneServer();

		if (zoneServer == nullptr)
			return false;

		owner->sendSystemMessage(pet->getDisplayedName() + " loots " + corpse->getDisplayedName() + " for you.");
		// lootAll cross-locks the corpse against the player, so the player must already be locked (as in /loot)
		Locker olock(owner);
		zoneServer->getPlayerManager()->lootAll(owner, corpse);

		return true;
	}

	// Like a scout's Harvest Corpse, with the companion's own skill; the resources go to the owner,
	// the scout XP to its character. It is its own harvest, so the owner can still harvest too.
	bool harvest(AiAgent* pet, CreatureObject* owner, CreatureObject* character, AiAgent* corpse) {
		uint64 id = corpse->getObjectID();

		if (!corpse->isCreature() || harvested.contains(id) || !pet->isInRange(corpse, HARVEST_RANGE))
			return false;

		Creature* creature = cast<Creature*>(corpse);

		if (creature == nullptr || !creature->hasOrganics())
			return false;

		int harvestSkill = pet->getSkillMod("creature_harvesting");

		if (harvestSkill < 1 || !character->hasSkill("outdoors_scout_novice"))
			return false;

		harvested.put(id);

		if (harvested.size() > 200)
			harvested.removeAll();

		Vector<int> kinds;

		if (creature->getMeatMax() > 0 && !creature->getMeatType().isEmpty())
			kinds.add(0);

		if (creature->getHideMax() > 0 && !creature->getHideType().isEmpty())
			kinds.add(1);

		if (creature->getBoneMax() > 0 && !creature->getBoneType().isEmpty())
			kinds.add(2);

		if (kinds.size() == 0)
			return false;

		String resType;
		float quantity = 0;

		switch (kinds.get(System::random(kinds.size() - 1))) {
		case 0: resType = creature->getMeatType(); quantity = creature->getMeatMax(); break;
		case 1: resType = creature->getHideType(); quantity = creature->getHideMax(); break;
		default: resType = creature->getBoneType(); quantity = creature->getBoneMax(); break;
		}

		auto zoneServer = pet->getZoneServer();
		Zone* zone = pet->getZone();

		if (zoneServer == nullptr || zone == nullptr)
			return false;

		ManagedReference<ResourceManager*> resourceManager = zoneServer->getResourceManager();
		ManagedReference<ResourceSpawn*> resourceSpawn = resourceManager->getCurrentSpawn(resType, zone->getZoneName());

		if (resourceSpawn == nullptr)
			return false;

		int extracted = Math::max(int(quantity * float(harvestSkill) / 100.0f), 3);
		float density = resourceSpawn->getDensityAt(zone->getZoneName(), pet->getPositionX(), pet->getPositionY());

		if (density > 0.75f)
			extracted = int(extracted * 1.25f);
		else if (density > 0.25f && density <= 0.50f)
			extracted = int(extracted * 0.75f);
		else if (density <= 0.25f)
			extracted = int(extracted * 0.50f);

		if (creature->getParent().get() != nullptr)
			extracted = 1;

		extracted = Math::max(extracted, 1);

		{
			Locker olock(owner);

			if (owner->isGrouped() && owner->getGroup() != nullptr)
				extracted = Math::max(1, int(extracted * owner->getGroup()->getGroupHarvestModifier(owner)));

			TransactionLog trx(TrxCode::HARVESTED, owner, resourceSpawn);
			resourceManager->harvestResourceToPlayer(trx, owner, resourceSpawn, extracted);
			trx.commit();

			owner->sendSystemMessage(pet->getDisplayedName() + " harvests " + String::valueOf(extracted) + " " + resourceSpawn->getFinalClass() + " from " + corpse->getDisplayedName() + " for you.");
		}

		{
			Locker clock(creature);
			creature->addAlreadyHarvested(pet);
		}

		{
			Locker clock(character);
			zoneServer->getPlayerManager()->awardExperience(character, "scout", creature->getLevel() * 5 + 19, false);
		}

		return true;
	}

	// Sit down to recover between fights, like a player would; get up for a fight or to follow.
	void rest(AiAgent* pet, CreatureObject* owner, bool busy) {
		Locker plock(pet);

		bool fighting = pet->isInCombat() || owner->isInCombat();
		bool tooFar = !pet->isInRange(owner, REST_LEASH);
		float action = 1.f - getHurtFraction(pet, CreatureAttribute::ACTION);
		float mind = 1.f - getHurtFraction(pet, CreatureAttribute::MIND);
		float health = 1.f - getHurtFraction(pet, CreatureAttribute::HEALTH);

		if (pet->isSitting()) {
			if (fighting || tooFar || busy || (action >= REST_UNTIL && mind >= REST_UNTIL && health >= REST_UNTIL))
				pet->setPosture(CreaturePosture::UPRIGHT, true);

			return;
		}

		if (!fighting && !tooFar && !busy && (action < REST_BELOW || mind < REST_BELOW || health < REST_BELOW) && pet->getPosture() == CreaturePosture::UPRIGHT)
			pet->setPosture(CreaturePosture::SITTING, true);
	}
};

#endif /* COMPANIONSUPPORTTASK_H_ */
