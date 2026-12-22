extends Node
## Flight model limits, landing rules, drop accuracy and one delivery per house.

const STEP := 1.0 / 60.0


func _model() -> FlightModel:
	var model := FlightModel.new()
	model.position = Vector3(0, 40, 0)
	return model


func _run(model: FlightModel, seconds: float, stick: Vector2, boost := false, brake := 0.0) -> void:
	for i in roundi(seconds / STEP):
		model.step(STEP, stick, boost, brake)


func _reset(level: Tuning.Level) -> void:
	Game.save_path = "user://test_flight_save.json"
	Game.difficulty = level
	Game.start_run("village")


func test_speed_stays_in_range() -> String:
	var model := _model()
	_run(model, 3.0, Vector2.ZERO, false, 1.0)
	if not is_equal_approx(model.speed, FlightModel.HOVER):
		return "full brake gives %.1f" % model.speed
	model.boost_meter = 1.0
	_run(model, 3.0, Vector2.ZERO, true)
	if not is_equal_approx(model.speed, FlightModel.BOOST):
		return "boost gives %.1f" % model.speed
	_run(model, 12.0, Vector2.ZERO)
	return "" if is_equal_approx(model.speed, FlightModel.CRUISE) else "did not settle to cruise"


func test_boost_runs_out_and_stars_refill_it() -> String:
	var model := _model()
	model.boost_meter = 0.2
	_run(model, 1.0, Vector2.ZERO, true)
	if model.boost_meter > 0.02:
		return "boost did not drain"
	model.add_boost(5.0)
	return "" if model.boost_meter == 1.0 else "meter should cap at 1"


func test_levels_out_when_released() -> String:
	var model := _model()
	_run(model, 1.5, Vector2(1, 1))
	if model.pitch < 0.2 or model.bank > -0.3:
		return "stick should climb and bank right, got pitch %.2f bank %.2f" % [model.pitch, model.bank]
	_run(model, 2.5, Vector2.ZERO)
	return "" if absf(model.pitch) < 0.01 and absf(model.bank) < 0.01 else "did not level out"


func test_steers_right_and_climbs() -> String:
	var model := _model()
	_run(model, 1.0, Vector2(1, 1))
	return "" if model.position.x > 1.0 and model.position.y > 42.0 else "went to %s" % model.position


func test_stays_inside_the_region() -> String:
	for stick: Vector2 in [Vector2.ZERO, Vector2(0.3, 1), Vector2(-0.4, -1), Vector2(0.05, 0)]:
		var model := _model()
		for i in 7200:
			model.boost_meter = 1.0
			model.step(STEP, stick, true, 0.0)
			var out := Vector2(model.position.x, model.position.z).length()
			if out > model.radius * FlightModel.EDGE_LIMIT + 0.01:
				return "reached %.0f m with stick %s" % [out, stick]
			if model.position.y < model.floor_height - 0.01 or model.position.y > model.ceiling + 0.01:
				return "height %.1f with stick %s" % [model.position.y, stick]
	return ""


func test_turn_back_is_soft() -> String:
	var model := _model()
	model.boost_meter = 0.0
	var worst := 0.0
	for i in 3600:
		var before := model.yaw
		model.step(STEP, Vector2.ZERO, false, 0.0)
		worst = maxf(worst, absf(wrapf(model.yaw - before, -PI, PI)) / STEP)
	return "" if worst <= FlightModel.SLOW_TURN_RATE + 0.01 else "turned at %.1f rad/s" % worst


func test_bounce_pushes_away_gently() -> String:
	var model := _model()
	model.speed = FlightModel.BOOST
	model.bounce(Vector3.BACK)
	if model.knock.z <= 0.0 or model.knock.length() > 20.0:
		return "knock is %s" % model.knock
	_run(model, 3.0, Vector2.ZERO)
	return "" if model.speed > 15.0 and model.knock.length() < 0.1 else "did not recover"


func test_little_elf_lands_at_cruise_but_pro_does_not() -> String:
	var offset := Vector3(5, -4, 5)
	for level: int in Tuning.TABLE:
		var radius := float(Tuning.value(level, "land_radius"))
		var assist := float(Tuning.value(level, "land_assist"))
		var hands_off := Landing.can_land(offset, FlightModel.CRUISE, false, radius, assist)
		if hands_off != (level == Tuning.Level.LITTLE_ELF):
			return "wrong hands-off landing on level %d" % level
		if not Landing.can_land(offset, FlightModel.HOVER, false, radius, assist):
			return "hovering should land on level %d" % level
		if not Landing.can_land(offset, 10.0, true, radius, assist):
			return "pressing the button should land on level %d" % level
		if Landing.can_land(Vector3(radius * 2.0, 0, 0), 1.0, true, radius, assist):
			return "landed from too far on level %d" % level
	return ""


func test_landing_path_ends_on_the_anchor() -> String:
	var anchor := Transform3D(Basis(Vector3.UP, 1.0), Vector3(12, 8, -9))
	var start := Vector3(0, 3, 0)
	if not Landing.path(start, Vector3.FORWARD * 20, anchor, 2.0, 0.0).is_equal_approx(start):
		return "path starts elsewhere"
	if not Landing.path(start, Vector3.FORWARD * 20, anchor, 2.0, 1.0).is_equal_approx(anchor.origin):
		return "path ends elsewhere"
	return "" if Landing.path(start, Vector3.ZERO, anchor, 2.0, 0.9).y > anchor.origin.y else "path should settle from above"


func test_drop_grades() -> String:
	if DropSession.grade(0.05, 0.3) != DropSession.Result.PERFECT:
		return "centre should be perfect"
	if DropSession.grade(-0.25, 0.3) != DropSession.Result.GOOD:
		return "inside the window should be good"
	if DropSession.grade(0.31, 0.3) != DropSession.Result.MISS:
		return "outside the window should miss"
	if DropSession.accuracy_for(0.0, 0.3) != 1.0 or DropSession.accuracy_for(0.4, 0.3) != 0.0:
		return "accuracy ends are wrong"
	return "" if DropSession.accuracy_for(0.15, 0.3) > DropSession.accuracy_for(0.28, 0.3) else "accuracy should fall off"


func test_one_delivery_per_house() -> String:
	_reset(Tuning.Level.HELPER)
	Game.cargo.assign([Presents.Kind.BALL, Presents.Kind.BALL])
	var session := DropSession.new(Presents.Kind.BALL)
	if session.try_drop(Presents.Kind.BALL, 0.9) != DropSession.Result.MISS or Game.cargo.size() != 2:
		return "a miss should keep the present"
	session.try_drop(Presents.Kind.BALL, 0.0)
	if session.try_drop(Presents.Kind.BALL, 0.0) != DropSession.Result.CLOSED:
		return "a second drop was accepted"
	return "" if Game.delivered == 1 and Game.cargo.size() == 1 else "delivered %d" % Game.delivered


func test_matching_rules() -> String:
	_reset(Tuning.Level.HELPER)
	Game.cargo.assign([Presents.Kind.BOX, Presents.Kind.TEDDY])
	var session := DropSession.new(Presents.Kind.TEDDY)
	if session.try_drop(Presents.Kind.BOX, 0.0) != DropSession.Result.WRONG_KIND:
		return "the wrong kind should be refused while the right one is on board"
	Game.take_cargo(Presents.Kind.TEDDY)
	if session.try_drop(Presents.Kind.BOX, 0.0) != DropSession.Result.PERFECT or session.matched:
		return "any present should do once the right kind has gone"
	_reset(Tuning.Level.LITTLE_ELF)
	Game.cargo.assign([Presents.Kind.BOX, Presents.Kind.TEDDY])
	return "" if DropSession.new(Presents.Kind.TEDDY).accepts(Presents.Kind.BOX) else "Little Elf should accept any present"


func test_misses_help_beginners_and_cost_pros() -> String:
	_reset(Tuning.Level.LITTLE_ELF)
	Game.cargo.assign([Presents.Kind.BOX])
	var easy := DropSession.new(Presents.Kind.BOX)
	var before := easy.window()
	easy.try_drop(Presents.Kind.BOX, 1.0)
	if easy.window() <= before or Game.score != 0:
		return "a miss should widen the window for free"
	_reset(Tuning.Level.SANTA_PRO)
	Game.cargo.assign([Presents.Kind.BOX])
	Game.score = 100
	var hard := DropSession.new(Presents.Kind.BOX)
	before = hard.window()
	hard.try_drop(Presents.Kind.BOX, 1.0)
	return "" if hard.window() == before and Game.score < 100 else "a miss should cost score on Santa Pro"
