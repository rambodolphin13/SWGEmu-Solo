/*
 * BankingManager.h
 *
 * Solo: banking v1 (GOALS.md goal 22, docs/banking/BANKING-V1.md).
 * Reads scripts/custom_scripts/banking/banking_config.lua and runs the Banking menu on bank terminals: account
 * tiers (fee, item storage, galaxy-wide storage, transfer fee), bank transfers and the account log.
 *
 * v1 creates no credits: tier fees and transfer surcharges are sinks; transfers move credits between players.
 * The account (tier, paid-until time, log) is saved on the character as screenplay data "SoloBank".
 */

#ifndef BANKINGMANAGER_H_
#define BANKINGMANAGER_H_

#include "engine/engine.h"
#include "server/zone/objects/player/sui/SuiBox.h"

namespace server {
namespace zone {
namespace objects {
namespace scene {
class SceneObject;
}
namespace creature {
class CreatureObject;
}
}
namespace packets {
namespace object {
class ObjectMenuResponse;
}
}
}
}

using namespace server::zone::objects::scene;
using namespace server::zone::objects::creature;
using namespace server::zone::packets::object;

class BankTier : public Object {
public:
	String key;
	String name;
	String description;
	int fee;
	int minBalance;
	int storage;
	bool globalStorage;
	float transferFee;
	float interest;
	int interestCap;

	BankTier() : fee(0), minBalance(0), storage(100), globalStorage(false), transferFee(5), interest(0), interestCap(0) {
	}
};

class BankingManager : public Singleton<BankingManager>, public Logger, public Object {
	Mutex loadMutex;
	bool loaded;
	int periodDays;
	bool interestEnabled;
	int maxTransfer;
	Vector<Reference<BankTier*> > tiers; // tiers[0] is Standard

public:
	enum {
		MENU_BANKING = 240,
		MENU_OVERVIEW = 241,
		MENU_TIER = 242,
		MENU_TRANSFER = 243,
		MENU_LOG = 244,
	};

	enum {
		SUI_PICK_TIER = 1,
		SUI_CONFIRM_TIER,
		SUI_TRANSFER_NAME,
		SUI_TRANSFER_AMOUNT,
		SUI_INFO
	};

	static const char* PLAYER_DATA_KEY;
	static const int MAXLOG = 30;

	BankingManager();

	void loadConfig();

	// Bank terminal menu (BankTerminalMenuComponent).
	void fillTerminalMenu(SceneObject* terminal, ObjectMenuResponse* menuResponse, CreatureObject* creature);
	// Returns 0 when the selection was a Banking one and is handled.
	int handleTerminalMenu(SceneObject* terminal, CreatureObject* creature, byte selectedID);

	void sendOverview(CreatureObject* creature, SceneObject* terminal);
	void sendLog(CreatureObject* creature, SceneObject* terminal);
	void promptTier(CreatureObject* creature, SceneObject* terminal);
	void confirmTier(CreatureObject* creature, SceneObject* terminal, int tierIndex);
	void changeTier(CreatureObject* creature, SceneObject* terminal, int tierIndex);
	void promptTransferName(CreatureObject* creature, SceneObject* terminal);
	void promptTransferAmount(CreatureObject* creature, SceneObject* terminal, const String& name);
	void confirmTransfer(CreatureObject* creature, SceneObject* terminal, const String& name, const String& amountText);

	// Charges the next period's fee when the paid time has run out, or drops the account to Standard. Called at
	// every bank terminal use. Needs the creature locked.
	void checkRenewal(CreatureObject* creature);

	// Offline decision 3: move a paid account's paid-until time on by the server downtime it hasn't absorbed yet.
	void pauseForDowntime(CreatureObject* creature);

	// Perks, read by the stock bank code.
	bool hasGlobalStorage(CreatureObject* creature);
	// Surcharge for a bank-to-bank transfer of amount credits (stock /tip bank: 5%, at least 1).
	int getTransferFee(CreatureObject* creature, int amount);

	// Account log on the character (newest last).
	void addLogEntry(CreatureObject* creature, const String& entry);

	static String formatCredits(int64 amount);

private:
	int getTierIndex(CreatureObject* creature);
	BankTier* getTier(CreatureObject* creature);
	BankTier* getTierAt(int index);
	uint64 getPaidUntil(CreatureObject* creature);
	void setAccount(CreatureObject* creature, int tierIndex, uint64 paidUntil);
	void applyStorage(CreatureObject* creature, BankTier* tier);
	void sendBox(CreatureObject* creature, SuiBox* box);
	String tierSummary(BankTier* tier);
};

#endif /* BANKINGMANAGER_H_ */
