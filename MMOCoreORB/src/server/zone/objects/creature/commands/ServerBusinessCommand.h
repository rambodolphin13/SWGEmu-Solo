/*
 * ServerBusinessCommand.h
 *
 * Solo: GM tools for businesses (GOALS.md goal 5, docs/businesses/BUSINESS-V2.md). Admin level 15.
 *
 *   /server business list                         every registered business: id, name, type, tier, treasury, debt
 *   /server business pass [oid]                   run the operations pass now (all, or one business)
 *   /server business simulate <oid> <upH> [downH] one pass as if <upH> hours ran and <downH> hours were down
 *   /server business counter <oid> <key> <n>      add n to a milestone counter (tests)
 *   /server business register <oid>               add a business to the operations registry
 *   /server business info <oid>                   the business's clock and accounting fields
 *   /server business upgrade <oid> <track> <level> set an upgrade track's level (tests; no cost, no build)
 *   /server business place <oid>                  put the terminal down where the GM stands, in that cell (tests: the
 *                                                 test client can't pass the stock drop check, transferItemMisc)
 *   /server business fill <harvester oid> [units]  put units (default 1,000) of an in-shift resource the harvester can
 *                                                 take into its hopper (tests: GM-made harvesters produce nothing)
 *   /server business produce <factory oid> <n> [crc] call the factory production hook n times for item template crc
 *                                                 (tests: the test client can't craft a schematic to run a factory)
 *
 * <oid> may be "target" for the looked-at Business Terminal.
 */

#ifndef SERVERBUSINESSCOMMAND_H_
#define SERVERBUSINESSCOMMAND_H_

#include "engine/engine.h"
#include "server/zone/objects/tangible/business/BusinessManager.h"
#include "server/zone/objects/tangible/business/BusinessDataComponent.h"
#include "server/zone/managers/objectcontroller/ObjectController.h"
#include "server/zone/managers/resource/ResourceManager.h"
#include "server/zone/objects/installation/InstallationObject.h"
#include "server/zone/objects/resource/ResourceSpawn.h"
#include "server/zone/objects/resource/ResourceContainer.h"
#include "server/zone/Zone.h"

class ServerBusinessCommand {
public:
	static int executeCommand(CreatureObject* creature, uint64 target, const UnicodeString& arguments) {
		if (!creature->isPlayerCreature())
			return 1;

		ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

		if (ghost == nullptr || ghost->getAdminLevel() < 15)
			return 1;

		StringTokenizer tokenizer(arguments.toString());

		if (!tokenizer.hasMoreTokens()) {
			sendSyntax(creature);
			return 1;
		}

		String command;
		tokenizer.getStringToken(command);
		command = command.toLowerCase();

		BusinessManager* manager = BusinessManager::instance();
		ZoneServer* zoneServer = creature->getZoneServer();

		if (command == "list") {
			Vector<uint64> ids = manager->getRegistry();
			creature->sendSystemMessage("business list: " + String::valueOf(ids.size()) + " registered");

			for (int i = 0; i < ids.size(); ++i) {
				ManagedReference<SceneObject*> terminal = zoneServer->getObject(ids.get(i));
				BusinessDataComponent* data = BusinessManager::getBusinessData(terminal);

				if (data == nullptr) {
					creature->sendSystemMessage("business " + String::valueOf(ids.get(i)) + " missing");
					continue;
				}

				creature->sendSystemMessage("business " + String::valueOf(ids.get(i)) + " name=" + data->getBusinessName() + " type=" + data->getTypeKey() +
					" tier=" + String::valueOf(data->getTier()) + " treasury=" + String::valueOf(data->getTreasury()) + " debt=" + String::valueOf(data->getUpkeepDebt()));
			}

			return 0;
		}

		if (command == "pass" && !tokenizer.hasMoreTokens()) {
			// In its own task: the pass locks every business terminal, and we hold the GM's lock here.
			Core::getTaskManager()->executeTask([] () {
				BusinessManager::instance()->runAllPasses();
			}, "BusinessGmPassAll");
			creature->sendSystemMessage("business pass: started for all registered businesses");
			return 0;
		}

		if (command == "fill")
			return fillHarvester(creature, target, tokenizer);

		if (command == "produce") {
			uint64 factoryID = tokenizer.hasMoreTokens() ? tokenizer.getUnsignedLongToken() : 0;
			int count = tokenizer.hasMoreTokens() ? tokenizer.getIntToken() : 0;
			uint32 crc = tokenizer.hasMoreTokens() ? (uint32)tokenizer.getUnsignedLongToken() : 1;
			ManagedReference<SceneObject*> factory = factoryID != 0 ? zoneServer->getObject(factoryID) : nullptr;

			if (factory == nullptr || !factory->isFactory() || count <= 0 || count > 100000) {
				creature->sendSystemMessage("business produce: give a factory id and 1-100000 items");
				return 1;
			}

			// The same call FactoryObjectImplementation::createNewObject makes after each item (it counts in a task),
			// with the factory's current owner, as the factory passes it.
			uint64 factoryOwner = factory->isStructureObject() ? factory.castTo<StructureObject*>()->getOwnerObjectID() : 0;

			for (int i = 0; i < count; ++i)
				BusinessManager::recordProduction(factoryID, crc, factoryOwner);

			creature->sendSystemMessage("business produce " + String::valueOf(count) + " items of " + String::valueOf(crc) + " from factory " +
				String::valueOf(factoryID) + " (works for business " + String::valueOf(manager->getFactoryOwner(factoryID)) + ")");
			return 0;
		}

		ManagedReference<SceneObject*> terminal = readTerminal(creature, target, tokenizer);

		if (terminal == nullptr) {
			creature->sendSystemMessage("business: no Business Terminal with that id");
			return 1;
		}

		if (command == "pass") {
			ManagedReference<CreatureObject*> gm = creature;

			// Own task: runPass locks the terminal, and we hold the GM's lock here.
			Core::getTaskManager()->executeTask([gm, terminal] () {
				BusinessPassResult result = BusinessManager::instance()->runPass(terminal);
				gm->sendSystemMessage("business pass " + String::valueOf(terminal->getObjectID()) + ": " + result.toString());
			}, "BusinessGmPass");
		} else if (command == "simulate") {
			float up = tokenizer.hasMoreTokens() ? tokenizer.getFloatToken() : 0;
			float down = tokenizer.hasMoreTokens() ? tokenizer.getFloatToken() : 0;

			if (up <= 0 && down <= 0) {
				sendSyntax(creature);
				return 1;
			}

			ManagedReference<CreatureObject*> gm = creature;

			Core::getTaskManager()->executeTask([gm, terminal, up, down] () {
				BusinessPassResult result = BusinessManager::instance()->runPass(terminal, up, down);
				gm->sendSystemMessage("business simulate " + String::valueOf(terminal->getObjectID()) + ": " + result.toString());
			}, "BusinessGmSimulate");
		} else if (command == "counter") {
			String key;

			if (!tokenizer.hasMoreTokens()) {
				sendSyntax(creature);
				return 1;
			}

			tokenizer.getStringToken(key);
			uint64 amount = tokenizer.hasMoreTokens() ? tokenizer.getLongToken() : 0;

			Locker locker(terminal, creature);
			BusinessDataComponent* data = BusinessManager::getBusinessData(terminal);

			if (data != nullptr)
				data->addToCounter(key, amount);

			creature->sendSystemMessage("business counter " + key + "=" + String::valueOf(data != nullptr ? data->getCounter(key) : 0));
		} else if (command == "upgrade") {
			String track;

			if (!tokenizer.hasMoreTokens()) {
				sendSyntax(creature);
				return 1;
			}

			tokenizer.getStringToken(track);
			int level = tokenizer.hasMoreTokens() ? tokenizer.getIntToken() : 0;

			if (manager->getUpgradeTrack(track) == nullptr) {
				creature->sendSystemMessage("business upgrade: no track " + track);
				return 1;
			}

			Locker locker(terminal, creature);
			BusinessDataComponent* data = BusinessManager::getBusinessData(terminal);

			if (data != nullptr) {
				data->setUpgradeLevel(track, level);
				creature->sendSystemMessage("business upgrade " + track + "=" + String::valueOf(data->getUpgradeLevel(track)));
			}
		} else if (command == "place") {
			ManagedReference<SceneObject*> cell = creature->getParent().get();

			if (cell == nullptr || !cell->isCellObject()) {
				creature->sendSystemMessage("business place: stand inside a building first (server parent: " +
					String::valueOf(cell != nullptr ? cell->getObjectID() : 0) + ")");
				return 1;
			}

			Locker locker(terminal, creature);
			terminal->initializePosition(creature->getPositionX(), creature->getPositionZ(), creature->getPositionY());

			if (!zoneServer->getObjectController()->transferObject(terminal, cell, -1, true)) {
				creature->sendSystemMessage("business place: the transfer failed");
				return 1;
			}

			creature->sendSystemMessage("business placed " + String::valueOf(terminal->getObjectID()) + " in cell " + String::valueOf(cell->getObjectID()));
		} else if (command == "register") {
			manager->registerBusiness(terminal->getObjectID());
			creature->sendSystemMessage("business registered " + String::valueOf(terminal->getObjectID()));
		} else if (command == "unregister") {
			// Test tool (SWG-125): the registry-only drop a failed pass makes; the business stays known and the next
			// startup puts it back.
			manager->unregisterBusiness(terminal->getObjectID());
			creature->sendSystemMessage("business unregistered " + String::valueOf(terminal->getObjectID()) + " (still known)");
		} else if (command == "info") {
			Locker locker(terminal, creature);
			BusinessDataComponent* data = BusinessManager::getBusinessData(terminal);

			if (data != nullptr) {
				creature->sendSystemMessage("business info " + String::valueOf(terminal->getObjectID()) + " type=" + data->getTypeKey() + " tier=" +
					String::valueOf(data->getTier()) + " treasury=" + String::valueOf(data->getTreasury()) + " debt=" + String::valueOf(data->getUpkeepDebt()) +
					" lastOperated=" + String::valueOf(data->getLastOperatedAt()) + " boot=" + String::valueOf(manager->getBootTime()) +
					" earned=" + String::valueOf(data->getCreditsEarned()) + " upkeepPaid=" + String::valueOf(data->getCreditsUpkeep()) +
					" patrons=" + String::valueOf(data->getCounter("patrons_served")) + " wagered=" + String::valueOf(data->getCounter("credits_wagered")) +
					" today=" + String::valueOf(data->getIncomeToday(time(0) / 86400)) +
					" build=" + data->getBuildTrack() + ":" + String::valueOf(data->getBuildLevel()) + ":" + String::valueOf(data->getBuildSecondsLeft()));

				// Shared features (2026-12-17 night).
				BusinessType* type = manager->getType(data->getTypeKey());
				String detail;
				float bonus = manager->getBonus(terminal, type, data, &detail);
				creature->sendSystemMessage("business features " + String::valueOf(terminal->getObjectID()) + " links=" + String::valueOf(data->getLinkedBusinesses().size()) +
					" partners=" + String::valueOf(data->getPartners().size()) + " guild=" + String::valueOf(data->getGuildID()) +
					" staff=" + String::valueOf(data->getTotalStaff()) + " staffPresent=" + String::valueOf(manager->countStaffPresent(terminal->getObjectID())) + " landmark=" + (data->getLandmarkKey().isEmpty() ? String("none") : data->getLandmarkKey()) +
					" bonus=" + String::valueOf((int)(bonus * 100 + 0.5f)) + " (" + detail + ") extraUpkeep=" + String::valueOf(manager->getExtraUpkeep(type, data)) +
					" supplyBought=" + String::valueOf(data->getLifetime("supply_bought")) + " supplySold=" + String::valueOf(data->getLifetime("units_supplied")) +
					" cityTax=" + String::valueOf(data->getLifetime("city_tax_paid")));
			}
		} else if (command == "tier") {
			int tier = tokenizer.hasMoreTokens() ? tokenizer.getIntToken() : 0;

			if (tier < 1 || tier > BusinessDataComponent::MAXTIER) {
				sendSyntax(creature);
				return 1;
			}

			Locker locker(terminal, creature);
			BusinessDataComponent* data = BusinessManager::getBusinessData(terminal);

			if (data != nullptr) {
				data->setTier(tier);
				manager->snapshot(terminal, data);
				creature->sendSystemMessage("business tier " + String::valueOf(terminal->getObjectID()) + "=" + String::valueOf(data->getTier()));
			}
		} else {
			sendSyntax(creature);
			return 1;
		}

		return 0;
	}

	static int fillHarvester(CreatureObject* creature, uint64 target, StringTokenizer& tokenizer) {
		uint64 oid = target;

		if (tokenizer.hasMoreTokens()) {
			String token;
			tokenizer.getStringToken(token);

			if (token != "target")
				oid = UnsignedLong::valueOf(token);
		}

		int units = tokenizer.hasMoreTokens() ? tokenizer.getIntToken() : 1000;
		ZoneServer* zoneServer = creature->getZoneServer();
		ManagedReference<SceneObject*> obj = oid != 0 ? zoneServer->getObject(oid) : nullptr;

		if (obj == nullptr || !obj->isInstallationObject() || units <= 0 || obj->getZone() == nullptr) {
			creature->sendSystemMessage("business fill: no harvester with that id in the world (or units <= 0)");
			return 1;
		}

		ManagedReference<InstallationObject*> harvester = cast<InstallationObject*>(obj.get());

		Vector<ManagedReference<ResourceSpawn*> > spawns;
		zoneServer->getResourceManager()->getResourceListByType(spawns, harvester->getInstallationType(), harvester->getZone()->getZoneName());

		ManagedReference<ResourceSpawn*> spawn = nullptr;

		for (int i = 0; i < spawns.size() && spawn == nullptr; ++i) {
			if (spawns.get(i) != nullptr && spawns.get(i)->inShift())
				spawn = spawns.get(i);
		}

		if (spawn == nullptr) {
			creature->sendSystemMessage("business fill: no resource in shift that this harvester can take");
			return 1;
		}

		Locker locker(harvester, creature);
		harvester->changeActiveResourceID(spawn->getObjectID());

		ManagedReference<ResourceContainer*> container = harvester->getContainerFromHopper(spawn);

		if (container == nullptr) {
			creature->sendSystemMessage("business fill: the harvester has no hopper slot for " + spawn->getName());
			return 1;
		}

		harvester->updateResourceContainerQuantity(container, container->getQuantity() + units, true);

		// Same wording as the depot scenario's planned terminal hook (DevKit scenarios/business/depot-harvest.json).
		StringBuffer msg;
		msg << "GM: put " << String::valueOf(units) << " units of " << spawn->getName() << " in 1 harvester";
		creature->sendSystemMessage(msg.toString());
		return 0;
	}

	static ManagedReference<SceneObject*> readTerminal(CreatureObject* creature, uint64 target, StringTokenizer& tokenizer) {
		uint64 oid = target;

		if (tokenizer.hasMoreTokens()) {
			String token;
			tokenizer.getStringToken(token);

			if (token != "target")
				oid = UnsignedLong::valueOf(token);
		}

		if (oid == 0)
			return nullptr;

		ManagedReference<SceneObject*> obj = creature->getZoneServer()->getObject(oid);

		if (BusinessManager::getBusinessData(obj) == nullptr)
			return nullptr;

		return obj;
	}

	static void sendSyntax(CreatureObject* player) {
		if (player != nullptr)
			player->sendSystemMessage("Syntax: /server business [list | pass [oid] | simulate <oid> <upHours> [downHours] | counter <oid> <key> <n> | register <oid> | info <oid> | tier <oid> <1-5> | upgrade <oid> <track> <level> | place <oid> | fill <harvester oid> [units] | produce <factory oid> <n> [crc]]");
	}
};

#endif /* SERVERBUSINESSCOMMAND_H_ */
