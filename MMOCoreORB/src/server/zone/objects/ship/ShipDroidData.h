#ifndef SHIPDROIDDATA_H_
#define SHIPDROIDDATA_H_

#include "engine/engine.h"

class ShipDroidData {
public:
	enum DroidType : int {
			NONE = 0,
			ASTROMECH = 1,
			FLIGHTCOMPUTER = 2
	};

	static uint32 getShipDroidType(uint32 shipNameCRC) {
		switch (shipNameCRC) {
			case String::hashCode("player_awing"):				return FLIGHTCOMPUTER;
			case String::hashCode("player_basic_hutt_light"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_basic_tiefighter"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_basic_z95"):			return ASTROMECH;
			case String::hashCode("player_blacksun_heavy_s01"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_blacksun_heavy_s02"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_blacksun_heavy_s03"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_blacksun_heavy_s04"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_blacksun_light_s01"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_blacksun_light_s02"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_blacksun_light_s03"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_blacksun_light_s04"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_blacksun_medium_s01"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_blacksun_medium_s02"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_blacksun_medium_s03"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_blacksun_medium_s04"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_bwing"):				return FLIGHTCOMPUTER;
			case String::hashCode("player_decimator"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_firespray"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_hutt_heavy_s01"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_hutt_heavy_s02"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_hutt_light_s01"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_hutt_light_s02"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_hutt_medium_s01"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_hutt_medium_s02"):		return FLIGHTCOMPUTER;
			case String::hashCode("player_sorosuub_space_yacht"):		return ASTROMECH;
			case String::hashCode("player_tie_in"):				return FLIGHTCOMPUTER;
			case String::hashCode("player_tie_light_duty"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_tieadvanced"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_tieaggressor"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_tiebomber"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_tiefighter"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_tieinterceptor"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_tieoppressor"):			return FLIGHTCOMPUTER;
			case String::hashCode("player_xwing"):				return ASTROMECH;
			case String::hashCode("player_ykl37r"):				return FLIGHTCOMPUTER;
			case String::hashCode("player_yt1300"):				return FLIGHTCOMPUTER;
			case String::hashCode("player_ywing"):				return ASTROMECH;
			case String::hashCode("player_ywing_longprobe"):		return ASTROMECH;
			case String::hashCode("player_z95"):				return ASTROMECH;
			case String::hashCode("player_naboo_n1"):			return ASTROMECH; // Solo (goal 7, nge_ships): astromech socket, Z-95 based
			case String::hashCode("player_advanced_xwing"):		return ASTROMECH; // Solo (nge_ships): astromech socket on the model
			case String::hashCode("player_advanced_z95"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_arc170"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_blacksun_vaksai"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_blacksun_vaksai_s02"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_droid_fighter_s01"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_grievous_starship"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_havoc"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_jedi_starfighter"):		return ASTROMECH; // Solo (nge_ships): astromech socket on the model
			case String::hashCode("player_snow_speeder_s01"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_tiedefender"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_tieadvanced_modified"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_tiefighter_modified"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_tieinterceptor_imperial_guard"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_twing"):		return FLIGHTCOMPUTER; // Solo (nge_ships): no astromech socket
			case String::hashCode("player_vwing"):		return ASTROMECH; // Solo (nge_ships): astromech socket on the model
			case String::hashCode("player_hutt_turret_ship"):		return FLIGHTCOMPUTER;
			default :return NONE;
		}
	}

	static uint32 getDroidType(uint32 droidCrc) {
		switch (droidCrc) {
			case String::hashCode("object/intangible/pet/r2.iff"):				return ASTROMECH;
			case String::hashCode("object/intangible/pet/r2_crafted.iff"):			return ASTROMECH;
			case String::hashCode("object/intangible/pet/r3.iff"):				return ASTROMECH;
			case String::hashCode("object/intangible/pet/r3_crafted.iff"):			return ASTROMECH;
			case String::hashCode("object/intangible/pet/r4.iff"):				return ASTROMECH;
			case String::hashCode("object/intangible/pet/r4_crafted.iff"):			return ASTROMECH;
			case String::hashCode("object/intangible/pet/r5.iff"):				return ASTROMECH;
			case String::hashCode("object/intangible/pet/r5_crafted.iff"):			return ASTROMECH;
			case String::hashCode("object/intangible/pet/nhelper_droid.iff"):		return ASTROMECH;
			case String::hashCode("object/intangible/ship/navicomputer_1.iff"):		return FLIGHTCOMPUTER;
			case String::hashCode("object/intangible/ship/navicomputer_2.iff"):		return FLIGHTCOMPUTER;
			case String::hashCode("object/intangible/ship/navicomputer_3.iff"):		return FLIGHTCOMPUTER;
			case String::hashCode("object/intangible/ship/navicomputer_4.iff"):		return FLIGHTCOMPUTER;
			case String::hashCode("object/intangible/ship/navicomputer_5.iff"):		return FLIGHTCOMPUTER;
			case String::hashCode("object/intangible/ship/navicomputer_6.iff"):		return FLIGHTCOMPUTER;
			default :return NONE;
		}
	}
};

#endif // SHIPDROIDDATA_H_
