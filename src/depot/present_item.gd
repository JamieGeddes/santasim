class_name PresentItem
extends Node3D
## One present in the yard. Moves itself while flying along an arc or bouncing about loose.

enum State { BELT, PILE, HELD, FLYING, LOOSE, LOADED }

const GRAVITY := 18.0
const REST_SECONDS := 40.0  ## Forgotten presents tidy themselves away after this long.

static var _glow: StandardMaterial3D

var kind := 0
var state := State.LOOSE
var velocity := Vector3.ZERO
var thrown := false  ## Still in the air after Santa threw it.
var throw_distance := 0.0
var station: DepotStation
var slot := -1
var idle_time := 0.0

var _model: Node3D
var _spin := Vector3.ZERO
var _from := Vector3.ZERO
var _target: Callable
var _done: Callable
var _duration := 1.0
var _height := 1.0
var _time := 0.0
var _squash: Tween


static func create(of_kind: int) -> PresentItem:
	var item := PresentItem.new()
	item.kind = of_kind
	item._model = DepotModels.present(of_kind)
	item.add_child(item._model)
	return item


func can_be_taken() -> bool:
	return state == State.PILE or (state == State.LOOSE and position.y < 0.8 and not thrown)


func set_highlight(on: bool) -> void:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.albedo_color = Color(1.0, 0.95, 0.6, 0.35)
		_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for mesh in DepotModels.meshes(_model):
		mesh.material_overlay = _glow if on else null


func hold() -> void:
	state = State.HELD
	thrown = false
	velocity = Vector3.ZERO


## Hops to a moving target. target returns a global Vector3; done runs on arrival.
func fly(target: Callable, seconds: float, height: float, done: Callable) -> void:
	state = State.FLYING
	thrown = false
	_from = global_position
	_target = target
	_done = done
	_duration = seconds
	_height = height
	_time = 0.0
	_spin = Vector3(randf_range(-6, 6), randf_range(-5, 5), randf_range(-6, 6))


func launch(speed: Vector3, by_santa := false) -> void:
	state = State.LOOSE
	thrown = by_santa
	velocity = speed
	idle_time = 0.0
	_spin = Vector3(randf_range(-8, 8), randf_range(-4, 4), randf_range(-8, 8))


func squash() -> void:
	if _squash != null:
		_squash.kill()
	_model.scale = Vector3(1.35, 0.6, 1.35)
	_squash = create_tween()
	_squash.tween_property(_model, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func vanish() -> void:
	state = State.LOADED
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	match state:
		State.FLYING:
			_time = minf(_time + delta / _duration, 1.0)
			var goal: Vector3 = _target.call()
			global_position = _from.lerp(goal, _time) + Vector3.UP * _height * 4.0 * _time * (1.0 - _time)
			_model.rotation = _spin * (1.0 - _time) * 0.6
			if _time >= 1.0:
				_model.rotation = Vector3.ZERO
				_done.call()
		State.LOOSE:
			_move_loose(delta)


func _move_loose(delta: float) -> void:
	if velocity == Vector3.ZERO and position.y <= 0.0:
		idle_time += delta
		if idle_time > REST_SECONDS:
			vanish()
		return
	velocity.y -= GRAVITY * delta
	position += velocity * delta
	_model.rotation += _spin * delta
	if position.y > 0.0:
		return
	position.y = 0.0
	thrown = false
	_model.rotation = Vector3(0, _model.rotation.y, 0)
	squash()
	var inward := DepotLayout.push_out(position)
	if inward != Vector3.ZERO:
		velocity = inward * 3.0 + Vector3.UP * 4.0
	elif velocity.y < -3.0:
		velocity = Vector3(velocity.x * 0.5, -velocity.y * 0.4, velocity.z * 0.5)
		Audio.play("bump", 0.2)
	else:
		velocity = Vector3.ZERO
		_spin = Vector3.ZERO
