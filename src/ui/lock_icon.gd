class_name LockIcon
extends Control
## A friendly padlock for places that are not open yet.


func _init() -> void:
	custom_minimum_size = Vector2(64, 72)
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_vertical = SIZE_SHRINK_CENTER


func _draw() -> void:
	var unit := size.y / 72.0
	var middle := size.x * 0.5
	draw_arc(Vector2(middle, 28 * unit), 17 * unit, PI, TAU, 24, Color("c9d3f5"), 9 * unit, true)
	for side: float in [-17.0, 17.0]:
		draw_line(Vector2(middle + side * unit, 27 * unit), Vector2(middle + side * unit, 40 * unit), Color("c9d3f5"), 9 * unit, true)
	var box := StyleBoxFlat.new()
	box.bg_color = UiKit.GOLD
	box.border_color = Color("c98a12")
	box.border_width_bottom = roundi(5 * unit)
	box.set_corner_radius_all(roundi(10 * unit))
	draw_style_box(box, Rect2(middle - 28 * unit, 34 * unit, 56 * unit, 38 * unit))
	draw_circle(Vector2(middle, 49 * unit), 5.5 * unit, UiKit.NIGHT, true, -1.0, true)
	draw_line(Vector2(middle, 49 * unit), Vector2(middle, 60 * unit), UiKit.NIGHT, 5 * unit, true)
