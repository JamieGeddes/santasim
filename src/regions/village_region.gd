extends SceneryRegion
## Snowy alpine valley: a lakeside village inside a ring of peaks, a viaduct railway, a rock arch and an aurora.

const LAKE := Vector3(88, 1.6, 52)
const LAKE_SIZE := Vector2(56, 40)
const TRACK_Y := 20.0
const TRACK := Vector2(182, 152)
const SQUARE := Vector2(0, -8)
const CHURCH := Vector2(-58, -66)
const MILL := Vector2(104, -62)
const TOWER := Vector2(-196, -120)
const STONE := Color(0.50, 0.54, 0.64)
const TIMBER := Color(0.40, 0.24, 0.15)
const PATH := Color(0.72, 0.72, 0.80)

## x, z, heading in degrees, scene letter.
const HOUSES := [
	[-36, 16, 20, "b"], [34, -34, -35, "c"], [-18, -52, 160, "a"], [32, 22, 70, "a"],
	[-98, 34, 60, "b"], [-126, -14, -20, "d"], [-86, 78, 130, "a"],
	[-26, -126, 10, "c"], [42, -112, -25, "b"], [140, -34, 80, "c"],
	[-34, 104, -60, "c"], [34, 122, 30, "b"], [98, 116, 165, "a"],
	[-196, -40, 90, "b"], [176, 108, -120, "a"], [92, -186, 200, "a"], [-100, -168, 150, "b"],
]
const COLOURS := ["red", "green", "blue", "yellow"]

var _peaks: Array[Vector4] = []
var _pads: Array[Vector4] = []
var _noise := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()
var _roads: Array[Curve3D] = []
var _fan: Node3D
var _cabins: Array[Dictionary] = []


func _ready() -> void:
	begin(2512)
	_mood()
	_plan()
	build_terrain(960.0, 5.0, _height, _tint, RegionModels.shader_material("terrain"))
	_place_houses()
	_lake()
	_paths()
	_railway()
	_landmarks()
	_town()
	_forest()
	_cable_car()
	add_drift(1500, Color(1, 1, 1, 0.9), 0.17, Vector3(0.9, -2.2, 0.3))
	finish()


func _mood() -> void:
	set_mood({
		"top": Color(0.02, 0.05, 0.20), "middle": Color(0.05, 0.13, 0.40), "horizon": Color(0.20, 0.34, 0.68),
		"ground": Color(0.12, 0.20, 0.42), "moon_direction": Vector3(0.36, 0.215, -0.92), "aurora": 0.5,
	}, {
		"ambient": Color(0.34, 0.46, 0.92), "ambient_energy": 0.42,
		"fog": Color(0.13, 0.24, 0.54), "fog_begin": 140.0, "fog_end": 900.0, "fog_amount": 0.8,
		"key": Color(0.66, 0.78, 1.0), "key_energy": 0.62, "key_angles": Vector3(-34, 58, 0),
	})


# --- Terrain --------------------------------------------------------------

func _plan() -> void:
	_noise.seed = 7
	_noise.frequency = 0.008
	_ridge.seed = 11
	_ridge.frequency = 0.022
	# Ring of peaks (x, z, radius, height), highest at the far end of the opening view.
	for i in 22:
		var a := TAU * i / 22.0 + rng.randf_range(-0.08, 0.08)
		var far := 0.5 - 0.5 * cos(a - PI * 0.5 + PI)
		var r := rng.randf_range(345, 400)
		_peaks.append(Vector4(cos(a) * r, sin(a) * r, rng.randf_range(105, 140),
			rng.randf_range(80, 115) + 70.0 * far))
	# Crags inside the valley make a canyon and carry the arch.
	_peaks.append(Vector4(-218, 62, 48, 62))
	_peaks.append(Vector4(-190, 128, 44, 58))
	_peaks.append(Vector4(-212, -152, 80, 78))
	_peaks.append(Vector4(206, -92, 60, 70))
	_peaks.append(Vector4(16, -222, 58, 66))
	for spot: Array in HOUSES:
		_pads.append(Vector4(spot[0], spot[1], 13, _wild(spot[0], spot[1])))
	_pads.append(Vector4(SQUARE.x, SQUARE.y, 27, 7))
	_pads.append(Vector4(CHURCH.x, CHURCH.y, 13, 16))
	_pads.append(Vector4(MILL.x, MILL.y, 13, 15))


func _wild(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var h := 9.0 + _noise.get_noise_2d(x, z) * 9.0
	h += smoothstep(150.0, 300.0, r) * 26.0
	var jag := _ridge.get_noise_2d(x, z)
	for p in _peaks:
		var d := Vector2(x - p.x, z - p.y).length() / p.z
		if d < 1.0:
			var rise := pow(1.0 - d, 1.25) * p.w * (1.0 + jag * 0.35)
			h = maxf(h, h * 0.4 + rise + 4.0) if rise > 1.0 else h
	return h


func _height(x: float, z: float) -> float:
	var h := _wild(x, z)
	for p in _pads:
		var d := Vector2(x - p.x, z - p.y).length()
		if d < p.z + 16.0:
			h = lerpf(p.w, h, smoothstep(p.z, p.z + 16.0, d))
	# Keep a cutting clear for the railway.
	var ring := Vector2(x / TRACK.x, (z + 5.0) / TRACK.y).length()
	var off := absf(ring - 1.0) * 165.0
	if off < 22.0:
		h = minf(h, lerpf(TRACK_Y - 1.2, maxf(h, TRACK_Y - 1.2), smoothstep(6.0, 22.0, off)))
	# Lake basin, with a frozen river running out under the viaduct.
	var lake := Vector2((x - LAKE.x) / LAKE_SIZE.x, (z - LAKE.z) / LAKE_SIZE.y).length()
	h = lerpf(LAKE.y - 2.5, h, smoothstep(0.92, 1.45, lake))
	if x > LAKE.x:
		var mid := LAKE.z + sin((x - LAKE.x) * 0.03) * 12.0
		var bank := smoothstep(7.0, 30.0, absf(z - mid))
		h = lerpf(minf(h, LAKE.y - 2.0), h, maxf(bank, smoothstep(210.0, 260.0, x)))
	return h


func _tint(x: float, z: float, _h: float) -> Color:
	var n := _noise.get_noise_2d(x * 3.0, z * 3.0)
	return Color(0.80, 0.87, 0.98).lerp(Color(0.94, 0.96, 1.0), 0.5 + n)


# --- Village --------------------------------------------------------------

func _place_houses() -> void:
	for spot: Array in HOUSES:
		var at := on_ground(spot[0], spot[1])
		add_house("village_house_" + str(spot[3]), at, deg_to_rad(spot[2]))
		claim(at.x, at.z, 15)
		pool(at + Vector3.UP * 0.35, 13, Color(1.0, 0.62, 0.28))


func _lake() -> void:
	var ice := PlaneMesh.new()
	ice.size = Vector2(330, 130)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.78, 0.86, 0.90)
	material.roughness = 0.12
	material.metallic_specular = 0.7
	var frost := FastNoiseLite.new()
	frost.frequency = 0.02
	frost.fractal_octaves = 4
	var texture := NoiseTexture2D.new()
	texture.noise = frost
	texture.seamless = true
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.62, 0.80, 0.92))
	ramp.set_color(1, Color(1, 1, 1))
	texture.color_ramp = ramp
	material.albedo_texture = texture
	material.uv1_scale = Vector3(5, 2, 1)
	ice.material = material
	add_mesh(ice, Transform3D(Basis.IDENTITY, Vector3(LAKE.x + 105, LAKE.y, LAKE.z)), self, false)
	solid(Vector3(LAKE.x + 105, LAKE.y - 0.5, LAKE.z), Vector3(330, 1, 130))
	for i in 6:
		claim(LAKE.x - 38 + i * 15, LAKE.z, 40)
	for i in 14:
		claim(LAKE.x + 40 + i * 12, LAKE.z + sin((40 + i * 12) * 0.03) * 12, 16)
	# Skating rink ringed with lights.
	var last := Vector3.ZERO
	for i in 17:
		var a := TAU * i / 16.0
		var post := Vector3(LAKE.x - 14 + cos(a) * 21, LAKE.y, LAKE.z + sin(a) * 17)
		if i < 16:
			var kit := MeshKit.new()
			kit.cylinder(Vector3.ZERO, 0.12, 0.1, 4.2, 6, TIMBER)
			kit.ellipsoid(Vector3(0, 4.3, 0), Vector3.ONE * 0.3, Color(1.0, 0.8, 0.45), 1.0)
			add_kit(kit, place(post))
		if i > 0:
			string_lights(last + Vector3.UP * 4.2, post + Vector3.UP * 4.2, 0.8, 0.9)
		last = post
	add_skaters(Vector3(LAKE.x - 14, LAKE.y, LAKE.z), Vector2(19, 15), 18)
	pool(Vector3(LAKE.x - 14, LAKE.y + 0.12, LAKE.z), 28, Color(1.0, 0.75, 0.5))


func _paths() -> void:
	var lines := [
		[[-4, 215], [10, 165], [-6, 132], [8, 96], [-10, 60], [0, 22], [0, -8]],
		[[0, -8], [10, -40], [6, -84], [10, -130], [-40, -160], [-66, -148]],
		[[0, -8], [-34, -14], [-66, 6], [-104, 8], [-150, -22], [-172, -30]],
		[[0, -8], [44, -10], [78, -34], [116, -44], [150, -60]],
		[[-10, 60], [-54, 58], [-66, 6]],
		[[8, 96], [54, 104], [74, 124], [130, 122]],
	]
	var kit := MeshKit.new()
	for line: Array in lines:
		var points := []
		for p: Array in line:
			points.append(Vector3(p[0], 0, p[1]))
		var curve := smooth_curve(points)
		_roads.append(curve)
		ribbon(kit, curve, 5.0, PATH, 0.24)
		claim_curve(curve, 2.6)
	add_kit(kit).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cottages()
	_street_lamps()


## Homes line both sides of the lanes, facing them.
func _cottages() -> void:
	var groups := {}
	for curve in _roads:
		var length := curve.get_baked_length()
		var at := 8.0
		while at < length - 4.0:
			var xf := curve.sample_baked_with_rotation(at)
			for side: float in [-1.0, 1.0]:
				var out := xf.basis.x * side
				var p := xf.origin + out * rng.randf_range(9.5, 12.0)
				if not is_free(p.x, p.z, 4.6) or in_glide_path(p.x, p.z, 4.0) or slope(p.x, p.z) > 0.42 or rng.randf() < 0.12:
					continue
				var big := rng.randf() < 0.5
				var id := "building_home_%s_%s" % ["B" if big else "A", COLOURS[rng.randi() % 4]]
				if rng.randf() < 0.1:
					id = "building_tavern_" + str(COLOURS[rng.randi() % 4])
				var base := on_ground(p.x, p.z, -0.25)
				var yaw := atan2(-out.x, -out.z) + rng.randf_range(-0.2, 0.2)
				if not groups.has(id):
					groups[id] = [] as Array[Transform3D]
				(groups[id] as Array[Transform3D]).append(place(base, yaw, rng.randf_range(7.8, 8.8)))
				claim(p.x, p.z, 5.0)
				solid(base + Vector3.UP * 3.2, Vector3(6.4, 7.4, 7.0), yaw)
				pool(base + Vector3.UP * 0.5 - out * 4.0, 5.5, Color(1.0, 0.62, 0.28))
				if rng.randf() < 0.16:
					add_smoke(base + Basis(Vector3.UP, yaw) * Vector3(0, 8.4, -3.0))
			at += rng.randf_range(11.0, 14.0)
	for id: String in groups:
		add_instances(RegionModels.toy("village", id), groups[id])


func _street_lamps() -> void:
	var mesh := RegionModels.custom("lamp_post") if RegionModels.has_custom("lamp_post") else _lamp_mesh()
	var posts: Array[Transform3D] = []
	for curve in _roads:
		var length := curve.get_baked_length()
		var side := 1.0
		for i in int(length / 17.0):
			var xf := curve.sample_baked_with_rotation(6.0 + i * 17.0)
			side = -side
			var p := xf.origin + xf.basis.x * side * 3.4
			p = on_ground(p.x, p.z)
			posts.append(place(p))
			pool(p + Vector3.UP * 0.4, 6.5)
			bulb(p + Vector3.UP * 3.0, Color(1.0, 0.75, 0.4), 0.2)
	add_instances(mesh, posts)


func _lamp_mesh() -> ArrayMesh:
	var kit := MeshKit.new()
	kit.cylinder(Vector3.ZERO, 0.16, 0.08, 2.7, 6, Color(0.14, 0.17, 0.24))
	kit.box(Vector3(0, 2.95, 0), Vector3(0.42, 0.55, 0.42), Color(1.0, 0.75, 0.4), 1.0)
	kit.cylinder(Vector3(0, 3.22, 0), 0.4, 0.05, 0.35, 4, SNOW)
	return kit.commit(RegionModels.kit_material())


func _town() -> void:
	var centre := on_ground(SQUARE.x, SQUARE.y)
	giant_tree(centre, 27.0)
	var kit := MeshKit.new()
	# Fairy lights fan out from the tree to posts around the square.
	for i in 12:
		var a := TAU * i / 12.0
		var post := on_ground(centre.x + cos(a) * 21, centre.z + sin(a) * 21)
		kit.cylinder(post, 0.16, 0.12, 6, 6, TIMBER)
		string_lights(post + Vector3.UP * 6, centre + Vector3(cos(a) * 3.8, 15, sin(a) * 3.8), 2.2, 1.0)
		string_lights(post + Vector3.UP * 6, on_ground(centre.x + cos(a + TAU / 12) * 21,
			centre.z + sin(a + TAU / 12) * 21) + Vector3.UP * 6, 1.0, 1.0, WARM)
	add_kit(kit)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var at := on_ground(centre.x + cos(a) * 15.5, centre.z + sin(a) * 15.5)
		add_mesh(RegionModels.toy("village", "building_market_" + str(COLOURS[i % 4])), place(at, atan2(-cos(a), -sin(a)), 4.6))
	if RegionModels.has_custom("snowman"):
		for i in 5:
			var a := TAU * (i + 0.2) / 5.0
			add_mesh(RegionModels.custom("snowman"), place(on_ground(centre.x + cos(a) * 24, centre.z + sin(a) * 24), PI * 0.5 - a))
	claim(centre.x, centre.z, 23)


func _landmarks() -> void:
	var church := on_ground(CHURCH.x, CHURCH.y, -0.2)
	add_mesh(RegionModels.toy("village", "building_church_red"), place(church, 0.7, 15.0))
	solid(church + Vector3.UP * 7, Vector3(13, 14, 15), 0.7)
	solid(church + Vector3.UP * 11, Vector3(5, 24, 5), 0.7)
	claim(church.x, church.z, 14)
	pool(church + Vector3.UP * 0.5, 17)
	lamp(church + Basis(Vector3.UP, 0.7) * Vector3(0, 9, 13), Color(1.0, 0.7, 0.4), 3.0, 26)
	var mill := on_ground(MILL.x, MILL.y, -0.3)
	var yaw := 0.55
	var scaled := 12.0
	add_mesh(RegionModels.toy("village", "building_windmill_red", 1.0, "", "building_windmill_red"), place(mill, yaw, scaled))
	add_mesh(RegionModels.toy("village", "building_windmill_red", 1.0, "", "building_windmill_top_red"),
		place(mill + Vector3.UP * 0.69 * scaled, yaw, scaled))
	solid(mill + Vector3.UP * 8, Vector3(9, 17, 9), yaw)
	_fan = add_mesh(RegionModels.toy("village", "building_windmill_red", 1.0, "", "building_windmill_top_fan_red"),
		place(mill + Vector3.UP * 1.02 * scaled + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.36 * scaled), yaw, scaled))
	claim(mill.x, mill.z, 13)
	pool(mill + Vector3.UP * 0.5, 13)
	var tower := on_ground(TOWER.x, TOWER.y, -1.5)
	add_mesh(RegionModels.toy("village", "building_tower_A_blue"), place(tower, 0.9, 12.0))
	solid(tower + Vector3.UP * 13, Vector3(11, 27, 11), 0.9)
	claim(tower.x, tower.z, 10)
	bulb(tower + Vector3.UP * 30, Color(1, 0.8, 0.4), 0.7)
	rock_arch(on_ground(-214, 72, -8), on_ground(-194, 120, -8), 24.0, 8.0,
		[Color(0.34, 0.40, 0.56), Color(0.42, 0.48, 0.64)], 1.0)


# --- Railway --------------------------------------------------------------

func _railway() -> void:
	var points := []
	for i in 32:
		var a := TAU * i / 32.0
		points.append(Vector3(cos(a) * TRACK.x, TRACK_Y + 0.4, sin(a) * TRACK.y - 5.0))
	var curve := smooth_curve(points, true)
	claim_curve(curve, 6.5)
	var length := curve.get_baked_length()
	var bays := int(length / 21.0)
	var span := length / bays
	var stone := MeshKit.new()
	for i in bays:
		var p := curve.sample_baked(i * span)
		var q := curve.sample_baked(fposmod((i + 1) * span, length))
		var gap := q - p
		var xf := Transform3D(Basis(Vector3.UP, atan2(-gap.z, gap.x)), p - Vector3.UP * 0.5)
		var low := minf(ground(p.x, p.z), minf(ground(q.x, q.z), ground((p.x + q.x) / 2, (p.z + q.z) / 2)))
		if TRACK_Y - low > 4.0:
			stone.arch_span(xf, gap.length(), 4.2, TRACK_Y - low + 5.0, STONE, SNOW)
			var foot := p.y - low + 4.0
			solid(p - Vector3.UP * (foot * 0.5 + 0.4), Vector3(4.0, foot, 4.6), xf.basis.get_euler().y)
			solid(p + gap * 0.5 - Vector3.UP * 1.1, Vector3(gap.length(), 1.8, 4.6), xf.basis.get_euler().y)
		else:
			stone.box_at(xf * Transform3D(Basis.IDENTITY, Vector3(gap.length() * 0.5, -1.4, 0)),
				Vector3(gap.length() + 0.4, 3.2, 5.0), STONE)
		if i % 2 == 0:
			var post := xf * Vector3(0, 0.4, 2.3)
			stone.cylinder(post, 0.12, 0.1, 2.6, 5, TIMBER)
			bulb(post + Vector3.UP * 2.8, Color(1.0, 0.75, 0.4), 0.28)
	for side: float in [-0.75, 0.75]:
		for i in int(length / 4.0):
			var a := curve.sample_baked_with_rotation(i * length / int(length / 4.0))
			var b := curve.sample_baked_with_rotation(fposmod((i + 1) * length / int(length / 4.0), length))
			stone.beam(a.origin + a.basis.x * side + Vector3.UP * 0.12, b.origin + b.basis.x * side + Vector3.UP * 0.12,
				0.09, Color(0.32, 0.34, 0.42), 0.0, 4)
	add_kit(stone)
	_train(curve)


func _train(curve: Curve3D) -> void:
	var engine := MeshKit.new()
	var red := Color(0.78, 0.13, 0.14)
	var gold := Color(0.95, 0.72, 0.25)
	engine.box(Vector3(0, 0.9, 0), Vector3(2.0, 0.5, 6.4), Color(0.15, 0.17, 0.22))
	engine.tube(Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 1.95, 0.8)), 0.95, 0.95, 3.8, 12, red)
	engine.tube(Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 1.95, -2.9)), 1.02, 1.02, 0.25, 12, gold)
	engine.ellipsoid(Vector3(0, 2.3, -3.15), Vector3(0.36, 0.36, 0.2), Color(1.0, 0.9, 0.6), 1.0)
	engine.cylinder(Vector3(0, 2.7, -2.2), 0.28, 0.5, 1.2, 10, Color(0.15, 0.17, 0.22))
	engine.ellipsoid(Vector3(0, 2.9, -0.6), Vector3(0.45, 0.45, 0.45), gold)
	engine.box(Vector3(0, 2.3, 2.1), Vector3(2.2, 2.4, 2.1), red)
	engine.box(Vector3(0, 2.7, 2.1), Vector3(2.26, 0.9, 1.2), Color(1.0, 0.7, 0.35), 1.0)
	engine.soft_box(Vector3(0, 3.65, 2.1), Vector3(2.7, 0.4, 2.7), 0.15, SNOW)
	for side: float in [-1.0, 1.0]:
		for k in 4:
			engine.tube(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(side * 1.0 + 0.1, 0.62, -2.1 + k * 1.4)), 0.6, 0.6, 0.2, 10, gold)
	var at := 60.0
	var node := Node3D.new()
	add_kit(engine, Transform3D.IDENTITY, 0.0, node)
	add_smoke(Vector3(0, 4.0, -2.2), Color(0.9, 0.93, 1.0, 0.5), node, 3.2)
	ride(node, curve, at, 9.0)
	for i in 5:
		var coach := MeshKit.new()
		var paint: Color = [Color(0.12, 0.42, 0.28), Color(0.78, 0.13, 0.14)][i % 2]
		coach.box(Vector3(0, 0.8, 0), Vector3(2.0, 0.4, 6.8), Color(0.15, 0.17, 0.22))
		coach.box(Vector3(0, 2.1, 0), Vector3(2.3, 2.3, 6.6), paint)
		for k in 5:
			coach.box(Vector3(0, 2.4, (k - 2) * 1.25), Vector3(2.38, 0.95, 0.85), Color(1.0, 0.75, 0.4), 1.0)
		coach.soft_box(Vector3(0, 3.4, 0), Vector3(2.6, 0.5, 7.0), 0.2, SNOW)
		var wagon := Node3D.new()
		add_kit(coach, Transform3D.IDENTITY, 0.0, wagon)
		ride(wagon, curve, at - 7.4 * (i + 1), 9.0)


# --- Nature ---------------------------------------------------------------

func _forest() -> void:
	var kinds := [[], [], []]
	var density := FastNoiseLite.new()
	density.seed = 5
	density.frequency = 0.011
	for i in 9000:
		var a := rng.randf() * TAU
		var r := 40.0 + sqrt(rng.randf()) * 340.0
		var x := cos(a) * r
		var z := sin(a) * r
		var want := density.get_noise_2d(x, z) + smoothstep(120.0, 270.0, r) * 0.55 - 0.02
		if want < rng.randf_range(0.0, 0.35) or not is_free(x, z, 2.2) or in_glide_path(x, z, 2.0) or slope(x, z) > 0.75:
			continue
		var h := ground(x, z)
		if h > 118.0 or h < LAKE.y + 0.8:
			continue
		var s := rng.randf_range(6.5, 11.5)
		(kinds[[0, 0, 1, 1, 2][rng.randi() % 5]] as Array).append(place(Vector3(x, h - 0.1, z), rng.randf() * TAU, s))
	var meshes: Array[Mesh] = [RegionModels.toy("village", "tree_single_A"), RegionModels.toy("village", "tree_single_B"),
		RegionModels.toy("village", "tree_single_A")]
	var pine_scale := 1.0
	if RegionModels.has_custom("pine_snowy"):
		meshes[2] = RegionModels.custom("pine_snowy")
		pine_scale = 1.25 / maxf(meshes[2].get_aabb().size.y, 1.0)
	for k in 3:
		var xfs: Array[Transform3D] = []
		for xf: Transform3D in kinds[k]:
			xfs.append(xf.scaled_local(Vector3.ONE * pine_scale) if k == 2 else xf)
		add_instances(meshes[k], xfs, PackedColorArray(), true, PackedColorArray(), 170.0)


# --- Ambient life ---------------------------------------------------------

func _cable_car() -> void:
	var low := on_ground(-74, -112, 9)
	var high := on_ground(-172, -214, 12)
	var kit := MeshKit.new()
	for end: Vector3 in [low, high]:
		kit.box(end - Vector3.UP * 3.5, Vector3(5, 8, 5), Color(0.70, 0.30, 0.24))
		kit.soft_box(end + Vector3.UP * 0.8, Vector3(6.4, 0.9, 6.4), 0.3, SNOW)
		kit.box(end - Vector3.UP * 1.5, Vector3(5.1, 1.4, 3.0), Color(1.0, 0.72, 0.36), 1.0)
		solid(end - Vector3.UP * 3, Vector3(6, 9, 6))
		claim(end.x, end.z, 7)
	var side := (high - low).cross(Vector3.UP).normalized() * 1.8
	for s: float in [-1.0, 1.0]:
		kit.beam(low + side * s, high + side * s, 0.07, Color(0.16, 0.18, 0.25), 0.0, 4)
	add_kit(kit)
	for i in 6:
		var cabin := MeshKit.new()
		cabin.beam(Vector3.ZERO, Vector3(0, -1.6, 0), 0.07, Color(0.16, 0.18, 0.25))
		cabin.soft_box(Vector3(0, -2.7, 0), Vector3(2.0, 2.2, 2.4), 0.35, [FAIRY[0], FAIRY[2], FAIRY[3]][i % 3])
		cabin.box(Vector3(0, -2.4, 0), Vector3(2.06, 0.9, 1.7), Color(1.0, 0.78, 0.45), 1.0)
		cabin.box(Vector3(0, -2.4, 0), Vector3(1.4, 0.9, 2.46), Color(1.0, 0.78, 0.45), 1.0)
		var node := add_kit(cabin)
		_cabins.append({"node": node, "a": low, "b": high, "side": side, "t": i / 6.0})


func _animate(delta: float) -> void:
	_fan.rotate_object_local(Vector3.BACK, delta * 0.7)
	for cabin in _cabins:
		cabin["t"] = fposmod(float(cabin["t"]) + delta * 0.012, 1.0)
		var t := float(cabin["t"])
		var out := t < 0.5
		var along := t * 2.0 if out else 2.0 - t * 2.0
		(cabin["node"] as Node3D).position = (cabin["a"] as Vector3).lerp(cabin["b"], along) + (cabin["side"] as Vector3) * (1.0 if out else -1.0)
