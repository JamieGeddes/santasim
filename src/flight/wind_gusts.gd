class_name WindGusts
extends Node3D
## Occasional gusts along the region's wind, with streaks that show them coming.

signal started

const PUSH := 9.0  ## Sideways metres per second at full strength.
const LENGTH := 3.4

var strength := 0.0
var direction := Vector3.RIGHT
var _wait := 7.0
var _age := LENGTH
var _streaks: GPUParticles3D


func build(wind: float, along: Vector3) -> void:
	strength = wind
	direction = Vector3(along.x, 0.0, along.z).normalized() if along.length() > 0.01 else Vector3.RIGHT
	if strength > 0.0:
		_make_streaks()


## Returns the push to apply this frame.
func update(delta: float, at: Vector3) -> Vector3:
	if strength <= 0.0:
		return Vector3.ZERO
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(9.0, 14.0) / lerpf(0.8, 1.4, strength)
		_age = 0.0
		started.emit()
	_age += delta
	_streaks.global_position = at - direction * 22.0
	_streaks.emitting = _age < LENGTH
	return direction * PUSH * strength * force()


func calm() -> void:
	_age = LENGTH
	if _streaks != null:
		_streaks.emitting = false


## 0..1 swell of the current gust. The streaks lead the push so it can be anticipated.
func force() -> float:
	return sin(PI * clampf((_age - 0.5) / (LENGTH - 0.5), 0.0, 1.0))


func _make_streaks() -> void:
	_streaks = GPUParticles3D.new()
	_streaks.amount = 90
	_streaks.lifetime = 1.1
	_streaks.emitting = false
	_streaks.visibility_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	_streaks.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(16, 9, 16)
	process.direction = direction
	process.spread = 3.0
	process.gravity = Vector3.ZERO
	process.initial_velocity_min = 34.0
	process.initial_velocity_max = 46.0
	_streaks.process_material = process
	var streak := FlightModels.box(Vector3(0.04, 2.6, 0.04))
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0.85, 0.93, 1.0, 0.45)
	streak.material = paint
	_streaks.draw_pass_1 = streak
	add_child(_streaks)
