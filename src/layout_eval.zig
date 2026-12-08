const std = @import("std");
const builtin = @import("builtin");
const smos = @import("smos");
const layouts = @import("layouts.zig");

const Allocator = std.mem.Allocator;
const EdgeRecord = layouts.EdgeRecord;
const Direction = layouts.Direction;
const Workload = layouts.Workload;
const Listing = std.ArrayListUnmanaged(EdgeRecord);
const NullTracer = layouts.NullTracer;
const TraceRecorder = layouts.TraceRecorder;
const BaseDeltaModel = layouts.BaseDelta(NullTracer);
const GappedModel = layouts.Gapped(NullTracer);

const protocol_bytes = @embedFile("layout_protocol.json");
const max_examples = 3;

/// The tracer of every untraced layout; it has no state.
var null_tracer: NullTracer = .{};

const SizeSpec = struct {
    name: []const u8,
    objects: u32,
    load_edges: u32,
    updates: u32,
};

const Protocol = struct {
    protocol: []const u8,
    reference: []const u8,
    scope: []const u8,
    layouts: []const u8,
    workload: []const u8,
    correctness: []const u8,
    timing: []const u8,
    hypotheses: []const u8,
    decision_rule: []const u8,
    trace: []const u8,
    environment: []const u8,
    not_run: []const u8,
    seed: u64,
    sizes: []const SizeSpec,
    object_chunk: u32,
    load_batch: u32,
    update_batch: u32,
    insert_percent: u32,
    source_skew_power: u32,
    target_skew_power: u32,
    relations: []const u32,
    reads_per_batch: u32,
    compaction: smos.CompactionPolicy,
    checkpoints: u32,
    repetitions: u32,
    warmup: u32,
    trace_batches: u32,
    pin_cpu: u32,
    kernel_view_budget: u32,
    min_timed_segment_ns: u64,

    fn validate(self: Protocol) !void {
        if (self.sizes.len == 0 or self.object_chunk == 0 or self.load_batch == 0 or self.update_batch == 0 or
            self.insert_percent > 100 or self.relations.len == 0 or self.reads_per_batch == 0 or self.checkpoints == 0 or
            self.repetitions == 0 or self.trace_batches == 0 or self.pin_cpu >= @bitSizeOf(usize) or
            self.kernel_view_budget == 0 or self.compaction.max_rows == 0 or
            !std.math.isFinite(self.compaction.delta_fraction) or self.compaction.delta_fraction < 0)
            return error.InvalidProtocol;
        for (self.relations) |relation| {
            if (relation == 0 or relation == smos.REL_IS_A) return error.InvalidProtocol;
        }
        for (self.sizes) |size| {
            if (size.objects == 0 or size.updates == 0) return error.InvalidProtocol;
            // Each checkpoint must fall after a different update batch.
            if (std.math.divCeil(u32, size.updates, self.update_batch) catch unreachable < self.checkpoints)
                return error.InvalidProtocol;
        }
        const first_batches = std.math.divCeil(u32, self.sizes[0].updates, self.update_batch) catch unreachable;
        if (self.trace_batches > first_batches) return error.InvalidProtocol;
    }

    fn workloadOptions(self: *const Protocol, index: usize) layouts.WorkloadOptions {
        const size = self.sizes[index];
        return .{
            .seed = self.seed +% index,
            .objects = size.objects,
            .load_edges = size.load_edges,
            .load_batch = self.load_batch,
            .updates = size.updates,
            .update_batch = self.update_batch,
            .insert_percent = self.insert_percent,
            .source_skew_power = self.source_skew_power,
            .target_skew_power = self.target_skew_power,
            .relations = self.relations,
            .reads_per_batch = self.reads_per_batch,
        };
    }
};

const Configuration = enum { base_delta_nocompact, base_delta_compact, gapped, kernel_nocompact, kernel_compact };
const configuration_count = @typeInfo(Configuration).@"enum".fields.len;
/// The timed and traced configurations, numbered as the first three configurations.
const Layout = enum { base_delta_nocompact, base_delta_compact, gapped };
const layout_count = @typeInfo(Layout).@"enum".fields.len;

const ConfigurationCheck = struct {
    configuration: []const u8,
    sampled_listings: usize = 0,
    swept_listings: usize = 0,
    reference_mismatches: usize = 0,
    final_bytes: usize = 0,
    final_bytes_per_live_edge: f64 = 0,
    peak_bytes: usize = 0,
    unreleased_bytes: usize = 0,
};

const Fidelity = struct {
    model: []const u8,
    kernel: []const u8,
    listings_compared: usize = 0,
    listing_mismatches: usize = 0,
    epoch_checks: usize = 0,
    epoch_mismatches: usize = 0,
    statistics_checks: usize = 0,
    statistics_mismatches: usize = 0,
    compaction_steps_compared: usize = 0,
    compaction_decision_mismatches: usize = 0,
    compacting_steps: usize = 0,
    final_epoch: smos.Epoch = 0,
    final_statistics: smos.LayoutStats = .{ .segments = 0, .segment_records = 0, .retained_row_versions = 0, .delta_records = 0 },
};

/// Requested bytes held by each configuration at a checkpoint.
const MemoryPoint = struct {
    update_batches_applied: usize,
    live_edges: usize,
    base_delta_nocompact: usize,
    base_delta_compact: usize,
    gapped: usize,
    kernel_nocompact: usize,
    kernel_compact: usize,
};

const Correctness = struct {
    start_epoch: smos.Epoch,
    planned_sampled_listings: usize,
    planned_swept_listings: usize,
    sampled_records: usize,
    swept_records_at_end: usize,
    checkpoints: usize,
    configurations: [configuration_count]ConfigurationCheck,
    fidelity: [2]Fidelity,
    gapped_structure_failures: usize,
    gapped_edge_count_mismatches: usize,
    gapped_counters: GappedModel.Counters,
    gapped_final_slots: [2]usize,
    memory: []const MemoryPoint,
    read_digest: []const u8,
    sweep_digest: []const u8,
    examples: []const []const u8,
    passed: bool,
};

/// What pass C establishes for the timed and traced runs to reproduce.
const Expected = struct {
    read_digest: u64,
    sweep_digest: u64,
    sampled_records: usize,
    swept_records: usize,
    batch_digests: []const u64,
    /// The capacity each layout's reused output buffer reached in pass C, which made
    /// every listing the timed runs make.
    listing_capacity: [layout_count]usize,
};

const Live = struct {
    reference: *layouts.Reference,
    models: [2]*BaseDeltaModel,
    gapped: *GappedModel,
    kernels: [2]*smos.KernelStore,
};

fn openViews(live: Live, budget: u32) ![2]smos.View {
    var first = try live.kernels[0].openViewWithBudget(budget);
    errdefer live.kernels[0].closeView(&first) catch {};
    return .{ first, try live.kernels[1].openViewWithBudget(budget) };
}

fn closeViews(live: Live, views: *[2]smos.View) !void {
    for (live.kernels, views) |store, *view| try store.closeView(view);
}

/// Pass C for one size: builds the reference, the three layouts, and two Kernel stores
/// from the workload and compares them as the protocol's correctness field describes.
const Checker = struct {
    allocator: Allocator,
    text: Allocator,
    protocol: *const Protocol,
    size: SizeSpec,
    workload: *const Workload,
    counting: [configuration_count]layouts.CountingAllocator,
    checks: [configuration_count]ConfigurationCheck,
    fidelity: [2]Fidelity,
    batch_digests: []u64,
    listings: [layout_count]Listing = .{ .empty, .empty, .empty },
    listing_capacity: [layout_count]usize = @splat(0),
    start_epoch: smos.Epoch = 0,
    structure_failures: usize = 0,
    edge_count_mismatches: usize = 0,
    sampled_records: usize = 0,
    swept_records: usize = 0,
    read_digest: u64 = layouts.digest_seed,
    sweep_digest: u64 = layouts.digest_seed,
    checkpoints: usize = 0,
    gapped_counters: GappedModel.Counters = .{},
    gapped_slots: [2]usize = .{ 0, 0 },
    memory: std.ArrayListUnmanaged(MemoryPoint) = .empty,
    examples: std.ArrayListUnmanaged([]const u8) = .empty,

    fn init(allocator: Allocator, text: Allocator, protocol: *const Protocol, size: SizeSpec, workload: *const Workload) !Checker {
        var checker: Checker = .{
            .allocator = allocator,
            .text = text,
            .protocol = protocol,
            .size = size,
            .workload = workload,
            .counting = @splat(.init(allocator)),
            .checks = undefined,
            .fidelity = .{
                .{ .model = "base_delta_nocompact", .kernel = "kernel_nocompact" },
                .{ .model = "base_delta_compact", .kernel = "kernel_compact" },
            },
            .batch_digests = try text.alloc(u64, workload.updateBatches()),
        };
        for (&checker.checks, 0..) |*check, index|
            check.* = .{ .configuration = @tagName(@as(Configuration, @enumFromInt(index))) };
        return checker;
    }

    fn note(self: *Checker, comptime format: []const u8, args: anytype) !void {
        if (self.examples.items.len >= max_examples) return;
        const body = try std.fmt.allocPrint(self.text, format, args);
        try self.examples.append(self.text, try std.fmt.allocPrint(self.text, "{s}: {s}", .{ self.size.name, body }));
    }

    fn apply(live: Live, updates: []const layouts.Update) !void {
        try live.reference.applyBatch(updates);
        for (live.models) |model| try model.applyBatch(updates);
        try live.gapped.applyBatch(updates);
        for (live.kernels) |store| _ = try layouts.kernelApplyBatch(store, updates);
    }

    fn checkEpochs(self: *Checker, live: Live, stage: []const u8, batch: usize) !void {
        for (&self.fidelity, live.models, live.kernels) |*fidelity, model, store| {
            fidelity.epoch_checks += 1;
            if (model.epoch == store.epoch) continue;
            fidelity.epoch_mismatches += 1;
            try self.note("{s} is at epoch {d} and {s} at {d} ({s} {d})", .{ fidelity.model, model.epoch, fidelity.kernel, store.epoch, stage, batch });
        }
    }

    fn compareCompaction(self: *Checker, fidelity: *Fidelity, model: bool, kernel: bool, batch: usize) !void {
        fidelity.compaction_steps_compared += 1;
        if (model) fidelity.compacting_steps += 1;
        if (model == kernel) return;
        fidelity.compaction_decision_mismatches += 1;
        try self.note("{s} compacted: {}, {s} compacted: {} (after update batch {d})", .{ fidelity.model, model, fidelity.kernel, kernel, batch });
    }

    fn listAll(
        self: *Checker,
        live: Live,
        views: [2]smos.View,
        object: layouts.ObjectId,
        direction: Direction,
        swept: bool,
        batch: usize,
    ) !void {
        const stage = if (swept) "sweep after update batches" else "sampled read after update batch";
        const expected = live.reference.list(object, direction);
        for (live.models, self.listings[0..2]) |model, *listing| try model.list(self.allocator, listing, object, direction);
        try live.gapped.list(self.allocator, &self.listings[2], object, direction);
        var kernel_listings: [2]Listing = .{ .empty, .empty };
        defer for (live.kernels, &kernel_listings) |store, *listing| listing.deinit(store.allocator);
        for (live.kernels, views, &kernel_listings) |store, view, *listing|
            listing.* = try store.neighborsDirected(view, object, null, direction);
        const results = [configuration_count][]const EdgeRecord{
            self.listings[0].items,
            self.listings[1].items,
            self.listings[2].items,
            kernel_listings[0].items,
            kernel_listings[1].items,
        };
        for (&self.checks, results) |*check, result| {
            if (swept) check.swept_listings += 1 else check.sampled_listings += 1;
            if (layouts.sameListing(expected, result)) continue;
            check.reference_mismatches += 1;
            try self.note("{s} listed {d} edges for object {d} {s} and the reference {d} ({s} {d})", .{
                check.configuration, result.len, object, @tagName(direction), expected.len, stage, batch,
            });
        }
        for (&self.fidelity, 0..) |*fidelity, index| {
            fidelity.listings_compared += 1;
            if (layouts.identicalListing(results[3 + index], results[index])) continue;
            fidelity.listing_mismatches += 1;
            try self.note("{s} and {s} differ for object {d} {s} ({s} {d})", .{
                fidelity.model, fidelity.kernel, object, @tagName(direction), stage, batch,
            });
        }
    }

    fn checkpoint(self: *Checker, live: Live, applied: usize) !void {
        self.checkpoints += 1;
        try self.memory.append(self.text, .{
            .update_batches_applied = applied,
            .live_edges = live.reference.live,
            .base_delta_nocompact = self.counting[0].live,
            .base_delta_compact = self.counting[1].live,
            .gapped = self.counting[2].live,
            .kernel_nocompact = self.counting[3].live,
            .kernel_compact = self.counting[4].live,
        });
        for (&self.fidelity, live.models, live.kernels) |*fidelity, model, store| {
            fidelity.statistics_checks += 1;
            const expected = store.layoutStats();
            const actual = model.stats();
            if (std.meta.eql(expected, actual)) continue;
            fidelity.statistics_mismatches += 1;
            try self.note("{s} statistics {any} differ from {s} {any} (checkpoint after {d} update batches)", .{
                fidelity.model, actual, fidelity.kernel, expected, applied,
            });
        }
        live.gapped.checkInvariants() catch {
            self.structure_failures += 1;
            try self.note("the gapped arrays fail their structure check (checkpoint after {d} update batches)", .{applied});
        };
        if (live.gapped.edges() != live.reference.live) {
            self.edge_count_mismatches += 1;
            try self.note("gapped holds {d} edges and the reference {d} (checkpoint after {d} update batches)", .{
                live.gapped.edges(), live.reference.live, applied,
            });
        }
        var views = try openViews(live, self.protocol.kernel_view_budget);
        errdefer closeViews(live, &views) catch {};
        var digest = layouts.digest_seed;
        var records: usize = 0;
        for (1..self.size.objects + 1) |object| {
            for (layouts.directions) |direction| {
                const expected = live.reference.list(object, direction);
                digest = layouts.foldListing(digest, expected);
                records += expected.len;
                try self.listAll(live, views, object, direction, true, applied);
            }
        }
        try closeViews(live, &views);
        self.sweep_digest = digest;
        self.swept_records = records;
    }

    fn run(self: *Checker) !void {
        const objects = self.size.objects;
        const workload = self.workload;
        const protocol = self.protocol;
        var kernel_nocompact = try smos.KernelStore.init(self.counting[3].allocator());
        defer kernel_nocompact.deinit();
        var kernel_compact = try smos.KernelStore.init(self.counting[4].allocator());
        defer kernel_compact.deinit();
        const start = try layouts.kernelCreateObjects(&kernel_nocompact, objects, protocol.object_chunk);
        if (try layouts.kernelCreateObjects(&kernel_compact, objects, protocol.object_chunk) != start)
            return error.UnexpectedEpoch;
        self.start_epoch = start;
        var model_nocompact = try BaseDeltaModel.init(self.counting[0].allocator(), objects, start, null, &null_tracer);
        defer model_nocompact.deinit();
        var model_compact = try BaseDeltaModel.init(self.counting[1].allocator(), objects, start, protocol.compaction, &null_tracer);
        defer model_compact.deinit();
        var gapped = try GappedModel.init(self.counting[2].allocator(), objects, start, &null_tracer);
        defer gapped.deinit();
        var reference = try layouts.Reference.init(self.allocator, objects);
        defer reference.deinit();
        defer for (&self.listings) |*listing| listing.deinit(self.allocator);
        const live: Live = .{
            .reference = &reference,
            .models = .{ &model_nocompact, &model_compact },
            .gapped = &gapped,
            .kernels = .{ &kernel_nocompact, &kernel_compact },
        };

        for (0..workload.loadBatches()) |batch| {
            try apply(live, workload.loadBatch(batch));
            try self.checkEpochs(live, "after load batch", batch + 1);
        }
        const all = layouts.compactAllPolicy(objects);
        for (&self.fidelity, live.models, live.kernels) |*fidelity, model, store|
            try self.compareCompaction(fidelity, try model.compactAll(), (try store.compactStep(all)) != null, 0);
        try self.checkEpochs(live, "after compacting the load phase", 0);
        try self.checkpoint(live, 0);

        const batches = workload.updateBatches();
        var share: usize = 1;
        for (0..batches) |batch| {
            const applied = batch + 1;
            try apply(live, workload.updateBatch(batch));
            try self.checkEpochs(live, "after update batch", applied);
            try self.compareCompaction(
                &self.fidelity[1],
                try model_compact.compactStep(),
                (try kernel_compact.compactStep(protocol.compaction)) != null,
                applied,
            );
            try self.checkEpochs(live, "after the compaction step following update batch", applied);
            var views = try openViews(live, protocol.kernel_view_budget);
            errdefer closeViews(live, &views) catch {};
            for (workload.batchReads(batch)) |read| {
                const expected = reference.list(read.object, read.direction);
                self.read_digest = layouts.foldListing(self.read_digest, expected);
                self.sampled_records += expected.len;
                try self.listAll(live, views, read.object, read.direction, false, applied);
            }
            try closeViews(live, &views);
            self.batch_digests[batch] = self.read_digest;
            var at_checkpoint = false;
            while (share <= protocol.checkpoints and share * batches / protocol.checkpoints <= applied) : (share += 1) {
                if (share * batches / protocol.checkpoints == applied) at_checkpoint = true;
            }
            if (at_checkpoint) try self.checkpoint(live, applied);
        }
        for (&self.fidelity, live.kernels) |*fidelity, store| {
            fidelity.final_epoch = store.epoch;
            fidelity.final_statistics = store.layoutStats();
        }
        self.gapped_counters = gapped.counters;
        self.gapped_slots = gapped.capacities();
        for (&self.listing_capacity, self.listings) |*capacity, listing| capacity.* = listing.capacity;
    }

    fn finish(self: *Checker) !Correctness {
        const final = self.memory.items[self.memory.items.len - 1];
        const final_bytes = [configuration_count]usize{
            final.base_delta_nocompact, final.base_delta_compact, final.gapped, final.kernel_nocompact, final.kernel_compact,
        };
        const planned_sampled = self.workload.reads.len;
        const planned_swept = self.checkpoints * 2 * @as(usize, self.size.objects);
        const batches = self.workload.updateBatches();
        const planned_epoch_checks = self.workload.loadBatches() + 1 + 2 * batches;
        const planned_steps = [2]usize{ 1, 1 + batches };
        var passed = self.structure_failures == 0 and self.edge_count_mismatches == 0 and
            self.checkpoints == self.protocol.checkpoints + 1;
        for (&self.checks, self.counting, final_bytes) |*check, counter, bytes| {
            check.final_bytes = bytes;
            check.final_bytes_per_live_edge = if (final.live_edges == 0) 0 else @as(f64, @floatFromInt(bytes)) / @as(f64, @floatFromInt(final.live_edges));
            check.peak_bytes = counter.peak;
            check.unreleased_bytes = counter.live;
            if (check.reference_mismatches != 0 or check.unreleased_bytes != 0 or check.sampled_listings != planned_sampled or
                check.swept_listings != planned_swept)
                passed = false;
        }
        for (self.fidelity, planned_steps) |fidelity, steps| {
            if (fidelity.listing_mismatches != 0 or fidelity.epoch_mismatches != 0 or fidelity.statistics_mismatches != 0 or
                fidelity.compaction_decision_mismatches != 0 or fidelity.listings_compared != planned_sampled + planned_swept or
                fidelity.statistics_checks != self.checkpoints or fidelity.epoch_checks != planned_epoch_checks or
                fidelity.compaction_steps_compared != steps)
                passed = false;
        }
        return .{
            .start_epoch = self.start_epoch,
            .planned_sampled_listings = planned_sampled,
            .planned_swept_listings = planned_swept,
            .sampled_records = self.sampled_records,
            .swept_records_at_end = self.swept_records,
            .checkpoints = self.checkpoints,
            .configurations = self.checks,
            .fidelity = self.fidelity,
            .gapped_structure_failures = self.structure_failures,
            .gapped_edge_count_mismatches = self.edge_count_mismatches,
            .gapped_counters = self.gapped_counters,
            .gapped_final_slots = self.gapped_slots,
            .memory = self.memory.items,
            .read_digest = try hex(self.text, self.read_digest),
            .sweep_digest = try hex(self.text, self.sweep_digest),
            .examples = self.examples.items,
            .passed = passed,
        };
    }

    fn expectation(self: *const Checker) Expected {
        return .{
            .read_digest = self.read_digest,
            .sweep_digest = self.sweep_digest,
            .sampled_records = self.sampled_records,
            .swept_records = self.swept_records,
            .batch_digests = self.batch_digests,
            .listing_capacity = self.listing_capacity,
        };
    }
};

const SizeCheck = struct { correctness: Correctness, expected: Expected };

fn checkSize(allocator: Allocator, text: Allocator, protocol: *const Protocol, size: SizeSpec, workload: *const Workload) !SizeCheck {
    var checker = try Checker.init(allocator, text, protocol, size, workload);
    try checker.run();
    return .{ .correctness = try checker.finish(), .expected = checker.expectation() };
}

fn hex(text: Allocator, value: u64) ![]const u8 {
    return std.fmt.allocPrint(text, "{x:0>16}", .{value});
}

fn Model(comptime layout: Layout, comptime Tracer: type) type {
    return if (layout == .gapped) layouts.Gapped(Tracer) else layouts.BaseDelta(Tracer);
}

fn initModel(comptime layout: Layout, comptime Tracer: type, allocator: Allocator, protocol: *const Protocol, objects: usize, tracer: *Tracer) !Model(layout, Tracer) {
    if (layout == .gapped) return layouts.Gapped(Tracer).init(allocator, objects, 0, tracer);
    const policy: ?smos.CompactionPolicy = if (layout == .base_delta_compact) protocol.compaction else null;
    return layouts.BaseDelta(Tracer).init(allocator, objects, 0, policy, tracer);
}

/// Nanoseconds of one timed run, summed over its per-batch segments.
const Run = struct {
    load_ns: u64 = 0,
    update_ns: u64 = 0,
    compaction_ns: u64 = 0,
    read_ns: u64 = 0,
    sweep_ns: u64 = 0,
    short_segments: usize = 0,
};

const TimedRun = struct { run: Run, read_digest: u64, sweep_digest: u64, buffer_grew: bool };

/// One timed run of one layout: the load phase and its full compaction, then per update
/// batch the batch, the compaction step, and the batch's reads, then a sweep of every row.
fn timedRun(comptime layout: Layout, allocator: Allocator, protocol: *const Protocol, workload: *const Workload, objects: usize, expected: Expected) !TimedRun {
    var model = try initModel(layout, NullTracer, allocator, protocol, objects, &null_tracer);
    defer model.deinit();
    // The output buffer is reserved and touched before timing, so no timed listing
    // allocates or first-touches it. The capacity is checked against the reservation
    // when the timer starts and against that starting capacity at the end, because an
    // unreserved buffer can grow back to the reserved capacity by the same steps.
    var listing: Listing = .empty;
    defer listing.deinit(allocator);
    const reserved = expected.listing_capacity[@intFromEnum(layout)];
    try listing.ensureTotalCapacityPrecise(allocator, reserved);
    @memset(listing.allocatedSlice(), std.mem.zeroes(EdgeRecord));
    var run: Run = .{};
    var read_digest = layouts.digest_seed;
    var sweep_digest = layouts.digest_seed;
    const start_capacity = listing.capacity;
    var timer = try std.time.Timer.start();

    const load_start = timer.read();
    for (0..workload.loadBatches()) |batch| try model.applyBatch(workload.loadBatch(batch));
    if (layout != .gapped) _ = try model.compactAll();
    run.load_ns = timer.read() - load_start;

    for (0..workload.updateBatches()) |batch| {
        const update_start = timer.read();
        try model.applyBatch(workload.updateBatch(batch));
        const compaction_start = timer.read();
        if (layout == .base_delta_compact) _ = try model.compactStep();
        const read_start = timer.read();
        for (workload.batchReads(batch)) |read| {
            try model.list(allocator, &listing, read.object, read.direction);
            read_digest = layouts.foldListing(read_digest, listing.items);
        }
        const read_end = timer.read();
        run.update_ns += read_start - update_start;
        if (layout == .base_delta_compact) run.compaction_ns += read_start - compaction_start;
        run.read_ns += read_end - read_start;
        if (read_start - update_start < protocol.min_timed_segment_ns) run.short_segments += 1;
        if (read_end - read_start < protocol.min_timed_segment_ns) run.short_segments += 1;
    }

    const sweep_start = timer.read();
    for (1..objects + 1) |object| {
        for (layouts.directions) |direction| {
            try model.list(allocator, &listing, object, direction);
            sweep_digest = layouts.foldListing(sweep_digest, listing.items);
        }
    }
    run.sweep_ns = timer.read() - sweep_start;
    const buffer_grew = start_capacity != reserved or listing.capacity != start_capacity;
    return .{ .run = run, .read_digest = read_digest, .sweep_digest = sweep_digest, .buffer_grew = buffer_grew };
}

const Range = struct { median: f64, min: f64, max: f64 };

fn range(values: []f64) Range {
    std.mem.sort(f64, values, {}, std.sort.asc(f64));
    const middle = values.len / 2;
    const median = if (values.len % 2 == 1) values[middle] else (values[middle - 1] + values[middle]) / 2;
    return .{ .median = median, .min = values[0], .max = values[values.len - 1] };
}

fn perSecond(count: usize, ns: u64) f64 {
    return @as(f64, @floatFromInt(count)) * 1e9 / @as(f64, @floatFromInt(@max(ns, 1)));
}

const LayoutTiming = struct {
    configuration: []const u8,
    load_edges_per_second: Range,
    updates_per_second: Range,
    updates_per_second_excluding_compaction: Range,
    compaction_share_of_update_time: Range,
    listings_per_second: Range,
    listed_records_per_second: Range,
    swept_records_per_second: Range,
    short_segments: usize,
    digest_mismatches: usize,
    /// Runs, warm-up included, whose output buffer grew during timing.
    buffer_growths: usize,
    runs: []const Run,
};

const Metric = enum { load, update, update_only, share, listings, records, swept };

fn metricValue(metric: Metric, run: Run, workload: *const Workload, expected: Expected) f64 {
    return switch (metric) {
        .load => perSecond(workload.load.len, run.load_ns),
        .update => perSecond(workload.updates.len, run.update_ns),
        .update_only => perSecond(workload.updates.len, run.update_ns - run.compaction_ns),
        .share => @as(f64, @floatFromInt(run.compaction_ns)) / @as(f64, @floatFromInt(@max(run.update_ns, 1))),
        .listings => perSecond(workload.reads.len, run.read_ns),
        .records => perSecond(expected.sampled_records, run.read_ns),
        .swept => perSecond(expected.swept_records, run.sweep_ns),
    };
}

fn summarize(text: Allocator, layout: Layout, runs: []const Run, digest_mismatches: usize, buffer_growths: usize, workload: *const Workload, expected: Expected) !LayoutTiming {
    const values = try text.alloc(f64, runs.len);
    var ranges: std.EnumArray(Metric, Range) = undefined;
    var short: usize = 0;
    for (runs) |run| short += run.short_segments;
    for (std.enums.values(Metric)) |metric| {
        for (runs, values) |run, *value| value.* = metricValue(metric, run, workload, expected);
        ranges.set(metric, range(values));
    }
    return .{
        .configuration = @tagName(layout),
        .load_edges_per_second = ranges.get(.load),
        .updates_per_second = ranges.get(.update),
        .updates_per_second_excluding_compaction = ranges.get(.update_only),
        .compaction_share_of_update_time = ranges.get(.share),
        .listings_per_second = ranges.get(.listings),
        .listed_records_per_second = ranges.get(.records),
        .swept_records_per_second = ranges.get(.swept),
        .short_segments = short,
        .digest_mismatches = digest_mismatches,
        .buffer_growths = buffer_growths,
        .runs = runs,
    };
}

/// Pass T for one size: warm-up rounds, then timed rounds, each running every layout
/// once, with the first layout of a round rotating by one each round.
fn timeSize(
    allocator: Allocator,
    text: Allocator,
    protocol: *const Protocol,
    workload: *const Workload,
    objects: usize,
    expected: Expected,
    warmup: usize,
    repetitions: usize,
) ![layout_count]LayoutTiming {
    var runs: [layout_count][]Run = undefined;
    for (&runs) |*slot| slot.* = try text.alloc(Run, repetitions);
    var mismatches: [layout_count]usize = @splat(0);
    var growths: [layout_count]usize = @splat(0);
    for (0..warmup + repetitions) |round| {
        for (0..layout_count) |offset| {
            const layout: Layout = @enumFromInt((round + offset) % layout_count);
            const timed = switch (layout) {
                inline else => |value| try timedRun(value, allocator, protocol, workload, objects, expected),
            };
            if (timed.read_digest != expected.read_digest or timed.sweep_digest != expected.sweep_digest)
                mismatches[@intFromEnum(layout)] += 1;
            if (timed.buffer_grew) growths[@intFromEnum(layout)] += 1;
            if (round >= warmup) runs[@intFromEnum(layout)][round - warmup] = timed.run;
        }
    }
    var result: [layout_count]LayoutTiming = undefined;
    for (&result, runs, mismatches, growths, 0..) |*timing, layout_runs, count, grew, index|
        timing.* = try summarize(text, @enumFromInt(index), layout_runs, count, grew, workload, expected);
    return result;
}

const Verdict = enum { supported, contradicted, inconclusive };

/// The protocol's range rule for the hypothesis that `a` exceeds `b`.
fn judge(a: Range, b: Range) Verdict {
    if (a.min > b.max) return .supported;
    if (a.max < b.min) return .contradicted;
    return .inconclusive;
}

const Hypothesis = struct {
    id: []const u8,
    statement: []const u8,
    a: []const u8,
    a_range: Range,
    b: []const u8,
    b_range: Range,
    verdict: []const u8,
};

const HypothesisSet = struct {
    hypotheses: [5]Hypothesis,
    /// Null when the build's timings are not interpreted.
    decision_met: ?bool,
    failed: []const []const u8,
};

fn judgeSize(text: Allocator, size: []const u8, timings: *const [layout_count]LayoutTiming, interpreted: bool) !HypothesisSet {
    const nocompact = &timings[@intFromEnum(Layout.base_delta_nocompact)];
    const compact = &timings[@intFromEnum(Layout.base_delta_compact)];
    const gapped = &timings[@intFromEnum(Layout.gapped)];
    const Spec = struct { id: []const u8, statement: []const u8, a: *const LayoutTiming, b: *const LayoutTiming, listings: bool };
    const specs = [_]Spec{
        .{ .id = "H1a", .statement = "base_delta_nocompact updates per second exceed gapped's", .a = nocompact, .b = gapped, .listings = false },
        .{ .id = "H1b", .statement = "base_delta_compact updates per second, compaction included, exceed gapped's", .a = compact, .b = gapped, .listings = false },
        .{ .id = "H2", .statement = "base_delta_compact listings per second exceed gapped's (the decision rule requires only that this is not contradicted)", .a = compact, .b = gapped, .listings = true },
        .{ .id = "H3", .statement = "base_delta_compact listings per second exceed base_delta_nocompact's", .a = compact, .b = nocompact, .listings = true },
        .{ .id = "H4", .statement = "base_delta_nocompact updates per second exceed base_delta_compact's, compaction included", .a = nocompact, .b = compact, .listings = false },
    };
    var set: HypothesisSet = .{ .hypotheses = undefined, .decision_met = null, .failed = &.{} };
    var verdicts: [specs.len]Verdict = undefined;
    for (specs, &set.hypotheses, &verdicts) |spec, *hypothesis, *verdict| {
        const a = if (spec.listings) spec.a.listings_per_second else spec.a.updates_per_second;
        const b = if (spec.listings) spec.b.listings_per_second else spec.b.updates_per_second;
        verdict.* = judge(a, b);
        hypothesis.* = .{
            .id = spec.id,
            .statement = spec.statement,
            .a = spec.a.configuration,
            .a_range = a,
            .b = spec.b.configuration,
            .b_range = b,
            .verdict = if (interpreted) @tagName(verdict.*) else "not interpreted",
        };
    }
    if (!interpreted) return set;
    var failed: std.ArrayListUnmanaged([]const u8) = .empty;
    if (verdicts[0] != .supported) try failed.append(text, try std.fmt.allocPrint(text, "{s} H1a {s}", .{ size, @tagName(verdicts[0]) }));
    if (verdicts[1] != .supported) try failed.append(text, try std.fmt.allocPrint(text, "{s} H1b {s}", .{ size, @tagName(verdicts[1]) }));
    if (verdicts[2] == .contradicted) try failed.append(text, try std.fmt.allocPrint(text, "{s} H2 contradicted", .{size}));
    set.decision_met = failed.items.len == 0;
    set.failed = failed.items;
    return set;
}

const TraceResult = struct {
    configuration: []const u8,
    file: []const u8,
    sha256: []const u8,
    batches: usize,
    summary: TraceRecorder.Summary,
    identical_on_repeat: bool,
    digests_match: bool,
    phases_recorded: bool,
};

const TraceText = struct { text: []u8, summary: TraceRecorder.Summary, digests_match: bool };

/// Pass M for one layout: the first `trace_batches` update batches after an untraced
/// load phase.
fn traceRun(comptime layout: Layout, allocator: Allocator, protocol: *const Protocol, workload: *const Workload, objects: usize, expected: Expected) !TraceText {
    var recorder = TraceRecorder.init(allocator);
    defer recorder.deinit();
    var model = try initModel(layout, TraceRecorder, allocator, protocol, objects, &recorder);
    defer model.deinit();
    var listing: Listing = .empty;
    defer listing.deinit(allocator);
    for (0..workload.loadBatches()) |batch| try model.applyBatch(workload.loadBatch(batch));
    if (layout != .gapped) _ = try model.compactAll();
    recorder.active = true;
    var digest = layouts.digest_seed;
    var digests_match = true;
    for (0..protocol.trace_batches) |batch| {
        recorder.phase = .update;
        try model.applyBatch(workload.updateBatch(batch));
        if (layout == .base_delta_compact) {
            recorder.phase = .compaction;
            _ = try model.compactStep();
        }
        recorder.phase = .read;
        for (workload.batchReads(batch)) |read| {
            try model.list(allocator, &listing, read.object, read.direction);
            digest = layouts.foldListing(digest, listing.items);
        }
        if (digest != expected.batch_digests[batch]) digests_match = false;
    }
    recorder.active = false;
    const summary = recorder.summary();
    return .{ .text = try recorder.text.toOwnedSlice(allocator), .summary = summary, .digests_match = digests_match };
}

/// Traces every layout twice and writes the first trace of each to its file, if any.
fn traceLayouts(
    allocator: Allocator,
    text: Allocator,
    protocol: *const Protocol,
    workload: *const Workload,
    objects: usize,
    expected: Expected,
    files: []const std.fs.File,
    paths: []const []const u8,
) ![layout_count]TraceResult {
    var results: [layout_count]TraceResult = undefined;
    inline for (comptime std.enums.values(Layout), 0..) |layout, index| {
        const first = try traceRun(layout, allocator, protocol, workload, objects, expected);
        defer allocator.free(first.text);
        const second = try traceRun(layout, allocator, protocol, workload, objects, expected);
        defer allocator.free(second.text);
        const digest = sha256(first.text);
        if (files.len > 0) {
            try files[index].writeAll(first.text);
            try files[index].sync();
        }
        const summary = first.summary;
        results[index] = .{
            .configuration = @tagName(layout),
            .file = if (paths.len > 0) paths[index] else "",
            .sha256 = try text.dupe(u8, &digest),
            .batches = protocol.trace_batches,
            .summary = summary,
            .identical_on_repeat = std.mem.eql(u8, first.text, second.text),
            .digests_match = first.digests_match and second.digests_match,
            .phases_recorded = summary.update.writes > 0 and summary.read.reads > 0 and
                (layout != .base_delta_compact or summary.compaction.writes > 0),
        };
    }
    return results;
}

fn sha256(bytes: []const u8) [64]u8 {
    var digest: [32]u8 = undefined;
    std.crypto.hash.sha2.Sha256.hash(bytes, &digest, .{});
    return std.fmt.bytesToHex(digest, .lower);
}

const Environment = struct {
    pin_cpu: u32,
    affinity_set: bool,
    priority_raised: bool,
    timer_frequency_hz: ?u64,
    workstation_isolated: bool,
};

const windows = std.os.windows;
const HIGH_PRIORITY_CLASS: windows.DWORD = 0x80;
extern "kernel32" fn SetThreadAffinityMask(thread: windows.HANDLE, mask: usize) callconv(.winapi) usize;
extern "kernel32" fn SetPriorityClass(process: windows.HANDLE, class: windows.DWORD) callconv(.winapi) windows.BOOL;

/// Raises the process priority and pins the calling thread, on Windows only. Nothing
/// else on the workstation is controlled.
fn controlEnvironment(protocol: *const Protocol) Environment {
    var environment: Environment = .{
        .pin_cpu = protocol.pin_cpu,
        .affinity_set = false,
        .priority_raised = false,
        .timer_frequency_hz = null,
        .workstation_isolated = false,
    };
    if (builtin.os.tag != .windows) return environment;
    environment.priority_raised = SetPriorityClass(windows.GetCurrentProcess(), HIGH_PRIORITY_CLASS) != 0;
    environment.affinity_set = SetThreadAffinityMask(windows.GetCurrentThread(), @as(usize, 1) << @intCast(protocol.pin_cpu)) != 0;
    environment.timer_frequency_hz = windows.QueryPerformanceFrequency();
    return environment;
}

const MemoryEntry = struct { configuration: []const u8, bytes: f64 };

const SizeResult = struct {
    size: []const u8,
    objects: u32,
    load_edges: usize,
    updates: usize,
    inserts: usize,
    removals: usize,
    final_live_edges: usize,
    load_batches: usize,
    update_batches: usize,
    sampled_listings: usize,
    correctness: Correctness,
    timing: [layout_count]LayoutTiming,
    hypotheses: [5]Hypothesis,
    bytes_per_live_edge: [configuration_count]MemoryEntry,
    decision_met: ?bool,
    failed_hypotheses: []const []const u8,
};

fn referenceMismatches(correctness: Correctness) usize {
    var total: usize = 0;
    for (correctness.configurations) |configuration| total += configuration.reference_mismatches;
    for (correctness.fidelity) |fidelity| total += fidelity.listing_mismatches;
    return total;
}

pub fn main() !void {
    var gpa: std.heap.GeneralPurposeAllocator(.{}) = .init;
    defer std.debug.assert(gpa.deinit() == .ok);
    const allocator = gpa.allocator();
    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);
    if (args.len != 2) {
        std.debug.print("Usage: zig build evaluate-layout -Doptimize=ReleaseFast -- <new-result.json>\n", .{});
        return error.InvalidArguments;
    }
    const parsed = try std.json.parseFromSlice(Protocol, allocator, protocol_bytes, .{});
    defer parsed.deinit();
    const protocol = &parsed.value;
    try protocol.validate();
    // Refuse to overwrite a report or a trace before doing any work.
    if (std.fs.path.dirname(args[1])) |directory| try std.fs.cwd().makePath(directory);
    const file = try std.fs.cwd().createFile(args[1], .{ .exclusive = true });
    defer file.close();
    var text_arena = std.heap.ArenaAllocator.init(allocator);
    defer text_arena.deinit();
    const text = text_arena.allocator();
    var trace_files: [layout_count]std.fs.File = undefined;
    var trace_paths: [layout_count][]const u8 = undefined;
    var opened: usize = 0;
    defer for (trace_files[0..opened]) |trace_file| trace_file.close();
    for (&trace_files, &trace_paths, 0..) |*trace_file, *path, index| {
        path.* = try std.fmt.allocPrint(text, "{s}.{s}.trace", .{ args[1], @tagName(@as(Layout, @enumFromInt(index))) });
        trace_file.* = try std.fs.cwd().createFile(path.*, .{ .exclusive = true });
        opened += 1;
    }

    const interpreted = builtin.mode == .ReleaseFast;
    const warmup: usize = if (builtin.mode == .Debug) 0 else protocol.warmup;
    const repetitions: usize = if (builtin.mode == .Debug) 1 else protocol.repetitions;
    var timer = try std.time.Timer.start();

    const workloads = try text.alloc(Workload, protocol.sizes.len);
    var generated: usize = 0;
    defer for (workloads[0..generated]) |*workload| workload.deinit(allocator);
    for (workloads, 0..) |*workload, index| {
        workload.* = try layouts.generateWorkload(allocator, protocol.workloadOptions(index));
        generated += 1;
    }

    // Pass C.
    const checks = try text.alloc(SizeCheck, protocol.sizes.len);
    for (protocol.sizes, workloads, checks) |size, *workload, *check| {
        check.* = try checkSize(allocator, text, protocol, size, workload);
        std.debug.print("Pass C {s}: {s} ({d} ms)\n", .{ size.name, if (check.correctness.passed) "passed" else "FAILED", timer.read() / std.time.ns_per_ms });
    }
    const correctness_ns = timer.read();

    // Pass T.
    const environment = controlEnvironment(protocol);
    const timings = try text.alloc([layout_count]LayoutTiming, protocol.sizes.len);
    for (protocol.sizes, workloads, checks, timings) |size, *workload, check, *timing| {
        timing.* = try timeSize(std.heap.smp_allocator, text, protocol, workload, size.objects, check.expected, warmup, repetitions);
        std.debug.print("Pass T {s}: done ({d} ms)\n", .{ size.name, timer.read() / std.time.ns_per_ms });
    }
    const timing_ns = timer.read() - correctness_ns;

    // Pass M.
    const traces = try traceLayouts(allocator, text, protocol, &workloads[0], protocol.sizes[0].objects, checks[0].expected, &trace_files, &trace_paths);
    const elapsed_ns = timer.read();

    var passed = true;
    var decision_met = interpreted;
    var failed_hypotheses: std.ArrayListUnmanaged([]const u8) = .empty;
    const results = try text.alloc(SizeResult, protocol.sizes.len);
    for (results, protocol.sizes, workloads, checks, timings) |*result, size, *workload, check, *timing| {
        const set = try judgeSize(text, size.name, timing, interpreted);
        if (!check.correctness.passed) passed = false;
        for (timing) |layout_timing| {
            if (layout_timing.digest_mismatches != 0 or layout_timing.buffer_growths != 0) passed = false;
        }
        if (set.decision_met) |met| {
            if (!met) decision_met = false;
        }
        try failed_hypotheses.appendSlice(text, set.failed);
        result.* = .{
            .size = size.name,
            .objects = size.objects,
            .load_edges = workload.load.len,
            .updates = workload.updates.len,
            .inserts = workload.inserts,
            .removals = workload.removals,
            .final_live_edges = workload.final_live_edges,
            .load_batches = workload.loadBatches(),
            .update_batches = workload.updateBatches(),
            .sampled_listings = workload.reads.len,
            .correctness = check.correctness,
            .timing = timing.*,
            .hypotheses = set.hypotheses,
            .bytes_per_live_edge = undefined,
            .decision_met = set.decision_met,
            .failed_hypotheses = set.failed,
        };
        for (&result.bytes_per_live_edge, check.correctness.configurations) |*entry, configuration|
            entry.* = .{ .configuration = configuration.configuration, .bytes = configuration.final_bytes_per_live_edge };
    }
    for (traces) |trace| {
        if (!trace.identical_on_repeat or !trace.digests_match or !trace.phases_recorded) passed = false;
    }
    const outcome = if (!interpreted) "not interpreted" else if (decision_met) "met" else "not met";

    const protocol_hash = sha256(protocol_bytes);
    const kernel_hash = sha256(@embedFile("root.zig"));
    const layouts_hash = sha256(@embedFile("layouts.zig"));
    const runner_hash = sha256(@embedFile("layout_eval.zig"));
    const report = try std.json.Stringify.valueAlloc(allocator, .{
        .protocol = protocol.protocol,
        .protocol_sha256 = @as([]const u8, &protocol_hash),
        .kernel_source_sha256 = @as([]const u8, &kernel_hash),
        .layouts_source_sha256 = @as([]const u8, &layouts_hash),
        .runner_source_sha256 = @as([]const u8, &runner_hash),
        .timestamp_unix_seconds = std.time.timestamp(),
        .zig_version = builtin.zig_version_string,
        .target_os = @tagName(builtin.os.tag),
        .target_arch = @tagName(builtin.cpu.arch),
        .optimize = @tagName(builtin.mode),
        .logical_cpus = std.Thread.getCpuCount() catch 0,
        .environment = environment,
        .edge_record_bytes = layouts.record_bytes,
        .reference = protocol.reference,
        .scope = protocol.scope,
        .layouts = protocol.layouts,
        .workload = protocol.workload,
        .correctness_definition = protocol.correctness,
        .timing_definition = protocol.timing,
        .hypotheses_definition = protocol.hypotheses,
        .decision_rule = protocol.decision_rule,
        .trace_definition = protocol.trace,
        .environment_definition = protocol.environment,
        .not_run = protocol.not_run,
        .seed = protocol.seed,
        .compaction = protocol.compaction,
        .warmup_rounds = warmup,
        .repetitions = repetitions,
        .timings_interpreted = interpreted,
        .passed = passed,
        .decision_rule_outcome = outcome,
        .failed_hypotheses = failed_hypotheses.items,
        .correctness_ns = correctness_ns,
        .timing_ns = timing_ns,
        .elapsed_ns = elapsed_ns,
        .sizes = results,
        .traces = traces,
    }, .{ .whitespace = .indent_2 });
    defer allocator.free(report);
    try file.writeAll(report);
    try file.writeAll("\n");
    try file.sync();

    std.debug.print("Layout comparison ({s}): {s}\n", .{ @tagName(builtin.mode), if (passed) "passed" else "FAILED" });
    for (results) |result| {
        const t = &result.timing;
        std.debug.print(
            "{s}: {d} sampled listings per configuration, {d} mismatches; median updates/s: nocompact {d:.0}, compact {d:.0}, gapped {d:.0}; median listings/s: nocompact {d:.0}, compact {d:.0}, gapped {d:.0}\n",
            .{
                result.size,
                result.sampled_listings,
                referenceMismatches(result.correctness),
                t[0].updates_per_second.median,
                t[1].updates_per_second.median,
                t[2].updates_per_second.median,
                t[0].listings_per_second.median,
                t[1].listings_per_second.median,
                t[2].listings_per_second.median,
            },
        );
        for (result.hypotheses) |hypothesis| std.debug.print("  {s}: {s}\n", .{ hypothesis.id, hypothesis.verdict });
    }
    for (traces) |trace|
        std.debug.print("Trace {s}: {d} requests, identical on repeat: {}, digests match: {}\n", .{
            trace.configuration, trace.summary.requests, trace.identical_on_repeat, trace.digests_match,
        });
    std.debug.print("Decision rule: {s}\nReport: {s}\n", .{ outcome, args[1] });
    if (!passed) return error.EvaluationFailed;
}

fn testProtocol() !std.json.Parsed(Protocol) {
    const parsed = try std.json.parseFromSlice(Protocol, std.testing.allocator, protocol_bytes, .{});
    errdefer parsed.deinit();
    try parsed.value.validate();
    return parsed;
}

test "a small run is correct, faithful to the Kernel, reproducible, and traced" {
    const allocator = std.testing.allocator;
    const parsed = try testProtocol();
    defer parsed.deinit();
    var protocol = parsed.value;
    const sizes = [_]SizeSpec{.{ .name = "test", .objects = 60, .load_edges = 500, .updates = 400 }};
    protocol.sizes = &sizes;
    protocol.update_batch = 25;
    protocol.load_batch = 50;
    protocol.object_chunk = 16;
    protocol.reads_per_batch = 12;
    protocol.trace_batches = 3;
    protocol.compaction = .{ .delta_fraction = 0.5, .delta_cap = 4, .max_rows = 16 };
    try protocol.validate();
    var arena = std.heap.ArenaAllocator.init(allocator);
    defer arena.deinit();
    const text = arena.allocator();
    var workload = try layouts.generateWorkload(allocator, protocol.workloadOptions(0));
    defer workload.deinit(allocator);

    const check = try checkSize(allocator, text, &protocol, sizes[0], &workload);
    const correctness = check.correctness;
    try std.testing.expect(correctness.passed);
    try std.testing.expectEqual(@as(usize, 0), referenceMismatches(correctness));
    try std.testing.expectEqual(@as(usize, protocol.checkpoints + 1), correctness.checkpoints);
    try std.testing.expect(correctness.fidelity[1].compacting_steps > 0);
    try std.testing.expect(correctness.fidelity[1].final_statistics.delta_records < correctness.fidelity[0].final_statistics.delta_records);
    for (correctness.configurations) |configuration| try std.testing.expectEqual(@as(usize, 0), configuration.unreleased_bytes);

    const timings = try timeSize(allocator, text, &protocol, &workload, sizes[0].objects, check.expected, 0, 2);
    for (timings) |timing| {
        try std.testing.expectEqual(@as(usize, 0), timing.digest_mismatches);
        try std.testing.expectEqual(@as(usize, 0), timing.buffer_growths);
        try std.testing.expectEqual(@as(usize, 2), timing.runs.len);
    }
    // Only base_delta_compact compacts during the update phase.
    for (timings[0].runs) |run| try std.testing.expectEqual(@as(u64, 0), run.compaction_ns);
    for (timings[2].runs) |run| try std.testing.expectEqual(@as(u64, 0), run.compaction_ns);
    const set = try judgeSize(text, "test", &timings, false);
    try std.testing.expectEqual(@as(?bool, null), set.decision_met);
    try std.testing.expectEqualStrings("not interpreted", set.hypotheses[0].verdict);

    const traces = try traceLayouts(allocator, text, &protocol, &workload, sizes[0].objects, check.expected, &.{}, &.{});
    for (traces) |trace| {
        try std.testing.expect(trace.identical_on_repeat and trace.digests_match and trace.phases_recorded);
        try std.testing.expect(trace.summary.requests > 0);
    }
}

test "the range rule and the decision rule" {
    const low: Range = .{ .median = 2, .min = 1, .max = 3 };
    const high: Range = .{ .median = 5, .min = 4, .max = 6 };
    const overlapping: Range = .{ .median = 3, .min = 2.5, .max = 4.5 };
    try std.testing.expectEqual(Verdict.supported, judge(high, low));
    try std.testing.expectEqual(Verdict.contradicted, judge(low, high));
    try std.testing.expectEqual(Verdict.inconclusive, judge(overlapping, high));

    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const make = struct {
        fn timing(updates: Range, listings: Range) LayoutTiming {
            return .{
                .configuration = "",
                .load_edges_per_second = updates,
                .updates_per_second = updates,
                .updates_per_second_excluding_compaction = updates,
                .compaction_share_of_update_time = updates,
                .listings_per_second = listings,
                .listed_records_per_second = listings,
                .swept_records_per_second = listings,
                .short_segments = 0,
                .digest_mismatches = 0,
                .buffer_growths = 0,
                .runs = &.{},
            };
        }
    }.timing;
    // Updates faster on both base-and-delta configurations and listings overlapping: met.
    const met = [layout_count]LayoutTiming{ make(high, overlapping), make(high, overlapping), make(low, high) };
    try std.testing.expectEqual(@as(?bool, true), (try judgeSize(arena.allocator(), "s", &met, true)).decision_met);
    // Listings slower than the gapped array's: H2 is contradicted and the rule is not met.
    const slow_reads = [layout_count]LayoutTiming{ make(high, low), make(high, low), make(low, high) };
    const not_met = try judgeSize(arena.allocator(), "s", &slow_reads, true);
    try std.testing.expectEqual(@as(?bool, false), not_met.decision_met);
    try std.testing.expectEqual(@as(usize, 1), not_met.failed.len);
    // Updates slower with compaction: H1b fails and the rule is not met.
    const slow_compaction = [layout_count]LayoutTiming{ make(high, overlapping), make(overlapping, overlapping), make(low, high) };
    try std.testing.expectEqual(@as(?bool, false), (try judgeSize(arena.allocator(), "s", &slow_compaction, true)).decision_met);
}

test {
    _ = layouts;
}
