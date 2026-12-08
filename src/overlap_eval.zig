const std = @import("std");
const builtin = @import("builtin");
const smos = @import("smos");
const reasoning = smos.reasoning;

const protocol_bytes = @embedFile("overlap_protocol.json");

const Protocol = struct {
    protocol: []const u8,
    reference: []const u8,
    scope: []const u8,
    criterion: []const u8,
    truth: []const u8,
    tolerance: []const u8,
    plain_path_multiplication: []const u8,
    disjoint_rule: []const u8,
    graph_seed: u64,
    sample_seed: u64,
    graphs: u32,
    levels_min: u32,
    levels_max: u32,
    width_min: u32,
    width_max: u32,
    edge_probability: f64,
    skip_probability: f64,
    confidence_min: f32,
    confidence_max: f32,
    property_confidence_min: f32,
    property_confidence_max: f32,
    max_paths: usize,
    max_depth: u32,
    shared_caps: []const usize,
    budget_per_query: u32,
    samples: u32,
    z: f64,
    numeric_slack: f64,
};

/// Nodes are numbered by level, so every edge goes from a lower to a higher number.
const Edge = struct { source: u32, target: u32, confidence: f32 };

const Graph = struct {
    nodes: u32,
    levels: u32,
    edges: []Edge,
    property_confidence: f32,
    paths: u64,

    fn target(self: Graph) u32 {
        return self.nodes - 1;
    }

    fn deinit(self: Graph, allocator: std.mem.Allocator) void {
        allocator.free(self.edges);
    }
};

fn drawConfidence(random: std.Random, low: f32, high: f32) f32 {
    return low + random.float(f32) * (high - low);
}

/// A layered graph: one subject at level 0, one target at the top level, and between
/// them levels of width_min to width_max nodes. Each node links to each node of the
/// next level with edge_probability (at least one), and to each node two levels up
/// with skip_probability.
fn generate(allocator: std.mem.Allocator, random: std.Random, protocol: Protocol) !Graph {
    const levels = protocol.levels_min + random.uintAtMost(u32, protocol.levels_max - protocol.levels_min);
    var starts: [16]u32 = undefined;
    var widths: [16]u32 = undefined;
    var nodes: u32 = 0;
    for (0..levels) |level| {
        widths[level] = if (level == 0 or level == levels - 1)
            1
        else
            protocol.width_min + random.uintAtMost(u32, protocol.width_max - protocol.width_min);
        starts[level] = nodes;
        nodes += widths[level];
    }
    var edges: std.ArrayListUnmanaged(Edge) = .empty;
    errdefer edges.deinit(allocator);
    for (0..levels - 1) |level| {
        for (starts[level]..starts[level] + widths[level]) |source| {
            const next = starts[level + 1];
            var linked = false;
            for (next..next + widths[level + 1]) |target| {
                if (random.float(f64) < protocol.edge_probability) {
                    try edges.append(allocator, .{ .source = @intCast(source), .target = @intCast(target), .confidence = 0 });
                    linked = true;
                }
            }
            if (!linked) {
                const target = next + random.uintLessThan(u32, widths[level + 1]);
                try edges.append(allocator, .{ .source = @intCast(source), .target = target, .confidence = 0 });
            }
            if (level + 2 < levels) {
                const skip = starts[level + 2];
                for (skip..skip + widths[level + 2]) |target| {
                    if (random.float(f64) < protocol.skip_probability)
                        try edges.append(allocator, .{ .source = @intCast(source), .target = @intCast(target), .confidence = 0 });
                }
            }
        }
    }
    for (edges.items) |*edge| edge.confidence = drawConfidence(random, protocol.confidence_min, protocol.confidence_max);
    const property_confidence = drawConfidence(random, protocol.property_confidence_min, protocol.property_confidence_max);

    const counts = try allocator.alloc(u64, nodes);
    defer allocator.free(counts);
    @memset(counts, 0);
    counts[0] = 1;
    for (edges.items) |edge| counts[edge.target] += counts[edge.source];
    return .{
        .nodes = nodes,
        .levels = levels,
        .edges = try edges.toOwnedSlice(allocator),
        .property_confidence = property_confidence,
        .paths = counts[nodes - 1],
    };
}

const Sampled = struct { is_a: f64, property: f64 };

/// Samples every edge and the property record as independent events and counts the
/// samples in which the target is reachable over holding edges, and in which the
/// property record also holds. Edges are drawn in a fixed order whether or not their
/// source is reached.
fn sample(allocator: std.mem.Allocator, random: std.Random, graph: Graph, samples: u32) !Sampled {
    const reached = try allocator.alloc(bool, graph.nodes);
    defer allocator.free(reached);
    var is_a: u64 = 0;
    var property: u64 = 0;
    for (0..samples) |_| {
        @memset(reached, false);
        reached[0] = true;
        for (graph.edges) |edge| {
            const holds = random.float(f64) < @as(f64, edge.confidence);
            if (holds and reached[edge.source]) reached[edge.target] = true;
        }
        const record_holds = random.float(f64) < @as(f64, graph.property_confidence);
        if (reached[graph.target()]) {
            is_a += 1;
            if (record_holds) property += 1;
        }
    }
    const total: f64 = @floatFromInt(samples);
    return .{ .is_a = @as(f64, @floatFromInt(is_a)) / total, .property = @as(f64, @floatFromInt(property)) / total };
}

fn exactPasses(sampled: f64, value: f64, samples: u32, z: f64, slack: f64) bool {
    const spread = @sqrt(@max(value * (1 - value), 0) / @as(f64, @floatFromInt(samples)));
    return @abs(sampled - value) <= z * spread + slack;
}

fn intervalPasses(sampled: f64, lower: f64, upper: f64, samples: u32, z: f64, slack: f64) bool {
    const tolerance = z * @sqrt(@max(sampled * (1 - sampled), 0) / @as(f64, @floatFromInt(samples))) + slack;
    return lower - tolerance <= sampled and sampled <= upper + tolerance;
}

const CapResult = struct {
    cap: usize,
    outcome: []const u8,
    form: ?[]const u8,
    value: ?f64,
    upper: ?f64,
    passed: bool,
};

const ConclusionResult = struct {
    graph: u32,
    kind: []const u8,
    levels: u32,
    nodes: u32,
    edges: usize,
    derivations: usize,
    shared_elements: usize,
    sampled: f64,
    caps: []CapResult,
    disjoint: f64,
    disjoint_within: bool,
    best_derivation: f64,
    best_derivation_within: bool,
    passed: bool,
};

const ErrorStats = struct {
    count: usize = 0,
    within: usize = 0,
    sum_abs: f64 = 0,
    sum_signed: f64 = 0,
    max_abs: f64 = 0,

    fn add(self: *ErrorStats, estimate: f64, sampled: f64, within: bool) void {
        const err = estimate - sampled;
        self.count += 1;
        if (within) self.within += 1;
        self.sum_abs += @abs(err);
        self.sum_signed += err;
        self.max_abs = @max(self.max_abs, @abs(err));
    }

    fn summary(self: ErrorStats) struct { count: usize, within_tolerance: usize, mean_abs_error: f64, mean_signed_error: f64, max_abs_error: f64 } {
        const n: f64 = @floatFromInt(@max(self.count, 1));
        return .{ .count = self.count, .within_tolerance = self.within, .mean_abs_error = self.sum_abs / n, .mean_signed_error = self.sum_signed / n, .max_abs_error = self.max_abs };
    }
};

const Totals = struct {
    exact_checks: usize = 0,
    exact_passed: usize = 0,
    interval_checks: usize = 0,
    interval_passed: usize = 0,
    not_derived: usize = 0,
    conditioning: ErrorStats = .{},
    disjoint: ErrorStats = .{},
    best_derivation: ErrorStats = .{},
};

fn sharedElements(allocator: std.mem.Allocator, derivations: []const []const reasoning.Element) !usize {
    const Key = struct { kind: reasoning.ElementKind, id: u64 };
    var counts: std.AutoHashMapUnmanaged(Key, u32) = .empty;
    defer counts.deinit(allocator);
    for (derivations) |derivation| {
        for (derivation, 0..) |element, i| {
            const repeat = for (derivation[0..i]) |earlier| {
                if (earlier.kind == element.kind and earlier.id == element.id) break true;
            } else false;
            if (repeat) continue;
            const entry = try counts.getOrPut(allocator, .{ .kind = element.kind, .id = element.id });
            entry.value_ptr.* = if (entry.found_existing) entry.value_ptr.* + 1 else 1;
        }
    }
    var shared: usize = 0;
    var it = counts.valueIterator();
    while (it.next()) |count| {
        if (count.* >= 2) shared += 1;
    }
    return shared;
}

fn derivationProduct(derivation: []const reasoning.Element) f64 {
    var product: f64 = 1;
    for (derivation) |element| product *= element.confidence;
    return product;
}

const Kind = enum { is_a, property };

fn deduce(store: *smos.KernelStore, protocol: Protocol, kind: Kind, target: smos.ObjectId, cap: usize) !reasoning.Deduction {
    var view = try store.openViewWithBudget(protocol.budget_per_query);
    defer store.closeView(&view) catch unreachable;
    const options: reasoning.Options = .{ .max_depth = protocol.max_depth, .max_paths = protocol.max_paths, .shared_cap = cap };
    return switch (kind) {
        .is_a => reasoning.deduceIsA(store, view, 1, target, options),
        .property => reasoning.deduceProperty(store, view, 1, "marker", null, options),
    };
}

fn evaluateConclusion(
    allocator: std.mem.Allocator,
    store: *smos.KernelStore,
    protocol: Protocol,
    graph_index: u32,
    graph: Graph,
    kind: Kind,
    sampled: f64,
    totals: *Totals,
) !ConclusionResult {
    const target: smos.ObjectId = graph.target() + 1;
    const caps = try allocator.alloc(CapResult, protocol.shared_caps.len);
    errdefer allocator.free(caps);
    var result: ConclusionResult = .{
        .graph = graph_index,
        .kind = @tagName(kind),
        .levels = graph.levels,
        .nodes = graph.nodes,
        .edges = graph.edges.len,
        .derivations = 0,
        .shared_elements = 0,
        .sampled = sampled,
        .caps = caps,
        .disjoint = 0,
        .disjoint_within = false,
        .best_derivation = 0,
        .best_derivation_within = false,
        .passed = true,
    };
    for (protocol.shared_caps, caps, 0..) |cap, *slot, index| {
        var deduction = try deduce(store, protocol, kind, target, cap);
        defer deduction.deinit();
        slot.* = .{ .cap = cap, .outcome = @tagName(deduction.outcome), .form = null, .value = null, .upper = null, .passed = false };
        if (deduction.outcome != .derived) {
            totals.not_derived += 1;
            result.passed = false;
            continue;
        }
        const confidence = deduction.confidence.?;
        slot.form = @tagName(confidence.form);
        slot.value = confidence.value;
        switch (confidence.form) {
            .exact => {
                slot.passed = exactPasses(sampled, confidence.value, protocol.samples, protocol.z, protocol.numeric_slack);
                totals.exact_checks += 1;
                if (slot.passed) totals.exact_passed += 1;
                if (cap == smos.reasoning.max_shared_cap) totals.conditioning.add(confidence.value, sampled, slot.passed);
            },
            .interval => {
                slot.upper = confidence.upper.?;
                slot.passed = intervalPasses(sampled, confidence.value, confidence.upper.?, protocol.samples, protocol.z, protocol.numeric_slack);
                totals.interval_checks += 1;
                if (slot.passed) totals.interval_passed += 1;
            },
            .contested => {},
        }
        if (!slot.passed) result.passed = false;
        if (index == 0) {
            result.derivations = deduction.derivations.len;
            result.shared_elements = try sharedElements(allocator, deduction.derivations);
            var inverse: f64 = 1;
            for (deduction.derivations) |derivation| {
                const product = derivationProduct(derivation);
                inverse *= 1 - product;
                result.best_derivation = @max(result.best_derivation, product);
            }
            result.disjoint = 1 - inverse;
            result.disjoint_within = exactPasses(sampled, result.disjoint, protocol.samples, protocol.z, protocol.numeric_slack);
            result.best_derivation_within = exactPasses(sampled, result.best_derivation, protocol.samples, protocol.z, protocol.numeric_slack);
            totals.disjoint.add(result.disjoint, sampled, result.disjoint_within);
            totals.best_derivation.add(result.best_derivation, sampled, result.best_derivation_within);
        }
    }
    return result;
}

fn construct(allocator: std.mem.Allocator, store: *smos.KernelStore, graph: Graph) !void {
    var names = std.heap.ArenaAllocator.init(allocator);
    defer names.deinit();
    const tx = try store.begin();
    errdefer store.rollback(tx) catch {};
    const provenance = try store.registerProvenance(tx, "evaluation:overlap", "synthetic overlap graph");
    for (0..graph.nodes) |node| {
        const name = try std.fmt.allocPrint(names.allocator(), "node {d}", .{node});
        _ = try store.putObjectWithProvenance(tx, node + 1, name, "Synthetic overlap node", 1, provenance);
    }
    for (graph.edges) |edge|
        _ = try store.linkWithProvenance(tx, edge.source + 1, edge.target + 1, smos.REL_IS_A, 1, edge.confidence, provenance);
    try store.registerKey(tx, .{ .key = "marker", .value_type = .text, .cardinality = .single, .inherited = true });
    try store.setRegisteredProperty(tx, graph.target() + 1, "marker", "present", graph.property_confidence, .{ .provenance = provenance });
    _ = try store.commit(tx);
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
        std.debug.print("Usage: zig build evaluate-overlap -- <new-result.json>\n", .{});
        return error.InvalidArguments;
    }
    const parsed = try std.json.parseFromSlice(Protocol, allocator, protocol_bytes, .{});
    defer parsed.deinit();
    const protocol = parsed.value;
    if (protocol.graphs == 0 or protocol.samples == 0 or protocol.levels_min < 3 or protocol.levels_max > 16 or
        protocol.levels_min > protocol.levels_max or protocol.width_min == 0 or protocol.width_min > protocol.width_max or
        protocol.shared_caps.len == 0 or protocol.shared_caps[0] != reasoning.max_shared_cap)
        return error.InvalidProtocol;

    var graph_prng = std.Random.DefaultPrng.init(protocol.graph_seed);
    var sample_prng = std.Random.DefaultPrng.init(protocol.sample_seed);
    var timer = try std.time.Timer.start();
    var results: std.ArrayListUnmanaged(ConclusionResult) = .empty;
    defer {
        for (results.items) |result| allocator.free(result.caps);
        results.deinit(allocator);
    }
    var totals: Totals = .{};
    var rejected: usize = 0;
    var with_shared: usize = 0;
    var passed: usize = 0;
    var graph_index: u32 = 0;
    while (graph_index < protocol.graphs) {
        const graph = try generate(allocator, graph_prng.random(), protocol);
        defer graph.deinit(allocator);
        if (graph.paths > protocol.max_paths) {
            rejected += 1;
            continue;
        }
        var store = try smos.KernelStore.init(allocator);
        defer store.deinit();
        try construct(allocator, &store, graph);
        const truth = try sample(allocator, sample_prng.random(), graph, protocol.samples);
        for ([_]Kind{ .is_a, .property }, [_]f64{ truth.is_a, truth.property }) |kind, sampled| {
            const result = try evaluateConclusion(allocator, &store, protocol, graph_index, graph, kind, sampled, &totals);
            try results.append(allocator, result);
            if (result.shared_elements > 0) with_shared += 1;
            if (result.passed) passed += 1 else std.debug.print("FAIL graph {d} {s}: sampled {d:.6}\n", .{ graph_index, result.kind, sampled });
        }
        graph_index += 1;
    }
    const elapsed_ns = timer.read();

    const protocol_hash = sha256(protocol_bytes);
    const kernel_hash = sha256(@embedFile("root.zig"));
    const reasoning_hash = sha256(@embedFile("reasoning.zig"));
    const runner_hash = sha256(@embedFile("overlap_eval.zig"));
    const report = try std.json.Stringify.valueAlloc(allocator, .{
        .protocol = protocol.protocol,
        .protocol_sha256 = @as([]const u8, &protocol_hash),
        .kernel_source_sha256 = @as([]const u8, &kernel_hash),
        .reasoning_source_sha256 = @as([]const u8, &reasoning_hash),
        .runner_source_sha256 = @as([]const u8, &runner_hash),
        .timestamp_unix_seconds = std.time.timestamp(),
        .zig_version = builtin.zig_version_string,
        .target_os = @tagName(builtin.os.tag),
        .target_arch = @tagName(builtin.cpu.arch),
        .optimize = @tagName(builtin.mode),
        .configuration = "in-memory, sequential, one store per graph, synthetic provenance",
        .scope = protocol.scope,
        .criterion = protocol.criterion,
        .truth = protocol.truth,
        .tolerance = protocol.tolerance,
        .graph_seed = protocol.graph_seed,
        .sample_seed = protocol.sample_seed,
        .samples_per_graph = protocol.samples,
        .z = protocol.z,
        .shared_caps = protocol.shared_caps,
        .graphs = protocol.graphs,
        .graphs_regenerated_over_path_limit = rejected,
        .conclusions = results.items.len,
        .conclusions_with_shared_elements = with_shared,
        .conclusions_passed = passed,
        .exact_checks = totals.exact_checks,
        .exact_passed = totals.exact_passed,
        .interval_checks = totals.interval_checks,
        .interval_passed = totals.interval_passed,
        .not_derived = totals.not_derived,
        .conditioning_at_max_cap = totals.conditioning.summary(),
        .disjoint_rule = totals.disjoint.summary(),
        .plain_path_multiplication = totals.best_derivation.summary(),
        .elapsed_ns = elapsed_ns,
        .timing_note = "Single-run diagnostic covering generation, construction, sampling, deduction and scoring; not a performance comparison.",
        .results = results.items,
    }, .{ .whitespace = .indent_2 });
    defer allocator.free(report);
    if (std.fs.path.dirname(args[1])) |directory| try std.fs.cwd().makePath(directory);
    const file = try std.fs.cwd().createFile(args[1], .{ .exclusive = true });
    defer file.close();
    try file.writeAll(report);
    try file.writeAll("\n");
    try file.sync();
    std.debug.print(
        "Overlap evaluation: {d}/{d} conclusions passed; exact {d}/{d}; intervals {d}/{d}; not derived {d}\n" ++
            "Disjoint rule within tolerance: {d}/{d}; plain path multiplication within tolerance: {d}/{d}\nReport: {s}\n",
        .{
            passed,                 results.items.len,             totals.exact_passed,          totals.exact_checks,
            totals.interval_passed, totals.interval_checks,        totals.not_derived,           totals.disjoint.within,
            totals.disjoint.count,  totals.best_derivation.within, totals.best_derivation.count, args[1],
        },
    );
    if (passed != results.items.len) return error.EvaluationFailed;
}

test "the sampler reproduces the Section 11.28 example and the scorer rejects misses" {
    const allocator = std.testing.allocator;
    // Subject 0 reaches the target 4 through 1 (0.8) or 2 (0.7), then 3, then the shared
    // last edge (0.9): exactly 0.9 * (1 - 0.2 * 0.3) = 0.846.
    var edges = [_]Edge{
        .{ .source = 0, .target = 1, .confidence = 0.8 },
        .{ .source = 0, .target = 2, .confidence = 0.7 },
        .{ .source = 1, .target = 3, .confidence = 1 },
        .{ .source = 2, .target = 3, .confidence = 1 },
        .{ .source = 3, .target = 4, .confidence = 0.9 },
    };
    const graph: Graph = .{ .nodes = 5, .levels = 4, .edges = &edges, .property_confidence = 0.5, .paths = 2 };
    var prng = std.Random.DefaultPrng.init(11);
    const samples = 200_000;
    const truth = try sample(allocator, prng.random(), graph, samples);
    const exact: f64 = @as(f64, @as(f32, 0.9)) * (1 - (1 - @as(f64, @as(f32, 0.8))) * (1 - @as(f64, @as(f32, 0.7))));
    try std.testing.expect(exactPasses(truth.is_a, exact, samples, 4.5, 1e-6));
    try std.testing.expect(exactPasses(truth.property, exact * 0.5, samples, 4.5, 1e-6));
    // The disjoint rule (0.8964) and the best path (0.72) are detected as wrong.
    try std.testing.expect(!exactPasses(truth.is_a, 1 - (1 - 0.72) * (1 - 0.63), samples, 4.5, 1e-6));
    try std.testing.expect(!exactPasses(truth.is_a, 0.72, samples, 4.5, 1e-6));
    try std.testing.expect(intervalPasses(truth.is_a, 0.72, 0.8964, samples, 4.5, 1e-6));
    try std.testing.expect(!intervalPasses(truth.is_a, 0.85, 0.8964, samples, 4.5, 1e-6));
    try std.testing.expect(!intervalPasses(truth.is_a, 0.72, 0.84, samples, 4.5, 1e-6));
    // A certain value must be matched exactly.
    try std.testing.expect(exactPasses(1, 1, samples, 4.5, 1e-6));
    try std.testing.expect(!exactPasses(0.9999, 1, samples, 4.5, 1e-6));
}

test "generated graphs are layered, connected, and counted by path" {
    const allocator = std.testing.allocator;
    const parsed = try std.json.parseFromSlice(Protocol, allocator, protocol_bytes, .{});
    defer parsed.deinit();
    var prng = std.Random.DefaultPrng.init(parsed.value.graph_seed);
    for (0..50) |_| {
        const graph = try generate(allocator, prng.random(), parsed.value);
        defer graph.deinit(allocator);
        try std.testing.expect(graph.paths >= 1);
        for (graph.edges) |edge| {
            try std.testing.expect(edge.source < edge.target);
            try std.testing.expect(edge.confidence >= parsed.value.confidence_min and edge.confidence <= parsed.value.confidence_max);
        }
    }
}
