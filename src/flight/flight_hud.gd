class_name FlightHud
extends CanvasLayer
## Cargo, deliveries left, timer, boost, prompts, target marker and short messages.

var marker: TargetMarker

var _root: Control
var _counts: Array[Label] = []
var _chips: Array[Control] = []
var _timer_panel: Control
var _timer: Label
var _homes: Label
var _stars: Label
var _score: Label
var _boost_panel: Control
var _boost: ProgressBar
var _boost_fill: StyleBoxFlat
var _prompts: HBoxContainer
var _prompt_key := ""
var _banner: Label
var _banner_tween: Tween
var _cargo_panel: Control


func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	marker = TargetMarker.new()
	marker.visible = false
	_root.add_child(marker)
	_build_cargo()
	_build_right()
	_build_timer()
	_build_boost()
	_prompts = HBoxContainer.new()
	_prompts.add_theme_constant_override("separation", 44)
	_root.add_child(_prompts)
	HudKit.pin(_prompts, Control.PRESET_CENTER_BOTTOM, 42)
	_banner = HudKit.label("", 76, HudKit.GOLD)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 170
	_banner.offset_bottom = 290
	_banner.modulate.a = 0.0
	_root.add_child(_banner)
	Game.cargo_changed.connect(_show_cargo)
	Game.score_changed.connect(func(_value: int) -> void: _show_totals())
	_show_cargo()
	_show_totals()


func set_homes(left: int) -> void:
	match left:
		0:
			_homes.text = "All done!"
		1:
			_homes.text = "1 home to go"
		_:
			_homes.text = "%d homes to go" % left


## Below zero hides the clock.
func set_time(seconds: float) -> void:
	_timer_panel.visible = seconds >= 0.0
	var whole := ceili(maxf(seconds, 0.0))
	@warning_ignore("integer_division")
	_timer.text = "%d:%02d" % [whole / 60, whole % 60]
	_timer.add_theme_color_override("font_color", Color("ffb05c") if seconds < 30.0 else HudKit.CREAM)


func set_boost(amount: float, active: bool) -> void:
	_boost.value = amount
	_boost_fill.bg_color = Color("fff0a0") if active else HudKit.GOLD


## Pairs of [action, text]. Rebuilt only when they change.
func set_prompts(pairs: Array) -> void:
	var key := str(pairs)
	if key == _prompt_key:
		return
	_prompt_key = key
	for child in _prompts.get_children():
		_prompts.remove_child(child)
		child.queue_free()
	for pair: Array in pairs:
		_prompts.add_child(HudKit.prompt(pair[0], pair[1]))


func say(text: String, seconds := 1.6) -> void:
	_banner.text = text
	if _banner_tween != null:
		_banner_tween.kill()
	_banner.pivot_offset = _banner.size * 0.5
	_banner.scale = Vector2.ONE * 0.7
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.12)
	_banner_tween.parallel().tween_property(_banner, "scale", Vector2.ONE, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_interval(seconds)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.4)


## The chimney drop has its own controls, so flight-only parts step aside.
func set_flying(on: bool) -> void:
	_boost_panel.visible = on
	_cargo_panel.visible = on
	_prompts.visible = on
	if not on:
		marker.visible = false


func _show_cargo() -> void:
	for kind in _counts.size():
		var amount := Game.cargo.count(kind)
		_counts[kind].text = "%d" % amount
		_chips[kind].modulate.a = 1.0 if amount > 0 else 0.35


func _show_totals() -> void:
	_stars.text = "%d" % Game.stars_collected
	_score.text = "%d" % Game.score


func _build_cargo() -> void:
	_cargo_panel = HudKit.panel()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	_cargo_panel.add_child(row)
	for kind in Presents.Kind.size():
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 8)
		chip.add_child(CargoIcon.create(kind, 58))
		var count := HudKit.label("0", 40)
		count.custom_minimum_size.x = 26
		chip.add_child(count)
		row.add_child(chip)
		_counts.append(count)
		_chips.append(chip)
	_root.add_child(_cargo_panel)
	HudKit.pin(_cargo_panel, Control.PRESET_TOP_LEFT, 36)


func _build_right() -> void:
	var holder := HudKit.panel()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	holder.add_child(column)
	_homes = HudKit.label("", 40)
	_homes.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_homes)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	row.add_child(HudKit.label("Stars", 28, Color("c9d6ff")))
	_stars = HudKit.label("0", 32, HudKit.GOLD)
	row.add_child(_stars)
	row.add_child(HudKit.label("  Score", 28, Color("c9d6ff")))
	_score = HudKit.label("0", 32)
	row.add_child(_score)
	_root.add_child(holder)
	HudKit.pin(holder, Control.PRESET_TOP_RIGHT, 36)


func _build_timer() -> void:
	_timer_panel = HudKit.panel()
	_timer = HudKit.label("0:00", 60)
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer.custom_minimum_size.x = 150
	_timer_panel.add_child(_timer)
	_root.add_child(_timer_panel)
	HudKit.pin(_timer_panel, Control.PRESET_CENTER_TOP, 36)


func _build_boost() -> void:
	_boost_panel = HudKit.panel()
	var column := VBoxContainer.new()
	_boost_panel.add_child(column)
	column.add_child(HudKit.label("Boost", 30))
	_boost = ProgressBar.new()
	_boost.max_value = 1.0
	_boost.step = 0.001
	_boost.show_percentage = false
	_boost.custom_minimum_size = Vector2(300, 30)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.02, 0.04, 0.12, 0.9)
	back.set_corner_radius_all(15)
	_boost_fill = back.duplicate() as StyleBoxFlat
	_boost.add_theme_stylebox_override("background", back)
	_boost.add_theme_stylebox_override("fill", _boost_fill)
	column.add_child(_boost)
	_root.add_child(_boost_panel)
	HudKit.pin(_boost_panel, Control.PRESET_BOTTOM_LEFT, 36)
