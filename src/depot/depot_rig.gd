class_name DepotRig
extends Node3D
## A character model with animation by name. Bobs gently when the model has no animations.

var model: Node3D
var _player: AnimationPlayer
var _carry: BoneAttachment3D
var _current := ""
var _clock := 0.0


static func create(id: String) -> DepotRig:
	var rig := DepotRig.new()
	rig.model = DepotModels.make(id)
	rig.add_child(rig.model)
	var players := rig.model.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		rig._player = players[0]
	rig._clock = randf() * TAU
	for skeleton: Skeleton3D in rig.model.find_children("*", "Skeleton3D", true, false):
		if skeleton.find_bone("Carry") >= 0:
			rig._carry = BoneAttachment3D.new()
			rig._carry.bone_name = "Carry"
			skeleton.add_child(rig._carry)
	return rig


## Base centre of a held present, following the animated hands. fallback is in this rig's space.
func carry_point(fallback: Vector3) -> Vector3:
	return _carry.global_position if _carry != null else to_global(fallback)


## Starts partway into the throw so the arms swing as the present leaves.
func play_throw() -> void:
	play("throw", 1.4)
	if _player != null and _player.current_animation == "throw":
		_player.seek(0.28)


func play(id: String, speed := 1.0) -> void:
	if _player == null:
		_current = id
		return
	if not _player.has_animation(id):
		id = "idle"
	if not _player.has_animation(id):
		return
	if _current != id:
		_current = id
		if id != "throw":
			_player.get_animation(id).loop_mode = Animation.LOOP_LINEAR
		_player.play(id, 0.15)
		if id != "throw":
			_player.seek(randf() * _player.get_animation(id).length)
	_player.speed_scale = speed


func _process(delta: float) -> void:
	if _player != null:
		return
	_clock += delta * (12.0 if _current in ["run", "walk", "carry_walk", "gallop", "cheer"] else 3.0)
	var bounce := 0.12 if _current in ["run", "walk", "carry_walk", "gallop"] else 0.02
	model.position.y = absf(sin(_clock)) * (0.4 if _current == "cheer" else bounce)
	model.rotation.z = sin(_clock) * bounce * 0.5
