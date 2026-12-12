/*
 * PlaceStructureComponent.cpp
 *
 *  Created on: Feb 5, 2012
 *      Author: xyborn
 */

#include "PlaceStructureComponent.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/managers/structure/StructureManager.h"
#include "server/zone/objects/structure/StructureObject.h"
#include "server/zone/objects/installation/InstallationObject.h"
#include "server/zone/objects/tangible/deed/structure/StructureDeed.h"
#include "server/zone/Zone.h"
#include "templates/SharedTangibleObjectTemplate.h"

int PlaceStructureComponent::placeStructure(StructureDeed* deed, CreatureObject* creature, float x, float y, int angle) const {
	Zone* zone = creature->getZone();

	if (zone != nullptr)
		StructureManager::instance()->placeStructureFromDeed(creature, deed, x, y, angle);

	return 0;
}

int PlaceStructureComponent::notifyStructurePlaced(StructureDeed* deed, CreatureObject* creature, StructureObject* structureObject) const {
	structureObject->setSurplusMaintenance(deed->getSurplusMaintenance());
	structureObject->setSurplusPower(deed->getSurplusPower());

	if (structureObject->isInstallationObject()) {
		InstallationObject* installationObject = cast<InstallationObject*>(structureObject);
		float extractionRate = deed->getExtractionRate();
		float hopperSize = deed->getHopperSize();

		// Solo (goal 7): a deed that was never crafted (vendor, loot, admin) has no rates, which left its harvester or
		// generator at 0 (it never collected anything). Use the middle of the deed's crafting range instead, so a
		// crafted deed can still beat it.
		if (extractionRate <= 0 || hopperSize <= 0) {
			auto templ = dynamic_cast<SharedTangibleObjectTemplate*>(deed->getObjectTemplate());

			if (templ != nullptr) {
				const auto titles = templ->getExperimentalAttributes();
				const auto mins = templ->getExperimentalMin();
				const auto maxs = templ->getExperimentalMax();

				for (int i = 0; i < titles->size() && i < mins->size() && i < maxs->size(); ++i) {
					float middle = (mins->get(i) + maxs->get(i)) / 2.f;

					if (extractionRate <= 0 && titles->get(i) == "extractrate")
						extractionRate = middle;
					else if (hopperSize <= 0 && titles->get(i) == "hoppersize")
						hopperSize = middle;
				}
			}

			creature->info() << "Solo: uncrafted deed " << deed->getObjectTemplate()->getTemplateFileName()
				<< " placed with extraction rate " << extractionRate << ", hopper " << hopperSize;
		}

		installationObject->setExtractionRate(extractionRate);
		installationObject->setHopperSizeMax(hopperSize);
	}

	return 0;
}
