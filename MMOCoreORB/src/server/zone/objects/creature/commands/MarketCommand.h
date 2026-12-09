/*
 * VendorInfoCommand.h
 *
 *  Created on: Apr 6, 2011
 *      Author: polonel
 */

#ifndef MARKETCOMMAND_H_
#define MARKETCOMMAND_H_

#include "engine/engine.h"
#include "server/zone/managers/auction/AuctionManager.h"
#include "server/zone/managers/auction/AuctionsMap.h"
#include "server/zone/objects/auction/AuctionItem.h"

class MarketCommand {
public:
	static int executeCommand(CreatureObject* creature, uint64 target, const UnicodeString& arguments) {
		if (!creature->isPlayerCreature())
			return 1;

		ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

		if (ghost == nullptr || ghost->getAdminLevel() < 15) {
			return 1;
		}

		ManagedReference<AuctionManager*> auctionManager = creature->getZoneServer()->getAuctionManager();
		//Parse the weather command.

		StringTokenizer tokenizer(arguments.toString());
		if (!tokenizer.hasMoreTokens()) {
			sendSyntax(creature);
			return 1;
		}

		String command;
		tokenizer.getStringToken(command);
		command = command.toLowerCase();

		if (command == "enable") {
			auctionManager->setMarketEnabled(true);
			creature->sendSystemMessage("Market Enabled");
		} else if (command == "disable") {
			auctionManager->setMarketEnabled(false);
			creature->sendSystemMessage("Market Disabled");
		} else if (command == "info") {
			auctionManager->displayInfo(creature);
		} else if (command == "sell") {
			testSell(creature, auctionManager, tokenizer);
		} else if (command == "buysystem") {
			testBuySystem(creature, auctionManager);
		}

		return 0;
	}

	static void sendSyntax(CreatureObject* player) {
		if (player != nullptr)
			player->sendSystemMessage("Syntax: /server market [enable/disable/info/sell <itemOid> <price> [ageHours]/buysystem]");
	}

	// Solo test tool (goal 16): list an item from the GM's inventory as an instant sale on the first registered
	// bazaar terminal, through the normal addSaleItem path, and optionally backdate the listing so the simulated
	// buyer's hourly pass treats it as ageHours old (it skips listings younger than 2 hours).
	static void testSell(CreatureObject* creature, AuctionManager* auctionManager, StringTokenizer& tokenizer) {
		if (!tokenizer.hasMoreTokens()) {
			sendSyntax(creature);
			return;
		}

		uint64 objectID = tokenizer.getUnsignedLongToken();
		int price = tokenizer.hasMoreTokens() ? tokenizer.getIntToken() : 0;
		int ageHours = tokenizer.hasMoreTokens() ? tokenizer.getIntToken() : 0;

		if (price <= 0 || ageHours < 0 || ageHours > 24 * 30) {
			sendSyntax(creature);
			return;
		}

		if (auctionManager->getRegisteredBazaarTerminalCount() <= 0) {
			creature->sendSystemMessage("market sell: no bazaar terminal registered");
			return;
		}

		ManagedReference<SceneObject*> bazaar =
			creature->getZoneServer()->getObject(auctionManager->getRegisteredBazaarTerminalObjectID(0));

		if (bazaar == nullptr) {
			creature->sendSystemMessage("market sell: bazaar terminal not found");
			return;
		}

		auctionManager->addSaleItem(creature, objectID, bazaar, "Solo market test", price, AuctionManager::COMMODITYEXPIREPERIOD, false, false);

		ManagedReference<AuctionItem*> item = auctionManager->getAuctionMap()->getItem(objectID);

		if (item == nullptr || item->getOwnerID() != creature->getObjectID() || item->getStatus() != AuctionItem::FORSALE) {
			creature->sendSystemMessage("market sell: listing failed for " + String::valueOf(objectID));
			return;
		}

		Locker locker(item);

		if (ageHours > 0)
			item->setListingCreatedTime(static_cast<uint32>(time(nullptr)) - ageHours * 3600);

		creature->sendSystemMessage("market sell: listed " + String::valueOf(objectID) + " for " + String::valueOf(price)
			+ " on bazaar " + String::valueOf(bazaar->getObjectID()) + ", listing age " + String::valueOf(ageHours) + " h");
	}

	// Solo test tool (goal 16): buy the cheapest system (simulated seller) listing through the normal buyItem path.
	static void testBuySystem(CreatureObject* creature, AuctionManager* auctionManager) {
		TerminalListVector terminals = auctionManager->getAuctionMap()->getBazaarTerminalData("", "", nullptr);

		ManagedReference<AuctionItem*> cheapest = nullptr;

		for (int i = 0; i < terminals.size(); ++i) {
			Reference<TerminalItemList*>& terminalList = terminals.get(i);

			if (terminalList == nullptr || terminalList->size() == 0)
				continue;

			Reference<TerminalItemList*> list = new TerminalItemList(*terminalList);

			for (int j = 0; j < list->size(); ++j) {
				ManagedReference<AuctionItem*> item = list->get(j);

				if (item == nullptr || !item->isSystemGenerated() || item->isAuction() || item->getStatus() != AuctionItem::FORSALE)
					continue;

				if (cheapest == nullptr || item->getPrice() < cheapest->getPrice())
					cheapest = item;
			}
		}

		if (cheapest == nullptr) {
			creature->sendSystemMessage("market buysystem: no system listing for sale");
			return;
		}

		uint64 objectID = cheapest->getAuctionedItemObjectID();
		int price = cheapest->getPrice();

		auctionManager->buyItem(creature, objectID, price, price);

		bool sold = cheapest->getStatus() == AuctionItem::SOLD && cheapest->getBuyerID() == creature->getObjectID();

		creature->sendSystemMessage("market buysystem: " + String(sold ? "bought " : "failed to buy ") + String::valueOf(objectID)
			+ " for " + String::valueOf(price));
	}

};

#endif /* MARKETCOMMAND_H_ */
