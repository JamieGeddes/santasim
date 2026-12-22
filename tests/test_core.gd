extends Node


func _reset(level: Tuning.Level) -> void:
	Game.save_path = "user://test_save.json"
	Game.best_stars = {}
	Game.difficulty = level
	Game.start_run("village")


func test_orders_match_house_count() -> String:
	for level: int in Tuning.TABLE:
		_reset(level as Tuning.Level)
		if Game.orders.size() != Game.tune("house_count"):
			return "level %d has %d orders" % [level, Game.orders.size()]
	return ""


func test_levels_share_the_same_keys() -> String:
	var keys: Array = Tuning.TABLE[0].keys()
	for level: int in Tuning.TABLE:
		if Tuning.TABLE[level].keys() != keys:
			return "level %d differs" % level
	return ""


func test_cargo_is_consumed_once() -> String:
	_reset(Tuning.Level.HELPER)
	Game.add_cargo(Presents.Kind.BALL)
	if not Game.take_cargo(Presents.Kind.BALL):
		return "could not take loaded cargo"
	return "took cargo twice" if Game.take_cargo(Presents.Kind.BALL) else ""


func test_star_rating() -> String:
	_reset(Tuning.Level.HELPER)
	if Game.run_stars() != 0:
		return "no deliveries should earn no stars"
	for i in Game.orders.size():
		Game.record_delivery(Presents.Kind.BOX, Presents.Kind.BOX, 1.0)
	if Game.run_stars() != 3:
		return "a perfect run should earn 3 stars"
	Game.matched -= 1
	return "" if Game.run_stars() == 2 else "a mismatch should cost a star on Helper"


func test_save_round_trip() -> String:
	_reset(Tuning.Level.SANTA_PRO)
	Game.best_stars = {"village": 2}
	Game.write_save()
	Game.best_stars = {}
	Game.difficulty = Tuning.Level.HELPER
	Game.load_save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path))
	if Game.difficulty != Tuning.Level.SANTA_PRO:
		return "difficulty was not restored"
	return "" if Game.is_unlocked("city") and not Game.is_unlocked("coast") else "unlocks are wrong"


func test_web_keys_avoid_browser_shortcuts() -> String:
	if Controls.brake_key(true) in [KEY_CTRL, KEY_ALT, KEY_META]:
		return "slow down uses a browser modifier key"
	for action in InputMap.get_actions():
		if action.begins_with("ui_") or action == "brake":
			continue
		for event in InputMap.action_get_events(action):
			if event is InputEventKey and event.physical_keycode == Controls.brake_key(true):
				return "%s shares the web slow down key" % action
	return ""


func test_actions_have_pad_and_key() -> String:
	for action in ["move_left", "primary", "secondary", "boost", "brake", "pause", "cycle_next"]:
		if InputMap.action_get_events(action).size() < 2:
			return "%s lacks a pad or key binding" % action
	return ""
