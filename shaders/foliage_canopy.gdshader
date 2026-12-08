shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 top_color : source_color = vec3(0.36, 0.78, 0.26);
uniform vec3 bottom_color : source_color = vec3(0.14, 0.46, 0.20);
uniform float sway_amp = 0.06;

varying vec3 local_pos;
varying vec3 world_pos;

void vertex() {
	local_pos = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h_factor = clamp((VERTEX.y + 1.0) * 0.4, 0.0, 1.0);
	float phase = world_pos.x * 0.25 + world_pos.z * 0.22 + TIME * 1.3;
	VERTEX.x += sin(phase) * sway_amp * h_factor;
	VERTEX.z += cos(phase * 0.85) * sway_amp * 0.7 * h_factor;
}

void fragment() {
	float grad = clamp(local_pos.y * 0.45 + 0.55, 0.0, 1.0);
	vec3 col = mix(bottom_color, top_color, grad);
	ALBEDO = col;
	ROUGHNESS = 0.78;
	METALLIC = 0.0;
	SPECULAR = 0.22;
	BACKLIGHT = top_color * 0.34;
}
