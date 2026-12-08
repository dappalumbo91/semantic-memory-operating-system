//! Goal records, mode selection (Section 11.25), and seeded counter-based random
//! streams (Section 11.26). `selectMode` stays explicit selection, the parent goal's
//! context, a clarification request, or the stricter factual fallback. `inferMode`
//! is the separate intent step: it can adopt a mode and a confidence supplied to
//! it, and it asks instead of switching silently. It does not read the request
//! text and it does not contain a learned classifier.
const std = @import("std");

pub const GoalId = u64;
pub const RunId = u64;

/// Context modes of Section 11.22. Phase 1 records any selected mode; behavior beyond
/// the factual mode belongs to Phase 2.
pub const Mode = enum { factual, brainstorm, fiction };

pub const ModeSource = enum {
    /// The user named the mode.
    explicit,
    /// The goal continues the mode of its parent goal.
    inherited,
    /// A real-world question asked inside a non-factual context, answered factually
    /// and labeled as outside that context.
    outside_context,
    /// No mode was given and the user could not be asked, so the stricter mode is used.
    fallback,
    /// The intent step supplied this mode and its confidence. The user did not name it.
    inferred,
};

pub const ModeRequest = struct {
    explicit: ?Mode = null,
    parent_mode: ?Mode = null,
    /// Set by the caller when the request is about real-world facts.
    real_world_question: bool = false,
    /// Set by the caller when the request concerns medical, legal, or safety matters.
    high_stakes: bool = false,
    can_ask: bool = false,
};

pub const ModeSelection = struct {
    mode: Mode,
    source: ModeSource,
    /// Null for the fallback, which is a default and not an inference.
    confidence: ?f32,
};

pub const ModeDecision = union(enum) {
    selected: ModeSelection,
    clarify: []const u8,
};

pub const mode_clarification =
    "No mode was given and Phase 1 does not infer one; choose factual, brainstorm, or fiction.";

pub const high_stakes_clarification =
    "This request is marked high-stakes and would otherwise continue a non-factual context; choose factual, brainstorm, or fiction.";

pub const mode_disagreement_clarification =
    "The supplied mode disagrees with the enclosing context; choose factual, brainstorm, or fiction.";

pub const mode_low_confidence_clarification =
    "The supplied confidence is below the stated bound; choose factual, brainstorm, or fiction.";

pub const mode_incomplete_clarification =
    "The supplied mode and its confidence are incomplete; choose factual, brainstorm, or fiction.";

pub const mode_real_world_clarification =
    "The supplied mode is not factual for a request marked as real-world facts; choose factual, brainstorm, or fiction.";

pub const mode_high_stakes_proposal_clarification =
    "This request is marked high-stakes; choose factual, brainstorm, or fiction.";

/// A mode and a confidence supplied to the intent step. The kernel does not
/// read the request text. A missing mode or a missing confidence is incomplete.
/// `low_below` is the caller-supplied bound for a low confidence. It has no default.
pub const ModeProposal = struct {
    mode: ?Mode = null,
    confidence: ?f32 = null,
    low_below: ?f32 = null,
};

/// The inputs of the intent step (Section 11.25). The flags match `ModeRequest`.
/// The proposal is extra, and an empty proposal leaves the Phase 1 decision.
pub const ModeInferenceRequest = struct {
    explicit: ?Mode = null,
    parent_mode: ?Mode = null,
    real_world_question: bool = false,
    high_stakes: bool = false,
    can_ask: bool = false,
    proposal: ModeProposal = .{},
};

/// SELECT_MODE with explicit selection only. An explicit instruction wins; otherwise a
/// subgoal keeps its parent's mode, except that a real-world question inside a
/// non-factual context is answered factually, and a high-stakes request that would
/// continue a non-factual context is treated as unsure; when unsure the system asks,
/// and when it cannot ask it uses the factual mode.
pub fn selectMode(request: ModeRequest) ModeDecision {
    if (request.explicit) |mode| return .{ .selected = .{ .mode = mode, .source = .explicit, .confidence = 1 } };
    if (request.parent_mode) |parent| {
        if (parent != .factual and request.real_world_question)
            return .{ .selected = .{ .mode = .factual, .source = .outside_context, .confidence = 1 } };
        if (parent == .factual or !request.high_stakes)
            return .{ .selected = .{ .mode = parent, .source = .inherited, .confidence = 1 } };
        if (request.can_ask) return .{ .clarify = high_stakes_clarification };
        return .{ .selected = .{ .mode = .factual, .source = .fallback, .confidence = null } };
    }
    if (request.can_ask) return .{ .clarify = mode_clarification };
    return .{ .selected = .{ .mode = .factual, .source = .fallback, .confidence = null } };
}

const ReadyProposal = struct { mode: Mode, confidence: f32 };

const ReadProposal = union(enum) {
    absent,
    incomplete,
    low,
    ready: ReadyProposal,
};

fn phase1Request(request: ModeInferenceRequest) ModeRequest {
    return .{
        .explicit = request.explicit,
        .parent_mode = request.parent_mode,
        .real_world_question = request.real_world_question,
        .high_stakes = request.high_stakes,
        .can_ask = request.can_ask,
    };
}

fn askOrFactual(can_ask: bool, message: []const u8) ModeDecision {
    if (can_ask) return .{ .clarify = message };
    return .{ .selected = .{ .mode = .factual, .source = .fallback, .confidence = null } };
}

fn readProposal(proposal: ModeProposal) !ReadProposal {
    if (proposal.low_below) |bound| {
        if (!unitInterval(bound)) return error.InvalidGoal;
    }
    if (proposal.confidence) |confidence| {
        if (!unitInterval(confidence)) return error.InvalidGoal;
    }
    const mode = proposal.mode orelse {
        if (proposal.confidence != null) return .incomplete;
        return .absent;
    };
    const confidence = proposal.confidence orelse return .incomplete;
    if (proposal.low_below) |bound| {
        if (confidence < bound) return .low;
    }
    return .{ .ready = .{ .mode = mode, .confidence = confidence } };
}

/// The intent step (Section 11.25). An explicit instruction still wins. A supplied
/// mode is adopted only with its confidence, and only when that confidence is not
/// below a bound the caller stated. A low or incomplete proposal does not replace
/// a clear enclosing context. A proposal that disagrees with that context, a
/// non-factual proposal for a real-world request, and any proposal on a high-stakes
/// request with no enclosing context all ask, or use the factual mode when the
/// user cannot be asked. No number is invented for the bound.
pub fn inferMode(request: ModeInferenceRequest) !ModeDecision {
    const read = try readProposal(request.proposal);
    if (request.explicit) |mode| return .{ .selected = .{ .mode = mode, .source = .explicit, .confidence = 1 } };
    if (request.parent_mode) |parent| {
        if (parent != .factual and request.real_world_question)
            return .{ .selected = .{ .mode = .factual, .source = .outside_context, .confidence = 1 } };
        if (parent != .factual and request.high_stakes) return selectMode(phase1Request(request));
        switch (read) {
            .absent, .incomplete, .low => return selectMode(phase1Request(request)),
            .ready => |item| {
                if (item.mode == parent) return .{ .selected = .{ .mode = item.mode, .source = .inferred, .confidence = item.confidence } };
                return askOrFactual(request.can_ask, mode_disagreement_clarification);
            },
        }
    }
    switch (read) {
        .absent => return selectMode(phase1Request(request)),
        .incomplete => return askOrFactual(request.can_ask, mode_incomplete_clarification),
        .low => return askOrFactual(request.can_ask, mode_low_confidence_clarification),
        .ready => |item| {
            if (request.high_stakes) return askOrFactual(request.can_ask, mode_high_stakes_proposal_clarification);
            if (request.real_world_question and item.mode != .factual)
                return askOrFactual(request.can_ask, mode_real_world_clarification);
            return .{ .selected = .{ .mode = item.mode, .source = .inferred, .confidence = item.confidence } };
        },
    }
}

pub const GoalType = enum { answer, compare, explain, predict, achieve };

/// Support, refutation, and acceptance thresholds for the hypothesis lifecycle
/// (Section 11.28). They are recorded with the goal. The specification gives them no
/// default values, so a goal that omits them cannot take those transitions.
pub const HypothesisThresholds = struct {
    support: f32,
    refutation: f32,
    acceptance: f32,
    /// Independent confirming tests required to move from tested to supported.
    minimum_confirming: u32,
};

pub const GoalBudget = struct {
    depth: u32,
    breadth: u32,
    time_ms: u64,
};

pub const GoalRecord = struct {
    id: GoalId,
    version: u32,
    goal_type: GoalType,
    request: []const u8,
    criterion: []const u8,
    parent: ?GoalId = null,
    budget: GoalBudget,
    mode: Mode,
    mode_source: ModeSource,
    mode_confidence: ?f32 = null,
    /// Required on every version after the first: a mode change is an explicit event.
    mode_change_reason: ?[]const u8 = null,
    /// Null unless this goal records hypothesis thresholds. A later version cannot
    /// change them.
    hypothesis_thresholds: ?HypothesisThresholds = null,
    /// The largest violation score at which a candidate is still kept. Null when the
    /// goal does not record one. The specification gives it no default.
    wall_tolerance: ?f32 = null,
    /// The smallest feasibility score at which a candidate is still kept. Null when
    /// the goal does not record one. The specification gives it no default. Level 0
    /// has no score, so this minimum is not applied there.
    minimum_feasibility_score: ?f32 = null,
    /// The feasibility level the goal asks for. Null when it records none. Level 0
    /// passes with nothing checked. Level 1 is claimed from supplied proportion
    /// checks. Levels 2 through 4 may be recorded and are not claimed.
    feasibility_level: ?u8 = null,
    /// Absolute widening of an observed proportion range, in the ratio's unit. Null
    /// when the goal does not record one.
    proportion_margin: ?f32 = null,
    /// Observations a proportion check needs before it can report a share. Null when
    /// the goal does not record one.
    minimum_reference_size: ?u32 = null,
    /// Weight of one matched attribute in the relational plausibility score. It must
    /// be lower than the relation weight of 1. Null when the goal does not record
    /// one. The specification gives it no default.
    attribute_weight: ?f32 = null,
    /// Objects the mode uses as its reference group. Empty when the goal records
    /// none. An empty group is unchecked, not a count of zero. A later version
    /// cannot change the group. The mode does not choose a group by itself.
    reference_group: []const u64 = &.{},
    /// Edge steps in one sampled walk. Null when the goal does not record one.
    /// The specification gives it no default. A later version cannot change it.
    jump_length: ?u32 = null,
    /// Walks to sample from the recorded seeds. Null when the goal does not
    /// record one. The specification gives it no default. A later version cannot
    /// change it.
    sample_count: ?u32 = null,
    /// Fraction of `sample_count * jump_length` used as the edge-step cap. It
    /// must lie in (0, 1]. Null when the goal does not record one. A missing
    /// share is not treated as 1. A later version cannot change it.
    explore_budget_share: ?f32 = null,
    creation_epoch: u64 = 0,
};

pub const GoalInput = struct {
    goal_type: GoalType,
    request: []const u8,
    criterion: []const u8,
    parent: ?GoalId = null,
    budget: GoalBudget,
    mode: ModeSelection,
    hypothesis_thresholds: ?HypothesisThresholds = null,
    wall_tolerance: ?f32 = null,
    minimum_feasibility_score: ?f32 = null,
    feasibility_level: ?u8 = null,
    proportion_margin: ?f32 = null,
    minimum_reference_size: ?u32 = null,
    attribute_weight: ?f32 = null,
    reference_group: []const u64 = &.{},
    jump_length: ?u32 = null,
    sample_count: ?u32 = null,
    explore_budget_share: ?f32 = null,
};

/// Settings a mode records for one goal. Every field except the mode is optional.
/// The profile does not assign a feasibility level, a minimum, a tolerance, or a
/// reference group to factual, brainstorm, or fiction work. The caller records
/// those for the topic in front of them.
pub const ModeProfile = struct {
    mode: Mode,
    wall_tolerance: ?f32 = null,
    feasibility_level: ?u8 = null,
    minimum_feasibility_score: ?f32 = null,
    reference_group: []const u64 = &.{},
};

/// Copies the settings a profile actually records onto a goal input and selects
/// that mode explicitly. A setting the profile leaves empty stays as the input
/// had it. Nothing is invented for the mode.
pub fn applyModeProfile(input: GoalInput, profile: ModeProfile) GoalInput {
    var out = input;
    out.mode = .{ .mode = profile.mode, .source = .explicit, .confidence = 1 };
    if (profile.wall_tolerance) |value| out.wall_tolerance = value;
    if (profile.feasibility_level) |value| out.feasibility_level = value;
    if (profile.minimum_feasibility_score) |value| out.minimum_feasibility_score = value;
    if (profile.reference_group.len > 0) out.reference_group = profile.reference_group;
    return out;
}

fn hasText(value: []const u8) bool {
    return std.mem.trim(u8, value, " \t\r\n").len != 0;
}

fn unitInterval(value: f32) bool {
    return std.math.isFinite(value) and value >= 0 and value <= 1;
}

/// Checks the fields of one goal record that do not depend on other records.
pub fn validateGoalShape(record: GoalRecord) !void {
    if (record.id == 0 or record.id == std.math.maxInt(u64) or record.version == 0) return error.InvalidGoal;
    if (!hasText(record.request) or !hasText(record.criterion)) return error.InvalidGoal;
    if (record.budget.depth == 0 or record.budget.breadth == 0 or record.budget.time_ms == 0)
        return error.InvalidGoal;
    if (record.parent) |parent| {
        if (parent == 0 or parent == record.id) return error.InvalidGoal;
    }
    switch (record.mode_source) {
        .fallback => if (record.mode != .factual or record.mode_confidence != null) return error.InvalidGoal,
        else => {
            const confidence = record.mode_confidence orelse return error.InvalidGoal;
            if (!std.math.isFinite(confidence) or confidence < 0 or confidence > 1) return error.InvalidGoal;
        },
    }
    switch (record.mode_source) {
        .inherited, .outside_context => if (record.parent == null) return error.InvalidGoal,
        else => {},
    }
    if (record.mode_source == .outside_context and record.mode != .factual) return error.InvalidGoal;
    if (record.version == 1) {
        if (record.mode_change_reason != null) return error.InvalidGoal;
    } else {
        const reason = record.mode_change_reason orelse return error.InvalidGoal;
        if (!hasText(reason) or record.mode_source != .explicit) return error.InvalidGoal;
    }
    if (record.hypothesis_thresholds) |thresholds| {
        if (!unitInterval(thresholds.support) or !unitInterval(thresholds.refutation) or
            !unitInterval(thresholds.acceptance) or thresholds.acceptance < thresholds.support or
            thresholds.minimum_confirming == 0) return error.InvalidGoal;
    }
    if (record.wall_tolerance) |tolerance| {
        if (!std.math.isFinite(tolerance) or tolerance < 0) return error.InvalidGoal;
    }
    if (record.minimum_feasibility_score) |minimum| {
        if (!std.math.isFinite(minimum) or minimum < 0) return error.InvalidGoal;
    }
    if (record.feasibility_level) |level| if (level > 4) return error.InvalidGoal;
    if (record.proportion_margin) |margin| {
        if (!std.math.isFinite(margin) or margin < 0) return error.InvalidGoal;
    }
    if (record.attribute_weight) |weight| {
        if (!std.math.isFinite(weight) or weight < 0 or weight >= 1) return error.InvalidGoal;
    }
    if (record.jump_length) |length| if (length == 0) return error.InvalidGoal;
    if (record.sample_count) |count| if (count == 0) return error.InvalidGoal;
    if (record.explore_budget_share) |share| {
        if (!std.math.isFinite(share) or share <= 0 or share > 1) return error.InvalidGoal;
    }
    for (record.reference_group, 0..) |id, index| {
        if (id == 0) return error.InvalidGoal;
        for (record.reference_group[0..index]) |earlier| {
            if (earlier == id) return error.InvalidGoal;
        }
    }
}

/// The Explorer's stream (Section 11.26). Draws on this name do not move any
/// other component, and the walk reads no other stream.
pub const explorer_component = "explorer";

/// Why one sampled walk stopped. These are the stop conditions the walk already
/// has. None of them is a score.
pub const WalkStop = enum { jump_length, dead_end, hard_wall, step_budget };

/// Edge-step cap for one exploration. A missing share returns the full product
/// of the sample count and the jump length. A recorded share returns the floor
/// of that recorded value times the product. The share is not filled in with 1.
pub fn exploreStepBudget(sample_count: u32, jump_length: u32, share: ?f32) error{InvalidGoal}!u64 {
    if (sample_count == 0 or jump_length == 0) return error.InvalidGoal;
    const product = @as(u64, sample_count) * @as(u64, jump_length);
    const recorded = share orelse return product;
    if (!std.math.isFinite(recorded) or recorded <= 0 or recorded > 1) return error.InvalidGoal;
    // Every finite f32 is a dyadic rational. The floor is that rational times
    // the product, computed from the bits so a large product does not round.
    const bits: u32 = @bitCast(recorded);
    const field: u32 = (bits >> 23) & 0xFF;
    const fraction = bits & 0x7FFFFF;
    const mantissa: u32 = if (field == 0) fraction else fraction | 0x800000;
    if (mantissa == 0) return 0;
    const binary_exp: i32 = if (field == 0)
        -126 - 23
    else
        @as(i32, @intCast(field)) - 127 - 23;
    const wide = @as(u128, mantissa) * @as(u128, product);
    if (binary_exp >= 0) return error.InvalidGoal;
    const shift: u32 = @intCast(-binary_exp);
    if (shift >= 128) return 0;
    return @intCast(wide >> @as(u7, @intCast(shift)));
}

/// Name and version of the generator recorded with every run.
pub const rng_algorithm = "smos-splitmix64-counter";
pub const rng_version: u32 = 1;
const golden_gamma: u64 = 0x9E3779B97F4A7C15;

/// The SplitMix64 output function.
pub fn mix64(value: u64) u64 {
    var z = value;
    z = (z ^ (z >> 30)) *% 0xBF58476D1CE4E5B9;
    z = (z ^ (z >> 27)) *% 0x94D049BB133111EB;
    return z ^ (z >> 31);
}

/// The key of one component's stream, derived from the run seed and the component name.
pub fn streamKey(seed: u64, component: []const u8) u64 {
    return mix64(seed ^ mix64(std.hash.Fnv1a_64.hash(component)));
}

/// A keyed, stateless function of the counter: the draw at `position` equals output
/// number `position + 1` of SplitMix64 started from state `key`.
pub fn counterDraw(key: u64, position: u64) u64 {
    return mix64(key +% (position +% 1) *% golden_gamma);
}

/// Maps a draw to a uniform value in [0, 1) with 53 bits of precision.
pub fn unitFloat(draw: u64) f64 {
    return @as(f64, @floatFromInt(draw >> 11)) * 0x1.0p-53;
}

/// One component's stream as a plain value, so that a worker can draw on its own thread
/// without sharing state; `Run.restore` records where it stopped.
pub const Stream = struct {
    key: u64,
    position: u64,

    pub fn next(self: *Stream) !u64 {
        if (self.position == std.math.maxInt(u64)) return error.StreamExhausted;
        const value = counterDraw(self.key, self.position);
        self.position += 1;
        return value;
    }

    pub fn nextFloat(self: *Stream) !f64 {
        return unitFloat(try self.next());
    }
};

pub const SeedSource = enum { explicit, entropy };

pub const StreamPosition = struct {
    component: []const u8,
    position: u64,
};

pub const RunRecord = struct {
    id: RunId,
    version: u32,
    goal: ?GoalId = null,
    algorithm: []const u8,
    algorithm_version: u32,
    seed: u64,
    seed_source: SeedSource,
    /// Ordered by component name.
    streams: []const StreamPosition,
    creation_epoch: u64 = 0,
};

pub fn validComponent(component: []const u8) bool {
    return hasText(component) and component.len <= 256;
}

/// Checks the fields of one run record that do not depend on other records.
pub fn validateRunShape(record: RunRecord) !void {
    if (record.id == 0 or record.id == std.math.maxInt(u64) or record.version == 0) return error.InvalidRun;
    if (!std.mem.eql(u8, record.algorithm, rng_algorithm) or record.algorithm_version != rng_version)
        return error.UnsupportedGenerator;
    for (record.streams, 0..) |stream, i| {
        if (!validComponent(stream.component)) return error.InvalidRun;
        if (i > 0 and std.mem.order(u8, record.streams[i - 1].component, stream.component) != .lt)
            return error.InvalidRun;
    }
}

/// A run's random state: one counter per component stream. Draws in one component
/// never change the draws of another.
pub const Run = struct {
    allocator: std.mem.Allocator,
    id: RunId,
    goal: ?GoalId,
    seed: u64,
    seed_source: SeedSource,
    positions: std.StringArrayHashMapUnmanaged(u64) = .empty,

    pub fn deinit(self: *Run) void {
        for (self.positions.keys()) |component| self.allocator.free(component);
        self.positions.deinit(self.allocator);
    }

    pub fn position(self: *const Run, component: []const u8) u64 {
        return self.positions.get(component) orelse 0;
    }

    fn positionFor(self: *Run, component: []const u8) !*u64 {
        if (!validComponent(component)) return error.InvalidStream;
        if (!self.positions.contains(component)) {
            const owned = try self.allocator.dupe(u8, component);
            errdefer self.allocator.free(owned);
            try self.positions.putNoClobber(self.allocator, owned, 0);
        }
        return self.positions.getPtr(component).?;
    }

    pub fn next(self: *Run, component: []const u8) !u64 {
        const current = try self.positionFor(component);
        var detached: Stream = .{ .key = streamKey(self.seed, component), .position = current.* };
        const value = try detached.next();
        current.* = detached.position;
        return value;
    }

    /// A uniform draw in [0, 1) with 53 bits of precision.
    pub fn nextFloat(self: *Run, component: []const u8) !f64 {
        return unitFloat(try self.next(component));
    }

    /// Hands one component's stream, at its current position, to a single worker. The
    /// run is not touched while the worker draws; `restore` records the new position.
    pub fn stream(self: *Run, component: []const u8) !Stream {
        const current = try self.positionFor(component);
        return .{ .key = streamKey(self.seed, component), .position = current.* };
    }

    /// Records the position a detached stream reached. The stream must belong to this
    /// run's component, and its counter never moves backwards.
    pub fn restore(self: *Run, component: []const u8, detached: Stream) !void {
        const current = self.positions.getPtr(component) orelse return error.InvalidStream;
        if (detached.key != streamKey(self.seed, component)) return error.InvalidStream;
        if (detached.position < current.*) return error.InvalidStream;
        current.* = detached.position;
    }

    /// The stream positions ordered by component name; the caller owns the slice, whose
    /// component strings are borrowed from the run.
    pub fn snapshot(self: *const Run, allocator: std.mem.Allocator) ![]StreamPosition {
        const result = try allocator.alloc(StreamPosition, self.positions.count());
        for (self.positions.keys(), self.positions.values(), result) |component, value, *target|
            target.* = .{ .component = component, .position = value };
        std.mem.sort(StreamPosition, result, {}, struct {
            fn less(_: void, a: StreamPosition, b: StreamPosition) bool {
                return std.mem.order(u8, a.component, b.component) == .lt;
            }
        }.less);
        return result;
    }

    /// Restores a run from its record so that it continues where the record left off.
    pub fn fromRecord(allocator: std.mem.Allocator, record: RunRecord) !Run {
        try validateRunShape(record);
        var run: Run = .{
            .allocator = allocator,
            .id = record.id,
            .goal = record.goal,
            .seed = record.seed,
            .seed_source = record.seed_source,
        };
        errdefer run.deinit();
        try run.positions.ensureTotalCapacity(allocator, record.streams.len);
        for (record.streams) |recorded| {
            const owned = try allocator.dupe(u8, recorded.component);
            run.positions.putAssumeCapacityNoClobber(owned, recorded.position);
        }
        return run;
    }
};

test "selectMode follows explicit selection context and the factual fallback" {
    const explicit = selectMode(.{ .explicit = .fiction, .parent_mode = .factual, .can_ask = true });
    try std.testing.expectEqualDeep(ModeDecision{ .selected = .{ .mode = .fiction, .source = .explicit, .confidence = 1 } }, explicit);
    const overrides_outside = selectMode(.{ .explicit = .fiction, .parent_mode = .fiction, .real_world_question = true });
    try std.testing.expectEqual(ModeSource.explicit, overrides_outside.selected.source);
    const outside = selectMode(.{ .parent_mode = .fiction, .real_world_question = true });
    try std.testing.expectEqualDeep(ModeDecision{ .selected = .{ .mode = .factual, .source = .outside_context, .confidence = 1 } }, outside);
    const inherited = selectMode(.{ .parent_mode = .brainstorm });
    try std.testing.expectEqualDeep(ModeDecision{ .selected = .{ .mode = .brainstorm, .source = .inherited, .confidence = 1 } }, inherited);
    const factual_parent = selectMode(.{ .parent_mode = .factual, .real_world_question = true });
    try std.testing.expectEqual(ModeSource.inherited, factual_parent.selected.source);
    try std.testing.expectEqualStrings(mode_clarification, selectMode(.{ .can_ask = true }).clarify);
    try std.testing.expectEqualDeep(ModeDecision{ .selected = .{ .mode = .factual, .source = .fallback, .confidence = null } }, selectMode(.{}));

    // High stakes make continuing a non-factual context unsure; an explicit mode still wins.
    try std.testing.expectEqualStrings(high_stakes_clarification, selectMode(.{ .parent_mode = .fiction, .high_stakes = true, .can_ask = true }).clarify);
    try std.testing.expectEqualDeep(ModeDecision{ .selected = .{ .mode = .factual, .source = .fallback, .confidence = null } }, selectMode(.{ .parent_mode = .brainstorm, .high_stakes = true }));
    try std.testing.expectEqual(ModeSource.outside_context, selectMode(.{ .parent_mode = .fiction, .high_stakes = true, .real_world_question = true, .can_ask = true }).selected.source);
    try std.testing.expectEqual(ModeSource.inherited, selectMode(.{ .parent_mode = .factual, .high_stakes = true, .can_ask = true }).selected.source);
    try std.testing.expectEqual(Mode.fiction, selectMode(.{ .explicit = .fiction, .high_stakes = true, .can_ask = true }).selected.mode);
    try std.testing.expectEqualStrings(mode_clarification, selectMode(.{ .high_stakes = true, .can_ask = true }).clarify);

    const bare = GoalInput{
        .goal_type = .explain,
        .request = "fill the chapter",
        .criterion = "the world stays consistent",
        .budget = .{ .depth = 1, .breadth = 1, .time_ms = 1 },
        .mode = .{ .mode = .factual, .source = .fallback, .confidence = null },
        .wall_tolerance = 0.25,
    };
    const story = applyModeProfile(bare, .{ .mode = .fiction });
    try std.testing.expectEqual(Mode.fiction, story.mode.mode);
    try std.testing.expectEqual(ModeSource.explicit, story.mode.source);
    try std.testing.expectEqual(@as(?f32, 1), story.mode.confidence);
    try std.testing.expect(story.feasibility_level == null);
    try std.testing.expect(story.minimum_feasibility_score == null);
    try std.testing.expectEqual(@as(?f32, 0.25), story.wall_tolerance);
    try std.testing.expectEqual(@as(usize, 0), story.reference_group.len);
    const research = applyModeProfile(bare, .{
        .mode = .factual,
        .feasibility_level = 1,
        .minimum_feasibility_score = 0.5,
        .wall_tolerance = 0,
        .reference_group = &.{ 1, 2 },
    });
    try std.testing.expectEqual(Mode.factual, research.mode.mode);
    try std.testing.expectEqual(@as(?u8, 1), research.feasibility_level);
    try std.testing.expectEqual(@as(?f32, 0.5), research.minimum_feasibility_score);
    try std.testing.expectEqual(@as(?f32, 0), research.wall_tolerance);
    try std.testing.expectEqual(@as(usize, 2), research.reference_group.len);
}

test "counter streams match SplitMix64 and stay independent across components" {
    try std.testing.expectEqual(@as(u64, 0xE220A8397B1DCDAF), counterDraw(0, 0));
    try std.testing.expectEqual(@as(u64, 0x6E789E6AA1B965F4), counterDraw(0, 1));
    try std.testing.expectEqual(@as(u64, 0x06C45D188009454F), counterDraw(0, 2));

    var first: Run = .{ .allocator = std.testing.allocator, .id = 1, .goal = null, .seed = 42, .seed_source = .explicit };
    defer first.deinit();
    var second: Run = .{ .allocator = std.testing.allocator, .id = 2, .goal = null, .seed = 42, .seed_source = .explicit };
    defer second.deinit();
    var dice: [3]u64 = undefined;
    for (&dice) |*value| value.* = try first.next("dice");
    for (0..3) |i| {
        _ = try second.next("explorer");
        _ = try second.next("explorer");
        try std.testing.expectEqual(dice[i], try second.next("dice"));
    }
    try std.testing.expectEqual(@as(u64, 3), second.position("dice"));
    try std.testing.expectEqual(@as(u64, 6), second.position("explorer"));
    try std.testing.expectEqual(@as(u64, 0), second.position("unused"));
    try std.testing.expectEqual(counterDraw(streamKey(42, "dice"), 0), dice[0]);
    try std.testing.expect(dice[0] != counterDraw(streamKey(43, "dice"), 0));
    try std.testing.expect(dice[0] != counterDraw(streamKey(42, "Dice"), 0));
    try std.testing.expectError(error.InvalidStream, first.next(" "));
    const unit = try first.nextFloat("unit");
    try std.testing.expect(unit >= 0 and unit < 1);

    // A detached stream continues the run's stream and restores its position; it cannot
    // be restored backwards or onto another component.
    var detached = try second.stream("dice");
    try std.testing.expectEqual(@as(u64, 3), detached.position);
    var expected: Run = .{ .allocator = std.testing.allocator, .id = 3, .goal = null, .seed = 42, .seed_source = .explicit };
    defer expected.deinit();
    for (0..5) |_| _ = try expected.next("dice");
    const unit_draw = try expected.nextFloat("dice");
    _ = try detached.next();
    _ = try detached.next();
    try std.testing.expectEqual(unit_draw, try detached.nextFloat());
    try second.restore("dice", detached);
    try std.testing.expectEqual(@as(u64, 6), second.position("dice"));
    try std.testing.expectEqual(@as(u64, 6), second.position("explorer"));
    const stale: Stream = .{ .key = detached.key, .position = 5 };
    try std.testing.expectError(error.InvalidStream, second.restore("dice", stale));
    try std.testing.expectError(error.InvalidStream, second.restore("explorer", detached));
    try std.testing.expectError(error.InvalidStream, second.restore("missing", detached));
    try std.testing.expectEqual(@as(u64, 6), second.position("dice"));

    const positions = try second.snapshot(std.testing.allocator);
    defer std.testing.allocator.free(positions);
    try std.testing.expectEqual(@as(usize, 2), positions.len);
    try std.testing.expectEqualStrings("dice", positions[0].component);
    try std.testing.expectEqualStrings("explorer", positions[1].component);
    var resumed = try Run.fromRecord(std.testing.allocator, .{
        .id = 2,
        .version = 1,
        .algorithm = rng_algorithm,
        .algorithm_version = rng_version,
        .seed = 42,
        .seed_source = .explicit,
        .streams = positions,
    });
    defer resumed.deinit();
    try std.testing.expectEqual(try second.next("dice"), try resumed.next("dice"));
    try std.testing.expectEqual(try second.next("explorer"), try resumed.next("explorer"));
    try std.testing.expectError(error.UnsupportedGenerator, Run.fromRecord(std.testing.allocator, .{
        .id = 2,
        .version = 1,
        .algorithm = "other",
        .algorithm_version = rng_version,
        .seed = 42,
        .seed_source = .explicit,
        .streams = &.{},
    }));
    const unordered = [_]StreamPosition{ .{ .component = "b", .position = 0 }, .{ .component = "a", .position = 0 } };
    try std.testing.expectError(error.InvalidRun, Run.fromRecord(std.testing.allocator, .{
        .id = 2,
        .version = 1,
        .algorithm = rng_algorithm,
        .algorithm_version = rng_version,
        .seed = 42,
        .seed_source = .explicit,
        .streams = &unordered,
    }));
}

test "inferMode adopts a supplied mode and asks instead of switching" {
    const same = try inferMode(.{ .parent_mode = .brainstorm });
    try std.testing.expectEqualDeep(selectMode(.{ .parent_mode = .brainstorm }), same);
    const adopted = try inferMode(.{ .proposal = .{ .mode = .fiction, .confidence = 0.75 } });
    try std.testing.expectEqualDeep(ModeDecision{ .selected = .{ .mode = .fiction, .source = .inferred, .confidence = 0.75 } }, adopted);
    const named = try inferMode(.{ .explicit = .factual, .proposal = .{ .mode = .fiction, .confidence = 0.2 } });
    try std.testing.expectEqual(ModeSource.explicit, named.selected.source);
    try std.testing.expectEqual(Mode.factual, named.selected.mode);

    const bound = try inferMode(.{ .proposal = .{ .mode = .fiction, .confidence = 0.5, .low_below = 0.5 } });
    try std.testing.expectEqual(ModeSource.inferred, bound.selected.source);
    try std.testing.expectEqualStrings(mode_low_confidence_clarification, (try inferMode(.{
        .can_ask = true,
        .proposal = .{ .mode = .fiction, .confidence = 0.49, .low_below = 0.5 },
    })).clarify);
    try std.testing.expectEqual(ModeSource.fallback, (try inferMode(.{
        .proposal = .{ .mode = .brainstorm, .confidence = 0.1, .low_below = 0.2 },
    })).selected.source);

    try std.testing.expectEqualStrings(mode_incomplete_clarification, (try inferMode(.{
        .can_ask = true,
        .proposal = .{ .mode = .fiction },
    })).clarify);
    try std.testing.expectError(error.InvalidGoal, inferMode(.{ .proposal = .{ .mode = .fiction, .confidence = 1.5 } }));
    try std.testing.expectError(error.InvalidGoal, inferMode(.{ .explicit = .fiction, .proposal = .{ .confidence = 2 } }));

    const agreed = try inferMode(.{
        .parent_mode = .fiction,
        .proposal = .{ .mode = .fiction, .confidence = 0.6 },
    });
    try std.testing.expectEqual(ModeSource.inferred, agreed.selected.source);
    try std.testing.expectEqual(@as(?f32, 0.6), agreed.selected.confidence);
    const kept = try inferMode(.{
        .parent_mode = .fiction,
        .proposal = .{ .mode = .fiction, .confidence = 0.2, .low_below = 0.4 },
    });
    try std.testing.expectEqual(ModeSource.inherited, kept.selected.source);
    try std.testing.expectEqualStrings(mode_disagreement_clarification, (try inferMode(.{
        .can_ask = true,
        .parent_mode = .factual,
        .proposal = .{ .mode = .fiction, .confidence = 0.9 },
    })).clarify);
    try std.testing.expectEqual(ModeSource.fallback, (try inferMode(.{
        .parent_mode = .fiction,
        .proposal = .{ .mode = .factual, .confidence = 0.9 },
    })).selected.source);

    try std.testing.expectEqual(ModeSource.outside_context, (try inferMode(.{
        .parent_mode = .fiction,
        .real_world_question = true,
        .proposal = .{ .mode = .fiction, .confidence = 1 },
    })).selected.source);
    try std.testing.expectEqualStrings(mode_real_world_clarification, (try inferMode(.{
        .can_ask = true,
        .real_world_question = true,
        .proposal = .{ .mode = .brainstorm, .confidence = 0.8 },
    })).clarify);
    const real_fact = try inferMode(.{
        .real_world_question = true,
        .proposal = .{ .mode = .factual, .confidence = 0.7 },
    });
    try std.testing.expectEqual(ModeSource.inferred, real_fact.selected.source);

    try std.testing.expectEqualStrings(high_stakes_clarification, (try inferMode(.{
        .can_ask = true,
        .parent_mode = .fiction,
        .high_stakes = true,
        .proposal = .{ .mode = .factual, .confidence = 1 },
    })).clarify);
    try std.testing.expectEqualStrings(mode_high_stakes_proposal_clarification, (try inferMode(.{
        .can_ask = true,
        .high_stakes = true,
        .proposal = .{ .mode = .factual, .confidence = 1 },
    })).clarify);
    const stakes_fact = try inferMode(.{
        .parent_mode = .factual,
        .high_stakes = true,
        .proposal = .{ .mode = .factual, .confidence = 0.4 },
    });
    try std.testing.expectEqual(ModeSource.inferred, stakes_fact.selected.source);
    try std.testing.expectEqual(@as(?f32, 0.4), stakes_fact.selected.confidence);
}
