class_name DepotEffects
extends RefCounted
## Small particle and text flourishes.


static func snow_puffs() -> GPUParticles3D:
	var puffs := _particles(24, 0.6, Color(0.92, 0.96, 1.0, 0.8), 0.11)
	var process := puffs.process_material as ParticleProcessMaterial
	process.direction = Vector3.UP
	process.spread = 60.0
	process.initial_velocity_min = 0.6
	process.initial_velocity_max = 1.6
	process.gravity = Vector3(0, -3, 0)
	puffs.position.y = 0.08
	puffs.emitting = false
	return puffs


static func snowfall() -> GPUParticles3D:
	var snow := _particles(1600, 9.0, Color(1, 1, 1, 0.85), 0.045, Vector3(24, 0.5, 20))
	var process := snow.process_material as ParticleProcessMaterial
	process.direction = Vector3(0.25, -1, 0.1)
	process.spread = 12.0
	process.initial_velocity_min = 1.2
	process.initial_velocity_max = 2.1
	process.gravity = Vector3.ZERO
	var flake := (snow.draw_pass_1 as SphereMesh).material as StandardMaterial3D
	flake.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA  # No giant flakes at the lens.
	flake.distance_fade_min_distance = 7.0
	flake.distance_fade_max_distance = 15.0
	snow.position = Vector3(0, 13, 0)
	snow.preprocess = 9.0
	snow.visibility_aabb = AABB(Vector3(-30, -16, -26), Vector3(60, 18, 52))
	return snow


## A one-off burst of snow or sparkle.
static func burst(parent: Node3D, at: Vector3, colour: Color, count := 26, power := 4.0) -> void:
	var puffs := _particles(count, 0.8, colour, 0.13)
	var process := puffs.process_material as ParticleProcessMaterial
	process.direction = Vector3.UP
	process.spread = 80.0
	process.initial_velocity_min = power * 0.4
	process.initial_velocity_max = power
	process.gravity = Vector3(0, -9, 0)
	puffs.one_shot = true
	puffs.explosiveness = 0.95
	parent.add_child(puffs)
	puffs.global_position = at
	puffs.emitting = true
	puffs.finished.connect(puffs.queue_free)


static func pop_text(parent: Node3D, at: Vector3, text: String, colour := UiKit.CREAM) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.pixel_size = 0.0075
	label.outline_size = 26
	label.modulate = colour
	label.outline_modulate = UiKit.NIGHT
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.outline_render_priority = 9
	parent.add_child(label)
	label.global_position = at
	label.scale = Vector3.ONE * 0.3
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "global_position:y", at.y + 1.2, 1.3).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.9)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.4).set_delay(0.9)
	tween.tween_callback(label.queue_free)


## Particles shrink as they age, unless they fall from a box. The shape is set before the material
## is assigned because changing it afterwards leaks a shader in Godot 4.7.
static func _particles(count: int, life: float, colour: Color, radius: float, box := Vector3.ZERO) -> GPUParticles3D:
	var node := GPUParticles3D.new()
	node.amount = count
	node.lifetime = life
	var process := ParticleProcessMaterial.new()
	process.scale_min = 0.5
	process.scale_max = 1.2
	if box != Vector3.ZERO:
		process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		process.emission_box_extents = box
	else:
		var shrink := Curve.new()
		shrink.add_point(Vector2(0, 1))
		shrink.add_point(Vector2(1, 0))
		var shrink_texture := CurveTexture.new()
		shrink_texture.curve = shrink
		process.scale_curve = shrink_texture
	node.process_material = process
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var look := StandardMaterial3D.new()
	look.albedo_color = colour
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if colour.a < 1.0:
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = look
	node.draw_pass_1 = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
