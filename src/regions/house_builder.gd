class_name HouseBuilder
extends DeliveryHouse
## Base for procedural delivery houses. Subclasses build in _build() and call park() to set the markers.

const FAIRY := SceneryRegion.FAIRY
const SNOW := SceneryRegion.SNOW
const BRICK := Color(0.62, 0.30, 0.24)

@export var floors := 2
@export var variant := 0

var _kit := MeshKit.new()
var _body: StaticBody3D
var _bulbs: Array[Transform3D] = []
var _bulb_colours := PackedColorArray()


func _ready() -> void:
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	_build()
	var shell := MeshInstance3D.new()
	shell.mesh = _kit.commit(RegionModels.kit_material())
	add_child(shell)
	if not _bulbs.is_empty():
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = RegionModels.bulb_mesh()
		multi.instance_count = _bulbs.size()
		for i in _bulbs.size():
			multi.set_instance_transform(i, _bulbs[i])
			multi.set_instance_color(i, _bulb_colours[i])
		var lights := MultiMeshInstance3D.new()
		lights.multimesh = multi
		lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lights)


func _build() -> void:
	pass


## Puts the sleigh at `anchor` and a chimney at `chimney`, both on deck height `y`.
func park(anchor: Vector2, chimney: Vector2, y: float, brick := BRICK, cap := SNOW, snowy := true) -> void:
	landing_anchor.position = Vector3(anchor.x, y, anchor.y)
	var foot := Vector3(chimney.x, y, chimney.y)
	chimney_top.position = foot + Vector3.UP * 1.6
	if RegionModels.has_custom("chimney"):
		var stack := MeshInstance3D.new()
		stack.mesh = RegionModels.custom("chimney", "" if snowy else "Snow")
		stack.position = foot
		add_child(stack)
	else:
		# Four walls around a dark, open flue.
		for s: float in [-1.0, 1.0]:
			_kit.box(foot + Vector3(s * 0.48, 0.75, 0), Vector3(0.24, 1.5, 1.2), brick)
			_kit.box(foot + Vector3(0, 0.75, s * 0.48), Vector3(0.72, 1.5, 0.24), brick)
			_kit.box(foot + Vector3(s * 0.5, 1.5, 0), Vector3(0.36, 0.2, 1.36), cap)
			_kit.box(foot + Vector3(0, 1.5, s * 0.5), Vector3(0.66, 0.2, 0.36), cap)
		_kit.box(foot + Vector3(0, 0.55, 0), Vector3(0.74, 0.1, 0.74), Color(0.9, 0.35, 0.1), 0.6)
	block(foot + Vector3.UP * 0.8, Vector3(1.2, 1.6, 1.2))


func block(at: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	_body.add_child(shape)


func bulb(at: Vector3, colour: Color, size := 0.14) -> void:
	_bulbs.append(Transform3D(Basis.from_scale(Vector3.ONE * size), at))
	_bulb_colours.append(colour)


func string_lights(a: Vector3, b: Vector3, sag := 0.5, spacing := 1.0, colours: Array = FAIRY) -> void:
	var count := maxi(int(a.distance_to(b) / spacing), 1)
	for i in count + 1:
		var t := float(i) / count
		bulb(a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t), colours[i % colours.size()])


## Lights hung along the four edges of a deck of the given half size.
func eave_lights(half: Vector2, y: float, colours: Array = FAIRY) -> void:
	var c: Array[Vector3] = [Vector3(-half.x, y, -half.y), Vector3(half.x, y, -half.y), Vector3(half.x, y, half.y),
		Vector3(-half.x, y, half.y)]
	for i in 4:
		var a := c[i]
		var b := c[(i + 1) % 4]
		var parts := maxi(int(a.distance_to(b) / 3.5), 1)
		for k in parts:
			string_lights(a.lerp(b, float(k) / parts), a.lerp(b, float(k + 1) / parts), 0.3, 0.75, colours)
