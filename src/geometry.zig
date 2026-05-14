const std = @import("std");

const Vec3 = @import("Vec3.zig");
const Box = @import("Box.zig");
const Mesh = @import("Mesh.zig");
const Ray = @import("Ray.zig");

pub const Hit = struct {
    distance: f32,
    normal: Vec3,
};

pub fn shootRayMesh(ray: Ray, mesh: Mesh) ?Hit {
    var closest_hit: ?Hit = null;
    for (mesh.triangles) |triangle| {
        if (shootRayTriangle(ray, triangle)) |hit| {
            if (closest_hit == null or hit.distance < closest_hit.?.distance) {
                closest_hit = hit;
            }
        }
    }
    return closest_hit;
}

pub fn shootRayTriangle(ray: Ray, triangle: Mesh.Triangle) ?Hit {

    // Intersection (Möller Trumbore)

    const o = ray.origin;
    const d = ray.direction;

    const v0 = triangle.v0;
    const v1 = triangle.v1;
    const v2 = triangle.v2;

    const a = v0.pos;
    const b = v1.pos;
    const c = v2.pos;

    const ab = b.sub(a);
    const ac = c.sub(a);

    const s = o.sub(a);
    const s1 = d.cross(ac);
    const s2 = s.cross(ab);

    const fac = 1.0 / s1.dot(ab);

    const t = fac * s2.dot(ac);

    if (t <= 0.0) return null;

    const b1 = fac * s1.dot(s);

    if (b1 < 0.0) return null;

    const b2 = fac * s2.dot(d);
    if (b2 < 0.0) return null;

    if (b1 + b2 > 1.0) return null;

    // const n = ab.cross(bc).normalize();
    const n = triangle.normal();

    return .{
        .distance = t,
        .normal = if (d.dot(n) < 0.0) n else n.negate(),
    };
}

// pub fn shootRayBox(ray: Ray, box: Box) ?Hit {
//     const dirfrac: Vec3 = .{
//         .x = 1.0 / ray.direction.x,
//         .y = 1.0 / ray.direction.y,
//         .z = 1.0 / ray.direction.z,
//     };
//     const lb = box.min;
//     const rt = box.max;
//     const t1 = (lb.x - ray.origin.x) * dirfrac.x;
//     const t2 = (rt.x - ray.origin.x) * dirfrac.x;
//     const t3 = (lb.y - ray.origin.y) * dirfrac.y;
//     const t4 = (rt.y - ray.origin.y) * dirfrac.y;
//     const t5 = (lb.z - ray.origin.z) * dirfrac.z;
//     const t6 = (rt.z - ray.origin.z) * dirfrac.z;
//     const tmin_x = @min(t1, t2);
//     const tmin_y = @min(t3, t4);
//     const tmin_z = @min(t5, t6);
//     const tmax_x = @max(t1, t2);
//     const tmax_y = @max(t3, t4);
//     const tmax_z = @max(t5, t6);
//     const tmin = @max(@max(tmin_x, tmin_y), tmin_z);
//     const tmax = @min(@min(tmax_x, tmax_y), tmax_z);
//     if (tmax < 0.0) return null;
//     if (tmin > tmax) return null;

//     const backface = tmin < 0.0;
//     const distance = if (backface) tmax else tmin;

//     // For backface, the hit slab is determined by tmax
//     var normal: Vec3 = undefined;
//     if (!backface) {
//         if (tmin == tmin_x) {
//             normal = .{ .x = if (t1 < t2) -1.0 else 1.0, .y = 0, .z = 0 };
//         } else if (tmin == tmin_y) {
//             normal = .{ .x = 0, .y = if (t3 < t4) -1.0 else 1.0, .z = 0 };
//         } else {
//             normal = .{ .x = 0, .y = 0, .z = if (t5 < t6) -1.0 else 1.0 };
//         }
//     } else {
//         if (tmax == tmax_x) {
//             normal = .{ .x = if (t1 > t2) -1.0 else 1.0, .y = 0, .z = 0 };
//         } else if (tmax == tmax_y) {
//             normal = .{ .x = 0, .y = if (t3 > t4) -1.0 else 1.0, .z = 0 };
//         } else {
//             normal = .{ .x = 0, .y = 0, .z = if (t5 > t6) -1.0 else 1.0 };
//         }
//         normal = normal.negate(); // flip to point inward for backface
//     }

//     // const point = ray.at(distance);
//     return .{
//         .distance = distance,
//         .normal = normal,
//     };
// }

// pub fn rayIntersectsBox(ray: Ray, box: Box) bool {
//     const dirfrac: Vec3 = .div(.one, ray.direction);
//     const lb = box.min;
//     const rt = box.max;
//     const t1 = (lb.x - ray.origin.x) * dirfrac.x;
//     const t2 = (rt.x - ray.origin.x) * dirfrac.x;
//     const t3 = (lb.y - ray.origin.y) * dirfrac.y;
//     const t4 = (rt.y - ray.origin.y) * dirfrac.y;
//     const t5 = (lb.z - ray.origin.z) * dirfrac.z;
//     const t6 = (rt.z - ray.origin.z) * dirfrac.z;
//     const tmin_x = @min(t1, t2);
//     const tmin_y = @min(t3, t4);
//     const tmin_z = @min(t5, t6);
//     const tmax_x = @max(t1, t2);
//     const tmax_y = @max(t3, t4);
//     const tmax_z = @max(t5, t6);
//     const tmin = @max(@max(tmin_x, tmin_y), tmin_z);
//     const tmax = @min(@min(tmax_x, tmax_y), tmax_z);
//     if (tmax < 0.0) return false;
//     if (tmin > tmax) return false;
//     return true;
// }

pub fn rayIntersectsBox(ray: Ray, box: Box) bool {
    var tmin: f32 = -std.math.inf(f32);
    var tmax: f32 = std.math.inf(f32);

    inline for (.{ "x", "y", "z" }) |axis| {
        const origin = @field(ray.origin, axis);
        const dir = @field(ray.direction, axis);
        const bmin = @field(box.min, axis);
        const bmax = @field(box.max, axis);

        if (@abs(dir) < 1e-8) {
            if (origin < bmin or origin > bmax)
                return false;
        } else {
            const inv = 1.0 / dir;

            var t0 = (bmin - origin) * inv;
            var t1 = (bmax - origin) * inv;

            if (t0 > t1)
                std.mem.swap(f32, &t0, &t1);

            tmin = @max(tmin, t0);
            tmax = @min(tmax, t1);

            if (tmax < tmin)
                return false;
        }
    }

    return tmax >= 0.0;
}

pub fn boundingBox(mesh: Mesh) Box {
    return .{
        .min = minOfMesh(mesh),
        .max = maxOfMesh(mesh),
    };
}

fn minOfMesh(mesh: Mesh) Vec3 {
    var min: @Vector(3, f32) = @splat(std.math.inf(f32));
    for (mesh.triangles) |tri| {
        min = @min(min, minOfTri(tri));
    }
    return .{ .x = min[0], .y = min[1], .z = min[2] };
}

fn maxOfMesh(mesh: Mesh) Vec3 {
    var max: @Vector(3, f32) = @splat(-std.math.inf(f32));
    for (mesh.triangles) |tri| {
        max = @max(max, maxOfTri(tri));
    }
    return .{ .x = max[0], .y = max[1], .z = max[2] };
}

fn minOfTri(tri: Mesh.Triangle) @Vector(3, f32) {
    const p0: @Vector(3, f32) = .{ tri.v0.pos.x, tri.v0.pos.y, tri.v0.pos.z };
    const p1: @Vector(3, f32) = .{ tri.v1.pos.x, tri.v1.pos.y, tri.v1.pos.z };
    const p2: @Vector(3, f32) = .{ tri.v2.pos.x, tri.v2.pos.y, tri.v2.pos.z };
    return @min(p0, p1, p2);
}

fn maxOfTri(tri: Mesh.Triangle) @Vector(3, f32) {
    const p0: @Vector(3, f32) = .{ tri.v0.pos.x, tri.v0.pos.y, tri.v0.pos.z };
    const p1: @Vector(3, f32) = .{ tri.v1.pos.x, tri.v1.pos.y, tri.v1.pos.z };
    const p2: @Vector(3, f32) = .{ tri.v2.pos.x, tri.v2.pos.y, tri.v2.pos.z };
    return @max(p0, p1, p2);
}
