/*
 * SimulatedMarketLedger.h
 *
 * Solo (GOALS.md goal 16, docs/economy/BAZAAR-LOOP.md): bookkeeping for the simulated bazaar.
 *
 * - SimulatedBuyerDailyState: the simulated buyer's per-UTC-day limits as one line of text. The AuctionManager keeps
 *   it in questdata (DirectorManager quest status SIMULATED_BUYER_STATE_KEY), which the periodic save writes with
 *   the credits it paid, so a restart no longer reopens the day's budget.
 * - formatEntry/append: one JSON line per credit source or sink in log/economy-ledger.jsonl (append only, never
 *   rotated): what the simulated buyer bought (credits created, item destroyed) and what players paid the system
 *   seller (credits destroyed).
 */

#ifndef SIMULATEDMARKETLEDGER_H_
#define SIMULATEDMARKETLEDGER_H_

#include "engine/engine.h"
#include "system/io/StringTokenizer.h"

#define SIMULATED_BUYER_STATE_KEY "solo:simulatedBuyerDaily"
#define SIMULATED_MARKET_LEDGER_FILE "log/economy-ledger.jsonl"

class SimulatedBuyerDailyState {
public:
	uint32 day = 0;
	uint32 spent = 0;
	uint32 weaponsArmorSpent = 0;
	uint32 componentsSpent = 0;
	uint32 consumablesSpent = 0;
	uint32 miscSpent = 0;
	uint32 reserveSpent = 0;

	VectorMap<uint64, uint32> accountSpent;
	VectorMap<uint64, uint32> templatePurchases;

	SimulatedBuyerDailyState() {
		accountSpent.setNoDuplicateInsertPlan();
		templatePurchases.setNoDuplicateInsertPlan();
	}

	// "v1 day spent weaponsArmor components consumables misc reserve nAccounts (id spent)* nTemplates (crc count)*"
	String encode() const {
		StringBuffer buf;

		buf << "v1 " << day << " " << spent << " " << weaponsArmorSpent << " " << componentsSpent << " "
			<< consumablesSpent << " " << miscSpent << " " << reserveSpent;

		buf << " " << accountSpent.size();

		for (int i = 0; i < accountSpent.size(); ++i)
			buf << " " << accountSpent.elementAt(i).getKey() << " " << accountSpent.elementAt(i).getValue();

		buf << " " << templatePurchases.size();

		for (int i = 0; i < templatePurchases.size(); ++i)
			buf << " " << templatePurchases.elementAt(i).getKey() << " " << templatePurchases.elementAt(i).getValue();

		return buf.toString();
	}

	// Returns false (and leaves this state untouched) for empty, unknown or damaged text.
	bool decode(const String& text) {
		if (!text.beginsWith("v1 "))
			return false;

		Vector<uint64> numbers;

		StringTokenizer tokenizer(text.subString(3));
		tokenizer.setDelimeter(" ");

		while (tokenizer.hasMoreTokens()) {
			String token;
			tokenizer.getStringToken(token);

			if (token.isEmpty())
				continue;

			if (token.length() > 19)
				return false;

			for (int i = 0; i < token.length(); ++i) {
				if (!Character::isDigit(token.charAt(i)))
					return false;
			}

			numbers.add(UnsignedLong::valueOf(token));
		}

		uint64 size = numbers.size();

		if (size < 8)
			return false;

		uint64 accounts = numbers.get(7);

		if (accounts > size || size < 9 + accounts * 2)
			return false;

		uint64 templates = numbers.get(8 + accounts * 2);

		if (templates > size || size != 9 + accounts * 2 + templates * 2)
			return false;

		day = numbers.get(0);
		spent = numbers.get(1);
		weaponsArmorSpent = numbers.get(2);
		componentsSpent = numbers.get(3);
		consumablesSpent = numbers.get(4);
		miscSpent = numbers.get(5);
		reserveSpent = numbers.get(6);

		accountSpent.removeAll();
		templatePurchases.removeAll();

		int pos = 8;

		for (uint64 i = 0; i < accounts; ++i, pos += 2)
			accountSpent.put(numbers.get(pos), numbers.get(pos + 1));

		pos++;

		for (uint64 i = 0; i < templates; ++i, pos += 2)
			templatePurchases.put(numbers.get(pos), numbers.get(pos + 1));

		return true;
	}
};

namespace SimulatedMarketLedger {
	inline String jsonEscape(const String& text) {
		StringBuffer buf;

		for (int i = 0; i < text.length(); ++i) {
			char c = text.charAt(i);

			if (c == '"' || c == '\\')
				buf << '\\' << c;
			else if ((unsigned char)c >= 0x20)
				buf << c;
		}

		return buf.toString();
	}

	/**
	 * flow: "buyer_purchase" (the simulated buyer paid a player: credits created, item destroyed) or
	 * "system_sale" (a player bought a system listing: credits destroyed, item handed to the player).
	 * character/account: the player paid or paying.
	 */
	inline String formatEntry(uint64 unixTime, const String& flow, int64 creditsCreated, int64 creditsDestroyed,
			uint64 characterID, uint64 accountID, uint64 objectID, uint64 templateCRC, const String& itemName,
			const String& itemFate, uint64 spentToday) {
		StringBuffer buf;

		buf << "{\"time\":" << unixTime
			<< ",\"flow\":\"" << jsonEscape(flow) << "\""
			<< ",\"creditsCreated\":" << creditsCreated
			<< ",\"creditsDestroyed\":" << creditsDestroyed
			<< ",\"character\":" << characterID
			<< ",\"account\":" << accountID
			<< ",\"object\":" << objectID
			<< ",\"templateCRC\":" << templateCRC
			<< ",\"item\":\"" << jsonEscape(itemName) << "\""
			<< ",\"itemFate\":\"" << jsonEscape(itemFate) << "\""
			<< ",\"buyerSpentToday\":" << spentToday
			<< "}";

		return buf.toString();
	}

	inline bool append(const String& line, const String& fileName = SIMULATED_MARKET_LEDGER_FILE) {
		static Mutex ledgerMutex;

		Locker locker(&ledgerMutex);

		try {
			File file(fileName);
			FileWriter writer(&file, true);

			writer.writeLine(line);
			writer.close();
		} catch (const Exception& e) {
			return false;
		}

		return true;
	}
}

#endif /* SIMULATEDMARKETLEDGER_H_ */
