shader_type spatial;
render_mode specular_schlick_ggx;

uniform int biome = 0; // 0 = sunny village, 1 = garden/jungle, 2 = alpine snow

varying vec3 world_pos;
varying vec3 world_norm;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = world_pos.xz;
	float macro_n = vnoise(p * 0.045);
	float mid_n = vnoise(p * 0.28);
	float fine_n = vnoise(p * 1.8);
	float slope = clamp(world_norm.y, 0.0, 1.0);
	float flat_mask = smoothstep(0.66, 0.88, slope);

	vec3 flat_col;
	vec3 cliff_col;
	float rough = 0.88;
	float spec = 0.20;

	if (biome == 0) {
		// Sunny Village: rich saturated Nintendo meadow greens + warm sunlit sandstone cliffs
		vec3 g1 = vec3(0.09, 0.36, 0.09);
		vec3 g2 = vec3(0.20, 0.54, 0.13);
		flat_col = mix(g1, g2, clamp(macro_n * 0.72 + mid_n * 0.28, 0.0, 1.0));
		flat_col += (fine_n - 0.5) * 0.045;

		vec3 rock1 = vec3(0.58, 0.38, 0.24);
		vec3 rock2 = vec3(0.74, 0.52, 0.34);
		cliff_col = mix(rock1, rock2, mid_n) + (fine_n - 0.5) * 0.05;
	} else if (biome == 1) {
		// Garden / Tropical Jungle: rich emerald turf + warm earthy/sandstone canyon walls
		vec3 g1 = vec3(0.07, 0.32, 0.10);
		vec3 g2 = vec3(0.16, 0.50, 0.14);
		flat_col = mix(g1, g2, clamp(macro_n * 0.7 + mid_n * 0.3, 0.0, 1.0));
		flat_col += (fine_n - 0.5) * 0.045;

		vec3 cliff1 = vec3(0.56, 0.38, 0.24);
		vec3 cliff2 = vec3(0.72, 0.52, 0.36);
		cliff_col = mix(cliff1, cliff2, mid_n) + (fine_n - 0.5) * 0.05;
	} else {
		// Alpine Snow: powdery white snow + cool cerulean shadow tint + glacial blue-slate rock
		vec3 snow_sun = vec3(0.92, 0.96, 1.0);
		vec3 snow_cool = vec3(0.72, 0.85, 0.98);
		flat_col = mix(snow_cool, snow_sun, clamp(macro_n * 0.65 + mid_n * 0.35, 0.0, 1.0));
		flat_col += (fine_n - 0.5) * 0.03;

		vec3 glacier1 = vec3(0.46, 0.66, 0.90);
		vec3 glacier2 = vec3(0.30, 0.48, 0.74);
		cliff_col = mix(glacier2, glacier1, mid_n) + (fine_n - 0.5) * 0.05;

		// High mountain caps gleam pure snow white
		float peak = smoothstep(26.0, 46.0, world_pos.y);
		cliff_col = mix(cliff_col, snow_sun, peak * 0.70);
		rough = mix(0.65, 0.82, flat_mask);
		spec = 0.35;
	}

	ALBEDO = mix(cliff_col, flat_col, flat_mask);
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = spec;
}
