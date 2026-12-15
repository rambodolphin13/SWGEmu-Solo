/*
		Solo: account companions.

		Another character on the player's own account can be called from the
		datapad as a companion. What walks beside the player is a stand-in NPC
		(a hireling pet underneath) rebuilt from the character's saved state on
		every call: its looks, clothes, armor, weapon, level and HAM. The real
		items never leave the character. Combat experience the stand-in earns
		goes to the character, so the next time it is played it trains as usual.

		While the stand-in is out, the character cannot be logged into, and a
		character in the world cannot be called.

		The character can also be sent off on a task (hunting, surveying) from
		the device's radial menu. Until the task ends it can be neither called
		nor played. The task's state lives in the character's own PlayerObject
		(screenplay data "account_companion"), so it survives restarts; what it
		brought back goes to the character's inventory and experience when the
		task is settled (when it ends, or the next time anything checks on it).

		While out, the stand-in fights with the specials its character knows,
		and a character with medic skills heals the group.
*/

#ifndef ACCOUNTCOMPANIONMANAGER_H_
#define ACCOUNTCOMPANIONMANAGER_H_

#include "engine/engine.h"
#include "CompanionSummon.h"
#include "server/zone/managers/companion/CompanionAbilities.h"
#include "server/zone/managers/companion/CompanionSettings.h"

namespace server {
namespace zone {
namespace objects {
namespace scene {
class SceneObject;
}
namespace creature {
class CreatureObject;
namespace ai {
class AiAgent;
}
}
namespace intangible {
class PetControlDevice;
}
namespace resource {
class ResourceSpawn;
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
using namespace server::zone::objects::resource;
using namespace server::zone::packets::object;
using namespace server::zone::objects::creature;
using namespace server::zone::objects::creature::ai;
using namespace server::zone::objects::intangible;

namespace server {
namespace zone {
namespace managers {
namespace companion {

class AccountCompanionManager : public Singleton<AccountCompanionManager>, public Logger, public Object {
	Mutex mutex;

	CompanionPublications outDevices;

	// stand-in object id -> what its character can do, sorted (filled when it is dressed)
	VectorMap<uint64, CompanionAbilities> kits;

	// stand-in object id -> token of its running support task (CompanionSupportTask)
	VectorMap<uint64, uint32> supportTokens;

	// stand-in object id -> its character's Behavior settings (filled when dressed or changed)
	VectorMap<uint64, CompanionSettings> settingsCache;
	uint32 supportCounter = 0;

	// Space: companions aboard each owner's ship (device IDs), and the current gunner task per owner
	VectorMap<uint64, Vector<uint64> > aboard;
	VectorMap<uint64, uint32> gunnerTokens;
	VectorMap<uint64, uint64> wingmanOwners; // wingman ship agent -> owner

	// Companion window: owner id -> device whose window opened the Behavior/Gear/Abilities/task window now showing,
	// so closing that window brings the companion window back
	VectorMap<uint64, uint64> panelReturns;

public:
	AccountCompanionManager();

	static const String MOBILE_TEMPLATE;

	bool isEnabled() const;

	/**
	 * Make sure the owner's datapad holds one companion device for every other
	 * character on the account in this galaxy, and none for deleted ones.
	 * Pre: nothing locked. Locks the owner.
	 */
	void syncCompanionDevices(CreatureObject* owner);

	// False when the device's stand-in was made on a different body than the character needs now.
	bool hasCurrentBody(PetControlDevice* device, uint64 characterID);

	/**
	 * Checks run when the owner asks to call the companion.
	 * Pre: owner, device locked. Sends the owner a message and returns false if it can't come.
	 */
	bool canCallCompanion(CreatureObject* owner, PetControlDevice* device);

	/**
	 * Rebuild the stand-in from the character just before it enters the world.
	 * Pre: owner, device and pet locked; the pet is not in a zone.
	 */
	bool prepareStandIn(CreatureObject* owner, PetControlDevice* device, AiAgent* pet);

	/**
	 * After the stand-in entered the world: remember it is out, and bring it into the owner's group.
	 */
	void onStandInSpawned(CreatureObject* owner, PetControlDevice* device, AiAgent* pet);

	/**
	 * The stand-in fell: send it home with a short wait before it can be called again.
	 */
	void onStandInDied(CreatureObject* owner, PetControlDevice* device, AiAgent* pet);

	/**
	 * True while a stand-in for this character is in the world.
	 */
	bool isCompanionOut(uint64 characterID);
	void unpublish(uint64 characterID, uint64 deviceID, uint64 bodyID);

	/**
	 * What the stand-in's character can do, sorted by role (CompanionAbilities). Empty if unknown.
	 */
	CompanionAbilities getKit(uint64 standInID);

	/**
	 * Keeping up with travel: the devices whose stand-ins are out now (before a zone change stores
	 * them), and calling them again once the owner has arrived. Pre: owner locked.
	 */
	Vector<uint64> getCompanionsOut(CreatureObject* owner);
	void recallAfterTravel(CreatureObject* owner, const Vector<uint64>& deviceIDs);

	/**
	 * Space. Arriving in space with companions: they come aboard and man the ship's turrets.
	 * Leaving space: the ones aboard, to be called out again on arrival (empty if none).
	 */
	void boardShip(CreatureObject* owner, const Vector<uint64>& deviceIDs);
	Vector<uint64> takeAboard(uint64 ownerID);
	bool isCurrentGunner(uint64 ownerID, uint32 token);

	// Wingmen: a pilot companion flies its own ship (an NPC ship nobody in its owner's group can hurt)
	void addWingman(uint64 agentID, uint64 ownerID);
	void removeWingman(uint64 agentID);
	uint64 getWingmanOwner(uint64 agentID); // 0 when not a companion wingman
	// The wingman ship for a character: its own ship's chassis, tier by pilot skills; empty if not a pilot
	String getWingmanShipTemplate(CreatureObject* character);

	/**
	 * Other work. Companions out beside the owner (alive, out of combat, within range); the character
	 * a stand-in is for; and the crafting help from the best companion near a crafter for one skill
	 * mod (a quarter of its own), naming the helper.
	 */
	Vector<ManagedReference<AiAgent*> > getCompanionsNear(CreatureObject* owner, float range);
	Reference<CreatureObject*> getStandInCharacter(AiAgent* standIn);
	int getCraftingAssist(CreatureObject* crafter, const String& skillMod, String* helperName = nullptr);

	static const int CRAFTING_ASSIST_SHARE = 4; // the helper adds 1/4 of its skill mod
	static constexpr float CRAFTING_ASSIST_RANGE = 12.f;

	/**
	 * How the stand-in should behave (its character's Behavior settings). Defaults if unknown.
	 */
	CompanionSettings getSettings(uint64 standInID);

	// Personal preference, independent of party role. Pre: character locked.
	static int healingThreshold(CreatureObject* character);

	// A new support task for this stand-in: returns its token; older tasks see they are stale.
	uint32 startSupport(uint64 standInID);
	bool isCurrentSupport(uint64 standInID, uint32 token);

	/**
	 * The character a companion device stands in for, loaded if it is offline.
	 */
	Reference<CreatureObject*> getCompanionCharacter(PetControlDevice* device);

	// --- Tasks ---

	// Steps of the "send on a task" windows
	enum TaskSuiStage { STAGE_KIND = 1, STAGE_SURVEY_CLASS, STAGE_SURVEY_SPAWN, STAGE_LENGTH, STAGE_GEAR, STAGE_GEAR_ITEM, STAGE_GIVE, STAGE_BEHAVIOR, STAGE_ROSTER, STAGE_PANEL, STAGE_INFO, STAGE_TRAINING, STAGE_LEARN, STAGE_DASHBOARD };

	/**
	 * The companion window (step 3): every companion on the account with its status, and one companion's
	 * actions. Opened from the "All companions" radial row on any companion device. Pre: owner locked.
	 */
	void showRoster(CreatureObject* owner);

	/**
	 * /companion [name] | call [name] | store [name|all] | status | help. Pre: owner locked.
	 */
	void handleCompanionCommand(CreatureObject* owner, const String& arguments, uint64 targetID);

	/**
	 * One of the companion windows was closed (Cancel, or OK on an information window): reopens the companion
	 * window it was opened from, if any. Pre: owner locked.
	 */
	void handleSuiClosed(CreatureObject* owner, uint64 deviceID, int stage);

	/**
	 * Why this character can't be played right now, or "" if it can.
	 * Settles a task that has ended. Pre: character locked.
	 */
	String getPlayRefusal(CreatureObject* character);

	/**
	 * Radial entries on a companion device. Pre: owner locked.
	 */
	void fillCompanionMenu(CreatureObject* owner, PetControlDevice* device, ObjectMenuResponse* menuResponse);

	/**
	 * Returns true if the selection was a companion entry. Pre: owner locked.
	 */
	bool handleCompanionMenu(CreatureObject* owner, PetControlDevice* device, int selectedID);

	/**
	 * A choice in one of the task windows. Pre: owner locked.
	 */
	void handleTaskSui(CreatureObject* owner, uint64 deviceID, int stage, uint64 choice, const String& kind, const String& spawnName);

	/**
	 * The timer for a task ran out. Pre: nothing locked.
	 */
	void onTaskTimer(uint64 characterID, int64 taskEnd);

private:
	PetControlDevice* getOwnedDevice(CreatureObject* owner, uint64 deviceID);
	bool canSendOnTask(CreatureObject* owner, PetControlDevice* device, CreatureObject* character);

	void sendTaskKindMenu(CreatureObject* owner, PetControlDevice* device);
	void showReadiness(CreatureObject* owner, PetControlDevice* selected);
	void assignAlly(CreatureObject* owner, PetControlDevice* device, bool guard, const String& ally, uint64 targetID);
	void showBond(CreatureObject* owner, PetControlDevice* device, bool talk);
	void manageLoadout(CreatureObject* owner, PetControlDevice* device, const String& request);
	void refreshPreferences(uint64 standInID, const CompanionSettings& settings);
	void sendSurveyClassMenu(CreatureObject* owner, PetControlDevice* device);
	void sendSurveySpawnMenu(CreatureObject* owner, PetControlDevice* device, int surveyType);
	void sendTaskLengthMenu(CreatureObject* owner, PetControlDevice* device, const String& kind, const String& spawnName);

	void showAbilities(CreatureObject* owner, PetControlDevice* device);

	// --- Companion window ---
	void showPanel(CreatureObject* owner, PetControlDevice* device);
	void showDashboard(CreatureObject* owner, PetControlDevice* selected = nullptr);
	void handlePanel(CreatureObject* owner, PetControlDevice* device, uint64 row);
	// One line about where the companion is and what it is doing. Pre: nothing of the character locked.
	String describeStatus(CreatureObject* owner, PetControlDevice* device, CreatureObject* character, bool full);
	// Up to three profession names from the character's skills (elite ones first). Pre: character locked.
	String describeProfessions(CreatureObject* character);

	// The account companions in the owner's datapad, in datapad order
	Vector<ManagedReference<PetControlDevice*> > getCompanionDevices(CreatureObject* owner);

	// The companion whose first name is, or starts with, the given text; tells the owner when none or several match
	PetControlDevice* findCompanion(CreatureObject* owner, const String& name);

	// Call or store through the device's own radial handler (all its checks). Returns false if already in that state.
	class PartyRecall;
	void cancelPartyRecall(CreatureObject* owner);
	bool onAccountRoster(uint32 accountID, int galaxyID, uint64 id);
	void handleParty(CreatureObject* owner, const String& args);
	bool callOrStore(CreatureObject* owner, PetControlDevice* device, bool call);

	void setPanelReturn(CreatureObject* owner, PetControlDevice* device);
	uint64 takePanelReturn(CreatureObject* owner);

	// --- Behavior: the companion's settings ---
	void showBehavior(CreatureObject* owner, PetControlDevice* device);
	void changeBehavior(CreatureObject* owner, PetControlDevice* device, uint64 row);
	// Pre: character locked.
	CompanionSettings readSettings(CreatureObject* character, uint64 leader = 0);
	void training(CreatureObject* owner, PetControlDevice* device, int stage = 0, uint64 choice = 0,
			const String& characterID = "", const String& lessonQuote = "");
	void cacheSettings(uint64 standInID, const CompanionSettings& settings);

	// --- Gear and inventory: what the character wears and carries, changed for real ---
	void showGear(CreatureObject* owner, PetControlDevice* device);
	void chooseGearItem(CreatureObject* owner, PetControlDevice* device, uint64 itemID);
	void useGearItem(CreatureObject* owner, PetControlDevice* device, uint64 itemID, uint64 action);
	void showGiveMenu(CreatureObject* owner, PetControlDevice* device);
	void giveItem(CreatureObject* owner, PetControlDevice* device, uint64 itemID);

	// Pre: character locked. Puts the item on; whatever was in its slots goes to their inventory.
	bool wearItem(CreatureObject* character, SceneObject* item, String& why);
	// The character can be changed now: not logged in, not away. Sends the owner why not.
	bool canChangeGear(CreatureObject* owner, CreatureObject* character);
	// After a gear change: re-dress the stand-in if it is out.
	void redressIfOut(CreatureObject* owner, PetControlDevice* device);
	void startTask(CreatureObject* owner, PetControlDevice* device, const String& kind, const String& spawnName, int minutes);
	void showTaskStatus(CreatureObject* owner, PetControlDevice* device);

	// Pre: character locked. No report means settlement failed and the task remains pending.
	Optional<String> finishTask(CreatureObject* character, bool early);
	void scheduleTaskTimer(uint64 characterID, int64 taskEnd);
	void resumeTask(uint64 characterID);

	int64 getTaskEnd(CreatureObject* character);
	String describeTask(CreatureObject* character);
	int giveResource(CreatureObject* character, ResourceSpawn* spawn, int quantity);
	void notifyOwner(uint64 ownerID, const String& message);

private:
	String getStandInObjectTemplate(CreatureObject* character);
	PetControlDevice* createCompanionDevice(CreatureObject* owner, SceneObject* datapad, uint64 characterID, const String& name);
	void clearStandInGear(AiAgent* pet);
	void copyGear(CreatureObject* character, AiAgent* pet);
	void copyWeapon(CreatureObject* character, AiAgent* pet);
	void dressStandIn(CreatureObject* character, AiAgent* pet);
};

}
}
}
}

using namespace server::zone::managers::companion;

#endif /* ACCOUNTCOMPANIONMANAGER_H_ */
