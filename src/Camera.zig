const Camera = @This();

const std = @import("std");
const utils = @import("utils.zig");
const Vec3 = @import("Vec3.zig");
const Image = @import("Image.zig");
const Color = @import("Color.zig");
const Ray = @import("Ray.zig");
const Instance = @import("Instance.zig");

/// The origin position of the camera in world space
position: Vec3,

yaw: f32,
pitch: f32,

/// How far ahead the viewport sits in front of the camera
focal_length: f32,

/// The vertical field of view
field_of_view: f32,

/// The ratio of viewport width to height
aspect_ratio: f32,

pub const world_up: Vec3 = .{ .x = 0.0, .y = 0.0, .z = 1.0 };
pub const world_right: Vec3 = .{ .x = 1.0, .y = 0.0, .z = 0.0 };
pub const world_forward: Vec3 = .{ .x = 0.0, .y = 1.0, .z = 0.0 };

pub fn forward(camera: Camera) Vec3 {
    const cos_yaw = std.math.cos(camera.yaw);
    const sin_yaw = std.math.sin(camera.yaw);
    const sin_pitch = std.math.sin(camera.pitch);
    const cos_pitch = std.math.cos(camera.pitch);
    return .{
        .x = cos_yaw * cos_pitch,
        .y = sin_yaw * cos_pitch,
        .z = sin_pitch,
    };
}

pub fn right(camera: Camera) Vec3 {
    const result = camera.forward().cross(world_up);
    // if (result.magnitudeSqr() < 1e-6) {
    //     return world_right;
    // }
    return result.normalize();
}

pub fn up(camera: Camera) Vec3 {
    return camera.right().cross(camera.forward()).normalize();
}

pub fn viewportHeight(camera: Camera) f32 {
    return 2.0 * camera.focal_length * std.math.tan(camera.field_of_view / 2.0);
}

pub fn viewportWidth(camera: Camera) f32 {
    return camera.aspect_ratio * camera.viewportHeight();
}

pub fn viewportToWorld(camera: Camera, x: f32, y: f32) Vec3 {
    const center = camera.position.add(camera.forward().scale(camera.focal_length));
    return center.add(camera.right().scale(x)).add(camera.up().scale(y));
}

pub fn imageToViewport(
    camera: Camera,
    width: f32,
    height: f32,
    x: f32,
    y: f32,
) struct { x: f32, y: f32 } {
    return .{
        .x = utils.relerp(
            x,
            0.0,
            width,
            -0.5 * camera.viewportWidth(),
            0.5 * camera.viewportWidth(),
        ),
        .y = -utils.relerp(
            y,
            0.0,
            height,
            -0.5 * camera.viewportHeight(),
            0.5 * camera.viewportHeight(),
        ),
    };
}

pub fn renderProgressive(
    camera: Camera,
    world: []const Instance,
    samples_per_pixel: usize,
    max_depth: usize,
    image_width: usize,
    image_height: usize,
    random: std.Random,
    pool: *std.Thread.Pool,
    hdr: [*]Color,
) !void {
    const Closure = struct {
        camera: Camera,
        world: []const Instance,
        samples_per_pixel: usize,
        max_depth: usize,
        image_width: usize,
        image_height: usize,
        random: std.Random,
        pool: *std.Thread.Pool,
        hdr: [*]Color,
        pub fn threadFn(closure: @This(), image_y: usize) void {
            for (0..closure.image_width) |image_x| {
                const viewport = closure.camera.imageToViewport(
                    @floatFromInt(closure.image_width - 1),
                    @floatFromInt(closure.image_height - 1),
                    @as(f32, @floatFromInt(image_x)) + closure.random.float(f32) - 0.5,
                    @as(f32, @floatFromInt(image_y)) + closure.random.float(f32) - 0.5,
                );
                const point = closure.camera.viewportToWorld(viewport.x, viewport.y);
                const ray: Ray = .fromTo(closure.camera.position, point);
                var color: Color = .black;
                for (0..closure.samples_per_pixel) |_| {
                    const sample = ray.trace(
                        closure.world,
                        closure.max_depth,
                        closure.random,
                    );
                    color = color.add(sample);
                }
                // color = color.scale(1.0 / @as(f32, @floatFromInt(samples_per_pixel)));
                // color = color.clamp(0.0, 1.0);
                const index = image_y * closure.image_width + image_x;
                closure.hdr[index] = closure.hdr[index].add(color);
            }
        }
    };

    var wg: std.Thread.WaitGroup = .{};

    const closure: Closure = .{
        .camera = camera,
        .world = world,
        .samples_per_pixel = samples_per_pixel,
        .max_depth = max_depth,
        .image_width = image_width,
        .image_height = image_height,
        .random = random,
        .pool = pool,
        .hdr = hdr,
    };

    for (0..image_height) |image_y| {
        pool.spawnWg(&wg, Closure.threadFn, .{ closure, image_y });
    }

    pool.waitAndWork(&wg);
}
