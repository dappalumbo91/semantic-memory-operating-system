const std = @import("std");
const builtin = @import("builtin");
const smos = @import("smos");
const goals = smos.goals;

const protocol_bytes = @embedFile("replay_protocol.json");
const max_levels = 16;
const max_width = 64;
const max_workers = 64;
const max_faces = 64;
const dice_component = "dice";
const shared_component = "shared";

const Order = enum { identity, reversed, shuffled };

const Schedule = struct {
    name: []const u8,
    workers: u32,
    order: Order,
    yield_every: u32,
};

const Protocol = struct {
    protocol: []const u8,
    reference: []const u8,
    scope: []const u8,
    memory_state: []const u8,
    workload: []const u8,
    schedule_note: []const u8,
    criterion: []const u8,
    perturbation: []const u8,
    controls: []const u8,
    spread: []const u8,
    not_run: []const u8,
    graph_seed: u64,
    levels: u32,
    width_min: u32,
    width_max: u32,
    parents_max: u32,
    confidence_min: f32,
    confidence_max: f32,
    first_seed: u64,
    seeds: u32,
    walkers: u32,
    walks_per_walker: u32,
    max_walk_steps: u32,
    dice_rolls: u32,
    die_faces: u32,
    schedule_seed: u64,
    schedules: []const Schedule,
    perturbation_schedules: []const usize,
    added_draw_walker: u32,
    view_budget: u32,

    fn validate(self: Protocol) !void {
        if (self.levels < 2 or self.levels > max_levels or self.width_min == 0 or self.width_min > self.width_max or
            self.width_max > max_width or self.parents_max == 0 or self.seeds == 0 or self.walkers == 0 or
            self.walkers > 100 or self.walks_per_walker == 0 or self.max_walk_steps == 0 or self.dice_rolls < 2 or
            self.die_faces < 2 or self.die_faces > max_faces or self.schedules.len < 2 or
            self.added_draw_walker >= self.walkers or self.perturbation_schedules.len == 0 or
            !(self.confidence_min > 0 and self.confidence_min <= self.confidence_max and self.confidence_max <= 1))
            return error.InvalidProtocol;
        for (self.schedules) |schedule| {
            if (schedule.workers == 0 or schedule.workers > max_workers) return error.InvalidProtocol;
        }
        for (self.perturbation_schedules) |index| {
            if (index >= self.schedules.len) return error.InvalidProtocol;
        }
    }
};

/// Nodes are numbered by level, so the leaves are 0 to leaves - 1 and every edge goes
/// from a node to one on the next level.
const Edge = struct { source: u32, target: u32, confidence: f32 };

const Graph = struct {
    nodes: u32,
    leaves: u32,
    level_of: []const u32,
    edges: []const Edge,

    fn deinit(self: Graph, allocator: std.mem.Allocator) void {
        allocator.free(self.level_of);
        allocator.free(self.edges);
    }
};

fn generate(allocator: std.mem.Allocator, random: std.Random, protocol: Protocol) !Graph {
    var starts: [max_levels + 1]u32 = undefined;
    starts[0] = 0;
    for (0..protocol.levels) |level|
        starts[level + 1] = starts[level] + random.intRangeAtMost(u32, protocol.width_min, protocol.width_max);
    const nodes = starts[protocol.levels];
    const level_of = try allocator.alloc(u32, nodes);
    errdefer allocator.free(level_of);
    for (0..protocol.levels) |level| @memset(level_of[starts[level]..starts[level + 1]], @intCast(level));
    var edges: std.ArrayListUnmanaged(Edge) = .empty;
    errdefer edges.deinit(allocator);
    for (0..protocol.levels - 1) |level| {
        const first = starts[level + 1];
        const width = starts[level + 2] - first;
        for (starts[level]..starts[level + 1]) |node| {
            var candidates: [max_width]u32 = undefined;
            for (candidates[0..width], 0..) |*candidate, offset| candidate.* = first + @as(u32, @intCast(offset));
            random.shuffle(u32, candidates[0..width]);
            const count = random.intRangeAtMost(u32, 1, @min(protocol.parents_max, width));
            for (candidates[0..count]) |target| {
                const confidence = protocol.confidence_min + random.float(f32) * (protocol.confidence_max - protocol.confidence_min);
                try edges.append(allocator, .{ .source = @intCast(node), .target = target, .confidence = confidence });
            }
        }
    }
    return .{ .nodes = nodes, .leaves = starts[1], .level_of = level_of, .edges = try edges.toOwnedSlice(allocator) };
}

const Parent = struct { node: u32, confidence: f32 };

const Snapshot = struct {
    parents: []const []const Parent,

    fn deinit(self: Snapshot, allocator: std.mem.Allocator) void {
        for (self.parents) |list| allocator.free(list);
        allocator.free(self.parents);
    }
};

fn nodeOf(ids: []const smos.ObjectId, id: smos.ObjectId) ?u32 {
    for (ids, 0..) |candidate, node| {
        if (candidate == id) return @intCast(node);
    }
    return null;
}

/// Reads every node's outgoing is-a edges through one view, in the order the Kernel
/// returns them.
fn readSnapshot(allocator: std.mem.Allocator, store: *smos.KernelStore, protocol: Protocol, ids: []const smos.ObjectId) !Snapshot {
    var view = try store.openViewWithBudget(protocol.view_budget);
    defer store.closeView(&view) catch unreachable;
    const parents = try allocator.alloc([]const Parent, ids.len);
    var filled: usize = 0;
    errdefer {
        for (parents[0..filled]) |list| allocator.free(list);
        allocator.free(parents);
    }
    for (ids) |id| {
        var edges = try store.neighbors(view, id, smos.REL_IS_A);
        defer edges.deinit(store.allocator);
        const list = try allocator.alloc(Parent, edges.items.len);
        errdefer allocator.free(list);
        for (edges.items, list) |edge, *parent|
            parent.* = .{ .node = nodeOf(ids, edge.target) orelse return error.UnknownNode, .confidence = edge.confidence };
        parents[filled] = list;
        filled += 1;
    }
    return .{ .parents = parents };
}

const Kind = enum { walker, dice };

const Task = struct {
    component: []const u8,
    kind: Kind,
    start: u32 = 0,
    count: u32,
    extra_draws: u32 = 0,
    stream: goals.Stream,
    draws: []u64,
    draw_count: usize = 0,
    /// End-node counts for a walker, face counts for the dice component.
    counts: []u32,
    confidence_sum: f64 = 0,
    worker: ?u32 = null,
};

/// The control: one run stream shared by every component, drawn in arrival order.
const SharedStream = struct {
    mutex: std.Thread.Mutex = .{},
    run: *goals.Run,

    fn next(self: *SharedStream) !u64 {
        self.mutex.lock();
        defer self.mutex.unlock();
        return self.run.next(shared_component);
    }
};

const Pool = struct {
    tasks: []Task,
    order: []const usize,
    completion: []usize,
    snapshot: *const Snapshot,
    max_steps: u32,
    yield_every: u32,
    shared: ?*SharedStream,
    started: std.atomic.Value(bool) = .init(false),
    next_slot: std.atomic.Value(usize) = .init(0),
    finished: std.atomic.Value(usize) = .init(0),
    failed: std.atomic.Value(bool) = .init(false),
};

fn work(pool: *Pool, worker: u32) void {
    while (!pool.started.load(.acquire)) std.atomic.spinLoopHint();
    while (true) {
        const slot = pool.next_slot.fetchAdd(1, .monotonic);
        if (slot >= pool.order.len) return;
        const index = pool.order[slot];
        const task = &pool.tasks[index];
        task.worker = worker;
        runTask(pool, task) catch pool.failed.store(true, .monotonic);
        pool.completion[pool.finished.fetchAdd(1, .monotonic)] = index;
    }
}

fn draw(pool: *Pool, task: *Task) !u64 {
    if (task.draw_count == task.draws.len) return error.DrawCapacity;
    const value = if (pool.shared) |shared| try shared.next() else try task.stream.next();
    task.draws[task.draw_count] = value;
    task.draw_count += 1;
    return value;
}

/// Maps a uniform value in [0, 1) to one of `len` choices.
fn pick(unit: f64, len: usize) usize {
    const scaled: usize = @intFromFloat(unit * @as(f64, @floatFromInt(len)));
    return @min(scaled, len - 1);
}

fn runTask(pool: *Pool, task: *Task) !void {
    for (0..task.extra_draws) |_| _ = try draw(pool, task);
    for (0..task.count) |step| {
        if (pool.yield_every != 0 and step % pool.yield_every == 0) try std.Thread.yield();
        switch (task.kind) {
            .walker => {
                var node = task.start;
                var confidence: f64 = 1;
                for (0..pool.max_steps) |_| {
                    const parents = pool.snapshot.parents[node];
                    if (parents.len == 0) break;
                    const parent = parents[pick(goals.unitFloat(try draw(pool, task)), parents.len)];
                    confidence *= parent.confidence;
                    node = parent.node;
                }
                task.counts[node] += 1;
                task.confidence_sum += confidence;
            },
            .dice => task.counts[pick(goals.unitFloat(try draw(pool, task)), task.counts.len)] += 1,
        }
    }
}

fn describe(allocator: std.mem.Allocator, task: Task) ![]const u8 {
    var text: std.ArrayListUnmanaged(u8) = .empty;
    errdefer text.deinit(allocator);
    try text.print(allocator, "component={s}; draws={d}; ", .{ task.component, task.draw_count });
    switch (task.kind) {
        .walker => {
            try text.appendSlice(allocator, "ends=");
            var first = true;
            for (task.counts, 0..) |count, node| {
                if (count == 0) continue;
                try text.print(allocator, "{s}{d}:{d}", .{ if (first) "" else ",", node, count });
                first = false;
            }
            try text.print(allocator, "; confidence_sum_bits=0x{x:0>16}", .{@as(u64, @bitCast(task.confidence_sum))});
        },
        .dice => {
            try text.appendSlice(allocator, "faces=");
            for (task.counts, 0..) |count, face| try text.print(allocator, "{s}{d}", .{ if (face == 0) "" else ",", count });
        },
    }
    return text.toOwnedSlice(allocator);
}

fn walkerMean(task: Task) f64 {
    return task.confidence_sum / @as(f64, @floatFromInt(task.count));
}

const Variant = enum { baseline, added_draw, removed_draw, shared_stream };

/// One run's journal and outputs. Component slices are in component-name order.
const Execution = struct {
    arena: std.heap.ArenaAllocator,
    journal_digest: [32]u8,
    output_digest: [32]u8,
    /// Component outputs, then the aggregate.
    texts: []const []const u8,
    draws: []const []const u64,
    positions: []const u64,
    walker_mean: f64,
    completion_mean_bits: u64,
    dice_mean: f64,
    workers_used: u32,
    completion_reordered: bool,
    replay_mismatches: usize,

    fn deinit(self: *Execution) void {
        self.arena.deinit();
    }
};

const Context = struct {
    allocator: std.mem.Allocator,
    dir: std.fs.Dir,
    protocol: Protocol,
    graph: Graph,
    /// Component names in name order: the dice component, then the walkers.
    names: []const []const u8,
};

fn componentNames(allocator: std.mem.Allocator, protocol: Protocol) ![]const []const u8 {
    const names = try allocator.alloc([]const u8, protocol.walkers + 1);
    names[0] = dice_component;
    for (names[1..], 0..) |*name, walker| name.* = try std.fmt.allocPrint(allocator, "explorer.walk.{d:0>2}", .{walker});
    for (names[1..], names[0 .. names.len - 1]) |name, previous| {
        if (std.mem.order(u8, previous, name) != .lt) return error.ComponentOrder;
    }
    return names;
}

fn taskOrder(order: []usize, protocol: Protocol, seed: u64, schedule_index: usize) void {
    for (order, 0..) |*slot, index| slot.* = index;
    switch (protocol.schedules[schedule_index].order) {
        .identity => {},
        .reversed => std.mem.reverse(usize, order),
        .shuffled => {
            var prng = std.Random.DefaultPrng.init(goals.mix64(protocol.schedule_seed ^ goals.mix64(seed)) +% schedule_index);
            prng.random().shuffle(usize, order);
        },
    }
}

fn execute(context: Context, seed: u64, schedule_index: usize, variant: Variant, file_name: []const u8) !Execution {
    const allocator = context.allocator;
    const protocol = context.protocol;
    const schedule = protocol.schedules[schedule_index];
    context.dir.deleteFile(file_name) catch |err| switch (err) {
        error.FileNotFound => {},
        else => return err,
    };
    defer context.dir.deleteFile(file_name) catch {};
    var result: Execution = undefined;
    result.arena = std.heap.ArenaAllocator.init(allocator);
    errdefer result.arena.deinit();
    const owned = result.arena.allocator();

    var store = try smos.KernelStore.openDurable(allocator, context.dir, file_name);
    var store_open = true;
    defer if (store_open) store.deinit();

    // The memory state.
    var tx = try store.begin();
    const provenance = try store.registerProvenance(tx, "evaluation:replay", "synthetic taxonomy and seeded run outputs");
    const ids = try allocator.alloc(smos.ObjectId, context.graph.nodes);
    defer allocator.free(ids);
    for (ids, 0..) |*id, node| {
        var buffer: [32]u8 = undefined;
        const name = try std.fmt.bufPrint(&buffer, "replay node {d}", .{node});
        id.* = try store.putObjectWithProvenance(tx, 0, name, "Synthetic replay taxonomy node", 1, provenance);
    }
    for (context.graph.edges) |edge|
        _ = try store.linkWithProvenance(tx, ids[edge.source], ids[edge.target], smos.REL_IS_A, 1, edge.confidence, provenance);
    const goal = try store.putGoal(tx, .{
        .goal_type = .predict,
        .request = "sample walks over the taxonomy and roll a die",
        .criterion = "identical journals and outputs under every worker schedule",
        .budget = .{ .depth = protocol.max_walk_steps, .breadth = protocol.parents_max, .time_ms = 1000 },
        .mode = smos.selectMode(.{ .explicit = .factual }).selected,
    });
    _ = try store.commit(tx);
    const snapshot = try readSnapshot(allocator, &store, protocol, ids);
    defer snapshot.deinit(allocator);

    // The tasks, one per component, each with its own stream.
    var run = try store.startRun(goal, seed);
    defer run.deinit();
    var shared: SharedStream = .{ .run = &run };
    const tasks = try allocator.alloc(Task, context.names.len);
    defer allocator.free(tasks);
    var prepared: usize = 0;
    defer for (tasks[0..prepared]) |task| {
        allocator.free(task.draws);
        allocator.free(task.counts);
    };
    for (tasks, context.names, 0..) |*task, name, index| {
        const is_dice = index == 0;
        const walker: u32 = if (is_dice) 0 else @intCast(index - 1);
        const extra: u32 = @intFromBool(variant == .added_draw and !is_dice and walker == protocol.added_draw_walker);
        const count: u32 = if (is_dice) protocol.dice_rolls - @intFromBool(variant == .removed_draw) else protocol.walks_per_walker;
        const stream: goals.Stream = if (variant == .shared_stream) .{ .key = 0, .position = 0 } else try run.stream(name);
        const draws = try allocator.alloc(u64, extra + count * (if (is_dice) 1 else protocol.max_walk_steps));
        errdefer allocator.free(draws);
        const counts = try allocator.alloc(u32, if (is_dice) protocol.die_faces else context.graph.nodes);
        @memset(counts, 0);
        task.* = .{
            .component = name,
            .kind = if (is_dice) .dice else .walker,
            .start = walker % context.graph.leaves,
            .count = count,
            .extra_draws = extra,
            .stream = stream,
            .draws = draws,
            .counts = counts,
        };
        prepared += 1;
    }

    // The workers.
    const order = try allocator.alloc(usize, tasks.len);
    defer allocator.free(order);
    taskOrder(order, protocol, seed, schedule_index);
    const completion = try allocator.alloc(usize, tasks.len);
    defer allocator.free(completion);
    var pool: Pool = .{
        .tasks = tasks,
        .order = order,
        .completion = completion,
        .snapshot = &snapshot,
        .max_steps = protocol.max_walk_steps,
        .yield_every = schedule.yield_every,
        .shared = if (variant == .shared_stream) &shared else null,
    };
    {
        var threads: [max_workers]std.Thread = undefined;
        var spawned: usize = 0;
        defer {
            pool.started.store(true, .release);
            for (threads[0..spawned]) |thread| thread.join();
        }
        while (spawned < schedule.workers) : (spawned += 1)
            threads[spawned] = try std.Thread.spawn(.{}, work, .{ &pool, @as(u32, @intCast(spawned)) });
    }
    if (pool.failed.load(.monotonic)) return error.WorkerFailed;
    var used: [max_workers]bool = @splat(false);
    result.workers_used = 0;
    for (tasks) |task| {
        const worker = task.worker orelse return error.TaskNotRun;
        if (!used[worker]) result.workers_used += 1;
        used[worker] = true;
    }
    result.completion_reordered = !std.mem.eql(usize, order, completion);
    if (variant != .shared_stream) {
        for (tasks) |task| try run.restore(task.component, task.stream);
    }

    // The outputs, committed in component-name order with the run record.
    const texts = try owned.alloc([]const u8, tasks.len + 1);
    const draws = try owned.alloc([]const u64, tasks.len);
    const positions = try owned.alloc(u64, tasks.len);
    var ordered_sum: f64 = 0;
    var dice_total: u64 = 0;
    for (tasks, texts[0..tasks.len], draws, positions) |task, *text, *copy, *position| {
        text.* = try describe(owned, task);
        copy.* = try owned.dupe(u64, task.draws[0..task.draw_count]);
        position.* = run.position(task.component);
        switch (task.kind) {
            .walker => ordered_sum += walkerMean(task),
            .dice => for (task.counts, 1..) |count, face| {
                dice_total += count * face;
            },
        }
    }
    var completion_sum: f64 = 0;
    for (completion) |index| {
        if (tasks[index].kind == .walker) completion_sum += walkerMean(tasks[index]);
    }
    const walkers: f64 = @floatFromInt(protocol.walkers);
    result.walker_mean = ordered_sum / walkers;
    result.completion_mean_bits = @bitCast(completion_sum / walkers);
    result.dice_mean = @as(f64, @floatFromInt(dice_total)) / @as(f64, @floatFromInt(tasks[0].count));
    texts[tasks.len] = try std.fmt.allocPrint(owned, "aggregate walker_mean_bits=0x{x:0>16}", .{@as(u64, @bitCast(result.walker_mean))});
    var output_hash = std.crypto.hash.sha2.Sha256.init(.{});
    for (texts) |text| {
        output_hash.update(text);
        output_hash.update("\n");
    }
    result.output_digest = output_hash.finalResult();
    result.texts = texts;
    result.draws = draws;
    result.positions = positions;

    const output_ids = try allocator.alloc(smos.ObjectId, texts.len);
    defer allocator.free(output_ids);
    tx = try store.begin();
    for (texts, output_ids, 0..) |text, *id, index| {
        var buffer: [64]u8 = undefined;
        const label = if (index < tasks.len) tasks[index].component else "aggregate";
        const name = try std.fmt.bufPrint(&buffer, "replay output {s}", .{label});
        id.* = try store.putObjectWithProvenance(tx, 0, name, text, 1, provenance);
    }
    try store.recordRun(tx, &run);
    _ = try store.commit(tx);
    const recorded = try run.snapshot(allocator);
    defer allocator.free(recorded);
    store.deinit();
    store_open = false;

    const journal = try context.dir.readFileAlloc(allocator, file_name, std.math.maxInt(usize));
    defer allocator.free(journal);
    std.crypto.hash.sha2.Sha256.hash(journal, &result.journal_digest, .{});

    // Replay: reopening the journal must give back every output and stream position.
    result.replay_mismatches = 0;
    {
        var reopened = try smos.KernelStore.openDurable(allocator, context.dir, file_name);
        defer reopened.deinit();
        var view = try reopened.openViewWithBudget(protocol.view_budget);
        defer reopened.closeView(&view) catch unreachable;
        for (texts, output_ids) |text, id| {
            const object = try reopened.getObject(view, id);
            if (!std.mem.eql(u8, object.description, text)) result.replay_mismatches += 1;
        }
        const record = (try reopened.getRun(view, run.id)) orelse return error.RunNotReplayed;
        if (record.seed != seed or record.streams.len != recorded.len) {
            result.replay_mismatches += 1;
        } else for (record.streams, recorded) |replayed, expected| {
            if (!std.mem.eql(u8, replayed.component, expected.component) or replayed.position != expected.position)
                result.replay_mismatches += 1;
        }
    }
    return result;
}

const Stats = struct {
    min: f64,
    max: f64,
    mean: f64,
    sample_sd: f64,

    fn of(values: []const f64) Stats {
        var result: Stats = .{ .min = values[0], .max = values[0], .mean = 0, .sample_sd = 0 };
        var sum: f64 = 0;
        for (values) |value| {
            result.min = @min(result.min, value);
            result.max = @max(result.max, value);
            sum += value;
        }
        result.mean = sum / @as(f64, @floatFromInt(values.len));
        if (values.len > 1) {
            var squares: f64 = 0;
            for (values) |value| squares += (value - result.mean) * (value - result.mean);
            result.sample_sd = @sqrt(squares / @as(f64, @floatFromInt(values.len - 1)));
        }
        return result;
    }
};

const Perturbed = struct {
    /// Components other than the perturbed one whose draws, output, or recorded position
    /// differ from the unperturbed run.
    other_components_differing: usize = 0,
    stream_prefix_agrees: bool = true,
    output_changed: bool = false,
    /// Unperturbed minus perturbed recorded position of the perturbed component.
    position_drop: i64 = 0,
    journals_identical_across_schedules: bool = true,
};

const SeedResult = struct {
    seed: u64,
    journal_sha256: []const u8,
    output_sha256: []const u8,
    walker_mean: f64,
    dice_mean: f64,
    schedules_identical: bool,
    replay_mismatches: usize,
    added_draw: Perturbed,
    removed_draw: Perturbed,
    shared_stream_detected: bool,
    shared_stream_distinct_journals: usize,
    shared_stream_repeat_differs: bool,
    completion_order_sum_differs: bool,
    workers_used: []const u32,
    completion_reordered: []const bool,
    passed: bool,
};

fn hex(allocator: std.mem.Allocator, digest: [32]u8) ![]const u8 {
    const text = std.fmt.bytesToHex(digest, .lower);
    return allocator.dupe(u8, &text);
}

fn comparePerturbed(base: Execution, perturbed: Execution, component: usize) Perturbed {
    var result: Perturbed = .{};
    for (base.draws, perturbed.draws, base.texts[0..base.draws.len], perturbed.texts[0..base.draws.len], base.positions, perturbed.positions, 0..) |
        base_draws,
        other_draws,
        base_text,
        other_text,
        base_position,
        other_position,
        index,
    | {
        if (index == component) continue;
        if (!std.mem.eql(u64, base_draws, other_draws) or !std.mem.eql(u8, base_text, other_text) or base_position != other_position)
            result.other_components_differing += 1;
    }
    const base_draws = base.draws[component];
    const other_draws = perturbed.draws[component];
    const shared = @min(base_draws.len, other_draws.len);
    result.stream_prefix_agrees = std.mem.eql(u64, base_draws[0..shared], other_draws[0..shared]);
    result.output_changed = !std.mem.eql(u8, base.texts[component], perturbed.texts[component]);
    result.position_drop = @as(i64, @intCast(base.positions[component])) - @as(i64, @intCast(perturbed.positions[component]));
    return result;
}

/// Runs every schedule, perturbation, and control for one seed; `text` owns the result's
/// strings and slices.
fn runSeed(context: Context, text: std.mem.Allocator, seed: u64) !SeedResult {
    const protocol = context.protocol;
    const schedules = protocol.schedules.len;
    var name_buffer: [64]u8 = undefined;
    const baselines = try context.allocator.alloc(Execution, schedules);
    defer context.allocator.free(baselines);
    var made: usize = 0;
    defer for (baselines[0..made]) |*execution| execution.deinit();
    for (baselines, 0..) |*execution, index| {
        execution.* = try execute(context, seed, index, .baseline, try std.fmt.bufPrint(&name_buffer, "seed-{d}-schedule-{d}", .{ seed, index }));
        made += 1;
    }
    const base = baselines[0];
    var result: SeedResult = .{
        .seed = seed,
        .journal_sha256 = try hex(text, base.journal_digest),
        .output_sha256 = try hex(text, base.output_digest),
        .walker_mean = base.walker_mean,
        .dice_mean = base.dice_mean,
        .schedules_identical = true,
        .replay_mismatches = 0,
        .added_draw = .{},
        .removed_draw = .{},
        .shared_stream_detected = false,
        .shared_stream_distinct_journals = 0,
        .shared_stream_repeat_differs = false,
        .completion_order_sum_differs = false,
        .workers_used = undefined,
        .completion_reordered = undefined,
        .passed = false,
    };
    const workers_used = try text.alloc(u32, schedules);
    const reordered = try text.alloc(bool, schedules);
    for (baselines, workers_used, reordered) |execution, *workers, *flag| {
        if (!std.mem.eql(u8, &execution.journal_digest, &base.journal_digest) or
            !std.mem.eql(u8, &execution.output_digest, &base.output_digest))
            result.schedules_identical = false;
        if (execution.completion_mean_bits != base.completion_mean_bits) result.completion_order_sum_differs = true;
        result.replay_mismatches += execution.replay_mismatches;
        workers.* = execution.workers_used;
        flag.* = execution.completion_reordered;
    }
    result.workers_used = workers_used;
    result.completion_reordered = reordered;

    for ([_]Variant{ .added_draw, .removed_draw }) |variant| {
        const component: usize = if (variant == .added_draw) 1 + protocol.added_draw_walker else 0;
        var first_journal: ?[32]u8 = null;
        var summary: Perturbed = .{};
        for (protocol.perturbation_schedules) |schedule_index| {
            const name = try std.fmt.bufPrint(&name_buffer, "seed-{d}-{s}-{d}", .{ seed, @tagName(variant), schedule_index });
            var perturbed = try execute(context, seed, schedule_index, variant, name);
            defer perturbed.deinit();
            result.replay_mismatches += perturbed.replay_mismatches;
            const compared = comparePerturbed(base, perturbed, component);
            summary.other_components_differing += compared.other_components_differing;
            summary.stream_prefix_agrees = summary.stream_prefix_agrees and compared.stream_prefix_agrees;
            summary.output_changed = summary.output_changed or compared.output_changed;
            if (first_journal) |journal| {
                if (!std.mem.eql(u8, &journal, &perturbed.journal_digest) or compared.position_drop != summary.position_drop)
                    summary.journals_identical_across_schedules = false;
            } else {
                first_journal = perturbed.journal_digest;
                summary.position_drop = compared.position_drop;
            }
        }
        if (variant == .added_draw) result.added_draw = summary else result.removed_draw = summary;
    }

    const control_journals = try context.allocator.alloc([32]u8, schedules);
    defer context.allocator.free(control_journals);
    for (control_journals, 0..) |*journal, schedule_index| {
        const name = try std.fmt.bufPrint(&name_buffer, "seed-{d}-shared-{d}", .{ seed, schedule_index });
        var control = try execute(context, seed, schedule_index, .shared_stream, name);
        defer control.deinit();
        journal.* = control.journal_digest;
    }
    for (control_journals, 0..) |journal, index| {
        if (!std.mem.eql(u8, &journal, &control_journals[0])) result.shared_stream_detected = true;
        const first = for (control_journals[0..index]) |earlier| {
            if (std.mem.eql(u8, &earlier, &journal)) break false;
        } else true;
        if (first) result.shared_stream_distinct_journals += 1;
    }
    // The repeat is offered the same order, so a different journal can come only from thread timing.
    {
        const last = schedules - 1;
        const name = try std.fmt.bufPrint(&name_buffer, "seed-{d}-shared-{d}-repeat", .{ seed, last });
        var repeat = try execute(context, seed, last, .shared_stream, name);
        defer repeat.deinit();
        result.shared_stream_repeat_differs = !std.mem.eql(u8, &repeat.journal_digest, &control_journals[last]);
    }

    result.passed = result.schedules_identical and result.replay_mismatches == 0 and
        result.added_draw.other_components_differing == 0 and result.added_draw.stream_prefix_agrees and
        result.added_draw.journals_identical_across_schedules and
        result.removed_draw.other_components_differing == 0 and result.removed_draw.stream_prefix_agrees and
        result.removed_draw.journals_identical_across_schedules and result.removed_draw.position_drop == 1 and
        result.shared_stream_detected;
    return result;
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
        std.debug.print("Usage: zig build evaluate-replay -- <new-result.json>\n", .{});
        return error.InvalidArguments;
    }
    const parsed = try std.json.parseFromSlice(Protocol, allocator, protocol_bytes, .{});
    defer parsed.deinit();
    const protocol = parsed.value;
    try protocol.validate();
    // Refuse to overwrite a report before doing any work.
    if (std.fs.path.dirname(args[1])) |directory| try std.fs.cwd().makePath(directory);
    const file = try std.fs.cwd().createFile(args[1], .{ .exclusive = true });
    defer file.close();

    var text_arena = std.heap.ArenaAllocator.init(allocator);
    defer text_arena.deinit();
    const text = text_arena.allocator();
    var graph_prng = std.Random.DefaultPrng.init(protocol.graph_seed);
    const graph = try generate(allocator, graph_prng.random(), protocol);
    defer graph.deinit(allocator);
    const names = try componentNames(text, protocol);
    const work_path = try std.fmt.allocPrint(text, "{s}.work", .{args[1]});
    var work_dir = try std.fs.cwd().makeOpenPath(work_path, .{});
    defer {
        work_dir.close();
        std.fs.cwd().deleteTree(work_path) catch {};
    }
    const context: Context = .{ .allocator = allocator, .dir = work_dir, .protocol = protocol, .graph = graph, .names = names };

    var timer = try std.time.Timer.start();
    const results = try text.alloc(SeedResult, protocol.seeds);
    for (results, 0..) |*slot, index| {
        slot.* = try runSeed(context, text, protocol.first_seed + index);
        if (!slot.passed) std.debug.print("FAIL seed {d}\n", .{slot.seed});
    }
    const elapsed_ns = timer.read();

    var passed: usize = 0;
    var identical: usize = 0;
    var replay_clean: usize = 0;
    var isolated: usize = 0;
    var detected: usize = 0;
    var repeat_differs: usize = 0;
    var distinct_min: usize = std.math.maxInt(usize);
    var distinct_max: usize = 0;
    var distinct_total: usize = 0;
    var completion_differs: usize = 0;
    var added_changed: usize = 0;
    var removed_changed: usize = 0;
    var journals: std.StringHashMapUnmanaged(void) = .empty;
    var outputs: std.StringHashMapUnmanaged(void) = .empty;
    const walker_means = try text.alloc(f64, results.len);
    const dice_means = try text.alloc(f64, results.len);
    const ScheduleReport = struct {
        name: []const u8,
        workers: u32,
        order: Order,
        yield_every: u32,
        workers_used_min: u32,
        workers_used_max: u32,
        runs_completed_out_of_offer_order: usize,
    };
    const schedule_reports = try text.alloc(ScheduleReport, protocol.schedules.len);
    for (schedule_reports, protocol.schedules) |*report, schedule| report.* = .{
        .name = schedule.name,
        .workers = schedule.workers,
        .order = schedule.order,
        .yield_every = schedule.yield_every,
        .workers_used_min = std.math.maxInt(u32),
        .workers_used_max = 0,
        .runs_completed_out_of_offer_order = 0,
    };
    for (results, walker_means, dice_means) |result, *walker_mean, *dice_mean| {
        if (result.passed) passed += 1;
        if (result.schedules_identical) identical += 1;
        if (result.replay_mismatches == 0) replay_clean += 1;
        if (result.added_draw.other_components_differing == 0 and result.removed_draw.other_components_differing == 0 and
            result.added_draw.stream_prefix_agrees and result.removed_draw.stream_prefix_agrees and
            result.added_draw.journals_identical_across_schedules and result.removed_draw.journals_identical_across_schedules and
            result.removed_draw.position_drop == 1)
            isolated += 1;
        if (result.shared_stream_detected) detected += 1;
        if (result.shared_stream_repeat_differs) repeat_differs += 1;
        distinct_min = @min(distinct_min, result.shared_stream_distinct_journals);
        distinct_max = @max(distinct_max, result.shared_stream_distinct_journals);
        distinct_total += result.shared_stream_distinct_journals;
        if (result.completion_order_sum_differs) completion_differs += 1;
        if (result.added_draw.output_changed) added_changed += 1;
        if (result.removed_draw.output_changed) removed_changed += 1;
        try journals.put(text, result.journal_sha256, {});
        try outputs.put(text, result.output_sha256, {});
        walker_mean.* = result.walker_mean;
        dice_mean.* = result.dice_mean;
        for (schedule_reports, result.workers_used, result.completion_reordered) |*report, used, reordered| {
            report.workers_used_min = @min(report.workers_used_min, used);
            report.workers_used_max = @max(report.workers_used_max, used);
            if (reordered) report.runs_completed_out_of_offer_order += 1;
        }
    }

    const protocol_hash = sha256(protocol_bytes);
    const kernel_hash = sha256(@embedFile("root.zig"));
    const goals_hash = sha256(@embedFile("goals.zig"));
    const runner_hash = sha256(@embedFile("replay_eval.zig"));
    const report = try std.json.Stringify.valueAlloc(allocator, .{
        .protocol = protocol.protocol,
        .protocol_sha256 = @as([]const u8, &protocol_hash),
        .kernel_source_sha256 = @as([]const u8, &kernel_hash),
        .goals_source_sha256 = @as([]const u8, &goals_hash),
        .runner_source_sha256 = @as([]const u8, &runner_hash),
        .timestamp_unix_seconds = std.time.timestamp(),
        .zig_version = builtin.zig_version_string,
        .target_os = @tagName(builtin.os.tag),
        .target_arch = @tagName(builtin.cpu.arch),
        .optimize = @tagName(builtin.mode),
        .logical_cpus = std.Thread.getCpuCount() catch 0,
        .configuration = "file-backed journal per run in a temporary directory, deleted after hashing and replay",
        .scope = protocol.scope,
        .memory_state = protocol.memory_state,
        .workload = protocol.workload,
        .schedule_note = protocol.schedule_note,
        .criterion = protocol.criterion,
        .perturbation = protocol.perturbation,
        .controls = protocol.controls,
        .spread_definition = protocol.spread,
        .not_run = protocol.not_run,
        .graph = .{ .seed = protocol.graph_seed, .nodes = graph.nodes, .leaves = graph.leaves, .edges = graph.edges.len },
        .first_seed = protocol.first_seed,
        .seeds = protocol.seeds,
        .runs_per_seed = 2 * protocol.schedules.len + 2 * protocol.perturbation_schedules.len + 1,
        .seeds_passed = passed,
        .criteria = .{
            .schedules_identical = identical,
            .replay_reproduced_outputs_and_positions = replay_clean,
            .perturbations_isolated = isolated,
            .shared_stream_control_detected = detected,
        },
        .schedules = schedule_reports,
        .controls_result = .{
            .shared_stream_seeds_detected = detected,
            .shared_stream_distinct_journals_per_seed = .{
                .min = distinct_min,
                .max = distinct_max,
                .total = distinct_total,
                .possible_per_seed = protocol.schedules.len,
            },
            .shared_stream_repeat_seeds_differing = repeat_differs,
            .completion_order_sum_seeds_differing = completion_differs,
        },
        .perturbed_component_output_changed = .{ .added_draw = added_changed, .removed_draw = removed_changed },
        .spread = .{
            .walker_mean = Stats.of(walker_means),
            .dice_mean = Stats.of(dice_means),
            .distinct_journal_digests = journals.count(),
            .distinct_output_digests = outputs.count(),
        },
        .elapsed_ns = elapsed_ns,
        .timing_note = "Single-run diagnostic covering every journaled run, hash, and replay; not a performance comparison.",
        .results = results,
    }, .{ .whitespace = .indent_2 });
    defer allocator.free(report);
    try file.writeAll(report);
    try file.writeAll("\n");
    try file.sync();
    std.debug.print(
        "Replay evaluation: {d}/{d} seeds passed; schedules identical {d}, replay clean {d}, perturbations isolated {d}, shared-stream control detected {d}\n" ++
            "Shared-stream repeats differing {d}; completion-order sums differing {d}; distinct journals {d}\nReport: {s}\n",
        .{ passed, results.len, identical, replay_clean, isolated, detected, repeat_differs, completion_differs, journals.count(), args[1] },
    );
    if (passed != results.len) return error.EvaluationFailed;
}

fn testProtocol() !std.json.Parsed(Protocol) {
    const parsed = try std.json.parseFromSlice(Protocol, std.testing.allocator, protocol_bytes, .{});
    errdefer parsed.deinit();
    try parsed.value.validate();
    return parsed;
}

test "generated taxonomies give every lower node distinct parents on the next level" {
    const parsed = try testProtocol();
    defer parsed.deinit();
    const protocol = parsed.value;
    var prng = std.Random.DefaultPrng.init(protocol.graph_seed);
    for (0..20) |_| {
        const graph = try generate(std.testing.allocator, prng.random(), protocol);
        defer graph.deinit(std.testing.allocator);
        const parents = try std.testing.allocator.alloc(u32, graph.nodes);
        defer std.testing.allocator.free(parents);
        @memset(parents, 0);
        for (graph.edges, 0..) |edge, index| {
            try std.testing.expectEqual(graph.level_of[edge.source] + 1, graph.level_of[edge.target]);
            try std.testing.expect(edge.confidence >= protocol.confidence_min and edge.confidence < protocol.confidence_max);
            for (graph.edges[0..index]) |earlier|
                try std.testing.expect(earlier.source != edge.source or earlier.target != edge.target);
            parents[edge.source] += 1;
        }
        for (parents, graph.level_of) |count, level| {
            if (level + 1 == protocol.levels) {
                try std.testing.expectEqual(@as(u32, 0), count);
            } else {
                try std.testing.expect(count >= 1 and count <= protocol.parents_max);
            }
        }
    }
}

test "pick maps the unit interval onto every choice" {
    try std.testing.expectEqual(@as(usize, 0), pick(0, 6));
    try std.testing.expectEqual(@as(usize, 3), pick(0.5, 6));
    try std.testing.expectEqual(@as(usize, 5), pick(1 - 0x1.0p-53, 6));
    try std.testing.expectEqual(@as(usize, 2), pick(goals.unitFloat(std.math.maxInt(u64)), 3));
}

test "one seed replays identically across schedules, isolates perturbations, and the control detects sharing" {
    const allocator = std.testing.allocator;
    const parsed = try testProtocol();
    defer parsed.deinit();
    const protocol = parsed.value;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena = std.heap.ArenaAllocator.init(allocator);
    defer arena.deinit();
    var prng = std.Random.DefaultPrng.init(protocol.graph_seed);
    const graph = try generate(allocator, prng.random(), protocol);
    defer graph.deinit(allocator);
    const context: Context = .{
        .allocator = allocator,
        .dir = tmp.dir,
        .protocol = protocol,
        .graph = graph,
        .names = try componentNames(arena.allocator(), protocol),
    };
    const result = try runSeed(context, arena.allocator(), protocol.first_seed);
    try std.testing.expect(result.schedules_identical);
    try std.testing.expectEqual(@as(usize, 0), result.replay_mismatches);
    try std.testing.expectEqual(@as(usize, 0), result.added_draw.other_components_differing);
    try std.testing.expectEqual(@as(usize, 0), result.removed_draw.other_components_differing);
    try std.testing.expect(result.added_draw.output_changed and result.removed_draw.output_changed);
    try std.testing.expectEqual(@as(i64, 1), result.removed_draw.position_drop);
    try std.testing.expect(result.shared_stream_detected);
    // One worker offered the tasks in reverse makes the shared stream hand out other draws.
    try std.testing.expect(result.shared_stream_distinct_journals >= 2);
    try std.testing.expect(result.passed);
    // One worker always runs every task in the order offered.
    try std.testing.expectEqual(@as(u32, 1), result.workers_used[0]);
    try std.testing.expect(!result.completion_reordered[0]);
}
