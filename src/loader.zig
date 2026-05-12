const std = @import("std");

const Mesh = @import("Mesh.zig");

pub const MeshFormat = enum { obj };

pub fn openAndReadMeshFromFile(io: std.Io, allocator: std.mem.Allocator, filename: []const u8, format: MeshFormat) !Mesh {
    const dir: std.Io.Dir = .cwd();
    const file = try dir.openFile(io, filename, .{});
    defer file.close(io);
    return readMeshFromFile(io, allocator, file, format);
}

pub fn readMeshFromFile(io: std.Io, allocator: std.mem.Allocator, file: std.Io.File, format: MeshFormat) !Mesh {
    var buffer: [1024]u8 = undefined;
    var file_reader = file.reader(io, &buffer);
    const reader = &file_reader.interface;
    return try readMesh(reader, allocator, format);
}

pub fn readMesh(reader: *std.Io.Reader, allocator: std.mem.Allocator, format: MeshFormat) !Mesh {
    return switch (format) {
        .obj => try readMeshObj(reader, allocator),
    };
}

pub fn readMeshObj(reader: *std.Io.Reader, allocator: std.mem.Allocator) !Mesh {
    var vertices: std.ArrayList(Mesh.Triangle.Vertex) = .empty;
    defer vertices.deinit(allocator);

    var triangles: std.ArrayList(Mesh.Triangle) = .empty;
    errdefer triangles.deinit(allocator);

    var stack: std.ArrayList(Mesh.Triangle.Vertex) = try .initCapacity(allocator, 3);
    defer stack.deinit(allocator);

    while (try reader.takeDelimiter('\n')) |line| {
        const trimmed = std.mem.trim(u8, line, "\n\r\t ");
        var splits = std.mem.tokenizeScalar(u8, trimmed, ' ');
        if (splits.next()) |first| {
            if (std.mem.eql(u8, first, "v")) {
                const x = try std.fmt.parseFloat(f32, splits.next() orelse return error.BadFormat);
                const y = try std.fmt.parseFloat(f32, splits.next() orelse return error.BadFormat);
                const z = try std.fmt.parseFloat(f32, splits.next() orelse return error.BadFormat);
                const vertex: Mesh.Triangle.Vertex = .{
                    .pos = .{ .x = x, .y = y, .z = z },
                };
                try vertices.append(allocator, vertex);
            }
            if (std.mem.eql(u8, first, "f")) {
                stack.clearRetainingCapacity();
                while (splits.next()) |chunk| {
                    var v_splits = std.mem.tokenizeScalar(u8, chunk, '/');
                    const v_str = v_splits.next() orelse chunk;
                    const v = try std.fmt.parseUnsigned(usize, v_str, 10);
                    const vertex = vertices.items[v - 1];
                    try stack.append(allocator, vertex);
                    if (stack.items.len >= 3) {
                        const triangle: Mesh.Triangle = .{
                            .v0 = stack.items[0],
                            .v1 = stack.items[stack.items.len - 2],
                            .v2 = stack.items[stack.items.len - 1],
                        };
                        try triangles.append(allocator, triangle);
                    }
                }
            }
            std.log.debug("'{s}' is not vertex or face info, skipping", .{first});
        } else {
            std.log.debug("'{s}' is not splittable, skipping", .{line});
        }
    }
    return .{
        .triangles = try triangles.toOwnedSlice(allocator),
    };
}
