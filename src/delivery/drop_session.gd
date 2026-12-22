class_name DropSession
extends RefCounted
## Rules of one chimney drop: swing, accuracy, which present counts, and exactly one delivery.

enum Result { PERFECT, GOOD, MISS, WRONG_KIND, CLOSED }

const PERFECT_SHARE := 0.4  ## Inner share of the window that counts as perfect.
const SWING_RATE := 1.9  ## Radians per second at a drop_speed of 1.
const MISS_HELP := 0.3  ## The window grows by this share per miss, except on Santa Pro.
const MISS_COST := 15

var wanted := -1
var misses := 0
var delivered := false
var accuracy := 0.0
var matched := false


func _init(wanted_kind: int) -> void:
	wanted = wanted_kind


## Marker position across the chimney, -1..1, at a given time.
func swing(time: float) -> float:
	return sin(time * SWING_RATE * float(Game.tune("drop_speed")))


func window() -> float:
	var base := float(Game.tune("drop_window"))
	if Game.tune("fragile"):
		return base
	return minf(base * (1.0 + MISS_HELP * misses), 0.95)


static func accuracy_for(offset: float, half_width: float) -> float:
	var off := absf(offset)
	if off > half_width:
		return 0.0
	var inner := half_width * PERFECT_SHARE
	return 1.0 if off <= inner else remap(off, inner, half_width, 0.9, 0.35)


static func grade(offset: float, half_width: float) -> Result:
	if absf(offset) > half_width:
		return Result.MISS
	return Result.PERFECT if absf(offset) <= half_width * PERFECT_SHARE else Result.GOOD


## Any present will do when matching is off, or when the right kind is no longer on board.
func accepts(kind: int) -> bool:
	return kind == wanted or not Game.tune("need_match") or not Game.cargo.has(wanted)


func try_drop(kind: int, offset: float) -> Result:
	if delivered or not Game.cargo.has(kind):
		return Result.CLOSED
	if not accepts(kind):
		return Result.WRONG_KIND
	var result := grade(offset, window())
	if result == Result.MISS:
		misses += 1
		if Game.tune("fragile"):
			var cost := roundi(MISS_COST * float(Game.tune("score_scale")))
			if Game.score >= cost:
				Game.add_score(-MISS_COST)
		return result
	delivered = true
	accuracy = accuracy_for(offset, window())
	Game.take_cargo(kind)
	matched = Game.record_delivery(kind, wanted, accuracy)
	return result
