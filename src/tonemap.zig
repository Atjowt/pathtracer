const std = @import("std");

const Vec3 = @import("Vec3.zig");

pub fn reinhard(color: Vec3) Vec3 {
    return .{
        .x = reinhard1(color.x),
        .y = reinhard1(color.y),
        .z = reinhard1(color.z),
    };
}

fn reinhard1(x: f32) f32 {
    return x / (x + 1.0);
}
