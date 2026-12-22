class_name NightBackdrop
extends Node3D
## A snowy village at night with fairy lights, falling snow and the sleigh crossing the moon.

const VILLAGE := "res://assets/models/village/%s.gltf"
## Model, position, turn in degrees, scale.
const PROPS := [
	["building_home_B_red", Vector3(9, 0, -15), -24.0, 8.0],
	["building_church_blue", Vector3(22, 0, -33), -18.0, 8.0],
	["building_home_A_green", Vector3(26, 0, -14), -52.0, 8.0],
	["building_home_A_yellow", Vector3(-2, 0, -36), 12.0, 8.0],
	["building_home_A_blue", Vector3(-19, 0, -29), 30.0, 8.0],
	["building_home_B_yellow", Vector3(42, 0, -30), -40.0, 8.0],
	["building_windmill_red", Vector3(-38, 0, -46), 34.0, 8.0],
	["building_home_A_red", Vector3(-46, 0, -28), 40.0, 8.0],
	["trees_A_large", Vector3(36, 0, -12), 0.0, 8.0],
	["trees_B_large", Vector3(-31, 0, -18), 60.0, 8.0],
	["trees_A_medium", Vector3(10, 0, -46), 20.0, 9.0],
	["trees_B_large", Vector3(-14, 0, -54), 100.0, 10.0],
	["trees_A_large", Vector3(36, 0, -56), 40.0, 10.0],
	["trees_A_large", Vector3(58, 0, -40), 10.0, 10.0],
	["trees_B_medium", Vector3(-60, 0, -44), 10.0, 10.0],
]
const FAIRY_COLOURS := [Color("ff5a4d"), Color("ffcb3d"), Color("57d977"), Color("5aa8ff")]
const MOON_AT := Vector3(95, 78, -230)
const VIEWPOINT := Vector3(0, 11, 24)  ## Where screens should put their camera, so the moon's halo lines up.

@export var with_sleigh := true

var _sleigh: SleighTeam
var _time := 0.0


func _ready() -> void:
	_add_sky()
	_add_ground()
	for prop: Array in PROPS:
		_add_prop(prop)
	for wire: Array in [
		[Vector3(12.5, 6.5, -13), Vector3(23, 6.8, -13)], [Vector3(6, 6.6, -17), Vector3(0, 8, -33)],
		[Vector3(-6, 8, -33), Vector3(-16, 6.6, -27)], [Vector3(28, 6.8, -17), Vector3(39, 6.6, -28)],
		[Vector3(-22, 6.6, -27), Vector3(-43, 6.6, -27)]]:
		_add_fairy_lights(wire[0], wire[1])
	_add_snow()
	if with_sleigh:
		_sleigh = SleighTeam.new()
		_sleigh.scale = Vector3.ONE * 3.0
		add_child(_sleigh)
	_process(0.0)


func _process(delta: float) -> void:
	if _sleigh == null:
		return
	_time += delta
	# One pass across the moon every 16 seconds, starting just before it.
	var t := fposmod(_time / 16.0 + 0.5, 1.0)
	var at := _path(t)
	_sleigh.position = at
	_sleigh.look_at(_path(t + 0.01), Vector3.UP)


func _path(t: float) -> Vector3:
	var x := lerpf(-190.0, 190.0, t)
	return Vector3(x, 54.0 + 9.0 * sin(t * 9.0) - pow((x - 50.0) / 70.0, 2.0) * 2.0, -150.0)


func _add_sky() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://src/ui/night_sky.gdshader")
	material.set_shader_parameter("moon_direction", MOON_AT - VIEWPOINT)
	var sky := Sky.new()
	sky.sky_material = material
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("5a72d8")
	environment.ambient_light_energy = 0.42
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.6
	environment.fog_enabled = true
	environment.fog_light_color = Color("2f4390")
	environment.fog_density = 0.0028
	environment.fog_sky_affect = 0.0
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	var light := DirectionalLight3D.new()
	light.light_color = Color("b8caff")
	light.light_energy = 0.42
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 140.0
	add_child(light)
	light.look_at_from_position(Vector3(30, 40, 10), Vector3(0, 0, -30))
	var moon := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 26.0
	ball.height = 52.0
	ball.material = _glow(Color("ffeebf"), 0.95)
	moon.mesh = ball
	moon.position = MOON_AT
	add_child(moon)


func _add_ground() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.012
	var plane := PlaneMesh.new()
	plane.size = Vector2(520, 300)
	plane.subdivide_width = 100
	plane.subdivide_depth = 60
	var tool := SurfaceTool.new()
	tool.create_from(plane, 0)
	var data := MeshDataTool.new()
	data.create_from_surface(tool.commit(), 0)
	for i in data.get_vertex_count():
		var vertex := data.get_vertex(i) + Vector3(0, 0, -110)
		# Flat around the houses, rising into soft hills behind.
		var far := smoothstep(-52.0, -170.0, vertex.z)
		vertex.y = noise.get_noise_2d(vertex.x, vertex.z) * lerpf(0.8, 34.0, far) + far * 13.0
		data.set_vertex(i, vertex)
	var mesh := ArrayMesh.new()
	data.commit_to_surface(mesh)
	tool.create_from(mesh, 0)
	tool.generate_normals()
	var ground := MeshInstance3D.new()
	ground.mesh = tool.commit()
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color("dfe8ff")
	snow.roughness = 0.9
	ground.material_override = snow
	add_child(ground)


func _add_prop(prop: Array) -> void:
	var node := UiKit.model(VILLAGE % prop[0])
	if node == null:
		return
	add_child(node)
	node.position = prop[1]
	node.rotation_degrees.y = prop[2]
	node.scale = Vector3.ONE * float(prop[3])
	UiKit.winterise(node)
	if not String(prop[0]).begins_with("building"):
		return
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffb35c")
	lamp.light_energy = 2.6
	lamp.omni_range = 13.0
	add_child(lamp)
	lamp.position = node.position + node.basis.z.normalized() * 6.5 + Vector3(0, 3.2, 0)


func _add_fairy_lights(from: Vector3, to: Vector3) -> void:
	var count := maxi(6, roundi(from.distance_to(to) / 0.95))
	for shade in FAIRY_COLOURS.size():
		var bulb := SphereMesh.new()
		bulb.radius = 0.15
		bulb.height = 0.34
		bulb.radial_segments = 8
		bulb.rings = 4
		bulb.material = _glow(FAIRY_COLOURS[shade], 1.7)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = bulb
		var spots: Array[Vector3] = []
		for i in range(shade, count + 1, FAIRY_COLOURS.size()):
			var t := float(i) / count
			spots.append(from.lerp(to, t) - Vector3(0, sin(t * PI) * 1.8, 0))
		many.instance_count = spots.size()
		for i in spots.size():
			many.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
		var holder := MultiMeshInstance3D.new()
		holder.multimesh = many
		add_child(holder)
	for top: Vector3 in [from, to]:
		var pole := MeshInstance3D.new()
		var stick := CylinderMesh.new()
		stick.top_radius = 0.12
		stick.bottom_radius = 0.16
		stick.height = top.y + 1.2
		pole.mesh = stick
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color("5b3a2c")
		pole.material_override = wood
		pole.position = Vector3(top.x, top.y * 0.5 - 0.5, top.z)
		add_child(pole)


func _add_snow() -> void:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(60, 1, 32)
	process.direction = Vector3(0.25, -1, 0)
	process.spread = 12.0
	process.initial_velocity_min = 2.2
	process.initial_velocity_max = 4.0
	process.gravity = Vector3.ZERO
	process.scale_min = 0.5
	process.scale_max = 1.3
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.6
	process.turbulence_influence_min = 0.02
	process.turbulence_influence_max = 0.06
	var flake := SphereMesh.new()
	flake.radius = 0.07
	flake.height = 0.14
	flake.radial_segments = 6
	flake.rings = 3
	flake.material = _glow(Color("eef4ff"), 0.9)
	var snow := GPUParticles3D.new()
	snow.amount = 900
	snow.lifetime = 10.0
	snow.preprocess = 10.0
	snow.process_material = process
	snow.draw_pass_1 = flake
	snow.position = Vector3(0, 26, -22)
	snow.visibility_aabb = AABB(Vector3(-80, -40, -50), Vector3(160, 60, 100))
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(snow)


static func _glow(colour: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour * energy
	material.disable_fog = true
	return material
