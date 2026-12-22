extends Node

const SFX := ["ui_move", "ui_accept", "ui_back", "pickup", "place", "throw", "drop_good", "drop_perfect", "drop_miss",
	"star", "boost", "bump", "land", "bells", "hohoho", "honk", "timer_tick", "cheer"]
const MUSIC := ["menu", "depot", "flight_village", "flight_city", "flight_coast", "results"]


func _reset() -> void:
	Game.save_path = "user://test_ui_save.json"
	Game.best_stars = {}
	Game.difficulty = Tuning.Level.HELPER
	Game.start_run("village")


func _open(scene: String) -> Node:
	_reset()
	var node: Node = (load("res://scenes/ui/%s.tscn" % scene) as PackedScene).instantiate()
	add_child(node)
	await get_tree().process_frame
	await get_tree().process_frame
	return node


func _close(node: Node) -> void:
	node.queue_free()
	await UiKit.silence()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path))


func _tap(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func _focus_text() -> String:
	var owner_now := get_viewport().gui_get_focus_owner()
	return (owner_now as Button).text if owner_now is Button else ""


func test_screens_open_with_focus() -> String:
	for scene in ["main_menu", "world_map", "results"]:
		var node := await _open(scene)
		var focused := get_viewport().gui_get_focus_owner()
		var good := focused != null and node.is_ancestor_of(focused)
		await _close(node)
		if not good:
			return "%s has no initial focus" % scene
	return ""


func test_panels_take_and_return_focus() -> String:
	var menu := await _open("main_menu")
	await _tap(JOY_BUTTON_DPAD_DOWN)
	var before := _focus_text()
	await _tap(JOY_BUTTON_A)
	var inside := _focus_text()
	for i in 8:
		await _tap(JOY_BUTTON_DPAD_DOWN)
	var deepest := _focus_text()
	await _tap(JOY_BUTTON_B)
	var after := _focus_text()
	await _close(menu)
	if before != "Settings" or inside != "Music":
		return "opening settings focused '%s' then '%s'" % [before, inside]
	if deepest != "Done":
		return "focus escaped the panel to '%s'" % deepest
	return "" if after == "Settings" else "B returned focus to '%s'" % after


func test_settings_apply_and_save() -> String:
	var saved := Game.settings.duplicate()
	Game.settings["music"] = 0.7
	var panel := await _open("settings_panel") as SettingsPanel
	panel.open()
	await _tap(JOY_BUTTON_DPAD_LEFT)
	var volume := float(Game.settings["music"])
	var bus := db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")))
	var on_disk: Variant = JSON.parse_string(FileAccess.get_file_as_string(Game.save_path))
	Game.settings = saved
	Audio.apply_volumes()
	await _close(panel)
	if not is_equal_approx(volume, 0.6) or absf(bus - 0.6) > 0.01:
		return "music is %.2f, bus %.2f" % [volume, bus]
	return "" if is_equal_approx(float(on_disk["settings"]["music"]), 0.6) else "setting was not saved"


func test_how_to_play_opens() -> String:
	var panel := await _open("how_to_play_panel") as HowToPlayPanel
	panel.open()
	var text := _focus_text()
	await _close(panel)
	return "" if text == "Got it!" else "focus was '%s'" % text


func test_locked_region_cannot_start() -> String:
	var map := await _open("world_map")
	var refused: bool = not map.call("start", "city", Tuning.Level.HELPER)
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	var card := get_viewport().gui_get_focus_owner() as RegionCard
	await _tap(JOY_BUTTON_A)
	var on_city := card != null and card.region_id == "city" and card.locked
	var still := get_viewport().gui_get_focus_owner() == card
	await _close(map)
	if not on_city:
		return "right did not reach the locked city card"
	return "" if refused and still and Game.region_id == "village" else "a locked region was started"


func test_pause_and_resume() -> String:
	var menu := await _open("pause_menu") as PauseMenu
	await _tap(JOY_BUTTON_START)
	var paused := get_tree().paused and _focus_text() == "Resume"
	await _tap(JOY_BUTTON_A)
	await get_tree().create_timer(PauseMenu.CLOSE_TIME + 0.2).timeout
	var resumed := not get_tree().paused and not menu.is_open
	get_tree().paused = false
	await _close(menu)
	if not paused:
		return "Start did not pause with Resume focused"
	return "" if resumed else "Resume did not unpause"


func test_new_regions_are_announced() -> String:
	_reset()
	UiKit.remember_unlocks()
	Game.best_stars = {"village": 2}
	var fresh := UiKit.newly_unlocked()
	UiKit.remember_unlocks()
	return "" if fresh == ["city"] and UiKit.newly_unlocked().is_empty() else "announced %s" % [fresh]


func test_contract_sounds_load() -> String:
	for pair: Array in [["sfx", SFX], ["music", MUSIC]]:
		for sound: String in pair[1]:
			var path := "res://assets/audio/%s/%s.ogg" % [pair[0], sound]
			var stream := load(path) as AudioStream if ResourceLoader.exists(path) else null
			if stream == null or stream.get_length() <= 0.0:
				return "%s is missing or empty" % path
			if pair[0] == "music" and (stream.get_length() < 28.0 or stream.get_length() > 61.0):
				return "%s lasts %.1f s" % [sound, stream.get_length()]
	return ""


func test_pad_styles() -> String:
	var wanted := {
		"Xbox Wireless Controller": PromptGlyph.Pad.XBOX, "DualSense Wireless Controller": PromptGlyph.Pad.PLAYSTATION,
		"PS4 Controller": PromptGlyph.Pad.PLAYSTATION, "Nintendo Switch Pro Controller": PromptGlyph.Pad.SWITCH,
	}
	for pad_name: String in wanted:
		if PromptGlyph.style_for_name(pad_name) != wanted[pad_name]:
			return "%s has the wrong glyphs" % pad_name
	return ""


func test_prompt_swaps_with_device() -> String:
	var prompt := PromptLabel.new()
	add_child(prompt)
	prompt.setup("cancel", "Back")
	Controls.using_pad = false
	Controls.device_changed.emit(false)
	var keys := prompt.get_combined_minimum_size().x
	Controls.using_pad = true
	Controls.device_changed.emit(true)
	var pad := prompt.get_combined_minimum_size().x
	prompt.queue_free()
	return "" if keys > pad else "glyph did not change (%.0f, %.0f)" % [keys, pad]
