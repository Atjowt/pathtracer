const Camera = @This();

const std = @import("std");

const Vec3 = @import("Vec3.zig");
const Ray = @import("Ray.zig");

/// The origin position of the camera in world space
position: Vec3,

yaw: f32,
pitch: f32,

/// How far ahead the viewport sits in front of the camera
focal_length: f32,

/// The vertical field of view
field_of_view: f32,

/// The ratio of viewport width to height
aspect_ratio: f32,

pub const world_up: Vec3 = .{ .x = 0.0, .y = 0.0, .z = 1.0 };
pub const world_right: Vec3 = .{ .x = 1.0, .y = 0.0, .z = 0.0 };
pub const world_forward: Vec3 = .{ .x = 0.0, .y = 1.0, .z = 0.0 };

pub fn forward(camera: Camera) Vec3 {
    const cos_yaw = @cos(camera.yaw);
    const sin_yaw = @sin(camera.yaw);
    const sin_pitch = @sin(camera.pitch);
    const cos_pitch = @cos(camera.pitch);
    return .{
        .x = cos_yaw * cos_pitch,
        .y = sin_yaw * cos_pitch,
        .z = sin_pitch,
    };
}

pub fn right(camera: Camera) Vec3 {
    const result = camera.forward().cross(world_up);
    if (result.magnitudeSqr() < 1e-6) {
        return world_right;
    }
    return result.normalize();
}

pub fn up(camera: Camera) Vec3 {
    return camera.right().cross(camera.forward()).normalize();
}

/// Height of the sensor area in world units
pub fn sensorHeightWorld(camera: Camera) f32 {
    return 2.0 * camera.focal_length * std.math.tan(camera.field_of_view / 2.0);
}

/// Width of the sensor area in world units
pub fn sensorWidthWorld(camera: Camera) f32 {
    return camera.aspect_ratio * camera.sensorHeightWorld();
}

/// Sensor coordinates [-1, 1] to world coordinates
pub fn sensorToWorld(camera: Camera, x: f32, y: f32) Vec3 {
    const center = camera.position.add(camera.forward().scale(camera.focal_length));
    const horizontal = camera.right().scale(x * 0.5 * camera.sensorWidthWorld());
    const vertical = camera.up().scale(y * 0.5 * camera.sensorHeightWorld());
    return center.add(horizontal).add(vertical);
}

/// Shoots a ray through a point on the sensor, given in sensor [-1, 1] coordinates.
pub fn ray(camera: Camera, x: f32, y: f32) Ray {
    const from = camera.position;
    const to = camera.sensorToWorld(x, y);
    return .fromTo(from, to);
}
