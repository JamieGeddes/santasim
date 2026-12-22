class_name PromptGlyph
extends Control
## Draws the button, stick or key bound to an action, for whichever device is in use.
## Besides InputMap actions it accepts "move" and "look" for a whole stick.

enum Pad { XBOX, PLAYSTATION, SWITCH }

const DARK := Color("141a33")
const RIM := Color("f4f6ff")
const CAP := Color("fbfaf4")
const CAP_EDGE := Color("b3b8d0")
const HIGHLIGHT := Color("ffcb3d")
const LETTERS := {
	Pad.XBOX: {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y"},
	# Godot reports buttons by position, so the bottom button on a Nintendo pad is "B".
	Pad.SWITCH: {JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X"},
}
const XBOX_COLOURS := {
	JOY_BUTTON_A: Color("7bdc55"), JOY_BUTTON_B: Color("ff6a5e"),
	JOY_BUTTON_X: Color("62b0ff"), JOY_BUTTON_Y: Color("ffd24a"),
}
const SHOULDERS := {
	Pad.XBOX: ["LB", "RB", "LT", "RT"],
	Pad.PLAYSTATION: ["L1", "R1", "L2", "R2"],
	Pad.SWITCH: ["L", "R", "ZL", "ZR"],
}
const SHORT_KEYS := {"Escape": "Esc", "Control": "Ctrl", "PageUp": "PgUp", "PageDown": "PgDn"}
const ARROW_KEYS := {
	KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN,
}

static var last_pad := -1
static var forced_style := -1  ## Set to a Pad value to preview that style.

var action := "":
	set(value):
		action = value
		_refresh()
var glyph_size := 56.0:
	set(value):
		glyph_size = value
		_refresh()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_vertical = SIZE_SHRINK_CENTER
	Controls.device_changed.connect(func(_pad: bool) -> void: _refresh())
	Input.joy_connection_changed.connect(func(_id: int, _on: bool) -> void: _refresh())
	_refresh()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.device != last_pad:
		last_pad = event.device
		get_tree().call_group("prompt_glyphs", "_refresh")


func _enter_tree() -> void:
	add_to_group("prompt_glyphs")


static func pad_style() -> Pad:
	if forced_style >= 0:
		return forced_style as Pad
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return Pad.XBOX
	return style_for_name(Input.get_joy_name(last_pad if last_pad in pads else pads[0]))


static func style_for_name(pad_name: String) -> Pad:
	var lower := pad_name.to_lower()
	for word in ["playstation", "dualsense", "dualshock", "sony", "ps3", "ps4", "ps5", "wireless controller"]:
		if word in lower and "xbox" not in lower:
			return Pad.PLAYSTATION
	for word in ["nintendo", "switch", "joy-con", "joycon"]:
		if word in lower:
			return Pad.SWITCH
	return Pad.XBOX


func _refresh() -> void:
	update_minimum_size()
	queue_redraw()


func _get_minimum_size() -> Vector2:
	var width := glyph_size
	if Controls.using_pad:
		var event := _pad_event()
		if event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			width = glyph_size * 1.35
	elif action in ["move", "look"]:
		width = glyph_size * 1.5
	else:
		var key := _key()
		if key not in ARROW_KEYS:
			width = maxf(glyph_size, _text_width(_key_name(key), glyph_size * 0.46) + glyph_size * 0.5)
	return Vector2(width, glyph_size)


func _draw() -> void:
	if Controls.using_pad:
		_draw_pad()
	else:
		_draw_keys()


func _pad_event() -> InputEvent:
	if InputMap.has_action(action):
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				return event
	return null


func _key() -> Key:
	return _key_for(action)


static func _key_for(name_of_action: String) -> Key:
	if InputMap.has_action(name_of_action):
		for event in InputMap.action_get_events(name_of_action):
			if event is InputEventKey:
				if event.keycode != KEY_NONE:
					return event.keycode
				if DisplayServer.get_name() in ["headless", "web"]:  # Neither can look up the layout.
					return event.physical_keycode
				var local := DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
				return local if local != KEY_NONE else event.physical_keycode
	return KEY_NONE


static func _key_name(key: Key) -> String:
	var full := OS.get_keycode_string(key)
	return SHORT_KEYS.get(full, full) if full != "" else "?"


func _draw_pad() -> void:
	var centre := size * 0.5
	if action in ["move", "look"]:
		_draw_stick(centre, "L" if action == "move" else "R", Vector2.ZERO)
		return
	var event := _pad_event()
	var style := pad_style()
	if event is InputEventJoypadMotion:
		var axis: JoyAxis = event.axis
		if axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			_draw_shoulder(SHOULDERS[style][3 if axis == JOY_AXIS_TRIGGER_RIGHT else 2], true)
			return
		var is_x := axis in [JOY_AXIS_LEFT_X, JOY_AXIS_RIGHT_X]
		var direction := (Vector2.RIGHT if is_x else Vector2.DOWN) * signf(event.axis_value)
		_draw_stick(centre, "L" if axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] else "R", direction)
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_LEFT_SHOULDER: _draw_shoulder(SHOULDERS[style][0], false)
			JOY_BUTTON_RIGHT_SHOULDER: _draw_shoulder(SHOULDERS[style][1], false)
			JOY_BUTTON_START: _draw_start(centre, style)
			JOY_BUTTON_DPAD_LEFT: _draw_dpad(centre, Vector2.LEFT)
			JOY_BUTTON_DPAD_RIGHT: _draw_dpad(centre, Vector2.RIGHT)
			JOY_BUTTON_DPAD_UP: _draw_dpad(centre, Vector2.UP)
			JOY_BUTTON_DPAD_DOWN: _draw_dpad(centre, Vector2.DOWN)
			_: _draw_face(centre, event.button_index, style)


func _draw_disc(centre: Vector2, radius: float) -> void:
	draw_circle(centre, radius, DARK, true, -1.0, true)
	draw_circle(centre, radius - glyph_size * 0.03, RIM, false, glyph_size * 0.05, true)


func _draw_face(centre: Vector2, button: JoyButton, style: Pad) -> void:
	_draw_disc(centre, glyph_size * 0.48)
	if style != Pad.PLAYSTATION:
		var colour: Color = XBOX_COLOURS.get(button, RIM) if style == Pad.XBOX else RIM
		_text(centre, LETTERS[style].get(button, "?"), glyph_size * 0.58, colour)
		return
	var r := glyph_size * 0.2
	var line := glyph_size * 0.075
	match button:
		JOY_BUTTON_A:
			draw_line(centre + Vector2(-r, -r), centre + Vector2(r, r), Color("86b6ff"), line, true)
			draw_line(centre + Vector2(r, -r), centre + Vector2(-r, r), Color("86b6ff"), line, true)
		JOY_BUTTON_B:
			draw_circle(centre, r * 1.15, Color("ff7d74"), false, line, true)
		JOY_BUTTON_X:
			draw_rect(Rect2(centre - Vector2(r, r), Vector2(r, r) * 2.0), Color("f3a2dc"), false, line, true)
		JOY_BUTTON_Y:
			var points := PackedVector2Array()
			for i in 5:
				points.append(centre + Vector2(0, r * 0.15) + Vector2.UP.rotated(TAU / 3.0 * i) * r * 1.3)
			draw_polyline(points, Color("70e3b4"), line, true)


func _draw_shoulder(text: String, trigger: bool) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = DARK
	box.border_color = RIM
	box.set_border_width_all(roundi(glyph_size * 0.05))
	box.set_corner_radius_all(roundi(glyph_size * 0.14))
	var rect := Rect2(0, glyph_size * 0.16, size.x, glyph_size * 0.68)
	box.corner_radius_top_left = roundi(glyph_size * (0.42 if trigger else 0.3))
	box.corner_radius_top_right = box.corner_radius_top_left
	if trigger:
		rect = Rect2(glyph_size * 0.06, 0, size.x - glyph_size * 0.12, glyph_size)
	draw_style_box(box, rect)
	_text(rect.get_center() + Vector2(0, glyph_size * (0.06 if trigger else 0.0)), text, glyph_size * 0.44, RIM)


func _draw_start(centre: Vector2, style: Pad) -> void:
	_draw_disc(centre, glyph_size * 0.48)
	var r := glyph_size * 0.2
	var line := glyph_size * 0.08
	if style == Pad.SWITCH:
		draw_line(centre + Vector2(-r, 0), centre + Vector2(r, 0), RIM, line * 1.2, true)
		draw_line(centre + Vector2(0, -r), centre + Vector2(0, r), RIM, line * 1.2, true)
		return
	for i in [-1, 0, 1]:
		var y := float(i) * r * 0.75
		draw_line(centre + Vector2(-r, y), centre + Vector2(r, y), RIM, line, true)


func _draw_stick(centre: Vector2, letter: String, direction: Vector2) -> void:
	_draw_disc(centre, glyph_size * 0.48)
	draw_circle(centre, glyph_size * 0.23, RIM, true, -1.0, true)
	_text(centre, letter, glyph_size * 0.32, DARK)
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if direction == Vector2.ZERO or way.is_equal_approx(direction):
			_arrow(centre + way * glyph_size * 0.34, way, glyph_size * 0.085, HIGHLIGHT)


func _draw_dpad(centre: Vector2, direction: Vector2) -> void:
	var arm := glyph_size * 0.3
	for way: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var lit := way != Vector2.ZERO and way == direction
		var middle := centre + way * arm
		draw_rect(Rect2(middle - Vector2(arm, arm) * 0.5, Vector2(arm, arm)), HIGHLIGHT if lit else RIM)


func _draw_keys() -> void:
	if action in ["move", "look"]:
		var side := glyph_size * 0.5
		var names := ["up", "left", "down", "right"]
		var cells := [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1), Vector2(2, 1)]
		for i in 4:
			_cap(Rect2(cells[i] * side, Vector2(side, side)).grow(-1.0), _key_for("%s_%s" % [action, names[i]]))
		return
	_cap(Rect2(Vector2.ZERO, size).grow(-1.0), _key())


func _cap(rect: Rect2, key: Key) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = CAP
	box.border_color = CAP_EDGE
	box.set_corner_radius_all(roundi(rect.size.y * 0.24))
	box.set_border_width_all(maxi(1, roundi(rect.size.y * 0.04)))
	box.border_width_bottom = roundi(rect.size.y * 0.14)
	draw_style_box(box, rect)
	var middle := rect.get_center() - Vector2(0, rect.size.y * 0.05)
	if key in ARROW_KEYS:
		_arrow(middle, ARROW_KEYS[key], rect.size.y * 0.2, DARK)
	else:
		_text(middle, _key_name(key), rect.size.y * (0.46 if rect.size.y >= glyph_size * 0.9 else 0.58), DARK)


func _arrow(at: Vector2, way: Vector2, r: float, colour: Color) -> void:
	var side := way.orthogonal() * r
	draw_colored_polygon(PackedVector2Array([at + way * r, at + side - way * r * 0.7, at - side - way * r * 0.7]), colour)


func _text_width(text: String, font_size: float) -> float:
	return get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(font_size)).x


func _text(centre: Vector2, text: String, font_size: float, colour: Color) -> void:
	var font := get_theme_default_font()
	var pixels := roundi(font_size)
	var baseline := (font.get_ascent(pixels) - font.get_descent(pixels)) * 0.5
	draw_string(font, centre + Vector2(-_text_width(text, font_size) * 0.5, baseline), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, colour)
