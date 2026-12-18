/*
 * BusinessManager.cpp
 *
 * Solo: businesses v1 (GOALS.md goal 5, docs/businesses/BUSINESS-V1.md).
 */

#include "BusinessManager.h"
#include "BusinessDataComponent.h"
#include "BusinessSuiCallback.h"
#include "BusinessOperationsMath.h"
#include "server/zone/managers/offline/DowntimeClock.h"

#include "server/ServerCore.h"
#include "server/zone/ZoneServer.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/creature/credits/CreditObject.h"
#include "server/zone/objects/player/PlayerObject.h"
#include "server/zone/objects/building/BuildingObject.h"
#include "server/zone/objects/structure/StructureObject.h"
#include "server/zone/objects/installation/factory/FactoryObject.h"
#include "server/zone/Zone.h"
#include "server/zone/objects/structure/depot/ResourceDepot.h"
#include "server/zone/objects/structure/depot/ResourceDepotDataComponent.h"
#include "server/zone/objects/player/sui/listbox/SuiListBox.h"
#include "server/zone/objects/player/sui/inputbox/SuiInputBox.h"
#include "server/zone/objects/player/sui/messagebox/SuiMessageBox.h"
#include "server/zone/objects/player/sui/SuiWindowType.h"
#include "server/zone/objects/transaction/TransactionLog.h"
#include "server/zone/packets/object/ObjectMenuResponse.h"
#include "templates/SharedObjectTemplate.h"
#include "server/zone/managers/director/DirectorManager.h"
#include "server/zone/managers/auction/SimulatedMarketLedger.h"

const char* BusinessManager::TERMINAL_TEMPLATE = "object/tangible/business/business_terminal.iff";
const char* BusinessManager::PLAYER_DATA_KEY = "SoloBusiness";
const char* BusinessManager::REGISTRY_KEY = "solo:businessRegistry";
const char* BusinessManager::KNOWN_KEY = "solo:businessKnown";

// SWG-126: "a Mining Company" but "an Entertainment Troupe". capital = true for the start of a sentence.
static String withArticle(const String& name, bool capital = false) {
	bool vowel = !name.isEmpty() && String("AEIOUaeiou").indexOf(name.charAt(0)) >= 0;
	return String(capital ? (vowel ? "An " : "A ") : (vowel ? "an " : "a ")) + name;
}

BusinessManager::BusinessManager() : Logger("BusinessManager") {
	loaded = false;
	maxPerCharacter = 3;
	operationsIntervalMinutes = 60;
	downtimeCatchUpHours = 48;
	clockJumpDays = 7;
	incomeEnabled = true;
	registryLoaded = false;
	operationsStarted = false;
	bootTime = time(0);
}

// ---------------------------------------------------------------- types

void BusinessManager::loadTypes() {
	Locker guard(&loadMutex);

	if (loaded)
		return;

	loaded = true;

	Lua* lua = new Lua();
	lua->init();

	if (!lua->runFile("scripts/custom_scripts/businesses/business_types.lua")) {
		error("could not read scripts/custom_scripts/businesses/business_types.lua; no business types");
		delete lua;
		return;
	}

	LuaObject config = lua->getGlobalObject("BusinessConfig");

	if (config.isValidTable()) {
		maxPerCharacter = config.getIntField("maxPerCharacter", 3);
		operationsIntervalMinutes = Math::max(1, (int)config.getIntField("operationsIntervalMinutes", 60));
		downtimeCatchUpHours = Math::max(0, (int)config.getIntField("downtimeCatchUpHours", 48));
		clockJumpDays = Math::max(1, (int)config.getIntField("clockJumpDays", 7));
		incomeEnabled = config.getBooleanField("incomeEnabled", true);
	}

	config.pop();

	LuaObject list = lua->getGlobalObject("BusinessTypes");

	if (list.isValidTable()) {
		for (int i = 1; i <= list.getTableSize(); ++i) {
			LuaObject entry = list.getObjectAt(i);

			if (entry.isValidTable()) {
				Reference<BusinessType*> type = new BusinessType();
				type->key = entry.getStringField("key");
				type->name = entry.getStringField("name");
				type->description = entry.getStringField("description");
				type->enabled = entry.getBooleanField("enabled", false);
				type->needsDepot = entry.getBooleanField("needsDepot", false);
				type->linksFactories = entry.getBooleanField("linksFactories", false);

				LuaObject upgradeList = entry.getObjectField("upgrades");

				if (upgradeList.isValidTable()) {
					for (int u = 1; u <= upgradeList.getTableSize(); ++u)
						type->upgrades.add(upgradeList.getStringAt(u));
				}

				upgradeList.pop();

				LuaObject income = entry.getObjectField("income");

				if (income.isValidTable()) {
					type->hasIncome = true;
					type->spendPerPatron = income.getFloatField("spendPerPatron", 0);
					type->gambleShare = income.getFloatField("gambleShare", 0);
					type->betPerGambler = income.getFloatField("betPerGambler", 0);
					type->houseEdge = income.getFloatField("houseEdge", 0);
				}

				income.pop();

				LuaObject hq = entry.getObjectField("hq");

				if (hq.isValidTable()) {
					for (int j = 1; j <= hq.getTableSize(); ++j)
						type->hq.add(hq.getStringAt(j));
				}

				hq.pop();

				LuaObject tiers = entry.getObjectField("tiers");

				if (tiers.isValidTable()) {
					for (int t = 1; t <= tiers.getTableSize(); ++t) {
						LuaObject tierObj = tiers.getObjectAt(t);
						BusinessTier tier;

						if (tierObj.isValidTable()) {
							tier.cost = tierObj.getLongField("cost");
							tier.upkeep = tierObj.getLongField("upkeep");
							tier.patronsPerHour = tierObj.getFloatField("patronsPerHour", 0);
							tier.dailyIncomeCap = tierObj.getLongField("dailyIncomeCap");
							tier.maxFactories = tierObj.getIntField("maxFactories", 0);

							LuaObject milestones = tierObj.getObjectField("milestones");

							if (milestones.isValidTable()) {
								for (int m = 1; m <= milestones.getTableSize(); ++m) {
									LuaObject ms = milestones.getObjectAt(m);

									if (ms.isValidTable()) {
										BusinessMilestone milestone;
										milestone.counter = ms.getStringField("counter");
										milestone.target = ms.getLongField("target");
										milestone.label = ms.getStringField("label");
										tier.milestones.add(milestone);
									}

									ms.pop();
								}
							}

							milestones.pop();
						}

						tierObj.pop();
						type->tiers.add(tier);
					}
				}

				tiers.pop();

				if (!type->key.isEmpty()) {
					types.put(type->key, type);
					typeOrder.add(type->key);
				}
			}

			entry.pop();
		}
	}

	list.pop();

	// v3 upgrade tracks: a list of { key, name, effect, perLevel, needsIncome, description, levels = {{cost, hours}} }.
	LuaObject tracks = lua->getGlobalObject("BusinessUpgrades");

	if (tracks.isValidTable()) {
		for (int i = 1; i <= tracks.getTableSize(); ++i) {
			LuaObject entry = tracks.getObjectAt(i);

			if (entry.isValidTable()) {
				Reference<BusinessUpgradeTrack*> track = new BusinessUpgradeTrack();
				track->key = entry.getStringField("key");
				track->name = entry.getStringField("name");
				track->description = entry.getStringField("description");
				track->effect = entry.getStringField("effect");
				track->perLevel = entry.getFloatField("perLevel", 0);
				track->needsIncome = entry.getBooleanField("needsIncome", false);

				LuaObject levels = entry.getObjectField("levels");

				if (levels.isValidTable()) {
					for (int l = 1; l <= levels.getTableSize(); ++l) {
						LuaObject lv = levels.getObjectAt(l);

						if (lv.isValidTable()) {
							BusinessUpgradeLevel level;
							level.cost = lv.getLongField("cost");
							level.hours = lv.getFloatField("hours", 1);
							track->levels.add(level);
						}

						lv.pop();
					}
				}

				levels.pop();

				if (track->effect != "upkeep" && track->effect != "income" && track->effect != "milestones")
					error() << "upgrade track " << track->key << ": unknown effect '" << track->effect << "' (ignored by the server)";

				if (!track->key.isEmpty())
					upgradeTracks.put(track->key, track);
			}

			entry.pop();
		}
	}

	tracks.pop();

	// Types without an `upgrades` list offer every track whose needs they meet.
	for (int i = 0; i < typeOrder.size(); ++i) {
		BusinessType* type = types.get(typeOrder.get(i));

		if (type->upgrades.size() > 0)
			continue;

		for (int t = 0; t < upgradeTracks.size(); ++t) {
			BusinessUpgradeTrack* track = upgradeTracks.elementAt(t).getValue();

			if (!track->needsIncome || type->hasIncome)
				type->upgrades.add(track->key);
		}
	}

	delete lua;

	info(true) << "Loaded " << types.size() << " business types, " << maxPerCharacter << " per character; operations every "
		<< operationsIntervalMinutes << " min, " << upgradeTracks.size() << " upgrade tracks, downtime catch-up " << downtimeCatchUpHours << " h, income " << (incomeEnabled ? "on" : "off") << ".";
}

BusinessType* BusinessManager::getType(const String& key) {
	loadTypes();

	if (!types.contains(key))
		return nullptr;

	return types.get(key);
}

String BusinessManager::getTypeKeyAt(int index) {
	loadTypes();

	if (index < 0 || index >= typeOrder.size())
		return "";

	return typeOrder.get(index);
}

int BusinessManager::getMaxPerCharacter() {
	loadTypes();
	return maxPerCharacter;
}

String BusinessManager::tierName(int tier) const {
	static const char* NAMES[] = {"I", "II", "III", "IV", "V"};

	if (tier < 1 || tier > 5)
		return String::valueOf(tier);

	return NAMES[tier - 1];
}

// ---------------------------------------------------------------- lookups

BusinessDataComponent* BusinessManager::getBusinessData(SceneObject* object) {
	if (object == nullptr)
		return nullptr;

	DataObjectComponentReference* ref = object->getDataObjectComponent();
	DataObjectComponent* data = ref != nullptr ? ref->get() : nullptr;

	if (data == nullptr || !data->isBusinessData())
		return nullptr;

	return cast<BusinessDataComponent*>(data);
}

bool BusinessManager::isInHq(SceneObject* terminal, BusinessDataComponent* data) {
	if (terminal == nullptr || data == nullptr)
		return false;

	// Placed in one of the HQ's cells: a terminal carried in an inventory doesn't count.
	ManagedReference<SceneObject*> parent = terminal->getParent().get();

	if (parent == nullptr || !parent->isCellObject())
		return false;

	ManagedReference<SceneObject*> root = terminal->getRootParent();

	return root != nullptr && root->getObjectID() == data->getHqID();
}

bool BusinessManager::isOwner(CreatureObject* creature, BusinessDataComponent* data) {
	return creature != nullptr && data != nullptr && creature->getObjectID() == data->getOwnerID();
}

SceneObject* BusinessManager::findHqTerminal(BuildingObject* building) {
	if (building == nullptr)
		return nullptr;

	for (int c = 0; c < building->getContainerObjectsSize(); ++c) {
		ManagedReference<SceneObject*> cell = building->getContainerObject(c);

		if (cell == nullptr || !cell->isCellObject())
			continue;

		for (int i = 0; i < cell->getContainerObjectsSize(); ++i) {
			ManagedReference<SceneObject*> obj = cell->getContainerObject(i);

			if (obj != nullptr && getBusinessData(obj) != nullptr)
				return obj;
		}
	}

	return nullptr;
}

Vector<uint64> BusinessManager::getOwnedBusinesses(CreatureObject* creature) {
	Vector<uint64> ids;
	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

	if (ghost == nullptr)
		return ids;

	String text = ghost->getScreenPlayData(PLAYER_DATA_KEY, "owned");
	StringTokenizer tokenizer(text);
	tokenizer.setDelimeter(",");

	ZoneServer* zoneServer = creature->getZoneServer();

	while (tokenizer.hasMoreTokens()) {
		String token;
		tokenizer.getStringToken(token);

		uint64 id = UnsignedLong::valueOf(token);

		// Drop businesses that no longer exist.
		ManagedReference<SceneObject*> obj = zoneServer != nullptr ? zoneServer->getObject(id) : nullptr;

		if (obj != nullptr && getBusinessData(obj) != nullptr)
			ids.add(id);
	}

	return ids;
}

void BusinessManager::setOwnedBusinesses(CreatureObject* creature, const Vector<uint64>& ids) {
	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

	if (ghost == nullptr)
		return;

	StringBuffer text;

	for (int i = 0; i < ids.size(); ++i) {
		if (i > 0)
			text << ",";

		text << ids.get(i);
	}

	ghost->setScreenPlayData(PLAYER_DATA_KEY, "owned", text.toString());
}

void BusinessManager::sendBox(CreatureObject* creature, SuiBox* box) {
	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

	if (ghost == nullptr)
		return;

	ghost->closeSuiWindowType(SuiWindowType::BUSINESS_TERMINAL);
	ghost->addSuiBox(box);
	creature->sendMessage(box->generateMessage());
}

String BusinessManager::validateName(const String& raw) {
	String name = raw.trim();

	if (name.length() < 3 || name.length() > 40)
		return "";

	for (int i = 0; i < name.length(); ++i) {
		char c = name.charAt(i);

		if (!(Character::isLetterOrDigit(c) || c == ' ' || c == '\'' || c == '-' || c == '&' || c == '.'))
			return "";
	}

	return name;
}

// ---------------------------------------------------------------- founding

void BusinessManager::useLicense(CreatureObject* creature, SceneObject* license) {
	loadTypes();

	ManagedReference<SceneObject*> root = creature->getRootParent();

	if (root == nullptr || !root->isBuildingObject()) {
		creature->sendSystemMessage("Use the license inside the building that will be the business's HQ.");
		return;
	}

	BuildingObject* building = cast<BuildingObject*>(root.get());

	if (building->getOwnerObjectID() != creature->getObjectID()) {
		creature->sendSystemMessage("You must own this building to make it a business HQ.");
		return;
	}

	if (findHqTerminal(building) != nullptr || hasBusinessFor(creature, building->getObjectID())) {
		creature->sendSystemMessage("This building is already a business HQ.");
		return;
	}

	if (getOwnedBusinesses(creature).size() >= maxPerCharacter) {
		creature->sendSystemMessage("You already own " + String::valueOf(maxPerCharacter) + " businesses, the most one character can run.");
		return;
	}

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::BUSINESS_TERMINAL);
	box->setCallback(new BusinessSuiCallback(creature->getZoneServer(), SUI_PICK_TYPE));
	box->setPromptTitle("Found a business");
	box->setOkButton(true, "@ok");
	box->setCancelButton(true, "@cancel");

	StringBuffer prompt;
	prompt << "This building becomes the business's HQ and keeps its normal use. Pick the kind of business:";

	int count = 0;

	for (int i = 0; i < typeOrder.size(); ++i) {
		BusinessType* type = types.get(typeOrder.get(i));

		if (!type->enabled || !fitsHq(type, building))
			continue;

		prompt << "\n\n" << type->name << ": " << type->description;
		box->addMenuItem(type->name, i + 1);
		++count;
	}

	if (count == 0) {
		creature->sendSystemMessage("No business you can found yet fits this building.");
		return;
	}

	box->setPromptText(prompt.toString());
	box->setUsingObject(license);
	sendBox(creature, box);
}

bool BusinessManager::fitsHq(BusinessType* type, BuildingObject* building) {
	if (type == nullptr || building == nullptr || building->getObjectTemplate() == nullptr)
		return false;

	String templatePath = building->getObjectTemplate()->getFullTemplateString();

	for (int h = 0; h < type->hq.size(); ++h) {
		if (templatePath.indexOf(type->hq.get(h)) != -1)
			return true;
	}

	return false;
}

void BusinessManager::promptName(CreatureObject* creature, SceneObject* license, const String& typeKey) {
	BusinessType* type = getType(typeKey);

	if (type == nullptr)
		return;

	ManagedReference<SuiInputBox*> box = new SuiInputBox(creature, SuiWindowType::BUSINESS_TERMINAL);
	box->setCallback(new BusinessSuiCallback(creature->getZoneServer(), SUI_NAME, typeKey));
	box->setPromptTitle("Name your " + type->name);
	box->setPromptText("What is the business called? 3 to 40 letters, numbers, spaces and ' - & .");
	box->setMaxInputSize(40);
	box->setUsingObject(license);
	sendBox(creature, box);
}

void BusinessManager::foundBusiness(CreatureObject* creature, SceneObject* license, const String& typeKey, const String& rawName) {
	BusinessType* type = getType(typeKey);
	ZoneServer* zoneServer = creature->getZoneServer();
	ManagedReference<SceneObject*> inventory = creature->getSlottedObject("inventory");

	if (type == nullptr || !type->enabled || zoneServer == nullptr || inventory == nullptr || license == nullptr)
		return;

	String name = validateName(rawName);

	if (name.isEmpty()) {
		creature->sendSystemMessage("That name can't be used. Use 3 to 40 letters, numbers, spaces and ' - & .");
		return;
	}

	// Check everything again: the windows may have been open a while.
	if (license->getParent().get() != inventory) {
		creature->sendSystemMessage("The license must be in your inventory.");
		return;
	}

	ManagedReference<SceneObject*> root = creature->getRootParent();

	if (root == nullptr || !root->isBuildingObject()) {
		creature->sendSystemMessage("Use the license inside the building that will be the business's HQ.");
		return;
	}

	ManagedReference<BuildingObject*> building = cast<BuildingObject*>(root.get());

	if (building->getOwnerObjectID() != creature->getObjectID() || findHqTerminal(building) != nullptr || hasBusinessFor(creature, building->getObjectID())) {
		creature->sendSystemMessage("This building can't become a business HQ.");
		return;
	}

	// Codex review 2026-12-12: the player may have walked into another building since picking the type. The license
	// is only used up further down, so refusing here keeps it.
	if (!fitsHq(type, building)) {
		creature->sendSystemMessage(withArticle(type->name, true) + " can't have this building as its HQ. Use the license again inside the building you picked.");
		return;
	}

	Vector<uint64> owned = getOwnedBusinesses(creature);

	if (owned.size() >= maxPerCharacter) {
		creature->sendSystemMessage("You already own as many businesses as one character can run.");
		return;
	}

	if (inventory->isContainerFullRecursive()) {
		creature->sendSystemMessage("Your inventory is full.");
		return;
	}

	ManagedReference<SceneObject*> terminal = zoneServer->createObject(String(TERMINAL_TEMPLATE).hashCode(), 2);

	if (terminal == nullptr) {
		creature->sendSystemMessage("The Business Terminal could not be made (is the solo_economy client TRE installed?).");
		return;
	}

	Locker tlocker(terminal, creature);

	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr) {
		terminal->destroyObjectFromDatabase(true);
		return;
	}

	data->found(type->key, name, creature->getObjectID(), building->getObjectID());
	data->addLogEntry("Founded by " + creature->getFirstName() + " in " + building->getDisplayedName());
	terminal->setCustomObjectName(name + " - Business Terminal", false);

	if (!inventory->transferObject(terminal, -1, true)) {
		terminal->destroyObjectFromDatabase(true);
		return;
	}

	inventory->broadcastObject(terminal, true);
	tlocker.release();

	{
		Locker llocker(license, creature);
		license->destroyObjectFromWorld(true);
		license->destroyObjectFromDatabase(true);
	}

	owned.add(terminal->getObjectID());
	setOwnedBusinesses(creature, owned);
	registerBusiness(terminal->getObjectID());

	TransactionLog trx(TrxCode::PLAYERMISCACTION, creature, terminal);
	trx.addState("business", "founded");
	trx.addState("businessType", type->key);

	creature->sendSystemMessage("You founded " + name + ", " + withArticle(type->name) + ". Its Business Terminal is in your inventory: place it inside this building.");

	if (type->needsDepot)
		creature->sendSystemMessage(withArticle(type->name, true) + " works through a Resource Depot: use the terminal's Link Resource Depot with a Depot Link in your datapad.");
}

// ---------------------------------------------------------------- terminal

void BusinessManager::fillTerminalMenu(SceneObject* terminal, ObjectMenuResponse* menuResponse, CreatureObject* creature) {
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr || !data->isFounded() || !isOwner(creature, data))
		return;

	// Businesses founded before v2 join the operations registry the first time their owner opens the terminal.
	registerBusiness(terminal->getObjectID());

	BusinessType* type = getType(data->getTypeKey());

	menuResponse->addRadialMenuItem(MENU_BUSINESS, 3, "Business");
	menuResponse->addRadialMenuItemToRadialID(MENU_BUSINESS, MENU_DEPOSIT, 3, "Treasury: deposit");
	menuResponse->addRadialMenuItemToRadialID(MENU_BUSINESS, MENU_WITHDRAW, 3, "Treasury: withdraw");
	menuResponse->addRadialMenuItemToRadialID(MENU_BUSINESS, MENU_TIER_UP, 3, "Raise tier");

	if (type != nullptr && type->upgrades.size() > 0)
		menuResponse->addRadialMenuItemToRadialID(MENU_BUSINESS, MENU_UPGRADES, 3, "Upgrades");

	if (type != nullptr && type->linksFactories) {
		menuResponse->addRadialMenuItemToRadialID(MENU_BUSINESS, MENU_LINK_FACTORY, 3, "Link a factory");

		if (data->getLinkedFactories().size() > 0)
			menuResponse->addRadialMenuItemToRadialID(MENU_BUSINESS, MENU_UNLINK_FACTORIES, 3, "Unlink all factories");
	}

	if (type != nullptr && type->needsDepot) {
		if (data->getDepotID() == 0)
			menuResponse->addRadialMenuItemToRadialID(MENU_BUSINESS, MENU_LINK_DEPOT, 3, "Link Resource Depot");
		else
			menuResponse->addRadialMenuItemToRadialID(MENU_BUSINESS, MENU_UNLINK_DEPOT, 3, "Unlink Resource Depot");
	}

	menuResponse->addRadialMenuItemToRadialID(MENU_BUSINESS, MENU_LOG, 3, "Log");
	menuResponse->addRadialMenuItemToRadialID(MENU_BUSINESS, MENU_RENAME, 3, "Rename");
	menuResponse->addRadialMenuItemToRadialID(MENU_BUSINESS, MENU_CLOSE, 3, "Close the business");
}

int BusinessManager::handleTerminalMenu(SceneObject* terminal, CreatureObject* creature, byte selectedID) {
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr || !data->isFounded())
		return 1;

	if (selectedID == MENU_OVERVIEW) {
		sendOverview(creature, terminal);
		return 0;
	}

	if (selectedID < MENU_BUSINESS || selectedID > MENU_UNLINK_FACTORIES)
		return 1;

	if (!isOwner(creature, data)) {
		creature->sendSystemMessage("Only the business's owner can do that.");
		return 0;
	}

	// The books can be read anywhere; running the business happens at the HQ.
	if (selectedID != MENU_LOG && selectedID != MENU_BUSINESS && selectedID != MENU_CLOSE && !isInHq(terminal, data)) {
		creature->sendSystemMessage("Place the Business Terminal inside its HQ building first.");
		return 0;
	}

	switch (selectedID) {
	case MENU_BUSINESS:
		sendOverview(creature, terminal);
		break;
	case MENU_DEPOSIT:
		promptCredits(creature, terminal, true);
		break;
	case MENU_WITHDRAW:
		promptCredits(creature, terminal, false);
		break;
	case MENU_TIER_UP:
		tierUp(creature, terminal);
		break;
	case MENU_LINK_DEPOT:
		promptLinkDepot(creature, terminal);
		break;
	case MENU_UNLINK_DEPOT:
		unlinkDepot(creature, terminal);
		break;
	case MENU_LOG:
		sendLog(creature, terminal);
		break;
	case MENU_RENAME: {
		ManagedReference<SuiInputBox*> box = new SuiInputBox(creature, SuiWindowType::BUSINESS_TERMINAL);
		box->setCallback(new BusinessSuiCallback(creature->getZoneServer(), SUI_RENAME));
		box->setPromptTitle("Rename the business");
		box->setPromptText("New name (3 to 40 letters, numbers, spaces and ' - & .):");
		box->setDefaultInput(data->getBusinessName());
		box->setMaxInputSize(40);
		box->setUsingObject(terminal);
		sendBox(creature, box);
		break;
	}
	case MENU_CLOSE:
		promptClose(creature, terminal);
		break;
	case MENU_UPGRADES:
		sendUpgrades(creature, terminal);
		break;
	case MENU_LINK_FACTORY:
		promptLinkFactory(creature, terminal);
		break;
	case MENU_UNLINK_FACTORIES:
		unlinkFactories(creature, terminal);
		break;
	default:
		break;
	}

	return 0;
}

void BusinessManager::sendOverview(CreatureObject* creature, SceneObject* terminal) {
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr)
		return;

	BusinessType* type = getType(data->getTypeKey());
	ZoneServer* zoneServer = creature->getZoneServer();

	StringBuffer text;
	text << data->getBusinessName() << "\n";
	text << (type != nullptr ? type->name : data->getTypeKey()) << ", tier " << tierName(data->getTier()) << "\n";

	ManagedReference<SceneObject*> hq = zoneServer != nullptr ? zoneServer->getObject(data->getHqID()) : nullptr;
	text << "HQ: " << (hq != nullptr ? hq->getDisplayedName() : String("(gone)"));

	if (!isInHq(terminal, data))
		text << "  (terminal is not in the HQ)";

	text << "\nTreasury: " << ResourceDepot::formatUnits(data->getTreasury()) << " credits\n";

	if (type != nullptr && type->needsDepot) {
		ManagedReference<SceneObject*> depot = data->getDepotID() != 0 && zoneServer != nullptr ? zoneServer->getObject(data->getDepotID()) : nullptr;
		text << "Resource Depot: " << (depot != nullptr ? depot->getDisplayedName() : String("none linked")) << "\n";
	}

	const BusinessTier* current = type != nullptr ? type->getTier(data->getTier()) : nullptr;

	if (current != nullptr && (current->upkeep > 0 || type->hasIncome)) {
		text << "\nUpkeep: " << ResourceDepot::formatUnits(current->upkeep) << " credits a week, paid from the treasury as it runs.";

		if (data->getUpkeepDebt() > 0)
			text << "\nOVERDUE upkeep: " << ResourceDepot::formatUnits(data->getUpkeepDebt()) << " credits. The business earns nothing until you deposit enough to pay it.";

		if (type->hasIncome) {
			uint32 day = time(0) / 86400;
			float capacity = getEffectMultiplier(type, data, "income");
			text << "\nCustomers: about " << String::valueOf((int)(current->patronsPerHour * capacity + 0.5f)) << " an hour. Earned today: "
				<< ResourceDepot::formatUnits(data->getIncomeToday(day)) << " (daily limit " << ResourceDepot::formatUnits((uint64)(current->dailyIncomeCap * capacity + 0.5f))
				<< "; a catch-up after downtime may go over it).";

			if (!incomeEnabled)
				text << "\n(Business income is switched off on this server.)";
		}

		text << "\n";
	}

	if (current != nullptr && data->getTier() < type->tiers.size() + 1 && data->getTier() < BusinessDataComponent::MAXTIER
			&& (current->cost > 0 || current->milestones.size() > 0)) {
		const BusinessTier& next = type->tiers.get(data->getTier() - 1);

		text << "\nTo reach tier " << tierName(data->getTier() + 1) << ":\n";

		for (int i = 0; i < next.milestones.size(); ++i) {
			const BusinessMilestone& ms = next.milestones.get(i);
			uint64 have = data->getCounter(ms.counter);
			text << "  " << ms.label << ": " << ResourceDepot::formatUnits(have > ms.target ? ms.target : have) << " / " << ResourceDepot::formatUnits(ms.target) << (have >= ms.target ? "  done" : "") << "\n";
		}

		text << "  Cost: " << ResourceDepot::formatUnits(next.cost) << " credits from the treasury\n";
	} else {
		text << "\nThis business is at its highest tier.\n";
	}

	if (type != nullptr && type->needsDepot)
		text << "\nLifetime: " << ResourceDepot::formatUnits(data->getLifetime("units_harvested")) << " units harvested.";

	if (type != nullptr && type->linksFactories) {
		const BusinessTier* t = type->getTier(data->getTier());
		text << "\nFactories linked: " << data->getLinkedFactories().size() << " / " << (t != nullptr ? t->maxFactories : 0)
			<< ". Lifetime: " << ResourceDepot::formatUnits(data->getLifetime("items_manufactured")) << " items made.";
	}

	if (type != nullptr && type->hasIncome)
		text << "\nLifetime: " << ResourceDepot::formatUnits(data->getLifetime("patrons_served")) << " patrons, "
			<< ResourceDepot::formatUnits(data->getLifetime("credits_wagered")) << " credits wagered, "
			<< ResourceDepot::formatUnits(data->getCreditsEarned()) << " credits earned.";

	if (type != nullptr && type->upgrades.size() > 0) {
		StringBuffer ups;

		for (int i = 0; i < type->upgrades.size(); ++i) {
			BusinessUpgradeTrack* track = getUpgradeTrack(type->upgrades.get(i));

			if (track != nullptr)
				ups << (ups.length() > 0 ? ", " : "") << track->name << " " << data->getUpgradeLevel(track->key);
		}

		text << "\nUpgrades: " << ups.toString();

		if (data->isBuilding()) {
			BusinessUpgradeTrack* building = getUpgradeTrack(data->getBuildTrack());
			text << " (building " << (building != nullptr ? building->name : String(data->getBuildTrack())) << " " << data->getBuildLevel()
				<< ", " << formatDuration(data->getBuildSecondsLeft()) << " left)";
		}
	}

	if (data->getCreditsUpkeep() > 0)
		text << "\nUpkeep paid so far: " << ResourceDepot::formatUnits(data->getCreditsUpkeep()) << " credits.";

	text << "\nTreasury in " << ResourceDepot::formatUnits(data->getCreditsIn()) << ", out " << ResourceDepot::formatUnits(data->getCreditsOut())
		<< ", spent on the business " << ResourceDepot::formatUnits(data->getCreditsSunk()) << ".";

	ManagedReference<SuiMessageBox*> box = new SuiMessageBox(creature, SuiWindowType::BUSINESS_TERMINAL);
	box->setPromptTitle(data->getBusinessName());
	box->setPromptText(text.toString());
	box->setUsingObject(terminal);
	sendBox(creature, box);
}

void BusinessManager::sendLog(CreatureObject* creature, SceneObject* terminal) {
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr)
		return;

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::BUSINESS_TERMINAL);
	box->setPromptTitle(data->getBusinessName() + " - Log");
	box->setPromptText("Newest first.");
	box->setOkButton(true, "@ok");

	const Vector<String>& log = data->getLog();

	for (int i = log.size() - 1; i >= 0; --i)
		box->addMenuItem(log.get(i));

	box->setUsingObject(terminal);
	sendBox(creature, box);
}

void BusinessManager::promptCredits(CreatureObject* creature, SceneObject* terminal, bool deposit) {
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr)
		return;

	ManagedReference<SuiInputBox*> box = new SuiInputBox(creature, SuiWindowType::BUSINESS_TERMINAL);
	box->setCallback(new BusinessSuiCallback(creature->getZoneServer(), deposit ? SUI_DEPOSIT : SUI_WITHDRAW));
	box->setPromptTitle(deposit ? "Treasury: deposit" : "Treasury: withdraw");
	box->setPromptText("Treasury: " + ResourceDepot::formatUnits(data->getTreasury()) + " credits. Cash on hand: " +
		ResourceDepot::formatUnits(creature->getCashCredits()) + ".\nHow many credits?");
	box->setMaxInputSize(10);
	box->setUsingObject(terminal);
	sendBox(creature, box);
}

void BusinessManager::moveCredits(CreatureObject* creature, SceneObject* terminal, bool deposit, int amount) {
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr || amount <= 0)
		return;

	// Review 2026-12-12: bill the time since the last pass at the old treasury and debt before they change.
	settle(terminal, data);

	if (deposit) {
		if (creature->getCashCredits() < amount) {
			creature->sendSystemMessage("You don't have that much cash.");
			return;
		}

		TransactionLog trx(creature, terminal, TrxCode::PLAYERMISCACTION, amount, true);
		trx.addState("business", "treasuryDeposit");

		creature->subtractCashCredits(amount);
		data->depositCredits(amount);
		data->addToCounter("credits_invested", amount);
		data->addLogEntry("+" + ResourceDepot::formatUnits(amount) + " credits into the treasury from " + creature->getFirstName());
		writeLedger("business_deposit", terminal, data, 0, 0, "transfer " + String::valueOf(amount) + " from " + creature->getFirstName(), amount);
		creature->sendSystemMessage("You put " + ResourceDepot::formatUnits(amount) + " credits in the treasury.");

		uint64 debtPaid = data->payDebtFromTreasury();

		if (debtPaid > 0) {
			data->addLogEntry("Paid " + ResourceDepot::formatUnits(debtPaid) + " credits of overdue upkeep");
			writeLedger("business_upkeep", terminal, data, 0, debtPaid, "overdue upkeep paid");
			creature->sendSystemMessage(ResourceDepot::formatUnits(debtPaid) + " credits paid overdue upkeep." +
				(data->getUpkeepDebt() == 0 ? String(" The business is running again.") : " Still owed: " + ResourceDepot::formatUnits(data->getUpkeepDebt()) + "."));
		}
	} else {
		if (data->getTreasury() < (uint64)amount) {
			creature->sendSystemMessage("The treasury doesn't hold that much.");
			return;
		}

		// Review 2026-12-12: the credit methods drop anything past the cash and bank caps, so check first and leave
		// the treasury alone if it can't all fit.
		if ((uint64)amount > creditRoom(creature)) {
			creature->sendSystemMessage("You can't carry that many more credits: you can take at most " + ResourceDepot::formatUnits(creditRoom(creature)) + " now.");
			return;
		}

		if (!data->withdrawCredits(amount)) {
			creature->sendSystemMessage("The treasury doesn't hold that much.");
			return;
		}

		TransactionLog trx(terminal, creature, TrxCode::PLAYERMISCACTION, amount, true);
		trx.addState("business", "treasuryWithdraw");

		creature->addCashCredits(amount, true);
		data->addLogEntry("-" + ResourceDepot::formatUnits(amount) + " credits from the treasury to " + creature->getFirstName());
		writeLedger("business_withdraw", terminal, data, 0, 0, "transfer " + String::valueOf(amount) + " to " + creature->getFirstName(), amount);
		creature->sendSystemMessage("You took " + ResourceDepot::formatUnits(amount) + " credits from the treasury.");
	}
}

void BusinessManager::tierUp(CreatureObject* creature, SceneObject* terminal) {
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr)
		return;

	BusinessType* type = getType(data->getTypeKey());

	// Review 2026-12-12: the time since the last pass is billed at the old tier (and may put the business in debt).
	settle(terminal, data);

	if (type == nullptr || data->getTier() >= BusinessDataComponent::MAXTIER || data->getTier() > type->tiers.size()) {
		creature->sendSystemMessage("This business can't go any higher.");
		return;
	}

	if (data->getUpkeepDebt() > 0) {
		creature->sendSystemMessage("Pay the overdue upkeep first (" + ResourceDepot::formatUnits(data->getUpkeepDebt()) + " credits): deposit into the treasury.");
		return;
	}

	const BusinessTier& next = type->tiers.get(data->getTier() - 1);

	if (next.milestones.size() == 0 && next.cost == 0) {
		creature->sendSystemMessage("This business can't go any higher.");
		return;
	}

	for (int i = 0; i < next.milestones.size(); ++i) {
		const BusinessMilestone& ms = next.milestones.get(i);

		if (data->getCounter(ms.counter) < ms.target) {
			creature->sendSystemMessage("Not yet: " + ms.label + " " + ResourceDepot::formatUnits(data->getCounter(ms.counter)) + " / " + ResourceDepot::formatUnits(ms.target) + ".");
			return;
		}
	}

	if (!data->spendCredits(next.cost)) {
		creature->sendSystemMessage("The treasury needs " + ResourceDepot::formatUnits(next.cost) + " credits for this.");
		return;
	}

	TransactionLog trx(terminal, nullptr, TrxCode::PLAYERMISCACTION, (int)next.cost, true);
	trx.addState("business", "tierUp");

	data->raiseTier();
	data->addLogEntry("Raised to tier " + tierName(data->getTier()) + " (" + ResourceDepot::formatUnits(next.cost) + " credits)");
	writeLedger("business_tier_up", terminal, data, 0, next.cost, "to tier " + String::valueOf(data->getTier()));
	creature->sendSystemMessage(data->getBusinessName() + " is now tier " + tierName(data->getTier()) + ".");
}

void BusinessManager::promptLinkDepot(CreatureObject* creature, SceneObject* terminal) {
	ManagedReference<SceneObject*> datapad = creature->getSlottedObject("datapad");

	if (datapad == nullptr)
		return;

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::BUSINESS_TERMINAL);
	box->setCallback(new BusinessSuiCallback(creature->getZoneServer(), SUI_PICK_DEPOT));
	box->setPromptTitle("Link Resource Depot");
	box->setPromptText("Which depot does the company work through? Its linked harvesters' output counts toward the milestones.");
	box->setOkButton(true, "@ok");
	box->setCancelButton(true, "@cancel");

	int count = 0;

	for (int i = 0; i < datapad->getContainerObjectsSize(); ++i) {
		ManagedReference<SceneObject*> obj = datapad->getContainerObject(i);
		StructureObject* depot = obj != nullptr ? ResourceDepot::getDepotFromLink(obj) : nullptr;

		if (depot != nullptr) {
			box->addMenuItem(depot->getDisplayedName(), depot->getObjectID());
			++count;
		}
	}

	if (count == 0) {
		creature->sendSystemMessage("You need a Depot Link in your datapad (place a Resource Depot first).");
		return;
	}

	box->setUsingObject(terminal);
	sendBox(creature, box);
}

void BusinessManager::linkDepot(CreatureObject* creature, SceneObject* terminal, uint64 depotID) {
	BusinessDataComponent* data = getBusinessData(terminal);
	ZoneServer* zoneServer = creature->getZoneServer();

	if (data == nullptr || zoneServer == nullptr)
		return;

	ManagedReference<SceneObject*> obj = zoneServer->getObject(depotID);
	ManagedReference<StructureObject*> depot = obj != nullptr && obj->isStructureObject() && ResourceDepot::isDepot(obj) ? cast<StructureObject*>(obj.get()) : nullptr;

	if (depot == nullptr || !ResourceDepot::canUse(creature, depot)) {
		creature->sendSystemMessage("You can't link that depot.");
		return;
	}

	if (data->getDepotID() == depotID) {
		creature->sendSystemMessage("That depot already works for this business.");
		return;
	}

	if (data->getDepotID() != 0) {
		creature->sendSystemMessage("Unlink the current depot first.");
		return;
	}

	// Claim the depot under its own lock, then write this business's side (completeDepotLink): never two structure
	// locks at once, and two requests for one depot can't both win.
	uint64 businessID = terminal->getObjectID();
	uint64 creatureID = creature->getObjectID();

	Core::getTaskManager()->executeTask([depotID, businessID, creatureID] () {
		BusinessManager::completeDepotLink(depotID, businessID, creatureID);
	}, "BusinessLinkDepot");

	creature->sendSystemMessage("Linking " + depot->getDisplayedName() + "...");
}

namespace {
	void tellCreature(uint64 creatureID, const String& text) {
		ZoneServer* zoneServer = ServerCore::getZoneServer();
		ManagedReference<SceneObject*> obj = zoneServer != nullptr ? zoneServer->getObject(creatureID) : nullptr;

		if (obj == nullptr || !obj->isCreatureObject())
			return;

		CreatureObject* creature = obj->asCreatureObject();

		if (creature->isOnline())
			creature->sendSystemMessage(text);
	}

	// Does business `businessID` still link depot `depotID`? Locks only the terminal.
	bool businessClaims(uint64 businessID, uint64 depotID) {
		ZoneServer* zoneServer = ServerCore::getZoneServer();
		ManagedReference<SceneObject*> terminal = zoneServer != nullptr ? zoneServer->getObject(businessID) : nullptr;

		if (terminal == nullptr)
			return false;

		Locker locker(terminal);
		BusinessDataComponent* data = BusinessManager::getBusinessData(terminal);

		return data != nullptr && data->isFounded() && data->getDepotID() == depotID;
	}
}

void BusinessManager::completeDepotLink(uint64 depotID, uint64 businessID, uint64 creatureID) {
	ZoneServer* zoneServer = ServerCore::getZoneServer();

	if (zoneServer == nullptr)
		return;

	ManagedReference<SceneObject*> obj = zoneServer->getObject(depotID);
	ManagedReference<StructureObject*> depot = obj != nullptr && obj->isStructureObject() && ResourceDepot::isDepot(obj) ? cast<StructureObject*>(obj.get()) : nullptr;

	if (depot == nullptr) {
		tellCreature(creatureID, "That depot no longer exists.");
		return;
	}

	String depotName = depot->getDisplayedName();

	// 1. Who has the depot now? A stale claim (its business closed or linked elsewhere) may be taken over.
	uint64 holder = 0;

	{
		Locker locker(depot);
		ResourceDepotDataComponent* depotData = ResourceDepot::getDepotData(depot);

		if (depotData == nullptr)
			return;

		holder = depotData->getBusinessID();
	}

	if (holder != 0 && holder != businessID && businessClaims(holder, depotID)) {
		tellCreature(creatureID, "That depot already works for another business. Unlink it there first.");
		return;
	}

	// 2. Claim it, if nobody changed it since step 1.
	{
		Locker locker(depot);
		ResourceDepotDataComponent* depotData = ResourceDepot::getDepotData(depot);

		if (depotData == nullptr || depotData->getBusinessID() != holder) {
			tellCreature(creatureID, "That depot changed while linking: try again.");
			return;
		}

		depotData->setBusinessID(businessID);

		if (holder != businessID)
			depotData->addLogEntry("Now the warehouse of a business");
	}

	// 3. The business side. If the business closed or linked another depot meanwhile, give the claim back.
	ManagedReference<SceneObject*> terminal = zoneServer->getObject(businessID);
	bool linked = false;

	if (terminal != nullptr) {
		Locker locker(terminal);
		BusinessDataComponent* data = getBusinessData(terminal);

		if (data != nullptr && data->isFounded() && (data->getDepotID() == 0 || data->getDepotID() == depotID)) {
			if (data->getDepotID() == 0)
				data->addLogEntry("Linked Resource Depot " + depotName);

			data->setDepotID(depotID);
			linked = true;
		}
	}

	if (!linked) {
		releaseDepotClaim(depotID, businessID);
		tellCreature(creatureID, "The business changed while linking: the depot was not linked.");
		return;
	}

	tellCreature(creatureID, depotName + " is now this business's depot.");
}

void BusinessManager::releaseDepotClaim(uint64 depotID, uint64 businessID) {
	ZoneServer* zoneServer = ServerCore::getZoneServer();
	ManagedReference<SceneObject*> obj = zoneServer != nullptr ? zoneServer->getObject(depotID) : nullptr;

	if (obj == nullptr || !obj->isStructureObject() || !ResourceDepot::isDepot(obj))
		return;

	ManagedReference<StructureObject*> depot = cast<StructureObject*>(obj.get());
	Locker locker(depot);
	ResourceDepotDataComponent* depotData = ResourceDepot::getDepotData(depot);

	// Compare and clear: only our own claim.
	if (depotData != nullptr && depotData->getBusinessID() == businessID)
		depotData->setBusinessID(0);
}

void BusinessManager::reconcileDepot(uint64 businessID) {
	// After a restart: the business side says depot D; make sure D says this business, else drop the business side.
	ZoneServer* zoneServer = ServerCore::getZoneServer();
	ManagedReference<SceneObject*> terminal = zoneServer != nullptr ? zoneServer->getObject(businessID) : nullptr;

	if (terminal == nullptr)
		return;

	uint64 depotID = 0;

	{
		Locker locker(terminal);
		BusinessDataComponent* data = getBusinessData(terminal);
		depotID = data != nullptr && data->isFounded() ? data->getDepotID() : 0;
	}

	if (depotID == 0)
		return;

	ManagedReference<SceneObject*> obj = zoneServer->getObject(depotID);
	uint64 holder = 0;

	// SWG-125: during shutdown getObject() returns nullptr for everything; that is not a missing depot.
	if (obj == nullptr && zoneServer->isServerShuttingDown())
		return;

	if (obj != nullptr && obj->isStructureObject() && ResourceDepot::isDepot(obj)) {
		ManagedReference<StructureObject*> depot = cast<StructureObject*>(obj.get());
		Locker locker(depot);
		ResourceDepotDataComponent* depotData = ResourceDepot::getDepotData(depot);

		if (depotData != nullptr) {
			if (depotData->getBusinessID() == 0)
				depotData->setBusinessID(businessID);   // the depot side of a link that was cut short: finish it

			holder = depotData->getBusinessID();
		}
	}

	if (holder == businessID)
		return;

	Locker locker(terminal);
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data != nullptr && data->getDepotID() == depotID) {
		data->setDepotID(0);
		data->addLogEntry("Its Resource Depot link was lost (the depot is gone or works for another business): link a depot again");
		BusinessManager::instance()->info(true) << "business " << businessID << ": dropped a stale link to depot " << depotID;
	}
}

void BusinessManager::unlinkDepot(CreatureObject* creature, SceneObject* terminal) {
	BusinessDataComponent* data = getBusinessData(terminal);
	ZoneServer* zoneServer = creature->getZoneServer();

	if (data == nullptr || zoneServer == nullptr || data->getDepotID() == 0)
		return;

	ManagedReference<SceneObject*> obj = zoneServer->getObject(data->getDepotID());
	ManagedReference<StructureObject*> depot = obj != nullptr && obj->isStructureObject() && ResourceDepot::isDepot(obj) ? cast<StructureObject*>(obj.get()) : nullptr;
	uint64 businessID = terminal->getObjectID();

	data->setDepotID(0);
	data->addLogEntry("Unlinked its Resource Depot");

	if (depot != nullptr) {
		Core::getTaskManager()->executeTask([depot, businessID] () {
			Locker locker(depot);
			ResourceDepotDataComponent* depotData = ResourceDepot::getDepotData(depot);

			if (depotData != nullptr && depotData->getBusinessID() == businessID)
				depotData->setBusinessID(0);
		}, "BusinessUnlinkDepot");
	}

	creature->sendSystemMessage("The business no longer has a Resource Depot.");
}

void BusinessManager::rename(CreatureObject* creature, SceneObject* terminal, const String& raw) {
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr)
		return;

	String name = validateName(raw);

	if (name.isEmpty()) {
		creature->sendSystemMessage("That name can't be used. Use 3 to 40 letters, numbers, spaces and ' - & .");
		return;
	}

	data->addLogEntry("Renamed from " + data->getBusinessName() + " to " + name);
	data->setBusinessName(name);
	terminal->setCustomObjectName(name + " - Business Terminal", true);
	creature->sendSystemMessage("The business is now called " + name + ".");
}

void BusinessManager::promptClose(CreatureObject* creature, SceneObject* terminal) {
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr)
		return;

	ManagedReference<SuiInputBox*> box = new SuiInputBox(creature, SuiWindowType::BUSINESS_TERMINAL);
	box->setCallback(new BusinessSuiCallback(creature->getZoneServer(), SUI_CLOSE));
	box->setPromptTitle("Close " + data->getBusinessName());
	box->setPromptText("This ends the business for good: its tier and history are lost, and the terminal is destroyed. "
		"The treasury (" + ResourceDepot::formatUnits(data->getTreasury()) + " credits) goes to your bank. "
		"A linked depot and its resources stay yours.\n\nType CLOSE to confirm.");
	box->setMaxInputSize(10);
	box->setUsingObject(terminal);
	sendBox(creature, box);
}

void BusinessManager::closeBusiness(CreatureObject* creature, SceneObject* terminal) {
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr || !isOwner(creature, data))
		return;

	// Bank credits are an int: a bigger treasury must be withdrawn first.
	if (data->getTreasury() > 2000000000ULL) {
		creature->sendSystemMessage("Withdraw most of the treasury before closing (at most 2,000,000,000 credits can go to your bank at once).");
		return;
	}

	uint64 refund = data->getTreasury();

	// Review 2026-12-12: the refund must fit in the owner's bank and cash, or credits would be lost.
	if (refund > creditRoom(creature)) {
		creature->sendSystemMessage("You can't hold the whole treasury (" + ResourceDepot::formatUnits(refund) + " credits): you have room for " +
			ResourceDepot::formatUnits(creditRoom(creature)) + ". Spend or move credits, then close the business.");
		return;
	}

	if (refund > 0 && data->withdrawCredits(refund)) {
		TransactionLog trx(terminal, creature, TrxCode::PLAYERMISCACTION, (int)refund, false);
		trx.addState("business", "closedRefund");
		creature->addBankCredits((int)refund, true);
		writeLedger("business_close", terminal, data, 0, 0, "transfer " + String::valueOf(refund) + " to the owner's bank", refund);
	}

	if (data->getDepotID() != 0)
		unlinkDepot(creature, terminal);

	String name = data->getBusinessName();
	uint64 terminalID = terminal->getObjectID();

	Vector<uint64> owned = getOwnedBusinesses(creature);

	for (int i = owned.size() - 1; i >= 0; --i) {
		if (owned.get(i) == terminalID)
			owned.remove(i);
	}

	setOwnedBusinesses(creature, owned);
	forgetBusiness(terminalID);

	for (int i = 0; i < data->getLinkedFactories().size(); ++i)
		setFactoryOwner(data->getLinkedFactories().get(i), 0);

	terminal->destroyObjectFromWorld(true);
	terminal->destroyObjectFromDatabase(true);

	creature->sendSystemMessage(name + " is closed." + (refund > 0 ? " " + ResourceDepot::formatUnits(refund) + " credits went to your bank." : String("")));
}

// ---------------------------------------------------------------- depot hook

void BusinessManager::recordHarvest(uint64 businessID, const Vector<uint64>& spawnIDs, const Vector<int>& amounts, uint64 sourceDepotID) {
	if (businessID == 0 || spawnIDs.size() == 0)
		return;

	ZoneServer* zoneServer = ServerCore::getZoneServer();

	if (zoneServer == nullptr)
		return;

	ManagedReference<SceneObject*> terminal = zoneServer->getObject(businessID);

	if (terminal == nullptr)
		return;

	Locker locker(terminal);

	BusinessDataComponent* data = getBusinessData(terminal);

	// Only the depot the business links now: an old harvest from a depot it has since left doesn't count.
	if (data == nullptr || !data->isFounded() || data->getDepotID() == 0 || data->getDepotID() != sourceDepotID)
		return;

	BusinessManager::instance()->registerBusiness(businessID);

	uint64 total = 0;

	for (int i = 0; i < spawnIDs.size(); ++i) {
		total += amounts.get(i);

		if (data->noteSpawn(spawnIDs.get(i)))
			BusinessManager::instance()->addProgress(data, "resource_types", 1);
	}

	BusinessManager::instance()->addProgress(data, "units_harvested", total);
}

// ---------------------------------------------------------------- v2 operations

String BusinessManager::formatCredits(uint64 amount) {
	return ResourceDepot::formatUnits(amount);
}

String BusinessPassResult::toString() const {
	StringBuffer buf;

	if (!ran) {
		buf << "not run: " << note;
		return buf.toString();
	}

	buf << (open ? "open" : "closed") << ", running " << upkeepSeconds / 60 << " min, downtime " << downtimeSeconds / 60
		<< " min, income time " << incomeSeconds / 60 << " min; upkeep " << upkeepPaid << "/" << upkeepOwed
		<< "; patrons " << patrons << ", wagered " << wagered << ", earned " << earned << (capped ? " (daily cap)" : "");

	if (!note.isEmpty())
		buf << "; " << note;

	return buf.toString();
}

// Comma-separated object ids kept in questdata (the registry and the known list).
static Vector<uint64> loadIdList(const char* key) {
	Vector<uint64> ids;
	String text = DirectorManager::instance()->getQuestStatus(key);
	StringTokenizer tokenizer(text);
	tokenizer.setDelimeter(",");

	while (tokenizer.hasMoreTokens()) {
		String token;
		tokenizer.getStringToken(token);

		uint64 id = UnsignedLong::valueOf(token);

		if (id != 0 && !ids.contains(id))
			ids.add(id);
	}

	return ids;
}

static void saveIdList(const char* key, const Vector<uint64>& ids) {
	StringBuffer text;

	for (int i = 0; i < ids.size(); ++i) {
		if (i > 0)
			text << ",";

		text << ids.get(i);
	}

	DirectorManager::instance()->setQuestStatus(key, text.toString());
}

void BusinessManager::loadRegistry() {
	if (registryLoaded)
		return;

	registryLoaded = true;
	registry = loadIdList(REGISTRY_KEY);

	// The known list starts as a copy of the registry the first time this build runs (SWG-125).
	if (DirectorManager::instance()->getQuestStatus(KNOWN_KEY).isEmpty()) {
		known = registry;

		if (known.size() > 0) {
			saveIdList(KNOWN_KEY, known);
			info(true) << "known businesses: seeded from the registry (" << known.size() << ")";
		}
	} else {
		known = loadIdList(KNOWN_KEY);
	}
}

void BusinessManager::saveRegistry() {
	saveIdList(REGISTRY_KEY, registry);
}

void BusinessManager::registerBusiness(uint64 terminalID) {
	if (terminalID == 0)
		return;

	Locker guard(&registryMutex);
	loadRegistry();

	if (!known.contains(terminalID)) {
		known.add(terminalID);
		saveIdList(KNOWN_KEY, known);
	}

	if (registry.contains(terminalID))
		return;

	registry.add(terminalID);
	saveRegistry();
	info(true) << "business " << terminalID << " joined the operations registry (" << registry.size() << " total)";
}

void BusinessManager::forgetBusiness(uint64 terminalID) {
	Locker guard(&registryMutex);
	loadRegistry();

	for (int i = registry.size() - 1; i >= 0; --i) {
		if (registry.get(i) == terminalID)
			registry.remove(i);
	}

	for (int i = known.size() - 1; i >= 0; --i) {
		if (known.get(i) == terminalID)
			known.remove(i);
	}

	saveRegistry();
	saveIdList(KNOWN_KEY, known);
}

void BusinessManager::rejoinKnownBusinesses() {
	ZoneServer* zoneServer = ServerCore::getZoneServer();

	if (zoneServer == nullptr)
		return;

	Vector<uint64> knownCopy, registryCopy;

	{
		Locker guard(&registryMutex);
		loadRegistry();
		knownCopy = known;
		registryCopy = registry;
	}

	Vector<uint64> rejoin, forget;

	// getObject() outside the registry lock: it may load the terminal from the database.
	for (int i = 0; i < knownCopy.size(); ++i) {
		uint64 id = knownCopy.get(i);

		if (registryCopy.contains(id))
			continue;

		ManagedReference<SceneObject*> terminal = zoneServer->getObject(id);

		if (terminal == nullptr && zoneServer->isServerShuttingDown())
			return;

		bool founded = false;

		if (terminal != nullptr) {
			Locker locker(terminal);
			BusinessDataComponent* data = getBusinessData(terminal);
			founded = data != nullptr && data->isFounded();
		}

		if (founded)
			rejoin.add(id);
		else
			forget.add(id);
	}

	if (rejoin.size() == 0 && forget.size() == 0)
		return;

	Locker guard(&registryMutex);

	for (int i = 0; i < rejoin.size(); ++i) {
		if (!registry.contains(rejoin.get(i)))
			registry.add(rejoin.get(i));

		info(true) << "startup: business " << rejoin.get(i) << " was missing from the operations registry; rejoined ("
			<< registry.size() << " total)";
	}

	for (int i = 0; i < forget.size(); ++i) {
		for (int k = known.size() - 1; k >= 0; --k) {
			if (known.get(k) == forget.get(i))
				known.remove(k);
		}

		info(true) << "startup: known business " << forget.get(i) << " no longer loads as a business; forgotten";
	}

	saveRegistry();
	saveIdList(KNOWN_KEY, known);
}

void BusinessManager::registerOwnedBusinesses(CreatureObject* creature) {
	if (creature == nullptr || !creature->isPlayerCreature())
		return;

	ManagedReference<CreatureObject*> player = creature;

	// A task, 10 s later: login holds the player's lock, and the business terminals may have to load from the database.
	Core::getTaskManager()->scheduleTask([player] () {
		Vector<uint64> ids;

		{
			Locker locker(player);
			ids = BusinessManager::instance()->getOwnedBusinesses(player);
		}

		for (int i = 0; i < ids.size(); ++i)
			BusinessManager::instance()->registerBusiness(ids.get(i));
	}, "BusinessRegisterOwned", 10000);
}

void BusinessManager::unregisterBusiness(uint64 terminalID) {
	Locker guard(&registryMutex);
	loadRegistry();

	for (int i = registry.size() - 1; i >= 0; --i) {
		if (registry.get(i) == terminalID)
			registry.remove(i);
	}

	saveRegistry();
}

Vector<uint64> BusinessManager::getRegistry() {
	Locker guard(&registryMutex);
	loadRegistry();

	Vector<uint64> copy;

	for (int i = 0; i < registry.size(); ++i)
		copy.add(registry.get(i));

	return copy;
}

void BusinessManager::startOperations() {
	if (operationsStarted)
		return;

	operationsStarted = true;
	bootTime = time(0);

	loadTypes();

	int count = getRegistry().size();

	// Fill the factory map now, so production right after a start is counted and no factory can be linked twice.
	Core::getTaskManager()->executeTask([] () {
		BusinessManager* manager = BusinessManager::instance();
		ZoneServer* zoneServer = ServerCore::getZoneServer();

		// SWG-125: businesses dropped from the registry by mistake come back before the first pass.
		manager->rejoinKnownBusinesses();

		Vector<uint64> ids = manager->getRegistry();

		for (int i = 0; zoneServer != nullptr && i < ids.size(); ++i) {
			ManagedReference<SceneObject*> terminal = zoneServer->getObject(ids.get(i));

			if (terminal == nullptr)
				continue;

			{
				Locker locker(terminal);
				manager->refreshFactoryLinks(terminal, getBusinessData(terminal));
			}

			// Depot links: both sides must agree (a link cut short by the stop is finished or dropped).
			reconcileDepot(ids.get(i));
		}
	}, "BusinessFactoryMap");

	info(true) << "operations: " << count << " registered businesses; first pass in 2 min, then every " << operationsIntervalMinutes << " min";

	scheduleNextPass(2 * 60 * 1000);
}

void BusinessManager::scheduleNextPass(int delayMs) {
	Core::getTaskManager()->scheduleTask([] () {
		BusinessManager* manager = BusinessManager::instance();

		// Schedule the next pass first, so one failing pass can't stop operations until the next restart.
		manager->scheduleNextPass(manager->operationsIntervalMinutes * 60 * 1000);

		try {
			manager->runAllPasses();
		} catch (const Exception& e) {
			manager->error() << "operations pass failed: " << e.getMessage();
		} catch (...) {
			manager->error() << "operations pass failed (unknown exception)";
		}
	}, "BusinessOperationsPass", delayMs);
}

void BusinessManager::runAllPasses() {
	ZoneServer* zoneServer = ServerCore::getZoneServer();

	if (zoneServer == nullptr)
		return;

	// SWG-125: while the server shuts down, ZoneServer::getObject() returns nullptr for every object, so a pass then
	// would mistake every business for a deleted one and save it out of the registry. Skip it; the next boot runs
	// the pass and its downtime catch-up as usual.
	if (zoneServer->isServerShuttingDown()) {
		info(true) << "operations pass skipped: server shutting down";
		return;
	}

	Vector<uint64> ids = getRegistry();
	int ran = 0;
	uint64 earned = 0, upkeep = 0;

	for (int i = 0; i < ids.size(); ++i) {
		uint64 id = ids.get(i);
		ManagedReference<SceneObject*> terminal = zoneServer->getObject(id);

		// Shutdown can start during the pass: stop without touching the registry.
		if (terminal == nullptr && zoneServer->isServerShuttingDown()) {
			info(true) << "operations pass stopped: server shutting down (" << i << "/" << ids.size() << " checked, registry kept)";
			return;
		}

		if (terminal == nullptr || getBusinessData(terminal) == nullptr) {
			dropFactoriesOf(id);
			info(true) << "operations: business " << id << " no longer exists; dropped from the registry (still known: checked again at the next startup)";
			unregisterBusiness(id);
			continue;
		}

		BusinessPassResult result = runPass(terminal);

		{
			Locker locker(terminal);
			refreshFactoryLinks(terminal, getBusinessData(terminal));
		}

		if (result.ran)
			++ran;

		earned += result.earned;
		upkeep += result.upkeepPaid;
	}

	info(true) << "operations pass: " << ran << "/" << ids.size() << " businesses, earned " << earned << ", upkeep " << upkeep;
}

BusinessPassResult BusinessManager::runPass(SceneObject* terminal, float simulateUptimeHours, float simulateDowntimeHours) {
	BusinessPassResult result;

	if (terminal == nullptr)
		return result;

	Locker locker(terminal);

	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr || !data->isFounded()) {
		result.note = "not a business";
		return result;
	}

	uint64 now = time(0);

	if (simulateUptimeHours > 0 || simulateDowntimeHours > 0) {
		if (data->getLastOperatedAt() == 0)
			data->setLastOperatedAt(now);

		result = operate(terminal, data, now, (int64)(simulateUptimeHours * 3600), (int64)(simulateDowntimeHours * 3600));
	} else {
		result = operate(terminal, data, now);
	}

	return result;
}

BusinessPassResult BusinessManager::operate(SceneObject* terminal, BusinessDataComponent* data, uint64 now, int64 forcedRunning, int64 forcedDown) {
	BusinessPassResult result;
	BusinessType* type = getType(data->getTypeKey());

	if (type == nullptr) {
		result.note = "unknown type " + data->getTypeKey();
		return result;
	}

	uint64 running = 0, down = 0, incomeSeconds = 0;

	if (forcedRunning >= 0 || forcedDown >= 0) {
		running = forcedRunning > 0 ? forcedRunning : 0;
		down = forcedDown > 0 ? forcedDown : 0;
		uint64 cap = (uint64)downtimeCatchUpHours * 3600;
		incomeSeconds = running + (down > cap ? cap : down);
		result.note = "simulated time";
	} else {
		// Downtime from the server's downtime clock (review 2026-12-12: the boot-time estimate lost real running time
		// across a restart). A business that has never synced with the clock uses the old estimate once.
		uint64 totalDown = DowntimeClock::instance()->getTotalDowntime();
		uint64 absorbed = data->getDowntimeAbsorbed();
		BusinessOperationsMath::Times times;

		bool tracking = DowntimeClock::instance()->isTracking();

		if (absorbed == 0 || !tracking) {
			// Never synced, or no clock this run (review 2026-12-13): the old boot-time estimate, and the business
			// keeps what it has absorbed so the next run with a clock doesn't count earlier stops again.
			times = BusinessOperationsMath::computeTimes(data->getLastOperatedAt(), bootTime, now, downtimeCatchUpHours, clockJumpDays);
		} else {
			uint64 owed = totalDown + 1 > absorbed ? totalDown + 1 - absorbed : 0;
			times = BusinessOperationsMath::computeTimesFromClock(data->getLastOperatedAt(), now, owed, downtimeCatchUpHours);
		}

		if (tracking)
			data->setDowntimeAbsorbed(totalDown + 1);

		if (times.clockCase == BusinessOperationsMath::CLOCK_FIRST) {
			// Founded (or first seen by v2) just now: start the clock; nothing is owed for the time before.
			data->setLastOperatedAt(now);
			result.note = "clock started";
			return result;
		}

		if (times.clockCase == BusinessOperationsMath::CLOCK_BACK) {
			data->setLastOperatedAt(now);
			result.note = "clock went back; nothing counted";
			return result;
		}

		if (times.clockCase == BusinessOperationsMath::CLOCK_JUMP)
			result.note = "clock jumped forward; treated as a stop";

		running = times.running;
		down = times.down;
		incomeSeconds = times.incomeSeconds;
	}

	data->setLastOperatedAt(now);

	result.ran = true;
	result.upkeepSeconds = running;
	result.downtimeSeconds = down;
	result.incomeSeconds = incomeSeconds;

	// Open for business: terminal standing in its HQ, and the HQ still owned by the business's owner.
	ManagedReference<SceneObject*> root = terminal->getRootParent();
	BuildingObject* building = root != nullptr && root->isBuildingObject() ? cast<BuildingObject*>(root.get()) : nullptr;
	result.open = building != nullptr && isInHq(terminal, data) && building->getOwnerObjectID() == data->getOwnerID();

	if (!result.open) {
		result.note = "closed (terminal not in its HQ, or the HQ changed hands): no upkeep, no income";
		return result;
	}

	const BusinessTier* tier = type->getTier(data->getTier());

	// Upkeep: only for time the server ran (costs freeze while it is stopped).
	uint64 weeklyUpkeep = tier != nullptr ? (uint64)(tier->upkeep * getEffectMultiplier(type, data, "upkeep") + 0.5f) : 0;

	if (weeklyUpkeep > 0 && running > 0) {
		uint64 carry = 0;
		uint64 owed = BusinessOperationsMath::prorate(weeklyUpkeep, running, 604800ULL, data->getUpkeepCarryMilli(), carry);

		data->setUpkeepCarryMilli(carry);

		if (owed > 0) {
			bool wasInDebt = data->getUpkeepDebt() > 0;

			result.upkeepOwed = owed;
			result.upkeepPaid = data->chargeUpkeep(owed);

			if (result.upkeepPaid > 0)
				writeLedger("business_upkeep", terminal, data, 0, result.upkeepPaid, "upkeep for " + String::valueOf(running / 60) + " min");

			if (!wasInDebt && data->getUpkeepDebt() > 0) {
				data->addLogEntry("The treasury ran out: upkeep is overdue and the business earns nothing until it is paid");
				notifyOwnerIfOnline(data, data->getBusinessName() + " can't pay its upkeep: deposit credits at its Business Terminal.");
			}
		}
	}

	// Income: types with patrons, not while upkeep is overdue.
	float capacity = getEffectMultiplier(type, data, "income");

	if (incomeEnabled && type->hasIncome && tier != nullptr && tier->patronsPerHour > 0 && result.incomeSeconds > 0) {
		if (data->getUpkeepDebt() > 0) {
			result.note = "upkeep overdue: no customers served";
		} else {
			uint64 carry = 0;
			uint64 patrons = BusinessOperationsMath::prorateRate(tier->patronsPerHour * capacity, result.incomeSeconds, data->getPatronCarryMilli(), carry);

			data->setPatronCarryMilli(carry);

			if (patrons > 0) {
				double barJitter = 0.8 + System::random(400) / 1000.0;
				double betJitter = 0.8 + System::random(400) / 1000.0;
				uint64 gamblers = (uint64)(patrons * type->gambleShare + 0.5);
				uint64 bar = (uint64)(patrons * type->spendPerPatron * barJitter);
				uint64 wagered = (uint64)(gamblers * type->betPerGambler * betJitter);
				uint64 house = (uint64)(wagered * type->houseEdge);
				uint64 earned = bar + house;

				// Daily cap. A pass longer than a day (downtime catch-up) may earn the cap for each day it covers.
				uint64 dailyCap = (uint64)(tier->dailyIncomeCap * capacity + 0.5f);

				if (dailyCap > 0) {
					uint64 allowed = BusinessOperationsMath::incomeAllowed(dailyCap, result.incomeSeconds, data->getIncomeToday(now / 86400));

					if (earned > allowed) {
						earned = allowed;
						result.capped = true;
					}
				}

				addProgress(data, "patrons_served", patrons);
				addProgress(data, "credits_wagered", wagered);
				addProgress(data, "credits_earned", earned);

				if (earned > 0) {
					data->addIncome(now / 86400, earned);

					StringBuffer detail;
					detail << patrons << " patrons, " << gamblers << " gamblers, bar " << bar << ", wagered " << wagered << ", house " << house
						<< (result.capped ? ", capped" : "") << ", " << result.incomeSeconds / 60 << " min";

					writeLedger("business_income", terminal, data, earned, 0, detail.toString());
				}

				result.patrons = patrons;
				result.wagered = wagered;
				result.earned = earned;
			}
		}
	}

	// Upgrade builds: server time only, paused while upkeep is overdue.
	if (data->isBuilding() && running > 0 && data->getUpkeepDebt() == 0) {
		String track = data->getBuildTrack();
		int level = data->getBuildLevel();

		if (data->advanceBuild(running)) {
			BusinessUpgradeTrack* upgrade = getUpgradeTrack(track);
			String name = upgrade != nullptr ? upgrade->name : track;

			data->addLogEntry(name + " upgrade finished: level " + String::valueOf(level));
			notifyOwnerIfOnline(data, data->getBusinessName() + ": the " + name + " upgrade is finished (level " + String::valueOf(level) + ").");
			result.note = result.note.isEmpty() ? name + " level " + String::valueOf(level) + " finished" : result.note + "; " + name + " level " + String::valueOf(level) + " finished";
		}
	}

	if (down > 0 && result.ran) {
		data->addLogEntry("Server was down " + String::valueOf(down / 3600) + " h " + String::valueOf((down % 3600) / 60) +
			" min: upkeep paused" + (type->hasIncome ? ", " + formatCredits(result.earned) + " credits earned while away (catch-up capped at " +
			String::valueOf(downtimeCatchUpHours) + " h)" : String("")));
	}

	return result;
}

void BusinessManager::settle(SceneObject* terminal, BusinessDataComponent* data) {
	if (terminal == nullptr || data == nullptr || !data->isFounded())
		return;

	// A pass at the same timestamp right after counts nothing, so the hourly pass can't bill this time again.
	operate(terminal, data, time(0));
}

uint64 BusinessManager::creditRoom(CreatureObject* creature) {
	if (creature == nullptr)
		return 0;

	int64 cap = CreditObject::CREDITCAP;
	int64 cash = creature->getCashCredits();
	int64 bank = creature->getBankCredits();
	int64 room = (cap - (cash > cap ? cap : cash)) + (cap - (bank > cap ? cap : bank));

	return room > 0 ? (uint64)room : 0;
}

void BusinessManager::notifyOwnerIfOnline(BusinessDataComponent* data, const String& message) {
	ZoneServer* zoneServer = ServerCore::getZoneServer();

	if (zoneServer == nullptr || data == nullptr)
		return;

	uint64 ownerID = data->getOwnerID();
	String text = message;

	// Own task: the caller holds the terminal's lock.
	Core::getTaskManager()->executeTask([zoneServer, ownerID, text] () {
		ManagedReference<SceneObject*> obj = zoneServer->getObject(ownerID);

		if (obj == nullptr || !obj->isCreatureObject())
			return;

		CreatureObject* owner = obj->asCreatureObject();

		if (owner->isOnline())
			owner->sendSystemMessage(text);
	}, "BusinessNotifyOwner");
}

void BusinessManager::writeLedger(const String& flow, SceneObject* terminal, BusinessDataComponent* data, int64 created, int64 destroyed, const String& detail, int64 transferred) {
	if (terminal == nullptr || data == nullptr)
		return;

	StringBuffer buf;

	buf << "{\"time\":" << (uint64)time(0)
		<< ",\"flow\":\"" << SimulatedMarketLedger::jsonEscape(flow) << "\""
		<< ",\"creditsCreated\":" << created
		<< ",\"creditsDestroyed\":" << destroyed
		<< ",\"creditsTransferred\":" << transferred
		<< ",\"character\":" << data->getOwnerID()
		<< ",\"business\":" << terminal->getObjectID()
		<< ",\"businessName\":\"" << SimulatedMarketLedger::jsonEscape(data->getBusinessName()) << "\""
		<< ",\"businessType\":\"" << SimulatedMarketLedger::jsonEscape(data->getTypeKey()) << "\""
		<< ",\"tier\":" << data->getTier()
		<< ",\"treasury\":" << data->getTreasury()
		<< ",\"detail\":\"" << SimulatedMarketLedger::jsonEscape(detail) << "\""
		<< "}";

	if (!SimulatedMarketLedger::append(buf.toString()))
		error() << "could not write the economy ledger: " << buf.toString();
}

void BusinessManager::addCounter(SceneObject* terminal, const String& key, uint64 amount) {
	if (terminal == nullptr)
		return;

	Locker locker(terminal);

	BusinessDataComponent* data = getBusinessData(terminal);

	if (data != nullptr)
		data->addToCounter(key, amount);
}

void BusinessManager::recordWager(SceneObject* gamblingTerminal, int amount) {
	if (gamblingTerminal == nullptr || amount <= 0)
		return;

	ManagedReference<SceneObject*> root = gamblingTerminal->getRootParent();

	if (root == nullptr || !root->isBuildingObject())
		return;

	ManagedReference<SceneObject*> businessTerminal = findHqTerminal(cast<BuildingObject*>(root.get()));

	if (businessTerminal == nullptr)
		return;

	uint64 wager = amount;

	// Own task: the caller holds the gambling terminal's and the player's locks.
	Core::getTaskManager()->executeTask([businessTerminal, wager] () {
		Locker locker(businessTerminal);

		BusinessDataComponent* data = getBusinessData(businessTerminal);

		if (data == nullptr || !data->isFounded())
			return;

		BusinessType* type = BusinessManager::instance()->getType(data->getTypeKey());

		if (type == nullptr || !type->hasIncome || !isInHq(businessTerminal, data))
			return;

		BusinessManager::instance()->addProgress(data, "credits_wagered", wager);
		data->addToCounter("player_wagers", wager);
	}, "BusinessRecordWager");
}

// ---------------------------------------------------------------- v3 upgrade tracks

BusinessUpgradeTrack* BusinessManager::getUpgradeTrack(const String& key) {
	loadTypes();

	if (!upgradeTracks.contains(key))
		return nullptr;

	return upgradeTracks.get(key);
}

String BusinessManager::getUpgradeKeyAt(int index) {
	loadTypes();

	if (index < 0 || index >= upgradeTracks.size())
		return "";

	return upgradeTracks.elementAt(index).getKey();
}

float BusinessManager::getEffectMultiplier(BusinessType* type, BusinessDataComponent* data, const String& effect) {
	if (type == nullptr || data == nullptr)
		return 1.f;

	float m = 1.f;

	for (int i = 0; i < type->upgrades.size(); ++i) {
		BusinessUpgradeTrack* track = getUpgradeTrack(type->upgrades.get(i));

		if (track != nullptr && track->effect == effect)
			m *= track->multiplier(data->getUpgradeLevel(track->key));
	}

	return m;
}

void BusinessManager::addProgress(BusinessDataComponent* data, const String& key, uint64 amount) {
	if (data == nullptr || amount == 0)
		return;

	data->addToCounter(key, amount);

	if (key == "credits_invested")
		return;

	BusinessType* type = getType(data->getTypeKey());
	float m = getEffectMultiplier(type, data, "milestones");

	if (m <= 1.f)
		return;

	// Prestige's extra goes to the tier counter only: the whole part, plus the fraction as a chance.
	double extra = (double)amount * (m - 1.f);
	uint64 whole = (uint64)extra;

	if (System::random(999) < (uint32)((extra - whole) * 1000.0))
		++whole;

	data->addToTierCounterOnly(key, whole);
}

String BusinessManager::formatDuration(uint64 seconds) {
	uint64 h = seconds / 3600, m = (seconds % 3600) / 60;
	StringBuffer buf;

	if (h > 0)
		buf << h << " h";

	if (m > 0 || h == 0)
		buf << (h > 0 ? " " : "") << m << " min";

	return buf.toString();
}

void BusinessManager::sendUpgrades(CreatureObject* creature, SceneObject* terminal) {
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr)
		return;

	BusinessType* type = getType(data->getTypeKey());

	if (type == nullptr || type->upgrades.size() == 0) {
		creature->sendSystemMessage("This business has no upgrades.");
		return;
	}

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::BUSINESS_TERMINAL);
	box->setCallback(new BusinessSuiCallback(creature->getZoneServer(), SUI_UPGRADES));
	box->setPromptTitle("Upgrades (tier " + tierName(data->getTier()) + ": up to level " + String::valueOf(data->getTier()) + ")");

	StringBuffer prompt;
	prompt << "Pick an upgrade and press Start. The cost comes from the treasury at once; the build takes server time "
		<< "(it pauses while the server is stopped or upkeep is overdue). One build at a time.";

	if (data->isBuilding()) {
		BusinessUpgradeTrack* building = getUpgradeTrack(data->getBuildTrack());
		prompt << "\n\nBuilding: " << (building != nullptr ? building->name : data->getBuildTrack()) << " level " << data->getBuildLevel()
			<< ", " << formatDuration(data->getBuildSecondsLeft()) << " left.";
	}

	box->setPromptText(prompt.toString());
	box->setOkButton(true, "Start");
	box->setCancelButton(true, "@cancel");

	for (int i = 0; i < upgradeTracks.size(); ++i) {
		BusinessUpgradeTrack* track = upgradeTracks.elementAt(i).getValue();

		if (!type->upgrades.contains(track->key))
			continue;

		int level = data->getUpgradeLevel(track->key);
		int maxLevel = track->levels.size();
		int pct = (int)(track->perLevel * 100.f * level + (track->perLevel < 0 ? -0.5f : 0.5f));

		StringBuffer row;
		row << track->name << " " << level << "/" << maxLevel << ": " << track->description;

		if (level > 0)
			row << " (now " << (pct > 0 ? "+" : "") << pct << " %)";

		if (data->isBuilding() && data->getBuildTrack() == track->key) {
			row << " Building level " << data->getBuildLevel() << ".";
		} else if (level >= maxLevel) {
			row << " Fully upgraded.";
		} else if (level >= data->getTier()) {
			row << " Raise the tier for more.";
		} else {
			const BusinessUpgradeLevel& next = track->levels.get(level);
			row << " Next: level " << (level + 1) << ", " << formatCredits(next.cost) << " credits, " << formatDuration((uint64)(next.hours * 3600)) << ".";
		}

		box->addMenuItem(row.toString(), i + 1);
	}

	box->setUsingObject(terminal);
	sendBox(creature, box);
}

void BusinessManager::startUpgrade(CreatureObject* creature, SceneObject* terminal, const String& trackKey) {
	BusinessDataComponent* data = getBusinessData(terminal);
	BusinessType* type = data != nullptr ? getType(data->getTypeKey()) : nullptr;
	BusinessUpgradeTrack* track = getUpgradeTrack(trackKey);

	if (data == nullptr || type == nullptr || track == nullptr || !type->upgrades.contains(trackKey))
		return;

	// Review 2026-12-12: settle first, so the new build only counts time from now (and any current build finishes
	// with the time it really had).
	settle(terminal, data);

	if (data->getUpkeepDebt() > 0) {
		creature->sendSystemMessage("Pay the overdue upkeep first (" + formatCredits(data->getUpkeepDebt()) + " credits): deposit into the treasury.");
		return;
	}

	if (data->isBuilding()) {
		BusinessUpgradeTrack* building = getUpgradeTrack(data->getBuildTrack());
		creature->sendSystemMessage("Another upgrade is being built (" + (building != nullptr ? building->name : String(data->getBuildTrack())) + " level " +
			String::valueOf(data->getBuildLevel()) + ", " + formatDuration(data->getBuildSecondsLeft()) + " left).");
		return;
	}

	int level = data->getUpgradeLevel(trackKey);

	if (level >= track->levels.size()) {
		creature->sendSystemMessage(track->name + " is fully upgraded.");
		return;
	}

	if (level >= data->getTier()) {
		creature->sendSystemMessage("Raise the tier first: an upgrade's level can't go above the business's tier.");
		return;
	}

	const BusinessUpgradeLevel& next = track->levels.get(level);

	if (!data->spendCredits(next.cost)) {
		creature->sendSystemMessage("The treasury needs " + formatCredits(next.cost) + " credits for this.");
		return;
	}

	uint64 seconds = (uint64)(next.hours * 3600);

	if (seconds == 0)
		seconds = 1;

	data->startBuild(trackKey, level + 1, seconds);
	data->addLogEntry("Started " + track->name + " level " + String::valueOf(level + 1) + " (" + formatCredits(next.cost) + " credits, " + formatDuration(seconds) + ")");
	writeLedger("business_upgrade", terminal, data, 0, next.cost, trackKey + " " + String::valueOf(level + 1));

	TransactionLog trx(terminal, nullptr, TrxCode::PLAYERMISCACTION, (int)next.cost, true);
	trx.addState("business", "upgrade");

	creature->sendSystemMessage("Building " + track->name + " level " + String::valueOf(level + 1) + ": ready after " + formatDuration(seconds) + " of server time.");
}

// ---------------------------------------------------------------- Manufacturing Works: factories

void BusinessManager::setFactoryOwner(uint64 factoryID, uint64 businessID) {
	Locker guard(&factoryMutex);

	if (businessID == 0)
		factoryOwners.drop(factoryID);
	else
		factoryOwners.put(factoryID, businessID);
}

uint64 BusinessManager::getFactoryOwner(uint64 factoryID) {
	Locker guard(&factoryMutex);

	if (!factoryOwners.contains(factoryID))
		return 0;

	return factoryOwners.get(factoryID);
}

void BusinessManager::recordProduction(uint64 factoryID, uint32 itemCRC, uint64 factoryOwnerID) {
	uint64 businessID = BusinessManager::instance()->getFactoryOwner(factoryID);

	if (businessID == 0)
		return;

	ZoneServer* zoneServer = ServerCore::getZoneServer();

	if (zoneServer == nullptr)
		return;

	// Own task: the caller holds the factory's lock.
	Core::getTaskManager()->executeTask([zoneServer, businessID, factoryID, itemCRC, factoryOwnerID] () {
		ManagedReference<SceneObject*> terminal = zoneServer->getObject(businessID);

		if (terminal == nullptr)
			return;

		Locker locker(terminal);

		BusinessDataComponent* data = getBusinessData(terminal);
		BusinessManager* manager = BusinessManager::instance();

		if (data == nullptr || !data->isFounded() || !data->hasFactory(factoryID))
			return;

		// The factory changed hands since it was linked: it no longer works for this business.
		if (factoryOwnerID != data->getOwnerID()) {
			data->removeFactory(factoryID);
			manager->setFactoryOwner(factoryID, 0);
			data->addLogEntry("A linked factory has a new owner: it no longer works for the business");
			return;
		}

		if (data->getUpkeepDebt() > 0)
			return;

		manager->addProgress(data, "items_manufactured", 1);

		// Distinct products at this tier (seenSpawns holds item templates for this type).
		if (data->noteSpawn(itemCRC))
			manager->addProgress(data, "product_types", 1);
	}, "BusinessRecordProduction");
}

void BusinessManager::promptLinkFactory(CreatureObject* creature, SceneObject* terminal) {
	BusinessDataComponent* data = getBusinessData(terminal);
	BusinessType* type = data != nullptr ? getType(data->getTypeKey()) : nullptr;
	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();
	ZoneServer* zoneServer = creature->getZoneServer();

	if (data == nullptr || type == nullptr || ghost == nullptr || zoneServer == nullptr)
		return;

	const BusinessTier* tier = type->getTier(data->getTier());
	int maxFactories = tier != nullptr ? tier->maxFactories : 0;

	if (data->getLinkedFactories().size() >= maxFactories) {
		creature->sendSystemMessage("At tier " + tierName(data->getTier()) + " this business can run " + String::valueOf(maxFactories) + " factories. Raise the tier for more.");
		return;
	}

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::BUSINESS_TERMINAL);
	box->setCallback(new BusinessSuiCallback(zoneServer, SUI_PICK_FACTORY));
	box->setPromptTitle("Link a factory");
	box->setPromptText("Which of your factories works for " + data->getBusinessName() + "? Everything it makes counts toward the milestones. "
		"It keeps working exactly as before; unlinking gives it back unchanged.");
	box->setOkButton(true, "@ok");
	box->setCancelButton(true, "@cancel");

	int count = 0;

	for (int i = 0; i < ghost->getTotalOwnedStructureCount(); ++i) {
		ManagedReference<SceneObject*> obj = zoneServer->getObject(ghost->getOwnedStructure(i));

		if (obj == nullptr || !obj->isFactory())
			continue;

		uint64 owner = getFactoryOwner(obj->getObjectID());

		if (owner != 0)
			continue;

		String where = obj->getZone() != nullptr ? obj->getZone()->getZoneName() : String("?");
		box->addMenuItem(obj->getDisplayedName() + " (" + where + ")", obj->getObjectID());
		++count;
	}

	if (count == 0) {
		creature->sendSystemMessage("You have no factory that isn't already working for a business.");
		return;
	}

	box->setUsingObject(terminal);
	sendBox(creature, box);
}

void BusinessManager::linkFactory(CreatureObject* creature, SceneObject* terminal, uint64 factoryID) {
	BusinessDataComponent* data = getBusinessData(terminal);
	BusinessType* type = data != nullptr ? getType(data->getTypeKey()) : nullptr;
	ZoneServer* zoneServer = creature->getZoneServer();

	if (data == nullptr || type == nullptr || !type->linksFactories || zoneServer == nullptr)
		return;

	ManagedReference<SceneObject*> obj = zoneServer->getObject(factoryID);

	if (obj == nullptr || !obj->isFactory() || !obj->isStructureObject() ||
			cast<StructureObject*>(obj.get())->getOwnerObjectID() != creature->getObjectID()) {
		creature->sendSystemMessage("You can't link that factory.");
		return;
	}

	uint64 owner = getFactoryOwner(factoryID);

	if (owner != 0 && owner != terminal->getObjectID()) {
		creature->sendSystemMessage("That factory already works for another business.");
		return;
	}

	const BusinessTier* tier = type->getTier(data->getTier());

	if (data->getLinkedFactories().size() >= (tier != nullptr ? tier->maxFactories : 0)) {
		creature->sendSystemMessage("This business can't run any more factories at its tier.");
		return;
	}

	data->addFactory(factoryID);
	setFactoryOwner(factoryID, terminal->getObjectID());
	registerBusiness(terminal->getObjectID());
	data->addLogEntry("Linked factory " + obj->getDisplayedName());
	creature->sendSystemMessage(obj->getDisplayedName() + " now works for " + data->getBusinessName() + ".");
}

void BusinessManager::unlinkFactories(CreatureObject* creature, SceneObject* terminal) {
	BusinessDataComponent* data = getBusinessData(terminal);

	if (data == nullptr)
		return;

	int n = data->getLinkedFactories().size();

	for (int i = 0; i < n; ++i)
		setFactoryOwner(data->getLinkedFactories().get(i), 0);

	data->clearFactories();
	data->addLogEntry("Unlinked " + String::valueOf(n) + " factories");
	creature->sendSystemMessage(String::valueOf(n) + " factories no longer work for the business.");
}

void BusinessManager::onFactoryTransferred(uint64 factoryID) {
	BusinessManager* manager = BusinessManager::instance();
	uint64 businessID = manager->getFactoryOwner(factoryID);

	manager->setFactoryOwner(factoryID, 0);

	if (businessID == 0)
		return;

	// Own task: the caller holds the factory's and the new owner's locks.
	Core::getTaskManager()->executeTask([businessID, factoryID] () {
		ZoneServer* zoneServer = ServerCore::getZoneServer();
		ManagedReference<SceneObject*> terminal = zoneServer != nullptr ? zoneServer->getObject(businessID) : nullptr;

		if (terminal == nullptr)
			return;

		Locker locker(terminal);
		BusinessDataComponent* data = getBusinessData(terminal);

		if (data != nullptr && data->hasFactory(factoryID)) {
			data->removeFactory(factoryID);
			data->addLogEntry("A linked factory was transferred to someone else: it no longer works for the business");
		}
	}, "BusinessFactoryTransferred");
}

void BusinessManager::refreshFactoryLinks(SceneObject* terminal, BusinessDataComponent* data) {
	ZoneServer* zoneServer = ServerCore::getZoneServer();

	if (terminal == nullptr || data == nullptr || !data->isFounded() || zoneServer == nullptr)
		return;

	for (int f = data->getLinkedFactories().size() - 1; f >= 0; --f) {
		uint64 factoryID = data->getLinkedFactories().get(f);
		ManagedReference<SceneObject*> obj = zoneServer->getObject(factoryID);

		// SWG-125: during shutdown getObject() returns nullptr for everything; keep the links as they are.
		if (obj == nullptr && zoneServer->isServerShuttingDown())
			return;

		// A read of the owner id only (no factory lock while holding the terminal's).
		bool valid = obj != nullptr && obj->isFactory() && obj->isStructureObject() &&
			cast<StructureObject*>(obj.get())->getOwnerObjectID() == data->getOwnerID();

		if (!valid) {
			data->removeFactory(factoryID);
			setFactoryOwner(factoryID, 0);
			data->addLogEntry("A linked factory is gone or has a new owner: it no longer works for the business");
			info(true) << "business " << terminal->getObjectID() << ": dropped stale factory link " << factoryID;
			continue;
		}

		setFactoryOwner(factoryID, terminal->getObjectID());
	}
}

void BusinessManager::dropFactoriesOf(uint64 businessID) {
	Locker guard(&factoryMutex);

	for (int i = factoryOwners.size() - 1; i >= 0; --i) {
		if (factoryOwners.elementAt(i).getValue() == businessID)
			factoryOwners.remove(i);
	}
}

bool BusinessManager::hasBusinessFor(CreatureObject* creature, uint64 hqID) {
	ZoneServer* zoneServer = creature->getZoneServer();
	Vector<uint64> owned = getOwnedBusinesses(creature);

	for (int i = 0; zoneServer != nullptr && i < owned.size(); ++i) {
		ManagedReference<SceneObject*> terminal = zoneServer->getObject(owned.get(i));
		BusinessDataComponent* data = getBusinessData(terminal);

		// Reading two ids; no lock needed for a check that is repeated when founding.
		if (data != nullptr && data->isFounded() && data->getHqID() == hqID)
			return true;
	}

	return false;
}
