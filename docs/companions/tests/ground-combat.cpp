// From the SWGEmu-Solo root on Linux:
// c++ -std=c++17 -Wall -Wextra -pedantic docs/companions/tests/ground-combat.cpp -o /tmp/ground-combat && /tmp/ground-combat
#include "../../../MMOCoreORB/src/server/zone/managers/companion/CompanionCombat.h"
#include <cassert>
#include <iostream>

// Stand in for settings and learned abilities without engine headers.
struct Preferences {
	enum Role { AUTO, TANK, RANGED, MELEE, SUPPORT, CONTROL };
	enum Priority { BALANCED, DAMAGE_FIRST, CONTROL_FIRST, THREAT_FIRST };
	enum Personality { STANDARD, CAUTIOUS, AGGRESSIVE_STYLE, PROTECTIVE, INDEPENDENT };
	int role = AUTO, priority = BALANCED, personality = STANDARD;
	bool tank = true, heal = true, crowdControl = true, specials = true;
};

struct Abilities {
	enum Role { THREAT = 1, HEAL = 2, CONTROL = 4 };
	int mask;
	bool has(int role) const { return (mask & role) != 0; }
};

int main() {
	using namespace CompanionCombat;
	Preferences p;
	const Abilities brawler{Abilities::THREAT | Abilities::CONTROL}, medic{Abilities::HEAL}, none{0};
	assert(effectiveRole(p, brawler, false) == Preferences::TANK);
	p.tank = false;
	assert(effectiveRole(p, brawler, false) == Preferences::MELEE);
	p.role = Preferences::RANGED;
	assert(effectiveRole(p, brawler, false) == Preferences::MELEE);
	p.role = Preferences::SUPPORT;
	assert(effectiveRole(p, medic, true) == Preferences::SUPPORT);
	assert(effectiveRole(p, none, true) == Preferences::RANGED);
	p.heal = false;
	assert(effectiveRole(p, medic, false) == Preferences::MELEE);
	p.role = Preferences::CONTROL;
	assert(effectiveRole(p, brawler, false) == Preferences::CONTROL);
	assert(!controlAdds(p, Preferences::CONTROL, false));
	assert(controlAdds(p, Preferences::CONTROL, true));
	p.priority = Preferences::DAMAGE_FIRST;
	assert(!controlAdds(p, Preferences::CONTROL, true));
	p.priority = Preferences::THREAT_FIRST;
	assert(!controlAdds(p, Preferences::TANK, true));
	p.priority = Preferences::CONTROL_FIRST;
	assert(controlAdds(p, Preferences::TANK, true));
	p.crowdControl = false;
	assert(!controlAdds(p, Preferences::CONTROL, true));
	assert(effectiveRole(p, brawler, false) == Preferences::MELEE);

	const float owner = protectionPriority(800, 1000, true, false);
	assert(protectionPriority(2000, 5000, false, false) < owner);  // compare fractions, not raw HAM
	assert(protectionPriority(400, 500, false, false) > owner);   // owner wins ties
	assert(protectionPriority(1, 100, false, true) == 2.f);       // leave a second tank alone
	assert(protectionPriority(0, 100, false, false) == 2.f);
	assert(protectionPriority(1, 0, true, false) == 2.f);

	const float guardedOwner = protectionPriority(1000, 1000, true, false, true);
	const float hurtAlly = protectionPriority(1, 1000, false, false);
	assert(guardedOwner < hurtAlly);
	assert(hurtAlly < owner);
	assert(protectionPriority(0, 1000, true, false, true) == 2.f);
	assert(protectionPriority(1000, 1000, false, true, true) < owner);
	const float protectiveOwner = protectionPriority(1000, 1000, true, false, false, true);
	assert(protectiveOwner < hurtAlly);
	assert(protectionPriority(1000, 1000, false, false, true, true) < protectiveOwner);
	assert(protectionPriority(1000, 1000, false, true, false, true) == 2.f);
	assert(reservePercent(p) == 25);
	assert(!preferWeakest(p));
	assert(!tryDamageSpecial(p, false) && tryDamageSpecial(p, true));
	p.personality = Preferences::CAUTIOUS;
	assert(reservePercent(p) == 45);
	p.personality = Preferences::AGGRESSIVE_STYLE;
	assert(tryDamageSpecial(p, false));
	p.specials = false;
	assert(!tryDamageSpecial(p, true));
	p.personality = Preferences::INDEPENDENT;
	assert(preferWeakest(p));

	assert(firingDistance(6, 8) == 0.f);
	assert(firingDistance(32, 64) == 16.f);
	assert(firingDistance(5, 32) == 10.f);
	assert(firingDistance(12, 32) == 12.f);
	assert(firingDistance(14, 10) == 8.f);

	float x = 0.f, y = 0.f;
	x = 3.f;
	y = -3.f;
	indoorOffset(x, y, true);
	assert(std::abs(x - 1.35f) < 0.001f && x == -y);
	x = 0.f;
	y = -12.f;
	indoorOffset(x, y, true);
	assert(x == 0.f && y == -2.5f);
	indoorOffset(x, y, false);
	assert(x == 0.f && y == 0.f);

	assert(backstep(13, 24, 10, 20, 10, 20, 32, 10, x, y));
	assert(x == 16.f && y == 28.f);
	assert(!backstep(17, 20, 10, 20, 10, 20, 32, 10, x, y));  // inside the dead band
	assert(!backstep(30, 20, 10, 20, 10, 20, 32, 10, x, y));  // approach normally
	assert(!backstep(31, 0, 30, 0, 0, 0, 32, 10, x, y));      // would cross the leash
	assert(backstep(29, 0, 30, 0, 0, 0, 32, 10, x, y));
	assert(x == 20.f && y == 0.f);
	assert(backstep(0, 0, 0, 0, 0, 0, 32, 10, x, y));
	assert(x == 10.f && y == 0.f);  // coincident positions never divide by zero
	std::cout << "Companion combat decisions passed\n";
}
