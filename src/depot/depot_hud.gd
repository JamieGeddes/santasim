class_name DepotHud
extends CanvasLayer
## Order list, clock, score, button prompts and announcements.

var _logic: DepotLogic
var _rows := {}
var _clock: Label
var _clock_box: PanelContainer
var _score: Label
var _prompts: HBoxContainer
var _prompt_key := ""
var _banner: Label
var _banner_tween: Tween
var _last_second := -1


func setup(logic: DepotLogic) -> void:
	_logic = logic
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.THEME
	add_child(root)
	_build_list(root)
	_build_corner(root)
	_prompts = HBoxContainer.new()
	_prompts.add_theme_constant_override("separation", 56)
	_prompts.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompts.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_prompts.offset_top = -104
	_prompts.offset_bottom = -36
	root.add_child(_prompts)
	_banner = UiKit.headline("", 68, UiKit.GOLD)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 150
	_banner.offset_bottom = 240
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_banner)
	logic.changed.connect(refresh)
	Game.score_changed.connect(_on_score)
	_on_score(Game.score)
	refresh()


func refresh() -> void:
	for kind: int in _rows:
		var row: Dictionary = _rows[kind]
		var done := _logic.remaining(kind) <= 0
		var text := "Done!" if done else "%d / %d" % [_logic.loaded[kind], _logic.needed[kind]]
		var label: Label = row["count"]
		if label.text == text:
			continue
		if label.text != "":
			var icon: Control = row["icon"]
			icon.pivot_offset = icon.size * 0.5
			icon.scale = Vector2.ONE * 1.6
			icon.create_tween().tween_property(icon, "scale", Vector2.ONE, 0.5) \
				.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		label.text = text
		label.add_theme_color_override("font_color", Color("23803c") if done else UiKit.NIGHT)


func update_clock() -> void:
	_clock_box.visible = _logic.has_timer()
	var seconds := ceili(_logic.time_left)
	if not _logic.has_timer() or seconds == _last_second:
		return
	_last_second = seconds
	_clock.text = "%d:%02d" % [seconds / 60, seconds % 60]
	if seconds <= 10 and seconds > 0 and not _logic.is_complete():
		Audio.play("timer_tick", 0.0)
		_clock.add_theme_color_override("font_color", UiKit.GOLD)
		_clock.pivot_offset = _clock.size * 0.5
		_clock.scale = Vector2.ONE * 1.25
		_clock.create_tween().tween_property(_clock, "scale", Vector2.ONE, 0.3)


## prompts is a list of [action, text] pairs.
func show_prompts(prompts: Array) -> void:
	var key := str(prompts)
	if key == _prompt_key:
		return
	_prompt_key = key
	for child in _prompts.get_children():
		child.queue_free()
	for pair: Array in prompts:
		var prompt := PromptLabel.new()
		prompt.setup(pair[0], pair[1])
		_prompts.add_child(prompt)


func announce(text: String, seconds := 2.2) -> void:
	if _banner_tween != null:
		_banner_tween.kill()
	_banner.text = text
	_banner.pivot_offset = _banner.size * 0.5
	_banner.scale = Vector2.ONE * 0.6
	_banner.modulate.a = 1.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_interval(seconds)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.4)


func _on_score(score: int) -> void:
	_score.text = "%d" % score


func _build_list(root: Control) -> void:
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("fff3d6")
	paper.border_color = Color("d8433c")
	paper.border_width_top = 14
	paper.set_corner_radius_all(22)
	paper.content_margin_left = 26
	paper.content_margin_right = 30
	paper.content_margin_top = 26
	paper.content_margin_bottom = 18
	paper.shadow_color = Color(0, 0, 0, 0.3)
	paper.shadow_size = 10
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", paper)
	panel.position = Vector2(40, 36)
	root.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	panel.add_child(list)
	list.add_child(UiKit.label("Sleigh list", 40, Color("c2322c")))
	for kind in _logic.needed.size():
		if _logic.needed[kind] == 0:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var icon := KindIcon.create(kind, 58)
		row.add_child(icon)
		var title := UiKit.label(Presents.NAMES[kind], 32, UiKit.NIGHT)
		title.custom_minimum_size.x = 140
		row.add_child(title)
		var count := UiKit.label("", 36, UiKit.NIGHT)
		count.custom_minimum_size.x = 100
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(count)
		list.add_child(row)
		_rows[kind] = {"count": count, "icon": icon}


func _build_corner(root: Control) -> void:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.offset_top = 36
	box.offset_right = -40
	box.add_theme_constant_override("separation", 12)
	root.add_child(box)
	_clock = UiKit.label("", 60)
	_clock_box = _pill(_clock)
	box.add_child(_clock_box)
	_score = UiKit.label("0", 40, UiKit.GOLD)
	box.add_child(_pill(_score, "Score"))


func _pill(content: Label, title := "") -> PanelContainer:
	var look := StyleBoxFlat.new()
	look.bg_color = Color(UiKit.NIGHT, 0.82)
	look.set_corner_radius_all(26)
	look.content_margin_left = 28
	look.content_margin_right = 28
	look.content_margin_top = 8
	look.content_margin_bottom = 8
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", look)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	pill.add_child(row)
	if title != "":
		row.add_child(UiKit.label(title, 30))
	row.add_child(content)
	return pill
