const Image = @This();

const std = @import("std");
const utils = @import("utils.zig");
const Color = @import("Color.zig");

width: usize,
height: usize,
buffer: [*]Color,

pub fn init(allocator: std.mem.Allocator, width: usize, height: usize) !Image {
    return .{
        .width = width,
        .height = height,
        .buffer = (try allocator.alloc(Color, width * height)).ptr,
    };
}

pub fn deinit(image: Image, allocator: std.mem.Allocator) void {
    allocator.free(image.buffer[0 .. image.width * image.height]);
}

pub fn getPixel(image: Image, x: usize, y: usize) !Color {
    if (x < 0 or x >= image.width or y < 0 or y >= image.height) {
        return error.OutOfBounds;
    }
    return image.buffer[y * image.width + x];
}

pub fn setPixel(image: *Image, x: usize, y: usize, color: Color) !void {
    if (x < 0 or x >= image.width or y < 0 or y >= image.height) {
        return error.OutOfBounds;
    }
    image.buffer[y * image.width + x] = color;
}

pub fn writePpm(image: Image, writer: *std.Io.Writer) !void {
    try writer.print("P3\n{} {}\n{}\n", .{ image.width, image.height, 255 });
    for (0..image.height) |y| {
        for (0..image.width) |x| {
            const color = try image.getPixel(x, y);
            const r: u8 = @intFromFloat(utils.relerp0(color.r, 1.0, 255.999));
            const g: u8 = @intFromFloat(utils.relerp0(color.g, 1.0, 255.999));
            const b: u8 = @intFromFloat(utils.relerp0(color.b, 1.0, 255.999));
            try writer.print("{} {} {}\n", .{ r, g, b });
        }
    }
}
