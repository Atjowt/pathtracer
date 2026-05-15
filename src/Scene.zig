const Scene = @This();

const std = @import("std");

const Vec3 = @import("Vec3.zig");
const Camera = @import("Camera.zig");
const Model = @import("Model.zig");
const Ray = @import("Ray.zig");
const Skybox = @import("Skybox.zig");
const Mesh = @import("Mesh.zig");
const Transform = @import("Transform.zig");
const Material = @import("Material.zig");

const geometry = @import("geometry.zig");
const bvh = @import("bvh.zig");

const BuiltModel = struct {
    bvh_root: *bvh.Node,
    transform: Transform,
    material: Material,
};

built_models: []const BuiltModel,
// triangles: []const Mesh.Triangle,

pub fn build(
    allocator: std.mem.Allocator,
    bvh_split_strategy: bvh.SplitStrategy,
    models: []const Model,
) !Scene {
    const built_models = try allocator.alloc(BuiltModel, models.len);
    // var triangle_list: std.ArrayList(Mesh.Triangle) = .empty;
    for (models, built_models) |model, *built_model| {
        built_model.* = .{
            .material = model.material,
            .transform = model.transform,
            .bvh_root = try bvh.build(model.mesh.triangles, bvh_split_strategy, allocator),
        };
        // for (model.mesh.triangles) |triangle| {
        //     try triangle_list.append(allocator, triangle);
        // }
    }
    // const triangles = try triangle_list.toOwnedSlice(allocator);
    // const bvh = BVH.build(triangles, subdivisions, allocator);
    return .{
        .built_models = built_models,
        // .triangles = triangles,
    };
}

pub fn destroy(scene: Scene, allocator: std.mem.Allocator) void {
    allocator.free(scene.built_models);
}

pub fn trace(
    scene: Scene,
    ray: Ray,
    bounces: usize,
    random: std.Random,
    skybox: Skybox,
) Vec3 {
    var closest: ?struct { hit: geometry.Hit, built_model: BuiltModel } = null;
    for (scene.built_models) |built_model| {
        const local_ray = built_model.transform.applyToRay(ray);
        // const bounding_box = model.boundingBox();
        // if (!geometry.rayIntersectsBox(local_ray, bounding_box)) {
        //     continue; // missed bounding box entirely
        // }
        if (built_model.bvh_root.shootRay(local_ray, std.math.inf(f32))) |local_hit| {
            // if (geometry.shootRayMesh(local_ray, model.mesh)) |local_hit| {
            const local_point = local_ray.at(local_hit.distance);
            const world_point = built_model.transform.apply(local_point);
            const world_distance = world_point.sub(ray.origin).magnitude();
            const world_normal = built_model.transform.applyToNormal(local_hit.normal).normalize();
            const hit: geometry.Hit = .{
                .distance = world_distance,
                .normal = world_normal,
            };
            if (closest == null or hit.distance < closest.?.hit.distance) {
                closest = .{ .hit = hit, .built_model = built_model };
            }
        }
    }

    if (closest) |result| {
        const built_model = result.built_model;
        const hit = result.hit;
        const distance = hit.distance;
        const normal = hit.normal;

        const material = built_model.material;
        const emission = material.emission;

        if (bounces == 0) return emission;

        const point = ray.at(distance);
        const epsilon = 0.001;

        const sample = material.sample(normal, ray.direction, random);

        const p_survive = @max(sample.reflectance.x, @max(sample.reflectance.y, sample.reflectance.z));

        // Russian Roulette
        if (random.float(f32) > p_survive) {
            return emission; // bye bye
        }

        const bounced: Ray = .{
            .origin = point.add(normal.scale(epsilon)),
            .direction = sample.direction,
        };

        const incoming = scene.trace(bounced, bounces - 1, random, skybox);

        const compensated = incoming.mul(sample.reflectance).scale(1.0 / p_survive);

        return compensated.add(emission);
    }

    return skybox.sample(ray.direction);
}
