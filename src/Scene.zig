const Scene = @This();

const std = @import("std");

const Vec3 = @import("Vec3.zig");
const Camera = @import("Camera.zig");
const Instance = @import("Instance.zig");
const Material = @import("Material.zig");
const Sphere = @import("Sphere.zig");
const Plane = @import("Plane.zig");

camera: Camera,
instances: []const Instance,

const Description = struct {
    camera: Camera,
    instances: []const InstanceDescription,
};

const InstanceDescription = struct {
    shape: ShapeDescription,
    material: Material,
};

const ShapeDescription = union(enum) {
    sphere: Sphere,
    plane: Plane,
    mesh: []const u8, // path to OBJ file
};

// pub fn instantiate(desc: Description, allocator: std.mem.Allocator) !Scene {
//     return .{
//         .camera = desc.camera,
//         .instances = try allocator.dupe(Instance, desc.instances),
//     };
// }
//
// pub fn load(filename: []const u8, allocator: std.mem.Allocator) !Scene {
//     const file = try std.fs.cwd().openFile(filename, .{});
//     defer file.close();
//     var buffer: [1024]u8 = undefined;
//     var file_reader = file.reader(&buffer);
//     const reader = &file_reader.interface;
//     var list: std.ArrayList(u8) = .empty;
//     defer list.deinit(allocator);
//     try reader.appendRemaining(allocator, &list, .unlimited);
//     const slice = try list.toOwnedSliceSentinel(allocator, 0);
//     defer allocator.free(slice);
//     const scene = try std.zon.parse.fromSlice(Scene, allocator, slice, null, .{});
//     return scene;
// }
//
// pub fn unload(scene: Scene, allocator: std.mem.Allocator) void {
//     std.zon.parse.free(allocator, scene);
// }
