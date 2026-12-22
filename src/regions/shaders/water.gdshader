shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, shadows_disabled;
// Vertex colour red is depth: 0 at the shore, 1 in deep water.
uniform vec3 deep : source_color = vec3(0.05, 0.08, 0.28);
uniform vec3 shallow : source_color = vec3(0.10, 0.45, 0.55);
uniform vec3 sheen : source_color = vec3(0.95, 0.45, 0.55);
uniform vec3 foam_colour : source_color = vec3(1.0, 0.90, 0.92);
uniform float wave_height = 0.45;
uniform float foam = 1.0;
varying vec3 world;
varying float depth;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float swell(vec2 p) {
	return sin(p.x * 0.09 + TIME * 0.7) * 0.5 + sin(p.y * 0.13 - TIME * 0.9 + p.x * 0.04) * 0.5;
}

void vertex() {
	depth = COLOR.r;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += swell(world.xz) * wave_height * smoothstep(0.0, 0.5, depth);
}

void fragment() {
	vec2 p = world.xz;
	float t = TIME;
	float away = length(VERTEX);
	float soft = 1.0 / (1.0 + away * 0.012);
	vec2 e = vec2(0.35, 0.0);
	vec2 a = p * 0.22 + vec2(t * 0.25, t * 0.12);
	vec2 b = p * 0.55 - vec2(t * 0.22, -t * 0.31);
	float h0 = noise(a) + 0.5 * noise(b);
	float hx = noise(a + e.xy) + 0.5 * noise(b + e.xy);
	float hz = noise(a + e.yx) + 0.5 * noise(b + e.yx);
	vec3 n = normalize(vec3((h0 - hx) * 0.9 * soft, 1.0, (h0 - hz) * 0.9 * soft));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 water = mix(shallow, deep, smoothstep(0.0, 0.7, depth));
	float crest = smoothstep(1.12, 1.3, h0) * soft;
	float line = sin(depth * 60.0 + t * 1.1 + noise(p * 0.15) * 5.0);
	float edge = foam * (1.0 - smoothstep(0.02, 0.22, depth)) * smoothstep(0.55, 0.9, line + 0.35 * noise(p * 0.9));
	edge = max(edge, foam * (1.0 - smoothstep(0.0, 0.035, depth)));
	vec3 col = mix(water, foam_colour, clamp(edge + crest * 0.25, 0.0, 1.0));
	ALBEDO = col;
	EMISSION = sheen * fresnel * 0.45 + water * 0.18;
	ROUGHNESS = mix(0.12, 0.35, 1.0 - soft);
	SPECULAR = 0.6;
}
