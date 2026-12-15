#ifndef COMPANIONGEARADVICE_H_
#define COMPANIONGEARADVICE_H_

#include "CompanionSettings.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/scene/TransferErrorCode.h"
#include "server/zone/objects/tangible/weapon/WeaponObject.h"
#include "server/zone/objects/tangible/wearables/ArmorObject.h"

// Read-only, under the owner's and the alt's locks. The normal Give and
// Wear actions still validate the actual item and destination on selection.
class CompanionGearAdvice {
	struct Attack {
		int rate = 0;
		int accuracy = 0;
		bool preferred = false;
	};

	static Attack evaluate(CreatureObject* character, WeaponObject* weapon, int role) {
		Attack result;
		if (weapon == nullptr || weapon->isBroken() || weapon->isJediWeapon() ||
				weapon->isThrownWeapon() || weapon->isMineWeapon() || weapon->isHeavyWeapon() ||
				weapon->isSpecialHeavyWeapon() || (!weapon->isMeleeWeapon() && !weapon->isRangedWeapon()) ||
				!weapon->isCertifiedFor(character))
			return result;

		// Estimate sustained basic attacks. No temporary power-ups, specials,
		// hit rolls or target resistances. Compare accuracy only to break ties.
		float damage = (weapon->getMinDamage(false) + weapon->getMaxDamage(false)) * 0.5f;
		const auto damageMods = weapon->getDamageModifiers();
		for (int i = 0; i < damageMods->size(); ++i)
			damage += character->getSkillMod(damageMods->get(i));

		const bool ranged = weapon->isRangedWeapon();
		int speed = character->getSkillMod(ranged ? "ranged_speed" : "melee_speed");
		const auto speedMods = weapon->getSpeedModifiers();
		for (int i = 0; i < speedMods->size(); ++i)
			speed += character->getSkillMod(speedMods->get(i));
		const float seconds = Math::max(1.f, (1.f - speed / 100.f) * weapon->getAttackSpeed(false));
		result.rate = (int)round(damage / seconds);
		const auto accuracyMods = weapon->getCreatureAccuracyModifiers();
		for (int i = 0; i < accuracyMods->size(); ++i)
			result.accuracy += character->getSkillMod(accuracyMods->get(i));

		switch (role) {
		case CompanionSettings::TANK:
		case CompanionSettings::MELEE:
			result.preferred = !ranged;
			break;
		case CompanionSettings::RANGED:
		case CompanionSettings::SUPPORT:
			result.preferred = ranged;
			break;
		default:
			// Auto and control can work at either distance. Favor a trained style.
			result.preferred = result.accuracy > 0;
		}
		return result;
	}

	static bool better(const Attack& candidate, const Attack& current) {
		if (candidate.rate <= 0)
			return false;
		if (candidate.preferred != current.preferred)
			return candidate.preferred;
		if (candidate.rate != current.rate)
			return candidate.rate > current.rate;
		return candidate.accuracy > current.accuracy;
	}

	// Compare like slots only. Do not suggest displacing several pieces,
	// losing a protection rating or trading away either common resistance.
	static int armorGain(CreatureObject* character, ArmorObject* armor) {
		auto slots = armor->getArrangementDescriptor(0);
		ArmorObject* previous = nullptr;
		for (int i = 0; i < slots->size(); ++i) {
			SceneObject* occupied = character->getSlottedObject(slots->get(i));
			if (occupied == nullptr)
				continue;
			if (!occupied->isArmorObject() || (previous != nullptr && previous != occupied))
				return 0;
			previous = cast<ArmorObject*>(occupied);
		}

		float kinetic = armor->getKinetic();
		float energy = armor->getEnergy();
		if (previous != nullptr && !previous->isBroken()) {
			if (armor->getRating() < previous->getRating())
				return 0;
			kinetic -= previous->getKinetic();
			energy -= previous->getEnergy();
		}
		return kinetic < 0 || energy < 0 ? 0 : (int)round(kinetic + energy);
	}

public:
	static String describe(CreatureObject* owner, CreatureObject* character, const CompanionSettings& settings) {
		if (owner == nullptr || character == nullptr || character->getInventory() == nullptr || character->getPlayerObject() == nullptr)
			return "Gear unavailable.";

		ManagedReference<WeaponObject*> equipped = character->getWeapon();
		const auto current = evaluate(character, equipped, settings.role);
		Attack best = current;
		int protection = 0;
		String attackAdvice, armorAdvice;
		SceneObject* inventory = character->getInventory();
		// Ties favor equipped gear first, then owned items over transfers.
		for (int pass = 0; pass < 2; ++pass) {
			SceneObject* bag = inventory;
			if (pass == 1)
				bag = owner->getInventory();
			if (bag == nullptr || (pass == 1 && (bag == inventory || inventory->isContainerFullRecursive())))
				continue;
			for (int i = 0; i < bag->getContainerObjectsSize(); ++i) {
				ManagedReference<SceneObject*> item = bag->getContainerObject(i);
				if (item == nullptr || item->getParent().get() != bag || (!item->isArmorObject() && !item->isWeaponObject()) ||
						item->isPsgArmorObject() || item->getArrangementDescriptorSize() == 0 ||
						item->getArrangementDescriptor(0)->size() == 0 || item->asTangibleObject()->isBroken())
					continue;

				String why;
				if (pass == 1 && (!item->canBeTransferred(inventory) || inventory->canAddObject(item, -1, why) != 0))
					continue;
				int result = character->canAddObject(item, 4, why);
				if (result != TransferErrorCode::SUCCESS && result != TransferErrorCode::SLOTOCCUPIED)
					continue;
				if (result == TransferErrorCode::SLOTOCCUPIED && inventory->getContainerObjectsSize() + pass >= inventory->getContainerVolumeLimit())
					continue;

				StringBuffer line;
				line << "Consider " << item->getDisplayedName() << (pass == 0 ? " (carried)" : " (your inventory)");
				if (item->isArmorObject()) {
					auto armor = cast<ArmorObject*>(item.get());
					int gain = armorGain(character, armor);
					if (gain <= protection)
						continue;
					protection = gain;
					line << " for " << (int)round(armor->getKinetic()) << "% kinetic and " << (int)round(armor->getEnergy()) << "% energy protection.";
					armorAdvice = line.toString();
				} else {
					auto weapon = cast<WeaponObject*>(item.get());
					const auto candidate = evaluate(character, weapon, settings.role);
					if (!better(candidate, best))
						continue;
					best = candidate;
					line << " for " << (weapon->isRangedWeapon() ? "ranged" : "melee") << " combat, ";
					if (candidate.preferred && !current.preferred)
						line << "better style fit, ";
					else if (candidate.rate == current.rate)
						line << "higher trained accuracy, ";
					line << "estimated " << candidate.rate << " damage/s";
					if (current.rate > 0)
						line << " vs " << current.rate << " now";
					line << ".";
					attackAdvice = line.toString();
				}
			}
		}
		if (!armorAdvice.isEmpty() && (settings.role == CompanionSettings::TANK || attackAdvice.isEmpty()))
			return armorAdvice;
		if (!attackAdvice.isEmpty())
			return attackAdvice;
		return "No clear equipment upgrade in either inventory.";
	}
};

#endif
