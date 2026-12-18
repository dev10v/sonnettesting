shader_type canvas_item;

uniform float sun_glare : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
void fragment() {
    vec2 p = (UV - vec2(0.5)) * vec2(1.0, 1.32);
    float edge = smoothstep(0.38, 0.52, length(p));
    float scratch = step(0.997, hash21(floor(UV * vec2(900.0, 500.0)))) * 0.12;
    float glare = pow(max(0.0, 1.0 - length(UV - vec2(0.76, 0.18)) * 3.0), 4.0) * sun_glare * 0.18;
    COLOR = vec4(vec3(0.65, 0.75, 0.85) * (scratch + glare), max(edge * 0.94, scratch + glare));
}
