class_name UiKit
extends RefCounted
## Shared palette and small motion helpers for menus.

const NIGHT := Color("101a45")
const CREAM := Color("fff8e7")
const GOLD := Color("ffcb3d")
const RED := Color("e8413c")
const ICE := Color("a9c6ff")
const THEME := preload("res://scenes/ui/ui_theme.tres")

static var _known_unlocks: Array[String] = []


## Notes which regions are open, so the results screen can announce new ones.
static func remember_unlocks() -> void:
	_known_unlocks = _open_regions()


## Regions opened since the map or results screen was last shown.
static func newly_unlocked() -> Array[String]:
	var fresh: Array[String] = []
	for id in _open_regions():
		if not _known_unlocks.is_empty() and id not in _known_unlocks:
			fresh.append(id)
	return fresh


static func _open_regions() -> Array[String]:
	var open: Array[String] = []
	for id: String in Game.REGION_ORDER:
		if Game.is_unlocked(id):
			open.append(id)
	return open


## Godot 4.7 binds no pad button to ui_accept or ui_cancel, so menus add A and B themselves.
static func ensure_pad_actions() -> void:
	for pair: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var event := InputEventJoypadButton.new()
		event.button_index = pair[1]
		event.device = -1
		if not InputMap.action_has_event(pair[0], event):
			InputMap.action_add_event(pair[0], event)


## Adds sound and a lively focus pop. Hovering with a mouse moves focus too.
static func wire(button: BaseButton) -> void:
	button.focus_entered.connect(func() -> void:
		if button.has_meta("quiet"):
			button.remove_meta("quiet")
		else:
			Audio.play("ui_move")
		_scale_to(button, 1.05))
	button.focus_exited.connect(func() -> void: _scale_to(button, 1.0))
	# Only real movement counts, so a cursor resting on screen cannot steal focus from a pad player.
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion and event.relative != Vector2.ZERO and not button.has_focus():
			button.grab_focus())


## Moves focus without the navigation sound, for opening a screen.
static func focus(control: Control) -> void:
	if control.has_focus():
		return
	control.set_meta("quiet", true)
	control.grab_focus()


static func button(text: String, action: Callable, width := 420.0) -> Button:
	var made := Button.new()
	made.text = text
	made.custom_minimum_size = Vector2(width, 88)
	made.pressed.connect(func() -> void:
		Audio.play("ui_accept")
		action.call())
	wire(made)
	return made


static func label(text: String, font_size: int, colour := CREAM) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_size_override("font_size", font_size)
	made.add_theme_color_override("font_color", colour)
	return made


## A headline with a chunky outline, readable over a 3D scene.
static func headline(text: String, font_size: int, colour := CREAM) -> Label:
	var made := label(text, font_size, colour)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.add_theme_color_override("font_outline_color", NIGHT)
	made.add_theme_constant_override("outline_size", roundi(font_size * 0.28))
	made.add_theme_color_override("font_shadow_color", Color(NIGHT, 0.7))
	made.add_theme_constant_override("shadow_offset_y", roundi(font_size * 0.09))
	made.add_theme_constant_override("shadow_outline_size", roundi(font_size * 0.28))
	return made


## Pops a control in from slightly small. Works while the tree is paused.
static func pop_in(control: Control, delay := 0.0) -> Tween:
	control.pivot_offset = control.size * 0.5
	control.modulate.a = 0.0
	control.scale = Vector2.ONE * 0.86
	var tween := control.create_tween().set_parallel()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(control, "modulate:a", 1.0, 0.14).set_delay(delay)
	tween.tween_property(control, "scale", Vector2.ONE, 0.26).set_delay(delay) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


## Stops all sound and gives the mixer time to let go of it, so quitting is clean.
static func silence() -> void:
	for voice in Audio.get_children():
		if voice is AudioStreamPlayer:
			voice.stop()
	await Audio.get_tree().create_timer(0.1).timeout


## Loads a model if it has been made yet, otherwise returns null.
static func model(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	return scene.instantiate() as Node3D if scene != null else null


static func custom_model(model_name: String) -> Node3D:
	return model("res://assets/models/custom/%s.glb" % model_name)


## Dresses a KayKit village model for a winter night: snowy tops and glowing windows.
static func winterise(node: Node, snow := 1.0) -> void:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var original := mesh.get_active_material(0) as BaseMaterial3D
		if original == null:
			continue
		var material := ShaderMaterial.new()
		material.shader = preload("res://src/ui/winter_model.gdshader")
		material.set_shader_parameter("albedo_texture", original.albedo_texture)
		material.set_shader_parameter("snow_amount", snow)
		mesh.material_override = material


## Plays a looping action on a rigged model, starting at a random point.
static func animate(node: Node, action: String, speed := 1.0) -> void:
	var player := node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null or not player.has_animation(action):
		return
	player.get_animation(action).loop_mode = Animation.LOOP_LINEAR
	player.play(action, -1, speed)
	player.seek(randf() * player.get_animation(action).length)


static func is_back(event: InputEvent) -> bool:
	return event.is_action_pressed("ui_cancel") or event.is_action_pressed("cancel")


static func _scale_to(control: Control, amount: float) -> void:
	if not control.is_inside_tree():
		return
	control.pivot_offset = control.size * 0.5
	var tween := control.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(control, "scale", Vector2.ONE * amount, 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
