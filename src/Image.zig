const Image = @This();

const std = @import("std");
const Vec3 = @import("Vec3.zig");

width: usize,
height: usize,
colors: [*]Vec3,

pub fn init(allocator: std.mem.Allocator, width: usize, height: usize) !Image {
    return .{
        .width = width,
        .height = height,
        .colors = (try allocator.alloc(Vec3, width * height)).ptr,
    };
}

pub fn deinit(image: Image, allocator: std.mem.Allocator) void {
    allocator.free(image.colors[0 .. image.width * image.height]);
}

pub fn aspect(image: Image) f32 {
    return @as(f32, @floatFromInt(image.width)) / @as(f32, @floatFromInt(image.height));
}

pub fn set(image: Image, x: usize, y: usize, color: Vec3) void {
    image.colors[y * image.width + x] = color;
}

pub fn get(image: Image, x: usize, y: usize) Vec3 {
    return image.colors[y * image.width + x];
}

pub fn write(image: Image, writer: *std.Io.Writer, format: enum { ppm }) !void {
    switch (format) {
        .ppm => try image.savePpm(writer),
    }
}

fn savePpm(image: Image, writer: *std.Io.Writer) !void {
    try writer.print("P3\n{} {}\n255\n", .{ image.width, image.height });
    for (0..image.height) |y| {
        for (0..image.width) |x| {
            const color = image.get(x, y);
            const r: u8 = @trunc(255.999 * color.x);
            const g: u8 = @trunc(255.999 * color.y);
            const b: u8 = @trunc(255.999 * color.z);
            try writer.print("{}\t{}\t{}\n", .{ r, g, b });
        }
    }
}
