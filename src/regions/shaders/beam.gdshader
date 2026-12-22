shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Lighthouse beam. The mesh is a cone along -Z; UV.y runs from the lamp to the far end.
uniform vec3 tint : source_color = vec3(1.0, 0.86, 0.58);
uniform float energy = 0.35;

void fragment() {
	float edge = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	ALBEDO = tint * energy * edge * pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.5);
}
