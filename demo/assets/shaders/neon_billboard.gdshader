shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

uniform vec3 color_a : source_color = vec3(1.0, 0.05, 0.55); // Neon Magenta
uniform vec3 color_b : source_color = vec3(0.05, 0.95, 1.0);  // Cyber Cyan
uniform vec3 color_c : source_color = vec3(1.0, 0.85, 0.15); // Golden Amber
uniform float scroll_speed = 0.8;
uniform float scanline_count = 120.0;
uniform float emission_power = 4.5;

void fragment() {
    float t = TIME * scroll_speed;
    
    // Diagonal animated wave pattern
    float wave1 = sin(UV.x * 6.0 + UV.y * 3.0 + t * 2.0);
    float wave2 = cos(UV.x * 4.0 - UV.y * 5.0 - t * 1.5);
    float mix_val = clamp((wave1 + wave2) * 0.5 + 0.5, 0.0, 1.0);
    
    vec3 base_color = mix(color_a, color_b, mix_val);
    
    // Periodic golden flashes / graphic bars
    float bar = step(0.85, sin(UV.y * 12.0 - t * 3.0));
    base_color = mix(base_color, color_c, bar * 0.7);
    
    // Horizontal scanlines for LED Jumbotron screen effect
    float scanline = sin(UV.y * scanline_count * 3.14159) * 0.15 + 0.85;
    
    ALBEDO = base_color * scanline;
    EMISSION = base_color * scanline * emission_power;
}

