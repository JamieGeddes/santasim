extends Node
## Run state, scoring, saving and scene flow.

signal cargo_changed
signal score_changed(score: int)

const SAVE_PATH := "user://save.json"
const REGIONS := {
	"village": {"name": "Alpine Village", "scene": "res://scenes/regions/village.tscn", "stars_needed": 0},
	"city": {"name": "Big City", "scene": "res://scenes/regions/city.tscn", "stars_needed": 2},
	"coast": {"name": "Sunny Coast", "scene": "res://scenes/regions/coast.tscn", "stars_needed": 4},
}
const REGION_ORDER := ["village", "city", "coast"]
const SCENES := {
	"menu": "res://scenes/ui/main_menu.tscn",
	"map": "res://scenes/ui/world_map.tscn",
	"depot": "res://scenes/depot/depot.tscn",
	"flight": "res://scenes/flight/flight.tscn",
	"results": "res://scenes/ui/results.tscn",
}

var save_path := SAVE_PATH
var difficulty: Tuning.Level = Tuning.Level.HELPER
var region_id := "village"
var orders: Array[int] = []  ## Presents.Kind wanted by each house, in house order.
var cargo: Array[int] = []  ## Presents.Kind currently on the sleigh.
var score := 0
var delivered := 0
var matched := 0
var stars_collected := 0
var best_stars := {}
var settings := {"music": 0.7, "sfx": 0.9, "rumble": true, "invert_y": false}

var _fade: ColorRect
var _changing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.08, 0.2, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	load_save()


func tune(key: String) -> Variant:
	return Tuning.value(difficulty, key)


func start_run(id: String) -> void:
	region_id = id
	score = 0
	delivered = 0
	matched = 0
	stars_collected = 0
	cargo.clear()
	orders.clear()
	for i in int(tune("house_count")):
		orders.append(i % Presents.Kind.size())
	orders.shuffle()
	cargo_changed.emit()


func add_cargo(kind: int) -> void:
	cargo.append(kind)
	cargo_changed.emit()


func take_cargo(kind: int) -> bool:
	var index := cargo.find(kind)
	if index < 0:
		return false
	cargo.remove_at(index)
	cargo_changed.emit()
	return true


func add_score(points: int) -> void:
	score += roundi(points * float(tune("score_scale")))
	score_changed.emit(score)


## accuracy is 0..1. Returns true when the present was the one asked for.
func record_delivery(kind: int, wanted: int, accuracy: float) -> bool:
	var is_match := kind == wanted
	delivered += 1
	matched += int(is_match)
	add_score(100 + roundi(100 * clampf(accuracy, 0.0, 1.0)) + (100 if is_match else 0))
	return is_match


func run_stars() -> int:
	var total := orders.size()
	if total == 0 or delivered == 0:
		return 0
	if delivered < total:
		return 1 if delivered * 2 >= total else 0
	if bool(tune("need_match")) and matched < total:
		return 2
	return 3


func finish_run() -> void:
	best_stars[region_id] = maxi(int(best_stars.get(region_id, 0)), run_stars())
	write_save()
	go("results")


func total_stars() -> int:
	var total := 0
	for value in best_stars.values():
		total += int(value)
	return total


func is_unlocked(id: String) -> bool:
	return total_stars() >= int(REGIONS[id]["stars_needed"])


func rumble(weak: float, strong: float, seconds: float) -> void:
	if settings["rumble"] and Controls.using_pad:
		for pad in Input.get_connected_joypads():
			Input.start_joy_vibration(pad, weak, strong, seconds)


func go(key: String) -> void:
	if _changing:
		return
	_changing = true
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.3)
	await tween.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENES[key])
	await get_tree().process_frame
	tween = create_tween()
	tween.tween_property(_fade, "color:a", 0.0, 0.4)
	_changing = false


func write_save() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not write save: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(
		{"best_stars": best_stars, "settings": settings, "difficulty": difficulty}))


func load_save() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if data is not Dictionary:
		push_warning("Ignoring an unreadable save file")
		return
	if data.get("best_stars") is Dictionary:
		best_stars = data["best_stars"]
	if data.get("settings") is Dictionary:
		settings.merge(data["settings"], true)
	difficulty = clampi(int(data.get("difficulty", difficulty)), 0, 2) as Tuning.Level
