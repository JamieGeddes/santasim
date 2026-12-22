class_name KindIcon
extends Control
## A flat icon for one present kind. Each kind has its own silhouette as well as its own colour.

var kind := 0:
	set(value):
		kind = value
		queue_redraw()


static func create(of_kind: int, size_px: float) -> KindIcon:
	var icon := KindIcon.new()
	icon.kind = of_kind
	icon.custom_minimum_size = Vector2.ONE * size_px
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon


func _draw() -> void:
	var unit := minf(size.x, size.y) / 100.0
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * unit)
	var colour: Color = Presents.COLOURS[kind]
	var dark := colour.darkened(0.4)
	match kind:
		Presents.Kind.BOX:
			draw_rect(Rect2(-36, -14, 72, 54), colour)
			draw_rect(Rect2(-42, -26, 84, 18), dark)
			draw_rect(Rect2(-8, -26, 16, 66), UiKit.GOLD)
			draw_arc(Vector2(-14, -34), 11, 0, TAU, 20, UiKit.GOLD, 8)
			draw_arc(Vector2(14, -34), 11, 0, TAU, 20, UiKit.GOLD, 8)
		Presents.Kind.TEDDY:
			for x in [-26.0, 26.0]:
				draw_circle(Vector2(x, -26), 15, colour)
				draw_circle(Vector2(x, -26), 8, dark)
			draw_circle(Vector2(0, 4), 36, colour)
			draw_circle(Vector2(0, 16), 16, UiKit.CREAM)
			for x in [-14.0, 14.0]:
				draw_circle(Vector2(x, -4), 5, UiKit.NIGHT)
			draw_circle(Vector2(0, 11), 6, UiKit.NIGHT)
		Presents.Kind.ROCKET:
			draw_colored_polygon([Vector2(-17, 14), Vector2(-36, 40), Vector2(-14, 32)], dark)
			draw_colored_polygon([Vector2(17, 14), Vector2(36, 40), Vector2(14, 32)], dark)
			draw_colored_polygon([Vector2(0, -46), Vector2(13, -26), Vector2(18, 0), Vector2(15, 32),
				Vector2(-15, 32), Vector2(-18, 0), Vector2(-13, -26)], colour)
			draw_circle(Vector2(0, -6), 9, UiKit.CREAM)
			draw_colored_polygon([Vector2(-9, 34), Vector2(9, 34), Vector2(0, 50)], UiKit.GOLD)
		Presents.Kind.BALL:
			draw_circle(Vector2.ZERO, 40, colour)
			draw_arc(Vector2(-52, 0), 40, -0.85, 0.85, 20, UiKit.CREAM, 9)
			draw_arc(Vector2(52, 0), 40, PI - 0.85, PI + 0.85, 20, UiKit.CREAM, 9)
			draw_circle(Vector2(-8, -24), 6, Color(1, 1, 1, 0.55))
