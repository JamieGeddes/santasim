class_name CityLandmarks
extends SceneryRegion
## City building blocks, plus the landmarks, park and bridges that give each district its own shape.

const PITCH := 60.0
const TILE := 12.0
const RIVER_ROW := 1
const BANK := Vector2(66, 114)
const PARK := Vector3(0, 0.6, -30)
const WALLS := [Color(0.55, 0.26, 0.24), Color(0.28, 0.36, 0.52), Color(0.62, 0.46, 0.32), Color(0.22, 0.42, 0.46),
	Color(0.42, 0.30, 0.50), Color(0.66, 0.60, 0.58)]
const GLASS := [Color(0.10, 0.20, 0.36), Color(0.12, 0.30, 0.36), Color(0.22, 0.16, 0.38)]
const STONE := Color(0.46, 0.48, 0.60)
const STEEL := Color(0.24, 0.42, 0.56)

var _boxes: Array[Transform3D] = []
var _box_colours := PackedColorArray()
var _box_info := PackedColorArray()
var _models := {}
var _roofs := MeshKit.new()


func _add_model(id: String, xf: Transform3D, snow := 1.0, glow := "") -> void:
	var key := [id, snow, glow]
	if not _models.has(key):
		_models[key] = [] as Array[Transform3D]
	(_models[key] as Array[Transform3D]).append(xf)


func _block_centre(i: int, j: int) -> Vector3:
	return Vector3((i + 0.5) * PITCH, 0, (j + 0.5) * PITCH)


func _courtyard_tree(at: Vector3) -> void:
	var h := rng.randf_range(5.0, 8.0)
	_roofs.cylinder(at, 0.25, 0.2, 1.0, 5, Color(0.36, 0.24, 0.18))
	for k in 3:
		_roofs.cylinder(at + Vector3.UP * (0.8 + k * h * 0.26), h * (0.28 - k * 0.07), h * 0.03, h * 0.40, 7,
			Color(0.10, 0.40, 0.30).lerp(SNOW, k * 0.18), 0.0, false)


## One facade box. style: 0 brick, 1 glass, 2 art deco.
func tower(at: Vector3, size: Vector3, wall: Color, style: float, shop := 1.0, lit := 0.62) -> void:
	_boxes.append(Transform3D(Basis.from_scale(size), at))
	_box_colours.append(wall)
	_box_info.append(Color(style, lit * rng.randf_range(0.75, 1.15), rng.randf(), shop))
	solid(at + Vector3.UP * size.y * 0.5, size)
	_roofs.box(at + Vector3.UP * (size.y + 0.1), Vector3(size.x + 0.5, 0.7, size.z + 0.5), wall.lightened(0.25))
	_roofs.box(at + Vector3.UP * (size.y + 0.5), Vector3(size.x + 0.2, 0.3, size.z + 0.2), SNOW)


# --- Landmarks ------------------------------------------------------------

func _plaza(i: int, j: int) -> Vector3:
	var c := _block_centre(i, j)
	_roofs.box(c + Vector3.UP * 0.3, Vector3(48, 0.6, 48), Color(0.66, 0.70, 0.84))
	solid(c + Vector3.UP * 0.3, Vector3(48, 0.6, 48))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var at := c + Vector3(sx * 20, 0.6, sz * 20)
			_courtyard_tree(at)
			for k in 14:
				bulb(at + Vector3(cos(k * 1.9) * (1.9 - k * 0.12), 1.2 + k * 0.4, sin(k * 1.9) * (1.9 - k * 0.12)), FAIRY[k % 5], 0.15)
			pool(at + Vector3.UP * 0.15, 6)
	return c + Vector3.UP * 0.6


func _landmarks() -> void:
	_star_tower(_plaza(-2, -3))
	_twin_towers(_plaza(1, -3))
	_gate(_plaza(-3, -2))
	_drum(_plaza(2, -2))
	_clock_tower(Vector3(-30, 0.6, 38))
	_blimp()


func _star_tower(at: Vector3) -> void:
	var y := at.y
	var cream := Color(0.72, 0.60, 0.50)
	for step: Vector2 in [Vector2(32, 33), Vector2(25, 26.4), Vector2(17, 19.8), Vector2(9, 9.9)]:
		tower(Vector3(at.x, y, at.z), Vector3(step.x, step.y, step.x), cream, 2.0, 1.0 if y < 2 else 0.0, 0.8)
		y += step.y
		for s: float in [-0.5, 0.5]:
			for q: float in [-0.5, 0.5]:
				var a := Vector3(at.x + s * step.x, y + 0.8, at.z + q * step.x)
				string_lights(a, Vector3(at.x - s * step.x, y + 0.8, at.z + q * step.x), 0.0, 1.1, WARM, 0.2)
				string_lights(a, Vector3(at.x + s * step.x, y + 0.8, at.z - q * step.x), 0.0, 1.1, WARM, 0.2)
	_roofs.cylinder(Vector3(at.x, y, at.z), 2.6, 0.3, 12, 8, Color(1.0, 0.72, 0.36), 0.5)
	_roofs.star(Vector3(at.x, y + 15, at.z), 4.6, Color(1.0, 0.85, 0.40))
	lamp(Vector3(at.x, y + 4, at.z + 12), Color(1.0, 0.75, 0.45), 6.0, 45)


## Two glass towers. The gap and the skybridge make a slot to fly through.
func _twin_towers(at: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		var p := at + Vector3(s * 17.0, 0, 0)
		tower(p, Vector3(15, 82.5, 22), Color(0.10, 0.26, 0.38), 1.0, 1.0, 0.7)
		tower(p + Vector3.UP * 82.5, Vector3(9, 6.6, 14), Color(0.10, 0.26, 0.38), 1.0, 0.0, 1.0)
		for c: Vector2 in [Vector2(-7.6, -11.1), Vector2(7.6, -11.1), Vector2(-7.6, 11.1), Vector2(7.6, 11.1)]:
			string_lights(p + Vector3(c.x, 2, c.y), p + Vector3(c.x, 82, c.y), 0.0, 2.4,
				[FAIRY[0], FAIRY[0], Color.WHITE] if s < 0 else [FAIRY[1], FAIRY[1], Color.WHITE], 0.22)
	var bridge := at + Vector3.UP * 50.0
	_roofs.box(bridge, Vector3(20, 4.2, 6), Color(0.40, 0.50, 0.62))
	_roofs.box(bridge + Vector3.UP * 0.2, Vector3(19, 2.2, 6.1), Color(1.0, 0.76, 0.45), 1.0)
	_roofs.box(bridge + Vector3.UP * 2.3, Vector3(20, 0.5, 6.6), SNOW)
	solid(bridge, Vector3(20, 4.6, 6))


## Office block with a hole big enough for a sleigh.
func _gate(at: Vector3) -> void:
	var rose := Color(0.48, 0.24, 0.40)
	for s: float in [-1.0, 1.0]:
		tower(at + Vector3(s * 18, 0, 0), Vector3(12, 29.7, 26), rose, 0.0)
	tower(at + Vector3.UP * 29.7, Vector3(48, 19.8, 26), rose, 0.0, 0.0)
	_roofs.box(at + Vector3.UP * 29.5, Vector3(24, 0.5, 26.2), Color(1.0, 0.70, 0.38), 0.7)
	for z: float in [-13.4, 13.4]:
		for i in 5:
			string_lights(at + Vector3(-12, 29, z), at + Vector3(12, 29, z), 1.2 + i * 1.3, 1.2)


func _drum(at: Vector3) -> void:
	var sides := 22
	var r := 14.0
	for f in 19:
		var y := at.y + f * 3.6
		var radius := r - (2.5 if f > 14 else 0.0)
		_roofs.cylinder(Vector3(at.x, y + 2.6, at.z), radius + 0.35, radius + 0.35, 1.0, sides, Color(0.22, 0.40, 0.52), 0.0, true)
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			var lit := rng.randf() < 0.6
			var tint := Color(1.0, 0.72, 0.40) if rng.randf() < 0.85 else Color(0.45, 0.85, 1.0)
			_roofs.box(Vector3(at.x + cos(a) * (radius - 0.3), y + 1.3, at.z + sin(a) * (radius - 0.3)),
				Vector3(TAU * radius / sides - 0.3, 2.6, 0.4), tint if lit else Color(0.10, 0.16, 0.30), 0.7 if lit else 0.0, PI * 0.5 - a)
	var top := at + Vector3.UP * 68.4
	_roofs.cylinder(top, 12.2, 11.5, 0.8, sides, SNOW)
	_roofs.beam(top, top + Vector3.UP * 14, 0.3, Color(0.8, 0.85, 0.95))
	_roofs.ellipsoid(top + Vector3.UP * 14.5, Vector3.ONE * 0.9, Color(1.0, 0.25, 0.25), 1.0)
	solid(at + Vector3.UP * 34, Vector3(24, 68, 24))


func _clock_tower(at: Vector3) -> void:
	var brick := Color(0.60, 0.34, 0.26)
	tower(at, Vector3(8, 29.7, 8), brick, 2.0, 0.0, 0.5)
	var face := at + Vector3.UP * 34.5
	_roofs.box(face, Vector3(9.4, 9, 9.4), brick.lightened(0.12))
	for i in 4:
		var out := Basis(Vector3.UP, i * PI * 0.5) * Vector3.BACK
		var flat := Basis(Vector3.UP, i * PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5)
		_roofs.tube(Transform3D(flat, face + out * 4.7), 3.7, 3.7, 0.2, 18, Color(0.95, 0.72, 0.28))
		_roofs.tube(Transform3D(flat, face + out * 4.8), 3.2, 3.2, 0.25, 18, Color(1.0, 0.88, 0.62), 0.75)
		var side := Basis(Vector3.UP, i * PI * 0.5) * Vector3.RIGHT
		_roofs.beam(face + out * 5.15, face + out * 5.15 + Vector3.UP * 2.5, 0.16, Color(0.12, 0.10, 0.20))
		_roofs.beam(face + out * 5.15, face + out * 5.15 + side * -0.7 + Vector3.UP * 1.5, 0.2, Color(0.12, 0.10, 0.20))
	_roofs.cylinder(face + Vector3.UP * 4.5, 7.2, 0.2, 11, 4, Color(0.16, 0.44, 0.42), 0.0, false)
	_roofs.ellipsoid(face + Vector3.UP * 15.8, Vector3.ONE * 0.6, Color(1.0, 0.85, 0.4), 1.0)
	solid(face, Vector3(9.4, 10, 9.4))


func _blimp() -> void:
	var kit := MeshKit.new()
	kit.ellipsoid(Vector3.ZERO, Vector3(5, 5, 14), Color(0.82, 0.16, 0.20), 0.12, 12, 16)
	kit.ellipsoid(Vector3.ZERO, Vector3(5.1, 5.1, 4.5), Color(0.96, 0.94, 0.92), 0.12, 12, 16)
	kit.soft_box(Vector3(0, -5.6, 0), Vector3(2.4, 2, 6), 0.4, Color(0.24, 0.20, 0.34))
	kit.box(Vector3(0, -5.4, 0), Vector3(2.5, 0.8, 5), Color(1.0, 0.76, 0.42), 1.0)
	kit.box(Vector3(0, 0, 13), Vector3(0.4, 10, 4), Color(0.95, 0.75, 0.3))
	kit.box(Vector3(0, 0, 13), Vector3(10, 0.4, 4), Color(0.95, 0.75, 0.3))
	for i in 20:
		var a := TAU * i / 20.0
		kit.ellipsoid(Vector3(cos(a) * 5.15, sin(a) * 5.15, 0), Vector3.ONE * 0.28, FAIRY[i % 5], 1.0, 4, 6)
	var ship := AnimatableBody3D.new()
	ship.sync_to_physics = false
	ship.collision_layer = 1
	ship.collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := BoxShape3D.new()
	capsule.size = Vector3(8, 10, 24)
	shape.shape = capsule
	ship.add_child(shape)
	add_kit(kit, Transform3D.IDENTITY, 0.0, ship)
	var points := []
	for i in 12:
		var a := TAU * i / 12.0
		points.append(Vector3(cos(a) * 170, 98 + sin(a * 2) * 5, sin(a) * 150 - 40))
	ride(ship, smooth_curve(points, true), 200, 6.0)


# --- Park -----------------------------------------------------------------

func _park() -> void:
	_roofs.box(Vector3(0, 0.3, -30), Vector3(108, 0.6, 48), Color(0.74, 0.80, 0.94))
	solid(Vector3(0, 0.3, -30), Vector3(108, 0.6, 48))
	giant_tree(PARK, 36.0)
	for s: float in [-1.0, 1.0]:
		_roofs.cylinder(Vector3(s * 33, 0.6, -30), 14.5, 14.5, 0.3, 28, STONE if s > 0 else Color(0.5, 0.42, 0.62))
		_roofs.cylinder(Vector3(s * 33, 0.7, -30), 13.8, 13.8, 0.3, 28, Color(0.62, 0.84, 0.98), 0.12)
		for i in 14:
			var a := TAU * i / 14.0
			var p := Vector3(s * 33 + cos(a) * 15.5, 0.6, -30 + sin(a) * 15.5)
			var q := Vector3(s * 33 + cos(a + TAU / 14) * 15.5, 0.6, -30 + sin(a + TAU / 14) * 15.5)
			_roofs.cylinder(p, 0.12, 0.1, 3.6, 5, Color(0.2, 0.2, 0.3))
			string_lights(p + Vector3.UP * 3.6, q + Vector3.UP * 3.6, 0.7, 0.8)
		pool(Vector3(s * 33, 1.15, -30), 17, Color(1.0, 0.7, 0.55))
	add_skaters(Vector3(33, 1.0, -30), Vector2(12.5, 12.5), 20)
	# Market huts and trees round the edge.
	for i in 18:
		var x := -50.0 + i * 5.9
		for z: float in [-51.0, -9.0]:
			if i % 3 == 1:
				_hut(Vector3(x, 0.6, z), 0.0 if z < -30 else PI)
			else:
				_courtyard_tree(Vector3(x, 0.6, z + rng.randf_range(-1.5, 1.5)))


func _hut(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_roofs.box(at + Vector3.UP * 1.2, Vector3(4, 2.4, 2.8), Color(0.50, 0.30, 0.20), 0.0, yaw)
	_roofs.box(at + Vector3.UP * 1.6 + turn * Vector3(0, 0, 1.3), Vector3(3.3, 1.1, 0.4), Color(1.0, 0.70, 0.36), 1.0, yaw)
	_roofs.gable(at + Vector3.UP * 2.4, Vector3(3.8, 1.5, 4.8), SNOW, yaw + PI * 0.5)
	string_lights(at + Vector3.UP * 2.5 + turn * Vector3(-2.2, 0, 1.9), at + Vector3.UP * 2.5 + turn * Vector3(2.2, 0, 1.9), 0.2, 0.5)
	pool(at + turn * Vector3(0, 0.15, 3.5), 4.5)


# --- Bridges --------------------------------------------------------------

func _bridges() -> void:
	_tower_bridge()
	for x: float in [-120.0, 120.0]:
		_arch_bridge(x)


func _road_deck(x: float, kit: MeshKit) -> void:
	kit.box(Vector3(x, -0.3, 90), Vector3(13, 1.4, 50), STONE)
	for i in 4:
		_add_model("road_straight", place(Vector3(x, 0.0, 72 + i * 12), 0, 6.0), 0.0, "none")
	solid(Vector3(x, -0.2, 90), Vector3(13, 1.6, 50))


func _tower_bridge() -> void:
	var kit := MeshKit.new()
	_road_deck(0, kit)
	for z: float in [77.0, 103.0]:
		for s: float in [-1.0, 1.0]:
			var foot := Vector3(s * 9.5, -5, z)
			kit.box(foot + Vector3.UP * 18, Vector3(5, 36, 6), Color(0.70, 0.66, 0.66))
			for k in 4:
				kit.box(foot + Vector3(0, 9.0 + k * 7.0, 0), Vector3(5.5, 0.6, 6.5), Color(0.86, 0.84, 0.88))
				for side: float in [-1.0, 1.0]:
					kit.window(foot + Vector3(0, 12.5 + k * 7.0, side * 3.0), Vector3(0, 0, side), 1.4, 2.6,
						Color(0.86, 0.84, 0.88), Color(1.0, 0.70, 0.36))
			kit.cylinder(foot + Vector3.UP * 36, 3.9, 0.1, 9, 4, Color(0.18, 0.40, 0.56), 0.0, false)
			kit.ellipsoid(foot + Vector3.UP * 45.2, Vector3.ONE * 0.45, Color(1.0, 0.85, 0.4), 1.0, 4, 6)
			solid(foot + Vector3.UP * 20, Vector3(5, 40, 6))
		kit.box(Vector3(0, 28, z), Vector3(15, 3.2, 4), STEEL)
		kit.box(Vector3(0, 28, z), Vector3(14.6, 1.2, 4.1), Color(1.0, 0.74, 0.42), 0.9)
		kit.box(Vector3(0, 29.8, z), Vector3(15, 0.4, 4.6), SNOW)
		solid(Vector3(0, 28, z), Vector3(15, 3.6, 4))
	for s: float in [-1.0, 1.0]:
		var x := s * 9.5
		kit.box(Vector3(x, 27, 90), Vector3(1.6, 1.4, 21), STEEL)
		kit.box(Vector3(x, 27.9, 90), Vector3(2.0, 0.4, 21), SNOW)
		solid(Vector3(x, 27, 90), Vector3(1.6, 1.8, 21))
		for end: float in [-1.0, 1.0]:
			var last := Vector3(x, 24, 90 + end * 16)
			for k in range(1, 9):
				var t := k / 8.0
				var next := Vector3(x, lerpf(24, 1.5, 1.0 - pow(1.0 - t, 2.0)), 90 + end * (16 + 24 * t))
				kit.beam(last, next, 0.28, STEEL)
				string_lights(last + Vector3.UP * 0.4, next + Vector3.UP * 0.4, 0.0, 1.0, WARM, 0.2)
				last = next
		string_lights(Vector3(x, 26, 80), Vector3(x, 26, 100), 1.6, 0.9)
	add_kit(kit)
	lamp(Vector3(0, 14, 90), Color(1.0, 0.72, 0.45), 4.0, 38)


func _arch_bridge(x: float) -> void:
	var kit := MeshKit.new()
	_road_deck(x, kit)
	for s: float in [-6.6, 6.6]:
		var last := Vector3(x + s, 0.5, 64)
		for k in range(1, 15):
			var t := k / 14.0
			var next := Vector3(x + s, 0.5 + sin(t * PI) * 13.0, 64 + 52 * t)
			kit.beam(last, next, 0.5, Color(0.70, 0.22, 0.26), 0.0, 6)
			string_lights(last + Vector3.UP * 0.7, next + Vector3.UP * 0.7, 0.0, 1.0, WARM, 0.18)
			if k < 14:
				kit.beam(next, Vector3(next.x, 0.4, next.z), 0.1, Color(0.70, 0.22, 0.26), 0.0, 4)
			last = next
	add_kit(kit)
