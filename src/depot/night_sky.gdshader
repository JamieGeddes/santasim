shader_type sky;

uniform vec3 top : source_color = vec3(0.012, 0.025, 0.11);
uniform vec3 horizon : source_color = vec3(0.10, 0.17, 0.42);
uniform vec3 moon_direction = vec3(0.5, 0.3, -0.81);

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 colour = mix(horizon, top, pow(up, 0.5));
	vec3 cell = floor(EYEDIR * 90.0);
	vec3 inside = fract(EYEDIR * 90.0) - 0.5;
	float star = step(0.985, hash(cell)) * smoothstep(0.35, 0.0, length(inside));
	colour += vec3(1.0, 0.96, 0.85) * star * smoothstep(0.02, 0.2, up) * 1.6;
	float moon = dot(EYEDIR, normalize(moon_direction));
	colour += vec3(1.0, 0.95, 0.8) * (smoothstep(0.9982, 0.9986, moon) * 1.6 + pow(max(moon, 0.0), 180.0) * 0.35);
	COLOR = colour;
}
