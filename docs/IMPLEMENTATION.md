# Implementation notes

Status of the vertical slices, measured against `docs/ARCHITECTURE.md`.
Keep this file updated as milestones land.

## Implemented

| Area | Files |
| --- | --- |
| Frame graph | `d3d/d3d.render_script` |
| Quality tiers | `d3d/render/config.lua`, `d3d/d3d.render_script` |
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
| Camera rigs | `d3d/camera/camera_{orbit,fp,follow,photo}.script`, `d3d/camera/camera_math.lua` |
| Camera prefabs | `d3d/prefabs/camera_{orbit,fp,photo}.go` |
| Example | `example/main.collection`, `example/*.script`, generated assets |
| Tooling | `scripts/build.sh`, `tools/generate_assets.py`, `tools/generate_collection.py` |

### Frame

1. Read the built-in camera component (`camera.get_view/get_projection/...`).
2. Fit one to three cascades to the camera frustum slices and the sun direction,
   according to the selected quality tier or explicit overrides.
3. Render one depth-only target per cascade with a material override.
4. Render opaque models into an `RGBA16F` colour target with a depth texture.
5. Draw the procedural sky at the far plane with `LEQUAL` and no depth write, so
   it only shades pixels the scene left at the depth clear value.
6. Bloom, when enabled: soft-knee prefilter the scene at half resolution,
   downsample through the configured number of levels, then add the smaller mips
   back with `ONE, ONE` blending.
7. Composite bloom, exposure, ACES and gamma into an `RGBA8` LDR target.
8. Run FXAA from the LDR target to the default framebuffer (pass-through when
   the tier disables it).
9. Draw GUI/text on top.

Shadows are sampled with a 1×1, 3×3 or 5×5 PCF kernel selected by the tier (or
`d3d.shadow_pcf`), with a slope-scaled normal bias and caster-side back-face
culling plus a global polygon offset. The cascade centre is snapped to the
shadow texel grid to reduce shimmering.

Normal mapping uses a derivative-based cotangent frame, so meshes do not need a
tangent attribute. It is opt-in: set `material_params.z` to `1` after binding a
normal texture. The example ships a flat normal map and leaves the flag off.

The sky takes the camera right/up/forward basis and `tan(fov/2)` as material
constants rather than a matrix inverse. This avoids NDC depth-convention
differences between GL, Metal and Vulkan. Its horizon colour defaults to the fog
colour, so distant geometry dissolves into the sky without a seam.

Bloom targets and the LDR target are recreated together with the scene target
on resize. The final bloom result lives in the first bloom mip; the tone mapper
samples it bilinearly and multiplies by `d3d.bloom_intensity`.

### Quality tiers

`config.lua` resolves `d3d.quality` (`low`, `medium`, `high`; default `high`)
into a preset at startup. Presets set shadows, cascade count, shadow resolution,
PCF width, bloom levels and FXAA. Each of those values can still be overridden
by its own `d3d.*` key, so a project can start from a tier and tune one setting.
The full preset table is in `README.md`.

An unknown tier prints a warning and falls back to `high`. Values are clamped:
cascades 1–3, shadow resolution at least 256, PCF 1/3/5 and bloom levels 0–3.
Setting `d3d.bloom_levels = 0` also disables bloom. `d3d.stats = 1` prints the
resolved tier and frame time once per second for benchmark runs; it is off by
default.

### Camera rigs

Camera rigs are scripts beside the built-in camera component, not a parallel
camera system: the component still supplies the view and projection matrices,
and the render script still reads the URL from `d3d.camera`. `camera_math.lua`
keeps the yaw/pitch convention (`0` looks down `-Z`, positive pitch looks up) in
one place.

- `camera_orbit.script` orbits a world-space target, with drag rotation, wheel
  zoom and an optional auto-orbit speed.
- `camera_fp.script` walks on the horizontal plane, with Q/E vertical movement,
  Shift sprint and drag-to-look.
- `camera_follow.script` damps toward a target's back offset, leads by a short
  look-ahead and derives its rotation from the point it looks at.
- `camera_photo.script` is a smooth free-fly camera with a wheel-adjusted base
  speed for captures.

`d3d/prefabs/camera_{orbit,fp,photo}.go` bundle a rig with a camera component.
The follow rig needs a target URL, so it ships as a script only. The example
collection now instantiates the orbit prefab and overrides `target`, `distance`,
`pitch` and `auto_orbit_speed` through `component_properties`.

Pointer movement is read from `action.dx`/`action.dy`. Defold only dispatches
pointer movement when a mouse trigger is bound, so the documentation calls that
out. There is no pointer lock in 1.14; the rigs use drag-to-look instead. The
orbit and follow rigs deliberately do not ray-cast a collision boom.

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
- `render.clear()` obeys the **depth write mask**. The post/FXAA passes leave
  depth writes disabled, so `render_scene()` enables the mask *before* clearing
  the scene target. Without that, stale depth accumulates and blocks the sky and
  geometry on every frame; the shadow pass used to hide the bug by enabling the
  mask as a side effect.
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
- **Quality tiers:** after the depth-clear fix, `low`, `medium` and `high` were
  each built and captured under the same harness. The logs reported the expected
  cascade, PCF, bloom and FXAA settings, and high with `d3d.shadows = 0` was
  used as the regression test for the shadowless path.
- **Camera prefab:** the example collection was changed from an embedded camera
  game object to an instance of `d3d/prefabs/camera_orbit.go`, with the orbit
  properties overridden at the instance. A fresh `--archive` build captured the
  same scene at 1280×720 under a headless cage/pixman session, confirming the
  prefab, script component and camera component resolve and that the auto-orbit
  still runs. A second headless session instantiated the first-person and photo
  prefabs and an embedded follow rig alongside the orbit camera; all four
  initialised and updated without script errors. Input-driven behaviour was not
  exercised, so the rigs pass `luajit -bl`, bob and startup/update, not an
  interactive control test.

This is a software OpenGL path, not a hardware-GPU smoke test. HTML5 and mobile
remain unverified.

## Known limitations (deliberately deferred)

- Only desktop Linux under software OpenGL has been verified; HTML5, mobile and
  hardware-GPU paths are untested.
- Normal mapping is opt-in and the example uses a flat normal map, so the
  feature is not visible in the default scene.
- One directional shadow caster; point/spot shadows are not rendered.
- Three separate depth targets (2048² in the example) instead of one atlas; the
  architecture calls for a 2×2 atlas.
- Bloom supports 0–3 levels but has no lens dirt or anamorphic streaks.
- Quality tiers are resolved at startup; there is no runtime quality switch or
  device-based default yet.
- FXAA is the only anti-aliasing path: no MSAA or temporal AA.
- The sky is a stylised gradient with a sun disk, not atmospheric scattering;
  it does not receive fog or light from the scene.
- No IBL, SSAO or clustered lighting yet.
- Alpha blending is not a separate pass; only opaque/cutout materials.
- `MAX_LIGHT_COUNT` is 32 and must match `[light] max_count` in `game.project`.
- Camera rigs use drag-to-look because Defold 1.14 has no pointer-lock API. The
  orbit and follow rigs have no collision-aware boom. All four rigs were
  instantiated and updated headlessly, but the input-driven paths were not
  exercised interactively.

## Next steps

1. Measure 1080p frame time on a hardware GPU and verify the frame on HTML5 and
   mobile; the current numbers come from Mesa llvmpipe.
2. Add a 2×2 shadow atlas and cutout/skinned shadow variants.
3. Add IBL (irradiance cubemap, prefiltered specular chain, BRDF LUT) and the
   debug views, then finish the M3 manual.
4. Add runtime quality switching and device-based tier defaults.
