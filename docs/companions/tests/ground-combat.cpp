// From the SWGEmu-Solo root on Linux:
// c++ -std=c++17 -Wall -Wextra -pedantic docs/companions/tests/ground-combat.cpp -o /tmp/ground-combat && /tmp/ground-combat
#include "../../../MMOCoreORB/src/server/zone/managers/companion/CompanionCombat.h"
#include <cassert>
#include <iostream>

int main() {
	using namespace CompanionCombat;
	const float owner = protectionPriority(800, 1000, true, false);
	assert(protectionPriority(2000, 5000, false, false) < owner);  // compare fractions, not raw HAM
	assert(protectionPriority(400, 500, false, false) > owner);   // owner wins ties
	assert(protectionPriority(1, 100, false, true) == 2.f);       // leave a second tank alone
	assert(protectionPriority(0, 100, false, false) == 2.f);
	assert(protectionPriority(1, 0, true, false) == 2.f);

	assert(firingDistance(6, 8) == 0.f);
	assert(firingDistance(32, 64) == 16.f);
	assert(firingDistance(5, 32) == 10.f);
	assert(firingDistance(12, 32) == 12.f);
	assert(firingDistance(14, 10) == 8.f);

	float x = 0.f, y = 0.f;
	assert(backstep(13, 24, 10, 20, 10, 20, 32, 10, x, y));
	assert(x == 16.f && y == 28.f);
	assert(!backstep(17, 20, 10, 20, 10, 20, 32, 10, x, y));  // inside the dead band
	assert(!backstep(30, 20, 10, 20, 10, 20, 32, 10, x, y));  // approach normally
	assert(!backstep(31, 0, 30, 0, 0, 0, 32, 10, x, y));      // would cross the leash
	assert(backstep(29, 0, 30, 0, 0, 0, 32, 10, x, y));
	assert(x == 20.f && y == 0.f);
	assert(backstep(0, 0, 0, 0, 0, 0, 32, 10, x, y));
	assert(x == 10.f && y == 0.f);  // coincident positions never divide by zero
	std::cout << "Companion combat decisions passed (19 assertions)\n";
}
