class_name SceneryRegion
extends RegionWorld
## Shared tools for the procedural regions: terrain, scatter, lights, collision, sky and ambient life.
## Layouts use a fixed seed, so houses never move between runs.

const FAIRY := [Color(1.0, 0.25, 0.2), Color(0.25, 0.95, 0.35), Color(0.3, 0.55, 1.0), Color(1.0, 0.8, 0.25),
	Color(1.0, 0.45, 0.8)]
const WARM := [Color(1.0, 0.72, 0.36), Color(1.0, 0.82, 0.52)]
const SNOW := Color(0.90, 0.95, 1.0)
const CHUNK := 130.0

var rng := RandomNumberGenerator.new()
var body: StaticBody3D

var _heights := PackedFloat32Array()
var _side := 0
var _cell := 4.0
var _half := 0.0
var _houses: Array[DeliveryHouse] = []
var _taken: Array[Vector3] = []  ## x, z and radius of occupied ground.
var _bulbs: Array[Transform3D] = []
var _bulb_colours := PackedColorArray()
var _pools: Array[Transform3D] = []
var _pool_colours := PackedColorArray()
var _riders: Array[Dictionary] = []
var _drift: GPUParticles3D
var _skaters: MultiMesh
var _rink := Transform3D.IDENTITY
var _clock := 0.0


func begin(fixed_seed: int) -> void:
	rng.seed = fixed_seed
	body = StaticBody3D.new()
	body.name = "Solids"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)


## Call last: uploads everything that was collected.
func finish() -> void:
	add_instances(RegionModels.bulb_mesh(), _bulbs, _bulb_colours, false)
	var quad := PlaneMesh.new()
	quad.size = Vector2(2, 2)
	quad.material = RegionModels.shader_material("pool")
	add_instances(quad, _pools, _pool_colours, false)


func _process(delta: float) -> void:
	for rider in _riders:
		var path: Path3D = rider["path"]
		var length := path.curve.get_baked_length()
		rider["at"] = fposmod(float(rider["at"]) + float(rider["speed"]) * delta, length)
		(rider["node"] as Node3D).transform = path.curve.sample_baked_with_rotation(rider["at"], true, false)
	if _drift:
		var camera := get_viewport().get_camera_3d()
		if camera:
			_drift.global_position = camera.global_position - camera.global_basis.z * 26.0
	if _skaters:
		_clock += delta
		for i in _skaters.instance_count:
			var lane := 0.45 + 0.5 * fposmod(i * 0.618, 1.0)
			var a := _clock * (0.22 + 0.16 * fposmod(i * 0.377, 1.0)) + i * 2.4
			var at := Vector3(cos(a) * lane, 0, sin(a) * lane)
			var ahead := Vector3(-sin(a), 0, cos(a))
			var lean := Basis(Vector3.UP, atan2(ahead.x, ahead.z)) * Basis(Vector3.BACK, sin(_clock * 2.6 + i) * 0.14)
			_skaters.set_instance_transform(i, Transform3D(lean, _rink * at))
	_animate(delta)


func _animate(_delta: float) -> void:
	pass


# --- Ground ---------------------------------------------------------------

## height.call(x, z) -> float, tint.call(x, z, height) -> Color
func build_terrain(size: float, cell: float, height: Callable, tint: Callable, material: Material) -> void:
	_cell = cell
	_side = int(size / cell) + 1
	_half = (_side - 1) * cell * 0.5
	_heights.resize(_side * _side)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var index := PackedInt32Array()
	for j in _side:
		for i in _side:
			var x := i * cell - _half
			var z := j * cell - _half
			var h: float = height.call(x, z)
			_heights[j * _side + i] = h
			verts.append(Vector3(x, h, z))
			colours.append(tint.call(x, z, h))
	for j in _side:
		for i in _side:
			var left := _heights[j * _side + maxi(i - 1, 0)]
			var right := _heights[j * _side + mini(i + 1, _side - 1)]
			var back := _heights[maxi(j - 1, 0) * _side + i]
			var front := _heights[mini(j + 1, _side - 1) * _side + i]
			normals.append(Vector3(left - right, 2.0 * cell, back - front).normalized())
	for j in _side - 1:
		for i in _side - 1:
			var a := j * _side + i
			index.append_array([a, a + 1, a + _side, a + 1, a + _side + 1, a + _side])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	add_mesh(mesh, Transform3D.IDENTITY).name = "Terrain"
	var field := HeightMapShape3D.new()
	field.map_width = _side
	field.map_depth = _side
	var scaled := PackedFloat32Array()
	for h in _heights:
		scaled.append(h / cell)
	field.map_data = scaled
	var shape := CollisionShape3D.new()
	shape.shape = field
	shape.scale = Vector3.ONE * cell
	body.add_child(shape)


## Height of the ground mesh, matching its triangles.
func ground(x: float, z: float) -> float:
	if _side == 0:
		return 0.0
	var fx := clampf((x + _half) / _cell, 0.0, _side - 1.001)
	var fz := clampf((z + _half) / _cell, 0.0, _side - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var h10 := _heights[j * _side + i + 1]
	var h01 := _heights[(j + 1) * _side + i]
	if u + v <= 1.0:
		var h00 := _heights[j * _side + i]
		return h00 + (h10 - h00) * u + (h01 - h00) * v
	var h11 := _heights[(j + 1) * _side + i + 1]
	return h11 + (h01 - h11) * (1.0 - u) + (h10 - h11) * (1.0 - v)


func on_ground(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, ground(x, z) + lift, z)


func slope(x: float, z: float) -> float:
	return maxf(absf(ground(x + 3, z) - ground(x - 3, z)), absf(ground(x, z + 3) - ground(x, z - 3))) / 6.0


## Flat strip that follows a curve over the ground.
func ribbon(kit: MeshKit, curve: Curve3D, width: float, colour: Color, lift := 0.14, on_terrain := true) -> void:
	var length := curve.get_baked_length()
	var steps := maxi(int(length / 2.0), 1)
	var before: Array[Vector3] = []
	for i in steps + 1:
		var xf := curve.sample_baked_with_rotation(length * i / steps)
		var row: Array[Vector3] = []
		for k in 5:
			var p := xf.origin + xf.basis.x * width * (k / 4.0 - 0.5)
			if on_terrain:
				p.y = ground(p.x, p.z)
			row.append(p + Vector3.UP * (lift - (0.1 if k == 0 or k == 4 else 0.0)))
		if i > 0:
			kit._set_colour(colour, 0.0)
			for k in 4:
				var below := (row[k] + before[k + 1]) * 0.5 - Vector3.UP * 5.0
				kit._quad(before[k], before[k + 1], row[k + 1], row[k], below)
		before = row


static func smooth_curve(points: Array, closed := false) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 1.0
	var n := points.size()
	for i in n + (1 if closed else 0):
		var here: Vector3 = points[i % n]
		var last: Vector3 = points[(i - 1 + n) % n] if closed or i > 0 else here
		var next: Vector3 = points[(i + 1) % n] if closed or i < n - 1 else here
		var handle := (next - last) / 6.0
		curve.add_point(here, -handle, handle)
	return curve


# --- Occupancy ------------------------------------------------------------

func claim(x: float, z: float, radius: float) -> void:
	_taken.append(Vector3(x, z, radius))


func is_free(x: float, z: float, radius: float) -> bool:
	for spot in _taken:
		if Vector2(spot.x - x, spot.y - z).length_squared() < pow(spot.z + radius, 2.0):
			return false
	return true


## True inside the lane a sleigh uses to glide down to any delivery house.
func in_glide_path(x: float, z: float, margin := 0.0) -> bool:
	for house in _houses:
		var local := house.transform.affine_inverse() * Vector3(x, 0, z)
		if absf(local.x) < 5.0 + margin and local.z > 0.0 and local.z < 34.0 + margin:
			return true
	return false


func claim_curve(curve: Curve3D, radius: float) -> void:
	var length := curve.get_baked_length()
	for i in int(length / 5.0) + 1:
		var p := curve.sample_baked(i * 5.0)
		claim(p.x, p.z, radius)


# --- Building blocks ------------------------------------------------------

func add_mesh(mesh: Mesh, xf: Transform3D, parent: Node = self, shadows := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = xf
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func add_kit(kit: MeshKit, xf := Transform3D.IDENTITY, snow := 0.0, parent: Node = self) -> MeshInstance3D:
	return add_mesh(kit.commit(RegionModels.kit_material(snow)), xf, parent)


## Scatters one mesh through MultiMeshes, split into chunks so off-screen parts are culled.
func add_instances(mesh: Mesh, xfs: Array[Transform3D], colours := PackedColorArray(), shadows := true,
		custom := PackedColorArray(), chunk := CHUNK) -> void:
	var groups := {}
	for i in xfs.size():
		var key := Vector2i((Vector2(xfs[i].origin.x, xfs[i].origin.z) / chunk).round())
		if not groups.has(key):
			groups[key] = [] as Array[int]
		(groups[key] as Array[int]).append(i)
	for key: Vector2i in groups:
		var ids: Array[int] = groups[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = not colours.is_empty()
		multi.use_custom_data = not custom.is_empty()
		multi.mesh = mesh
		multi.instance_count = ids.size()
		for k in ids.size():
			multi.set_instance_transform(k, xfs[ids[k]])
			if multi.use_colors:
				multi.set_instance_color(k, colours[ids[k]])
			if multi.use_custom_data:
				multi.set_instance_custom_data(k, custom[ids[k]])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		if not shadows:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## Box collider centred on `at`.
func solid(at: Vector3, size: Vector3, yaw := 0.0) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	body.add_child(shape)


static func place(at: Vector3, yaw := 0.0, scale_by := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_by), at)


## Natural rock bridge between two feet, wide enough to fly under.
func rock_arch(from: Vector3, to: Vector3, rise: float, fat: float, colours: Array, snow := 0.0) -> void:
	var kit := MeshKit.new()
	for i in 19:
		var a := PI * i / 18.0
		var p := from.lerp(to, 0.5 - cos(a) * 0.5) + Vector3.UP * sin(a) * rise
		var r := lerpf(fat, fat * 0.62, sin(a))
		kit.rock(p, Vector3(r, r * 0.9, r), (colours[0] as Color).lerp(colours[1], rng.randf()), rng)
		solid(p, Vector3(r * 1.5, r * 1.4, r * 1.5))
	add_kit(kit, Transform3D.IDENTITY, snow)


# --- Lights ---------------------------------------------------------------

func bulb(at: Vector3, colour: Color, size := 0.16) -> void:
	_bulbs.append(Transform3D(Basis.from_scale(Vector3.ONE * size), at))
	_bulb_colours.append(colour)


func string_lights(a: Vector3, b: Vector3, sag := 1.0, spacing := 1.3, colours: Array = FAIRY, size := 0.16) -> void:
	var count := maxi(int(a.distance_to(b) / spacing), 1)
	for i in count + 1:
		var t := float(i) / count
		bulb(a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t), colours[i % colours.size()], size)


func pool(at: Vector3, radius: float, colour := Color(1.0, 0.68, 0.32)) -> void:
	_pools.append(Transform3D(Basis.from_scale(Vector3.ONE * radius), at))
	_pool_colours.append(colour)


func lamp(at: Vector3, colour: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = reach
	light.distance_fade_enabled = true
	light.distance_fade_begin = 260.0
	add_child(light)
	return light


## A decorated tree big enough to steer by.
func giant_tree(at: Vector3, height: float) -> void:
	var kit := MeshKit.new()
	var radius := height * 0.30
	kit.cylinder(at - Vector3.UP * 2, radius * 0.16, radius * 0.13, height * 0.16 + 2, 10, Color(0.42, 0.26, 0.16))
	var tiers := 6
	for i in tiers:
		var t := float(i) / tiers
		var y := at.y + height * (0.10 + 0.86 * t)
		var r := radius * (1.0 - t * 0.86)
		var tier := height * 0.86 / tiers * 1.75
		kit.cylinder(Vector3(at.x, y, at.z), r, r * 0.16, tier, 14, Color(0.07, 0.40, 0.24).lightened(t * 0.08), 0.0, false)
		for s in 14:
			var a := TAU * (s + 0.5) / 14.0
			kit.ellipsoid(Vector3(at.x + cos(a) * r * 0.94, y + 0.1, at.z + sin(a) * r * 0.94),
				Vector3(r * 0.16, 0.28 + r * 0.03, r * 0.16), SNOW, 0.0, 4, 6)
			if s % 2 == i % 2:
				var bauble := at + Vector3(cos(a) * r * 0.99, y - at.y + tier * 0.1, sin(a) * r * 0.99)
				kit.ellipsoid(bauble, Vector3.ONE * (0.35 + r * 0.05), FAIRY[(s + i) % 5], 0.35, 5, 8)
	kit.star(at + Vector3.UP * (height * 1.07), height * 0.075, Color(1.0, 0.86, 0.35))
	add_kit(kit)
	var turns := 7.0
	var count := int(height * 9)
	for i in count:
		var t := float(i) / count
		var a := t * TAU * turns
		var r := radius * 1.0 * (1.0 - t * 0.93) + 0.2
		bulb(at + Vector3(cos(a) * r, height * (0.12 + 0.88 * t), sin(a) * r), FAIRY[i % 5], 0.26)
	solid(at + Vector3.UP * height * 0.25, Vector3(radius * 1.3, height * 0.5, radius * 1.3))
	solid(at + Vector3.UP * height * 0.7, Vector3(radius * 0.6, height * 0.5, radius * 0.6))
	pool(at + Vector3.UP * 0.3, radius * 2.6, Color(1.0, 0.72, 0.4))
	lamp(at + Vector3.UP * height * 0.5 + Vector3(0, 0, radius * 1.4), Color(1.0, 0.75, 0.45), 5.0, height * 1.6)
	claim(at.x, at.z, radius + 3)


# --- Sky and air ----------------------------------------------------------

## sky: night_sky parameters. air: ambient, ambient_energy, fog, fog_begin, fog_end, key, key_energy, key_angles.
func set_mood(sky: Dictionary, air: Dictionary) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = RegionModels.shader_material("night_sky", sky)
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = air["ambient"]
	env.ambient_light_energy = air["ambient_energy"]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.1
	env.tonemap_white = 4.0
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for level in 7:
		env.set_glow_level(level, [0.0, 0.6, 0.9, 0.7, 0.35, 0.0, 0.0][level])
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = air["fog"]
	env.fog_depth_begin = air["fog_begin"]
	env.fog_depth_end = air["fog_end"]
	env.fog_depth_curve = 1.3
	env.fog_density = air.get("fog_amount", 0.8)
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.05
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = env
	add_child(world)
	var key := DirectionalLight3D.new()
	key.name = "KeyLight"
	key.light_color = air["key"]
	key.light_energy = air["key_energy"]
	key.rotation_degrees = air["key_angles"]
	key.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_max_distance = 260.0
	key.directional_shadow_split_1 = 0.28
	key.directional_shadow_fade_start = 0.75
	key.shadow_blur = 1.4
	key.shadow_opacity = 0.85
	add_child(key)


## Snow or motes that travel with the camera.
func add_drift(amount: int, colour: Color, size: float, fall: Vector3, glow := 1.0) -> void:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(45, 26, 45)
	process.direction = fall.normalized()
	process.spread = 18.0
	process.initial_velocity_min = fall.length() * 0.7
	process.initial_velocity_max = fall.length() * 1.3
	process.gravity = Vector3.ZERO
	process.scale_min = 0.5
	process.scale_max = 1.3
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.6
	process.turbulence_noise_scale = 4.0
	process.turbulence_influence_max = 0.12
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.albedo_color = Color(colour.r * glow, colour.g * glow, colour.b * glow, colour.a)
	material.albedo_texture = _soft_dot()
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 2.0
	material.distance_fade_max_distance = 7.0
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = material
	_drift = GPUParticles3D.new()
	_drift.name = "Drift"
	_drift.amount = amount
	_drift.lifetime = 9.0
	_drift.preprocess = 9.0
	_drift.process_material = process
	_drift.draw_pass_1 = quad
	_drift.visibility_aabb = AABB(Vector3(-90, -80, -90), Vector3(180, 160, 180))
	_drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drift)


func add_smoke(at: Vector3, colour := Color(0.75, 0.8, 0.95, 0.35), parent: Node = self, size := 2.4) -> void:
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.25, 1, 0.05)
	process.spread = 8.0
	process.initial_velocity_min = 1.4
	process.initial_velocity_max = 2.2
	process.gravity = Vector3(0.25, 0.05, 0.0)
	process.scale_min = 0.5
	process.scale_max = 1.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(1, 1))
	var grow_texture := CurveTexture.new()
	grow_texture.curve = grow
	process.scale_curve = grow_texture
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0))
	var fade_texture := GradientTexture1D.new()
	fade_texture.gradient = fade
	process.color_ramp = fade_texture
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_color = colour
	material.albedo_texture = _soft_dot()
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = material
	var smoke := GPUParticles3D.new()
	smoke.amount = 14
	smoke.lifetime = 6.0
	smoke.preprocess = 6.0
	smoke.process_material = process
	smoke.draw_pass_1 = quad
	smoke.position = at
	smoke.visibility_aabb = AABB(Vector3(-6, -2, -6), Vector3(22, 24, 12))
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(smoke)


static func _soft_dot() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 32
	texture.height = 32
	return texture


## Little bundled-up figures gliding round an oval rink.
func add_skaters(centre: Vector3, radii: Vector2, count: int) -> void:
	var kit := MeshKit.new()
	kit.cylinder(Vector3(0, 0.1, 0), 0.2, 0.17, 0.7, 6, Color(0.2, 0.22, 0.35))
	kit.cylinder(Vector3(0, 0.65, 0), 0.36, 0.2, 0.7, 8, Color.WHITE)
	kit.beam(Vector3(-0.25, 1.2, 0), Vector3(-0.6, 0.85, 0.15), 0.09, Color.WHITE)
	kit.beam(Vector3(0.25, 1.2, 0), Vector3(0.6, 0.85, -0.15), 0.09, Color.WHITE)
	kit.ellipsoid(Vector3(0, 1.52, 0), Vector3.ONE * 0.2, Color(0.90, 0.68, 0.54))
	kit.cylinder(Vector3(0, 1.6, 0), 0.22, 0.08, 0.28, 8, Color(0.95, 0.95, 0.95))
	_skaters = MultiMesh.new()
	_skaters.transform_format = MultiMesh.TRANSFORM_3D
	_skaters.use_colors = true
	_skaters.mesh = kit.commit(RegionModels.kit_material())
	_skaters.instance_count = count
	for i in count:
		_skaters.set_instance_color(i, (FAIRY[i % 5] as Color).lerp(Color.WHITE, 0.15))
	_rink = Transform3D(Basis.from_scale(Vector3(radii.x, 1, radii.y)), centre)
	var node := MultiMeshInstance3D.new()
	node.multimesh = _skaters
	node.custom_aabb = AABB(centre - Vector3(radii.x, 0, radii.y), Vector3(radii.x * 2, 2, radii.y * 2))
	add_child(node)


# --- Moving things and houses ---------------------------------------------

## Sends a node round a closed curve for ever, facing along it.
func ride(node: Node3D, curve: Curve3D, start: float, speed: float) -> void:
	var path := Path3D.new()
	path.curve = curve
	add_child(path)
	path.add_child(node)
	_riders.append({"path": path, "node": node, "at": start, "speed": speed})


## Instances a delivery house scene. `setup` runs before it enters the tree.
func add_house(scene: String, at: Vector3, yaw: float, setup := {}) -> DeliveryHouse:
	var house := (load("res://scenes/regions/houses/%s.tscn" % scene) as PackedScene).instantiate() as DeliveryHouse
	for key: String in setup:
		house.set(key, setup[key])
	house.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	add_child(house)
	_houses.append(house)
	return house
