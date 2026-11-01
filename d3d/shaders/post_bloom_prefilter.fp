#version 140

// Bloom prefilter: 2x2 box downsample of the HDR scene with a soft-knee
// brightness threshold. The result is the first (half-resolution) bloom mip.

in mediump vec2 var_texcoord0;

out vec4 out_fragColor;

uniform sampler2D scene_texture;

uniform d3d_bloom
{
    highp vec4 bloom_params; // x: threshold, y: knee as a fraction of threshold
};

void main()
{
    vec2 uv = vec2(var_texcoord0.x, 1.0 - var_texcoord0.y);
    vec2 texel = 1.0 / vec2(textureSize(scene_texture, 0));

    vec3 color = texture(scene_texture, uv + vec2(-0.5, -0.5) * texel).rgb;
    color += texture(scene_texture, uv + vec2(0.5, -0.5) * texel).rgb;
    color += texture(scene_texture, uv + vec2(-0.5, 0.5) * texel).rgb;
    color += texture(scene_texture, uv + vec2(0.5, 0.5) * texel).rgb;
    color *= 0.25;

    float brightness = max(color.r, max(color.g, color.b));
    float threshold = bloom_params.x;
    float knee = threshold * bloom_params.y;
    float soft = clamp(brightness - threshold + knee, 0.0, 2.0 * knee);
    soft = soft * soft / (4.0 * knee + 1e-5);
    float contribution = max(soft, brightness - threshold) / max(brightness, 1e-5);
    color *= contribution;

    // Keep one very bright pixel (the sun disk) from dominating the chain.
    color = min(color, vec3(64.0));

    out_fragColor = vec4(color, 1.0);
}
