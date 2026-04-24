const std = @import("std");

const raytracing = @import("raytracing");
const Vec3 = raytracing.Vec3;
const Camera = raytracing.Camera;
const Color = raytracing.Color;
const Scene = raytracing.Scene;
const Description = raytracing.Description;

const rl = @import("raylib");
const rg = @import("raygui");

const Options = struct {
    image_width: usize,
    image_height: usize,
    samples_per_pixel: usize,
    max_depth: usize,
    accumulate: bool,
    mouse_sensitivity_x: f32,
    mouse_sensitivity_y: f32,
    camera_speed: f32,

    pub fn aspectRatio(options: Options) f32 {
        const width: f32 = @floatFromInt(options.image_width);
        const height: f32 = @floatFromInt(options.image_height);
        return width / height;
    }
};

fn tonemapChannel(value: f32) u8 {
    const compressed = value / (1.0 + value);
    const gamma = std.math.pow(f32, compressed, 1.0 / 2.2);
    return @intFromFloat(255.999 * gamma);
}

fn tonemap(
    image_width: usize,
    image_height: usize,
    sample_count: usize,
    hdr: [*]const Color,
    out: [*][3]u8,
) void {
    const norm_samples = 1.0 / @as(f32, @floatFromInt(sample_count));
    for (0..image_width * image_height) |index| {
        out[index][0] = tonemapChannel(hdr[index].r * norm_samples);
        out[index][1] = tonemapChannel(hdr[index].g * norm_samples);
        out[index][2] = tonemapChannel(hdr[index].b * norm_samples);
    }
}

fn clear(buffer: []Color) void {
    for (buffer) |*color| {
        color.* = .black;
    }
}

pub fn main() !void {

    // Allocator
    // var debug_allocator: std.heap.DebugAllocator(.{}) = .init;
    // defer {
    //     const check = debug_allocator.deinit();
    //     std.debug.assert(check == .ok);
    // }
    // const allocator = debug_allocator.allocator();
    const allocator = std.heap.smp_allocator;

    // PRNG
    const prng_seed: u64 = @intCast(std.time.microTimestamp());
    var default_prng: std.Random.DefaultPrng = .init(prng_seed);
    const random = default_prng.random();

    var options: Options = .{
        .image_width = 512,
        .image_height = 512,
        .samples_per_pixel = 1,
        .max_depth = 8,
        .accumulate = true,
        .mouse_sensitivity_x = 1.0,
        .mouse_sensitivity_y = 1.0,
        .camera_speed = 3.0,
    };

    std.log.info("Loading scene ...", .{});
    var scene = blk: {
        const description: Description = try .parseFromZonFile("scene.zon", allocator);
        defer description.free(allocator);
        break :blk try description.scene.instantiate(allocator);
    };
    defer Description.Scene.destroy(scene, allocator);
    std.log.info("Scene loaded.", .{});

    rl.setTraceLogLevel(.warning);
    // rl.setTargetFPS(30);
    rl.initWindow(480 / 1, 360 / 1, "Blender 2");
    defer rl.closeWindow();
    rl.setWindowState(.{
        .window_resizable = true,
    });
    rl.setExitKey(.null);

    var render_timer: std.time.Timer = try .start();

    var render_buffer = try allocator.alloc(
        Color,
        options.image_width * options.image_height,
    );
    defer allocator.free(render_buffer);
    clear(render_buffer);
    var sample_count: usize = 0;

    var pool: std.Thread.Pool = undefined;
    try pool.init(.{
        .allocator = allocator,
    });
    defer pool.deinit();

    var cursor_locked = false;

    while (!rl.windowShouldClose()) {
        if (rl.isKeyPressed(.escape)) {
            rl.enableCursor();
            rg.unlock();
            cursor_locked = false;
        }
        if (rl.isKeyPressed(.i)) {
            rl.disableCursor();
            rg.lock();
            cursor_locked = true;
        }

        if (rl.isKeyPressed(.r)) {
            std.log.info("Reloading scene...", .{});
            // destroy the current scene
            Description.Scene.destroy(scene, allocator);
            // load and instantiate the new one
            scene = blk: {
                const description: Description = try .parseFromZonFile("scene.zon", allocator);
                defer description.free(allocator);
                break :blk try description.scene.instantiate(allocator);
            };
            std.log.info("Scene reloaded.", .{});
            // clear the render buffer
            clear(render_buffer);
            sample_count = 0;
        }

        const camera_speed = options.camera_speed;

        if (rl.isKeyDown(.right) or rl.isKeyDown(.d)) {
            const right = scene.camera.right();
            const right_ground: Vec3 = .xyz(right.x, right.y, 0.0);
            const move = right_ground.normalize().scale(camera_speed * rl.getFrameTime());
            scene.camera.position = scene.camera.position.add(move);
            clear(render_buffer);
            sample_count = 0;
        }

        if (rl.isKeyDown(.left) or rl.isKeyDown(.a)) {
            const left = scene.camera.right().negate();
            const left_ground: Vec3 = .xyz(left.x, left.y, 0.0);
            const move = left_ground.normalize().scale(camera_speed * rl.getFrameTime());
            scene.camera.position = scene.camera.position.add(move);
            clear(render_buffer);
            sample_count = 0;
        }

        if (rl.isKeyDown(.up) or rl.isKeyDown(.w)) {
            const forward = scene.camera.forward();
            const forward_ground: Vec3 = .xyz(forward.x, forward.y, 0.0);
            const move = forward_ground.normalize().scale(camera_speed * rl.getFrameTime());
            scene.camera.position = scene.camera.position.add(move);
            clear(render_buffer);
            sample_count = 0;
        }

        if (rl.isKeyDown(.down) or rl.isKeyDown(.s)) {
            const backward = scene.camera.forward().negate();
            const backward_ground: Vec3 = .xyz(backward.x, backward.y, 0.0);
            const move = backward_ground.normalize().scale(camera_speed * rl.getFrameTime());
            scene.camera.position = scene.camera.position.add(move);
            clear(render_buffer);
            sample_count = 0;
        }

        if (rl.isKeyDown(.space)) {
            const move = Camera.world_up.scale(camera_speed * rl.getFrameTime());
            scene.camera.position = scene.camera.position.add(move);
            clear(render_buffer);
            sample_count = 0;
        }

        if (rl.isKeyDown(.left_shift)) {
            const move = Camera.world_up.scale(-camera_speed * rl.getFrameTime());
            scene.camera.position = scene.camera.position.add(move);
            clear(render_buffer);
            sample_count = 0;
        }

        const screen_width: usize = @intCast(rl.getScreenWidth());
        const screen_height: usize = @intCast(rl.getScreenHeight());

        if (cursor_locked) {
            var mouse_delta = rl.getMouseDelta();
            mouse_delta.x /= @as(f32, @floatFromInt(screen_width));
            mouse_delta.y /= @as(f32, @floatFromInt(screen_height));
            if (@abs(mouse_delta.x) > 0.01) {
                scene.camera.yaw += options.mouse_sensitivity_x * -mouse_delta.x;
                clear(render_buffer);
                sample_count = 0;
            }
            if (@abs(mouse_delta.y) > 0.01) {
                scene.camera.pitch += options.mouse_sensitivity_y * -mouse_delta.y;
                scene.camera.pitch = std.math.clamp(
                    scene.camera.pitch,
                    -std.math.tau / 4.0 + 0.1,
                    std.math.tau / 4.0 - 0.1,
                );
                clear(render_buffer);
                sample_count = 0;
            }
        }

        if (screen_width != options.image_width or screen_height != options.image_height or scene.camera.aspect_ratio != options.aspectRatio()) {
            options.image_width = screen_width;
            options.image_height = screen_height;
            scene.camera.aspect_ratio = options.aspectRatio();
            render_buffer = try allocator.realloc(
                render_buffer,
                options.image_width * options.image_height,
            );
            clear(render_buffer);
            sample_count = 0;
        }

        const hdr = try allocator.alloc(Color, options.image_width * options.image_height);
        defer allocator.free(hdr);

        render_timer.reset();

        try scene.camera.renderProgressive(
            scene.instances,
            options.samples_per_pixel,
            options.max_depth,
            options.image_width,
            options.image_height,
            random,
            &pool,
            render_buffer.ptr,
        );

        const render_time_ns = render_timer.read();

        sample_count += options.samples_per_pixel;

        const presentation_buffer = try allocator.alloc([3]u8, options.image_width * options.image_height);
        defer allocator.free(presentation_buffer);

        tonemap(
            options.image_width,
            options.image_height,
            sample_count,
            render_buffer.ptr,
            presentation_buffer.ptr,
        );

        var rl_image: rl.Image = .genColor(
            @intCast(options.image_width),
            @intCast(options.image_height),
            .magenta,
        );
        defer rl_image.unload();

        for (0..options.image_height) |y| {
            for (0..options.image_width) |x| {
                const index = y * options.image_width + x;
                rl_image.drawPixel(@intCast(x), @intCast(y), .{
                    .r = presentation_buffer[index][0],
                    .g = presentation_buffer[index][1],
                    .b = presentation_buffer[index][2],
                    .a = 255,
                });
            }
        }

        const rl_tex: rl.Texture = try .fromImage(rl_image);
        defer rl_tex.unload();

        // draw
        rl.beginDrawing();
        defer rl.endDrawing();
        rl.clearBackground(.black);
        rl_tex.draw(0, 0, .white);

        rl.drawCircleLines(
            @intCast(screen_width / 2 - 1),
            @intCast(screen_height / 2 - 1),
            5.0,
            rl.Color.white.alpha(0.5),
        );

        // UI
        rl.drawText(rl.textFormat("%u samples", .{sample_count}), 4, 4, 16, .dark_blue);
        rl.drawText(rl.textFormat("%u ms", .{render_time_ns / std.time.ns_per_ms}), 4, 24, 16, .dark_blue);
        // rl.drawText(rl.textFormat("yaw: %.2f rad", .{scene.camera.yaw}), 4, 32, 16, .green);
        // rl.drawText(rl.textFormat("pitch: %.2f rad", .{scene.camera.pitch}), 128, 32, 16, .green);
        //
        // {
        //     var slider_value: f32 = @floatFromInt(options.samples_per_pixel);
        //     const status = rg.slider(
        //         .init(96.0, 64.0, 96.0, 16.0),
        //         "samples_per_pixel",
        //         rl.textFormat("%u", .{options.samples_per_pixel}),
        //         &slider_value,
        //         1.0,
        //         256.0,
        //     );
        //     if (status != 0) {
        //         clear(render_buffer);
        //         sample_count = 0;
        //     }
        //     options.samples_per_pixel = @intFromFloat(slider_value);
        // }
    }
}
