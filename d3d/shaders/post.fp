#version 140

// HDR presentation pass: bloom composite, exposure, ACES tone mapping and
// gamma encoding. Writes the LDR image that FXAA reads.

in mediump vec2 var_texcoord0;

out vec4 out_fragColor;

uniform sampler2D scene_texture;
uniform sampler2D bloom_texture;

uniform d3d_post
{
    mediump vec4 post_params;  // x: exposure, y: tonemap, z: gamma, w: vignette
    mediump vec4 bloom_params; // x: intensity; 0 disables the bloom sample
};

vec3 aces_fitted(vec3 x)
{
    const float a = 2.51;
    const float b = 0.03;
    const float c = 2.43;
    const float d = 0.59;
    const float e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

void main()
{
    // The generated fullscreen quad uses glTF's top-left UV convention,
    // while render-target textures are sampled bottom-left; flip V.
    vec2 uv = vec2(var_texcoord0.x, 1.0 - var_texcoord0.y);
    vec3 color = texture(scene_texture, uv).rgb;

    if (bloom_params.x > 0.0)
    {
        color += texture(bloom_texture, uv).rgb * bloom_params.x;
    }

    color *= post_params.x;

    if (post_params.y > 0.5)
    {
        color = aces_fitted(color);
    }

    float gamma = max(post_params.z, 1.0);
    color = pow(max(color, vec3(0.0)), vec3(1.0 / gamma));

    if (post_params.w > 0.0)
    {
        vec2 centered = var_texcoord0 * 2.0 - 1.0;
        float vignette = 1.0 - dot(centered, centered) * post_params.w;
        color *= clamp(vignette, 0.0, 1.0);
    }

    out_fragColor = vec4(color, 1.0);
}
