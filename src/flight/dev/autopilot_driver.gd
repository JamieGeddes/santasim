extends Node
## Plays the flight phase through pad events only. It reads the game state but never changes it mid-run.

const LIMIT := 900.0

var _flight: FlightPhase
var _shots := ""
var _flags: Array[String] = []
var _taken := {}
var _clock := 0.0
var _axes := {}
var _held := {}
var _missed := {}
var _bumps := 0
var _start_msec := 0
var _last_wait := 0.0
var _paused_in := {}
var _pause_faults := 0
var _widths: Array[float] = []


@warning_ignore_start("integer_division")
func run(args: PackedStringArray) -> bool:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -10
	Game.save_path = "user://autopilot_save.json"
	Game.best_stars = {}
	Game.settings["invert_y"] = false
	Game.difficulty = int(args[1]) as Tuning.Level
	for i in range(2, args.size()):
		if args[i].begins_with("/"):
			_shots = args[i]
		else:
			_flags.append(args[i])
	Game.start_run(args[0])
	for kind in Game.orders:
		Game.add_cargo(kind)
	if "short" in _flags:
		Game.cargo.resize(2)
	_axis(JOY_AXIS_RIGHT_X, 0.5)  # Any stick movement switches the prompts to pad glyphs.
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	Game.go("flight")
	while get_tree().current_scene is not FlightPhase:
		await get_tree().process_frame
	_flight = get_tree().current_scene as FlightPhase
	_start_msec = Time.get_ticks_msec()
	var frames := 0
	while is_instance_valid(_flight) and _flight.is_inside_tree() and _clock < LIMIT:
		await get_tree().process_frame
		frames += 1
		_clock += get_process_delta_time()
		if not is_instance_valid(_flight) or not _flight.is_inside_tree():
			break
		_drive()
		if "pause" in _flags:
			await _try_pause()
		await _shoot()
	_axis(JOY_AXIS_LEFT_X, 0.0)
	var wall := (Time.get_ticks_msec() - _start_msec) / 1000.0
	var finished := Game.best_stars.has(args[0])
	print("region=%s level=%d delivered=%d/%d matched=%d stars=%d pickups=%d score=%d seconds=%.0f bumps=%d finished=%s fps=%.0f"
		% [args[0], Game.difficulty, Game.delivered, Game.orders.size(), Game.matched, Game.run_stars(),
		Game.stars_collected, Game.score, _clock, _bumps, finished, frames / maxf(wall, 0.01)])
	if not _widths.is_empty():
		_widths.sort()
		print("team width in flight: median %.1f%%, 10th to 90th percentile %.1f%% to %.1f%%" % [_widths[_widths.size() / 2],
			_widths[_widths.size() / 10], _widths[_widths.size() * 9 / 10]])
	for i in 30:
		await get_tree().process_frame
	var complete := Game.delivered == Game.orders.size() or not _flags.is_empty()
	if "pause" in _flags:
		print("paused in %s, faults: %d" % [_paused_in.keys(), _pause_faults])
	return finished and complete and _pause_faults == 0


func _drive() -> void:
	match _flight.state:
		FlightPhase.State.FLY, FlightPhase.State.TAKEOFF:
			_steer()
		FlightPhase.State.DROP:
			_axis(JOY_AXIS_LEFT_X, 0.0)
			_axis(JOY_AXIS_LEFT_Y, 0.0)
			_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
			_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
			_deliver()
	for button: int in _held.keys():
		_held[button] -= 1
		if _held[button] == 3:
			_button(button, false)
		elif _held[button] <= 0:
			_held.erase(button)


func _steer() -> void:
	var model := _flight.model
	if _flight._bump_wait > _last_wait and not model.turning_back:
		_bumps += 1
		if "log" in _flags:
			print("bump at %s, state %d, target gap %s" % [model.position, _flight.state,
				_flight.nearest.landing_anchor.global_position - model.position if _flight.nearest else Vector3.ZERO])
	_last_wait = _flight._bump_wait
	if "idle" in _flags or _flight.nearest == null:
		return
	var gap := _flight.nearest.landing_anchor.global_position - model.position
	var flat := Vector2(gap.x, gap.z).length()
	var away := wrapf(FlightModel.yaw_towards(gap) - model.yaw, -PI, PI)
	var climb := atan2(gap.y + clampf(flat * 0.25, 4.0, 14.0), maxf(flat, 4.0)) / FlightModel.MAX_PITCH
	_axis(JOY_AXIS_LEFT_X, clampf(-away * 1.6, -1.0, 1.0))
	_axis(JOY_AXIS_LEFT_Y, -clampf(climb, -1.0, 1.0))
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0 if flat > 90.0 and absf(away) < 0.3 else 0.0)
	var radius := float(Game.tune("land_radius"))
	var slow := 0.0
	if Game.difficulty != Tuning.Level.LITTLE_ELF:
		slow = 0.75 if flat < radius * 2.6 or absf(away) > 1.2 and flat < 50.0 else 0.0
		if flat < radius and gap.length() < radius * 1.2 and model.speed < 10.5:
			_press(JOY_BUTTON_A)
	_axis(JOY_AXIS_TRIGGER_LEFT, slow)


func _deliver() -> void:
	var drop := _flight._drop
	if drop == null or drop.state != ChimneyDrop.State.AIM or drop._clock < 0.6:
		return
	var wanted := drop._house.wanted
	if Game.tune("need_match") and Game.cargo.has(wanted) and drop._chosen != wanted:
		_press(JOY_BUTTON_RIGHT_SHOULDER)
		return
	var offset := drop.session.swing(drop._swing_time + 1.0 / 60.0)
	if "miss" in _flags and not _missed.has(drop._house):
		if absf(offset) > 0.95:
			_missed[drop._house] = true
			_press(JOY_BUTTON_A)
	elif absf(offset) < drop.session.window() * 0.3:
		_press(JOY_BUTTON_A)


func _axis(axis: JoyAxis, value: float) -> void:
	if is_equal_approx(_axes.get(axis, 0.0), value):
		return
	_axes[axis] = value
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _press(button: JoyButton) -> void:
	if not _held.has(button):
		_held[button] = 7
		_button(button, true)


func _button(button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)


## Pauses once in every phase for a second, checks that nothing moved, then resumes with the A button.
func _try_pause() -> void:
	var drop := _flight._drop
	var phase: String = FlightPhase.State.keys()[_flight.state]
	if drop != null:
		phase += "/" + str(ChimneyDrop.State.keys()[drop.state])
	var since := drop._clock if drop != null else _flight._clock
	if _paused_in.has(phase) or since < 0.2 or not _held.is_empty():
		return
	_paused_in[phase] = true
	_button(JOY_BUTTON_START, true)
	await get_tree().process_frame
	_button(JOY_BUTTON_START, false)
	await get_tree().process_frame
	if not get_tree().paused:
		_fault(phase, "did not pause")
		return
	var before := _snapshot()
	for i in 60:
		await get_tree().process_frame
	if _snapshot() != before:
		_fault(phase, "moved while paused: %s to %s" % [before, _snapshot()])
	var delivered := Game.delivered
	var state := _flight.state
	var step := drop.state if drop != null else ChimneyDrop.State.IDLE
	_button(JOY_BUTTON_A, true)
	await get_tree().process_frame
	_button(JOY_BUTTON_A, false)
	for i in 60:
		if not get_tree().paused:
			break
		await get_tree().process_frame
	await get_tree().process_frame
	if get_tree().paused:
		_fault(phase, "did not resume")
	elif Game.delivered != delivered or _flight.state != state or (drop != null and drop.state != step):
		_fault(phase, "the resume press also acted in the game")


func _snapshot() -> Array:
	var drop := _flight._drop
	var values := [_flight.time_left, _flight._clock, _flight.model.position, _flight.rig.body.global_transform,
		_flight.camera.global_transform, _flight.hud._banner.modulate.a, _flight._hazards._clock,
		_flight._dawn._sun.light_energy]
	if drop != null:
		values += [drop._clock, drop._swing_time, drop._gift.global_transform, drop.santa.global_transform,
			drop._hud._message.modulate.a, drop._hud._bottom.modulate.a]
		for light in drop._house.find_children("*", "OmniLight3D", true, false):
			values.append((light as OmniLight3D).light_energy)
		for player in drop.santa.find_children("*", "AnimationPlayer", true, false):
			values.append((player as AnimationPlayer).current_animation_position
				if (player as AnimationPlayer).is_playing() else 0.0)
	return values


func _fault(phase: String, text: String) -> void:
	_pause_faults += 1
	print("PAUSE FAULT in %s: %s" % [phase, text])


func _shoot() -> void:
	if _shots == "":
		return
	var model := _flight.model
	if _flight.state == FlightPhase.State.FLY and Engine.get_process_frames() % 10 == 0:
		_widths.append(_extent(_flight.rig.visible_parts()).x)
	var fresh := ""
	match _flight.state:
		FlightPhase.State.FLY:
			if _clock > 2.0:
				fresh = "01_fly"
			if _taken.has("01_fly") and model.boosting and model.speed > 34.0:
				fresh = "02_boost"
			elif _taken.has("01_fly") and absf(model.bank) > 0.5:
				fresh = "03_bank"
			elif _flight.nearest != null and model.position.distance_to(_flight.nearest.landing_anchor.global_position) < 45.0:
				fresh = "04_near"
			if _taken.has("08_takeoff") and _flight._clock > 1.0:
				fresh = "09_next" if not _taken.has("09_next") else fresh
		FlightPhase.State.LANDING:
			if _flight._clock > _flight._land_seconds * 0.6:
				fresh = "05_landing"
		FlightPhase.State.DROP:
			var drop := _flight._drop
			if drop != null and drop.state == ChimneyDrop.State.AIM and drop._clock > 0.45:
				fresh = "06_aim" if not _taken.has("06_aim") else "06_aim_%d" % Game.delivered
			elif drop != null and drop.state == ChimneyDrop.State.CHEER and drop._clock > 0.5:
				fresh = "07_cheer"
		FlightPhase.State.TAKEOFF:
			if _flight._clock > 1.2:
				fresh = "08_takeoff"
		FlightPhase.State.FINISH:
			if _flight._clock > 2.5:
				fresh = "10_finish"
			if _flight._clock > 4.7:
				fresh = "11_finish_late"
	if fresh == "" or _taken.has(fresh):
		return
	_taken[fresh] = true
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [_shots, fresh])
	if _flight.state == FlightPhase.State.FLY:
		print("%s: team is %s of the screen, speed %.0f" % [fresh, _share(_flight.rig.visible_parts()), model.speed])
	elif fresh == "06_aim":
		var parts: Array[MeshInstance3D] = []
		for mesh in _flight._drop.santa.find_children("*", "MeshInstance3D", true, false):
			parts.append(mesh as MeshInstance3D)
		print("%s: Santa is %s of the screen" % [fresh, _share(parts)])


func _share(parts: Array[MeshInstance3D]) -> String:
	var share := _extent(parts)
	return "%.1f%% wide, %.1f%% high" % [share.x, share.y]


## Percentage of the screen covered, from the projected bounding box corners.
func _extent(parts: Array[MeshInstance3D]) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var low := Vector2.INF
	var high := -Vector2.INF
	for mesh in parts:
		for i in 8:
			var spot := camera.unproject_position(mesh.global_transform * mesh.get_aabb().get_endpoint(i))
			low = low.min(spot)
			high = high.max(spot)
	return (high - low) / get_viewport().get_visible_rect().size * 100.0
