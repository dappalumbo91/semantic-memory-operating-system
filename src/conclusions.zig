//! Conclusion records with dependency records (Sections 11.20 and 11.28, invariants
//! I8 and I9). The Kernel in root.zig stores them, maintains the reverse dependency
//! index, and marks dependents stale; this file holds the record types and the checks
//! that need no other record.
const std = @import("std");
const goals = @import("goals.zig");

pub const ConclusionId = u64;

/// Phase 1 uses proposed, accepted, and retired. The other four belong to the Phase 2
/// hypothesis lifecycle and are legal only on a hypothesis record (Section 11.28).
pub const ConclusionStatus = enum { proposed, accepted, retired, tested, supported, refuted, inconclusive };

/// A universal claim is refuted by one reliable counterexample. A statistical claim is
/// refuted only when the caller records that its stated test failed. The Kernel does
/// not compute that test: Section 11.23 leaves the method unspecified.
pub const HypothesisClaim = enum { universal, statistical };

pub const EvidenceId = u64;

pub const EvidenceOutcome = enum { confirming, disconfirming, neutral };

/// One element a test used. `contested` is recorded by the caller. The Kernel does not
/// infer it.
pub const EvidenceElement = struct {
    dependency: Dependency,
    confidence: f32,
    contested: bool = false,
};

/// One test of a hypothesis. `held_out` records that the evidence is independent of
/// the evidence used to generate the hypothesis. Support counts those confirming tests.
/// Acceptance requires at least one of them. No second independence test is computed.
pub const HypothesisEvidence = struct {
    id: EvidenceId,
    conclusion: ConclusionId,
    prediction: []const u8,
    outcome: EvidenceOutcome,
    confidence: f32,
    held_out: bool = false,
    /// Null on a universal claim. On a statistical claim, true means the stated test
    /// failed. The Kernel stores the flag and does not run the test.
    statistical_test_failed: ?bool = null,
    /// Set on evidence that is independent of the set that refuted the hypothesis.
    independent_of_refutation: bool = false,
    elements: []const EvidenceElement = &.{},
    creation_epoch: u64 = 0,
};

pub const EvidenceInput = struct {
    conclusion: ConclusionId,
    prediction: []const u8,
    outcome: EvidenceOutcome,
    confidence: f32,
    held_out: bool = false,
    statistical_test_failed: ?bool = null,
    independent_of_refutation: bool = false,
    elements: []const EvidenceElement,
};

pub const hypothesis_refuted_reason = "disconfirming evidence";
pub const budget_exhausted_reason = "budget exhausted";

pub const DependencyKind = enum {
    /// An object record; any new version of it is a change.
    object,
    /// A relationship; its removal is a change.
    edge,
    /// The property records of one key on one object; any new record is a change.
    property,
    /// One key on one object whether or not it holds a record yet; any new record is a
    /// change. Inheritance depends on the absence of nearer records, so a deduction
    /// lists a slot for each object of the lineage that holds no record of the key.
    key_slot,
    /// The outgoing relationships of one object; any addition or removal is a change.
    outgoing,
    /// Another conclusion; a change in its status, confidence, or contest flag is a change.
    conclusion,
    /// A derived quantity. A later version marks dependents only when its center
    /// moves by more than the recorded multiple of the previous version's spread.
    derived,
    /// A derived label. A later version marks dependents when the recorded
    /// distribution changes. No descriptive word is compared.
    label,
};

pub const Dependency = struct {
    kind: DependencyKind,
    id: u64,
    /// The property key; set only for property dependencies.
    key: ?[]const u8 = null,

    pub fn eql(a: Dependency, b: Dependency) bool {
        if (a.kind != b.kind or a.id != b.id) return false;
        if (a.key == null or b.key == null) return a.key == null and b.key == null;
        return std.mem.eql(u8, a.key.?, b.key.?);
    }
};

pub const PlanKind = enum { is_a, property_value, comparison };

/// The recorded plan that re-evaluation reruns against the current state.
pub const ConclusionPlan = struct {
    kind: PlanKind,
    subject: u64,
    /// The ancestor of an is-a plan.
    target: ?u64 = null,
    /// The key and expected value of a property plan.
    key: ?[]const u8 = null,
    value: ?[]const u8 = null,
};

pub const ConfidenceForm = enum { exact, interval, contested };

/// Confidence as computed by the Section 11.28 rule: an exact value, an interval when
/// the shared-element cap was exceeded, or one value per alternative when every
/// derivation was tainted. Contested alternatives are never averaged, so `value` is 0.
pub const ConclusionConfidence = struct {
    form: ConfidenceForm = .exact,
    value: f32,
    upper: ?f32 = null,
    alternatives: []const f32 = &.{},

    pub fn eql(a: ConclusionConfidence, b: ConclusionConfidence) bool {
        return a.form == b.form and a.value == b.value and std.meta.eql(a.upper, b.upper) and
            std.mem.eql(f32, a.alternatives, b.alternatives);
    }
};

pub const ConclusionRecord = struct {
    id: ConclusionId,
    version: u32,
    statement: []const u8,
    plan: ConclusionPlan,
    status: ConclusionStatus,
    confidence: ConclusionConfidence,
    stale: bool = false,
    /// Set by the Kernel when the confidence is contested or any conclusion this one
    /// depends on carries the flag, so the flag passes upward (Section 11.28).
    contested_dependent: bool = false,
    reason: ?[]const u8 = null,
    goal: ?u64 = null,
    provenance: ?u64 = null,
    dependencies: []const Dependency,
    /// Set when this conclusion uses the Section 11.28 hypothesis lifecycle.
    hypothesis: bool = false,
    claim: HypothesisClaim = .universal,
    /// An accepted hypothesis with disconfirming evidence, waiting on recorded tests.
    under_review: bool = false,
    /// The refuted version this record reopened. Null until a refuted hypothesis is
    /// reopened, and then kept on later versions.
    reopened_from_version: ?u32 = null,
    /// The wall challenge that reopened this hypothesis. Null when new evidence
    /// reopened it, or when it has not been reopened. A later version keeps the link.
    reopened_by_challenge: ?u64 = null,
    /// The evidence records that met the refutation rule. Empty except on a refuted
    /// version. Later evidence does not rewrite the set.
    refuting_evidence: []const EvidenceId = &.{},
    creation_epoch: u64 = 0,
};

pub const ConclusionInput = struct {
    statement: []const u8,
    plan: ConclusionPlan,
    status: ConclusionStatus = .proposed,
    confidence: ConclusionConfidence,
    goal: ?u64 = null,
    provenance: ?u64 = null,
    dependencies: []const Dependency,
    hypothesis: bool = false,
    claim: HypothesisClaim = .universal,
};

/// I9: every conclusion returned under a view carries this label.
pub const Freshness = enum { current, stale };

pub const ConclusionView = struct {
    record: ConclusionRecord,
    freshness: Freshness,
};

/// The result of rerunning a conclusion's recorded plan against the current state.
pub const ReevaluationOutcome = union(enum) {
    unchanged,
    changed: ConclusionConfidence,
    /// `status` is proposed or retired.
    failed: struct {
        reason: []const u8,
        status: ConclusionStatus = .proposed,
    },
};

pub const ListOptions = struct {
    include_stale: bool = false,
    include_retired: bool = false,
};

pub const StaleEntry = struct {
    id: ConclusionId,
    /// The longest chain of conclusion dependencies below this conclusion.
    depth: u32,
    confidence: f32,
    /// Times the conclusion was used, from the Kernel's usage statistics.
    uses: u64 = 0,
    /// The most uses of this conclusion or of any queued conclusion that waits on it,
    /// so a dependency is ranked as high as its most used dependent.
    demand: u64 = 0,
};

/// Usage statistics of one conclusion (Section 11.15 usage counters). They are not
/// knowledge: the Kernel does not put them in journal frames. A durable store keeps
/// them in a sidecar and loads them after replay. An in-memory store starts them at
/// zero and drops them when the store closes.
pub const ConclusionUsage = struct {
    uses: u64 = 0,
    /// The view epoch of the most recent use.
    last_epoch: u64 = 0,
};

/// The question a conclusion answers: its plan without the expected value, so that a
/// stale conclusion recording an older value still matches.
pub const ConclusionQuestion = struct {
    kind: PlanKind,
    subject: u64,
    /// The ancestor of an is-a question.
    target: ?u64 = null,
    /// The key of a property question.
    key: ?[]const u8 = null,

    pub fn matches(self: ConclusionQuestion, plan: ConclusionPlan) bool {
        return self.kind == plan.kind and self.subject == plan.subject and
            std.meta.eql(self.target, plan.target) and optionalTextEql(self.key, plan.key);
    }
};

/// The reason recorded when re-evaluation finds a contested dependency under an
/// accepted conclusion.
pub const contested_demotion_reason = "contested dependency";

fn hasText(value: []const u8) bool {
    return std.mem.trim(u8, value, " \t\r\n").len != 0;
}

fn validUnit(value: f32) bool {
    return std.math.isFinite(value) and value >= 0 and value <= 1;
}

pub fn validateConfidence(confidence: ConclusionConfidence) !void {
    if (!validUnit(confidence.value)) return error.InvalidConfidence;
    switch (confidence.form) {
        .exact => if (confidence.upper != null or confidence.alternatives.len != 0) return error.InvalidConclusion,
        .interval => {
            const upper = confidence.upper orelse return error.InvalidConclusion;
            if (!validUnit(upper)) return error.InvalidConfidence;
            if (upper < confidence.value or confidence.alternatives.len != 0) return error.InvalidConclusion;
        },
        .contested => {
            if (confidence.value != 0 or confidence.upper != null or confidence.alternatives.len == 0)
                return error.InvalidConclusion;
            for (confidence.alternatives) |value| if (!validUnit(value)) return error.InvalidConfidence;
        },
    }
}

/// Checks the fields of one conclusion record that do not depend on other records.
pub fn validateShape(record: ConclusionRecord) !void {
    if (record.id == 0 or record.id == std.math.maxInt(u64) or record.version == 0) return error.InvalidConclusion;
    if (!hasText(record.statement)) return error.InvalidConclusion;
    try validateConfidence(record.confidence);
    if (record.confidence.form == .contested and !record.contested_dependent) return error.InvalidConclusion;
    const plan = record.plan;
    if (plan.subject == 0) return error.InvalidConclusion;
    switch (plan.kind) {
        .is_a => {
            const target = plan.target orelse return error.InvalidConclusion;
            if (target == 0 or target == plan.subject or plan.key != null or plan.value != null)
                return error.InvalidConclusion;
        },
        .property_value => {
            const key = plan.key orelse return error.InvalidConclusion;
            if (!hasText(key) or plan.value == null or plan.target != null) return error.InvalidConclusion;
        },
        .comparison => {
            const target = plan.target orelse return error.InvalidConclusion;
            if (target == 0 or target == plan.subject or plan.key != null or plan.value != null)
                return error.InvalidConclusion;
        },
    }
    if (record.reason) |reason| {
        if (!hasText(reason)) return error.InvalidConclusion;
    }
    for (record.dependencies, 0..) |dependency, i| {
        if (dependency.id == 0) return error.InvalidDependency;
        if (dependency.kind == .property or dependency.kind == .key_slot) {
            const key = dependency.key orelse return error.InvalidDependency;
            if (!hasText(key)) return error.InvalidDependency;
        } else if (dependency.key != null) {
            return error.InvalidDependency;
        }
        if (dependency.kind == .conclusion and dependency.id == record.id) return error.DependencyCycle;
        for (record.dependencies[0..i]) |other| {
            if (other.eql(dependency)) return error.InvalidDependency;
        }
    }
    if (record.status == .accepted and (record.contested_dependent or record.confidence.form == .contested))
        return error.ContestedDependency;
    if (!record.hypothesis) {
        if (record.claim != .universal or record.under_review or record.reopened_from_version != null or
            record.reopened_by_challenge != null or record.refuting_evidence.len != 0) return error.InvalidConclusion;
        switch (record.status) {
            .proposed, .accepted, .retired => {},
            else => return error.InvalidConclusion,
        }
    } else if (record.under_review and record.status != .accepted) {
        return error.InvalidConclusion;
    }
    if (record.status != .refuted and record.refuting_evidence.len != 0) return error.InvalidConclusion;
    if (record.reopened_from_version) |version| {
        if (!record.hypothesis or version == 0) return error.InvalidConclusion;
    }
    if (record.reopened_by_challenge) |challenge| {
        if (!record.hypothesis or challenge == 0 or record.reopened_from_version == null)
            return error.InvalidConclusion;
    }
    for (record.refuting_evidence, 0..) |id, i| {
        if (id == 0) return error.InvalidConclusion;
        for (record.refuting_evidence[0..i]) |other| if (other == id) return error.InvalidConclusion;
    }
}

/// True when a new version changes what dependents relied on: a withdrawal, a demotion
/// from accepted, a different confidence, or a different contest flag.
pub fn isChange(prior: ConclusionRecord, record: ConclusionRecord) bool {
    if (record.status == .retired and prior.status != .retired) return true;
    if (prior.status == .accepted and record.status == .proposed) return true;
    // Withdrawing an accepted hypothesis from knowledge. Opening review stays accepted
    // and does not mark dependents.
    if (prior.status == .accepted and record.status == .refuted) return true;
    if (!prior.confidence.eql(record.confidence)) return true;
    return prior.contested_dependent != record.contested_dependent;
}

/// The reverse-index key of one dependency, such as "e:7", "p:3:legs", or "q:4".
pub fn formatKey(allocator: std.mem.Allocator, dependency: Dependency) ![]u8 {
    return switch (dependency.kind) {
        .object => std.fmt.allocPrint(allocator, "o:{d}", .{dependency.id}),
        .edge => std.fmt.allocPrint(allocator, "e:{d}", .{dependency.id}),
        .property, .key_slot => std.fmt.allocPrint(allocator, "p:{d}:{s}", .{ dependency.id, dependency.key.? }),
        .outgoing => std.fmt.allocPrint(allocator, "n:{d}", .{dependency.id}),
        .conclusion => std.fmt.allocPrint(allocator, "c:{d}", .{dependency.id}),
        .derived => std.fmt.allocPrint(allocator, "q:{d}", .{dependency.id}),
        .label => std.fmt.allocPrint(allocator, "l:{d}", .{dependency.id}),
    };
}

/// True when the record lists the changed element. A new property record also changes
/// the key slot of the same object and key.
pub fn listsDependency(record: ConclusionRecord, dependency: Dependency) bool {
    for (record.dependencies) |listed| {
        if (listed.eql(dependency)) return true;
        if (listed.kind == .key_slot and dependency.kind == .property and listed.id == dependency.id and
            std.mem.eql(u8, listed.key.?, dependency.key.?)) return true;
    }
    return false;
}

fn optionalTextEql(a: ?[]const u8, b: ?[]const u8) bool {
    if (a == null or b == null) return a == null and b == null;
    return std.mem.eql(u8, a.?, b.?);
}

pub fn planEql(a: ConclusionPlan, b: ConclusionPlan) bool {
    return a.kind == b.kind and a.subject == b.subject and std.meta.eql(a.target, b.target) and
        optionalTextEql(a.key, b.key) and optionalTextEql(a.value, b.value);
}

/// True when two versions share the fields no later version may change: the
/// statement, plan, goal, provenance, and dependency record.
pub fn sameIdentity(a: ConclusionRecord, b: ConclusionRecord) bool {
    if (!std.mem.eql(u8, a.statement, b.statement) or !planEql(a.plan, b.plan) or
        !std.meta.eql(a.goal, b.goal) or !std.meta.eql(a.provenance, b.provenance) or
        a.hypothesis != b.hypothesis or a.claim != b.claim or
        a.dependencies.len != b.dependencies.len) return false;
    for (a.dependencies, b.dependencies) |left, right| {
        if (!left.eql(right)) return false;
    }
    return true;
}

/// I8 completeness: the dependency record names the plan's subject, the target of an
/// is-a or comparison plan, and at least one property record of a property plan's key.
pub fn coversPlan(record: ConclusionRecord) bool {
    var subject = false;
    var target = record.plan.kind == .property_value;
    var key = record.plan.kind != .property_value;
    for (record.dependencies) |dependency| switch (dependency.kind) {
        .object => {
            if (dependency.id == record.plan.subject) subject = true;
            if (record.plan.target != null and dependency.id == record.plan.target.?) target = true;
        },
        .property => {
            if (record.plan.key != null and std.mem.eql(u8, dependency.key.?, record.plan.key.?)) key = true;
        },
        else => {},
    };
    return subject and target and key;
}

pub fn evidenceContested(evidence: HypothesisEvidence) bool {
    for (evidence.elements) |element| if (element.contested) return true;
    return false;
}

pub fn countsAsConfirming(evidence: HypothesisEvidence) bool {
    return evidence.outcome == .confirming and evidence.held_out and !evidenceContested(evidence);
}

pub fn countsAsDisconfirming(evidence: HypothesisEvidence) bool {
    return evidence.outcome == .disconfirming and !evidenceContested(evidence);
}

pub fn meetsRefutation(claim: HypothesisClaim, evidence: HypothesisEvidence, threshold: f32) bool {
    if (!countsAsDisconfirming(evidence) or evidence.confidence < threshold) return false;
    return switch (claim) {
        .universal => true,
        .statistical => evidence.statistical_test_failed == true,
    };
}

pub fn supportSatisfied(
    record: ConclusionRecord,
    evidence: []const HypothesisEvidence,
    thresholds: goals.HypothesisThresholds,
) bool {
    if (record.confidence.form == .contested or record.confidence.value < thresholds.support) return false;
    var confirming: u32 = 0;
    for (evidence) |item| {
        if (countsAsDisconfirming(item)) return false;
        if (countsAsConfirming(item)) confirming += 1;
    }
    return confirming >= thresholds.minimum_confirming;
}

pub fn refutationSatisfied(
    record: ConclusionRecord,
    evidence: []const HypothesisEvidence,
    thresholds: goals.HypothesisThresholds,
) bool {
    for (evidence) |item| {
        if (meetsRefutation(record.claim, item, thresholds.refutation)) return true;
    }
    return false;
}

pub fn heldOutConfirmed(evidence: []const HypothesisEvidence) bool {
    for (evidence) |item| if (countsAsConfirming(item)) return true;
    return false;
}

pub fn hasDisconfirming(evidence: []const HypothesisEvidence) bool {
    for (evidence) |item| if (countsAsDisconfirming(item)) return true;
    return false;
}

fn evidenceById(evidence: []const HypothesisEvidence, id: EvidenceId) ?HypothesisEvidence {
    for (evidence) |item| if (item.id == id) return item;
    return null;
}

fn elementsOverlap(left: HypothesisEvidence, right: HypothesisEvidence) bool {
    for (left.elements) |a| {
        for (right.elements) |b| if (a.dependency.eql(b.dependency)) return true;
    }
    return false;
}

/// True when some evidence was recorded after every refuting record, is marked
/// independent of that set, and shares none of its elements.
pub fn reopenSatisfied(refuting_ids: []const EvidenceId, evidence: []const HypothesisEvidence) bool {
    if (refuting_ids.len == 0) return false;
    var latest: EvidenceId = 0;
    for (refuting_ids) |id| {
        if (id > latest) latest = id;
    }
    candidates: for (evidence) |item| {
        if (item.id <= latest or !item.independent_of_refutation or item.elements.len == 0) continue;
        for (refuting_ids) |id| {
            const refuting = evidenceById(evidence, id) orelse continue;
            if (elementsOverlap(item, refuting)) continue :candidates;
        }
        return true;
    }
    return false;
}

pub fn validateEvidence(record: HypothesisEvidence, claim: HypothesisClaim) !void {
    if (record.id == 0 or record.conclusion == 0 or record.creation_epoch != 0) return error.InvalidEvidence;
    if (!hasText(record.prediction) or record.elements.len == 0) return error.InvalidEvidence;
    if (!validUnit(record.confidence)) return error.InvalidConfidence;
    if (claim == .universal and record.statistical_test_failed != null) return error.InvalidEvidence;
    for (record.elements, 0..) |element, i| {
        if (!validUnit(element.confidence) or element.dependency.id == 0) return error.InvalidEvidence;
        if (element.dependency.kind == .property or element.dependency.kind == .key_slot) {
            const key = element.dependency.key orelse return error.InvalidEvidence;
            if (!hasText(key)) return error.InvalidEvidence;
        } else if (element.dependency.key != null) {
            return error.InvalidEvidence;
        }
        for (record.elements[0..i]) |prior| {
            if (prior.dependency.eql(element.dependency)) return error.InvalidEvidence;
        }
    }
}

test "conclusion shape checks reject malformed confidence plans and dependencies" {
    const deps = [_]Dependency{ .{ .kind = .object, .id = 1 }, .{ .kind = .property, .id = 1, .key = "legs" } };
    const valid: ConclusionRecord = .{
        .id = 5,
        .version = 1,
        .statement = "Tiger has 4 legs",
        .plan = .{ .kind = .property_value, .subject = 1, .key = "legs", .value = "4" },
        .status = .accepted,
        .confidence = .{ .value = 0.8 },
        .dependencies = &deps,
    };
    try validateShape(valid);
    var record = valid;
    record.confidence = .{ .value = 1.5 };
    try std.testing.expectError(error.InvalidConfidence, validateShape(record));
    record.confidence = .{ .form = .interval, .value = 0.7, .upper = 0.6 };
    try std.testing.expectError(error.InvalidConclusion, validateShape(record));
    record.confidence = .{ .form = .contested, .value = 0, .alternatives = &.{ 0.6, 0.4 } };
    try std.testing.expectError(error.InvalidConclusion, validateShape(record));
    record.contested_dependent = true;
    try std.testing.expectError(error.ContestedDependency, validateShape(record));
    record.status = .proposed;
    try validateShape(record);
    record = valid;
    record.plan = .{ .kind = .is_a, .subject = 1 };
    try std.testing.expectError(error.InvalidConclusion, validateShape(record));
    record = valid;
    record.dependencies = &.{.{ .kind = .property, .id = 1 }};
    try std.testing.expectError(error.InvalidDependency, validateShape(record));
    record.dependencies = &.{ .{ .kind = .object, .id = 1 }, .{ .kind = .object, .id = 1 } };
    try std.testing.expectError(error.InvalidDependency, validateShape(record));
    record.dependencies = &.{.{ .kind = .conclusion, .id = 5 }};
    try std.testing.expectError(error.DependencyCycle, validateShape(record));

    const key = try formatKey(std.testing.allocator, deps[1]);
    defer std.testing.allocator.free(key);
    try std.testing.expectEqualStrings("p:1:legs", key);
    var changed = valid;
    changed.version = 2;
    try std.testing.expect(!isChange(valid, changed));
    changed.status = .proposed;
    try std.testing.expect(isChange(valid, changed));
    changed = valid;
    changed.confidence = .{ .value = 0.7 };
    try std.testing.expect(isChange(valid, changed));

    try std.testing.expect(coversPlan(valid));
    var partial = valid;
    partial.dependencies = deps[0..1];
    try std.testing.expect(!coversPlan(partial));
    try std.testing.expect(!sameIdentity(valid, partial));
    const is_a: ConclusionRecord = .{
        .id = 6,
        .version = 1,
        .statement = "Tiger is an animal",
        .plan = .{ .kind = .is_a, .subject = 1, .target = 3 },
        .status = .proposed,
        .confidence = .{ .value = 0.9 },
        .dependencies = &.{ .{ .kind = .object, .id = 1 }, .{ .kind = .edge, .id = 2 } },
    };
    try std.testing.expect(!coversPlan(is_a));
    changed = valid;
    changed.status = .refuted;
    try std.testing.expect(isChange(valid, changed));
}

test "hypothesis rules follow recorded evidence and do not invent a statistical test" {
    const thresholds: goals.HypothesisThresholds = .{
        .support = 0.6,
        .refutation = 0.8,
        .acceptance = 0.9,
        .minimum_confirming = 2,
    };
    const hypothesis: ConclusionRecord = .{
        .id = 1,
        .version = 2,
        .statement = "cat is an animal",
        .plan = .{ .kind = .is_a, .subject = 2, .target = 1 },
        .status = .tested,
        .confidence = .{ .value = 0.7 },
        .hypothesis = true,
        .dependencies = &.{.{ .kind = .object, .id = 2 }},
    };
    const animal: EvidenceElement = .{ .dependency = .{ .kind = .object, .id = 1 }, .confidence = 0.9 };
    const cat: EvidenceElement = .{ .dependency = .{ .kind = .object, .id = 2 }, .confidence = 0.9 };
    const held = HypothesisEvidence{
        .id = 1,
        .conclusion = 1,
        .prediction = "cat is an animal",
        .outcome = .confirming,
        .confidence = 0.95,
        .held_out = true,
        .elements = &.{animal},
    };
    var second = held;
    second.id = 2;
    second.elements = &.{cat};
    const training = HypothesisEvidence{
        .id = 3,
        .conclusion = 1,
        .prediction = "cat is an animal",
        .outcome = .confirming,
        .confidence = 0.95,
        .elements = &.{animal},
    };
    try std.testing.expect(!supportSatisfied(hypothesis, &.{ held, training }, thresholds));
    try std.testing.expect(supportSatisfied(hypothesis, &.{ held, second }, thresholds));
    const mild = HypothesisEvidence{
        .id = 4,
        .conclusion = 1,
        .prediction = "cat is an animal",
        .outcome = .disconfirming,
        .confidence = 0.5,
        .elements = &.{cat},
    };
    try std.testing.expect(!supportSatisfied(hypothesis, &.{ held, second, mild }, thresholds));
    try std.testing.expect(!refutationSatisfied(hypothesis, &.{mild}, thresholds));
    var strong = mild;
    strong.confidence = 0.9;
    try std.testing.expect(refutationSatisfied(hypothesis, &.{strong}, thresholds));
    var statistical = hypothesis;
    statistical.claim = .statistical;
    try std.testing.expect(!refutationSatisfied(statistical, &.{strong}, thresholds));
    strong.statistical_test_failed = true;
    try std.testing.expect(refutationSatisfied(statistical, &.{strong}, thresholds));
    const fresh = HypothesisEvidence{
        .id = 5,
        .conclusion = 1,
        .prediction = "a later observation",
        .outcome = .neutral,
        .confidence = 0.9,
        .independent_of_refutation = true,
        .elements = &.{animal},
    };
    try std.testing.expect(reopenSatisfied(&.{4}, &.{ strong, fresh }));
    try std.testing.expect(!reopenSatisfied(&.{4}, &.{strong}));
    var reused = fresh;
    reused.elements = &.{cat};
    try std.testing.expect(!reopenSatisfied(&.{4}, &.{ strong, reused }));
}
