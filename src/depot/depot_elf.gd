class_name DepotElf
extends Node3D
## A busy elf. Wanders with a present, spins when bumped, and charges the sleigh to help at time-out.

signal bumped(elf: DepotElf)
signal flung(item: PresentItem)  ## A helping elf has launched its present at the sleigh.

enum Mode { WANDER, SPIN, RUSH, CHEER }

const WANDER_SPEED := 1.7
const RUSH_SPEED := 7.5

var mode := Mode.WANDER
var held: PresentItem
var _rig: DepotRig
var _route: Array[Vector3] = []
var _pause := 0.0
var _push := Vector3.ZERO
var _spin_left := 0.0
var _after_spin := Mode.WANDER


func _ready() -> void:
	_rig = DepotRig.create("elf")
	add_child(_rig)
	_pause = randf_range(0.0, 1.5)


func give(item: PresentItem) -> void:
	held = item
	item.hold()


## Runs in from the workshop, then trips and hurls the present at the sleigh.
func rush(to: Vector3) -> void:
	mode = Mode.RUSH
	_route = [DepotLayout.DOOR_FRONT, to]


func cheer() -> void:
	if mode == Mode.SPIN:
		_after_spin = Mode.CHEER
	else:
		mode = Mode.CHEER


func bump(push: Vector3) -> void:
	if mode == Mode.SPIN or mode == Mode.RUSH:
		return
	_start_spin(push, Mode.CHEER if mode == Mode.CHEER else Mode.WANDER)
	bumped.emit(self)


## Lets go of the held present, if any.
func release() -> PresentItem:
	var item := held
	held = null
	return item


func _start_spin(push: Vector3, after: Mode) -> void:
	mode = Mode.SPIN
	_after_spin = after
	_push = push
	_spin_left = 1.1
	_route.clear()


func _physics_process(delta: float) -> void:
	match mode:
		Mode.WANDER:
			_wander(delta)
		Mode.RUSH:
			if _walk(RUSH_SPEED, delta):
				_trip()
		Mode.SPIN:
			_whirl(delta)
		Mode.CHEER:
			_rig.play("cheer")
	if held != null and held.state == PresentItem.State.HELD:
		held.global_position = _rig.carry_point(Vector3(0, 0.55, -0.42))
		held.rotation = Vector3(0, _rig.rotation.y, 0)


func _wander(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		_rig.play("carry_idle" if held != null else "idle")
		return
	if _route.is_empty():
		_route = [Vector3(randf_range(-11, 11), 0, randf_range(-1.4, 3.9))]
	if _walk(WANDER_SPEED, delta):
		_pause = randf_range(0.6, 2.6)


## Moves along the route. Returns true on arrival at its end.
func _walk(speed: float, delta: float) -> bool:
	if _route.is_empty():
		return true
	var way := _route[0] - position
	way.y = 0.0
	if way.length() < speed * delta * 1.5:
		_route.pop_front()
		return _route.is_empty()
	position += way.normalized() * speed * delta
	_rig.rotation.y = lerp_angle(_rig.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-10.0 * delta))
	if held != null:
		_rig.play("carry_walk", clampf(speed / 1.7, 1.0, 2.6))
	else:
		_rig.play("run" if speed > 3.0 else "walk", 1.3)
	return false


func _whirl(delta: float) -> void:
	_spin_left -= delta
	position += _push * delta
	position.x = clampf(position.x, -DepotLayout.HALF_WIDTH + 0.6, DepotLayout.HALF_WIDTH - 0.6)
	position.z = clampf(position.z, -1.8, 4.4)
	_push = _push.move_toward(Vector3.ZERO, 7.0 * delta)
	_rig.play("cheer", 1.6)
	_rig.rotation.y += _spin_left * 16.0 * delta
	_rig.rotation.z = sin(_spin_left * 14.0) * 0.25 * _spin_left
	if _spin_left <= 0.0:
		_rig.rotation.z = 0.0
		mode = _after_spin


func _trip() -> void:
	var item := release()
	DepotEffects.burst(get_parent_node_3d(), global_position + Vector3.UP * 0.3, Color(0.95, 0.98, 1.0))
	_start_spin(-_rig.global_basis.z * 2.0, Mode.CHEER)
	if item != null:
		flung.emit(item)
