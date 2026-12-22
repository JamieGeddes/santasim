class_name CargoIcon
extends Control
## Round badge for a present kind. Each kind has its own drawing as well as its own colour.

var kind := 0:
	set(value):
		kind = value
		queue_redraw()
var highlighted := false:
	set(value):
		highlighted = value
		queue_redraw()


static func create(present_kind: int, size_px: float) -> CargoIcon:
	var icon := CargoIcon.new()
	icon.kind = present_kind
	icon.custom_minimum_size = Vector2.ONE * size_px
	icon.size = icon.custom_minimum_size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _draw() -> void:
	if kind < 0:
		return
	var radius := minf(size.x, size.y) * 0.5
	var colour: Color = Presents.COLOURS[kind]
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * radius)
	draw_circle(Vector2.ZERO, 1.0, Color("ffe27a") if highlighted else Color("fff8e8"))
	draw_circle(Vector2.ZERO, 0.87, colour.darkened(0.12))
	match kind:
		Presents.Kind.BOX:
			_box(colour)
		Presents.Kind.TEDDY:
			_teddy()
		Presents.Kind.ROCKET:
			_rocket()
		Presents.Kind.BALL:
			_ball(colour)


func _box(colour: Color) -> void:
	draw_circle(Vector2(-0.2, -0.45), 0.16, Color.WHITE, false, 0.1)
	draw_circle(Vector2(0.2, -0.45), 0.16, Color.WHITE, false, 0.1)
	draw_rect(Rect2(-0.5, -0.3, 1.0, 0.86), Color.WHITE)
	draw_rect(Rect2(-0.1, -0.3, 0.2, 0.86), colour)
	draw_rect(Rect2(-0.5, -0.06, 1.0, 0.16), colour)


func _teddy() -> void:
	var fur := Color("fff3dc")
	var ink := Color("5a3412")
	for x: float in [-0.4, 0.4]:
		draw_circle(Vector2(x, -0.36), 0.22, fur)
		draw_circle(Vector2(x, -0.36), 0.11, ink.lightened(0.4))
	draw_circle(Vector2(0, 0.04), 0.54, fur)
	draw_circle(Vector2(-0.2, -0.08), 0.075, ink)
	draw_circle(Vector2(0.2, -0.08), 0.075, ink)
	draw_circle(Vector2(0, 0.2), 0.22, Color("ecc896"))
	draw_circle(Vector2(0, 0.12), 0.085, ink)


func _rocket() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-0.24, 0.2), Vector2(-0.52, 0.5), Vector2(-0.2, 0.42)]), Color("ffd23f"))
	draw_colored_polygon(PackedVector2Array([Vector2(0.24, 0.2), Vector2(0.52, 0.5), Vector2(0.2, 0.42)]), Color("ffd23f"))
	draw_colored_polygon(PackedVector2Array([Vector2(-0.14, 0.46), Vector2(0, 0.76), Vector2(0.14, 0.46)]), Color("ff9a3c"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -0.7), Vector2(0.25, -0.28), Vector2(0.25, 0.42),
		Vector2(-0.25, 0.42), Vector2(-0.25, -0.28)]), Color.WHITE)
	draw_circle(Vector2(0, -0.14), 0.13, Color("23407a"))


func _ball(colour: Color) -> void:
	draw_circle(Vector2.ZERO, 0.6, Color.WHITE)
	draw_arc(Vector2(-0.78, 0.0), 0.6, -0.85, 0.85, 20, colour.darkened(0.2), 0.14)
	draw_arc(Vector2(0.78, 0.0), 0.6, PI - 0.85, PI + 0.85, 20, colour.darkened(0.2), 0.14)
