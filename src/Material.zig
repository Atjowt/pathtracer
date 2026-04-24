const Material = @This();

const Vec3 = @import("Vec3.zig");
const Color = @import("Color.zig");
const Ray = @import("Ray.zig");

const std = @import("std");

albedo: Color = .black,

roughness: f32 = 1.0,

/// metals tint their reflections, dielectrics (plastic, wood) do not.
metallic: f32 = 0.0,

emission: Color = .black,

ior: f32 = 1.0,

transmission: f32 = 0.0,

pub fn sample(
    material: Material,
    direction: Vec3,
    normal: Vec3,
    backface: bool,
    random: std.Random,
) struct {
    bounce: Vec3,
    attenuation: Color,
    transmitted: bool,
} {
    const reflect_dir = direction.reflect(normal);
    const diffuse_dir = Vec3.randomInHemisphere(normal, random);
    const specular_dir = Vec3.lerp(reflect_dir, diffuse_dir, material.roughness).normalize();

    const cos_theta = @max(0.0, -direction.dot(normal));
    const fresnel_factor = std.math.pow(f32, 1.0 - cos_theta, 5.0);

    // metals have colored f0 derived from albedo, dielectrics use 0.04
    const f0 = Color.mix(.{ .r = 0.04, .g = 0.04, .b = 0.04 }, material.albedo, material.metallic);
    const fresnel: Color = .{
        .r = f0.r + (1.0 - f0.r) * fresnel_factor,
        .g = f0.g + (1.0 - f0.g) * fresnel_factor,
        .b = f0.b + (1.0 - f0.b) * fresnel_factor,
    };

    // specular probability: metals always specular, dielectrics use fresnel luminance
    const fresnel_luminance = fresnel.r * 0.2126 + fresnel.g * 0.7152 + fresnel.b * 0.0722;
    const specular_probability = (material.metallic + (1.0 - material.metallic) * fresnel_luminance) * (1.0 - material.roughness);

    const transmit_probability = material.transmission * (1.0 - material.metallic);
    const remaining = 1.0 - specular_probability;
    const adjusted_transmit = transmit_probability * remaining;
    const adjusted_diffuse = (1.0 - transmit_probability) * remaining;

    // std.log.debug("specular_probability = {} ; adjusted_transmit = {}", .{ specular_probability, adjusted_transmit });

    const roll = random.float(f32);
    if (roll < specular_probability) {
        // specular path — metals tint by albedo via fresnel, dielectrics get white fresnel
        return .{
            .bounce = specular_dir,
            .attenuation = fresnel.scale(1.0 / specular_probability),
            .transmitted = false,
        };
    } else if (roll < specular_probability + adjusted_transmit) {
        const eta = if (backface) material.ior else 1.0 / material.ior;
        // std.log.debug("eta = {}", .{eta});
        // const refracted = Vec3.refract(direction, normal, eta) orelse reflect_dir; // fallback to reflect on TIR
        const maybe_refracted = Vec3.refract(direction, normal, eta);
        // if (maybe_refracted == null) std.log.debug("TIR!", .{});
        const refracted = maybe_refracted orelse reflect_dir;
        // const refracted = direction;
        return .{
            .bounce = refracted,
            .attenuation = material.albedo.scale(1.0 / adjusted_transmit),
            .transmitted = true,
        };
    } else {
        // diffuse path — only dielectrics, metals have no diffuse
        const diffuse_attenuation = material.albedo.scale(1.0 - material.metallic);
        return .{
            .bounce = diffuse_dir,
            .attenuation = diffuse_attenuation.scale(1.0 / adjusted_diffuse),
            .transmitted = false,
        };
    }
}
