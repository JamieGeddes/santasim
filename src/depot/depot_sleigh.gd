class_name DepotSleigh
extends Node3D
## The sleigh and its team. Faces +X in the yard, holds the loaded presents and flies away.

const CATCH_RADIUS := 1.5

var _cargo: Node3D
var _seat: Node3D
var _team: Array[DepotRig] = []
var _count := 0
var _pending := 0
var _body: Node3D
var _marker: Node3D
var _clock := 0.0
var _bounce: Tween
var _flying := false
var _speed := 0.0
var _trail: GPUParticles3D


func _ready() -> void:
	rotation.y = -PI / 2.0
	_body = DepotModels.make("sleigh")
	add_child(_body)
	_cargo = _anchor("Cargo", Vector3(0, 0.9, 0.6))
	_seat = _anchor("Seat", Vector3(0, 0.9, -0.5))
	for i in 5:
		var deer := DepotRig.create("reindeer")
		var row := i / 2
		deer.position = Vector3(0.0 if i == 4 else (0.62 if i % 2 == 0 else -0.62), 0, -3.2 - row * 2.1)
		add_child(deer)
		deer.play("idle")
		_team.append(deer)
	_give_leader_a_red_nose(_team[4])
	_build_reins()
	_build_marker()
	_wall(Vector3(1.7, 2, 3.2), Vector3(0, 1, 0))
	_wall(Vector3(1.9, 2, 6.4), Vector3(0, 1, -5.3))


func catch_point() -> Vector3:
	return _cargo.global_position + Vector3.UP * 0.3


func seat_point() -> Vector3:
	return _seat.global_position


func catches(at: Vector3) -> bool:
	var centre := catch_point()
	return Vector2(at.x - centre.x, at.z - centre.z).length() < CATCH_RADIUS and at.y < centre.y + 0.5 and at.y > 0.4


## Packs an accepted present into the next free place.
func pack(item: PresentItem) -> void:
	var index := _count
	_count += 1
	var place := Vector3((index % 2 - 0.5) * 0.5, 0.2 + float(index / 4) * 0.42, (float((index / 2) % 2) - 0.5) * 0.5 - 0.1)
	item.state = PresentItem.State.LOADED
	item.reparent(_cargo)
	var tween := item.create_tween().set_parallel()
	tween.tween_property(item, "position", place, 0.12)
	tween.tween_property(item, "rotation", Vector3(0, index * 0.7, 0), 0.12)
	tween.tween_property(item, "scale", Vector3.ONE * 0.78, 0.12)
	item.squash()
	thump()


func thump() -> void:
	if _bounce != null:
		_bounce.kill()
	_body.scale = Vector3(1.07, 0.88, 1.07)
	_bounce = create_tween()
	_bounce.tween_property(_body, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func invite() -> void:
	_marker.visible = true


func take_off() -> void:
	_marker.visible = false
	_flying = true
	_trail.emitting = true
	for deer in _team:
		deer.play("gallop", 1.5)


func _physics_process(delta: float) -> void:
	_clock += delta
	if _marker.visible:
		_marker.position.y = seat_local().y + 1.5 + sin(_clock * 4.0) * 0.18
		_marker.rotation.y = _clock * 2.0
	if _flying:
		_speed = move_toward(_speed, 17.0, 7.5 * delta)
		var climb := clampf((_speed - 6.0) / 11.0, 0.0, 1.0)
		rotation.x = lerpf(rotation.x, climb * 0.42, 1.0 - exp(-3.0 * delta))
		position += -global_basis.z * _speed * delta


func seat_local() -> Vector3:
	return to_local(_seat.global_position)


func _anchor(id: String, fallback: Vector3) -> Node3D:
	var found := _body.find_child(id, true, false) as Node3D
	if found != null:
		return found
	var made := Marker3D.new()
	made.position = fallback
	_body.add_child(made)
	return made


func _give_leader_a_red_nose(leader: DepotRig) -> void:
	var glow := DepotModels.material(Color("ff2a20"), 4.0)
	for mesh in DepotModels.meshes(leader):
		if mesh.name.begins_with("Nose") or mesh.get_parent().name.begins_with("Nose"):
			mesh.material_override = glow


func _build_reins() -> void:
	var leather := DepotModels.material(Color("c8322b"))
	for x in [-0.32, 0.32]:
		DepotModels.part(self, DepotModels.box(Vector3(0.04, 0.05, 6.4)), leather, Vector3(x, 1.0, -4.6))
	_trail = DepotEffects.snow_puffs()
	_trail.amount = 90
	_trail.lifetime = 1.2
	_trail.position = Vector3(0, 0.2, 1.4)
	add_child(_trail)


func _build_marker() -> void:
	_marker = Node3D.new()
	var gold := DepotModels.material(Color("ffd23f"), 1.8)
	DepotModels.part(_marker, DepotModels.cone(0.02, 0.34, 0.55), gold)
	DepotModels.part(_marker, DepotModels.cone(0.13, 0.13, 0.45), gold, Vector3.UP * 0.48)
	add_child(_marker)
	_marker.position = seat_local() + Vector3.UP * 1.5
	_marker.visible = false


func _wall(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var hull := BoxShape3D.new()
	hull.size = size
	shape.shape = hull
	shape.position = at
	body.add_child(shape)
	add_child(body)
