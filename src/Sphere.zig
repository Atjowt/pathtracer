const Sphere = @This();

const std = @import("std");

const Vec3 = @import("Vec3.zig");
const Ray = @import("Ray.zig");
const Intersection = @import("shapes.zig").Shape.Intersection;

center: Vec3,
radius: f32,

pub fn intersect(sphere: Sphere, ray: Ray) ?Intersection {
    const center = sphere.center;
    const radius = sphere.radius;

    const L: Vec3 = center.sub(ray.origin);
    const tca = L.dot(ray.direction);
    const d2 = L.magnitudeSqr() - tca * tca;
    if (d2 > radius * radius) return null;
    const thc = std.math.sqrt(radius * radius - d2);

    var t0 = tca - thc;
    var t1 = tca + thc;

    if (t0 > t1) {
        t0, t1 = .{ t1, t0 };
    }

    if (t0 < 0.0) {
        t0 = t1; // If t0 is negative, let's use t1 instead.
        if (t0 < 0.0) return null; // Both t0 and t1 are negative.
    }

    const time = t0;
    const point = ray.at(time);
    var normal = point.sub(center).scale(1.0 / radius);
    const backface = ray.direction.dot(normal) >= 0.0;

    if (backface) {
        normal = normal.negate();
    }

    return .{
        .time = time,
        .point = point,
        .normal = normal,
        .backface = backface,
    };
}
