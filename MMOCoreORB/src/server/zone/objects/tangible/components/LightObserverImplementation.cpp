/*
				Copyright <SWGEmu>
		See file COPYING for copying conditions.
 */

#include "server/zone/objects/tangible/components/LightObserver.h"
#include "server/zone/ZoneServer.h"
#include "server/zone/objects/tangible/misc/LightObject.h"

int LightObserverImplementation::notifyObserverEvent(unsigned int eventType, Observable* observable, ManagedObject* arg1, int64 arg2) {
	if (eventType != ObserverEventType::PARENTCHANGED)
		return 1;

	if (observable == nullptr)
		return 1;

	LightObject* lightObject = cast<LightObject*>(observable);

	if (lightObject == nullptr)
		return 1;

	Locker lock(lightObject);

	// Solo SWG-117: a light nobody crafted (spawned, looted, stock decor) has no lifespan set (0 s), so the first drop
	// into a house burnt it out at once. Such lights never burn out; keep the observer.
	if (lightObject->getCraftersID() == 0)
		return 0;

	lightObject->updateLifespan();

	// Check if light has passed its lifespawn
	if (!lightObject->lifespanIsPast()) {
		return 0;
	}

	// Candle or lamp has decayed, change template to non lit version
	lightObject->updateTemplate();

	return 1;
}
