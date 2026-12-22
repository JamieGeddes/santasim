class_name FlightPhase
extends Node3D
## Runs the flight phase: fly, land, hand over to the chimney drop, take off, finish.

enum State { FLY, LANDING, DROP, TAKEOFF, FINISH }

const TEST_REGION := "res://scenes/flight/test_region.tscn"
const DROP_SCENE := "res://scenes/flight/chimney_drop.tscn"
const PAUSE_MENU := "res://scenes/ui/pause_menu.tscn"
const STAR_BOOST := 0.16
const STAR_POINTS := 10
const TAKEOFF_SECONDS := 1.7
const HAND_BACK_SECONDS := 1.0
const FINISH_SECONDS := 5.0
const DAWN_WARNING := 30.0

var state := State.FLY
var model := FlightModel.new()
var world: RegionWorld
var targets: Array[DeliveryHouse] = []
var nearest: DeliveryHouse
var time_left := -1.0  ## Below zero means no timer.
var rig: SleighRig
var camera: ChaseCamera
var hud: FlightHud

var _beacons: Array[HouseBeacon] = []
var _stars: StarArcs
var _hazards: SkyHazards
var _wind: WindGusts
var _dawn: Dawn
var _drop: ChimneyDrop
var _landing_house: DeliveryHouse
var _clock := 0.0  ## Time in the current state.
var _land_seconds := 1.0
var _land_from := Vector3.ZERO
var _land_velocity := Vector3.ZERO
var _land_basis := Basis.IDENTITY
var _bump_wait := 0.0
var _in_cloud := false
var _was_boosting := false
var _last_tick := 0
var _launch_yaw := 0.0
var _time_up := false
var _finished := false
var _resumed := 0
var _dodge := 0.0  ## Side chosen for the current obstacle, kept until it is passed.


func _ready() -> void:
	_load_world()
	targets = world.assign_orders(Game.orders)
	_top_up_cargo()
	model.centre = world.global_position
	model.radius = world.flight_radius
	model.floor_height = world.min_altitude
	model.ceiling = world.max_altitude
	model.place(world.sleigh_spawn.global_transform, FlightModel.CRUISE)

	rig = SleighRig.new()
	add_child(rig)
	camera = ChaseCamera.new()
	camera.far = 1500.0
	add_child(camera)
	hud = FlightHud.new()
	add_child(hud)
	_dawn = Dawn.new()
	add_child(_dawn)
	_dawn.setup(world)
	_wind = WindGusts.new()
	add_child(_wind)
	_wind.build(float(Game.tune("wind")), world.wind_direction)
	_wind.started.connect(func() -> void: hud.say("Gusty!", 0.8))
	_hazards = SkyHazards.new()
	add_child(_hazards)
	_hazards.build(float(Game.tune("hazards")), world, targets)
	_connect_hazards()
	_light_beacons()
	if ResourceLoader.exists(PAUSE_MENU):
		add_child((load(PAUSE_MENU) as PackedScene).instantiate())

	var limit := float(Game.tune("flight_time"))
	time_left = limit if limit > 0.0 else -1.0
	hud.set_time(time_left)
	hud.set_homes(targets.size())
	hud.say("Up, up and away!")
	Audio.music("flight_" + Game.region_id)
	Audio.play("bells")
	rig.pose(model, 0.0)
	camera.make_current()
	await get_tree().physics_frame  # Region collision is ready from here.
	if not is_inside_tree():
		return
	camera.snap(model)
	_stars = StarArcs.new()
	add_child(_stars)
	_stars.build(targets, model.position, world)
	_stars.collected.connect(_on_star)


## The press that closes the pause menu must not also land the sleigh.
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_resumed = Engine.get_process_frames()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_clock += delta
	_bump_wait = maxf(_bump_wait - delta, 0.0)
	_run_clock(delta)
	match state:
		State.FLY:
			_fly(delta)
		State.LANDING:
			_land(delta)
		State.TAKEOFF:
			_take_off(delta)
		State.FINISH:
			_fly_off(delta)
	rig.pose(model, delta)
	if state != State.DROP:
		if state != State.FINISH:
			camera.follow(model, Controls.look_vector(), delta)
		hud.set_boost(model.boost_meter, model.boosting)
	if _stars != null and state in [State.FLY, State.TAKEOFF]:
		_stars.update(model.position + Vector3.UP, delta)
	_hazards.update(model.position, model.velocity().normalized(), delta)


func targets_left() -> int:
	var left := 0
	for house in targets:
		left += int(house.is_target())
	return left


## The stick as (steer right, climb), honouring the invert setting.
static func read_stick() -> Vector2:
	var stick := Controls.move_vector()
	return Vector2(stick.x, stick.y if Game.settings.get("invert_y", false) else -stick.y)


func _fly(delta: float) -> void:
	nearest = _find_nearest()
	var stick := read_stick()
	var brake := Input.get_action_strength("brake")
	var boost := Input.is_action_pressed("boost")
	var assist := float(Game.tune("land_assist"))
	var radius := float(Game.tune("land_radius"))
	var offset := nearest.landing_anchor.global_position - model.position if nearest != null else Vector3.INF
	if nearest != null and not boost:
		var pull := Landing.guidance(offset.length(), radius, assist)
		stick = _guide(stick, offset, pull)
		brake = maxf(brake, pull * 0.45)

	stick = _avoid(stick, offset, assist)
	model.drift = _wind.update(delta, model.position)
	if _in_cloud:
		brake = maxf(brake, 0.35)
		rig.shake(delta * 9.0)
	if model.drift.length() > 1.0:
		rig.shake(delta * model.drift.length() * 0.5)
	_step_model(delta, stick, boost, brake)
	_check_bumps(delta)
	_show_flight(offset, radius, assist, delta)

	if nearest == null:
		return
	var pressed := Input.is_action_just_pressed("primary") and Engine.get_process_frames() > _resumed + 2
	if Landing.can_land(offset, model.speed, pressed, radius, assist) and (pressed or not boost):
		_begin_landing(nearest)


func _step_model(delta: float, stick: Vector2, boost: bool, brake: float) -> void:
	model.step(delta, stick, boost, brake)
	if model.boosting and not _was_boosting:
		Audio.play("boost")
		Game.rumble(0.3, 0.2, 0.25)
	_was_boosting = model.boosting
	rig.set_sparkle(1.0 if model.boosting else 0.45)


## Steers towards the anchor, but a firm push on the stick always wins.
func _guide(stick: Vector2, offset: Vector3, pull: float) -> Vector2:
	if pull <= 0.0:
		return stick
	var away := wrapf(FlightModel.yaw_towards(offset) - model.yaw, -PI, PI)
	var flat := Vector2(offset.x, offset.z).length()
	var tilt := atan2(offset.y + 4.0, maxf(flat, 1.0)) / FlightModel.MAX_PITCH
	var wish := Vector2(clampf(-away * 1.8, -1.0, 1.0), clampf(tilt, -1.0, 1.0))
	return stick.lerp(wish, pull * (1.0 - 0.8 * minf(stick.length(), 1.0)))


## The reindeer look where they are going: they ease up and around walls, more so with more assist.
func _avoid(stick: Vector2, offset: Vector3, assist: float) -> Vector2:
	var reach := 14.0 + model.speed * 1.3
	var space := get_world_3d().direct_space_state
	var heading := model.velocity().normalized()
	var right := Vector3(cos(model.yaw), 0.0, -sin(model.yaw))
	var closest := reach
	var normal := Vector3.ZERO
	for lane: float in [0.0, -2.2, 2.2]:
		var from := rig.leader_position() + right * lane
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + heading * reach, 1))
		if hit and from.distance_to(hit["position"]) < closest:
			closest = from.distance_to(hit["position"])
			normal = hit["normal"]
	# Nothing ahead, or the thing ahead is the house itself.
	if normal == Vector3.ZERO or closest > offset.length() - 9.0:
		_dodge = 0.0
		return stick
	if _dodge == 0.0 and absf(normal.y) < 0.6:
		var lean := normal.dot(right)
		_dodge = signf(lean if absf(lean) > 0.25 else offset.dot(right) + 0.01)
	var help := lerpf(0.5, 1.0, assist) * clampf((1.0 - closest / reach) * 2.2, 0.0, 1.0)
	return stick.lerp(Vector2(_dodge, 0.8), help)


func _check_bumps(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var probe := SphereShape3D.new()
	probe.radius = 1.3
	query.shape = probe
	query.collision_mask = 1
	for point: Vector3 in [model.position + Vector3.UP * 1.3, rig.leader_position()]:
		query.transform.origin = point
		var hit := space.get_rest_info(query)
		if hit.is_empty():
			continue
		if _bump_wait > 0.0:
			model.position.y += 9.0 * delta  # Still touching after a bounce: float up and over.
			return
		var normal: Vector3 = hit["normal"]
		if normal.dot(point - (hit["point"] as Vector3)) < 0.0:
			normal = -normal
		_bump_wait = 0.45
		model.bounce(normal)
		_react(hit["point"], 5.0)
		Burst.puff(self, hit["point"])
		return


func _react(at: Vector3, wobble: float) -> void:
	rig.shake(wobble)
	camera.shake(0.5)
	Audio.play("bump")
	Game.rumble(0.6, 0.5, 0.25)
	Burst.sparkle(self, at, Color("fff0b0"), 14, 6.0)


func _begin_landing(house: DeliveryHouse) -> void:
	var offset := house.landing_anchor.global_position - model.position
	var assist := float(Game.tune("land_assist"))
	if offset.length() < 7.0 and model.speed < 7.0 and assist < 1.0:
		hud.say("Smooth landing!", 0.8)
		Game.add_score(25)
	_landing_house = house
	_land_from = model.position
	_land_velocity = model.velocity()
	_land_basis = model.basis()
	_land_seconds = Landing.duration(offset.length(), model.speed, assist)
	hud.marker.visible = false
	hud.set_prompts([])
	_wind.calm()
	_enter(State.LANDING)


func _land(delta: float) -> void:
	var anchor := _landing_house.landing_anchor.global_transform.orthonormalized()
	var t := clampf(_clock / _land_seconds, 0.0, 1.0)
	model.position = Landing.path(_land_from, _land_velocity, anchor, _land_seconds, t)
	var flare := sin(PI * t) * 0.16
	var turn := _land_basis.get_rotation_quaternion().slerp(anchor.basis.get_rotation_quaternion(),
		smoothstep(0.0, 0.85, t))
	var angles := Basis(turn).get_euler()
	model.pitch = angles.x + flare
	model.yaw = angles.y
	model.bank = angles.z
	model.speed = lerpf(model.speed, 3.0, FlightModel.smoothing(2.0, delta))
	model.boosting = false
	if t >= 1.0:
		_touch_down(anchor)


func _touch_down(anchor: Transform3D) -> void:
	model.place(anchor, 0.0)
	rig.squash()
	rig.gallop(false)
	rig.set_sparkle(0.0)
	camera.shake(0.35)
	Burst.puff(self, model.position + Vector3.UP * 0.3, Color("f2f6ff"), 40, 6.0)
	Audio.play("land")
	Audio.play("bells")
	Game.rumble(0.5, 0.8, 0.22)
	for beacon in _beacons:
		beacon.dim(true)
	hud.set_flying(false)
	_enter(State.DROP)
	_drop = (load(DROP_SCENE) as PackedScene).instantiate() as ChimneyDrop
	_drop.santa_start = rig.santa.global_transform
	_drop.start_view = camera.global_transform
	_drop.start_fov = camera.fov
	add_child(_drop)
	rig.santa.hide()
	_drop.finished.connect(_on_drop_finished, CONNECT_ONE_SHOT)
	_drop.begin(_landing_house)


func _on_drop_finished(_house: DeliveryHouse) -> void:
	rig.santa.show()
	var view := _drop.camera.global_transform
	var view_fov := _drop.camera.fov
	_drop.queue_free()
	_drop = null
	for beacon in _beacons:
		beacon.dim(false)
	rig.gallop(true)
	_launch_yaw = model.yaw
	model.speed = 5.0
	hud.set_flying(true)
	camera.take_over(view, view_fov, model, 1.6)
	Audio.play("bells")
	_enter(State.TAKEOFF)
	if targets_left() == 0:
		_finish("Every present delivered!")
	elif _time_up:
		_finish("Dawn is breaking!")
	elif Game.cargo.is_empty():
		_finish("The sack is empty. Home we go!")


## Climbs out by itself, then blends the player's stick back in.
func _take_off(delta: float) -> void:
	var share := smoothstep(TAKEOFF_SECONDS, TAKEOFF_SECONDS + HAND_BACK_SECONDS, _clock)
	nearest = _find_nearest()
	if _clock > 0.7 and nearest != null:  # Once clear of the roof, lean towards the next house.
		_launch_yaw = FlightModel.yaw_towards(nearest.global_position - model.position)
	var hold := clampf(wrapf(model.yaw - _launch_yaw, -PI, PI) * 2.0, -1.0, 1.0)
	var stick := Vector2(hold, 0.9).lerp(read_stick(), share)
	model.drift = Vector3.ZERO
	_step_model(delta, stick, Input.is_action_pressed("boost") and share > 0.0, 0.0)
	if share > 0.0:
		_check_bumps(delta)
	hud.set_prompts([])
	if share >= 1.0:
		_enter(State.FLY)


func _finish(message: String) -> void:
	if state == State.FINISH:
		return
	hud.say(message, FINISH_SECONDS - 1.5)
	hud.set_flying(false)
	Audio.play("hohoho")
	Audio.play("cheer")
	_enter(State.FINISH)


## A short lap of honour: the camera watches the team climb towards the moon.
func _fly_off(delta: float) -> void:
	model.boost_meter = 1.0
	model.drift = Vector3.ZERO
	model.radius = 1.0e5
	model.ceiling = maxf(world.max_altitude, model.position.y + 60.0)
	_step_model(delta, Vector2(0.1, 0.95), _clock > 0.8, 0.0)
	# The camera trails low and to one side, so the team is seen against the sky.
	var ahead := Basis(Vector3.UP, model.yaw)
	var seat := model.position + ahead * Vector3(9.0, -2.5, 17.0)
	seat.y = maxf(seat.y, _landing_height() + 3.0)
	var view := camera.global_transform
	view.origin = view.origin.lerp(seat, FlightModel.smoothing(lerpf(0.4, 3.0, minf(_clock / 2.0, 1.0)), delta))
	var aim := model.position + ahead * Vector3(0, 2.5, -5.0)
	view.basis = view.basis.orthonormalized().slerp(Basis.looking_at(aim - view.origin, Vector3.UP),
		FlightModel.smoothing(3.0, delta))
	camera.global_transform = view
	camera.fov = lerpf(camera.fov, 50.0, FlightModel.smoothing(1.0, delta))
	_dawn.set_amount(maxf(_dawn_share(), smoothstep(0.0, FINISH_SECONDS, _clock) if _time_up else 0.0))
	if targets_left() == 0 and fmod(_clock, 0.55) < delta:
		var spread := Vector3(randf_range(-14, 14), randf_range(-3, 8), randf_range(-14, 14))
		Burst.sparkle(self, model.position + spread, Presents.COLOURS.pick_random(), 50, 14.0)
	if _clock >= FINISH_SECONDS and not _finished:
		_finished = true
		Game.finish_run()


func _landing_height() -> float:
	return _landing_house.landing_anchor.global_position.y if _landing_house != null else world.min_altitude


func _run_clock(delta: float) -> void:
	if time_left < 0.0 or state == State.FINISH or _time_up:
		return
	time_left = maxf(time_left - delta, 0.0)
	hud.set_time(time_left)
	_dawn.set_amount(_dawn_share())
	var tick := ceili(time_left)
	if tick != _last_tick and tick <= 10 and tick > 0:
		Audio.play("timer_tick", 0.0)
	_last_tick = tick
	if time_left <= 0.0:
		_time_up = true
		# A landing or drop in progress is always allowed to finish.
		if state in [State.FLY, State.TAKEOFF]:
			_finish("Dawn is breaking!")


func _dawn_share() -> float:
	if time_left < 0.0:
		return 0.0
	return 0.35 * smoothstep(DAWN_WARNING, 0.0, time_left)


func _show_flight(offset: Vector3, radius: float, assist: float, delta: float) -> void:
	var above := Vector3.ZERO
	for beacon in _beacons:
		beacon.focused = beacon.house == nearest
		if beacon.focused:
			above = beacon.label_point()
	hud.marker.point_at(nearest, above, camera, offset.length() if nearest != null else 0.0, delta)
	var prompts := []
	if nearest != null and Landing.can_land(offset, 0.0, true, radius, assist):
		if model.speed > Landing.press_speed(assist):
			prompts.append(["brake", "Slow down to land"])
		else:
			prompts.append(["primary", "Land"])
	else:
		prompts.append(["boost", "Boost"])
		prompts.append(["brake", "Slow"])
	hud.set_prompts(prompts)
	if model.turning_back and _bump_wait <= 0.0:
		_bump_wait = 3.0
		hud.say("This way, team!", 1.0)


func _find_nearest() -> DeliveryHouse:
	var best: DeliveryHouse = null
	var best_gap := INF
	for house in targets:
		if not house.is_target():
			continue
		var gap := model.position.distance_to(house.landing_anchor.global_position)
		# Sticks with the current target unless another is clearly closer.
		if house == nearest:
			gap *= 0.8
		if gap < best_gap:
			best_gap = gap
			best = house
	return best


func _enter(next: State) -> void:
	state = next
	_clock = 0.0


func _on_star(at: Vector3) -> void:
	Game.stars_collected += 1
	Game.add_score(STAR_POINTS)
	model.add_boost(STAR_BOOST)
	Burst.sparkle(self, at)
	Audio.play("star")
	Game.rumble(0.15, 0.0, 0.08)


func _connect_hazards() -> void:
	_hazards.honked.connect(func(_at: Vector3) -> void: Audio.play("honk", 0.2))
	_hazards.goose_bumped.connect(func(at: Vector3) -> void:
		if state != State.FLY:
			return
		Burst.puff(self, at, Color.WHITE, 22, 5.0)
		Audio.play("honk", 0.3)
		model.speed *= 0.7
		_react(at, 4.0))
	_hazards.cloud_changed.connect(func(inside: bool) -> void:
		_in_cloud = inside and float(Game.tune("hazards")) >= SkyHazards.POLITE_BELOW)
	_hazards.cloud_flashed.connect(func() -> void:
		if state != State.FLY:
			return
		model.knock += Vector3(randf_range(-8, 8), randf_range(2, 7), randf_range(-8, 8))
		_react(model.position, 5.0))


func _light_beacons() -> void:
	var badges: Array[Texture2D] = []
	for kind in Presents.Kind.size():
		var canvas := SubViewport.new()
		canvas.size = Vector2i(256, 256)
		canvas.transparent_bg = true
		canvas.disable_3d = true
		canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
		canvas.add_child(CargoIcon.create(kind, 256.0))
		add_child(canvas)
		badges.append(canvas.get_texture())
	for house in targets:
		var beacon := HouseBeacon.new()
		add_child(beacon)
		beacon.setup(house, badges[house.wanted])
		house.completed.connect(func(_done: DeliveryHouse) -> void: hud.set_homes(targets_left()))
		_beacons.append(beacon)


## An empty sack would leave nothing to do, so the elves toss in a few spares.
func _top_up_cargo() -> void:
	if not Game.cargo.is_empty():
		return
	for i in ceili(Game.orders.size() * 0.5):
		Game.add_cargo(Game.orders[i])


func _load_world() -> void:
	var path: String = Game.REGIONS[Game.region_id]["scene"]
	if not ResourceLoader.exists(path):
		path = TEST_REGION
	world = (load(path) as PackedScene).instantiate() as RegionWorld
	add_child(world)
