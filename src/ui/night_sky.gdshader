shader_type sky;

uniform vec3 top : source_color = vec3(0.006, 0.012, 0.07);
uniform vec3 middle : source_color = vec3(0.09, 0.14, 0.42);
uniform vec3 horizon : source_color = vec3(0.3, 0.32, 0.64);
uniform float lift = 0.0;  // Raises the horizon out of view, for scenes that look down on the sky.
uniform vec3 moon_direction = vec3(0.3, 0.3, -1.0);

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	float height = clamp(EYEDIR.y + lift, 0.0, 1.0);
	vec3 colour = mix(horizon, middle, smoothstep(0.0, 0.22, height));
	colour = mix(colour, top, smoothstep(0.18, 0.75, height));
	if (!AT_CUBEMAP_PASS) {
		vec3 cell = EYEDIR * 90.0;
		vec3 id = floor(cell);
		float seed = hash(id);
		if (seed > 0.975) {
			float distance_to_star = length(fract(cell) - 0.5);
			float twinkle = 0.65 + 0.35 * sin(TIME * (1.0 + seed * 3.0) + seed * 900.0);
			colour += vec3(1.0, 0.95, 0.82) * smoothstep(0.24, 0.04, distance_to_star) * twinkle * smoothstep(0.03, 0.2, height) * 1.6;
		}
	}
	float moon_glow = max(dot(EYEDIR, normalize(moon_direction)), 0.0);
	colour += vec3(0.5, 0.55, 0.8) * (pow(moon_glow, 300.0) * 0.5 + pow(moon_glow, 24.0) * 0.22);
	COLOR = colour;
}
