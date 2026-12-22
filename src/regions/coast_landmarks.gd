class_name CoastLandmarks
extends SceneryRegion
## The coast landmarks: domed church, pier with its big wheel, lighthouse and sea arch.

const PIER_X := 34.0
const WHEEL := Vector3(34, 26, -74)
const LIGHTHOUSE := Vector2(-214, -84)
const CHURCH := Vector2(64, 212)
const ARCH_A := Vector2(136, -118)
const ARCH_B := Vector2(178, -104)
const WHITE := Color(0.97, 0.94, 0.90)
const TEAL := Color(0.10, 0.62, 0.64)
const TIMBER := Color(0.52, 0.34, 0.24)
const LAMPLIGHT := Color(1.0, 0.72, 0.36)

var _wheel: Node3D
var _gondolas: Array[Node3D] = []
var _beam: Node3D


func _shore(x: float) -> float:
	return 40.0 - 105.0 * pow(minf(absf(x), 330.0) / 230.0, 2.0) + sin(x * 0.024) * 7.0


func _church() -> void:
	var at := on_ground(CHURCH.x, CHURCH.y)
	var kit := MeshKit.new()
	var blue := Color(0.14, 0.38, 0.80)
	kit.box(at - Vector3.UP * 2.0, Vector3(30, 5, 26), WHITE.darkened(0.12))
	kit.soft_box(at + Vector3.UP * 5.5, Vector3(18, 10, 14), 0.4, WHITE)
	kit.cylinder(at + Vector3.UP * 10.4, 6.4, 6.2, 2.6, 24, WHITE)
	for i in 12:
		var a := TAU * i / 12.0
		kit.box(at + Vector3(cos(a) * 6.25, 11.7, sin(a) * 6.25), Vector3(0.9, 1.5, 0.4), LAMPLIGHT, 1.0, PI * 0.5 - a)
	kit.ellipsoid(at + Vector3.UP * 12.9, Vector3(6.4, 6.2, 6.4), blue, 0.0, 14, 26)
	kit.beam(at + Vector3.UP * 19, at + Vector3.UP * 21, 0.14, LAMPLIGHT)
	kit.star(at + Vector3.UP * 22, 1.3, Color(1.0, 0.86, 0.4))
	# Bell wall with three open arches.
	for s: float in [-1.0, 1.0]:
		var tower := at + Vector3(s * 11.0, 0, -6)
		kit.soft_box(tower + Vector3.UP * 8, Vector3(5, 16, 5), 0.3, WHITE)
		for c: Vector2 in [Vector2(-1.8, -1.8), Vector2(1.8, -1.8), Vector2(-1.8, 1.8), Vector2(1.8, 1.8)]:
			kit.box(tower + Vector3(c.x, 17.6, c.y), Vector3(0.9, 3.4, 0.9), WHITE)
		kit.ellipsoid(tower + Vector3.UP * 17.4, Vector3(0.9, 1.1, 0.9), Color(0.95, 0.70, 0.28), 0.3)
		kit.box(tower + Vector3.UP * 19.4, Vector3(5, 0.5, 5), WHITE)
		kit.ellipsoid(tower + Vector3.UP * 19.6, Vector3(2.3, 2.2, 2.3), blue, 0.0, 10, 18)
		kit.window(tower + Vector3(0, 11, -2.5), Vector3.FORWARD, 1.2, 2.4, WHITE.darkened(0.1), LAMPLIGHT)
		solid(tower + Vector3.UP * 10, Vector3(5, 21, 5))
	for i in 3:
		kit.window(at + Vector3((i - 1) * 4.0, 6.4, -7.0), Vector3.FORWARD, 1.3, 2.6, WHITE.darkened(0.1), LAMPLIGHT)
	kit.box(at + Vector3(0, 2.0, -7.1), Vector3(2.6, 4.0, 0.4), blue)
	solid(at + Vector3.UP * 6, Vector3(18, 12, 14))
	solid(at + Vector3.UP * 14.5, Vector3(11, 8, 11))
	add_kit(kit)
	claim(at.x, at.z, 18)
	pool(at + Vector3.UP * 0.7, 20, LAMPLIGHT)
	lamp(at + Vector3(0, 9, -17), LAMPLIGHT, 5.0, 34)


# --- Pier, lighthouse and sea arch ----------------------------------------

func _pier() -> void:
	var kit := MeshKit.new()
	var from := _shore(PIER_X) + 28.0
	var length := from + 62.0
	kit.box(Vector3(PIER_X, 3.0, from - length * 0.5), Vector3(8, 0.6, length), TIMBER)
	solid(Vector3(PIER_X, 3.0, from - length * 0.5), Vector3(8, 0.8, length))
	kit.box(Vector3(PIER_X, 3.0, -74), Vector3(40, 0.7, 26), TIMBER)
	solid(Vector3(PIER_X, 3.0, -74), Vector3(40, 0.9, 26))
	for i in int(length / 8.0):
		var z := from - 4.0 - i * 8.0
		for s: float in [-1.0, 1.0]:
			var top := Vector3(PIER_X + s * 3.7, 3.2, z)
			kit.cylinder(top - Vector3.UP * 14, 0.3, 0.3, 14, 6, TIMBER.darkened(0.3))
			kit.cylinder(top, 0.1, 0.08, 4.0, 6, WHITE)
			kit.ellipsoid(top + Vector3.UP * 4.1, Vector3.ONE * 0.28, LAMPLIGHT, 1.0, 4, 6)
			if i > 0:
				string_lights(top + Vector3.UP * 3.9, top + Vector3(0, 3.9, 8), 0.9, 0.8)
			pool(top + Vector3(-s * 1.5, 0.2, 0), 4.0, LAMPLIGHT)
	for x in 6:
		for z in 4:
			kit.cylinder(Vector3(PIER_X - 18 + x * 7.2, -11, -85 + z * 7.4), 0.35, 0.35, 14, 6, TIMBER.darkened(0.3))
	# Striped booths either side of the wheel.
	for i in 4:
		var at := Vector3(PIER_X + [-16.0, -16.0, 16.0, 16.0][i], 3.35, [-82.0, -67.0, -82.0, -67.0][i])
		kit.box(at + Vector3.UP * 1.4, Vector3(5, 2.8, 5), WHITE)
		kit.box(at + Vector3.UP * 1.7, Vector3(5.1, 1.2, 3.8), LAMPLIGHT, 1.0)
		kit.cylinder(at + Vector3.UP * 2.8, 4.0, 0.1, 2.8, 8, [TEAL, Color(0.90, 0.30, 0.34), Color(0.95, 0.70, 0.25), TEAL][i], 0.0, false)
		kit.ellipsoid(at + Vector3.UP * 5.8, Vector3.ONE * 0.35, FAIRY[i], 1.0, 4, 6)
		solid(at + Vector3.UP * 2, Vector3(5, 4, 5))
	# Wheel frame.
	for s: float in [-1.0, 1.0]:
		for lean: float in [-9.0, 9.0]:
			kit.beam(Vector3(WHEEL.x + lean, 3.3, WHEEL.z + s * 4.2), WHEEL + Vector3(0, 0, s * 2.6), 0.42, WHITE, 0.0, 6)
	kit.beam(WHEEL - Vector3(0, 0, 3), WHEEL + Vector3(0, 0, 3), 0.8, TEAL, 0.0, 8)
	add_kit(kit)
	_big_wheel()
	lamp(Vector3(PIER_X, 12, -74), Color(1.0, 0.62, 0.42), 5.0, 40)


func _big_wheel() -> void:
	var radius := 19.0
	_wheel = Node3D.new()
	_wheel.position = WHEEL
	add_child(_wheel)
	var kit := MeshKit.new()
	var spokes := 16
	for s: float in [-1.4, 1.4]:
		for i in spokes * 2:
			var a := TAU * i / (spokes * 2)
			var b := TAU * (i + 1) / (spokes * 2)
			kit.beam(Vector3(cos(a) * radius, sin(a) * radius, s), Vector3(cos(b) * radius, sin(b) * radius, s), 0.2, WHITE, 0.0, 5)
			for k in 2:
				var c := a + k * TAU / (spokes * 4)
				kit.ellipsoid(Vector3(cos(c) * radius, sin(c) * radius, s * 1.18), Vector3.ONE * 0.24, FAIRY[(i + k) % 5], 1.0, 4, 6)
		for i in spokes:
			var a := TAU * i / spokes
			var rim := Vector3(cos(a) * radius, sin(a) * radius, s)
			kit.beam(Vector3(0, 0, s), rim, 0.11, WHITE, 0.0, 4)
			for k in range(1, 9):
				kit.ellipsoid(rim * (k / 9.0) * Vector3(1, 1, 0) + Vector3(0, 0, s * 1.14), Vector3.ONE * 0.17,
					[Color(1.0, 0.45, 0.35), Color(1.0, 0.82, 0.4)][i % 2], 1.0, 3, 5)
	add_kit(kit, Transform3D.IDENTITY, 0.0, _wheel)
	for i in spokes:
		var cabin := MeshKit.new()
		var colour: Color = FAIRY[i % 5]
		cabin.soft_box(Vector3(0, -2.1, 0), Vector3(2.4, 1.2, 2.2), 0.3, colour)
		cabin.box(Vector3(0, -1.2, 0), Vector3(1.9, 0.7, 1.7), LAMPLIGHT, 0.8)
		cabin.cylinder(Vector3(0, -0.8, 0), 1.6, 0.1, 0.9, 8, colour)
		var node := add_kit(cabin)
		node.set_meta("angle", TAU * i / spokes)
		_gondolas.append(node)
	# A thin slab keeps the sleigh from flying through the turning wheel.
	solid(WHEEL, Vector3(radius * 1.5, radius * 1.5, 3.4))
	solid(WHEEL, Vector3(radius * 2.1, radius * 0.9, 3.4))
	solid(WHEEL, Vector3(radius * 0.9, radius * 2.1, 3.4))


func _lighthouse() -> void:
	var at := on_ground(LIGHTHOUSE.x, LIGHTHOUSE.y, -0.4)
	add_mesh(RegionModels.custom("lighthouse"), place(at, 0.4, 2.2))
	solid(at + Vector3.UP * 16, Vector3(7.5, 33, 7.5))
	claim(at.x, at.z, 14)
	pool(at + Vector3.UP * 0.8, 18, LAMPLIGHT)
	_beam = Node3D.new()
	_beam.position = at + Vector3.UP * 13.55 * 2.2
	add_child(_beam)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 20
	for turn: float in [0.0, PI]:
		var aim := Basis(Vector3.UP, turn)
		for i in sides:
			var a := TAU * i / sides
			var b := TAU * (i + 1) / sides
			for v: Vector2 in [Vector2(a, 0), Vector2(b, 0), Vector2(b, 1), Vector2(a, 0), Vector2(b, 1), Vector2(a, 1)]:
				var ring := Vector3(cos(v.x), sin(v.x) * 0.7, 0)
				tool.set_normal(aim * ring)
				tool.set_uv(Vector2(v.x / TAU, v.y))
				tool.add_vertex(aim * (ring * lerpf(1.0, 13.0, v.y) + Vector3(0, -v.y * 6.0, -v.y * 170.0)))
	tool.set_material(RegionModels.shader_material("beam"))
	add_mesh(tool.commit(), Transform3D.IDENTITY, _beam, false)
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.86, 0.6)
	spot.light_energy = 14.0
	spot.spot_range = 190.0
	spot.spot_angle = 7.0
	spot.spot_attenuation = 0.6
	spot.rotation.x = -0.10
	_beam.add_child(spot)
	bulb(_beam.position, Color(1.0, 0.9, 0.65), 1.7)


func _sea_arch() -> void:
	var from := Vector3(ARCH_A.x, 6, ARCH_A.y)
	var to := Vector3(ARCH_B.x, 6, ARCH_B.y)
	rock_arch(from, to, 27.0, 9.5, [Color(0.62, 0.44, 0.48), Color(0.48, 0.34, 0.46)])
	var kit := MeshKit.new()
	for k in 5:
		var a := PI * (k + 1.5) / 7.0
		var p := from.lerp(to, 0.5 - cos(a) * 0.5) + Vector3.UP * (sin(a) * 27.0 + 5.2)
		kit.ellipsoid(p, Vector3(4.0, 1.7, 3.6), Color(0.34, 0.50, 0.32), 0.0, 5, 8)
	string_lights(from + Vector3(5, 18, 0), to + Vector3(-5, 18, 0), 3.0, 1.0)
	add_kit(kit)
