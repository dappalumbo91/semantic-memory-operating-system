//! Edge layouts for the Section 14 layout comparison.
//!
//! `BaseDelta` is an in-process model of the Kernel's base-and-delta edge layout
//! (Section 11.15): immutable base segments, per-row delta blocks, UNLINK tombstones, and
//! policy-driven compaction. It reproduces the Kernel's row contents, read order, epochs,
//! and layout statistics without the Kernel's transactions, journal, views, and other
//! indexes, so that the layout itself can be timed. `Gapped` is the alternative named in
//! Section 11.15: a gapped array in the manner of packed compressed sparse row storage
//! (PCSR), with one sentinel per object, edges kept in place in edge-id order, and density
//! bounds that trigger redistribution. Both layouts are generic over a tracer type: with
//! `TraceRecorder` they emit a logical memory-access trace, and with `NullTracer` the
//! tracing code is compiled out.
const std = @import("std");
const smos = @import("smos");

const Allocator = std.mem.Allocator;
pub const EdgeRecord = smos.EdgeRecord;
pub const EdgeId = smos.EdgeId;
pub const ObjectId = smos.ObjectId;
pub const Epoch = smos.Epoch;
pub const Direction = smos.Direction;
pub const CompactionPolicy = smos.CompactionPolicy;
pub const LayoutStats = smos.LayoutStats;

pub const directions = [_]Direction{ .outgoing, .incoming };
pub const record_bytes: u64 = @sizeOf(EdgeRecord);

pub fn indexKey(edge: EdgeRecord, direction: Direction) ObjectId {
    return if (direction == .outgoing) edge.source else edge.target;
}

/// Compares two records on every field except the creation epoch. Compaction steps
/// advance the epoch, so the same edge carries different epochs under different
/// compaction conditions.
pub fn sameEdge(a: EdgeRecord, b: EdgeRecord) bool {
    var left = a;
    var right = b;
    left.creation_epoch = 0;
    right.creation_epoch = 0;
    return std.meta.eql(left, right);
}

pub fn sameListing(a: []const EdgeRecord, b: []const EdgeRecord) bool {
    if (a.len != b.len) return false;
    for (a, b) |left, right| {
        if (!sameEdge(left, right)) return false;
    }
    return true;
}

pub fn identicalListing(a: []const EdgeRecord, b: []const EdgeRecord) bool {
    if (a.len != b.len) return false;
    for (a, b) |left, right| {
        if (!std.meta.eql(left, right)) return false;
    }
    return true;
}

pub const digest_seed: u64 = 0xcbf29ce484222325;

/// Folds one listing's length and edge identifiers into a running digest.
pub fn foldListing(digest: u64, records: []const EdgeRecord) u64 {
    const prime: u64 = 0x100000001b3;
    var value = (digest ^ records.len) *% prime;
    for (records) |record| value = (value ^ record.id) *% prime;
    return value;
}

/// One edge write in a batch. An insert carries the new edge. A removal carries the edge
/// it removes and the identifier UNLINK assigns to its tombstone.
pub const Update = struct {
    tombstone_id: EdgeId = 0,
    edge: EdgeRecord,

    pub fn isRemoval(self: Update) bool {
        return self.tombstone_id != 0;
    }

    /// The record the Kernel commits for this write at `epoch`: the edge itself, or the
    /// tombstone UNLINK stages, which copies the removed edge's endpoints, relation,
    /// strength, and confidence and names the edge it hides.
    pub fn record(self: Update, epoch: Epoch) EdgeRecord {
        if (!self.isRemoval()) {
            var edge = self.edge;
            edge.creation_epoch = epoch;
            return edge;
        }
        return .{
            .id = self.tombstone_id,
            .source = self.edge.source,
            .target = self.edge.target,
            .relation = self.edge.relation,
            .strength = self.edge.strength,
            .confidence = self.edge.confidence,
            .creation_epoch = epoch,
            .tombstone = true,
            .target_edge_id = self.edge.id,
        };
    }
};

/// Wraps an allocator and counts the bytes currently allocated through it, as callers
/// request them. Allocator bookkeeping and alignment padding are not counted.
pub const CountingAllocator = struct {
    child: Allocator,
    live: usize = 0,
    peak: usize = 0,

    pub fn init(child: Allocator) CountingAllocator {
        return .{ .child = child };
    }

    pub fn allocator(self: *CountingAllocator) Allocator {
        return .{ .ptr = self, .vtable = &vtable };
    }

    const vtable: Allocator.VTable = .{ .alloc = alloc, .resize = resize, .remap = remap, .free = free };

    fn change(self: *CountingAllocator, old: usize, new: usize) void {
        self.live = self.live - old + new;
        self.peak = @max(self.peak, self.live);
    }

    fn alloc(context: *anyopaque, len: usize, alignment: std.mem.Alignment, ret_addr: usize) ?[*]u8 {
        const self: *CountingAllocator = @ptrCast(@alignCast(context));
        const result = self.child.rawAlloc(len, alignment, ret_addr) orelse return null;
        self.change(0, len);
        return result;
    }

    fn resize(context: *anyopaque, memory: []u8, alignment: std.mem.Alignment, new_len: usize, ret_addr: usize) bool {
        const self: *CountingAllocator = @ptrCast(@alignCast(context));
        if (!self.child.rawResize(memory, alignment, new_len, ret_addr)) return false;
        self.change(memory.len, new_len);
        return true;
    }

    fn remap(context: *anyopaque, memory: []u8, alignment: std.mem.Alignment, new_len: usize, ret_addr: usize) ?[*]u8 {
        const self: *CountingAllocator = @ptrCast(@alignCast(context));
        const result = self.child.rawRemap(memory, alignment, new_len, ret_addr) orelse return null;
        self.change(memory.len, new_len);
        return result;
    }

    fn free(context: *anyopaque, memory: []u8, alignment: std.mem.Alignment, ret_addr: usize) void {
        const self: *CountingAllocator = @ptrCast(@alignCast(context));
        self.child.rawFree(memory, alignment, ret_addr);
        self.change(memory.len, 0);
    }
};

pub const Phase = enum { update, compaction, read };

/// Compiles tracing out of a layout.
pub const NullTracer = struct {
    pub const enabled = false;
};

/// Records a logical memory-access trace in the memory-trace format that trace-driven
/// DRAM simulators such as Ramulator read: one 64-byte line request per text line, as a
/// hexadecimal address followed by R or W. Addresses are logical. Each structure gets a
/// fresh line-aligned range from a counter when it is allocated or reallocated, so the
/// trace does not depend on the process's real addresses. No cache is modelled; only an
/// immediate repeat of the same line and kind is collapsed into one request.
pub const TraceRecorder = struct {
    pub const enabled = true;
    pub const line_bytes: u64 = 64;
    const first_address: u64 = 0x1000_0000;

    pub const Counts = struct { reads: u64 = 0, writes: u64 = 0 };

    pub const Summary = struct {
        requests: u64,
        reads: u64,
        writes: u64,
        update: Counts,
        compaction: Counts,
        read: Counts,
        distinct_lines: u64,
        /// Requests whose line is next to the previous request's line, in either direction.
        adjacent_requests: u64,
        text_bytes: usize,
    };

    allocator: Allocator,
    active: bool = false,
    phase: Phase = .update,
    next_address: u64 = first_address,
    last_line: ?u64 = null,
    last_write: bool = false,
    adjacent: u64 = 0,
    counts: std.EnumArray(Phase, Counts) = .initFill(.{}),
    lines: std.AutoHashMapUnmanaged(u64, void) = .empty,
    text: std.ArrayListUnmanaged(u8) = .empty,

    pub fn init(allocator: Allocator) TraceRecorder {
        return .{ .allocator = allocator };
    }

    pub fn deinit(self: *TraceRecorder) void {
        self.lines.deinit(self.allocator);
        self.text.deinit(self.allocator);
        self.* = undefined;
    }

    pub fn reserve(self: *TraceRecorder, bytes: u64) u64 {
        const address = self.next_address;
        self.next_address = std.mem.alignForward(u64, address + @max(bytes, 1), line_bytes);
        return address;
    }

    pub fn read(self: *TraceRecorder, address: u64, bytes: u64) !void {
        try self.access(address, bytes, false, false);
    }

    pub fn readBackward(self: *TraceRecorder, address: u64, bytes: u64) !void {
        try self.access(address, bytes, false, true);
    }

    pub fn write(self: *TraceRecorder, address: u64, bytes: u64) !void {
        try self.access(address, bytes, true, false);
    }

    fn access(self: *TraceRecorder, address: u64, bytes: u64, is_write: bool, backward: bool) !void {
        if (!self.active or bytes == 0) return;
        const first = address / line_bytes;
        const last = (address + bytes - 1) / line_bytes;
        var step: u64 = 0;
        while (step <= last - first) : (step += 1) try self.emit(if (backward) last - step else first + step, is_write);
    }

    fn emit(self: *TraceRecorder, line: u64, is_write: bool) !void {
        if (self.last_line) |previous| {
            if (previous == line and self.last_write == is_write) return;
            if (line == previous + 1 or line + 1 == previous) self.adjacent += 1;
        }
        self.last_line = line;
        self.last_write = is_write;
        const counts = self.counts.getPtr(self.phase);
        if (is_write) counts.writes += 1 else counts.reads += 1;
        try self.lines.put(self.allocator, line, {});
        var buffer: [32]u8 = undefined;
        const entry = std.fmt.bufPrint(&buffer, "0x{x} {c}\n", .{ line * line_bytes, @as(u8, if (is_write) 'W' else 'R') }) catch
            unreachable;
        try self.text.appendSlice(self.allocator, entry);
    }

    pub fn summary(self: *const TraceRecorder) Summary {
        var reads: u64 = 0;
        var writes: u64 = 0;
        for (self.counts.values) |counts| {
            reads += counts.reads;
            writes += counts.writes;
        }
        return .{
            .requests = reads + writes,
            .reads = reads,
            .writes = writes,
            .update = self.counts.get(.update),
            .compaction = self.counts.get(.compaction),
            .read = self.counts.get(.read),
            .distinct_lines = self.lines.count(),
            .adjacent_requests = self.adjacent,
            .text_bytes = self.text.items.len,
        };
    }
};

fn validatePolicy(policy: CompactionPolicy) !void {
    if (!std.math.isFinite(policy.delta_fraction) or policy.delta_fraction < 0 or policy.max_rows == 0)
        return error.InvalidCompactionPolicy;
}

/// The Kernel's compaction trigger: a nonempty delta block longer than the cap or than
/// the fraction of the base row.
fn qualifies(delta: usize, base: usize, policy: CompactionPolicy) bool {
    if (delta == 0) return false;
    if (delta > policy.delta_cap) return true;
    return @as(f64, @floatFromInt(delta)) > @as(f64, policy.delta_fraction) * @as(f64, @floatFromInt(base));
}

fn rowKey(object: ObjectId, direction: Direction) u64 {
    return object * 2 + @intFromEnum(direction);
}

/// The base-and-delta layout of Section 11.15, modelled on the Kernel (see the file
/// comment). Each object has one row per direction: a base row in an immutable segment
/// and a delta block of records appended since the row was last compacted.
pub fn BaseDelta(comptime Tracer: type) type {
    return struct {
        const Self = @This();
        const Address = if (Tracer.enabled) u64 else void;
        const no_address: Address = if (Tracer.enabled) 0 else {};
        const no_segment = std.math.maxInt(u32);
        /// Row metadata size in the trace: the untraced row, without the trace address.
        const row_bytes: u64 = @sizeOf(BaseDelta(NullTracer).Row);

        pub const Row = struct {
            segment: u32 = no_segment,
            offset: u32 = 0,
            count: u32 = 0,
            tombstones: u32 = 0,
            queued: bool = false,
            delta: std.ArrayListUnmanaged(EdgeRecord) = .empty,
            delta_address: Address = no_address,
        };

        const Segment = struct {
            records: [2][]EdgeRecord,
            references: usize = 0,
            addresses: [2]Address = .{ no_address, no_address },
        };

        allocator: Allocator,
        tracer: *Tracer,
        policy: ?CompactionPolicy,
        epoch: Epoch,
        rows: [2][]Row = .{ &.{}, &.{} },
        row_addresses: [2]Address = .{ no_address, no_address },
        /// Indexed by segment identifier; a freed segment leaves null, and identifiers are
        /// not reused.
        segments: std.ArrayListUnmanaged(?Segment) = .empty,
        live_segments: usize = 0,
        /// Rows that meet the policy, keyed by object * 2 + direction (outgoing first).
        queue: std.ArrayListUnmanaged(u64) = .empty,
        /// Scratch set of the edges that tombstones hide in the row being read or merged.
        hidden: std.AutoHashMapUnmanaged(EdgeId, void) = .empty,
        hidden_capacity: usize = 0,
        hidden_address: Address = no_address,

        pub fn init(allocator: Allocator, objects: usize, epoch: Epoch, policy: ?CompactionPolicy, tracer: *Tracer) !Self {
            if (policy) |value| try validatePolicy(value);
            var self: Self = .{ .allocator = allocator, .tracer = tracer, .policy = policy, .epoch = epoch };
            errdefer self.deinit();
            for (&self.rows, &self.row_addresses) |*rows, *address| {
                rows.* = try allocator.alloc(Row, objects + 1);
                @memset(rows.*, .{});
                if (Tracer.enabled) address.* = tracer.reserve(rows.len * row_bytes);
            }
            return self;
        }

        pub fn deinit(self: *Self) void {
            for (self.rows) |rows| {
                for (rows) |*row| row.delta.deinit(self.allocator);
                self.allocator.free(rows);
            }
            for (self.segments.items) |slot| {
                if (slot) |segment| {
                    for (segment.records) |records| self.allocator.free(records);
                }
            }
            self.segments.deinit(self.allocator);
            self.queue.deinit(self.allocator);
            self.hidden.deinit(self.allocator);
            self.* = undefined;
        }

        fn rowAddress(self: *const Self, direction: Direction, object: ObjectId) u64 {
            return self.row_addresses[@intFromEnum(direction)] + object * row_bytes;
        }

        fn baseRow(self: *const Self, row: *const Row, direction: Direction) []const EdgeRecord {
            if (row.segment == no_segment) return &.{};
            const segment = self.segments.items[row.segment].?;
            return segment.records[@intFromEnum(direction)][row.offset..][0..row.count];
        }

        fn baseAddress(self: *const Self, row: *const Row, direction: Direction) u64 {
            if (row.segment == no_segment) return 0;
            const segment = self.segments.items[row.segment].?;
            return segment.addresses[@intFromEnum(direction)] + row.offset * record_bytes;
        }

        /// Applies one committed transaction's edge writes at the next epoch, in staging
        /// order, appending each record to the delta blocks of its source and target rows.
        pub fn applyBatch(self: *Self, updates: []const Update) !void {
            const epoch = self.epoch + 1;
            for (updates) |update| {
                const record = update.record(epoch);
                for (directions) |direction| try self.append(direction, record);
            }
            self.epoch = epoch;
        }

        fn append(self: *Self, direction: Direction, record: EdgeRecord) !void {
            const object = indexKey(record, direction);
            const row = &self.rows[@intFromEnum(direction)][object];
            if (Tracer.enabled) try self.tracer.read(self.rowAddress(direction, object), row_bytes);
            const capacity = row.delta.capacity;
            try row.delta.append(self.allocator, record);
            if (record.tombstone) row.tombstones += 1;
            if (Tracer.enabled) {
                const position = row.delta.items.len - 1;
                if (row.delta.capacity != capacity) {
                    // A reallocated delta block is modelled as a copy to a fresh range.
                    const address = self.tracer.reserve(row.delta.capacity * record_bytes);
                    try self.tracer.read(row.delta_address, position * record_bytes);
                    try self.tracer.write(address, position * record_bytes);
                    row.delta_address = address;
                }
                try self.tracer.write(row.delta_address + position * record_bytes, record_bytes);
                try self.tracer.write(self.rowAddress(direction, object), row_bytes);
            }
            if (self.policy) |policy| {
                if (!row.queued and qualifies(row.delta.items.len, row.count, policy)) {
                    try self.queue.append(self.allocator, rowKey(object, direction));
                    row.queued = true;
                }
            }
        }

        /// LIST_NEIGHBORS on one row at the current epoch, read as the Kernel reads it:
        /// the delta block newest first, collecting tombstones, then the base row newest
        /// first, then reversed into edge-id order. A row whose delta block holds no
        /// tombstone is copied base row first without the hidden set, which gives the
        /// same result. `out` uses `out_allocator`.
        pub fn list(
            self: *Self,
            out_allocator: Allocator,
            out: *std.ArrayListUnmanaged(EdgeRecord),
            object: ObjectId,
            direction: Direction,
        ) !void {
            out.clearRetainingCapacity();
            const row = &self.rows[@intFromEnum(direction)][object];
            if (Tracer.enabled) try self.tracer.read(self.rowAddress(direction, object), row_bytes);
            const base = self.baseRow(row, direction);
            const delta = row.delta.items;
            if (row.tombstones == 0) {
                if (Tracer.enabled) {
                    try self.tracer.read(self.baseAddress(row, direction), base.len * record_bytes);
                    try self.tracer.read(row.delta_address, delta.len * record_bytes);
                }
                try out.ensureUnusedCapacity(out_allocator, base.len + delta.len);
                for ([_][]const EdgeRecord{ base, delta }) |part| {
                    for (part) |record| {
                        if (record.creation_epoch <= self.epoch) out.appendAssumeCapacity(record);
                    }
                }
                return;
            }
            const addresses: [2]u64 = if (Tracer.enabled) .{ row.delta_address, self.baseAddress(row, direction) } else .{ 0, 0 };
            self.hidden.clearRetainingCapacity();
            for ([_][]const EdgeRecord{ delta, base }, addresses) |part, address| {
                var index = part.len;
                while (index > 0) {
                    index -= 1;
                    const record = part[index];
                    if (Tracer.enabled) try self.tracer.readBackward(address + index * record_bytes, record_bytes);
                    if (record.creation_epoch > self.epoch) continue;
                    if (record.tombstone) {
                        try self.hide(record.target_edge_id.?);
                    } else if (!try self.isHidden(record.id)) {
                        try out.append(out_allocator, record);
                    }
                }
            }
            std.mem.reverse(EdgeRecord, out.items);
        }

        fn hide(self: *Self, id: EdgeId) !void {
            try self.hidden.put(self.allocator, id, {});
            try self.traceHidden(id, true);
        }

        fn isHidden(self: *Self, id: EdgeId) !bool {
            if (self.hidden.count() > 0) try self.traceHidden(id, false);
            return self.hidden.contains(id);
        }

        /// A hidden-set operation is traced as one access to the metadata byte of the
        /// key's home slot. A set whose capacity has changed is given a fresh range. A
        /// lookup in an empty set reads nothing.
        fn traceHidden(self: *Self, id: EdgeId, is_write: bool) !void {
            if (!Tracer.enabled) return;
            const capacity: usize = self.hidden.capacity();
            if (capacity != self.hidden_capacity) {
                self.hidden_capacity = capacity;
                self.hidden_address = self.tracer.reserve(capacity * (1 + @sizeOf(EdgeId)));
            }
            const address = self.hidden_address + (std.hash_map.AutoContext(EdgeId).hash(.{}, id) & (capacity - 1));
            if (is_write) try self.tracer.write(address, 1) else try self.tracer.read(address, 1);
        }

        /// One compaction step under the layout's policy. It selects rows as the Kernel's
        /// compactStep does: every row that meets the policy, ordered by object and then
        /// direction (outgoing first), up to max_rows. The Kernel scans every row to find
        /// them; this model queues each row when it first qualifies, which selects the
        /// same rows because a delta block only grows between compactions. Returns false,
        /// without advancing the epoch, when no row qualifies.
        pub fn compactStep(self: *Self) !bool {
            const policy = self.policy orelse return error.NoCompactionPolicy;
            if (self.queue.items.len == 0) return false;
            std.mem.sort(u64, self.queue.items, {}, std.sort.asc(u64));
            const selected = @min(self.queue.items.len, policy.max_rows);
            try self.compactRows(self.queue.items[0..selected]);
            const remaining = self.queue.items.len - selected;
            std.mem.copyForwards(u64, self.queue.items[0..remaining], self.queue.items[selected..]);
            self.queue.shrinkRetainingCapacity(remaining);
            return true;
        }

        /// Compacts every row with a nonempty delta block in one step, as compactStep does
        /// with a zero fraction, a zero cap, and no row limit.
        pub fn compactAll(self: *Self) !bool {
            var keys: std.ArrayListUnmanaged(u64) = .empty;
            defer keys.deinit(self.allocator);
            for (0..self.rows[0].len) |object| {
                for (directions) |direction| {
                    if (self.rows[@intFromEnum(direction)][object].delta.items.len > 0)
                        try keys.append(self.allocator, rowKey(object, direction));
                }
            }
            if (keys.items.len == 0) return false;
            try self.compactRows(keys.items);
            self.queue.clearRetainingCapacity();
            return true;
        }

        /// Merges each selected row's base row and delta block, dropping tombstones and the
        /// edges they hide, into one new segment (rows in ascending object order, each in
        /// edge-id order), points the rows at it with empty delta blocks, releases the old
        /// segments, and advances the epoch.
        fn compactRows(self: *Self, keys: []const u64) !void {
            const Placement = struct { key: u64, offset: u32, count: u32 };
            var placements: std.ArrayListUnmanaged(Placement) = try .initCapacity(self.allocator, keys.len);
            defer placements.deinit(self.allocator);
            var merged: [2]std.ArrayListUnmanaged(EdgeRecord) = .{ .empty, .empty };
            defer for (&merged) |*records| records.deinit(self.allocator);
            for (keys) |key| {
                const object = key >> 1;
                const direction: Direction = @enumFromInt(key & 1);
                const row = &self.rows[@intFromEnum(direction)][object];
                const base = self.baseRow(row, direction);
                const addresses: [2]u64 = if (Tracer.enabled) .{ self.baseAddress(row, direction), row.delta_address } else .{ 0, 0 };
                if (Tracer.enabled) {
                    try self.tracer.read(self.rowAddress(direction, object), row_bytes);
                    for ([_][]const EdgeRecord{ base, row.delta.items }, addresses) |part, address|
                        try self.tracer.read(address, part.len * record_bytes);
                }
                self.hidden.clearRetainingCapacity();
                for ([_][]const EdgeRecord{ base, row.delta.items }) |part| {
                    for (part) |record| {
                        if (record.tombstone) try self.hide(record.target_edge_id.?);
                    }
                }
                const records = &merged[@intFromEnum(direction)];
                const offset = records.items.len;
                for ([_][]const EdgeRecord{ base, row.delta.items }, addresses) |part, address| {
                    for (part, 0..) |record, index| {
                        if (Tracer.enabled) try self.tracer.read(address + index * record_bytes, record_bytes);
                        if (record.tombstone or try self.isHidden(record.id)) continue;
                        try records.append(self.allocator, record);
                    }
                }
                placements.appendAssumeCapacity(.{
                    .key = key,
                    .offset = @intCast(offset),
                    .count = @intCast(records.items.len - offset),
                });
            }
            const id = self.segments.items.len;
            if (id >= no_segment) return error.TooManySegments;
            try self.segments.ensureUnusedCapacity(self.allocator, 1);
            var segment: Segment = .{ .records = .{ &.{}, &.{} } };
            errdefer for (segment.records) |records| self.allocator.free(records);
            for (&segment.records, &merged) |*records, *source| records.* = try source.toOwnedSlice(self.allocator);
            if (Tracer.enabled) {
                for (&segment.addresses, segment.records) |*address, records| {
                    address.* = self.tracer.reserve(records.len * record_bytes);
                    try self.tracer.write(address.*, records.len * record_bytes);
                }
                for (placements.items) |placement|
                    try self.tracer.write(self.rowAddress(@enumFromInt(placement.key & 1), placement.key >> 1), row_bytes);
            }

            // Nothing below can fail.
            for (placements.items) |placement| {
                const direction: Direction = @enumFromInt(placement.key & 1);
                const row = &self.rows[@intFromEnum(direction)][placement.key >> 1];
                if (row.segment != no_segment) self.release(row.segment);
                row.delta.clearAndFree(self.allocator);
                row.delta_address = no_address;
                row.tombstones = 0;
                row.queued = false;
                if (placement.count > 0) {
                    row.segment = @intCast(id);
                    row.offset = placement.offset;
                    row.count = placement.count;
                    segment.references += 1;
                } else {
                    row.segment = no_segment;
                    row.offset = 0;
                    row.count = 0;
                }
            }
            if (segment.references == 0) {
                for (segment.records) |records| self.allocator.free(records);
                self.segments.appendAssumeCapacity(null);
            } else {
                self.segments.appendAssumeCapacity(segment);
                self.live_segments += 1;
            }
            self.epoch += 1;
        }

        fn release(self: *Self, id: u32) void {
            if (self.segments.items[id]) |*segment| {
                segment.references -= 1;
                if (segment.references > 0) return;
                for (segment.records) |records| self.allocator.free(records);
            }
            self.segments.items[id] = null;
            self.live_segments -= 1;
        }

        /// The Kernel's layoutStats on this layout. No view is held, so no superseded row
        /// version is retained.
        pub fn stats(self: *const Self) LayoutStats {
            var result: LayoutStats = .{ .segments = self.live_segments, .segment_records = 0, .retained_row_versions = 0, .delta_records = 0 };
            for (self.segments.items) |slot| {
                if (slot) |segment| result.segment_records += segment.records[0].len + segment.records[1].len;
            }
            for (self.rows) |rows| {
                for (rows) |row| result.delta_records += row.delta.items.len;
            }
            return result;
        }
    };
}

const empty_slot: EdgeRecord = .{ .id = 0, .source = 0, .target = 0, .relation = 0, .strength = 0, .confidence = 0, .creation_epoch = 0 };

fn sentinelRecord(vertex: usize) EdgeRecord {
    var record = empty_slot;
    record.source = vertex;
    record.tombstone = true;
    return record;
}

fn isEmpty(record: EdgeRecord) bool {
    return record.id == 0 and !record.tombstone;
}

/// The smallest array a gapped layout uses, so that its implicit tree has height of at
/// least one.
pub const gapped_minimum_capacity: usize = 64;

/// The gapped-array alternative of Section 11.15, in the manner of PCSR (Wheatman and Xu):
/// for each direction, one power-of-two array that holds a sentinel per object followed
/// by that object's edges in edge-id order, with empty slots between. Leaves are
/// log-sized windows of an implicit tree whose density bounds run from 1/8 and 1 at the
/// leaves to 1/4 and 3/4 at the root. Edges are inserted and removed in place, so records
/// move and no view can read an earlier epoch.
pub fn Gapped(comptime Tracer: type) type {
    return struct {
        const Self = @This();
        const Address = if (Tracer.enabled) u64 else void;
        const no_address: Address = if (Tracer.enabled) 0 else {};
        const begin_bytes: u64 = @sizeOf(u32);

        const Array = struct {
            slots: []EdgeRecord = &.{},
            /// The slot of each object's sentinel; its region ends at the next sentinel.
            begin: []u32 = &.{},
            /// Occupied slots: sentinels and edges.
            elements: usize = 0,
            minimum: usize = 0,
            leaf: usize = 0,
            height: usize = 0,
            slots_address: Address = no_address,
            begin_address: Address = no_address,
        };

        pub const Counters = struct {
            slides: u64 = 0,
            moved_records: u64 = 0,
            redistributions: u64 = 0,
            redistributed_slots: u64 = 0,
            grows: u64 = 0,
            shrinks: u64 = 0,
        };

        allocator: Allocator,
        tracer: *Tracer,
        epoch: Epoch,
        arrays: [2]Array = .{ .{}, .{} },
        scratch: std.ArrayListUnmanaged(EdgeRecord) = .empty,
        counters: Counters = .{},

        pub fn init(allocator: Allocator, objects: usize, epoch: Epoch, tracer: *Tracer) !Self {
            var self: Self = .{ .allocator = allocator, .tracer = tracer, .epoch = epoch };
            errdefer self.deinit();
            const vertices = objects + 1;
            if (vertices > std.math.maxInt(u32) / 4) return error.TooManyObjects;
            const capacity = @max(gapped_minimum_capacity, std.math.ceilPowerOfTwoAssert(usize, 2 * vertices));
            for (&self.arrays) |*array| {
                array.begin = try allocator.alloc(u32, vertices);
                array.slots = try allocator.alloc(EdgeRecord, capacity);
                array.minimum = capacity;
                array.elements = vertices;
                setShape(array, capacity);
                @memset(array.slots, empty_slot);
                for (0..vertices) |vertex| {
                    const position = vertex * capacity / vertices;
                    array.slots[position] = sentinelRecord(vertex);
                    array.begin[vertex] = @intCast(position);
                }
                if (Tracer.enabled) {
                    array.begin_address = tracer.reserve(vertices * begin_bytes);
                    array.slots_address = tracer.reserve(capacity * record_bytes);
                }
            }
            return self;
        }

        pub fn deinit(self: *Self) void {
            for (self.arrays) |array| {
                self.allocator.free(array.slots);
                self.allocator.free(array.begin);
            }
            self.scratch.deinit(self.allocator);
            self.* = undefined;
        }

        fn setShape(array: *Array, capacity: usize) void {
            const log = std.math.log2_int(usize, capacity);
            array.leaf = @as(usize, 1) << std.math.log2_int(usize, log + 1);
            array.height = std.math.log2_int(usize, capacity / array.leaf);
        }

        fn regionEnd(array: *const Array, vertex: usize) usize {
            return if (vertex + 1 < array.begin.len) array.begin[vertex + 1] else array.slots.len;
        }

        /// Density at or above 3/4 + depth / (4 * height); depth is height at a leaf and
        /// zero at the root.
        fn aboveUpper(array: *const Array, count: usize, length: usize, depth: usize) bool {
            return count * 4 * array.height >= length * (3 * array.height + depth);
        }

        /// Density below 1/4 - depth / (8 * height).
        fn belowLower(array: *const Array, count: usize, length: usize, depth: usize) bool {
            return count * 8 * array.height < length * (2 * array.height - depth);
        }

        fn slotAddress(array: *const Array, index: usize) u64 {
            return array.slots_address + index * record_bytes;
        }

        /// An emptiness check reads the line holding the slot's first byte.
        fn probe(self: *Self, array: *const Array, index: usize) !void {
            if (Tracer.enabled) try self.tracer.read(slotAddress(array, index), 1);
        }

        fn readBegin(self: *Self, array: *const Array, vertex: usize) !void {
            if (Tracer.enabled) try self.tracer.read(array.begin_address + vertex * begin_bytes, 2 * begin_bytes);
        }

        pub fn applyBatch(self: *Self, updates: []const Update) !void {
            const epoch = self.epoch + 1;
            for (updates) |update| {
                for (directions, &self.arrays) |direction, *array| {
                    const vertex = indexKey(update.edge, direction);
                    if (update.isRemoval()) {
                        try self.remove(array, vertex, update.edge.id);
                    } else {
                        try self.insert(array, vertex, update.record(epoch));
                    }
                }
            }
            self.epoch = epoch;
        }

        fn insert(self: *Self, array: *Array, vertex: usize, record: EdgeRecord) !void {
            try self.readBegin(array, vertex);
            const end = regionEnd(array, vertex);
            // Identifiers only grow, so the new edge follows the region's last occupied
            // slot, which is the sentinel when the region holds no edge.
            var position = end;
            while (true) {
                try self.probe(array, position - 1);
                if (!isEmpty(array.slots[position - 1])) break;
                position -= 1;
            }
            const last = array.slots[position - 1];
            if (!last.tombstone and last.id >= record.id) return error.OutOfOrder;
            const filled = if (position < end) filled: {
                array.slots[position] = record;
                if (Tracer.enabled) try self.tracer.write(slotAddress(array, position), record_bytes);
                break :filled position;
            } else filled: {
                const free = (try self.findNearestEmpty(array, position)) orelse return error.ArrayFull;
                if (free >= position) {
                    if (Tracer.enabled) {
                        try self.tracer.read(slotAddress(array, position), (free - position) * record_bytes);
                        try self.tracer.write(slotAddress(array, position), (free + 1 - position) * record_bytes);
                    }
                    std.mem.copyBackwards(EdgeRecord, array.slots[position + 1 .. free + 1], array.slots[position..free]);
                    array.slots[position] = record;
                    try self.fixSentinels(array, position + 1, free + 1);
                    self.counters.moved_records += free - position;
                } else {
                    if (Tracer.enabled) {
                        try self.tracer.read(slotAddress(array, free + 1), (position - free - 1) * record_bytes);
                        try self.tracer.write(slotAddress(array, free), (position - free) * record_bytes);
                    }
                    std.mem.copyForwards(EdgeRecord, array.slots[free .. position - 1], array.slots[free + 1 .. position]);
                    array.slots[position - 1] = record;
                    try self.fixSentinels(array, free, position - 1);
                    self.counters.moved_records += position - free - 1;
                }
                self.counters.slides += 1;
                break :filled free;
            };
            array.elements += 1;
            try self.rebalanceAfterInsert(array, filled);
        }

        /// The empty slot nearest to an insertion at `position`, a slot that is occupied or
        /// past the end, measured by the records a slide moves: the slot at position + d
        /// moves d records right, and the slot at position - 1 - d moves d records left. A
        /// tie goes right.
        fn findNearestEmpty(self: *Self, array: *const Array, position: usize) !?usize {
            var distance: usize = 0;
            while (position + distance < array.slots.len or distance < position) : (distance += 1) {
                const right = position + distance;
                if (right < array.slots.len) {
                    try self.probe(array, right);
                    if (isEmpty(array.slots[right])) return right;
                }
                // The slot at position - 1 holds the region's last record.
                if (distance > 0 and distance < position) {
                    const left = position - 1 - distance;
                    try self.probe(array, left);
                    if (isEmpty(array.slots[left])) return left;
                }
            }
            return null;
        }

        fn fixSentinels(self: *Self, array: *Array, from: usize, to: usize) !void {
            for (array.slots[from..to], from..) |slot, index| {
                if (!slot.tombstone) continue;
                array.begin[slot.source] = @intCast(index);
                if (Tracer.enabled) try self.tracer.write(array.begin_address + slot.source * begin_bytes, begin_bytes);
            }
        }

        fn countWindow(self: *Self, array: *const Array, start: usize, length: usize) !usize {
            var count: usize = 0;
            for (array.slots[start..][0..length], start..) |slot, index| {
                try self.probe(array, index);
                if (!isEmpty(slot)) count += 1;
            }
            return count;
        }

        /// The standard packed-memory-array rule: the leaf that gained an element is left
        /// alone unless it reaches its upper bound; otherwise the smallest enclosing window
        /// within its bound is redistributed, and the array doubles when even the root is
        /// too dense. (The PCSR reference code also redistributes the leaf after every
        /// insert.)
        fn rebalanceAfterInsert(self: *Self, array: *Array, index: usize) !void {
            var length = array.leaf;
            var depth = array.height;
            var start = index / length * length;
            var count = try self.countWindow(array, start, length);
            if (!aboveUpper(array, count, length, depth)) return;
            while (aboveUpper(array, count, length, depth)) {
                if (length == array.slots.len) return self.resize(array, array.slots.len * 2);
                length *= 2;
                depth -= 1;
                start = index / length * length;
                count = try self.countWindow(array, start, length);
            }
            try self.redistribute(array, start, length);
        }

        /// The mirror rule for removals: a leaf below its lower bound triggers
        /// redistribution of the smallest enclosing window within its bound, and the array
        /// halves, down to its initial size, when the root is too sparse.
        fn rebalanceAfterRemove(self: *Self, array: *Array, index: usize) !void {
            var length = array.leaf;
            var depth = array.height;
            var start = index / length * length;
            var count = try self.countWindow(array, start, length);
            if (!belowLower(array, count, length, depth)) return;
            while (belowLower(array, count, length, depth)) {
                if (length == array.slots.len) {
                    if (array.slots.len > array.minimum) return self.resize(array, array.slots.len / 2);
                    break;
                }
                length *= 2;
                depth -= 1;
                start = index / length * length;
                count = try self.countWindow(array, start, length);
            }
            try self.redistribute(array, start, length);
        }

        fn gather(self: *Self, array: *const Array, start: usize, length: usize) !void {
            self.scratch.clearRetainingCapacity();
            for (array.slots[start..][0..length], start..) |slot, index| {
                if (isEmpty(slot)) {
                    try self.probe(array, index);
                } else {
                    if (Tracer.enabled) try self.tracer.read(slotAddress(array, index), record_bytes);
                    try self.scratch.append(self.allocator, slot);
                }
            }
        }

        /// Places the gathered records evenly across `slots[start..start+length]`, which
        /// must be empty, and points each moved sentinel's object at its new slot.
        fn spread(self: *Self, begin: []u32, slots: []EdgeRecord, start: usize, length: usize) void {
            const records = self.scratch.items;
            for (records, 0..) |record, rank| {
                const position = start + rank * length / records.len;
                slots[position] = record;
                if (record.tombstone) begin[record.source] = @intCast(position);
            }
        }

        fn traceSpread(self: *Self, array: *const Array, start: usize, length: usize) !void {
            if (!Tracer.enabled) return;
            try self.tracer.write(slotAddress(array, start), length * record_bytes);
            for (self.scratch.items) |record| {
                if (record.tombstone)
                    try self.tracer.write(array.begin_address + record.source * begin_bytes, begin_bytes);
            }
        }

        fn redistribute(self: *Self, array: *Array, start: usize, length: usize) !void {
            try self.gather(array, start, length);
            @memset(array.slots[start..][0..length], empty_slot);
            self.spread(array.begin, array.slots, start, length);
            try self.traceSpread(array, start, length);
            self.counters.redistributions += 1;
            self.counters.redistributed_slots += length;
        }

        fn resize(self: *Self, array: *Array, capacity: usize) !void {
            const slots = try self.allocator.alloc(EdgeRecord, capacity);
            errdefer self.allocator.free(slots);
            try self.gather(array, 0, array.slots.len);
            @memset(slots, empty_slot);
            const old_capacity = array.slots.len;
            var resized = array.*;
            resized.slots = slots;
            setShape(&resized, capacity);
            if (Tracer.enabled) resized.slots_address = self.tracer.reserve(capacity * record_bytes);
            self.spread(array.begin, slots, 0, capacity);
            try self.traceSpread(&resized, 0, capacity);
            self.allocator.free(array.slots);
            array.* = resized;
            if (capacity > old_capacity) self.counters.grows += 1 else self.counters.shrinks += 1;
        }

        fn remove(self: *Self, array: *Array, vertex: usize, id: EdgeId) !void {
            try self.readBegin(array, vertex);
            const position = (try self.search(array, array.begin[vertex] + 1, regionEnd(array, vertex), id)) orelse
                return error.EdgeNotFound;
            array.slots[position] = empty_slot;
            if (Tracer.enabled) try self.tracer.write(slotAddress(array, position), record_bytes);
            array.elements -= 1;
            try self.rebalanceAfterRemove(array, position);
        }

        /// Binary search by edge identifier over a region with empty slots: a probe that
        /// lands on an empty slot moves right to the next occupied one.
        fn search(self: *Self, array: *const Array, first: usize, end: usize, id: EdgeId) !?usize {
            var low = first;
            var high = end;
            while (low < high) {
                const middle = low + (high - low) / 2;
                var index = middle;
                while (index < high) : (index += 1) {
                    try self.probe(array, index);
                    if (!isEmpty(array.slots[index])) break;
                }
                if (index == high) {
                    high = middle;
                    continue;
                }
                const found = array.slots[index].id;
                if (found == id) return index;
                if (found < id) low = index + 1 else high = middle;
            }
            return null;
        }

        /// LIST_NEIGHBORS on one object's region, in edge-id order. `out` uses
        /// `out_allocator`.
        pub fn list(
            self: *Self,
            out_allocator: Allocator,
            out: *std.ArrayListUnmanaged(EdgeRecord),
            object: ObjectId,
            direction: Direction,
        ) !void {
            out.clearRetainingCapacity();
            const array = &self.arrays[@intFromEnum(direction)];
            try self.readBegin(array, object);
            const start = array.begin[object] + 1;
            const end = regionEnd(array, object);
            try out.ensureUnusedCapacity(out_allocator, end - start);
            for (array.slots[start..end], start..) |slot, index| {
                if (isEmpty(slot)) {
                    try self.probe(array, index);
                    continue;
                }
                if (Tracer.enabled) try self.tracer.read(slotAddress(array, index), record_bytes);
                out.appendAssumeCapacity(slot);
            }
        }

        pub fn edges(self: *const Self) usize {
            return self.arrays[0].elements - self.arrays[0].begin.len;
        }

        pub fn capacities(self: *const Self) [2]usize {
            return .{ self.arrays[0].slots.len, self.arrays[1].slots.len };
        }

        /// Checks every sentinel against its object's recorded slot, that each region holds
        /// only that object's edges in increasing identifier order, the element counts,
        /// and that every array is a power of two no smaller than its initial size with a
        /// free slot.
        pub fn checkInvariants(self: *const Self) !void {
            for (&self.arrays, directions) |*array, direction| {
                if (array.elements >= array.slots.len or array.slots.len < array.minimum or
                    !std.math.isPowerOfTwo(array.slots.len) or array.begin.len == 0)
                    return error.InvalidLayout;
                for (array.slots[0..array.begin[0]]) |slot| {
                    if (!isEmpty(slot)) return error.InvalidLayout;
                }
                var elements: usize = 0;
                for (0..array.begin.len) |vertex| {
                    const start = array.begin[vertex];
                    const end = regionEnd(array, vertex);
                    if (start >= end) return error.InvalidLayout;
                    const head = array.slots[start];
                    if (!head.tombstone or head.source != vertex) return error.InvalidLayout;
                    elements += 1;
                    var previous: EdgeId = 0;
                    for (array.slots[start + 1 .. end]) |slot| {
                        if (isEmpty(slot)) continue;
                        if (slot.tombstone or indexKey(slot, direction) != vertex or slot.id <= previous)
                            return error.InvalidLayout;
                        previous = slot.id;
                        elements += 1;
                    }
                }
                if (elements != array.elements) return error.InvalidLayout;
            }
        }
    };
}

/// The correctness reference: for each object and direction, the live edges in edge-id
/// order, maintained by appending inserts and deleting removals.
pub const Reference = struct {
    allocator: Allocator,
    rows: [2][]std.ArrayListUnmanaged(EdgeRecord) = .{ &.{}, &.{} },
    live: usize = 0,

    pub fn init(allocator: Allocator, objects: usize) !Reference {
        var self: Reference = .{ .allocator = allocator };
        errdefer self.deinit();
        for (&self.rows) |*rows| {
            rows.* = try allocator.alloc(std.ArrayListUnmanaged(EdgeRecord), objects + 1);
            @memset(rows.*, .empty);
        }
        return self;
    }

    pub fn deinit(self: *Reference) void {
        for (self.rows) |rows| {
            for (rows) |*row| row.deinit(self.allocator);
            self.allocator.free(rows);
        }
        self.* = undefined;
    }

    pub fn applyBatch(self: *Reference, updates: []const Update) !void {
        for (updates) |update| {
            for (directions) |direction| {
                const row = &self.rows[@intFromEnum(direction)][indexKey(update.edge, direction)];
                if (update.isRemoval()) {
                    const position = for (row.items, 0..) |record, index| {
                        if (record.id == update.edge.id) break index;
                    } else return error.EdgeNotFound;
                    _ = row.orderedRemove(position);
                } else {
                    try row.append(self.allocator, update.edge);
                }
            }
            if (update.isRemoval()) self.live -= 1 else self.live += 1;
        }
    }

    pub fn list(self: *const Reference, object: ObjectId, direction: Direction) []const EdgeRecord {
        return self.rows[@intFromEnum(direction)][object].items;
    }
};

pub const WorkloadOptions = struct {
    seed: u64,
    objects: u32,
    load_edges: u32,
    load_batch: u32,
    updates: u32,
    update_batch: u32,
    insert_percent: u32,
    source_skew_power: u32,
    target_skew_power: u32,
    relations: []const u32,
    reads_per_batch: u32,
};

pub const Read = struct { object: ObjectId, direction: Direction };

/// A seeded edge workload: a load phase of inserts and an update phase of mixed inserts
/// and removals, both in batches, and a fixed list of reads after each update batch.
/// Edge and tombstone identifiers are assigned in order from 1, as the Kernel assigns
/// them to a fresh store.
pub const Workload = struct {
    load: []Update,
    updates: []Update,
    reads: []Read,
    load_batch: usize,
    update_batch: usize,
    reads_per_batch: usize,
    inserts: usize = 0,
    removals: usize = 0,
    final_live_edges: usize = 0,

    pub fn deinit(self: *Workload, allocator: Allocator) void {
        allocator.free(self.load);
        allocator.free(self.updates);
        allocator.free(self.reads);
        self.* = undefined;
    }

    pub fn loadBatches(self: *const Workload) usize {
        return std.math.divCeil(usize, self.load.len, self.load_batch) catch unreachable;
    }

    pub fn loadBatch(self: *const Workload, index: usize) []const Update {
        const start = index * self.load_batch;
        return self.load[start..@min(self.load.len, start + self.load_batch)];
    }

    pub fn updateBatches(self: *const Workload) usize {
        return std.math.divCeil(usize, self.updates.len, self.update_batch) catch unreachable;
    }

    pub fn updateBatch(self: *const Workload, index: usize) []const Update {
        const start = index * self.update_batch;
        return self.updates[start..@min(self.updates.len, start + self.update_batch)];
    }

    pub fn batchReads(self: *const Workload, index: usize) []const Read {
        return self.reads[index * self.reads_per_batch ..][0..self.reads_per_batch];
    }
};

/// Draws an object in 1..objects as 1 + floor(objects * u^power) for uniform u in [0, 1),
/// so low identifiers are drawn more often as the power grows.
fn drawObject(random: std.Random, objects: u32, power: u32) ObjectId {
    const u = random.float(f64);
    var value: f64 = 1;
    for (0..power) |_| value *= u;
    const index: u64 = @intFromFloat(@floor(value * @as(f64, @floatFromInt(objects))));
    return 1 + @min(index, objects - 1);
}

fn drawLevel(random: std.Random) f32 {
    return @as(f32, @floatFromInt(1 + random.uintLessThan(u32, 100))) / 100;
}

fn drawEdge(random: std.Random, options: WorkloadOptions, id: EdgeId) EdgeRecord {
    const source = drawObject(random, options.objects, options.source_skew_power);
    const target = drawObject(random, options.objects, options.target_skew_power);
    const relation = options.relations[random.uintLessThan(usize, options.relations.len)];
    const strength = drawLevel(random);
    const confidence = drawLevel(random);
    return .{
        .id = id,
        .source = source,
        .target = target,
        .relation = relation,
        .strength = strength,
        .confidence = confidence,
        .creation_epoch = 0,
    };
}

/// Generates the workload. A removal picks uniformly among edges committed before its
/// batch and not yet removed; an insert joins that set when its batch ends.
pub fn generateWorkload(allocator: Allocator, options: WorkloadOptions) !Workload {
    if (options.objects == 0 or options.load_batch == 0 or options.update_batch == 0 or options.relations.len == 0 or
        options.insert_percent > 100)
        return error.InvalidWorkload;
    var prng = std.Random.DefaultPrng.init(options.seed);
    const random = prng.random();
    var workload: Workload = .{
        .load = try allocator.alloc(Update, options.load_edges),
        .updates = &.{},
        .reads = &.{},
        .load_batch = options.load_batch,
        .update_batch = options.update_batch,
        .reads_per_batch = options.reads_per_batch,
    };
    errdefer workload.deinit(allocator);
    workload.updates = try allocator.alloc(Update, options.updates);
    workload.reads = try allocator.alloc(Read, workload.updateBatches() * options.reads_per_batch);

    var next_id: EdgeId = 1;
    var live: std.ArrayListUnmanaged(EdgeRecord) = try .initCapacity(allocator, options.load_edges + options.updates);
    defer live.deinit(allocator);
    for (workload.load) |*update| {
        update.* = .{ .edge = drawEdge(random, options, next_id) };
        live.appendAssumeCapacity(update.edge);
        next_id += 1;
    }
    var pending: std.ArrayListUnmanaged(EdgeRecord) = try .initCapacity(allocator, options.update_batch);
    defer pending.deinit(allocator);
    for (0..workload.updateBatches()) |batch| {
        const start = batch * workload.update_batch;
        for (workload.updates[start..@min(workload.updates.len, start + workload.update_batch)]) |*update| {
            if (live.items.len > 0 and random.uintLessThan(u32, 100) >= options.insert_percent) {
                const removed = live.swapRemove(random.uintLessThan(usize, live.items.len));
                update.* = .{ .tombstone_id = next_id, .edge = removed };
                workload.removals += 1;
            } else {
                update.* = .{ .edge = drawEdge(random, options, next_id) };
                pending.appendAssumeCapacity(update.edge);
                workload.inserts += 1;
            }
            next_id += 1;
        }
        live.appendSliceAssumeCapacity(pending.items);
        pending.clearRetainingCapacity();
    }
    workload.final_live_edges = live.items.len;
    for (workload.reads, 0..) |*read, index| {
        const direction: Direction = if (index % 2 == 0) .outgoing else .incoming;
        const power = if (direction == .outgoing) options.source_skew_power else options.target_skew_power;
        read.* = .{ .object = drawObject(random, options.objects, power), .direction = direction };
    }
    return workload;
}

/// Creates `objects` objects with identifiers 1..objects in transactions of `chunk`
/// objects and returns the store's epoch.
pub fn kernelCreateObjects(store: *smos.KernelStore, objects: usize, chunk: usize) !Epoch {
    var created: usize = 0;
    var name: [32]u8 = undefined;
    while (created < objects) {
        const tx = try store.begin();
        errdefer store.rollback(tx) catch {};
        const end = @min(objects, created + chunk);
        while (created < end) : (created += 1) {
            const id = try store.putObject(tx, 0, try std.fmt.bufPrint(&name, "object {d}", .{created + 1}), "", 1);
            if (id != created + 1) return error.UnexpectedIdentifier;
        }
        _ = try store.commit(tx);
    }
    return store.epoch;
}

/// Commits one batch through LINK and UNLINK in one transaction, checking that the
/// Kernel assigns the identifiers the workload expects.
pub fn kernelApplyBatch(store: *smos.KernelStore, updates: []const Update) !Epoch {
    const tx = try store.begin();
    errdefer store.rollback(tx) catch {};
    for (updates) |update| {
        if (update.isRemoval()) {
            if (store.next_edge != update.tombstone_id) return error.UnexpectedIdentifier;
            try store.unlink(tx, update.edge.id);
        } else {
            const edge = update.edge;
            const id = try store.link(tx, edge.source, edge.target, edge.relation, edge.strength, edge.confidence);
            if (id != edge.id) return error.UnexpectedIdentifier;
        }
    }
    return store.commit(tx);
}

/// The policy that compacts every row with a nonempty delta block in one step.
pub fn compactAllPolicy(objects: usize) CompactionPolicy {
    return .{ .delta_fraction = 0, .delta_cap = 0, .max_rows = 2 * (objects + 1) };
}

const test_relations = [_]u32{ smos.REL_PART_OF, smos.REL_SIMILAR_TO, smos.REL_CAUSES };

fn testOptions(seed: u64) WorkloadOptions {
    return .{
        .seed = seed,
        .objects = 40,
        .load_edges = 300,
        .load_batch = 50,
        .updates = 400,
        .update_batch = 25,
        .insert_percent = 70,
        .source_skew_power = 2,
        .target_skew_power = 3,
        .relations = &test_relations,
        .reads_per_batch = 10,
    };
}

fn expectModelMatchesKernel(policy: ?CompactionPolicy) !void {
    const allocator = std.testing.allocator;
    const options = testOptions(7);
    var workload = try generateWorkload(allocator, options);
    defer workload.deinit(allocator);
    var store = try smos.KernelStore.init(allocator);
    defer store.deinit();
    var tracer: NullTracer = .{};
    const start = try kernelCreateObjects(&store, options.objects, 16);
    var model = try BaseDelta(NullTracer).init(allocator, options.objects, start, policy, &tracer);
    defer model.deinit();
    var listing: std.ArrayListUnmanaged(EdgeRecord) = .empty;
    defer listing.deinit(allocator);

    for (0..workload.loadBatches()) |batch| {
        try model.applyBatch(workload.loadBatch(batch));
        try std.testing.expectEqual(try kernelApplyBatch(&store, workload.loadBatch(batch)), model.epoch);
    }
    try std.testing.expect(try model.compactAll());
    try std.testing.expect((try store.compactStep(compactAllPolicy(options.objects))) != null);
    var compactions: usize = 0;
    for (0..workload.updateBatches() + 1) |step| {
        if (step > 0) {
            const batch = workload.updateBatch(step - 1);
            try model.applyBatch(batch);
            _ = try kernelApplyBatch(&store, batch);
            if (policy) |value| {
                const compacted = try model.compactStep();
                try std.testing.expectEqual(compacted, (try store.compactStep(value)) != null);
                if (compacted) compactions += 1;
            }
        }
        try std.testing.expectEqual(store.epoch, model.epoch);
        try std.testing.expectEqual(store.layoutStats(), model.stats());
        var view = try store.openViewWithBudget(1_000_000);
        defer store.closeView(&view) catch {};
        for (1..options.objects + 1) |object| {
            for (directions) |direction| {
                try model.list(allocator, &listing, object, direction);
                var expected = try store.neighborsDirected(view, object, null, direction);
                defer expected.deinit(allocator);
                try std.testing.expect(identicalListing(expected.items, listing.items));
            }
        }
    }
    if (policy != null) try std.testing.expect(compactions > 0);
}

test "the base-and-delta model matches the Kernel's rows, statistics, and epochs" {
    try expectModelMatchesKernel(null);
    try expectModelMatchesKernel(.{ .delta_fraction = 0.5, .delta_cap = 4, .max_rows = 16 });
}

test "the gapped array keeps sentinels, order, and density bounds through growth and shrinkage" {
    const allocator = std.testing.allocator;
    var options = testOptions(11);
    options.objects = 30;
    options.load_edges = 2000;
    options.load_batch = 100;
    options.updates = 0;
    var workload = try generateWorkload(allocator, options);
    defer workload.deinit(allocator);
    var tracer: NullTracer = .{};
    var layout = try Gapped(NullTracer).init(allocator, options.objects, 0, &tracer);
    defer layout.deinit();
    var reference = try Reference.init(allocator, options.objects);
    defer reference.deinit();
    var listing: std.ArrayListUnmanaged(EdgeRecord) = .empty;
    defer listing.deinit(allocator);
    const initial = layout.capacities();

    const Check = struct {
        fn run(gapped: *Gapped(NullTracer), expected: *const Reference, out: *std.ArrayListUnmanaged(EdgeRecord), objects: usize) !void {
            try gapped.checkInvariants();
            try std.testing.expectEqual(expected.live, gapped.edges());
            for (0..objects + 1) |object| {
                for (directions) |direction| {
                    try gapped.list(std.testing.allocator, out, object, direction);
                    try std.testing.expect(sameListing(expected.list(object, direction), out.items));
                }
            }
        }
    };
    for (0..workload.loadBatches()) |batch| {
        try layout.applyBatch(workload.loadBatch(batch));
        try reference.applyBatch(workload.loadBatch(batch));
        try Check.run(&layout, &reference, &listing, options.objects);
    }
    const grown = layout.capacities();
    try std.testing.expect(grown[0] > initial[0] and grown[1] > initial[1]);

    // Remove all but a few edges, in a shuffled order, in batches of 100.
    var removals: std.ArrayListUnmanaged(Update) = .empty;
    defer removals.deinit(allocator);
    var prng = std.Random.DefaultPrng.init(3);
    const order = try allocator.dupe(Update, workload.load[0 .. workload.load.len - 20]);
    defer allocator.free(order);
    prng.random().shuffle(Update, order);
    var next_id: EdgeId = workload.load.len + 1;
    for (order) |update| {
        try removals.append(allocator, .{ .tombstone_id = next_id, .edge = update.edge });
        next_id += 1;
    }
    var start: usize = 0;
    while (start < removals.items.len) : (start += 100) {
        const batch = removals.items[start..@min(removals.items.len, start + 100)];
        try layout.applyBatch(batch);
        try reference.applyBatch(batch);
        try Check.run(&layout, &reference, &listing, options.objects);
    }
    const shrunk = layout.capacities();
    try std.testing.expect(shrunk[0] < grown[0] and shrunk[1] < grown[1]);
    try std.testing.expect(layout.counters.grows > 0 and layout.counters.shrinks > 0 and layout.counters.slides > 0);
    try std.testing.expectError(error.EdgeNotFound, layout.applyBatch(removals.items[0..1]));
}

test "a gapped insertion slides toward the nearer empty slot" {
    const G = Gapped(NullTracer);
    var tracer: NullTracer = .{};
    var layout = try G.init(std.testing.allocator, 1, 0, &tracer);
    defer layout.deinit();
    var slots: [12]EdgeRecord = @splat(sentinelRecord(1));
    const array: G.Array = .{ .slots = &slots };
    // Inserting at slot 6: a gap at 4 moves one record left, one at 9 three right.
    slots[4] = empty_slot;
    slots[9] = empty_slot;
    try std.testing.expectEqual(@as(?usize, 4), try layout.findNearestEmpty(&array, 6));
    // Gaps at 3 and 8 each move two records; the tie goes right.
    slots[4] = sentinelRecord(1);
    slots[9] = sentinelRecord(1);
    slots[3] = empty_slot;
    slots[8] = empty_slot;
    try std.testing.expectEqual(@as(?usize, 8), try layout.findNearestEmpty(&array, 6));
    // Past the end only the left side remains; a full array has no gap.
    try std.testing.expectEqual(@as(?usize, 8), try layout.findNearestEmpty(&array, 12));
    slots[3] = sentinelRecord(1);
    slots[8] = sentinelRecord(1);
    try std.testing.expectEqual(@as(?usize, null), try layout.findNearestEmpty(&array, 6));
}

fn tracedRun(allocator: Allocator, workload: *const Workload, objects: usize, compact: bool, gapped: bool) !struct { text: []u8, digest: u64 } {
    var recorder = TraceRecorder.init(allocator);
    defer recorder.deinit();
    var listing: std.ArrayListUnmanaged(EdgeRecord) = .empty;
    defer listing.deinit(allocator);
    var digest = digest_seed;
    const policy: ?CompactionPolicy = if (compact) .{ .delta_fraction = 0.5, .delta_cap = 4, .max_rows = 16 } else null;
    if (gapped) {
        var layout = try Gapped(TraceRecorder).init(allocator, objects, 0, &recorder);
        defer layout.deinit();
        for (0..workload.loadBatches()) |batch| try layout.applyBatch(workload.loadBatch(batch));
        recorder.active = true;
        for (0..workload.updateBatches()) |batch| {
            recorder.phase = .update;
            try layout.applyBatch(workload.updateBatch(batch));
            recorder.phase = .read;
            for (workload.batchReads(batch)) |read| {
                try layout.list(allocator, &listing, read.object, read.direction);
                digest = foldListing(digest, listing.items);
            }
        }
    } else {
        var layout = try BaseDelta(TraceRecorder).init(allocator, objects, 0, policy, &recorder);
        defer layout.deinit();
        for (0..workload.loadBatches()) |batch| try layout.applyBatch(workload.loadBatch(batch));
        _ = try layout.compactAll();
        recorder.active = true;
        for (0..workload.updateBatches()) |batch| {
            recorder.phase = .update;
            try layout.applyBatch(workload.updateBatch(batch));
            if (compact) {
                recorder.phase = .compaction;
                _ = try layout.compactStep();
            }
            recorder.phase = .read;
            for (workload.batchReads(batch)) |read| {
                try layout.list(allocator, &listing, read.object, read.direction);
                digest = foldListing(digest, listing.items);
            }
        }
    }
    const summary = recorder.summary();
    try std.testing.expect(summary.update.writes > 0 and summary.read.reads > 0);
    if (compact) try std.testing.expect(summary.compaction.writes > 0);
    return .{ .text = try recorder.text.toOwnedSlice(allocator), .digest = digest };
}

test "traces are deterministic and tracing does not change what a layout lists" {
    const allocator = std.testing.allocator;
    const options = testOptions(5);
    var workload = try generateWorkload(allocator, options);
    defer workload.deinit(allocator);
    var reference = try Reference.init(allocator, options.objects);
    defer reference.deinit();
    for (0..workload.loadBatches()) |batch| try reference.applyBatch(workload.loadBatch(batch));
    var expected = digest_seed;
    for (0..workload.updateBatches()) |batch| {
        try reference.applyBatch(workload.updateBatch(batch));
        for (workload.batchReads(batch)) |read| expected = foldListing(expected, reference.list(read.object, read.direction));
    }
    for ([_][2]bool{ .{ false, false }, .{ true, false }, .{ false, true } }) |configuration| {
        const first = try tracedRun(allocator, &workload, options.objects, configuration[0], configuration[1]);
        defer allocator.free(first.text);
        const second = try tracedRun(allocator, &workload, options.objects, configuration[0], configuration[1]);
        defer allocator.free(second.text);
        try std.testing.expectEqual(expected, first.digest);
        try std.testing.expectEqualStrings(first.text, second.text);
        try std.testing.expect(std.mem.startsWith(u8, first.text, "0x"));
        try std.testing.expect(std.mem.endsWith(u8, first.text, " R\n") or std.mem.endsWith(u8, first.text, " W\n"));
    }
}

test "the counting allocator tracks live and peak bytes" {
    var counting = CountingAllocator.init(std.testing.allocator);
    const allocator = counting.allocator();
    const first = try allocator.alloc(u8, 100);
    var second = try allocator.alloc(u64, 10);
    try std.testing.expectEqual(@as(usize, 180), counting.live);
    allocator.free(first);
    const third = try allocator.alloc(u8, 40);
    try std.testing.expectEqual(@as(usize, 120), counting.live);
    try std.testing.expectEqual(@as(usize, 180), counting.peak);
    // Growing in place or by moving both leave the new length live.
    second = try allocator.realloc(second, 20);
    try std.testing.expectEqual(@as(usize, 200), counting.live);
    allocator.free(second);
    allocator.free(third);
    try std.testing.expectEqual(@as(usize, 0), counting.live);
    try std.testing.expect(counting.peak >= 200);
}
