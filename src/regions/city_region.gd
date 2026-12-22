extends CityLandmarks
## Dense, teal and amber city on a 60 m grid: river and bridges to the south, park in the middle, skyscrapers north.

## Block column, block row, corner x, corner z (tile units), heading in degrees, scene letter.
const HOUSES := [
	[-1, 0, -1, 1, 0, "a"], [1, 0, 1, -1, 90, "b"], [-3, 0, 1, 1, -90, "a"], [3, -1, -1, 1, 0, "c"],
	[-2, -1, -1, -1, 180, "b"], [1, -2, -1, -1, 90, "d"], [-1, -3, 1, 1, 90, "c"], [-4, -2, 1, -1, 0, "a"],
	[2, -3, -1, -1, -90, "b"], [-3, -3, 1, -1, 180, "d"], [0, 2, 1, -1, 0, "b"], [-3, 2, 1, 1, 90, "c"],
	[2, 2, -1, 1, -90, "a"], [-2, 3, 1, -1, 0, "a"], [1, 3, -1, -1, 180, "c"], [-1, -2, -1, 1, 0, "b"],
]
## Blocks kept clear for landmarks.
const SPECIAL := [Vector2i(-2, -3), Vector2i(1, -3), Vector2i(-3, -2), Vector2i(2, -2), Vector2i(-1, -1), Vector2i(0, -1)]

var _slots := {}
var _backs := {}
var _cars: Array[Dictionary] = []
var _car_meshes: Array[MultiMesh] = []
var _travel := 0.0


func _ready() -> void:
	begin(1225)
	_mood()
	_land()
	_place_houses()
	for letter in "ABCDEFGH":
		for k in 3:
			_backs[letter + str(k)] = [] as Array[Transform3D]
	_roads()
	_blocks()
	_skyline()
	_landmarks()
	_park()
	_bridges()
	_traffic()
	_flush()
	add_drift(1100, Color(1, 1, 1, 0.8), 0.15, Vector3(0.5, -1.8, 0.4))
	finish()


func _mood() -> void:
	set_mood({
		"top": Color(0.01, 0.05, 0.14), "middle": Color(0.03, 0.17, 0.30), "horizon": Color(0.50, 0.37, 0.34),
		"ground": Color(0.05, 0.13, 0.22), "moon_direction": Vector3(-0.40, 0.22, -0.90), "moon_colour": Color(1.0, 0.95, 0.84),
		"star_energy": 0.8,
	}, {
		"ambient": Color(0.36, 0.62, 0.86), "ambient_energy": 0.40,
		"fog": Color(0.16, 0.26, 0.36), "fog_begin": 130.0, "fog_end": 760.0, "fog_amount": 0.85,
		"key": Color(0.74, 0.86, 1.0), "key_energy": 0.62, "key_angles": Vector3(-42, -52, 0),
	})


# --- Ground and roads -----------------------------------------------------

func _land() -> void:
	var kit := MeshKit.new()
	var snow := Color(0.62, 0.66, 0.82)
	for side: float in [-1.0, 1.0]:
		var near := BANK.x if side < 0.0 else BANK.y
		var at := Vector3(0, -5, near + side * 450)
		kit.box(at, Vector3(1800, 10, 900), snow)
		solid(at, Vector3(1800, 10, 900))
		kit.box(Vector3(0, -2.5, near - side * 0.4), Vector3(1800, 6.4, 1.4), STONE)
		kit.box(Vector3(0, 0.9, near - side * 0.4), Vector3(1800, 0.5, 1.8), SNOW)
		for i in 44:
			var x := (i - 21.5) * 15.0
			kit.cylinder(Vector3(x, 1.0, near - side * 0.4), 0.14, 0.1, 3.2, 6, Color(0.14, 0.16, 0.24))
			kit.ellipsoid(Vector3(x, 4.4, near - side * 0.4), Vector3.ONE * 0.34, Color(1.0, 0.80, 0.5), 1.0, 4, 6)
			string_lights(Vector3(x, 4.0, near - side * 0.4), Vector3(x + 15, 4.0, near - side * 0.4), 1.3, 1.5)
			pool(Vector3(x, -3.35, near - side * 5.0), 7.0, Color(1.0, 0.55, 0.3))
	add_kit(kit)
	var water := PlaneMesh.new()
	water.size = Vector2(1800, 50)
	water.subdivide_width = 180
	water.subdivide_depth = 6
	water.material = RegionModels.shader_material("water", {
		"deep": Color(0.03, 0.14, 0.26), "sheen": Color(0.42, 0.46, 0.56), "wave_height": 0.12, "foam": 0.0})
	add_mesh(water, Transform3D(Basis.IDENTITY, Vector3(0, -3.6, 90)), self, false)
	solid(Vector3(0, -6, 90), Vector3(1800, 4.4, 50))
	_boats()


func _boats() -> void:
	for i in 3:
		var kit := MeshKit.new()
		kit.soft_box(Vector3(0, 0.5, 0), Vector3(4.4, 1.8, 15), 0.7, [Color(0.75, 0.15, 0.16), Color(0.12, 0.40, 0.34), Color(0.92, 0.88, 0.80)][i])
		kit.box(Vector3(0, 2.2, 1), Vector3(3.4, 1.8, 9), Color(0.95, 0.93, 0.90))
		kit.box(Vector3(0, 2.3, 1), Vector3(3.5, 0.9, 8), Color(1.0, 0.72, 0.38), 1.0)
		kit.soft_box(Vector3(0, 3.3, 1), Vector3(3.9, 0.4, 9.6), 0.15, SNOW)
		for k in 9:
			kit.ellipsoid(Vector3(0, 4.0 + absf(k - 4) * 0.12, k * 1.7 - 6.8), Vector3.ONE * 0.18, FAIRY[k % 5], 1.0, 4, 6)
		var node := add_kit(kit)
		var points := [Vector3(-420, -3.5, 82), Vector3(0, -3.5, 82), Vector3(420, -3.5, 82), Vector3(450, -3.5, 90),
			Vector3(420, -3.5, 98), Vector3(0, -3.5, 98), Vector3(-420, -3.5, 98), Vector3(-450, -3.5, 90)]
		remove_child(node)
		ride(node, smooth_curve(points, true), 330.0 + i * 610.0, 4.0)


func _in_park(x: float, z: float) -> bool:
	return absf(x) < 54.0 and z > -59.0 and z < -1.0


func _roads() -> void:
	for k in range(-5, 6):
		for t in range(-25, 26):
			var a := k * PITCH
			var b := t * TILE
			var junction := t % 5 == 0
			if junction:
				var z := b
				if not (z > BANK.x and z < BANK.y):
					_add_model("road_junction", place(Vector3(a, 0, z), 0, 6.0), 0.0, "none")
				continue
			var beside := absi(t) % 5 == 1 or absi(t) % 5 == 4
			var id := "road_straight_crossing" if beside else "road_straight"
			if not _in_park(a, b) and not (b > BANK.x - 6 and b < BANK.y + 6):
				_add_model(id, place(Vector3(a, 0, b), 0, 6.0), 0.0, "none")
			_add_model(id, place(Vector3(b, 0, a), PI * 0.5, 6.0), 0.0, "none")
			if absi(t) % 5 == 2 and absf(a) < 301:
				if not _in_park(a, b) and not (b > BANK.x - 6 and b < BANK.y + 6):
					_street_light(Vector3(a + 5.3, 0.6, b), 0.0)
				_street_light(Vector3(b, 0.6, a - 5.3), PI * 0.5)
				_garland(a, b)


func _street_light(at: Vector3, yaw: float) -> void:
	_add_model("streetlight", place(at, yaw, 6.0), 0.0, "streetlight")
	var lit := at + Basis(Vector3.UP, yaw) * Vector3(-1.3, 0, 0)
	pool(Vector3(lit.x, 0.72, lit.z), 8.0, Color(1.0, 0.64, 0.34))
	bulb(lit + Vector3.UP * 5.3, Color(1.0, 0.78, 0.48), 0.3)


## Christmas lights strung across the streets near the middle.
func _garland(a: float, b: float) -> void:
	if Vector2(a, b).length() > 215.0 or _in_park(a, b) or (b > BANK.x - 6 and b < BANK.y + 6):
		return
	string_lights(Vector3(a - 6.5, 9, b), Vector3(a + 6.5, 9, b), 1.4, 0.8)


# --- Blocks ---------------------------------------------------------------

func _place_houses() -> void:
	for spot: Array in HOUSES:
		var at := _block_centre(spot[0], spot[1]) + Vector3(int(spot[2]) * 18.0, 0, int(spot[3]) * 18.0)
		add_house("city_house_" + str(spot[5]), at, deg_to_rad(spot[4]))
		_slots[Vector2i(roundi(at.x), roundi(at.z))] = true


## Tall in the north, low by the river so the view stays open.
func _target_height(at: Vector3) -> float:
	var centre := maxf(1.0 - Vector2(at.x, at.z + 150.0).length() / 210.0, 0.0)
	var high := 14.0 + centre * 62.0
	if at.z > 0.0:
		high = 15.0
	elif at.z > -120.0:
		high = minf(high, 32.0)
	return high


func _blocks() -> void:
	for i in range(-5, 5):
		for j in range(-5, 5):
			if j == RIVER_ROW:
				continue
			var c := _block_centre(i, j)
			if Vector2i(i, j) in SPECIAL:
				continue
			_roofs.box(c + Vector3.UP * 0.3, Vector3(48, 0.6, 48), Color(0.66, 0.70, 0.84))
			solid(c + Vector3.UP * 0.3, Vector3(48, 0.6, 48))
			for tx in 4:
				for tz in 4:
					if tx in [1, 2] and tz in [1, 2]:
						continue
					_fill_slot(c, tx, tz)
			for k in 3:
				_courtyard_tree(c + Vector3(rng.randf_range(-7, 7), 0.6, rng.randf_range(-7, 7)))


## The kit buildings only have a front, so these add windows to the blank back and end walls.
func _back_windows(letter: String) -> ArrayMesh:
	var half: float = {"A": 3.6, "C": 3.6, "B": 4.8, "D": 4.8}.get(letter, 6.0)
	var top := 2 if letter in "AB" else 3
	var kit := MeshKit.new()
	for f in top:
		var y := 3.0 + f * 3.9
		var columns := int(half * 2.0 / 2.6)
		for i in columns:
			_plain_window(kit, Vector3((i - (columns - 1) * 0.5) * 2.5, y, -3.6), Vector3.FORWARD)
		for s: float in [-1.0, 1.0]:
			for z: float in [-1.8, 1.4]:
				_plain_window(kit, Vector3(s * half, y, z), Vector3(s, 0, 0))
	return kit.commit(RegionModels.kit_material())


func _plain_window(kit: MeshKit, at: Vector3, out: Vector3) -> void:
	var yaw := atan2(out.x, out.z)
	var lit := rng.randf() < 0.5
	kit.box(at, Vector3(1.25, 1.75, 0.3), Color(0.72, 0.76, 0.86), 0.0, yaw)
	var light := Color(1.0, 0.62, 0.26).lerp(Color(1.0, 0.76, 0.42), rng.randf())
	kit.box(at + out * 0.06, Vector3(0.9, 1.4, 0.3), light if lit else Color(0.10, 0.13, 0.26), 0.75 if lit else 0.0, yaw)


func _fill_slot(centre: Vector3, tx: int, tz: int) -> void:
	var at := centre + Vector3((tx - 1.5) * TILE, 0, (tz - 1.5) * TILE)
	if _slots.has(Vector2i(roundi(at.x), roundi(at.z))):
		return
	# Keep neighbours and the lanes behind and ahead of each delivery roof lower than its deck.
	var cap := INF
	for house in _houses:
		var local := house.transform.affine_inverse() * at
		if Vector2(local.x, local.z).length() < 27.0 or (absf(local.x) < 14.0 and absf(local.z) < 75.0):
			cap = minf(cap, float(house.get("floors")) * 3.3 - 3.0)
	var yaw := 0.0
	if tz == 0:
		yaw = PI
	elif tz == 3:
		yaw = 0.0
	else:
		yaw = -PI * 0.5 if tx == 0 else PI * 0.5
	var height := _target_height(at) * rng.randf_range(0.65, 1.3)
	height = minf(height, cap)
	if height < 21.0:
		var letters := "AB" if cap < 15.0 else "ABCDEFGH"
		var letter := letters[rng.randi() % letters.length()]
		_add_model("building_" + letter, place(at, yaw, 6.0))
		_backs[letter + str(rng.randi() % 3)].append(place(at, yaw))
		solid(at + Vector3.UP * 7.0, Vector3(11.6, 14.0, 8.6) if absf(sin(yaw)) < 0.5 else Vector3(8.6, 14.0, 11.6))
		pool(at + Vector3.UP * 0.75 + Basis(Vector3.UP, yaw) * Vector3(0, 0, 5.0), 6.5, Color(1.0, 0.58, 0.30))
		return
	var glass := rng.randf() < 0.3
	var side := rng.randf_range(10.6, 11.8)
	height = snappedf(height, 3.3)
	var wall: Color = GLASS[rng.randi() % 3] if glass else WALLS[rng.randi() % 6]
	tower(at + Vector3.UP * 0.6, Vector3(side, height, side), wall, 1.0 if glass else float(rng.randi() % 2) * 2.0)
	if height > 34.0 and height + 9.9 < cap and rng.randf() < 0.6:
		tower(at + Vector3.UP * (0.6 + height), Vector3(side * 0.66, 9.9, side * 0.66), wall, 2.0, 0.0)
		height += 9.9
	_roof_clutter(at + Vector3.UP * (0.6 + height), side, wall)


func _roof_clutter(at: Vector3, side: float, wall: Color) -> void:
	var pick := rng.randf()
	if pick < 0.3:
		_roofs.cylinder(at + Vector3(1.5, 1.6, 1.0), 1.3, 1.2, 2.2, 9, Color(0.45, 0.26, 0.22))
		_roofs.cylinder(at + Vector3(1.5, 3.8, 1.0), 1.5, 0.05, 1.0, 9, SNOW)
		for s: float in [-0.8, 0.8]:
			_roofs.box(at + Vector3(1.5 + s, 1.0, 1.0), Vector3(0.2, 1.4, 1.6), Color(0.2, 0.2, 0.28))
	elif pick < 0.5:
		_roofs.beam(at, at + Vector3.UP * 7.0, 0.14, Color(0.3, 0.32, 0.42))
		_roofs.ellipsoid(at + Vector3.UP * 7.2, Vector3.ONE * 0.35, Color(1.0, 0.2, 0.2), 1.0, 4, 6)
	elif pick < 0.8:
		_roofs.box(at + Vector3(-1, 1.2, -1), Vector3(side * 0.4, 2.0, side * 0.4), wall.lightened(0.1))
		_roofs.box(at + Vector3(-1, 2.3, -1), Vector3(side * 0.44, 0.35, side * 0.44), SNOW)
	else:
		for s: float in [-1.0, 1.0]:
			var e := side * 0.5 + 0.2
			string_lights(at + Vector3(-e, 0.6, s * e), at + Vector3(e, 0.6, s * e), 0.0, 1.4, WARM)
			string_lights(at + Vector3(s * e, 0.6, -e), at + Vector3(s * e, 0.6, e), 0.0, 1.4, WARM)


## Simple towers beyond the grid close off the horizon.
func _skyline() -> void:
	for i in range(-11, 12):
		for j in range(-11, 9):
			var at := Vector3((i + 0.5) * 58.0, 0, (j + 0.5) * 58.0)
			var r := maxf(absf(at.x), absf(at.z))
			if r < 318.0 or absf(at.z - 90.0) < 48.0:
				continue
			for k in (1 if r < 330.0 else 2):
				var size := Vector3(rng.randf_range(16, 25), rng.randf_range(16, 46), rng.randf_range(18, 40))
				if at.z < -300.0:
					size.y *= rng.randf_range(1.2, 2.6)
				var p := at + (Vector3(k * 28.0 - 14.0, 0, rng.randf_range(-6, 6)) if r > 330.0 else at.normalized() * 9.0)
				_boxes.append(Transform3D(Basis.from_scale(size), p))
				_box_colours.append(WALLS[rng.randi() % 6])
				_box_info.append(Color(float(rng.randi() % 3), 0.55, rng.randf(), 0))


# --- Traffic --------------------------------------------------------------

## Cars share one speed and 60 m slots, half a slot apart on crossing roads, so they never meet at junctions.
func _traffic() -> void:
	var names := ["car_taxi", "car_sedan", "car_hatchback", "car_stationwagon", "car_police"]
	var routes: Array[Dictionary] = []
	for k in range(-5, 6):
		routes.append({"across": true, "at": k * PITCH})
	for x: float in [-120.0, 120.0]:
		routes.append({"across": false, "at": x})
	for route in routes:
		for way: float in [-1.0, 1.0]:
			for slot in 11:
				if rng.randf() < 0.45:
					_cars.append({"across": route["across"], "at": route["at"], "way": way,
						"slot": slot * PITCH + (0.0 if route["across"] else PITCH * 0.5), "kind": rng.randi() % 5, "id": 0})
	var counts := [0, 0, 0, 0, 0]
	for car in _cars:
		car["id"] = counts[car["kind"]]
		counts[car["kind"]] += 1
	for i in 5:
		_car_meshes.append(_moving(RegionModels.toy("city", names[i], 0.0, "car"), counts[i]))
	var lights := MeshKit.new()
	for s: float in [-0.85, 0.85]:
		lights.box(Vector3(s, 0.75, 2.78), Vector3(0.5, 0.3, 0.16), Color(1.0, 0.94, 0.75), 1.0)
		lights.box(Vector3(s, 0.8, -2.78), Vector3(0.5, 0.26, 0.16), Color(1.0, 0.12, 0.10), 1.0)
	_car_meshes.append(_moving(lights.commit(RegionModels.kit_material()), _cars.size()))
	var glow := PlaneMesh.new()
	glow.size = Vector2(6, 11)
	glow.center_offset = Vector3(0, 0.12, 7)
	glow.material = RegionModels.shader_material("pool", {"energy": 0.55})
	_car_meshes.append(_moving(glow, _cars.size()))
	for i in _cars.size():
		_car_meshes[6].set_instance_color(i, Color(1.0, 0.90, 0.68))


func _moving(mesh: Mesh, count: int) -> MultiMesh:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = mesh is PlaneMesh
	multi.mesh = mesh
	multi.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.custom_aabb = AABB(Vector3(-340, 0, -340), Vector3(680, 5, 680))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return multi


func _animate(delta: float) -> void:
	_travel = fposmod(_travel + delta * 8.0, 660.0)
	for i in _cars.size():
		var car := _cars[i]
		var way: float = car["way"]
		var along := (fposmod(float(car["slot"]) + _travel, 660.0) - 330.0) * way
		var lane: float = car["at"]
		# Keep to the left.
		var at := Vector3(along, 0.72, lane - way * 2.3) if car["across"] else Vector3(lane + way * 2.3, 0.72, along)
		var yaw := (PI * 0.5 * way) if car["across"] else (0.0 if way > 0.0 else PI)
		var turn := Basis(Vector3.UP, yaw)
		_car_meshes[car["kind"]].set_instance_transform(car["id"], Transform3D(turn.scaled(Vector3.ONE * 5.4), at))
		_car_meshes[5].set_instance_transform(i, Transform3D(turn, at))
		_car_meshes[6].set_instance_transform(i, Transform3D(turn, at))


func _flush() -> void:
	add_instances(RegionModels.facade_mesh(), _boxes, _box_colours, true, _box_info, 200.0)
	for key: Array in _models:
		var id: String = key[0]
		add_instances(RegionModels.toy("city", id, key[1], key[2]), _models[key], PackedColorArray(),
			not id.begins_with("road"), PackedColorArray(), 200.0)
	for letter in "ABCDEFGH":
		for k in 3:
			add_instances(_back_windows(letter), _backs[letter + str(k)], PackedColorArray(), false, PackedColorArray(), 200.0)
	add_kit(_roofs)
