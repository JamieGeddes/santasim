extends Node
## Registers every gameplay input action, for pad and keyboard, at start-up.

signal device_changed(using_pad: bool)

const DEADZONE := 0.2
var using_pad := false


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_axis("move_left", JOY_AXIS_LEFT_X, -1.0, [KEY_A, KEY_LEFT])
	_axis("move_right", JOY_AXIS_LEFT_X, 1.0, [KEY_D, KEY_RIGHT])
	_axis("move_up", JOY_AXIS_LEFT_Y, -1.0, [KEY_W, KEY_UP])
	_axis("move_down", JOY_AXIS_LEFT_Y, 1.0, [KEY_S, KEY_DOWN])
	_axis("look_left", JOY_AXIS_RIGHT_X, -1.0, [KEY_J])
	_axis("look_right", JOY_AXIS_RIGHT_X, 1.0, [KEY_L])
	_axis("look_up", JOY_AXIS_RIGHT_Y, -1.0, [KEY_I])
	_axis("look_down", JOY_AXIS_RIGHT_Y, 1.0, [KEY_K])
	_axis("boost", JOY_AXIS_TRIGGER_RIGHT, 1.0, [KEY_SHIFT])
	_axis("brake", JOY_AXIS_TRIGGER_LEFT, 1.0, [brake_key(OS.has_feature("web"))])
	_button("primary", JOY_BUTTON_A, [KEY_SPACE])
	_button("secondary", JOY_BUTTON_X, [KEY_E])
	_button("cancel", JOY_BUTTON_B, [KEY_BACKSPACE])
	_button("cycle_prev", JOY_BUTTON_LEFT_SHOULDER, [KEY_Q])
	_button("cycle_next", JOY_BUTTON_RIGHT_SHOULDER, [KEY_R])
	_button("pause", JOY_BUTTON_START, [KEY_ESCAPE])
	_add_menu_button("ui_accept", JOY_BUTTON_A)
	_add_menu_button("ui_cancel", JOY_BUTTON_B)


func _ready() -> void:
	using_pad = not Input.get_connected_joypads().is_empty()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	var pad := not Input.get_connected_joypads().is_empty()
	if pad != using_pad:
		using_pad = pad
		device_changed.emit(using_pad)


func _input(event: InputEvent) -> void:
	var pad := event is InputEventJoypadButton \
		or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4)
	var keys := event is InputEventKey or event is InputEventMouseButton
	if (pad and not using_pad) or (keys and using_pad):
		using_pad = pad
		device_changed.emit(using_pad)


## Browsers keep Ctrl for themselves: Ctrl+W while climbing would close the tab, and no page can prevent it.
static func brake_key(on_web: bool) -> Key:
	return KEY_C if on_web else KEY_CTRL


func move_vector() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func look_vector() -> Vector2:
	return Input.get_vector("look_left", "look_right", "look_up", "look_down")


func _axis(action: StringName, axis: JoyAxis, value: float, keys: Array) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	_register(action, event, keys)


func _button(action: StringName, button: JoyButton, keys: Array) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	_register(action, event, keys)


## Godot's built-in menu actions have no pad buttons by default.
func _add_menu_button(action: StringName, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.device = -1
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)


func _register(action: StringName, pad_event: InputEvent, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, DEADZONE)
	pad_event.device = -1
	InputMap.action_add_event(action, pad_event)
	for key: Key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
