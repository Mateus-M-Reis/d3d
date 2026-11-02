-- d3d render configuration.
--
-- Values are read from game.project under the [d3d] section so a project can
-- tune the pipeline without touching Lua. Defaults keep the example working
-- even when the section is absent.
--
-- Quality tiers set the expensive knobs (shadow map size, cascade count, PCF
-- width, bloom levels, FXAA). Every tiered value can still be overridden by its
-- own d3d.* key, so a project can start from a tier and tune one setting.

local config = {}

local QUALITY_PRESETS = {
    low = {
        shadows = false,
        cascades = 1,
        shadow_resolution = 1024,
        shadow_pcf = 1,
        bloom = false,
        bloom_levels = 0,
        fxaa = false,
    },
    medium = {
        shadows = true,
        cascades = 2,
        shadow_resolution = 1536,
        shadow_pcf = 3,
        bloom = true,
        bloom_levels = 2,
        fxaa = true,
    },
    high = {
        shadows = true,
        cascades = 3,
        shadow_resolution = 2048,
        shadow_pcf = 5,
        bloom = true,
        bloom_levels = 3,
        fxaa = true,
    },
}

local function number(key, default)
    return sys.get_config_number(key, default)
end

local function bool(key, default)
    return sys.get_config_number(key, default and 1 or 0) > 0
end

local requested_quality = sys.get_config_string("d3d.quality", "high")
local quality = string.lower(requested_quality)
local preset = QUALITY_PRESETS[quality]
if not preset then
    print("d3d: unknown quality '" .. requested_quality .. "', falling back to high")
    quality = "high"
    preset = QUALITY_PRESETS.high
end
config.quality = quality

config.camera = sys.get_config_string("d3d.camera", "main:/camera#camera")
config.hdr = bool("d3d.hdr", true)
config.shadows = bool("d3d.shadows", preset.shadows)
config.cascade_count = math.floor(number("d3d.cascades", preset.cascades))
config.shadow_resolution = math.floor(
    number("d3d.shadow_resolution", preset.shadow_resolution)
)
config.shadow_pcf = math.floor(number("d3d.shadow_pcf", preset.shadow_pcf))
config.shadow_lambda = number("d3d.shadow_lambda", 0.75)
config.shadow_bias = number("d3d.shadow_bias", 0.0008)
config.shadow_slope_bias = number("d3d.shadow_slope_bias", 0.003)
config.exposure = number("d3d.exposure", 1.0)
config.fog_density = number("d3d.fog_density", 0.012)
config.fog_color_red = number("d3d.fog_red", 0.42)
config.fog_color_green = number("d3d.fog_green", 0.50)
config.fog_color_blue = number("d3d.fog_blue", 0.62)
config.clear_red = number("d3d.clear_red", 0.05)
config.clear_green = number("d3d.clear_green", 0.06)
config.clear_blue = number("d3d.clear_blue", 0.08)

-- Sky. The horizon defaults to the fog colour so distant geometry dissolves
-- into the sky instead of meeting a visible seam.
config.sky = bool("d3d.sky", true)
config.sky_horizon_power = number("d3d.sky_horizon_power", 5.0)
config.sky_sun_intensity = number("d3d.sky_sun_intensity", 60.0)
config.sky_sun_angle = number("d3d.sky_sun_angle", 2.0)
config.sky_glow = number("d3d.sky_glow", 0.5)
config.sky_zenith_red = number("d3d.sky_zenith_red", 0.05)
config.sky_zenith_green = number("d3d.sky_zenith_green", 0.11)
config.sky_zenith_blue = number("d3d.sky_zenith_blue", 0.30)
config.sky_horizon_red = number("d3d.sky_horizon_red", config.fog_color_red)
config.sky_horizon_green = number("d3d.sky_horizon_green", config.fog_color_green)
config.sky_horizon_blue = number("d3d.sky_horizon_blue", config.fog_color_blue)
config.sky_ground_red = number("d3d.sky_ground_red", 0.07)
config.sky_ground_green = number("d3d.sky_ground_green", 0.08)
config.sky_ground_blue = number("d3d.sky_ground_blue", 0.09)
config.sky_sun_red = number("d3d.sky_sun_red", 1.0)
config.sky_sun_green = number("d3d.sky_sun_green", 0.86)
config.sky_sun_blue = number("d3d.sky_sun_blue", 0.68)

-- Bloom: soft-knee threshold, configurable mip count, then a scaled composite
-- in the tone-mapping pass.
config.bloom = bool("d3d.bloom", preset.bloom)
config.bloom_levels = math.floor(number("d3d.bloom_levels", preset.bloom_levels))
config.bloom_threshold = number("d3d.bloom_threshold", 1.0)
config.bloom_knee = number("d3d.bloom_knee", 0.5)
config.bloom_intensity = number("d3d.bloom_intensity", 0.55)

-- FXAA runs on the gamma-encoded LDR image.
config.fxaa = bool("d3d.fxaa", preset.fxaa)

-- Prints one line per second with tier and frame time; used for benchmarks.
config.stats = bool("d3d.stats", false)

config.cascade_count = math.max(1, math.min(3, config.cascade_count))
config.shadow_resolution = math.max(256, config.shadow_resolution)
config.shadow_pcf = math.max(1, math.min(5, config.shadow_pcf))
if config.shadow_pcf >= 4 then
    config.shadow_pcf = 5
elseif config.shadow_pcf >= 2 then
    config.shadow_pcf = 3
else
    config.shadow_pcf = 1
end

config.bloom_levels = math.max(0, math.min(3, config.bloom_levels))
if config.bloom_levels == 0 then
    config.bloom = false
end

config.bloom_knee = math.max(0.0, config.bloom_knee)
config.bloom_intensity = math.max(0.0, config.bloom_intensity)
config.sky_sun_angle = math.max(0.1, config.sky_sun_angle)

return config
