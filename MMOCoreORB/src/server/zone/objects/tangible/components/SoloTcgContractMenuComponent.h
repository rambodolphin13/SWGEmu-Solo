/*
 * SoloTcgContractMenuComponent.h
 *
 * Solo (goal 7, nge_tcg_npcs mod; Claude 2026-12-12): a TCG vendor contract ("Employment Contract: Jawa Vendor" and
 * so on). Use it in a public building where you may place vendors: it makes a player vendor with that contract's
 * look, by the normal vendor rules (a free vendor slot, "manage_vendor"), without the hiring skill a look normally
 * needs. The contract is used up when the vendor is made. Header only (the build globs .cpp files at configure time).
 */

#ifndef SOLOTCGCONTRACTMENUCOMPONENT_H_
#define SOLOTCGCONTRACTMENUCOMPONENT_H_

#include "server/zone/objects/tangible/components/TangibleObjectMenuComponent.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/building/BuildingObject.h"
#include "server/zone/objects/player/sessions/vendor/CreateVendorSession.h"
#include "server/zone/packets/object/ObjectMenuResponse.h"

class SoloTcgContractMenuComponent : public TangibleObjectMenuComponent {
public:
	static String vendorTemplateFor(uint32 contractCRC) {
		static const char* const table[][2] = {
			{"object/tangible/tcg/series1/vendor_deed_bomarr_monk.iff", "object/mobile/vendor/special_vendor_tcg_series1_vendor_bomarr_monk_male.iff"},
			{"object/tangible/tcg/series1/vendor_deed_ewok.iff", "object/mobile/vendor/special_vendor_tcg_series1_vendor_ewok_male.iff"},
			{"object/tangible/tcg/series1/vendor_deed_gungan.iff", "object/mobile/vendor/special_vendor_tcg_series1_vendor_gungan_male.iff"},
			{"object/tangible/tcg/series1/vendor_deed_jawa.iff", "object/mobile/vendor/special_vendor_tcg_series1_vendor_jawa_male.iff"},
			{"object/tangible/tcg/series1/vendor_deed_meatlump.iff", "object/mobile/vendor/special_vendor_tcg_series1_vendor_meatlump_male.iff"},
			{"object/tangible/tcg/series1/vendor_deed_serving_droid.iff", "object/mobile/vendor/special_vendor_tcg_series1_vendor_serving_droid_male.iff"},
			{"object/tangible/tcg/series3/vendor_deed_battle_droid.iff", "object/mobile/vendor/special_vendor_tcg_series3_vendor_battle_droid_male.iff"},
			{"object/tangible/tcg/series3/vendor_deed_nightsister.iff", "object/mobile/vendor/special_vendor_tcg_series3_vendor_nightsister_female.iff"},
			{"object/tangible/tcg/series4/vendor_deed_kitonak.iff", "object/mobile/vendor/special_vendor_tcg_series4_vendor_kitonak_male.iff"},
			{"object/tangible/tcg/series4/vendor_deed_toydarian.iff", "object/mobile/vendor/special_vendor_tcg_series4_vendor_toydarian_male.iff"},
		};

		for (const auto& row : table) {
			if (String(row[0]).hashCode() == contractCRC)
				return row[1];
		}

		return "";
	}

	void fillObjectMenuResponse(SceneObject* sceneObject, ObjectMenuResponse* menuResponse, CreatureObject* player) const {
		TangibleObjectMenuComponent::fillObjectMenuResponse(sceneObject, menuResponse, player);

		menuResponse->addRadialMenuItem(20, 3, "@ui_radial:item_use");
	}

	int handleObjectMenuSelect(SceneObject* sceneObject, CreatureObject* player, byte selectedID) const {
		if (selectedID != 20)
			return TangibleObjectMenuComponent::handleObjectMenuSelect(sceneObject, player, selectedID);

		if (player == nullptr || !player->isPlayerCreature() || !sceneObject->isASubChildOf(player))
			return 0;

		String vendorTemplate = vendorTemplateFor(sceneObject->getServerObjectCRC());

		if (vendorTemplate.isEmpty()) {
			player->sendSystemMessage("This contract has no vendor look.");
			return 0;
		}

		// the same rules as /createVendor
		if (player->containsActiveSession(SessionFacadeType::CREATEVENDOR)) {
			player->sendSystemMessage("@player_structure:already_creating");
			return 0;
		}

		ManagedReference<SceneObject*> parent = player->getRootParent();

		if (parent == nullptr || !parent->isBuildingObject()) {
			player->sendSystemMessage("@player_structure:must_be_in_building");
			return 0;
		}

		BuildingObject* building = cast<BuildingObject*>(parent.get());

		if (!building->isOnAdminList(player) && !building->isOnPermissionList("VENDOR", player)) {
			player->sendSystemMessage("@player_structure:drop_npc_vendor_perm");
			return 0;
		}

		if (!building->isPublicStructure()) {
			player->sendSystemMessage("@player_structure:vendor_public_only");
			return 0;
		}

		ManagedReference<CreateVendorSession*> session = new CreateVendorSession(player);
		session->setContract(vendorTemplate, sceneObject->getObjectID());
		session->initializeSession();

		return 0;
	}
};

#endif /* SOLOTCGCONTRACTMENUCOMPONENT_H_ */
