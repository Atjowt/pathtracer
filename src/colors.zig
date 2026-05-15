const Vec3 = @import("Vec3.zig");

pub const black: Vec3 = .zero;
pub const white: Vec3 = .one;

pub const red: Vec3 = .{ .x = 1.0, .y = 0.0, .z = 0.0 };
pub const green: Vec3 = .{ .x = 0.0, .y = 1.0, .z = 0.0 };
pub const blue: Vec3 = .{ .x = 0.0, .y = 0.0, .z = 1.0 };

pub fn hsvToRgb(h: f32, s: f32, v: f32) Vec3 {
    if (s == 0.0) return .splat(v);

    const i = @floor(h * 6.0);
    const f = h * 6.0 - i;
    const p = v * (1.0 - s);
    const q = v * (1.0 - f * s);
    const t = v * (1.0 - (1.0 - f) * s);

    return switch (@as(u8, @intFromFloat(@mod(i, 6.0)))) {
        0 => .{ .x = v, .y = t, .z = p },
        1 => .{ .x = q, .y = v, .z = p },
        2 => .{ .x = p, .y = v, .z = t },
        3 => .{ .x = p, .y = q, .z = v },
        4 => .{ .x = t, .y = p, .z = v },
        5 => .{ .x = v, .y = p, .z = q },
        else => unreachable,
    };
}
