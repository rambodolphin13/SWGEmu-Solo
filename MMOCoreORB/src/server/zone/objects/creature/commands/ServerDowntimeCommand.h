/*
 * ServerDowntimeCommand.h
 *
 * Solo: GM read-out for the server downtime clock (GOALS.md goal 11, offline-time policy rules 1 and 11). Admin 15.
 *
 *   /server downtime [structure oid | target]   total stopped time and last heartbeat; with a structure, the seconds
 *                                               about to be charged, then its pool, rate and absorbed downtime
 */

#ifndef SERVERDOWNTIMECOMMAND_H_
#define SERVERDOWNTIMECOMMAND_H_

#include "engine/engine.h"
#include "server/zone/managers/offline/DowntimeClock.h"
#include "server/zone/objects/structure/StructureObject.h"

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

		return 0;
	}
};

#endif /* SERVERDOWNTIMECOMMAND_H_ */
