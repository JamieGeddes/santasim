class_name StarIcon
extends Control
## A chunky star, gold when earned and a hollow socket when not.

var earned := false:
	set(value):
		earned = value
		queue_redraw()


static func create(diameter: float, is_earned: bool) -> StarIcon:
	var star := StarIcon.new()
	star.custom_minimum_size = Vector2(diameter, diameter)
	star.mouse_filter = MOUSE_FILTER_IGNORE
	star.size_flags_vertical = SIZE_SHRINK_CENTER
	star.earned = is_earned
	return star


## A row of three stars with `count` earned.
static func row(count: int, diameter: float) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", roundi(diameter * 0.12))
	for i in 3:
		box.add_child(create(diameter, i < count))
	return box


func _draw() -> void:
	var radius := minf(size.x, size.y) * 0.5
	var centre := size * 0.5 + Vector2(0, radius * 0.06)
	if earned:
		draw_colored_polygon(_outline(centre, radius), Color("8a4b06"))
		draw_colored_polygon(_outline(centre, radius * 0.86), Color("ffb71f"))
		draw_colored_polygon(_outline(centre - Vector2(0, radius * 0.05), radius * 0.66), Color("ffe07a"))
	else:
		draw_colored_polygon(_outline(centre, radius), Color(0.04, 0.07, 0.2, 0.75))
		draw_colored_polygon(_outline(centre, radius * 0.8), Color("3b509f"))


static func _outline(centre: Vector2, radius: float) -> PackedVector2Array:
	var corners: Array[Vector2] = []
	for i in 10:
		corners.append(Vector2.UP.rotated(TAU * i / 10.0) * radius * (1.0 if i % 2 == 0 else 0.56))
	var points := PackedVector2Array()
	for i in 10:
		var before := corners[i].lerp(corners[posmod(i - 1, 10)], 0.3)
		var after := corners[i].lerp(corners[(i + 1) % 10], 0.3)
		for step in 6:
			points.append(centre + before.bezier_interpolate(corners[i], corners[i], after, step / 5.0))
	return points
