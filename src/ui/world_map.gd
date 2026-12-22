extends Node3D
## Region and difficulty choice on a turning toy globe.

var _globe := Globe.new()
var _cards: Array[RegionCard] = []
var _difficulty := DifficultyPanel.new()
var _picked := ""


func _ready() -> void:
	UiKit.ensure_pad_actions()
	UiKit.remember_unlocks()
	_build_scene()
	_build_ui()
	Audio.music("menu")
	var start: RegionCard = _cards[0]
	for card in _cards:
		if card.region_id == Game.region_id and not card.locked:
			start = card
	_globe.show_region(start.region_id, true)
	UiKit.focus(start)


func _unhandled_input(event: InputEvent) -> void:
	if UiKit.is_back(event):
		get_viewport().set_input_as_handled()
		Audio.play("ui_back")
		Game.go("menu")


## Starts a run. Returns false, and does nothing, when the region is still locked.
func start(id: String, level: Tuning.Level) -> bool:
	if not Game.is_unlocked(id):
		return false
	Game.difficulty = level
	Game.write_save()
	Game.start_run(id)
	Game.go("depot")
	return true


func _build_scene() -> void:
	add_child(_globe)
	var camera := Camera3D.new()
	camera.fov = 40.0
	add_child(camera)
	camera.look_at_from_position(Vector3(0, 8.5, 38), Vector3(0, -2.6, 0))
	var material := ShaderMaterial.new()
	material.shader = preload("res://src/ui/night_sky.gdshader")
	material.set_shader_parameter("lift", 0.62)
	material.set_shader_parameter("top", Color("0a1450"))
	material.set_shader_parameter("middle", Color("2c3f9e"))
	material.set_shader_parameter("moon_direction", Vector3(-0.6, 0.35, -1))
	var sky := Sky.new()
	sky.sky_material = material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("8ea4f0")
	environment.ambient_light_energy = 0.6
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	var light := DirectionalLight3D.new()
	light.light_color = Color("ffeccb")
	light.light_energy = 1.0
	light.shadow_enabled = true
	add_child(light)
	light.look_at_from_position(Vector3(-14, 22, 24), Vector3.ZERO)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var screen := MarginContainer.new()
	screen.theme = UiKit.THEME
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		screen.add_theme_constant_override("margin_" + side, 44)
	layer.add_child(screen)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 26)
	screen.add_child(rows)
	rows.add_child(_header())
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(gap)
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 40)
	rows.add_child(cards)
	for id: String in Game.REGION_ORDER:
		var card := RegionCard.new(id)
		card.focus_entered.connect(_globe.show_region.bind(id))
		card.pressed.connect(_on_card.bind(card))
		cards.add_child(card)
		_cards.append(card)
	var prompts := HBoxContainer.new()
	prompts.alignment = BoxContainer.ALIGNMENT_CENTER
	prompts.add_theme_constant_override("separation", 70)
	rows.add_child(prompts)
	for pair: Array in [["ui_accept", "Choose"], ["ui_cancel", "Back"]]:
		var prompt := PromptLabel.new()
		prompt.setup(pair[0], pair[1])
		prompts.add_child(prompt)
	_difficulty.background = screen
	_difficulty.chosen.connect(func(level: Tuning.Level) -> void: start(_picked, level))
	layer.add_child(_difficulty)


func _header() -> Control:
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := UiKit.headline("Where to tonight?", 84)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.add_child(title)
	header.add_child(StarIcon.create(84, true))
	header.add_child(UiKit.headline(" %d / %d" % [Game.total_stars(), Game.REGION_ORDER.size() * 3], 64, UiKit.GOLD))
	return header


func _on_card(card: RegionCard) -> void:
	if card.locked:
		Audio.play("ui_back")
		card.wobble()
		return
	Audio.play("ui_accept")
	_picked = card.region_id
	_difficulty.open_for(Game.REGIONS[_picked]["name"])
