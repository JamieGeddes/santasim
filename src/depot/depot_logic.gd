class_name DepotLogic
extends RefCounted
## The rules of the loading game, free of any visuals so they can be tested alone.

signal changed
signal completed

const LOAD_POINTS := 10
const THROW_POINTS := 25
const TIME_POINTS := 300

var needed: Array[int] = []
var loaded: Array[int] = []
var carried: Array[int] = []  ## Bottom of the stack first.
var carry_limit: int
var time_limit: float  ## 0.0 means no timer.
var time_left: float
var fragile: bool
var timed_out := false


func _init(orders: Array[int], limit: int, seconds := 0.0, is_fragile := false) -> void:
	needed.resize(Presents.Kind.size())
	loaded.resize(Presents.Kind.size())
	for kind in orders:
		needed[kind] += 1
	carry_limit = limit
	time_limit = seconds
	time_left = seconds
	fragile = is_fragile


func can_pick_up() -> bool:
	return carried.size() < carry_limit


func pick_up(kind: int) -> bool:
	if not can_pick_up():
		return false
	carried.append(kind)
	return true


## Takes the top present off the stack, or returns -1 when Santa's arms are empty.
func put_down() -> int:
	return -1 if carried.is_empty() else carried.pop_back()


## Santa fell over. Returns how many presents spill, taken from the top.
func tumble() -> int:
	if not fragile:
		return 0
	var spilled := carried.size()
	carried.clear()
	return spilled


func remaining(kind: int) -> int:
	return needed[kind] - loaded[kind]


## A present reached the sleigh. False means it is surplus and must bounce out.
func offer(kind: int) -> bool:
	if remaining(kind) <= 0:
		return false
	loaded[kind] += 1
	changed.emit()
	if is_complete():
		completed.emit()
	return true


func missing() -> Array[int]:
	var kinds: Array[int] = []
	for kind in needed.size():
		for i in remaining(kind):
			kinds.append(kind)
	return kinds


func is_complete() -> bool:
	return missing().is_empty()


func has_timer() -> bool:
	return time_limit > 0.0


## Advances the clock. Returns true once only, on the tick when time runs out.
func tick(delta: float) -> bool:
	if not has_timer() or timed_out or is_complete():
		return false
	time_left = maxf(time_left - delta, 0.0)
	timed_out = time_left <= 0.0
	return timed_out


func time_bonus() -> int:
	if not has_timer() or timed_out:
		return 0
	return ceili(TIME_POINTS * time_left / time_limit)
