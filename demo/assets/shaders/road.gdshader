shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 asphalt_color : source_color = vec3(0.10, 0.105, 0.12);
uniform vec3 yellow_line_color : source_color = vec3(0.95, 0.72, 0.12);
uniform vec3 white_line_color : source_color = vec3(0.88, 0.89, 0.91);
uniform float road_width = 26.0;
uniform float road_length = 52.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.35;
uniform bool is_intersection = false;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float band_aa_fw(float dist, float half_w, float fw) {
	float w = max(fw, 0.002);
	float edge0 = max(0.0, half_w - w);
	float edge1 = half_w + w;
	float cov = 1.0 - smoothstep(edge0, edge1, abs(dist));
	// Energy-preserving fade when pixel footprint exceeds line width to eliminate distant moire flicker
	float fade = clamp((half_w * 2.0) / max(w, half_w * 2.0), 0.15, 1.0);
	return cov * fade;
}

float band_aa(float dist, float half_w) {
	return band_aa_fw(dist, half_w, fwidth(dist));
}

void fragment() {
	// Convert UVs to physical meters across the road tile
	float mx = UV.x * road_width;
	float my = UV.y * road_length;
	float half_w = road_width * 0.5;
	float px_scale = max(fwidth(mx), fwidth(my));

	// Smooth filtered asphalt micro-grain that cleanly fades with distance (zero shimmer/aliasing)
	float grain_fade = 1.0 - smoothstep(0.025, 0.16, px_scale);
	float grain = (smooth_noise(vec2(mx, my) * 6.0) - 0.5) * 0.028 * grain_fade;
	vec3 col = asphalt_color + vec3(grain);

	// Worn tire tracks along main lanes
	float lane_l = abs(mx - road_width * 0.28);
	float lane_r = abs(mx - road_width * 0.72);
	float track = exp(-lane_l * lane_l * 0.35) + exp(-lane_r * lane_r * 0.35);
	col *= (1.0 - track * 0.14);

	float roughness = mix(0.88, 0.45, wetness) - track * 0.08;
	float paint_mask = 0.0;

	if (!is_intersection) {
		// 1. Double Yellow Center Divider
		float y_dist_1 = (mx - half_w) - 0.18;
		float y_dist_2 = (mx - half_w) + 0.18;
		float mx_fw = max(fwidth(mx), 0.002);
		float yellow_mask = max(band_aa_fw(y_dist_1, 0.075, mx_fw), band_aa_fw(y_dist_2, 0.075, mx_fw));
		// Keep double yellow out of crosswalk zones
		float end_dist = min(my, road_length - my);
		yellow_mask *= smoothstep(4.2, 4.6, end_dist);

		if (yellow_mask > 0.01) {
			col = mix(col, yellow_line_color, yellow_mask * 0.92);
			paint_mask = max(paint_mask, yellow_mask);
		}

		// 2. Dashed White Multi-Lane Dividers (only if road is wide enough for 4 lanes)
		float white_mask = 0.0;
		if (road_width >= 18.0) {
			float d1 = mx - road_width * 0.25;
			float d2 = mx - road_width * 0.75;
			float lane_line = max(band_aa_fw(d1, 0.07, mx_fw), band_aa_fw(d2, 0.07, mx_fw));
			float dash_coord = my * 0.14;
			float dash_fw = max(fwidth(dash_coord), 0.002);
			float dash_dist = abs(fract(dash_coord) - 0.72) - 0.24;
			float dash_aa = (1.0 - smoothstep(-dash_fw, dash_fw, dash_dist)) * (1.0 - smoothstep(0.24, 0.48, dash_fw));
			white_mask = max(white_mask, lane_line * dash_aa * smoothstep(4.5, 5.0, end_dist));
		}

		// 3. Solid White Edge Lines near curbs
		float edge_l = band_aa_fw(mx - 0.85, 0.07, mx_fw);
		float edge_r = band_aa_fw(mx - (road_width - 0.85), 0.07, mx_fw);
		white_mask = max(white_mask, max(edge_l, edge_r) * smoothstep(3.8, 4.2, end_dist));

		// 4. Zebra Crosswalk Bars & Stop Lines at BOTH ends near intersections
		if (end_dist > 0.45 && end_dist < 3.7) {
			float cw_len = smoothstep(0.50, 0.65, end_dist) * (1.0 - smoothstep(3.35, 3.55, end_dist));
			float stripe_coord = mx * 0.65;
			float stripe_fw = max(fwidth(stripe_coord), 0.002);
			float stripe_x = fract(stripe_coord) - 0.5;
			float zebra = band_aa_fw(stripe_x, 0.24, stripe_fw) * (1.0 - smoothstep(0.24, 0.48, stripe_fw));
			float curb_trim = smoothstep(1.1, 1.4, mx) * smoothstep(1.1, 1.4, road_width - mx);
			white_mask = max(white_mask, zebra * cw_len * curb_trim * 0.9);
		}
		// Crisp Stop Bar before crosswalk
		float end_fw = max(fwidth(my), 0.002);
		float stop_bar = band_aa_fw(end_dist - 4.35, 0.18, end_fw) * smoothstep(1.0, 1.3, mx) * smoothstep(1.0, 1.3, road_width - mx);
		white_mask = max(white_mask, stop_bar * 0.9);

		if (white_mask > 0.01) {
			col = mix(col, white_line_color, white_mask * 0.9);
			paint_mask = max(paint_mask, white_mask);
		}
	} else {
		// Intersection details: subtle circular manhole cover
		vec2 center_m = vec2(mx - half_w, my - road_length * 0.5);
		float mh_r = length(center_m - vec2(3.2, -2.5));
		float mh_fw = max(fwidth(mh_r), 0.005);
		float manhole = 1.0 - smoothstep(0.44 - mh_fw, 0.44 + mh_fw, mh_r);
		col = mix(col, vec3(0.16, 0.17, 0.19), manhole * 0.85);
	}

	// Subtle smooth damp puddles (controlled dielectric specular, zero harsh grazing flicker)
	float puddle_wave = sin(mx * 0.24 + my * 0.17) * cos(mx * 0.15 - my * 0.21) * 0.5 + 0.5;
	float puddle = smoothstep(0.64, 0.84, puddle_wave) * wetness * (1.0 - paint_mask);
	roughness = mix(roughness, 0.22, puddle);
	col = mix(col, col * 0.76, puddle * 0.50);

	ALBEDO = col;
	ROUGHNESS = clamp(mix(roughness, 0.45, paint_mask), 0.18, 0.95);
	METALLIC = 0.03;
	SPECULAR = mix(0.42, 0.62, puddle);
}
