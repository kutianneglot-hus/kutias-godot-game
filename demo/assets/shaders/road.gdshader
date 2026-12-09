shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 asphalt_color : source_color = vec3(0.11, 0.11, 0.13);
uniform vec3 yellow_line_color : source_color = vec3(0.96, 0.74, 0.10);
uniform vec3 white_line_color : source_color = vec3(0.90, 0.90, 0.90);
uniform float uv_length = 25.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.45;

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
    vec3 col = asphalt_color;
    float roughness = mix(0.85, 0.35, wetness);
    float metallic = mix(0.02, 0.4, wetness);
    
    float x = UV.x;
    float y = UV.y * uv_length;
    
    // Double yellow center divider line
    if (abs(x - 0.491) < 0.005 || abs(x - 0.509) < 0.005) {
        col = yellow_line_color;
        roughness = 0.4;
    }
    
    // Dashed white multi-lane divider lines
    if (abs(x - 0.25) < 0.004 || abs(x - 0.75) < 0.004) {
        if (fract(y * 0.22) > 0.42) {
            col = white_line_color;
            roughness = 0.4;
        }
    }
    
    // Solid white edge lines (fog lines) near curbs
    if (abs(x - 0.035) < 0.003 || abs(x - 0.965) < 0.003) {
        col = white_line_color;
        roughness = 0.4;
    }
    
    // Crosswalk zebra bars at start and end of road block
    float end_dist = min(UV.y, 1.0 - UV.y) * uv_length;
    if (end_dist < 4.0 && end_dist > 0.5) {
        float zebra = fract(x * 16.0);
        if (zebra > 0.35 && x > 0.06 && x < 0.94) {
            col = white_line_color;
            roughness = 0.35;
        }
    }
    
    // Fast wet puddle reflections (no noise texture/hash loops)
    float puddle_wave = sin(x * 14.0 + y * 0.9) * cos(x * 8.0 - y * 1.4) * 0.5 + 0.5;
    float puddle = smoothstep(0.58, 0.78, puddle_wave);
    if (puddle > 0.0) {
        roughness = mix(roughness, 0.08, puddle * wetness);
        metallic = mix(metallic, 0.72, puddle * wetness);
        col = mix(col, col * 0.72, puddle * 0.45);
    }
    
    ALBEDO = col;
    ROUGHNESS = roughness;
    METALLIC = metallic;
}
