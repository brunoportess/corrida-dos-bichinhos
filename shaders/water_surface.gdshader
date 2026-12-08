shader_type spatial;
render_mode blend_mix, cull_back, specular_schlick_ggx;

uniform vec3 shallow_color : source_color = vec3(0.24, 0.74, 0.94);
uniform vec3 deep_color : source_color = vec3(0.08, 0.42, 0.78);
uniform float wave_speed = 0.65;

varying vec3 world_pos;
varying vec3 world_norm;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = world_pos.xz;
	float t = TIME * wave_speed;
	float w1 = vnoise(p * 1.1 + vec2(t, t * 0.6));
	float w2 = vnoise(p * 1.9 - vec2(t * 0.7, t * 1.1));
	float ripple = (w1 + w2) * 0.5;

	float eps = 0.12;
	float wx = vnoise((p + vec2(eps, 0.0)) * 1.3 + vec2(t, t * 0.6)) - w1;
	float wz = vnoise((p + vec2(0.0, eps)) * 1.3 - vec2(t * 0.7, t * 1.1)) - w2;
	vec3 wn = normalize(world_norm + vec3(-wx * 1.6, 0.0, -wz * 1.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, normalize(VIEW)), 0.0, 1.0), 2.8);
	vec3 col = mix(deep_color, shallow_color, clamp(ripple * 0.8 + 0.15, 0.0, 1.0));
	// Crisp cartoon water highlights & shoreline foam shimmer
	float sparkle = smoothstep(0.76, 0.88, ripple);
	col = mix(col, vec3(0.88, 0.97, 1.0), sparkle * 0.55 + fresnel * 0.45);

	ALBEDO = col;
	ALPHA = mix(0.80, 0.94, fresnel + sparkle * 0.4);
	ROUGHNESS = 0.06;
	METALLIC = 0.05;
	SPECULAR = 0.92;
	CLEARCOAT = 0.85;
	CLEARCOAT_ROUGHNESS = 0.05;
}
