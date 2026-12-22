class_name ChimneyDrop
extends Node3D
## Santa beside the chimney: pick a present, time the swing, drop it in. Rules live in DropSession.

signal finished(house: DeliveryHouse)

enum State { IDLE, ARRIVE, AIM, FALL, BOUNCE, CHEER, LEAVE }

const SANTA_HEIGHT := 1.75
const SCREEN_SHARE := 0.085  ## Santa's share of the screen height.
const VIEW_FOV := 42.0
const VIEW_TILT := deg_to_rad(24.0)
const REACH := 2.3  ## Metres the present swings to each side.
const HANG := 2.7  ## Metres above the chimney opening.
const GIFT_SCALE := 1.5
const ARRIVE_SECONDS := 1.3
const FALL_SECONDS := 0.42
const BOUNCE_SECONDS := 1.0
const CHEER_SECONDS := 2.6
const LEAVE_SECONDS := 0.7

var state := State.IDLE
var session: DropSession
var camera: Camera3D
var santa: Node3D
## Set by flight for a seamless hand-over. Optional when the scene runs by itself.
var santa_start := Transform3D.IDENTITY
var start_view := Transform3D.IDENTITY
var start_fov := 58.0

var _house: DeliveryHouse
var _hud: DropHud
var _clock := 0.0
var _swing_time := 0.0
var _chosen := -1
var _gift: Node3D
var _ring: MeshInstance3D
var _top := Vector3.ZERO
var _right := Vector3.RIGHT
var _stand := Transform3D.IDENTITY
var _view := Transform3D.IDENTITY
var _drop_offset := 0.0
var _resumed := 0
var _result := DropSession.Result.MISS


func begin(house: DeliveryHouse) -> void:
	_house = house
	_top = house.chimney_top.global_position
	session = DropSession.new(house.wanted)
	if santa_start == Transform3D.IDENTITY:
		santa_start = house.landing_anchor.global_transform
	_plan_view()
	camera = Camera3D.new()
	camera.far = 1500.0
	add_child(camera)
	camera.global_transform = _view if start_view == Transform3D.IDENTITY else start_view
	camera.fov = start_fov
	camera.make_current()
	santa = FlightModels.make("santa")
	add_child(santa)
	santa.global_transform = santa_start
	FlightModels.play(santa, "run", 1.4)
	_make_ring()
	_hud = DropHud.new()
	add_child(_hud)
	_hud.show_wish(house.wanted)
	_choose_first()
	_gift.hide()
	_enter(State.ARRIVE)


## The press that closes the pause menu must not also drop the present.
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_resumed = Engine.get_process_frames()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_clock += delta
	match state:
		State.ARRIVE:
			_arrive()
		State.AIM:
			_aim(delta)
		State.FALL:
			_fall()
		State.BOUNCE:
			_bounce(delta)
		State.CHEER:
			if _clock >= CHEER_SECONDS or (_clock > 0.9 and Input.is_action_just_pressed("primary")):
				FlightModels.play(santa, "run", 1.4)
				_enter(State.LEAVE)
		State.LEAVE:
			_leave()


func _arrive() -> void:
	var t := smoothstep(0.0, ARRIVE_SECONDS, _clock)
	var origin := santa_start if start_view != Transform3D.IDENTITY else _stand
	_hop(origin, _stand, clampf(_clock / (ARRIVE_SECONDS * 0.8), 0.0, 1.0))
	if start_view != Transform3D.IDENTITY:
		camera.global_transform = start_view.interpolate_with(_view, t)
	camera.fov = lerpf(start_fov, VIEW_FOV, t)
	if _clock >= ARRIVE_SECONDS:
		FlightModels.play(santa, "carry_idle")
		Burst.puff(self, _stand.origin, Color("f2f6ff"), 10, 2.0)
		_swing_time = randf() * 3.0
		_gift.show()
		_hud.set_aiming(true)
		_enter(State.AIM)


func _aim(delta: float) -> void:
	_swing_time += delta
	var offset := session.swing(_swing_time)
	_hang_gift(offset)
	_hud.update_bar(offset, session.window(), delta)
	(_ring.material_override as StandardMaterial3D).emission_energy_multiplier = \
		3.5 if absf(offset) <= session.window() else 1.0
	if Input.is_action_just_pressed("cycle_prev"):
		_cycle(-1)
	elif Input.is_action_just_pressed("cycle_next"):
		_cycle(1)
	elif Input.is_action_just_pressed("primary") and Engine.get_process_frames() > _resumed + 2:
		_release(offset)


func _release(offset: float) -> void:
	_result = session.try_drop(_chosen, offset)
	if _result == DropSession.Result.CLOSED:
		return
	if _result == DropSession.Result.WRONG_KIND:
		_hud.say("They wished for: %s" % Presents.NAMES[_house.wanted], HudKit.CREAM, 1.2)
		Audio.play("ui_back")
		Game.rumble(0.3, 0.0, 0.12)
		return
	_drop_offset = offset
	_hud.flash()
	Audio.play("throw")
	FlightModels.play(santa, "throw", 1.3, false)
	_enter(State.FALL)


func _fall() -> void:
	var t := clampf(_clock / FALL_SECONDS, 0.0, 1.0)
	var hit := _result != DropSession.Result.MISS
	# A good drop is drawn gently to the opening, however wide the window is.
	var side := _drop_offset * REACH * (1.0 - t if hit else 1.0)
	var depth := HANG + 1.0 if hit else HANG - 0.1
	_gift.global_position = _top + _right * side + Vector3.UP * (HANG - depth * t * t)
	_gift.rotation.z = t * (0.3 if hit else 1.2)
	if t < 1.0:
		return
	if hit:
		_succeed()
	else:
		_hud.say("Boing!", Color("ffb05c"), 0.6)
		Audio.play("drop_miss")
		Game.rumble(0.5, 0.3, 0.2)
		Burst.puff(self, _gift.global_position, Color("f2f6ff"), 14, 3.5)
		FlightModels.play(santa, "idle")
		_enter(State.BOUNCE)


## Two silly bounces, then the present hops back to Santa for another go.
func _bounce(delta: float) -> void:
	var t := clampf(_clock / BOUNCE_SECONDS, 0.0, 1.0)
	var start := _top + _right * _drop_offset * REACH + Vector3.UP * 0.1
	var home := _top + Vector3.UP * HANG
	var place := start.lerp(home, smoothstep(0.35, 1.0, t))
	place += _right * signf(_drop_offset) * sin(PI * t) * 1.6
	place.y += absf(sin(t * TAU)) * 1.7 * (1.0 - t * 0.5)
	_gift.global_position = place
	_gift.rotation += Vector3(7, 4, 9) * delta * (1.0 - t)
	var squeeze := 1.0 + 0.25 * sin(t * 40.0) * (1.0 - t)
	_gift.scale = Vector3(squeeze, 2.0 - squeeze, squeeze) * GIFT_SCALE
	if t >= 1.0:
		_gift.rotation = Vector3.ZERO
		_gift.scale = Vector3.ONE * GIFT_SCALE
		_swing_time = 0.0 if _drop_offset < 0.0 else PI / (DropSession.SWING_RATE * float(Game.tune("drop_speed")))
		FlightModels.play(santa, "carry_idle")
		_enter(State.AIM)


func _succeed() -> void:
	var perfect := _result == DropSession.Result.PERFECT
	_gift.hide()
	_ring.hide()
	_hud.set_aiming(false)
	_hud.say("Perfect! Ho ho ho!" if perfect else "Ho ho ho!", HudKit.GOLD, 1.5)
	Audio.play("drop_perfect" if perfect else "drop_good")
	Audio.play("hohoho")
	Game.rumble(0.4, 0.7, 0.35)
	Burst.confetti(self, _top + Vector3.UP * 0.4)
	Burst.sparkle(self, _top + Vector3.UP * 0.6, Color("ffcf6a"), 36 if perfect else 18, 9.0 if perfect else 6.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffbe62")
	glow.omni_range = 11.0
	glow.light_energy = 0.0
	_house.add_child(glow)
	glow.global_position = _top + Vector3.UP * 1.2
	var tween := glow.create_tween()
	tween.tween_property(glow, "light_energy", 3.2, 0.25)
	tween.tween_property(glow, "light_energy", 1.2, 1.8)
	FlightModels.play(santa, "cheer")
	_house.complete()
	_enter(State.CHEER)


func _leave() -> void:
	var t := clampf(_clock / LEAVE_SECONDS, 0.0, 1.0)
	_hop(_stand, santa_start, t)
	if t >= 1.0:
		santa.hide()
		_enter(State.IDLE)
		finished.emit(_house)


func _hop(from: Transform3D, to: Transform3D, t: float) -> void:
	var place := from.interpolate_with(to, t)
	place.origin.y += sin(PI * t) * 1.6
	var way := to.origin - from.origin
	way.y = 0.0
	if t < 1.0 and way.length() > 0.5:
		place.basis = Basis.looking_at(way.normalized(), Vector3.UP)
	santa.global_transform = place


func _hang_gift(offset: float) -> void:
	_gift.global_position = _top + _right * offset * REACH + Vector3.UP * (HANG + offset * offset * 0.35)
	_gift.rotation = Vector3(0, _swing_time * 0.8, offset * 0.35)


## Distinct kinds on board, in a fixed order.
func _kinds() -> Array[int]:
	var kinds: Array[int] = []
	for kind in Presents.Kind.size():
		if Game.cargo.has(kind):
			kinds.append(kind)
	return kinds


func _choose_first() -> void:
	var kinds := _kinds()
	if kinds.is_empty():  # Only when this scene runs by itself.
		Game.add_cargo(_house.wanted)
		kinds = _kinds()
	var ready_made: bool = kinds.has(_house.wanted) and not Game.tune("need_match")
	_choose(_house.wanted if ready_made else kinds[0])


func _cycle(step: int) -> void:
	var kinds := _kinds()
	if kinds.size() < 2:
		return
	_choose(kinds[posmod(kinds.find(_chosen) + step, kinds.size())])
	Audio.play("ui_move")


func _choose(kind: int) -> void:
	_chosen = kind
	if _gift != null:
		_gift.queue_free()
	_gift = FlightModels.present(kind)
	_gift.scale = Vector3.ONE * GIFT_SCALE
	add_child(_gift)
	_hang_gift(session.swing(_swing_time))
	_hud.show_choices(_kinds(), kind)


func _make_ring() -> void:
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.86
	_ring.mesh = torus
	_ring.material_override = FlightModels.matte(HudKit.GOLD, 1.0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_ring.global_position = _top + Vector3.UP * 0.12


## Picks the clearest of several view directions, then stands Santa beside the chimney as seen from it.
func _plan_view() -> void:
	var distance := SANTA_HEIGHT / (2.0 * SCREEN_SHARE * tan(deg_to_rad(VIEW_FOV) * 0.5))
	var parked := _house.landing_anchor.global_position
	var across := parked - _top
	across.y = 0.0
	across = across.normalized() if across.length() > 0.5 else Vector3.RIGHT
	var focus := _top + across * 1.5 + Vector3.UP * 0.4
	var best := -INF
	for i in 16:
		var yaw := i * TAU / 16.0
		var way := Basis(Vector3.UP, yaw) * Vector3(0, sin(VIEW_TILT), cos(VIEW_TILT))
		var flat := Vector3(way.x, 0, way.z).normalized()
		# Side-on to the sleigh reads best; a view near the arriving camera avoids a big swing.
		var score := -absf(flat.dot(across)) * 1.5
		if start_view != Transform3D.IDENTITY:
			score += flat.dot(start_view.basis.z) * 0.8
		score += 6.0 * _open_share(focus, way * distance)
		if score > best:
			best = score
			_view = Transform3D(Basis.looking_at(-way, Vector3.UP), focus + way * distance)
	_right = _view.basis.x
	var side := signf(across.dot(_right))
	var spot := _top + _right * (side if side != 0.0 else 1.0) * 1.75
	spot.y = _roof_height(spot)
	var facing := Basis.looking_at((_view.basis.z * 0.8 + (_top - spot).normalized()) * Vector3(1, 0, 1), Vector3.UP)
	_stand = Transform3D(facing, spot)


func _open_share(from: Vector3, offset: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.2, from + offset * 1.06, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return 1.0 if hit.is_empty() else from.distance_to(hit["position"]) / offset.length() * 0.8


func _roof_height(spot: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 3.0, spot + Vector3.DOWN * 5.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector3).y if hit else _house.landing_anchor.global_position.y


func _enter(next: State) -> void:
	state = next
	_clock = 0.0
