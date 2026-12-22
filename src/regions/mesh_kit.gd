class_name MeshKit
extends RefCounted
## Collects chunky primitives into one vertex-coloured mesh, so a whole building is a single draw call.
## Vertex alpha stores glow: 1 is unlit, 0 is fully emissive.

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()
var _colour := Color.WHITE


func is_empty() -> bool:
	return _verts.is_empty()


func _set_colour(colour: Color, glow: float) -> void:
	_colour = Color(colour.r, colour.g, colour.b, 1.0 - clampf(glow, 0.0, 1.0))


## Triangle that faces away from `centre`.
func _tri(a: Vector3, b: Vector3, c: Vector3, centre: Vector3) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 1e-10:
		return
	normal = normal.normalized()
	if normal.dot((a + b + c) / 3.0 - centre) < 0.0:
		_push(a, b, c, -normal, -normal, -normal)
	else:
		_push(a, c, b, normal, normal, normal)


func _push(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	_verts.append(a)
	_verts.append(b)
	_verts.append(c)
	_normals.append(na)
	_normals.append(nb)
	_normals.append(nc)
	for i in 3:
		_colours.append(_colour)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, centre: Vector3) -> void:
	_tri(a, b, c, centre)
	_tri(a, c, d, centre)


## Box centred on `at`, optionally turned about Y.
func box(at: Vector3, size: Vector3, colour: Color, glow := 0.0, yaw := 0.0) -> void:
	box_at(Transform3D(Basis(Vector3.UP, yaw), at), size, colour, glow)


func box_at(xf: Transform3D, size: Vector3, colour: Color, glow := 0.0) -> void:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for y: float in [-h.y, h.y]:
		p.append(xf * Vector3(-h.x, y, -h.z))
		p.append(xf * Vector3(h.x, y, -h.z))
		p.append(xf * Vector3(h.x, y, h.z))
		p.append(xf * Vector3(-h.x, y, h.z))
	hexa(p, colour, glow)


## Any convex eight-cornered block: four bottom corners in order, then the four above them.
func hexa(p: Array[Vector3], colour: Color, glow := 0.0) -> void:
	_set_colour(colour, glow)
	var centre := Vector3.ZERO
	for v in p:
		centre += v / 8.0
	_quad(p[0], p[1], p[2], p[3], centre)
	_quad(p[4], p[5], p[6], p[7], centre)
	for i in 4:
		var j := (i + 1) % 4
		_quad(p[i], p[j], p[j + 4], p[i + 4], centre)


## Box with chamfered edges, for snow and soft toy shapes.
func soft_box(at: Vector3, size: Vector3, bevel: float, colour: Color, glow := 0.0, yaw := 0.0) -> void:
	_set_colour(colour, glow)
	var basis := Basis(Vector3.UP, yaw)
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.95)
	# For each corner, the point lying on the X, Y and Z face.
	var pts := {}
	for sx: int in [-1, 1]:
		for sy: int in [-1, 1]:
			for sz: int in [-1, 1]:
				var s := Vector3(sx, sy, sz)
				var trio: Array[Vector3] = []
				for axis in 3:
					var v := h - Vector3.ONE * b
					v[axis] = h[axis]
					trio.append(at + basis * (v * s))
				pts[Vector3i(sx, sy, sz)] = trio
				_tri(trio[0], trio[1], trio[2], at)
	for axis in 3:
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for s: int in [-1, 1]:
			var face: Array[Vector3] = []
			for pair: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
				var k := Vector3i.ZERO
				k[axis] = s
				k[u] = pair.x
				k[w] = pair.y
				face.append(pts[k][axis])
			_quad(face[0], face[1], face[2], face[3], at)
			for t: int in [-1, 1]:
				var k0 := Vector3i.ZERO
				k0[u] = s
				k0[w] = t
				var k1 := k0
				k0[axis] = -1
				k1[axis] = 1
				_quad(pts[k0][u], pts[k1][u], pts[k1][w], pts[k0][w], at)


## Upright cylinder or cone with its base at `at`.
func cylinder(at: Vector3, r_base: float, r_top: float, height: float, sides: int, colour: Color,
		glow := 0.0, smooth := true) -> void:
	tube(Transform3D(Basis.IDENTITY, at), r_base, r_top, height, sides, colour, glow, smooth)


func tube(xf: Transform3D, r_base: float, r_top: float, height: float, sides: int, colour: Color,
		glow := 0.0, smooth := true) -> void:
	_set_colour(colour, glow)
	var centre := xf * Vector3(0, height * 0.5, 0)
	var slope := (r_base - r_top) / maxf(height, 0.001)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var up := Vector3(0, height, 0)
		var b0 := xf * (d0 * r_base)
		var b1 := xf * (d1 * r_base)
		var t0 := xf * (d0 * r_top + up)
		var t1 := xf * (d1 * r_top + up)
		if smooth:
			var n0 := (xf.basis * (d0 + Vector3(0, slope, 0))).normalized()
			var n1 := (xf.basis * (d1 + Vector3(0, slope, 0))).normalized()
			_push(b0, b1, t1, n0, n1, n1)
			if r_top > 0.001:
				_push(b0, t1, t0, n0, n1, n0)
		else:
			_quad(b0, b1, t1, t0, centre)
		_tri(xf.origin, b0, b1, centre)
		if r_top > 0.001:
			_tri(xf * up, t0, t1, centre)


func beam(from: Vector3, to: Vector3, radius: float, colour: Color, glow := 0.0, sides := 5) -> void:
	var along := to - from
	if along.length() < 0.001:
		return
	var y := along.normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK).normalized()
	tube(Transform3D(Basis(x, y, x.cross(y)), from), radius, radius, along.length(), sides, colour, glow)


func ellipsoid(at: Vector3, radii: Vector3, colour: Color, glow := 0.0, rings := 6, sides := 10) -> void:
	_set_colour(colour, glow)
	for r in rings:
		for s in sides:
			var n: Array[Vector3] = []
			for c: Vector2i in [Vector2i(r, s), Vector2i(r, s + 1), Vector2i(r + 1, s + 1), Vector2i(r + 1, s)]:
				var lat := PI * c.x / rings
				var lon := TAU * c.y / sides
				n.append(Vector3(sin(lat) * cos(lon), cos(lat), sin(lat) * sin(lon)))
			if r > 0:
				_push(at + n[0] * radii, at + n[1] * radii, at + n[2] * radii, n[0], n[1], n[2])
			if r < rings - 1:
				_push(at + n[0] * radii, at + n[2] * radii, at + n[3] * radii, n[0], n[2], n[3])


## Lumpy flat-shaded boulder.
func rock(at: Vector3, radii: Vector3, colour: Color, rng: RandomNumberGenerator) -> void:
	_set_colour(colour, 0.0)
	var rings := 5
	var sides := 8
	var grid: Array[Vector3] = []
	for r in rings + 1:
		for s in sides:
			var lat := PI * r / rings
			var lon := TAU * (s + 0.5 * (r % 2)) / sides
			var wobble := rng.randf_range(0.8, 1.12) if r > 0 and r < rings else 1.0
			grid.append(at + Vector3(sin(lat) * cos(lon), cos(lat), sin(lat) * sin(lon)) * radii * wobble)
	for r in rings:
		for s in sides:
			var t := (s + 1) % sides
			_quad(grid[r * sides + s], grid[r * sides + t], grid[(r + 1) * sides + t],
				grid[(r + 1) * sides + s], at)


## Gable roof with its ridge along local Z and its base at `at`.
func gable(at: Vector3, size: Vector3, colour: Color, yaw := 0.0, glow := 0.0) -> void:
	_set_colour(colour, glow)
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	var h := size * 0.5
	var a := xf * Vector3(-h.x, 0, -h.z)
	var b := xf * Vector3(h.x, 0, -h.z)
	var c := xf * Vector3(h.x, 0, h.z)
	var d := xf * Vector3(-h.x, 0, h.z)
	var e := xf * Vector3(0, size.y, -h.z)
	var f := xf * Vector3(0, size.y, h.z)
	var centre := xf * Vector3(0, size.y * 0.35, 0)
	_quad(a, b, c, d, centre)
	_quad(a, d, f, e, centre)
	_quad(b, c, f, e, centre)
	_tri(a, b, e, centre)
	_tri(d, c, f, centre)


## Masonry span along +X from `at` (deck level), with a round arch cut out below it.
func arch_span(xf: Transform3D, length: float, depth: float, below: float, colour: Color, trim: Color) -> void:
	var pier := length * 0.09
	var radius := length * 0.5 - pier
	var steps := 10
	var crown := 1.3
	for i in steps:
		var x0 := pier + (length - pier * 2.0) * i / steps
		var x1 := pier + (length - pier * 2.0) * (i + 1) / steps
		var y0 := -crown - radius + sqrt(maxf(radius * radius - pow(x0 - length * 0.5, 2), 0.0))
		var y1 := -crown - radius + sqrt(maxf(radius * radius - pow(x1 - length * 0.5, 2), 0.0))
		_span_block(xf, x0, x1, y0, y1, depth, colour)
	for x: float in [0.0, length - pier]:
		_span_block(xf, x, x + pier, -below, -below, depth * 1.15, colour)
	box_at(xf * Transform3D(Basis.IDENTITY, Vector3(length * 0.5, 0.15, 0)),
		Vector3(length + 0.05, 0.5, depth + 0.9), trim)


func _span_block(xf: Transform3D, x0: float, x1: float, y0: float, y1: float, depth: float, colour: Color) -> void:
	var z := depth * 0.5
	var p: Array[Vector3] = [
		xf * Vector3(x0, y0, -z), xf * Vector3(x1, y1, -z), xf * Vector3(x1, y1, z), xf * Vector3(x0, y0, z),
		xf * Vector3(x0, 0, -z), xf * Vector3(x1, 0, -z), xf * Vector3(x1, 0, z), xf * Vector3(x0, 0, z)]
	hexa(p, colour)


## Five-pointed star standing upright and facing Z.
func star(at: Vector3, radius: float, colour: Color, glow := 1.0) -> void:
	_set_colour(colour, glow)
	var rim: Array[Vector3] = []
	for i in 10:
		var a := PI * 0.5 + TAU * i / 10.0
		var r := radius if i % 2 == 0 else radius * 0.45
		rim.append(at + Vector3(cos(a) * r, sin(a) * r, 0))
	for i in 10:
		for z: float in [-0.28, 0.28]:
			_tri(rim[i], rim[(i + 1) % 10], at + Vector3(0, 0, z * radius), at)


## Lit window with a frame, on a wall whose outward direction is `out` (horizontal).
func window(at: Vector3, out: Vector3, width: float, height: float, frame: Color, light: Color, glow := 1.0) -> void:
	var yaw := atan2(out.x, out.z)
	box(at, Vector3(width + 0.35, height + 0.35, 0.18), frame, 0.0, yaw)
	box(at + out * 0.06, Vector3(width, height, 0.16), light, glow, yaw)
	box(at + out * 0.1, Vector3(0.1, height, 0.16), frame, 0.0, yaw)
	box(at + out * 0.1, Vector3(width, 0.1, 0.16), frame, 0.0, yaw)
	box(at + out * 0.14 - Vector3(0, height * 0.5 + 0.18, 0), Vector3(width + 0.6, 0.18, 0.4), frame, 0.0, yaw)


func commit(material: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if _verts.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colours
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh
