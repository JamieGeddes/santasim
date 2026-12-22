class_name FlightModel
extends RefCounted
## Arcade sleigh flight, free of nodes so it can be tested. Constant forward motion, no stalls, no crashes.

const CRUISE := 20.0
const BOOST := 38.0
const HOVER := 2.0
const ACCELERATION := 13.0
const BRAKING := 17.0
const MAX_PITCH := deg_to_rad(38.0)
const MAX_BANK := deg_to_rad(42.0)
const TURN_RATE := deg_to_rad(72.0)
const SLOW_TURN_RATE := deg_to_rad(100.0)
const CLIMB_FLOOR := 9.0  ## Climbing works as if at least this fast, so a hovering sleigh can still rise or sink.
const BOOST_DRAIN := 0.24
const BOOST_REFILL := 0.05
const EDGE_START := 0.86  ## Share of the radius where the turn-back begins.
const EDGE_LIMIT := 1.12
const HEIGHT_MARGIN := 14.0

var position := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var bank := 0.0
var yaw_rate := 0.0
var speed := CRUISE
var boost_meter := 0.6
var boosting := false
var turning_back := false
var drift := Vector3.ZERO  ## Outside push, such as wind.
var knock := Vector3.ZERO  ## Bounce velocity, which fades quickly.

var centre := Vector3.ZERO
var radius := 260.0
var floor_height := 4.0
var ceiling := 110.0


func place(at: Transform3D, start_speed: float) -> void:
	position = at.origin
	yaw = yaw_towards(-at.basis.z)
	pitch = 0.0
	bank = 0.0
	yaw_rate = 0.0
	speed = start_speed
	knock = Vector3.ZERO


## stick.x steers right, stick.y climbs. Both are -1..1.
func step(delta: float, stick: Vector2, boost: bool, brake: float) -> void:
	stick = stick.limit_length(1.0)
	boosting = boost and boost_meter > 0.0 and brake < 0.1
	boost_meter = clampf(boost_meter + (-BOOST_DRAIN if boosting else BOOST_REFILL) * delta, 0.0, 1.0)

	var goal := BOOST if boosting else lerpf(CRUISE, HOVER, clampf(brake, 0.0, 1.0))
	speed = move_toward(speed, goal, (ACCELERATION if goal > speed else BRAKING) * delta)

	var steer := _steer_inside(stick.x)
	var turn := lerpf(SLOW_TURN_RATE, TURN_RATE, clampf(speed / CRUISE, 0.0, 1.0))
	yaw_rate = lerpf(yaw_rate, -steer * turn, smoothing(5.0, delta))
	yaw = wrapf(yaw + yaw_rate * delta, -PI, PI)
	bank = lerpf(bank, -steer * MAX_BANK, smoothing(4.0, delta))
	pitch = lerpf(pitch, _limit_climb(stick.y) * MAX_PITCH, smoothing(3.6, delta))

	position += (velocity() + drift + knock) * delta
	knock = knock.lerp(Vector3.ZERO, smoothing(3.0, delta))
	_contain()


func velocity() -> Vector3:
	var level := Vector3(-sin(yaw), 0.0, -cos(yaw))
	return level * speed * cos(pitch) + Vector3.UP * maxf(speed, CLIMB_FLOOR) * sin(pitch)


func basis() -> Basis:
	return Basis.from_euler(Vector3(pitch, yaw, bank))


func add_boost(amount: float) -> void:
	boost_meter = clampf(boost_meter + amount, 0.0, 1.0)


## A soft comic bounce: pushed off the surface, slowed, and nudged to face along it.
func bounce(normal: Vector3) -> void:
	var into := minf(velocity().dot(normal), 0.0)
	knock = normal * clampf(-into * 0.9 + 5.0, 6.0, 18.0)
	speed = maxf(speed * 0.45, HOVER)
	var flat := Vector3(normal.x, 0.0, normal.z)
	if flat.length() > 0.4:
		var along := velocity().slide(flat.normalized()) + flat.normalized() * 4.0
		yaw = lerp_angle(yaw, yaw_towards(along), 0.6)
	pitch = maxf(pitch, 0.0) + 0.12


static func yaw_towards(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)


static func smoothing(rate: float, delta: float) -> float:
	return 1.0 - exp(-rate * delta)


## Near the edge the sleigh gently takes over and turns for home.
func _steer_inside(steer: float) -> float:
	var out := position - centre
	out.y = 0.0
	var depth := clampf(inverse_lerp(radius * EDGE_START, radius, out.length()), 0.0, 1.0)
	turning_back = false
	if depth <= 0.0:
		return steer
	var error := wrapf(yaw_towards(-out) - yaw, -PI, PI)
	if absf(error) < deg_to_rad(65.0):
		return steer
	turning_back = depth > 0.3
	return lerpf(steer, -signf(error), depth)


func _limit_climb(climb: float) -> float:
	var room_up := clampf((ceiling - position.y) / HEIGHT_MARGIN, -1.0, 1.0)
	var room_down := clampf((position.y - floor_height) / HEIGHT_MARGIN, -1.0, 1.0)
	return clampf(climb, -room_down, maxf(room_up, -room_down))


func _contain() -> void:
	var flat := Vector3(position.x - centre.x, 0.0, position.z - centre.z).limit_length(radius * EDGE_LIMIT)
	position.x = centre.x + flat.x
	position.z = centre.z + flat.z
	position.y = clampf(position.y, floor_height, maxf(ceiling, floor_height))
