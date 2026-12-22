class_name ChaseCamera
extends Camera3D
## High, wide chase view with lag, a boost kick and gentle avoidance of buildings.

const BACK := 6.7
const HEIGHT := 4.3
const BASE_FOV := 55.0
const BOOST_FOV := 70.0
const LOOK_AHEAD := 9.0

var _yaw := 0.0
var _anchor := Vector3.ZERO
var _reach := 1.0
var _shake := 0.0
var _look := Vector2.ZERO
var _from := Transform3D.IDENTITY
var _from_fov := BASE_FOV
var _blend := 1.0
var _blend_seconds := 1.0


func snap(model: FlightModel) -> void:
	_yaw = model.yaw
	_anchor = model.position
	fov = BASE_FOV
	_blend = 1.0
	global_transform = _ideal(model)
	reset_physics_interpolation()


## Starts from another camera's view and glides back to the chase position.
func take_over(view: Transform3D, view_fov: float, model: FlightModel, seconds: float) -> void:
	_from = view
	_from_fov = view_fov
	_blend = 0.0
	_blend_seconds = seconds
	_yaw = model.yaw
	_anchor = model.position
	global_transform = view
	fov = view_fov
	make_current()


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func follow(model: FlightModel, look: Vector2, delta: float) -> void:
	_yaw = lerp_angle(_yaw, model.yaw, FlightModel.smoothing(3.4, delta))
	_anchor = _anchor.lerp(model.position, FlightModel.smoothing(14.0, delta))
	_look = _look.lerp(look, FlightModel.smoothing(5.0, delta))
	_shake = move_toward(_shake, 0.0, delta * 1.2)
	var goal_fov := BOOST_FOV if model.boosting else BASE_FOV
	var wide := lerpf(fov, goal_fov, FlightModel.smoothing(3.5 if model.boosting else 2.0, delta))
	var view := _ideal(model)
	if _blend < 1.0:
		_blend = minf(_blend + delta / _blend_seconds, 1.0)
		var ease_in := smoothstep(0.0, 1.0, _blend)
		view = _from.interpolate_with(view, ease_in)
		wide = lerpf(_from_fov, goal_fov, ease_in)
	fov = wide
	if _shake > 0.0:
		view.origin += view.basis * Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.35
	global_transform = view


func _ideal(model: FlightModel) -> Transform3D:
	var turn := Basis(Vector3.UP, _yaw - _look.x * 1.9)
	var pivot := _anchor + Vector3.UP * 1.5
	var offset := turn * Vector3(0, HEIGHT - 1.5 - sin(model.pitch) * 3.0 + _look.y * 3.0, BACK)
	_reach = lerpf(_reach, _clear_share(pivot, offset), 0.12)
	var from := pivot + offset * _reach
	var ahead := Basis(Vector3.UP, _yaw - _look.x * 1.9) * Vector3(0, 0, -LOOK_AHEAD)
	var target := _anchor + ahead + Vector3.UP * (0.6 + sin(model.pitch) * 5.0)
	return Transform3D(Basis.looking_at(target - from, Vector3.UP), from)


func _clear_share(pivot: Vector3, offset: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(pivot, pivot + offset * 1.1, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return 1.0
	return clampf(pivot.distance_to(hit["position"]) / offset.length() - 0.08, 0.35, 1.0)
