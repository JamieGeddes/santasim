class_name FlightModels
extends RefCounted
## Loads the custom models, or builds a simple stand-in when one is missing.

const FOLDER := "res://assets/models/custom/"


static func make(model: String) -> Node3D:
	var path := FOLDER + model + ".glb"
	if ResourceLoader.exists(path):
		var scene := load(path) as PackedScene
		if scene != null:
			return scene.instantiate() as Node3D
	return _stand_in(model)


static func present(kind: int) -> Node3D:
	return make((Presents.MODELS[kind] as String).get_file().get_basename())


## Plays an animation if the model has it. Imported loops are not flagged, so set that here.
static func play(model: Node3D, animation: String, rate := 1.0, looped := true) -> void:
	for node in model.find_children("*", "AnimationPlayer", true, false):
		var player := node as AnimationPlayer
		if player.has_animation(animation):
			player.get_animation(animation).loop_mode = \
				Animation.LOOP_LINEAR if looped else Animation.LOOP_NONE
			player.play(animation, 0.2, rate)


static func find_mesh(model: Node, part: String = "") -> MeshInstance3D:
	if model is MeshInstance3D and (part == "" or part in model.name):
		return model as MeshInstance3D
	for node in model.find_children("*" + part + "*", "MeshInstance3D", true, false):
		return node as MeshInstance3D
	return null


## Position of a named empty relative to the model, or a fallback.
static func marker(model: Node3D, empty: String, fallback: Vector3) -> Vector3:
	var node := model.find_child(empty + "*", true, false) as Node3D
	if node == null:
		return fallback
	var place := Transform3D.IDENTITY
	var step: Node = node
	while step != model and step is Node3D:
		place = (step as Node3D).transform * place
		step = step.get_parent()
	return place.origin


static func matte(colour: Color, glow := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.7
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = glow
	return material


## Soft round dot used by every sparkle, puff and flake.
static func dot_material(additive := true) -> StandardMaterial3D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.25, Color(1, 1, 1, 0.8))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 64
	texture.height = 64
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if additive:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return material


static func add_shape(parent: Node3D, mesh: PrimitiveMesh, colour: Color, at: Vector3, turn := Vector3.ZERO,
		glow := 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	mesh.material = matte(colour, glow)
	instance.mesh = mesh
	instance.position = at
	instance.rotation_degrees = turn
	parent.add_child(instance)
	return instance


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	return mesh


static func tube(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 16
	return mesh


static func _stand_in(model: String) -> Node3D:
	var root := Node3D.new()
	root.name = model
	match model:
		"santa":
			add_shape(root, tube(0.22, 0.34, 1.1), Color("d2302c"), Vector3(0, 0.75, 0))
			add_shape(root, ball(0.2), Color("f2c9a5"), Vector3(0, 1.4, 0))
			add_shape(root, ball(0.17), Color.WHITE, Vector3(0, 1.3, -0.1))
			add_shape(root, tube(0.02, 0.2, 0.3), Color("d2302c"), Vector3(0, 1.6, 0))
		"reindeer":
			add_shape(root, box(Vector3(0.45, 0.5, 1.3)), Color("8a5a35"), Vector3(0, 1.1, 0))
			add_shape(root, box(Vector3(0.24, 0.7, 0.28)), Color("8a5a35"), Vector3(0, 1.5, -0.65))
			add_shape(root, box(Vector3(0.26, 0.26, 0.5)), Color("9c6a42"), Vector3(0, 1.8, -0.85))
			add_shape(root, ball(0.09), Color("30201a"), Vector3(0, 1.8, -1.12)).name = "Nose"
			for x: float in [-0.16, 0.16]:
				add_shape(root, box(Vector3(0.05, 0.5, 0.05)), Color("e8d3a8"), Vector3(x, 2.15, -0.7), Vector3(0, 0, -x * 120))
				for z: float in [-0.5, 0.5]:
					add_shape(root, box(Vector3(0.1, 0.9, 0.1)), Color("6d4528"), Vector3(x, 0.45, z))
		"sleigh":
			add_shape(root, box(Vector3(1.3, 0.6, 2.3)), Color("c42b2b"), Vector3(0, 0.65, 0.2))
			add_shape(root, box(Vector3(1.4, 0.7, 0.2)), Color("e8b33a"), Vector3(0, 1.1, 1.3))
			for x: float in [-0.7, 0.7]:
				add_shape(root, box(Vector3(0.08, 0.08, 3.2)), Color("e8b33a"), Vector3(x, 0.05, 0))
		"goose":
			add_shape(root, ball(0.32), Color("e9ecf2"), Vector3(0, 0.3, 0)).scale = Vector3(0.8, 0.8, 1.5)
			add_shape(root, tube(0.07, 0.1, 0.6), Color("e9ecf2"), Vector3(0, 0.6, -0.55), Vector3(-40, 0, 0))
			add_shape(root, tube(0.0, 0.07, 0.22), Color("f08a24"), Vector3(0, 0.85, -0.85), Vector3(-90, 0, 0))
			for x: float in [-0.7, 0.7]:
				add_shape(root, box(Vector3(1.0, 0.05, 0.4)), Color("c9d0dd"), Vector3(x, 0.4, 0)).name = "Wing"
		"star":
			add_shape(root, _star_mesh(), Color("ffd23f"), Vector3.ZERO, Vector3.ZERO, 1.5)
		"present_teddy":
			add_shape(root, ball(0.22), Color("f0a531"), Vector3(0, 0.2, 0))
			add_shape(root, ball(0.17), Color("f0a531"), Vector3(0, 0.45, 0))
			for x: float in [-0.13, 0.13]:
				add_shape(root, ball(0.07), Color("c97f1c"), Vector3(x, 0.6, 0))
		"present_rocket":
			add_shape(root, tube(0.12, 0.14, 0.38), Color("3f8cff"), Vector3(0, 0.25, 0))
			add_shape(root, tube(0.0, 0.12, 0.2), Color.WHITE, Vector3(0, 0.54, 0))
			add_shape(root, box(Vector3(0.5, 0.16, 0.05)), Color("e8413c"), Vector3(0, 0.08, 0))
		"present_ball":
			add_shape(root, ball(0.28), Color("41b85c"), Vector3(0, 0.28, 0))
			add_shape(root, tube(0.285, 0.285, 0.08), Color.WHITE, Vector3(0, 0.28, 0))
		_:
			add_shape(root, box(Vector3.ONE * 0.5), Color("e8413c"), Vector3(0, 0.25, 0))
			add_shape(root, box(Vector3(0.52, 0.52, 0.12)), Color.WHITE, Vector3(0, 0.25, 0))
	return root


static func _star_mesh() -> PrimitiveMesh:
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.8, 0.8, 0.2)
	return mesh
