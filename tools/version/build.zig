const std = @import("std");

pub fn build(b: *std.Build) void {
    const updater = b.dependency("package_version", .{ .target = b.graph.host });
    const run = b.addRunArtifact(updater.artifact("zig-package-version"));
    run.setCwd(b.path("../.."));
    run.addPassthruArgs();
    run.has_side_effects = true;
    b.default_step.dependOn(&run.step);
}
