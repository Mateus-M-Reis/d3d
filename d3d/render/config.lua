-- d3d render configuration.
--
-- Values are read from game.project under the [d3d] section so a project can
-- tune the pipeline without touching Lua. Defaults keep the example working
-- even when the section is absent.

local config = {}

config.camera = sys.get_config_string("d3d.camera", "main:/camera#camera")
config.hdr = sys.get_config_number("d3d.hdr", 1) > 0
config.shadows = sys.get_config_number("d3d.shadows", 1) > 0
config.cascade_count = math.floor(sys.get_config_number("d3d.cascades", 3))
config.shadow_resolution = math.floor(sys.get_config_number("d3d.shadow_resolution", 1024))
config.shadow_lambda = sys.get_config_number("d3d.shadow_lambda", 0.75)
config.shadow_bias = sys.get_config_number("d3d.shadow_bias", 0.0008)
config.shadow_slope_bias = sys.get_config_number("d3d.shadow_slope_bias", 0.003)
config.exposure = sys.get_config_number("d3d.exposure", 1.0)
config.fog_density = sys.get_config_number("d3d.fog_density", 0.012)
config.fog_color_red = sys.get_config_number("d3d.fog_red", 0.42)
config.fog_color_green = sys.get_config_number("d3d.fog_green", 0.50)
config.fog_color_blue = sys.get_config_number("d3d.fog_blue", 0.62)
config.clear_red = sys.get_config_number("d3d.clear_red", 0.05)
config.clear_green = sys.get_config_number("d3d.clear_green", 0.06)
config.clear_blue = sys.get_config_number("d3d.clear_blue", 0.08)

-- Sky. The horizon defaults to the fog colour so distant geometry dissolves
-- into the sky instead of meeting a visible seam.
config.sky = sys.get_config_number("d3d.sky", 1) > 0
config.sky_horizon_power = sys.get_config_number("d3d.sky_horizon_power", 5.0)
config.sky_sun_intensity = sys.get_config_number("d3d.sky_sun_intensity", 60.0)
config.sky_sun_angle = sys.get_config_number("d3d.sky_sun_angle", 2.0)
config.sky_glow = sys.get_config_number("d3d.sky_glow", 0.5)
config.sky_zenith_red = sys.get_config_number("d3d.sky_zenith_red", 0.05)
config.sky_zenith_green = sys.get_config_number("d3d.sky_zenith_green", 0.11)
config.sky_zenith_blue = sys.get_config_number("d3d.sky_zenith_blue", 0.30)
config.sky_horizon_red = sys.get_config_number("d3d.sky_horizon_red", config.fog_color_red)
config.sky_horizon_green = sys.get_config_number("d3d.sky_horizon_green", config.fog_color_green)
config.sky_horizon_blue = sys.get_config_number("d3d.sky_horizon_blue", config.fog_color_blue)
config.sky_ground_red = sys.get_config_number("d3d.sky_ground_red", 0.07)
config.sky_ground_green = sys.get_config_number("d3d.sky_ground_green", 0.08)
config.sky_ground_blue = sys.get_config_number("d3d.sky_ground_blue", 0.09)
config.sky_sun_red = sys.get_config_number("d3d.sky_sun_red", 1.0)
config.sky_sun_green = sys.get_config_number("d3d.sky_sun_green", 0.86)
config.sky_sun_blue = sys.get_config_number("d3d.sky_sun_blue", 0.68)

-- Bloom: soft-knee threshold, three additive mip levels, then a scaled
-- composite in the tone-mapping pass.
config.bloom = sys.get_config_number("d3d.bloom", 1) > 0
config.bloom_threshold = sys.get_config_number("d3d.bloom_threshold", 1.0)
config.bloom_knee = sys.get_config_number("d3d.bloom_knee", 0.5)
config.bloom_intensity = sys.get_config_number("d3d.bloom_intensity", 0.55)
config.bloom_levels = 3

-- FXAA runs on the gamma-encoded LDR image and can be toggled off at runtime.
config.fxaa = sys.get_config_number("d3d.fxaa", 1) > 0

config.cascade_count = math.max(1, math.min(3, config.cascade_count))
config.shadow_resolution = math.max(256, config.shadow_resolution)
config.bloom_knee = math.max(0.0, config.bloom_knee)
config.bloom_intensity = math.max(0.0, config.bloom_intensity)
config.sky_sun_angle = math.max(0.1, config.sky_sun_angle)

return config
