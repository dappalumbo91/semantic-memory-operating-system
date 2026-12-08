//! The Phase 1 Reasoning Engine for deduction and comparison (Sections 11.8, 11.20, and
//! 11.28). It follows is-a relationships and inherited properties through the Kernel's
//! public view primitives only, and records every primitive call it executes as a trace
//! step, so an explanation is a record of executed operations and not a reconstruction.
//! It combines the confidence of overlapping derivations with OVERLAP_CONFIDENCE and
//! returns a proposal; it never writes to the Kernel itself. Re-evaluation stages its
//! outcome in the caller's transaction through the Kernel's API.
const std = @import("std");
const smos = @import("root.zig");

const KernelStore = smos.KernelStore;
const View = smos.View;
const ObjectId = smos.ObjectId;
const EdgeId = smos.EdgeId;
const EdgeRecord = smos.EdgeRecord;
const Epoch = smos.Epoch;
const Dependency = smos.Dependency;
const ConclusionPlan = smos.ConclusionPlan;
const ConclusionConfidence = smos.ConclusionConfidence;
const ConclusionInput = smos.ConclusionInput;
const InheritanceStatus = smos.InheritanceStatus;
const InheritedValue = smos.InheritedValue;

// OVERLAP_CONFIDENCE (Section 11.28) --------------------------------------------------

pub const ElementKind = enum { edge, node, property };

/// One element of a derivation: an edge it follows, an intermediate node whose
/// confidence it uses, or a property record. Elements with the same kind and id are the
/// same element, so they must carry the same confidence and taint.
pub const Element = struct {
    kind: ElementKind,
    id: u64,
    confidence: f64,
    /// The element is contested or a weak override (Section 11.27).
    tainted: bool = false,
};

pub const OverlapForm = enum { exact, interval, contested };

pub const OverlapResult = struct {
    form: OverlapForm,
    /// The exact confidence, the lower bound of an interval, or 0 when contested.
    value: f64,
    upper: ?f64 = null,
    /// Contested only: the product of each tainted derivation, in input order. The
    /// alternatives exclude one another and are never averaged.
    alternatives: []f64 = &.{},
    /// The indices of the tainted derivations, listed beside the result.
    tainted: []usize = &.{},

    pub fn deinit(self: *OverlapResult, allocator: std.mem.Allocator) void {
        allocator.free(self.alternatives);
        allocator.free(self.tainted);
    }
};

/// Exact conditioning enumerates 2^n states of the n shared elements, so the cap a goal
/// may set is bounded here.
pub const max_shared_cap: usize = 16;

const ElementKey = struct { kind: ElementKind, id: u64 };

fn keyOf(element: Element) ElementKey {
    return .{ .kind = element.kind, .id = element.id };
}

fn sameElement(a: Element, b: Element) bool {
    return a.kind == b.kind and a.id == b.id;
}

/// True when the element at `index` already appeared earlier in the derivation, since
/// each element is counted once per derivation.
fn isRepeat(derivation: []const Element, index: usize) bool {
    for (derivation[0..index]) |earlier| {
        if (sameElement(earlier, derivation[index])) return true;
    }
    return false;
}

/// DERIV_PROD.
fn derivationProduct(derivation: []const Element) f64 {
    var product: f64 = 1;
    for (derivation, 0..) |element, i| {
        if (!isRepeat(derivation, i)) product *= element.confidence;
    }
    return product;
}

/// DISJOINT_UNION_VALUES.
fn disjointUnion(values: []const f64) f64 {
    var inverse: f64 = 1;
    for (values) |value| inverse *= 1 - value;
    return 1 - inverse;
}

const Prepared = struct {
    /// Bit i is set when the derivation needs shared element i.
    needs: u32,
    /// DERIV_PROD of the derivation minus the shared elements.
    rest: f64,
};

/// OVERLAP_CONFIDENCE: the probability that at least one derivation has all of its
/// elements holding, with each element an independent event that holds with
/// probability equal to its confidence. Derivations with a tainted element are left
/// out and listed; when every derivation is tainted the result is contested, with one
/// product per derivation. Above `shared_cap` shared elements the result is an
/// interval from the best single derivation to the disjoint rule.
pub fn overlapConfidence(
    allocator: std.mem.Allocator,
    derivations: []const []const Element,
    shared_cap: usize,
) !OverlapResult {
    if (derivations.len == 0) return error.NoDerivations;
    if (shared_cap > max_shared_cap) return error.SharedCapTooLarge;
    var table: std.AutoHashMapUnmanaged(ElementKey, Element) = .empty;
    defer table.deinit(allocator);
    for (derivations) |derivation| {
        for (derivation) |element| {
            if (!std.math.isFinite(element.confidence) or element.confidence < 0 or element.confidence > 1)
                return error.InvalidElementConfidence;
            const entry = try table.getOrPut(allocator, keyOf(element));
            if (!entry.found_existing) {
                entry.value_ptr.* = element;
            } else if (entry.value_ptr.confidence != element.confidence or entry.value_ptr.tainted != element.tainted) {
                return error.InconsistentElement;
            }
        }
    }

    var tainted: std.ArrayListUnmanaged(usize) = .empty;
    defer tainted.deinit(allocator);
    var untainted: std.ArrayListUnmanaged(usize) = .empty;
    defer untainted.deinit(allocator);
    for (derivations, 0..) |derivation, i| {
        const is_tainted = for (derivation) |element| {
            if (element.tainted) break true;
        } else false;
        if (is_tainted) try tainted.append(allocator, i) else try untainted.append(allocator, i);
    }

    if (untainted.items.len == 0) {
        const alternatives = try allocator.alloc(f64, tainted.items.len);
        errdefer allocator.free(alternatives);
        for (tainted.items, alternatives) |index, *value| value.* = derivationProduct(derivations[index]);
        return .{ .form = .contested, .value = 0, .alternatives = alternatives, .tainted = try tainted.toOwnedSlice(allocator) };
    }

    // The shared elements appear in two or more untainted derivations; they are kept in
    // the order first seen so the computation is deterministic.
    var counts: std.AutoArrayHashMapUnmanaged(ElementKey, u32) = .empty;
    defer counts.deinit(allocator);
    for (untainted.items) |index| {
        const derivation = derivations[index];
        for (derivation, 0..) |element, i| {
            if (isRepeat(derivation, i)) continue;
            const entry = try counts.getOrPut(allocator, keyOf(element));
            entry.value_ptr.* = if (entry.found_existing) entry.value_ptr.* + 1 else 1;
        }
    }
    var shared: std.ArrayListUnmanaged(Element) = .empty;
    defer shared.deinit(allocator);
    for (counts.keys(), counts.values()) |key, count| {
        if (count >= 2) try shared.append(allocator, table.get(key).?);
    }

    if (shared.items.len > shared_cap) {
        const products = try allocator.alloc(f64, untainted.items.len);
        defer allocator.free(products);
        var lower: f64 = 0;
        for (untainted.items, products) |index, *product| {
            product.* = derivationProduct(derivations[index]);
            lower = @max(lower, product.*);
        }
        const upper = @max(lower, disjointUnion(products));
        return .{ .form = .interval, .value = lower, .upper = upper, .tainted = try tainted.toOwnedSlice(allocator) };
    }

    const prepared = try allocator.alloc(Prepared, untainted.items.len);
    defer allocator.free(prepared);
    for (untainted.items, prepared) |index, *entry| {
        const derivation = derivations[index];
        entry.* = .{ .needs = 0, .rest = 1 };
        for (derivation, 0..) |element, i| {
            if (isRepeat(derivation, i)) continue;
            const bit: ?usize = for (shared.items, 0..) |candidate, b| {
                if (sameElement(candidate, element)) break b;
            } else null;
            if (bit) |b| {
                entry.needs |= @as(u32, 1) << @intCast(b);
            } else {
                entry.rest *= element.confidence;
            }
        }
    }
    const active = try allocator.alloc(f64, prepared.len);
    defer allocator.free(active);
    const states = @as(u32, 1) << @intCast(shared.items.len);
    var total: f64 = 0;
    var state: u32 = 0;
    while (state < states) : (state += 1) {
        var weight: f64 = 1;
        for (shared.items, 0..) |element, b| {
            const holds = (state & (@as(u32, 1) << @intCast(b))) != 0;
            weight *= if (holds) element.confidence else 1 - element.confidence;
        }
        if (weight == 0) continue;
        var count: usize = 0;
        for (prepared) |entry| {
            if ((entry.needs & ~state) == 0) {
                active[count] = entry.rest;
                count += 1;
            }
        }
        total += weight * disjointUnion(active[0..count]);
    }
    return .{ .form = .exact, .value = @min(total, 1), .tainted = try tainted.toOwnedSlice(allocator) };
}

// Deduction (Section 11.20) ------------------------------------------------------------

/// The Kernel primitives a deduction or comparison calls.
pub const Primitive = enum { get_object, key_definition, resolve_inheritance, neighbors, compare_objects };

/// One executed primitive call, with its arguments and what it returned.
pub const TraceStep = struct {
    primitive: Primitive,
    /// The epoch of the view the primitive read.
    epoch: Epoch,
    object: ObjectId = 0,
    relation: ?u32 = null,
    key: ?[]const u8 = null,
    cardinality: ?smos.Cardinality = null,
    /// get_object: the object the identifier resolved to.
    resolved: ?ObjectId = null,
    /// compare_objects: the second object.
    other: ?ObjectId = null,
    /// neighbors: the identifiers of the edges returned, in order.
    edges: []const EdgeId = &.{},
    /// resolve_inheritance: the status, or null when no record of the key was found,
    /// and the holders of the nearest values. compare_objects: the holders of every
    /// compared value on either side, ascending.
    status: ?InheritanceStatus = null,
    sources: []const ObjectId = &.{},
};

pub const Outcome = enum {
    /// The search was complete and found at least one derivation.
    derived,
    /// The search was complete and found none.
    no_derivation,
    /// The search stopped at a limit, so nothing is concluded.
    incomplete,
};

pub const Limit = enum { depth, paths, operations, edge_scans, time };

pub const Options = struct {
    /// Is-a levels explored from the subject.
    max_depth: u32 = 16,
    /// Derivations enumerated before the search stops at the path limit.
    max_paths: usize = 64,
    /// Shared elements handled exactly; above it the confidence is an interval.
    shared_cap: usize = 8,

    fn validate(options: Options) !void {
        if (options.max_depth == 0 or options.max_paths == 0) return error.InvalidOptions;
        if (options.shared_cap > max_shared_cap) return error.SharedCapTooLarge;
    }
};

/// One value of a contested property deduction with its confidence.
pub const Alternative = struct { value: []const u8, confidence: f32 };

pub const Deduction = struct {
    arena: *std.heap.ArenaAllocator,
    /// The plan as run, with the subject and target resolved through merges.
    plan: ConclusionPlan,
    epoch: Epoch,
    outcome: Outcome = .incomplete,
    /// Why nothing was concluded; set unless the outcome is derived.
    reason: ?[]const u8 = null,
    limit: ?Limit = null,
    statement: []const u8 = "",
    confidence: ?ConclusionConfidence = null,
    /// Contested property deductions: one confidence per alternative value, highest
    /// first. The alternatives exclude one another and are never averaged.
    alternatives: []const Alternative = &.{},
    derivations: []const []const Element = &.{},
    trace: []const TraceStep = &.{},
    dependencies: []const Dependency = &.{},
    /// Expanded objects with no outgoing is-a relationship (self-monitoring).
    dead_ends: usize = 0,

    fn create(child: std.mem.Allocator, epoch: Epoch, plan: ConclusionPlan) !Deduction {
        const arena = try child.create(std.heap.ArenaAllocator);
        arena.* = std.heap.ArenaAllocator.init(child);
        return .{ .arena = arena, .plan = plan, .epoch = epoch };
    }

    pub fn deinit(self: *Deduction) void {
        const child = self.arena.child_allocator;
        self.arena.deinit();
        child.destroy(self.arena);
    }

    /// The candidate conclusion for the Kernel (the Propose step). Only a derived
    /// result can be proposed; `reason` explains any other outcome.
    pub fn proposal(self: *const Deduction, goal: ?smos.GoalId, provenance: ?smos.ProvenanceId) !ConclusionInput {
        if (self.outcome != .derived) return error.NothingDerived;
        return .{
            .statement = self.statement,
            .plan = self.plan,
            .confidence = self.confidence.?,
            .goal = goal,
            .provenance = provenance,
            .dependencies = self.dependencies,
        };
    }

    fn stop(self: *Deduction, explorer: *const Explorer) Deduction {
        self.outcome = .incomplete;
        self.limit = explorer.limit.?;
        self.reason = limitReason(explorer.limit.?);
        self.trace = explorer.trace.items;
        self.dead_ends = explorer.dead_ends;
        return self.*;
    }

    fn fail(self: *Deduction, explorer: *const Explorer, reason: []const u8) Deduction {
        self.outcome = .no_derivation;
        self.reason = reason;
        self.trace = explorer.trace.items;
        self.dead_ends = explorer.dead_ends;
        return self.*;
    }
};

fn limitReason(limit: Limit) []const u8 {
    return switch (limit) {
        .depth => "the is-a search reached the depth limit",
        .paths => "the derivations exceeded the path limit",
        .operations => "the view's operation budget was exhausted",
        .edge_scans => "the view's edge-scan budget was exhausted",
        .time => "the view's time budget was exhausted",
    };
}

const Path = struct { end: ObjectId, edges: []const EdgeRecord };

/// One side of a RESOLVE_INHERITANCE result, copied out of the Kernel.
pub const Resolution = struct {
    status: InheritanceStatus,
    values: []const InheritedValue,
    shadowed: []const InheritedValue,
};

/// Calls the Kernel's view primitives and records each executed call. A budget error
/// stops the search and is recorded as a limit; every other error is returned.
const Explorer = struct {
    store: *KernelStore,
    view: View,
    arena: std.mem.Allocator,
    trace: std.ArrayListUnmanaged(TraceStep) = .empty,
    /// The is-a edges returned for each expanded object, in expansion order.
    expanded: std.AutoArrayHashMapUnmanaged(ObjectId, []const EdgeRecord) = .empty,
    limit: ?Limit = null,
    dead_ends: usize = 0,

    /// Records which budget stopped a call. Both budgets raise BudgetExhausted, so the
    /// operation count taken before the call separates them: a call that began with
    /// operations left and ended with the edge scans spent stopped at the scans. For
    /// RESOLVE_INHERITANCE, which charges several operations, a stop with both budgets
    /// empty is attributed to edge scans.
    fn budgetStop(self: *Explorer, err: anyerror, operations_before: u32) void {
        if (err == error.TimeBudgetExhausted) {
            self.limit = .time;
            return;
        }
        const operations = self.store.remainingBudget(self.view) catch 0;
        const scans = self.store.remainingEdgeScans(self.view) catch null;
        const scans_spent = scans != null and scans.? == 0;
        self.limit = if (operations != 0 or (scans_spent and operations_before != 0)) .edge_scans else .operations;
    }

    fn operationsLeft(self: *Explorer) u32 {
        return self.store.remainingBudget(self.view) catch 0;
    }

    fn getObject(self: *Explorer, id: ObjectId) !?smos.ObjectCore {
        const before = self.operationsLeft();
        const object = self.store.getObject(self.view, id) catch |err| switch (err) {
            error.BudgetExhausted, error.TimeBudgetExhausted => {
                self.budgetStop(err, before);
                return null;
            },
            else => return err,
        };
        try self.trace.append(self.arena, .{
            .primitive = .get_object,
            .epoch = self.view.epoch,
            .object = id,
            .resolved = object.id,
        });
        return object;
    }

    fn keyDefinition(self: *Explorer, key: []const u8, out: *?smos.KeyDefinition) !bool {
        const before = self.operationsLeft();
        out.* = self.store.getKeyDefinition(self.view, key) catch |err| switch (err) {
            error.BudgetExhausted, error.TimeBudgetExhausted => {
                self.budgetStop(err, before);
                return false;
            },
            else => return err,
        };
        try self.trace.append(self.arena, .{
            .primitive = .key_definition,
            .epoch = self.view.epoch,
            .key = try self.arena.dupe(u8, key),
        });
        return true;
    }

    fn resolve(
        self: *Explorer,
        object: ObjectId,
        key: []const u8,
        cardinality: smos.Cardinality,
        out: *?Resolution,
    ) !bool {
        const before = self.operationsLeft();
        var found = self.store.resolveInheritance(self.view, object, key, cardinality) catch |err| switch (err) {
            error.BudgetExhausted, error.TimeBudgetExhausted => {
                self.budgetStop(err, before);
                return false;
            },
            else => return err,
        };
        defer if (found) |*result| result.deinit(self.store.allocator);
        var step: TraceStep = .{
            .primitive = .resolve_inheritance,
            .epoch = self.view.epoch,
            .object = object,
            .key = try self.arena.dupe(u8, key),
            .cardinality = cardinality,
        };
        out.* = null;
        if (found) |result| {
            const values = try self.copyValues(result.values.items);
            const sources = try self.arena.alloc(ObjectId, values.len);
            for (values, sources) |value, *source| source.* = value.source;
            step.status = result.status;
            step.sources = sources;
            out.* = .{ .status = result.status, .values = values, .shadowed = try self.copyValues(result.shadowed.items) };
        }
        try self.trace.append(self.arena, step);
        return true;
    }

    fn copyValues(self: *Explorer, values: []const InheritedValue) ![]const InheritedValue {
        const copy = try self.arena.dupe(InheritedValue, values);
        for (copy) |*value| value.value = try self.arena.dupe(u8, value.value);
        return copy;
    }

    fn copyResolution(
        self: *Explorer,
        found: ?smos.InheritanceResult,
        sources: *std.AutoArrayHashMapUnmanaged(ObjectId, void),
    ) !?Resolution {
        const result = found orelse return null;
        for (result.values.items) |value| try sources.put(self.arena, value.source, {});
        return .{
            .status = result.status,
            .values = try self.copyValues(result.values.items),
            .shadowed = try self.copyValues(result.shadowed.items),
        };
    }

    /// COMPARE_OBJECTS. Null when a budget stopped it.
    fn compareObjects(self: *Explorer, left: ObjectId, right: ObjectId) !?[]const ComparedKey {
        const before = self.operationsLeft();
        var result = self.store.compareInherited(self.view, left, right) catch |err| switch (err) {
            error.BudgetExhausted, error.TimeBudgetExhausted => {
                self.budgetStop(err, before);
                return null;
            },
            else => return err,
        };
        defer result.deinit(self.store.allocator);
        var sources: std.AutoArrayHashMapUnmanaged(ObjectId, void) = .empty;
        const entries = try self.arena.alloc(ComparedKey, result.entries.items.len);
        for (result.entries.items, entries) |entry, *out| {
            out.* = .{
                .key = try self.arena.dupe(u8, entry.key),
                .category = entry.category,
                .left = try self.copyResolution(entry.left, &sources),
                .right = try self.copyResolution(entry.right, &sources),
                .inherited = entry.inherited,
            };
        }
        const holders = try self.arena.dupe(ObjectId, sources.keys());
        std.mem.sort(ObjectId, holders, {}, std.sort.asc(ObjectId));
        try self.trace.append(self.arena, .{
            .primitive = .compare_objects,
            .epoch = self.view.epoch,
            .object = left,
            .other = right,
            .sources = holders,
        });
        return entries;
    }

    fn neighbors(self: *Explorer, object: ObjectId) !?[]const EdgeRecord {
        const before = self.operationsLeft();
        var edges = self.store.neighbors(self.view, object, smos.REL_IS_A) catch |err| switch (err) {
            error.BudgetExhausted, error.TimeBudgetExhausted => {
                self.budgetStop(err, before);
                return null;
            },
            else => return err,
        };
        defer edges.deinit(self.store.allocator);
        const copy = try self.arena.dupe(EdgeRecord, edges.items);
        const ids = try self.arena.alloc(EdgeId, copy.len);
        for (copy, ids) |edge, *id| id.* = edge.id;
        try self.trace.append(self.arena, .{
            .primitive = .neighbors,
            .epoch = self.view.epoch,
            .object = object,
            .relation = smos.REL_IS_A,
            .edges = ids,
        });
        return copy;
    }

    /// Expands every object reachable over is-a relationships from `start`, except
    /// `stop_at`, with one NEIGHBORS call each, in breadth-first order. An object
    /// expanded by an earlier call reuses its recorded result, so lineages explored in
    /// turn read a shared ancestor once. False when a budget or the depth limit stopped
    /// it; objects at the depth limit are not expanded, so paths beyond them would be
    /// missed.
    fn explore(self: *Explorer, start: ObjectId, stop_at: ?ObjectId, max_depth: u32) !bool {
        const Item = struct { id: ObjectId, depth: u32 };
        var queue: std.ArrayListUnmanaged(Item) = .empty;
        var seen: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
        try seen.put(self.arena, start, {});
        try queue.append(self.arena, .{ .id = start, .depth = 0 });
        var index: usize = 0;
        while (index < queue.items.len) : (index += 1) {
            const item = queue.items[index];
            if (stop_at != null and item.id == stop_at.?) continue;
            if (item.depth == max_depth) {
                self.limit = .depth;
                return false;
            }
            const edges = self.expanded.get(item.id) orelse read: {
                const read = (try self.neighbors(item.id)) orelse return false;
                try self.expanded.put(self.arena, item.id, read);
                if (read.len == 0) self.dead_ends += 1;
                break :read read;
            };
            for (edges) |edge| {
                if (seen.contains(edge.target)) continue;
                try seen.put(self.arena, edge.target, {});
                try queue.append(self.arena, .{ .id = edge.target, .depth = item.depth + 1 });
            }
        }
        return true;
    }

    /// Every simple is-a path from `start` to one of `ends` over the expanded objects;
    /// a path to an end may continue to another. Null when there are more than
    /// `max_paths`. No primitive is called: the paths reuse the recorded NEIGHBORS
    /// results.
    fn paths(self: *Explorer, start: ObjectId, ends: []const ObjectId, max_paths: usize) !?[]const Path {
        // The walk enters only objects from which an end is reachable, so every branch
        // it takes yields a path and the walk is bounded by the path limit.
        var reaches: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
        for (ends) |end| try reaches.put(self.arena, end, {});
        var grew = true;
        while (grew) {
            grew = false;
            for (self.expanded.keys(), self.expanded.values()) |id, edges| {
                if (reaches.contains(id)) continue;
                for (edges) |edge| {
                    if (!reaches.contains(edge.target)) continue;
                    try reaches.put(self.arena, id, {});
                    grew = true;
                    break;
                }
            }
        }
        var walk: Walk = .{ .explorer = self, .ends = ends, .max_paths = max_paths, .reaches = &reaches };
        try walk.on_path.put(self.arena, start, {});
        if (reaches.contains(start)) try walk.visit(start);
        if (walk.truncated) {
            self.limit = .paths;
            return null;
        }
        return walk.found.items;
    }
};

const Walk = struct {
    explorer: *Explorer,
    ends: []const ObjectId,
    max_paths: usize,
    reaches: *const std.AutoHashMapUnmanaged(ObjectId, void),
    stack: std.ArrayListUnmanaged(EdgeRecord) = .empty,
    on_path: std.AutoHashMapUnmanaged(ObjectId, void) = .empty,
    found: std.ArrayListUnmanaged(Path) = .empty,
    truncated: bool = false,

    fn visit(self: *Walk, node: ObjectId) error{OutOfMemory}!void {
        const arena = self.explorer.arena;
        if (std.mem.indexOfScalar(ObjectId, self.ends, node) != null) {
            if (self.found.items.len == self.max_paths) {
                self.truncated = true;
                return;
            }
            try self.found.append(arena, .{ .end = node, .edges = try arena.dupe(EdgeRecord, self.stack.items) });
        }
        const edges = self.explorer.expanded.get(node) orelse return;
        for (edges) |edge| {
            if (self.truncated) return;
            if (!self.reaches.contains(edge.target) or self.on_path.contains(edge.target)) continue;
            try self.on_path.put(arena, edge.target, {});
            try self.stack.append(arena, edge);
            try self.visit(edge.target);
            _ = self.stack.pop();
            _ = self.on_path.remove(edge.target);
        }
    }
};

const DependencyList = struct {
    items: std.ArrayListUnmanaged(Dependency) = .empty,

    fn add(self: *DependencyList, arena: std.mem.Allocator, dependency: Dependency) !void {
        for (self.items.items) |listed| {
            if (listed.eql(dependency)) return;
        }
        try self.items.append(arena, dependency);
    }
};

/// The edges of a path, followed by an optional property record.
fn pathElements(arena: std.mem.Allocator, path: Path, last: ?Element) ![]const Element {
    const elements = try arena.alloc(Element, path.edges.len + @intFromBool(last != null));
    for (path.edges, elements[0..path.edges.len]) |edge, *element| {
        element.* = .{ .kind = .edge, .id = edge.id, .confidence = edge.confidence };
    }
    if (last) |element| elements[path.edges.len] = element;
    return elements;
}

fn narrow(value: f64) f32 {
    return @floatCast(std.math.clamp(value, 0, 1));
}

fn conclusionConfidence(result: OverlapResult) ConclusionConfidence {
    return switch (result.form) {
        .exact => .{ .value = narrow(result.value) },
        .interval => .{ .form = .interval, .value = narrow(result.value), .upper = narrow(result.upper.?) },
        .contested => unreachable,
    };
}

/// Deduction over is-a relationships: every simple is-a path from the subject to the
/// target is a derivation whose elements are its edges, and the paths are combined by
/// OVERLAP_CONFIDENCE. The dependency record lists both objects, every expanded
/// object and its outgoing relationships (so a new or removed path marks the
/// conclusion stale), and every edge on a path.
pub fn deduceIsA(store: *KernelStore, view: View, subject: ObjectId, target: ObjectId, options: Options) !Deduction {
    try options.validate();
    var deduction = try Deduction.create(store.allocator, view.epoch, .{ .kind = .is_a, .subject = subject, .target = target });
    errdefer deduction.deinit();
    const arena = deduction.arena.allocator();
    var explorer: Explorer = .{ .store = store, .view = view, .arena = arena };
    const from = (try explorer.getObject(subject)) orelse return deduction.stop(&explorer);
    const to = (try explorer.getObject(target)) orelse return deduction.stop(&explorer);
    if (from.id == to.id) return error.InvalidPlan;
    deduction.plan.subject = from.id;
    deduction.plan.target = to.id;
    if (!try explorer.explore(from.id, to.id, options.max_depth)) return deduction.stop(&explorer);
    const found = (try explorer.paths(from.id, &.{to.id}, options.max_paths)) orelse return deduction.stop(&explorer);
    if (found.len == 0) return deduction.fail(&explorer, "no is-a path from the subject reaches the target");

    const derivations = try arena.alloc([]const Element, found.len);
    for (found, derivations) |path, *derivation| derivation.* = try pathElements(arena, path, null);
    deduction.confidence = conclusionConfidence(try overlapConfidence(arena, derivations, options.shared_cap));

    var dependencies: DependencyList = .{};
    try dependencies.add(arena, .{ .kind = .object, .id = from.id });
    try dependencies.add(arena, .{ .kind = .object, .id = to.id });
    for (explorer.expanded.keys()) |id| {
        try dependencies.add(arena, .{ .kind = .object, .id = id });
        try dependencies.add(arena, .{ .kind = .outgoing, .id = id });
    }
    for (found) |path| {
        for (path.edges) |edge| try dependencies.add(arena, .{ .kind = .edge, .id = edge.id });
    }

    deduction.outcome = .derived;
    deduction.statement = try std.fmt.allocPrint(arena, "{s} is-a {s}", .{ from.name, to.name });
    deduction.derivations = derivations;
    deduction.dependencies = dependencies.items.items;
    deduction.trace = explorer.trace.items;
    deduction.dead_ends = explorer.dead_ends;
    return deduction;
}

/// Deduction over inherited properties. RESOLVE_INHERITANCE selects the records; each
/// is-a path from the subject to a record's holder, followed by the record, is a
/// derivation. With `value` null the conclusion is about the leading resolved value.
/// A contested result or a weak override taints every derivation, so the conclusion is
/// contested and its confidence is reported once per alternative value: for a weak
/// override, the overriding value and each more confident value it shadows. The
/// dependency record lists every object of the lineage with its outgoing relationships
/// and its records of the key, or its key slot when it holds none, since a new nearer
/// record would change the result.
pub fn deduceProperty(
    store: *KernelStore,
    view: View,
    subject: ObjectId,
    key: []const u8,
    value: ?[]const u8,
    options: Options,
) !Deduction {
    try options.validate();
    var deduction = try Deduction.create(store.allocator, view.epoch, .{ .kind = .property_value, .subject = subject });
    errdefer deduction.deinit();
    const arena = deduction.arena.allocator();
    deduction.plan.key = try arena.dupe(u8, key);
    if (value) |wanted| deduction.plan.value = try arena.dupe(u8, wanted);
    var explorer: Explorer = .{ .store = store, .view = view, .arena = arena };
    const holder = (try explorer.getObject(subject)) orelse return deduction.stop(&explorer);
    deduction.plan.subject = holder.id;
    var definition: ?smos.KeyDefinition = null;
    if (!try explorer.keyDefinition(key, &definition)) return deduction.stop(&explorer);
    const cardinality: smos.Cardinality = if (definition) |registered| registered.cardinality else .single;
    const inherited = if (definition) |registered| registered.inherited else true;
    var resolved: ?Resolution = null;
    if (!try explorer.resolve(holder.id, key, cardinality, &resolved)) return deduction.stop(&explorer);
    const resolution = resolved orelse return deduction.fail(&explorer, "no record of the key in the subject's lineage");
    const concluded = deduction.plan.value orelse try arena.dupe(u8, resolution.values[0].value);
    deduction.plan.value = concluded;

    const contested = resolution.status == .contested or resolution.status == .weak_override;
    var entries: std.ArrayListUnmanaged(InheritedValue) = .empty;
    for (resolution.values) |entry| {
        if (contested or std.mem.eql(u8, entry.value, concluded)) try entries.append(arena, entry);
    }
    if (resolution.status == .weak_override) {
        for (resolution.shadowed) |entry| {
            if (entry.confidence > resolution.values[0].confidence + smos.weak_override_margin)
                try entries.append(arena, entry);
        }
    }
    const supported = for (entries.items) |entry| {
        if (std.mem.eql(u8, entry.value, concluded)) break true;
    } else false;
    if (!supported) return deduction.fail(&explorer, if (cardinality == .single and !contested)
        "the key resolves to another value"
    else
        "no record in the lineage holds the value");

    if (inherited and !try explorer.explore(holder.id, null, options.max_depth)) return deduction.stop(&explorer);
    var sources: std.ArrayListUnmanaged(ObjectId) = .empty;
    for (entries.items) |entry| {
        if (std.mem.indexOfScalar(ObjectId, sources.items, entry.source) == null) try sources.append(arena, entry.source);
    }
    const found = (try explorer.paths(holder.id, sources.items, options.max_paths)) orelse return deduction.stop(&explorer);

    var derivations: std.ArrayListUnmanaged([]const Element) = .empty;
    var owners: std.ArrayListUnmanaged(usize) = .empty;
    for (entries.items, 0..) |entry, index| {
        const record: Element = .{ .kind = .property, .id = index, .confidence = entry.confidence, .tainted = contested };
        for (found) |path| {
            if (path.end != entry.source) continue;
            try derivations.append(arena, try pathElements(arena, path, record));
            try owners.append(arena, index);
        }
    }
    if (derivations.items.len == 0) return deduction.fail(&explorer, "no is-a path reaches a holder of the value");

    if (!contested) {
        deduction.confidence = conclusionConfidence(try overlapConfidence(arena, derivations.items, options.shared_cap));
    } else {
        // Every derivation is tainted, so the conclusion is contested. The derivations
        // that support one value are combined by the overlap rule (the lower bound when
        // the cap is exceeded), and each value is reported once.
        var alternatives: std.ArrayListUnmanaged(Alternative) = .empty;
        for (entries.items) |entry| {
            const listed = for (alternatives.items) |alternative| {
                if (std.mem.eql(u8, alternative.value, entry.value)) break true;
            } else false;
            if (listed) continue;
            var group: std.ArrayListUnmanaged([]const Element) = .empty;
            for (derivations.items, owners.items) |derivation, owner| {
                if (!std.mem.eql(u8, entries.items[owner].value, entry.value)) continue;
                const untainted = try arena.dupe(Element, derivation);
                for (untainted) |*element| element.tainted = false;
                try group.append(arena, untainted);
            }
            if (group.items.len == 0) continue;
            const combined = try overlapConfidence(arena, group.items, options.shared_cap);
            try alternatives.append(arena, .{ .value = entry.value, .confidence = narrow(combined.value) });
        }
        std.mem.sort(Alternative, alternatives.items, {}, struct {
            fn higher(_: void, a: Alternative, b: Alternative) bool {
                if (a.confidence != b.confidence) return a.confidence > b.confidence;
                return std.mem.lessThan(u8, a.value, b.value);
            }
        }.higher);
        const values = try arena.alloc(f32, alternatives.items.len);
        for (alternatives.items, values) |alternative, *slot| slot.* = alternative.confidence;
        deduction.confidence = .{ .form = .contested, .value = 0, .alternatives = values };
        deduction.alternatives = alternatives.items;
    }

    var dependencies: DependencyList = .{};
    try dependencies.add(arena, .{ .kind = .object, .id = holder.id });
    const subject_only = [_]ObjectId{holder.id};
    const lineage: []const ObjectId = if (inherited) explorer.expanded.keys() else &subject_only;
    for (lineage) |id| {
        try dependencies.add(arena, .{ .kind = .object, .id = id });
        if (inherited) try dependencies.add(arena, .{ .kind = .outgoing, .id = id });
        const holds = for ([_][]const InheritedValue{ resolution.values, resolution.shadowed }) |list| {
            const present = for (list) |entry| {
                if (entry.source == id) break true;
            } else false;
            if (present) break true;
        } else false;
        try dependencies.add(arena, .{ .kind = if (holds) .property else .key_slot, .id = id, .key = deduction.plan.key });
    }
    for (derivations.items) |derivation| {
        for (derivation) |element| {
            if (element.kind == .edge) try dependencies.add(arena, .{ .kind = .edge, .id = element.id });
        }
    }

    deduction.outcome = .derived;
    deduction.statement = try std.fmt.allocPrint(arena, "{s} {s} = {s}", .{ holder.name, key, concluded });
    deduction.derivations = derivations.items;
    deduction.dependencies = dependencies.items.items;
    deduction.trace = explorer.trace.items;
    deduction.dead_ends = explorer.dead_ends;
    return deduction;
}

// Comparison (Sections 11.8 and 11.20) --------------------------------------------------

/// One key compared between two objects: each side's inheritance result, or null when
/// the key does not resolve on that side.
pub const ComparedKey = struct {
    key: []const u8,
    category: smos.ComparisonCategory,
    left: ?Resolution,
    right: ?Resolution,
    /// False when the key is registered as not inherited. The dependency record then
    /// lists only the two objects for that key.
    inherited: bool = true,
};

pub const ComparisonOutcome = enum {
    /// Both lineages were read and every key was compared.
    compared,
    /// A limit stopped the comparison, so no key is reported.
    incomplete,
};

/// A comparison is a read and, when it completes, a conclusion plan. The statement
/// names the category of each key and is frozen with the conclusion. Confidence is
/// exact 1 when no key is contested, and the contested form when one is: the
/// alternatives are the leading confidences already on those keys, not a new formula.
/// The displayed answer keeps its own sentence and does not copy this statement.
pub const Comparison = struct {
    arena: *std.heap.ArenaAllocator,
    epoch: Epoch,
    /// The objects as compared, resolved through merges.
    left: ObjectId,
    right: ObjectId,
    outcome: ComparisonOutcome = .incomplete,
    /// Why nothing is reported; set when the outcome is incomplete.
    reason: ?[]const u8 = null,
    limit: ?Limit = null,
    /// Ordered by key. Contested keys keep both results; nothing is chosen.
    entries: []const ComparedKey = &.{},
    trace: []const TraceStep = &.{},
    /// Expanded objects with no outgoing is-a relationship (self-monitoring).
    dead_ends: usize = 0,
    /// Set when the outcome is compared. Re-evaluation reruns the same plan.
    plan: ConclusionPlan = .{ .kind = .comparison, .subject = 0 },
    statement: []const u8 = "",
    confidence: ?ConclusionConfidence = null,
    dependencies: []const Dependency = &.{},

    pub fn deinit(self: *Comparison) void {
        const child = self.arena.child_allocator;
        self.arena.deinit();
        child.destroy(self.arena);
    }

    /// The candidate conclusion for the Kernel. Only a completed comparison can be
    /// proposed.
    pub fn proposal(self: *const Comparison, goal: ?smos.GoalId, provenance: ?smos.ProvenanceId) !ConclusionInput {
        if (self.outcome != .compared) return error.NothingDerived;
        return .{
            .statement = self.statement,
            .plan = self.plan,
            .confidence = self.confidence.?,
            .goal = goal,
            .provenance = provenance,
            .dependencies = self.dependencies,
        };
    }

    pub fn count(self: *const Comparison, category: smos.ComparisonCategory) usize {
        var total: usize = 0;
        for (self.entries) |entry| {
            if (entry.category == category) total += 1;
        }
        return total;
    }

    fn stop(self: *Comparison, explorer: *const Explorer) Comparison {
        self.outcome = .incomplete;
        self.limit = explorer.limit.?;
        self.reason = limitReason(explorer.limit.?);
        self.trace = explorer.trace.items;
        self.dead_ends = explorer.dead_ends;
        return self.*;
    }
};

/// Comparison of two objects by their inherited values. The engine reads each lineage
/// with NEIGHBORS, so the trace names the is-a edges, and then calls COMPARE_OBJECTS,
/// whose trace step names the holder of every compared value; every step records the
/// view epoch (I5). A path limit does not apply, since no derivations are enumerated.
pub fn compare(store: *KernelStore, view: View, left: ObjectId, right: ObjectId, options: Options) !Comparison {
    try options.validate();
    const arena_state = try store.allocator.create(std.heap.ArenaAllocator);
    arena_state.* = std.heap.ArenaAllocator.init(store.allocator);
    var comparison: Comparison = .{ .arena = arena_state, .epoch = view.epoch, .left = left, .right = right };
    errdefer comparison.deinit();
    var explorer: Explorer = .{ .store = store, .view = view, .arena = arena_state.allocator() };
    const a = (try explorer.getObject(left)) orelse return comparison.stop(&explorer);
    const b = (try explorer.getObject(right)) orelse return comparison.stop(&explorer);
    if (a.id == b.id) return error.InvalidPlan;
    comparison.left = a.id;
    comparison.right = b.id;
    if (!try explorer.explore(a.id, null, options.max_depth)) return comparison.stop(&explorer);
    if (!try explorer.explore(b.id, null, options.max_depth)) return comparison.stop(&explorer);
    const entries = (try explorer.compareObjects(a.id, b.id)) orelse return comparison.stop(&explorer);
    comparison.outcome = .compared;
    comparison.entries = entries;
    comparison.trace = explorer.trace.items;
    comparison.dead_ends = explorer.dead_ends;
    try recordComparisonPlan(&comparison, &explorer);
    return comparison;
}

/// The plan a completed comparison proposes. Dependencies are both objects, every
/// expanded object and its outgoing is-a edges, and a property or key slot for each
/// key on the objects that were read. The statement lists categories, so a different
/// shared, differing, or contested set is a different conclusion.
fn recordComparisonPlan(comparison: *Comparison, explorer: *const Explorer) !void {
    const arena = comparison.arena.allocator();
    comparison.plan = .{ .kind = .comparison, .subject = comparison.left, .target = comparison.right };
    comparison.statement = try comparisonStatement(arena, comparison.left, comparison.right, comparison.entries);
    comparison.confidence = try comparisonConfidence(arena, comparison.entries);
    var dependencies: DependencyList = .{};
    try dependencies.add(arena, .{ .kind = .object, .id = comparison.left });
    try dependencies.add(arena, .{ .kind = .object, .id = comparison.right });
    for (explorer.expanded.keys(), explorer.expanded.values()) |id, edges| {
        try dependencies.add(arena, .{ .kind = .object, .id = id });
        try dependencies.add(arena, .{ .kind = .outgoing, .id = id });
        for (edges) |edge| try dependencies.add(arena, .{ .kind = .edge, .id = edge.id });
    }
    for (comparison.entries) |entry| {
        const left_line = try sideLineage(arena, explorer, comparison.left, entry.inherited);
        const right_line = try sideLineage(arena, explorer, comparison.right, entry.inherited);
        for (left_line) |id| try addKeyDependency(&dependencies, arena, entry, id);
        for (right_line) |id| try addKeyDependency(&dependencies, arena, entry, id);
    }
    comparison.dependencies = dependencies.items.items;
}

fn comparisonStatement(arena: std.mem.Allocator, left: ObjectId, right: ObjectId, entries: []const ComparedKey) ![]const u8 {
    const categories = [_]smos.ComparisonCategory{ .shared, .different, .contested, .left_only, .right_only };
    const names = [_][]const u8{ "shared", "different", "contested", "left_only", "right_only" };
    var parts: [categories.len][]const u8 = undefined;
    for (categories, names, &parts) |category, name, *part| {
        var keys: std.ArrayListUnmanaged([]const u8) = .empty;
        for (entries) |entry| if (entry.category == category) try keys.append(arena, entry.key);
        const listed = if (keys.items.len == 0) "none" else try std.mem.join(arena, ",", keys.items);
        part.* = try std.fmt.allocPrint(arena, "{s}:{s}", .{ name, listed });
    }
    return std.fmt.allocPrint(arena, "{d} compared with {d}; {s}; {s}; {s}; {s}; {s}", .{
        left, right, parts[0], parts[1], parts[2], parts[3], parts[4],
    });
}

fn comparisonConfidence(arena: std.mem.Allocator, entries: []const ComparedKey) !ConclusionConfidence {
    var alternatives: std.ArrayListUnmanaged(f32) = .empty;
    for (entries) |entry| {
        if (entry.category != .contested) continue;
        var best: f32 = 0;
        for ([_]?Resolution{ entry.left, entry.right }) |side| {
            const found = side orelse continue;
            if (found.values.len == 0) continue;
            best = @max(best, found.values[0].confidence);
        }
        try alternatives.append(arena, best);
    }
    if (alternatives.items.len == 0) return .{ .value = 1 };
    return .{ .form = .contested, .value = 0, .alternatives = alternatives.items };
}

fn sideLineage(arena: std.mem.Allocator, explorer: *const Explorer, start: ObjectId, inherited: bool) ![]const ObjectId {
    if (!inherited) {
        const only = try arena.alloc(ObjectId, 1);
        only[0] = start;
        return only;
    }
    var list: std.ArrayListUnmanaged(ObjectId) = .empty;
    var seen: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
    try list.append(arena, start);
    try seen.put(arena, start, {});
    var index: usize = 0;
    while (index < list.items.len) : (index += 1) {
        const edges = explorer.expanded.get(list.items[index]) orelse continue;
        for (edges) |edge| {
            if (seen.contains(edge.target)) continue;
            try seen.put(arena, edge.target, {});
            try list.append(arena, edge.target);
        }
    }
    return list.items;
}

fn resolutionHolds(side: ?Resolution, id: ObjectId) bool {
    const found = side orelse return false;
    for (found.values) |value| if (value.source == id) return true;
    for (found.shadowed) |value| if (value.source == id) return true;
    return false;
}

fn addKeyDependency(
    dependencies: *DependencyList,
    arena: std.mem.Allocator,
    entry: ComparedKey,
    id: ObjectId,
) !void {
    const holds = resolutionHolds(entry.left, id) or resolutionHolds(entry.right, id);
    try dependencies.add(arena, .{
        .kind = if (holds) .property else .key_slot,
        .id = id,
        .key = entry.key,
    });
}

fn copyTrace(arena: std.mem.Allocator, steps: []const TraceStep) ![]const TraceStep {
    const copy = try arena.dupe(TraceStep, steps);
    for (copy) |*step| {
        if (step.key) |key| step.key = try arena.dupe(u8, key);
        step.edges = try arena.dupe(EdgeId, step.edges);
        step.sources = try arena.dupe(ObjectId, step.sources);
    }
    return copy;
}

/// The comparison as a deduction, so re-evaluation can rerun the plan. A missing
/// object is no derivation and the conclusion is retired. A limit writes nothing.
pub fn deduceComparison(store: *KernelStore, view: View, left: ObjectId, right: ObjectId, options: Options) !Deduction {
    var deduction = try Deduction.create(store.allocator, view.epoch, .{ .kind = .comparison, .subject = left, .target = right });
    errdefer deduction.deinit();
    var comparison = compare(store, view, left, right, options) catch |err| switch (err) {
        error.ObjectNotFound => {
            deduction.outcome = .no_derivation;
            deduction.reason = "an object of the comparison is not in memory";
            return deduction;
        },
        else => return err,
    };
    defer comparison.deinit();
    const arena = deduction.arena.allocator();
    deduction.plan = comparison.plan;
    deduction.statement = try arena.dupe(u8, comparison.statement);
    if (comparison.confidence) |confidence| {
        deduction.confidence = .{
            .form = confidence.form,
            .value = confidence.value,
            .upper = confidence.upper,
            .alternatives = try arena.dupe(f32, confidence.alternatives),
        };
    }
    const dependencies = try arena.dupe(Dependency, comparison.dependencies);
    for (dependencies) |*dependency| {
        if (dependency.key) |key| dependency.key = try arena.dupe(u8, key);
    }
    deduction.dependencies = dependencies;
    deduction.trace = try copyTrace(arena, comparison.trace);
    deduction.dead_ends = comparison.dead_ends;
    deduction.reason = comparison.reason;
    deduction.limit = comparison.limit;
    deduction.outcome = switch (comparison.outcome) {
        .compared => .derived,
        .incomplete => .incomplete,
    };
    return deduction;
}

/// The reason recorded when a rerun's derivations read other elements than the
/// dependency record lists.
pub const superseded_reason = "superseded: the derivation now reads other facts than its dependency record";

/// The reason recorded when a conclusion the record depends on has been retired.
pub const premise_retired_reason = "a conclusion it depends on was retired";

/// True when the rerun reads exactly the recorded elements. A recorded key slot is read
/// when the rerun lists a record of the same key on the same object. Recorded
/// conclusion dependencies are premises, not elements the rerun reads, and are checked
/// separately.
fn readsRecordedElements(record: smos.ConclusionRecord, rerun: []const Dependency) bool {
    for (rerun) |dependency| {
        if (!smos.conclusions.listsDependency(record, dependency)) return false;
    }
    for (record.dependencies) |listed| {
        if (listed.kind == .conclusion) continue;
        const read = for (rerun) |dependency| {
            if (listed.eql(dependency)) break true;
            if (listed.kind == .key_slot and dependency.kind == .property and listed.id == dependency.id and
                std.mem.eql(u8, listed.key.?, dependency.key.?)) break true;
        } else false;
        if (!read) return false;
    }
    return true;
}

pub const Reevaluation = struct {
    /// The outcome staged in the transaction, or null when the rerun stopped at a limit
    /// and nothing was written.
    outcome: ?smos.ReevaluationOutcome,
    deduction: Deduction,

    pub fn deinit(self: *Reevaluation) void {
        self.deduction.deinit();
    }
};

/// Reruns a conclusion's recorded plan against the current state and stages the result
/// through the Kernel's applyReevaluation: unchanged, changed, or retired when no
/// derivation remains. The dependency record cannot change and must stay live, so a
/// rerun whose derivations read other elements than the record lists, more or fewer,
/// retires the conclusion as superseded, and a conclusion whose recorded premise (a
/// conclusion it depends on) has been retired is retired too; the caller may propose
/// the rerun as a new conclusion. Premises must already be current, so a chain is
/// re-evaluated in stale-queue order. A rerun stopped by a limit writes nothing. The
/// view must be pinned at the current epoch so that the rerun reads the change.
pub fn reevaluate(
    store: *KernelStore,
    view: View,
    tx: smos.Transaction,
    id: smos.ConclusionId,
    options: Options,
) !Reevaluation {
    if (view.epoch != store.epoch) return error.ViewNotCurrent;
    const found = (try store.getConclusion(view, id)) orelse return error.ConclusionNotFound;
    const record = found.record;
    if (record.status == .retired) return error.ConclusionRetired;
    const premise_retired = for (record.dependencies) |dependency| {
        if (dependency.kind != .conclusion) continue;
        const premise = (try store.getConclusion(view, dependency.id)) orelse return error.DependencyNotFound;
        if (premise.record.status == .retired) break true;
    } else false;
    var deduction = switch (record.plan.kind) {
        .is_a => try deduceIsA(store, view, record.plan.subject, record.plan.target.?, options),
        .property_value => try deduceProperty(store, view, record.plan.subject, record.plan.key.?, record.plan.value.?, options),
        .comparison => try deduceComparison(store, view, record.plan.subject, record.plan.target.?, options),
    };
    errdefer deduction.deinit();
    const outcome: ?smos.ReevaluationOutcome = switch (deduction.outcome) {
        .incomplete => null,
        .no_derivation => .{ .failed = .{ .reason = deduction.reason.?, .status = .retired } },
        .derived => outcome: {
            if (premise_retired) break :outcome .{ .failed = .{ .reason = premise_retired_reason, .status = .retired } };
            // The statement is part of the conclusion's identity. A comparison whose
            // categories changed, and any rerun whose statement changed, is superseded
            // rather than rewritten in place.
            if (!readsRecordedElements(record, deduction.dependencies) or
                !smos.conclusions.planEql(record.plan, deduction.plan) or
                !std.mem.eql(u8, record.statement, deduction.statement))
                break :outcome .{ .failed = .{ .reason = superseded_reason, .status = .retired } };
            if (record.confidence.eql(deduction.confidence.?)) break :outcome .unchanged;
            break :outcome .{ .changed = deduction.confidence.? };
        },
    };
    if (outcome) |chosen| try store.applyReevaluation(tx, id, chosen);
    return .{ .outcome = outcome, .deduction = deduction };
}

// Tests ----------------------------------------------------------------------------------

fn edgeElement(id: u64, confidence: f64) Element {
    return .{ .kind = .edge, .id = id, .confidence = confidence };
}

test "overlap confidence conditions on shared elements as in the Section 11.28 example" {
    const allocator = std.testing.allocator;
    // Two paths share their last edge (0.9); their first edges are 0.8 and 0.7.
    const first = [_]Element{ edgeElement(1, 0.8), edgeElement(3, 0.9) };
    const second = [_]Element{ edgeElement(2, 0.7), edgeElement(3, 0.9) };
    const paths = [_][]const Element{ &first, &second };
    var exact = try overlapConfidence(allocator, &paths, 4);
    defer exact.deinit(allocator);
    try std.testing.expectEqual(OverlapForm.exact, exact.form);
    try std.testing.expectApproxEqAbs(@as(f64, 0.846), exact.value, 1e-12);
    try std.testing.expectEqual(@as(usize, 0), exact.tainted.len);

    // Above the cap: the best single derivation and the disjoint rule.
    var interval = try overlapConfidence(allocator, &paths, 0);
    defer interval.deinit(allocator);
    try std.testing.expectEqual(OverlapForm.interval, interval.form);
    try std.testing.expectApproxEqAbs(@as(f64, 0.72), interval.value, 1e-12);
    // 1 - (1 - 0.72)(1 - 0.63); the paper rounds this to 0.896.
    try std.testing.expectApproxEqAbs(@as(f64, 0.8964), interval.upper.?, 1e-12);

    // Every derivation tainted: one product per derivation, never averaged.
    var shared_tainted = edgeElement(3, 0.9);
    shared_tainted.tainted = true;
    const first_tainted = [_]Element{ edgeElement(1, 0.8), shared_tainted };
    const second_tainted = [_]Element{ edgeElement(2, 0.7), shared_tainted };
    var contested = try overlapConfidence(allocator, &.{ &first_tainted, &second_tainted }, 4);
    defer contested.deinit(allocator);
    try std.testing.expectEqual(OverlapForm.contested, contested.form);
    try std.testing.expectEqual(@as(f64, 0), contested.value);
    try std.testing.expectEqual(@as(usize, 2), contested.alternatives.len);
    try std.testing.expectApproxEqAbs(@as(f64, 0.72), contested.alternatives[0], 1e-12);
    try std.testing.expectApproxEqAbs(@as(f64, 0.63), contested.alternatives[1], 1e-12);
    try std.testing.expectEqualSlices(usize, &.{ 0, 1 }, contested.tainted);

    // A tainted derivation is left out and listed beside the result.
    var weak = edgeElement(2, 0.7);
    weak.tainted = true;
    const second_weak = [_]Element{ weak, edgeElement(3, 0.9) };
    var mixed = try overlapConfidence(allocator, &.{ &first, &second_weak }, 4);
    defer mixed.deinit(allocator);
    try std.testing.expectEqual(OverlapForm.exact, mixed.form);
    try std.testing.expectApproxEqAbs(@as(f64, 0.72), mixed.value, 1e-12);
    try std.testing.expectEqualSlices(usize, &.{1}, mixed.tainted);

    // An element repeated within one derivation is counted once.
    const repeated = [_]Element{ edgeElement(1, 0.5), edgeElement(1, 0.5) };
    var once = try overlapConfidence(allocator, &.{&repeated}, 4);
    defer once.deinit(allocator);
    try std.testing.expectApproxEqAbs(@as(f64, 0.5), once.value, 1e-12);

    // Shared states with probability zero are skipped.
    const certain_a = [_]Element{ edgeElement(1, 0.5), edgeElement(9, 1) };
    const certain_b = [_]Element{ edgeElement(2, 0.5), edgeElement(9, 1) };
    var certain = try overlapConfidence(allocator, &.{ &certain_a, &certain_b }, 4);
    defer certain.deinit(allocator);
    try std.testing.expectApproxEqAbs(@as(f64, 0.75), certain.value, 1e-12);
    const never_a = [_]Element{ edgeElement(1, 0.5), edgeElement(9, 0) };
    const never_b = [_]Element{ edgeElement(2, 0.5), edgeElement(9, 0) };
    var never = try overlapConfidence(allocator, &.{ &never_a, &never_b }, 4);
    defer never.deinit(allocator);
    try std.testing.expectEqual(@as(f64, 0), never.value);
}

test "overlap confidence rejects malformed input" {
    const allocator = std.testing.allocator;
    try std.testing.expectError(error.NoDerivations, overlapConfidence(allocator, &.{}, 4));
    const one = [_]Element{edgeElement(1, 0.5)};
    try std.testing.expectError(error.SharedCapTooLarge, overlapConfidence(allocator, &.{&one}, max_shared_cap + 1));
    const above = [_]Element{edgeElement(1, 1.5)};
    try std.testing.expectError(error.InvalidElementConfidence, overlapConfidence(allocator, &.{&above}, 4));
    const nan = [_]Element{edgeElement(1, std.math.nan(f64))};
    try std.testing.expectError(error.InvalidElementConfidence, overlapConfidence(allocator, &.{&nan}, 4));
    const other = [_]Element{edgeElement(1, 0.6)};
    try std.testing.expectError(error.InconsistentElement, overlapConfidence(allocator, &.{ &one, &other }, 4));
    var flagged = edgeElement(1, 0.5);
    flagged.tainted = true;
    const tainted = [_]Element{flagged};
    try std.testing.expectError(error.InconsistentElement, overlapConfidence(allocator, &.{ &one, &tainted }, 4));
}

test "overlap confidence equals exhaustive enumeration and the interval brackets it" {
    const allocator = std.testing.allocator;
    var prng = std.Random.DefaultPrng.init(0x5EED_1128);
    const random = prng.random();
    const element_count = 8;
    const choices = [_]f64{ 0, 0.25, 0.5, 0.9, 1 };
    for (0..300) |_| {
        var confidences: [element_count]f64 = undefined;
        for (&confidences) |*confidence| {
            confidence.* = if (random.boolean()) choices[random.uintLessThan(usize, choices.len)] else random.float(f64);
        }
        var storage: [5][4]Element = undefined;
        var derivations: [5][]const Element = undefined;
        const derivation_count = 1 + random.uintLessThan(usize, 5);
        for (0..derivation_count) |d| {
            const length = 1 + random.uintLessThan(usize, 4);
            for (storage[d][0..length]) |*element| {
                const id = random.uintLessThan(u64, element_count);
                element.* = edgeElement(id, confidences[id]);
            }
            derivations[d] = storage[d][0..length];
        }
        const input = derivations[0..derivation_count];

        var truth: f64 = 0;
        var state: u32 = 0;
        while (state < (1 << element_count)) : (state += 1) {
            var weight: f64 = 1;
            for (confidences, 0..) |confidence, id| {
                weight *= if ((state >> @intCast(id)) & 1 == 1) confidence else 1 - confidence;
            }
            const any = for (input) |derivation| {
                const holds = for (derivation) |element| {
                    if ((state >> @intCast(element.id)) & 1 == 0) break false;
                } else true;
                if (holds) break true;
            } else false;
            if (any) truth += weight;
        }

        var exact = try overlapConfidence(allocator, input, max_shared_cap);
        defer exact.deinit(allocator);
        try std.testing.expectEqual(OverlapForm.exact, exact.form);
        try std.testing.expectApproxEqAbs(truth, exact.value, 1e-9);
        var bounds = try overlapConfidence(allocator, input, 0);
        defer bounds.deinit(allocator);
        try std.testing.expect(bounds.value <= truth + 1e-9);
        try std.testing.expect(truth <= (bounds.upper orelse bounds.value) + 1e-9);
    }
}
