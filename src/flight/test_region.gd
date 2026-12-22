extends RegionWorld
## Plain blocks and roofs for working on flight before, or without, the real regions.


func _init() -> void:
	region_id = "test"
	var spawn := Marker3D.new()
	spawn.name = "SleighSpawn"
	spawn.position = Vector3(0, 30, 200)
	add_child(spawn)
	_block(Vector3(0, -0.5, 0), Vector3(700, 1, 700), Color("cfdcf2"))
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for i in 14:
		var angle := i * TAU / 14.0
		var out := 60.0 + 110.0 * (i % 3) / 2.0
		_house(Vector3(cos(angle) * out, 0, sin(angle) * out), random.randf_range(6.0, 11.0), random.randf() * TAU)
	for i in 50:
		var at := Vector3(random.randf_range(-230, 230), 0, random.randf_range(-230, 230))
		_block(at + Vector3.UP * 2.0, Vector3(1.2, 4, 1.2), Color("2e5d4b"))
	_sky()


func _house(at: Vector3, height: float, yaw: float) -> void:
	var house := DeliveryHouse.new()
	house.position = at
	house.rotation.y = yaw
	var anchor := Marker3D.new()
	anchor.name = "LandingAnchor"
	anchor.position = Vector3(-1.5, height, 1)
	house.add_child(anchor)
	var top := Marker3D.new()
	top.name = "ChimneyTop"
	top.position = Vector3(3, height + 1.6, 1)
	house.add_child(top)
	add_child(house)
	_block(Vector3(0, height * 0.5, 0), Vector3(10, height, 9), Color("9c5a4a"), house)
	_block(Vector3(3, height + 0.8, 1), Vector3(1.2, 1.6, 1.2), Color("7a3b33"), house)


func _block(at: Vector3, size: Vector3, colour: Color, parent: Node3D = self) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	FlightModels.add_shape(body, FlightModels.box(size), colour, Vector3.ZERO)
	parent.add_child(body)


func _sky() -> void:
	var sky := Sky.new()
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color = Color("0b1440")
	paint.sky_horizon_color = Color("33509a")
	paint.ground_horizon_color = Color("33509a")
	paint.ground_bottom_color = Color("0b1440")
	sky.sky_material = paint
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("7f96d8")
	environment.ambient_light_energy = 0.55
	environment.glow_enabled = true
	environment.fog_enabled = true
	environment.fog_light_color = Color("33509a")
	environment.fog_density = 0.0015
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("b7c8ff")
	moon.light_energy = 0.7
	moon.rotation_degrees = Vector3(-45, 30, 0)
	moon.shadow_enabled = true
	add_child(moon)
