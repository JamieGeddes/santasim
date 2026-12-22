shader_type spatial;
render_mode specular_disabled;
// Vertex colour is the ground tint. Steep ground turns to faceted rock.
uniform vec3 rock_low : source_color = vec3(0.20, 0.24, 0.36);
uniform vec3 rock_high : source_color = vec3(0.36, 0.42, 0.56);
uniform float rock_start = 0.80;
uniform float rock_end = 0.66;
uniform float facet = 1.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 flat_view = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	flat_view *= sign(dot(flat_view, VIEW));
	float up = (INV_VIEW_MATRIX * vec4(flat_view, 0.0)).y;
	float steep = 1.0 - smoothstep(rock_end, rock_start, up);
	NORMAL = normalize(mix(NORMAL, flat_view, facet * smoothstep(0.98, 0.86, up)));
	vec3 rock = mix(rock_low, rock_high, clamp(world.y / 110.0 + sin(world.y * 0.45) * 0.12, 0.0, 1.0));
	ALBEDO = mix(pow(COLOR.rgb, vec3(2.2)), rock, steep);
	ROUGHNESS = 0.95;
}
