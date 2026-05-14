const Mesh = @This();

const Vec3 = @import("Vec3.zig");

const std = @import("std");

triangles: []const Triangle,

pub const Triangle = struct {
    v0: Vertex,
    v1: Vertex,
    v2: Vertex,

    pub const Vertex = struct {
        pos: Vec3,
    };

    pub fn centroid(triangle: Triangle) Vec3 {
        const p0 = triangle.v0.pos;
        const p1 = triangle.v1.pos;
        const p2 = triangle.v2.pos;
        return .div(.add(p0, .add(p1, p2)), .splat(3.0));
    }

    pub fn normal(triangle: Triangle) Vec3 {
        const a = triangle.v0.pos;
        const b = triangle.v1.pos;
        const c = triangle.v2.pos;
        const ab = b.sub(a);
        const ac = c.sub(a);
        return ab.cross(ac).normalize();
    }
};

pub const tri: Mesh = .{
    .triangles = &.{
        .{
            .v0 = .{ .pos = .{ .x = 0.0, .y = 0.0, .z = 0.0 } },
            .v1 = .{ .pos = .{ .x = 1.0, .y = 0.0, .z = 0.0 } },
            .v2 = .{ .pos = .{ .x = 1.0, .y = 1.0, .z = 0.0 } },
        },
    },
};

// pub const quad: Mesh = .{
//     .triangles = &.{
//         .{
//             .v0 = .{ .pos = .{ .x = 0.0, .y = 0.0, .z = 0.0 } },
//             .v1 = .{ .pos = .{ .x = 1.0, .y = 0.0, .z = 0.0 } },
//             .v2 = .{ .pos = .{ .x = 1.0, .y = 1.0, .z = 0.0 } },
//         },
//         .{
//             .v0 = .{ .pos = .{ .x = 1.0, .y = 1.0, .z = 0.0 } },
//             .v1 = .{ .pos = .{ .x = 0.0, .y = 1.0, .z = 0.0 } },
//             .v2 = .{ .pos = .{ .x = 0.0, .y = 0.0, .z = 0.0 } },
//         },
//     },
// };

pub const quad: Mesh = .{
    .triangles = &.{
        .{
            .v0 = .{ .pos = .{ .x = -1.0, .y = -1.0, .z = 0.0 } },
            .v1 = .{ .pos = .{ .x = 1.0, .y = -1.0, .z = 0.0 } },
            .v2 = .{ .pos = .{ .x = 1.0, .y = 1.0, .z = 0.0 } },
        },
        .{
            .v0 = .{ .pos = .{ .x = 1.0, .y = 1.0, .z = 0.0 } },
            .v1 = .{ .pos = .{ .x = -1.0, .y = 1.0, .z = 0.0 } },
            .v2 = .{ .pos = .{ .x = -1.0, .y = -1.0, .z = 0.0 } },
        },
    },
};

pub const cube: Mesh = .{
    .triangles = &.{

        // Top Face (+Z normal)
        .{ .v0 = .{ .pos = .{ .x = -1.0, .y = -1.0, .z = 1.0 } }, .v1 = .{ .pos = .{ .x = 1.0, .y = -1.0, .z = 1.0 } }, .v2 = .{ .pos = .{ .x = 1.0, .y = 1.0, .z = 1.0 } } },
        .{ .v0 = .{ .pos = .{ .x = 1.0, .y = 1.0, .z = 1.0 } }, .v1 = .{ .pos = .{ .x = -1.0, .y = 1.0, .z = 1.0 } }, .v2 = .{ .pos = .{ .x = -1.0, .y = -1.0, .z = 1.0 } } },

        // Bottom Face (-Z normal)
        .{ .v0 = .{ .pos = .{ .x = -1.0, .y = -1.0, .z = -1.0 } }, .v2 = .{ .pos = .{ .x = 1.0, .y = -1.0, .z = -1.0 } }, .v1 = .{ .pos = .{ .x = 1.0, .y = 1.0, .z = -1.0 } } },
        .{ .v0 = .{ .pos = .{ .x = 1.0, .y = 1.0, .z = -1.0 } }, .v2 = .{ .pos = .{ .x = -1.0, .y = 1.0, .z = -1.0 } }, .v1 = .{ .pos = .{ .x = -1.0, .y = -1.0, .z = -1.0 } } },

        // Right Face (+X normal)
        .{ .v0 = .{ .pos = .{ .y = 1.0, .z = -1.0, .x = 1.0 } }, .v1 = .{ .pos = .{ .y = -1.0, .z = -1.0, .x = 1.0 } }, .v2 = .{ .pos = .{ .y = -1.0, .z = 1.0, .x = 1.0 } } },
        .{ .v0 = .{ .pos = .{ .y = -1.0, .z = 1.0, .x = 1.0 } }, .v1 = .{ .pos = .{ .y = 1.0, .z = 1.0, .x = 1.0 } }, .v2 = .{ .pos = .{ .y = 1.0, .z = -1.0, .x = 1.0 } } },

        // Left Face (-X normal)
        .{ .v0 = .{ .pos = .{ .y = 1.0, .z = -1.0, .x = -1.0 } }, .v2 = .{ .pos = .{ .y = -1.0, .z = -1.0, .x = -1.0 } }, .v1 = .{ .pos = .{ .y = -1.0, .z = 1.0, .x = -1.0 } } },
        .{ .v0 = .{ .pos = .{ .y = -1.0, .z = 1.0, .x = -1.0 } }, .v2 = .{ .pos = .{ .y = 1.0, .z = 1.0, .x = -1.0 } }, .v1 = .{ .pos = .{ .y = 1.0, .z = -1.0, .x = -1.0 } } },

        // Back Face (+Y normal)
        .{ .v0 = .{ .pos = .{ .x = 1.0, .z = -1.0, .y = 1.0 } }, .v1 = .{ .pos = .{ .x = -1.0, .z = -1.0, .y = 1.0 } }, .v2 = .{ .pos = .{ .x = -1.0, .z = 1.0, .y = 1.0 } } },
        .{ .v0 = .{ .pos = .{ .x = -1.0, .z = 1.0, .y = 1.0 } }, .v1 = .{ .pos = .{ .x = 1.0, .z = 1.0, .y = 1.0 } }, .v2 = .{ .pos = .{ .x = 1.0, .z = -1.0, .y = 1.0 } } },

        // Front Face (-Y normal)
        .{ .v0 = .{ .pos = .{ .x = 1.0, .z = -1.0, .y = -1.0 } }, .v2 = .{ .pos = .{ .x = -1.0, .z = -1.0, .y = -1.0 } }, .v1 = .{ .pos = .{ .x = -1.0, .z = 1.0, .y = -1.0 } } },
        .{ .v0 = .{ .pos = .{ .x = -1.0, .z = 1.0, .y = -1.0 } }, .v2 = .{ .pos = .{ .x = 1.0, .z = 1.0, .y = -1.0 } }, .v1 = .{ .pos = .{ .x = 1.0, .z = -1.0, .y = -1.0 } } },
    },
};
