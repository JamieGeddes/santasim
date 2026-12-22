shader_type spatial;
render_mode specular_disabled;
// KayKit atlas models with snow on upward faces and lit windows (see RegionModels._paint_glow).
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float snow = 1.0;
uniform vec3 snow_colour : source_color = vec3(0.86, 0.92, 1.0);
uniform float lit = 0.72;
uniform float glow_energy = 2.4;
varying float up;
varying float house;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	house = hash(floor(MODEL_MATRIX[3].xz * 0.5));
}

void fragment() {
	vec3 base = texture(atlas, UV).rgb;
	float on = COLOR.r * step(hash(vec2(COLOR.g * 91.0, house)), lit);
	vec3 warm = mix(vec3(1.0, 0.42, 0.10), vec3(1.0, 0.72, 0.32), fract(COLOR.g * 17.0 + house));
	float cover = snow * smoothstep(0.38, 0.5, up) * (1.0 - COLOR.r);
	ALBEDO = mix(base, snow_colour, cover) * (1.0 - on * 0.7);
	EMISSION = warm * on * glow_energy;
	ROUGHNESS = 0.9;
}
