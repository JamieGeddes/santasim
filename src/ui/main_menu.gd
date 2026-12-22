extends Node3D
## Title screen over a live village scene.

var _play: Button
var _settings := SettingsPanel.new()
var _how := HowToPlayPanel.new()


func _ready() -> void:
	UiKit.ensure_pad_actions()
	add_child(NightBackdrop.new())
	var camera := Camera3D.new()
	camera.fov = 46.0
	add_child(camera)
	camera.look_at_from_position(NightBackdrop.VIEWPOINT, Vector3(3, 14.5, -30))
	camera.current = true
	_build_ui()
	Audio.music("menu")
	UiKit.focus(_play)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var screen := MarginContainer.new()
	screen.theme = UiKit.THEME
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_theme_constant_override("margin_left", 110)
	screen.add_theme_constant_override("margin_top", 70)
	screen.add_theme_constant_override("margin_bottom", 60)
	layer.add_child(screen)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 22)
	screen.add_child(column)
	var top := UiKit.headline("Santa's", 128)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var bottom := UiKit.headline("Big Night", 176, UiKit.GOLD)
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", -46)
	title.add_child(top)
	title.add_child(bottom)
	column.add_child(title)
	var gap := Control.new()
	gap.custom_minimum_size.y = 12
	column.add_child(gap)
	_play = UiKit.button("Play", Game.go.bind("map"))
	var buttons: Array[Button] = [
		_play,
		UiKit.button("Settings", _settings.open),
		UiKit.button("How to Play", _how.open),
	]
	if not OS.has_feature("web"):
		buttons.append(UiKit.button("Quit", _quit))
	for button in buttons:
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		column.add_child(button)
	for overlay: OverlayPanel in [_settings, _how]:
		overlay.background = screen
		layer.add_child(overlay)


func _quit() -> void:
	await UiKit.silence()
	get_tree().quit()
