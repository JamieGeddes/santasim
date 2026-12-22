class_name DepotCamera
extends Camera3D
## High, wide follow camera. The right stick orbits gently around Santa.

const DISTANCE := 19.0
const PITCH := 0.46
const YAW_LIMIT := 1.1

var yaw := 0.0
var _pitch := PITCH
var _focus := DepotLayout.CENTRE
var _santa: Node3D
var _sleigh: Node3D
var _shake := 0.0
var _intro := 1.0


func begin(santa: Node3D) -> void:
	_santa = santa
	_focus = _goal()
	fov = 50.0
	far = 260.0
	make_current()
	_place()


## Looks along the runway while the sleigh climbs into the sky.
func follow_take_off(sleigh: Node3D) -> void:
	_sleigh = sleigh


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _physics_process(delta: float) -> void:
	if _santa == null:
		return
	_shake = move_toward(_shake, 0.0, delta * 1.5)
	_intro = move_toward(_intro, 0.0, delta / 1.6)
	if _sleigh != null:
		_focus = _focus.lerp(_sleigh.global_position + Vector3(3.0, 0, 0), 1.0 - exp(-5.0 * delta))
		_pitch = lerpf(_pitch, 0.1, 1.0 - exp(-1.6 * delta))
		yaw = lerpf(yaw, -0.75, 1.0 - exp(-1.2 * delta))
	else:
		var look := Controls.look_vector()
		var flip := -1.0 if Game.settings["invert_y"] else 1.0
		yaw = clampf(yaw - look.x * 1.5 * delta, -YAW_LIMIT, YAW_LIMIT)
		_pitch = clampf(_pitch - look.y * flip * 0.8 * delta, 0.3, 0.8)
		_focus = _focus.lerp(_goal(), 1.0 - exp(-4.0 * delta))
	_place()


func _goal() -> Vector3:
	return _santa.global_position.lerp(DepotLayout.CENTRE, 0.3)


func _place() -> void:
	var ease_in := _intro * _intro * (3.0 - 2.0 * _intro)
	var turn := Basis(Vector3.UP, yaw)
	var pitch := _pitch - ease_in * 0.2
	position = _focus + turn * Vector3(0, sin(pitch), cos(pitch)) * (DISTANCE + ease_in * 9.0)
	look_at(_focus + turn * Vector3(0, 1.2 + ease_in * 3.0, -3.6))
	h_offset = randf_range(-1, 1) * _shake
	v_offset = randf_range(-1, 1) * _shake
