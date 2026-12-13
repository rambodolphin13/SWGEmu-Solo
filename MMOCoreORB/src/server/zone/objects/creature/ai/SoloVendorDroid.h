/*
 * SoloVendorDroid.h
 *
 * Solo (goal 7, DevKit/mods/nge_pets; Codex review 2026-12-12): a pet droid's damage comes from its combat module,
 * which only crafting adds, so a droid from an NGE vendor deed fought for 1-1. For those droids (creature template
 * nge_pet_*) with no module damage, use the creature template's damage. Crafted droids and modules are untouched.
 * Called when the deed makes the droid and whenever it is called, so droids made before the fix are corrected too.
 */

#ifndef SOLOVENDORDROID_H_
#define SOLOVENDORDROID_H_

#include "server/zone/objects/creature/ai/DroidObject.h"
#include "server/zone/objects/creature/ai/CreatureTemplate.h"

namespace SoloVendorDroid {
	inline bool applyTemplateDamage(DroidObject* droid) {
		if (droid == nullptr)
			return false;

		const CreatureTemplate* tmpl = droid->getCreatureTemplate();

		if (tmpl == nullptr || !tmpl->getTemplateName().beginsWith("nge_pet_") || tmpl->getDamageMin() <= 1)
			return false;

		// Module damage (or an earlier fix) already set: leave it.
		if (droid->getDamageMin() > 1 || droid->getDamageMax() > 1)
			return false;

		droid->setMinDamage(tmpl->getDamageMin());
		droid->setMaxDamage(tmpl->getDamageMax());
		droid->initDroidWeapons();
		return true;
	}
}

#endif /* SOLOVENDORDROID_H_ */
