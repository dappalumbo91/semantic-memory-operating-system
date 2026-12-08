const std = @import("std");
const builtin = @import("builtin");
const smos = @import("smos");

const protocol_bytes = @embedFile("inheritance_cases.json");
const Value = struct {
    value: []const u8,
    source: smos.ObjectId,
    distance: u32,
    confidence: f32,
};
const Observation = struct {
    status: ?smos.InheritanceStatus,
    values: []const Value,
    shadowed: []const Value,
};
const Case = struct {
    id: []const u8,
    object: smos.ObjectId,
    key: []const u8,
    expected: Observation,
};
const Protocol = struct {
    protocol: []const u8,
    reference: []const u8,
    scope: []const u8,
    criterion: []const u8,
    source: []const u8,
    budget_per_query: u32,
    weak_override_margin: f32,
    nodes: []const struct { id: smos.ObjectId, name: []const u8 },
    edges: []const struct { source: smos.ObjectId, target: smos.ObjectId },
    keys: []const struct { key: []const u8, cardinality: smos.Cardinality },
    properties: []const struct {
        owner: smos.ObjectId,
        key: []const u8,
        value: []const u8,
        confidence: f32,
        reason: ?[]const u8 = null,
    },
    cases: []const Case,
};
const Checks = struct {
    status: bool,
    values: bool,
    shadowed: bool,
    confidence_order: bool,

    fn passed(self: Checks) bool {
        return self.status and self.values and self.shadowed and self.confidence_order;
    }
};
const CaseResult = struct {
    id: []const u8,
    view_id: smos.ViewId,
    epoch: smos.Epoch,
    expected: Observation,
    actual: Observation,
    checks: Checks,
    error_name: ?[]const u8,
    passed: bool,

    fn deinit(self: CaseResult, allocator: std.mem.Allocator) void {
        allocator.free(self.actual.values);
        allocator.free(self.actual.shadowed);
    }
};

fn sameValue(a: Value, b: Value) bool {
    return std.mem.eql(u8, a.value, b.value) and a.source == b.source and
        a.distance == b.distance and a.confidence == b.confidence;
}

fn sameValues(expected: []const Value, actual: []const Value) bool {
    if (expected.len != actual.len) return false;
    for (expected) |value| {
        var expected_count: usize = 0;
        var actual_count: usize = 0;
        for (expected) |other| {
            if (sameValue(value, other)) expected_count += 1;
        }
        for (actual) |other| {
            if (sameValue(value, other)) actual_count += 1;
        }
        if (expected_count != actual_count) return false;
    }
    return true;
}

fn grade(expected: Observation, actual: Observation) Checks {
    var ordered = true;
    for (actual.values, 0..) |value, i| {
        if (i > 0 and value.confidence > actual.values[i - 1].confidence) ordered = false;
    }
    return .{
        .status = expected.status == actual.status,
        .values = sameValues(expected.values, actual.values),
        .shadowed = sameValues(expected.shadowed, actual.shadowed),
        .confidence_order = ordered,
    };
}

fn copyValues(allocator: std.mem.Allocator, values: []const smos.InheritedValue) ![]Value {
    const result = try allocator.alloc(Value, values.len);
    for (values, result) |value, *copy| {
        copy.* = .{
            .value = value.value,
            .source = value.source,
            .distance = value.distance,
            .confidence = value.confidence,
        };
    }
    return result;
}

fn evaluateCase(store: *smos.KernelStore, protocol: Protocol, case: Case) !CaseResult {
    var view = try store.openViewWithBudget(protocol.budget_per_query);
    defer store.closeView(&view) catch unreachable;
    var error_name: ?[]const u8 = null;
    var inherited = store.resolveRegisteredInheritance(view, case.object, case.key) catch |err| result: {
        if (err == error.OutOfMemory) return err;
        error_name = @errorName(err);
        break :result null;
    };
    defer if (inherited) |*value| value.deinit(store.allocator);
    const values = try copyValues(store.allocator, if (inherited) |value| value.values.items else &.{});
    errdefer store.allocator.free(values);
    const actual: Observation = .{
        .status = if (inherited) |value| value.status else null,
        .values = values,
        .shadowed = try copyValues(store.allocator, if (inherited) |value| value.shadowed.items else &.{}),
    };
    const checks = grade(case.expected, actual);
    return .{
        .id = case.id,
        .view_id = view.id,
        .epoch = view.epoch,
        .expected = case.expected,
        .actual = actual,
        .checks = checks,
        .error_name = error_name,
        .passed = error_name == null and checks.passed(),
    };
}

fn sha256(bytes: []const u8) [64]u8 {
    var digest: [32]u8 = undefined;
    std.crypto.hash.sha2.Sha256.hash(bytes, &digest, .{});
    return std.fmt.bytesToHex(digest, .lower);
}

pub fn main() !void {
    var gpa: std.heap.GeneralPurposeAllocator(.{}) = .init;
    defer std.debug.assert(gpa.deinit() == .ok);
    const allocator = gpa.allocator();
    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);
    if (args.len != 2) {
        std.debug.print("Usage: zig build evaluate -- <new-result.json>\n", .{});
        return error.InvalidArguments;
    }
    const parsed = try std.json.parseFromSlice(Protocol, allocator, protocol_bytes, .{});
    defer parsed.deinit();
    const protocol = parsed.value;
    if (protocol.weak_override_margin != smos.weak_override_margin or protocol.cases.len == 0)
        return error.InvalidProtocol;

    var timer = try std.time.Timer.start();
    var store = try smos.KernelStore.init(allocator);
    defer store.deinit();
    const tx = try store.begin();
    const provenance = try store.registerProvenance(tx, protocol.source, protocol.scope);
    for (protocol.nodes) |node|
        _ = try store.putObjectWithProvenance(tx, node.id, node.name, "Synthetic evaluation node", 1, provenance);
    for (protocol.edges) |edge|
        _ = try store.linkWithProvenance(tx, edge.source, edge.target, smos.REL_IS_A, 1, 1, provenance);
    for (protocol.keys) |definition| {
        try store.registerKey(tx, .{
            .key = definition.key,
            .value_type = .text,
            .cardinality = definition.cardinality,
            .inherited = true,
        });
    }
    for (protocol.properties) |property| {
        try store.setRegisteredProperty(tx, property.owner, property.key, property.value, property.confidence, .{
            .provenance = provenance,
            .exception_reason = property.reason,
        });
    }
    _ = try store.commit(tx);
    const construction_ns = timer.lap();

    var results: std.ArrayListUnmanaged(CaseResult) = .empty;
    defer {
        for (results.items) |result| result.deinit(allocator);
        results.deinit(allocator);
    }
    try results.ensureTotalCapacity(allocator, protocol.cases.len);
    var passed: usize = 0;
    var status_passed: usize = 0;
    var contested_cases: usize = 0;
    var contested_preserved: usize = 0;
    for (protocol.cases) |case| {
        const result = try evaluateCase(&store, protocol, case);
        results.appendAssumeCapacity(result);
        if (result.passed) passed += 1;
        if (result.error_name == null and result.checks.status) status_passed += 1;
        if (case.expected.status == .contested) {
            contested_cases += 1;
            if (result.passed) contested_preserved += 1;
        }
        if (!result.passed) std.debug.print("FAIL {s}: {any}; error={s}\n", .{
            case.id, result.checks, result.error_name orelse "none",
        });
    }
    const queries_ns = timer.read();
    const protocol_hash = sha256(protocol_bytes);
    const kernel_hash = sha256(@embedFile("root.zig"));
    const runner_hash = sha256(@embedFile("inheritance_eval.zig"));
    const report = try std.json.Stringify.valueAlloc(allocator, .{
        .protocol = protocol.protocol,
        .protocol_sha256 = @as([]const u8, &protocol_hash),
        .kernel_source_sha256 = @as([]const u8, &kernel_hash),
        .runner_source_sha256 = @as([]const u8, &runner_hash),
        .timestamp_unix_seconds = std.time.timestamp(),
        .zig_version = builtin.zig_version_string,
        .target_os = @tagName(builtin.os.tag),
        .target_arch = @tagName(builtin.cpu.arch),
        .optimize = @tagName(builtin.mode),
        .configuration = "in-memory, sequential, synthetic provenance for objects, relationships and registered properties",
        .scope = protocol.scope,
        .criterion = protocol.criterion,
        .nodes = protocol.nodes.len,
        .edges = protocol.edges.len,
        .keys = protocol.keys.len,
        .property_writes = protocol.properties.len,
        .budget_per_query = protocol.budget_per_query,
        .weak_override_margin = protocol.weak_override_margin,
        .construction_ns = construction_ns,
        .queries_and_scoring_ns = queries_ns,
        .timing_note = "Single-run diagnostics only; exclude parsing, compilation and report I/O. Not a performance comparison.",
        .case_count = results.items.len,
        .status_passed = status_passed,
        .passed = passed,
        .contested_cases = contested_cases,
        .contested_preserved = contested_preserved,
        .results = results.items,
    }, .{ .whitespace = .indent_2 });
    defer allocator.free(report);
    if (std.fs.path.dirname(args[1])) |directory| try std.fs.cwd().makePath(directory);
    const file = try std.fs.cwd().createFile(args[1], .{ .exclusive = true });
    defer file.close();
    try file.writeAll(report);
    try file.writeAll("\n");
    try file.sync();
    std.debug.print("Inheritance evaluation: {d}/{d} cases passed; {d}/{d} contested cases preserved\nReport: {s}\n", .{
        passed, results.items.len, contested_preserved, contested_cases, args[1],
    });
    if (passed != results.items.len) return error.EvaluationFailed;
}

test "evaluation rejects silent selection missing shadows and wrong source traces" {
    const values = [_]Value{
        .{ .value = "blue", .source = 3, .distance = 1, .confidence = 0.9 },
        .{ .value = "red", .source = 2, .distance = 1, .confidence = 0.7 },
    };
    const shadows = [_]Value{.{ .value = "root", .source = 1, .distance = 2, .confidence = 0.99 }};
    const expected: Observation = .{ .status = .contested, .values = &values, .shadowed = &shadows };
    try std.testing.expect(grade(expected, expected).passed());
    var actual = expected;
    actual.values = values[0..1];
    try std.testing.expect(!grade(expected, actual).passed());
    actual = expected;
    actual.status = .clear;
    try std.testing.expect(!grade(expected, actual).passed());
    actual = expected;
    actual.shadowed = &.{};
    try std.testing.expect(!grade(expected, actual).passed());
    var changed = values;
    changed[1].source = 99;
    actual = expected;
    actual.values = &changed;
    try std.testing.expect(!grade(expected, actual).passed());
    actual.values = &.{ values[1], values[0] };
    try std.testing.expect(!grade(expected, actual).passed());
    actual.values = &.{ values[0], values[0] };
    try std.testing.expect(!grade(expected, actual).passed());
}
