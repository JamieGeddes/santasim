class_name CoastHouse
extends HouseBuilder
## Whitewashed seaside house with a tiled roof terrace for the sleigh, a taller side room and a pergola.

const WHITE := Color(0.97, 0.94, 0.90)
const TILE := Color(0.88, 0.45, 0.28)
const TEAL := Color(0.10, 0.62, 0.64)
const AMBER := Color(1.0, 0.68, 0.30)
const ACCENTS := [TEAL, Color(0.20, 0.42, 0.78), Color(0.88, 0.38, 0.42), Color(0.95, 0.70, 0.25)]
const HALF := Vector2(5.0, 5.8)


func _build() -> void:
	var accent: Color = ACCENTS[variant % ACCENTS.size()]
	var top := 0.4 + floors * 3.2
	_kit.box(Vector3(0, -2.8, 0), Vector3(HALF.x * 2 + 0.4, 6.4, HALF.y * 2 + 0.4), TILE.darkened(0.15))
	_kit.soft_box(Vector3(0, top * 0.5, 0), Vector3(HALF.x * 2, top, HALF.y * 2), 0.25, WHITE)
	for f in floors:
		var y := 0.4 + f * 3.2 + 1.7
		for side: float in [-1.0, 1.0]:
			for k in 3:
				if f == 0 and k == 1 and side < 0.0:
					_door(Vector3(0, 0.4, -HALF.y), accent)
				else:
					_shuttered(Vector3((k - 1) * 3.0, y, side * HALF.y), Vector3(0, 0, side), accent)
			for k in 3:
				_shuttered(Vector3(side * HALF.x, y, (k - 1) * 3.4), Vector3(side, 0, 0), accent)
		if f > 0:
			_kit.box(Vector3(0, 0.4 + f * 3.2, 0), Vector3(HALF.x * 2 + 0.2, 0.16, HALF.y * 2 + 0.2), accent)
	# Terracotta deck inside a low white kerb.
	var deck := top + 0.25
	_kit.box(Vector3(0, top + 0.1, 0), Vector3(HALF.x * 2 + 0.6, 0.3, HALF.y * 2 + 0.6), TILE)
	for s: float in [-1.0, 1.0]:
		_kit.soft_box(Vector3(s * (HALF.x + 0.15), top + 0.3, 0), Vector3(0.5, 0.7, HALF.y * 2 + 0.8), 0.12, WHITE)
		_kit.soft_box(Vector3(0, top + 0.25, s * (HALF.y + 0.15)), Vector3(HALF.x * 2 + 0.8, 0.6, 0.5), 0.12, WHITE)
	for i in 5:
		_kit.box(Vector3(0, deck + 0.01, (i - 2) * 2.3), Vector3(HALF.x * 2 - 0.4, 0.02, 0.07), TILE.darkened(0.2))
	block(Vector3(0, deck * 0.5 - 1.5, 0), Vector3(HALF.x * 2 + 0.6, deck + 3.0, HALF.y * 2 + 0.6))
	eave_lights(HALF + Vector2(0.5, 0.5), top + 0.1)
	park(Vector2(-0.9, 0.9), Vector2(2.2, 0.3), deck, WHITE, TILE, false)
	_side_room(top, accent)
	_pots(deck)


## Tower room on the left, with a dome or a pergola.
func _side_room(top: float, accent: Color) -> void:
	var x := -HALF.x - 2.4
	var height := top + 2.4
	_kit.box(Vector3(x, -2.8, -1.0), Vector3(5.2, 6.4, 6.4), TILE.darkened(0.15))
	_kit.soft_box(Vector3(x, height * 0.5, -1.0), Vector3(5.0, height, 6.0), 0.25, WHITE)
	block(Vector3(x, height * 0.5, -1.0), Vector3(5.0, height, 6.0))
	for f in floors:
		_shuttered(Vector3(x, 2.1 + f * 3.2, -4.0), Vector3.FORWARD, accent)
		_shuttered(Vector3(x - 2.5, 2.1 + f * 3.2, -1.0), Vector3.LEFT, accent)
		_shuttered(Vector3(x, 2.1 + f * 3.2, 2.0), Vector3.BACK, accent)
	if variant % 2 == 0:
		_kit.ellipsoid(Vector3(x, height - 0.1, -1.0), Vector3(2.2, 2.0, 2.2), accent, 0.0, 10, 18)
		_kit.beam(Vector3(x, height + 1.8, -1.0), Vector3(x, height + 2.8, -1.0), 0.07, AMBER)
		_kit.ellipsoid(Vector3(x, height + 2.9, -1.0), Vector3.ONE * 0.2, AMBER, 1.0, 4, 6)
	else:
		for sx: float in [-1.9, 1.9]:
			for sz: float in [-3.4, 1.4]:
				_kit.box(Vector3(x + sx, height + 1.1, sz), Vector3(0.18, 2.2, 0.18), Color(0.48, 0.30, 0.20))
		for i in 6:
			_kit.box(Vector3(x, height + 2.25, -3.4 + i * 0.96), Vector3(4.6, 0.14, 0.16), Color(0.48, 0.30, 0.20))
			_kit.ellipsoid(Vector3(x - 1.8 + (i % 3) * 1.7, height + 2.4, -3.2 + i * 0.9), Vector3(0.7, 0.4, 0.6),
				Color(0.86, 0.22, 0.52), 0.0, 5, 8)
		string_lights(Vector3(x - 1.9, height + 2.1, -3.4), Vector3(x + 1.9, height + 2.1, 1.4), 0.3, 0.5)
	_kit.box(Vector3(x, height + 0.05, -1.0), Vector3(5.2, 0.16, 6.2), TILE)


func _pots(deck: float) -> void:
	for at: Vector3 in [Vector3(4.2, deck, 4.9), Vector3(4.2, deck, -4.9), Vector3(-4.2, deck, 4.9)]:
		_kit.cylinder(at, 0.32, 0.45, 0.65, 8, TILE.darkened(0.1))
		_kit.ellipsoid(at + Vector3.UP * 1.0, Vector3(0.6, 0.55, 0.6), Color(0.16, 0.48, 0.30), 0.0, 5, 8)
		for i in 5:
			_kit.ellipsoid(at + Vector3(cos(i * 1.3) * 0.45, 1.2 + (i % 2) * 0.2, sin(i * 1.3) * 0.45), Vector3.ONE * 0.16,
				Color(0.95, 0.30, 0.50), 0.0, 4, 6)


func _door(at: Vector3, accent: Color) -> void:
	_kit.box(at + Vector3(0, 1.1, -0.05), Vector3(1.7, 2.4, 0.2), WHITE.darkened(0.12))
	_kit.box(at + Vector3(0, 1.05, -0.12), Vector3(1.2, 2.1, 0.2), accent)
	_kit.ellipsoid(at + Vector3(0, 1.6, -0.25), Vector3(0.35, 0.35, 0.1), Color(0.12, 0.50, 0.28), 0.0, 5, 10)
	_kit.box(at + Vector3(0, -0.3, -0.9), Vector3(2.4, 0.6, 1.6), WHITE)
	_kit.ellipsoid(at + Vector3(1.2, 2.0, -0.3), Vector3.ONE * 0.2, AMBER, 1.0, 4, 6)


func _shuttered(at: Vector3, out: Vector3, accent: Color) -> void:
	_kit.window(at, out, 0.95, 1.3, WHITE.darkened(0.08), AMBER)
	var yaw := atan2(out.x, out.z)
	for s: float in [-0.95, 0.95]:
		_kit.box(at + out * 0.06 + Basis(Vector3.UP, yaw) * Vector3(s, 0, 0), Vector3(0.45, 1.5, 0.14), accent, 0.0, yaw)
