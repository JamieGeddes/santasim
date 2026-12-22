class_name DepotSanta
extends CharacterBody3D
## Santa on foot: runs, slides on ice, carries a wobbling tower of presents and takes tumbles.

const SPEED := 6.2
const GRIP := 30.0  ## Acceleration on snow.
const GLIDE := 15.0  ## Braking on snow: low enough to slide a little.
const ICE_GRIP := 5.0
const ICE_GLIDE := 1.0
const STEP := 0.52  ## Height of one present in the tower.

var tower: Array[PresentItem] = []
var on_ice := false
var can_move := true
var camera_yaw := 0.0
var rig: DepotRig
var stun := 0.0
var _sway := Vector2.ZERO
var _sway_speed := Vector2.ZERO
var _clock := 0.0
var _throwing := 0.0
var _puffs: GPUParticles3D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.88
	add_child(shape)
	rig = DepotRig.create("santa")
	add_child(rig)
	rig.play("idle")
	_puffs = DepotEffects.snow_puffs()
	_puffs.name = "Puffs"
	add_child(_puffs)


func facing() -> Vector3:
	return -rig.global_basis.z.normalized()


func flat_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


## World position of a level in the tower, wobble included.
func tower_point(level: int) -> Vector3:
	var lean := _sway * pow(level + 0.6, 1.6) * 0.16
	var hands := rig.carry_point(Vector3(0, 0.86, -0.55))
	return hands + Vector3.UP * level * STEP + Vector3(lean.x, 0, lean.y)


func add_to_tower(item: PresentItem) -> void:
	tower.append(item)
	var level := tower.size() - 1
	item.fly(tower_point.bind(level), 0.22, 0.5, func() -> void:
		item.hold()
		item.squash()
		_sway_speed += Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5)))


func throw_pose() -> void:
	_throwing = 0.45
	rig.play_throw()


## Slapstick fall. The caller decides what happens to the presents.
func tumble(push: Vector3) -> void:
	stun = 1.15
	velocity = push
	var tween := create_tween()
	tween.tween_property(rig, "rotation:x", 1.45, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(rig, "position:y", 0.3, 0.22)
	tween.parallel().tween_property(rig, "rotation:y", rig.rotation.y + TAU, 0.6).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.15)
	tween.tween_property(rig, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(rig, "position:y", 0.0, 0.3)


func _physics_process(delta: float) -> void:
	_clock += delta
	_throwing = maxf(_throwing - delta, 0.0)
	stun = maxf(stun - delta, 0.0)
	if not can_move:
		return
	var before := velocity
	var stick := Controls.move_vector() if stun <= 0.0 else Vector2.ZERO
	var wish := Basis(Vector3.UP, camera_yaw) * Vector3(stick.x, 0, stick.y) * SPEED * (1.0 - 0.04 * tower.size())
	var rate := GRIP if stick != Vector2.ZERO else GLIDE
	if on_ice:
		rate = ICE_GRIP if stick != Vector2.ZERO else ICE_GLIDE
	velocity = velocity.move_toward(wish, rate * delta)
	velocity.y = 0.0
	move_and_slide()
	position.y = 0.0
	if stun <= 0.0 and wish.length() > 0.3:
		rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-wish.x, -wish.z), 1.0 - exp(-14.0 * delta))
	_animate(stick)
	_wobble((velocity - before) / delta, delta)


func _animate(stick: Vector2) -> void:
	_puffs.emitting = flat_speed() > 3.0
	if _throwing > 0.0 or stun > 0.0:
		return
	var moving := stick.length() > 0.1 and flat_speed() > 0.4
	if tower.is_empty():
		var pace := flat_speed()
		rig.play(("run" if pace > 3.2 else "walk") if moving else "idle", clampf(pace / 5.0, 0.7, 1.4) if moving else 1.0)
	else:
		rig.play("carry_walk" if moving else "carry_idle", clampf(flat_speed() / 2.6, 0.7, 2.0) if moving else 1.0)


func _wobble(push: Vector3, delta: float) -> void:
	var drive := Vector2(push.x, push.z).limit_length(40.0) * -0.55
	_sway_speed += (drive - _sway * 90.0 - _sway_speed * 5.0) * delta
	_sway = (_sway + _sway_speed * delta).limit_length(0.9)
	for level in tower.size():
		var item := tower[level]
		if item.state != PresentItem.State.HELD:
			continue
		item.global_position = tower_point(level)
		item.rotation = Vector3(_sway.y * 0.35 * level, rig.rotation.y + sin(_clock * 1.3 + level * 2.0) * 0.1, -_sway.x * 0.35 * level)
