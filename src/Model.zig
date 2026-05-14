const Model = @This();

const Mesh = @import("Mesh.zig");
const Material = @import("Material.zig");
const Transform = @import("Transform.zig");
const BVH = @import("BVH.zig");
const Box = @import("Box.zig");

const geometry = @import("geometry.zig");

mesh: Mesh,
// bvh: *BVH,
material: Material = .{},
transform: Transform = .{},

// pub fn boundingBox(model: Model) Box {
//     var box = geometry.boundingBox(model.mesh);
//     box.min = model.transform.apply(box.min);
//     box.max = model.transform.apply(box.max);
//     return box;
// }
