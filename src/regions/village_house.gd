class_name VillageHouse
extends HouseBuilder
## Timbered chalet with a flat, snowy landing deck and a steep gabled wing beside it.

const PLASTER := [Color(0.95, 0.90, 0.80), Color(0.93, 0.80, 0.62), Color(0.80, 0.42, 0.34), Color(0.62, 0.76, 0.80)]
const ROOFS := [Color(0.72, 0.14, 0.15), Color(0.13, 0.42, 0.28), Color(0.20, 0.34, 0.66), Color(0.80, 0.50, 0.16)]
const TIMBER := Color(0.40, 0.24, 0.15)
const STONE := Color(0.52, 0.55, 0.63)
const AMBER := Color(1.0, 0.66, 0.28)

const HALF := Vector2(4.6, 6.0)


func _build() -> void:
	var wall: Color = PLASTER[variant % PLASTER.size()]
	var base := 1.2
	var height := floors * 3.0
	var top := base + height
	_kit.box(Vector3(0, base * 0.5 - 3.0, 0), Vector3(HALF.x * 2 + 0.5, base + 6.0, HALF.y * 2 + 0.5), STONE)
	_kit.box(Vector3(0, base + height * 0.5, 0), Vector3(HALF.x * 2, height, HALF.y * 2), wall)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_kit.box(Vector3(sx * HALF.x, base + height * 0.5, sz * HALF.y), Vector3(0.5, height, 0.5), TIMBER)
	for f in floors + 1:
		_kit.box(Vector3(0, base + f * 3.0 - (0.15 if f == floors else 0.0), 0),
			Vector3(HALF.x * 2 + 0.25, 0.32, HALF.y * 2 + 0.25), TIMBER)
	for f in floors:
		var y := base + f * 3.0 + 1.65
		for side: float in [-1.0, 1.0]:
			for k in 3:
				var x := (k - 1) * 2.9
				if f == 0 and k == 1 and side < 0.0:
					_door(Vector3(0, base, -HALF.y))
				else:
					_shuttered(Vector3(x, y, side * HALF.y), Vector3(0, 0, side))
			for k in 4:
				_shuttered(Vector3(side * HALF.x, y, (k - 1.5) * 2.9), Vector3(side, 0, 0))
	if floors > 1:
		_balcony(base + 3.0)
	# Chunky snow deck, flat on top, with a soft overhang.
	_kit.box(Vector3(0, top + 0.1, 0), Vector3(HALF.x * 2 + 1.3, 0.3, HALF.y * 2 + 1.3), TIMBER)
	_kit.soft_box(Vector3(0, top + 0.5, 0), Vector3(HALF.x * 2 + 1.7, 0.8, HALF.y * 2 + 1.7), 0.32, SNOW)
	var deck := top + 0.9
	block(Vector3(0, deck * 0.5 - 1.5, 0), Vector3(HALF.x * 2 + 1.4, deck + 3.0, HALF.y * 2 + 1.4))
	eave_lights(HALF + Vector2(0.9, 0.9), top + 0.05)
	park(Vector2(-1.3, 0.6), Vector2(1.9, 0.0), deck)
	_kit.box(Vector3(3.2, deck + 0.04, 4.6), Vector3(1.7, 0.16, 1.7), TIMBER)
	_kit.box(Vector3(3.2, deck + 0.08, 4.6), Vector3(1.3, 0.16, 1.3), AMBER, 0.9)
	_wing(base, top, wall)


## Steep gabled wing along the left side, rising above the deck.
func _wing(base: float, top: float, wall: Color) -> void:
	var width := 5.6
	var x := -HALF.x - width * 0.5
	var length := HALF.y * 2.0 - 1.6
	var eave := top - 0.6
	var ridge := 4.4
	_kit.box(Vector3(x, base * 0.5 - 3.0, 0), Vector3(width + 0.4, base + 6.0, length + 0.4), STONE)
	_kit.box(Vector3(x, (base + eave) * 0.5, 0), Vector3(width, eave - base, length), wall.darkened(0.06))
	_kit.gable(Vector3(x, eave, 0), Vector3(width, ridge, length), wall)
	var tile: Color = ROOFS[variant % ROOFS.size()]
	var pitch := atan2(ridge, width * 0.5)
	var run := Vector2(width * 0.5, ridge).length() + 0.9
	for s: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.BACK, -s * pitch)
		var middle := Vector3(x + s * width * 0.25, eave + ridge * 0.5, 0) + tilt.y * 0.15 + tilt.x * s * 0.25
		_kit.box_at(Transform3D(tilt, middle), Vector3(run, 0.3, length + 1.6), tile)
		_kit.box_at(Transform3D(tilt, middle + tilt.y * 0.3 - tilt.x * s * 0.35), Vector3(run - 0.8, 0.45, length + 1.3), SNOW)
	_kit.soft_box(Vector3(x, eave + ridge + 0.55, 0), Vector3(1.0, 0.7, length + 1.4), 0.25, SNOW)
	for side: float in [-1.0, 1.0]:
		var face := Vector3(0, 0, side)
		_kit.window(Vector3(x, eave + 1.2, side * length * 0.5), face, 1.2, 1.4, TIMBER, AMBER)
		for f in floors:
			_shuttered(Vector3(x, base + f * 3.0 + 1.6, side * length * 0.5), face)
		string_lights(Vector3(x - width * 0.5 - 0.4, eave - 0.3, side * (length * 0.5 + 0.9)),
			Vector3(x, eave + ridge + 0.1, side * (length * 0.5 + 0.9)), 0.0, 0.6)
		string_lights(Vector3(x, eave + ridge + 0.1, side * (length * 0.5 + 0.9)),
			Vector3(x + width * 0.5, eave + 0.8, side * (length * 0.5 + 0.9)), 0.0, 0.6)
	for f in floors:
		for k in 3:
			_shuttered(Vector3(x - width * 0.5, base + f * 3.0 + 1.6, (k - 1) * 3.0), Vector3.LEFT)
	block(Vector3(x, (eave + ridge * 0.6) * 0.5 - 1.5, 0), Vector3(width, eave + ridge * 0.6 + 3.0, length))


func _door(at: Vector3) -> void:
	_kit.box(at + Vector3(0, 1.15, -0.05), Vector3(1.7, 2.5, 0.25), TIMBER)
	_kit.box(at + Vector3(0, 1.05, -0.12), Vector3(1.2, 2.1, 0.25), Color(0.70, 0.13, 0.14))
	_kit.box(at + Vector3(0, 1.65, -0.2), Vector3(0.5, 0.5, 0.2), Color(0.12, 0.45, 0.24))
	_kit.box(at + Vector3(0, 1.65, -0.26), Vector3(0.22, 0.22, 0.2), AMBER, 0.8)
	_kit.box(at + Vector3(0, -0.6, -1.0), Vector3(2.4, 1.2, 1.8), STONE)
	_kit.soft_box(at + Vector3(0, 2.75, -0.7), Vector3(2.8, 0.4, 1.8), 0.15, SNOW)


func _shuttered(at: Vector3, out: Vector3) -> void:
	_kit.window(at, out, 0.95, 1.25, TIMBER, AMBER)
	var yaw := atan2(out.x, out.z)
	var shade: Color = [Color(0.15, 0.42, 0.28), Color(0.66, 0.16, 0.16), Color(0.92, 0.90, 0.84),
		Color(0.20, 0.32, 0.55)][variant % 4]
	for s: float in [-0.95, 0.95]:
		_kit.box(at + out * 0.06 + Basis(Vector3.UP, yaw) * Vector3(s, 0, 0), Vector3(0.45, 1.4, 0.14), shade, 0.0, yaw)
	_kit.box(at + out * 0.16 + Vector3(0, -0.72, 0), Vector3(1.5, 0.14, 0.42), SNOW, 0.0, yaw)


func _balcony(y: float) -> void:
	var z := -HALF.y - 0.8
	_kit.box(Vector3(0, y, z), Vector3(HALF.x * 2, 0.22, 1.6), TIMBER)
	_kit.box(Vector3(0, y + 1.0, z - 0.75), Vector3(HALF.x * 2, 0.14, 0.18), TIMBER)
	_kit.box(Vector3(0, y + 1.1, z - 0.75), Vector3(HALF.x * 2, 0.12, 0.28), SNOW)
	for k in 10:
		_kit.box(Vector3((k - 4.5) * 0.98, y + 0.5, z - 0.75), Vector3(0.12, 0.95, 0.12), TIMBER)
	string_lights(Vector3(-HALF.x, y + 0.9, z - 0.9), Vector3(HALF.x, y + 0.9, z - 0.9), 0.25, 0.7)
