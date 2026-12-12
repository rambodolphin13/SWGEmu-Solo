#pragma once
#include <initializer_list>

// Only the timed task is transient. Never overwrite equipment or droid settings.
namespace PilotEffects {
	constexpr char Engines[] = "emergencyThrust";
	constexpr char Shields[] = "emergencyShields";
	constexpr char Weapons[] = "emergencyWeapons";
	constexpr char Scramble[] = "pilotIffScramble";
	constexpr char Support[] = "pilotSupportShip";
	constexpr char Quote[] = "pilotServiceQuote";
	constexpr int Duration = 15000;
	constexpr int Recovery = 60000;

	enum class SystemType { Engine, Shield, Weapon };

	template<class Ship>
	float factor(Ship* ship, SystemType system) {
		if (!ship->isPlayerShip())
			return 1.f;
		if (ship->containsPendingTask(Engines))
			return system == SystemType::Engine ? 1.6f : 0.55f;
		if (ship->containsPendingTask(Shields))
			return system == SystemType::Shield ? 1.6f : 0.55f;
		if (ship->containsPendingTask(Weapons))
			return system == SystemType::Weapon ? 1.6f : 0.55f;
		return 1.f;
	}

	template<class Ship>
	void clear(Ship* ship) {
		for (auto key : {Engines, Shields, Weapons, Scramble, Quote})
			ship->removePendingTask(key);
	}
}
