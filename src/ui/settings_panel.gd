class_name SettingsPanel
extends OverlayPanel
## Sound and control options. Every change applies and saves at once.


func _build() -> void:
	var title := UiKit.label("Settings", 68, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)
	first_focus = _row("Music", "music")
	_row("Sound effects", "sfx")
	_row("Rumble", "rumble")
	_row("Invert flight", "invert_y")
	var done := UiKit.button("Done", close, 360)
	done.size_flags_horizontal = SIZE_SHRINK_CENTER
	body.add_child(done)


func _row(title: String, key: String) -> OptionRow:
	var row := OptionRow.create(title, Game.settings[key], func(value: Variant) -> void:
		Game.settings[key] = value
		Audio.apply_volumes()
		Game.write_save()
		if key == "rumble":
			Game.rumble(0.4, 0.6, 0.25))
	body.add_child(row)
	return row
