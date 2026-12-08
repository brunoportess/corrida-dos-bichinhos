shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 pad_color : source_color = vec3(0.06, 0.24, 0.42);
uniform vec3 chevron_a : source_color = vec3(0.15, 0.88, 1.0);
uniform vec3 chevron_b : source_color = vec3(1.0, 0.82, 0.18);

void fragment() {
	// Pad faces -Z forward in local space; chevron points and scrolls forward
	float u = UV.x - 0.5;
	float chevron_coord = UV.y * 3.0 + abs(u) * 2.1 + TIME * 1.6;
	float wave = fract(chevron_coord);
	float arrow = smoothstep(0.18, 0.26, wave) * (1.0 - smoothstep(0.62, 0.70, wave));
	float inner_mask = 1.0 - smoothstep(0.36, 0.43, abs(u));
	arrow *= inner_mask;

	// Outer glowing frame
	float edge_u = smoothstep(0.43, 0.46, abs(u));
	float edge_v = smoothstep(0.45, 0.48, abs(UV.y - 0.5));
	float border = clamp(max(edge_u, edge_v), 0.0, 1.0);

	float pulse = 0.5 + 0.5 * sin(TIME * 2.5 - UV.y * 4.0);
	vec3 chev_col = mix(chevron_a, chevron_b, pulse * 0.65);

	vec3 col = mix(pad_color, chev_col, arrow);
	col = mix(col, vec3(0.95, 0.98, 1.0), border * 0.85);

	ALBEDO = col;
	EMISSION = chev_col * arrow * 1.35 + vec3(0.4, 0.85, 1.0) * border * 0.45;
	ROUGHNESS = 0.22;
	SPECULAR = 0.75;
}
