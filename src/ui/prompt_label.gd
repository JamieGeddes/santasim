class_name PromptLabel
extends HBoxContainer
## A button glyph followed by text, for example [A] Pick up. Swaps between pad and keyboard live.
## `action` is any InputMap action, or "move" / "look" for a whole stick.

@export var action := "":
	set(value):
		action = value
		_apply()
@export var text := "":
	set(value):
		text = value
		_apply()
@export var glyph_size := 56.0:
	set(value):
		glyph_size = value
		_apply()
@export var font_size := 34:
	set(value):
		font_size = value
		_apply()

var _glyph := PromptGlyph.new()
var _label := Label.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 14)
	_label.add_theme_color_override("font_color", Color("fff8e7"))
	_label.add_theme_color_override("font_outline_color", Color("101a45"))
	_label.add_theme_constant_override("outline_size", 10)
	_label.size_flags_vertical = SIZE_SHRINK_CENTER
	add_child(_glyph, false, INTERNAL_MODE_FRONT)
	add_child(_label, false, INTERNAL_MODE_FRONT)


func setup(new_action: String, new_text: String) -> void:
	action = new_action
	text = new_text


func _apply() -> void:
	_glyph.action = action
	_glyph.glyph_size = glyph_size
	_label.text = text
	_label.visible = text != ""
	_label.add_theme_font_size_override("font_size", font_size)
