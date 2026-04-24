const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const raytracing_mod = b.addModule("raytracing", .{
        .target = target,
        .optimize = optimize,
        .root_source_file = b.path("src/root.zig"),
        .imports = &.{},
    });

    const raylib_dep = b.dependency("raylib_zig", .{
        .target = target,
        .optimize = optimize,
    });
    const raylib_mod = raylib_dep.module("raylib"); // main raylib module
    const raygui_mod = raylib_dep.module("raygui"); // raygui module
    const raylib_lib = raylib_dep.artifact("raylib"); // raylib C library
    const example_exe = b.addExecutable(.{
        .name = "zig_raytracer",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "raytracing", .module = raytracing_mod },
                .{ .name = "raylib", .module = raylib_mod },
                .{ .name = "raygui", .module = raygui_mod },
            },
        }),
    });
    example_exe.linkLibrary(raylib_lib);
    b.installArtifact(example_exe);

    const run_step = b.step("run", "Run the example");

    const run_cmd = b.addRunArtifact(example_exe);
    run_step.dependOn(&run_cmd.step);

    run_cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| {
        run_cmd.addArgs(args);
    }
}
