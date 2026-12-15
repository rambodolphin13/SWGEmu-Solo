#ifndef COMPANIONCOMBAT_H_
#define COMPANIONCOMBAT_H_

#include <algorithm>
#include <cmath>

namespace CompanionCombat {
	// Resolve preferences against the actual kit. A missing requirement always
	// falls back to a weapon role without changing the saved preference.
	template<class Settings, class Kit>
	inline int effectiveRole(const Settings& s, const Kit& kit, bool ranged) {
		if ((s.role == Settings::AUTO || s.role == Settings::TANK) && s.tank && kit.has(Kit::THREAT))
			return Settings::TANK;
		if (s.role == Settings::SUPPORT && s.heal && kit.has(Kit::HEAL))
			return Settings::SUPPORT;
		if (s.role == Settings::CONTROL && s.crowdControl && kit.has(Kit::CONTROL))
			return Settings::CONTROL;
		return ranged ? Settings::RANGED : Settings::MELEE;
	}

	// Pick a secondary threat only while a real control action is available.
	template<class Settings>
	inline bool controlAdds(const Settings& s, int role, bool ready) {
		return ready && s.crowdControl && s.priority != Settings::DAMAGE_FIRST &&
			(s.priority == Settings::CONTROL_FIRST || (role == Settings::CONTROL && s.priority == Settings::BALANCED));
	}

	// Compress outdoor slots indoors. No lateral offsets on door transitions.
	inline void indoorOffset(float& x, float& y, bool sameCell) {
		if (!sameCell) {
			x = y = 0.f;
			return;
		}
		const float length = std::sqrt(x * x + y * y);
		if (length > 0.01f) {
			const float scale = std::min(0.45f, 2.5f / length);
			x *= scale;
			y *= scale;
		}
	}

	// Lower is more urgent. Only rank a guard after checking the attacker's
	// current victim, party membership, range and eligibility in the target tree.
	inline float protectionPriority(int health, int maximum, bool owner, bool otherTank,
			bool guarded = false, bool protective = false) {
		// Explicitly guarding another tank permits assisting it. The attack
		// selector still never taunts an enemy off a fellow tank.
		if ((otherTank && !guarded) || health <= 0 || maximum <= 0)
			return 2.f;
		const float fraction = std::min(1.f, float(health) / maximum);
		if (guarded)
			return fraction - 4.f;
		if (protective && owner)
			return fraction - 2.f;
		return fraction - (owner ? 0.001f : 0.f);
	}

	template<class Settings>
	inline int reservePercent(const Settings& s) {
		return s.personality == Settings::CAUTIOUS ? 45 : 25;
	}

	template<class Settings>
	inline bool tryDamageSpecial(const Settings& s, bool roll) {
		return s.specials && (s.personality == Settings::AGGRESSIVE_STYLE || roll);
	}

	template<class Settings>
	inline bool preferWeakest(const Settings& s) {
		return s.personality == Settings::INDEPENDENT;
	}

	// Use the actual weapon range, leaving some margin for a moving opponent.
	inline float firingDistance(int ideal, int maximum) {
		if (maximum < 10)
			return 0.f;
		return std::min(float(maximum - 2), std::min(16.f, std::max(10.f, float(ideal))));
	}

	// A dead band keeps a moving target from making the companion shuffle every tick.
	// Refuse to back away past the owner's leash. At zero separation use east.
	inline bool backstep(float petX, float petY, float enemyX, float enemyY, float ownerX, float ownerY,
			float leash, float distance, float& x, float& y) {
		const float dx = petX - enemyX, dy = petY - enemyY;
		const float separation = std::sqrt(dx * dx + dy * dy);
		if (separation >= distance - 3.f)
			return false;
		if (separation < 0.1f) {
			x = enemyX + distance;
			y = enemyY;
		} else {
			x = enemyX + dx * distance / separation;
			y = enemyY + dy * distance / separation;
		}
		return (x - ownerX) * (x - ownerX) + (y - ownerY) * (y - ownerY) <= leash * leash;
	}
}

#endif
