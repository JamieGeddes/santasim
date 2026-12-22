class_name StarArcs
extends Node3D
## Collectable stars, laid in arcs that lead towards the target houses and loop over the town.

signal collected(at: Vector3)

const PICK_UP := 3.2
const PULL := 8.0
const PER_ARC := 7

var _points: PackedVector3Array = []
var _live: Array[bool] = []
var _mesh: MultiMeshInstance3D
var _size := 1.4
var _clock := 0.0


func build(targets: Array[DeliveryHouse], start: Vector3, world: RegionWorld) -> void:
	var from := start
	var left := targets.duplicate()
	while not left.is_empty():
		# Chain the arcs through the nearest remaining house, the way most players will fly.
		left.sort_custom(func(a: DeliveryHouse, b: DeliveryHouse) -> bool:
			return from.distance_squared_to(a.global_position) < from.distance_squared_to(b.global_position))
		var house: DeliveryHouse = left.pop_front()
		var to := house.landing_anchor.global_position + Vector3.UP * 7.0
		_approach(from, to)
		from = to
	for i in 4:
		var angle := i * TAU / 4.0 + randf_range(-0.4, 0.4)
		var at := world.global_position + Vector3(cos(angle), 0, sin(angle)) * world.flight_radius * randf_range(0.3, 0.6)
		_ring(at + Vector3.UP * randf_range(26.0, 40.0), angle)
	_lift_clear(world)
	_live.resize(_points.size())
	_live.fill(true)
	_make_mesh()


func update(sleigh: Vector3, delta: float) -> void:
	_clock += delta
	var turn := Basis(Vector3.UP, _clock * 2.2).scaled(Vector3.ONE * _size)
	for i in _points.size():
		if not _live[i]:
			continue
		var gap := sleigh - _points[i]
		var distance := gap.length()
		if distance < PICK_UP:
			_live[i] = false
			_mesh.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), _points[i]))
			collected.emit(_points[i])
			continue
		if distance < PULL:
			_points[i] += gap / distance * minf(26.0 * delta, distance)
		_mesh.multimesh.set_instance_transform(i, Transform3D(turn, _points[i] + Vector3.UP * sin(_clock * 2.0 + i) * 0.25))


func _approach(from: Vector3, to: Vector3) -> void:
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	if flat.length() < 20.0:
		return
	var side := flat.normalized().cross(Vector3.UP) * randf_range(-10.0, 10.0)
	for i in PER_ARC:
		var t := lerpf(0.4, 0.8, float(i) / (PER_ARC - 1))
		var hump := sin(inverse_lerp(0.4, 0.8, t) * PI)
		var height := maxf(lerpf(from.y, to.y, t), to.y) + 3.0 + hump * 6.0
		var point := from + flat * t + side * hump
		_points.append(Vector3(point.x, height, point.z))


func _ring(centre: Vector3, facing: float) -> void:
	for i in 8:
		var around := i * TAU / 8.0
		_points.append(centre + Vector3(cos(facing) * cos(around), sin(around), sin(facing) * cos(around)) * 5.5)


func _lift_clear(world: RegionWorld) -> void:
	var space := get_world_3d().direct_space_state
	for i in _points.size():
		var top := Vector3(_points[i].x, world.max_altitude, _points[i].z)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 400.0, 1))
		var ground: float = (hit["position"] as Vector3).y if hit else world.global_position.y
		_points[i].y = clampf(_points[i].y, ground + 4.0, world.max_altitude - 6.0)


func _make_mesh() -> void:
	var model := FlightModels.make("star")
	var source := FlightModels.find_mesh(model)
	_mesh = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = source.mesh
	many.instance_count = _points.size()
	_mesh.multimesh = many
	_mesh.material_override = FlightModels.matte(Color("ffcf33"), 1.1)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_size = 1.5 / maxf(source.mesh.get_aabb().get_longest_axis_size(), 0.01)
	add_child(_mesh)
	model.free()
