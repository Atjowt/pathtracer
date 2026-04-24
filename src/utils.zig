const std = @import("std");

pub const lerp = std.math.lerp;

/// Returns the value of `t` that would yield `x` when lerping from `a` to `b`.
pub fn unlerp(x: anytype, a: anytype, b: anytype) @TypeOf(x, a, b) {
    return (x - a) / (b - a);
}

/// Maps `x` linearly from range [[`from_min`, `from_max`]] to [[`to_min`, `to_max`]].
pub fn relerp(
    x: anytype,
    from_min: anytype,
    from_max: anytype,
    to_min: anytype,
    to_max: anytype,
) @TypeOf(x, from_min, from_max, to_min, to_max) {
    const t = unlerp(x, from_min, from_max);
    return lerp(to_min, to_max, t);
}

/// Similar to `relerp` but assumes the lower bound is zero.
pub fn relerp0(
    x: anytype,
    from_max: anytype,
    to_max: anytype,
) @TypeOf(x, from_max, to_max) {
    return relerp(x, 0.0, from_max, 0.0, to_max);
}
