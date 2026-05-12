const Ray = @This();

const std = @import("std");

const Vec3 = @import("Vec3.zig");

origin: Vec3,
direction: Vec3,

pub fn fromTo(from: Vec3, to: Vec3) Ray {
    return .{
        .origin = from,
        .direction = to.sub(from).normalize(),
    };
}

pub fn at(ray: Ray, distance: f32) Vec3 {
    return ray.origin.add(ray.direction.scale(distance));
}
