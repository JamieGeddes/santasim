shader_type spatial;
// A toy globe: soft seas, with an island of the right character under each region.

uniform vec3 sites[3];
uniform vec3 land_colours[3] : source_color;

varying vec3 on_ball;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

void vertex() {
	on_ball = normalize(VERTEX);
}

void fragment() {
	vec3 p = normalize(on_ball);
	float bumps = noise(p * 4.0) * 0.65 + noise(p * 9.0) * 0.35;
	vec3 sea = mix(vec3(0.03, 0.15, 0.5), vec3(0.08, 0.32, 0.75), bumps);
	float land = smoothstep(0.6, 0.615, bumps) * 0.999;
	vec3 land_colour = vec3(0.3, 0.62, 0.45);
	for (int i = 0; i < 3; i++) {
		float reach = dot(p, sites[i]) + (bumps - 0.5) * 0.16;
		float island = smoothstep(0.83, 0.835, reach);
		land_colour = mix(land_colour, land_colours[i], island);
		land = max(land, island);
		sea = mix(sea, vec3(0.3, 0.7, 0.95), smoothstep(0.79, 0.83, reach) * (1.0 - land));
	}
	float ice = smoothstep(0.86, 0.87, abs(p.y) + (bumps - 0.5) * 0.12);
	vec3 colour = mix(mix(sea, land_colour, land), vec3(0.93, 0.96, 1.0), ice);
	ALBEDO = colour;
	ROUGHNESS = mix(0.45, 0.9, max(land, ice));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.3, 0.5, 1.0) * rim * 0.7;
}
