shader_type spatial;
render_mode specular_schlick_ggx;
// Unit box (base at y = 0) scaled into a building. Windows are laid out in metres.
// Instance colour is the wall. Custom data: x style (0 brick, 1 glass, 2 deco), y lit share, z seed, w storefront.
uniform vec3 snow_colour : source_color = vec3(0.80, 0.86, 1.0);
uniform float glow_energy = 1.15;
varying vec3 metres;
varying vec3 side;
varying vec3 extent;
varying flat vec4 info;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void vertex() {
	extent = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	metres = VERTEX * extent;
	side = NORMAL;
	info = INSTANCE_CUSTOM;
}

void fragment() {
	vec3 wall = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.9;
	if (abs(side.y) > 0.5) {
		ALBEDO = snow_colour;
	} else {
		bool along_z = abs(side.x) > 0.5;
		float width = along_z ? extent.z : extent.x;
		float u = (along_z ? metres.z : metres.x) + width * 0.5;
		float bay = info.x > 1.5 ? 2.2 : (info.x > 0.5 ? 2.6 : 2.9);
		bay = width / max(round(width / bay), 1.0);
		float level = 3.3;
		vec2 grid = vec2(u / bay, metres.y / level);
		vec2 cell = floor(grid);
		vec2 f = fract(grid);
		vec2 aa = max(fwidth(grid), vec2(0.0001));
		vec2 lo = info.x > 1.5 ? vec2(0.24, 0.12) : (info.x > 0.5 ? vec2(0.06, 0.10) : vec2(0.24, 0.24));
		vec2 hi = info.x > 1.5 ? vec2(0.76, 0.88) : (info.x > 0.5 ? vec2(0.94, 0.86) : vec2(0.76, 0.80));
		bool shop = metres.y < level && info.w > 0.5;
		if (shop) {
			lo = vec2(0.06, 0.12);
			hi = vec2(0.94, 0.82);
		}
		vec2 inside = smoothstep(lo - aa, lo + aa, f) * (1.0 - smoothstep(hi - aa, hi + aa, f));
		float pane = inside.x * inside.y;
		// Glazing bars, dropped once they are too fine to see.
		vec2 middle = abs(f - (lo + hi) * 0.5);
		float bars = info.x > 0.5 && !shop ? 0.0 : max(1.0 - smoothstep(0.02, 0.02 + aa.x, middle.x), 1.0 - smoothstep(0.016, 0.016 + aa.y, middle.y));
		pane *= 1.0 - bars * (1.0 - smoothstep(0.05, 0.12, aa.x));
		vec2 trim_lo = lo - vec2(0.05, 0.05);
		vec2 trim_hi = hi + vec2(0.05, 0.05);
		vec2 around = smoothstep(trim_lo - aa, trim_lo + aa, f) * (1.0 - smoothstep(trim_hi - aa, trim_hi + aa, f));
		float seed = info.z * 251.0 + (along_z ? 17.0 : 3.0) + (side.x + side.z > 0.0 ? 41.0 : 0.0);
		float r = hash(cell + vec2(seed, seed * 1.7));
		float on = shop ? 1.0 : step(r, info.y);
		float pick = fract(r * 57.0);
		vec3 light = mix(vec3(1.0, 0.36, 0.07), vec3(1.0, 0.64, 0.24), pick);
		light = mix(light, vec3(0.35, 0.75, 1.0), step(0.96, pick));
		light *= 0.55 + 0.6 * f.y;
		light *= 0.7 + 0.6 * fract(r * 131.0);
		// Far away the grid is finer than a pixel, so fade to its average.
		float blur = smoothstep(0.35, 0.9, max(aa.x, aa.y));
		float area = (hi.x - lo.x) * (hi.y - lo.y);
		pane = mix(pane, area, blur);
		on = mix(on, info.y, blur);
		vec3 trim = info.x < 0.5 ? mix(wall, vec3(0.75, 0.78, 0.85), 0.55) : wall * 1.35;
		vec3 base = mix(wall, trim, around.x * around.y * (1.0 - blur));
		if (info.x < 0.5) {
			base *= 1.0 - 0.18 * (1.0 - smoothstep(0.05, 0.08, f.y));
		}
		vec3 glass = vec3(0.03, 0.06, 0.13);
		ALBEDO = mix(base, glass, pane);
		ROUGHNESS = mix(0.9, 0.25, pane);
		SPECULAR = 0.4;
		EMISSION = light * pane * on * glow_energy + wall * 0.05;
	}
}
