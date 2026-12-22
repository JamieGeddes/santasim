class_name SleighRig
extends Node3D
## The sleigh, Santa and the reindeer team. Visual only: the flight model says where it is.
## The rig itself stays at the world origin and poses its parts in world space.

const PAIRS := 2
const FIRST_GAP := 3.6  ## Sleigh centre to the first pair.
const ROW_GAP := 2.3
const PAIR_SPREAD := 1.1
const BEND := 0.2  ## How far each row swings into a turn, in seconds of yaw rate.
const TRACE_HEIGHT := 0.95
const HEAP := 8

var body: Node3D
var santa: Node3D
var reindeer: Array[Node3D] = []

var _rows: PackedInt32Array = []
var _sides: PackedFloat32Array = []
var _traces: Array[MeshInstance3D] = []
var _trail: Array[GPUParticles3D] = []
var _sack: Node3D
var _squash := 1.0
var _bend := 0.0
var _arch := 0.0
var _last_yaw := 0.0
var _last_pitch := 0.0
var _clock := 0.0
var _galloping := false
var _wobble := 0.0
var _wobble_speed := 0.0
var _harness := Vector3(0.45, 0.6, -1.5)


func _ready() -> void:
	top_level = true
	_build_body()
	for row in PAIRS:
		_add_reindeer(row, -PAIR_SPREAD)
		_add_reindeer(row, PAIR_SPREAD)
	_add_reindeer(PAIRS, 0.0)
	_light_nose(reindeer[-1])
	for i in reindeer.size() * 2:
		var trace := MeshInstance3D.new()
		trace.mesh = FlightModels.tube(0.022, 0.022, 1.0)
		(trace.mesh as CylinderMesh).radial_segments = 6
		trace.material_override = FlightModels.matte(Color("7a2f1d"))
		trace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(trace)
		_traces.append(trace)
	gallop(true)


func pose(model: FlightModel, delta: float) -> void:
	_clock += delta
	if delta > 0.0:
		var yaw_speed := clampf(wrapf(model.yaw - _last_yaw, -PI, PI) / delta, -2.2, 2.2)
		var pitch_speed := clampf((model.pitch - _last_pitch) / delta, -1.5, 1.5)
		_bend = lerpf(_bend, yaw_speed * BEND, FlightModel.smoothing(4.0, delta))
		_arch = lerpf(_arch, pitch_speed * BEND, FlightModel.smoothing(4.0, delta))
	_last_yaw = model.yaw
	_last_pitch = model.pitch
	_wobble_speed += (-_wobble * 90.0 - _wobble_speed * 5.0) * delta
	_wobble += _wobble_speed * delta

	var bob := sin(_clock * 3.1) * 0.08 if _galloping else 0.0
	var facing := Basis.from_euler(Vector3(model.pitch - _arch * 0.6, model.yaw - _bend * 0.8, model.bank + _wobble))
	body.global_transform = Transform3D(facing.scaled_local(Vector3(2.0 - _squash, _squash, 2.0 - _squash)),
		model.position + Vector3.UP * bob)

	var rows: Array[Transform3D] = []
	var point := model.position
	for row in PAIRS + 1:
		var turn := Basis.from_euler(Vector3(model.pitch + _arch * (row + 1), model.yaw + _bend * (row + 1),
			model.bank * 0.55))
		point += -turn.z * (FIRST_GAP if row == 0 else ROW_GAP)
		rows.append(Transform3D(turn, point))
	for i in reindeer.size():
		var place := rows[_rows[i]]
		var beat := sin(_clock * 9.0 + i * 1.3) * 0.09 if _galloping else 0.0
		place.origin += place.basis * Vector3(_sides[i], beat, 0.0)
		reindeer[i].global_transform = place
	_stretch_traces()


## The world position in front of the leader, for obstacle checks.
func leader_position() -> Vector3:
	return reindeer[-1].global_position + Vector3.UP


func gallop(on: bool, rate := 1.0) -> void:
	_galloping = on
	for i in reindeer.size():
		FlightModels.play(reindeer[i], "gallop" if on else "idle", rate * (1.0 + 0.04 * (i % 3)))


func set_sparkle(amount: float) -> void:
	for trail in _trail:
		trail.emitting = amount > 0.01
		trail.amount_ratio = clampf(amount, 0.05, 1.0)


func shake(strength: float) -> void:
	_wobble_speed += strength * (1.0 if randf() > 0.5 else -1.0)


func squash() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_squash", 0.78, 0.08)
	tween.tween_property(self, "_squash", 1.0, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Meshes that make up the team, for measuring its size on screen.
func visible_parts() -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = []
	for root: Node3D in [body as Node3D] + reindeer:
		for mesh in root.find_children("*", "MeshInstance3D", true, false):
			parts.append(mesh as MeshInstance3D)
	return parts


func _build_body() -> void:
	body = Node3D.new()
	add_child(body)
	var sleigh := FlightModels.make("sleigh")
	body.add_child(sleigh)
	var front := FlightModels.marker(sleigh, "Harness", _harness)
	_harness = Vector3(0.45, front.y, front.z)
	santa = FlightModels.make("santa")
	santa.position = FlightModels.marker(sleigh, "Seat", Vector3(0, 0.9, 0.3)) - Vector3(0, 0.72, 0)
	body.add_child(santa)
	FlightModels.play(santa, "idle")
	_sack = Node3D.new()
	_sack.position = FlightModels.marker(sleigh, "Cargo", Vector3(0, 0.95, 0.95))
	body.add_child(_sack)
	Game.cargo_changed.connect(_load_sack)
	_load_sack()

	var lantern := OmniLight3D.new()
	lantern.light_color = Color("ffd9a0")
	lantern.light_energy = 1.6
	lantern.omni_range = 11.0
	lantern.position = Vector3(0, 3.2, 1.6)
	body.add_child(lantern)
	for x: float in [-0.65, 0.65]:
		_trail.append(_make_trail(Vector3(x, 0.15, 1.7)))


## The heap behind Santa shows what is really on board, up to a full load.
func _load_sack() -> void:
	for child in _sack.get_children():
		child.queue_free()
	for i in mini(Game.cargo.size(), HEAP):
		var present := FlightModels.present(Game.cargo[i])
		var layer := floorf(i / 4.0)
		present.position = Vector3(-0.28 + 0.56 * (i % 2), 0.4 * layer, -0.2 + 0.4 * floorf((i % 4) / 2.0)) \
			* Vector3(1.0 - 0.3 * layer, 1.0, 1.0 - 0.3 * layer)
		present.rotation = Vector3(0.1, i * 1.1, 0.1)
		_sack.add_child(present)


func _add_reindeer(row: int, side: float) -> void:
	var deer := FlightModels.make("reindeer")
	add_child(deer)
	reindeer.append(deer)
	_rows.append(row)
	_sides.append(side)


func _light_nose(leader: Node3D) -> void:
	var nose := FlightModels.find_mesh(leader, "Nose")
	if nose != null:
		nose.material_override = FlightModels.matte(Color("ff2a1f"), 5.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff4a30")
	glow.light_energy = 2.0
	glow.omni_range = 5.0
	glow.position = Vector3(0, 1.8, -1.5)
	leader.add_child(glow)


func _stretch_traces() -> void:
	var index := 0
	for i in reindeer.size():
		var ahead := reindeer[i].global_transform
		for side: float in [-1.0, 1.0]:
			var from := body.global_transform * Vector3(_harness.x * side, _harness.y, _harness.z)
			if _rows[i] > 0:
				var behind := (_rows[i] - 1) * 2 + (0 if side < 0.0 else 1)
				var puller := i - 2 if _sides[i] != 0.0 else behind
				from = reindeer[puller].global_transform * Vector3(side * 0.24, TRACE_HEIGHT, -0.3)
			_stretch(_traces[index], from, ahead * Vector3(side * 0.24, TRACE_HEIGHT, -0.3))
			index += 1


func _stretch(trace: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var along := to - from
	var length := maxf(along.length(), 0.01)
	var up := along / length
	var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
	trace.global_transform = Transform3D(Basis(side, up * length, side.cross(up)), (from + to) * 0.5)


func _make_trail(at: Vector3) -> GPUParticles3D:
	var trail := GPUParticles3D.new()
	trail.amount = 220
	trail.lifetime = 1.7
	trail.position = at
	trail.visibility_aabb = AABB(Vector3.ONE * -90.0, Vector3.ONE * 180.0)
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.25
	process.gravity = Vector3(0, -1.2, 0)
	process.initial_velocity_min = 0.2
	process.initial_velocity_max = 1.2
	process.spread = 180.0
	process.scale_min = 0.4
	process.scale_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.86, 0.35, 1.0))
	fade.set_color(1, Color(1.0, 0.45, 0.6, 0.0))
	fade.add_point(0.4, Color(1.0, 0.66, 0.2, 0.95))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	trail.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.2
	quad.material = FlightModels.dot_material(false)
	trail.draw_pass_1 = quad
	body.add_child(trail)
	return trail
