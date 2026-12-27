shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform sampler2D base : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D microsurface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D elevation : repeat_enable, filter_linear_mipmap;
uniform bool parallax = true;
uniform float parallax_height : hint_range(0.0, 2.0) = 1.0;
uniform bool wireframe = false;
uniform float repeat_uv = 1.0;
varying vec3 barycentric;

void vertex() {
    if (wireframe) {
        // Only the wire view uses a non-indexed triangle list.
        int corner = VERTEX_ID % 3;
        barycentric = vec3(float(corner == 0), float(corner == 1), float(corner == 2));
    }
}

// Walk from white (top) to black, with mid-gray at the original UV.
// Ray length is measured in tiles, independent of model scale and repeats.
vec2 trace_height(vec2 uv, vec2 ray, float footprint) {
    const int max_layers = 32;
    // Filter the square height map for both screen and ray sampling. At
    // extreme magnification keep a stride below 1.5 filtered texels.
    float span = length(ray);
    float texel = 1.0 / float(textureSize(elevation, 0).x);
    float pitch = max(max(texel, footprint), span / (1.5 * float(max_layers)));
    float lod = log2(pitch / texel);
    float layers = clamp(ceil(1.4 * span / pitch), 6.0, float(max_layers));
    vec2 start = uv + 0.5 * ray;
    float lo = 0.0;
    float hi = 0.0;
    float above = 0.0;
    float gap = 1.0 - textureLod(elevation, start, lod).r;
    for (int i = 1; i <= max_layers; i++) {
        if (gap <= 0.0) {
            break;
        }
        lo = hi;
        above = gap;
        hi = float(i) / layers;
        gap = 1.0 - hi - textureLod(elevation, start - ray * hi, lod).r;
    }
    // Refine the first crossing, especially at sharp joints and cracks.
    for (int i = 0; i < 2; i++) {
        float mid = 0.5 * (lo + hi);
        float d = 1.0 - mid - textureLod(elevation, start - ray * mid, lod).r;
        if (d > 0.0) {
            lo = mid;
            above = d;
        } else {
            hi = mid;
            gap = d;
        }
    }
    return start - ray * mix(lo, hi, above / max(above - gap, 0.00001));
}

void fragment() {
    vec2 uv = UV * repeat_uv;
    // Implicit derivatives are undefined inside a divergent march. Keep the
    // original footprint for all maps, including across occlusion boundaries.
    vec2 dx = dFdx(uv);
    vec2 dy = dFdy(uv);
    if (parallax && parallax_height > 0.0 && FRONT_FACING) {
        vec2 edge = min(UV2, 1.0 - UV2);
        float facing = dot(VIEW, NORMAL);
        float fade = smoothstep(0.0, 0.045, min(edge.x, edge.y)) * smoothstep(0.04, 0.25, facing);
        if (fade > 0.0) {
            // Godot uses +Y normals and UV.v increases downwards.
            vec2 tangent_view = vec2(dot(VIEW, TANGENT), -dot(VIEW, BINORMAL));
            vec2 ray = tangent_view * (0.024 * parallax_height * fade / max(0.5, facing));
            uv = trace_height(uv, ray, max(length(dx), length(dy)));
        }
    }
    ALBEDO = textureGrad(base, uv, dx, dy).rgb;
    ROUGHNESS = textureGrad(microsurface, uv, dx, dy).r;
    NORMAL_MAP = textureGrad(bump, uv, dx, dy).rgb;
    NORMAL_MAP_DEPTH = 1.0;
    if (UV2.y > 1.5) {
        // End grain on the sawn faces only. Keep the bark along the stem.
        vec2 cut_uv = UV - 0.5;
        float radius = length(cut_uv + 0.016 * sin(cut_uv.yx * 14.0));
        float rings = sin(radius * 160.0 + 0.7 * sin(radius * 41.0));
        float grain = mix(0.86 + 0.14 * rings, 0.88, smoothstep(0.008, 0.025, fwidth(radius)));
        ALBEDO = mix(ALBEDO, vec3(0.48, 0.26, 0.105) * grain, 0.84);
        NORMAL_MAP_DEPTH = 0.15;
    }
    SPECULAR = 0.38;
    if (wireframe) {
        vec3 width = max(fwidth(barycentric), vec3(0.000001));
        vec3 distance_px = barycentric / width;
        float edge = min(distance_px.x, min(distance_px.y, distance_px.z));
        // Thin the overlay as projected triangles become subpixel.
        float opacity = 0.85 - 0.65 * smoothstep(0.12, 0.55, max(width.x, max(width.y, width.z)));
        ALBEDO *= 1.0 - opacity * (1.0 - smoothstep(0.45, 1.35, edge));
        EMISSION = vec3(0.45, 1.0, 0.70) * opacity * (1.0 - smoothstep(0.05, 0.78, edge));
    }
}
