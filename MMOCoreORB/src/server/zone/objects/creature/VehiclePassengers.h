/*
 * VehiclePassengers.h
 *
 * Passenger seats on multi-seat vehicles (solo server, goal 7; owner asked 2026-12-07).
 *
 * The pre-CU client has no passenger code: it only knows one rider per mount. The trick (Flurry/Halyn's
 * multipassenger idea, rewritten here): each passenger gets an invisible "seat", a small vehicle object that sits in
 * one of the vehicle's rider1..rider7 slots, and the passenger rides that seat as an ordinary rider. The client draws
 * the seat's saddle from the mount tables, with its rider point where NGE put that passenger.
 *
 * Data this needs (vehicle_passengers mod): rider1..7 in slot_definitions.iff and mount_rider.iff, an arrangement
 * file for seats (index n-1 = slot rider<n>), a seat template per vehicle and seat, and mount-table rows per seat.
 * The vehicle's server Lua names them: passengerCapacity = N, passengerSeatTemplate = "object/mobile/vehicle/x"
 * (seat n is x_<n>.iff).
 *
 * Server rules:
 * - Only while the owner rides, only the owner's group members, within 7 m. /mount on the vehicle boards.
 * - Passengers' own movement packets are ignored; the vehicle carries them (syncPassengers after each move).
 * - The driver getting off (dismount, store, death, logout: every path runs the dismount command) puts everyone
 *   off. A passenger's /dismount puts only them off. Seats are never saved (persistence 0).
 */

#ifndef VEHICLEPASSENGERS_H_
#define VEHICLEPASSENGERS_H_

#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/group/GroupObject.h"
#include "server/zone/Zone.h"
#include "server/zone/ZoneServer.h"
#include "server/zone/managers/planet/PlanetManager.h"
#include "templates/creature/VehicleObjectTemplate.h"
#include "templates/params/creature/PlayerArrangement.h"
#include "templates/params/creature/CreatureState.h"

class VehiclePassengers {
public:
	static const int MAXSEATS = 7;

	static String seatSlot(int seat) {
		return "rider" + String::valueOf(seat);
	}

	// A seat is a vehicle object held by another creature (the vehicle). Nothing else nests that way.
	static bool isSeat(SceneObject* object) {
		if (object == nullptr || !object->isVehicleObject())
			return false;

		ManagedReference<SceneObject*> parent = object->getParent().get();

		return parent != nullptr && parent->isCreatureObject();
	}

	static VehicleObjectTemplate* vehicleTemplate(SceneObject* vehicle) {
		if (vehicle == nullptr || !vehicle->isVehicleObject())
			return nullptr;

		return dynamic_cast<VehicleObjectTemplate*>(vehicle->getObjectTemplate());
	}

	static int capacity(SceneObject* vehicle) {
		auto tmpl = vehicleTemplate(vehicle);

		if (tmpl == nullptr || tmpl->getPassengerSeatTemplate().isEmpty())
			return 0;

		return Math::min(tmpl->getPassengerCapacity(), (int)MAXSEATS);
	}

	static CreatureObject* seatAt(CreatureObject* vehicle, int seat) {
		return vehicle->getSlottedObject(seatSlot(seat)).castTo<CreatureObject*>();
	}

	static bool hasPassengers(CreatureObject* vehicle) {
		int cap = capacity(vehicle);

		for (int i = 1; i <= cap; ++i) {
			if (seatAt(vehicle, i) != nullptr)
				return true;
		}

		return false;
	}

	// Vehicle and passenger locked (MountCommand holds Locker(vehicle, passenger)).
	static bool canBoard(CreatureObject* vehicle, CreatureObject* passenger) {
		int cap = capacity(vehicle);

		if (cap <= 0 || passenger == nullptr || !passenger->isPlayerCreature())
			return false;

		ManagedReference<CreatureObject*> owner = vehicle->getLinkedCreature().get();

		if (owner == nullptr || owner == passenger)
			return false;

		if (vehicle->getSlottedObject("rider").get() != owner.get())
			return false; // only while the owner drives

		ManagedReference<GroupObject*> group = passenger->getGroup();

		if (group == nullptr || !group->hasMember(owner.get()))
			return false;

		if (passenger->getParent() != nullptr || !vehicle->isInRange(passenger, 7.f))
			return false;

		if (vehicle->isDisabled() || vehicle->isIncapacitated() || vehicle->isDead())
			return false;

		return openSeat(vehicle) > 0;
	}

	static int openSeat(CreatureObject* vehicle) {
		int cap = capacity(vehicle);

		for (int i = 1; i <= cap; ++i) {
			if (seatAt(vehicle, i) == nullptr)
				return i;
		}

		return 0;
	}

	// Vehicle and passenger locked. Returns false (nothing changed) when anything fails.
	static bool board(CreatureObject* vehicle, CreatureObject* passenger) {
		int seatNumber = openSeat(vehicle);
		auto tmpl = vehicleTemplate(vehicle);
		auto zoneServer = vehicle->getZoneServer();
		Zone* zone = vehicle->getZone();

		if (seatNumber <= 0 || tmpl == nullptr || zoneServer == nullptr || zone == nullptr)
			return false;

		String seatTemplate = tmpl->getPassengerSeatTemplate() + "_" + String::valueOf(seatNumber) + ".iff";

		ManagedReference<SceneObject*> seatObject = zoneServer->createObject(seatTemplate.hashCode(), 0);

		if (seatObject == nullptr || !seatObject->isVehicleObject()) {
			vehicle->error("passenger seat template missing or not a vehicle: " + seatTemplate);

			if (seatObject != nullptr)
				seatObject->destroyObjectFromDatabase(true);

			return false;
		}

		CreatureObject* seat = seatObject->asCreatureObject();

		Locker seatLocker(seat, vehicle);

		seat->initializePosition(vehicle->getPositionX(), vehicle->getPositionZ(), vehicle->getPositionY());
		seat->setDirection(*vehicle->getDirection());

		// arrangement index n-1 of the seat template is slot rider<n>
		if (!vehicle->transferObject(seat, 4 + seatNumber - 1, true)) {
			vehicle->error("could not slot passenger seat " + seatTemplate);
			seat->destroyObjectFromDatabase(true);
			return false;
		}

		seat->setState(CreatureState::MOUNTEDCREATURE);

		if (!seat->transferObject(passenger, PlayerArrangement::RIDER, true)) {
			vehicle->error("could not seat passenger in " + seatTemplate);
			seat->destroyObjectFromWorld(true);
			return false;
		}

		passenger->setPosition(vehicle->getPositionX(), vehicle->getPositionZ(), vehicle->getPositionY());
		passenger->setState(CreatureState::RIDINGMOUNT);
		passenger->synchronizeCloseObjects();
		passenger->updateCooldownTimer("mount_dismount", 2000);

		return true;
	}

	// The passenger (rider of `seat`) gets off beside the vehicle and the seat goes away. Seat and passenger locked;
	// the vehicle may be locked too (driver dismount). Does not touch buffs or speed: boarding never changed them.
	static void leaveSeat(CreatureObject* seat, CreatureObject* passenger) {
		ManagedReference<SceneObject*> vehicle = seat->getParent().get();
		Zone* zone = vehicle != nullptr ? vehicle->getZone() : passenger->getZone();

		Vector3 pos = vehicle != nullptr ? vehicle->getWorldPosition() : seat->getWorldPosition();

		if (vehicle != nullptr) {
			// 2 m to the vehicle's left, so passengers don't stack on the driver
			float angle = vehicle->getDirection()->getRadians();
			pos.setX(pos.getX() - Math::cos(angle) * 2.f);
			pos.setY(pos.getY() + Math::sin(angle) * 2.f);
		}

		if (zone != nullptr) {
			auto planetManager = zone->getPlanetManager();

			if (planetManager != nullptr)
				pos.setZ(planetManager->findClosestWorldFloor(pos.getX(), pos.getY(), pos.getZ(), passenger->getSwimHeight()));

			zone->transferObject(passenger, -1, false, false, false);
		}

		passenger->clearState(CreatureState::RIDINGMOUNT);
		passenger->teleport(pos.getX(), pos.getZ(), pos.getY(), 0);
		passenger->updateCooldownTimer("mount_dismount", 2000);
		passenger->setNextAllowedMoveTime(500);

		seat->clearState(CreatureState::MOUNTEDCREATURE);
		seat->destroyObjectFromWorld(true);
	}

	// Everyone off (the driver is getting off or the vehicle is going away). Vehicle locked.
	static void ejectAll(CreatureObject* vehicle) {
		int cap = capacity(vehicle);

		for (int i = 1; i <= cap; ++i) {
			ManagedReference<CreatureObject*> seat = seatAt(vehicle, i);

			if (seat == nullptr)
				continue;

			Locker seatLocker(seat, vehicle);

			ManagedReference<CreatureObject*> passenger = seat->getSlottedObject("rider").castTo<CreatureObject*>();

			if (passenger != nullptr) {
				Locker passengerLocker(passenger, seat);

				// The cross-lock may let go of the seat while it waits: the passenger may have got off in that gap
				if (passenger->getParent().get() == seat)
					leaveSeat(seat, passenger);
				else
					seat->destroyObjectFromWorld(true);
			} else {
				seat->destroyObjectFromWorld(true);
			}
		}
	}

	// After the vehicle moved: keep seats and passengers at its position so the server's view (range, what each
	// passenger is sent) follows the vehicle. Runs as a task: the caller holds the vehicle's lock.
	static void syncPassengers(CreatureObject* vehicle) {
		if (!hasPassengers(vehicle))
			return;

		Reference<CreatureObject*> vehicleRef = vehicle;

		Core::getTaskManager()->executeTask([vehicleRef]() {
			Locker locker(vehicleRef);

			int cap = capacity(vehicleRef);
			float x = vehicleRef->getPositionX(), z = vehicleRef->getPositionZ(), y = vehicleRef->getPositionY();

			for (int i = 1; i <= cap; ++i) {
				ManagedReference<CreatureObject*> seat = seatAt(vehicleRef, i);

				if (seat == nullptr)
					continue;

				Locker seatLocker(seat, vehicleRef);
				seat->setPosition(x, z, y);

				ManagedReference<CreatureObject*> passenger = seat->getSlottedObject("rider").castTo<CreatureObject*>();

				if (passenger == nullptr)
					continue;

				Locker passengerLocker(passenger, seat);
				passenger->setPosition(x, z, y);
				passenger->updateZone(false, false);
			}
		}, "SyncVehiclePassengersLambda");
	}
};

#endif /* VEHICLEPASSENGERS_H_ */
