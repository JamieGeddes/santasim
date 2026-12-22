shader_type spatial;
render_mode specular_disabled;
// MeshKit meshes: vertex colour is sRGB albedo, alpha is 1 - glow.
uniform float snow = 0.0;
uniform vec3 snow_colour : source_color = vec3(0.86, 0.92, 1.0);
uniform float glow_energy = 2.2;
varying float up;

void vertex() {
	up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
}

void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float glow = 1.0 - COLOR.a;
	float cover = snow * smoothstep(0.55, 0.7, up) * (1.0 - glow);
	ALBEDO = mix(base, snow_colour, cover) * (1.0 - glow * 0.6);
	EMISSION = base * glow * glow_energy;
	ROUGHNESS = 0.9;
}
