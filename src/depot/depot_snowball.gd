class_name DepotSnowball
extends Node3D
## A runaway snowball that rolls across the yard after a clear warning, and bursts on contact.

signal hit_santa(ball: DepotSnowball)

const RADIUS := 0.72
const WARNING := 1.4

var santa: DepotSanta
var speed := 6.0
var side := 1.0  ## 1 rolls right, -1 rolls left.
var _wait := WARNING
var _ball: MeshInstance3D
var _track: MeshInstance3D


func _ready() -> void:
	position.x = -side * (DepotLayout.HALF_WIDTH + 5.0)
	_ball = DepotModels.part(self, DepotModels.ball(RADIUS), DepotModels.material(Color("f4f8ff")), Vector3.UP * RADIUS)
	for i in 7:  # Lumps make the roll readable.
		var bump := Vector3(sin(i * 2.4), cos(i * 1.7), sin(i * 4.1)).normalized() * RADIUS * 0.86
		DepotModels.part(_ball, DepotModels.ball(0.2), DepotModels.material(Color("cfdcf7")), bump)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.36, 0.25, 0.85)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_track = MeshInstance3D.new()
	add_child(_track)
	_track.top_level = true
	for i in 9:  # Chevrons point the way it will roll.
		for tilt in [-1.0, 1.0]:
			var at := Vector3((i - 4) * 2.8, 0.04, tilt * 0.27)
			DepotModels.part(_track, DepotModels.box(Vector3(0.95, 0.02, 0.22)), glow, at, Vector3(0, tilt * side * 0.7, 0))
	_track.global_position = Vector3(0, 0, position.z)
	Audio.play("honk")


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		_track.visible = fmod(_wait, 0.35) > 0.12
		return
	_track.visible = false
	position.x += side * speed * delta
	_ball.rotate_z(-side * speed / RADIUS * delta)
	_ball.position.y = RADIUS + absf(sin(position.x * 0.9)) * 0.16
	if santa != null and santa.can_move and santa.stun <= 0.0 \
			and Vector2(santa.position.x - position.x, santa.position.z - position.z).length() < RADIUS + 0.4:
		hit_santa.emit(self)
		burst()
	elif absf(position.x) > DepotLayout.HALF_WIDTH + 5.5:
		burst()


func burst() -> void:
	DepotEffects.burst(get_parent_node_3d(), global_position + Vector3.UP * RADIUS, Color("f4f8ff"), 60, 6.0)
	queue_free()
