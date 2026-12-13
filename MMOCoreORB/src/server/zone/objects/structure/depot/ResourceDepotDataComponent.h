/*
 * ResourceDepotDataComponent.h
 *
 * Solo: the Resource Depot's ledger (GOALS.md goal 24, docs/resource-depot/RESOURCE-DEPOT.md).
 * Resources are kept as "spawn id -> units" lines, not as item stacks, so there is no stack cap and no
 * item-limit cost. Stacks are only made at the moment of a withdrawal. Saved with the depot building.
 * Callers lock the depot building before using it.
 */

#ifndef RESOURCEDEPOTDATACOMPONENT_H_
#define RESOURCEDEPOTDATACOMPONENT_H_

#include "server/zone/objects/scene/components/DataObjectComponent.h"

class ResourceDepotDataComponent : public DataObjectComponent {
public:
	static const int MAXLOGENTRIES = 200;

protected:
	// Parallel lists: spawnIDs[i] holds units[i] units.
	Vector<uint64> spawnIDs;
	Vector<uint64> units;

	// Harvesters that empty into this depot.
	Vector<uint64> linkedHarvesters;

	// Newest entry last.
	Vector<String> log;

	// The Depot Link handed out at placement (0 = none yet).
	uint64 depotLinkID;

	// The business (its Business Terminal) this depot is the warehouse of, 0 = none (goal 5).
	uint64 businessID;

	// Totals for accounting (goal 16): everything that ever came in and went out.
	uint64 totalIn;
	uint64 totalOut;

public:
	ResourceDepotDataComponent() {
		depotLinkID = 0;
		businessID = 0;
		totalIn = 0;
		totalOut = 0;
		addSerializableVariables();
	}

	virtual ~ResourceDepotDataComponent() {
	}

	void writeJSON(nlohmann::json& j) const {
		DataObjectComponent::writeJSON(j);

		SERIALIZE_JSON_MEMBER(spawnIDs);
		SERIALIZE_JSON_MEMBER(units);
		SERIALIZE_JSON_MEMBER(linkedHarvesters);
		SERIALIZE_JSON_MEMBER(log);
		SERIALIZE_JSON_MEMBER(depotLinkID);
		SERIALIZE_JSON_MEMBER(businessID);
		SERIALIZE_JSON_MEMBER(totalIn);
		SERIALIZE_JSON_MEMBER(totalOut);
	}

	bool isResourceDepotData() {
		return true;
	}

	int getLineCount() const {
		return spawnIDs.size();
	}

	uint64 getLineSpawnID(int i) const {
		return spawnIDs.get(i);
	}

	uint64 getLineUnits(int i) const {
		return units.get(i);
	}

	uint64 getUnits(uint64 spawnID) const {
		int i = find(spawnID);
		return i < 0 ? 0 : units.get(i);
	}

	bool isEmpty() const {
		return spawnIDs.size() == 0;
	}

	uint64 getTotalUnits() const {
		uint64 total = 0;

		for (int i = 0; i < units.size(); ++i)
			total += units.get(i);

		return total;
	}

	void addUnits(uint64 spawnID, uint64 amount) {
		if (spawnID == 0 || amount == 0)
			return;

		int i = find(spawnID);

		if (i < 0) {
			spawnIDs.add(spawnID);
			units.add(amount);
		} else {
			units.set(i, units.get(i) + amount);
		}

		totalIn += amount;
	}

	// Puts back units taken by removeUnits that could not be handed over (not counted as new "in").
	void restoreUnits(uint64 spawnID, uint64 amount) {
		if (amount == 0)
			return;

		addUnits(spawnID, amount);
		totalIn -= amount;
		totalOut -= amount > totalOut ? totalOut : amount;
	}

	// Returns how many units were really taken (never more than the line holds).
	uint64 removeUnits(uint64 spawnID, uint64 amount) {
		int i = find(spawnID);

		if (i < 0 || amount == 0)
			return 0;

		uint64 have = units.get(i);
		uint64 taken = amount > have ? have : amount;

		if (taken == have) {
			spawnIDs.remove(i);
			units.remove(i);
		} else {
			units.set(i, have - taken);
		}

		totalOut += taken;

		return taken;
	}

	const Vector<uint64>& getLinkedHarvesters() const {
		return linkedHarvesters;
	}

	bool isHarvesterLinked(uint64 id) const {
		return linkedHarvesters.contains(id);
	}

	void addLinkedHarvester(uint64 id) {
		if (!linkedHarvesters.contains(id))
			linkedHarvesters.add(id);
	}

	void removeLinkedHarvester(uint64 id) {
		for (int i = linkedHarvesters.size() - 1; i >= 0; --i) {
			if (linkedHarvesters.get(i) == id)
				linkedHarvesters.remove(i);
		}
	}

	void addLogEntry(const String& entry) {
		log.add(Time().getFormattedTime() + "  " + entry);

		while (log.size() > MAXLOGENTRIES)
			log.remove(0);
	}

	const Vector<String>& getLog() const {
		return log;
	}

	uint64 getDepotLinkID() const {
		return depotLinkID;
	}

	void setDepotLinkID(uint64 id) {
		depotLinkID = id;
	}

	uint64 getBusinessID() const {
		return businessID;
	}

	void setBusinessID(uint64 id) {
		businessID = id;
	}

	uint64 getTotalIn() const {
		return totalIn;
	}

	uint64 getTotalOut() const {
		return totalOut;
	}

private:
	int find(uint64 spawnID) const {
		for (int i = 0; i < spawnIDs.size(); ++i) {
			if (spawnIDs.get(i) == spawnID)
				return i;
		}

		return -1;
	}

	void addSerializableVariables() {
		addSerializableVariable("spawnIDs", &spawnIDs);
		addSerializableVariable("units", &units);
		addSerializableVariable("linkedHarvesters", &linkedHarvesters);
		addSerializableVariable("log", &log);
		addSerializableVariable("depotLinkID", &depotLinkID);
		addSerializableVariable("businessID", &businessID);
		addSerializableVariable("totalIn", &totalIn);
		addSerializableVariable("totalOut", &totalOut);
	}
};

#endif /* RESOURCEDEPOTDATACOMPONENT_H_ */
