class_name DepotSet
extends Node3D
## Scenery: snowy yard, workshop and loading bay, pines, fairy lights, lamps, sky and falling snow.

const LIGHT_COLOURS: Array[Color] = [
	Color("ff5a4d"), Color("ffd257"), Color("5dff9b"), Color("62b4ff"), Color("ff8be0"),
]

var _bulbs: Array[Vector3] = []


func build(ice_patches: int) -> void:
	_build_sky()
	_build_ground(ice_patches)
	_build_bay()
	_build_village()
	_build_trees()
	_build_dressing()
	_build_bulbs()
	_build_walls()
	add_child(DepotEffects.snowfall())


## Repeats a model many times, one MultiMesh per mesh inside it.
static func scatter(parent: Node3D, model: Node3D, places: Array[Transform3D]) -> void:
	for source in DepotModels.meshes(model):
		var local := Transform3D.IDENTITY
		var walk: Node = source
		while walk != null:
			if walk is Node3D:
				local = (walk as Node3D).transform * local
			walk = walk.get_parent()
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = source.mesh
		multi.instance_count = places.size()
		for i in places.size():
			multi.set_instance_transform(i, places[i] * local)
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = source.material_override
		parent.add_child(node)
	model.free()


func _build_sky() -> void:
	var look := ShaderMaterial.new()
	look.shader = preload("res://src/depot/night_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = look
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6f8ae0")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.17, 0.42)
	env.fog_density = 0.011
	env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-48, -32, 0)
	moon.light_color = Color("b9ccff")
	moon.light_energy = 0.5
	moon.shadow_enabled = true
	moon.shadow_blur = 1.5
	moon.directional_shadow_max_distance = 60.0
	add_child(moon)
	var curtain := MeshInstance3D.new()
	var sheet := CylinderMesh.new()
	sheet.top_radius = 150.0
	sheet.bottom_radius = 150.0
	sheet.height = 62.0
	sheet.cap_top = false
	sheet.cap_bottom = false
	sheet.radial_segments = 64
	curtain.mesh = sheet
	curtain.position.y = 40.0
	var aurora := ShaderMaterial.new()
	aurora.shader = preload("res://src/depot/aurora.gdshader")
	curtain.material_override = aurora
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(curtain)


func _build_ground(ice_patches: int) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(300, 300)
	plane.subdivide_width = 150
	plane.subdivide_depth = 150
	var look := ShaderMaterial.new()
	look.shader = preload("res://src/depot/snow_ground.gdshader")
	var ground := DepotModels.part(self, plane, look)
	ground.extra_cull_margin = 10.0
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color("8fdcff")
	ice.roughness = 0.08
	ice.metallic_specular = 0.9
	ice.emission_enabled = true
	ice.emission = Color("2c7fb8")
	ice.emission_energy_multiplier = 0.35
	var rim := DepotModels.material(Color("f2f8ff"))
	for i in mini(ice_patches, DepotLayout.ICE.size()):
		var patch := DepotLayout.ICE[i]
		var at := Vector3(patch.x, 0.0, patch.y)
		DepotModels.part(self, DepotModels.cone(patch.z + 0.16, patch.z + 0.1, 0.03), rim, at)
		DepotModels.part(self, DepotModels.cone(patch.z, patch.z, 0.05), ice, at)
		for streak in 3:  # Skate marks.
			var mark := at + Vector3(0, 0.026, (streak - 1) * patch.z * 0.45)
			DepotModels.part(self, DepotModels.box(Vector3(patch.z * (1.0 - absf(streak - 1.0) * 0.35), 0.004, 0.05)), rim, mark, Vector3(0, 0.5, 0))


func _build_bay() -> void:
	var front := DepotLayout.BAY_FRONT
	var timber := DepotModels.material(Color("a63d33"))
	var trim := DepotModels.material(Color("f3e6cf"))
	var snow := DepotModels.material(Color("eef4ff"))
	var warm := DepotModels.material(Color("ffb655"), 1.3)
	DepotModels.part(self, DepotModels.box(Vector3(23, 3.4, 3.4)), timber, Vector3(0, 1.7, front - 1.72))
	DepotModels.part(self, DepotModels.box(Vector3(23.8, 0.42, 4.4)), snow, Vector3(0, 3.55, front - 1.6))
	DepotModels.part(self, DepotModels.box(Vector3(23.6, 0.22, 0.2)), trim, Vector3(0, 3.24, front + 0.32))
	for i in 9:
		DepotModels.part(self, DepotModels.box(Vector3(0.2, 3.3, 0.1)), trim, Vector3((i - 4) * 2.86, 1.6, front + 0.02))
	for pile in DepotLayout.PILES:
		DepotModels.part(self, DepotModels.box(Vector3(1.75, 1.75, 0.08)), trim, Vector3(pile.x, 1.35, front + 0.02))
		DepotModels.part(self, DepotModels.box(Vector3(1.45, 1.5, 0.1)), warm, Vector3(pile.x, 1.35, front + 0.04))
	DepotModels.part(self, DepotModels.box(Vector3(1.9, 2.6, 0.08)), trim, Vector3(0, 1.3, front + 0.03))
	DepotModels.part(self, DepotModels.box(Vector3(1.5, 2.35, 0.1)), warm, Vector3(0, 1.18, front + 0.05))
	for i in 24:  # Snow lumps soften the roof edge.
		DepotModels.part(self, DepotModels.ball(randf_range(0.28, 0.5)), snow, Vector3(-11.6 + i * 1.01, 3.5, front + randf_range(0.35, 0.55)))
	for x in [-8.0, 0.0, 8.0]:
		_glow(Vector3(x, 2.4, front + 2.2), Color("ffb060"), 3.2, 9.0)
	for i in 5:
		_swag(Vector3(-11.6 + i * 4.64, 3.2, front + 0.55), Vector3(-6.96 + i * 4.64, 3.2, front + 0.55), 0.35)


func _build_village() -> void:
	var workshop := DepotModels.make("workshop")
	var area := DepotModels.bounds(workshop)
	var size := clampf(15.0 / maxf(area.size.x, 1.0), 1.0, 1.8)
	workshop.scale = Vector3.ONE * size
	workshop.rotation.y = PI  # Models face -Z, the yard is to the south.
	workshop.position = Vector3(0, 0, DepotLayout.BAY_FRONT - 4.2 - area.size.z * size * 0.5)
	add_child(workshop)
	_glow(Vector3(0, 6, DepotLayout.BAY_FRONT - 1.0), Color("ffc070"), 2.5, 14.0)
	var homes := [
		["building_home_B_red", Vector3(-19.5, 0, -9.5), 0.7], ["building_home_A_green", Vector3(20, 0, -9), -0.7],
		["building_tavern_red", Vector3(-24, 0, 3), 1.3], ["building_home_B_green", Vector3(25.5, 0, -2.5), -1.1],
	]
	for home: Array in homes:
		var node := DepotModels.village(home[0])
		node.position = home[1]
		node.position.y = DepotLayout.ground_height(node.position.x, node.position.z) - 0.1
		node.rotation.y = home[2]
		add_child(node)
		_glow(node.position + node.basis.z.normalized() * 5.5 + Vector3.UP * 2.0, Color("ffb765"), 2.2, 8.0)


func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var places: Array[Transform3D] = []
	var tries := 0
	while places.size() < 150 and tries < 4000:
		tries += 1
		var x := rng.randf_range(-62, 62)
		var z := rng.randf_range(-66, 40)
		var in_yard := absf(x) < 16.5 and z > -26.0
		var at_home := absf(absf(x) - 21.5) < 7.5 and z > -16.0 and z < 9.5
		if in_yard or at_home:
			continue
		var size := rng.randf_range(0.8, 1.7)
		var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
		places.append(Transform3D(turn, Vector3(x, DepotLayout.ground_height(x, z) - 0.15, z)))
	scatter(self, DepotModels.make("pine_snowy"), places)


func _build_dressing() -> void:
	var canes: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		for i in (8 if side < 0.0 else 5):  # The right side stays open as the runway.
			var turn := Basis(Vector3.UP, 0.0 if side > 0.0 else PI)
			canes.append(Transform3D(turn, Vector3(side * 14.0, 0, -7.5 + i * 2.4)))
	scatter(self, DepotModels.make("candy_cane"), canes)
	for side in [-1.0, 1.0]:
		for i in (7 if side < 0.0 else 4):
			_swag(Vector3(side * 14.0, 1.25, -7.5 + i * 2.4), Vector3(side * 14.0, 1.25, -5.1 + i * 2.4), 0.4)
	for at: Vector3 in [Vector3(-13.6, 0, -8.6), Vector3(13.6, 0, -8.6), Vector3(-14.4, 0, 3.6), Vector3(14.6, 0, 2.6)]:
		var lamp := DepotModels.make("lamp_post")
		lamp.position = at
		add_child(lamp)
		_glow(at + Vector3(-signf(at.x) * 0.8, 3.0, 0.6), Color("ffc877"), 3.4, 10.0)
	for data: Array in [[Vector3(-12.2, 0, -6.6), 2.6], [Vector3(15.8, 0, -2.0), -1.9], [Vector3(-16.2, 0, 7.0), 2.0]]:
		var snowman := DepotModels.make("snowman")
		snowman.position = data[0]
		snowman.rotation.y = data[1]
		add_child(snowman)
	var stock := [
		["crate_A_big", Vector3(12.0, 0, -8.9)], ["crate_B_big", Vector3(12.2, 0, -7.0)], ["crate_A_small", Vector3(12.0, 1.7, -8.8)],
		["barrel", Vector3(-11.8, 0, -9.0)], ["barrel", Vector3(-10.9, 0, -9.7)], ["wheelbarrow", Vector3(5.7, 0, -8.6)],
	]
	for entry: Array in stock:
		var node := DepotModels.village(entry[0], 6.0 if entry[0] != "crate_A_small" else 5.0)
		node.position = entry[1]
		node.rotation.y = randf_range(-0.5, 0.5)
		add_child(node)
	if DepotModels.has_custom("sack"):
		for at: Vector3 in [Vector3(-5.8, 0, -9.4), Vector3(-6.5, 0, -8.6), Vector3(11.0, 0, -6.4)]:
			var sack := DepotModels.make("sack")
			sack.position = at
			add_child(sack)


## Hangs a sagging string of bulbs between two points.
func _swag(from: Vector3, to: Vector3, sag: float) -> void:
	var count := maxi(roundi(from.distance_to(to) / 0.42), 2)
	for i in count:
		var along := float(i) / count
		_bulbs.append(from.lerp(to, along) + Vector3.DOWN * sag * 4.0 * along * (1.0 - along))


func _build_bulbs() -> void:
	var look := ShaderMaterial.new()
	look.shader = preload("res://src/depot/fairy_lights.gdshader")
	var bulb := DepotModels.ball(0.085)
	bulb.radial_segments = 8
	bulb.rings = 5
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = bulb
	multi.instance_count = _bulbs.size()
	for i in _bulbs.size():
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, _bulbs[i]))
		multi.set_instance_color(i, LIGHT_COLOURS[i % LIGHT_COLOURS.size()])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _glow(at: Vector3, colour: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = reach
	add_child(light)


func _build_walls() -> void:
	var width := DepotLayout.HALF_WIDTH
	var depth := DepotLayout.SOUTH - DepotLayout.NORTH
	var middle := (DepotLayout.SOUTH + DepotLayout.NORTH) * 0.5
	for data: Array in [
		[Vector3(-width - 0.5, 1, middle), Vector3(1, 2, depth + 2)], [Vector3(width + 0.5, 1, middle), Vector3(1, 2, depth + 2)],
		[Vector3(0, 1, DepotLayout.NORTH - 0.5), Vector3(width * 2, 2, 1)], [Vector3(0, 1, DepotLayout.SOUTH + 0.5), Vector3(width * 2, 2, 1)],
	]:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var hull := BoxShape3D.new()
		hull.size = data[1]
		shape.shape = hull
		shape.position = data[0]
		body.add_child(shape)
		add_child(body)
