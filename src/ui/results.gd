extends Node3D
## End of the night: stars pop in one by one, totals count up, and new places are announced.

const HEADLINES := ["Good try, Santa!", "Well done, Santa!", "Brilliant flying!", "A perfect Christmas!"]
const MESSAGES := [
	"The reindeer had a lovely time. Fancy another go?",
	"Lots of happy faces this morning. Can you reach every house?",
	"Every house has a present. Match them all for three stars!",
	"Every present, every chimney, every smile. Ho ho ho!",
]

var _stars: Array[StarIcon] = []
var _again: Button
var _banner: Control
var _counters: Array[Dictionary] = []


func _ready() -> void:
	UiKit.ensure_pad_actions()
	var opened := UiKit.newly_unlocked()
	UiKit.remember_unlocks()
	_build_scene()
	_build_ui(opened)
	Audio.music("results")
	UiKit.focus(_again)
	_reveal()


func _unhandled_input(event: InputEvent) -> void:
	if UiKit.is_back(event):
		get_viewport().set_input_as_handled()
		Audio.play("ui_back")
		Game.go("map")


func _build_scene() -> void:
	add_child(NightBackdrop.new())
	var camera := Camera3D.new()
	camera.fov = 46.0
	add_child(camera)
	camera.look_at_from_position(NightBackdrop.VIEWPOINT, Vector3(3, 12.0, -30))
	var action := "cheer" if Game.run_stars() > 0 else "idle"
	# The cast stands close to the camera on either side of the panel.
	for actor: Array in [["santa", Vector3(-5.5, 7.0, 12), 24.0, 2.0], ["elf", Vector3(6.3, 7.3, 12), -24.0, 2.0]]:
		var node := UiKit.custom_model(actor[0])
		if node == null:
			continue
		add_child(node)
		node.position = actor[1]
		node.rotation_degrees.y = 180.0 + float(actor[2])
		node.scale = Vector3.ONE * float(actor[3])
		UiKit.animate(node, action)
		_add_mound(actor[1])


func _add_mound(at: Vector3) -> void:
	var mound := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 5.0
	ball.height = 7.0
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color("dfe8ff")
	ball.material = snow
	mound.mesh = ball
	mound.position = at + Vector3(signf(at.x) * 1.2, -3.4, 0)
	add_child(mound)


func _build_ui(opened: Array[String]) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var centre := CenterContainer.new()
	centre.theme = UiKit.THEME
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(centre)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 22)
	rows.custom_minimum_size.x = 960
	panel.add_child(rows)
	var earned := Game.run_stars()
	var title := UiKit.label(HEADLINES[earned], 76, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	rows.add_child(_star_row())
	var words := UiKit.label(MESSAGES[earned], 34)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(words)
	rows.add_child(_stats())
	if not opened.is_empty():
		_banner = _unlock_banner(opened)
		rows.add_child(_banner)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 40)
	rows.add_child(buttons)
	_again = UiKit.button("Play Again", _play_again)
	buttons.add_child(_again)
	buttons.add_child(UiKit.button("Map", Game.go.bind("map")))


func _star_row() -> Control:
	var row := StarIcon.row(0, 190)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for star: StarIcon in row.get_children():
		_stars.append(star)
	return row


func _stats() -> Control:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 24)
	for stat: Array in [
		["Delivered", Game.delivered, " / %d" % Game.orders.size()], ["Matched", Game.matched, " / %d" % Game.orders.size()],
		["Stars found", Game.stars_collected, ""], ["Score", Game.score, ""]]:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 0)
		var number := UiKit.label("0" + stat[2], 54)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(number)
		var caption := UiKit.label(stat[0], 30, UiKit.ICE)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(caption)
		grid.add_child(cell)
		_counters.append({"label": number, "value": stat[1], "suffix": stat[2]})
	return grid


func _unlock_banner(opened: Array[String]) -> Control:
	var names: Array[String] = []
	for id in opened:
		names.append(Game.REGIONS[id]["name"])
	var banner := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("2f9e5b")
	box.set_corner_radius_all(26)
	box.set_content_margin_all(16)
	banner.add_theme_stylebox_override("panel", box)
	var words := UiKit.label("New place to visit: %s!" % " and ".join(names), 42)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(words)
	return banner


func _reveal() -> void:
	if _banner != null:
		_banner.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(0.6)
	for i in Game.run_stars():
		tween.tween_callback(_pop_star.bind(i))
		tween.tween_interval(0.45)
	tween.tween_method(_count, 0.0, 1.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(func() -> void:
		Audio.play("cheer" if Game.run_stars() > 0 else "bells")
		if _banner != null:
			UiKit.pop_in(_banner)
			Audio.play("bells"))
	if Game.run_stars() == 3:
		tween.tween_interval(0.5)
		tween.tween_callback(Audio.play.bind("hohoho"))


func _pop_star(index: int) -> void:
	var star := _stars[index]
	star.earned = true
	star.pivot_offset = star.size * 0.5
	star.scale = Vector2.ONE * 1.7
	star.rotation = -0.5
	var tween := star.create_tween().set_parallel()
	tween.tween_property(star, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(star, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.play("star")
	Game.rumble(0.2, 0.5, 0.15)


func _count(amount: float) -> void:
	for counter in _counters:
		(counter["label"] as Label).text = str(roundi(int(counter["value"]) * amount)) + str(counter["suffix"])


func _play_again() -> void:
	Game.start_run(Game.region_id)
	Game.go("depot")
