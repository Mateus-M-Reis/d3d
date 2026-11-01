#version 140

// Bloom upsample: 9-tap tent filter of the smaller mip, added into the larger
// mip with additive blending (ONE, ONE) by the render script.

in mediump vec2 var_texcoord0;

out vec4 out_fragColor;

uniform sampler2D source_texture;

void main()
{
    vec2 uv = vec2(var_texcoord0.x, 1.0 - var_texcoord0.y);
    vec2 texel = 1.0 / vec2(textureSize(source_texture, 0));

    vec3 color = texture(source_texture, uv).rgb * 4.0;
    color += 2.0 * texture(source_texture, uv + vec2(-texel.x, 0.0)).rgb;
    color += 2.0 * texture(source_texture, uv + vec2(texel.x, 0.0)).rgb;
    color += 2.0 * texture(source_texture, uv + vec2(0.0, -texel.y)).rgb;
    color += 2.0 * texture(source_texture, uv + vec2(0.0, texel.y)).rgb;
    color += texture(source_texture, uv + vec2(-texel.x, -texel.y)).rgb;
    color += texture(source_texture, uv + vec2(texel.x, -texel.y)).rgb;
    color += texture(source_texture, uv + vec2(-texel.x, texel.y)).rgb;
    color += texture(source_texture, uv + vec2(texel.x, texel.y)).rgb;

    out_fragColor = vec4(color / 16.0, 1.0);
}
