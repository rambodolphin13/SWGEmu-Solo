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

const char* ResourceDepot::LINK_TEMPLATE = "object/intangible/data_item/data_resource_depot_link.iff";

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
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_HARVESTERS, 3, "Linked harvesters");
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_SWEEP_NOW, 3, "Collect from harvesters now");
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_LOG, 3, "Log");
	menuResponse->addRadialMenuItemToRadialID(MENU_DEPOT, MENU_GET_LINK, 3, "Get Depot Link");
}

bool ResourceDepot::handleTerminalMenu(StructureObject* depot, SceneObject* terminal, CreatureObject* creature, byte selectedID) {
	if (selectedID < MENU_DEPOT || selectedID > MENU_SWEEP_NOW)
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

					harvester->updateResourceContainerQuantity(container, 0, true);
				}
			}
		}

		uint64 businessID = 0;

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
