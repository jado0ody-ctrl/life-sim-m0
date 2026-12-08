// Anime-style toon shading: banded lighting with a hard shadow edge, boosted saturation, soft rim.
// Cheap on purpose (one texture read, no outlines) for a Mali-G76 phone GPU.
shader_type spatial;
render_mode specular_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_tex = false;
uniform bool use_vertex_color = false;
uniform vec2 uv_scale = vec2(1.0);
uniform float saturation : hint_range(0.0, 2.0) = 1.2;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.22;
uniform float band_soft : hint_range(0.001, 0.3) = 0.04;

void fragment() {
    vec3 c = albedo.rgb;
    if (use_tex) {
        c *= texture(albedo_tex, UV * uv_scale).rgb;
    }
    if (use_vertex_color) {
        c *= COLOR.rgb;
    }
    c *= tint.rgb;
    float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
    c = mix(vec3(lum), c, saturation);
    ALBEDO = c;
    ROUGHNESS = 1.0;
    float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
    EMISSION = c * rim * rim_strength;
}

void light() {
    float ndl = dot(NORMAL, LIGHT);
    // sun: fold the shadow term into the ramp so cast shadows get the same crisp anime edge
    float lit = ndl;
    if (LIGHT_IS_DIRECTIONAL) {
        lit = ndl + (ATTENUATION - 1.0);
    }
    float band = smoothstep(-band_soft, band_soft, lit) * 0.55
               + smoothstep(0.5 - band_soft, 0.5 + band_soft, lit) * 0.45;
    float att = 1.0;
    if (!LIGHT_IS_DIRECTIONAL) {
        att = ATTENUATION;
    }
    DIFFUSE_LIGHT += LIGHT_COLOR * band * att / PI;
}
