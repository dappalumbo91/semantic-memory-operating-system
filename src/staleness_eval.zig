const std = @import("std");
const builtin = @import("builtin");
const smos = @import("smos");
const reasoning = smos.reasoning;
const conclusions = smos.conclusions;

const protocol_bytes = @embedFile("staleness_protocol.json");
const key = "marker";
const max_levels = 16;
const base_description = "Synthetic staleness node";
const revised_description = "Synthetic staleness node, revised";
const withdrawn_reason = "withdrawn by the staleness evaluation";

const Protocol = struct {
    protocol: []const u8,
    reference: []const u8,
    scope: []const u8,
    construction: []const u8,
    changes: []const u8,
    affected: []const u8,
    criterion: []const u8,
    reevaluation: []const u8,
    baselines: []const u8,
    not_run: []const u8,
    graph_seed: u64,
    change_seed: u64,
    graphs: u32,
    levels_min: u32,
    levels_max: u32,
    width_min: u32,
    width_max: u32,
    edge_probability: f64,
    skip_probability: f64,
    confidence_min: f32,
    confidence_max: f32,
    property_probability: f64,
    property_values: []const []const u8,
    property_confidence_min: f32,
    property_confidence_max: f32,
    max_paths: usize,
    path_headroom: u64,
    max_depth: u32,
    shared_cap: usize,
    budget_per_query: u32,

    fn validate(self: Protocol) !void {
        if (self.graphs == 0 or self.levels_min < 3 or self.levels_max > max_levels or self.levels_min > self.levels_max or
            self.width_min == 0 or self.width_min > self.width_max or self.property_values.len == 0 or
            self.path_headroom == 0 or self.shared_cap > reasoning.max_shared_cap)
            return error.InvalidProtocol;
    }

    fn pathLimit(self: Protocol) u64 {
        return self.max_paths / self.path_headroom;
    }

    fn options(self: Protocol) reasoning.Options {
        return .{ .max_depth = self.max_depth, .max_paths = self.max_paths, .shared_cap = self.shared_cap };
    }
};

/// Nodes are numbered by level, so every edge goes from a lower to a higher number.
/// Object identifiers in the store are node numbers plus one.
const Edge = struct { source: u32, target: u32, confidence: f32 };
const Record = struct { node: u32, value: usize, confidence: f32 };

const Graph = struct {
    nodes: u32,
    levels: u32,
    /// The level-0 nodes, 0 to subjects - 1.
    subjects: u32,
    level_of: []const u32,
    edges: []const Edge,
    records: []const Record,
    /// For each subject, the nodes of its conclusion chain, nearest first.
    chains: []const []const u32,

    fn deinit(self: Graph, allocator: std.mem.Allocator) void {
        allocator.free(self.level_of);
        allocator.free(self.edges);
        allocator.free(self.records);
        for (self.chains) |chain| allocator.free(chain);
        allocator.free(self.chains);
    }

    fn linked(self: Graph, source: u32, target: u32) bool {
        for (self.edges) |edge| {
            if (edge.source == source and edge.target == target) return true;
        }
        return false;
    }

    fn holds(self: Graph, node: u32) bool {
        for (self.records) |record| {
            if (record.node == node) return true;
        }
        return false;
    }
};

fn draw(random: std.Random, low: f32, high: f32) f32 {
    return low + random.float(f32) * (high - low);
}

/// The most is-a paths from any subject to any other node, with an optional extra edge.
fn maxPairPaths(allocator: std.mem.Allocator, graph: Graph, extra: ?Edge) !u64 {
    const counts = try allocator.alloc(u64, graph.nodes);
    defer allocator.free(counts);
    var most: u64 = 0;
    for (0..graph.subjects) |subject| {
        @memset(counts, 0);
        counts[subject] = 1;
        // Ascending node order is a topological order.
        for (subject..graph.nodes) |node| {
            if (counts[node] == 0) continue;
            for (graph.edges) |edge| {
                if (edge.source == node) counts[edge.target] +|= counts[node];
            }
            if (extra) |edge| {
                if (edge.source == node) counts[edge.target] +|= counts[node];
            }
        }
        for (counts, 0..) |count, node| {
            if (node != subject) most = @max(most, count);
        }
    }
    return most;
}

fn generate(allocator: std.mem.Allocator, random: std.Random, protocol: Protocol) !Graph {
    const levels = protocol.levels_min + random.uintAtMost(u32, protocol.levels_max - protocol.levels_min);
    var starts: [max_levels]u32 = undefined;
    var widths: [max_levels]u32 = undefined;
    var nodes: u32 = 0;
    for (0..levels) |level| {
        widths[level] = protocol.width_min + random.uintAtMost(u32, protocol.width_max - protocol.width_min);
        starts[level] = nodes;
        nodes += widths[level];
    }
    const level_of = try allocator.alloc(u32, nodes);
    errdefer allocator.free(level_of);
    for (0..levels) |level| @memset(level_of[starts[level] .. starts[level] + widths[level]], @intCast(level));

    var edge_list: std.ArrayListUnmanaged(Edge) = .empty;
    errdefer edge_list.deinit(allocator);
    for (0..levels - 1) |level| {
        for (starts[level]..starts[level] + widths[level]) |source| {
            const next = starts[level + 1];
            var any = false;
            for (next..next + widths[level + 1]) |target| {
                if (random.float(f64) < protocol.edge_probability) {
                    try edge_list.append(allocator, .{ .source = @intCast(source), .target = @intCast(target), .confidence = 0 });
                    any = true;
                }
            }
            if (!any) {
                const target = next + random.uintLessThan(u32, widths[level + 1]);
                try edge_list.append(allocator, .{ .source = @intCast(source), .target = target, .confidence = 0 });
            }
            if (level + 2 < levels) {
                const skip = starts[level + 2];
                for (skip..skip + widths[level + 2]) |target| {
                    if (random.float(f64) < protocol.skip_probability)
                        try edge_list.append(allocator, .{ .source = @intCast(source), .target = @intCast(target), .confidence = 0 });
                }
            }
        }
    }
    for (edge_list.items) |*edge| edge.confidence = draw(random, protocol.confidence_min, protocol.confidence_max);
    const edges = try edge_list.toOwnedSlice(allocator);
    errdefer allocator.free(edges);

    var record_list: std.ArrayListUnmanaged(Record) = .empty;
    errdefer record_list.deinit(allocator);
    for (0..nodes) |node| {
        if (random.float(f64) < protocol.property_probability) try record_list.append(allocator, .{
            .node = @intCast(node),
            .value = random.uintLessThan(usize, protocol.property_values.len),
            .confidence = draw(random, protocol.property_confidence_min, protocol.property_confidence_max),
        });
    }
    const records = try record_list.toOwnedSlice(allocator);
    errdefer allocator.free(records);

    const chains = try allocator.alloc([]const u32, widths[0]);
    var made: usize = 0;
    errdefer {
        for (chains[0..made]) |chain| allocator.free(chain);
        allocator.free(chains);
    }
    for (chains, 0..) |*chain, subject| {
        var steps: std.ArrayListUnmanaged(u32) = .empty;
        errdefer steps.deinit(allocator);
        var current: u32 = @intCast(subject);
        while (true) {
            var count: u32 = 0;
            for (edges) |edge| {
                if (edge.source == current) count += 1;
            }
            if (count == 0) break;
            var pick = random.uintLessThan(u32, count);
            const next = for (edges) |edge| {
                if (edge.source != current) continue;
                if (pick == 0) break edge.target;
                pick -= 1;
            } else unreachable;
            try steps.append(allocator, next);
            current = next;
        }
        chain.* = try steps.toOwnedSlice(allocator);
        made += 1;
    }
    return .{
        .nodes = nodes,
        .levels = levels,
        .subjects = widths[0],
        .level_of = level_of,
        .edges = edges,
        .records = records,
        .chains = chains,
    };
}

/// The post-change state written directly into a fresh store.
const State = struct {
    skip_edge: ?usize = null,
    extra_edge: ?Edge = null,
    extra_record: ?Record = null,
    revised: ?u32 = null,
};

const Written = struct { provenance: smos.ProvenanceId, edge_ids: []smos.EdgeId };

fn writeGraph(allocator: std.mem.Allocator, store: *smos.KernelStore, protocol: Protocol, graph: Graph, state: State) !Written {
    const edge_ids = try allocator.alloc(smos.EdgeId, graph.edges.len);
    errdefer allocator.free(edge_ids);
    @memset(edge_ids, 0);
    const tx = try store.begin();
    errdefer store.rollback(tx) catch {};
    const provenance = try store.registerProvenance(tx, "evaluation:staleness", "synthetic staleness graph");
    for (0..graph.nodes) |node| {
        var buffer: [32]u8 = undefined;
        const name = try std.fmt.bufPrint(&buffer, "node {d}", .{node});
        const revised = if (state.revised) |revised| revised == node else false;
        _ = try store.putObjectWithProvenance(tx, node + 1, name, if (revised) revised_description else base_description, 1, provenance);
    }
    for (graph.edges, edge_ids, 0..) |edge, *id, index| {
        if (state.skip_edge) |skip| if (skip == index) continue;
        id.* = try store.linkWithProvenance(tx, edge.source + 1, edge.target + 1, smos.REL_IS_A, 1, edge.confidence, provenance);
    }
    if (state.extra_edge) |edge|
        _ = try store.linkWithProvenance(tx, edge.source + 1, edge.target + 1, smos.REL_IS_A, 1, edge.confidence, provenance);
    try store.registerKey(tx, .{ .key = key, .value_type = .text, .cardinality = .single, .inherited = true });
    for (graph.records) |record|
        try store.setRegisteredProperty(tx, record.node + 1, key, protocol.property_values[record.value], record.confidence, .{ .provenance = provenance });
    if (state.extra_record) |record|
        try store.setRegisteredProperty(tx, record.node + 1, key, protocol.property_values[record.value], record.confidence, .{ .provenance = provenance });
    _ = try store.commit(tx);
    return .{ .provenance = provenance, .edge_ids = edge_ids };
}

/// Runs a plan under its own view at the store's current epoch.
fn deduce(store: *smos.KernelStore, protocol: Protocol, plan: smos.ConclusionPlan) !reasoning.Deduction {
    var view = try store.openViewWithBudget(protocol.budget_per_query);
    defer store.closeView(&view) catch unreachable;
    return switch (plan.kind) {
        .is_a => reasoning.deduceIsA(store, view, plan.subject, plan.target.?, protocol.options()),
        .property_value => reasoning.deduceProperty(store, view, plan.subject, plan.key.?, plan.value, protocol.options()),
        .comparison => reasoning.deduceComparison(store, view, plan.subject, plan.target.?, protocol.options()),
    };
}

fn propose(
    allocator: std.mem.Allocator,
    store: *smos.KernelStore,
    tx: smos.Transaction,
    deduction: *const reasoning.Deduction,
    premise: ?smos.ConclusionId,
) !smos.ConclusionId {
    var input = try deduction.proposal(null, null);
    const extra: usize = if (premise != null) 1 else 0;
    const dependencies = try allocator.alloc(smos.Dependency, input.dependencies.len + extra);
    defer allocator.free(dependencies);
    @memcpy(dependencies[0..input.dependencies.len], input.dependencies);
    if (premise) |id| dependencies[input.dependencies.len] = .{ .kind = .conclusion, .id = id };
    input.dependencies = dependencies;
    return store.putConclusion(tx, input);
}

/// The first holder of the nearest resolved values in a property deduction's trace.
fn nearestHolder(trace: []const reasoning.TraceStep) ?smos.ObjectId {
    for (trace) |step| {
        if (step.primitive == .resolve_inheritance and step.sources.len > 0) return step.sources[0];
    }
    return null;
}

const Proposed = struct {
    ids: []smos.ConclusionId,
    /// Conclusions that another conclusion rests on, ascending.
    premises: []smos.ConclusionId,
    /// Plans not proposed because the deduction stopped at a limit or found nothing.
    skipped: usize,

    fn deinit(self: Proposed, allocator: std.mem.Allocator) void {
        allocator.free(self.ids);
        allocator.free(self.premises);
    }
};

fn proposeConclusions(allocator: std.mem.Allocator, store: *smos.KernelStore, protocol: Protocol, graph: Graph) !Proposed {
    var ids: std.ArrayListUnmanaged(smos.ConclusionId) = .empty;
    defer ids.deinit(allocator);
    var premises: std.ArrayListUnmanaged(smos.ConclusionId) = .empty;
    defer premises.deinit(allocator);
    var skipped: usize = 0;
    const tx = try store.begin();
    errdefer store.rollback(tx) catch {};
    for (graph.chains, 0..) |chain, index| {
        const subject: smos.ObjectId = index + 1;
        var held: [max_levels]?smos.ConclusionId = @splat(null);
        var previous: ?smos.ConclusionId = null;
        for (chain, 0..) |node, position| {
            var deduction = try deduce(store, protocol, .{ .kind = .is_a, .subject = subject, .target = node + 1 });
            defer deduction.deinit();
            if (deduction.outcome != .derived) {
                skipped += 1;
                continue;
            }
            const id = try propose(allocator, store, tx, &deduction, previous);
            if (previous) |premise| try premises.append(allocator, premise);
            try ids.append(allocator, id);
            held[position] = id;
            previous = id;
        }
        var property = try deduce(store, protocol, .{ .kind = .property_value, .subject = subject, .key = key });
        defer property.deinit();
        if (property.outcome == .incomplete) skipped += 1;
        if (property.outcome != .derived) continue;
        const holder = nearestHolder(property.trace) orelse subject;
        var premise: ?smos.ConclusionId = null;
        if (holder != subject) {
            for (chain, held[0..chain.len]) |node, id| {
                if (node + 1 == holder) premise = id;
            }
            if (premise == null) {
                var link = try deduce(store, protocol, .{ .kind = .is_a, .subject = subject, .target = holder });
                defer link.deinit();
                if (link.outcome == .derived) {
                    premise = try propose(allocator, store, tx, &link, null);
                    try ids.append(allocator, premise.?);
                } else skipped += 1;
            }
        }
        if (premise) |id| try premises.append(allocator, id);
        try ids.append(allocator, try propose(allocator, store, tx, &property, premise));
    }
    _ = try store.commit(tx);
    std.mem.sort(smos.ConclusionId, premises.items, {}, std.sort.asc(smos.ConclusionId));
    var unique: usize = 0;
    for (premises.items) |id| {
        if (unique > 0 and premises.items[unique - 1] == id) continue;
        premises.items[unique] = id;
        unique += 1;
    }
    premises.shrinkRetainingCapacity(unique);
    const owned_ids = try ids.toOwnedSlice(allocator);
    errdefer allocator.free(owned_ids);
    return .{ .ids = owned_ids, .premises = try premises.toOwnedSlice(allocator), .skipped = skipped };
}

const ChangeKind = enum { unlink_edge, add_edge, add_property, object_version, retire_conclusion };
const change_kinds = @typeInfo(ChangeKind).@"enum".fields.len;

const Change = union(ChangeKind) {
    /// An index into the graph's edges.
    unlink_edge: usize,
    add_edge: Edge,
    add_property: Record,
    object_version: u32,
    retire_conclusion: smos.ConclusionId,

    fn postState(self: Change) State {
        return switch (self) {
            .unlink_edge => |index| .{ .skip_edge = index },
            .add_edge => |edge| .{ .extra_edge = edge },
            .add_property => |record| .{ .extra_record = record },
            .object_version => |node| .{ .revised = node },
            .retire_conclusion => .{},
        };
    }
};

const Trial = struct { change: Change, detail: []const u8 };

/// Draws one change of each type, in a fixed order of draws; null when a type has no
/// candidate in the graph.
fn chooseChanges(
    allocator: std.mem.Allocator,
    text: std.mem.Allocator,
    random: std.Random,
    protocol: Protocol,
    graph: Graph,
    proposed: Proposed,
) ![change_kinds]?Trial {
    var trials: [change_kinds]?Trial = @splat(null);

    const index = random.uintLessThan(usize, graph.edges.len);
    const removed = graph.edges[index];
    trials[0] = .{
        .change = .{ .unlink_edge = index },
        .detail = try std.fmt.allocPrint(text, "unlink object {d} is-a object {d}", .{ removed.source + 1, removed.target + 1 }),
    };

    var candidates: std.ArrayListUnmanaged(Edge) = .empty;
    defer candidates.deinit(allocator);
    for (0..graph.nodes) |source| {
        for (source + 1..graph.nodes) |target| {
            const edge: Edge = .{ .source = @intCast(source), .target = @intCast(target), .confidence = 0 };
            if (graph.level_of[source] >= graph.level_of[target] or graph.linked(edge.source, edge.target)) continue;
            if (try maxPairPaths(allocator, graph, edge) > protocol.pathLimit()) continue;
            try candidates.append(allocator, edge);
        }
    }
    if (candidates.items.len > 0) {
        var added = candidates.items[random.uintLessThan(usize, candidates.items.len)];
        added.confidence = draw(random, protocol.confidence_min, protocol.confidence_max);
        trials[1] = .{
            .change = .{ .add_edge = added },
            .detail = try std.fmt.allocPrint(text, "link object {d} is-a object {d} ({d:.4})", .{ added.source + 1, added.target + 1, added.confidence }),
        };
    }

    var bare: std.ArrayListUnmanaged(u32) = .empty;
    defer bare.deinit(allocator);
    for (0..graph.nodes) |node| {
        if (!graph.holds(@intCast(node))) try bare.append(allocator, @intCast(node));
    }
    if (bare.items.len > 0) {
        const record: Record = .{
            .node = bare.items[random.uintLessThan(usize, bare.items.len)],
            .value = random.uintLessThan(usize, protocol.property_values.len),
            .confidence = draw(random, protocol.property_confidence_min, protocol.property_confidence_max),
        };
        trials[2] = .{
            .change = .{ .add_property = record },
            .detail = try std.fmt.allocPrint(text, "object {d} {s} = {s} ({d:.4})", .{ record.node + 1, key, protocol.property_values[record.value], record.confidence }),
        };
    }

    const revised = random.uintLessThan(u32, graph.nodes);
    trials[3] = .{
        .change = .{ .object_version = revised },
        .detail = try std.fmt.allocPrint(text, "new version of object {d}", .{revised + 1}),
    };

    const pool = if (proposed.premises.len > 0) proposed.premises else proposed.ids;
    if (pool.len > 0) {
        const id = pool[random.uintLessThan(usize, pool.len)];
        trials[4] = .{
            .change = .{ .retire_conclusion = id },
            .detail = try std.fmt.allocPrint(text, "withdraw conclusion {d}", .{id}),
        };
    }
    return trials;
}

/// True when a rerun reads exactly what the record lists: a listed key slot also covers
/// a record of that key on that object, and premises are not reads.
fn readsSame(listed: []const smos.Dependency, read: []const smos.Dependency) bool {
    for (read) |dependency| {
        if (!covers(listed, dependency)) return false;
    }
    for (listed) |dependency| {
        if (dependency.kind == .conclusion) continue;
        const found = for (read) |entry| {
            if (covers(&.{dependency}, entry)) break true;
        } else false;
        if (!found) return false;
    }
    return true;
}

fn covers(listed: []const smos.Dependency, dependency: smos.Dependency) bool {
    for (listed) |entry| {
        if (entry.eql(dependency)) return true;
        if (entry.kind == .key_slot and dependency.kind == .property and entry.id == dependency.id and
            std.mem.eql(u8, entry.key.?, dependency.key.?)) return true;
    }
    return false;
}

const Outcomes = struct {
    unchanged: usize = 0,
    changed: usize = 0,
    superseded: usize = 0,
    premise_retired: usize = 0,
    no_derivation: usize = 0,
    incomplete: usize = 0,
    replacements: usize = 0,

    fn add(self: *Outcomes, other: Outcomes) void {
        inline for (@typeInfo(Outcomes).@"struct".fields) |field| @field(self, field.name) += @field(other, field.name);
    }
};

const TrialResult = struct {
    graph: u32,
    change: []const u8,
    detail: []const u8,
    /// Unretired conclusions after the change, without the withdrawn one.
    conclusions: usize = 0,
    affected: usize = 0,
    marked: usize = 0,
    marked_affected: usize = 0,
    /// Affected conclusions left unmarked.
    missed: usize = 0,
    /// Conclusions whose recomputed answer (derivation or confidence) differs.
    answer_changed: usize = 0,
    answer_changed_unmarked: usize = 0,
    truth_incomplete: usize = 0,
    reevaluations: usize = 0,
    outcomes: Outcomes = .{},
    unconverged: bool = false,
    remaining_stale: usize = 0,
    scratch_checked: usize = 0,
    scratch_mismatches: usize = 0,
    passed: bool = false,
};

const Truth = struct { affected: bool, retired: bool };

/// Rebuilds the store, applies one change, and scores the marking, the re-evaluation
/// loop, and the result against a fresh store built in the post-change state.
fn runTrial(
    allocator: std.mem.Allocator,
    protocol: Protocol,
    graph: Graph,
    graph_index: u32,
    trial: Trial,
    base_ids: []const smos.ConclusionId,
) !TrialResult {
    var result: TrialResult = .{ .graph = graph_index, .change = @tagName(trial.change), .detail = trial.detail };
    var store = try smos.KernelStore.init(allocator);
    defer store.deinit();
    const written = try writeGraph(allocator, &store, protocol, graph, .{});
    defer allocator.free(written.edge_ids);
    const proposed = try proposeConclusions(allocator, &store, protocol, graph);
    defer proposed.deinit(allocator);
    if (!std.mem.eql(smos.ConclusionId, proposed.ids, base_ids)) return error.NondeterministicBuild;

    var withdrawn: ?smos.ConclusionId = null;
    {
        const tx = try store.begin();
        errdefer store.rollback(tx) catch {};
        switch (trial.change) {
            .unlink_edge => |index| try store.unlinkWithProvenance(tx, written.edge_ids[index], written.provenance),
            .add_edge => |edge| _ = try store.linkWithProvenance(tx, edge.source + 1, edge.target + 1, smos.REL_IS_A, 1, edge.confidence, written.provenance),
            .add_property => |record| try store.setRegisteredProperty(tx, record.node + 1, key, protocol.property_values[record.value], record.confidence, .{ .provenance = written.provenance }),
            .object_version => |node| {
                var buffer: [32]u8 = undefined;
                const name = try std.fmt.bufPrint(&buffer, "node {d}", .{node});
                _ = try store.putObjectWithProvenance(tx, node + 1, name, revised_description, 1, written.provenance);
            },
            .retire_conclusion => |id| {
                try store.retireConclusion(tx, id, withdrawn_reason);
                withdrawn = id;
            },
        }
        _ = try store.commit(tx);
    }

    // Ground truth from reruns at the post-change epoch, in identifier order so that
    // premises come first.
    {
        var truth: std.AutoHashMapUnmanaged(smos.ConclusionId, Truth) = .empty;
        defer truth.deinit(allocator);
        var view = try store.openViewWithBudget(protocol.budget_per_query);
        defer store.closeView(&view) catch unreachable;
        var listed = try store.listConclusions(view, .{ .include_stale = true, .include_retired = true });
        defer listed.deinit(store.allocator);
        for (listed.items) |entry| {
            const record = entry.record;
            if (record.status == .retired) {
                try truth.put(allocator, record.id, .{ .affected = false, .retired = true });
                continue;
            }
            var rerun = try deduce(&store, protocol, record.plan);
            defer rerun.deinit();
            if (rerun.outcome == .incomplete) result.truth_incomplete += 1;
            const answer_changed = rerun.outcome != .derived or !record.confidence.eql(rerun.confidence.?);
            var affected = answer_changed or !conclusions.planEql(record.plan, rerun.plan) or
                !readsSame(record.dependencies, rerun.dependencies);
            for (record.dependencies) |dependency| {
                if (dependency.kind != .conclusion) continue;
                const premise = truth.get(dependency.id) orelse return error.PremiseOrder;
                if (premise.affected or premise.retired) affected = true;
            }
            try truth.put(allocator, record.id, .{ .affected = affected, .retired = false });
            const marked = entry.freshness == .stale;
            result.conclusions += 1;
            if (affected) result.affected += 1;
            if (marked) result.marked += 1;
            if (marked and affected) result.marked_affected += 1;
            if (affected and !marked) result.missed += 1;
            if (answer_changed) result.answer_changed += 1;
            if (answer_changed and !marked) result.answer_changed_unmarked += 1;
        }
    }

    // Re-evaluation in stale-queue order.
    var replacements: std.AutoHashMapUnmanaged(smos.ConclusionId, smos.ConclusionId) = .empty;
    defer replacements.deinit(allocator);
    const limit = 4 * (base_ids.len + 1);
    while (true) {
        var view = try store.openViewWithBudget(protocol.budget_per_query);
        defer store.closeView(&view) catch unreachable;
        var queue = try store.staleQueue(view);
        defer queue.deinit(store.allocator);
        if (queue.items.len == 0) break;
        if (result.reevaluations == limit) {
            result.unconverged = true;
            break;
        }
        const id = queue.items[0].id;
        const record = (try store.getConclusion(view, id)).?.record;
        const tx = try store.begin();
        errdefer store.rollback(tx) catch {};
        var reevaluation = try reasoning.reevaluate(&store, view, tx, id, protocol.options());
        defer reevaluation.deinit();
        result.reevaluations += 1;
        const outcome = reevaluation.outcome orelse {
            try store.rollback(tx);
            result.outcomes.incomplete += 1;
            break;
        };
        switch (outcome) {
            .unchanged => result.outcomes.unchanged += 1,
            .changed => result.outcomes.changed += 1,
            .failed => |failure| {
                if (std.mem.eql(u8, failure.reason, reasoning.superseded_reason)) {
                    result.outcomes.superseded += 1;
                } else if (std.mem.eql(u8, failure.reason, reasoning.premise_retired_reason)) {
                    result.outcomes.premise_retired += 1;
                } else {
                    result.outcomes.no_derivation += 1;
                }
                if (failure.status == .retired and reevaluation.deduction.outcome == .derived) {
                    var premise: ?smos.ConclusionId = null;
                    for (record.dependencies) |dependency| {
                        if (dependency.kind != .conclusion) continue;
                        var current = dependency.id;
                        while (replacements.get(current)) |next| current = next;
                        const live = (try store.getConclusion(view, current)).?.record;
                        if (live.status != .retired) premise = current;
                    }
                    const replacement = try propose(allocator, &store, tx, &reevaluation.deduction, premise);
                    try replacements.put(allocator, id, replacement);
                    result.outcomes.replacements += 1;
                }
            },
        }
        _ = try store.commit(tx);
    }

    // The maintained answers against deductions in a fresh store built in the
    // post-change state.
    var fresh = try smos.KernelStore.init(allocator);
    defer fresh.deinit();
    const fresh_written = try writeGraph(allocator, &fresh, protocol, graph, trial.change.postState());
    allocator.free(fresh_written.edge_ids);
    var view = try store.openViewWithBudget(protocol.budget_per_query);
    defer store.closeView(&view) catch unreachable;
    {
        var listed = try store.listConclusions(view, .{ .include_stale = true });
        defer listed.deinit(store.allocator);
        result.remaining_stale = 0;
        for (listed.items) |entry| {
            if (entry.freshness == .stale) result.remaining_stale += 1;
        }
    }
    for (base_ids) |original| {
        if (withdrawn == original) continue;
        var current = original;
        while (replacements.get(current)) |next| current = next;
        const found = (try store.getConclusion(view, current)).?;
        const record = found.record;
        var scratch = try deduce(&fresh, protocol, record.plan);
        defer scratch.deinit();
        result.scratch_checked += 1;
        const matches = if (record.status == .retired)
            scratch.outcome == .no_derivation
        else
            found.freshness == .current and scratch.outcome == .derived and
                record.confidence.eql(scratch.confidence.?) and std.mem.eql(u8, record.statement, scratch.statement);
        if (!matches) result.scratch_mismatches += 1;
    }
    result.passed = result.missed == 0 and result.truth_incomplete == 0 and result.outcomes.incomplete == 0 and
        !result.unconverged and result.remaining_stale == 0 and result.scratch_mismatches == 0;
    return result;
}

const Summary = struct {
    trials: usize = 0,
    passed: usize = 0,
    conclusions: usize = 0,
    affected: usize = 0,
    marked: usize = 0,
    marked_affected: usize = 0,
    missed: usize = 0,
    answer_changed: usize = 0,
    answer_changed_unmarked: usize = 0,
    reevaluations: usize = 0,
    outcomes: Outcomes = .{},
    remaining_stale: usize = 0,
    scratch_checked: usize = 0,
    scratch_mismatches: usize = 0,

    fn add(self: *Summary, trial: TrialResult) void {
        self.trials += 1;
        if (trial.passed) self.passed += 1;
        self.conclusions += trial.conclusions;
        self.affected += trial.affected;
        self.marked += trial.marked;
        self.marked_affected += trial.marked_affected;
        self.missed += trial.missed;
        self.answer_changed += trial.answer_changed;
        self.answer_changed_unmarked += trial.answer_changed_unmarked;
        self.reevaluations += trial.reevaluations;
        self.outcomes.add(trial.outcomes);
        self.remaining_stale += trial.remaining_stale;
        self.scratch_checked += trial.scratch_checked;
        self.scratch_mismatches += trial.scratch_mismatches;
    }

    fn rates(self: Summary) Rates {
        return .{
            .recall = ratio(self.marked_affected, self.affected),
            .precision = ratio(self.marked_affected, self.marked),
            .marks_with_changed_answer = ratio(self.answer_changed, self.marked),
            .invalidate_all_precision = ratio(self.affected, self.conclusions),
        };
    }
};

const Rates = struct {
    recall: ?f64,
    precision: ?f64,
    marks_with_changed_answer: ?f64,
    invalidate_all_precision: ?f64,
};

fn ratio(part: usize, whole: usize) ?f64 {
    if (whole == 0) return null;
    return @as(f64, @floatFromInt(part)) / @as(f64, @floatFromInt(whole));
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
        std.debug.print("Usage: zig build evaluate-staleness -- <new-result.json>\n", .{});
        return error.InvalidArguments;
    }
    const parsed = try std.json.parseFromSlice(Protocol, allocator, protocol_bytes, .{});
    defer parsed.deinit();
    const protocol = parsed.value;
    try protocol.validate();

    var text = std.heap.ArenaAllocator.init(allocator);
    defer text.deinit();
    var graph_prng = std.Random.DefaultPrng.init(protocol.graph_seed);
    var change_prng = std.Random.DefaultPrng.init(protocol.change_seed);
    var timer = try std.time.Timer.start();
    var results: std.ArrayListUnmanaged(TrialResult) = .empty;
    defer results.deinit(allocator);
    var overall: Summary = .{};
    var by_change: [change_kinds]Summary = @splat(.{});
    var skipped_trials: [change_kinds]usize = @splat(0);
    var regenerated: usize = 0;
    var proposed_total: usize = 0;
    var premises_total: usize = 0;
    var skipped_plans: usize = 0;
    var graph_index: u32 = 0;
    while (graph_index < protocol.graphs) {
        const graph = try generate(allocator, graph_prng.random(), protocol);
        defer graph.deinit(allocator);
        if (try maxPairPaths(allocator, graph, null) > protocol.pathLimit()) {
            regenerated += 1;
            continue;
        }
        var base = try smos.KernelStore.init(allocator);
        defer base.deinit();
        const written = try writeGraph(allocator, &base, protocol, graph, .{});
        allocator.free(written.edge_ids);
        const proposed = try proposeConclusions(allocator, &base, protocol, graph);
        defer proposed.deinit(allocator);
        proposed_total += proposed.ids.len;
        premises_total += proposed.premises.len;
        skipped_plans += proposed.skipped;
        const trials = try chooseChanges(allocator, text.allocator(), change_prng.random(), protocol, graph, proposed);
        for (trials, 0..) |maybe, kind| {
            const trial = maybe orelse {
                skipped_trials[kind] += 1;
                continue;
            };
            const result = try runTrial(allocator, protocol, graph, graph_index, trial, proposed.ids);
            try results.append(allocator, result);
            overall.add(result);
            by_change[kind].add(result);
            if (!result.passed) std.debug.print("FAIL graph {d} {s}: {s}\n", .{ graph_index, result.change, result.detail });
        }
        graph_index += 1;
    }
    const elapsed_ns = timer.read();

    const ChangeReport = struct { change: []const u8, trials_skipped: usize, totals: Summary, rates: Rates };
    var change_reports: [change_kinds]ChangeReport = undefined;
    for (&change_reports, by_change, skipped_trials, 0..) |*slot, summary, skipped, kind| {
        slot.* = .{ .change = @tagName(@as(ChangeKind, @enumFromInt(kind))), .trials_skipped = skipped, .totals = summary, .rates = summary.rates() };
    }
    const protocol_hash = sha256(protocol_bytes);
    const kernel_hash = sha256(@embedFile("root.zig"));
    const conclusions_hash = sha256(@embedFile("conclusions.zig"));
    const reasoning_hash = sha256(@embedFile("reasoning.zig"));
    const runner_hash = sha256(@embedFile("staleness_eval.zig"));
    const report = try std.json.Stringify.valueAlloc(allocator, .{
        .protocol = protocol.protocol,
        .protocol_sha256 = @as([]const u8, &protocol_hash),
        .kernel_source_sha256 = @as([]const u8, &kernel_hash),
        .conclusions_source_sha256 = @as([]const u8, &conclusions_hash),
        .reasoning_source_sha256 = @as([]const u8, &reasoning_hash),
        .runner_source_sha256 = @as([]const u8, &runner_hash),
        .timestamp_unix_seconds = std.time.timestamp(),
        .zig_version = builtin.zig_version_string,
        .target_os = @tagName(builtin.os.tag),
        .target_arch = @tagName(builtin.cpu.arch),
        .optimize = @tagName(builtin.mode),
        .configuration = "in-memory, sequential, one store per trial plus a fresh store for the scratch check",
        .scope = protocol.scope,
        .affected = protocol.affected,
        .criterion = protocol.criterion,
        .baselines_definition = protocol.baselines,
        .not_run = protocol.not_run,
        .graph_seed = protocol.graph_seed,
        .change_seed = protocol.change_seed,
        .graphs = protocol.graphs,
        .graphs_regenerated_over_path_headroom = regenerated,
        .conclusions_proposed = proposed_total,
        .premise_conclusions = premises_total,
        .plans_skipped_at_construction = skipped_plans,
        .trials = results.items.len,
        .trials_passed = overall.passed,
        .totals = overall,
        .rates = overall.rates(),
        .by_change = &change_reports,
        .baselines = .{
            .no_dependency_tracking = .{
                .stale_answers_served = overall.answer_changed,
                .records_served_that_need_reevaluation = overall.affected,
            },
            .invalidate_all = .{
                .reevaluations = overall.conclusions,
                .reevaluations_of_unaffected = overall.conclusions - overall.affected,
            },
            .smos = .{
                .reevaluations = overall.reevaluations,
                .unchanged_reevaluations = overall.outcomes.unchanged,
                .stale_answers_served_as_current = overall.answer_changed_unmarked,
                .answers_differing_from_scratch = overall.scratch_mismatches,
            },
        },
        .elapsed_ns = elapsed_ns,
        .timing_note = "Single-run diagnostic covering generation, construction, changes, scoring, re-evaluation and scratch checks; not a performance comparison.",
        .results = results.items,
    }, .{ .whitespace = .indent_2 });
    defer allocator.free(report);
    if (std.fs.path.dirname(args[1])) |directory| try std.fs.cwd().makePath(directory);
    const file = try std.fs.cwd().createFile(args[1], .{ .exclusive = true });
    defer file.close();
    try file.writeAll(report);
    try file.writeAll("\n");
    try file.sync();
    const rates = overall.rates();
    std.debug.print(
        "Staleness evaluation: {d}/{d} trials passed; affected {d}, marked {d}, missed {d}; recall {?d:.4}, precision {?d:.4}\n" ++
            "Re-evaluations {d} (unchanged {d}); stale answers served as current {d}; scratch mismatches {d}/{d}\nReport: {s}\n",
        .{
            overall.passed,             results.items.len,               overall.affected,           overall.marked,
            overall.missed,             rates.recall,                    rates.precision,            overall.reevaluations,
            overall.outcomes.unchanged, overall.answer_changed_unmarked, overall.scratch_mismatches, overall.scratch_checked,
            args[1],
        },
    );
    if (overall.passed != results.items.len) return error.EvaluationFailed;
}

fn testProtocol() !std.json.Parsed(Protocol) {
    const parsed = try std.json.parseFromSlice(Protocol, std.testing.allocator, protocol_bytes, .{});
    errdefer parsed.deinit();
    try parsed.value.validate();
    return parsed;
}

test "generated graphs are layered, within the path headroom when accepted, and chains follow edges" {
    const allocator = std.testing.allocator;
    const parsed = try testProtocol();
    defer parsed.deinit();
    const protocol = parsed.value;
    var prng = std.Random.DefaultPrng.init(protocol.graph_seed);
    var accepted: usize = 0;
    for (0..40) |_| {
        const graph = try generate(allocator, prng.random(), protocol);
        defer graph.deinit(allocator);
        for (graph.edges) |edge| try std.testing.expect(graph.level_of[edge.source] < graph.level_of[edge.target]);
        try std.testing.expectEqual(graph.subjects, @as(u32, @intCast(graph.chains.len)));
        for (graph.chains, 0..) |chain, subject| {
            try std.testing.expect(chain.len > 0);
            var current: u32 = @intCast(subject);
            for (chain) |node| {
                try std.testing.expect(graph.linked(current, node));
                current = node;
            }
            try std.testing.expectEqual(graph.levels - 1, graph.level_of[current]);
        }
        if (try maxPairPaths(allocator, graph, null) <= protocol.pathLimit()) accepted += 1;
    }
    try std.testing.expect(accepted > 0);
}

test "the reads comparison follows the Kernel's key-slot rule and ignores premises" {
    const slot: smos.Dependency = .{ .kind = .key_slot, .id = 3, .key = key };
    const record: smos.Dependency = .{ .kind = .property, .id = 3, .key = key };
    const object: smos.Dependency = .{ .kind = .object, .id = 3 };
    const premise: smos.Dependency = .{ .kind = .conclusion, .id = 9 };
    try std.testing.expect(readsSame(&.{ object, slot, premise }, &.{ object, record }));
    try std.testing.expect(readsSame(&.{ object, slot }, &.{ object, slot }));
    // A listed record now read as an empty slot, an extra read, and a missing read differ.
    try std.testing.expect(!readsSame(&.{ object, record }, &.{ object, slot }));
    try std.testing.expect(!readsSame(&.{object}, &.{ object, slot }));
    try std.testing.expect(!readsSame(&.{ object, slot }, &.{object}));
}

test "trials on a fixed diamond mark every affected conclusion and match a fresh store" {
    const allocator = std.testing.allocator;
    const parsed = try testProtocol();
    defer parsed.deinit();
    const protocol = parsed.value;
    // Object 1 is-a 2 and 3, both is-a 4. Object 2 holds marker = green (0.6); object 4
    // holds red (0.9), a weak override, so the property conclusion is contested.
    const level_of = [_]u32{ 0, 1, 1, 2 };
    const edges = [_]Edge{
        .{ .source = 0, .target = 1, .confidence = 0.9 },
        .{ .source = 0, .target = 2, .confidence = 0.8 },
        .{ .source = 1, .target = 3, .confidence = 0.9 },
        .{ .source = 2, .target = 3, .confidence = 0.7 },
    };
    const records = [_]Record{ .{ .node = 1, .value = 1, .confidence = 0.6 }, .{ .node = 3, .value = 0, .confidence = 0.9 } };
    const chain = [_]u32{ 1, 3 };
    const chains = [_][]const u32{&chain};
    const graph: Graph = .{ .nodes = 4, .levels = 3, .subjects = 1, .level_of = &level_of, .edges = &edges, .records = &records, .chains = &chains };

    // Conclusions: 1 = object 1 is-a 2; 2 = object 1 is-a 4 on premise 1; 3 = marker on
    // premise 1, since object 2 is the nearest holder.
    var base = try smos.KernelStore.init(allocator);
    defer base.deinit();
    allocator.free((try writeGraph(allocator, &base, protocol, graph, .{})).edge_ids);
    const proposed = try proposeConclusions(allocator, &base, protocol, graph);
    defer proposed.deinit(allocator);
    try std.testing.expectEqualSlices(smos.ConclusionId, &.{ 1, 2, 3 }, proposed.ids);
    try std.testing.expectEqualSlices(smos.ConclusionId, &.{1}, proposed.premises);

    // Unlinking 1 -> 2: the first conclusion has no derivation, the second derives by
    // the other path with a lower confidence but its premise is retired, and the marker
    // now resolves to red, so every answer changes.
    const unlinked = try runTrial(allocator, protocol, graph, 0, .{ .change = .{ .unlink_edge = 0 }, .detail = "" }, proposed.ids);
    try std.testing.expect(unlinked.passed);
    try std.testing.expectEqual(@as(usize, 3), unlinked.affected);
    try std.testing.expectEqual(@as(usize, 3), unlinked.marked);
    try std.testing.expectEqual(@as(usize, 3), unlinked.answer_changed);
    try std.testing.expectEqual(@as(usize, 2), unlinked.outcomes.no_derivation);
    try std.testing.expectEqual(@as(usize, 1), unlinked.outcomes.premise_retired);
    try std.testing.expectEqual(@as(usize, 1), unlinked.outcomes.replacements);
    try std.testing.expectEqual(@as(usize, 3), unlinked.scratch_checked);

    // Withdrawing the premise: both dependents are affected though their own answers
    // stand, and both are replaced.
    const withdrawn = try runTrial(allocator, protocol, graph, 0, .{ .change = .{ .retire_conclusion = 1 }, .detail = "" }, proposed.ids);
    try std.testing.expect(withdrawn.passed);
    try std.testing.expectEqual(@as(usize, 2), withdrawn.conclusions);
    try std.testing.expectEqual(@as(usize, 2), withdrawn.affected);
    try std.testing.expectEqual(@as(usize, 2), withdrawn.marked);
    try std.testing.expectEqual(@as(usize, 0), withdrawn.answer_changed);
    try std.testing.expectEqual(@as(usize, 2), withdrawn.outcomes.premise_retired);
    try std.testing.expectEqual(@as(usize, 2), withdrawn.outcomes.replacements);
    try std.testing.expectEqual(@as(usize, 2), withdrawn.scratch_checked);

    // A record on object 3 ties with object 2 at distance one, so only the property
    // conclusion reads it and changes.
    const recorded = try runTrial(allocator, protocol, graph, 0, .{ .change = .{ .add_property = .{ .node = 2, .value = 2, .confidence = 0.95 } }, .detail = "" }, proposed.ids);
    try std.testing.expect(recorded.passed);
    try std.testing.expectEqual(@as(usize, 1), recorded.affected);
    try std.testing.expectEqual(@as(usize, 1), recorded.marked);
    try std.testing.expectEqual(@as(usize, 1), recorded.answer_changed);
    try std.testing.expectEqual(@as(usize, 1), recorded.reevaluations);

    // A new version of the subject is read by every conclusion and changes none of them:
    // every mark is needless.
    const revised = try runTrial(allocator, protocol, graph, 0, .{ .change = .{ .object_version = 0 }, .detail = "" }, proposed.ids);
    try std.testing.expect(revised.passed);
    try std.testing.expectEqual(@as(usize, 0), revised.affected);
    try std.testing.expectEqual(@as(usize, 3), revised.marked);
    try std.testing.expectEqual(@as(usize, 3), revised.outcomes.unchanged);
}
