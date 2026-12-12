/*
 * SoloHouseSignMenuComponent.h
 *
 * Solo (goal 7, nge_house_signs mod; Claude 2026-12-12): NGE's event house signs (the "skillmod" sign items: Ewok
 * Festival of Love, Empire Day and Remembrance Day 2009, Galactic Moon Festival, Chronicle Master, Witches of
 * Dathomir). Used from the owner's inventory while standing inside a house they own, the item swaps that house's
 * sign for its NGE sign:
 *
 * - a hanging sign goes where the house's address sign hangs (the "house_address.iff" entry of the building
 *   template's shopSigns);
 * - a standing sign goes where the merchant shop signs stand (the "shop_sign_s01.iff" entry).
 *
 * The swap is the stock BuildingObject::changeSign (the same call as the structure terminal's Change Sign list), so
 * the sign keeps the house's name, and Change Sign on the terminal still goes back to a stock sign. The item is kept
 * and can be used again, on this house or another.
 *
 * Header only (the build globs .cpp files at configure time).
 */

#ifndef SOLOHOUSESIGNMENUCOMPONENT_H_
#define SOLOHOUSESIGNMENUCOMPONENT_H_

#include "server/zone/objects/tangible/components/TangibleObjectMenuComponent.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/building/BuildingObject.h"
#include "server/zone/objects/tangible/sign/SignObject.h"
#include "server/zone/packets/object/ObjectMenuResponse.h"
#include "templates/SharedObjectTemplate.h"
#include "templates/building/SharedBuildingObjectTemplate.h"
#include "templates/building/SignTemplate.h"

class SoloHouseSignMenuComponent : public TangibleObjectMenuComponent {
	struct SoloSign {
		const char* item;	// end of the item template path
		const char* sign;	// sign object template
		bool hanging;
	};

	static const SoloSign* findSign(SceneObject* item) {
		static const SoloSign signs[] = {
			{"/skillmod_efol_hanging_sign.iff", "object/tangible/sign/player/efol_hanging_sign_01.iff", true},
			{"/skillmod_efol_standing_sign.iff", "object/tangible/sign/player/efol_standing_sign_01.iff", false},
			{"/skillmod_empire_day_2009_hanging_sign.iff", "object/tangible/sign/player/imperial_empire_day_2009_sign_hanging.iff", true},
			{"/skillmod_empire_day_2009_standing_sign.iff", "object/tangible/sign/player/imperial_empire_day_2009_sign_standing.iff", false},
			{"/skillmod_halloween_event_hanging_sign.iff", "object/tangible/sign/player/house_address_halloween_sign.iff", true},
			{"/skillmod_halloween_event_standing_sign.iff", "object/tangible/sign/player/shop_sign_halloween_sign.iff", false},
			{"/skillmod_pgc_hanging_sign.iff", "object/tangible/sign/player/pgc_sign_hanging.iff", true},
			{"/skillmod_pgc_standing_sign.iff", "object/tangible/sign/player/pgc_sign_standing.iff", false},
			{"/skillmod_remembrance_day_2009_hanging_sign.iff", "object/tangible/sign/player/rebel_remembrance_day_2009_sign_hanging.iff", true},
			{"/skillmod_remembrance_day_2009_standing_sign.iff", "object/tangible/sign/player/rebel_remembrance_day_2009_sign_standing.iff", false},
			{"/skillmod_wod_sm_banner_s01_sign.iff", "object/tangible/sign/player/wod_sm_banner_sign_01.iff", false},
			{"/skillmod_wod_sm_banner_s02_sign.iff", "object/tangible/sign/player/wod_sm_banner_sign_02.iff", false},
			{"/skillmod_wod_sm_banner_s03_sign.iff", "object/tangible/sign/player/wod_sm_banner_sign_03.iff", false},
			{"/skillmod_wod_sm_hanging_sign.iff", "object/tangible/sign/player/wod_sm_hanging_sign_01.iff", true},
			{"/skillmod_wod_sm_standing_sign.iff", "object/tangible/sign/player/wod_sm_standing_sign_01.iff", false},
		};

		SharedObjectTemplate* tpl = item->getObjectTemplate();

		if (tpl == nullptr)
			return nullptr;

		const String& path = tpl->getFullTemplateString();

		for (const auto& s : signs) {
			if (path.endsWith(s.item))
				return &s;
		}

		return nullptr;
	}

public:
	void fillObjectMenuResponse(SceneObject* sceneObject, ObjectMenuResponse* menuResponse, CreatureObject* player) const {
		TangibleObjectMenuComponent::fillObjectMenuResponse(sceneObject, menuResponse, player);

		if (sceneObject->isASubChildOf(player))
			menuResponse->addRadialMenuItem(20, 3, "@ui_radial:item_use");
	}

	int handleObjectMenuSelect(SceneObject* sceneObject, CreatureObject* player, byte selectedID) const {
		if (selectedID != 20)
			return TangibleObjectMenuComponent::handleObjectMenuSelect(sceneObject, player, selectedID);

		if (player == nullptr || !player->isPlayerCreature() || !sceneObject->isASubChildOf(player))
			return 0;

		const SoloSign* sign = findSign(sceneObject);

		if (sign == nullptr)
			return 0;

		ManagedReference<SceneObject*> root = player->getRootParent();

		if (root == nullptr || !root->isBuildingObject()) {
			player->sendSystemMessage("You must be inside a house you own to use this.");
			return 0;
		}

		BuildingObject* building = root.castTo<BuildingObject*>();

		if (building->isCivicStructure() || building->isGCWBase() || !building->isOwnerOf(player)) {
			player->sendSystemMessage("You must be inside a house you own to use this.");
			return 0;
		}

		SharedBuildingObjectTemplate* buildingTemplate = dynamic_cast<SharedBuildingObjectTemplate*>(building->getObjectTemplate());
		const SignTemplate* place = nullptr;

		for (int i = 0; buildingTemplate != nullptr && i < buildingTemplate->getShopSignsSize(); i++) {
			const SignTemplate* s = buildingTemplate->getShopSign(i);
			const String& file = s->getTemplateFile();

			if (sign->hanging ? file == "object/tangible/sign/player/house_address.iff" : file.endsWith("/shop_sign_s01.iff")) {
				place = s;
				break;
			}
		}

		if (place == nullptr) {
			player->sendSystemMessage(sign->hanging ? "This structure has no place for a hanging sign." : "This structure has no place for a standing sign.");
			return 0;
		}

		SignObject* current = building->getSignObject();

		if (current != nullptr && current->getObjectTemplate() != nullptr && current->getObjectTemplate()->getFullTemplateString() == sign->sign) {
			player->sendSystemMessage("This structure already shows that sign.");
			return 0;
		}

		SignTemplate config(*place);
		config.setTemplateFile(sign->sign);

		Locker clocker(building, player);

		building->changeSign(&config);

		clocker.release();

		SignObject* changed = building->getSignObject();

		if (changed == nullptr || changed->getObjectTemplate() == nullptr || changed->getObjectTemplate()->getFullTemplateString() != sign->sign) {
			player->sendSystemMessage("The sign could not be changed.");
			return 0;
		}

		player->sendSystemMessage("Your structure's sign has been changed. The structure terminal's Change Sign option puts a standard sign back.");

		return 0;
	}
};

#endif /* SOLOHOUSESIGNMENUCOMPONENT_H_ */
