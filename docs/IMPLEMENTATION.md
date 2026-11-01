# Implementation notes

Status of the vertical slices, measured against `docs/ARCHITECTURE.md`.
Keep this file updated as milestones land.

## Implemented

| Area | Files |
| --- | --- |
| Frame graph | `d3d/d3d.render_script` |
| Configuration | `d3d/render/config.lua`, `[d3d]` section in `game.project` |
| CSM fitting | `d3d/render/csm.lua` |
| Targets | `d3d/render/targets.lua` |
| PBR shading | `d3d/shaders/pbr.vp`, `d3d/shaders/pbr.fp` |
| Normal mapping | derivative cotangent frame in `d3d/shaders/pbr.fp` |
| Shadow depth | `d3d/shaders/shadow_depth.*`, `d3d/materials/shadow_depth.material` |
| Sky | `d3d/shaders/sky.*`, `d3d/materials/sky.material` |
| Bloom | `d3d/shaders/post_bloom_*.fp`, `d3d/materials/post_bloom_*.material` |
| Tone mapping | `d3d/shaders/post.fp`, `d3d/materials/post.material` |
| FXAA | `d3d/shaders/post_fxaa.fp`, `d3d/materials/post_fxaa.material` |
| Example | `example/main.collection`, `example/*.script`, generated assets |
| Tooling | `scripts/build.sh`, `tools/generate_assets.py`, `tools/generate_collection.py` |

### Frame

1. Read the built-in camera component (`camera.get_view/get_projection/...`).
2. Fit three cascades to the camera frustum slices and the sun direction.
3. Render one depth-only target per cascade with a material override.
4. Render opaque models into an `RGBA16F` colour target with a depth texture.
5. Draw the procedural sky at the far plane with `LEQUAL` and no depth write, so
   it only shades pixels the scene left at the depth clear value.
6. Bloom: soft-knee prefilter the scene at half resolution, downsample to
   quarter and eighth, then add the smaller mips back with `ONE, ONE` blending.
7. Composite bloom, exposure, ACES and gamma into an `RGBA8` LDR target.
8. Run FXAA from the LDR target to the default framebuffer.
9. Draw GUI/text on top.

Shadows are sampled with a 3×3 PCF kernel, a slope-scaled normal bias and
caster-side back-face culling with a global polygon offset. The cascade centre
is snapped to the shadow texel grid to reduce shimmering.

Normal mapping uses a derivative-based cotangent frame, so meshes do not need a
tangent attribute. It is opt-in: set `material_params.z` to `1` after binding a
normal texture. The example ships a flat normal map and leaves the flag off.

The sky takes the camera right/up/forward basis and `tan(fov/2)` as material
constants rather than a matrix inverse. This avoids NDC depth-convention
differences between GL, Metal and Vulkan. Its horizon colour defaults to the fog
colour, so distant geometry dissolves into the sky without a seam.

Bloom targets and the LDR target are recreated together with the scene target
on resize. The final bloom result lives in the half-resolution mip; the tone
mapper samples it bilinearly and multiplies by `d3d.bloom_intensity`.

## Engine notes

- **Defold 1.14.0 only.** The project uses the modern shader pipeline
  (`#version 140`, SPIR-V), `render.set_camera`, `graphics.*` constants,
  texture-backed render targets and `LightBuffer`.
- The official directional-shadow example in the docs calls a four-argument
  `diffuse_lambert` overload that does not exist in the 1.14.0 built-in
  `lighting.glsl` (it has three arguments). d3d intentionally implements its own
  lighting and does not include `/builtins/materials/lighting.glsl`.
- `/builtins/assets/gltf/quad_2x2.gltf` does not exist in bob 1.14.0; only a
  1×1 `quad.gltf` is bundled. The example generates its own clip-space
  `fullscreen_quad.gltf`.
- Embedded **components** do not accept a `scale3` field in 1.14.0. The ground
  mesh is generated at its final size instead of scaling a cube.
- `graphics.TEXTURE_FORMAT_RGBA16F` is checked at target creation; the fallback
  is `RGBA` with clipping in the tone mapper.
- The post pass flips V before sampling the scene target. The generated
  fullscreen quad uses glTF's top-left UV convention, while render-target
  textures are sampled from the bottom-left. The sky pass uses the same
  convention to build its view ray (`ndc.y = 1 - 2 * texcoord.y`).
- Shadow casters use back-face culling plus polygon offset, matching the
  official directional-shadow example.
- `./scripts/build.sh` compiles resources but does not create `game.arcd`;
  add `--archive` when running `dmengine` from `build/default`.
- `dmengine` aborts in `dmCrash::InitializeCrash` when `$HOME` is read-only,
  because the crash extension cannot resolve the application-support path. Run
  it with a writable `HOME`/`XDG_DATA_HOME` (see the capture command below).

## Verification

The example was run with Defold 1.14.0 `dmengine` on desktop Linux using Mesa
llvmpipe under Xvfb at 1280×720. The capture in `docs/images/example.png`
confirms the scene orientation, the sky gradient and sun, the bloom halo, the
cascaded shadows and tone mapping.

```bash
# Reproduce the capture (writable HOME inside the workspace is required).
./scripts/build.sh --archive
Xvfb :99 -screen 0 1280x720x24 -nolisten tcp &
cd build/default
DISPLAY=:99 HOME=$PWD/../../.tools/tmp/home \
    XDG_DATA_HOME=$PWD/../../.tools/tmp/home/.local/share \
    LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe \
    ../../.tools/engine/dmengine &
sleep 8
DISPLAY=:99 import -window root ../../.tools/tmp/capture.png
```

Additional checks performed:

- **Sky orientation:** a debug sky shader encoded `ndc.y` and `direction.y` into
  the R/G channels; sampling the top and centre of the frame confirmed
  `texcoord0.y == 0` at the top and positive elevation at the top of the screen.
- **Bloom:** built once with `bloom_intensity = 2.5` and
  `bloom_threshold = 0.5`; the halo and overall haze grew as expected, proving
  the prefilter/downsample/upsample chain feeds the composite. The shipped
  values are `0.55` and `1.0`.
- **FXAA:** captured a static frame (`camera` and `sun` speed `0`) with FXAA on
  and off. Pixel differences were confined to geometry edges and the sky
  gradient, and a 3× crop showed the expected edge blending with the filter on.

This is a software OpenGL path, not a hardware-GPU smoke test. HTML5 and mobile
remain unverified.

## Known limitations (deliberately deferred)

- Only desktop Linux under software OpenGL has been verified; HTML5, mobile and
  hardware-GPU paths are untested.
- Normal mapping is opt-in and the example uses a flat normal map, so the
  feature is not visible in the default scene.
- One directional shadow caster; point/spot shadows are not rendered.
- Three separate depth targets (2048² in the example) instead of one atlas; the
  architecture calls for a 2×2 atlas in M2.
- Bloom uses three fixed mip levels; there are no quality tiers, lens dirt or
  anamorphic streaks.
- FXAA is the only anti-aliasing path: no MSAA or temporal AA.
- The sky is a stylised gradient with a sun disk, not atmospheric scattering;
  it does not receive fog or light from the scene.
- No IBL, SSAO or clustered lighting yet.
- Alpha blending is not a separate pass; only opaque/cutout materials.
- `MAX_LIGHT_COUNT` is 32 and must match `[light] max_count` in `game.project`.

## Next steps

1. Add quality tiers (bloom levels, shadow resolution/PCF width, FXAA on/off)
   and measure 1080p frame time on a hardware GPU.
2. Verify the frame on HTML5, mobile and a hardware GPU.
3. Add a shadow atlas and 5×5 PCF for the high tier.
4. Port the Scene3D camera rigs (first-person, orbit with input, photo mode) as
   scripts that drive the built-in camera component.
