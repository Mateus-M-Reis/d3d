#version 140

// Bloom downsample: 2x2 box filter into the next (half-size) mip.

in mediump vec2 var_texcoord0;

out vec4 out_fragColor;

uniform sampler2D source_texture;

void main()
{
    vec2 uv = vec2(var_texcoord0.x, 1.0 - var_texcoord0.y);
    vec2 texel = 1.0 / vec2(textureSize(source_texture, 0));

    vec3 color = texture(source_texture, uv + vec2(-0.5, -0.5) * texel).rgb;
    color += texture(source_texture, uv + vec2(0.5, -0.5) * texel).rgb;
    color += texture(source_texture, uv + vec2(-0.5, 0.5) * texel).rgb;
    color += texture(source_texture, uv + vec2(0.5, 0.5) * texel).rgb;

    out_fragColor = vec4(color * 0.25, 1.0);
}
