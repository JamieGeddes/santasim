extends Node
## Every region must load with its markers, enough reachable houses and clear air above each roof.

const MIN_HOUSES := 14
const MIN_SPACING := 25.0
const MAX_SPREAD := 225.0

var _worlds := {}


func _world(id: String) -> RegionWorld:
	if not _worlds.has(id):
		var world := (load(Game.REGIONS[id]["scene"]) as PackedScene).instantiate() as RegionWorld
		# Only one region at a time, so their colliders cannot mix.
		for other: String in _worlds.keys():
			(_worlds[other] as Node).free()
			_worlds.erase(other)
		add_child(world)
		_worlds[id] = world
		await get_tree().physics_frame
		await get_tree().physics_frame
	return _worlds[id]


func test_regions() -> String:
	for id: String in Game.REGION_ORDER:
		var world := await _world(id)
		if world == null:
			return id + " is not a RegionWorld"
		for check: Callable in [_check_scene, _check_houses, _check_airspace, _check_orders]:
			var problem: String = check.call(world)
			if problem != "":
				return "%s: %s" % [id, problem]
	return ""


func test_layout_is_deterministic() -> String:
	var first: Array[Vector3] = []
	for pass_index in 2:
		var world := (load(Game.REGIONS["village"]["scene"]) as PackedScene).instantiate() as RegionWorld
		add_child(world)
		var spots: Array[Vector3] = []
		for house in world.houses():
			spots.append(house.landing_anchor.global_position)
		world.free()
		if pass_index == 0:
			first = spots
		elif spots != first:
			return "houses moved between loads"
	return ""


func _check_scene(world: RegionWorld) -> String:
	if not world.has_node("SleighSpawn"):
		return "no SleighSpawn"
	if world.region_id not in Game.REGIONS:
		return "unknown region_id"
	if world.find_children("*", "WorldEnvironment", true, false).size() != 1:
		return "needs exactly one WorldEnvironment"
	if not world.find_children("*", "Camera3D", true, false).is_empty():
		return "must not contain a camera"
	return _in_bounds(world, world.sleigh_spawn.global_position, "spawn")


func _in_bounds(world: RegionWorld, at: Vector3, title: String) -> String:
	if Vector2(at.x, at.z).length() > world.flight_radius:
		return title + " is outside flight_radius"
	if at.y < world.min_altitude or at.y > world.max_altitude:
		return "%s altitude %.1f is out of range" % [title, at.y]
	return ""


func _check_houses(world: RegionWorld) -> String:
	var houses := world.houses()
	if houses.size() < MIN_HOUSES:
		return "only %d houses" % houses.size()
	var heights := {}
	for i in houses.size():
		var house := houses[i]
		var anchor := house.landing_anchor.global_position
		var problem := _in_bounds(world, anchor, "house %d" % i)
		if problem != "":
			return problem
		if Vector2(anchor.x, anchor.z).length() > MAX_SPREAD:
			return "house %d is too far out" % i
		var gap := anchor.distance_to(house.chimney_top.global_position)
		if gap < 2.0 or gap > 4.0:
			return "house %d chimney is %.1f m from its anchor" % [i, gap]
		heights[roundi(anchor.y / 3.0)] = true
		for j in i:
			if anchor.distance_to(houses[j].landing_anchor.global_position) < MIN_SPACING:
				return "houses %d and %d are too close" % [i, j]
	return "" if heights.size() >= 4 else "rooftops are all at similar heights"


func _check_airspace(world: RegionWorld) -> String:
	var space := world.get_world_3d().direct_space_state
	var houses := world.houses()
	for i in houses.size():
		var pad := houses[i].landing_anchor.global_transform
		# The deck must be solid and level over a 4 x 6 m patch.
		for x: float in [-1.9, 0.0, 1.3]:
			for z: float in [-2.9, 0.0, 2.9]:
				var over := pad * Vector3(x, 1.0, z)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 2.0, 1))
				if hit.is_empty() or absf((hit["position"] as Vector3).y - pad.origin.y) > 0.3:
					return "house %d deck is not level at (%.1f, %.1f)" % [i, x, z]
		# Straight up, down a gentle glide path from behind, and climbing out ahead.
		var hull := BoxShape3D.new()
		hull.size = Vector3(2.4, 2.0, 4.0)
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = hull
		query.collision_mask = 1
		for step in range(1, 13):
			for offset: Vector3 in [Vector3(0, step * 3.0, 0), Vector3(0, 1.5 + step * 2.5, step * 5.0),
					Vector3(0, 1.5 + step * 2.5, step * -5.0)]:
				query.transform = Transform3D(pad.basis, pad * offset)
				if not space.intersect_shape(query, 1).is_empty():
					return "house %d airspace is blocked at %s" % [i, offset]
	return ""


func _check_orders(world: RegionWorld) -> String:
	var orders: Array[int] = []
	for i in 9:
		orders.append(i % Presents.Kind.size())
	var targets := world.assign_orders(orders)
	if targets.size() != 9:
		return "assign_orders returned %d houses" % targets.size()
	for i in 9:
		if targets[i].wanted != orders[i] or not targets[i].is_target() or targets.find(targets[i]) != i:
			return "order %d was not assigned properly" % i
	return ""
