class_name ChoiceButton
extends Button
## A large button holding a title and extra content, whose text darkens when the gold focus fill shows.

var column := VBoxContainer.new()

var _labels: Array[Label] = []


func _init(width: float, height: float) -> void:
	custom_minimum_size = Vector2(width, height)
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 24)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(column)
	focus_entered.connect(_tint.bind(true))
	focus_exited.connect(_tint.bind(false))
	UiKit.wire(self)


func add_text(words: String, font_size: int, centred := false) -> Label:
	var made := UiKit.label(words, font_size)
	if centred:
		made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_labels.append(made)
	column.add_child(made)
	return made


func _tint(focused: bool) -> void:
	for made in _labels:
		made.add_theme_color_override("font_color", UiKit.NIGHT if focused else UiKit.CREAM)


## A gentle "not yet" wobble.
func wobble() -> void:
	pivot_offset = size * 0.5
	var tween := create_tween()
	for angle: float in [0.035, -0.035, 0.02, 0.0]:
		tween.tween_property(self, "rotation", angle, 0.06)
