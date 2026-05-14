const Skybox = @This();

const std = @import("std");

const Vec3 = @import("Vec3.zig");

up: Vec3,

zenith_color: Vec3 = .{ .x = 0.02, .y = 0.08, .z = 0.20 },

horizon_color: Vec3 = .{ .x = 0.05, .y = 0.08, .z = 0.10 },

ground_color: Vec3 = .{ .x = 0.02, .y = 0.02, .z = 0.02 },

sky_intensity: f32 = 1.0,

sun_direction: Vec3 = .{ .x = 0.4, .y = 0.7, .z = 0.7 },

sun_color: Vec3 = .{ .x = 10.0, .y = 8.5, .z = 6.0 },

sun_sharpness: f32 = 512.0,

sun_glow_intensity: f32 = 0.3,

sun_glow_sharpness: f32 = 32.0,

horizon_exponent: f32 = 4.0,

pub fn sample(skybox: Skybox, direction: Vec3) Vec3 {
    const dir = direction.normalize();
    const elevation = dir.dot(skybox.up);

    const horizon_fac = std.math.pow(f32, @max(0.0, 1.0 - @abs(elevation)), skybox.horizon_exponent);

    const sky: Vec3 = if (elevation >= 0.0)
        .lerp(skybox.zenith_color, skybox.horizon_color, horizon_fac)
    else
        .lerp(skybox.ground_color, skybox.horizon_color, std.math.pow(f32, 1.0 + elevation, 2.0));

    const sun_dir = skybox.sun_direction.normalize();
    const sun_dot = dir.dot(sun_dir);
    const sun_disc = std.math.pow(f32, @max(0.0, sun_dot), skybox.sun_sharpness);
    const sun_glow = std.math.pow(f32, @max(0.0, sun_dot), skybox.sun_glow_sharpness) * skybox.sun_glow_intensity;

    const sky_hdr = sky.scale(skybox.sky_intensity);
    return sky_hdr.add(skybox.sun_color.scale(sun_disc + sun_glow));
}
