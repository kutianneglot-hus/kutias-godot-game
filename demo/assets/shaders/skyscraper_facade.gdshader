shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 wall_color : source_color = vec3(0.12, 0.13, 0.15);
uniform vec3 window_lit_color : source_color = vec3(1.0, 0.88, 0.58);
uniform vec3 window_cool_color : source_color = vec3(0.68, 0.86, 1.0);
uniform vec3 window_dark_color : source_color = vec3(0.05, 0.06, 0.08);

uniform float window_scale_x = 2.0;
uniform float window_scale_y = 3.0;
uniform float window_width = 0.65;
uniform float window_height = 0.70;

uniform float metallic : hint_range(0.0, 1.0) = 0.4;
uniform float roughness_wall : hint_range(0.0, 1.0) = 0.75;
uniform float roughness_glass : hint_range(0.0, 1.0) = 0.15;
uniform float night_emission_boost : hint_range(0.0, 10.0) = 2.0;

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

void fragment() {
    vec2 uv = UV * vec2(window_scale_x, window_scale_y);
    vec2 grid_id = floor(uv);
    vec2 grid_uv = fract(uv);
    
    // Check if inside window cell
    bool is_window = grid_uv.x > (1.0 - window_width) * 0.5 && 
                     grid_uv.x < 1.0 - (1.0 - window_width) * 0.5 &&
                     grid_uv.y > (1.0 - window_height) * 0.5 && 
                     grid_uv.y < 1.0 - (1.0 - window_height) * 0.5;
    
    float rnd = hash(grid_id);
    
    if (is_window) {
        bool is_lit = rnd > 0.40;
        vec3 lit_tint = mix(window_lit_color, window_cool_color, step(0.85, rnd));
        
        ALBEDO = is_lit ? lit_tint * 0.9 : window_dark_color;
        METALLIC = 0.85;
        ROUGHNESS = roughness_glass;
        
        if (is_lit) {
            EMISSION = lit_tint * night_emission_boost;
        } else {
            EMISSION = vec3(0.0);
        }
    } else {
        ALBEDO = wall_color;
        METALLIC = metallic;
        ROUGHNESS = roughness_wall;
        EMISSION = vec3(0.0);
    }
}

