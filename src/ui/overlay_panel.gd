class_name OverlayPanel
extends Control
## A dimmed, centred panel that opens over any screen, holds focus and closes on B.

signal closed

var body := VBoxContainer.new()
var first_focus: Control
var background: Control  ## Cannot take focus while this panel is open.
var is_open := false

var _panel := PanelContainer.new()
var _return_to: Control


func _init() -> void:
	UiKit.ensure_pad_actions()
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiKit.THEME
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.16, 0.66)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(PRESET_FULL_RECT)
	add_child(centre)
	centre.add_child(_panel)
	body.add_theme_constant_override("separation", 22)
	_panel.add_child(body)
	_build()


## Override to fill `body` and set `first_focus`.
func _build() -> void:
	pass


func open() -> void:
	if is_open:
		return
	is_open = true
	_return_to = get_viewport().gui_get_focus_owner()
	visible = true
	if background != null:
		background.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
	if first_focus != null:
		UiKit.focus(first_focus)
	UiKit.pop_in(_panel)


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	if background != null:
		background.focus_behavior_recursive = FOCUS_BEHAVIOR_INHERITED
	if is_instance_valid(_return_to) and _return_to.is_visible_in_tree():
		UiKit.focus(_return_to)
	closed.emit()


func _input(event: InputEvent) -> void:
	if is_open and UiKit.is_back(event):
		get_viewport().set_input_as_handled()
		Audio.play("ui_back")
		close()
