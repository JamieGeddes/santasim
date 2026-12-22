class_name DropHud
extends CanvasLayer
## Shows what the house wants, the chosen present, and a timing bar that mirrors the swing.

const BAR := Vector2(620, 46)

class SwingBar:
	extends Control
	var offset := 0.0
	var window := 0.3
	var flash := 0.0

	func _draw() -> void:
		var middle := size * 0.5
		var half := size.x * 0.5
		_pill(Rect2(Vector2.ZERO, size), Color(0.04, 0.07, 0.19, 0.92))
		_pill(Rect2(middle.x - half * window, 5, half * window * 2.0, size.y - 10), Color("3fae5a").lerp(Color.WHITE, flash))
		var inner := half * window * DropSession.PERFECT_SHARE
		_pill(Rect2(middle.x - inner, 5, inner * 2.0, size.y - 10), HudKit.GOLD.lerp(Color.WHITE, flash))
		var x := middle.x + offset * (half - 12.0)
		draw_rect(Rect2(x - 9, -12, 18, size.y + 24), Color(0.04, 0.06, 0.16))
		draw_rect(Rect2(x - 5, -8, 10, size.y + 16), Color.WHITE)

	func _pill(area: Rect2, colour: Color) -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = colour
		box.set_corner_radius_all(roundi(minf(area.size.x, area.size.y) * 0.5))
		draw_style_box(box, area)

var _bar := SwingBar.new()
var _choices: HBoxContainer
var _name: Label
var _message: Label
var _tween: Tween
var _bottom: VBoxContainer


func _ready() -> void:
	layer = 6
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_message = HudKit.label("", 84, HudKit.GOLD)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 190
	_message.offset_bottom = 300
	_message.modulate.a = 0.0
	root.add_child(_message)

	_bottom = VBoxContainer.new()
	_bottom.add_theme_constant_override("separation", 22)
	root.add_child(_bottom)
	_choices = HBoxContainer.new()
	_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	_choices.custom_minimum_size.y = 96
	_choices.add_theme_constant_override("separation", 14)
	_bottom.add_child(_choices)
	_bar.custom_minimum_size = BAR
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bottom.add_child(_bar)
	var prompts := HBoxContainer.new()
	prompts.alignment = BoxContainer.ALIGNMENT_CENTER
	prompts.add_theme_constant_override("separation", 44)
	prompts.add_child(HudKit.prompt("cycle_prev", "Previous"))
	prompts.add_child(HudKit.prompt("primary", "Drop"))
	prompts.add_child(HudKit.prompt("cycle_next", "Next"))
	_bottom.add_child(prompts)
	HudKit.pin(_bottom, Control.PRESET_CENTER_BOTTOM, 40)
	_name = HudKit.label("", 40)


func show_wish(kind: int) -> void:
	var holder := HudKit.panel()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.add_child(HudKit.label("This home wished for", 40))
	row.add_child(CargoIcon.create(kind, 76))
	row.add_child(HudKit.label(Presents.NAMES[kind], 46, HudKit.GOLD))
	holder.add_child(row)
	_bottom.get_parent().add_child(holder)
	HudKit.pin(holder, Control.PRESET_TOP_LEFT, 36)


func show_choices(kinds: Array[int], chosen: int) -> void:
	for child in _choices.get_children():
		_choices.remove_child(child)
		if child != _name:
			child.queue_free()
	for kind in kinds:
		var icon := CargoIcon.create(kind, 92.0 if kind == chosen else 60.0)
		icon.highlighted = kind == chosen
		icon.modulate.a = 1.0 if kind == chosen else 0.7
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_choices.add_child(icon)
		if kind == chosen:
			_name.text = "%s x%d" % [Presents.NAMES[kind], Game.cargo.count(kind)]
			_choices.add_child(_name)


func update_bar(offset: float, window: float, delta: float) -> void:
	_bar.offset = offset
	_bar.window = window
	_bar.flash = move_toward(_bar.flash, 0.0, delta * 2.5)
	_bar.queue_redraw()


func flash() -> void:
	_bar.flash = 1.0


func set_aiming(on: bool) -> void:
	create_tween().tween_property(_bottom, "modulate:a", 1.0 if on else 0.0, 0.2)


func say(text: String, colour := HudKit.GOLD, seconds := 0.9) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", colour)
	_message.pivot_offset = _message.size * 0.5
	_message.scale = Vector2.ONE * 0.6
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_message, "modulate:a", 1.0, 0.1)
	_tween.parallel().tween_property(_message, "scale", Vector2.ONE, 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(seconds)
	_tween.tween_property(_message, "modulate:a", 0.0, 0.3)
