shader_type spatial;
render_mode unshaded, shadows_disabled;

varying float phase;

void vertex() {
	phase = float(INSTANCE_ID);
}

void fragment() {
	ALBEDO = COLOR.rgb * (1.5 + 0.9 * sin(TIME * 2.2 + phase * 1.7));
}
