const std = @import("std");
const builtin = @import("builtin");
const smos = @import("smos");

const protocol_bytes = @embedFile("isolation_protocol.json");
const journal_name = "isolation.journal";
const reference_name = "reference.journal";
const left_sentinel: smos.ObjectId = 1;
const right_sentinel: smos.ObjectId = 2;
/// The four registered keys and one key that is never registered.
const read_keys = [_][]const u8{ "colour", "size", "tags", "pair", "missing" };
const tags_key: u8 = 2;
const pair_key: u8 = 3;
const max_readers = 64;
const max_examples = 3;
const max_example_text = 400;

const OpWeights = struct {
    new_object: u32,
    rename: u32,
    deprecate_toggle: u32,
    set_value: u32,
    exception: u32,
    add_tag: u32,
    link_is_a: u32,
    link_part_of: u32,
    unlink: u32,
};
const Op = std.meta.FieldEnum(OpWeights);

const Protocol = struct {
    protocol: []const u8,
    reference: []const u8,
    scope: []const u8,
    memory_state: []const u8,
    workload: []const u8,
    reads: []const u8,
    reference_method: []const u8,
    criterion: []const u8,
    controls: []const u8,
    latency: []const u8,
    not_run: []const u8,
    first_seed: u64,
    seeds: u32,
    fixture_objects: u32,
    fixture_parents_max: u32,
    fixture_part_of_edges: u32,
    fixture_values: u32,
    transactions: u32,
    ops_min: u32,
    ops_max: u32,
    rollback_rate: f64,
    op_weights: OpWeights,
    colours: []const []const u8,
    tags: []const []const u8,
    compact_every: u32,
    compaction: smos.CompactionPolicy,
    readers: u32,
    sessions_per_reader: u32,
    reads_per_session: u32,
    writer_share: f64,
    pacing_slack: u32,
    scheduler_seed: u64,
    view_budget: u32,
    traverse_depth: u32,
    traverse_breadth: usize,
    min_reads_after_later_commit: usize,
    min_reads_after_later_swap: usize,
    min_reads_during_pending: usize,
    min_reads_after_other_close: usize,
    latency_reads: u32,
    latency_repeats: u32,

    fn validate(self: Protocol) !void {
        var total: u32 = 0;
        inline for (std.meta.fields(OpWeights)) |field| total += @field(self.op_weights, field.name);
        if (self.seeds == 0 or self.fixture_objects < 2 or self.fixture_parents_max == 0 or self.transactions == 0 or
            self.ops_min == 0 or self.ops_min > self.ops_max or total == 0 or self.colours.len == 0 or self.tags.len == 0 or
            self.compact_every == 0 or self.readers == 0 or self.readers > max_readers or self.sessions_per_reader == 0 or
            self.latency_reads == 0 or self.latency_repeats == 0 or self.compaction.max_rows == 0 or
            !(self.rollback_rate >= 0 and self.rollback_rate < 1) or !(self.writer_share > 0 and self.writer_share < 1))
            return error.InvalidProtocol;
    }
};

fn viewOptions(protocol: *const Protocol) smos.ViewOptions {
    return .{ .operation_budget = protocol.view_budget };
}

fn confidence(random: std.Random) f32 {
    return 0.5 + random.float(f32) * 0.49;
}

/// Shared by the writer and the readers. In the threaded driver every field and every
/// Kernel call is used only under `mutex`.
const Shared = struct {
    allocator: std.mem.Allocator,
    store: *smos.KernelStore,
    mutex: std.Thread.Mutex = .{},
    started: std.atomic.Value(bool) = .init(false),
    failure: ?anyerror = null,
    /// Journal length at the end of each epoch, indexed by epoch.
    lengths: std.ArrayListUnmanaged(u64) = .empty,
    last_commit_epoch: smos.Epoch = 0,
    last_swap_epoch: smos.Epoch = 0,
    /// Writes staged in the writer's open transaction; zero when none is open.
    staged_writes: u32 = 0,
    view_closes: u64 = 0,
    open_views: usize = 0,
    max_open_views: usize = 0,
    /// Threaded-driver pacing; see `mayStep`.
    writer_share: f64 = 0,
    pacing_slack: u32 = 0,
    writer_steps: u64 = 0,
    reader_steps: u64 = 0,
    writer_done: bool = false,
    readers_left: usize = 0,

    /// Keeps each side's share of all steps taken within `pacing_slack` steps of the
    /// scripted ratio, so that a run cannot degenerate into all writes followed by all
    /// reads. Within that slack the operating system decides the order. One of the two
    /// gates is always open: if the writer is ahead of its share, the readers are behind
    /// theirs.
    fn mayStep(self: *const Shared, comptime writing: bool) bool {
        const total: f64 = @floatFromInt(self.writer_steps + self.reader_steps);
        const slack: f64 = @floatFromInt(self.pacing_slack);
        if (writing) {
            if (self.readers_left == 0) return true;
            return @as(f64, @floatFromInt(self.writer_steps)) <= self.writer_share * total + slack;
        }
        if (self.writer_done) return true;
        return @as(f64, @floatFromInt(self.reader_steps)) <= (1 - self.writer_share) * total + slack;
    }

    fn recordEpoch(self: *Shared) !void {
        const file = self.store.journal_file orelse return;
        if (self.lengths.items.len != self.store.epoch) return error.UnjournaledEpoch;
        try self.lengths.append(self.allocator, try file.getEndPos());
    }
};

const ModelObject = struct {
    id: smos.ObjectId,
    deprecated: bool = false,
    renames: u32 = 0,
    pending: bool = false,
};

const ModelEdge = struct {
    id: smos.EdgeId,
    pending: bool = false,
};

const WriterStage = enum { idle, pair_left, ops, pair_right, finish, done };

/// The seeded writer. Its choices depend only on its own generator and model, so both
/// drivers stage the same journal.
const Writer = struct {
    allocator: std.mem.Allocator,
    protocol: *const Protocol,
    prng: std.Random.DefaultPrng,
    provenance: smos.ProvenanceId = 0,
    objects: std.ArrayListUnmanaged(ModelObject) = .empty,
    edges: std.ArrayListUnmanaged(ModelEdge) = .empty,
    saved_objects: std.ArrayListUnmanaged(ModelObject) = .empty,
    saved_edges: std.ArrayListUnmanaged(ModelEdge) = .empty,
    tx: ?smos.Transaction = null,
    stage: WriterStage = .idle,
    attempts: u32 = 0,
    ops_left: u32 = 0,
    /// The is-a edge (source, target) of an object staged by the previous step.
    pending_link: ?[2]smos.ObjectId = null,
    roll_back: bool = false,
    commits: u32 = 0,
    rollbacks: u32 = 0,
    commits_since_compaction: u32 = 0,
    compaction_steps: u32 = 0,
    swaps: u32 = 0,

    fn init(allocator: std.mem.Allocator, protocol: *const Protocol, seed: u64) Writer {
        return .{
            .allocator = allocator,
            .protocol = protocol,
            .prng = std.Random.DefaultPrng.init(seed *% 0x9E3779B97F4A7C15 +% 0x5EED),
        };
    }

    fn deinit(self: *Writer) void {
        self.objects.deinit(self.allocator);
        self.edges.deinit(self.allocator);
        self.saved_objects.deinit(self.allocator);
        self.saved_edges.deinit(self.allocator);
    }

    fn finished(self: *const Writer) bool {
        return self.stage == .done;
    }

    fn rng(self: *Writer) std.Random {
        return self.prng.random();
    }

    fn name(buffer: []u8, object: ModelObject) ![]const u8 {
        if (object.renames == 0) return std.fmt.bufPrint(buffer, "iso object {d}", .{object.id});
        return std.fmt.bufPrint(buffer, "iso object {d} r{d}", .{ object.id, object.renames });
    }

    fn setValue(self: *Writer, store: *smos.KernelStore, tx: smos.Transaction, object: smos.ObjectId, key: u8, exception: bool) !void {
        var buffer: [24]u8 = undefined;
        const random = self.rng();
        const value = switch (key) {
            0 => self.protocol.colours[random.uintLessThan(usize, self.protocol.colours.len)],
            1 => try std.fmt.bufPrint(&buffer, "{d}", .{1 + random.uintLessThan(u32, 100)}),
            tags_key => self.protocol.tags[random.uintLessThan(usize, self.protocol.tags.len)],
            else => unreachable,
        };
        try store.setRegisteredProperty(tx, object, read_keys[key], value, confidence(random), .{
            .provenance = self.provenance,
            .exception_reason = if (exception) "isolation exception" else null,
        });
    }

    fn link(self: *Writer, store: *smos.KernelStore, tx: smos.Transaction, source: smos.ObjectId, target: smos.ObjectId, relation: u32, pending: bool) !void {
        const id = try store.linkWithProvenance(tx, source, target, relation, 1, confidence(self.rng()), self.provenance);
        try self.edges.append(self.allocator, .{ .id = id, .pending = pending });
    }

    fn putObject(self: *Writer, store: *smos.KernelStore, tx: smos.Transaction, object: ModelObject) !void {
        var buffer: [48]u8 = undefined;
        _ = try store.putObjectWithOptions(tx, object.id, try name(&buffer, object), "Isolation evaluation object", confidence(self.rng()), .{
            .status = if (object.deprecated) .deprecated else .active,
            .provenance = self.provenance,
        });
    }

    fn pickObject(self: *Writer) ?*ModelObject {
        var count: usize = 0;
        for (self.objects.items) |object| count += @intFromBool(!object.pending);
        if (count == 0) return null;
        var skip = self.rng().uintLessThan(usize, count);
        for (self.objects.items) |*object| {
            if (object.pending) continue;
            if (skip == 0) return object;
            skip -= 1;
        }
        unreachable;
    }

    fn pickPair(self: *Writer) ?[2]smos.ObjectId {
        const first = (self.pickObject() orelse return null).id;
        for (0..64) |_| {
            const second = (self.pickObject() orelse return null).id;
            if (second != first) return .{ first, second };
        }
        return null;
    }

    fn pickEdge(self: *Writer) ?usize {
        var count: usize = 0;
        for (self.edges.items) |edge| count += @intFromBool(!edge.pending);
        if (count == 0) return null;
        var skip = self.rng().uintLessThan(usize, count);
        for (self.edges.items, 0..) |edge, index| {
            if (edge.pending) continue;
            if (skip == 0) return index;
            skip -= 1;
        }
        unreachable;
    }

    fn pickOp(self: *Writer) Op {
        var total: u32 = 0;
        inline for (std.meta.fields(OpWeights)) |field| total += @field(self.protocol.op_weights, field.name);
        var draw = self.rng().uintLessThan(u32, total);
        inline for (std.meta.fields(OpWeights)) |field| {
            const weight = @field(self.protocol.op_weights, field.name);
            if (draw < weight) return @field(Op, field.name);
            draw -= weight;
        }
        unreachable;
    }

    /// Transaction 1 holds the provenance record and the keys; transaction 2 the
    /// sentinels and the fixture taxonomy.
    fn fixture(self: *Writer, shared: *Shared) !void {
        const store = shared.store;
        const random = self.rng();
        var tx = try store.begin();
        self.provenance = try store.registerProvenance(tx, "evaluation:isolation", "synthetic objects, edges and values written by the isolation writer");
        try store.registerKey(tx, .{ .key = "colour", .value_type = .text, .cardinality = .single, .inherited = true });
        try store.registerKey(tx, .{ .key = "size", .value_type = .number, .cardinality = .single, .inherited = true });
        try store.registerKey(tx, .{ .key = "tags", .value_type = .text, .cardinality = .multi, .inherited = true });
        try store.registerKey(tx, .{ .key = "pair", .value_type = .number, .cardinality = .single, .inherited = false });
        _ = try store.commit(tx);
        shared.last_commit_epoch = store.epoch;
        try shared.recordEpoch();

        tx = try store.begin();
        for ([_][]const u8{ "iso pair left", "iso pair right" }, [_]smos.ObjectId{ left_sentinel, right_sentinel }) |label, expected| {
            const id = try store.putObjectWithOptions(tx, 0, label, "Isolation pair sentinel", 1, .{ .provenance = self.provenance });
            if (id != expected) return error.UnexpectedSentinel;
            try store.setRegisteredProperty(tx, id, "pair", "0", 1, .{ .provenance = self.provenance });
        }
        for (0..self.protocol.fixture_objects) |index| {
            const object: ModelObject = .{ .id = store.next_object };
            try self.putObject(store, tx, object);
            try self.objects.append(self.allocator, object);
            if (index == 0) continue;
            const parents = random.intRangeAtMost(u32, 1, @min(self.protocol.fixture_parents_max, @as(u32, @intCast(index))));
            var chosen: [8]usize = undefined;
            var count: usize = 0;
            while (count < @min(parents, chosen.len)) {
                const parent = random.uintLessThan(usize, index);
                if (std.mem.indexOfScalar(usize, chosen[0..count], parent) != null) continue;
                chosen[count] = parent;
                count += 1;
                try self.link(store, tx, object.id, self.objects.items[parent].id, smos.REL_IS_A, false);
            }
        }
        for (0..self.protocol.fixture_part_of_edges) |_| {
            const pair = self.pickPair() orelse return error.FixtureTooSmall;
            try self.link(store, tx, pair[0], pair[1], smos.REL_PART_OF, false);
        }
        for (0..self.protocol.fixture_values) |_| {
            const object = (self.pickObject() orelse return error.FixtureTooSmall).id;
            try self.setValue(store, tx, object, @intCast(random.uintLessThan(u8, 3)), false);
        }
        _ = try store.commit(tx);
        shared.last_commit_epoch = store.epoch;
        try shared.recordEpoch();
    }

    fn setPair(self: *Writer, store: *smos.KernelStore, tx: smos.Transaction, object: smos.ObjectId) !void {
        var buffer: [24]u8 = undefined;
        const value = try std.fmt.bufPrint(&buffer, "{d}", .{self.attempts});
        try store.setRegisteredProperty(tx, object, "pair", value, 1, .{ .provenance = self.provenance });
    }

    fn stageOp(self: *Writer, store: *smos.KernelStore, tx: smos.Transaction) !void {
        const random = self.rng();
        switch (self.pickOp()) {
            .new_object => {
                const parent = (self.pickObject() orelse return error.FixtureTooSmall).id;
                const object: ModelObject = .{ .id = store.next_object, .pending = true };
                try self.putObject(store, tx, object);
                try self.objects.append(self.allocator, object);
                // The next step stages the is-a edge, so readers can run between the two writes.
                self.pending_link = .{ object.id, parent };
            },
            .rename => {
                const object = self.pickObject() orelse return error.FixtureTooSmall;
                object.renames += 1;
                try self.putObject(store, tx, object.*);
            },
            .deprecate_toggle => {
                const object = self.pickObject() orelse return error.FixtureTooSmall;
                object.deprecated = !object.deprecated;
                try self.putObject(store, tx, object.*);
            },
            .set_value => try self.setValue(store, tx, (self.pickObject() orelse return error.FixtureTooSmall).id, @intCast(random.uintLessThan(u8, 2)), false),
            .exception => try self.setValue(store, tx, (self.pickObject() orelse return error.FixtureTooSmall).id, 0, true),
            .add_tag => try self.setValue(store, tx, (self.pickObject() orelse return error.FixtureTooSmall).id, tags_key, false),
            .link_is_a => {
                const pair = self.pickPair() orelse return error.FixtureTooSmall;
                // Later objects point to earlier ones, so no is-a cycle can form.
                try self.link(store, tx, @max(pair[0], pair[1]), @min(pair[0], pair[1]), smos.REL_IS_A, true);
            },
            .link_part_of => {
                const pair = self.pickPair() orelse return error.FixtureTooSmall;
                try self.link(store, tx, pair[0], pair[1], smos.REL_PART_OF, true);
            },
            .unlink => {
                const index = self.pickEdge() orelse
                    return self.setValue(store, tx, (self.pickObject() orelse return error.FixtureTooSmall).id, 0, false);
                try store.unlinkWithProvenance(tx, self.edges.items[index].id, self.provenance);
                _ = self.edges.orderedRemove(index);
            },
        }
    }

    /// Makes one Kernel call (or none, when the writer has finished).
    fn step(self: *Writer, shared: *Shared) !void {
        const store = shared.store;
        switch (self.stage) {
            .idle => {
                if (self.commits_since_compaction >= self.protocol.compact_every) {
                    self.commits_since_compaction = 0;
                    self.compaction_steps += 1;
                    if (try store.compactStep(self.protocol.compaction) != null) {
                        self.swaps += 1;
                        shared.last_swap_epoch = store.epoch;
                        try shared.recordEpoch();
                    }
                    return;
                }
                if (self.attempts == self.protocol.transactions) {
                    self.stage = .done;
                    return;
                }
                self.attempts += 1;
                self.saved_objects.clearRetainingCapacity();
                try self.saved_objects.appendSlice(self.allocator, self.objects.items);
                self.saved_edges.clearRetainingCapacity();
                try self.saved_edges.appendSlice(self.allocator, self.edges.items);
                const random = self.rng();
                self.roll_back = random.float(f64) < self.protocol.rollback_rate;
                self.ops_left = random.intRangeAtMost(u32, self.protocol.ops_min, self.protocol.ops_max);
                self.tx = try store.begin();
                self.stage = .pair_left;
            },
            .pair_left => {
                try self.setPair(store, self.tx.?, left_sentinel);
                shared.staged_writes += 1;
                self.stage = .ops;
            },
            .ops => {
                if (self.pending_link) |edge| {
                    self.pending_link = null;
                    try self.link(store, self.tx.?, edge[0], edge[1], smos.REL_IS_A, true);
                } else {
                    try self.stageOp(store, self.tx.?);
                }
                shared.staged_writes += 1;
                if (self.pending_link == null) {
                    self.ops_left -= 1;
                    if (self.ops_left == 0) self.stage = .pair_right;
                }
            },
            .pair_right => {
                try self.setPair(store, self.tx.?, right_sentinel);
                shared.staged_writes += 1;
                self.stage = .finish;
            },
            .finish => {
                const tx = self.tx.?;
                self.tx = null;
                self.stage = .idle;
                shared.staged_writes = 0;
                if (self.roll_back) {
                    try store.rollback(tx);
                    self.rollbacks += 1;
                    self.objects.clearRetainingCapacity();
                    try self.objects.appendSlice(self.allocator, self.saved_objects.items);
                    self.edges.clearRetainingCapacity();
                    try self.edges.appendSlice(self.allocator, self.saved_edges.items);
                } else {
                    _ = try store.commit(tx);
                    shared.last_commit_epoch = store.epoch;
                    self.commits += 1;
                    self.commits_since_compaction += 1;
                    for (self.objects.items) |*object| object.pending = false;
                    for (self.edges.items) |*edge| edge.pending = false;
                    try shared.recordEpoch();
                }
            },
            .done => {},
        }
    }
};

const ReadKind = enum {
    get_object,
    get_property,
    neighbors_row,
    neighbors_relation,
    resolve_inheritance,
    compare_inherited,
    lookup_by_name,
    traverse,
    shared_ancestors,
};

const ReadSpec = struct {
    kind: ReadKind,
    a: smos.ObjectId = 0,
    b: smos.ObjectId = 0,
    key: u8 = 0,
    direction: smos.Direction = .outgoing,
    relation: u32 = smos.REL_IS_A,
    name: []const u8 = "",
};

fn drawSpec(random: std.Random, store: *const smos.KernelStore, out: std.mem.Allocator) !ReadSpec {
    // One past the next identifier, so some reads name objects that do not exist yet.
    const bound = store.next_object + 1;
    var spec: ReadSpec = .{
        .kind = random.enumValue(ReadKind),
        .a = 1 + random.uintLessThan(u64, bound),
        .b = 1 + random.uintLessThan(u64, bound),
        .key = random.uintLessThan(u8, read_keys.len),
        .direction = if (random.boolean()) .outgoing else .incoming,
        .relation = if (random.boolean()) smos.REL_IS_A else smos.REL_PART_OF,
    };
    const variant = random.uintLessThan(u8, 3);
    const rename = 1 + random.uintLessThan(u32, 3);
    if (spec.kind == .lookup_by_name) spec.name = switch (variant) {
        0 => try std.fmt.allocPrint(out, "iso object {d}", .{spec.a}),
        1 => try std.fmt.allocPrint(out, "iso object {d} r{d}", .{ spec.a, rename }),
        else => try std.fmt.allocPrint(out, "ISO OBJECT {d}", .{spec.a}),
    };
    return spec;
}

const InheritanceContent = struct {
    status: smos.InheritanceStatus,
    values: []const smos.InheritedValue,
    shadowed: []const smos.InheritedValue,

    fn of(result: smos.InheritanceResult) InheritanceContent {
        return .{ .status = result.status, .values = result.values.items, .shadowed = result.shadowed.items };
    }
};

const ComparisonEntryContent = struct {
    key: []const u8,
    category: smos.ComparisonCategory,
    left: ?InheritanceContent,
    right: ?InheritanceContent,
};

const Outcome = struct {
    output: []const u8,
    /// The value of a get_property read, used for the pair check.
    value: ?[]const u8 = null,
    unexpected: bool = false,
};

fn json(out: std.mem.Allocator, value: anytype) ![]const u8 {
    return std.json.Stringify.valueAlloc(out, value, .{});
}

fn cardinalityOf(key: u8) smos.Cardinality {
    return if (key == tags_key) .multi else .single;
}

fn content(store: *smos.KernelStore, view: smos.View, spec: ReadSpec, protocol: *const Protocol, out: std.mem.Allocator) !Outcome {
    const gpa = store.allocator;
    switch (spec.kind) {
        .get_object => return .{ .output = try json(out, try store.getObject(view, spec.a)) },
        .get_property => {
            const property = try store.getProperty(view, spec.a, read_keys[spec.key]);
            return .{
                .output = try json(out, property),
                .value = if (property) |found| try out.dupe(u8, found.value) else null,
            };
        },
        .neighbors_row, .neighbors_relation => {
            const relation: ?u32 = if (spec.kind == .neighbors_relation) spec.relation else null;
            var edges = try store.neighborsDirected(view, spec.a, relation, spec.direction);
            defer edges.deinit(gpa);
            return .{ .output = try json(out, edges.items) };
        },
        .resolve_inheritance => {
            var result = try store.resolveInheritance(view, spec.a, read_keys[spec.key], cardinalityOf(spec.key));
            defer if (result) |*found| found.deinit(gpa);
            return .{ .output = try json(out, if (result) |found| InheritanceContent.of(found) else null) };
        },
        .compare_inherited => {
            var comparison = try store.compareInherited(view, spec.a, spec.b);
            defer comparison.deinit(gpa);
            const entries = try out.alloc(ComparisonEntryContent, comparison.entries.items.len);
            for (entries, comparison.entries.items) |*target, entry| target.* = .{
                .key = entry.key,
                .category = entry.category,
                .left = if (entry.left) |found| InheritanceContent.of(found) else null,
                .right = if (entry.right) |found| InheritanceContent.of(found) else null,
            };
            return .{ .output = try json(out, .{
                .epoch = comparison.epoch,
                .left = comparison.left,
                .right = comparison.right,
                .entries = entries,
            }) };
        },
        .lookup_by_name => {
            var matches = try store.lookupByNameScored(view, spec.name, .{});
            defer matches.deinit(gpa);
            return .{ .output = try json(out, matches.items) };
        },
        .traverse => {
            var result = try store.traverse(view, spec.a, &[_]u32{ smos.REL_IS_A, smos.REL_PART_OF }, protocol.traverse_depth, protocol.traverse_breadth);
            defer result.deinit(gpa);
            return .{ .output = try json(out, .{
                .nodes = result.nodes.items,
                .status = result.status,
                .budget_exhaustion = result.budget_exhaustion,
            }) };
        },
        .shared_ancestors => {
            var shared = try store.sharedAncestors(view, spec.a, spec.b);
            defer shared.deinit(gpa);
            return .{ .output = try json(out, shared.items) };
        },
    }
}

/// Errors that a correctly held view never produces in this workload.
fn isUnexpected(err: anyerror) bool {
    return err == error.InvalidView or err == error.ClosedView or err == error.BudgetExhausted or
        err == error.TimeBudgetExhausted or err == error.RecoveryRequired;
}

/// A read's canonical JSON output, or its error name.
fn perform(store: *smos.KernelStore, view: smos.View, spec: ReadSpec, protocol: *const Protocol, out: std.mem.Allocator) error{OutOfMemory}!Outcome {
    if (content(store, view, spec, protocol, out)) |outcome| {
        return outcome;
    } else |err| {
        const any: anyerror = err;
        if (any == error.OutOfMemory) return error.OutOfMemory;
        return .{
            .output = try std.fmt.allocPrint(out, "{{\"error\":\"{s}\"}}", .{@errorName(err)}),
            .unexpected = isUnexpected(err),
        };
    }
}

const ReadRecord = struct {
    spec: ReadSpec,
    outcome: Outcome,
    /// The epoch of the view the read went through.
    read_epoch: smos.Epoch,
    store_epoch: smos.Epoch,
    /// The writer had staged at least one write that was not yet committed or rolled back.
    pending: bool,
    /// A commit (not a segment swap) happened after the session's view was opened.
    after_commit: bool,
    after_swap: bool,
    after_close: bool,
};

const Session = struct {
    epoch: smos.Epoch,
    closes_at_open: u64,
    reads: std.ArrayListUnmanaged(ReadRecord) = .empty,
};

const ReaderStage = enum { idle, pair_left, reads, pair_right, close, done };

const Reader = struct {
    arena: std.heap.ArenaAllocator,
    protocol: *const Protocol,
    prng: std.Random.DefaultPrng,
    /// The control: each read goes through a fresh view at the current epoch.
    bypass: bool,
    stage: ReaderStage = .idle,
    view: ?smos.View = null,
    reads_left: u32 = 0,
    sessions: std.ArrayListUnmanaged(Session) = .empty,

    fn finished(self: *const Reader) bool {
        return self.stage == .done;
    }

    fn read(self: *Reader, shared: *Shared, spec: ReadSpec) !void {
        const store = shared.store;
        const out = self.arena.allocator();
        const session = &self.sessions.items[self.sessions.items.len - 1];
        var outcome: Outcome = undefined;
        var read_epoch: smos.Epoch = undefined;
        if (self.view) |view| {
            outcome = try perform(store, view, spec, self.protocol, out);
            read_epoch = view.epoch;
        } else {
            var fresh = try store.openViewWithOptions(viewOptions(self.protocol));
            read_epoch = fresh.epoch;
            outcome = perform(store, fresh, spec, self.protocol, out) catch |err| {
                store.closeView(&fresh) catch {};
                return err;
            };
            try store.closeView(&fresh);
        }
        try session.reads.append(out, .{
            .spec = spec,
            .outcome = outcome,
            .read_epoch = read_epoch,
            .store_epoch = store.epoch,
            .pending = shared.staged_writes > 0,
            .after_commit = shared.last_commit_epoch > session.epoch,
            .after_swap = shared.last_swap_epoch > session.epoch,
            .after_close = shared.view_closes > session.closes_at_open,
        });
    }

    /// Makes one Kernel call (or none, when the reader has finished).
    fn step(self: *Reader, shared: *Shared) !void {
        const store = shared.store;
        switch (self.stage) {
            .idle => {
                if (self.sessions.items.len == self.protocol.sessions_per_reader) {
                    self.stage = .done;
                    return;
                }
                if (!self.bypass) {
                    self.view = try store.openViewWithOptions(viewOptions(self.protocol));
                    shared.open_views += 1;
                    shared.max_open_views = @max(shared.max_open_views, shared.open_views);
                }
                try self.sessions.append(self.arena.allocator(), .{ .epoch = store.epoch, .closes_at_open = shared.view_closes });
                self.stage = .pair_left;
            },
            .pair_left => {
                try self.read(shared, .{ .kind = .get_property, .a = left_sentinel, .key = pair_key });
                self.reads_left = self.protocol.reads_per_session;
                self.stage = if (self.reads_left == 0) .pair_right else .reads;
            },
            .reads => {
                try self.read(shared, try drawSpec(self.prng.random(), store, self.arena.allocator()));
                self.reads_left -= 1;
                if (self.reads_left == 0) self.stage = .pair_right;
            },
            .pair_right => {
                try self.read(shared, .{ .kind = .get_property, .a = right_sentinel, .key = pair_key });
                self.stage = .close;
            },
            .close => {
                if (self.view) |*view| {
                    try store.closeView(view);
                    self.view = null;
                    shared.open_views -= 1;
                    shared.view_closes += 1;
                }
                self.stage = .idle;
            },
            .done => {},
        }
    }
};

fn ActorLoop(comptime Actor: type) type {
    const writing = Actor == Writer;
    return struct {
        fn run(shared: *Shared, actor: *Actor) void {
            while (!shared.started.load(.acquire)) std.atomic.spinLoopHint();
            while (true) {
                shared.mutex.lock();
                const more = blk: {
                    if (shared.failure != null) break :blk false;
                    if (!shared.mayStep(writing)) break :blk true;
                    actor.step(shared) catch |err| {
                        shared.failure = err;
                        break :blk false;
                    };
                    if (writing) shared.writer_steps += 1 else shared.reader_steps += 1;
                    if (actor.finished()) {
                        if (writing) shared.writer_done = true else shared.readers_left -= 1;
                        break :blk false;
                    }
                    break :blk true;
                };
                shared.mutex.unlock();
                if (!more) return;
                std.Thread.yield() catch {};
            }
        }
    };
}

const Driver = enum { scripted, threaded };

fn drive(shared: *Shared, writer: *Writer, readers: []Reader, driver: Driver, seed: u64, protocol: *const Protocol) !void {
    switch (driver) {
        .scripted => {
            var prng = std.Random.DefaultPrng.init(protocol.scheduler_seed +% seed);
            const random = prng.random();
            var active: [max_readers]usize = undefined;
            while (true) {
                var count: usize = 0;
                for (readers, 0..) |reader, index| {
                    if (reader.finished()) continue;
                    active[count] = index;
                    count += 1;
                }
                const writing = !writer.finished();
                if (!writing and count == 0) return;
                if (writing and (count == 0 or random.float(f64) < protocol.writer_share)) {
                    try writer.step(shared);
                } else {
                    try readers[active[random.uintLessThan(usize, count)]].step(shared);
                }
            }
        },
        .threaded => {
            shared.writer_share = protocol.writer_share;
            shared.pacing_slack = protocol.pacing_slack;
            shared.readers_left = readers.len;
            var threads: [max_readers + 1]std.Thread = undefined;
            var spawned: usize = 0;
            // The actors wait for `started` before touching shared state, so a spawn
            // failure recorded here stops every actor that did start at its first step.
            spawnActors(shared, writer, readers, &threads, &spawned) catch |err| {
                shared.failure = err;
            };
            shared.started.store(true, .release);
            for (threads[0..spawned]) |thread| thread.join();
            if (shared.failure) |err| return err;
        },
    }
}

fn spawnActors(shared: *Shared, writer: *Writer, readers: []Reader, threads: []std.Thread, spawned: *usize) !void {
    threads[0] = try std.Thread.spawn(.{}, ActorLoop(Writer).run, .{ shared, writer });
    spawned.* = 1;
    for (readers) |*reader| {
        threads[spawned.*] = try std.Thread.spawn(.{}, ActorLoop(Reader).run, .{ shared, reader });
        spawned.* += 1;
    }
}

const Coverage = struct {
    reads_after_later_commit: usize = 0,
    reads_after_later_swap: usize = 0,
    reads_during_pending: usize = 0,
    reads_after_other_close: usize = 0,
    sessions_spanning_commit: usize = 0,
};

const Example = struct {
    reader: usize,
    session: usize,
    position: usize,
    kind: ReadKind,
    session_epoch: smos.Epoch,
    read_epoch: smos.Epoch,
    store_epoch: smos.Epoch,
    reference: []const u8,
    observed: []const u8,
};

const RunSummary = struct {
    driver: Driver,
    control: bool,
    attempts: u32,
    commits: u32,
    rollbacks: u32,
    compaction_steps: u32,
    swaps: u32,
    final_epoch: smos.Epoch,
    journal_bytes: usize,
    journal_sha256: []const u8,
    sessions: usize,
    reads: usize,
    error_reads: usize,
    unexpected_errors: usize,
    max_open_views: usize,
    distinct_reference_epochs: usize,
    reference_epoch_errors: usize,
    /// Reads that differ from the reference at their session's epoch.
    mismatches: usize,
    torn_sessions: usize,
    /// Control only: reads that differ from the reference at the epoch they were made.
    read_epoch_mismatches: usize,
    coverage: Coverage,
    coverage_met: bool,
    /// Isolation runs: the pass criterion. Control runs: anomalies detected.
    passed: bool,
    elapsed_ns: u64,
    reference_ns: u64,
    examples: []const Example,
};

const Context = struct {
    allocator: std.mem.Allocator,
    dir: std.fs.Dir,
    protocol: *const Protocol,
};

fn clip(text: std.mem.Allocator, value: []const u8) ![]const u8 {
    return text.dupe(u8, value[0..@min(value.len, max_example_text)]);
}

fn sha256(bytes: []const u8) [64]u8 {
    var digest: [32]u8 = undefined;
    std.crypto.hash.sha2.Sha256.hash(bytes, &digest, .{});
    return std.fmt.bytesToHex(digest, .lower);
}

fn readerSeed(seed: u64, index: usize) u64 {
    return seed *% 0xD1B54A32D192ED03 +% index +% 1;
}

fn executeRun(context: Context, text: std.mem.Allocator, seed: u64, driver: Driver, control: bool) !RunSummary {
    const allocator = context.allocator;
    const protocol = context.protocol;
    context.dir.deleteFile(journal_name) catch |err| switch (err) {
        error.FileNotFound => {},
        else => return err,
    };
    defer context.dir.deleteFile(journal_name) catch {};

    var store = try smos.KernelStore.openDurable(allocator, context.dir, journal_name);
    var store_open = true;
    defer if (store_open) store.deinit();
    var shared: Shared = .{ .allocator = allocator, .store = &store };
    defer shared.lengths.deinit(allocator);
    try shared.lengths.append(allocator, 0);
    var writer = Writer.init(allocator, protocol, seed);
    defer writer.deinit();
    try writer.fixture(&shared);

    const readers = try allocator.alloc(Reader, protocol.readers);
    defer allocator.free(readers);
    for (readers, 0..) |*reader, index| reader.* = .{
        .arena = std.heap.ArenaAllocator.init(allocator),
        .protocol = protocol,
        .prng = std.Random.DefaultPrng.init(readerSeed(seed, index)),
        .bypass = control,
    };
    defer for (readers) |*reader| reader.arena.deinit();

    var timer = try std.time.Timer.start();
    try drive(&shared, &writer, readers, driver, seed, protocol);
    const elapsed_ns = timer.read();
    // A truncated run must not reach the verdict.
    if (!writer.finished() or writer.attempts != protocol.transactions) return error.WriterIncomplete;
    for (readers) |reader| {
        if (!reader.finished() or reader.sessions.items.len != protocol.sessions_per_reader) return error.ReaderIncomplete;
        for (reader.sessions.items) |session|
            if (session.reads.items.len != protocol.reads_per_session + 2) return error.SessionIncomplete;
    }
    const final_epoch = store.epoch;
    store.deinit();
    store_open = false;

    const journal = try context.dir.readFileAlloc(allocator, journal_name, std.math.maxInt(usize));
    defer allocator.free(journal);
    if (shared.lengths.items.len != final_epoch + 1 or journal.len != shared.lengths.items[final_epoch])
        return error.JournalLengthMismatch;

    var summary: RunSummary = .{
        .driver = driver,
        .control = control,
        .attempts = writer.attempts,
        .commits = writer.commits,
        .rollbacks = writer.rollbacks,
        .compaction_steps = writer.compaction_steps,
        .swaps = writer.swaps,
        .final_epoch = final_epoch,
        .journal_bytes = journal.len,
        .journal_sha256 = try text.dupe(u8, &sha256(journal)),
        .sessions = 0,
        .reads = 0,
        .error_reads = 0,
        .unexpected_errors = 0,
        .max_open_views = shared.max_open_views,
        .distinct_reference_epochs = 0,
        .reference_epoch_errors = 0,
        .mismatches = 0,
        .torn_sessions = 0,
        .read_epoch_mismatches = 0,
        .coverage = .{},
        .coverage_met = false,
        .passed = false,
        .elapsed_ns = elapsed_ns,
        .reference_ns = 0,
        .examples = &.{},
    };
    var examples: std.ArrayListUnmanaged(Example) = .empty;
    var epochs: std.AutoArrayHashMapUnmanaged(smos.Epoch, void) = .empty;
    defer epochs.deinit(allocator);
    for (readers) |reader| {
        for (reader.sessions.items) |session| {
            summary.sessions += 1;
            try epochs.put(allocator, session.epoch, {});
            const first = session.reads.items[0].outcome.value;
            const last = session.reads.items[session.reads.items.len - 1].outcome.value;
            if (first == null or last == null or !std.mem.eql(u8, first.?, last.?)) summary.torn_sessions += 1;
            if (session.reads.items[session.reads.items.len - 1].after_commit)
                summary.coverage.sessions_spanning_commit += 1;
            for (session.reads.items) |record| {
                summary.reads += 1;
                if (std.mem.startsWith(u8, record.outcome.output, "{\"error\"")) summary.error_reads += 1;
                if (record.outcome.unexpected) summary.unexpected_errors += 1;
                if (record.after_commit) summary.coverage.reads_after_later_commit += 1;
                if (record.after_swap) summary.coverage.reads_after_later_swap += 1;
                if (record.pending) summary.coverage.reads_during_pending += 1;
                if (record.after_close) summary.coverage.reads_after_other_close += 1;
                if (control) try epochs.put(allocator, record.read_epoch, {});
            }
        }
    }
    const ordered = epochs.keys();
    std.mem.sort(smos.Epoch, ordered, {}, std.sort.asc(smos.Epoch));
    summary.distinct_reference_epochs = ordered.len;

    // The reference: the Kernel's own single-threaded replay of each journal prefix.
    var reference_timer = try std.time.Timer.start();
    for (ordered) |epoch| {
        try context.dir.writeFile(.{ .sub_path = reference_name, .data = journal[0..shared.lengths.items[epoch]] });
        defer context.dir.deleteFile(reference_name) catch {};
        var reference = try smos.KernelStore.openDurable(allocator, context.dir, reference_name);
        defer reference.deinit();
        if (reference.epoch != epoch) {
            summary.reference_epoch_errors += 1;
            continue;
        }
        var scratch = std.heap.ArenaAllocator.init(allocator);
        defer scratch.deinit();
        for (readers, 0..) |reader, reader_index| {
            for (reader.sessions.items, 0..) |session, session_index| {
                if (session.epoch == epoch) {
                    var view = try reference.openViewWithOptions(viewOptions(protocol));
                    for (session.reads.items, 0..) |record, position| {
                        const expected = try perform(&reference, view, record.spec, protocol, scratch.allocator());
                        if (std.mem.eql(u8, expected.output, record.outcome.output)) continue;
                        summary.mismatches += 1;
                        if (examples.items.len < max_examples) try examples.append(text, .{
                            .reader = reader_index,
                            .session = session_index,
                            .position = position,
                            .kind = record.spec.kind,
                            .session_epoch = session.epoch,
                            .read_epoch = record.read_epoch,
                            .store_epoch = record.store_epoch,
                            .reference = try clip(text, expected.output),
                            .observed = try clip(text, record.outcome.output),
                        });
                    }
                    try reference.closeView(&view);
                }
                if (!control) continue;
                for (session.reads.items) |record| {
                    if (record.read_epoch != epoch) continue;
                    var fresh = try reference.openViewWithOptions(viewOptions(protocol));
                    const expected = try perform(&reference, fresh, record.spec, protocol, scratch.allocator());
                    try reference.closeView(&fresh);
                    if (!std.mem.eql(u8, expected.output, record.outcome.output)) summary.read_epoch_mismatches += 1;
                }
            }
        }
    }
    summary.reference_ns = reference_timer.read();
    summary.examples = examples.items;
    summary.coverage_met = summary.coverage.reads_after_later_commit >= protocol.min_reads_after_later_commit and
        summary.coverage.reads_after_later_swap >= protocol.min_reads_after_later_swap and
        summary.coverage.reads_during_pending >= protocol.min_reads_during_pending and
        summary.coverage.reads_after_other_close >= protocol.min_reads_after_other_close and
        summary.rollbacks >= 1 and summary.swaps >= 1 and summary.max_open_views >= 2;
    const sound = summary.reference_epoch_errors == 0 and summary.unexpected_errors == 0;
    summary.passed = if (control)
        sound and summary.mismatches >= 1 and summary.torn_sessions >= 1 and summary.read_epoch_mismatches == 0
    else
        sound and summary.mismatches == 0 and summary.torn_sessions == 0 and summary.coverage_met;
    return summary;
}

const SeedResult = struct {
    seed: u64,
    passed: bool,
    journals_identical: bool,
    runs: [4]RunSummary,
};

fn runSeed(context: Context, text: std.mem.Allocator, seed: u64) !SeedResult {
    var result: SeedResult = undefined;
    result.seed = seed;
    const plan = [_]struct { Driver, bool }{ .{ .scripted, false }, .{ .threaded, false }, .{ .scripted, true }, .{ .threaded, true } };
    for (plan, &result.runs) |entry, *run| run.* = try executeRun(context, text, seed, entry[0], entry[1]);
    result.passed = true;
    result.journals_identical = true;
    for (result.runs) |run| {
        result.passed = result.passed and run.passed;
        result.journals_identical = result.journals_identical and std.mem.eql(u8, run.journal_sha256, result.runs[0].journal_sha256);
    }
    return result;
}

/// The same use of a returned record on every latency path.
fn objectSink(object: smos.ObjectCore) usize {
    return object.name.len +% @as(usize, @truncate(object.creation_epoch)) +% @intFromEnum(object.status);
}

fn propertySink(property: smos.Property) usize {
    return property.value.len +% @as(usize, @truncate(property.creation_epoch));
}

/// Calls a primitive and releases its result, without canonical output.
fn touch(store: *smos.KernelStore, view: smos.View, spec: ReadSpec, protocol: *const Protocol) usize {
    const gpa = store.allocator;
    switch (spec.kind) {
        .get_object => return objectSink(store.getObject(view, spec.a) catch return 0),
        .get_property => return propertySink((store.getProperty(view, spec.a, read_keys[spec.key]) catch return 0) orelse return 0),
        .neighbors_row, .neighbors_relation => {
            const relation: ?u32 = if (spec.kind == .neighbors_relation) spec.relation else null;
            var edges = store.neighborsDirected(view, spec.a, relation, spec.direction) catch return 0;
            defer edges.deinit(gpa);
            return edges.items.len;
        },
        .resolve_inheritance => {
            var result = (store.resolveInheritance(view, spec.a, read_keys[spec.key], cardinalityOf(spec.key)) catch return 0) orelse return 0;
            defer result.deinit(gpa);
            return result.values.items.len;
        },
        .compare_inherited => {
            var comparison = store.compareInherited(view, spec.a, spec.b) catch return 0;
            defer comparison.deinit(gpa);
            return comparison.entries.items.len;
        },
        .lookup_by_name => {
            var matches = store.lookupByNameScored(view, spec.name, .{}) catch return 0;
            defer matches.deinit(gpa);
            return matches.items.len;
        },
        .traverse => {
            var result = store.traverse(view, spec.a, &[_]u32{ smos.REL_IS_A, smos.REL_PART_OF }, protocol.traverse_depth, protocol.traverse_breadth) catch return 0;
            defer result.deinit(gpa);
            return result.nodes.items.len;
        },
        .shared_ancestors => {
            var shared = store.sharedAncestors(view, spec.a, spec.b) catch return 0;
            defer shared.deinit(gpa);
            return shared.items.len;
        },
    }
}

/// Newest committed records straight from the Kernel's maps: no view validation,
/// budget accounting, or epoch filter.
fn directRead(store: *smos.KernelStore, spec: ReadSpec) usize {
    switch (spec.kind) {
        .get_object => {
            const versions = store.object_versions.get(spec.a) orelse return 0;
            if (versions.items.len == 0) return 0;
            return objectSink(versions.items[versions.items.len - 1]);
        },
        .get_property => {
            const properties = store.properties.get(spec.a) orelse return 0;
            var index = properties.items.len;
            while (index > 0) {
                index -= 1;
                const property = properties.items[index];
                if (std.mem.eql(u8, property.key, read_keys[spec.key])) return propertySink(property);
            }
            return 0;
        },
        else => unreachable,
    }
}

fn median(values: []f64) f64 {
    std.mem.sort(f64, values, {}, std.sort.asc(f64));
    const middle = values.len / 2;
    return if (values.len % 2 == 1) values[middle] else (values[middle - 1] + values[middle]) / 2;
}

const LatencyRow = struct {
    kind: ReadKind,
    reads: usize,
    current_view_ns: f64,
    pinned_view_ns: f64,
    direct_ns: ?f64,
};

const LatencyReport = struct {
    current_epoch: smos.Epoch,
    pinned_epoch: smos.Epoch,
    retained_row_versions: usize,
    segments: usize,
    reads: u32,
    repeats: u32,
    open_close_view_ns: f64,
    rows: []const LatencyRow,
};

fn nanosPer(elapsed: u64, count: usize) f64 {
    return @as(f64, @floatFromInt(elapsed)) / @as(f64, @floatFromInt(@max(count, 1)));
}

fn measureLatency(allocator: std.mem.Allocator, text: std.mem.Allocator, protocol: *const Protocol) !LatencyReport {
    var store = try smos.KernelStore.init(allocator);
    defer store.deinit();
    var shared: Shared = .{ .allocator = allocator, .store = &store };
    var writer = Writer.init(allocator, protocol, protocol.first_seed);
    defer writer.deinit();
    try writer.fixture(&shared);
    const unbounded: smos.ViewOptions = .{ .operation_budget = std.math.maxInt(u32) };
    var pinned = try store.openViewWithOptions(unbounded);
    while (!writer.finished()) try writer.step(&shared);
    const layout = store.layoutStats();

    var scratch = std.heap.ArenaAllocator.init(allocator);
    defer scratch.deinit();
    var prng = std.Random.DefaultPrng.init(protocol.first_seed ^ 0x1A7E);
    const kinds = std.meta.fields(ReadKind).len;
    var groups: [kinds]std.ArrayListUnmanaged(ReadSpec) = @splat(.empty);
    for (0..protocol.latency_reads) |_| {
        const spec = try drawSpec(prng.random(), &store, scratch.allocator());
        try groups[@intFromEnum(spec.kind)].append(scratch.allocator(), spec);
    }
    const samples = try scratch.allocator().alloc(f64, protocol.latency_repeats * (3 * kinds + 1));
    const current_samples = samples[0 .. kinds * protocol.latency_repeats];
    const pinned_samples = samples[kinds * protocol.latency_repeats .. 2 * kinds * protocol.latency_repeats];
    const direct_samples = samples[2 * kinds * protocol.latency_repeats .. 3 * kinds * protocol.latency_repeats];
    const open_samples = samples[3 * kinds * protocol.latency_repeats ..];
    var sink: usize = 0;
    var timer = try std.time.Timer.start();
    for (0..protocol.latency_repeats) |repeat| {
        var current = try store.openViewWithOptions(unbounded);
        for (groups, 0..) |group, kind| {
            const slot = kind * protocol.latency_repeats + repeat;
            timer.reset();
            for (group.items) |spec| sink +%= touch(&store, current, spec, protocol);
            current_samples[slot] = nanosPer(timer.read(), group.items.len);
            timer.reset();
            for (group.items) |spec| sink +%= touch(&store, pinned, spec, protocol);
            pinned_samples[slot] = nanosPer(timer.read(), group.items.len);
            const kind_value: ReadKind = @enumFromInt(kind);
            if (kind_value == .get_object or kind_value == .get_property) {
                timer.reset();
                for (group.items) |spec| sink +%= directRead(&store, spec);
                direct_samples[slot] = nanosPer(timer.read(), group.items.len);
            }
        }
        try store.closeView(&current);
        timer.reset();
        for (0..protocol.latency_reads) |_| {
            var view = try store.openViewWithOptions(unbounded);
            try store.closeView(&view);
        }
        open_samples[repeat] = nanosPer(timer.read(), protocol.latency_reads);
    }
    std.mem.doNotOptimizeAway(sink);
    const rows = try text.alloc(LatencyRow, kinds);
    for (rows, 0..) |*row, kind| {
        const start = kind * protocol.latency_repeats;
        const end = start + protocol.latency_repeats;
        const kind_value: ReadKind = @enumFromInt(kind);
        row.* = .{
            .kind = kind_value,
            .reads = groups[kind].items.len,
            .current_view_ns = median(current_samples[start..end]),
            .pinned_view_ns = median(pinned_samples[start..end]),
            .direct_ns = if (kind_value == .get_object or kind_value == .get_property) median(direct_samples[start..end]) else null,
        };
    }
    const report: LatencyReport = .{
        .current_epoch = store.epoch,
        .pinned_epoch = pinned.epoch,
        .retained_row_versions = layout.retained_row_versions,
        .segments = layout.segments,
        .reads = protocol.latency_reads,
        .repeats = protocol.latency_repeats,
        .open_close_view_ns = median(open_samples),
        .rows = rows,
    };
    try store.closeView(&pinned);
    return report;
}

pub fn main() !void {
    var gpa: std.heap.GeneralPurposeAllocator(.{}) = .init;
    defer std.debug.assert(gpa.deinit() == .ok);
    const allocator = gpa.allocator();
    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);
    if (args.len != 2) {
        std.debug.print("Usage: zig build evaluate-isolation -- <new-result.json>\n", .{});
        return error.InvalidArguments;
    }
    const parsed = try std.json.parseFromSlice(Protocol, allocator, protocol_bytes, .{});
    defer parsed.deinit();
    const protocol = &parsed.value;
    try protocol.validate();
    // Refuse to overwrite a report before doing any work.
    if (std.fs.path.dirname(args[1])) |directory| try std.fs.cwd().makePath(directory);
    const file = try std.fs.cwd().createFile(args[1], .{ .exclusive = true });
    defer file.close();

    var text_arena = std.heap.ArenaAllocator.init(allocator);
    defer text_arena.deinit();
    const text = text_arena.allocator();
    const work_path = try std.fmt.allocPrint(text, "{s}.work", .{args[1]});
    var work_dir = try std.fs.cwd().makeOpenPath(work_path, .{});
    defer {
        work_dir.close();
        std.fs.cwd().deleteTree(work_path) catch {};
    }
    const context: Context = .{ .allocator = allocator, .dir = work_dir, .protocol = protocol };

    var timer = try std.time.Timer.start();
    const results = try text.alloc(SeedResult, protocol.seeds);
    for (results, 0..) |*slot, index| {
        slot.* = try runSeed(context, text, protocol.first_seed + index);
        if (!slot.passed) std.debug.print("FAIL seed {d}\n", .{slot.seed});
    }
    const elapsed_ns = timer.read();
    const latency = try measureLatency(allocator, text, protocol);

    const Totals = struct {
        runs: usize = 0,
        passed: usize = 0,
        sessions: usize = 0,
        reads: usize = 0,
        error_reads: usize = 0,
        unexpected_errors: usize = 0,
        mismatches: usize = 0,
        torn_sessions: usize = 0,
        read_epoch_mismatches: usize = 0,
        reference_epoch_errors: usize = 0,
        reference_stores: usize = 0,
        commits: usize = 0,
        rollbacks: usize = 0,
        swaps: usize = 0,
        coverage: Coverage = .{},
        coverage_met: usize = 0,
        max_open_views: usize = 0,
    };
    var totals: [4]Totals = @splat(.{});
    var passed: usize = 0;
    var journals_identical: usize = 0;
    for (results) |result| {
        if (result.passed) passed += 1;
        if (result.journals_identical) journals_identical += 1;
        for (result.runs, &totals) |run, *total| {
            total.runs += 1;
            if (run.passed) total.passed += 1;
            total.sessions += run.sessions;
            total.reads += run.reads;
            total.error_reads += run.error_reads;
            total.unexpected_errors += run.unexpected_errors;
            total.mismatches += run.mismatches;
            total.torn_sessions += run.torn_sessions;
            total.read_epoch_mismatches += run.read_epoch_mismatches;
            total.reference_epoch_errors += run.reference_epoch_errors;
            total.reference_stores += run.distinct_reference_epochs;
            total.commits += run.commits;
            total.rollbacks += run.rollbacks;
            total.swaps += run.swaps;
            total.coverage.reads_after_later_commit += run.coverage.reads_after_later_commit;
            total.coverage.reads_after_later_swap += run.coverage.reads_after_later_swap;
            total.coverage.reads_during_pending += run.coverage.reads_during_pending;
            total.coverage.reads_after_other_close += run.coverage.reads_after_other_close;
            total.coverage.sessions_spanning_commit += run.coverage.sessions_spanning_commit;
            if (run.coverage_met) total.coverage_met += 1;
            total.max_open_views = @max(total.max_open_views, run.max_open_views);
        }
    }

    const protocol_hash = sha256(protocol_bytes);
    const kernel_hash = sha256(@embedFile("root.zig"));
    const runner_hash = sha256(@embedFile("isolation_eval.zig"));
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
        .logical_cpus = std.Thread.getCpuCount() catch 0,
        .configuration = "file-backed journal per run in a temporary directory; reference stores opened from journal prefixes and deleted after use",
        .scope = protocol.scope,
        .memory_state = protocol.memory_state,
        .workload = protocol.workload,
        .reads = protocol.reads,
        .reference_method = protocol.reference_method,
        .criterion = protocol.criterion,
        .controls = protocol.controls,
        .latency_definition = protocol.latency,
        .not_run = protocol.not_run,
        .first_seed = protocol.first_seed,
        .seeds = protocol.seeds,
        .seeds_passed = passed,
        .seeds_with_identical_journals_across_runs = journals_identical,
        .isolation_scripted = totals[0],
        .isolation_threaded = totals[1],
        .control_scripted = totals[2],
        .control_threaded = totals[3],
        .elapsed_ns = elapsed_ns,
        .timing_note = "Covers every run and its reference replays; a single-run diagnostic, not a performance comparison.",
        .latency = latency,
        .results = results,
    }, .{ .whitespace = .indent_2 });
    defer allocator.free(report);
    try file.writeAll(report);
    try file.writeAll("\n");
    try file.sync();
    std.debug.print(
        "View isolation evaluation: {d}/{d} seeds passed; journals identical across runs in {d}\n" ++
            "Isolation scripted: {d}/{d} runs, {d} reads, {d} mismatches, {d} torn sessions\n" ++
            "Isolation threaded: {d}/{d} runs, {d} reads, {d} mismatches, {d} torn sessions\n" ++
            "Control scripted: {d}/{d} detected, {d} mismatches, {d} torn sessions, {d} read-epoch mismatches\n" ++
            "Control threaded: {d}/{d} detected, {d} mismatches, {d} torn sessions, {d} read-epoch mismatches\nReport: {s}\n",
        .{
            passed,                  results.len,                     journals_identical,
            totals[0].passed,        totals[0].runs,                  totals[0].reads,
            totals[0].mismatches,    totals[0].torn_sessions,         totals[1].passed,
            totals[1].runs,          totals[1].reads,                 totals[1].mismatches,
            totals[1].torn_sessions, totals[2].passed,                totals[2].runs,
            totals[2].mismatches,    totals[2].torn_sessions,         totals[2].read_epoch_mismatches,
            totals[3].passed,        totals[3].runs,                  totals[3].mismatches,
            totals[3].torn_sessions, totals[3].read_epoch_mismatches, args[1],
        },
    );
    if (passed != results.len) return error.EvaluationFailed;
}

fn testProtocol() !std.json.Parsed(Protocol) {
    const parsed = try std.json.parseFromSlice(Protocol, std.testing.allocator, protocol_bytes, .{});
    errdefer parsed.deinit();
    try parsed.value.validate();
    return parsed;
}

test "a small run reads every view's epoch exactly, and the bypass control detects anomalies" {
    const allocator = std.testing.allocator;
    const parsed = try testProtocol();
    defer parsed.deinit();
    var protocol = parsed.value;
    protocol.transactions = 24;
    protocol.readers = 2;
    protocol.sessions_per_reader = 6;
    protocol.reads_per_session = 5;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena = std.heap.ArenaAllocator.init(allocator);
    defer arena.deinit();
    const context: Context = .{ .allocator = allocator, .dir = tmp.dir, .protocol = &protocol };

    const scripted = try executeRun(context, arena.allocator(), 3, .scripted, false);
    try std.testing.expectEqual(@as(usize, 0), scripted.mismatches);
    try std.testing.expectEqual(@as(usize, 0), scripted.torn_sessions);
    try std.testing.expectEqual(@as(usize, 0), scripted.reference_epoch_errors);
    try std.testing.expectEqual(@as(usize, 0), scripted.unexpected_errors);
    try std.testing.expectEqual(@as(usize, 2 * 6 * 7), scripted.reads);
    try std.testing.expect(scripted.coverage.reads_after_later_commit > 0);

    const threaded = try executeRun(context, arena.allocator(), 3, .threaded, false);
    try std.testing.expectEqual(@as(usize, 0), threaded.mismatches);
    try std.testing.expectEqual(@as(usize, 0), threaded.torn_sessions);
    try std.testing.expectEqual(@as(usize, 0), threaded.unexpected_errors);
    // The writer's journal does not depend on the readers or the driver.
    try std.testing.expectEqualStrings(scripted.journal_sha256, threaded.journal_sha256);

    const control = try executeRun(context, arena.allocator(), 3, .scripted, true);
    try std.testing.expectEqualStrings(scripted.journal_sha256, control.journal_sha256);
    try std.testing.expect(control.mismatches > 0);
    try std.testing.expect(control.torn_sessions > 0);
    try std.testing.expectEqual(@as(usize, 0), control.read_epoch_mismatches);
    try std.testing.expect(control.passed);
}

test "the threaded driver returns an actor's failure instead of a truncated run" {
    const allocator = std.testing.allocator;
    const parsed = try testProtocol();
    defer parsed.deinit();
    var protocol = parsed.value;
    protocol.readers = 2;
    protocol.sessions_per_reader = 2;
    protocol.reads_per_session = 2;
    var store = try smos.KernelStore.init(allocator);
    defer store.deinit();
    var shared: Shared = .{ .allocator = allocator, .store = &store };
    // Without the fixture the writer's first staged write names a sentinel that does not exist.
    var writer = Writer.init(allocator, &protocol, 1);
    defer writer.deinit();
    var readers: [2]Reader = undefined;
    for (&readers, 0..) |*reader, index| reader.* = .{
        .arena = std.heap.ArenaAllocator.init(allocator),
        .protocol = &protocol,
        .prng = std.Random.DefaultPrng.init(readerSeed(1, index)),
        .bypass = false,
    };
    defer for (&readers) |*reader| reader.arena.deinit();
    if (drive(&shared, &writer, &readers, .threaded, 1, &protocol)) |_| {
        return error.TestUnexpectedResult;
    } else |_| {}
    try std.testing.expect(shared.failure != null);
    try std.testing.expect(!writer.finished());
}
