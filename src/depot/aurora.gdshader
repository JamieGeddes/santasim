shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

void fragment() {
	float down = UV.y * 2.0;  // Cylinder sides use the top half of the UV square.
	float x = UV.x * 26.0;
	float wave = sin(x * 0.7 + TIME * 0.15) + sin(x * 1.9 - TIME * 0.22) * 0.5;
	float base = 0.82 + wave * 0.07;
	float lift = smoothstep(base + 0.03, base - 0.06, down) * smoothstep(0.0, base, down);
	float rays = 0.65 + 0.35 * sin(x * 7.0 + wave * 3.0 + TIME * 0.4);
	float edge = smoothstep(0.0, 0.15, UV.x) * smoothstep(1.0, 0.85, UV.x);
	vec3 colour = mix(vec3(0.55, 0.25, 0.9), vec3(0.15, 0.95, 0.6), smoothstep(0.25, 0.8, down));
	ALBEDO = colour * lift * rays * edge * 0.55;
}
