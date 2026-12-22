class_name CityHouse
extends HouseBuilder
## Brick apartment block with a snowy roof terrace. `floors` sets how high the sleigh has to land.

const WALLS := [Color(0.62, 0.27, 0.22), Color(0.20, 0.42, 0.44), Color(0.78, 0.55, 0.30), Color(0.40, 0.32, 0.55)]
const STONE := Color(0.70, 0.72, 0.80)
const LEVEL := 3.3
const SIDE := 12.0


func _build() -> void:
	var wall: Color = WALLS[variant % WALLS.size()]
	var top := floors * LEVEL
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = RegionModels.facade_mesh()
	multi.instance_count = 1
	multi.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3(SIDE - 0.4, top, SIDE - 0.4)), Vector3.ZERO))
	multi.set_instance_color(0, wall)
	multi.set_instance_custom_data(0, Color(0, 0.75, fposmod(variant * 0.37 + floors * 0.13, 1.0), 1))
	var shell := MultiMeshInstance3D.new()
	shell.multimesh = multi
	add_child(shell)
	_kit.box(Vector3(0, 0.3, 0), Vector3(SIDE, 0.6, SIDE), STONE)
	_kit.box(Vector3(0, LEVEL + 0.1, 0), Vector3(SIDE + 0.3, 0.4, SIDE + 0.3), STONE)
	for s: float in [-1.0, 1.0]:
		_awning(Vector3(s * 3.0, LEVEL - 0.2, SIDE * 0.5 - 0.2))
	# Cornice, then a snowy deck with a kerb low enough for the sleigh to clear.
	_kit.box(Vector3(0, top - 0.2, 0), Vector3(SIDE + 0.7, 0.8, SIDE + 0.7), STONE)
	_kit.soft_box(Vector3(0, top + 0.35, 0), Vector3(SIDE + 0.5, 0.7, SIDE + 0.5), 0.2, SNOW)
	var deck := top + 0.7
	block(Vector3(0, deck * 0.5, 0), Vector3(SIDE + 0.4, deck, SIDE + 0.4))
	for s: float in [-1.0, 1.0]:
		_kit.soft_box(Vector3(s * 6.1, deck + 0.15, 0), Vector3(0.5, 0.6, SIDE + 0.7), 0.15, SNOW)
		_kit.soft_box(Vector3(0, deck + 0.1, s * 6.1), Vector3(SIDE + 0.7, 0.4, 0.5), 0.12, SNOW)
	eave_lights(Vector2(6.45, 6.45), top + 0.5)
	park(Vector2(-1.0, 1.2), Vector2(2.2, 0.4), deck, wall.lightened(0.1))
	_stair_hut(Vector3(4.2, deck, -4.2))
	_tank(Vector3(-4.4, deck, -4.3))
	# Small potted firs in the corners.
	for at: Vector3 in [Vector3(4.9, deck, 4.9), Vector3(-5.0, deck, 4.9)]:
		_kit.cylinder(at, 0.35, 0.45, 0.6, 8, Color(0.72, 0.20, 0.18))
		_kit.cylinder(at + Vector3.UP * 0.6, 0.75, 0.05, 1.9, 8, Color(0.08, 0.42, 0.25), 0.0, false)
		for i in 8:
			bulb(at + Vector3(cos(i * 2.4) * (0.7 - i * 0.07), 0.8 + i * 0.2, sin(i * 2.4) * (0.7 - i * 0.07)), FAIRY[i % 5], 0.08)


func _awning(at: Vector3) -> void:
	for i in 6:
		var colour: Color = Color(0.85, 0.16, 0.16) if i % 2 == 0 else Color(0.96, 0.94, 0.90)
		_kit.box_at(Transform3D(Basis(Vector3.RIGHT, 0.5), at + Vector3((i - 2.5) * 0.7, 0, 0.7)), Vector3(0.7, 0.14, 1.7), colour)


func _stair_hut(at: Vector3) -> void:
	_kit.box(at + Vector3.UP * 1.2, Vector3(2.4, 2.4, 2.6), STONE.darkened(0.25))
	_kit.soft_box(at + Vector3.UP * 2.5, Vector3(2.9, 0.4, 3.1), 0.15, SNOW)
	_kit.box(at + Vector3(-1.22, 1.0, 0), Vector3(0.1, 2.0, 1.0), Color(1.0, 0.68, 0.30), 1.0)
	block(at + Vector3.UP * 1.3, Vector3(2.4, 2.6, 2.6))


func _tank(at: Vector3) -> void:
	for sx: float in [-0.7, 0.7]:
		for sz: float in [-0.7, 0.7]:
			_kit.beam(at + Vector3(sx, 0, sz), at + Vector3(sx * 0.8, 1.6, sz * 0.8), 0.08, Color(0.25, 0.22, 0.25))
	_kit.cylinder(at + Vector3.UP * 1.5, 1.15, 1.05, 1.9, 12, Color(0.50, 0.28, 0.20))
	_kit.cylinder(at + Vector3.UP * 3.4, 1.3, 0.05, 0.9, 12, SNOW)
	block(at + Vector3.UP * 2.1, Vector3(2.0, 4.2, 2.0))
