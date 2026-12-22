extends Node


func _logic(orders: Array[int], limit := 3, seconds := 0.0, fragile := false) -> DepotLogic:
	return DepotLogic.new(orders, limit, seconds, fragile)


func test_depot_accepts_exactly_the_orders() -> String:
	var logic := _logic([Presents.Kind.BOX, Presents.Kind.BOX, Presents.Kind.BALL])
	if not (logic.offer(Presents.Kind.BOX) and logic.offer(Presents.Kind.BOX)):
		return "wanted boxes were refused"
	if logic.offer(Presents.Kind.BOX):
		return "a surplus box was accepted"
	if logic.offer(Presents.Kind.TEDDY):
		return "an unwanted teddy was accepted"
	if logic.is_complete() or logic.missing() != [Presents.Kind.BALL]:
		return "missing list is wrong: %s" % [logic.missing()]
	return "" if logic.offer(Presents.Kind.BALL) and logic.is_complete() else "should be complete"


func test_depot_completes_once() -> String:
	var logic := _logic([Presents.Kind.ROCKET])
	var count := [0]
	logic.completed.connect(func() -> void: count[0] += 1)
	logic.offer(Presents.Kind.ROCKET)
	logic.offer(Presents.Kind.ROCKET)
	return "" if count[0] == 1 else "completed fired %d times" % count[0]


func test_depot_carry_limit_and_order() -> String:
	var logic := _logic([], 2)
	if not (logic.pick_up(0) and logic.pick_up(1)):
		return "could not fill the stack"
	if logic.pick_up(2):
		return "went over the carry limit"
	if logic.put_down() != 1 or logic.put_down() != 0:
		return "the stack should unload from the top"
	return "" if logic.put_down() == -1 else "an empty stack should give -1"


func test_depot_tumble_spills_only_when_fragile() -> String:
	var sturdy := _logic([], 3)
	sturdy.pick_up(0)
	if sturdy.tumble() != 0 or sturdy.carried.size() != 1:
		return "a sturdy stack spilled"
	var fragile := _logic([], 3, 0.0, true)
	fragile.pick_up(0)
	fragile.pick_up(3)
	return "" if fragile.tumble() == 2 and fragile.carried.is_empty() else "a fragile stack stayed put"


func test_depot_time_out_fires_once_and_costs_only_the_bonus() -> String:
	var logic := _logic([0, 1], 3, 10.0)
	if logic.tick(5.0) or logic.time_bonus() != DepotLogic.TIME_POINTS / 2:
		return "half the time should leave half the bonus, got %d" % logic.time_bonus()
	if not logic.tick(6.0):
		return "time-out did not fire"
	if logic.tick(1.0):
		return "time-out fired twice"
	if logic.time_bonus() != 0:
		return "bonus survived the time-out"
	for kind in logic.missing():
		if not logic.offer(kind):
			return "elves could not load the rest"
	return "" if logic.is_complete() else "the elves did not finish the job"


func test_depot_clock_stops_when_complete_and_when_untimed() -> String:
	var logic := _logic([0], 3, 10.0)
	logic.offer(0)
	if logic.tick(20.0) or logic.time_left != 10.0:
		return "the clock ran after completion"
	var untimed := _logic([0])
	if untimed.tick(999.0) or untimed.timed_out or untimed.time_bonus() != 0:
		return "no timer should mean no time-out and no bonus"
	return ""


func test_depot_every_level_can_be_completed() -> String:
	Game.save_path = "user://test_save.json"
	var previous := Game.difficulty
	for level: int in Tuning.TABLE:
		Game.difficulty = level as Tuning.Level
		Game.start_run("village")
		var logic := _logic(Game.orders, int(Game.tune("carry_limit")), float(Game.tune("depot_time")))
		for kind in Game.orders:
			if not logic.offer(kind):
				return "level %d refused an ordered present" % level
		if not logic.is_complete():
			return "level %d never completes" % level
	Game.difficulty = previous
	return ""
