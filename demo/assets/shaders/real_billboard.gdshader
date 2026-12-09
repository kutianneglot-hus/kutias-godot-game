shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D billboard_texture : source_color, filter_linear_mipmap;
uniform float emission_energy : hint_range(0.0, 10.0) = 2.8;
uniform float scanline_intensity : hint_range(0.0, 1.0) = 0.12;
uniform float grid_intensity : hint_range(0.0, 1.0) = 0.08;
uniform float led_density = 400.0;
uniform bool is_illuminated = true;

void fragment() {
    vec4 tex = texture(billboard_texture, UV);
    
    // LED subpixel grid effect
    vec2 grid_uv = fract(UV * vec2(led_density, led_density * 0.5));
    float grid = step(0.1, grid_uv.x) * step(0.1, grid_uv.y);
    float grid_factor = mix(1.0 - grid_intensity, 1.0, grid);
    
    // Electronic scanline
    float scanline = sin(UV.y * led_density * 3.14159) * (scanline_intensity * 0.5) + (1.0 - scanline_intensity * 0.5);
    
    // Subtle electronic flicker / pulse
    float pulse = sin(TIME * 3.0) * 0.02 + 0.98;
    
    vec3 final_color = tex.rgb * grid_factor * scanline * pulse;
    
    ALBEDO = final_color;
    ROUGHNESS = 0.25;
    METALLIC = 0.1;
    
    if (is_illuminated) {
        EMISSION = final_color * emission_energy;
    } else {
        EMISSION = vec3(0.0);
    }
}

