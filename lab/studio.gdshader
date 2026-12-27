shader_type canvas_item;
render_mode unshaded;
uniform float zoom = 1.0;
uniform vec2 model_scale = vec2(1.0);
uniform float aspect = 1.5;
uniform float light_angle = 0.0;
uniform bool grounded = true;

void fragment() {
    vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
    float key = exp(-3.0 * dot(p - vec2(-0.18 + light_angle * 0.38, -0.22), p - vec2(-0.18 + light_angle * 0.38, -0.22)));
    vec3 col = vec3(0.082, 0.09, 0.107) + key * vec3(0.158, 0.166, 0.17);
    vec2 grid = fract(FRAGCOORD.xy / 26.0) - 0.5;
    float dot_alpha = 1.0 - smoothstep(0.016,0.049,length(grid));
    col += dot_alpha * 0.078 * smoothstep(0.25,0.72,length(p));
    if (grounded) {
        vec2 q = (p / (zoom * model_scale) - vec2(0.025,0.384)) * vec2(3.85,25.0);
        col *= 1.0 - 0.80 * exp(-dot(q,q)) - 0.13 * exp(-dot(q,q)*0.16);
    }
    COLOR = vec4(col,1.0);
}
