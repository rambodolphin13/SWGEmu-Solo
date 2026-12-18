/*
 * ResourceDepot.h
 *
 * Solo: Resource Depot (GOALS.md goal 24, docs/resource-depot/RESOURCE-DEPOT.md).
 * All depot actions live here: the terminal menu, deposit, withdraw, search by stat, the log, the datapad
 * Depot Link, linking harvesters and the sweep that empties linked harvesters into the depot.
 */

#ifndef RESOURCEDEPOT_H_
#define RESOURCEDEPOT_H_

#include "engine/engine.h"

namespace server {
namespace zone {
namespace objects {
namespace scene {
class SceneObject;
}
namespace creature {
class CreatureObject;
}
namespace structure {
class StructureObject;
}
namespace installation {
namespace harvester {
class HarvesterObject;
}
}
}
namespace packets {
namespace object {
class ObjectMenuResponse;
}
}
}
}

using namespace server::zone::objects::scene;
using namespace server::zone::objects::creature;
using namespace server::zone::objects::structure;
using namespace server::zone::objects::installation::harvester;
using namespace server::zone::packets::object;

class ResourceDepotDataComponent;

class ResourceDepot {
public:
	// Radial ids. The structure terminal uses up to 202; these stay clear of it.
	enum {
		MENU_DEPOT = 210,
		MENU_STOCK = 211,
		MENU_DEPOSIT = 212,
		MENU_DEPOSIT_ALL = 213,
		MENU_SEARCH = 214,
		MENU_LOG = 215,
		MENU_HARVESTERS = 216,
		MENU_LINK_HARVESTER = 217,
		MENU_UNLINK_HARVESTER = 218,
		MENU_GET_LINK = 219,
		MENU_SWEEP_NOW = 220,
		MENU_PLAN = 221
	};

	// Depot Link radials (the link's own menu, not the terminal's).
	enum {
		LINK_MENU_VIEW = 20,
		LINK_MENU_PLAN = 21
	};

	// Windows the callbacks know how to answer.
	enum {
		SUI_STOCK = 1,
		SUI_WITHDRAW_AMOUNT,
		SUI_DEPOSIT_LIST,
		SUI_SEARCH_STAT,
		SUI_INFO,
		SUI_PICK_DEPOT_FOR_HARVESTER,
		SUI_PLAN_PICK,
		SUI_PLAN_RUNS
	};

	static const int SWEEP_INTERVAL_MS = 10 * 60 * 1000;
	static const int MAX_PLAN_RUNS = 1000000;
	static const char* FACTORY_RATE_TEMPLATE;
	static const int USE_RANGE = 16;

	static const char* LINK_TEMPLATE;

	// Lookups.
	static ResourceDepotDataComponent* getDepotData(SceneObject* object);
	static bool isDepot(SceneObject* object);
	static StructureObject* getDepotFromTerminalOrDepot(SceneObject* object);

	// Structure terminal hooks (StructureTerminalMenuComponent).
	static void fillTerminalMenu(StructureObject* depot, ObjectMenuResponse* menuResponse, CreatureObject* creature);
	static bool handleTerminalMenu(StructureObject* depot, SceneObject* terminal, CreatureObject* creature, byte selectedID);

	// Harvester hooks (HarvesterObjectImplementation).
	static void fillHarvesterMenu(HarvesterObject* harvester, ObjectMenuResponse* menuResponse, CreatureObject* creature);
	static bool handleHarvesterMenu(HarvesterObject* harvester, CreatureObject* creature, byte selectedID);
	static void linkHarvester(CreatureObject* creature, HarvesterObject* harvester, uint64 depotID);
	static void unlinkHarvester(CreatureObject* creature, HarvesterObject* harvester);

	// Windows. "usingObject" is the terminal (or the depot itself for the datapad view).
	static void sendStock(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject, bool viewOnly, int statIndex = -1);
	static void sendStatPicker(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject, bool viewOnly);
	static void promptWithdraw(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject, uint64 spawnID);
	static void sendDepositList(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject);
	static void sendLog(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject);
	static void sendHarvesters(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject);

	// Factory run planner (goal 24). Read only: it never moves resources, so the Depot Link can use it too.
	// Pick a manufacturing schematic in the datapad, enter a number of runs, read the plan.
	static void sendPlanPicker(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject, bool viewOnly);
	static void promptPlanRuns(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject, bool viewOnly, uint64 schematicID);
	static void sendPlan(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject, bool viewOnly, uint64 schematicID, uint64 runs);

	// Actions. Callers hold the creature's lock; these lock the depot.
	static uint64 withdraw(CreatureObject* creature, StructureObject* depot, uint64 spawnID, uint64 amount);
	static bool depositContainer(CreatureObject* creature, StructureObject* depot, uint64 containerID);
	static int depositAll(CreatureObject* creature, StructureObject* depot);

	// Datapad Depot Link.
	static void issueDepotLink(CreatureObject* owner, StructureObject* depot);
	static StructureObject* getDepotFromLink(SceneObject* link);

	// The depot is being destroyed (caller holds its lock): remove its Depot Link, unlink its harvesters and its
	// business. The objects are changed in a task, one lock at a time.
	static void notifyDepotDestroyed(StructureObject* depot);

	// Empties every linked harvester into the depot. Locks the depot itself.
	static int sweepHarvesters(StructureObject* depot);
	static void scheduleSweep(StructureObject* depot, int delayMs = SWEEP_INTERVAL_MS);

	// Can this creature use the depot (deposit, withdraw, link)?
	static bool canUse(CreatureObject* creature, StructureObject* depot);
	static bool inUseRange(CreatureObject* creature, SceneObject* usingObject);

	static int getStatCount();
	static String getStatName(int index);
	static String getStatAttribute(int index);

	static String formatUnits(uint64 units);
};

#endif /* RESOURCEDEPOT_H_ */
