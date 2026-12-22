class_name RegionModels
extends RefCounted
## Loads kit and custom models as single meshes with region materials. Meshes are shared through weak references.

const SHADERS := "res://src/regions/shaders/"
const ATLAS := {
	"village": "res://assets/models/village/hexagons_medieval.png",
	"city": "res://assets/models/city/citybits_texture.png",
}
## Atlas cells (8 x 4 grid) that hold window panes or lamp bulbs.
const GLOW_CELLS := {
	"village": [Vector2i(6, 1)],
	"city": [Vector2i(0, 3), Vector2i(1, 3), Vector2i(0, 1)],
	"streetlight": [Vector2i(3, 1)],
	"car": [Vector2i(2, 3)],
}

static var _cache := {}


static func _cached(key: String, make: Callable) -> Resource:
	var ref: WeakRef = _cache.get(key)
	var found: Resource = ref.get_ref() if ref else null
	if found == null:
		found = make.call()
		_cache[key] = weakref(found)
	return found


static func shader_material(shader: String, params := {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + shader + ".gdshader")
	for key: String in params:
		material.set_shader_parameter(key, params[key])
	return material


## Vertex-colour material for MeshKit meshes. `snow` whitens upward faces.
static func kit_material(snow := 0.0) -> ShaderMaterial:
	return _cached("kit%.2f" % snow, func() -> Resource:
		return shader_material("kit", {"snow": snow}))


## Unit box whose shader draws lit windows in metres. Needs MultiMesh colour and custom data (see facade.gdshader).
static func facade_mesh() -> Mesh:
	return _cached("facade", func() -> Resource:
		var kit := MeshKit.new()
		kit.box(Vector3(0, 0.5, 0), Vector3.ONE, Color.WHITE)
		return kit.commit(shader_material("facade")))


static func bulb_mesh() -> Mesh:
	return _cached("bulb", func() -> Resource:
		var kit := MeshKit.new()
		kit.ellipsoid(Vector3.ZERO, Vector3.ONE, Color.WHITE, 0.0, 3, 5)
		return kit.commit(shader_material("bulb")))


static func has_custom(id: String) -> bool:
	return ResourceLoader.exists("res://assets/models/custom/%s.glb" % id)


## Custom model baked to vertex colours, so its many flat materials become one draw call.
## `skip` names a part to leave out, such as "Snow".
static func custom(id: String, skip := "") -> ArrayMesh:
	return _cached("custom/%s/%s" % [id, skip], func() -> Resource:
		var merged := _merge(load("res://assets/models/custom/%s.glb" % id) as PackedScene, [], null, "", skip)
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, _bake_colours(merged), [], {}, kit_material())
		importer.generate_lods(60.0, 25.0, [])
		return importer.get_mesh())


static func _bake_colours(mesh: ArrayMesh) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var index := PackedInt32Array()
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var material := mesh.surface_get_material(surface) as BaseMaterial3D
		var colour := Color.WHITE
		if material:
			colour = material.albedo_color
			colour.a = 1.0
			if material.emission_enabled and material.emission.get_luminance() > 0.05:
				colour = Color(material.emission, 0.1)
		var first := verts.size()
		var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		verts.append_array(arrays[Mesh.ARRAY_VERTEX])
		normals.append_array(arrays[Mesh.ARRAY_NORMAL])
		var paint := PackedColorArray()
		paint.resize(count)
		paint.fill(colour)
		colours.append_array(paint)
		var source: Variant = arrays[Mesh.ARRAY_INDEX]
		if source is PackedInt32Array and not (source as PackedInt32Array).is_empty():
			for i: int in source:
				index.append(first + i)
		else:
			for i in count:
				index.append(first + i)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colours
	out[Mesh.ARRAY_INDEX] = index
	return out


## KayKit model, for example toy("village", "building_home_A_red").
static func toy(pack: String, id: String, snow := 1.0, glow := "", part := "") -> ArrayMesh:
	var key := "%s/%s/%.2f/%s/%s" % [pack, id, snow, glow, part]
	return _cached(key, func() -> Resource:
		var material: Material = _cached("toy/%s/%.2f" % [pack, snow], func() -> Resource:
			return shader_material("toy", {"atlas": load(ATLAS[pack]), "snow": snow}))
		var cells: Array = GLOW_CELLS.get(glow if glow != "" else pack, [])
		return _merge(load("res://assets/models/%s/%s.gltf" % [pack, id]) as PackedScene, cells, material, part))


static func _merge(scene: PackedScene, cells: Array, material: Material, part := "", skip := "") -> ArrayMesh:
	var root := scene.instantiate() as Node3D
	var mesh := ArrayMesh.new()
	var tools := {}
	var parts: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		parts.append(root)
	for node: MeshInstance3D in parts:
		if (part != "" and node.name != part) or (skip != "" and node.name == skip):
			continue
		var xf := Transform3D.IDENTITY
		var walk: Node = node
		while walk != root and part == "":
			xf = (walk as Node3D).transform * xf
			walk = walk.get_parent()
		for surface in node.mesh.get_surface_count():
			var source := node.get_active_material(surface)
			var key: Material = material if material else source
			if not tools.has(key):
				tools[key] = SurfaceTool.new()
				(tools[key] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
			if material:
				var painted := ArrayMesh.new()
				painted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
					_paint_glow(node.mesh.surface_get_arrays(surface), cells))
				(tools[key] as SurfaceTool).append_from(painted, 0, xf)
			else:
				(tools[key] as SurfaceTool).append_from(node.mesh, surface, xf)
	for key: Material in tools:
		(tools[key] as SurfaceTool).set_material(key)
		(tools[key] as SurfaceTool).commit(mesh)
	root.free()
	if material == null or mesh.get_surface_count() == 0:
		return mesh
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(0), [], {}, material)
	importer.generate_lods(60.0, 25.0, [])
	return importer.get_mesh()


## Vertex colour: red marks glowing panes, green is a random number shared by one pane.
static func _paint_glow(arrays: Array, cells: Array) -> Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var colours := PackedColorArray()
	colours.resize(verts.size())
	colours.fill(Color(0, 0, 0))
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		out[slot] = arrays[slot]
	for i in range(0, index.size(), 3):
		var uv := (uvs[index[i]] + uvs[index[i + 1]] + uvs[index[i + 2]]) / 3.0
		if Vector2i(int(uv.x * 8.0), int(uv.y * 4.0)) not in cells:
			continue
		var middle := (verts[index[i]] + verts[index[i + 1]] + verts[index[i + 2]]) / 3.0
		var id := float(absi(hash(Vector3i((middle * 4.0).round()))) % 251) / 251.0
		for j in 3:
			var v := index[i + j]
			if colours[v].r > 0.5:
				id = colours[v].g
		for j in 3:
			colours[index[i + j]] = Color(1, id, 0)
	out[Mesh.ARRAY_COLOR] = colours
	return out
