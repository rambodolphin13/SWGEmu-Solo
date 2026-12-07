#ifndef VEHICLEOBJECTTEMPLATE_H_
#define VEHICLEOBJECTTEMPLATE_H_

#include "templates/creature/SharedCreatureObjectTemplate.h"

class VehicleObjectTemplate : public SharedCreatureObjectTemplate {
	int decayRate, decayCycle;
	int passengerCapacity; // extra riders besides the driver (solo: VehiclePassengers.h)
	String passengerSeatTemplate; // seat n is <this>_<n>.iff

public:
	VehicleObjectTemplate() {
		decayRate = 0;
		decayCycle = 0;
		passengerCapacity = 0;
	}

	~VehicleObjectTemplate() {

	}

	void readObject(LuaObject* templateData) {
		SharedCreatureObjectTemplate::readObject(templateData);
		decayRate = templateData->getIntField("decayRate");
		decayCycle = templateData->getIntField("decayCycle");
		passengerCapacity = templateData->getIntField("passengerCapacity");
		passengerSeatTemplate = templateData->getStringField("passengerSeatTemplate");
    }

	bool isVehicleObjectTemplate() {
		return true;
	}

	int getDecayRate() {
		return decayRate;
	}

	int getDecayCycle() {
		return decayCycle;
	}

	int getPassengerCapacity() const {
		return passengerCapacity;
	}

	const String& getPassengerSeatTemplate() const {
		return passengerSeatTemplate;
	}

};

#endif /* VEHICLEOBJECTTEMPLATE_H_ */
