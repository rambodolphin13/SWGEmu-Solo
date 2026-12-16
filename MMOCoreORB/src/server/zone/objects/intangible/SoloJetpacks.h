/*
 * Solo SWG-109 (Claude, 2026-12-16): the jetpack special cases (hover height, auto-mount on call, auto-store on
 * dismount) were keyed on the stock jetpack CRC only, so the TCG HK-47 and JT-12 jetpacks behaved like plain
 * speeders. One list for both places.
 */
#ifndef SOLOJETPACKS_H_
#define SOLOJETPACKS_H_

#include "system/lang.h"

inline bool isSoloJetpack(uint32 crc) {
	return crc == STRING_HASHCODE("object/mobile/vehicle/jetpack.iff")
		|| crc == STRING_HASHCODE("object/mobile/vehicle/tcg_hk47_jetpack.iff")
		|| crc == STRING_HASHCODE("object/mobile/vehicle/tcg_merr_sonn_jt12_jetpack.iff");
}

#endif /* SOLOJETPACKS_H_ */
