const Instance = @This();

const Ray = @import("Ray.zig");
const Shape = @import("shapes.zig").Shape;
const Material = @import("Material.zig");

shape: Shape,
material: Material,

pub const Intersection = struct {
    shape: Shape.Intersection,
    material: Material,
};

pub fn intersect(instance: Instance, ray: Ray) ?Intersection {
    if (instance.shape.intersect(ray)) |shape_intersection| {
        return .{
            .shape = shape_intersection,
            .material = instance.material,
        };
    }
    return null;
}
