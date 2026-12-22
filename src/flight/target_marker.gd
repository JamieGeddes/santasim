class_name TargetMarker
extends Control
## Badge that points at the nearest target. It clings to the screen edge when the target is out of view.

const SIZE := 84.0
const PROMPT_ROOM := 90.0  ## Keeps clear of the button prompts.
const MARGIN := Vector2(120, 130)

var _icon: CargoIcon
var _distance: Label
var _angle := 0.0
var _at_edge := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon = CargoIcon.create(0, SIZE)
	_icon.position = Vector2.ONE * -SIZE * 0.5
	add_child(_icon)
	_distance = HudKit.label("", 30)
	_distance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_distance.size = Vector2(160, 36)
	_distance.position = Vector2(-80, SIZE * 0.5 + 8)
	add_child(_distance)


## In view, the beacon's own badge does the pointing and only the distance is added above it.
func point_at(house: DeliveryHouse, above_badge: Vector3, camera: Camera3D, metres: float, delta: float) -> void:
	visible = house != null
	if house == null:
		return
	_icon.kind = house.wanted
	_distance.text = "%d m" % (roundi(metres / 5.0) * 5 if metres > 20.0 else roundi(metres))
	var area := get_viewport_rect().size
	var local := camera.global_transform.affine_inverse() * above_badge
	var in_front := local.z < -0.1
	var spot := camera.unproject_position(above_badge) if in_front else Vector2.ZERO
	var was_edge := _at_edge
	# A little slack stops the marker flickering between its two forms.
	var inner := Rect2(MARGIN, area - MARGIN * 2.0 - Vector2(0, PROMPT_ROOM))
	var view := inner.grow(70.0 if was_edge else 110.0)
	_at_edge = not in_front or spot.x < view.position.x or spot.x > view.end.x or spot.y > view.end.y
	_icon.visible = _at_edge
	if _at_edge:
		_place_at_edge(local, in_front, inner, was_edge, delta)
		_distance.position.y = -SIZE * 0.5 - 46.0 if sin(_angle) > 0.5 else SIZE * 0.5 + 8.0  # Clear of the arrow.
	else:
		position = Vector2(spot.x, maxf(spot.y, MARGIN.y + 20.0))
		_distance.position.y = -44.0
	queue_redraw()


func _place_at_edge(local: Vector3, in_front: bool, inner: Rect2, was_edge: bool, delta: float) -> void:
	var way := Vector2(local.x, -local.y) if in_front else Vector2(local.x, absf(local.z) * 0.35)
	if way.length() < 0.01:
		way = Vector2.DOWN
	_angle = lerp_angle(_angle, way.angle(), FlightModel.smoothing(10.0, delta)) if was_edge else way.angle()
	var out := Vector2.from_angle(_angle)
	var half := inner.size * 0.5
	position = inner.get_center() + out * minf(half.x / maxf(absf(out.x), 0.001), half.y / maxf(absf(out.y), 0.001))


func _draw() -> void:
	if not _at_edge:
		return
	var way := Vector2.from_angle(_angle)
	var side := way.orthogonal()
	var tip := way * (SIZE * 0.5 + 40.0)
	var back := way * (SIZE * 0.5 + 8.0)
	draw_colored_polygon(PackedVector2Array([tip + way * 6, back + side * 30, back - side * 30]), Color(0.04, 0.06, 0.16))
	draw_colored_polygon(PackedVector2Array([tip, back + way * 4 + side * 22, back + way * 4 - side * 22]), HudKit.GOLD)
