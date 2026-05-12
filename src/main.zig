const std = @import("std");

const Vec3 = @import("Vec3.zig");
const Image = @import("Image.zig");
const Camera = @import("Camera.zig");
const Ray = @import("Ray.zig");
const Mesh = @import("Mesh.zig");
const Material = @import("Material.zig");

const loader = @import("loader.zig");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const allocator = init.arena.allocator();

    const clock: std.Io.Clock = .real;

    var prng: std.Random.DefaultPrng = .init(@intCast(clock.now(io).toMicroseconds()));
    const random = prng.random();

    const scene = [_]Model{
        .{
            .mesh = try loader.openAndReadMeshFromFile(io, allocator, "models/teapot_lowres.obj", .obj),
            .material = .{
                .albedo = .{ .x = 0.75, .y = 0.25, .z = 0.25 },
                .emission = .zero,
            },
        },
    };

    var image: Image = try .init(allocator, 480, 360);
    defer image.deinit(allocator);

    const camera: Camera = .{
        .position = .{ .x = 0.0, .y = -25.0, .z = 15.0 },
        // .position = .zero,
        .yaw = std.math.degreesToRadians(90.0),
        .pitch = std.math.degreesToRadians(-20.0),
        .focal_length = 1.0,
        .aspect_ratio = image.aspect(),
        .field_of_view = std.math.degreesToRadians(60.0),
    };

    const samples_per_pixel = 128;
    const max_bounces = 8;

    for (0..image.height) |y| {
        for (0..image.width) |x| {
            std.log.info("Rendering... ({}%)", .{
                @round(10.0 * @as(f32, @floatFromInt(y * image.width + x)) / @as(f32, @floatFromInt(image.width * image.height - 1)) * 100.0) / 10.0,
            });
            const sx = 2.0 * @as(f32, @floatFromInt(x)) / @as(f32, @floatFromInt(image.width - 1)) - 1.0;
            const sy = -(2.0 * @as(f32, @floatFromInt(y)) / @as(f32, @floatFromInt(image.height - 1)) - 1.0);
            const ray = camera.ray(sx, sy);
            var color: Vec3 = .zero;
            for (0..samples_per_pixel) |_| {
                color = color.add(trace(ray, &scene, max_bounces, random));
            }
            color = color.scale(1.0 / @as(f32, @floatFromInt(samples_per_pixel)));
            // color = tonemapReinhard(color);
            // color = gammaCorrect(color);
            color = color.clamp(0.0, 1.0);
            image.set(x, y, color);
        }
    }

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

const Model = struct {
    mesh: Mesh,
    material: Material,
};

fn trace(
    ray: Ray,
    scene: []const Model,
    bounces: usize,
    random: std.Random,
) Vec3 {
    if (bounces == 0) return .zero;

    var closest: ?struct { hit: Hit, model: Model } = null;
    // var closest_hit: ?Hit = null;
    for (scene) |model| {
        if (shootRayMesh(ray, model.mesh)) |hit| {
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

        const point = ray.at(distance);

        const epsilon = 0.001;

        const material = model.material;
        const albedo = material.albedo;
        const emission = material.emission;

        const bounced: Ray = .{
            .origin = point.add(normal.scale(epsilon)),
            .direction = Vec3.randomInHemisphere(normal, random),
        };

        const incoming = trace(bounced, scene, bounces - 1, random);

        return incoming.mul(albedo).add(emission);
    }

    return sampleSkybox(ray.direction);
}

const Hit = struct {
    distance: f32,
    normal: Vec3,
};

fn shootRayMesh(ray: Ray, mesh: Mesh) ?Hit {
    var closest_hit: ?Hit = null;
    for (mesh.triangles) |triangle| {
        if (shootRayTriangle(ray, triangle)) |hit| {
            if (closest_hit == null or hit.distance < closest_hit.?.distance) {
                closest_hit = hit;
            }
        }
    }
    return closest_hit;
}

fn shootRayTriangle(ray: Ray, triangle: Mesh.Triangle) ?Hit {

    // Intersection (Möller Trumbore)

    const o = ray.origin;
    const d = ray.direction;

    const v0 = triangle.v0;
    const v1 = triangle.v1;
    const v2 = triangle.v2;

    const a = v0.pos;
    const b = v1.pos;
    const c = v2.pos;

    const ab = b.sub(a);
    const ac = c.sub(a);

    const s = o.sub(a);
    const s1 = d.cross(ac);
    const s2 = s.cross(ab);

    const fac = 1.0 / s1.dot(ab);

    const t = fac * s2.dot(ac);

    if (t <= 0.0) return null;

    const b1 = fac * s1.dot(s);

    if (b1 < 0.0) return null;

    const b2 = fac * s2.dot(d);
    if (b2 < 0.0) return null;

    if (b1 + b2 > 1.0) return null;

    // Normal (counter-clockwise)

    // const bc = c.sub(b);
    // const n = ab.cross(bc).normalize();
    const n = ab.cross(ac).normalize();

    return .{
        .distance = t,
        .normal = if (d.dot(n) < 0.0) n else n.negate(),
    };
}

fn sampleSkybox(direction: Vec3) Vec3 {
    // simple skybox
    // sky gradient based on height
    // _ = direction;
    // return .scale(.one, 0.1);
    const fac = (direction.dot(Camera.world_up) + 1.0) * 0.5;
    const bottom: Vec3 = .{ .x = 0.1, .y = 0.1, .z = 0.1 };
    const top: Vec3 = .{ .x = 0.95, .y = 0.9, .z = 1.0 };
    return .lerp(bottom, top, fac);
}

fn tonemapReinhard(color: Vec3) Vec3 {
    return .{
        .x = color.x / (color.x + 1.0),
        .y = color.y / (color.y + 1.0),
        .z = color.z / (color.z + 1.0),
    };
}

fn gammaCorrect(color: Vec3) Vec3 {
    return .{
        .x = std.math.pow(f32, color.x, 1.0 / 2.2),
        .y = std.math.pow(f32, color.y, 1.0 / 2.2),
        .z = std.math.pow(f32, color.z, 1.0 / 2.2),
    };
}
