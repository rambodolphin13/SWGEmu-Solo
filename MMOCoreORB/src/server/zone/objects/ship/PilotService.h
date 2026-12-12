#pragma once
#include "server/zone/objects/ship/PilotCalls.h"
#include "server/zone/objects/player/sui/messagebox/SuiMessageBox.h"
#include "server/zone/objects/player/sui/SuiCallback.h"
#include "server/zone/objects/transaction/TransactionLog.h"

namespace PilotSpecial {
	inline const char* serviceBlocker(ShipObject* ship) {
		if (std::abs(ship->getCurrentSpeed()) > 1.f)
			return "Moving";
		if (ship->getLastDamageReceivedMili() + 15000 > System::getMiliTime())
			return "Damage within the last 15 seconds";
		// A destroyed or despawned opponent can remain on the list across landing.
		auto defenders = ship->getDefenderList();
		for (int i = 0; i < defenders->size(); ++i) {
			ManagedReference<SceneObject*> enemy = defenders->get(i);
			if (enemy && enemy->getZone() == ship->getZone() &&
					(!enemy->isShipObject() || !enemy->asShipObject()->isDestroying()))
				return "In combat";
		}
		Vector<ManagedReference<ShipObject*>> ships;
		shipsAround(ship, 750.f, ships);
		for (int i = 0; i < ships.size(); ++i)
			if (ships.get(i)->isAggressiveTo(ship))
				return "Hostile ship within 750 m";
		return nullptr;
	}

	struct Estimate {
		float repair = 0;
		int ammo = 0;
		int price() const { return int(std::ceil(repair)) + 5 * ammo; }
	};

	// The quote and purchase use identical calculations under the ship lock.
	// Field crews can only bring systems and installed magazines up to 80%.
	inline Estimate service(ShipObject* ship, Kind kind, bool apply) {
		Estimate bill;
		auto delta = apply ? ship->getDeltaVector() : nullptr;
		if (kind != Kind::inspacereload) {
			float limit = 0.8f * ship->getChassisMaxHealth();
			if (ship->getChassisCurrentHealth() < limit) {
				bill.repair += limit - ship->getChassisCurrentHealth();
				if (apply)
					ship->setCurrentChassisHealth(limit, false, nullptr, delta);
			}
		}
		for (int i = 0; i < Components::SIZE; ++i) {
			if (!ship->isComponentInstalled(i))
				continue;
			if (kind != Kind::inspacereload) {
				float hp = ship->getMaxHitpointsMap()->get(i) * 0.8f;
				float armor = ship->getMaxArmorMap()->get(i) * 0.8f;
				if (hp > ship->getCurrentHitpointsMap()->get(i)) {
					bill.repair += hp - ship->getCurrentHitpointsMap()->get(i);
					if (apply)
						restorePart(ship, i, hp, delta);
				}
				if (armor > ship->getCurrentArmorMap()->get(i)) {
					bill.repair += armor - ship->getCurrentArmorMap()->get(i);
					if (apply)
						ship->setComponentArmor(i, armor, nullptr, DeltaMapCommands::SET, delta);
				}
			}
			if (kind != Kind::inspacerepair && i >= Components::WEAPON_START) {
				int capacity = ship->getMaxAmmoMap()->get(i);
				int rounds = capacity > 0 ? Math::max(1, int(capacity * 0.8f)) : 0;
				int current = ship->getCurrentAmmoMap()->get(i);
				if (rounds > current && current >= 0) {
					bill.ammo += rounds - current;
					if (apply)
						ship->setCurrentAmmo(i, rounds, nullptr, DeltaMapCommands::SET, delta);
				}
			}
		}
		if (apply) {
			ship->updateActualEngineValues(false, delta);
			if (delta)
				delta->sendMessages(ship);
		}
		return bill;
	}

	class ServiceTimeout : public Task {
		ManagedWeakReference<ShipObject*> shipRef;
	public:
		explicit ServiceTimeout(ShipObject* ship) { shipRef = ship; }
		void run() override {
			ManagedReference<ShipObject*> ship = shipRef.get();
			if (!ship)
				return;
			Locker lock(ship);
			if (ship->getPendingTask(PilotEffects::Quote) == this)
				ship->removePendingTask(PilotEffects::Quote);
		}
	};

	class ServiceReply : public SuiCallback {
		ManagedWeakReference<ShipObject*> customer;
		ManagedWeakReference<ShipAiAgent*> provider;
		Reference<Task*> ticket;
		Kind kind;
		Estimate quoted;
		String ability;
	public:
		ServiceReply(ZoneServer* server, ShipObject* ship, ShipAiAgent* agent, Task* task, Kind order,
					 Estimate price, const String& command)
			: SuiCallback(server), ticket(task), kind(order), quoted(price), ability(command) {
			customer = ship;
			provider = agent;
		}
		void run(CreatureObject* player, SuiBox*, uint32 button, Vector<UnicodeString>*) override {
			ManagedReference<ShipObject*> ship = customer.get();
			ManagedReference<ShipAiAgent*> agent = provider.get();
			if (!ship)
				return;
			Locker lock(ship, player);
			if (ship->getPendingTask(PilotEffects::Quote) != ticket) {
				player->sendSystemMessage("Service quote expired.");
				return;
			}
			ship->removePendingTask(PilotEffects::Quote);
			bool present = nearby(ship, agent, 500.f);
			if (agent) {
				Locker alock(agent, ship);
				agent->scheduleDespawn(1, true);
			}
			if (button != 0) {
				player->sendSystemMessage("Field service cancelled.");
				return;
			}
			auto ghost = player->getPlayerObject();
			if (!present || !ghost || !ghost->hasAbility(ability) || !atControls(player, ship) || serviceBlocker(ship)) {
				player->sendSystemMessage("Field service unavailable. No charge.");
				return;
			}
			Estimate current = service(ship, kind, false);
			int cost = current.price();
			if (cost <= 0 || current.repair != quoted.repair || current.ammo != quoted.ammo) {
				player->sendSystemMessage("Ship condition changed. Request another quote.");
				return;
			}
			if (player->getCashCredits() < cost) {
				player->sendSystemMessage("@error_message:insufficient_funds_cash");
				return;
			}
			TransactionLog trx(player, ship, TrxCode::SHIPPINGSYSTEM, cost, true);
			player->subtractCashCredits(cost);
			service(ship, kind, true);
			player->sendSystemMessage(String("Field service complete. Credits paid: ") + String::valueOf(cost));
		}
	};

	inline bool offer(CreatureObject* pilot, ShipObject* ship, Kind kind, const String& name) {
		if (ship->containsPendingTask(PilotEffects::Quote)) {
			pilot->sendSystemMessage("Finish your open field service quote first.");
			return false;
		}
		if (auto reason = serviceBlocker(ship)) {
			pilot->sendSystemMessage(String(reason) + ". Please stop in safe space for field service.");
			return false;
		}
		auto bill = service(ship, kind, false);
		if (bill.price() <= 0) {
			pilot->sendSystemMessage("No eligible field work below the 80% limit.");
			return false;
		}
		auto agent = summon(ship, "smuggler_freighterlight_tier1", 0, nullptr, true);
		if (!agent)
			return false;
		Reference<Task*> task = new ServiceTimeout(ship);
		ship->addPendingTask(PilotEffects::Quote, task, 30000);
		ManagedReference<SuiMessageBox*> box = new SuiMessageBox(pilot, SuiWindowType::NONE);
		box->setCallback(new ServiceReply(pilot->getZoneServer(), ship, agent, task, kind, bill, name));
		box->setPromptTitle("Mobile Starship Service");
		StringBuffer text;
		text << "Field limit 80%. Repair points: " << int(std::ceil(bill.repair)) << ". Rounds: " << bill.ammo
			 << ". Pay " << bill.price() << " cash credits? Stay stopped. Quote expires in 30 seconds.";
		box->setPromptText(text.toString());
		box->setCancelButton(true, "@no");
		box->setOkButton(true, "@yes");
		pilot->getPlayerObject()->addSuiBox(box);
		pilot->sendMessage(box->generateMessage());
		pilot->sendSystemMessage(String("Field service quote: ") + String::valueOf(bill.price()));
		return true;
	}
}
