/*
				Copyright <SWGEmu>
		See file COPYING for copying conditions.*/


#include "objects.h"

#include "LoginPacketHandler.h"
#include "server/login/LoginServer.h"
#include "LoginProcessServerImplementation.h"

#include "account/AccountManager.h"
#include "server/zone/managers/companion/CompanionSummon.h"

LoginPacketHandler::LoginPacketHandler(const String& s, LoginProcessServerImplementation* serv)
		: Logger(s) {

	processServer = serv;

	server = processServer->getLoginServer().get();

	setGlobalLogging(true);
	setLogging(false);
}

void LoginPacketHandler::handleMessage(Message* pack) {
	Reference<LoginClient*> client = server->getLoginClient(pack->getClient());

	if (client == nullptr)
		return;

	debug() << "parsing " << *pack;

	uint16 opcount = pack->parseShort();
	uint32 opcode = pack->parseInt();

	switch (opcount) {
	case 1:
		break;
	case 2:
		break;
	case 3:
		switch (opcode) {
			case 0xE87AD031:
			handleDeleteCharacterMessage(client, pack);
			break;
		}
		break;
	case 4:
		switch (opcode) {
		case 0x41131F96: //LoginClientID CLIENT VERSION BUILD DATE AND LOGIN INFO
			handleLoginClientID(client, pack);
			break;
		}
		break;
	case 5:
		break;
	default:
		break;
	}
}

void LoginPacketHandler::handleLoginClientID(LoginClient* client, Message* pack) {
	AccountManager* accountManager = server->getAccountManager();
	accountManager->loginAccount(client, pack);
}

void LoginPacketHandler::handleDeleteCharacterMessage(LoginClient* client, Message* pack) {
	if (!client->hasAccount()) {
		auto* msg = new DeleteCharacterReplyMessage(1); //FAIL
		client->sendMessage(msg);
		return;
	}

	uint32 accountId = client->getAccountID();

	uint32 ServerId = pack->parseInt();

	//pack->shiftOffset(4);
	uint64 charId = pack->parseLong();

	// Serialize the complete move/delete with the final roster check and
	// publication in the zone server. An already deployed alt must be stored.
	CompanionSummon deletion;
	if (!deletion.reserve(charId)) {
		client->sendMessage(new DeleteCharacterReplyMessage(1));
		return;
	}

	int dbDelete = 0;

#ifndef WITH_SWGREALMS_API
	// MyISAM cannot roll this move back. A successful insert is the
	// decision to delete. A retry can encounter the same record even
	// after purge, so resolve uncertain writes by the full identity.
	StringBuffer identity;
	identity << " WHERE character_oid = " << charId << " AND account_id = " << accountId
		<< " AND galaxy_id = " << ServerId;
	const String where = identity.toString();
	bool committed = false;
	try {
		UniqueReference<ResultSet*> inserted(ServerDatabase::instance()->executeQuery(
			"INSERT INTO deleted_characters SELECT *, 0 AS db_deleted FROM characters" + where));
		committed = inserted != nullptr && inserted.get()->getRowsAffected() == 1;
	} catch (const Exception& e) {
		error() << e.getMessage();
	}

	if (!committed) {
		try {
			UniqueReference<ResultSet*> existing(ServerDatabase::instance()->executeQuery(
				"SELECT 1 FROM deleted_characters" + where));
			if (existing != nullptr) {
				committed = existing->next();
				dbDelete = committed ? 0 : 1;
			} else {
				client->disconnect();
				return;
			}
		} catch (const Exception& e) {
			// Neither success nor failure is known. Force a roster refresh
			// instead of reporting failure for a possibly committed delete.
			error() << e.getMessage();
			client->disconnect();
			return;
		}
	}

	if (committed) {
		// Both sources are fenced by the tombstone. Try both cleanups
		// independently. A retry or startup can finish either one.
		for (const char* table : {"characters_dirty", "characters"}) {
			try {
				UniqueReference<ResultSet*> removed(ServerDatabase::instance()->executeQuery(
					String("DELETE FROM ") + table + where));
				if (removed == nullptr)
					error() << "Deferred cleanup of " << table << " for " << charId;
			} catch (const Exception& e) {
				error() << "Deferred cleanup of " << table << " for " << charId << ": " << e.getMessage();
			}
		}
	}
#else // WITH_SWGREALMS_API
	auto swgRealmsAPI = SWGRealmsAPI::instance();
	String errorMessage;

	if (swgRealmsAPI == nullptr || !swgRealmsAPI->deleteCharacterBlocking(charId, accountId, ServerId, errorMessage)) {
		error() << "Failed to delete character: " << errorMessage;
		dbDelete = 1;
	}
#endif // WITH_SWGREALMS_API

	auto* msg = new DeleteCharacterReplyMessage(dbDelete);
	client->sendMessage(msg);
}


