#version 140

// Procedural sky: a zenith/horizon gradient, a bright sun disk and a warm
// glow. Output is linear HDR so the sun blooms in the post chain.

in mediump vec2 var_texcoord0;

out vec4 out_fragColor;

uniform d3d_sky
{
    highp vec4 sky_params;        // x: horizon power, y: sun radiance,
                                  // z: glow strength, w: sun radius (radians)
    highp vec4 sky_zenith;
    highp vec4 sky_horizon;
    highp vec4 sky_ground;
    highp vec4 sky_sun_color;
    highp vec4 sun_direction;     // xyz: direction towards the sun
    highp vec4 sky_basis_right;   // xyz: camera right, w: tan(fov/2) * aspect
    highp vec4 sky_basis_up;      // xyz: camera up, w: tan(fov/2)
    highp vec4 sky_basis_forward; // xyz: camera forward
};

void main()
{
    // texcoord0 has v = 0 at the top of the screen (glTF convention); flip it
    // to build view NDC with y pointing up.
    vec2 ndc = vec2(var_texcoord0.x * 2.0 - 1.0, 1.0 - var_texcoord0.y * 2.0);
    vec3 direction = sky_basis_forward.xyz
        + sky_basis_right.xyz * (ndc.x * sky_basis_right.w)
        + sky_basis_up.xyz * (ndc.y * sky_basis_up.w);
    direction = normalize(direction);

    float up = clamp(direction.y, 0.0, 1.0);
    float horizon = pow(1.0 - up, max(sky_params.x, 0.01));
    vec3 color = mix(sky_zenith.rgb, sky_horizon.rgb, horizon);

    vec3 sun_dir = normalize(sun_direction.xyz);
    float sun_dot = clamp(dot(direction, sun_dir), -1.0, 1.0);

    // A uniform angular disk, plus a glow that warms the horizon.
    float sun_angle = acos(sun_dot);
    float disk = 1.0 - smoothstep(sky_params.w, sky_params.w * 1.35, sun_angle);
    float sun_power = max(sun_dot, 0.0);
    float glow = pow(sun_power, 8.0) * 0.10 + pow(sun_power, 256.0) * 0.90;
    color += sky_sun_color.rgb * (disk * sky_params.y + glow * sky_params.z);

    // Fade to the ground colour below the horizon so the sky does not end in a
    // hard line where the ground plane stops.
    float below = smoothstep(0.0, 0.08, -direction.y);
    color = mix(color, sky_ground.rgb, below);

    out_fragColor = vec4(color, 1.0);
}
