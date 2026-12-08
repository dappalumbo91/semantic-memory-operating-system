const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const smos_module = b.createModule(.{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });

    const exe = b.addExecutable(.{
        .name = "smos",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    exe.root_module.addImport("smos", smos_module);
    b.installArtifact(exe);

    const run = b.addRunArtifact(exe);
    run.step.dependOn(b.getInstallStep());
    const run_step = b.step("run", "Run the SMOS prototype");
    run_step.dependOn(&run.step);

    const tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/root.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    const test_step = b.addRunArtifact(tests);
    const test_cmd = b.step("test", "Run SMOS unit tests");
    test_cmd.dependOn(&test_step.step);

    const evaluation = b.addExecutable(.{
        .name = "smos-inheritance-eval",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/inheritance_eval.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "smos", .module = smos_module }},
        }),
    });
    const evaluate = b.addRunArtifact(evaluation);
    if (b.args) |args| evaluate.addArgs(args);
    b.step("evaluate", "Run the fixed Section 14 inheritance cases").dependOn(&evaluate.step);
    const evaluation_tests = b.addTest(.{ .root_module = evaluation.root_module });
    const run_evaluation_tests = b.addRunArtifact(evaluation_tests);
    test_cmd.dependOn(&run_evaluation_tests.step);

    addEvaluation(b, smos_module, test_cmd, target, optimize, "overlap", "Run the Section 14 confidence-over-overlap evaluation");
    addEvaluation(b, smos_module, test_cmd, target, optimize, "staleness", "Run the Section 14 staleness and re-evaluation evaluation");
    addEvaluation(b, smos_module, test_cmd, target, optimize, "replay", "Run the Section 14 deterministic replay evaluation");
    addEvaluation(b, smos_module, test_cmd, target, optimize, "mode", "Run the Section 14 mode selection and fallback evaluation");
    addEvaluation(b, smos_module, test_cmd, target, optimize, "isolation", "Run the Section 14 view isolation evaluation");
    addEvaluation(b, smos_module, test_cmd, target, optimize, "layout", "Run the Section 14 layout comparison");
}

/// A Section 14 evaluation runner: `zig build evaluate-<name> -- <new-report.json>`. Its
/// unit tests run with `zig build test`.
fn addEvaluation(
    b: *std.Build,
    smos_module: *std.Build.Module,
    test_cmd: *std.Build.Step,
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.OptimizeMode,
    comptime name: []const u8,
    description: []const u8,
) void {
    const runner = b.addExecutable(.{
        .name = "smos-" ++ name ++ "-eval",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/" ++ name ++ "_eval.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "smos", .module = smos_module }},
        }),
    });
    const run = b.addRunArtifact(runner);
    if (b.args) |args| run.addArgs(args);
    b.step("evaluate-" ++ name, description).dependOn(&run.step);
    const tests = b.addTest(.{ .root_module = runner.root_module });
    test_cmd.dependOn(&b.addRunArtifact(tests).step);
}
