shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// Soft disc of lamplight laid on the ground. Cheaper than a real light.
uniform float energy = 0.4;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float fall = pow(clamp(1.0 - d, 0.0, 1.0), 1.8);
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * fall * energy;
}
