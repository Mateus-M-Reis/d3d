#version 140

// FXAA 3.11 (quality preset, 12 taps), adapted to the d3d pipeline.
//
// Runs on the gamma-encoded LDR image, where luma differences match what the
// eye sees. The shader is a no-op when fxaa_params.z is 0, so the LDR target
// is always presented through the same pass.

in mediump vec2 var_texcoord0;

out vec4 out_fragColor;

uniform sampler2D ldr_texture;

uniform d3d_fxaa
{
    highp vec4 fxaa_params; // xy: source texel size, z: enabled
};

const float EDGE_THRESHOLD_MIN = 0.0312;
const float EDGE_THRESHOLD = 0.125;
const float SPAN_MAX = 8.0;
const float REDUCE_MUL = 0.125;
const float REDUCE_MIN = 0.0078125;

float luma(vec3 color)
{
    return dot(color, vec3(0.299, 0.587, 0.114));
}

vec3 fetch(vec2 uv)
{
    return texture(ldr_texture, uv).rgb;
}

void main()
{
    // The fullscreen quad's texcoord0 is top-left; render targets are
    // bottom-left.
    vec2 uv = vec2(var_texcoord0.x, 1.0 - var_texcoord0.y);
    vec3 center = fetch(uv);

    if (fxaa_params.z < 0.5)
    {
        out_fragColor = vec4(center, 1.0);
        return;
    }

    vec2 texel = fxaa_params.xy;
    vec3 rgb_nw = fetch(uv + vec2(-1.0, -1.0) * texel);
    vec3 rgb_ne = fetch(uv + vec2(1.0, -1.0) * texel);
    vec3 rgb_sw = fetch(uv + vec2(-1.0, 1.0) * texel);
    vec3 rgb_se = fetch(uv + vec2(1.0, 1.0) * texel);

    float luma_m = luma(center);
    float luma_nw = luma(rgb_nw);
    float luma_ne = luma(rgb_ne);
    float luma_sw = luma(rgb_sw);
    float luma_se = luma(rgb_se);

    float luma_min = min(luma_m, min(min(luma_nw, luma_ne), min(luma_sw, luma_se)));
    float luma_max = max(luma_m, max(max(luma_nw, luma_ne), max(luma_sw, luma_se)));

    if (luma_max - luma_min < max(EDGE_THRESHOLD_MIN, luma_max * EDGE_THRESHOLD))
    {
        out_fragColor = vec4(center, 1.0);
        return;
    }

    // Pick the direction across the edge from the luma gradient.
    vec2 direction;
    direction.x = -((luma_nw + luma_ne) - (luma_sw + luma_se));
    direction.y = (luma_nw + luma_sw) - (luma_ne + luma_se);

    float reduce = max(
        (luma_nw + luma_ne + luma_sw + luma_se) * (0.25 * REDUCE_MUL),
        REDUCE_MIN
    );
    float rcp_min = 1.0 / (min(abs(direction.x), abs(direction.y)) + reduce);
    direction = clamp(direction * rcp_min, vec2(-SPAN_MAX), vec2(SPAN_MAX)) * texel;

    // Sample along the edge; the two-tap average only wins where it does not
    // overshoot the local luma range.
    vec3 rgb_a = 0.5 * (
        fetch(uv + direction * (1.0 / 3.0 - 0.5))
        + fetch(uv + direction * (2.0 / 3.0 - 0.5))
    );
    vec3 rgb_b = rgb_a * 0.5 + 0.25 * (
        fetch(uv - direction * 0.5)
        + fetch(uv + direction * 0.5)
    );

    float luma_b = luma(rgb_b);
    vec3 result = (luma_b < luma_min || luma_b > luma_max) ? rgb_a : rgb_b;

    out_fragColor = vec4(result, 1.0);
}
