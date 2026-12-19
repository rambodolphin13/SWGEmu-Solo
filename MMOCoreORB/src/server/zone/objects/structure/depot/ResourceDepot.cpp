/*
 * ResourceDepot.cpp
 *
 * Solo: Resource Depot (GOALS.md goal 24, docs/resource-depot/RESOURCE-DEPOT.md).
 */

#include "ResourceDepot.h"
#include "ResourceDepotDataComponent.h"
#include "DepotLinkDataComponent.h"
#include "ResourceDepotSuiCallback.h"

#include "server/zone/ZoneServer.h"
#include "server/zone/Zone.h"
#include "server/zone/objects/tangible/business/BusinessManager.h"
#include "server/zone/objects/tangible/business/BusinessDataComponent.h"
#include "server/ServerCore.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/player/PlayerObject.h"
#include "server/zone/objects/structure/StructureObject.h"
#include "server/zone/objects/installation/harvester/HarvesterObject.h"
#include "server/zone/objects/resource/ResourceContainer.h"
#include "server/zone/objects/resource/ResourceSpawn.h"
#include "server/zone/objects/tangible/terminal/Terminal.h"
#include "server/zone/objects/player/sui/listbox/SuiListBox.h"
#include "server/zone/objects/player/sui/inputbox/SuiInputBox.h"
#include "server/zone/objects/player/sui/SuiWindowType.h"
#include "server/zone/packets/object/ObjectMenuResponse.h"
#include "server/zone/objects/tangible/TangibleObject.h"
#include "server/zone/objects/manufactureschematic/ManufactureSchematic.h"
#include "server/zone/objects/manufactureschematic/factoryblueprint/BlueprintEntry.h"
#include "server/zone/managers/resource/ResourceManager.h"
#include "server/zone/objects/draftschematic/DraftSchematic.h"
#include "templates/crafting/draftslot/DraftSlot.h"
#include "templates/crafting/resourceweight/ResourceWeight.h"
#include "templates/manager/TemplateManager.h"
#include "templates/tangible/SharedStructureObjectTemplate.h"

const char* ResourceDepot::LINK_TEMPLATE = "object/intangible/data_item/data_resource_depot_link.iff";
// Factory upkeep in the plan uses this template's base rates (all four factory types share them today).
const char* ResourceDepot::FACTORY_RATE_TEMPLATE = "object/installation/manufacture/weapon_factory.iff";

namespace {
	struct StatInfo {
		const char* name;
		const char* attribute;
	};

	const StatInfo STATS[] = {
		{"Overall Quality (OQ)", "res_quality"},
		{"Conductivity (CD)", "res_conductivity"},
		{"Cold Resistance (CR)", "res_cold_resist"},
		{"Decay Resistance (DR)", "res_decay_resist"},
		{"Flavor (FL)", "res_flavor"},
		{"Heat Resistance (HR)", "res_heat_resist"},
		{"Malleability (MA)", "res_malleability"},
		{"Potential Energy (PE)", "res_potential_energy"},
		{"Shock Resistance (SR)", "res_shock_resistance"},
		{"Unit Toughness (UT)", "res_toughness"},
		{"Entangle Resistance (ER)", "res_entangle_resistance"},
	};

	const int STATCOUNT = sizeof(STATS) / sizeof(STATS[0]);

	ManagedReference<ResourceSpawn*> getSpawn(ZoneServer* zoneServer, uint64 spawnID) {
		if (zoneServer == nullptr || spawnID == 0)
			return nullptr;

		ManagedReference<SceneObject*> obj = zoneServer->getObject(spawnID);

		if (obj == nullptr)
			return nullptr;

		return obj.castTo<ResourceSpawn*>();
	}

	String describeSpawn(ResourceSpawn* spawn) {
		if (spawn == nullptr)
			return "(unknown resource)";

		return spawn->getFamilyName() + " (" + spawn->getName() + ")";
	}

	void sendBox(CreatureObject* creature, SuiBox* box) {
		ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

		if (ghost == nullptr)
			return;

		ghost->closeSuiWindowType(SuiWindowType::RESOURCE_DEPOT);
		ghost->addSuiBox(box);
		creature->sendMessage(box->generateMessage());
	}
}

// ---------------------------------------------------------------- lookups

ResourceDepotDataComponent* ResourceDepot::getDepotData(SceneObject* object) {
	if (object == nullptr)
		return nullptr;

	DataObjectComponentReference* ref = object->getDataObjectComponent();

	if (ref == nullptr)
		return nullptr;

	DataObjectComponent* data = ref->get();

	if (data == nullptr || !data->isResourceDepotData())
		return nullptr;

	return cast<ResourceDepotDataComponent*>(data);
}

bool ResourceDepot::isDepot(SceneObject* object) {
	return getDepotData(object) != nullptr;
}

StructureObject* ResourceDepot::getDepotFromTerminalOrDepot(SceneObject* object) {
	if (object == nullptr)
		return nullptr;

	if (object->isStructureObject() && isDepot(object))
		return cast<StructureObject*>(object);

	if (object->isTerminal()) {
		Terminal* terminal = cast<Terminal*>(object);
		ManagedReference<SceneObject*> controlled = terminal->getControlledObject();

		if (controlled != nullptr && controlled->isStructureObject() && isDepot(controlled))
			return cast<StructureObject*>(controlled.get());
	}

	return nullptr;
}

bool ResourceDepot::canUse(CreatureObject* creature, StructureObject* depot) {
	if (creature == nullptr || depot == nullptr)
		return false;

	return depot->isOnAdminList(creature);
}

bool ResourceDepot::inUseRange(CreatureObject* creature, SceneObject* usingObject) {
	if (creature == nullptr || usingObject == nullptr)
		return false;

	if (usingObject->getZone() == nullptr || creature->getZone() != usingObject->getZone())
		return false;

	return creature->isInRange(usingObject, USE_RANGE);
}

int ResourceDepot::getStatCount() {
	return STATCOUNT;
}

String ResourceDepot::getStatName(int index) {
	return index >= 0 && index < STATCOUNT ? STATS[index].name : "";
}

String ResourceDepot::getStatAttribute(int index) {
	return index >= 0 && index < STATCOUNT ? STATS[index].attribute : "";
}

String ResourceDepot::formatUnits(uint64 units) {
	String digits = String::valueOf(units);
	StringBuffer out;
	int len = digits.length();

	for (int i = 0; i < len; ++i) {
		out << digits.charAt(i);

		int left = len - i - 1;

		if (left > 0 && left % 3 == 0)
			out << ",";
	}

	return out.toString();
}

// ---------------------------------------------------------------- terminal menu

void ResourceDepot::fillTerminalMenu(StructureObject* depot, ObjectMenuResponse* menuResponse, CreatureObject* creature) {
	if (!canUse(creature, depot))
		return;

	menuResponse->addRadialMenuItem(MENU_DEPOT, 3, "Resource Depot");
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_STOCK, 3, "Stock / Withdraw");
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_DEPOSIT, 3, "Deposit a stack");
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_DEPOSIT_ALL, 3, "Deposit all resources");
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_SEARCH, 3, "Search by stat");
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_PLAN, 3, "Plan a factory run");
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_HARVESTERS, 3, "Linked harvesters");
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_SWEEP_NOW, 3, "Collect from harvesters now");
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_LOG, 3, "Log");
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_GET_LINK, 3, "Get Depot Link");
}

bool ResourceDepot::handleTerminalMenu(StructureObject* depot, SceneObject* terminal, CreatureObject* creature, byte selectedID) {
	if (selectedID < MENU_DEPOT || selectedID > MENU_PLAN)
		return false;

	if (!canUse(creature, depot)) {
		creature->sendSystemMessage("Only the depot's administrators can use it.");
		return true;
	}

	switch (selectedID) {
	case MENU_DEPOT:
	case MENU_STOCK:
		sendStock(creature, depot, terminal, false);
		break;
	case MENU_DEPOSIT:
		sendDepositList(creature, depot, terminal);
		break;
	case MENU_DEPOSIT_ALL: {
		int count = depositAll(creature, depot);

		if (count == 0)
			creature->sendSystemMessage("You have no resource stacks in your inventory.");

		break;
	}
	case MENU_SEARCH:
		sendStatPicker(creature, depot, terminal, false);
		break;
	case MENU_PLAN:
		sendPlanPicker(creature, depot, terminal, false);
		break;
	case MENU_HARVESTERS:
		sendHarvesters(creature, depot, terminal);
		break;
	case MENU_LOG:
		sendLog(creature, depot, terminal);
		break;
	case MENU_SWEEP_NOW: {
		ManagedReference<CreatureObject*> creatureRef = creature;
		ManagedReference<StructureObject*> depotRef = depot;

		// Runs on its own so no harvester is locked while the player and terminal are.
		Core::getTaskManager()->executeTask([creatureRef, depotRef] () {
			int moved = ResourceDepot::sweepHarvesters(depotRef);
			creatureRef->sendSystemMessage(moved > 0 ? "Collected " + ResourceDepot::formatUnits(moved) + " units from linked harvesters."
				: String("Nothing to collect from linked harvesters."));
		}, "ResourceDepotSweepNow");

		break;
	}
	case MENU_GET_LINK: {
		ManagedReference<CreatureObject*> creatureRef = creature;
		ManagedReference<StructureObject*> depotRef = depot;

		Core::getTaskManager()->executeTask([creatureRef, depotRef] () {
			ResourceDepot::issueDepotLink(creatureRef, depotRef);
		}, "ResourceDepotIssueLink");

		break;
	}
	default:
		break;
	}

	return true;
}

// ---------------------------------------------------------------- windows

void ResourceDepot::sendStock(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject, bool viewOnly, int statIndex) {
	ZoneServer* zoneServer = creature->getZoneServer();

	if (zoneServer == nullptr)
		return;

	Locker locker(depot, creature);

	ResourceDepotDataComponent* data = getDepotData(depot);

	if (data == nullptr)
		return;

	String statAttribute = getStatAttribute(statIndex);

	// Build the rows, then sort them: by stat (high first) when searching, else by name.
	Vector<String> labels;
	Vector<uint64> ids;
	Vector<int> keys;

	for (int i = 0; i < data->getLineCount(); ++i) {
		uint64 spawnID = data->getLineSpawnID(i);
		ManagedReference<ResourceSpawn*> spawn = getSpawn(zoneServer, spawnID);
		int key = 0;

		StringBuffer label;

		if (!statAttribute.isEmpty()) {
			if (spawn == nullptr)
				continue;

			key = spawn->getValueOf(statAttribute);

			if (key <= 0)
				continue;

			label << "[" << key << "] ";
		}

		label << describeSpawn(spawn) << " - " << formatUnits(data->getLineUnits(i));

		// Insertion sort keeps this simple; a depot has at most a few hundred lines.
		String text = label.toString();
		int pos = 0;

		while (pos < labels.size()) {
			if (!statAttribute.isEmpty()) {
				if (key > keys.get(pos))
					break;
			} else if (text.compareTo(labels.get(pos)) < 0) {
				break;
			}

			++pos;
		}

		labels.add(pos, text);
		ids.add(pos, spawnID);
		keys.add(pos, key);
	}

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::RESOURCE_DEPOT);
	box->setCallback(new ResourceDepotSuiCallback(zoneServer, SUI_STOCK, depot->getObjectID(), viewOnly, 0, statIndex));

	StringBuffer title;
	title << depot->getDisplayedName();

	if (!statAttribute.isEmpty())
		title << " - " << getStatName(statIndex);

	box->setPromptTitle(title.toString());

	StringBuffer prompt;
	prompt << data->getLineCount() << " resources, " << formatUnits(data->getTotalUnits()) << " units in all.";

	if (viewOnly)
		prompt << "\nView only: withdraw at the depot's terminal.";
	else
		prompt << "\nPick a resource to withdraw it.";

	if (!statAttribute.isEmpty() && labels.size() == 0)
		prompt << "\nNothing here has that stat.";

	box->setPromptText(prompt.toString());
	box->setOkButton(true, "@ok");
	box->setCancelButton(true, "@cancel");

	box->addMenuItem(statAttribute.isEmpty() ? "[Search by stat...]" : "[Search by another stat...]", 0);

	for (int i = 0; i < labels.size(); ++i)
		box->addMenuItem(labels.get(i), ids.get(i));

	box->setUsingObject(usingObject);
	sendBox(creature, box);
}

void ResourceDepot::sendStatPicker(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject, bool viewOnly) {
	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::RESOURCE_DEPOT);
	box->setCallback(new ResourceDepotSuiCallback(creature->getZoneServer(), SUI_SEARCH_STAT, depot->getObjectID(), viewOnly));
	box->setPromptTitle("Search by stat");
	box->setPromptText("Show the resources that have this stat, best first.");
	box->setOkButton(true, "@ok");
	box->setCancelButton(true, "@cancel");

	for (int i = 0; i < STATCOUNT; ++i)
		box->addMenuItem(STATS[i].name, i + 1);

	box->setUsingObject(usingObject);
	sendBox(creature, box);
}

void ResourceDepot::promptWithdraw(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject, uint64 spawnID) {
	uint64 have = 0;

	{
		Locker locker(depot, creature);
		ResourceDepotDataComponent* data = getDepotData(depot);

		if (data == nullptr)
			return;

		have = data->getUnits(spawnID);
	}

	if (have == 0) {
		creature->sendSystemMessage("The depot has none of that resource left.");
		return;
	}

	ManagedReference<ResourceSpawn*> spawn = getSpawn(creature->getZoneServer(), spawnID);

	ManagedReference<SuiInputBox*> box = new SuiInputBox(creature, SuiWindowType::RESOURCE_DEPOT);
	box->setCallback(new ResourceDepotSuiCallback(creature->getZoneServer(), SUI_WITHDRAW_AMOUNT, depot->getObjectID(), false, spawnID));
	box->setPromptTitle("Withdraw");
	box->setPromptText(describeSpawn(spawn) + "\nIn the depot: " + formatUnits(have) +
		"\nHow many units? They come out as stacks of up to " + formatUnits(ResourceContainer::MAXSIZE) + ".");
	box->setDefaultInput(String::valueOf(have < (uint64)ResourceContainer::MAXSIZE ? have : (uint64)ResourceContainer::MAXSIZE));
	box->setMaxInputSize(20);
	box->setUsingObject(usingObject);
	sendBox(creature, box);
}

void ResourceDepot::sendDepositList(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject) {
	ManagedReference<SceneObject*> inventory = creature->getSlottedObject("inventory");

	if (inventory == nullptr)
		return;

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::RESOURCE_DEPOT);
	box->setCallback(new ResourceDepotSuiCallback(creature->getZoneServer(), SUI_DEPOSIT_LIST, depot->getObjectID()));
	box->setPromptTitle("Deposit a stack");
	box->setOkButton(true, "@ok");
	box->setCancelButton(true, "@cancel");

	int count = 0;

	for (int i = 0; i < inventory->getContainerObjectsSize(); ++i) {
		ManagedReference<SceneObject*> obj = inventory->getContainerObject(i);

		if (obj == nullptr || !obj->isResourceContainer())
			continue;

		ResourceContainer* rc = cast<ResourceContainer*>(obj.get());

		if (rc->getQuantity() <= 0)
			continue;

		box->addMenuItem(describeSpawn(rc->getSpawnObject()) + " - " + formatUnits(rc->getQuantity()), rc->getObjectID());
		++count;
	}

	if (count == 0) {
		creature->sendSystemMessage("You have no resource stacks in your inventory.");
		return;
	}

	box->setPromptText("Pick a stack to put in the depot (" + String::valueOf(count) + " in your inventory).");
	box->setUsingObject(usingObject);
	sendBox(creature, box);
}

void ResourceDepot::sendLog(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject) {
	Locker locker(depot, creature);

	ResourceDepotDataComponent* data = getDepotData(depot);

	if (data == nullptr)
		return;

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::RESOURCE_DEPOT);
	box->setPromptTitle(depot->getDisplayedName() + " - Log");
	box->setPromptText("In: " + formatUnits(data->getTotalIn()) + " units. Out: " + formatUnits(data->getTotalOut()) +
		" units. Newest first (last " + String::valueOf(ResourceDepotDataComponent::MAXLOGENTRIES) + " entries).");
	box->setOkButton(true, "@ok");

	const Vector<String>& log = data->getLog();

	for (int i = log.size() - 1; i >= 0; --i)
		box->addMenuItem(log.get(i));

	if (log.size() == 0)
		box->addMenuItem("(nothing yet)");

	box->setUsingObject(usingObject);
	sendBox(creature, box);
}

void ResourceDepot::sendHarvesters(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject) {
	ZoneServer* zoneServer = creature->getZoneServer();

	Locker locker(depot, creature);

	ResourceDepotDataComponent* data = getDepotData(depot);

	if (data == nullptr || zoneServer == nullptr)
		return;

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::RESOURCE_DEPOT);
	box->setPromptTitle(depot->getDisplayedName() + " - Linked harvesters");
	box->setPromptText("These harvesters empty into the depot every " + String::valueOf(SWEEP_INTERVAL_MS / 60000) +
		" minutes. To link one, open its radial menu with the Depot Link in your datapad.");
	box->setOkButton(true, "@ok");

	const Vector<uint64>& linked = data->getLinkedHarvesters();

	for (int i = 0; i < linked.size(); ++i) {
		ManagedReference<SceneObject*> obj = zoneServer->getObject(linked.get(i));

		if (obj == nullptr || !obj->isHarvesterObject())
			continue;

		HarvesterObject* harvester = cast<HarvesterObject*>(obj.get());
		StringBuffer row;
		row << harvester->getDisplayedName();

		if (harvester->getZone() != nullptr)
			row << " (" << harvester->getZone()->getZoneName() << ")";

		row << (harvester->isActive() ? " - running" : " - stopped");
		box->addMenuItem(row.toString(), harvester->getObjectID());
	}

	if (linked.size() == 0)
		box->addMenuItem("(none linked)");

	box->setUsingObject(usingObject);
	sendBox(creature, box);
}

// ---------------------------------------------------------------- factory run planner

namespace {
	// The manufacturing schematic with this id, if there is one in the creature's datapad.
	ManagedReference<ManufactureSchematic*> getDatapadSchematic(CreatureObject* creature, uint64 schematicID) {
		ZoneServer* zoneServer = creature->getZoneServer();
		ManagedReference<SceneObject*> datapad = creature->getSlottedObject("datapad");

		if (zoneServer == nullptr || datapad == nullptr || schematicID == 0)
			return nullptr;

		ManagedReference<SceneObject*> obj = zoneServer->getObject(schematicID);

		if (obj == nullptr || !obj->isManufactureSchematic() || obj->getParentID() != datapad->getObjectID())
			return nullptr;

		return obj.castTo<ManufactureSchematic*>();
	}

	// The item's name (a crafted name if it has one), else the schematic's.
	String planName(ManufactureSchematic* schematic) {
		ManagedReference<TangibleObject*> prototype = schematic->getPrototype();

		return prototype != nullptr ? prototype->getDisplayedName() : schematic->getDisplayedName();
	}

	// How well a resource suits the schematic, 0-1000: its stats weighted the way the schematic's experiments weigh
	// them (types 1-11 as in CraftingManager). A schematic with no weighted stat falls back to OQ.
	int scoreSpawn(ResourceSpawn* spawn, const float* weights) {
		if (spawn == nullptr)
			return 0;

		float total = 0, sum = 0;

		for (int type = 1; type <= 11; ++type) {
			if (weights[type] <= 0)
				continue;

			total += weights[type];
			sum += weights[type] * spawn->getValueOf(type);
		}

		if (total <= 0)
			return spawn->getValueOf("res_quality");

		return (int)(sum / total + 0.5f);
	}

	// Does the resource belong to every class in this comma-separated list (the slots one resource fills)?
	bool fitsClasses(ResourceSpawn* spawn, const String& classes) {
		if (spawn == nullptr || classes.isEmpty())
			return false;

		int start = 0;

		while (start < classes.length()) {
			int comma = classes.indexOf(",", start);
			String cls = comma < 0 ? classes.subString(start) : classes.subString(start, comma);

			if (!spawn->isType(cls))
				return false;

			if (comma < 0)
				break;

			start = comma + 1;
		}

		return true;
	}
}

void ResourceDepot::sendPlanPicker(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject, bool viewOnly) {
	ManagedReference<SceneObject*> datapad = creature->getSlottedObject("datapad");

	if (datapad == nullptr)
		return;

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::RESOURCE_DEPOT);
	box->setCallback(new ResourceDepotSuiCallback(creature->getZoneServer(), SUI_PLAN_PICK, depot->getObjectID(), viewOnly));
	box->setPromptTitle("Plan a factory run");
	box->setPromptText("Pick a manufacturing schematic from your datapad. The plan shows what the runs need, what this depot "
		"holds and what is missing. It moves nothing.");
	box->setOkButton(true, "@ok");
	box->setCancelButton(true, "@cancel");

	int count = 0;

	for (int i = 0; i < datapad->getContainerObjectsSize(); ++i) {
		ManagedReference<SceneObject*> obj = datapad->getContainerObject(i);

		if (obj == nullptr || !obj->isManufactureSchematic())
			continue;

		ManagedReference<ManufactureSchematic*> schematic = obj.castTo<ManufactureSchematic*>();

		if (schematic == nullptr)
			continue;

		StringBuffer label;
		label << planName(schematic) << " - " << schematic->getManufactureLimit() << " runs left";
		box->addMenuItem(label.toString(), obj->getObjectID());
		++count;
	}

	if (count == 0) {
		creature->sendSystemMessage("You have no manufacturing schematics in your datapad. Make one at a crafting tool, then plan with it. "
			"A schematic loaded in a factory has to be back in your datapad first.");
		return;
	}

	box->setUsingObject(usingObject);
	sendBox(creature, box);
}

void ResourceDepot::promptPlanRuns(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject, bool viewOnly, uint64 schematicID) {
	ManagedReference<ManufactureSchematic*> schematic = getDatapadSchematic(creature, schematicID);

	if (schematic == nullptr) {
		creature->sendSystemMessage("That manufacturing schematic is no longer in your datapad.");
		return;
	}

	int limit = schematic->getManufactureLimit();

	ManagedReference<SuiInputBox*> box = new SuiInputBox(creature, SuiWindowType::RESOURCE_DEPOT);
	box->setCallback(new ResourceDepotSuiCallback(creature->getZoneServer(), SUI_PLAN_RUNS, depot->getObjectID(), viewOnly, schematicID));
	box->setPromptTitle("Plan a factory run");
	box->setPromptText(planName(schematic) + "\nThis schematic has " + String::valueOf(limit) + " runs left.\nHow many runs do you want to plan?");
	box->setDefaultInput(String::valueOf(limit > 0 ? limit : 1));
	box->setMaxInputSize(10);
	box->setUsingObject(usingObject);
	sendBox(creature, box);
}

void ResourceDepot::sendPlan(CreatureObject* creature, StructureObject* depot, SceneObject* usingObject, bool viewOnly, uint64 schematicID, uint64 runs) {
	ZoneServer* zoneServer = creature->getZoneServer();

	if (zoneServer == nullptr)
		return;

	if (runs == 0 || runs > (uint64)MAX_PLAN_RUNS) {
		creature->sendSystemMessage("Enter a number of runs from 1 to " + formatUnits(MAX_PLAN_RUNS) + ".");
		return;
	}

	ManagedReference<ManufactureSchematic*> schematic = getDatapadSchematic(creature, schematicID);

	if (schematic == nullptr) {
		creature->sendSystemMessage("That manufacturing schematic is no longer in your datapad.");
		return;
	}

	ManagedReference<DraftSchematic*> draft = schematic->getDraftSchematic();

	// What one item takes: the schematic's factory blueprint, the list the factory itself consumes
	// (FactoryObjectImplementation::startFactory). Resources by their exact spawn name, components by name.
	ResourceManager* resourceManager = zoneServer->getResourceManager();
	Vector<uint64> resIDs;
	Vector<uint64> resPerRun;
	Vector<String> resClasses;
	Vector<String> missingNames;
	Vector<uint64> missingPerRun;
	Vector<String> compNames;
	Vector<uint64> compPerRun;

	for (int i = 0; i < schematic->getBlueprintSize(); ++i) {
		BlueprintEntry* entry = schematic->getBlueprintEntry(i);

		if (entry == nullptr || entry->getQuantity() <= 0)
			continue;

		uint64 quantity = entry->getQuantity();

		if (entry->getType() != "resource") {
			String name = entry->getDisplayedName();
			int at = -1;

			for (int j = 0; j < compNames.size(); ++j) {
				if (compNames.get(j) == name) {
					at = j;
					break;
				}
			}

			if (at < 0) {
				compNames.add(name);
				compPerRun.add(quantity);
			} else {
				compPerRun.set(at, compPerRun.get(at) + quantity);
			}

			continue;
		}

		ManagedReference<ResourceSpawn*> spawn = resourceManager != nullptr ? resourceManager->getResourceSpawn(entry->getKey()) : nullptr;

		if (spawn == nullptr) {
			missingNames.add(entry->getDisplayedName());
			missingPerRun.add(quantity);
			continue;
		}

		// The blueprint no longer says which slots this resource filled: an alternative has to fit every
		// resource class of the draft that this resource fits.
		String cls;

		if (draft != nullptr) {
			for (int j = 0; j < draft->getDraftSlotCount(); ++j) {
				DraftSlot* draftSlot = draft->getDraftSlot(j);

				if (draftSlot == nullptr)
					continue;

				String type = draftSlot->getResourceType();

				if (!type.isEmpty() && spawn->isType(type) && cls.indexOf(type) < 0)
					cls = cls.isEmpty() ? type : cls + "," + type;
			}
		}

		int at = -1;

		for (int j = 0; j < resIDs.size(); ++j) {
			if (resIDs.get(j) == spawn->getObjectID()) {
				at = j;
				break;
			}
		}

		if (at < 0) {
			resIDs.add(spawn->getObjectID());
			resPerRun.add(quantity);
			resClasses.add(cls);
		} else {
			resPerRun.set(at, resPerRun.get(at) + quantity);
		}
	}

	// Which stats the schematic's experiments care about, summed over its weighted properties.
	float weights[12] = {0};

	if (draft != nullptr) {
		for (int i = 0; i < draft->getResourceWeightCount(); ++i) {
			ResourceWeight* weight = draft->getResourceWeight(i);

			if (weight == nullptr || weight->isFiller())
				continue;

			for (int p = 0; p < weight->getPropertyListSize(); ++p) {
				int type = weight->getTypeAndWeight(p) >> 4;

				if (type >= 1 && type <= 11)
					weights[type] += weight->getPropertyPercentage(p);
			}
		}
	}

	// Factory time and upkeep: one item every complexity / 2 seconds (FactoryObjectImplementation::startFactory).
	uint64 perItem = (uint64)((int)schematic->getComplexity() / 2);
	uint64 totalSeconds = perItem * runs;
	int limit = schematic->getManufactureLimit();
	String itemName = planName(schematic);

	SharedStructureObjectTemplate* rates = dynamic_cast<SharedStructureObjectTemplate*>(
		TemplateManager::instance()->getTemplate(String(FACTORY_RATE_TEMPLATE).hashCode()));

	Locker locker(depot, creature);

	ResourceDepotDataComponent* data = getDepotData(depot);

	if (data == nullptr)
		return;

	uint64 coverable = runs;
	Vector<String> rows;

	for (int r = 0; r < resIDs.size(); ++r) {
		uint64 spawnID = resIDs.get(r);
		ManagedReference<ResourceSpawn*> spawn = getSpawn(zoneServer, spawnID);
		uint64 per = resPerRun.get(r);
		uint64 need = per * runs;
		uint64 have = data->getUnits(spawnID);

		if (have / per < coverable)
			coverable = have / per;

		StringBuffer row;
		row << describeSpawn(spawn) << ": " << formatUnits(per) << " a run, " << formatUnits(need) << " in all. Depot: "
			<< formatUnits(have) << ". ";

		if (have >= need)
			row << "Enough.";
		else
			row << "Short " << formatUnits(need - have) << ".";

		rows.add(row.toString());

		if (have >= need)
			continue;

		// The best other stock that fits every slot this resource fills, scored by the schematic's stat weights.
		uint64 bestID = 0, bestUnits = 0;
		int bestScore = -1;

		for (int i = 0; i < data->getLineCount(); ++i) {
			uint64 otherID = data->getLineSpawnID(i);

			if (otherID == spawnID)
				continue;

			ManagedReference<ResourceSpawn*> other = getSpawn(zoneServer, otherID);

			if (other == nullptr || !fitsClasses(other, resClasses.get(r)))
				continue;

			int score = scoreSpawn(other, weights);

			if (score > bestScore || (score == bestScore && data->getLineUnits(i) > bestUnits)) {
				bestID = otherID;
				bestUnits = data->getLineUnits(i);
				bestScore = score;
			}
		}

		if (bestID == 0) {
			rows.add("   Nothing else in the depot fits this slot.");
			continue;
		}

		ManagedReference<ResourceSpawn*> best = getSpawn(zoneServer, bestID);
		StringBuffer alt;
		alt << "   Best other in the depot: " << describeSpawn(best) << ", " << formatUnits(bestUnits) << " units, score "
			<< bestScore << " (this schematic's: " << scoreSpawn(spawn, weights) << "). A factory takes only "
			<< (spawn != nullptr ? spawn->getName() : String("the schematic's resource")) << ": craft a new schematic to use it.";
		rows.add(alt.toString());
	}

	for (int m = 0; m < missingNames.size(); ++m) {
		coverable = 0;
		rows.add(missingNames.get(m) + ": " + formatUnits(missingPerRun.get(m)) + " a run. This resource is no longer known to the server.");
	}

	for (int c = 0; c < compNames.size(); ++c) {
		StringBuffer row;
		row << compNames.get(c) << ": " << formatUnits(compPerRun.get(c)) << " a run, " << formatUnits(compPerRun.get(c) * runs)
			<< " in all. Components are not kept in the depot.";
		rows.add(row.toString());
	}

	StringBuffer prompt;
	prompt << formatUnits(runs) << " runs of " << itemName << ".";

	if (runs > (uint64)(limit > 0 ? limit : 0))
		prompt << "\nThis schematic has only " << limit << " runs left: the rest needs another schematic.";

	prompt << "\nTime at one factory: " << (totalSeconds < 60 ? String::valueOf(totalSeconds) + " s" : BusinessManager::formatDuration(totalSeconds)) << " (" << perItem << " s an item).";

	if (rates != nullptr) {
		uint64 maintenanceRate = rates->getBaseMaintenanceRate(), powerRate = rates->getBasePowerRate();

		prompt << "\nFactory upkeep for that time: about " << formatUnits((totalSeconds * maintenanceRate + 3599) / 3600)
			<< " credits and " << formatUnits((totalSeconds * powerRate + 3599) / 3600) << " power (base rates: "
			<< maintenanceRate << " credits and " << powerRate << " power an hour).";
	}

	if (resIDs.size() == 0 && missingNames.size() == 0)
		prompt << "\nThis schematic takes no resources.";
	else if (coverable >= runs)
		prompt << "\nThe depot holds the resources for all " << formatUnits(runs) << " runs.";
	else
		prompt << "\nThe depot holds the resources for " << formatUnits(coverable) << " of the " << formatUnits(runs) << " runs.";

	if (compNames.size() > 0)
		prompt << " Components come from elsewhere.";

	if (viewOnly)
		prompt << "\nView only: withdraw at the depot's terminal, then load the factory's ingredient hopper.";
	else
		prompt << "\nWithdraw with Stock / Withdraw, then load the factory's ingredient hopper.";

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::RESOURCE_DEPOT);
	box->setPromptTitle("Factory plan - " + depot->getDisplayedName());
	box->setPromptText(prompt.toString());
	box->setOkButton(true, "@ok");

	for (int i = 0; i < rows.size(); ++i)
		box->addMenuItem(rows.get(i));

	if (rows.size() == 0)
		box->addMenuItem("(no ingredients)");

	box->setUsingObject(usingObject);
	sendBox(creature, box);
}

// ---------------------------------------------------------------- actions

uint64 ResourceDepot::withdraw(CreatureObject* creature, StructureObject* depot, uint64 spawnID, uint64 amount) {
	ZoneServer* zoneServer = creature->getZoneServer();
	ManagedReference<SceneObject*> inventory = creature->getSlottedObject("inventory");

	if (zoneServer == nullptr || inventory == nullptr)
		return 0;

	ManagedReference<ResourceSpawn*> spawn = getSpawn(zoneServer, spawnID);

	if (spawn == nullptr) {
		creature->sendSystemMessage("That resource can't be found.");
		return 0;
	}

	int freeSlots = (int)inventory->getContainerVolumeLimit() - inventory->getCountableObjectsRecursive();

	if (freeSlots <= 0) {
		creature->sendSystemMessage("Your inventory is full.");
		return 0;
	}

	uint64 maxByRoom = (uint64)freeSlots * ResourceContainer::MAXSIZE;

	if (amount > maxByRoom)
		amount = maxByRoom;

	// Take the units off the ledger first; whatever can't be handed over goes back.
	uint64 taken = 0;

	{
		Locker locker(depot, creature);
		ResourceDepotDataComponent* data = getDepotData(depot);

		if (data == nullptr)
			return 0;

		taken = data->removeUnits(spawnID, amount);
	}

	if (taken == 0) {
		creature->sendSystemMessage("The depot has none of that resource left.");
		return 0;
	}

	uint64 given = 0;

	while (given < taken) {
		uint64 left = taken - given;
		int stack = left > (uint64)ResourceContainer::MAXSIZE ? ResourceContainer::MAXSIZE : (int)left;

		Reference<ResourceContainer*> container = nullptr;

		{
			Locker spawnLocker(spawn);
			container = spawn->createResource(stack);
		}

		if (container == nullptr)
			break;

		Locker clocker(container, creature);

		if (!inventory->transferObject(container, -1, true)) {
			container->destroyObjectFromDatabase(true);
			break;
		}

		inventory->broadcastObject(container, true);
		given += stack;
	}

	Locker locker(depot, creature);
	ResourceDepotDataComponent* data = getDepotData(depot);

	if (data != nullptr) {
		if (given < taken)
			data->restoreUnits(spawnID, taken - given); // put back what didn't fit

		if (given > 0)
			data->addLogEntry("-" + formatUnits(given) + " " + describeSpawn(spawn) + " to " + creature->getFirstName());
	}

	if (given > 0)
		creature->sendSystemMessage("Withdrew " + formatUnits(given) + " units of " + describeSpawn(spawn) + ".");
	else
		creature->sendSystemMessage("Nothing could be withdrawn.");

	return given;
}

bool ResourceDepot::depositContainer(CreatureObject* creature, StructureObject* depot, uint64 containerID) {
	ZoneServer* zoneServer = creature->getZoneServer();
	ManagedReference<SceneObject*> inventory = creature->getSlottedObject("inventory");

	if (zoneServer == nullptr || inventory == nullptr)
		return false;

	ManagedReference<SceneObject*> obj = zoneServer->getObject(containerID);

	if (obj == nullptr || !obj->isResourceContainer())
		return false;

	ManagedReference<SceneObject*> parent = obj->getParent().get();

	if (parent != inventory) {
		creature->sendSystemMessage("That stack is no longer in your inventory.");
		return false;
	}

	ManagedReference<ResourceContainer*> container = cast<ResourceContainer*>(obj.get());
	ManagedReference<ResourceSpawn*> spawn = container->getSpawnObject();
	int quantity = container->getQuantity();

	if (spawn == nullptr || quantity <= 0)
		return false;

	// Remove the stack first, so the units can never exist twice.
	{
		Locker clocker(container, creature);
		container->destroyObjectFromWorld(true);
		container->destroyObjectFromDatabase(true);
	}

	Locker locker(depot, creature);
	ResourceDepotDataComponent* data = getDepotData(depot);

	if (data == nullptr)
		return false;

	data->addUnits(spawn->getObjectID(), quantity);
	data->addLogEntry("+" + formatUnits(quantity) + " " + describeSpawn(spawn) + " from " + creature->getFirstName());

	creature->sendSystemMessage("Deposited " + formatUnits(quantity) + " units of " + describeSpawn(spawn) + ".");

	return true;
}

int ResourceDepot::depositAll(CreatureObject* creature, StructureObject* depot) {
	ManagedReference<SceneObject*> inventory = creature->getSlottedObject("inventory");

	if (inventory == nullptr)
		return 0;

	Vector<uint64> ids;

	for (int i = 0; i < inventory->getContainerObjectsSize(); ++i) {
		ManagedReference<SceneObject*> obj = inventory->getContainerObject(i);

		if (obj != nullptr && obj->isResourceContainer())
			ids.add(obj->getObjectID());
	}

	int count = 0;

	for (int i = 0; i < ids.size(); ++i) {
		if (depositContainer(creature, depot, ids.get(i)))
			++count;
	}

	if (count > 1)
		creature->sendSystemMessage("Deposited " + String::valueOf(count) + " stacks.");

	return count;
}

// ---------------------------------------------------------------- Depot Link

void ResourceDepot::issueDepotLink(CreatureObject* owner, StructureObject* depot) {
	if (owner == nullptr || depot == nullptr)
		return;

	ZoneServer* zoneServer = owner->getZoneServer();

	if (zoneServer == nullptr)
		return;

	uint64 existingID = 0;
	String depotName;

	{
		Locker locker(depot);
		ResourceDepotDataComponent* data = getDepotData(depot);

		if (data == nullptr)
			return;

		existingID = data->getDepotLinkID();
		depotName = depot->getDisplayedName();
	}

	Locker locker(owner);

	ManagedReference<SceneObject*> datapad = owner->getSlottedObject("datapad");

	if (datapad == nullptr)
		return;

	// One link per depot: if it's still in this datapad, there's nothing to do.
	if (existingID != 0) {
		ManagedReference<SceneObject*> existing = zoneServer->getObject(existingID);

		if (existing != nullptr && existing->getParent().get() == datapad) {
			owner->sendSystemMessage("Your datapad already has the Depot Link for " + depotName + ".");
			return;
		}
	}

	ManagedReference<SceneObject*> link = zoneServer->createObject(String(LINK_TEMPLATE).hashCode(), 2);

	if (link == nullptr) {
		owner->sendSystemMessage("The Depot Link could not be made (is the Resource Depot client TRE installed?).");
		return;
	}

	Locker linkLocker(link, owner);

	DataObjectComponentReference* ref = link->getDataObjectComponent();
	DataObjectComponent* linkData = ref != nullptr ? ref->get() : nullptr;

	if (linkData == nullptr || !linkData->isDepotLinkData()) {
		link->destroyObjectFromDatabase(true);
		return;
	}

	cast<DepotLinkDataComponent*>(linkData)->setDepotID(depot->getObjectID());
	link->setCustomObjectName("Depot Link: " + depotName, false);

	if (!datapad->transferObject(link, -1, true)) {
		link->destroyObjectFromDatabase(true);
		owner->sendSystemMessage("Your datapad is full.");
		return;
	}

	datapad->broadcastObject(link, true);
	linkLocker.release();
	locker.release();

	Locker depotLocker(depot);
	ResourceDepotDataComponent* data = getDepotData(depot);

	if (data != nullptr)
		data->setDepotLinkID(link->getObjectID());

	owner->sendSystemMessage("A Depot Link for " + depotName + " is in your datapad.");
}

void ResourceDepot::notifyDepotDestroyed(StructureObject* depot) {
	ResourceDepotDataComponent* data = getDepotData(depot);

	if (data == nullptr)
		return;

	uint64 depotID = depot->getObjectID();
	uint64 linkID = data->getDepotLinkID();
	uint64 businessID = data->getBusinessID();
	Vector<uint64> harvesters = data->getLinkedHarvesters();

	Core::getTaskManager()->executeTask([depotID, linkID, businessID, harvesters]() {
		ZoneServer* zoneServer = ServerCore::getZoneServer();

		if (zoneServer == nullptr)
			return;

		if (linkID != 0) {
			ManagedReference<SceneObject*> link = zoneServer->getObject(linkID);

			if (link != nullptr) {
				Locker locker(link);
				link->destroyObjectFromWorld(true);
				link->destroyObjectFromDatabase(true);
			}
		}

		for (int i = 0; i < harvesters.size(); ++i) {
			ManagedReference<SceneObject*> object = zoneServer->getObject(harvesters.get(i));

			if (object == nullptr || !object->isHarvesterObject())
				continue;

			HarvesterObject* harvester = cast<HarvesterObject*>(object.get());
			Locker locker(harvester);

			if (harvester->getLinkedDepotID() == depotID)
				harvester->setLinkedDepotID(0);
		}

		if (businessID != 0) {
			ManagedReference<SceneObject*> terminal = zoneServer->getObject(businessID);

			if (terminal != nullptr) {
				Locker locker(terminal);
				BusinessDataComponent* business = BusinessManager::getBusinessData(terminal);

				if (business != nullptr && business->getDepotID() == depotID) {
					business->setDepotID(0);
					business->addLogEntry("The linked Resource Depot was destroyed.");
				}
			}
		}
	}, "ResourceDepotDestroyed");
}

StructureObject* ResourceDepot::getDepotFromLink(SceneObject* link) {
	if (link == nullptr)
		return nullptr;

	DataObjectComponentReference* ref = link->getDataObjectComponent();
	DataObjectComponent* data = ref != nullptr ? ref->get() : nullptr;

	if (data == nullptr || !data->isDepotLinkData())
		return nullptr;

	ZoneServer* zoneServer = link->getZoneServer();

	if (zoneServer == nullptr)
		return nullptr;

	ManagedReference<SceneObject*> obj = zoneServer->getObject(cast<DepotLinkDataComponent*>(data)->getDepotID());

	if (obj == nullptr || !obj->isStructureObject() || !isDepot(obj))
		return nullptr;

	return cast<StructureObject*>(obj.get());
}

// ---------------------------------------------------------------- harvesters

void ResourceDepot::fillHarvesterMenu(HarvesterObject* harvester, ObjectMenuResponse* menuResponse, CreatureObject* creature) {
	if (harvester->getLinkedDepotID() != 0) {
		menuResponse->addRadialMenuItemToRadialID(118, MENU_UNLINK_HARVESTER, 3, "Unlink from Resource Depot");
		return;
	}

	ManagedReference<SceneObject*> datapad = creature->getSlottedObject("datapad");

	if (datapad == nullptr)
		return;

	for (int i = 0; i < datapad->getContainerObjectsSize(); ++i) {
		ManagedReference<SceneObject*> obj = datapad->getContainerObject(i);

		if (obj != nullptr && getDepotFromLink(obj) != nullptr) {
			menuResponse->addRadialMenuItemToRadialID(118, MENU_LINK_HARVESTER, 3, "Link to Resource Depot");
			return;
		}
	}
}

bool ResourceDepot::handleHarvesterMenu(HarvesterObject* harvester, CreatureObject* creature, byte selectedID) {
	if (selectedID == MENU_UNLINK_HARVESTER) {
		unlinkHarvester(creature, harvester);
		return true;
	}

	if (selectedID != MENU_LINK_HARVESTER)
		return false;

	ManagedReference<SceneObject*> datapad = creature->getSlottedObject("datapad");

	if (datapad == nullptr)
		return true;

	Vector<uint64> depotIDs;
	Vector<String> names;

	for (int i = 0; i < datapad->getContainerObjectsSize(); ++i) {
		ManagedReference<SceneObject*> obj = datapad->getContainerObject(i);
		StructureObject* depot = obj != nullptr ? getDepotFromLink(obj) : nullptr;

		if (depot != nullptr && !depotIDs.contains(depot->getObjectID())) {
			depotIDs.add(depot->getObjectID());
			names.add(depot->getDisplayedName());
		}
	}

	if (depotIDs.size() == 0) {
		creature->sendSystemMessage("You need a Depot Link in your datapad.");
		return true;
	}

	if (depotIDs.size() == 1) {
		linkHarvester(creature, harvester, depotIDs.get(0));
		return true;
	}

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::RESOURCE_DEPOT);
	box->setCallback(new ResourceDepotSuiCallback(creature->getZoneServer(), SUI_PICK_DEPOT_FOR_HARVESTER, 0));
	box->setPromptTitle("Link to Resource Depot");
	box->setPromptText("Which depot should " + harvester->getDisplayedName() + " empty into?");
	box->setOkButton(true, "@ok");
	box->setCancelButton(true, "@cancel");

	for (int i = 0; i < depotIDs.size(); ++i)
		box->addMenuItem(names.get(i), depotIDs.get(i));

	box->setUsingObject(harvester);
	sendBox(creature, box);

	return true;
}

void ResourceDepot::linkHarvester(CreatureObject* creature, HarvesterObject* harvester, uint64 depotID) {
	ZoneServer* zoneServer = creature->getZoneServer();

	if (zoneServer == nullptr)
		return;

	ManagedReference<SceneObject*> obj = zoneServer->getObject(depotID);
	ManagedReference<StructureObject*> depot = obj != nullptr && obj->isStructureObject() && isDepot(obj) ? cast<StructureObject*>(obj.get()) : nullptr;

	if (depot == nullptr) {
		creature->sendSystemMessage("That depot no longer exists.");
		return;
	}

	if (!canUse(creature, depot) || !harvester->isOnAdminList(creature)) {
		creature->sendSystemMessage("You must be an administrator of both the harvester and the depot.");
		return;
	}

	// From the radial the harvester is already locked; from a window it isn't.
	if (harvester->isLockedByCurrentThread()) {
		harvester->setLinkedDepotID(depotID);
	} else {
		Locker hlocker(harvester, creature);
		harvester->setLinkedDepotID(depotID);
	}

	ManagedReference<HarvesterObject*> harvesterRef = harvester;
	String harvesterName = harvester->getDisplayedName();
	String depotName = depot->getDisplayedName();

	// The depot side is done in its own task so no two structures are locked at once.
	Core::getTaskManager()->executeTask([depot, harvesterRef, harvesterName] () {
		{
			Locker locker(depot);
			ResourceDepotDataComponent* data = ResourceDepot::getDepotData(depot);

			if (data == nullptr)
				return;

			data->addLinkedHarvester(harvesterRef->getObjectID());
			data->addLogEntry("Linked harvester " + harvesterName);
		}

		ResourceDepot::sweepHarvesters(depot);
	}, "ResourceDepotLinkHarvester");

	creature->sendSystemMessage(harvesterName + " now empties into " + depotName + ".");
}

void ResourceDepot::unlinkHarvester(CreatureObject* creature, HarvesterObject* harvester) {
	uint64 depotID = harvester->getLinkedDepotID();

	if (depotID == 0)
		return;

	ZoneServer* zoneServer = creature->getZoneServer();
	ManagedReference<SceneObject*> obj = zoneServer != nullptr ? zoneServer->getObject(depotID) : nullptr;
	ManagedReference<StructureObject*> depot = obj != nullptr && obj->isStructureObject() && isDepot(obj) ? cast<StructureObject*>(obj.get()) : nullptr;

	// Empty the hopper into the depot one last time before letting go.
	if (depot != nullptr) {
		ManagedReference<HarvesterObject*> harvesterRef = harvester;
		String harvesterName = harvester->getDisplayedName();

		Core::getTaskManager()->executeTask([depot, harvesterRef, harvesterName] () {
			ResourceDepot::sweepHarvesters(depot);

			{
				Locker hlocker(harvesterRef);
				harvesterRef->setLinkedDepotID(0);
			}

			Locker locker(depot);
			ResourceDepotDataComponent* data = ResourceDepot::getDepotData(depot);

			if (data != nullptr) {
				data->removeLinkedHarvester(harvesterRef->getObjectID());
				data->addLogEntry("Unlinked harvester " + harvesterName);
			}
		}, "ResourceDepotUnlinkHarvester");
	} else {
		harvester->setLinkedDepotID(0);
	}

	creature->sendSystemMessage(harvester->getDisplayedName() + " no longer empties into a depot.");
}

int ResourceDepot::sweepHarvesters(StructureObject* depot) {
	if (depot == nullptr)
		return 0;

	ZoneServer* zoneServer = depot->getZoneServer();

	if (zoneServer == nullptr)
		return 0;

	Vector<uint64> linked;

	{
		Locker locker(depot);
		ResourceDepotDataComponent* data = getDepotData(depot);

		if (data == nullptr)
			return 0;

		linked = data->getLinkedHarvesters();
	}

	uint64 depotID = depot->getObjectID();
	int moved = 0;

	for (int h = 0; h < linked.size(); ++h) {
		uint64 harvesterID = linked.get(h);
		ManagedReference<SceneObject*> obj = zoneServer->getObject(harvesterID);
		ManagedReference<HarvesterObject*> harvester = obj != nullptr && obj->isHarvesterObject() ? cast<HarvesterObject*>(obj.get()) : nullptr;

		// Collect the hopper under the harvester's lock only.
		Vector<uint64> spawnIDs;
		Vector<int> amounts;
		Vector<String> names;
		Vector<ManagedReference<ResourceContainer*> > emptied; // SWG-150: to refill if the depot can't take them
		bool stale = false;

		if (harvester == nullptr) {
			stale = true;
		} else {
			Locker hlocker(harvester);

			if (harvester->getLinkedDepotID() != depotID || harvester->getZone() == nullptr) {
				stale = harvester->getLinkedDepotID() != depotID;
			} else {
				harvester->updateInstallationWork();

				Vector<ManagedReference<ResourceContainer*> > hopper;
				HopperList* list = harvester->getHopperList();

				for (int i = 0; i < list->size(); ++i)
					hopper.add(list->get(i));

				for (int i = 0; i < hopper.size(); ++i) {
					ResourceContainer* container = hopper.get(i);

					if (container == nullptr || container->getQuantity() <= 0 || container->getSpawnObject() == nullptr)
						continue;

					spawnIDs.add(container->getSpawnID());
					amounts.add(container->getQuantity());
					names.add(describeSpawn(container->getSpawnObject()));
					emptied.add(container);

					harvester->updateResourceContainerQuantity(container, 0, true);
				}
			}
		}

		uint64 businessID = 0;
		bool depotGone = false;

		{
			Locker locker(depot);
			depotGone = getDepotData(depot) == nullptr;
		}

		if (depotGone) {
			// SWG-150: the depot lost its data (being destroyed) after the hopper was emptied: the harvest goes back
			// into the hopper instead of vanishing. One lock at a time: the depot's is released above.
			if (harvester != nullptr && emptied.size() > 0) {
				Locker hlocker(harvester);

				for (int i = 0; i < emptied.size(); ++i) {
					ResourceContainer* container = emptied.get(i);

					harvester->addResourceToHopper(container);
					harvester->updateResourceContainerQuantity(container, container->getQuantity() + amounts.get(i), true);
				}
			}

			return moved;
		}

		{
			Locker locker(depot);
			ResourceDepotDataComponent* data = getDepotData(depot);

			if (data == nullptr)
				return moved;

			if (stale) {
				data->removeLinkedHarvester(harvesterID);
				continue;
			}

			for (int i = 0; i < spawnIDs.size(); ++i) {
				data->addUnits(spawnIDs.get(i), amounts.get(i));
				data->addLogEntry("+" + formatUnits(amounts.get(i)) + " " + names.get(i) + " from " + harvester->getDisplayedName());
				moved += amounts.get(i);
			}

			businessID = data->getBusinessID();
		}

		// A depot that is a business's warehouse counts the harvest toward its milestones (goal 5).
		if (businessID != 0 && spawnIDs.size() > 0)
			BusinessManager::recordHarvest(businessID, spawnIDs, amounts, depot->getObjectID());
	}

	return moved;
}

void ResourceDepot::scheduleSweep(StructureObject* depot, int delayMs) {
	ManagedWeakReference<StructureObject*> weak = depot;

	Core::getTaskManager()->scheduleTask([weak] () mutable {
		ManagedReference<StructureObject*> strong = weak.get();

		// Stop when the depot is gone (destroyed or the server is shutting down).
		if (strong == nullptr || strong->getZone() == nullptr)
			return;

		ResourceDepot::sweepHarvesters(strong);
		ResourceDepot::scheduleSweep(strong);
	}, "ResourceDepotSweep", delayMs);
}
