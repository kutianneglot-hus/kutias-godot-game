shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform vec4 blood_color : source_color = vec4(0.48, 0.03, 0.03, 1.0); // Dark crimson coagulated blood
uniform float blood_amount : hint_range(0.0, 1.0) = 0.38;
uniform float roughness : hint_range(0.0, 1.0) = 0.85;

instance uniform vec4 zombie_tint : source_color = vec4(0.38, 0.68, 0.34, 1.0); // Rotten undead green
instance uniform float flash_intensity : hint_range(0.0, 5.0) = 0.0;

void fragment() {
	vec4 base = texture(albedo_texture, UV);

	// Make skin sickly rotten zombie green while preserving details
	vec3 green_undead = base.rgb * zombie_tint.rgb * 1.55;

	// Ultra-fast blood splatter using trigonometric UV synthesis + texture contrast (0 noise loops)
	float p1 = sin(UV.x * 24.0) * cos(UV.y * 32.0);
	float p2 = sin((UV.x + UV.y) * 44.0) * 0.5;
	float blood_pattern = p1 + p2 + (base.r - base.g) * 1.6;
	float blood_mask = clamp((blood_pattern - (0.50 - blood_amount * 0.40)) * 4.5, 0.0, 1.0);

	// Blend skin with fresh/coagulated blood
	vec3 color = mix(green_undead, blood_color.rgb, blood_mask);

	// Damage hit flash
	if (flash_intensity > 0.0) {
		color = mix(color, vec3(1.0, 0.15, 0.15), clamp(flash_intensity * 0.7, 0.0, 1.0));
	}

	ALBEDO = color;
	ROUGHNESS = mix(roughness, 0.28, blood_mask); // Wet shiny blood
	SPECULAR = mix(0.2, 0.6, blood_mask);
	METALLIC = 0.05;

	// Flash emission
	if (flash_intensity > 0.0) {
		EMISSION = vec3(1.0, 0.15, 0.15) * (flash_intensity * 1.8);
	}
}
