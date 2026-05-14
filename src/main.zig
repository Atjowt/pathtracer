const std = @import("std");

const Vec3 = @import("Vec3.zig");
const Image = @import("Image.zig");
const Camera = @import("Camera.zig");
const Ray = @import("Ray.zig");
const Mesh = @import("Mesh.zig");
const Material = @import("Material.zig");
const Transform = @import("Transform.zig");
const Skybox = @import("Skybox.zig");
const Model = @import("Model.zig");
const BVH = @import("BVH.zig");

const mesh_loader = @import("mesh_loader.zig");
const geometry = @import("geometry.zig");
const colors = @import("colors.zig");
const tonemap = @import("tonemap.zig");

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    // const allocator = init.gpa;
    const allocator = init.arena.allocator();

    const clock: std.Io.Clock = .real;

    const seed: u64 = @intCast(clock.now(io).toMicroseconds());
    var prng: std.Random.DefaultPrng = .init(seed);
    const random = prng.random();

    const bunny_mesh: Mesh = try mesh_loader.openAndReadFromFile(io, allocator, "models/stanford_bunny_medres.obj", .wavefront);

    const bunny_bvh: *BVH = try .build(bunny_mesh, 8, allocator);

    const ground_mesh: Mesh = .quad;
    const ground_bvh: *BVH = try .build(ground_mesh, 1, allocator);

    const scene = [_]Model{
        .{
            .bvh = ground_bvh,
            .transform = .{
                .scale = .splat(8.0),
            },
        },
        .{
            .bvh = bunny_bvh,
            .material = .{
                .albedo = colors.green,
            },
        },
    };

    const skybox: Skybox = .{ .up = Camera.world_up };

    var image: Image = try .init(allocator, 480, 360);
    defer image.deinit(allocator);

    const camera: Camera = .{
        .position = .{ .x = 0.0, .y = -5.0, .z = 1.0 },
        // .position = .zero,
        .yaw = std.math.degreesToRadians(90.0),
        .pitch = std.math.degreesToRadians(0.0),
        .focal_length = 1.0,
        .aspect_ratio = image.aspect(),
        .field_of_view = std.math.degreesToRadians(60.0),
    };

    const samples_per_pixel = 256;
    const max_bounces = 4;
    const strata = 1;

    var group: std.Io.Group = .init;
    errdefer group.cancel(io);
    for (0..image.height) |y| {
        try group.concurrent(io, threadfn, .{ y, image, camera, samples_per_pixel, &scene, max_bounces, strata, skybox, random });
        // for (0..image.width) |x| {
        //     std.log.info("Rendering... ({}%)", .{
        //         @round(10.0 * @as(f32, @floatFromInt(y * image.width + x)) / @as(f32, @floatFromInt(image.width * image.height - 1)) * 100.0) / 10.0,
        //     });
        //     const sx = 2.0 * @as(f32, @floatFromInt(x)) / @as(f32, @floatFromInt(image.width - 1)) - 1.0;
        //     const sy = -(2.0 * @as(f32, @floatFromInt(y)) / @as(f32, @floatFromInt(image.height - 1)) - 1.0);
        //     const ray = camera.ray(sx, sy);
        //     var color: Vec3 = .zero;
        //     for (0..samples_per_pixel) |_| {
        //         color = color.add(trace(ray, &scene, max_bounces, random, skybox));
        //     }
        //     color = color.scale(1.0 / @as(f32, @floatFromInt(samples_per_pixel)));
        //     color = tonemap.reinhard(color);
        //     color = gammaCorrect(color);
        //     color = color.clamp(0.0, 1.0);
        //     image.set(x, y, color);
        // }
    }

    try group.await(io);

    const image_filename = blk: {
        var image_filename_writer_state: std.Io.Writer.Allocating = .init(allocator);
        errdefer image_filename_writer_state.deinit();

        const image_uid = clock.now(io).toMicroseconds();
        const image_filename_writer = &image_filename_writer_state.writer;
        try image_filename_writer.print("img/{}.ppm", .{image_uid});
        break :blk try image_filename_writer_state.toOwnedSlice();
    };
    defer allocator.free(image_filename);

    const output_dir: std.Io.Dir = .cwd();

    const image_file = try output_dir.createFile(io, image_filename, .{});
    defer image_file.close(io);

    var image_writer_buffer: [1024]u8 = undefined;
    var image_file_writer_state = image_file.writer(io, &image_writer_buffer);
    const image_file_writer = &image_file_writer_state.interface;

    try image.write(image_file_writer, .ppm);

    try image_file_writer.flush();

    std.log.info("Saved as '{s}'", .{image_filename});
}

fn threadfn(
    y: usize,
    image: Image,
    camera: Camera,
    samples_per_pixel: usize,
    scene: []const Model,
    max_bounces: usize,
    strata: usize,
    skybox: Skybox,
    random: std.Random,
) void {
    for (0..image.width) |x| {
        // std.log.info("Rendering... ({}%)", .{
        //     @round(10.0 * @as(f32, @floatFromInt(y * image.width + x)) / @as(f32, @floatFromInt(image.width * image.height - 1)) * 100.0) / 10.0,
        // });
        // const sx = 2.0 * @as(f32, @floatFromInt(x)) / @as(f32, @floatFromInt(image.width - 1)) - 1.0;
        // const sy = -(2.0 * @as(f32, @floatFromInt(y)) / @as(f32, @floatFromInt(image.height - 1)) - 1.0);
        var color: Vec3 = .zero;
        for (0..samples_per_pixel) |_| {
            for (0..strata) |si| {
                for (0..strata) |sj| {
                    const jitter_x = (@as(f32, @floatFromInt(si)) + random.float(f32)) / @as(f32, @floatFromInt(strata));
                    const jitter_y = (@as(f32, @floatFromInt(sj)) + random.float(f32)) / @as(f32, @floatFromInt(strata));
                    const sx = 2.0 * (@as(f32, @floatFromInt(x)) + jitter_x) / @as(f32, @floatFromInt(image.width)) - 1.0;
                    const sy = -(2.0 * (@as(f32, @floatFromInt(y)) + jitter_y) / @as(f32, @floatFromInt(image.height)) - 1.0);
                    const ray = camera.ray(sx, sy);
                    color = color.add(trace(ray, scene, max_bounces, random, skybox));
                }
            }
        }
        color = color.scale(1.0 / @as(f32, @floatFromInt(strata * strata * samples_per_pixel)));
        color = tonemap.reinhard(color);
        color = gammaCorrect(color);
        color = color.clamp(0.0, 1.0);
        image.set(x, y, color);
    }
    std.log.info("Rendering (approx. {}%)", .{
        @round(10.0 * @as(f32, @floatFromInt(y)) / @as(f32, @floatFromInt(image.height - 1)) * 100.0) / 10.0,
    });
}

fn trace(
    ray: Ray,
    scene: []const Model,
    bounces: usize,
    random: std.Random,
    skybox: Skybox,
) Vec3 {
    // if (bounces == 0) return .zero;

    var closest: ?struct { hit: geometry.Hit, model: Model } = null;
    // var closest_hit: ?Hit = null;
    for (scene) |model| {
        const local_ray = model.transform.applyToRay(ray);
        // const bounding_box = model.boundingBox();
        // if (!geometry.rayIntersectsBox(local_ray, bounding_box)) {
        //     continue; // missed bounding box entirely
        // }
        if (model.bvh.shootRay(local_ray)) |local_hit| {
            // if (geometry.shootRayMesh(local_ray, model.mesh)) |local_hit| {
            const local_point = local_ray.at(local_hit.distance);
            const world_point = model.transform.apply(local_point);
            const world_distance = world_point.sub(ray.origin).magnitude();
            const world_normal = model.transform.applyToNormal(local_hit.normal).normalize();
            const hit: geometry.Hit = .{
                .distance = world_distance,
                .normal = world_normal,
            };
            if (closest == null or hit.distance < closest.?.hit.distance) {
                closest = .{ .hit = hit, .model = model };
            }
        }
    }

    if (closest) |result| {
        const model = result.model;
        const hit = result.hit;
        const distance = hit.distance;
        const normal = hit.normal;

        const material = model.material;
        // const albedo = material.albedo;
        const emission = material.emission;

        if (bounces == 0) return emission;

        const point = ray.at(distance);
        const epsilon = 0.001;

        const sample = material.sample(normal, ray.direction, random);

        const bounced: Ray = .{
            .origin = point.add(normal.scale(epsilon)),
            .direction = sample.direction,
        };

        const incoming = trace(bounced, scene, bounces - 1, random, skybox);

        return incoming.mul(sample.reflectance).add(emission);

        // const bounced: Ray = .{
        //     .origin = point.add(normal.scale(epsilon)),
        //     // .direction = Vec3.randomInHemisphere(normal, random),
        //     .direction = .randomCosineHemisphere(normal, random),
        // };

        // const incoming = trace(bounced, scene, bounces - 1, random, skybox);

        // // pdf cancels nicely because of cosine-weighted sampling !
        // const outgoing = incoming.mul(albedo).add(emission);

        // return outgoing;
    }

    return skybox.sample(ray.direction);
}

fn gammaCorrect(color: Vec3) Vec3 {
    return .{
        .x = std.math.pow(f32, color.x, 1.0 / 2.2),
        .y = std.math.pow(f32, color.y, 1.0 / 2.2),
        .z = std.math.pow(f32, color.z, 1.0 / 2.2),
    };
}
