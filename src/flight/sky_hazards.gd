class_name SkyHazards
extends Node3D
## Honking geese and grumpy clouds. Low levels are polite scenery; high levels get in the way.

signal goose_bumped(at: Vector3)
signal honked(at: Vector3)
signal cloud_changed(inside: bool)
signal cloud_flashed

const GEESE := 5
const POLITE_BELOW := 0.5

class Flock:
	var centre: Vector3
	var radius: float
	var angle: float
	var speed: float
	var height: float
	var scare := 0.0
	var quiet := 0.0
	var birds: Array[Node3D] = []
	var tumble: Array[float] = []

class Cloud:
	var node: Node3D
	var home: Vector3
	var size: float
	var light: OmniLight3D

var level := 0.0
var _flocks: Array[Flock] = []
var _clouds: Array[Cloud] = []
var _clock := 0.0
var _inside: Cloud
var _next_flash := 0.0


func build(hazards: float, world: RegionWorld, targets: Array[DeliveryHouse]) -> void:
	level = hazards
	for i in roundi(hazards * 6.0):
		_flocks.append(_make_flock(world, i))
	for i in roundi(hazards * 8.0):
		_clouds.append(_make_cloud(world, targets))


func update(sleigh: Vector3, heading: Vector3, delta: float) -> void:
	_clock += delta
	for flock in _flocks:
		_fly(flock, sleigh, heading, delta)
	var now: Cloud = null
	for cloud in _clouds:
		cloud.node.position = cloud.home + Vector3(sin(_clock * 0.12 + cloud.size) * 9.0, 0, 0)
		cloud.light.light_energy = move_toward(cloud.light.light_energy, 0.0, delta * 22.0)
		var gap := (sleigh - cloud.node.global_position) / Vector3(1.5, 0.75, 1.1)
		if gap.length() < cloud.size:
			now = cloud
	if now != _inside:
		_inside = now
		_next_flash = 0.35
		cloud_changed.emit(now != null)
	if _inside != null and level >= POLITE_BELOW:
		_next_flash -= delta
		if _next_flash <= 0.0:
			_next_flash = randf_range(0.8, 1.6)
			_inside.light.light_energy = 9.0
			cloud_flashed.emit()


func _fly(flock: Flock, sleigh: Vector3, heading: Vector3, delta: float) -> void:
	flock.angle += flock.speed / flock.radius * delta
	flock.quiet -= delta
	var at := flock.centre + Vector3(cos(flock.angle), 0, sin(flock.angle)) * flock.radius
	at.y = flock.height
	var gap := sleigh.distance_to(at)
	if gap < 38.0:
		if flock.quiet <= 0.0:
			flock.quiet = randf_range(2.0, 3.5)
			honked.emit(at)
		if level < POLITE_BELOW:
			flock.scare = move_toward(flock.scare, 1.0, delta * 1.6)
		else:
			# Curious geese drift into the sleigh's path.
			var ahead := sleigh + heading * 14.0
			flock.height = move_toward(flock.height, ahead.y, 4.0 * level * delta)
	else:
		flock.scare = move_toward(flock.scare, 0.0, delta * 0.4)
	var along := Vector3(-sin(flock.angle), 0, cos(flock.angle))
	var side := along.cross(Vector3.UP)
	for i in flock.birds.size():
		var bird := flock.birds[i]
		var rank := ceilf(i / 2.0)
		var wing := 0.0 if i == 0 else (1.0 if i % 2 == 0 else -1.0)
		var spread := 1.0 + flock.scare * 4.0
		var place := at - along * rank * 2.2 + side * wing * rank * 2.0 * spread
		place.y += flock.scare * (4.0 + rank * 3.0) + sin(_clock * 3.0 + i) * 0.4
		flock.tumble[i] = maxf(flock.tumble[i] - delta, 0.0)
		var spin := flock.tumble[i]
		place += Vector3.UP * sin(minf(spin, 1.0) * PI) * -3.0
		bird.global_transform = Transform3D(Basis.looking_at(along, Vector3.UP)
			* Basis.from_euler(Vector3(spin * 9.0, 0, spin * 7.0)) * Basis.from_scale(Vector3.ONE * 1.5), place)
		_flap(bird, i)
		if spin <= 0.0 and place.distance_to(sleigh + Vector3.UP) < 2.6:
			flock.tumble[i] = 1.6
			goose_bumped.emit(place)


func _flap(bird: Node3D, index: int) -> void:
	for wing in bird.get_meta("wings") as Array:
		var node := wing[0] as Node3D
		node.rotation.z = (wing[1] as float) + sin(_clock * 11.0 + index) * 0.6 * signf(node.position.x + 0.0001)


func _make_flock(world: RegionWorld, index: int) -> Flock:
	var flock := Flock.new()
	var angle := index * 2.4 + randf()
	var out := world.flight_radius * randf_range(0.2, 0.55)
	flock.centre = world.global_position + Vector3(cos(angle), 0, sin(angle)) * out
	flock.radius = randf_range(30.0, 60.0)
	flock.angle = randf() * TAU
	flock.speed = randf_range(6.0, 10.0)
	flock.height = world.global_position.y + randf_range(24.0, 46.0)
	for i in GEESE:
		var bird := FlightModels.make("goose")
		add_child(bird)
		FlightModels.play(bird, "fly")
		var wings := []
		for node in bird.find_children("*Wing*", "Node3D", true, false):
			wings.append([node, (node as Node3D).rotation.z])
		bird.set_meta("wings", wings)
		flock.birds.append(bird)
		flock.tumble.append(0.0)
	return flock


func _make_cloud(world: RegionWorld, targets: Array[DeliveryHouse]) -> Cloud:
	var cloud := Cloud.new()
	cloud.size = randf_range(6.0, 9.0)
	for attempt in 12:
		var angle := randf() * TAU
		var out := world.flight_radius * sqrt(randf_range(0.04, 0.7))
		cloud.home = world.global_position + Vector3(cos(angle) * out, randf_range(32.0, 52.0), sin(angle) * out)
		var clear := true
		for house in targets:
			var gap := house.global_position - cloud.home
			clear = clear and Vector2(gap.x, gap.z).length() > 30.0
		if clear:
			break
	cloud.node = Node3D.new()
	add_child(cloud.node)
	var stormy := level >= POLITE_BELOW
	var paint := FlightModels.matte(Color("59628a") if stormy else Color("c6d2ee"))
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	paint.distance_fade_min_distance = 3.0
	paint.distance_fade_max_distance = 16.0
	paint.rim_enabled = true
	paint.emission_enabled = true
	paint.emission = paint.albedo_color.darkened(0.5)
	for i in 9:
		var puff := MeshInstance3D.new()
		puff.mesh = FlightModels.ball(cloud.size * randf_range(0.4, 0.65))
		puff.material_override = paint
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.position = Vector3(remap(i, 0, 8, -1.0, 1.0), randf_range(-0.12, 0.3), randf_range(-0.4, 0.4)) * cloud.size
		cloud.node.add_child(puff)
	cloud.light = OmniLight3D.new()
	cloud.light.light_color = Color("cfe0ff")
	cloud.light.light_energy = 0.0
	cloud.light.omni_range = 40.0
	cloud.node.add_child(cloud.light)
	return cloud
