shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment() {
    float d = length(UV - vec2(0.5)) * 2.0;
    ALBEDO = vec3(0.55, 0.52, 0.47);
    ALPHA = (1.0 - smoothstep(0.1, 1.0, d)) * COLOR.a * 0.35;
}
