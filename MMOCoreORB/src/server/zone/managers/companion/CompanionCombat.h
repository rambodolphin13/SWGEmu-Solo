#ifndef COMPANIONCOMBAT_H_
#define COMPANIONCOMBAT_H_

#include <algorithm>
#include <cmath>

namespace CompanionCombat {
	// Lower is more urgent. Keep a stable target on ties unless the owner is in danger.
	inline float protectionPriority(int health, int maximum, bool owner, bool otherTank) {
		if (otherTank || health <= 0 || maximum <= 0)
			return 2.f;
		return std::min(1.f, float(health) / maximum) - (owner ? 0.001f : 0.f);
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
