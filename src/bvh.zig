const std = @import("std");

const Vec3 = @import("Vec3.zig");
const Box = @import("Box.zig");
const Mesh = @import("Mesh.zig");
const Ray = @import("Ray.zig");

const geometry = @import("geometry.zig");

pub const SplitStrategy = enum {
    longest_axis,
    surface_area_heuristic,
};

pub fn build(triangles: []const Mesh.Triangle, strategy: SplitStrategy, allocator: std.mem.Allocator) !*Node {
    const duplicated = try allocator.dupe(Mesh.Triangle, triangles);
    return try .buildRecursive(duplicated, strategy, allocator);
}

pub const Node = struct {
    triangles: []Mesh.Triangle,
    child: ?struct { left: *Node, right: *Node },
    box: Box, // derived from triangles but stored to avoid recomputation

    const split_limit = 4; // stop once there are <= N triangles in the box
    const sah_divisions = 32; // tweakable

    fn buildRecursive(triangles: []Mesh.Triangle, strategy: SplitStrategy, allocator: std.mem.Allocator) !*Node {
        var node = try allocator.create(Node);
        node.triangles = triangles;
        node.box = geometry.boundingBox(.{ .triangles = triangles });
        node.child = null;

        if (node.splitWithStrategy(strategy)) |split| {
            node.child = .{
                .left = try buildRecursive(split.left, strategy, allocator),
                .right = try buildRecursive(split.right, strategy, allocator),
            };
        }

        return node;
    }

    pub fn destroy(root: *Node, allocator: std.mem.Allocator) void {
        allocator.free(root.triangles);
        destroyRecursive(root, allocator);
    }

    fn destroyRecursive(node: *Node, allocator: std.mem.Allocator) void {
        if (node.child) |child| {
            destroyRecursive(child.left, allocator);
            destroyRecursive(child.right, allocator);
        }
        allocator.destroy(node);
    }

    const SplitResult = struct {
        left: []Mesh.Triangle,
        right: []Mesh.Triangle,
    };

    fn splitWithStrategy(node: Node, strategy: SplitStrategy) ?SplitResult {
        return switch (strategy) {
            .longest_axis => node.splitLongest(),
            .surface_area_heuristic => node.splitSAH(),
        };
    }

    fn splitSAH(node: Node) ?SplitResult {
        const triangles = node.triangles;

        if (triangles.len <= split_limit) {
            return null;
        }

        const box = node.box;

        var best: ?struct { cost: f32, axis: Axis, split: f32 } = null;
        for ([_]Axis{ .x, .y, .z }) |axis| {
            const start = switch (axis) {
                .x => box.min.x,
                .y => box.min.y,
                .z => box.min.z,
            };

            const end = switch (axis) {
                .x => box.max.x,
                .y => box.max.y,
                .z => box.max.z,
            };

            for (0..sah_divisions) |div| {
                const factor = @as(f32, @floatFromInt(div + 1)) / @as(f32, @floatFromInt(sah_divisions + 1));
                const split = std.math.lerp(start, end, factor);
                const cost = evaluateSAH(node.triangles, axis, split);
                if (best == null or cost < best.?.cost) {
                    best = .{ .cost = cost, .axis = axis, .split = split };
                }
            }
        }

        const ip = partition(node.triangles, best.?.axis, best.?.split);

        const left = node.triangles[0..ip];
        const right = node.triangles[ip..];

        if (left.len == 0 or right.len == 0) {
            return null; // don't split
        }

        return .{
            .left = left,
            .right = right,
        };
    }

    fn evaluateSAH(triangles: []const Mesh.Triangle, axis: Axis, split: f32) f32 {
        var left_count: usize = 0;
        var left_min: @Vector(3, f32) = @splat(std.math.inf(f32));
        var left_max: @Vector(3, f32) = @splat(-std.math.inf(f32));

        var right_count: usize = 0;
        var right_min: @Vector(3, f32) = @splat(std.math.inf(f32));
        var right_max: @Vector(3, f32) = @splat(-std.math.inf(f32));

        for (triangles) |tri| {
            const c = tri.centroid();
            const value = switch (axis) {
                .x => c.x,
                .y => c.y,
                .z => c.z,
            };
            if (value < split) {
                left_count += 1;
                left_min = @min(left_min, geometry.minOfTri(tri));
                left_max = @max(left_max, geometry.maxOfTri(tri));
            } else {
                right_count += 1;
                right_min = @min(right_min, geometry.minOfTri(tri));
                right_max = @max(right_max, geometry.maxOfTri(tri));
            }
        }

        const left_extent = left_max - left_min;
        const right_extent = right_max - right_min;

        const left_area = left_extent[0] * left_extent[1] + left_extent[0] * left_extent[2] + left_extent[1] * left_extent[2];
        const right_area = right_extent[0] * right_extent[1] + right_extent[0] * right_extent[2] + right_extent[1] * right_extent[2];

        const left_cost = if (left_count == 0) 0.0 else left_area * @as(f32, @floatFromInt(left_count));

        const right_cost = if (right_count == 0) 0.0 else right_area * @as(f32, @floatFromInt(right_count));

        const cost = left_cost + right_cost;

        return cost;
    }

    const Axis = enum { x, y, z };

    fn partition(triangles: []Mesh.Triangle, axis: Axis, split: f32) usize {
        var lo: usize = 0;
        var hi: usize = triangles.len;
        while (lo < hi) {
            const c = triangles[lo].centroid();
            const v = switch (axis) {
                .x => c.x,
                .y => c.y,
                .z => c.z,
            };
            if (v < split) {
                lo += 1;
            } else {
                hi -= 1;
                std.mem.swap(Mesh.Triangle, &triangles[lo], &triangles[hi]);
            }
        }
        return lo;
    }

    fn splitLongest(node: Node) ?SplitResult {
        const triangles = node.triangles;

        if (triangles.len <= split_limit) {
            return null;
        }

        const box = node.box;
        const extent = box.max.sub(box.min);

        const axis: Axis = if (extent.x >= extent.y and extent.x >= extent.z)
            .x
        else if (extent.y >= extent.z)
            .y
        else
            .z;

        const midpoint = box.centroid();

        const split = switch (axis) {
            .x => midpoint.x,
            .y => midpoint.y,
            .z => midpoint.z,
        };

        const ip = partition(triangles, axis, split);
        // std.mem.sortUnstable(Mesh.Triangle, triangles, split_axis, axisLessThan);
        // const ip = std.sort.upperBound(Mesh.Triangle, triangles, ctx, compareMidpoint);

        const left = triangles[0..ip];
        const right = triangles[ip..];

        // for (triangles) |tri| {
        //     const c = tri.centroid();
        //     const on_left = switch (split_axis) {
        //         .x => c.x < mid.x,
        //         .y => c.y < mid.y,
        //         .z => c.z < mid.z,
        //     };
        //     if (on_left) {
        //         try left_tris.append(allocator, tri);
        //     } else {
        //         try right_tris.append(allocator, tri);
        //     }
        // }

        if (left.len == 0 or right.len == 0) {
            return null; // don't split
        }

        return .{ .left = left, .right = right };
    }

    pub fn shootRay(node: Node, ray: Ray, t_max: f32) ?geometry.Hit {
        const box = node.box;
        if (geometry.rayIntersectsBox(ray, box)) |t_box| {
            if (t_box >= t_max) return null;
            if (node.child) |child| {
                const t_left = geometry.rayIntersectsBox(ray, child.left.box);
                const t_right = geometry.rayIntersectsBox(ray, child.right.box);

                // visit nearest child first
                const first = if ((t_left orelse std.math.inf(f32)) <= (t_right orelse std.math.inf(f32)))
                    child.left
                else
                    child.right;

                const second = if (first == child.left) child.right else child.left;

                const t_second = if (first == child.left) t_right else t_left;

                const first_hit = first.shootRay(ray, t_max);
                const t_after_first = if (first_hit) |h| h.distance else t_max;

                // skip second child if its box entry is already past best hit
                if (t_second == null or t_second.? >= t_after_first) return first_hit;

                const second_hit = second.shootRay(ray, t_after_first);
                if (second_hit == null) return first_hit;
                if (first_hit == null) return second_hit;
                return if (first_hit.?.distance < second_hit.?.distance) first_hit else second_hit;
            } else { // no children, check against the actual mesh
                return geometry.shootRayMesh(ray, .{ .triangles = node.triangles });
            }
        } else { // missed the bounding box entirely
            return null;
        }
    }
};
