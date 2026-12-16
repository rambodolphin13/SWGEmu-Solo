#include "Zone.h"
#include "ZonePacketHandler.h"
#include "ClientCore.h"
#include "client/zone/objects/scene/SceneObject.h"
#include "server/zone/packets/zone/SelectCharacter.h"
#include "server/zone/packets/zone/CmdSceneReady.h"
#include "server/zone/packets/object/ObjectControllerMessage.h"
#include "client/zone/managers/object/ObjectManager.h"
#include "client/zone/managers/objectcontroller/ObjectController.h"
#include "server/zone/packets/charcreation/ClientCreateCharacter.h"
#include "client/play/PlayParse.h"

ZonePacketHandler::ZonePacketHandler(const String& s, Zone* z, ClientCore* clientCore) : Logger(s) {
	zone = z;
	core = clientCore;

	setLogging(true);
	setGlobalLogging(true);
	setLogLevel(static_cast<Logger::LogLevel>(ClientCore::getLogLevel()));
}

#define CASE_OPCODE(str) case STRING_HASHCODE(str): what = str

void ZonePacketHandler::handleMessage(Message* pack) {
	Locker lock(this);

	sys::uint16 opcount = pack->parseShort();
	sys::uint32 opcode = pack->parseInt();

	String what;

	// Space (JTL) and SUI messages, matched on opcode alone (their op counts vary).
	bool handled = true;
	switch (opcode) {
	case 0x76026FB9: what = "ShipUpdateTransformMessage"; PlayParse::shipTransform(pack); break;
	case 0x5C680884: what = "DestroyShipMessage"; PlayParse::shipDestroyed(pack); break;
	case STRING_HASHCODE("DestroyShipComponentMessage"): what = "DestroyShipComponentMessage"; PlayParse::shipComponentDestroyed(pack); break;
	case 0xD44B7259: what = "SuiCreatePageMessage"; PlayParse::suiPage(pack); break;
	case 0x990B5DE0: {
		what = "SuiForceClosePage";
		if (PlayParse::more(pack, 4)) {
			int page = (int) pack->parseInt();
			// The low 16 bits identify the window type. Keep the full ID to pair with the opening event.
			PlayEvents::instance().add("suiClose", {{"page", page}, {"text", "window " + std::to_string(page & 0xffff) + " page " + std::to_string(page)}});
		}
		break;
	}
	case 0xB88AF9A5: what = "CreateProjectileMessage"; PlayParse::shipShot(pack); break;
	case 0x08A1C126: {
		what = "UpdatePVPStatusMessage";
		uint32 pvp = pack->parseInt();
		uint32 faction = pack->parseInt();
		PlayEvents::instance().setPvp(pack->parseLong(), pvp, faction);
		break;
	}
	default: handled = false; break;
	}

	if (!handled)
	switch (opcount) {
	case 1:
		switch (opcode) {
		CASE_OPCODE("CmdSceneReady");
			handleCmdSceneReady(pack);
			break;
		}
	case 2:
		switch (opcode) {
		CASE_OPCODE("ClientCreateCharacterSuccess");
			handleClientCreateCharacterSuccess(pack);
			break;
		CASE_OPCODE("SceneEndBaselines");
			break;
		CASE_OPCODE("ChatPersistentMessageToClient");
			break;
		CASE_OPCODE("ChatServerStatus");
			break;
		CASE_OPCODE("ParametersMessage");
			break;
		CASE_OPCODE("ServerTimeMessage");
			break;
		CASE_OPCODE("ChatRoomList");
			break;
		}
		break;
	case 3:
		switch (opcode) {
		CASE_OPCODE("ErrorMessage");
			handleErrorMessage(pack);
			break;
		CASE_OPCODE("ClientCreateCharacterFailed");
			handleClientCreateCharacterFailed(pack);
			break;
		CASE_OPCODE("UpdateCellPermissionMessage");
			break;
		CASE_OPCODE("ServerWeatherMessage");
			break;
		CASE_OPCODE("ChatOnGetFriendsList");
			break;
		CASE_OPCODE("ChatOnGetIgnoreList");
			break;
		CASE_OPCODE("ChatOnLeaveRoom");
			break;
		CASE_OPCODE("SceneDestroyObject");
			PlayEvents::instance().objectGone(pack->parseLong());
			break;
		}
		break;

	case 4:
		switch (opcode) {
		CASE_OPCODE("ClientPermissionsMessage");
			handleClientPermissionsMessage(pack);
			break;

		CASE_OPCODE("ClientRandomNameResponse");
			handleClientRandomNameResponse(pack);
			break;

		CASE_OPCODE("UpdateContainmentMessage");
			handleUpdateContainmentMessage(pack);
			break;

		CASE_OPCODE("ChatSystemMessage");
			handleChatSystemMessage(pack);
			break;

		CASE_OPCODE("UpdatePvpStatusMessage");
			break;
		}
		break;
	case 5:
		switch (opcode) {
		CASE_OPCODE("SceneCreateObjectByCrc");
			handleSceneObjectCreateMessage(pack);
			break;

		CASE_OPCODE("BaselinesMessage");
			handleBaselineMessage(pack);
			break;

		CASE_OPCODE("ChatInstantMessageToClient");
			handleChatInstantMessageToClient(pack);
			break;

		CASE_OPCODE("ObjControllerMessage");
			handleObjectControllerMessage(pack);
			break;

		CASE_OPCODE("DeltasMessage");
			{
				uint64 oid = pack->parseLong();
				uint32 nametype = pack->parseInt();
				uint8 type = pack->parseByte();
				pack->parseInt(); // size
				if (nametype == 0x53484950 && type == 6) PlayParse::shipDelta6(pack, oid);
			}
			break;

		CASE_OPCODE("ChatOnDestroyRoom");
			break;

		CASE_OPCODE("ChatOnEnteredRoom");
			break;
		}
		break;
	case 8:
		switch (opcode) {
		CASE_OPCODE("UpdateTransformMessage");
			handleUpdateTransform(pack);
			break;
		}
		break;
	case 9:
		switch (opcode) {
		CASE_OPCODE("CmdStartScene");
			handleCmdStartScene(pack);
			break;
		}
		break;
	}

	if (what.isEmpty()) {
		uint32 count = unknownOpcodes.contains(opcode) ? unknownOpcodes.get(opcode) : 0;
		unknownOpcodes.put(opcode, count + 1);
		what = "unknown";
	}

	debug() << __FUNCTION__ << ": " << what << "(opcount=" << opcount << ", opcode=0x" << uppercase << hex << opcode << ")";

	// Auto-signal for all recognized packets (signal() ignores if no waiter)
	if (!what.isEmpty() && what != "unknown") {
		zone->signal(opcode);
	}
}

void ZonePacketHandler::handleClientPermissionsMessage(Message* pack) {
	info(true) << __FUNCTION__;

	bool canLogin = pack->parseByte();
	bool canCreateRegularCharacter = pack->parseByte();
	bool canCreateJediCharacter = pack->parseByte();
	bool canSkipTutorial = pack->parseByte();

	// Store permissions on zone for actions to check
	zone->setPermissions(canLogin, canCreateRegularCharacter, canCreateJediCharacter, canSkipTutorial);

	info(true) << "Client permissions received:";
	info(true) << "    canLogin = " << canLogin;
	info(true) << "    canCreateCharacter = " << canCreateRegularCharacter;
	info(true) << "    canCreateJedi = " << canCreateJediCharacter;
	info(true) << "    canSkipTutorial = " << canSkipTutorial;
}

void ZonePacketHandler::handleCmdStartScene(Message* pack) {
	info(true) << __FUNCTION__;

	BaseClient* client = (BaseClient*) pack->getClient();

	uint8 unknown = pack->parseByte();
	uint64 selfPlayerObjectID = pack->parseLong();
	String terrain;
	pack->parseAscii(terrain);

	float x = pack->parseFloat();
	float z = pack->parseFloat();
	float y = pack->parseFloat();

	String race;
	pack->parseAscii(race);

	uint64 galacticTime = pack->parseLong();

	if (core->selectedCharacterOid != selfPlayerObjectID) {
		error() << "Scene starting for wrong OID: " << selfPlayerObjectID
			<< "; expected OID: " << core->selectedCharacterOid
			<< "; aborting Scene.";
		return;
	}

	const auto oldCockpit = PlayEvents::instance().startScene(selfPlayerObjectID, terrain.toCharArray());
	{
		JSONSerializationType ev;
		if (oldCockpit != 0)
			ev["oldCockpit"] = oldCockpit;
		ev["planet"] = terrain.toCharArray();
		ev["x"] = x; ev["z"] = z; ev["y"] = y;
		ev["text"] = std::string("scene ") + terrain.toCharArray();
		PlayEvents::instance().add("scene", ev);
	}

	info(true) << "Scene Starting for character OID: " << selfPlayerObjectID;

	BaseMessage* msg = new CmdSceneReady();
	client->sendPacket(msg);

	// Logging in and every zone change (/teleport to a planet, travel) set the server's "teleporting" flag, and
	// until a TeleportAck (0x13F) clears it the server drops every DataTransform we send: the real client acks
	// once its load screen is done. Without this the play action's move step never moves us.
	BaseMessage* ack = new ObjectControllerMessage(selfPlayerObjectID, 0x23, 0x13F);
	ack->insertInt(PlayEvents::instance().moveCount);
	client->sendPacket(ack);

	zone->setSceneStarted();
}

void ZonePacketHandler::handleSceneObjectCreateMessage(Message* pack) {
	BaseClient* client = (BaseClient*) pack->getClient();
	uint64 objectID = pack->parseLong();
	pack->shiftOffset(16);

	float x = pack->parseFloat();
	float z = pack->parseFloat();
	float y = pack->parseFloat();

	uint32 crc = pack->parseInt();

	PlayEvents::instance().objectCreated(objectID, crc, x, z, y);

	ObjectManager* objectManager = zone->getObjectManager();
	if (objectManager == nullptr) {
		error("object manager was nullptr");
		return;
	}

	SceneObject* object = objectManager->createObject(crc, objectID);

	if (object == nullptr) {
		client->debug() << "unknown crc 0x" << hex << crc << " received in SceneObjectCreateMessage";
		return;
	}

	object->setClient(zone->getZoneClient());
}

void ZonePacketHandler::handleBaselineMessage(Message* pack) {
	BaseClient* client = (BaseClient*) pack->getClient();

	uint64 oid = pack->parseLong();
	uint32 nametype = pack->parseInt();
	uint8 type = pack->parseByte();

	uint32 size = pack->parseInt();

	uint16 opcount = pack->parseShort();

	if (type == 3) {
		int at = pack->getOffset();
		PlayParse::baseline3Name(pack, oid);
		pack->setOffset(at);
	}

	if (type == 3 && nametype == 0x53484950) {
		int at = pack->getOffset();
		PlayParse::shipBaseline3(pack, oid);
		pack->setOffset(at);
	}

	if (type == 6 && nametype == 0x53484950) { // 'SHIP'
		int at = pack->getOffset();
		PlayParse::shipBaseline6(pack, oid);
		pack->setOffset(at);
	}

	SceneObject* object = zone->getObject(oid);

	if (object == nullptr) {
		client->debug("received baseline for null object");
		return;
	}

	Locker objectLocker(object);

	switch (type) {
	case 3:
		object->parseBaseline3(pack);
		break;
	case 6:
		object->parseBaseline6(pack);
		break;
	default:
		break;
	}
}

void ZonePacketHandler::handleChatInstantMessageToClient(Message* pack) {
	BaseClient* client = (BaseClient*) pack->getClient();

	int at = pack->getOffset();
	PlayParse::instantMessage(pack);
	pack->setOffset(at);

	String game, galaxy, name;
	UnicodeString message;

	pack->parseAscii(game);
	pack->parseAscii(galaxy);
	pack->parseAscii(name);
	pack->parseUnicode(message);

	StringBuffer infoMsg;
	infoMsg << "instant message from [" << name << "] : " << message.toString();
	client->info(infoMsg.toString());
}

void ZonePacketHandler::handleChatSystemMessage(Message* pack) {
	info(true) << __FUNCTION__;

	BaseClient* client = (BaseClient*) pack->getClient();

	int at = pack->getOffset();
	PlayParse::systemMessage(pack);
	pack->setOffset(at);

	uint8 type = pack->parseByte();

	UnicodeString message;
	pack->parseUnicode(message);

	info(true) << "type=" << type << "; len=" << message.length();

	StringTokenizer lines(message.toString());
	lines.setDelimeter("\n");

	while (lines.hasMoreTokens()) {
		String line;
		lines.getStringToken(line);
		info(true) << "> " << line;
	}
}

void ZonePacketHandler::handleObjectControllerMessage(Message* pack) {
	uint32 header1 = pack->parseInt();
	uint32 header2 = pack->parseInt();

	uint64 objectID = pack->parseLong();

	pack->parseInt();

	switch (header2) {
	case 0xF4: PlayParse::spatialChat(pack); break;
	case 0xCC: PlayParse::combatAction(pack); break;
	case 0x134: PlayParse::combatSpam(pack); break;
	case 0x1BD: PlayParse::flyText(pack); break;
	case 0xDF: PlayParse::npcSays(pack); break;
	case 0xE0: PlayParse::npcOptions(pack); break;
	case 0x117: PlayParse::commandDone(pack); break;
	case 0x432: PlayParse::shipHit(pack, objectID); break;
	case 0x71:
	case 0xF1:
		if (objectID == PlayEvents::instance().self) {
			uint32 counter = PlayParse::selfTransform(pack, objectID, header2 == 0xF1);
			// A server-sent transform of our own character is a teleport: the real client answers with
			// TeleportAck (0x13F), which clears the server's "teleporting" flag. Until then the server drops
			// every ShipUpdateTransform from us (ShipUpdateTransformCallback ghost-TP).
			BaseMessage* ack = new ObjectControllerMessage(objectID, 0x23, 0x13F);
			ack->insertInt(counter);
			((BaseClient*) pack->getClient())->sendPacket(ack);
		}
		break;
	default: break;
	}
}

void ZonePacketHandler::handleUpdateTransform(Message* pack) {
	uint64 oid = pack->parseLong();
	float x = pack->parseSignedShort() / 4.f;
	float z = pack->parseSignedShort() / 4.f;
	float y = pack->parseSignedShort() / 4.f;
	uint32 counter = pack->parseInt();
	PlayEvents::instance().objectMoved(oid, x, z, y, 0, counter, true);
}

void ZonePacketHandler::handleUpdateContainmentMessage(Message* pack) {
	uint64 obj = pack->parseLong();
	uint64 par = pack->parseLong();

	int type = pack->parseInt();

	PlayEvents::instance().objectContained(obj, par, type);

	SceneObject* object = zone->getObject(obj);
	SceneObject* parent = zone->getObject(par);

	if (object == nullptr)
		return;

	if (par == 0) {
		// remove object from parent
		parent = object->getParent();

		if (parent != nullptr) {
			// No container removal needed
		} else {
			object->setParent(nullptr);
		}

		return;
	} else if (parent == nullptr) {
		return;
	}

	// No container transfer needed
}

void ZonePacketHandler::handleCmdSceneReady(Message* pack) {
	info(true) << __FUNCTION__;

	zone->setSceneReady();
}

void ZonePacketHandler::handleClientCreateCharacterSuccess(Message* pack) {
	info(true) << __FUNCTION__;

	uint64 newCharacterOID = pack->parseLong();

	info(true) << "Character creation SUCCESS - OID: " << newCharacterOID;

	// Store in vars
	core->setVar("ClientCreateCharacterSuccess/oid", newCharacterOID);

	// Now send SelectCharacter with the new OID
	BaseClient* client = (BaseClient*) pack->getClient();
	info(true) << "Sending SelectCharacter(" << newCharacterOID << ")";

	BaseMessage* selectChar = new SelectCharacter(newCharacterOID);
	client->sendPacket(selectChar);
}

void ZonePacketHandler::handleClientCreateCharacterFailed(Message* pack) {
	info(true) << __FUNCTION__;

	uint32 unicodeLength = pack->parseInt();
	String uiFile;
	pack->parseAscii(uiFile);
	uint32 spacer = pack->parseInt();
	String errorCode;
	pack->parseAscii(errorCode);

	error() << "Character creation FAILED";
	error() << "  Error code: " << errorCode;
	error() << "  UI file: " << uiFile;

	// Store in vars
	core->setVar("ClientCreateCharacterFailed/errorCode", errorCode);
	core->setVar("ClientCreateCharacterFailed/uiFile", uiFile);
}

void ZonePacketHandler::handleErrorMessage(Message* pack) {
	info(true) << __FUNCTION__;

	String errorType, errorMessage;
	pack->parseAscii(errorType);
	pack->parseAscii(errorMessage);

	error() << "Zone ERROR: " << errorType << " - " << errorMessage;

	JSONSerializationType ev;
	ev["type"] = errorType.toCharArray();
	ev["text"] = errorMessage.toCharArray();
	PlayEvents::instance().add("error", ev);

	// Store in vars
	core->setVar("ErrorMessage/type", errorType);
	core->setVar("ErrorMessage/message", errorMessage);
	core->setVar("ErrorMessage/source", "ZonePacketHandler");

	zone->setError(errorMessage, 1);
}

void ZonePacketHandler::handleClientRandomNameResponse(Message* pack) {
	info(true) << __FUNCTION__;

	String templatePath;
	pack->parseAscii(templatePath);

	UnicodeString suggestedName;
	pack->parseUnicode(suggestedName);

	uint32 unused1 = pack->parseInt();
	uint32 unused2 = pack->parseInt();

	String approvalStatus;
	pack->parseAscii(approvalStatus);

	info(true) << "Random name response:";
	info(true) << "  Template: " << templatePath;
	info(true) << "  Suggested name: " << suggestedName.toString();
	info(true) << "  Approval: " << approvalStatus;

	// Store in vars
	core->setVar("ClientRandomNameResponse/name", suggestedName.toString());
	core->setVar("ClientRandomNameResponse/template", templatePath);
	core->setVar("ClientRandomNameResponse/approval", approvalStatus);
}
