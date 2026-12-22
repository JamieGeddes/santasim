shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Fairy lights. Bulbs never shrink below about two pixels, so strings stay readable from the air.
uniform float energy = 3.0;
uniform float min_size = 0.0016;
varying vec3 tint;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float away = distance(centre, CAMERA_POSITION_WORLD);
	float grow = clamp(away * min_size / max(size, 0.001), 1.0, 5.0);
	VERTEX *= grow;
	float phase = fract(sin(dot(centre.xz, vec2(12.9898, 78.233)) + centre.y) * 43758.5453);
	float twinkle = 0.65 + 0.35 * sin(TIME * (1.2 + phase * 2.0) + phase * 6.283);
	tint = pow(COLOR.rgb, vec3(2.2)) * twinkle / sqrt(grow);
}

void fragment() {
	ALBEDO = tint * energy;
}
