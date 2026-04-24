const std = @import("std");
const Vec3 = @import("Vec3.zig");
const Ray = @import("Ray.zig");

const Sphere = @import("Sphere.zig");
const Plane = @import("Plane.zig");
const Mesh = @import("Mesh.zig");

pub const Shape = union(enum) {
    sphere: Sphere,
    plane: Plane,
    mesh: Mesh,

    pub fn intersect(shape: Shape, ray: Ray) ?Intersection {
        return switch (shape) {
            .sphere => |sphere| sphere.intersect(ray),
            .plane => |plane| plane.intersect(ray),
            .mesh => |mesh| mesh.intersect(ray),
        };
    }

    pub const Intersection = struct {
        time: f32,
        point: Vec3,
        normal: Vec3,
        backface: bool,
    };
};
