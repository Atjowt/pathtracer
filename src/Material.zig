const Material = @This();

const std = @import("std");

const Vec3 = @import("Vec3.zig");

albedo: Vec3 = .one,
emission: Vec3 = .zero,
roughness: f32 = 0.8,
metallic: f32 = 0.0,

const Sample = struct {
    direction: Vec3,
    reflectance: Vec3,
};

pub fn sample(material: Material, normal: Vec3, ray_in: Vec3, random: std.Random) Sample {
    const f0: Vec3 = .lerp(.splat(0.04), material.albedo, material.metallic);

    const half_vec = sampleGGX(normal, material.roughness, random);
    const specular_dir: Vec3 = .reflect(ray_in, half_vec);
    const cos_theta = @max(0.0, specular_dir.dot(normal));

    const fresnel = fresnelSchlick(f0, cos_theta);

    const specular_prob = (fresnel.x + fresnel.y + fresnel.z) / 3.0;

    if (random.float(f32) < specular_prob) {
        return .{
            .direction = specular_dir,
            .reflectance = fresnel.scale(1.0 / specular_prob),
        };
    } else {
        const diffuse_dir: Vec3 = .randomCosineHemisphere(normal, random);
        const diffuse_weight = material.albedo.scale(1.0 - material.metallic);
        return .{
            .direction = diffuse_dir,
            .reflectance = diffuse_weight.scale(1.0 / (1.0 - specular_prob)),
        };
    }
}

fn fresnelSchlick(f0: Vec3, cos_theta: f32) Vec3 {
    const t = std.math.pow(f32, 1.0 - cos_theta, 5.0);
    return f0.add(Vec3.splat(1.0).sub(f0).scale(t));
}

fn sampleGGX(normal: Vec3, roughness: f32, random: std.Random) Vec3 {
    const a = roughness * roughness;
    const r1 = random.float(f32);
    const r2 = random.float(f32);

    const theta = std.math.atan(a * std.math.sqrt(r1) / @sqrt(1.0 - r1));
    const phi = std.math.tau * r2;

    const sin_theta = @sin(theta);
    const cos_theta = @cos(theta);

    const h_local: Vec3 = .{
        .x = sin_theta * std.math.cos(phi),
        .y = sin_theta * std.math.sin(phi),
        .z = cos_theta,
    };

    const up: Vec3 = if (@abs(normal.x) < 0.9)
        .{ .x = 1.0, .y = 0.0, .z = 0.0 }
    else
        .{ .x = 0.0, .y = 1.0, .z = 0.0 };

    const tangent = normal.cross(up).normalize();
    const bitangent = normal.cross(tangent);

    return tangent.scale(h_local.x)
        .add(bitangent.scale(h_local.y))
        .add(normal.scale(h_local.z))
        .normalize();
}
