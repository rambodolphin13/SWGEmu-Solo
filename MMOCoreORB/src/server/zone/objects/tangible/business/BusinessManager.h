/*
 * BusinessManager.h
 *
 * Solo: businesses v1 (GOALS.md goal 5, docs/businesses/BUSINESS-V1.md).
 * Reads the business types from scripts/custom_scripts/businesses/business_types.lua and does every business
 * action: founding with a license, the terminal menu, treasury, tier ups, linking a Resource Depot, closing.
 *
 * v1 creates no credits: the treasury only holds what the owner puts in, and tier ups remove credits.
 * v2 (docs/businesses/BUSINESS-V2.md) adds the background operations pass: weekly upkeep (a sink, frozen while the
 * server is stopped) and income for types that have it (Cantina and Casino patrons; credits created, capped per
 * day and to 48 h of downtime, every credit written to log/economy-ledger.jsonl).
 */

#ifndef BUSINESSMANAGER_H_
#define BUSINESSMANAGER_H_

#include "engine/engine.h"
#include "server/zone/objects/player/sui/SuiBox.h"

namespace server {
namespace zone {
namespace objects {
namespace scene {
class SceneObject;
}
namespace creature {
class CreatureObject;
}
namespace building {
class BuildingObject;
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
using namespace server::zone::objects::building;
using namespace server::zone::packets::object;

class BusinessDataComponent;

class BusinessMilestone {
public:
	String counter;
	uint64 target;
	String label;

	BusinessMilestone() : target(0) {
	}

	// Never saved; Vector needs these to exist.
	bool toBinaryStream(ObjectOutputStream* stream) {
		return false;
	}

	bool parseFromBinaryStream(ObjectInputStream* stream) {
		return false;
	}
};

class BusinessTier {
public:
	uint64 cost;
	Vector<BusinessMilestone> milestones;
	uint64 upkeep;          // credits per week while at this tier
	float patronsPerHour;   // income types: simulated customers per hour
	uint64 dailyIncomeCap;  // income types: most credits earned per UTC day
	int maxFactories;       // types that link factories: how many at this tier

	BusinessTier() : cost(0), upkeep(0), patronsPerHour(0), dailyIncomeCap(0), maxFactories(0) {
	}

	// Never saved; Vector needs these to exist.
	bool toBinaryStream(ObjectOutputStream* stream) {
		return false;
	}

	bool parseFromBinaryStream(ObjectInputStream* stream) {
		return false;
	}
};

class BusinessType : public Object {
public:
	String key;
	String name;
	String description;
	bool enabled;
	bool needsDepot;
	Vector<String> hq;
	Vector<BusinessTier> tiers; // tiers[0] = what tier I needs to reach tier II

	// Income (types with an `income` table): what simulated patrons do.
	bool hasIncome;
	bool linksFactories;    // Manufacturing Works: factories link to it and their output counts
	float spendPerPatron;   // credits a patron spends at the bar
	float gambleShare;      // share of patrons who also gamble
	float betPerGambler;    // credits a gambler wagers per visit
	float houseEdge;        // share of wagers the house keeps

	Vector<String> upgrades; // tracks this type offers, in menu order

	BusinessType() : enabled(false), needsDepot(false), hasIncome(false), linksFactories(false), spendPerPatron(0), gambleShare(0), betPerGambler(0), houseEdge(0) {
	}

	const BusinessTier* getTier(int tier) const {
		if (tier < 1 || tier > tiers.size())
			return nullptr;

		return &tiers.get(tier - 1);
	}
};

// v3 upgrade tracks (BusinessUpgrades in business_types.lua, docs/businesses/BUSINESS-V3-DRAFT.md).
class BusinessUpgradeLevel {
public:
	uint64 cost;
	float hours;

	BusinessUpgradeLevel() : cost(0), hours(0) {
	}

	// Never saved; Vector needs these to exist.
	bool toBinaryStream(ObjectOutputStream* stream) {
		return false;
	}

	bool parseFromBinaryStream(ObjectInputStream* stream) {
		return false;
	}
};

class BusinessUpgradeTrack : public Object {
public:
	String key;
	String name;
	String description;
	String effect;    // "upkeep", "income" or "milestones"
	float perLevel;
	bool needsIncome;
	Vector<BusinessUpgradeLevel> levels;

	BusinessUpgradeTrack() : perLevel(0), needsIncome(false) {
	}

	// Multiplier at a level, never below 0.
	float multiplier(int level) const {
		float m = 1.f + perLevel * level;
		return m < 0 ? 0 : m;
	}
};

// What one operations pass did (for the log, the ledger and the GM command).
class BusinessPassResult {
public:
	bool ran;
	bool open;
	uint64 upkeepSeconds;
	uint64 incomeSeconds;
	uint64 downtimeSeconds;
	uint64 upkeepOwed;
	uint64 upkeepPaid;
	uint64 patrons;
	uint64 wagered;
	uint64 earned;
	bool capped;
	String note;

	BusinessPassResult() : ran(false), open(false), upkeepSeconds(0), incomeSeconds(0), downtimeSeconds(0), upkeepOwed(0),
		upkeepPaid(0), patrons(0), wagered(0), earned(0), capped(false) {
	}

	String toString() const;
};

class BusinessManager : public Singleton<BusinessManager>, public Logger, public Object {
	Mutex loadMutex;
	bool loaded;
	int maxPerCharacter;
	VectorMap<String, Reference<BusinessType*> > types;
	Vector<String> typeOrder;
	VectorMap<String, Reference<BusinessUpgradeTrack*> > upgradeTracks;

	// factory id -> business terminal id (transient; rebuilt by every operations pass and kept up by link/unlink).
	Mutex factoryMutex;
	VectorMap<uint64, uint64> factoryOwners;

	// v2 operations config (BusinessConfig in business_types.lua).
	int operationsIntervalMinutes;
	int downtimeCatchUpHours;
	int clockJumpDays;
	bool incomeEnabled;

	// Every business terminal, kept in questdata (REGISTRY_KEY) so the pass finds HQs nobody has visited since boot.
	Mutex registryMutex;
	Vector<uint64> registry;
	// SWG-125: every business founded and not closed (KNOWN_KEY). A drop from the registry keeps it here, and the
	// next startup puts it back if its terminal still loads as a business.
	Vector<uint64> known;
	bool registryLoaded;
	bool operationsStarted;
	uint64 bootTime;

public:
	enum {
		MENU_OVERVIEW = 20,
		MENU_BUSINESS = 230,
		MENU_DEPOSIT = 231,
		MENU_WITHDRAW = 232,
		MENU_TIER_UP = 233,
		MENU_LINK_DEPOT = 234,
		MENU_UNLINK_DEPOT = 235,
		MENU_LOG = 236,
		MENU_RENAME = 237,
		MENU_CLOSE = 238,
		MENU_UPGRADES = 239,
		MENU_LINK_FACTORY = 240,
		MENU_UNLINK_FACTORIES = 241,
	};

	enum {
		SUI_PICK_TYPE = 1,
		SUI_NAME,
		SUI_DEPOSIT,
		SUI_WITHDRAW,
		SUI_PICK_DEPOT,
		SUI_RENAME,
		SUI_CLOSE,
		SUI_INFO,
		SUI_UPGRADES,
		SUI_PICK_FACTORY
	};

	static const char* TERMINAL_TEMPLATE;
	static const char* PLAYER_DATA_KEY;
	static const char* REGISTRY_KEY;
	static const char* KNOWN_KEY;

	BusinessManager();

	void loadTypes();
	BusinessType* getType(const String& key);
	String getTypeKeyAt(int index);
	int getMaxPerCharacter();

	// Lookups.
	static BusinessDataComponent* getBusinessData(SceneObject* object);

	// License (BusinessLicenseMenuComponent).
	void useLicense(CreatureObject* creature, SceneObject* license);
	bool fitsHq(BusinessType* type, BuildingObject* building);
	void promptName(CreatureObject* creature, SceneObject* license, const String& typeKey);
	void foundBusiness(CreatureObject* creature, SceneObject* license, const String& typeKey, const String& name);

	// Terminal (BusinessTerminalMenuComponent).
	void fillTerminalMenu(SceneObject* terminal, ObjectMenuResponse* menuResponse, CreatureObject* creature);
	int handleTerminalMenu(SceneObject* terminal, CreatureObject* creature, byte selectedID);

	void sendOverview(CreatureObject* creature, SceneObject* terminal);
	void sendLog(CreatureObject* creature, SceneObject* terminal);
	void promptCredits(CreatureObject* creature, SceneObject* terminal, bool deposit);
	void moveCredits(CreatureObject* creature, SceneObject* terminal, bool deposit, int amount);
	void tierUp(CreatureObject* creature, SceneObject* terminal);
	void promptLinkDepot(CreatureObject* creature, SceneObject* terminal);
	void linkDepot(CreatureObject* creature, SceneObject* terminal, uint64 depotID);
	void unlinkDepot(CreatureObject* creature, SceneObject* terminal);
	void rename(CreatureObject* creature, SceneObject* terminal, const String& name);
	void promptClose(CreatureObject* creature, SceneObject* terminal);
	void closeBusiness(CreatureObject* creature, SceneObject* terminal);

	// v2 operations. startOperations is called once by ZoneServer::startManagers.
	void startOperations();
	void scheduleNextPass(int delayMs);
	void runAllPasses();
	// Runs one business's pass now (locks the terminal). simulateUptimeHours > 0 first moves its clock back (GM tests).
	BusinessPassResult runPass(SceneObject* terminal, float simulateUptimeHours = 0, float simulateDowntimeHours = 0);
	void registerBusiness(uint64 terminalID);
	// On login: the character's businesses (screenplay data "owned") join the registry, in a task a little later.
	void registerOwnedBusinesses(CreatureObject* creature);
	// Leaves the registry only; the business stays known and is checked again at the next startup.
	void unregisterBusiness(uint64 terminalID);
	// Closing a business: leaves the registry and the known list.
	void forgetBusiness(uint64 terminalID);
	// Startup (SWG-125): known businesses missing from the registry rejoin it if their terminal loads as a business;
	// known ids that no longer load are forgotten.
	void rejoinKnownBusinesses();
	Vector<uint64> getRegistry();
	uint64 getBootTime() const {
		return bootTime;
	}

	// Called by the GamblingManager when a bet is placed (caller holds the gambling terminal's and the player's
	// locks): a bet inside the HQ of a business with income counts toward its credits_wagered milestone.
	static void recordWager(SceneObject* gamblingTerminal, int amount);

	// v3 upgrade tracks.
	BusinessUpgradeTrack* getUpgradeTrack(const String& key);
	// The multiplier of every track with this effect that the business has (1 = none).
	float getEffectMultiplier(BusinessType* type, BusinessDataComponent* data, const String& effect);
	void sendUpgrades(CreatureObject* creature, SceneObject* terminal);
	void startUpgrade(CreatureObject* creature, SceneObject* terminal, const String& trackKey);
	// Milestone progress with Prestige applied (lifetime totals get the real amount). Caller holds the lock.
	void addProgress(BusinessDataComponent* data, const String& key, uint64 amount);
	String getUpgradeKeyAt(int index);

	// Manufacturing Works: link the owner's factories; production is counted by recordProduction.
	void promptLinkFactory(CreatureObject* creature, SceneObject* terminal);
	void linkFactory(CreatureObject* creature, SceneObject* terminal, uint64 factoryID);
	void unlinkFactories(CreatureObject* creature, SceneObject* terminal);
	void setFactoryOwner(uint64 factoryID, uint64 businessID);
	void dropFactoriesOf(uint64 businessID);
	uint64 getFactoryOwner(uint64 factoryID);
	// Called by a factory (locked) each time it makes an item.
	// factoryOwnerID: the factory's owner, read by the caller under the factory's lock (review 2026-12-12).
	static void recordProduction(uint64 factoryID, uint32 itemCRC, uint64 factoryOwnerID);

	// A factory changed hands: it stops working for its business (TransferStructureCommand).
	static void onFactoryTransferred(uint64 factoryID);

	// Publishes the business's factory links to the map, dropping links to factories that are gone or no longer
	// owned by the business's owner. Caller holds the terminal's lock.
	void refreshFactoryLinks(SceneObject* terminal, BusinessDataComponent* data);

	// GM (/server business counter): add to a milestone counter.
	static void addCounter(SceneObject* terminal, const String& key, uint64 amount);

	// Called by the Resource Depot sweep when a depot linked to a business takes in harvester output.
	// sourceDepotID: the depot the harvest arrived at; it only counts if the business still links that depot.
	static void recordHarvest(uint64 businessID, const Vector<uint64>& spawnIDs, const Vector<int>& amounts, uint64 sourceDepotID);

	// Depot links (Codex review 2026-12-12): the depot is claimed under its own lock first, then the business side is
	// written; one lock at a time, every step rechecks, and a step that finds things changed undoes its own claim.
	static void completeDepotLink(uint64 depotID, uint64 businessID, uint64 creatureID);
	static void releaseDepotClaim(uint64 depotID, uint64 businessID);
	static void reconcileDepot(uint64 businessID);

	// Is the terminal standing in its HQ?
	static bool isInHq(SceneObject* terminal, BusinessDataComponent* data);
	static bool isOwner(CreatureObject* creature, BusinessDataComponent* data);

	// Which business, if any, has this building as its HQ (searches the building's cells).
	static SceneObject* findHqTerminal(BuildingObject* building);

	String tierName(int tier) const;

	static String formatCredits(uint64 amount);
	static String formatDuration(uint64 seconds);

private:
	// forcedRunning/forcedDown >= 0 replace the clock-derived seconds (GM tests); the clock still moves to now.
	BusinessPassResult operate(SceneObject* terminal, BusinessDataComponent* data, uint64 now, int64 forcedRunning = -1, int64 forcedDown = -1);

	// Runs the pass up to now with the current state, before an action changes it (Codex review 2026-12-12).
	void settle(SceneObject* terminal, BusinessDataComponent* data);

	// Credits the creature can still receive across cash and bank before the caps drop any.
	static uint64 creditRoom(CreatureObject* creature);
	void notifyOwnerIfOnline(BusinessDataComponent* data, const String& message);
	void writeLedger(const String& flow, SceneObject* terminal, BusinessDataComponent* data, int64 created, int64 destroyed, const String& detail, int64 transferred = 0);
	void loadRegistry();
	void saveRegistry();
	Vector<uint64> getOwnedBusinesses(CreatureObject* creature);
	// Does this character already own a business (placed or not) with this HQ?
	bool hasBusinessFor(CreatureObject* creature, uint64 hqID);
	void setOwnedBusinesses(CreatureObject* creature, const Vector<uint64>& ids);
	void sendBox(CreatureObject* creature, SuiBox* box);
	String validateName(const String& name);
};

#endif /* BUSINESSMANAGER_H_ */
