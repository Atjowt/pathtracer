const std = @import("std");

const Vec3 = @This();

x: f32,
y: f32,
z: f32,

pub const zero: Vec3 = .{ .x = 0.0, .y = 0.0, .z = 0.0 };
pub const one: Vec3 = .{ .x = 1.0, .y = 1.0, .z = 1.0 };

pub fn splat(s: f32) Vec3 {
    return .{ .x = s, .y = s, .z = s };
}

pub fn add(u: Vec3, v: Vec3) Vec3 {
    return .{
        .x = u.x + v.x,
        .y = u.y + v.y,
        .z = u.z + v.z,
    };
}

pub fn sub(u: Vec3, v: Vec3) Vec3 {
    return .{
        .x = u.x - v.x,
        .y = u.y - v.y,
        .z = u.z - v.z,
    };
}

pub fn mul(u: Vec3, v: Vec3) Vec3 {
    return .{
        .x = u.x * v.x,
        .y = u.y * v.y,
        .z = u.z * v.z,
    };
}

pub fn div(u: Vec3, v: Vec3) Vec3 {
    return .{
        .x = u.x / v.x,
        .y = u.y / v.y,
        .z = u.z / v.z,
    };
}

pub fn negate(v: Vec3) Vec3 {
    return .{
        .x = -v.x,
        .y = -v.y,
        .z = -v.z,
    };
}

pub fn scale(v: Vec3, s: f32) Vec3 {
    return .{
        .x = v.x * s,
        .y = v.y * s,
        .z = v.z * s,
    };
}

pub fn cross(u: Vec3, v: Vec3) Vec3 {
    return .{
        .x = u.y * v.z - u.z * v.y,
        .y = -(u.x * v.z - u.z * v.x),
        .z = u.x * v.y - u.y * v.x,
    };
}

pub fn dot(u: Vec3, v: Vec3) f32 {
    return u.x * v.x + u.y * v.y + u.z * v.z;
}

pub fn magnitudeSqr(v: Vec3) f32 {
    return v.dot(v);
}

pub fn magnitude(v: Vec3) f32 {
    return @sqrt(v.magnitudeSqr());
}

pub fn normalize(v: Vec3) Vec3 {
    return v.scale(1.0 / v.magnitude());
}

pub fn withMagnitude(v: Vec3, mag: f32) Vec3 {
    return v.normalize().scale(mag);
}

pub fn clamp(v: Vec3, min: f32, max: f32) Vec3 {
    return .{
        .x = std.math.clamp(v.x, min, max),
        .y = std.math.clamp(v.y, min, max),
        .z = std.math.clamp(v.z, min, max),
    };
}

pub fn clampMagnitude(v: Vec3, min: f32, max: f32) Vec3 {
    if (v.magnitudeSqr() < min * min) {
        return v.withMagnitude(min);
    }
    if (v.magnitudeSqr() > max * max) {
        return v.withMagnitude(max);
    }
    return v;
}

pub fn randomUnit(random: std.Random) Vec3 {
    const azimuth = std.math.tau * random.float(f32);
    const sin_altitude = 2.0 * random.float(f32) - 1.0;
    const cos_altitude = @sqrt(1.0 - sin_altitude * sin_altitude);
    return .{
        .x = std.math.cos(azimuth) * cos_altitude,
        .y = std.math.sin(azimuth) * cos_altitude,
        .z = sin_altitude,
    };
}

pub fn randomInHemisphere(normal: Vec3, random: std.Random) Vec3 {
    const unit: Vec3 = .randomUnit(random);
    return if (unit.dot(normal) > 0.0) unit else unit.negate();
}

pub fn randomCosineHemisphere(normal: Vec3, random: std.Random) Vec3 {

    // sample a unit disc
    const r = @sqrt(random.float(f32));
    const theta = std.math.tau * random.float(f32);
    const x = r * @cos(theta);
    const y = r * @sin(theta);
    const z = std.math.sqrt(@max(0.0, 1.0 - x * x - y * y));

    // build tangent frame
    const up: Vec3 = if (@abs(normal.x) < 0.9) .{ .x = 1.0, .y = 0.0, .z = 0.0 } else .{ .x = 0.0, .y = 1.0, .z = 0.0 };
    const tangent = normal.cross(up).normalize();
    const bitangent = normal.cross(tangent);

    return tangent.scale(x).add(bitangent.scale(y)).add(normal.scale(z));
}

pub fn lerp(u: Vec3, v: Vec3, t: f32) Vec3 {
    return u.add(v.sub(u).scale(t));
}

pub fn reflect(v: Vec3, n: Vec3) Vec3 {
    return v.sub(n.scale(2.0 * v.dot(n)));
}

pub fn refract(v: Vec3, normal: Vec3, eta: f32) ?Vec3 {
    const cos_theta = @min(-v.dot(normal), 1.0);
    const r_out_perp = v.add(normal.scale(cos_theta)).scale(eta);
    const r_out_parallel_len_sq = 1.0 - r_out_perp.magnitudeSqr();
    if (r_out_parallel_len_sq < 0.0) return null; // total internal reflection
    const r_out_parallel = normal.scale(-std.math.sqrt(r_out_parallel_len_sq));
    return r_out_perp.add(r_out_parallel);
}
