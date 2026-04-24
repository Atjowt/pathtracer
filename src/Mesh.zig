const Mesh = @This();

const Vec3 = @import("Vec3.zig");
const Ray = @import("Ray.zig");
const Intersection = @import("shapes.zig").Shape.Intersection;

vertices: []const Vec3,
triangles: []const [3]usize,

// zig fmt: off
transform: [4][4]f32 = .{
    .{ 1.0, 0.0, 0.0, 0.0, },
    .{ 0.0, 1.0, 0.0, 0.0, },
    .{ 0.0, 0.0, 1.0, 0.0, },
    .{ 0.0, 0.0, 0.0, 1.0, },
},
// zig fmt: on

pub const cube: Mesh = .{
    .vertices = &.{
        .{ .x = -1.0, .y = -1.0, .z = -1.0 }, // 0 left  bottom back
        .{ .x = 1.0, .y = -1.0, .z = -1.0 }, // 1 right bottom back
        .{ .x = 1.0, .y = 1.0, .z = -1.0 }, // 2 right top    back
        .{ .x = -1.0, .y = 1.0, .z = -1.0 }, // 3 left  top    back
        .{ .x = -1.0, .y = -1.0, .z = 1.0 }, // 4 left  bottom front
        .{ .x = 1.0, .y = -1.0, .z = 1.0 }, // 5 right bottom front
        .{ .x = 1.0, .y = 1.0, .z = 1.0 }, // 6 right top    front
        .{ .x = -1.0, .y = 1.0, .z = 1.0 }, // 7 left  top    front
    },
    .triangles = &.{
        .{ 0, 1, 2 }, .{ 0, 2, 3 }, // back
        .{ 5, 4, 7 }, .{ 5, 7, 6 }, // front
        .{ 4, 0, 3 }, .{ 4, 3, 7 }, // left
        .{ 1, 5, 6 }, .{ 1, 6, 2 }, // right
        .{ 3, 2, 6 }, .{ 3, 6, 7 }, // top
        .{ 4, 5, 1 }, .{ 4, 1, 0 }, // bottom
    },
};

fn scalarTriple(a: Vec3, b: Vec3, c: Vec3) f32 {
    return a.cross(b).dot(c);
}

fn applyTransform(transform: [4][4]f32, p: Vec3) Vec3 {
    return .{
        .x = transform[0][0] * p.x + transform[0][1] * p.y + transform[0][2] * p.z + transform[0][3],
        .y = transform[1][0] * p.x + transform[1][1] * p.y + transform[1][2] * p.z + transform[1][3],
        .z = transform[2][0] * p.x + transform[2][1] * p.y + transform[2][2] * p.z + transform[2][3],
    };
}

fn intersectTriangle(
    ray: Ray,
    a: Vec3,
    b: Vec3,
    c: Vec3,
) ?struct {
    u: f32,
    v: f32,
    w: f32,
} {
    const pa = a.sub(ray.origin);
    const pb = b.sub(ray.origin);
    const pc = c.sub(ray.origin);
    const m = ray.direction.cross(pc);
    const u = pb.dot(m);
    const v = -pa.dot(m);
    const w = scalarTriple(ray.direction, pb, pa);
    const sum = u + v + w;
    if (sum == 0.0) return null;
    // all must have the same sign as sum
    if (u * sum < 0.0) return null;
    if (v * sum < 0.0) return null;
    if (w * sum < 0.0) return null;
    const denominator = 1.0 / sum;
    return .{
        .u = u * denominator,
        .v = v * denominator,
        .w = w * denominator,
    };
}
fn windingNormal(a: Vec3, b: Vec3, c: Vec3) Vec3 {
    return b.sub(a).cross(c.sub(a)).normalize();
    // return c.sub(a).cross(b.sub(a)).normalize();
}

pub fn intersect(mesh: Mesh, ray: Ray) ?Intersection {
    var result: ?Intersection = null;
    for (mesh.triangles) |triangle| {
        const a = applyTransform(mesh.transform, mesh.vertices[triangle[0]]);
        const b = applyTransform(mesh.transform, mesh.vertices[triangle[1]]);
        const c = applyTransform(mesh.transform, mesh.vertices[triangle[2]]);
        if (intersectTriangle(ray, a, b, c)) |bary| {
            const u = bary.u;
            const v = bary.v;
            const w = bary.w;
            const point = a.scale(u).add(b.scale(v)).add(c.scale(w));
            // const time = point.sub(ray.origin).magnitude();
            const time = point.sub(ray.origin).dot(ray.direction);
            if (time < 0.0) continue;
            if (result) |closest| {
                if (time < closest.time) {
                    var normal = windingNormal(a, b, c);
                    const backface = normal.dot(ray.direction) > 0.0;
                    if (backface) {
                        normal = normal.negate();
                    }
                    result = .{
                        .time = time,
                        .point = point,
                        .normal = normal,
                        .backface = backface,
                    };
                }
            } else {
                var normal = windingNormal(a, b, c);
                const backface = normal.dot(ray.direction) > 0.0;
                if (backface) {
                    normal = normal.negate();
                }
                result = .{
                    .time = time,
                    .point = point,
                    .normal = normal,
                    .backface = backface,
                };
            }
        }
    }
    return result;
}
