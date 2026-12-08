shader_type spatial;
render_mode specular_schlick_ggx;

uniform int surface_mode = 0; // 0 = sunlit MK8 asphalt, 1 = glossy snow-bordered ice
uniform bool use_world_uv = false;
uniform vec3 base_color : source_color = vec3(0.22, 0.23, 0.26);
uniform vec3 edge_color : source_color = vec3(0.95, 0.80, 0.14);
uniform float line_enabled = 1.0;

varying vec3 world_pos;
varying vec3 world_norm;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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
	vec2 p_world = world_pos.xz;
	float macro_n = vnoise(p_world * 0.22);
	float med_n = vnoise(p_world * 1.45);
	float micro_n = vnoise(p_world * 9.5);

	vec3 col = base_color;
	float rough = 0.62;
	float spec = 0.45;
	float cc = 0.0;
	float cc_rough = 0.25;

	if (surface_mode == 0) {
		// Mario Kart 8 sunlit asphalt: warm charcoal tarmac, low grazing sky-glare
		float grain = (med_n - 0.5) * 0.045 + (micro_n - 0.5) * 0.032 + (macro_n - 0.5) * 0.032;
		vec3 tarmac = vec3(0.215, 0.208, 0.200);
		col = tarmac + vec3(grain, grain, grain);
		rough = clamp(0.76 + (micro_n - 0.5) * 0.12 - (macro_n - 0.5) * 0.06, 0.62, 0.88);
		spec = 0.16;
		cc = 0.0;
		cc_rough = 0.5;

		if (!use_world_uv) {
			float across = UV.x;
			// Dual racing-line rubber wear bands
			float wear_l = exp(-pow((across - 0.31) / 0.09, 2.0));
			float wear_r = exp(-pow((across - 0.69) / 0.09, 2.0));
			float wear = clamp(wear_l + wear_r, 0.0, 1.0);
			col = mix(col, col * 0.80, wear * 0.65);
			rough = mix(rough, 0.46, wear * 0.55);

			if (line_enabled > 0.5) {
				// Crisp anti-aliased edge stripes (yellow/gold)
				float edge_l = smoothstep(0.032, 0.040, across) * (1.0 - smoothstep(0.056, 0.064, across));
				float edge_r = smoothstep(0.936, 0.944, across) * (1.0 - smoothstep(0.960, 0.968, across));
				float edge_mask = clamp(edge_l + edge_r, 0.0, 1.0);
				col = mix(col, edge_color, edge_mask * 0.94);

				// Dashed white center line along UV.y
				float center_x = 1.0 - smoothstep(0.011, 0.018, abs(across - 0.5));
				float dash_phase = fract(UV.y * 0.85);
				float dash_mask = smoothstep(0.18, 0.22, dash_phase) * (1.0 - smoothstep(0.68, 0.72, dash_phase));
				float center_line = center_x * dash_mask;
				col = mix(col, vec3(0.95, 0.96, 0.98), center_line * 0.92);
				rough = mix(rough, 0.45, max(edge_mask, center_line));
			}
		} else {
			// World-space wear subtle variation for Road Generator mesh
			float swirl = vnoise(p_world * 0.12 + vec2(3.1, 7.4));
			col *= (0.94 + swirl * 0.12);
		}
	} else {
		// PAW Patrol Grand Prix alpine glossy ice track with powdery snow borders
		float streak = vnoise(vec2(UV.x * 10.0, UV.y * 1.2)) * 0.50 + med_n * 0.50;
		vec3 deep_ice = vec3(0.05, 0.22, 0.56);
		vec3 mid_ice = vec3(0.12, 0.40, 0.80);
		vec3 snow_edge = vec3(0.92, 0.96, 1.0);

		col = mix(deep_ice, mid_ice, clamp(streak * 0.75 + macro_n * 0.30, 0.0, 1.0));
		// Subtle skating/tire groove shimmer lines
		float grooves = smoothstep(0.44, 0.56, sin(UV.x * 42.0 + med_n * 1.5));
		col += vec3(0.015, 0.035, 0.055) * grooves;

		float across = UV.x;
		float dist_edge = min(across, 1.0 - across);
		// Powdery snow blending into outer 12% of road
		float snow_blend = 1.0 - smoothstep(0.06, 0.14 + (med_n - 0.5) * 0.04, dist_edge);
		col = mix(col, snow_edge, snow_blend);

		// Subtle ice racing sheen & clearcoat
		rough = mix(0.16 + micro_n * 0.06, 0.76, snow_blend);
		spec = mix(0.85, 0.25, snow_blend);
		cc = mix(0.90, 0.0, snow_blend);
		cc_rough = 0.08;

		// Faint icy lane markings
		if (line_enabled > 0.5) {
			float center_x = 1.0 - smoothstep(0.010, 0.016, abs(across - 0.5));
			float dash_phase = fract(UV.y * 0.85);
			float dash_mask = smoothstep(0.20, 0.24, dash_phase) * (1.0 - smoothstep(0.66, 0.70, dash_phase));
			col = mix(col, vec3(0.75, 0.92, 1.0), center_x * dash_mask * 0.55);
		}

		// Slight world normal ripple on ice for juicy sunlight glints
		float nx = (vnoise(p_world * 0.9 + vec2(0.05, 0.0)) - med_n) * 0.08 * (1.0 - snow_blend);
		float nz = (vnoise(p_world * 0.9 + vec2(0.0, 0.05)) - med_n) * 0.08 * (1.0 - snow_blend);
		vec3 wn = normalize(world_norm + vec3(nx, 0.0, nz));
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	}

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.02;
	SPECULAR = spec;
	CLEARCOAT = cc;
	CLEARCOAT_ROUGHNESS = cc_rough;
}
