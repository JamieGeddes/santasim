class_name Tuning
extends RefCounted
## Every difficulty-dependent number lives here.

enum Level { LITTLE_ELF, HELPER, SANTA_PRO }

const NAMES := ["Little Elf", "Helper", "Santa Pro"]
const TABLE := {
	Level.LITTLE_ELF: {
		"house_count": 4, "depot_time": 0.0, "flight_time": 0.0,
		"carry_limit": 3, "land_assist": 1.0, "land_radius": 22.0,
		"wind": 0.0, "hazards": 0.3, "drop_window": 0.45, "drop_speed": 0.7,
		"need_match": false, "fragile": false, "score_scale": 1.0,
	},
	Level.HELPER: {
		"house_count": 6, "depot_time": 120.0, "flight_time": 300.0,
		"carry_limit": 3, "land_assist": 0.6, "land_radius": 15.0,
		"wind": 0.4, "hazards": 0.7, "drop_window": 0.28, "drop_speed": 1.0,
		"need_match": true, "fragile": false, "score_scale": 1.5,
	},
	Level.SANTA_PRO: {
		"house_count": 9, "depot_time": 100.0, "flight_time": 300.0,
		"carry_limit": 4, "land_assist": 0.2, "land_radius": 10.0,
		"wind": 1.0, "hazards": 1.0, "drop_window": 0.16, "drop_speed": 1.5,
		"need_match": true, "fragile": true, "score_scale": 2.0,
	},
}


static func value(level: Level, key: String) -> Variant:
	return TABLE[level][key]
