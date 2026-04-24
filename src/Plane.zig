const Plane = @This();

const Vec3 = @import("Vec3.zig");
const Ray = @import("Ray.zig");
const Intersection = @import("shapes.zig").Shape.Intersection;

point: Vec3,
normal: Vec3,

pub fn intersect(plane: Plane, ray: Ray) ?Intersection {
    const denominator = ray.direction.dot(plane.normal);

    const epsilon = 1e-6;
    if (@abs(denominator) < epsilon) {
        return null; // parallel
    }

    const time = (plane.point.sub(ray.origin)).dot(plane.normal) / denominator;
    if (time < 0.0) {
        return null; // intersection behind ray
    }

    const point = ray.at(time);
    var normal = plane.normal;
    const backface = (denominator > 0.0);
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
