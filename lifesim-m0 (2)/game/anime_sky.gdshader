// Stylised sky: three-stop gradient with flat-shaded, hard-edged clouds. Static (no TIME) so it is cheap.
shader_type sky;

uniform vec3 top_color : source_color = vec3(0.27, 0.52, 0.95);
uniform vec3 mid_color : source_color = vec3(0.58, 0.80, 1.0);
uniform vec3 horizon_color : source_color = vec3(1.0, 0.92, 0.84);
uniform vec3 ground_color : source_color = vec3(0.62, 0.74, 0.58);
uniform vec3 cloud_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_shade : source_color = vec3(0.80, 0.86, 0.98);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.42;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
    return noise(p) * 0.55 + noise(p * 2.03) * 0.30 + noise(p * 4.1) * 0.15;
}

void sky() {
    vec3 dir = EYEDIR;
    float h = clamp(dir.y, 0.0, 1.0);
    vec3 col = mix(horizon_color, mid_color, smoothstep(0.0, 0.22, h));
    col = mix(col, top_color, smoothstep(0.18, 0.85, h));
    if (dir.y > 0.0) {
        vec2 uv = dir.xz / (dir.y + 0.2) * 1.4;
        float n = fbm(uv);
        float edge = 1.0 - cloud_cover;
        float body = smoothstep(edge, edge + 0.04, n);
        float core = smoothstep(edge + 0.06, edge + 0.22, n);
        vec3 ccol = mix(cloud_color, cloud_shade, core * 0.9);
        float fade = smoothstep(0.0, 0.18, dir.y);
        col = mix(col, ccol, body * fade);
    } else {
        col = mix(horizon_color, ground_color, smoothstep(0.0, 0.25, -dir.y));
    }
    COLOR = col;
}
