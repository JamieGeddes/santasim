class_name Depot
extends Node3D
## The loading game. Connects the rules in DepotLogic to Santa, the piles, the elves and the sleigh.

enum Phase { LOADING, READY, LEAVING }

const REACH := 1.9
const LOAD_REACH := 3.3
const BOARD_REACH := 3.2
const THROW_RANGE := 15.0
const MAX_LOOSE := 24

var logic: DepotLogic
var phase := Phase.LOADING
var santa: DepotSanta
var sleigh: DepotSleigh
var hud: DepotHud
var elves: Array[DepotElf] = []
var stations: Array[DepotStation] = []

var _camera: DepotCamera
var _items: Node3D
var _actors: Node3D
var _hazards: float
var _ice_patches: int
var _highlighted: PresentItem
var _next_snowball := 0.0
var _next_unload := 0.0
var _unloading := false
var _elf_supply := 0.0


func _ready() -> void:
	if Game.orders.is_empty():  # Lets the scene run on its own from the editor.
		Game.start_run(Game.region_id)
	Game.cargo.clear()
	Game.cargo_changed.emit()
	_hazards = float(Game.tune("hazards"))
	_ice_patches = 2 + roundi(_hazards * 2.0)
	_next_snowball = 9.0
	logic = DepotLogic.new(Game.orders, int(Game.tune("carry_limit")), float(Game.tune("depot_time")), bool(Game.tune("fragile")))
	logic.completed.connect(_on_complete)
	logic.changed.connect(_refresh_signs)
	var scenery := DepotSet.new()
	add_child(scenery)
	scenery.build(_ice_patches)
	_items = Node3D.new()
	add_child(_items)
	_actors = Node3D.new()
	add_child(_actors)
	sleigh = DepotSleigh.new()
	sleigh.position = DepotLayout.SLEIGH
	add_child(sleigh)
	for kind in Presents.Kind.size():
		var station := DepotStation.new()
		station.position = DepotLayout.PILES[kind]
		add_child(station)
		station.setup(kind, _items)
		stations.append(station)
	santa = DepotSanta.new()
	santa.position = Vector3(0, 0, 1.0)
	add_child(santa)
	for i in 3 + roundi(_hazards * 3.0):
		var elf := _add_elf(Vector3(randf_range(-10, 10), 0, randf_range(-1, 3.5)))
		if i % 2 == 0:
			_supply(elf)
	_camera = DepotCamera.new()
	add_child(_camera)
	_camera.begin(santa)
	hud = DepotHud.new()
	add_child(hud)
	hud.setup(logic)
	hud.announce("Load the sleigh!")
	_refresh_signs()
	if ResourceLoader.exists("res://scenes/ui/pause_menu.tscn"):
		add_child((load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate())
	Audio.music("depot")


func _unhandled_input(event: InputEvent) -> void:
	if phase == Phase.LEAVING or santa.stun > 0.0:
		return
	if event.is_action_pressed("primary"):
		_primary()
	elif event.is_action_pressed("secondary"):
		_throw()


func _physics_process(delta: float) -> void:
	hud.update_clock()
	if phase == Phase.LEAVING:
		return
	santa.camera_yaw = _camera.yaw
	santa.on_ice = DepotLayout.on_ice(santa.position, _ice_patches)
	if logic.tick(delta):
		_send_elves()
	_unload(delta)
	_check_throws()
	_check_elves(delta)
	_run_snowballs(delta)
	_update_highlight()
	_update_prompts()


func _primary() -> void:
	if phase == Phase.READY and _near(sleigh.seat_point(), BOARD_REACH):
		_board()
	elif not santa.tower.is_empty() and _near(sleigh.catch_point(), LOAD_REACH):
		_unloading = true
	elif _highlighted != null:
		_pick_up(_highlighted)


func _near(point: Vector3, reach: float) -> bool:
	return Vector2(santa.position.x - point.x, santa.position.z - point.z).length() < reach


func _pick_up(item: PresentItem) -> void:
	if not logic.pick_up(item.kind):
		return
	if item.station != null:
		item.station.forget(item)
	item.set_highlight(false)
	_highlighted = null
	santa.add_to_tower(item)
	Audio.play("pickup")
	Game.rumble(0.25, 0.0, 0.08)


## Hands the tower over one present at a time, top first.
func _unload(delta: float) -> void:
	_next_unload -= delta
	if not _unloading or _next_unload > 0.0:
		return
	if santa.tower.is_empty() or santa.stun > 0.0 or not _near(sleigh.catch_point(), LOAD_REACH + 0.6):
		_unloading = false
		return
	_next_unload = 0.13
	logic.put_down()
	var item: PresentItem = santa.tower.pop_back()
	item.fly(sleigh.catch_point, 0.42, 1.3, _reach_sleigh.bind(item, DepotLogic.LOAD_POINTS))
	Audio.play("throw", 0.12)


func _throw() -> void:
	if santa.tower.is_empty():
		return
	logic.put_down()
	var item: PresentItem = santa.tower.pop_back()
	var way := santa.facing()
	var start := santa.global_position + way * 0.6 + Vector3.UP * 1.5
	item.global_position = start
	item.throw_distance = Vector2(sleigh.catch_point().x - start.x, sleigh.catch_point().z - start.z).length()
	item.launch(_aim(start, way), true)
	santa.throw_pose()
	Audio.play("throw")
	Game.rumble(0.2, 0.3, 0.1)


## A throw roughly towards the sleigh is guided in. The cone narrows as hazards rise.
func _aim(start: Vector3, way: Vector3) -> Vector3:
	var gap := sleigh.catch_point() - start
	var flat := Vector3(gap.x, 0, gap.z)
	if flat.length() > THROW_RANGE or way.angle_to(flat) > lerpf(0.75, 0.3, _hazards):
		return way * 8.0 + Vector3.UP * 5.5
	var seconds := 0.45 + flat.length() * 0.05
	return gap / seconds + Vector3.UP * PresentItem.GRAVITY * seconds * 0.5


func _reach_sleigh(item: PresentItem, points: int) -> void:
	var above := sleigh.catch_point() + Vector3.UP * 0.9
	if logic.offer(item.kind):
		sleigh.pack(item)
		Game.add_cargo(item.kind)
		if points > 0:
			Game.add_score(points)
		if points == DepotLogic.THROW_POINTS:
			DepotEffects.pop_text(self, above, "Great throw!", UiKit.GOLD)
			Audio.play("drop_perfect")
		else:
			Audio.play("drop_good")
		DepotEffects.burst(self, above, Presents.COLOURS[item.kind], 20)
		Game.rumble(0.35, 0.35, 0.12)
		return
	sleigh.thump()
	item.launch(Vector3(randf_range(-2.0, 2.0), 7.0, randf_range(-4.8, -3.6)))
	DepotEffects.pop_text(self, above, "Boing! Enough of those")
	Audio.play("drop_miss")


func _check_throws() -> void:
	var loose: Array[PresentItem] = []
	for item: PresentItem in _items.get_children():
		if item.state != PresentItem.State.LOOSE:
			continue
		loose.append(item)
		if not item.thrown:
			continue
		if item.velocity.y < 0.0 and sleigh.catches(item.global_position):
			_reach_sleigh(item, DepotLogic.THROW_POINTS if item.throw_distance > 4.0 else DepotLogic.LOAD_POINTS)
			continue
		for elf in elves:
			var gap := elf.global_position + Vector3.UP * 0.6 - item.global_position
			if gap.length() < 0.75:
				elf.bump(item.velocity.limit_length(3.0) * Vector3(1, 0, 1))
				item.thrown = false
				item.velocity = Vector3(-item.velocity.x * 0.3, 4.0, -item.velocity.z * 0.3)
				break
	if loose.size() > MAX_LOOSE:
		loose[0].vanish()


func _add_elf(at: Vector3) -> DepotElf:
	var elf := DepotElf.new()
	elf.position = at
	_actors.add_child(elf)
	elf.bumped.connect(_on_elf_bumped)
	elf.flung.connect(_on_elf_flung)
	elves.append(elf)
	return elf


## Gives an elf a present, one that is still wanted when possible.
func _supply(elf: DepotElf) -> void:
	var wanted := logic.missing()
	var kind: int = wanted.pick_random() if not wanted.is_empty() else randi() % Presents.Kind.size()
	var item := PresentItem.create(kind)
	_items.add_child(item)
	elf.give(item)


func _check_elves(delta: float) -> void:
	for elf in elves:
		var gap := elf.position - santa.position
		gap.y = 0.0
		if gap.length() < 0.85 and santa.flat_speed() > 2.2:
			var speed := santa.flat_speed()
			elf.bump(gap.normalized() * speed * 0.9)
			if logic.fragile and speed > 5.5 and santa.stun <= 0.0:
				_tumble(-gap.normalized() * 2.5)
	_elf_supply += delta
	if _elf_supply < 9.0 or phase != Phase.LOADING or logic.timed_out:
		return
	_elf_supply = 0.0
	for elf in elves:
		if elf.held == null and elf.mode == DepotElf.Mode.WANDER:
			_supply(elf)
			return


func _on_elf_bumped(elf: DepotElf) -> void:
	Audio.play("bump", 0.25)
	Game.rumble(0.3, 0.1, 0.1)
	DepotEffects.pop_text(self, elf.global_position + Vector3.UP * 1.5, ["Hee hee!", "Wheee!", "Oopsie!", "Again!"].pick_random())
	var item := elf.release()
	if item != null:
		item.launch(Vector3(randf_range(-1.5, 1.5), 5.5, randf_range(-1.5, 1.5)))


func _tumble(push: Vector3) -> void:
	santa.tumble(push)
	_unloading = false
	_camera.shake(0.12)
	Audio.play("land")
	Game.rumble(0.6, 0.8, 0.3)
	if logic.tumble() == 0:
		return
	for item in santa.tower:
		item.launch(push * 0.5 + Vector3(randf_range(-3, 3), randf_range(4, 6.5), randf_range(-3, 3)))
	santa.tower.clear()


func _run_snowballs(delta: float) -> void:
	if phase != Phase.LOADING or logic.timed_out:
		return
	_next_snowball -= delta
	if _next_snowball > 0.0:
		return
	_next_snowball = lerpf(17.0, 6.0, _hazards) * randf_range(0.8, 1.2)
	var ball := DepotSnowball.new()
	ball.santa = santa
	ball.side = 1.0 if randf() < 0.5 else -1.0
	ball.speed = lerpf(4.5, 8.5, _hazards)
	ball.position.z = DepotLayout.SNOWBALL_LANES.pick_random()
	ball.hit_santa.connect(func(hit: DepotSnowball) -> void: _tumble(Vector3(hit.side * 5.0, 0, 0)))
	_actors.add_child(ball)


func _update_highlight() -> void:
	var best: PresentItem = null
	var best_score := INF
	if logic.can_pick_up() and santa.stun <= 0.0:
		for item: PresentItem in _items.get_children():
			if not item.can_be_taken():
				continue
			var gap := item.global_position - santa.global_position
			gap.y = 0.0
			if gap.length() > REACH:
				continue
			var rating := gap.length() - 0.6 * santa.facing().dot(gap.normalized())
			if rating < best_score:
				best_score = rating
				best = item
	if best == _highlighted:
		return
	if is_instance_valid(_highlighted):
		_highlighted.set_highlight(false)
	_highlighted = best
	if best != null:
		best.set_highlight(true)


func _update_prompts() -> void:
	var prompts := []
	if phase == Phase.READY and _near(sleigh.seat_point(), BOARD_REACH):
		prompts.append(["primary", "Climb aboard"])
	elif not santa.tower.is_empty() and _near(sleigh.catch_point(), LOAD_REACH):
		prompts.append(["primary", "Load the sleigh"])
	elif _highlighted != null:
		prompts.append(["primary", "Pick up %s" % Presents.NAMES[_highlighted.kind]])
	if not santa.tower.is_empty() and phase == Phase.LOADING:
		prompts.append(["secondary", "Throw"])
	hud.show_prompts(prompts)


func _refresh_signs() -> void:
	for station in stations:
		station.show_remaining(logic.remaining(station.kind))


func _send_elves() -> void:
	hud.announce("Time's up! Elves to the rescue!", 3.0)
	Audio.play("cheer")
	_rush_wave()


## Sends one elf per missing present, repeating until the sleigh is full.
func _rush_wave() -> void:
	for kind in logic.missing():
		if phase != Phase.LOADING:
			return
		var elf := _add_elf(DepotLayout.DOOR + Vector3(randf_range(-0.4, 0.4), 0, 0))
		var item := PresentItem.create(kind)
		_items.add_child(item)
		elf.give(item)
		elf.rush(Vector3(sleigh.catch_point().x + randf_range(-2.0, 2.0), 0, randf_range(2.4, 3.7)))
		await _wait(0.4)
	await _wait(4.0)
	if phase == Phase.LOADING and not logic.is_complete():
		_rush_wave()


## Pausable delay that ends quietly if the scene is left.
func _wait(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	await tween.finished


func _on_elf_flung(item: PresentItem) -> void:
	Audio.play("throw", 0.2)
	item.fly(sleigh.catch_point, 0.9, 2.6, _reach_sleigh.bind(item, 0))


func _on_complete() -> void:
	phase = Phase.READY
	_unloading = false
	var bonus := logic.time_bonus()
	if bonus > 0:
		var before := Game.score
		Game.add_score(bonus)
		hud.announce("All loaded! Time bonus +%d" % (Game.score - before), 3.5)
	else:
		hud.announce("All loaded! Climb aboard!", 3.5)
	Audio.play("cheer")
	Game.rumble(0.5, 0.5, 0.3)
	sleigh.invite()
	for elf in elves:
		elf.cheer()


func _board() -> void:
	phase = Phase.LEAVING
	hud.show_prompts([])
	santa.can_move = false
	santa.velocity = Vector3.ZERO
	(santa.get_node("Puffs") as GPUParticles3D).emitting = false
	if is_instance_valid(_highlighted):
		_highlighted.set_highlight(false)
	while not santa.tower.is_empty():
		logic.put_down()
		var spare: PresentItem = santa.tower.pop_back()
		spare.launch(Vector3(randf_range(-2, 2), 4.0, randf_range(-3, -1)))
	santa.collision_layer = 0
	santa.rig.play("idle")
	santa.reparent(sleigh)
	var seat := sleigh.seat_local()
	var from := santa.position
	var hop := create_tween()
	hop.tween_method(func(along: float) -> void:
		santa.position = from.lerp(seat, along) + Vector3.UP * 5.0 * along * (1.0 - along), 0.0, 1.0, 0.55)
	hop.parallel().tween_property(santa, "rotation:y", 0.0, 0.5)
	hop.parallel().tween_property(santa.rig, "rotation", Vector3(0, 0, 0), 0.5)
	Audio.play("hohoho", 0.0)
	await hop.finished
	sleigh.thump()
	Audio.play("bells", 0.0)
	Game.rumble(0.4, 0.7, 0.5)
	await _wait(0.35)
	hud.announce("Up, up and away!", 2.0)
	sleigh.take_off()
	_camera.follow_take_off(sleigh)
	Audio.play("boost")
	await _wait(2.7)
	Game.go("flight")
