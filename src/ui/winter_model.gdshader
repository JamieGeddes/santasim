shader_type spatial;
// KayKit village models at night: snow settles on upward faces and window glass glows.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform float snow_amount = 1.0;
uniform float window_energy = 2.2;

varying vec3 world_normal;

void vertex() {
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 colour = texture(albedo_texture, UV).rgb;
	// Window glass has its own swatch in the shared atlas.
	float glass = step(0.75, UV.x) * step(UV.x, 0.875) * step(0.25, UV.y) * step(UV.y, 0.5);
	float snow = smoothstep(0.45, 0.72, normalize(world_normal).y) * snow_amount;
	ALBEDO = mix(colour, vec3(0.86, 0.91, 1.0), snow * 0.92);
	ROUGHNESS = 0.8;
	EMISSION = glass * vec3(1.0, 0.62, 0.2) * window_energy;
}
