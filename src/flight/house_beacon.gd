class_name HouseBeacon
extends Node3D
## Tall light over a target house, with the wanted present floating in it. Goes out when delivered.

const HEIGHT := 75.0
const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 colour : source_color = vec3(1.0);
uniform float strength = 1.0;
varying float level;
void vertex() {
	level = clamp(VERTEX.y / 75.0 + 0.5, 0.0, 1.0);
}
void fragment() {
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float close = smoothstep(6.0, 30.0, length(VERTEX));
	float ripple = 0.88 + 0.12 * sin(level * 45.0 - TIME * 3.0);
	ALBEDO = mix(colour, vec3(1.0), 0.12) * (0.7 + 0.5 * strength);
	ALPHA = rim * pow(1.0 - level, 1.4) * smoothstep(0.0, 0.02, level) * mix(0.12, 0.8, close) * ripple * clamp(strength, 0.0, 1.0);
}
"""

var house: DeliveryHouse
var focused := false

var _beam: MeshInstance3D
var _paint := ShaderMaterial.new()
var _gift: Node3D
var _badge: Sprite3D
var _light: OmniLight3D
var _clock := randf() * 6.0
var _out := false


func setup(target: DeliveryHouse, badge: Texture2D) -> void:
	house = target
	var colour: Color = Presents.COLOURS[house.wanted]
	global_position = (house.landing_anchor.global_position + house.chimney_top.global_position) * 0.5
	var shader := Shader.new()
	shader.code = SHADER
	_paint.shader = shader
	_paint.set_shader_parameter("colour", Vector3(colour.r, colour.g, colour.b))
	_beam = MeshInstance3D.new()
	var tube := FlightModels.tube(3.4, 2.0, HEIGHT)
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 32
	_beam.mesh = tube
	_beam.material_override = _paint
	_beam.position.y = HEIGHT * 0.5
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_gift = FlightModels.present(house.wanted)
	_gift.scale = Vector3.ONE * 5.0
	add_child(_gift)
	_badge = Sprite3D.new()
	_badge.texture = badge
	_badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_badge.pixel_size = 3.2 / 128.0
	_badge.shaded = false
	add_child(_badge)
	_light = OmniLight3D.new()
	_light.light_color = colour.lightened(0.3)
	_light.light_energy = 3.0
	_light.omni_range = 22.0
	_light.position.y = 5.0
	add_child(_light)
	house.completed.connect(func(_done: DeliveryHouse) -> void: go_out())


func _process(delta: float) -> void:
	if _out:
		return
	_clock += delta
	var pulse := 0.5 + 0.5 * sin(_clock * 3.0)
	_paint.set_shader_parameter("strength", 0.75 + 0.25 * pulse if focused else 0.6)
	_gift.rotation.y = _clock * 0.9
	_gift.position.y = 10.0 + sin(_clock * 1.4) * 0.5
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var distance := camera.global_position.distance_to(global_position)
		_badge.scale = Vector3.ONE * clampf(distance / 55.0, 1.0, 5.0)
		_badge.position.y = 14.5 + 1.6 * _badge.scale.y


## Just above the badge, for the distance label.
func label_point() -> Vector3:
	return _badge.global_position + Vector3.UP * 2.2 * _badge.scale.y


## Hides the parts that would sit in the way during the chimney drop.
func dim(on: bool) -> void:
	if not _out:
		visible = not on


func go_out() -> void:
	if _out:
		return
	_out = true
	visible = true
	_gift.hide()
	_badge.hide()
	_light.light_color = Color("ffcf87")
	var tween := create_tween().set_parallel()
	tween.tween_property(_beam, "scale", Vector3(3.0, 1.0, 3.0), 1.2)
	tween.tween_method(func(value: float) -> void: _paint.set_shader_parameter("strength", value), 0.7, 0.0, 1.0)
	tween.chain().tween_callback(_beam.hide)
