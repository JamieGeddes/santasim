extends CoastLandmarks
## Warm festive seaside at violet dusk: a curved bay, terraces of white houses, a pier with a big wheel,
## a lighthouse on the western point and a sea arch to the east. The sea lies towards -Z.

## x, z, heading in degrees, scene letter.
const HOUSES := [
	[-22, 98, 0, "b"], [40, 112, 55, "a"], [-66, 112, -15, "c"], [88, 88, 30, "b"], [6, 152, 0, "d"],
	[-46, 176, 15, "a"], [58, 164, -20, "c"], [118, 132, 40, "d"], [-114, 92, -30, "a"], [-158, 62, -20, "b"],
	[164, 72, 15, "a"], [-132, 148, 0, "d"], [14, 200, 10, "b"], [204, 26, 35, "c"], [-200, 22, -40, "d"],
	[160, 150, 0, "b"], [-88, 200, -10, "c"],
]

var _noise := FastNoiseLite.new()
var _pads: Array[Vector4] = []
var _floats: Array[Dictionary] = []
var _gulls: MultiMesh
var _time := 0.0


func _ready() -> void:
	begin(77)
	_noise.seed = 21
	_noise.frequency = 0.010
	_mood()
	for spot: Array in HOUSES:
		_pads.append(Vector4(spot[0], spot[1], 11, _wild(spot[0], spot[1])))
	_pads.append(Vector4(CHURCH.x, CHURCH.y, 17, _wild(CHURCH.x, CHURCH.y) + 2.0))
	build_terrain(1000.0, 4.0, _height, _tint, RegionModels.shader_material("terrain", {
		"rock_low": Color(0.36, 0.27, 0.40), "rock_high": Color(0.50, 0.38, 0.52), "rock_start": 0.74, "rock_end": 0.60}))
	_sea()
	_place_houses()
	_promenade()
	_pier()
	_lighthouse()
	_church()
	_sea_arch()
	_town()
	_greenery()
	_boats()
	_birds()
	add_drift(420, Color(1.0, 0.72, 0.35, 0.9), 0.16, Vector3(0.6, 0.5, 0.4), 1.6)
	finish()


func _mood() -> void:
	set_mood({
		"top": Color(0.07, 0.05, 0.26), "middle": Color(0.22, 0.13, 0.48), "horizon": Color(0.62, 0.30, 0.56),
		"ground": Color(0.16, 0.12, 0.34), "dusk": Color(1.0, 0.42, 0.18), "dusk_energy": 0.8,
		"dusk_direction": Vector2(-0.55, 0.83), "moon_direction": Vector3(-0.36, 0.215, 0.90),
		"moon_colour": Color(1.0, 0.88, 0.76), "star_energy": 0.7,
	}, {
		"ambient": Color(0.60, 0.52, 0.95), "ambient_energy": 0.45,
		"fog": Color(0.46, 0.25, 0.50), "fog_begin": 160.0, "fog_end": 1100.0, "fog_amount": 0.75,
		"key": Color(1.0, 0.78, 0.66), "key_energy": 0.72, "key_angles": Vector3(-32, 118, 0),
	})


# --- Land and sea ---------------------------------------------------------

func _wild(x: float, z: float) -> float:
	var t := z - _shore(x)
	var h: float
	if t < 0.0:
		h = maxf(t * 0.10, -12.0)
	elif t < 26.0:
		h = t * 0.09
	else:
		h = 2.4
	if t > 44.0:
		var climb := (t - 44.0) * 0.30 + _noise.get_noise_2d(x, z) * 7.0 * smoothstep(44.0, 90.0, t)
		climb = maxf(climb, 0.0)
		var steps := climb / 4.6
		h = 2.4 + 4.6 * (floorf(steps) + smoothstep(0.70, 0.98, steps - floorf(steps)))
	# Hills behind the town.
	var back := smoothstep(220.0, 400.0, z + absf(x) * 0.35)
	h += back * (34.0 + _noise.get_noise_2d(x * 0.7, z * 0.7) * 62.0) if t > 60.0 else 0.0
	for point: Vector4 in [Vector4(LIGHTHOUSE.x, LIGHTHOUSE.y, 50, 13), Vector4(ARCH_A.x, ARCH_A.y, 24, 14), Vector4(ARCH_B.x, ARCH_B.y, 26, 17)]:
		var d := Vector2(x - point.x, z - point.y).length() / point.z
		if d < 1.0:
			h = maxf(h, lerpf(h, point.w, smoothstep(1.0, 0.45, d)))
	return h


func _height(x: float, z: float) -> float:
	var h := _wild(x, z)
	for p in _pads:
		var d := Vector2(x - p.x, z - p.y).length()
		if d < p.z + 7.0:
			h = lerpf(p.w, h, smoothstep(p.z, p.z + 7.0, d))
	return h


func _tint(x: float, z: float, h: float) -> Color:
	var n := _noise.get_noise_2d(x * 4.0, z * 4.0)
	var sand := Color(0.95, 0.78, 0.58).lerp(Color(0.86, 0.64, 0.50), clampf(0.5 + n, 0, 1))
	if h < 0.4:
		return sand.darkened(0.22)
	var grass := Color(0.30, 0.50, 0.36).lerp(Color(0.48, 0.54, 0.36), clampf(0.5 + n * 1.4, 0, 1))
	return sand.lerp(grass, smoothstep(2.3, 3.4, h))


func _sea() -> void:
	var lines := PackedFloat32Array([-2600, -1500, -900])
	for i in 101:
		lines.append(-500 + i * 10)
	lines.append_array([900, 1500, 2600])
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var index := PackedInt32Array()
	var rows := lines.size() - 25
	for j in rows:
		for i in lines.size():
			var x := lines[i]
			var z := lines[j]
			var inside := absf(x) <= 500.0 and z >= -500.0
			var depth := clampf(-ground(x, z) / 11.0, 0.0, 1.0) if inside else 1.0
			verts.append(Vector3(x, 0, z))
			normals.append(Vector3.UP)
			colours.append(Color(depth, 0, 0))
			if i > 0 and j > 0:
				var a := j * lines.size() + i
				var w := lines.size()
				index.append_array([a - w - 1, a - w, a - 1, a - w, a, a - 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, RegionModels.shader_material("water", {
		"deep": Color(0.10, 0.16, 0.42), "shallow": Color(0.16, 0.56, 0.62), "sheen": Color(1.0, 0.50, 0.48)}))
	add_mesh(mesh, Transform3D.IDENTITY, self, false)
	solid(Vector3(0, -2.5, -250), Vector3(2000, 4, 900))


# --- Town -----------------------------------------------------------------

func _place_houses() -> void:
	for spot: Array in HOUSES:
		var at := on_ground(spot[0], spot[1])
		add_house("coast_house_" + str(spot[3]), at, deg_to_rad(spot[2]))
		claim(at.x, at.z, 13)
		pool(at + Vector3.UP * 0.3, 12, LAMPLIGHT)


func _promenade() -> void:
	var kit := MeshKit.new()
	var points := []
	for i in 19:
		var x := -198.0 + i * 22.0
		points.append(Vector3(x, 0, _shore(x) + 34.0))
	var curve := smooth_curve(points)
	ribbon(kit, curve, 9.0, Color(0.88, 0.72, 0.62), 0.25)
	claim_curve(curve, 5.0)
	var length := curve.get_baked_length()
	# Palms wrapped in lights along the front, joined by garlands.
	var palms: Array[Transform3D] = []
	var last := Vector3.ZERO
	for i in int(length / 13.0):
		var xf := curve.sample_baked_with_rotation(5.0 + i * 13.0)
		for side: float in [-1.0, 1.0]:
			var p := xf.origin + xf.basis.x * side * 6.0
			var at := on_ground(p.x, p.z, -0.1)
			if absf(p.x - PIER_X) < 7.0 and p.z < _shore(p.x) + 34.0:
				continue
			_lit_palm(palms, at, rng.randf_range(1.35, 1.7))
			if side < 0.0:
				if i > 0 and last.distance_to(at) < 18.0:
					string_lights(last + Vector3.UP * 6.0, at + Vector3.UP * 6.0, 1.0, 0.8)
				last = at
		pool(xf.origin * Vector3(1, 0, 1) + Vector3.UP * (ground(xf.origin.x, xf.origin.z) + 0.5), 7.5, LAMPLIGHT)
	add_instances(RegionModels.custom("palm"), palms)
	# Lanes climbing the hill.
	for line: Array in [[[0, 74], [-6, 120], [28, 150], [22, 180], [40, 206], [64, 206]],
			[[-90, 58], [-88, 110], [-104, 140], [-104, 176], [-60, 206]], [[130, 40], [136, 90], [140, 122], [132, 160], [100, 190], [64, 206]]]:
		var lane := []
		for p: Array in line:
			lane.append(Vector3(p[0], 0, p[1]))
		var path := smooth_curve(lane)
		ribbon(kit, path, 4.0, Color(0.90, 0.78, 0.68), 0.3)
		claim_curve(path, 2.0)
		for i in int(path.get_baked_length() / 12.0):
			var xf := path.sample_baked_with_rotation(4.0 + i * 12.0)
			var p := xf.origin + xf.basis.x * 2.6 * (1.0 if i % 2 else -1.0)
			_lamp_post(kit, on_ground(p.x, p.z))
	add_kit(kit)
	# Striped beach huts, a sandy Christmas tree and a lifeguard's worth of parasols.
	var huts: Array[Transform3D] = []
	for i in 26:
		var x := -170.0 + i * 13.5
		if absf(x - PIER_X) < 14.0 or absf(x) < 10.0:
			continue
		var at := on_ground(x, _shore(x) + 21.0, -0.05)
		var facing := atan2(-(_shore(x + 1) - _shore(x - 1)) * 0.5, 1.0)
		huts.append(place(at, facing, 1.25))
		claim(at.x, at.z, 3)
		pool(at + Vector3(0, 0.25, -3), 4.5, LAMPLIGHT)
	add_instances(RegionModels.custom("beach_hut"), huts)
	giant_tree(on_ground(-2, _shore(0) + 12.0), 22.0)


func _lit_palm(list: Array[Transform3D], at: Vector3, size: float) -> void:
	list.append(place(at, rng.randf() * TAU, size))
	for k in 9:
		var a := k * 1.35
		bulb(at + Vector3(cos(a) * 0.36 * size, 0.5 + k * 0.42 * size, sin(a) * 0.36 * size), WARM[k % 2] if k % 3 else FAIRY[4], 0.13)


func _lamp_post(kit: MeshKit, at: Vector3) -> void:
	kit.cylinder(at, 0.1, 0.07, 3.0, 6, Color(0.20, 0.16, 0.26))
	kit.ellipsoid(at + Vector3.UP * 3.2, Vector3.ONE * 0.3, LAMPLIGHT, 1.0, 5, 8)
	pool(at + Vector3.UP * 0.35, 5.5, LAMPLIGHT)


## White houses packed along the terraces, all looking out to sea.
func _town() -> void:
	var groups := {"coast_house_a": [] as Array[Transform3D], "coast_house_b": [] as Array[Transform3D], "coast_house_c": [] as Array[Transform3D]}
	var tall := {"coast_house_a": 3.9, "coast_house_b": 6.6, "coast_house_c": 6.5}
	for row in 13:
		for col in 44:
			var x := -262.0 + col * 12.2 + rng.randf_range(-1.6, 1.6)
			var z := _shore(x) + 52.0 + row * 15.3 + rng.randf_range(-2, 2)
			if not is_free(x, z, 5.4) or in_glide_path(x, z, 4.5) or z > 262.0 or slope(x, z) > 1.1 or rng.randf() < 0.10 + row * 0.025:
				continue
			var id: String = groups.keys()[rng.randi() % 3]
			var size := rng.randf_range(1.0, 1.25)
			var low := minf(ground(x, z - 4), ground(x, z + 4))
			var at := Vector3(x, lerpf(low, ground(x, z), 0.5), z)
			var yaw := -atan((_shore(x + 1) - _shore(x - 1)) * 0.5) * 0.8 + rng.randf_range(-0.12, 0.12)
			(groups[id] as Array[Transform3D]).append(place(at, yaw, size))
			claim(x, z, 5.2)
			solid(at + Vector3.UP * float(tall[id]) * 0.5 * size, Vector3(8, float(tall[id]), 7.4) * size, yaw)
			pool(at + Basis(Vector3.UP, yaw) * Vector3(0, 0.5, -5.0), 5.0, LAMPLIGHT)
			if rng.randf() < 0.35:
				var y: float = float(tall[id]) * size
				var turn := Basis(Vector3.UP, yaw)
				string_lights(at + turn * Vector3(-3.6, y, -4.2) * size, at + turn * Vector3(3.6, y, -4.2) * size, 0.5, 0.8)
	for id: String in groups:
		add_instances(RegionModels.custom(id), groups[id])


# --- Nature and life ------------------------------------------------------

func _greenery() -> void:
	var cypress := MeshKit.new()
	cypress.cylinder(Vector3.ZERO, 0.2, 0.2, 1.0, 5, TIMBER)
	cypress.ellipsoid(Vector3(0, 4.4, 0), Vector3(1.15, 4.0, 1.15), Color(0.12, 0.34, 0.26), 0.0, 8, 8)
	var olive := MeshKit.new()
	olive.cylinder(Vector3.ZERO, 0.3, 0.2, 2.0, 5, TIMBER)
	olive.ellipsoid(Vector3(0, 3.0, 0), Vector3(2.1, 1.5, 2.1), Color(0.40, 0.52, 0.34), 0.0, 5, 8)
	olive.ellipsoid(Vector3(1.1, 3.5, 0.4), Vector3(1.4, 1.1, 1.4), Color(0.46, 0.58, 0.38), 0.0, 5, 8)
	var flowers := MeshKit.new()
	for i in 6:
		var a := i * 2.4
		flowers.ellipsoid(Vector3(cos(a) * 0.8, 0.6 + (i % 3) * 0.4, sin(a) * 0.8), Vector3(0.9, 0.7, 0.9),
			[Color(0.88, 0.22, 0.54), Color(0.95, 0.42, 0.66), Color(0.24, 0.48, 0.28)][i % 3], 0.0, 4, 7)
	var lists: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	for i in 5200:
		var x := rng.randf_range(-400, 400)
		var z := rng.randf_range(-130, 420)
		var t := z - _shore(x)
		if t < 40.0 or not is_free(x, z, 1.8) or in_glide_path(x, z, 1.0):
			continue
		var wild := z > 235.0 or absf(x) > 215.0
		if not wild and rng.randf() < 0.35:
			continue
		var kind := rng.randi() % 4
		if kind == 3:
			kind = 1 if wild else 2
		if rng.randf() < 0.05:
			kind = 3
		var size := rng.randf_range(0.8, 1.4) * (1.0 if not wild else 1.35)
		(lists[kind] as Array[Transform3D]).append(place(on_ground(x, z, -0.15), rng.randf() * TAU, size))
		if not wild:
			claim(x, z, 1.0)
	var material := RegionModels.kit_material()
	add_instances(cypress.commit(material), lists[0], PackedColorArray(), true, PackedColorArray(), 180.0)
	add_instances(olive.commit(material), lists[1], PackedColorArray(), true, PackedColorArray(), 180.0)
	add_instances(flowers.commit(material), lists[2], PackedColorArray(), false, PackedColorArray(), 180.0)
	add_instances(RegionModels.custom("palm"), lists[3], PackedColorArray(), true, PackedColorArray(), 180.0)


func _boats() -> void:
	var mesh := RegionModels.custom("sailing_boat")
	for i in 16:
		var x := rng.randf_range(-190, 200)
		var z := _shore(x) - rng.randf_range(38, 175)
		if absf(x - PIER_X) < 32.0 or Vector2(x, z).distance_to(ARCH_A) < 34.0 or Vector2(x, z).distance_to(ARCH_B) < 34.0 \
				or Vector2(x, z).distance_to(LIGHTHOUSE) < 52.0:
			continue
		var node := add_mesh(mesh, place(Vector3(x, 0, z), rng.randf() * TAU, rng.randf_range(1.3, 1.9)))
		var lights := MeshKit.new()
		for k in 9:
			lights.ellipsoid(Vector3(0, 7.2 - k * 0.62, -0.4 - k * 0.32), Vector3.ONE * 0.11, FAIRY[k % 5], 1.0, 3, 5)
			lights.ellipsoid(Vector3(0, 7.2 - k * 0.68, -0.2 + k * 0.32), Vector3.ONE * 0.11, FAIRY[(k + 2) % 5], 1.0, 3, 5)
		add_kit(lights, Transform3D.IDENTITY, 0.0, node)
		pool(Vector3(x, 0.55, z), 7, Color(1.0, 0.55, 0.30))
		_floats.append({"node": node, "home": node.transform, "phase": rng.randf() * TAU})
	# Paper lanterns drifting up from the bay.
	for i in 26:
		var kit := MeshKit.new()
		kit.cylinder(Vector3.ZERO, 0.75, 1.0, 1.9, 8, Color(1.0, 0.58, 0.24), 0.85)
		var node := add_kit(kit)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_floats.append({"node": node, "home": place(Vector3(rng.randf_range(-170, 190), rng.randf() * 100.0, rng.randf_range(-190, -20)),
			0.0, rng.randf_range(0.8, 1.4)), "phase": rng.randf() * TAU, "rise": rng.randf_range(0.6, 1.3)})


func _birds() -> void:
	var kit := MeshKit.new()
	kit.ellipsoid(Vector3.ZERO, Vector3(0.18, 0.16, 0.5), WHITE, 0.0, 4, 6)
	for s: float in [-1.0, 1.0]:
		kit.hexa([Vector3(0, 0, -0.2), Vector3(s * 0.8, 0.28, -0.12), Vector3(s * 0.8, 0.28, 0.14), Vector3(0, 0, 0.25),
			Vector3(0, 0.05, -0.2), Vector3(s * 0.8, 0.33, -0.12), Vector3(s * 0.8, 0.33, 0.14), Vector3(0, 0.05, 0.25)] as Array[Vector3], WHITE)
		kit.hexa([Vector3(s * 0.8, 0.28, -0.12), Vector3(s * 1.6, 0.12, 0.1), Vector3(s * 1.6, 0.12, 0.2), Vector3(s * 0.8, 0.28, 0.14),
			Vector3(s * 0.8, 0.33, -0.12), Vector3(s * 1.6, 0.15, 0.1), Vector3(s * 1.6, 0.15, 0.2), Vector3(s * 0.8, 0.33, 0.14)] as Array[Vector3],
			Color(0.6, 0.62, 0.7))
	_gulls = MultiMesh.new()
	_gulls.transform_format = MultiMesh.TRANSFORM_3D
	_gulls.mesh = kit.commit(RegionModels.kit_material())
	_gulls.instance_count = 24
	var node := MultiMeshInstance3D.new()
	node.multimesh = _gulls
	node.custom_aabb = AABB(Vector3(-260, 0, -200), Vector3(520, 60, 300))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _animate(delta: float) -> void:
	_time += delta
	_wheel.rotation.z = _time * 0.09
	for node in _gondolas:
		var a := float(node.get_meta("angle")) + _wheel.rotation.z
		node.position = WHEEL + Vector3(cos(a), sin(a), 0) * 19.0
		node.rotation.z = sin(_time * 1.3 + a) * 0.06
	_beam.rotation.y = -_time * 0.45
	for item in _floats:
		var phase := float(item["phase"])
		var home: Transform3D = item["home"]
		var node := item["node"] as Node3D
		if item.has("rise"):
			home.origin.y = fposmod(home.origin.y + _time * float(item["rise"]), 105.0) + 1.0
			home.origin.x += sin(_time * 0.2 + phase) * 4.0
			node.transform = home
		else:
			home.origin.y = sin(_time * 0.9 + phase) * 0.35 - 0.1
			node.transform = home.rotated_local(Vector3.BACK, sin(_time * 0.8 + phase) * 0.07)
	for i in _gulls.instance_count:
		var flock := floori(i / 8.0)
		var centre: Vector3 = [Vector3(LIGHTHOUSE.x, 42, LIGHTHOUSE.y), Vector3(PIER_X, 52, -60), Vector3(157, 46, -110)][flock]
		var a := _time * (0.22 + (i % 8) * 0.012) + i * 0.9
		var r := 20.0 + (i % 8) * 2.6
		var at := centre + Vector3(cos(a) * r, sin(_time * 0.7 + i) * 2.0 + (i % 3) * 2.0, sin(a) * r)
		var flap := 1.0 + sin(_time * 7.0 + i * 2.0) * 0.7 * maxf(sin(_time * 0.8 + i), 0.0)
		_gulls.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a + PI) * Basis(Vector3.BACK, 0.3) * Basis.from_scale(Vector3(1.3, 1.3 * flap, 1.3)), at))
