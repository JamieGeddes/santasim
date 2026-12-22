class_name HudKit
extends RefCounted
## Shared look for the flight and chimney HUDs.

const CREAM := Color("fff6e0")
const NAVY := Color(0.07, 0.11, 0.27, 0.86)
const GOLD := Color("ffd23f")
const PROMPT_PATH := "res://src/ui/prompt_label.gd"


static func panel(colour := NAVY) -> PanelContainer:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(24)
	box.content_margin_left = 24
	box.content_margin_right = 24
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", box)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return holder


static func label(text: String, size_px: int, colour := CREAM) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_size_override("font_size", size_px)
	made.add_theme_color_override("font_color", colour)
	made.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.16, 0.9))
	made.add_theme_constant_override("outline_size", maxi(4, roundi(size_px / 6.0)))
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return made


## Uses the shared PromptLabel once the UI provides it.
static func prompt(action: String, text: String) -> Control:
	if ResourceLoader.exists(PROMPT_PATH):
		var script := load(PROMPT_PATH) as GDScript
		if script != null and script.can_instantiate():
			var made := script.new() as Control
			made.call("setup", action, text)
			return made
	return label("%s: %s" % [action.capitalize(), text], 30)


static func pin(control: Control, preset: Control.LayoutPreset, margin: int) -> void:
	control.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, margin)
	match preset:
		Control.PRESET_TOP_RIGHT:
			control.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_BOTTOM_LEFT:
			control.grow_vertical = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_CENTER_TOP:
			control.grow_horizontal = Control.GROW_DIRECTION_BOTH
		Control.PRESET_CENTER_BOTTOM:
			control.grow_horizontal = Control.GROW_DIRECTION_BOTH
			control.grow_vertical = Control.GROW_DIRECTION_BEGIN
