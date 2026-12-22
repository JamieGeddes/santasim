shader_type sky;
uniform vec3 top : source_color = vec3(0.02, 0.05, 0.18);
uniform vec3 middle : source_color = vec3(0.06, 0.14, 0.40);
uniform vec3 horizon : source_color = vec3(0.25, 0.38, 0.70);
uniform vec3 ground : source_color = vec3(0.10, 0.16, 0.34);
uniform vec3 dusk : source_color = vec3(1.0, 0.45, 0.25);
uniform float dusk_energy = 0.0;
uniform vec2 dusk_direction = vec2(0.0, 1.0);
uniform vec3 moon_direction = vec3(0.4, 0.35, -0.8);
uniform vec3 moon_colour : source_color = vec3(1.0, 0.96, 0.84);
uniform float moon_size = 0.05;
uniform float star_energy = 1.0;
uniform float aurora = 0.0;
// 0 is night, 1 is sunrise. Flight tweens this.
uniform float dawn : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dawn_low : source_color = vec3(1.0, 0.70, 0.48);
uniform vec3 dawn_top : source_color = vec3(0.44, 0.56, 0.85);
uniform vec3 aurora_low : source_color = vec3(0.10, 0.95, 0.60);
uniform vec3 aurora_high : source_color = vec3(0.45, 0.25, 0.95);

float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(vec3(i, 1.0)), hash(vec3(i + vec2(1, 0), 1.0)), f.x),
		mix(hash(vec3(i + vec2(0, 1), 1.0)), hash(vec3(i + vec2(1, 1), 1.0)), f.x), f.y);
}

float stars(vec3 d, float density, float share) {
	vec3 p = d * density;
	vec3 cell = floor(p);
	float r = hash(cell);
	vec3 centre = cell + 0.3 + 0.4 * vec3(hash(cell + 7.0), hash(cell + 13.0), hash(cell + 29.0));
	float glint = 0.7 + 0.3 * sin(TIME * (0.6 + r * 2.0) + r * 90.0);
	return step(1.0 - share, r) * smoothstep(0.22, 0.0, distance(p, centre)) * glint;
}

void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	vec3 col = mix(horizon, middle, smoothstep(0.0, 0.22, y));
	col = mix(col, top, smoothstep(0.18, 0.75, y));
	vec2 flat_dir = normalize(d.xz + vec2(0.0001));
	float facing = 0.35 + 0.65 * pow(max(dot(flat_dir, normalize(dusk_direction)), 0.0), 2.0);
	col += dusk * dusk_energy * facing * exp(-max(y, 0.0) * 7.0);
	col = mix(col, ground, smoothstep(0.0, -0.25, y));
	vec3 morning = mix(dawn_low, dawn_top, smoothstep(0.0, 0.5, y));
	col = mix(col, morning, dawn);
	float night = 1.0 - dawn;
	if (!AT_CUBEMAP_PASS) {
		float high = smoothstep(0.03, 0.25, y);
		col += vec3(0.85, 0.92, 1.0) * star_energy * night * high * (stars(d, 70.0, 0.06) * 1.3 + stars(d, 130.0, 0.05) * 0.8);
		if (aurora * night > 0.0 && y > 0.02) {
			float az = atan(d.x, -d.z);
			for (int i = 0; i < 3; i++) {
				float k = float(i);
				float base = 0.24 + 0.09 * k + 0.06 * sin(az * (2.0 + k) + TIME * 0.05 + k * 2.1);
				float ray = 0.15 + 0.85 * noise(vec2(az * (26.0 + 11.0 * k) + TIME * 0.15, TIME * 0.06 + k * 9.0));
				float curtain = smoothstep(base - 0.05, base + 0.03, y) * exp(-max(y - base, 0.0) * 9.0);
				float patchy = smoothstep(0.25, 0.8, noise(vec2(az * 1.7 + k * 5.0, TIME * 0.03)));
				col += mix(aurora_low, aurora_high, clamp((y - base) * 5.0, 0.0, 1.0)) * curtain * ray * patchy * aurora * night;
			}
		}
		vec3 m = normalize(moon_direction);
		float gap = acos(clamp(dot(d, m), -1.0, 1.0));
		vec3 right = normalize(cross(m, vec3(0.0, 1.0, 0.0)));
		vec2 face = vec2(dot(d, right), dot(d, cross(right, m))) / moon_size;
		float craters = 0.82 + 0.18 * smoothstep(0.35, 0.65, noise(face * 2.6 + 4.0));
		float disc = smoothstep(moon_size, moon_size * 0.95, gap);
		col = mix(col, moon_colour * 1.7 * craters, disc * (1.0 - dawn * 0.7));
		col += moon_colour * (0.30 * exp(-gap * 14.0) + 0.10 * exp(-gap * 4.0)) * (1.0 - disc) * night;
	}
	COLOR = col;
}
