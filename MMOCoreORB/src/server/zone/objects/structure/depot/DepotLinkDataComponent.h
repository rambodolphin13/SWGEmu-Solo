/*
 * DepotLinkDataComponent.h
 *
 * Solo: the datapad Depot Link remembers which Resource Depot it belongs to.
 */

#ifndef DEPOTLINKDATACOMPONENT_H_
#define DEPOTLINKDATACOMPONENT_H_

#include "server/zone/objects/scene/components/DataObjectComponent.h"

class DepotLinkDataComponent : public DataObjectComponent {
protected:
	uint64 depotID;

public:
	DepotLinkDataComponent() {
		depotID = 0;
		addSerializableVariables();
	}

	virtual ~DepotLinkDataComponent() {
	}

	void writeJSON(nlohmann::json& j) const {
		DataObjectComponent::writeJSON(j);

		SERIALIZE_JSON_MEMBER(depotID);
	}

	bool isDepotLinkData() {
		return true;
	}

	uint64 getDepotID() const {
		return depotID;
	}

	void setDepotID(uint64 id) {
		depotID = id;
	}

private:
	void addSerializableVariables() {
		addSerializableVariable("depotID", &depotID);
	}
};

#endif /* DEPOTLINKDATACOMPONENT_H_ */
