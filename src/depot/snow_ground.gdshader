shader_type spatial;

uniform vec3 snow : source_color = vec3(0.80, 0.87, 1.0);
uniform vec3 packed : source_color = vec3(0.62, 0.72, 0.92);
varying vec3 world;

float height(vec2 p) {
	float away = smoothstep(17.0, 42.0, length(vec2(p.x * 0.85, p.y + 1.0)));
	return away * (3.0 + 1.6 * sin(p.x * 0.13 + 1.0) + 1.4 * cos(p.y * 0.17) + 0.8 * sin((p.x + p.y) * 0.31));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec2 p = VERTEX.xz;
	VERTEX.y = height(p);
	float dx = height(p + vec2(0.5, 0.0)) - height(p - vec2(0.5, 0.0));
	float dz = height(p + vec2(0.0, 0.5)) - height(p - vec2(0.0, 0.5));
	NORMAL = normalize(vec3(-dx, 1.0, -dz));
	world = VERTEX;
}

void fragment() {
	float soft = noise(world.xz * 0.45) * 0.6 + noise(world.xz * 1.7) * 0.4;
	float yard = 1.0 - smoothstep(0.75, 1.0, max(abs(world.x) / 15.0, abs(world.z - 1.6) / 9.5) + (soft - 0.5) * 0.25);
	ALBEDO = mix(snow, packed, yard * (0.35 + 0.65 * soft));
	ROUGHNESS = 0.85;
	float sparkle = step(0.9965, hash(floor(world.xz * 14.0)));
	float twinkle = 0.5 + 0.5 * sin(TIME * 2.0 + hash(floor(world.xz * 14.0) + 3.0) * 40.0);
	EMISSION = vec3(0.7, 0.85, 1.0) * sparkle * twinkle * 0.8;
}
