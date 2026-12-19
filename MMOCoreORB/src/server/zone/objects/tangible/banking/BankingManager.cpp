/*
 * BankingManager.cpp
 *
 * Solo: banking v1 (GOALS.md goal 22, docs/banking/BANKING-V1.md).
 */

#include "BankingManager.h"
#include "BankingSuiCallback.h"

#include "server/zone/ZoneServer.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/player/PlayerObject.h"
#include "server/zone/managers/player/PlayerManager.h"
#include "server/zone/objects/player/sui/listbox/SuiListBox.h"
#include "server/zone/objects/player/sui/inputbox/SuiInputBox.h"
#include "server/zone/objects/player/sui/messagebox/SuiMessageBox.h"
#include "server/zone/objects/player/sui/SuiWindowType.h"
#include "server/zone/objects/player/sui/callbacks/TipCommandSuiCallback.h"
#include "server/zone/objects/transaction/TransactionLog.h"
#include "server/zone/packets/object/ObjectMenuResponse.h"
#include "conf/ConfigManager.h"
#include "server/zone/managers/offline/DowntimeClock.h"
#include "server/zone/managers/offline/DowntimeMath.h"

const char* BankingManager::PLAYER_DATA_KEY = "SoloBank";

BankingManager::BankingManager() : Logger("BankingManager") {
	loaded = false;
	periodDays = 30;
	interestEnabled = false;
	maxTransfer = 10000000;
}

// ---------------------------------------------------------------- config

void BankingManager::loadConfig() {
	Locker guard(&loadMutex);

	if (loaded)
		return;

	loaded = true;

	Lua* lua = new Lua();
	lua->init();

	if (!lua->runFile("scripts/custom_scripts/banking/banking_config.lua")) {
		error("could not read scripts/custom_scripts/banking/banking_config.lua; only the Standard account");
	} else {
		LuaObject config = lua->getGlobalObject("BankingConfig");

		if (config.isValidTable()) {
			periodDays = config.getIntField("periodDays", 30);
			interestEnabled = config.getBooleanField("interestEnabled", false);
			maxTransfer = config.getIntField("maxTransfer", 10000000);
		}

		config.pop();

		LuaObject list = lua->getGlobalObject("BankingTiers");

		if (list.isValidTable()) {
			for (int i = 1; i <= list.getTableSize(); ++i) {
				LuaObject entry = list.getObjectAt(i);

				if (entry.isValidTable()) {
					Reference<BankTier*> tier = new BankTier();
					tier->key = entry.getStringField("key");
					tier->name = entry.getStringField("name");
					tier->description = entry.getStringField("description");
					tier->fee = entry.getIntField("fee", 0);
					tier->minBalance = entry.getIntField("minBalance", 0);
					tier->storage = entry.getIntField("storage", 100);
					tier->globalStorage = entry.getBooleanField("globalStorage", false);
					tier->transferFee = entry.getFloatField("transferFee", 5);
					tier->interest = entry.getFloatField("interest", 0);
					tier->interestCap = entry.getIntField("interestCap", 0);

					if (!tier->key.isEmpty())
						tiers.add(tier);
				}

				entry.pop();
			}
		}

		list.pop();
	}

	delete lua;

	if (periodDays < 1)
		periodDays = 1;

	// There is always a free Standard account at index 0.
	if (tiers.size() == 0 || tiers.get(0)->fee != 0) {
		Reference<BankTier*> standard = new BankTier();
		standard->key = "standard";
		standard->name = "Standard";
		standard->description = "What the bank has always offered.";
		tiers.add(0, standard);
	}

	info(true) << "Loaded " << tiers.size() << " bank account tiers, " << periodDays << " days per fee, interest " << (interestEnabled ? "on" : "off") << ".";
}

BankTier* BankingManager::getTierAt(int index) {
	loadConfig();

	if (index < 0 || index >= tiers.size())
		return tiers.get(0);

	return tiers.get(index);
}

// ---------------------------------------------------------------- account on the character

int BankingManager::getTierIndex(CreatureObject* creature) {
	loadConfig();

	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

	if (ghost == nullptr)
		return 0;

	String key = ghost->getScreenPlayData(PLAYER_DATA_KEY, "tier");

	for (int i = 0; i < tiers.size(); ++i) {
		if (tiers.get(i)->key == key)
			return i;
	}

	return 0;
}

BankTier* BankingManager::getTier(CreatureObject* creature) {
	return getTierAt(getTierIndex(creature));
}

uint64 BankingManager::getPaidUntil(CreatureObject* creature) {
	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

	if (ghost == nullptr)
		return 0;

	String text = ghost->getScreenPlayData(PLAYER_DATA_KEY, "paidUntil");

	if (text.isEmpty())
		return 0;

	try {
		return UnsignedLong::valueOf(text);
	} catch (...) {
		return 0;
	}
}

void BankingManager::setAccount(CreatureObject* creature, int tierIndex, uint64 paidUntil) {
	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

	if (ghost == nullptr)
		return;

	BankTier* tier = getTierAt(tierIndex);

	ghost->setScreenPlayData(PLAYER_DATA_KEY, "tier", tier->key);
	ghost->setScreenPlayData(PLAYER_DATA_KEY, "paidUntil", String::valueOf(paidUntil));

	// A new period starts now: stops before it never extend it (offline decision 3).
	if (DowntimeClock::instance()->isTracking())
		ghost->setScreenPlayData(PLAYER_DATA_KEY, "downtimeAbsorbed", String::valueOf(DowntimeClock::instance()->getTotalDowntime()));

	applyStorage(creature, tier);
}

void BankingManager::applyStorage(CreatureObject* creature, BankTier* tier) {
	SceneObject* bank = creature->getSlottedObject("bank");

	if (bank == nullptr || tier == nullptr)
		return;

	if ((int)bank->getContainerVolumeLimit() != tier->storage)
		bank->setContainerVolumeLimit(tier->storage);
}

void BankingManager::addLogEntry(CreatureObject* creature, const String& entry) {
	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

	if (ghost == nullptr)
		return;

	Vector<String> lines;
	String text = ghost->getScreenPlayData(PLAYER_DATA_KEY, "log");
	StringTokenizer tokenizer(text);
	tokenizer.setDelimeter("|");

	while (tokenizer.hasMoreTokens()) {
		String token;
		tokenizer.getStringToken(token);

		if (!token.isEmpty())
			lines.add(token);
	}

	Time now;
	String stamp = now.getFormattedTime("%Y-%m-%d %H:%M");
	// '|' separates the saved entries.
	StringBuffer clean;

	for (int i = 0; i < entry.length(); ++i) {
		char c = entry.charAt(i);
		clean << (c == '|' ? '/' : c);
	}

	lines.add(stamp + "  " + clean.toString());

	while (lines.size() > MAXLOG)
		lines.remove(0);

	StringBuffer out;

	for (int i = 0; i < lines.size(); ++i) {
		if (i > 0)
			out << "|";

		out << lines.get(i);
	}

	ghost->setScreenPlayData(PLAYER_DATA_KEY, "log", out.toString());
}

String BankingManager::formatCredits(int64 amount) {
	bool negative = amount < 0;
	uint64 value = negative ? -amount : amount;

	String digits = String::valueOf(value);
	StringBuffer out;

	int len = digits.length();

	for (int i = 0; i < len; ++i) {
		if (i > 0 && (len - i) % 3 == 0)
			out << ",";

		out << digits.charAt(i);
	}

	return (negative ? "-" : "") + out.toString();
}

// ---------------------------------------------------------------- renewal and perks

// Offline time (goal 11 decision 3, owner 2026-12-18): paid days pause while the server is stopped. The account keeps
// how much of the downtime clock's total it has absorbed; at each check its paid-until time moves on by the rest.
// Known gap (SWG-141): the whole unabsorbed stop is added even if the paid time had already run out before the stop
// began (expired, but no terminal used since), which can give free days. Fix needs the stop's start from the clock.
void BankingManager::pauseForDowntime(CreatureObject* creature) {
	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();
	DowntimeClock* clock = DowntimeClock::instance();

	if (ghost == nullptr || !clock->isTracking())
		return;

	uint64 total = clock->getTotalDowntime();
	String text = ghost->getScreenPlayData(PLAYER_DATA_KEY, "downtimeAbsorbed");
	uint64 applied = DowntimeMath::UNSYNCED;

	if (!text.isEmpty()) {
		try {
			applied = UnsignedLong::valueOf(text);
		} catch (...) {
			applied = DowntimeMath::UNSYNCED;
		}
	}

	DowntimeMath::Pause pause = DowntimeMath::pauseFor(applied, total);
	uint64 paidUntil = getPaidUntil(creature);

	if (pause.seconds > 0 && paidUntil > 0) {
		ghost->setScreenPlayData(PLAYER_DATA_KEY, "paidUntil", String::valueOf(paidUntil + pause.seconds));

		if (pause.seconds >= 60)
			addLogEntry(creature, "Server was down " + String::valueOf(pause.seconds / 3600) + " h " + String::valueOf((pause.seconds % 3600) / 60) + " min: your paid days were paused");
	}

	if (pause.applied != applied)
		ghost->setScreenPlayData(PLAYER_DATA_KEY, "downtimeAbsorbed", String::valueOf(pause.applied));
}

void BankingManager::checkRenewal(CreatureObject* creature) {
	loadConfig();

	int index = getTierIndex(creature);
	BankTier* tier = getTierAt(index);

	// Keep the bank's storage in step with the tier (also covers a changed config).
	applyStorage(creature, tier);

	if (index == 0 || tier->fee <= 0)
		return;

	pauseForDowntime(creature);

	uint64 now = time(nullptr);

	if (getPaidUntil(creature) > now)
		return;

	// Time ran out: one fee for the next period from now, no back-charges for time away.
	if (creature->getBankCredits() >= tier->fee) {
		TransactionLog trx(creature, TrxCode::BANK, tier->fee, false);
		trx.addState("banking", "tierRenewal");
		trx.addState("bankTier", tier->key);

		creature->subtractBankCredits(tier->fee);
		setAccount(creature, index, now + (uint64)periodDays * 86400);

		addLogEntry(creature, tier->name + " account renewed for " + String::valueOf(periodDays) + " days: -" + formatCredits(tier->fee));
		creature->sendSystemMessage("Your " + tier->name + " account was renewed for " + String::valueOf(periodDays) + " days: " + formatCredits(tier->fee) + " credits from your bank.");
	} else {
		setAccount(creature, 0, 0);

		addLogEntry(creature, tier->name + " account lapsed (the bank couldn't pay " + formatCredits(tier->fee) + "); now Standard");
		creature->sendSystemMessage("Your " + tier->name + " account lapsed: your bank couldn't pay the " + formatCredits(tier->fee) + " credit fee. It is a Standard account again.");
	}
}

bool BankingManager::hasGlobalStorage(CreatureObject* creature) {
	return creature != nullptr && getTier(creature)->globalStorage;
}

int BankingManager::getTransferFee(CreatureObject* creature, int amount) {
	if (creature == nullptr || amount <= 0)
		return 0;

	float percent = getTier(creature)->transferFee;

	if (percent <= 0)
		return 0;

	int fee = (int)round(amount * percent / 100.f);

	return fee < 1 ? 1 : fee;
}

// ---------------------------------------------------------------- menu

void BankingManager::fillTerminalMenu(SceneObject* terminal, ObjectMenuResponse* menuResponse, CreatureObject* creature) {
	if (creature == nullptr || !creature->isPlayerCreature())
		return;

	menuResponse->addRadialMenuItem(MENU_BANKING, 3, "Banking");
	menuResponse->addRadialMenuItemToRadialID(MENU_BANKING, MENU_OVERVIEW, 3, "Account overview");
	menuResponse->addRadialMenuItemToRadialID(MENU_BANKING, MENU_TIER, 3, "Account tier");
	menuResponse->addRadialMenuItemToRadialID(MENU_BANKING, MENU_TRANSFER, 3, "Transfer credits");
	menuResponse->addRadialMenuItemToRadialID(MENU_BANKING, MENU_LOG, 3, "Account log");
}

int BankingManager::handleTerminalMenu(SceneObject* terminal, CreatureObject* creature, byte selectedID) {
	if (selectedID < MENU_BANKING || selectedID > MENU_LOG)
		return 1;

	if (creature == nullptr || !creature->isPlayerCreature())
		return 0;

	checkRenewal(creature);

	switch (selectedID) {
	case MENU_BANKING:
	case MENU_OVERVIEW:
		sendOverview(creature, terminal);
		break;
	case MENU_TIER:
		promptTier(creature, terminal);
		break;
	case MENU_TRANSFER:
		promptTransferName(creature, terminal);
		break;
	case MENU_LOG:
		sendLog(creature, terminal);
		break;
	default:
		break;
	}

	return 0;
}

void BankingManager::sendBox(CreatureObject* creature, SuiBox* box) {
	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

	if (ghost == nullptr)
		return;

	ghost->closeSuiWindowType(SuiWindowType::BANKING_TERMINAL);
	ghost->addSuiBox(box);
	creature->sendMessage(box->generateMessage());
}

String BankingManager::tierSummary(BankTier* tier) {
	StringBuffer text;

	if (tier->fee > 0)
		text << formatCredits(tier->fee) << " credits per " << periodDays << " days";
	else
		text << "free";

	text << "; " << tier->storage << " item slots";

	if (tier->globalStorage)
		text << " at any bank on any planet";

	if (tier->transferFee > 0)
		text << "; transfer fee " << String::valueOf(tier->transferFee) << "%";
	else
		text << "; free transfers";

	if (interestEnabled && tier->interest > 0)
		text << "; interest " << String::valueOf(tier->interest) << "% a week on up to " << formatCredits(tier->interestCap);

	if (tier->minBalance > 0)
		text << "; needs " << formatCredits(tier->minBalance) << " in the bank to open";

	return text.toString();
}

void BankingManager::sendOverview(CreatureObject* creature, SceneObject* terminal) {
	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

	if (ghost == nullptr)
		return;

	BankTier* tier = getTier(creature);
	SceneObject* bank = creature->getSlottedObject("bank");

	StringBuffer text;
	text << "InterGalactic Banking Clan\n\n";
	text << "Account: " << tier->name << "\n";

	if (tier->fee > 0) {
		uint64 now = time(nullptr);
		uint64 paidUntil = getPaidUntil(creature);
		int64 days = paidUntil > now ? (int64)((paidUntil - now + 86399) / 86400) : 0;

		text << "Paid for " << days << " more day" << (days == 1 ? "" : "s") << "; then " << formatCredits(tier->fee) << " credits from your bank for the next " << periodDays << " days.\n";
	}

	text << "\nBank: " << formatCredits(creature->getBankCredits()) << " credits\n";
	text << "Cash: " << formatCredits(creature->getCashCredits()) << " credits\n";

	String home = ghost->getBankLocation();

	text << "\nItem storage: ";

	if (bank != nullptr)
		text << bank->getContainerObjectsSize() << " / " << bank->getContainerVolumeLimit() << " slots";

	if (home.isEmpty())
		text << "\n  You haven't joined a bank yet (use Join Bank at a terminal).";
	else if (tier->globalStorage)
		text << "\n  Open at any bank on any planet (home bank: " << home << ").";
	else
		text << "\n  Open only at banks on " << home << ".";

	text << "\n\nTransfers: ";

	if (tier->transferFee > 0)
		text << String::valueOf(tier->transferFee) << "% fee (Banking > Transfer credits, or /tip <name> <amount> bank)";
	else
		text << "free";

	text << "\nInterest: ";

	if (interestEnabled && tier->interest > 0)
		text << String::valueOf(tier->interest) << "% a week on up to " << formatCredits(tier->interestCap) << " credits";
	else
		text << "not paid yet";

	text << "\n\nAccount tiers:\n";

	for (int i = 0; i < tiers.size(); ++i) {
		BankTier* t = tiers.get(i);
		text << (t == tier ? "> " : "  ") << t->name << ": " << tierSummary(t) << "\n";
	}

	ManagedReference<SuiMessageBox*> box = new SuiMessageBox(creature, SuiWindowType::BANKING_TERMINAL);
	box->setPromptTitle("Banking - Account overview");
	box->setPromptText(text.toString());
	box->setUsingObject(terminal);
	sendBox(creature, box);
}

void BankingManager::sendLog(CreatureObject* creature, SceneObject* terminal) {
	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

	if (ghost == nullptr)
		return;

	Vector<String> lines;
	String text = ghost->getScreenPlayData(PLAYER_DATA_KEY, "log");
	StringTokenizer tokenizer(text);
	tokenizer.setDelimeter("|");

	while (tokenizer.hasMoreTokens()) {
		String token;
		tokenizer.getStringToken(token);

		if (!token.isEmpty())
			lines.add(token);
	}

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::BANKING_TERMINAL);
	box->setPromptTitle("Banking - Account log");
	box->setPromptText(lines.size() == 0 ? "Nothing yet." : "Newest first (tier changes, renewals and transfers).");
	box->setOkButton(true, "@ok");

	for (int i = lines.size() - 1; i >= 0; --i)
		box->addMenuItem(lines.get(i));

	box->setUsingObject(terminal);
	sendBox(creature, box);
}

// ---------------------------------------------------------------- tiers

void BankingManager::promptTier(CreatureObject* creature, SceneObject* terminal) {
	int current = getTierIndex(creature);

	ManagedReference<SuiListBox*> box = new SuiListBox(creature, SuiWindowType::BANKING_TERMINAL);
	box->setCallback(new BankingSuiCallback(creature->getZoneServer(), SUI_PICK_TIER));
	box->setPromptTitle("Banking - Account tier");
	box->setPromptText("Your account: " + getTierAt(current)->name + ". Bank balance: " + formatCredits(creature->getBankCredits()) +
		" credits.\n\nPick a tier to see what it costs and gives.");
	box->setOkButton(true, "@ok");
	box->setCancelButton(true, "@cancel");

	for (int i = 0; i < tiers.size(); ++i) {
		BankTier* t = tiers.get(i);
		String label = t->name;

		if (i == current)
			label = label + " (yours)";
		else if (t->fee > 0)
			label = label + " - " + formatCredits(t->fee) + " / " + String::valueOf(periodDays) + " days";
		else
			label = label + " - free";

		box->addMenuItem(label, i + 1);
	}

	box->setUsingObject(terminal);
	sendBox(creature, box);
}

void BankingManager::confirmTier(CreatureObject* creature, SceneObject* terminal, int tierIndex) {
	if (tierIndex < 0 || tierIndex >= tiers.size())
		return;

	int current = getTierIndex(creature);
	BankTier* tier = tiers.get(tierIndex);

	if (tierIndex == current) {
		sendOverview(creature, terminal);
		return;
	}

	StringBuffer text;
	text << tier->name << " account\n" << tier->description << "\n\n" << tierSummary(tier) << "\n\n";

	if (tier->fee > 0) {
		if (creature->getBankCredits() < tier->minBalance) {
			creature->sendSystemMessage("A " + tier->name + " account needs " + formatCredits(tier->minBalance) + " credits in the bank to open.");
			return;
		}

		if (creature->getBankCredits() < tier->fee) {
			creature->sendSystemMessage("Your bank can't pay the " + formatCredits(tier->fee) + " credit fee.");
			return;
		}

		text << "Open it now? " << formatCredits(tier->fee) << " credits come out of your bank today and pay for " << periodDays << " days.";

		if (current != 0 && getTierAt(current)->fee > 0)
			text << " Time left on your " << getTierAt(current)->name << " account is not refunded.";
	} else {
		text << "Go back to a Standard account? Time left on your " << getTierAt(current)->name << " account is not refunded.";
	}

	SceneObject* bank = creature->getSlottedObject("bank");

	if (bank != nullptr && bank->getContainerObjectsSize() > tier->storage)
		text << "\n\nYour bank holds " << bank->getContainerObjectsSize() << " items: you keep them, but can't store more until you're under " << tier->storage << ".";

	ManagedReference<SuiMessageBox*> box = new SuiMessageBox(creature, SuiWindowType::BANKING_TERMINAL);
	box->setCallback(new BankingSuiCallback(creature->getZoneServer(), SUI_CONFIRM_TIER, String::valueOf(tierIndex)));
	box->setPromptTitle("Banking - " + tier->name + " account");
	box->setPromptText(text.toString());
	box->setOkButton(true, "@yes");
	box->setCancelButton(true, "@no");
	box->setUsingObject(terminal);
	sendBox(creature, box);
}

void BankingManager::changeTier(CreatureObject* creature, SceneObject* terminal, int tierIndex) {
	if (tierIndex < 0 || tierIndex >= tiers.size())
		return;

	int current = getTierIndex(creature);

	if (tierIndex == current)
		return;

	BankTier* tier = tiers.get(tierIndex);
	BankTier* old = getTierAt(current);

	if (tier->fee > 0) {
		// Checked again: the balance may have changed since the window opened.
		if (creature->getBankCredits() < tier->minBalance) {
			creature->sendSystemMessage("A " + tier->name + " account needs " + formatCredits(tier->minBalance) + " credits in the bank to open.");
			return;
		}

		if (creature->getBankCredits() < tier->fee) {
			creature->sendSystemMessage("Your bank can't pay the " + formatCredits(tier->fee) + " credit fee.");
			return;
		}

		TransactionLog trx(creature, TrxCode::BANK, tier->fee, false);
		trx.addState("banking", "tierOpen");
		trx.addState("bankTier", tier->key);

		creature->subtractBankCredits(tier->fee);
		setAccount(creature, tierIndex, (uint64)time(nullptr) + (uint64)periodDays * 86400);

		addLogEntry(creature, old->name + " -> " + tier->name + " account: -" + formatCredits(tier->fee));
		creature->sendSystemMessage("Welcome to your " + tier->name + " account. " + formatCredits(tier->fee) + " credits paid for " + String::valueOf(periodDays) + " days.");
	} else {
		TransactionLog trx(TrxCode::PLAYERMISCACTION, creature, creature);
		trx.addState("banking", "tierChange");
		trx.addState("bankTier", tier->key);

		setAccount(creature, tierIndex, 0);

		addLogEntry(creature, old->name + " -> " + tier->name + " account");
		creature->sendSystemMessage("Your account is a " + tier->name + " account now.");
	}

	if (tier->globalStorage && !old->globalStorage)
		creature->sendSystemMessage("Your item storage now opens at any bank terminal on any planet.");
}

// ---------------------------------------------------------------- transfers

void BankingManager::promptTransferName(CreatureObject* creature, SceneObject* terminal) {
	ManagedReference<SuiInputBox*> box = new SuiInputBox(creature, SuiWindowType::BANKING_TERMINAL);
	box->setCallback(new BankingSuiCallback(creature->getZoneServer(), SUI_TRANSFER_NAME));
	box->setPromptTitle("Banking - Transfer credits");
	box->setPromptText("Send credits from your bank to another character's bank (online or not).\n\nRecipient's first name:");
	box->setMaxInputSize(40);
	box->setUsingObject(terminal);
	sendBox(creature, box);
}

void BankingManager::promptTransferAmount(CreatureObject* creature, SceneObject* terminal, const String& rawName) {
	String name = rawName.trim();

	if (name.isEmpty())
		return;

	ZoneServer* zoneServer = creature->getZoneServer();
	ManagedReference<CreatureObject*> target = zoneServer != nullptr ? zoneServer->getPlayerManager()->getPlayer(name) : nullptr;

	if (target == nullptr) {
		creature->sendSystemMessage("The bank has no account for anyone called " + name + ".");
		return;
	}

	if (target == creature) {
		creature->sendSystemMessage("That's your own account.");
		return;
	}

	BankTier* tier = getTier(creature);

	ManagedReference<SuiInputBox*> box = new SuiInputBox(creature, SuiWindowType::BANKING_TERMINAL);
	box->setCallback(new BankingSuiCallback(creature->getZoneServer(), SUI_TRANSFER_AMOUNT, target->getFirstName()));
	box->setPromptTitle("Banking - Transfer to " + target->getFirstName());
	box->setPromptText("Bank balance: " + formatCredits(creature->getBankCredits()) + " credits. Transfer fee on your " + tier->name +
		" account: " + (tier->transferFee > 0 ? String::valueOf(tier->transferFee) + "%" : String("none")) + ".\n\nHow many credits?");
	box->setMaxInputSize(10);
	box->setUsingObject(terminal);
	sendBox(creature, box);
}

void BankingManager::confirmTransfer(CreatureObject* creature, SceneObject* terminal, const String& name, const String& amountText) {
	int amount = 0;

	try {
		amount = Integer::valueOf(amountText.replaceAll(",", "").trim());
	} catch (...) {
		amount = 0;
	}

	if (amount <= 0) {
		creature->sendSystemMessage("Enter a number of credits.");
		return;
	}

	if (amount > maxTransfer) {
		creature->sendSystemMessage("The bank moves at most " + formatCredits(maxTransfer) + " credits in one transfer.");
		return;
	}

	ZoneServer* zoneServer = creature->getZoneServer();
	ManagedReference<CreatureObject*> target = zoneServer != nullptr ? zoneServer->getPlayerManager()->getPlayer(name) : nullptr;
	ManagedReference<PlayerObject*> ghost = creature->getPlayerObject();

	if (target == nullptr || target == creature || ghost == nullptr)
		return;

	ManagedReference<PlayerObject*> targetGhost = target->getPlayerObject();

	if (targetGhost == nullptr || targetGhost->isIgnoring(creature->getFirstName())) {
		creature->sendSystemMessage(target->getFirstName() + " isn't accepting transfers from you.");
		return;
	}

	int fee = getTransferFee(creature, amount);
	bool sameAccount = ConfigManager::instance()->getBool("Core3.SameAccountTipsAreFree", false) && ghost->getAccountID() == targetGhost->getAccountID();

	if (sameAccount)
		fee = 0;

	if (creature->getBankCredits() < amount + fee) {
		creature->sendSystemMessage("Your bank doesn't hold " + formatCredits(amount + fee) + " credits (fee included).");
		return;
	}

	StringBuffer text;
	text << "Send " << formatCredits(amount) << " credits to " << target->getFirstName() << "?\n\n";

	if (sameAccount)
		text << "No fee: it's a character on your own account.";
	else if (fee > 0)
		text << "Fee: " << formatCredits(fee) << " credits (" << String::valueOf(getTier(creature)->transferFee) << "% on your " << getTier(creature)->name << " account). Total " << formatCredits(amount + fee) << ".";
	else
		text << "No fee on your " << getTier(creature)->name << " account.";

	// The stock bank wire (/tip <name> <amount> bank) does the move, the fee and the mails.
	ManagedReference<SuiMessageBox*> box = new SuiMessageBox(creature, SuiWindowType::BANK_TIP_CONFIRM);
	box->setCallback(new TipCommandSuiCallback(zoneServer, target, amount));
	box->setPromptTitle("@base_player:tip_wire_title");
	box->setPromptText(text.toString());
	box->setOkButton(true, "@yes");
	box->setCancelButton(true, "@no");
	box->setUsingObject(terminal);

	ghost->closeSuiWindowType(SuiWindowType::BANK_TIP_CONFIRM);
	ghost->addSuiBox(box);
	creature->sendMessage(box->generateMessage());
}
