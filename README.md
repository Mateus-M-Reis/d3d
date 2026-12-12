# d3d

**A complete, modular 3D extension for the [Defold](https://defold.com) game engine.**

d3d packages the rendering pipeline, PBR materials, lighting, shadows, cameras
and gameplay-ready prefabs that a 3D game needs, so a project can start at
"beautiful 3D scene" instead of "empty render script".

> Status: **M2 vertical slice plus the first M3 camera slice**. HDR PBR
> shading, cascaded directional shadows, quality tiers, a procedural sky, bloom,
> ACES tone mapping, FXAA, four camera rigs and camera prefabs compile with
> Defold 1.14.0. The example has been verified on desktop Linux under software
> OpenGL; HTML5, mobile and hardware GPUs are next.

![d3d example: PBR cubes under a procedural sky with a blooming sun](docs/images/example.png)

## What works today

- HDR forward renderer (`RGBA16F` scene target, linear lighting).
- Metallic-roughness PBR: GGX distribution, Smith visibility, Schlick Fresnel.
- Derivative-based normal mapping, opt-in through the PBR material constant.
- Defold `LightBuffer` integration: ambient, directional, point and spot lights.
- One to three cascaded directional shadow maps (tier-dependent), with 1×1, 3×3
  or 5×5 PCF, normal-offset bias and texel-snapped cascade fitting.
- Distance fog that meets the sky at the horizon.
- Procedural sky: zenith/horizon gradient, angular sun disk and glow, drawn
  depth-tested so it only shades uncovered pixels.
- Configurable bloom: 0–3 levels of soft-knee prefilter, box downsample and
  additive tent upsample, composited in the tone mapper.
- ACES tone mapping + gamma into an LDR target, then FXAA 3.11 to the
  backbuffer.
- Quality tiers (`low`, `medium`, `high`) that select shadows, cascade count,
  shadow resolution, PCF width, bloom levels and FXAA. Every tier default can
  still be overridden by its own `d3d.*` key.
- Camera rigs for orbit, first-person, follow and free-fly photo modes, plus
  ready-to-use camera prefabs. See `docs/CAMERAS.md`.
- A self-contained example: orbit camera prefab, moving sun, coloured cubes, a
  120 m ground plane and checker-textured PBR material.

## Quick start

Requirements: **Defold 1.14+** (modern shader pipeline) and Python 3 only if you
want to regenerate the binary assets.

```bash
# Build headlessly (downloads a pinned JDK 25 + bob.jar into .tools/)
./scripts/build.sh

# Or open game.project in the Defold editor and press Build & Run.
```

The example auto-orbits the camera and slowly rotates the sun so the sky, the
blooming sun and the cascaded shadows are visible immediately. The camera is an
instance of `d3d/prefabs/camera_orbit.go`; `docs/CAMERAS.md` covers the other
rigs and the input bindings they expect.

### Quality tiers

Set `d3d.quality` in the `[d3d]` section of `game.project`:

| Tier | Shadows | Cascades | Shadow map | PCF | Bloom | FXAA |
| --- | --- | --- | --- | --- | --- | --- |
| `low` | off | 1 | 1024² | 1×1 | off | off |
| `medium` | on | 2 | 1536² | 3×3 | 2 levels | on |
| `high` (default) | on | 3 | 2048² | 5×5 | 3 levels | on |

Every tier value can be overridden by its own key, for example
`d3d.shadows = 0`, `d3d.cascades = 1`, `d3d.shadow_pcf = 3`,
`d3d.bloom_levels = 2` or `d3d.fxaa = 0`. Set `d3d.stats = 1` to print the
selected tier and frame time once per second during benchmarks; it is off by
default.

## Repository layout

```
d3d/                 the library: render script, shaders, materials, modules
d3d/camera/          orbit, first-person, follow and photo camera rigs
d3d/prefabs/         camera prefabs with the built-in camera component
example/             the Defold project used to develop and demo the library
docs/                architecture, research notes, offline Defold documentation
docs/defold/         official Defold docs mirror (see its README)
scripts/             docs sync and headless build
tools/               reproducible asset / collection generators
game.project         the example project (or add d3d/ as a library dependency)
```

### Pipeline at a glance

```
shadow cascades (1–3 × depth) → HDR scene (RGBA16F + depth) + sky
    → bloom (0–3 levels, 1/2 to 1/8 res) → ACES tonemap + gamma (LDR)
    → FXAA (optional) → GUI
```

The render script reads the built-in camera component and light components; no
parallel camera or light system is introduced. See `docs/ARCHITECTURE.md`.

## Documentation

- `docs/ARCHITECTURE.md` — frame graph, module layout, conventions, milestones.
- `docs/RESEARCH.md` — what d3d takes from Scene3D and Illumination, and why.
- `docs/CAMERAS.md` — camera rigs, prefabs, input actions and properties.
- `docs/IMPLEMENTATION.md` — what the M2/M3 slices do and what is still missing.
- `docs/defold/` — 444 official Defold manual/API/example pages, offline.

## Why

Defold ships excellent low-level 3D building blocks — model and mesh components,
a camera component, light components with a `LightBuffer`, glTF/PBR material
data, render targets and compute shaders — but it intentionally leaves the
render pipeline and the higher-level 3D workflow to the developer.

Two community projects show the two halves of the problem:

| Project | Strength | Gap |
| --- | --- | --- |
| [Scene3D](https://github.com/indiesoftby/defold-scene3d) | Cameras, controls, character/car controllers, prefabs, shadow experiments | Lighting is basic; materials are stylised, not PBR |
| [Illumination](https://github.com/astrochili/defold-illumination) | Ready-to-use forward lighting with many point/spot lights, normal/specular maps, fog | No render script, no shadows, no PBR, no post-processing |

d3d combines those strengths on top of the *current* Defold feature set, rather
than reimplementing what the engine now provides.

## Goals

- **Modern pipeline** — HDR forward rendering, PBR metallic-roughness,
  image-based lighting, shadow atlas, tone mapping and a small post FX stack.
- **Scalable lighting** — use Defold's light components, with clustered
  light culling when a scene needs more lights than a naive forward loop can
  afford.
- **Batteries included** — camera rigs, first-person/orbit/follow controllers,
  skybox, fog, debug views and photo mode.
- **Editor-first** — everything usable from the Defold editor with prefabs and
  sensible defaults; no custom build step for the common case.
- **Portable** — desktop, mobile and HTML5. No platform-specific code in the
  core path.
- **Documented** — a complete manual, API reference and runnable examples.

## References

The two reference projects are kept locally for study and are **not** part of
the build or of this repository's history:

- `defold-scene3d-main/` — MIT, Indiesoft LLC
- `defold-illumination-master/` — MIT, Roman Silin

They are listed in `.gitignore`. See `docs/RESEARCH.md` for the analysis.

## License

TBD.
