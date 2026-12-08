shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 fur_color : source_color = vec3(0.75, 0.50, 0.24);
uniform float rim_strength = 0.32;
uniform float fur_scale = 34.0;

varying vec3 local_pos;

float hash31(vec3 p) {
	p = fract(p * vec3(443.897, 441.423, 437.195));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float vnoise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i);
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float n_fine = vnoise3(local_pos * fur_scale);
	float n_soft = vnoise3(local_pos * (fur_scale * 0.35));
	float fur_var = (n_fine - 0.5) * 0.14 + (n_soft - 0.5) * 0.08;

	vec3 col = clamp(fur_color * (1.0 + fur_var), vec3(0.0), vec3(1.0));
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);

	ALBEDO = col;
	ROUGHNESS = 0.90;
	METALLIC = 0.0;
	SPECULAR = 0.18;
	BACKLIGHT = fur_color * 0.30;
	EMISSION = mix(fur_color, vec3(1.0), 0.45) * fresnel * rim_strength;
}
