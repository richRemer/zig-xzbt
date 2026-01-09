const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const xzb = b.dependency("xzb", .{ .target = target }).module("xzb");

    const mod = b.addModule("xzbt", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .imports = &.{
            .{ .name = "xzb", .module = xzb },
        },
    });

    demo("hello", b, b.path("demo/01-hello.zig"), target, optimize);

    const tests = b.addTest(.{ .root_module = mod });
    const run_tests = b.addRunArtifact(tests);
    const test_step = b.step("test", "Run tests");

    test_step.dependOn(&run_tests.step);
}

fn demo(
    comptime name: []const u8,
    b: *std.Build,
    src_path: std.Build.LazyPath,
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.OptimizeMode,
) void {
    const exe = b.addExecutable(.{
        .name = "xzbt" ++ name,
        .root_module = b.createModule(.{
            .root_source_file = src_path,
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "xzbt", .module = b.modules.get("xzbt").? },
            },
        }),
    });

    exe.linkLibC();
    exe.linkSystemLibrary("xcb");
    b.installArtifact(exe);

    const step = b.step(name ++ "-demo", "Run the '" ++ name ++ "' demo");
    const cmd = b.addRunArtifact(exe);

    step.dependOn(&cmd.step);
    cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| {
        cmd.addArgs(args);
    }
}
