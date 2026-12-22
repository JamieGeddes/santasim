class_name OptionRow
extends Button
## One settings line: a ten-step volume bar or an on/off switch. Left and right adjust, A toggles.

signal changed(value: Variant)

const STEPS := 10
const PIP := Vector2(24, 44)
const PIP_GAP := 8.0

var is_switch := false
var value: Variant = 0.0

var _held := 0


static func create(title: String, start: Variant, on_change: Callable) -> OptionRow:
	var row := OptionRow.new()
	row.text = title
	row.is_switch = start is bool
	row.value = start
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.custom_minimum_size = Vector2(860, 92)
	row.changed.connect(on_change)
	UiKit.wire(row)
	return row


func _ready() -> void:
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	pressed.connect(_on_pressed)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not is_switch and event.button_index == MOUSE_BUTTON_LEFT:
		var x: float = event.position.x - _bar_left()
		if event.pressed and x > -PIP.x:
			_set_value(clampf(ceilf(x / (PIP.x + PIP_GAP)) / STEPS, 0.0, 1.0))
			accept_event()
		return
	for step: int in [-1, 1]:
		var action := "ui_left" if step < 0 else "ui_right"
		if not event.is_action(action):
			continue
		accept_event()
		if not event.is_pressed():
			_held = 0
		elif _held != step or event.is_echo():
			_held = step
			_adjust(step)
		return


func _adjust(step: int) -> void:
	if is_switch:
		_set_value(step > 0)
	else:
		_set_value(clampf(snappedf(float(value), 0.1) + step * 0.1, 0.0, 1.0))


func _on_pressed() -> void:
	if is_switch:
		_set_value(not value)
		return
	# A steps up and wraps to silent, so one button is enough.
	_set_value(0.0 if float(value) >= 0.95 else clampf(float(value) + 0.1, 0.0, 1.0))


func _set_value(new_value: Variant) -> void:
	if value == new_value:
		return
	value = new_value
	changed.emit(value)
	Audio.play("ui_move")
	queue_redraw()


func _bar_left() -> float:
	return size.x - 36.0 - STEPS * PIP.x - (STEPS - 1) * PIP_GAP


func _draw() -> void:
	var dark := has_focus()
	var on := UiKit.NIGHT if dark else UiKit.GOLD
	var off := Color(UiKit.NIGHT, 0.22) if dark else Color(1, 1, 1, 0.16)
	var box := StyleBoxFlat.new()
	if is_switch:
		var active := bool(value)
		var rect := Rect2(size.x - 36.0 - 112.0, size.y * 0.5 - 28.0, 112, 56)
		box.bg_color = on if active else off
		box.set_corner_radius_all(28)
		draw_style_box(box, rect)
		var knob := rect.position + Vector2(84 if active else 28, 28)
		draw_circle(knob, 21, UiKit.CREAM, true, -1.0, true)
		var font := get_theme_default_font()
		draw_string(font, Vector2(rect.position.x - 90, size.y * 0.5 + 12), "On" if active else "Off",
			HORIZONTAL_ALIGNMENT_RIGHT, 70, 34, UiKit.NIGHT if dark else UiKit.CREAM)
		return
	box.set_corner_radius_all(9)
	for i in STEPS:
		box.bg_color = on if i < roundi(float(value) * STEPS) else off
		draw_style_box(box, Rect2(Vector2(_bar_left() + i * (PIP.x + PIP_GAP), (size.y - PIP.y) * 0.5), PIP))
