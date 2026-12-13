/*
 * ServerDowntimeCommand.h
 *
 * Solo: GM read-out for the server downtime clock (GOALS.md goal 11, offline-time policy rules 1 and 11). Admin 15.
 *
 *   /server downtime [structure oid | target]   total stopped time and last heartbeat; with a structure, the seconds
 *                                               about to be charged, then its pool, rate and absorbed downtime;
 *                                               for a harvester or generator also its state, power and hopper
 *   /server downtime <oid> select <resource name>   test setup: make that resource the installation's active one
 *   /server downtime <oid> power <units>            test setup: add power (no energy needed)
 */

#ifndef SERVERDOWNTIMECOMMAND_H_
#define SERVERDOWNTIMECOMMAND_H_

#include "engine/engine.h"
#include "server/zone/managers/offline/DowntimeClock.h"
#include "server/zone/objects/structure/StructureObject.h"
#include "server/zone/objects/installation/InstallationObject.h"
#include "server/zone/objects/resource/ResourceSpawn.h"
#include "server/zone/managers/resource/ResourceManager.h"

class ServerDowntimeCommand {
public:
	static int executeCommand(CreatureObject* creature, uint64 target, const UnicodeString& arguments) {
		ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

		if (ghost == nullptr || ghost->getAdminLevel() < 15)
			return 1;

		DowntimeClock* clock = DowntimeClock::instance();
		uint64 now = time(0);

		creature->sendSystemMessage("downtime total=" + String::valueOf(clock->getTotalDowntime()) + " lastRunning=" +
			String::valueOf(clock->getLastRunning()) + " now=" + String::valueOf(now));

		StringTokenizer tokenizer(arguments.toString());
		uint64 oid = 0;

		if (tokenizer.hasMoreTokens()) {
			String token;
			tokenizer.getStringToken(token);
			oid = token == "target" ? target : UnsignedLong::valueOf(token);
		}

		if (oid == 0)
			return 0;

		ManagedReference<SceneObject*> obj = creature->getZoneServer()->getObject(oid);

		if (obj == nullptr || !obj->isStructureObject()) {
			creature->sendSystemMessage("downtime: no structure with that id");
			return 1;
		}

		StructureObject* structure = cast<StructureObject*>(obj.get());
		Locker locker(structure, creature);

		// The age is read after the downtime shift and before charging: it is the time maintenance is about to be
		// charged for, which must not include any stop.
		structure->applyServerDowntime();
		int64 age = (int64)now - (int64)structure->getLastMaintenanceSeconds();
		uint64 absorbed = structure->getDowntimeAbsorbed();

		structure->updateStructureStatus();

		creature->sendSystemMessage("downtime structure " + String::valueOf(oid) + " chargedFor=" + String::valueOf(age) +
			" pool=" + String::valueOf(structure->getSurplusMaintenance()) + " rate=" + String::valueOf((int)structure->getMaintenanceRate()) +
			" absorbed=" + (absorbed == 0 ? String("unsynced") : String::valueOf(absorbed - 1)));

		if (!structure->isInstallationObject())
			return 0;

		InstallationObject* inso = cast<InstallationObject*>(structure);

		if (tokenizer.hasMoreTokens()) {
			String option, value;
			tokenizer.getStringToken(option);

			if (tokenizer.hasMoreTokens())
				tokenizer.getStringToken(value);

			if (option == "select") {
				ManagedReference<ResourceSpawn*> spawn;

				if (value == "best") {
					// The spawn this installation can take with the highest density here and over 100 h left.
					Vector<ManagedReference<ResourceSpawn*> > list;
					creature->getZoneServer()->getResourceManager()->getResourceListByType(list, inso->getInstallationType(), inso->getZone()->getZoneName());
					float bestDensity = 0;

					for (int i = 0; i < list.size(); ++i) {
						ResourceSpawn* candidate = list.get(i);

						if (candidate == nullptr || candidate->getDespawned() < now + 100 * 3600)
							continue;

						float density = candidate->getDensityAt(inso->getZone()->getZoneName(), inso->getPositionX(), inso->getPositionY());

						if (density > bestDensity) {
							bestDensity = density;
							spawn = candidate;
						}
					}

					creature->sendSystemMessage("downtime: best density here " + String::valueOf(bestDensity));
				} else {
					spawn = creature->getZoneServer()->getResourceManager()->getResourceSpawn(value);
				}

				if (spawn == nullptr) {
					creature->sendSystemMessage("downtime: no resource named " + value);
					return 1;
				}

				inso->changeActiveResourceID(spawn->getObjectID());
			} else if (option == "power") {
				inso->addPower(Integer::valueOf(value));
			} else {
				creature->sendSystemMessage("downtime: options are select <resource> or power <units>");
				return 1;
			}
		}

		ManagedReference<SceneObject*> activeObj = creature->getZoneServer()->getObject(inso->getActiveResourceSpawnID());
		ResourceSpawn* active = activeObj != nullptr && activeObj->isResourceSpawn() ? cast<ResourceSpawn*>(activeObj.get()) : nullptr;

		creature->sendSystemMessage("downtime installation " + String::valueOf(oid) + " active=" + String::valueOf((int)inso->isActive()) +
			" power=" + String::valueOf(inso->getSurplusPower()) + " powerRate=" + String::valueOf(inso->getBasePowerRate()) +
			" hopper=" + String::valueOf((int)inso->getHopperSize()) + " hopperMax=" + String::valueOf((int)inso->getHopperSizeMax()) +
			" ratePerMin=" + String::valueOf(inso->getActualRate()) + " resource=" + (active == nullptr ? String("none") : active->getName()));

		return 0;
	}
};

#endif /* SERVERDOWNTIMECOMMAND_H_ */
