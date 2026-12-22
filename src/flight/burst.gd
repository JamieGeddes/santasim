class_name Burst
extends RefCounted
## One-shot particle bursts that tidy themselves away: snow puffs, sparkles, confetti, feathers.


static func sparkle(parent: Node, at: Vector3, colour := Color("ffd75e"), count := 24, power := 5.0) -> void:
	_emit(parent, at, count, power, 0.9, Vector3(0, -3, 0), [colour], 0.45, FlightModels.dot_material())


static func puff(parent: Node, at: Vector3, colour := Color("f2f6ff"), count := 26, power := 4.5) -> void:
	_emit(parent, at, count, power, 1.0, Vector3(0, -2, 0), [colour], 0.9, FlightModels.dot_material(false))


static func confetti(parent: Node, at: Vector3) -> void:
	var paper := StandardMaterial3D.new()
	paper.vertex_color_use_as_albedo = true
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_emit(parent, at, 130, 9.0, 2.6, Vector3(0, -6, 0), Presents.COLOURS + [Color("fff4d6")], 0.24, paper, 50.0)


static func _emit(parent: Node, at: Vector3, count: int, power: float, life: float, gravity: Vector3,
		colours: Array, size: float, material: Material, spread := 180.0) -> void:
	var burst := CPUParticles3D.new()
	burst.amount = count
	burst.lifetime = life
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.direction = Vector3.UP
	burst.spread = spread
	burst.gravity = gravity
	burst.initial_velocity_min = power * 0.4
	burst.initial_velocity_max = power
	burst.damping_min = 1.0
	burst.damping_max = 3.0
	burst.angle_max = 360.0
	burst.angular_velocity_max = 400.0
	burst.scale_amount_min = 0.6
	burst.scale_amount_max = 1.3
	var steps := Gradient.new()
	steps.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	steps.set_color(0, colours[0])
	steps.set_color(1, colours[-1])
	for i in range(1, colours.size() - 1):
		steps.add_point(float(i) / colours.size(), colours[i])
	burst.color_initial_ramp = steps
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.7, Color.WHITE)
	burst.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = material
	burst.mesh = quad
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(burst)
	burst.global_position = at
	burst.finished.connect(burst.queue_free)
	burst.emitting = true
