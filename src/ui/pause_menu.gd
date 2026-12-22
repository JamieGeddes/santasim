class_name PauseMenu
extends CanvasLayer
## Drop-in pause screen. Handles the pause action itself and freezes the scene tree.

const CLOSE_TIME := 0.14

var is_open := false

var _root := Control.new()
var _panel := PanelContainer.new()
var _resume: Button
var _settings := SettingsPanel.new()
var _busy := false


func _init() -> void:
	UiKit.ensure_pad_actions()
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_root.theme = UiKit.THEME
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.16, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(centre)
	centre.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	_panel.add_child(box)
	var title := UiKit.label("Cocoa Break", 72, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_resume = UiKit.button("Resume", resume, 520)
	box.add_child(_resume)
	box.add_child(UiKit.button("Start Again", _restart, 520))
	box.add_child(UiKit.button("Settings", _settings.open, 520))
	box.add_child(UiKit.button("Quit to Map", _quit, 520))
	_settings.background = _panel
	_root.add_child(_settings)
	Input.joy_connection_changed.connect(_on_pad_changed)


func _input(event: InputEvent) -> void:
	if _busy or _settings.is_open:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if is_open:
			Audio.play("ui_back")
			resume()
		else:
			open()
	elif is_open and UiKit.is_back(event):
		get_viewport().set_input_as_handled()
		Audio.play("ui_back")
		resume()


func open() -> void:
	if is_open or _busy:
		return
	is_open = true
	get_tree().paused = true
	_root.visible = true
	Audio.play("ui_accept")
	UiKit.focus(_resume)
	UiKit.pop_in(_panel)


## Waits a moment before unpausing, so the button that closed the menu is not also read by the game.
func resume() -> void:
	if not is_open or _busy:
		return
	_busy = true
	var tween := _panel.create_tween().set_parallel()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_panel, "scale", Vector2.ONE * 0.9, CLOSE_TIME)
	tween.tween_property(_panel, "modulate:a", 0.0, CLOSE_TIME)
	await tween.finished
	_root.visible = false
	get_tree().paused = false
	is_open = false
	_busy = false


func _restart() -> void:
	if _busy:
		return
	_busy = true
	Game.start_run(Game.region_id)
	Game.go("depot")


func _quit() -> void:
	if _busy:
		return
	_busy = true
	Game.go("map")


func _on_pad_changed(_device: int, connected: bool) -> void:
	if not connected and Controls.using_pad and not is_open:
		open()
