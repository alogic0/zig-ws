const std = @import("std");

pub fn build(b: *std.Build) void {
    const version = std.mem.trim(u8, @embedFile(".zigversion"), " \t\r\n");
    if (!std.mem.eql(u8, @import("builtin").zig_version_string, version))
        @panic("use the Zig compiler pinned in .zigversion");
    const target = b.standardTargetOptions(.{});
    if (target.result.os.tag != .linux) @panic("zig-ws currently supports Linux");
    const optimize = b.standardOptimizeOption(.{});
    const ws = b.addModule("ws", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });
    const tests = b.addTest(.{ .root_module = ws });
    b.step("test", "Run WebSocket protocol fixtures").dependOn(&b.addRunArtifact(tests).step);
    const cli = b.addExecutable(.{ .name = "zig-ws", .root_module = b.createModule(.{
        .root_source_file = b.path("src/cli.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{.{ .name = "ws", .module = ws }},
    }) });
    b.installArtifact(cli);
    const cli_tests = b.addSystemCommand(&.{"python3"});
    cli_tests.addFileArg(b.path("tests/cli.py"));
    cli_tests.addArtifactArg(cli);
    cli_tests.has_side_effects = true;
    b.step("test-cli", "Run local CLI fixtures with Python and jqz").dependOn(&cli_tests.step);

    // Keep the release tool outside the package's dependency graph.
    if (!b.isRoot()) return;
    const version_step = b.step("version", "Check and print the package version or set it with -- set X.Y.Z");
    const run_version = b.addSystemCommand(&.{ b.graph.zig_exe, "build", "--build-file", "tools/version/build.zig" });
    if (b.graph.system_package_mode) {
        const hash = @import("tools/version/build.zig.zon").dependencies.package_version.hash;
        const ready = b.addCheckFile(b.path("tools/version/zig-pkg/" ++ hash ++ "/build.zig"), .{});
        ready.setName("Check offline release tool (run zig build version online first)");
        run_version.step.dependOn(&ready.step);
        run_version.addArgs(&.{ "--system", "tools/version/zig-pkg" });
    }
    run_version.addArg("--");
    run_version.setCwd(b.path("."));
    run_version.addPassthruArgs();
    run_version.has_side_effects = true;
    version_step.dependOn(&run_version.step);
}
