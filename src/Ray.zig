const Ray = @This();

const std = @import("std");

const Vec3 = @import("Vec3.zig");
const Color = @import("Color.zig");
const Instance = @import("Instance.zig");
const Shape = @import("shapes.zig").Shape;

origin: Vec3,
direction: Vec3,

pub fn fromTo(from: Vec3, to: Vec3) Ray {
    return .{
        .origin = from,
        .direction = to.sub(from).normalize(),
    };
}

pub fn at(ray: Ray, time: f32) Vec3 {
    return ray.origin.add(ray.direction.scale(time));
}

pub fn trace(
    ray: Ray,
    instances: []const Instance,
    depth: usize,
    random: std.Random,
) Color {
    if (depth == 0) return .black;

    var result: ?Instance.Intersection = null;
    for (instances) |instance| {
        if (instance.intersect(ray)) |intersection| {
            if (result) |closest| {
                if (intersection.shape.time < closest.shape.time) {
                    result = intersection;
                }
            } else {
                result = intersection;
            }
        }
    }

    if (result) |intersection| {
        // const t = intersection.shape.time;
        // const tinf = std.math.clamp(t / 16.0, 0.0, 1.0);
        // if (intersection.shape.backface) {
        //     return .mix(.black, .red, tinf);
        // }
        // return .mix(.black, .blue, tinf);

        const point = intersection.shape.point;
        const normal = intersection.shape.normal;
        const backface = intersection.shape.backface;
        const material = intersection.material;
        const epsilon = 0.001;

        const sample = material.sample(ray.direction, normal, backface, random);

        const new_origin = if (sample.transmitted)
            point.sub(normal.scale(epsilon))
        else
            point.add(normal.scale(epsilon));

        // const new_origin = if (sample.transmitted) blk: {
        //     // For transmission, we want to be on the opposite side of the surface
        //     // from the normal, since we're going through it
        //     const side: f32 = if (sample.bounce.dot(normal) > 0.0) 1.0 else -1.0;
        //     break :blk point.add(normal.scale(side * epsilon));
        // } else point.add(normal.scale(epsilon));

        // if (sample.transmitted) {
        //     if (intersection.shape.time < epsilon) {
        //         std.log.debug("time = {}", .{intersection.shape.time});
        //         std.log.debug("ray.origin = {}", .{ray.origin});
        //         std.log.debug("ray.direction = {}", .{ray.direction});
        //         std.log.debug("point = {}", .{point});
        //         std.log.debug("normal = {}", .{normal});
        //         std.log.debug("backface = {}", .{backface});
        //         std.log.debug("sample.bounce = {}", .{sample.bounce});
        //         std.log.debug("new_origin = {}", .{new_origin});
        //     }
        // }
        const bounced_ray: Ray = .{
            .origin = new_origin,
            .direction = sample.bounce,
        };

        const incoming = trace(bounced_ray, instances, depth - 1, random);

        return sample.attenuation.tint(incoming).add(material.emission);
    }

    // simple skybox
    // sky gradient based on height
    const up = std.math.clamp(ray.direction.z, 0.0, 1.0);
    const horizon_color: Color = .{ .r = 0.01, .g = 0.02, .b = 0.02 };
    const sky_color: Color = .{ .r = 0.02, .g = 0.02, .b = 0.04 };
    const sky = Color.mix(horizon_color, sky_color, up);

    // sun
    const sun_dir = comptime (Vec3{ .x = 0.5, .y = 0.8, .z = 0.8 }).normalize();
    const sun_dot = ray.direction.dot(sun_dir);
    const sun_threshold = 0.95; // higher = sharper/smaller sun
    const sun: Color = if (sun_dot > sun_threshold) .{ .r = 10.0, .g = 9.0, .b = 7.0 } else .black;

    return sky.add(sun);
}
