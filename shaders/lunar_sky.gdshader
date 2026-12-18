shader_type sky;

// Fixed celestial directions: the Earth has an angular diameter of about 0.8 degrees.
const vec3 EARTH_DIRECTION = vec3(-0.38, 0.20, -0.90);
const float EARTH_RADIUS = 0.007;

float hash21(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
    vec3 direction = normalize(EYEDIR);
    vec2 sphere_uv = vec2(atan(direction.z, direction.x) / TAU + 0.5,
                          asin(clamp(direction.y, -1.0, 1.0)) / PI + 0.5);
    vec2 grid = sphere_uv * vec2(720.0, 360.0);
    vec2 cell = floor(grid);
    float star_seed = hash21(cell);
    vec2 star_pos = vec2(hash21(cell + 4.0), hash21(cell + 19.0));
    float star = step(0.997, star_seed) * (1.0 - smoothstep(0.02, 0.16, length(fract(grid) - star_pos)));
    vec3 sky_color = vec3(star * (0.4 + 0.6 * hash21(cell + 73.0)));

    vec3 earth_dir = normalize(EARTH_DIRECTION);
    vec3 right = normalize(cross(earth_dir, vec3(0.0, 1.0, 0.0)));
    vec3 up = normalize(cross(right, earth_dir));
    vec2 disk = vec2(dot(direction, right), dot(direction, up)) / EARTH_RADIUS;
    float disk_distance = length(disk);
    if (dot(direction, earth_dir) > 0.0 && disk_distance < 1.0) {
        float land_pattern = sin(disk.x * 12.0 + sin(disk.y * 9.0)) * cos(disk.y * 15.0 - disk.x * 4.0);
        float land = smoothstep(0.15, 0.5, land_pattern);
        float cloud = smoothstep(0.62, 0.88, sin(disk.x * 19.0 + disk.y * 7.0) * cos(disk.y * 23.0));
        vec3 earth = mix(vec3(0.035, 0.16, 0.38), vec3(0.20, 0.36, 0.19), land);
        earth = mix(earth, vec3(0.75, 0.83, 0.90), cloud * 0.75);
        earth *= 0.55 + 0.45 * sqrt(max(0.0, 1.0 - disk_distance * disk_distance));
        sky_color = mix(sky_color, earth, 1.0 - smoothstep(0.92, 1.0, disk_distance));
    }
    COLOR = sky_color;
}
