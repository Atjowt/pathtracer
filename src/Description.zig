const Description = @This();
const std = @import("std");
const Vec3 = @import("Vec3.zig");

scene: Scene,

pub const Camera = @import("Camera.zig");

pub const Material = @import("Material.zig");

pub const Sphere = @import("Sphere.zig");

pub const Plane = @import("Plane.zig");

pub const Mesh = union(enum) {
    const Real = @import("Mesh.zig");
    @"inline": Real,
    import: struct {
        path: []const u8,
        transform: [4][4]f32 = .{
            .{ 1.0, 0.0, 0.0, 0.0 },
            .{ 0.0, 1.0, 0.0, 0.0 },
            .{ 0.0, 0.0, 1.0, 0.0 },
            .{ 0.0, 0.0, 0.0, 1.0 },
        },
    },
};

fn loadObj(filename: []const u8, allocator: std.mem.Allocator) !Mesh.Real {
    const file = try std.fs.cwd().openFile(filename, .{});
    defer file.close();

    var vertices: std.ArrayList(Vec3) = .empty;
    errdefer vertices.deinit(allocator);
    var triangles: std.ArrayList([3]usize) = .empty;
    errdefer triangles.deinit(allocator);

    var buffer: [1024]u8 = undefined;
    var file_reader = file.reader(&buffer);
    const reader = &file_reader.interface;

    while (true) {
        const raw_line = reader.takeDelimiter('\n') catch break orelse break;
        // const raw_line = reader.readUntilDelimiterOrEof(&buf, '\n') catch break orelse break;
        const line = std.mem.trimRight(u8, raw_line, &.{ '\r', ' ', '\t' });
        if (std.mem.startsWith(u8, line, "v ")) {
            var it = std.mem.tokenizeScalar(u8, line[2..], ' ');
            const x = try std.fmt.parseFloat(f32, it.next() orelse return error.InvalidObj);
            const y = try std.fmt.parseFloat(f32, it.next() orelse return error.InvalidObj);
            const z = try std.fmt.parseFloat(f32, it.next() orelse return error.InvalidObj);
            try vertices.append(allocator, .{ .x = x, .y = y, .z = z });
        } else if (std.mem.startsWith(u8, line, "f ")) {
            var it = std.mem.tokenizeScalar(u8, line[2..], ' ');
            var face_indices: std.ArrayList(usize) = .empty;
            defer face_indices.deinit(allocator);
            while (it.next()) |token| {
                const vertex_str = if (std.mem.indexOfScalar(u8, token, '/')) |slash|
                    token[0..slash]
                else
                    token;
                const index = try std.fmt.parseUnsigned(usize, vertex_str, 10);
                try face_indices.append(allocator, index - 1);
            }
            // fan triangulation
            for (1..face_indices.items.len - 1) |i| {
                try triangles.append(allocator, .{
                    face_indices.items[0],
                    face_indices.items[i],
                    face_indices.items[i + 1],
                });
            }
        }
        // ignore all other line types (vn, vt, mtl, comments, etc.)
    }

    return .{
        .vertices = try vertices.toOwnedSlice(allocator),
        .triangles = try triangles.toOwnedSlice(allocator),
    };
}

pub const Shape = union(enum) {
    sphere: Sphere,
    plane: Plane,
    mesh: Mesh,

    const Real = @import("shapes.zig").Shape;

    pub fn instantiate(desc: Shape, allocator: std.mem.Allocator) !Real {
        return switch (desc) {
            .sphere => |sphere| .{ .sphere = sphere },
            .plane => |plane| .{ .plane = plane },
            .mesh => |mesh| switch (mesh) {
                .@"inline" => |@"inline"| blk: {
                    const vertices = try allocator.dupe(Vec3, @"inline".vertices);
                    errdefer allocator.free(vertices);
                    const triangles = try allocator.dupe([3]usize, @"inline".triangles);
                    const transform = @"inline".transform;
                    break :blk .{
                        .mesh = .{
                            .vertices = vertices,
                            .triangles = triangles,
                            .transform = transform,
                        },
                    };
                },
                .import => |import| blk: {
                    var loaded_mesh = try loadObj(import.path, allocator);
                    loaded_mesh.transform = import.transform;
                    break :blk .{
                        .mesh = loaded_mesh,
                    };
                },
            },
        };
    }

    pub fn destroy(real: Real, allocator: std.mem.Allocator) void {
        switch (real) {
            .mesh => |mesh| {
                // unload mesh
                // for example,
                allocator.free(mesh.vertices);
                allocator.free(mesh.triangles);
            },
            else => {},
        }
    }
};

pub const Instance = struct {
    shape: Shape,
    material: Material,

    const Real = @import("Instance.zig");

    pub fn instantiate(desc: Instance, allocator: std.mem.Allocator) !Real {
        return .{
            .shape = try desc.shape.instantiate(allocator),
            .material = desc.material,
        };
    }

    pub fn destroy(real: Real, allocator: std.mem.Allocator) void {
        Shape.destroy(real.shape, allocator);
    }
};

pub const Scene = struct {
    camera: Camera,
    instances: []const Instance,

    const Real = @import("Scene.zig");

    pub fn instantiate(desc: Scene, allocator: std.mem.Allocator) !Real {
        var instances = try allocator.alloc(Instance.Real, desc.instances.len);

        var instantiated_count: usize = 0;
        errdefer {
            for (0..instantiated_count) |index| {
                Instance.destroy(instances[index], allocator);
            }
            allocator.free(instances);
        }

        for (0..desc.instances.len) |index| {
            instances[index] = try desc.instances[index].instantiate(allocator);
            instantiated_count += 1;
        }

        return .{
            .camera = desc.camera,
            .instances = instances,
        };
    }

    pub fn destroy(real: Real, allocator: std.mem.Allocator) void {
        for (real.instances) |instance| {
            Instance.destroy(instance, allocator);
        }
        allocator.free(real.instances);
    }
};

pub fn parseFromZonFile(filename: []const u8, allocator: std.mem.Allocator) !Description {
    const file = try std.fs.cwd().openFile(filename, .{});
    defer file.close();
    var buffer: [1024]u8 = undefined;
    var file_reader = file.reader(&buffer);
    const reader = &file_reader.interface;
    var list: std.ArrayList(u8) = .empty;
    defer list.deinit(allocator);
    try reader.appendRemaining(allocator, &list, .unlimited);
    const slice = try list.toOwnedSliceSentinel(allocator, 0);
    defer allocator.free(slice);
    const desc = try std.zon.parse.fromSlice(Description, allocator, slice, null, .{});
    return desc;
}

pub fn free(desc: Description, allocator: std.mem.Allocator) void {
    std.zon.parse.free(allocator, desc);
}
