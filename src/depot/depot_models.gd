class_name DepotModels
extends RefCounted
## Loads custom models by name, with tidy primitive stand-ins when a file is absent.

const CUSTOM := "res://assets/models/custom/%s.glb"
const VILLAGE := "res://assets/models/village/%s.gltf"

static var _materials := {}


static func has_custom(id: String) -> bool:
	return ResourceLoader.exists(CUSTOM % id)


static func make(id: String) -> Node3D:
	if has_custom(id):
		return (load(CUSTOM % id) as PackedScene).instantiate() as Node3D
	return _stand_in(id)


static func village(id: String, size := 8.0) -> Node3D:
	var node := (load(VILLAGE % id) as PackedScene).instantiate() as Node3D
	node.scale = Vector3.ONE * size
	return node


static func present(kind: int) -> Node3D:
	return make((Presents.MODELS[kind] as String).get_file().get_basename())


static func material(colour: Color, glow := 0.0, roughness := 0.7) -> StandardMaterial3D:
	var key := [colour, glow, roughness]
	if not _materials.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = colour
		made.roughness = roughness
		if glow > 0.0:
			made.emission_enabled = true
			made.emission = colour
			made.emission_energy_multiplier = glow
		_materials[key] = made
	return _materials[key]


static func part(parent: Node3D, mesh: Mesh, look: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.position = at
	node.rotation = turn
	parent.add_child(node)
	return node


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	return mesh


static func cone(bottom: float, top: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 20
	return mesh


## Combined bounds of every mesh below a node, in that node's own space.
static func bounds(root: Node3D) -> AABB:
	var total := AABB()
	var first := true
	for node: MeshInstance3D in meshes(root):
		var to_root := Transform3D.IDENTITY
		var walk: Node = node
		while walk != root:
			if walk is Node3D:
				to_root = (walk as Node3D).transform * to_root
			walk = walk.get_parent()
		var area := to_root * node.get_aabb()
		total = area if first else total.merge(area)
		first = false
	return total


static func meshes(root: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		found.append(root)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		found.append(node)
	return found


static func _stand_in(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = id
	var red := material(Color("d42f2f"))
	var white := material(Color("f7f4ee"))
	var brown := material(Color("8a5a35"))
	var skin := material(Color("f3c19d"))
	var gold := material(Color("ffc94a"), 0.3)
	match id:
		"santa":
			part(root, cone(0.42, 0.26, 0.95), red, Vector3(0, 0.62, 0))
			part(root, cone(0.44, 0.44, 0.12), white, Vector3(0, 0.2, 0))
			part(root, ball(0.23), skin, Vector3(0, 1.25, 0))
			part(root, ball(0.21), white, Vector3(0, 1.13, -0.1))
			part(root, cone(0.24, 0.03, 0.42), red, Vector3(0, 1.55, 0))
		"elf":
			part(root, cone(0.27, 0.15, 0.6), material(Color("2f9e4f")), Vector3(0, 0.36, 0))
			part(root, ball(0.17), skin, Vector3(0, 0.76, 0))
			part(root, cone(0.18, 0.02, 0.32), red, Vector3(0, 0.97, 0))
		"reindeer":
			part(root, box(Vector3(0.45, 0.5, 1.2)), brown, Vector3(0, 1.0, 0))
			part(root, box(Vector3(0.24, 0.6, 0.26)), brown, Vector3(0, 1.4, -0.6))
			part(root, ball(0.09), brown, Vector3(0, 1.6, -0.95)).name = "Nose"
			for x in [-0.15, 0.15]:
				for z in [-0.45, 0.45]:
					part(root, box(Vector3(0.12, 0.8, 0.12)), brown, Vector3(x, 0.4, z))
		"sleigh":
			part(root, box(Vector3(1.5, 0.6, 2.8)), red, Vector3(0, 0.65, 0))
			part(root, box(Vector3(1.5, 0.7, 0.2)), red, Vector3(0, 1.2, 1.3))
			for x in [-0.65, 0.65]:
				part(root, box(Vector3(0.1, 0.12, 3.2)), gold, Vector3(x, 0.1, 0))
			_marker(root, "Seat", Vector3(0, 0.95, -0.5))
			_marker(root, "Cargo", Vector3(0, 0.95, 0.6))
			_marker(root, "Harness", Vector3(0, 0.7, -1.6))
		"present_box":
			part(root, box(Vector3(0.5, 0.5, 0.5)), material(Presents.COLOURS[0]), Vector3(0, 0.25, 0))
			part(root, box(Vector3(0.52, 0.52, 0.1)), gold, Vector3(0, 0.25, 0))
		"present_teddy":
			var fur := material(Presents.COLOURS[1])
			part(root, ball(0.2), fur, Vector3(0, 0.2, 0))
			part(root, ball(0.16), fur, Vector3(0, 0.44, 0))
			for x in [-0.13, 0.13]:
				part(root, ball(0.06), fur, Vector3(x, 0.56, 0))
		"present_rocket":
			part(root, cone(0.16, 0.16, 0.35), material(Presents.COLOURS[2]), Vector3(0, 0.23, 0))
			part(root, cone(0.16, 0.01, 0.2), white, Vector3(0, 0.5, 0))
		"present_ball":
			part(root, ball(0.27), material(Presents.COLOURS[3]), Vector3(0, 0.27, 0))
			part(root, cone(0.275, 0.275, 0.08), white, Vector3(0, 0.27, 0))
		"pine_snowy":
			part(root, cone(0.2, 0.2, 1.0), brown, Vector3(0, 0.5, 0))
			for i in 3:
				part(root, cone(1.5 - i * 0.4, 0.1, 1.8), material(Color("2f6b58")), Vector3(0, 1.6 + i * 1.1, 0))
			part(root, cone(0.5, 0.05, 0.9), white, Vector3(0, 4.4, 0))
		"snowman":
			for data in [[0.5, 0.45], [0.36, 1.15], [0.25, 1.65]]:
				part(root, ball(data[0]), white, Vector3(0, data[1], 0))
		"candy_cane":
			part(root, cone(0.07, 0.07, 1.4), red, Vector3(0, 0.7, 0))
			part(root, box(Vector3(0.4, 0.13, 0.13)), white, Vector3(0.16, 1.4, 0))
		"lamp_post":
			part(root, cone(0.08, 0.06, 3.0), material(Color("263047")), Vector3(0, 1.5, 0))
			part(root, ball(0.22), material(Color("ffd88a"), 2.5), Vector3(0, 3.1, 0))
		"conveyor":
			part(root, box(Vector3(1.0, 0.7, 2.0)), material(Color("3c4663")), Vector3(0, 0.35, 0))
		"workshop":
			part(root, box(Vector3(10, 5, 6)), material(Color("a8483a")), Vector3(0, 2.5, 0))
			var roof := PrismMesh.new()
			roof.size = Vector3(11.5, 3.2, 7)
			part(root, roof, white, Vector3(0, 6.6, 0))
	return root


static func _marker(parent: Node3D, id: String, at: Vector3) -> void:
	var node := Marker3D.new()
	node.name = id
	node.position = at
	parent.add_child(node)
