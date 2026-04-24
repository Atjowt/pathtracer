const Color = @This();

const std = @import("std");
const utils = @import("utils.zig");

r: f32,
g: f32,
b: f32,

pub const red: Color = .{ .r = 1.0, .g = 0.0, .b = 0.0 };
pub const green: Color = .{ .r = 0.0, .g = 1.0, .b = 0.0 };
pub const blue: Color = .{ .r = 0.0, .g = 0.0, .b = 1.0 };
pub const black: Color = .{ .r = 0.0, .g = 0.0, .b = 0.0 };
pub const white: Color = .{ .r = 1.0, .g = 1.0, .b = 1.0 };

pub fn mix(src: Color, dst: Color, t: f32) Color {
    return .{
        .r = utils.lerp(src.r, dst.r, t),
        .g = utils.lerp(src.g, dst.g, t),
        .b = utils.lerp(src.b, dst.b, t),
    };
}

pub fn tint(color: Color, other: Color) Color {
    return .{
        .r = color.r * other.r,
        .g = color.g * other.g,
        .b = color.b * other.b,
    };
}

pub fn add(color: Color, other: Color) Color {
    return .{
        .r = color.r + other.r,
        .g = color.g + other.g,
        .b = color.b + other.b,
    };
}

pub fn sub(color: Color, other: Color) Color {
    return .{
        .r = color.r - other.r,
        .g = color.g - other.g,
        .b = color.b - other.b,
    };
}

pub fn scale(color: Color, s: f32) Color {
    return .{
        .r = color.r * s,
        .g = color.g * s,
        .b = color.b * s,
    };
}

pub fn clamp(color: Color, lower: f32, upper: f32) Color {
    return .{
        .r = std.math.clamp(color.r, lower, upper),
        .g = std.math.clamp(color.g, lower, upper),
        .b = std.math.clamp(color.b, lower, upper),
    };
}

pub fn quantize(color: Color, comptime depth: u16) struct {
    r: std.meta.Int(.unsigned, depth),
    g: std.meta.Int(.unsigned, depth),
    b: std.meta.Int(.unsigned, depth),
} {
    const max_value = std.math.maxInt(std.meta.Int(.unsigned, depth));
    return .{
        .r = std.math.clamp(@intFromFloat(color.r * @as(f32, @floatFromInt(max_value + 1))), 0, max_value),
        .g = std.math.clamp(@intFromFloat(color.g * @as(f32, @floatFromInt(max_value + 1))), 0, max_value),
        .b = std.math.clamp(@intFromFloat(color.b * @as(f32, @floatFromInt(max_value + 1))), 0, max_value),
    };
}
