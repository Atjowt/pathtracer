const BVH = @This();

const std = @import("std");

const Vec3 = @import("Vec3.zig");
const Box = @import("Box.zig");
const Mesh = @import("Mesh.zig");
const Ray = @import("Ray.zig");

const geometry = @import("geometry.zig");

mesh: Mesh,
box: Box,
child: ?struct { left: *BVH, right: *BVH },

pub fn build(mesh: Mesh, subdivisions: usize, allocator: std.mem.Allocator) !*BVH {
    var result = try allocator.create(BVH);

    result.mesh = mesh;

    const box = geometry.boundingBox(mesh);

    result.box = box;

    if (subdivisions == 0 or mesh.triangles.len <= 1) {
        result.child = null;
        return result;
    }

    const extent = box.max.sub(box.min);

    const split_axis: enum { x, y, z } = if (extent.x >= extent.y and extent.x >= extent.z)
        .x
    else if (extent.y >= extent.z)
        .y
    else
        .z;

    const mid = box.centroid();

    var left_tris: std.ArrayList(Mesh.Triangle) = .empty;
    var right_tris: std.ArrayList(Mesh.Triangle) = .empty;

    for (mesh.triangles) |tri| {
        const c = tri.centroid();
        const on_left = switch (split_axis) {
            .x => c.x < mid.x,
            .y => c.y < mid.y,
            .z => c.z < mid.z,
        };
        if (on_left) {
            try left_tris.append(allocator, tri);
        } else {
            try right_tris.append(allocator, tri);
        }
    }

    if (left_tris.items.len == 0 or right_tris.items.len == 0) {
        left_tris.deinit(allocator);
        right_tris.deinit(allocator);
        result.child = null;
        return result;
    }

    const left_mesh: Mesh = .{ .triangles = try left_tris.toOwnedSlice(allocator) };
    const right_mesh: Mesh = .{ .triangles = try right_tris.toOwnedSlice(allocator) };

    result.child = .{
        .left = try build(left_mesh, subdivisions - 1, allocator),
        .right = try build(right_mesh, subdivisions - 1, allocator),
    };

    return result;
}

pub fn destroy(node: *BVH, allocator: std.mem.Allocator) void {
    if (node.child) |child| {
        child.left.destroy(allocator);
        child.right.destroy(allocator);
    }
    allocator.free(node.mesh.triangles);
    allocator.destroy(node);
}

pub fn shootRay(node: *const BVH, ray: Ray) ?geometry.Hit {
    if (geometry.rayIntersectsBox(ray, node.box)) {
        if (node.child) |child| {
            const left_hit = child.left.shootRay(ray);
            const right_hit = child.right.shootRay(ray);
            if (left_hit == null) return right_hit;
            if (right_hit == null) return left_hit;
            return if (left_hit.?.distance < right_hit.?.distance)
                left_hit
            else
                right_hit;
        } else { // no children, check against the actual mesh
            return geometry.shootRayMesh(ray, node.mesh);
        }
    } else { // missed the bounding box entirely
        return null;
    }
}
