const Transform = @This();

const std = @import("std");
const Vec3 = @import("Vec3.zig");
const Ray = @import("Ray.zig");

translation: Vec3 = .zero,
scale: Vec3 = .one,
rotation: struct { yaw: f32, pitch: f32 } = .{ .yaw = 0.0, .pitch = 0.0 },
// rotate: struct { axis: Vec3, angle: f32 } = .{ .axis = Camera.world_up, .angle = 0.0 },

pub fn apply(transform: Transform, v: Vec3) Vec3 {
    var result = v;

    // Scale
    result = .{
        .x = result.x * transform.scale.x,
        .y = result.y * transform.scale.y,
        .z = result.z * transform.scale.z,
    };

    // Rotate: yaw (around +Z)
    const cos_yaw = @cos(transform.rotation.yaw);
    const sin_yaw = @sin(transform.rotation.yaw);
    result = .{
        .x = result.x * cos_yaw + result.y * sin_yaw,
        .y = -result.x * sin_yaw + result.y * cos_yaw,
        .z = result.z,
    };

    // Rotate: pitch (around +X)
    const cos_pitch = @cos(transform.rotation.pitch);
    const sin_pitch = @sin(transform.rotation.pitch);
    result = .{
        .x = result.x,
        .y = result.z * sin_pitch + result.y * cos_pitch,
        .z = result.z * cos_pitch - result.y * sin_pitch,
    };

    // Translate
    result = .{
        .x = result.x + transform.translation.x,
        .y = result.y + transform.translation.y,
        .z = result.z + transform.translation.z,
    };

    return result;
}

pub fn revert(transform: Transform, v: Vec3) Vec3 {
    const inverse: Transform = .{
        .translation = transform.translation.negate(),
        .scale = .div(.one, transform.scale),
        .rotation = .{
            .yaw = -transform.rotation.yaw,
            .pitch = -transform.rotation.pitch,
        },
    };

    var result = v;

    // Un-Translate
    result = .{
        .x = result.x + inverse.translation.x,
        .y = result.y + inverse.translation.y,
        .z = result.z + inverse.translation.z,
    };

    // Un-Rotate: pitch (around +X)
    const cos_pitch = @cos(inverse.rotation.pitch);
    const sin_pitch = @sin(inverse.rotation.pitch);
    result = .{
        .x = result.x,
        .y = result.z * sin_pitch + result.y * cos_pitch,
        .z = result.z * cos_pitch - result.y * sin_pitch,
    };

    // Un-Rotate: yaw (around +Z)
    const cos_yaw = @cos(inverse.rotation.yaw);
    const sin_yaw = @sin(inverse.rotation.yaw);
    result = .{
        .x = result.x * cos_yaw + result.y * sin_yaw,
        .y = -result.x * sin_yaw + result.y * cos_yaw,
        .z = result.z,
    };

    // Un-Scale
    result = .{
        .x = result.x * inverse.scale.x,
        .y = result.y * inverse.scale.y,
        .z = result.z * inverse.scale.z,
    };

    return result;
}

pub fn applyToRay(transform: Transform, ray: Ray) Ray {
    const origin = ray.origin;
    const direction = ray.direction;
    const destination = origin.add(direction);
    const new_origin = transform.revert(origin);
    const new_destination = transform.revert(destination);
    const new_direction = new_destination.sub(new_origin);
    return .{
        .origin = new_origin,
        .direction = new_direction,
    };
}

pub fn applyToNormal(transform: Transform, n: Vec3) Vec3 {
    // Same as apply() but skip scale and translation
    const cos_yaw = @cos(transform.rotation.yaw);
    const sin_yaw = @sin(transform.rotation.yaw);
    // var result: Vec3 = .{
    //     .x = n.x * cos_yaw - n.y * sin_yaw,
    //     .y = n.x * sin_yaw + n.y * cos_yaw,
    //     .z = n.z,
    // };
    var result: Vec3 = .{
        .x = n.x * cos_yaw + n.y * sin_yaw,
        .y = -n.x * sin_yaw + n.y * cos_yaw,
        .z = n.z,
    };
    const cos_pitch = @cos(transform.rotation.pitch);
    const sin_pitch = @sin(transform.rotation.pitch);
    result = .{
        .x = result.x,
        .y = result.z * sin_pitch + result.y * cos_pitch,
        .z = result.z * cos_pitch - result.y * sin_pitch,
    };
    return result;
}
