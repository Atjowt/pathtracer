const Union = @This();

const std = @import("std");

const Object = @import("Object.zig");
const Ray = @import("Ray.zig");

objects: []const Object,

pub fn object(collection: *const Union) Object {
    const Closure = struct {
        fn inner(context: *const anyopaque, ray: Ray) ?Object.Intersection {
            const collection_ptr: *const Union = @ptrCast(@alignCast(context));
            return collection_ptr.intersect(ray);
        }
    };
    return .{
        .context = @ptrCast(collection),
        .material = null,
        .vtable = .{
            .intersect = Closure.inner,
        },
    };
}

pub fn intersect(collection: Union, ray: Ray) ?Object.Intersection {
    var result: ?Object.Intersection = null;
    for (collection.objects) |obj| {
        if (obj.intersect(ray)) |object_intersection| {
            if (result) |closest_intersection| {
                if (object_intersection.time < closest_intersection.time) {
                    result = object_intersection;
                }
            } else {
                result = object_intersection;
            }
        }
    }
    return result;
}
