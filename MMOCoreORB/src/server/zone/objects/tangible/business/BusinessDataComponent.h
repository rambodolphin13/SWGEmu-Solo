/*
 * BusinessDataComponent.h
 *
 * Solo: a business's books (GOALS.md goal 5, docs/businesses/). Lives on the Business Terminal, which sits in the
 * business's HQ building. Callers lock the terminal before using it.
 */

#ifndef BUSINESSDATACOMPONENT_H_
#define BUSINESSDATACOMPONENT_H_

#include "server/zone/objects/scene/components/DataObjectComponent.h"

class BusinessDataComponent : public DataObjectComponent {
public:
	static const int MAXLOGENTRIES = 200;
	static const int MAXTIER = 5;

protected:
	SerializableString typeKey;
	SerializableString businessName;

	uint64 ownerID;
	uint64 hqID;
	uint64 depotID;

	int tier;
	uint64 treasury;

	// Milestone counters for the current tier (reset at each tier up), and lifetime totals.
	Vector<String> counterKeys;
	Vector<uint64> counterValues;
	Vector<String> lifetimeKeys;
	Vector<uint64> lifetimeValues;

	// Distinct resource spawns handled at this tier (for "resource types" milestones).
	Vector<uint64> seenSpawns;

	Vector<String> log;

	uint64 foundedAt;

	// Accounting (goal 16): credits moved in and out of the treasury, and credits removed (sinks).
	uint64 creditsIn;
	uint64 creditsOut;
	uint64 creditsSunk;

	// v2 operations (docs/businesses/BUSINESS-V2.md): the background pass, upkeep and income.
	uint64 lastOperatedAt;     // wall-clock time of the last operations pass (0 = clock not started)
	uint64 upkeepDebt;         // upkeep the treasury couldn't pay; while > 0 the business earns nothing
	uint64 upkeepCarryMilli;   // fractions of a credit of upkeep carried to the next pass (x1000)
	uint64 patronCarryMilli;   // fractions of a patron carried to the next pass (x1000)
	uint64 produceCarryMilli;  // producing types: fractions of a unit carried to the next pass (x1000)
	uint32 incomeDay;          // UTC day (days since 1970) that incomeToday counts
	uint64 incomeToday;        // credits earned on incomeDay (daily cap)
	uint64 creditsEarned;      // lifetime credits the business earned (created; goal 16)
	uint64 creditsUpkeep;      // lifetime upkeep paid (removed; goal 16)

	// v3 upgrade tracks (BUSINESS-V3-DRAFT.md): level per track, and the one build in progress.
	Vector<String> upgradeKeys;
	Vector<uint64> upgradeLevels;
	SerializableString buildTrack;

	// Factories linked to a Manufacturing Works (their production counts toward the milestones).
	Vector<uint64> linkedFactories;

	// Shared features (2026-12-17, BUSINESS-PROGRESSION.md): business links, supply, partners, guild, staff, landmark.
	Vector<uint64> linkedBusinesses; // other businesses this one is linked with (both sides keep the link)
	Vector<uint64> suppliedLinks;    // links whose last supply delivery was in full (their bonus counts)
	Vector<uint64> partners;         // co-owners besides the founder
	uint64 guildID;                  // guild object id when guild-owned (0 = not)
	Vector<String> staffKeys;        // hired staff by role
	Vector<uint32> staffCounts;
	SerializableString landmarkKey;  // the NPC-city landmark it runs ("" = none)
	uint64 supplyCarryMilli;         // fractions of a supply unit carried to the next pass (x1000)
	int buildLevel;
	uint64 buildSecondsLeft;

	// Server downtime (DowntimeClock total) this business has counted, plus 1; 0 = not synced yet (older businesses).
	uint64 downtimeAbsorbed;

public:
	BusinessDataComponent() {
		ownerID = 0;
		hqID = 0;
		depotID = 0;
		tier = 1;
		treasury = 0;
		foundedAt = 0;
		creditsIn = 0;
		creditsOut = 0;
		creditsSunk = 0;
		lastOperatedAt = 0;
		upkeepDebt = 0;
		upkeepCarryMilli = 0;
		patronCarryMilli = 0;
		produceCarryMilli = 0;
		guildID = 0;
		supplyCarryMilli = 0;
		incomeDay = 0;
		incomeToday = 0;
		creditsEarned = 0;
		creditsUpkeep = 0;
		buildLevel = 0;
		buildSecondsLeft = 0;
		downtimeAbsorbed = 0;
		addSerializableVariables();
	}

	virtual ~BusinessDataComponent() {
	}

	void writeJSON(nlohmann::json& j) const {
		DataObjectComponent::writeJSON(j);

		SERIALIZE_JSON_MEMBER(typeKey);
		SERIALIZE_JSON_MEMBER(businessName);
		SERIALIZE_JSON_MEMBER(ownerID);
		SERIALIZE_JSON_MEMBER(hqID);
		SERIALIZE_JSON_MEMBER(depotID);
		SERIALIZE_JSON_MEMBER(tier);
		SERIALIZE_JSON_MEMBER(treasury);
		SERIALIZE_JSON_MEMBER(counterKeys);
		SERIALIZE_JSON_MEMBER(counterValues);
		SERIALIZE_JSON_MEMBER(lifetimeKeys);
		SERIALIZE_JSON_MEMBER(lifetimeValues);
		SERIALIZE_JSON_MEMBER(seenSpawns);
		SERIALIZE_JSON_MEMBER(log);
		SERIALIZE_JSON_MEMBER(foundedAt);
		SERIALIZE_JSON_MEMBER(creditsIn);
		SERIALIZE_JSON_MEMBER(creditsOut);
		SERIALIZE_JSON_MEMBER(creditsSunk);
		SERIALIZE_JSON_MEMBER(lastOperatedAt);
		SERIALIZE_JSON_MEMBER(upkeepDebt);
		SERIALIZE_JSON_MEMBER(upkeepCarryMilli);
		SERIALIZE_JSON_MEMBER(patronCarryMilli);
		SERIALIZE_JSON_MEMBER(produceCarryMilli);
		SERIALIZE_JSON_MEMBER(incomeDay);
		SERIALIZE_JSON_MEMBER(incomeToday);
		SERIALIZE_JSON_MEMBER(creditsEarned);
		SERIALIZE_JSON_MEMBER(creditsUpkeep);
		SERIALIZE_JSON_MEMBER(upgradeKeys);
		SERIALIZE_JSON_MEMBER(upgradeLevels);
		SERIALIZE_JSON_MEMBER(buildTrack);
		SERIALIZE_JSON_MEMBER(linkedFactories);
		SERIALIZE_JSON_MEMBER(linkedBusinesses);
		SERIALIZE_JSON_MEMBER(suppliedLinks);
		SERIALIZE_JSON_MEMBER(partners);
		SERIALIZE_JSON_MEMBER(guildID);
		SERIALIZE_JSON_MEMBER(staffKeys);
		SERIALIZE_JSON_MEMBER(staffCounts);
		SERIALIZE_JSON_MEMBER(landmarkKey);
		SERIALIZE_JSON_MEMBER(supplyCarryMilli);
		SERIALIZE_JSON_MEMBER(buildLevel);
		SERIALIZE_JSON_MEMBER(buildSecondsLeft);
		SERIALIZE_JSON_MEMBER(downtimeAbsorbed);
	}

	bool isBusinessData() {
		return true;
	}

	bool isFounded() const {
		return ownerID != 0 && !typeKey.isEmpty();
	}

	void found(const String& type, const String& name, uint64 owner, uint64 hq) {
		typeKey = type;
		businessName = name;
		ownerID = owner;
		hqID = hq;
		tier = 1;
		foundedAt = time(0);
	}

	const String& getTypeKey() const {
		return typeKey;
	}

	const String& getBusinessName() const {
		return businessName;
	}

	void setBusinessName(const String& name) {
		businessName = name;
	}

	uint64 getOwnerID() const {
		return ownerID;
	}

	uint64 getHqID() const {
		return hqID;
	}

	uint64 getDepotID() const {
		return depotID;
	}

	void setDepotID(uint64 id) {
		depotID = id;
	}

	int getTier() const {
		return tier;
	}

	// GM tests (/server business tier): set the tier directly; the tier's counters start over.
	void setTier(int t) {
		tier = t < 1 ? 1 : (t > MAXTIER ? MAXTIER : t);
		counterKeys.removeAll();
		counterValues.removeAll();
	}

	void raiseTier() {
		if (tier < MAXTIER)
			++tier;

		counterKeys.removeAll();
		counterValues.removeAll();
		seenSpawns.removeAll();
	}

	uint64 getTreasury() const {
		return treasury;
	}

	void depositCredits(uint64 amount) {
		treasury += amount;
		creditsIn += amount;
	}

	// Returns false if the treasury doesn't hold that much.
	bool withdrawCredits(uint64 amount) {
		if (amount > treasury)
			return false;

		treasury -= amount;
		creditsOut += amount;
		return true;
	}

	bool spendCredits(uint64 amount) {
		if (amount > treasury)
			return false;

		treasury -= amount;
		creditsSunk += amount;
		return true;
	}

	uint64 getCounter(const String& key) const {
		int i = counterKeys.find(key);
		return i < 0 ? 0 : counterValues.get(i);
	}

	uint64 getLifetime(const String& key) const {
		int i = lifetimeKeys.find(key);
		return i < 0 ? 0 : lifetimeValues.get(i);
	}

	void addToCounter(const String& key, uint64 amount) {
		if (amount == 0)
			return;

		int i = counterKeys.find(key);

		if (i < 0) {
			counterKeys.add(key);
			counterValues.add(amount);
		} else {
			counterValues.set(i, counterValues.get(i) + amount);
		}

		i = lifetimeKeys.find(key);

		if (i < 0) {
			lifetimeKeys.add(key);
			lifetimeValues.add(amount);
		} else {
			lifetimeValues.set(i, lifetimeValues.get(i) + amount);
		}
	}

	// Adds to the current tier's counter only (Prestige's extra; lifetime totals keep the real amount).
	void addToTierCounterOnly(const String& key, uint64 amount) {
		if (amount == 0)
			return;

		int i = counterKeys.find(key);

		if (i < 0) {
			counterKeys.add(key);
			counterValues.add(amount);
		} else {
			counterValues.set(i, counterValues.get(i) + amount);
		}
	}

	// True the first time a spawn is seen at this tier.
	bool noteSpawn(uint64 spawnID) {
		if (seenSpawns.contains(spawnID))
			return false;

		seenSpawns.add(spawnID);
		return true;
	}

	void addLogEntry(const String& entry) {
		log.add(Time().getFormattedTime() + "  " + entry);

		while (log.size() > MAXLOGENTRIES)
			log.remove(0);
	}

	const Vector<String>& getLog() const {
		return log;
	}

	uint64 getFoundedAt() const {
		return foundedAt;
	}

	uint64 getCreditsIn() const {
		return creditsIn;
	}

	uint64 getCreditsOut() const {
		return creditsOut;
	}

	uint64 getCreditsSunk() const {
		return creditsSunk;
	}

	// ---- v2 operations

	uint64 getLastOperatedAt() const {
		return lastOperatedAt;
	}

	void setLastOperatedAt(uint64 t) {
		lastOperatedAt = t;
	}

	uint64 getDowntimeAbsorbed() const {
		return downtimeAbsorbed;
	}

	void setDowntimeAbsorbed(uint64 v) {
		downtimeAbsorbed = v;
	}

	uint64 getUpkeepDebt() const {
		return upkeepDebt;
	}

	uint64 getUpkeepCarryMilli() const {
		return upkeepCarryMilli;
	}

	void setUpkeepCarryMilli(uint64 v) {
		upkeepCarryMilli = v;
	}

	uint64 getPatronCarryMilli() const {
		return patronCarryMilli;
	}

	void setPatronCarryMilli(uint64 v) {
		patronCarryMilli = v;
	}

	uint64 getProduceCarryMilli() const {
		return produceCarryMilli;
	}

	void setProduceCarryMilli(uint64 v) {
		produceCarryMilli = v;
	}

	// Takes what the treasury can pay of the upkeep; the rest becomes debt. Returns what was paid.
	uint64 chargeUpkeep(uint64 amount) {
		uint64 paid = amount > treasury ? treasury : amount;

		treasury -= paid;
		creditsUpkeep += paid;
		upkeepDebt += amount - paid;

		return paid;
	}

	// Pays debt from new money first. Returns what went to the debt.
	uint64 payDebtFrom(uint64 amount) {
		uint64 paid = amount > upkeepDebt ? upkeepDebt : amount;

		upkeepDebt -= paid;
		creditsUpkeep += paid;

		return paid;
	}

	// Pays debt from the treasury. Returns what was paid.
	uint64 payDebtFromTreasury() {
		uint64 paid = upkeepDebt > treasury ? treasury : upkeepDebt;

		treasury -= paid;
		upkeepDebt -= paid;
		creditsUpkeep += paid;

		return paid;
	}

	uint64 getIncomeToday(uint32 day) const {
		return day == incomeDay ? incomeToday : 0;
	}

	void addIncome(uint32 day, uint64 amount) {
		if (day != incomeDay) {
			incomeDay = day;
			incomeToday = 0;
		}

		incomeToday += amount;
		treasury += amount;
		creditsEarned += amount;
	}

	uint64 getCreditsEarned() const {
		return creditsEarned;
	}

	uint64 getCreditsUpkeep() const {
		return creditsUpkeep;
	}

	// ---- shared features: links, supply, partners, guild, staff, landmark

	const Vector<uint64>& getLinkedBusinesses() const {
		return linkedBusinesses;
	}

	bool isLinkedTo(uint64 id) const {
		return linkedBusinesses.contains(id);
	}

	void addLinkedBusiness(uint64 id) {
		if (id != 0 && !linkedBusinesses.contains(id))
			linkedBusinesses.add(id);
	}

	void removeLinkedBusiness(uint64 id) {
		for (int i = linkedBusinesses.size() - 1; i >= 0; --i) {
			if (linkedBusinesses.get(i) == id)
				linkedBusinesses.remove(i);
		}

		setSupplied(id, false);
	}

	bool isSupplied(uint64 id) const {
		return suppliedLinks.contains(id);
	}

	void setSupplied(uint64 id, bool ok) {
		for (int i = suppliedLinks.size() - 1; i >= 0; --i) {
			if (suppliedLinks.get(i) == id)
				suppliedLinks.remove(i);
		}

		if (ok)
			suppliedLinks.add(id);
	}

	const Vector<uint64>& getPartners() const {
		return partners;
	}

	bool isPartner(uint64 id) const {
		return partners.contains(id);
	}

	void addPartner(uint64 id) {
		if (id != 0 && !partners.contains(id))
			partners.add(id);
	}

	void removePartner(uint64 id) {
		for (int i = partners.size() - 1; i >= 0; --i) {
			if (partners.get(i) == id)
				partners.remove(i);
		}
	}

	uint64 getGuildID() const {
		return guildID;
	}

	void setGuildID(uint64 id) {
		guildID = id;
	}

	int getStaffCount(const String& role) const {
		int i = staffKeys.find(role);
		return i < 0 ? 0 : (int)staffCounts.get(i);
	}

	int getTotalStaff() const {
		int n = 0;

		for (int i = 0; i < staffCounts.size(); ++i)
			n += (int)staffCounts.get(i);

		return n;
	}

	void setStaffCount(const String& role, int count) {
		int i = staffKeys.find(role);

		if (count <= 0) {
			if (i >= 0) {
				staffKeys.remove(i);
				staffCounts.remove(i);
			}

			return;
		}

		if (i < 0) {
			staffKeys.add(role);
			staffCounts.add((uint32)count);
		} else {
			staffCounts.set(i, (uint32)count);
		}
	}

	const Vector<String>& getStaffKeys() const {
		return staffKeys;
	}

	void clearStaff() {
		staffKeys.removeAll();
		staffCounts.removeAll();
	}

	String getLandmarkKey() const {
		return landmarkKey;
	}

	void setLandmarkKey(const String& key) {
		landmarkKey = key;
	}

	uint64 getSupplyCarryMilli() const {
		return supplyCarryMilli;
	}

	void setSupplyCarryMilli(uint64 v) {
		supplyCarryMilli = v;
	}

	// Takes credits out of the treasury for something the business pays someone else (city tax, supply). Returns
	// what was taken (never more than the treasury). Counted in lifetime counters (city_tax_paid, supply_bought), not in
	// creditsOut (that is the owner's withdrawals).
	uint64 payOut(uint64 amount) {
		uint64 paid = amount > treasury ? treasury : amount;
		treasury -= paid;
		return paid;
	}

	// Credits paid to the business by another business (supply sales; lifetime supply_sold). Moved, not new credits.
	void receivePayment(uint64 amount) {
		treasury += amount;
	}

	// ---- linked factories

	const Vector<uint64>& getLinkedFactories() const {
		return linkedFactories;
	}

	bool hasFactory(uint64 id) const {
		return linkedFactories.contains(id);
	}

	void addFactory(uint64 id) {
		if (!linkedFactories.contains(id))
			linkedFactories.add(id);
	}

	void removeFactory(uint64 id) {
		for (int i = linkedFactories.size() - 1; i >= 0; --i) {
			if (linkedFactories.get(i) == id)
				linkedFactories.remove(i);
		}
	}

	void clearFactories() {
		linkedFactories.removeAll();
	}

	// ---- v3 upgrade tracks

	int getUpgradeLevel(const String& track) const {
		int i = upgradeKeys.find(track);
		return i < 0 ? 0 : (int)upgradeLevels.get(i);
	}

	void setUpgradeLevel(const String& track, int level) {
		if (level < 0)
			level = 0;

		if (level > MAXTIER)
			level = MAXTIER;

		int i = upgradeKeys.find(track);

		if (i < 0) {
			upgradeKeys.add(track);
			upgradeLevels.add(level);
		} else {
			upgradeLevels.set(i, level);
		}
	}

	bool isBuilding() const {
		return !buildTrack.isEmpty() && buildLevel > 0;
	}

	const String& getBuildTrack() const {
		return buildTrack;
	}

	int getBuildLevel() const {
		return buildLevel;
	}

	uint64 getBuildSecondsLeft() const {
		return buildSecondsLeft;
	}

	void startBuild(const String& track, int level, uint64 seconds) {
		buildTrack = track;
		buildLevel = level;
		buildSecondsLeft = seconds;
	}

	// Moves the build on by `seconds`; true when it finished (the level is then applied).
	bool advanceBuild(uint64 seconds) {
		if (!isBuilding())
			return false;

		buildSecondsLeft = seconds >= buildSecondsLeft ? 0 : buildSecondsLeft - seconds;

		if (buildSecondsLeft > 0)
			return false;

		setUpgradeLevel(buildTrack, buildLevel);
		buildTrack = "";
		buildLevel = 0;
		return true;
	}

private:
	void addSerializableVariables() {
		addSerializableVariable("typeKey", &typeKey);
		addSerializableVariable("businessName", &businessName);
		addSerializableVariable("ownerID", &ownerID);
		addSerializableVariable("hqID", &hqID);
		addSerializableVariable("depotID", &depotID);
		addSerializableVariable("tier", &tier);
		addSerializableVariable("treasury", &treasury);
		addSerializableVariable("counterKeys", &counterKeys);
		addSerializableVariable("counterValues", &counterValues);
		addSerializableVariable("lifetimeKeys", &lifetimeKeys);
		addSerializableVariable("lifetimeValues", &lifetimeValues);
		addSerializableVariable("seenSpawns", &seenSpawns);
		addSerializableVariable("log", &log);
		addSerializableVariable("foundedAt", &foundedAt);
		addSerializableVariable("creditsIn", &creditsIn);
		addSerializableVariable("creditsOut", &creditsOut);
		addSerializableVariable("creditsSunk", &creditsSunk);
		addSerializableVariable("lastOperatedAt", &lastOperatedAt);
		addSerializableVariable("upkeepDebt", &upkeepDebt);
		addSerializableVariable("upkeepCarryMilli", &upkeepCarryMilli);
		addSerializableVariable("patronCarryMilli", &patronCarryMilli);
		addSerializableVariable("produceCarryMilli", &produceCarryMilli);
		addSerializableVariable("incomeDay", &incomeDay);
		addSerializableVariable("incomeToday", &incomeToday);
		addSerializableVariable("creditsEarned", &creditsEarned);
		addSerializableVariable("creditsUpkeep", &creditsUpkeep);
		addSerializableVariable("upgradeKeys", &upgradeKeys);
		addSerializableVariable("upgradeLevels", &upgradeLevels);
		addSerializableVariable("buildTrack", &buildTrack);
		addSerializableVariable("linkedFactories", &linkedFactories);
		addSerializableVariable("linkedBusinesses", &linkedBusinesses);
		addSerializableVariable("suppliedLinks", &suppliedLinks);
		addSerializableVariable("partners", &partners);
		addSerializableVariable("guildID", &guildID);
		addSerializableVariable("staffKeys", &staffKeys);
		addSerializableVariable("staffCounts", &staffCounts);
		addSerializableVariable("landmarkKey", &landmarkKey);
		addSerializableVariable("supplyCarryMilli", &supplyCarryMilli);
		addSerializableVariable("buildLevel", &buildLevel);
		addSerializableVariable("buildSecondsLeft", &buildSecondsLeft);
		addSerializableVariable("downtimeAbsorbed", &downtimeAbsorbed);
	}
};

#endif /* BUSINESSDATACOMPONENT_H_ */
