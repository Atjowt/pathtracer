const Box = @This();

const Vec3 = @import("Vec3.zig");

min: Vec3,
max: Vec3,

pub fn centroid(box: Box) Vec3 {
    return .div(.add(box.min, box.max), .splat(2.0));
}

pub fn contains(box: Box, p: Vec3) Vec3 {
    return box.min.x <= p.x and p.x <= box.max.x and
        box.min.y <= p.y and p.y <= box.max.y and
        box.min.z <= p.z and p.z <= box.max.z;
}
