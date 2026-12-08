const std = @import("std");
pub const goals = @import("goals.zig");
pub const conclusions = @import("conclusions.zig");
pub const reasoning = @import("reasoning.zig");
pub const interface = @import("interface.zig");
pub const quantities = @import("quantities.zig");
pub const walls = @import("walls.zig");

pub const Mode = goals.Mode;
pub const ModeSource = goals.ModeSource;
pub const ModeRequest = goals.ModeRequest;
pub const ModeSelection = goals.ModeSelection;
pub const ModeDecision = goals.ModeDecision;
pub const selectMode = goals.selectMode;
pub const inferMode = goals.inferMode;
pub const ModeProposal = goals.ModeProposal;
pub const ModeInferenceRequest = goals.ModeInferenceRequest;
pub const ModeProfile = goals.ModeProfile;
pub const applyModeProfile = goals.applyModeProfile;
pub const GoalId = goals.GoalId;
pub const GoalType = goals.GoalType;
pub const GoalBudget = goals.GoalBudget;
pub const HypothesisThresholds = goals.HypothesisThresholds;
pub const GoalRecord = goals.GoalRecord;
pub const GoalInput = goals.GoalInput;
pub const RunId = goals.RunId;
pub const RunRecord = goals.RunRecord;
pub const Run = goals.Run;
pub const SeedSource = goals.SeedSource;
pub const StreamPosition = goals.StreamPosition;
pub const ConclusionId = conclusions.ConclusionId;
pub const ConclusionStatus = conclusions.ConclusionStatus;
pub const HypothesisClaim = conclusions.HypothesisClaim;
pub const EvidenceId = conclusions.EvidenceId;
pub const EvidenceOutcome = conclusions.EvidenceOutcome;
pub const EvidenceElement = conclusions.EvidenceElement;
pub const HypothesisEvidence = conclusions.HypothesisEvidence;
pub const EvidenceInput = conclusions.EvidenceInput;
pub const Dependency = conclusions.Dependency;
pub const DependencyKind = conclusions.DependencyKind;
pub const ConclusionPlan = conclusions.ConclusionPlan;
pub const ConclusionConfidence = conclusions.ConclusionConfidence;
pub const ConclusionRecord = conclusions.ConclusionRecord;
pub const ConclusionInput = conclusions.ConclusionInput;
pub const ConclusionView = conclusions.ConclusionView;
pub const Freshness = conclusions.Freshness;
pub const ReevaluationOutcome = conclusions.ReevaluationOutcome;
pub const ConclusionListOptions = conclusions.ListOptions;
pub const StaleEntry = conclusions.StaleEntry;
pub const ConclusionUsage = conclusions.ConclusionUsage;
pub const ConclusionQuestion = conclusions.ConclusionQuestion;
pub const ObservationId = quantities.ObservationId;
pub const Observation = quantities.Observation;
pub const UnitConversion = quantities.UnitConversion;
pub const QuantitySummary = quantities.Summary;
pub const QuantitySample = quantities.Sample;
pub const DerivedQuantityId = quantities.DerivedQuantityId;
pub const DerivedOperation = quantities.DerivedOperation;
pub const DerivedSide = quantities.DerivedSide;
pub const DerivedQuantity = quantities.DerivedQuantity;
pub const RatioCheckResult = quantities.RatioCheckResult;
pub const DerivedLabelId = quantities.DerivedLabelId;
pub const DerivedLabel = quantities.DerivedLabel;
pub const DescriptiveMeasures = quantities.DescriptiveMeasures;
pub const QuantityOrder = quantities.QuantityOrder;
pub const QuantityComparison = quantities.QuantityComparison;
pub const SimulatedDraw = quantities.SimulatedDraw;
pub const WallGrade = walls.WallGrade;
pub const ChallengeId = walls.ChallengeId;
pub const WorldRuleId = walls.WorldRuleId;
pub const ChallengeOutcome = walls.ChallengeOutcome;
pub const ContradictedFact = walls.ContradictedFact;
pub const WallChallenge = walls.WallChallenge;
pub const ChallengeInput = walls.ChallengeInput;
pub const WallResolution = walls.WallResolution;
pub const WorldRule = walls.WorldRule;
pub const SlotFill = walls.SlotFill;
pub const BlendLink = walls.BlendLink;
pub const CoherenceReport = walls.CoherenceReport;
pub const ProportionReport = walls.ProportionReport;
pub const FeasibilityReport = walls.FeasibilityReport;
pub const FeasibilityChecks = walls.FeasibilityChecks;
pub const MechanicalScale = walls.MechanicalScale;
pub const scaleGeometric = walls.scaleGeometric;
pub const limbLoad = walls.limbLoad;
pub const headMassShare = walls.headMassShare;
pub const PlanPoint = walls.PlanPoint;
pub const BalanceReport = walls.BalanceReport;
pub const balanceCheck = walls.balanceCheck;
pub const movementCheck = walls.movementCheck;
pub const MetabolicFit = walls.MetabolicFit;
pub const metabolicFit = walls.metabolicFit;
pub const PlausibilityReport = walls.PlausibilityReport;
pub const relation_weight = walls.relation_weight;
pub const relationalPlausibility = walls.relationalPlausibility;
pub const KeepReport = walls.KeepReport;
pub const keepCandidate = walls.keepCandidate;
pub const explorer_component = goals.explorer_component;
pub const exploreStepBudget = goals.exploreStepBudget;
pub const WalkStop = goals.WalkStop;

/// One sampled walk. The path is the seed and every object the walk reached,
/// including a hard-wall object that stopped it. The candidate is not a memory
/// object. Novelty stays empty: the distance between combined regions is not
/// specified. Relational plausibility stays empty: a walk has no mapping, and
/// the blend slot scheme is not specified.
pub const ExploreCandidate = struct {
    seed: ObjectId,
    path: []const ObjectId,
    stop: WalkStop,
    hard_wall: bool,
    /// Sum of the contradicted confidences attached to objects on the path.
    /// Null when the caller supplied no facts.
    violation: ?f32,
    novelty: ?f64 = null,
    plausibility: ?f64 = null,
    keep: KeepReport,
};

/// The walks from one call. `unchecked` means the sample count or the jump
/// length was missing, so nothing was drawn. `share_unchecked` means the
/// budget share was missing. Novelty and plausibility stay unchecked.
pub const ExploreReport = struct {
    candidates: []const ExploreCandidate = &.{},
    steps_taken: u64 = 0,
    step_budget: ?u64 = null,
    unchecked: bool = false,
    share_unchecked: bool = false,
    novelty_unchecked: bool = true,
    plausibility_unchecked: bool = true,

    pub fn deinit(self: *ExploreReport, allocator: std.mem.Allocator) void {
        for (self.candidates) |candidate| allocator.free(candidate.path);
        if (self.candidates.len > 0) allocator.free(self.candidates);
    }
};

/// One candidate for the Critic. The feasibility report is the caller's. A
/// hypothesis is recorded only when this candidate survives. Evidence is
/// applied to that recorded hypothesis; its conclusion field is replaced.
pub const CriticCandidate = struct {
    hard_wall: bool = false,
    violation: ?f32 = null,
    feasibility: FeasibilityReport,
    /// Null when the caller supplies no mapping. Plausibility stays unchecked.
    relation_matches: ?u32 = null,
    attribute_matches: u32 = 0,
    largest_connected: u32 = 0,
    hypothesis: ?ConclusionInput = null,
    evidence: []const EvidenceInput = &.{},
};

/// The score and the test result of one candidate. Novelty stays empty.
/// `tested` is set only when evidence was recorded and advance ran.
pub const CriticItem = struct {
    keep: KeepReport,
    novelty: ?f64 = null,
    plausibility: ?PlausibilityReport = null,
    survivor: bool,
    hypothesis: ?ConclusionId = null,
    status: ?ConclusionStatus = null,
    tested: bool = false,
};

/// The candidates from one review. Novelty stays unchecked. An empty review
/// holds no allocation.
pub const CriticReport = struct {
    items: []const CriticItem = &.{},
    novelty_unchecked: bool = true,

    pub fn deinit(self: *CriticReport, allocator: std.mem.Allocator) void {
        if (self.items.len > 0) allocator.free(self.items);
    }
};

/// One quantity observation on a part. The text points at the stored record.
/// Section 11.24 lists the observations and does not summarize them.
pub const AttachedQuantity = struct {
    observation: ObservationId,
    key: []const u8,
    magnitude: f64,
    unit: []const u8,
    dimension: []const u8,
    conditions: []const u8,
};

/// One direct component. `edge` is the part-of link that names it. A part of
/// this part is a separate parent.
pub const DecomposedPart = struct {
    object: ObjectId,
    edge: EdgeId,
    quantities: []const AttachedQuantity = &.{},
};

/// The direct parts of one parent. Empty when none are visible.
pub const Decomposition = struct {
    parts: []const DecomposedPart = &.{},

    pub fn deinit(self: *Decomposition, allocator: std.mem.Allocator) void {
        for (self.parts) |part| if (part.quantities.len > 0) allocator.free(part.quantities);
        if (self.parts.len > 0) allocator.free(self.parts);
    }
};
pub const checkCoherence = walls.checkCoherence;
pub const violationScore = walls.violationScore;
pub const PropertyPair = walls.PropertyPair;

test {
    _ = goals;
    _ = conclusions;
    _ = reasoning;
    _ = interface;
    _ = quantities;
    _ = walls;
}

pub const ObjectId = u64;
pub const EdgeId = u64;
pub const Epoch = u64;
pub const WorldId = u32;
pub const ViewId = u64;
pub const ProvenanceId = u64;

/// One human-readable label in one language (Section 11.2). The text is another
/// way to refer to the same object. The language is the caller’s own name for
/// that language.
pub const ObjectLabel = struct {
    language: []const u8,
    text: []const u8,
};

pub const REL_IS_A: u32 = 1;
pub const REL_PART_OF: u32 = 2;
pub const REL_SIMILAR_TO: u32 = 3;
pub const REL_CAUSES: u32 = 4;

pub const Status = enum(u8) {
    active = 0,
    merged = 1,
    deprecated = 2,
};

pub const ObjectCore = struct {
    id: ObjectId,
    name: []const u8,
    description: []const u8,
    status: Status = .active,
    confidence: f32,
    world_id: WorldId = 0,
    fictional: bool = false,
    creation_epoch: Epoch,
    provenance: ?ProvenanceId = null,
    /// Set only on merged versions: the surviving object this one now resolves to (I4).
    redirect_to: ?ObjectId = null,
    /// Extra labels. Empty on a record that has only its primary name, including
    /// a journal written before labels existed.
    labels: []const ObjectLabel = &.{},
};

pub const ObjectOptions = struct {
    status: Status = .active,
    world_id: WorldId = 0,
    fictional: bool = false,
    provenance: ?ProvenanceId = null,
    /// Null keeps the labels already on the object. An empty slice records none.
    labels: ?[]const ObjectLabel = null,
};

/// Access count and latest access epoch of one object (Section 11.15). These are
/// statistics, not knowledge. The recorded time is the view epoch. Recording a
/// use does not choose what stays in memory.
pub const ObjectUsage = struct {
    uses: u64 = 0,
    last_epoch: Epoch = 0,
};

/// A fixed eviction rule for one explicit working-set question (Section 11.7).
/// Least-recent uses the access epoch. Least-frequent uses the access count.
/// The two rules are not blended, and neither is a kernel default.
pub const WorkingSetPolicy = enum {
    least_recent,
    least_frequent,
};

/// Who would stay in a working set of a caller-supplied size, and who would
/// move back. This is a report. It does not move objects or write the journal.
pub const WorkingSet = struct {
    /// Hottest first. A tie keeps the smaller identifier earlier.
    retained: []const ObjectId,
    /// Coldest first, which is the order in which objects would leave.
    released: []const ObjectId,

    pub fn deinit(self: *WorkingSet, allocator: std.mem.Allocator) void {
        allocator.free(self.retained);
        allocator.free(self.released);
        self.* = .{ .retained = &.{}, .released = &.{} };
    }
};

pub const EdgeRecord = struct {
    id: EdgeId,
    source: ObjectId,
    target: ObjectId,
    relation: u32,
    strength: f32,
    confidence: f32,
    creation_epoch: Epoch,
    tombstone: bool = false,
    target_edge_id: ?EdgeId = null,
    provenance: ?ProvenanceId = null,
    /// Set on edges relinked by a merge: the tombstoned edge this record replaces.
    merged_from: ?EdgeId = null,
    /// Set when an overlay object refers to a base-graph object. Following the edge
    /// reads the base record. It does not copy that record or write the overlay into
    /// the base graph (Section 11.22).
    reference: bool = false,
};

pub const Property = struct {
    key: []const u8,
    value: []const u8,
    confidence: f32,
    source: ObjectId,
    creation_epoch: Epoch = 0,
    exception: bool = false,
    registered_key: bool = false,
    provenance: ?ProvenanceId = null,
    exception_reason: ?[]const u8 = null,
    /// Set on records copied by a merge: the object that originally held the value.
    merged_from: ?ObjectId = null,
    /// A withdrawn copy contributes nothing. The newest record of an origin decides:
    /// when that record is withdrawn, older records of the same origin stay hidden.
    /// Append-only; a later record of another origin is unaffected.
    withdrawn: bool = false,
};

pub const InheritanceStatus = enum(u8) {
    clear,
    contested,
    weak_override,
    exception,
};

pub const Cardinality = enum { single, multi };
pub const weak_override_margin: f32 = 0.10;

pub const PropertyValueType = enum { text, number, boolean, enumeration, quantity };

pub const KeyDefinition = struct {
    key: []const u8,
    value_type: PropertyValueType,
    cardinality: Cardinality,
    inherited: bool,
    dimension: ?[]const u8 = null,
    unit: ?[]const u8 = null,
    allowed_values: []const []const u8 = &.{},
    creation_epoch: Epoch = 0,
};

pub const Provenance = struct {
    id: ProvenanceId,
    source: []const u8,
    detail: []const u8,
    creation_epoch: Epoch = 0,
};

pub const PropertyMetadata = struct {
    provenance: ProvenanceId,
    exception_reason: ?[]const u8 = null,
};

pub const InheritedValue = struct {
    value: []const u8,
    source: ObjectId,
    distance: u32,
    confidence: f32,
    exception: bool,
    provenance: ?ProvenanceId = null,
    exception_reason: ?[]const u8 = null,
    merged_from: ?ObjectId = null,
};

pub const InheritanceResult = struct {
    status: InheritanceStatus,
    values: std.ArrayListUnmanaged(InheritedValue) = .empty,
    shadowed: std.ArrayListUnmanaged(InheritedValue) = .empty,

    pub fn deinit(self: *InheritanceResult, allocator: std.mem.Allocator) void {
        self.values.deinit(allocator);
        self.shadowed.deinit(allocator);
    }
};

pub const ObjectComparison = struct {
    shared_keys: std.ArrayListUnmanaged([]const u8),
    left_only_keys: std.ArrayListUnmanaged([]const u8),
    right_only_keys: std.ArrayListUnmanaged([]const u8),

    pub fn deinit(self: *ObjectComparison, allocator: std.mem.Allocator) void {
        self.shared_keys.deinit(allocator);
        self.left_only_keys.deinit(allocator);
        self.right_only_keys.deinit(allocator);
    }
};

/// How one key compares between two objects after inheritance resolution. The paper's
/// only_a set is different, contested and left_only; only_b is different, contested
/// and right_only.
pub const ComparisonCategory = enum { shared, different, contested, left_only, right_only };

pub const InheritedComparisonEntry = struct {
    key: []const u8,
    category: ComparisonCategory,
    left: ?InheritanceResult,
    right: ?InheritanceResult,
    /// False when the key is registered as not inherited, so only the two objects
    /// were read. The comparison plan records key slots only for the scope that was read.
    inherited: bool = true,
};

pub const InheritedComparison = struct {
    epoch: Epoch,
    left: ObjectId,
    right: ObjectId,
    entries: std.ArrayListUnmanaged(InheritedComparisonEntry) = .empty,

    pub fn deinit(self: *InheritedComparison, allocator: std.mem.Allocator) void {
        for (self.entries.items) |*entry| {
            if (entry.left) |*result| result.deinit(allocator);
            if (entry.right) |*result| result.deinit(allocator);
        }
        self.entries.deinit(allocator);
    }
};

pub const MergeReport = struct {
    survivor: ObjectId,
    tombstoned_edges: usize = 0,
    relinked_edges: usize = 0,
    dropped_self_edges: usize = 0,
    copied_properties: usize = 0,
};

/// What unmerge restored. Edges that the merge dropped as self-loops have no live
/// merged_from trace, so they stay unrestored. A relinked edge that was unlinked
/// after the merge is not recreated.
pub const UnmergeReport = struct {
    survivor: ObjectId,
    restored_edges: usize = 0,
    withdrawn_properties: usize = 0,
    skipped_unlinked_edges: usize = 0,
};

pub const TraversalNode = struct {
    id: ObjectId,
    distance: u32,
    parent_index: ?usize,
    edge_id: ?EdgeId,
};

pub const TraversalResult = struct {
    nodes: std.ArrayListUnmanaged(TraversalNode) = .empty,
    status: enum { ok, budget_exhausted } = .ok,
    budget_exhaustion: ?BudgetKind = null,

    pub fn deinit(self: *TraversalResult, allocator: std.mem.Allocator) void {
        self.nodes.deinit(allocator);
    }
};

/// One outward path recorded by bounded traversal. Empty when the target was
/// not reached. `nodes` runs from the start to the target. `edges` names the
/// link that entered each node after the start.
pub const ObjectPath = struct {
    nodes: []const ObjectId = &.{},
    edges: []const EdgeId = &.{},
    length: u32 = 0,
    found: bool = false,
    status: enum { ok, budget_exhausted } = .ok,
    budget_exhaustion: ?BudgetKind = null,

    pub fn deinit(self: *ObjectPath, allocator: std.mem.Allocator) void {
        if (self.nodes.len > 0) allocator.free(self.nodes);
        if (self.edges.len > 0) allocator.free(self.edges);
        self.* = .{};
    }
};

/// One object in an extracted region. `distance` is measured from the seed
/// whose walk reached it first. `edge_id` is the link that entered it, and
/// it is empty on a seed.
pub const SubgraphNode = struct {
    id: ObjectId,
    distance: u32,
    seed_index: usize,
    edge_id: ?EdgeId,
};

/// The bounded region around the caller seeds. Empty when no seed is named
/// or none of the walks admits an object.
pub const Subgraph = struct {
    nodes: []const SubgraphNode = &.{},
    status: enum { ok, budget_exhausted } = .ok,
    budget_exhaustion: ?BudgetKind = null,

    pub fn deinit(self: *Subgraph, allocator: std.mem.Allocator) void {
        if (self.nodes.len > 0) allocator.free(self.nodes);
        self.* = .{};
    }
};

pub const BudgetKind = enum { operations, edge_scans, time };

pub const SharedAncestor = struct {
    id: ObjectId,
    left_distance: u32,
    right_distance: u32,
};

const AncestorDistance = struct {
    id: ObjectId,
    distance: u32,
};

pub const View = struct {
    id: ViewId,
    epoch: Epoch,
    remaining_ops: u32,
    remaining_edge_scans: ?u64,
    deadline_ns: ?i128,
    visible_worlds: ?[]const WorldId,
    confidence_floor: f32,
    include_deprecated: bool,
    closed: bool = false,
};

pub const ViewOptions = struct {
    visible_worlds: ?[]const WorldId = null,
    confidence_floor: f32 = 0,
    include_deprecated: bool = false,
    operation_budget: u32 = 10000,
    edge_scan_budget: ?u64 = null,
    time_budget_ns: ?u64 = null,
};

pub const Transaction = struct {
    id: u64,
    active: bool = true,
};

pub const SegmentId = u64;
pub const Direction = enum { outgoing, incoming };

/// An immutable base segment. Rows are contiguous runs of edge records grouped by
/// source (outgoing) or target (incoming) object and ordered by edge identifier.
const Segment = struct {
    id: SegmentId,
    epoch: Epoch,
    outgoing: []EdgeRecord,
    incoming: []EdgeRecord,
    references: usize = 0,
};

/// One layout version of an object's row. A view reads the newest version whose
/// from_epoch is at or before the view's epoch.
const RowVersion = struct {
    from_epoch: Epoch,
    segment: ?*Segment = null,
    offset: usize = 0,
    count: usize = 0,
    delta: std.ArrayListUnmanaged(EdgeRecord) = .empty,
};

const EdgeIndex = std.AutoHashMapUnmanaged(ObjectId, std.ArrayListUnmanaged(RowVersion));

const DirectoryEntry = struct {
    record: EdgeRecord,
    hidden: bool = false,
};

/// Compaction trigger settings. They are uncalibrated and have no defaults.
pub const CompactionPolicy = struct {
    delta_fraction: f32,
    delta_cap: usize,
    max_rows: usize,
};

pub const CompactionReport = struct {
    segment: SegmentId,
    epoch: Epoch,
    outgoing_rows: usize,
    incoming_rows: usize,
    reclaimed_edges: usize,
};

pub const LayoutStats = struct {
    segments: usize,
    segment_records: usize,
    retained_row_versions: usize,
    delta_records: usize,
};

/// How invariant I2 is applied. `required` rejects objects, relationships, removals,
/// merges, and properties without provenance at staging and replay; the default keeps
/// legacy writes and journals readable without fabricating evidence.
pub const ProvenancePolicy = enum { legacy_compatible, required };

pub const StoreOptions = struct {
    provenance_policy: ProvenancePolicy = .legacy_compatible,
    /// When set, every successful commit is followed by a compaction step under this
    /// policy (the Section 11.27 trigger). The settings are uncalibrated.
    auto_compaction: ?CompactionPolicy = null,
};

pub const ProvenanceAudit = struct {
    epoch: Epoch,
    objects: usize = 0,
    edges: usize = 0,
    properties: usize = 0,
    objects_missing: std.ArrayListUnmanaged(ObjectId) = .empty,
    edges_missing: std.ArrayListUnmanaged(EdgeId) = .empty,
    properties_missing: usize = 0,

    pub fn complete(self: ProvenanceAudit) bool {
        return self.objects_missing.items.len == 0 and self.edges_missing.items.len == 0 and
            self.properties_missing == 0;
    }

    pub fn deinit(self: *ProvenanceAudit, allocator: std.mem.Allocator) void {
        self.objects_missing.deinit(allocator);
        self.edges_missing.deinit(allocator);
    }
};

pub const NameMatchKind = enum { exact, normalized };

const NameScore = struct {
    score: f32,
    kind: NameMatchKind,
};

/// LOOKUP_BY_NAME candidate. Scores are fixed, uncalibrated settings: an exact name
/// scores 1.0 and a name equal after normalization scores 0.9.
pub const NameMatch = struct {
    object: ObjectCore,
    score: f32,
    kind: NameMatchKind,
};

pub const exact_name_score: f32 = 1.0;
pub const normalized_name_score: f32 = 0.9;

pub const LookupOptions = struct {
    /// When set, only objects that have this object as a proper is-a ancestor match.
    kind: ?ObjectId = null,
    exact_only: bool = false,
};

/// Result of the compaction step run after the most recent commit when automatic
/// compaction is enabled. A failed step never undoes the commit that preceded it.
pub const AutoCompactionOutcome = union(enum) {
    disabled,
    not_needed,
    compacted: CompactionReport,
    failed: anyerror,
};

pub const RelationIndexStats = struct {
    keys: usize,
    entries: usize,
    retired_entries: usize,
};

/// Duplicate-detection settings. Like the other Section 11.28 settings they have no
/// defaults and are uncalibrated: a pair's score is
/// name_weight * name score + parent_weight * direct is-a parent overlap (Jaccard)
/// + property_weight * agreeing fraction of shared direct keys
/// - conflict_penalty * conflicting keys, and pairs below min_score are not reported.
pub const DuplicateSettings = struct {
    name_weight: f32,
    parent_weight: f32,
    property_weight: f32,
    conflict_penalty: f32,
    min_score: f32,
};

pub const DuplicateCandidate = struct {
    duplicate: ObjectId,
    survivor: ObjectId,
    score: f32,
    name_score: f32,
    parent_overlap: f32,
    agreeing_keys: u32,
    conflicting_keys: u32,
};

pub const ConsolidationOptions = struct {
    /// Limits and filters of the internal view used to find candidates.
    view: ViewOptions = .{},
    /// When set, one compaction step runs after the merges are committed.
    compaction: ?CompactionPolicy = null,
};

pub const ConsolidatedMerge = struct {
    candidate: DuplicateCandidate,
    provenance: ProvenanceId,
    report: MergeReport,
};

/// A candidate that was not merged: error.MergeDeferred when one of its objects already
/// takes part in another merge of the same step, otherwise the merge's own rejection.
pub const SkippedMerge = struct {
    candidate: DuplicateCandidate,
    reason: anyerror,
};

pub const ConsolidationReport = struct {
    /// Commit epoch of the merges, or null when nothing was merged.
    epoch: ?Epoch = null,
    candidates: usize = 0,
    merges: std.ArrayListUnmanaged(ConsolidatedMerge) = .empty,
    skipped: std.ArrayListUnmanaged(SkippedMerge) = .empty,
    compaction: AutoCompactionOutcome = .disabled,

    pub fn deinit(self: *ConsolidationReport, allocator: std.mem.Allocator) void {
        self.merges.deinit(allocator);
        self.skipped.deinit(allocator);
    }
};

/// Provenance source recorded for every merge made by consolidation.
pub const consolidation_source = "smos:consolidate";

const DuplicateSubject = struct {
    object: ObjectCore,
    normalized: []u8,
    lineage: std.ArrayListUnmanaged(AncestorDistance) = .empty,
    keys: std.StringArrayHashMapUnmanaged(void) = .empty,
    loaded: bool = false,

    fn deinit(self: *DuplicateSubject, allocator: std.mem.Allocator) void {
        allocator.free(self.normalized);
        self.lineage.deinit(allocator);
        self.keys.deinit(allocator);
    }

    fn hasAncestor(self: *const DuplicateSubject, id: ObjectId) bool {
        if (self.lineage.items.len == 0) return false;
        for (self.lineage.items[1..]) |entry| {
            if (entry.id == id) return true;
        }
        return false;
    }
};

fn validateDuplicateSettings(settings: DuplicateSettings) !void {
    inline for (.{ settings.name_weight, settings.parent_weight, settings.property_weight, settings.conflict_penalty }) |value| {
        if (!std.math.isFinite(value) or value < 0) return error.InvalidDuplicateSettings;
    }
    if (!std.math.isFinite(settings.min_score)) return error.InvalidDuplicateSettings;
}

/// The form in which the Kernel stores, compares and journals a value of a registered
/// key: a number or quantity in shortest decimal form, so "4", "4.0" and "4e0" are all
/// stored as "4"; any other value unchanged. Fails with InvalidPropertyValue when a
/// number or quantity does not parse to a finite number.
pub fn storedValue(allocator: std.mem.Allocator, value_type: PropertyValueType, value: []const u8) ![]u8 {
    return switch (value_type) {
        .number, .quantity => blk: {
            const number = try KernelStore.parseNumber(value);
            break :blk if (number == 0) allocator.dupe(u8, "0") else std.fmt.allocPrint(allocator, "{d}", .{number});
        },
        .text, .boolean, .enumeration => allocator.dupe(u8, value),
    };
}

/// Lowercases ASCII letters and collapses runs of whitespace, '_' and '-' into one
/// space, trimming both ends. Used by the name index and entity resolution.
pub fn normalizeName(allocator: std.mem.Allocator, name: []const u8) ![]u8 {
    var out: std.ArrayListUnmanaged(u8) = .empty;
    errdefer out.deinit(allocator);
    var pending_space = false;
    for (name) |c| {
        if (std.ascii.isWhitespace(c) or c == '_' or c == '-') {
            pending_space = out.items.len != 0;
            continue;
        }
        if (pending_space) {
            try out.append(allocator, ' ');
            pending_space = false;
        }
        try out.append(allocator, std.ascii.toLower(c));
    }
    return out.toOwnedSlice(allocator);
}

const RelationKey = struct {
    object: ObjectId,
    relation: u32,
    direction: Direction,
};

/// One relationship in the relation-specific index. The record is copied so that
/// pinned views keep reading it after compaction reclaims the row record.
const RelationEntry = struct {
    record: EdgeRecord,
    removed_epoch: ?Epoch = null,
};

const RelationIndex = std.AutoHashMapUnmanaged(RelationKey, std.ArrayListUnmanaged(RelationEntry));

fn relationKey(edge: EdgeRecord, direction: Direction) RelationKey {
    return .{ .object = indexKey(edge, direction), .relation = edge.relation, .direction = direction };
}

fn edgeIdLess(_: void, a: EdgeRecord, b: EdgeRecord) bool {
    return a.id < b.id;
}

fn relationEntryVisibleAt(entry: RelationEntry, epoch: Epoch) bool {
    if (entry.record.creation_epoch > epoch) return false;
    const removed = entry.removed_epoch orelse return true;
    return removed > epoch;
}

/// Index lists are appended in commit order and edge identifiers only increase, so
/// each list is sorted by edge identifier.
fn findRelationEntry(entries: []const RelationEntry, id: EdgeId) ?usize {
    var low: usize = 0;
    var high = entries.len;
    while (low < high) {
        const middle = low + (high - low) / 2;
        const value = entries[middle].record.id;
        if (value == id) return middle;
        if (value < id) low = middle + 1 else high = middle;
    }
    return null;
}

fn validateCompactionPolicy(policy: CompactionPolicy) !void {
    if (!std.math.isFinite(policy.delta_fraction) or policy.delta_fraction < 0 or policy.max_rows == 0)
        return error.InvalidCompactionPolicy;
}

const SegmentSwapRecord = struct {
    segment: SegmentId,
    outgoing: []const ObjectId,
    incoming: []const ObjectId,
    outgoing_edges: u64,
    incoming_edges: u64,
};

const RowPlan = struct {
    id: ObjectId,
    offset: usize,
    count: usize,
};

const SwapPlan = struct {
    segment: *Segment,
    outgoing: std.ArrayListUnmanaged(RowPlan) = .empty,
    incoming: std.ArrayListUnmanaged(RowPlan) = .empty,
    reclaimed: std.ArrayListUnmanaged(EdgeId) = .empty,

    fn deinit(self: *SwapPlan, allocator: std.mem.Allocator, free_segment: bool) void {
        self.outgoing.deinit(allocator);
        self.incoming.deinit(allocator);
        self.reclaimed.deinit(allocator);
        if (free_segment) freeSegment(allocator, self.segment);
    }
};

fn freeSegment(allocator: std.mem.Allocator, segment: *Segment) void {
    allocator.free(segment.outgoing);
    allocator.free(segment.incoming);
    allocator.destroy(segment);
}

fn deinitIndex(allocator: std.mem.Allocator, index: *EdgeIndex) void {
    var it = index.iterator();
    while (it.next()) |entry| {
        for (entry.value_ptr.items) |*version| version.delta.deinit(allocator);
        entry.value_ptr.deinit(allocator);
    }
    index.deinit(allocator);
}

fn indexKey(edge: EdgeRecord, direction: Direction) ObjectId {
    return if (direction == .outgoing) edge.source else edge.target;
}

fn baseRow(version: *const RowVersion, direction: Direction) []const EdgeRecord {
    const segment = version.segment orelse return &.{};
    const records = if (direction == .outgoing) segment.outgoing else segment.incoming;
    return records[version.offset..][0..version.count];
}

fn latestVersion(index: *EdgeIndex, object: ObjectId) ?*RowVersion {
    const row = index.getPtr(object) orelse return null;
    if (row.items.len == 0) return null;
    return &row.items[row.items.len - 1];
}

fn versionAt(index: *const EdgeIndex, object: ObjectId, epoch: Epoch) ?*const RowVersion {
    const row = index.getPtr(object) orelse return null;
    var i = row.items.len;
    while (i > 0) {
        i -= 1;
        if (row.items[i].from_epoch <= epoch) return &row.items[i];
    }
    return null;
}

const JournalKind = enum { begin, object, edge, property, commit, segment_swap, key_definition, provenance, goal, run, conclusion, stale_mark, unit_conversion, observation, derived_quantity, hypothesis_evidence, wall_challenge, world_rule, derived_label };
const JournalEntry = struct {
    kind: JournalKind,
    transaction: u64,
    epoch: Epoch = 0,
    object: ?ObjectCore = null,
    edge: ?EdgeRecord = null,
    property: ?Property = null,
    swap: ?SegmentSwapRecord = null,
    key_definition: ?KeyDefinition = null,
    provenance: ?Provenance = null,
    goal: ?GoalRecord = null,
    run: ?RunRecord = null,
    conclusion: ?ConclusionRecord = null,
    unit_conversion: ?UnitConversion = null,
    observation: ?Observation = null,
    derived_quantity: ?DerivedQuantity = null,
    hypothesis_evidence: ?HypothesisEvidence = null,
    wall_challenge: ?WallChallenge = null,
    world_rule: ?WorldRule = null,
    derived_label: ?DerivedLabel = null,
    /// A conclusion marked stale by this transaction. Marks are journaled; replay
    /// recomputes them and rejects a journal whose marks differ.
    stale_mark: ?ConclusionId = null,
};
const max_journal_frame = 16 * 1024 * 1024;

/// Identifier counters at the start of a transaction. Rollback restores them so a
/// discarded transaction does not leave holes. Run identifiers are not included:
/// startRun issues one before it is journaled, and the caller keeps that run.
const IdWatermark = struct {
    transaction: u64,
    object: ObjectId,
    edge: EdgeId,
    provenance: ProvenanceId,
    goal: GoalId,
    conclusion: ConclusionId,
    observation: ObservationId,
    derived: DerivedQuantityId,
    evidence: EvidenceId,
    challenge: ChallengeId,
    world_rule: WorldRuleId,
    derived_label: DerivedLabelId,
};

pub const KernelStore = struct {
    allocator: std.mem.Allocator,
    arena: std.heap.ArenaAllocator,
    epoch: Epoch = 0,
    next_transaction: u64 = 1,
    next_object: ObjectId = 1,
    next_edge: EdgeId = 1,
    /// Set by begin and cleared when the transaction ends. Rollback copies it back
    /// onto the counters above.
    id_watermark: ?IdWatermark = null,
    next_view: ViewId = 1,
    next_provenance: ProvenanceId = 1,
    active_transaction: ?u64 = null,

    next_segment: SegmentId = 1,

    object_versions: std.AutoHashMapUnmanaged(ObjectId, std.ArrayListUnmanaged(ObjectCore)) = .empty,
    outgoing_index: EdgeIndex = .empty,
    incoming_index: EdgeIndex = .empty,
    segments: std.ArrayListUnmanaged(*Segment) = .empty,
    edge_directory: std.AutoHashMapUnmanaged(EdgeId, DirectoryEntry) = .empty,
    properties: std.AutoHashMapUnmanaged(ObjectId, std.ArrayListUnmanaged(Property)) = .empty,
    key_definitions: std.StringHashMapUnmanaged(KeyDefinition) = .empty,
    provenance_records: std.AutoHashMapUnmanaged(ProvenanceId, Provenance) = .empty,
    views: std.AutoHashMapUnmanaged(ViewId, View) = .empty,

    pending_objects: std.ArrayListUnmanaged(ObjectCore) = .empty,
    pending_edges: std.ArrayListUnmanaged(EdgeRecord) = .empty,
    pending_properties: std.ArrayListUnmanaged(Property) = .empty,
    pending_keys: std.ArrayListUnmanaged(KeyDefinition) = .empty,
    pending_provenance: std.ArrayListUnmanaged(Provenance) = .empty,
    journal_file: ?std.fs.File = null,
    /// Usage counts live beside the journal, in `{journal path}.usage`. They are not
    /// journal frames: a use does not change the journal, and a pinned view does not
    /// observe it. In-memory stores keep the counts only until deinit.
    usage_file: ?std.fs.File = null,
    /// Object access counts live beside the journal, in `{journal path}.object-usage`.
    /// They are not journal frames. In-memory stores keep them only until deinit.
    object_usage_file: ?std.fs.File = null,
    needs_recovery: bool = false,

    provenance_policy: ProvenancePolicy = .legacy_compatible,
    auto_compaction: ?CompactionPolicy = null,
    last_auto_compaction: AutoCompactionOutcome = .disabled,
    /// Relation-specific index: (object, relation, direction) to the edge records in
    /// edge-id order, each with the epoch of its removal if it was unlinked.
    relation_index: RelationIndex = .empty,
    retired_relation_keys: std.ArrayListUnmanaged(RelationKey) = .empty,
    /// Normalized name to every object identifier that has had a version with that name.
    name_index: std.StringHashMapUnmanaged(std.ArrayListUnmanaged(ObjectId)) = .empty,
    prepared_names: std.ArrayListUnmanaged([]const u8) = .empty,
    /// Normalized label keys for each pending object, parallel to `pending_objects`.
    /// An empty slice is not allocated.
    prepared_label_names: std.ArrayListUnmanaged([]const []const u8) = .empty,

    next_goal: GoalId = 1,
    next_run: RunId = 1,
    next_conclusion: ConclusionId = 1,
    next_observation: ObservationId = 1,
    next_derived: DerivedQuantityId = 1,
    next_evidence: EvidenceId = 1,
    next_challenge: ChallengeId = 1,
    next_world_rule: WorldRuleId = 1,
    next_derived_label: DerivedLabelId = 1,
    observations: std.AutoHashMapUnmanaged(ObservationId, Observation) = .empty,
    derived_versions: std.AutoHashMapUnmanaged(DerivedQuantityId, std.ArrayListUnmanaged(DerivedQuantity)) = .empty,
    label_versions: std.AutoHashMapUnmanaged(DerivedLabelId, std.ArrayListUnmanaged(DerivedLabel)) = .empty,
    /// Registered factors from one unit to another within one dimension.
    unit_conversions: std.StringHashMapUnmanaged(UnitConversion) = .empty,
    goal_versions: std.AutoHashMapUnmanaged(GoalId, std.ArrayListUnmanaged(GoalRecord)) = .empty,
    run_versions: std.AutoHashMapUnmanaged(RunId, std.ArrayListUnmanaged(RunRecord)) = .empty,
    conclusion_versions: std.AutoHashMapUnmanaged(ConclusionId, std.ArrayListUnmanaged(ConclusionRecord)) = .empty,
    /// The reverse dependency index of Section 11.28: a dependency key such as "p:3:legs"
    /// to every conclusion whose dependency record lists it.
    dependents: std.StringHashMapUnmanaged(std.ArrayListUnmanaged(ConclusionId)) = .empty,
    pending_goals: std.ArrayListUnmanaged(GoalRecord) = .empty,
    pending_runs: std.ArrayListUnmanaged(RunRecord) = .empty,
    pending_conclusions: std.ArrayListUnmanaged(ConclusionRecord) = .empty,
    pending_observations: std.ArrayListUnmanaged(Observation) = .empty,
    pending_derived: std.ArrayListUnmanaged(DerivedQuantity) = .empty,
    pending_evidence: std.ArrayListUnmanaged(HypothesisEvidence) = .empty,
    /// Call order of conclusion and evidence frames in the open transaction, so replay
    /// sees a hypothesis before the evidence that names it and the evidence before the
    /// status version that depends on it.
    pending_conclusion_order: std.ArrayListUnmanaged(u32) = .empty,
    pending_evidence_order: std.ArrayListUnmanaged(u32) = .empty,
    pending_seq: u32 = 0,
    evidence_records: std.AutoHashMapUnmanaged(EvidenceId, HypothesisEvidence) = .empty,
    challenge_versions: std.AutoHashMapUnmanaged(ChallengeId, std.ArrayListUnmanaged(WallChallenge)) = .empty,
    world_rules: std.AutoHashMapUnmanaged(WorldRuleId, WorldRule) = .empty,
    pending_challenges: std.ArrayListUnmanaged(WallChallenge) = .empty,
    pending_challenge_order: std.ArrayListUnmanaged(u32) = .empty,
    pending_world_rules: std.ArrayListUnmanaged(WorldRule) = .empty,
    pending_labels: std.ArrayListUnmanaged(DerivedLabel) = .empty,
    pending_conversions: std.ArrayListUnmanaged(UnitConversion) = .empty,
    prepared_conversion_keys: std.ArrayListUnmanaged([]const u8) = .empty,
    /// Conclusions the pending transaction marks stale, in identifier order.
    pending_stale: std.ArrayListUnmanaged(ConclusionId) = .empty,
    prepared_dependency_keys: std.ArrayListUnmanaged([]const u8) = .empty,
    /// Usage statistics. A durable store rewrites them to the sidecar on each use and
    /// loads them after replay. They are not part of the journal (see ConclusionUsage).
    conclusion_usage: std.AutoHashMapUnmanaged(ConclusionId, ConclusionUsage) = .empty,
    object_usage: std.AutoHashMapUnmanaged(ObjectId, ObjectUsage) = .empty,
    pub fn init(parent_allocator: std.mem.Allocator) !KernelStore {
        return initWithOptions(parent_allocator, .{});
    }

    pub fn initWithOptions(parent_allocator: std.mem.Allocator, options: StoreOptions) !KernelStore {
        if (options.auto_compaction) |policy| try validateCompactionPolicy(policy);
        return .{
            .allocator = parent_allocator,
            .arena = std.heap.ArenaAllocator.init(parent_allocator),
            .provenance_policy = options.provenance_policy,
            .auto_compaction = options.auto_compaction,
        };
    }

    pub fn openDurable(parent_allocator: std.mem.Allocator, dir: std.fs.Dir, path: []const u8) !KernelStore {
        return openDurableWithOptions(parent_allocator, dir, path, .{});
    }

    /// Opens a file-backed store. Under the `required` provenance policy, replay fails
    /// with error.ProvenanceRequired at the first committed record without provenance
    /// and leaves the journal unchanged; legacy journals are not migrated.
    pub fn openDurableWithOptions(
        parent_allocator: std.mem.Allocator,
        dir: std.fs.Dir,
        path: []const u8,
        options: StoreOptions,
    ) !KernelStore {
        var store = try initWithOptions(parent_allocator, options);
        errdefer store.deinit();
        const file = try dir.createFile(path, .{ .read = true, .truncate = false });
        store.journal_file = file;
        try file.lock(.exclusive);
        try store.replayJournal();
        const usage_name = try std.fmt.allocPrint(parent_allocator, "{s}.usage", .{path});
        defer parent_allocator.free(usage_name);
        store.usage_file = try dir.createFile(usage_name, .{ .read = true, .truncate = false });
        try store.loadUsage();
        const object_usage_name = try std.fmt.allocPrint(parent_allocator, "{s}.object-usage", .{path});
        defer parent_allocator.free(object_usage_name);
        store.object_usage_file = try dir.createFile(object_usage_name, .{ .read = true, .truncate = false });
        try store.loadObjectUsage();
        return store;
    }

    /// Enables (or, with null, disables) the compaction step that follows each commit.
    pub fn setAutoCompaction(self: *KernelStore, policy: ?CompactionPolicy) !void {
        if (policy) |value| try validateCompactionPolicy(value);
        self.auto_compaction = policy;
        if (policy == null) self.last_auto_compaction = .disabled;
    }

    pub fn deinit(self: *KernelStore) void {
        var it = self.object_versions.iterator();
        while (it.next()) |entry| entry.value_ptr.deinit(self.allocator);
        self.object_versions.deinit(self.allocator);
        deinitIndex(self.allocator, &self.outgoing_index);
        deinitIndex(self.allocator, &self.incoming_index);
        for (self.segments.items) |segment| freeSegment(self.allocator, segment);
        self.segments.deinit(self.allocator);
        self.edge_directory.deinit(self.allocator);

        var pit = self.properties.iterator();
        while (pit.next()) |entry| entry.value_ptr.deinit(self.allocator);
        self.properties.deinit(self.allocator);
        self.key_definitions.deinit(self.allocator);
        self.provenance_records.deinit(self.allocator);

        self.views.deinit(self.allocator);
        self.pending_objects.deinit(self.allocator);
        self.pending_edges.deinit(self.allocator);
        self.pending_properties.deinit(self.allocator);
        self.pending_keys.deinit(self.allocator);
        self.pending_provenance.deinit(self.allocator);
        var relations = self.relation_index.valueIterator();
        while (relations.next()) |entries| entries.deinit(self.allocator);
        self.relation_index.deinit(self.allocator);
        self.retired_relation_keys.deinit(self.allocator);
        var names = self.name_index.valueIterator();
        while (names.next()) |ids| ids.deinit(self.allocator);
        self.name_index.deinit(self.allocator);
        self.prepared_names.deinit(self.allocator);
        self.clearPreparedLabelNames();
        self.prepared_label_names.deinit(self.allocator);
        deinitVersions(GoalRecord, self.allocator, &self.goal_versions);
        deinitVersions(RunRecord, self.allocator, &self.run_versions);
        deinitVersions(ConclusionRecord, self.allocator, &self.conclusion_versions);
        var dependents = self.dependents.valueIterator();
        while (dependents.next()) |ids| ids.deinit(self.allocator);
        self.dependents.deinit(self.allocator);
        self.pending_goals.deinit(self.allocator);
        self.pending_runs.deinit(self.allocator);
        self.pending_conclusions.deinit(self.allocator);
        self.pending_observations.deinit(self.allocator);
        self.pending_derived.deinit(self.allocator);
        self.pending_evidence.deinit(self.allocator);
        self.pending_conclusion_order.deinit(self.allocator);
        self.pending_evidence_order.deinit(self.allocator);
        self.evidence_records.deinit(self.allocator);
        deinitVersions(WallChallenge, self.allocator, &self.challenge_versions);
        self.world_rules.deinit(self.allocator);
        self.pending_challenges.deinit(self.allocator);
        self.pending_challenge_order.deinit(self.allocator);
        self.pending_world_rules.deinit(self.allocator);
        self.pending_conversions.deinit(self.allocator);
        self.prepared_conversion_keys.deinit(self.allocator);
        self.observations.deinit(self.allocator);
        deinitVersions(DerivedQuantity, self.allocator, &self.derived_versions);
        deinitVersions(DerivedLabel, self.allocator, &self.label_versions);
        self.pending_labels.deinit(self.allocator);
        self.unit_conversions.deinit(self.allocator);
        self.pending_stale.deinit(self.allocator);
        self.prepared_dependency_keys.deinit(self.allocator);
        self.conclusion_usage.deinit(self.allocator);
        self.object_usage.deinit(self.allocator);
        if (self.usage_file) |file| file.close();
        if (self.object_usage_file) |file| file.close();
        if (self.journal_file) |file| file.close();
        self.arena.deinit();
    }

    fn deinitVersions(
        comptime T: type,
        allocator: std.mem.Allocator,
        map: *std.AutoHashMapUnmanaged(u64, std.ArrayListUnmanaged(T)),
    ) void {
        var it = map.valueIterator();
        while (it.next()) |versions| versions.deinit(allocator);
        map.deinit(allocator);
    }

    fn clearPending(self: *KernelStore) void {
        self.pending_objects.clearRetainingCapacity();
        self.pending_edges.clearRetainingCapacity();
        self.pending_properties.clearRetainingCapacity();
        self.pending_keys.clearRetainingCapacity();
        self.pending_provenance.clearRetainingCapacity();
        self.prepared_names.clearRetainingCapacity();
        self.clearPreparedLabelNames();
        self.pending_goals.clearRetainingCapacity();
        self.pending_runs.clearRetainingCapacity();
        self.pending_conclusions.clearRetainingCapacity();
        self.pending_observations.clearRetainingCapacity();
        self.pending_derived.clearRetainingCapacity();
        self.pending_evidence.clearRetainingCapacity();
        self.pending_conclusion_order.clearRetainingCapacity();
        self.pending_evidence_order.clearRetainingCapacity();
        self.pending_challenges.clearRetainingCapacity();
        self.pending_challenge_order.clearRetainingCapacity();
        self.pending_world_rules.clearRetainingCapacity();
        self.pending_labels.clearRetainingCapacity();
        self.pending_seq = 0;
        self.pending_conversions.clearRetainingCapacity();
        self.prepared_conversion_keys.clearRetainingCapacity();
        self.pending_stale.clearRetainingCapacity();
        self.prepared_dependency_keys.clearRetainingCapacity();
        self.active_transaction = null;
        self.id_watermark = null;
    }

    fn dupe(self: *KernelStore, text: []const u8) ![]const u8 {
        return self.arena.allocator().dupe(u8, text);
    }

    pub fn begin(self: *KernelStore) !Transaction {
        if (self.needs_recovery) return error.RecoveryRequired;
        if (self.active_transaction != null) return error.TransactionInProgress;
        const tx: Transaction = .{ .id = self.next_transaction };
        self.next_transaction = try std.math.add(u64, self.next_transaction, 1);
        self.active_transaction = tx.id;
        self.id_watermark = .{
            .transaction = tx.id,
            .object = self.next_object,
            .edge = self.next_edge,
            .provenance = self.next_provenance,
            .goal = self.next_goal,
            .conclusion = self.next_conclusion,
            .observation = self.next_observation,
            .derived = self.next_derived,
            .evidence = self.next_evidence,
            .challenge = self.next_challenge,
            .world_rule = self.next_world_rule,
            .derived_label = self.next_derived_label,
        };
        return tx;
    }

    fn checkTransaction(self: *KernelStore, tx: Transaction) !void {
        if (self.needs_recovery) return error.RecoveryRequired;
        if (!tx.active or self.active_transaction == null or self.active_transaction.? != tx.id)
            return error.InactiveTransaction;
    }

    fn checkConfidence(value: f32) !void {
        if (!std.math.isFinite(value) or value < 0 or value > 1)
            return error.InvalidConfidence;
    }

    pub fn putObject(
        self: *KernelStore,
        tx: Transaction,
        id: ObjectId,
        name: []const u8,
        description: []const u8,
        confidence: f32,
    ) !ObjectId {
        return self.stageObject(tx, id, name, description, confidence, .{});
    }

    pub fn putObjectWithProvenance(
        self: *KernelStore,
        tx: Transaction,
        id: ObjectId,
        name: []const u8,
        description: []const u8,
        confidence: f32,
        provenance: ProvenanceId,
    ) !ObjectId {
        return self.stageObject(tx, id, name, description, confidence, .{ .provenance = provenance });
    }

    pub fn putObjectWithOptions(
        self: *KernelStore,
        tx: Transaction,
        id: ObjectId,
        name: []const u8,
        description: []const u8,
        confidence: f32,
        options: ObjectOptions,
    ) !ObjectId {
        return self.stageObject(tx, id, name, description, confidence, options);
    }

    fn stageObject(
        self: *KernelStore,
        tx: Transaction,
        id: ObjectId,
        name: []const u8,
        description: []const u8,
        confidence: f32,
        options: ObjectOptions,
    ) !ObjectId {
        try self.checkTransaction(tx);
        if (options.status == .merged) return error.RedirectRequired;
        const actual_id = if (id == 0) self.next_object else id;
        // Reactivation of a merged object is unmergeObject, which also restores the
        // edges and withdraws the copied properties. A plain object write must not
        // become a partial unmerge, even when the fields match the pre-merge version.
        if (self.objectForWrite(actual_id)) |prior| {
            if (prior.status == .merged) return error.ObjectMerged;
        }
        const kept_labels = if (self.objectForWrite(actual_id)) |prior| prior.labels else &.{};
        var record: ObjectCore = .{
            .id = actual_id,
            .name = name,
            .description = description,
            .status = options.status,
            .confidence = confidence,
            .world_id = options.world_id,
            .fictional = options.fictional,
            .creation_epoch = 0,
            .provenance = options.provenance,
            .labels = options.labels orelse kept_labels,
        };
        try self.validateObjectRecord(record);
        if (actual_id >= self.next_object) self.next_object = try std.math.add(u64, actual_id, 1);
        record.name = try self.dupe(name);
        record.description = try self.dupe(description);
        record.labels = try self.dupeLabels(record.labels);
        try self.pending_objects.append(self.allocator, record);
        return actual_id;
    }

    /// Records the object's labels as another version. The primary name stays.
    /// A label is another way to refer to the same object (Section 11.2).
    pub fn putLabels(
        self: *KernelStore,
        tx: Transaction,
        id: ObjectId,
        labels: []const ObjectLabel,
    ) !void {
        try self.checkTransaction(tx);
        var record = self.objectForWrite(id) orelse return error.ObjectNotFound;
        if (record.status == .merged) return error.ObjectMerged;
        record.labels = labels;
        record.creation_epoch = 0;
        try self.validateObjectRecord(record);
        record.labels = try self.dupeLabels(labels);
        try self.pending_objects.append(self.allocator, record);
    }

    fn dupeLabels(self: *KernelStore, labels: []const ObjectLabel) ![]const ObjectLabel {
        if (labels.len == 0) return &.{};
        const copy = try self.arena.allocator().alloc(ObjectLabel, labels.len);
        for (labels, 0..) |label, index| {
            copy[index] = .{
                .language = try self.dupe(label.language),
                .text = try self.dupe(label.text),
            };
        }
        return copy;
    }

    fn validateLabels(labels: []const ObjectLabel) !void {
        for (labels, 0..) |label, index| {
            if (!hasText(label.language) or !hasText(label.text)) return error.InvalidObjectLabel;
            for (labels[0..index]) |earlier| {
                if (std.mem.eql(u8, earlier.language, label.language) and std.mem.eql(u8, earlier.text, label.text))
                    return error.InvalidObjectLabel;
            }
        }
    }

    fn sameLabels(left: []const ObjectLabel, right: []const ObjectLabel) bool {
        if (left.len != right.len) return false;
        for (left, right) |a, b| {
            if (!std.mem.eql(u8, a.language, b.language) or !std.mem.eql(u8, a.text, b.text)) return false;
        }
        return true;
    }

    fn objectForWrite(self: *const KernelStore, id: ObjectId) ?ObjectCore {
        var i = self.pending_objects.items.len;
        while (i > 0) {
            i -= 1;
            if (self.pending_objects.items[i].id == id) return self.pending_objects.items[i];
        }
        const versions = self.object_versions.get(id) orelse return null;
        if (versions.items.len == 0) return null;
        return versions.items[versions.items.len - 1];
    }

    fn validateObjectRecord(self: *const KernelStore, record: ObjectCore) !void {
        try checkConfidence(record.confidence);
        try validateLabels(record.labels);
        // Invented content lives in a world overlay; the base graph holds none (Section 11.22).
        if (record.fictional and record.world_id == 0) return error.FictionalOutsideWorld;
        if (self.provenance_policy == .required and record.provenance == null) return error.ProvenanceRequired;
        const previous = self.objectForWrite(record.id);
        if (previous) |prior| {
            if (prior.status == .merged) {
                // Replay and unmerge append one active version that matches the last
                // active version. stageObject rejects this path so a caller cannot
                // reactivate an object without restoring what the merge moved.
                try self.validateReactivation(record);
                return;
            }
        }
        if (record.provenance) |provenance| {
            try self.validateProvenanceReference(provenance);
        } else if (previous) |prior| {
            if (prior.provenance != null) return error.MissingProvenance;
        }
        if (record.status != .merged) {
            if (record.redirect_to != null) return error.InvalidMergeRedirect;
            return;
        }
        // I4: a merged object references exactly one existing, active survivor.
        if (previous == null) return error.ObjectNotFound;
        const survivor_id = record.redirect_to orelse return error.RedirectRequired;
        if (survivor_id == record.id) return error.InvalidMergeRedirect;
        const survivor = self.objectForWrite(survivor_id) orelse return error.ObjectNotFound;
        if (survivor.status != .active) return error.InvalidMergeRedirect;
        if (survivor.world_id != record.world_id or survivor.fictional != record.fictional)
            return error.WorldMismatch;
    }

    /// The newest active version of an object, skipping a merged version staged on top.
    fn lastActiveVersion(self: *const KernelStore, id: ObjectId) ?ObjectCore {
        var i = self.pending_objects.items.len;
        while (i > 0) {
            i -= 1;
            if (self.pending_objects.items[i].id == id and self.pending_objects.items[i].status == .active)
                return self.pending_objects.items[i];
        }
        const versions = self.object_versions.get(id) orelse return null;
        i = versions.items.len;
        while (i > 0) {
            i -= 1;
            if (versions.items[i].status == .active) return versions.items[i];
        }
        return null;
    }

    /// A merged object becomes active again only as the same object it was: the name,
    /// description, confidence, world, and provenance of its last active version.
    fn validateReactivation(self: *const KernelStore, record: ObjectCore) !void {
        if (record.status != .active or record.redirect_to != null) return error.ObjectMerged;
        const restored = self.lastActiveVersion(record.id) orelse return error.ObjectMerged;
        if (!std.mem.eql(u8, record.name, restored.name) or
            !std.mem.eql(u8, record.description, restored.description) or
            record.confidence != restored.confidence or record.world_id != restored.world_id or
            record.fictional != restored.fictional or record.provenance != restored.provenance or
            !sameLabels(record.labels, restored.labels))
            return error.ObjectMerged;
        if (record.provenance) |provenance| try self.validateProvenanceReference(provenance);
    }

    fn committedObject(self: *const KernelStore, id: ObjectId) ?ObjectCore {
        const versions = self.object_versions.get(id) orelse return null;
        if (versions.items.len == 0) return null;
        return versions.items[versions.items.len - 1];
    }

    /// Rejects a write onto an object that is already merged in committed state, unless
    /// this transaction has staged an active version over it. Replay applies object
    /// frames before edges and properties. A reactivation is therefore pending and
    /// writable while its committed version is still merged. A merge frame is also
    /// pending before the edges that were staged earlier in that same transaction;
    /// those edges stay valid until commit. Live writes after a staged merge are
    /// rejected by checkWritable, which sees the pending merged version.
    fn checkNotCommittedMerged(self: *const KernelStore, id: ObjectId) !void {
        var index = self.pending_objects.items.len;
        while (index > 0) {
            index -= 1;
            if (self.pending_objects.items[index].id != id) continue;
            if (self.pending_objects.items[index].status != .merged) return;
            break;
        }
        if (self.committedObject(id)) |record| {
            if (record.status == .merged) return error.ObjectMerged;
        }
    }

    fn checkWritable(self: *const KernelStore, id: ObjectId) !void {
        if (self.objectForWrite(id)) |record| {
            if (record.status == .merged) return error.ObjectMerged;
        }
    }

    /// A copied property is allowed while its origin redirects into the holder. A
    /// withdrawal is also allowed in the transaction that reactivates that origin:
    /// replay writes the active object frame before the property frame, so the pending
    /// version no longer redirects, and the committed version still does.
    fn copyOriginAllowed(self: *const KernelStore, property: Property) bool {
        const origin = property.merged_from orelse return false;
        if (self.redirectsInto(origin, property.source, true)) return true;
        if (!property.withdrawn) return false;
        const committed = self.committedObject(origin) orelse return false;
        if (committed.status != .merged or committed.redirect_to != property.source) return false;
        const current = self.objectForWrite(origin) orelse return false;
        return current.status == .active and current.redirect_to == null;
    }

    /// True when `from` was merged, directly or through a chain of merges, into `into`.
    /// Merges are terminal and their targets must be active, so chains are acyclic.
    fn redirectsInto(self: *const KernelStore, from: ObjectId, into: ObjectId, include_pending: bool) bool {
        var current = from;
        var hops: usize = 0;
        const limit = self.object_versions.count() + self.pending_objects.items.len;
        while (hops <= limit) : (hops += 1) {
            const record = (if (include_pending) self.objectForWrite(current) else self.committedObject(current)) orelse
                return false;
            const next = record.redirect_to orelse return false;
            if (next == into) return true;
            current = next;
        }
        return false;
    }

    pub fn setProperty(
        self: *KernelStore,
        tx: Transaction,
        object_id: ObjectId,
        key: []const u8,
        value: []const u8,
        confidence: f32,
    ) !void {
        try self.stageNewProperty(tx, .{
            .key = key,
            .value = value,
            .confidence = confidence,
            .source = object_id,
        });
    }

    pub fn setPropertyException(
        self: *KernelStore,
        tx: Transaction,
        object_id: ObjectId,
        key: []const u8,
        value: []const u8,
        confidence: f32,
    ) !void {
        try self.stageNewProperty(tx, .{
            .key = key,
            .value = value,
            .confidence = confidence,
            .source = object_id,
            .exception = true,
        });
    }

    pub fn registerKey(self: *KernelStore, tx: Transaction, definition: KeyDefinition) !void {
        try self.checkTransaction(tx);
        try validateKeyDefinition(definition);
        if (self.keyForWrite(definition.key) != null) return error.KeyAlreadyRegistered;
        var it = self.properties.valueIterator();
        while (it.next()) |properties| {
            for (properties.items) |property| {
                if (std.mem.eql(u8, property.key, definition.key)) return error.PropertyKeyInUse;
            }
        }
        for (self.pending_properties.items) |property| {
            if (std.mem.eql(u8, property.key, definition.key)) return error.PropertyKeyInUse;
        }
        var copy = definition;
        copy.creation_epoch = 0;
        copy.key = try self.dupe(definition.key);
        if (definition.dimension) |dimension| copy.dimension = try self.dupe(dimension);
        if (definition.unit) |unit| copy.unit = try self.dupe(unit);
        const values = try self.arena.allocator().alloc([]const u8, definition.allowed_values.len);
        for (definition.allowed_values, values) |value, *target| target.* = try self.dupe(value);
        copy.allowed_values = values;
        try self.pending_keys.append(self.allocator, copy);
    }

    fn hasText(value: []const u8) bool {
        return std.mem.trim(u8, value, " \t\r\n").len != 0;
    }

    fn validateKeyDefinition(definition: KeyDefinition) !void {
        if (!hasText(definition.key)) return error.InvalidKeyDefinition;
        if (definition.value_type == .quantity) {
            const dimension = definition.dimension orelse return error.InvalidKeyDefinition;
            const unit = definition.unit orelse return error.InvalidKeyDefinition;
            if (!hasText(dimension) or !hasText(unit)) return error.InvalidKeyDefinition;
        } else if (definition.dimension != null or definition.unit != null) {
            return error.InvalidKeyDefinition;
        }
        if (definition.value_type == .enumeration) {
            if (definition.allowed_values.len == 0) return error.InvalidKeyDefinition;
            for (definition.allowed_values, 0..) |value, i| {
                if (!hasText(value)) return error.InvalidKeyDefinition;
                for (definition.allowed_values[0..i]) |other| {
                    if (std.mem.eql(u8, value, other)) return error.InvalidKeyDefinition;
                }
            }
        } else if (definition.allowed_values.len != 0) {
            return error.InvalidKeyDefinition;
        }
    }

    fn keyForWrite(self: *const KernelStore, key: []const u8) ?KeyDefinition {
        for (self.pending_keys.items) |definition| {
            if (std.mem.eql(u8, definition.key, key)) return definition;
        }
        return self.key_definitions.get(key);
    }

    /// The definition a write in this transaction is checked against: the one staged in
    /// the transaction or the committed one. A key's definition never changes once it
    /// is registered.
    pub fn keyDefinitionForWrite(self: *KernelStore, tx: Transaction, key: []const u8) !?KeyDefinition {
        try self.checkTransaction(tx);
        return self.keyForWrite(key);
    }

    pub fn registerProvenance(self: *KernelStore, tx: Transaction, source: []const u8, detail: []const u8) !ProvenanceId {
        try self.checkTransaction(tx);
        if (!hasText(source)) return error.InvalidProvenance;
        const id = self.next_provenance;
        const next = try std.math.add(u64, id, 1);
        try self.pending_provenance.append(self.allocator, .{
            .id = id,
            .source = try self.dupe(source),
            .detail = try self.dupe(detail),
        });
        self.next_provenance = next;
        return id;
    }

    /// Withdraws the provenance record registered last in this transaction, so a caller
    /// whose write was refused leaves no record that nothing refers to. Only the newest
    /// record can be withdrawn, which keeps identifiers dense, and only while no staged
    /// object, edge, property, conclusion, observation, or derived quantity refers to it.
    pub fn discardProvenance(self: *KernelStore, tx: Transaction, id: ProvenanceId) !void {
        try self.checkTransaction(tx);
        const records = self.pending_provenance.items;
        if (records.len == 0 or records[records.len - 1].id != id or self.next_provenance != id +| 1)
            return error.ProvenanceNotDiscardable;
        const used = blk: {
            for (self.pending_objects.items) |record| if (record.provenance == id) break :blk true;
            for (self.pending_edges.items) |record| if (record.provenance == id) break :blk true;
            for (self.pending_properties.items) |record| if (record.provenance == id) break :blk true;
            for (self.pending_conclusions.items) |record| if (record.provenance == id) break :blk true;
            for (self.pending_observations.items) |record| if (record.provenance == id) break :blk true;
            for (self.pending_derived.items) |record| if (record.provenance == id) break :blk true;
            break :blk false;
        };
        if (used) return error.ProvenanceInUse;
        self.pending_provenance.items.len -= 1;
        self.next_provenance = id;
    }

    fn provenanceForWrite(self: *const KernelStore, id: ProvenanceId) ?Provenance {
        for (self.pending_provenance.items) |record| {
            if (record.id == id) return record;
        }
        return self.provenance_records.get(id);
    }

    fn validateProvenanceReference(self: *const KernelStore, id: ProvenanceId) !void {
        if (self.provenanceForWrite(id) == null) return error.ProvenanceNotFound;
    }

    pub fn setRegisteredProperty(
        self: *KernelStore,
        tx: Transaction,
        object_id: ObjectId,
        key: []const u8,
        value: []const u8,
        confidence: f32,
        metadata: PropertyMetadata,
    ) !void {
        try self.stageNewProperty(tx, .{
            .key = key,
            .value = value,
            .confidence = confidence,
            .source = object_id,
            .registered_key = true,
            .provenance = metadata.provenance,
            .exception = metadata.exception_reason != null,
            .exception_reason = metadata.exception_reason,
        });
    }

    fn parseNumber(value: []const u8) !f64 {
        const number = std.fmt.parseFloat(f64, value) catch return error.InvalidPropertyValue;
        if (!std.math.isFinite(number)) return error.InvalidPropertyValue;
        return number;
    }

    fn validateProperty(self: *KernelStore, property: Property) !void {
        try checkConfidence(property.confidence);
        if (self.provenance_policy == .required and (!property.registered_key or property.provenance == null))
            return error.ProvenanceRequired;
        try self.checkNotCommittedMerged(property.source);
        if (property.withdrawn and property.merged_from == null) return error.InvalidMergeRedirect;
        if (property.merged_from != null and !self.copyOriginAllowed(property)) return error.InvalidMergeRedirect;
        if (!property.registered_key) {
            if (self.keyForWrite(property.key) != null or property.provenance != null or property.exception_reason != null)
                return error.PropertyMetadataRequired;
            return;
        }
        const definition = self.keyForWrite(property.key) orelse return error.UnregisteredPropertyKey;
        const provenance = property.provenance orelse return error.MissingProvenance;
        try self.validateProvenanceReference(provenance);
        if (self.objectForWrite(property.source) == null) return error.ObjectNotFound;
        if (property.exception) {
            const reason = property.exception_reason orelse return error.MissingExceptionReason;
            if (!hasText(reason)) return error.MissingExceptionReason;
        } else if (property.exception_reason != null) {
            return error.UnexpectedExceptionReason;
        }
        switch (definition.value_type) {
            .text => {},
            .number, .quantity => _ = try parseNumber(property.value),
            .boolean => if (!std.mem.eql(u8, property.value, "true") and !std.mem.eql(u8, property.value, "false"))
                return error.InvalidPropertyValue,
            .enumeration => {
                for (definition.allowed_values) |value| {
                    if (std.mem.eql(u8, value, property.value)) return;
                }
                return error.InvalidPropertyValue;
            },
        }
    }

    fn copyProperty(self: *KernelStore, property: Property) !Property {
        var copy = property;
        copy.key = try self.dupe(property.key);
        copy.value = if (property.registered_key)
            try storedValue(self.arena.allocator(), self.keyForWrite(property.key).?.value_type, property.value)
        else
            try self.dupe(property.value);
        if (property.exception_reason) |reason| copy.exception_reason = try self.dupe(reason);
        return copy;
    }

    fn stageProperty(self: *KernelStore, tx: Transaction, property: Property) !void {
        try self.checkTransaction(tx);
        try self.validateProperty(property);
        try self.pending_properties.append(self.allocator, try self.copyProperty(property));
    }

    fn stageNewProperty(self: *KernelStore, tx: Transaction, property: Property) !void {
        try self.checkTransaction(tx);
        try self.checkWritable(property.source);
        try self.stageProperty(tx, property);
    }

    pub fn commit(self: *KernelStore, tx: Transaction) !Epoch {
        try self.checkTransaction(tx);
        const epoch = try std.math.add(u64, self.epoch, 1);
        try self.checkMergesDetached();
        try self.checkConclusionsAtCommit();
        try self.reviseDerivedQuantities(tx);
        try self.reviseDerivedLabels(tx);
        try self.prepareCommit();
        if (self.journal_file) |file| {
            const bytes = try self.encodeTransaction(tx.id, epoch);
            defer self.allocator.free(bytes);
            file.writeAll(bytes) catch |err| {
                self.needs_recovery = true;
                return err;
            };
            file.sync() catch |err| {
                self.needs_recovery = true;
                return err;
            };
        }
        self.applyCommit(epoch);
        if (self.auto_compaction) |policy| {
            self.last_auto_compaction = if (self.compactStep(policy)) |report|
                (if (report) |value| .{ .compacted = value } else .not_needed)
            else |err|
                .{ .failed = err };
        }
        return epoch;
    }

    fn applyCommit(self: *KernelStore, epoch: Epoch) void {
        for (self.pending_keys.items) |*definition| {
            definition.creation_epoch = epoch;
            self.key_definitions.putAssumeCapacityNoClobber(definition.key, definition.*);
        }
        for (self.pending_provenance.items) |*record| {
            record.creation_epoch = epoch;
            self.provenance_records.putAssumeCapacityNoClobber(record.id, record.*);
        }
        for (self.pending_conversions.items, self.prepared_conversion_keys.items) |*record, key| {
            record.creation_epoch = epoch;
            self.unit_conversions.putAssumeCapacityNoClobber(key, record.*);
        }
        for (self.pending_observations.items) |*record| {
            record.creation_epoch = epoch;
            self.observations.putAssumeCapacityNoClobber(record.id, record.*);
        }
        for (self.pending_derived.items) |*record| {
            record.creation_epoch = epoch;
            self.derived_versions.getPtr(record.id).?.appendAssumeCapacity(record.*);
        }
        for (self.pending_evidence.items) |*record| {
            record.creation_epoch = epoch;
            self.evidence_records.putAssumeCapacityNoClobber(record.id, record.*);
        }
        for (self.pending_challenges.items) |*record| {
            record.creation_epoch = epoch;
            self.challenge_versions.getPtr(record.id).?.appendAssumeCapacity(record.*);
        }
        for (self.pending_world_rules.items) |*record| {
            record.creation_epoch = epoch;
            self.world_rules.putAssumeCapacityNoClobber(record.id, record.*);
        }
        for (self.pending_labels.items) |*record| {
            record.creation_epoch = epoch;
            self.label_versions.getPtr(record.id).?.appendAssumeCapacity(record.*);
        }
        for (self.pending_objects.items, 0..) |*record, position| {
            record.creation_epoch = epoch;
            self.object_versions.getPtr(record.id).?.appendAssumeCapacity(record.*);
            self.appendNameIndex(self.prepared_names.items[position], record.id);
            for (self.prepared_label_names.items[position]) |key| self.appendNameIndex(key, record.id);
        }
        var removed_edges = false;
        for (self.pending_edges.items) |*record| {
            record.creation_epoch = epoch;
            latestVersion(&self.outgoing_index, record.source).?.delta.appendAssumeCapacity(record.*);
            latestVersion(&self.incoming_index, record.target).?.delta.appendAssumeCapacity(record.*);
            if (record.tombstone) {
                self.edge_directory.getPtr(record.target_edge_id.?).?.hidden = true;
                self.markRelationRemoved(record.*, epoch);
                removed_edges = true;
            } else {
                self.edge_directory.putAssumeCapacityNoClobber(record.id, .{ .record = record.* });
                for ([_]Direction{ .outgoing, .incoming }) |direction|
                    self.relation_index.getPtr(relationKey(record.*, direction)).?.appendAssumeCapacity(.{ .record = record.* });
            }
        }
        for (self.pending_properties.items) |*record| {
            record.creation_epoch = epoch;
            self.properties.getPtr(record.source).?.appendAssumeCapacity(record.*);
        }
        self.applyConclusions(epoch);
        self.epoch = epoch;
        self.clearPending();
        if (removed_edges) self.reclaimRelationIndex();
    }

    fn applyConclusions(self: *KernelStore, epoch: Epoch) void {
        for (self.pending_goals.items) |*record| {
            record.creation_epoch = epoch;
            self.goal_versions.getPtr(record.id).?.appendAssumeCapacity(record.*);
        }
        for (self.pending_runs.items) |*record| {
            record.creation_epoch = epoch;
            self.run_versions.getPtr(record.id).?.appendAssumeCapacity(record.*);
        }
        var key_position: usize = 0;
        for (self.pending_conclusions.items) |*record| {
            record.creation_epoch = epoch;
            self.conclusion_versions.getPtr(record.id).?.appendAssumeCapacity(record.*);
            if (record.version != 1) continue;
            for (record.dependencies) |_| {
                self.dependents.getPtr(self.prepared_dependency_keys.items[key_position]).?.appendAssumeCapacity(record.id);
                key_position += 1;
            }
        }
        // A version written by this transaction is marked in place; an older one gets a
        // new version that differs only in the stale flag, so pinned views keep the old.
        for (self.pending_stale.items) |id| {
            const versions = self.conclusion_versions.getPtr(id).?;
            const latest = &versions.items[versions.items.len - 1];
            if (latest.creation_epoch == epoch) {
                latest.stale = true;
            } else {
                var marked = latest.*;
                marked.version += 1;
                marked.stale = true;
                marked.creation_epoch = epoch;
                versions.appendAssumeCapacity(marked);
            }
        }
    }

    fn markRelationRemoved(self: *KernelStore, tombstone: EdgeRecord, epoch: Epoch) void {
        const target = tombstone.target_edge_id.?;
        for ([_]Direction{ .outgoing, .incoming }) |direction| {
            const key = relationKey(tombstone, direction);
            const entries = self.relation_index.getPtr(key).?;
            const position = findRelationEntry(entries.items, target).?;
            entries.items[position].removed_epoch = epoch;
            self.retired_relation_keys.appendAssumeCapacity(key);
        }
    }

    /// Drops removed relation-index entries that no open view can still read, the
    /// index counterpart of reclaiming retired row versions.
    fn reclaimRelationIndex(self: *KernelStore) void {
        var kept_keys: usize = 0;
        keys: for (self.retired_relation_keys.items) |key| {
            const entries = self.relation_index.getPtr(key) orelse continue;
            var kept: usize = 0;
            var still_retired = false;
            for (entries.items) |entry| {
                if (entry.removed_epoch) |removed| {
                    if (!self.viewPinsRange(entry.record.creation_epoch, removed)) continue;
                    still_retired = true;
                }
                entries.items[kept] = entry;
                kept += 1;
            }
            entries.shrinkRetainingCapacity(kept);
            if (!still_retired) continue;
            for (self.retired_relation_keys.items[0..kept_keys]) |existing| {
                if (std.meta.eql(existing, key)) continue :keys;
            }
            self.retired_relation_keys.items[kept_keys] = key;
            kept_keys += 1;
        }
        self.retired_relation_keys.shrinkRetainingCapacity(kept_keys);
    }

    pub fn relationIndexStats(self: *KernelStore) RelationIndexStats {
        var stats: RelationIndexStats = .{ .keys = 0, .entries = 0, .retired_entries = 0 };
        var it = self.relation_index.valueIterator();
        while (it.next()) |entries| {
            if (entries.items.len == 0) continue;
            stats.keys += 1;
            stats.entries += entries.items.len;
            for (entries.items) |entry| {
                if (entry.removed_epoch != null) stats.retired_entries += 1;
            }
        }
        return stats;
    }

    /// Discards the transaction and returns the object, edge, provenance, goal,
    /// conclusion, observation, derived-quantity, hypothesis-evidence, wall-challenge,
    /// world-rule, derived-label, and transaction identifiers it reserved. A run identifier issued by
    /// startRun stays issued.
    pub fn rollback(self: *KernelStore, tx: Transaction) !void {
        try self.checkTransaction(tx);
        if (self.id_watermark) |mark| {
            self.next_transaction = mark.transaction;
            self.next_object = mark.object;
            self.next_edge = mark.edge;
            self.next_provenance = mark.provenance;
            self.next_goal = mark.goal;
            self.next_conclusion = mark.conclusion;
            self.next_observation = mark.observation;
            self.next_derived = mark.derived;
            self.next_evidence = mark.evidence;
            self.next_challenge = mark.challenge;
            self.next_world_rule = mark.world_rule;
            self.next_derived_label = mark.derived_label;
        }
        self.clearPending();
    }

    /// I4 and I1 at commit: an object merged in this transaction keeps no live edge in
    /// either index, so every edge read at or after the merge epoch names live objects.
    fn checkMergesDetached(self: *KernelStore) !void {
        for (self.pending_objects.items) |record| {
            if (record.status != .merged) continue;
            for ([_]Direction{ .outgoing, .incoming }) |direction| {
                var exhausted: ?BudgetKind = null;
                var edges = try self.collectEdges(self.epoch, record.id, direction, true, null, false, &exhausted, 0);
                defer edges.deinit(self.allocator);
                if (edges.items.len != 0) return error.MergeEdgesRemain;
            }
        }
    }

    fn prepareCommit(self: *KernelStore) !void {
        try self.key_definitions.ensureUnusedCapacity(self.allocator, @intCast(self.pending_keys.items.len));
        try self.provenance_records.ensureUnusedCapacity(self.allocator, @intCast(self.pending_provenance.items.len));
        var data_edges: usize = 0;
        for (self.pending_edges.items) |record| {
            if (!record.tombstone) data_edges += 1;
            try self.prepareDelta(&self.outgoing_index, record.source, .outgoing);
            try self.prepareDelta(&self.incoming_index, record.target, .incoming);
        }
        try self.edge_directory.ensureUnusedCapacity(self.allocator, @intCast(data_edges));
        for (self.pending_objects.items) |record| {
            const entry = try self.object_versions.getOrPut(self.allocator, record.id);
            if (!entry.found_existing) entry.value_ptr.* = .empty;
            var count: usize = 0;
            for (self.pending_objects.items) |item| {
                if (item.id == record.id) count += 1;
            }
            try entry.value_ptr.ensureUnusedCapacity(self.allocator, count);
        }
        for (self.pending_properties.items) |record| {
            const entry = try self.properties.getOrPut(self.allocator, record.source);
            if (!entry.found_existing) entry.value_ptr.* = .empty;
            var count: usize = 0;
            for (self.pending_properties.items) |item| {
                if (item.source == record.source) count += 1;
            }
            try entry.value_ptr.ensureUnusedCapacity(self.allocator, count);
        }
        try self.prepareRelationIndex();
        try self.prepareNames();
        try self.prepareConclusions();
        try self.prepareQuantities();
        try self.prepareWalls();
    }

    fn prepareWalls(self: *KernelStore) !void {
        try reserveVersions(WallChallenge, self.allocator, &self.challenge_versions, self.pending_challenges.items);
        try self.world_rules.ensureUnusedCapacity(self.allocator, @intCast(self.pending_world_rules.items.len));
    }

    fn prepareQuantities(self: *KernelStore) !void {
        self.prepared_conversion_keys.clearRetainingCapacity();
        try self.prepared_conversion_keys.ensureTotalCapacity(self.allocator, self.pending_conversions.items.len);
        for (self.pending_conversions.items) |record| {
            self.prepared_conversion_keys.appendAssumeCapacity(try self.conversionKey(record));
        }
        try self.unit_conversions.ensureUnusedCapacity(self.allocator, @intCast(self.pending_conversions.items.len));
        try self.observations.ensureUnusedCapacity(self.allocator, @intCast(self.pending_observations.items.len));
        try reserveVersions(DerivedQuantity, self.allocator, &self.derived_versions, self.pending_derived.items);
        try reserveVersions(DerivedLabel, self.allocator, &self.label_versions, self.pending_labels.items);
        try self.evidence_records.ensureUnusedCapacity(self.allocator, @intCast(self.pending_evidence.items.len));
    }

    fn conversionKey(self: *KernelStore, record: UnitConversion) ![]const u8 {
        return std.fmt.allocPrint(self.arena.allocator(), "{s}\x1f{s}\x1f{s}", .{
            record.dimension, record.from_unit, record.to_unit,
        });
    }

    fn prepareRelationIndex(self: *KernelStore) !void {
        var counts: std.AutoHashMapUnmanaged(RelationKey, usize) = .empty;
        defer counts.deinit(self.allocator);
        var tombstones: usize = 0;
        for (self.pending_edges.items) |record| {
            if (record.tombstone) {
                tombstones += 1;
                continue;
            }
            for ([_]Direction{ .outgoing, .incoming }) |direction| {
                const entry = try counts.getOrPut(self.allocator, relationKey(record, direction));
                entry.value_ptr.* = if (entry.found_existing) entry.value_ptr.* + 1 else 1;
            }
        }
        try self.retired_relation_keys.ensureUnusedCapacity(self.allocator, 2 * tombstones);
        try self.relation_index.ensureUnusedCapacity(self.allocator, counts.count());
        var it = counts.iterator();
        while (it.next()) |entry| {
            const list = self.relation_index.getOrPutAssumeCapacity(entry.key_ptr.*);
            if (!list.found_existing) list.value_ptr.* = .empty;
            try list.value_ptr.ensureUnusedCapacity(self.allocator, entry.value_ptr.*);
        }
    }

    fn clearPreparedLabelNames(self: *KernelStore) void {
        for (self.prepared_label_names.items) |keys| {
            if (keys.len != 0) self.allocator.free(keys);
        }
        self.prepared_label_names.clearRetainingCapacity();
    }

    fn appendNameIndex(self: *KernelStore, key: []const u8, id: ObjectId) void {
        const ids = self.name_index.getPtr(key).?;
        if (ids.items.len == 0 or ids.items[ids.items.len - 1] != id) ids.appendAssumeCapacity(id);
    }

    fn noteIndexedName(
        self: *KernelStore,
        counts: *std.StringHashMapUnmanaged(usize),
        text: []const u8,
    ) ![]const u8 {
        const normalized = try normalizeName(self.allocator, text);
        defer self.allocator.free(normalized);
        const key = self.name_index.getKey(normalized) orelse key: {
            const owned = try self.dupe(normalized);
            try self.name_index.putNoClobber(self.allocator, owned, .empty);
            break :key owned;
        };
        const count = try counts.getOrPut(self.allocator, key);
        count.value_ptr.* = if (count.found_existing) count.value_ptr.* + 1 else 1;
        try self.name_index.getPtr(key).?.ensureUnusedCapacity(self.allocator, count.value_ptr.*);
        return key;
    }

    fn prepareNames(self: *KernelStore) !void {
        self.prepared_names.clearRetainingCapacity();
        self.clearPreparedLabelNames();
        try self.prepared_names.ensureTotalCapacity(self.allocator, self.pending_objects.items.len);
        try self.prepared_label_names.ensureTotalCapacity(self.allocator, self.pending_objects.items.len);
        var counts: std.StringHashMapUnmanaged(usize) = .empty;
        defer counts.deinit(self.allocator);
        for (self.pending_objects.items) |record| {
            self.prepared_names.appendAssumeCapacity(try self.noteIndexedName(&counts, record.name));
            const keys: [][]const u8 = if (record.labels.len == 0)
                &.{}
            else
                try self.allocator.alloc([]const u8, record.labels.len);
            errdefer if (keys.len != 0) self.allocator.free(keys);
            for (record.labels, 0..) |label, index| {
                keys[index] = try self.noteIndexedName(&counts, label.text);
            }
            self.prepared_label_names.appendAssumeCapacity(keys);
        }
    }

    // Goals, runs, and conclusions (Sections 11.20, 11.25, 11.26, and 11.28).

    fn latestOf(
        comptime T: type,
        pending: []const T,
        committed: *const std.AutoHashMapUnmanaged(u64, std.ArrayListUnmanaged(T)),
        id: u64,
    ) ?T {
        var i = pending.len;
        while (i > 0) {
            i -= 1;
            if (pending[i].id == id) return pending[i];
        }
        const versions = committed.get(id) orelse return null;
        if (versions.items.len == 0) return null;
        return versions.items[versions.items.len - 1];
    }

    fn versionAtEpoch(
        comptime T: type,
        map: *const std.AutoHashMapUnmanaged(u64, std.ArrayListUnmanaged(T)),
        id: u64,
        epoch: Epoch,
    ) ?T {
        const versions = map.get(id) orelse return null;
        var i = versions.items.len;
        while (i > 0) {
            i -= 1;
            if (versions.items[i].creation_epoch <= epoch) return versions.items[i];
        }
        return null;
    }

    fn reserveVersions(
        comptime T: type,
        allocator: std.mem.Allocator,
        map: *std.AutoHashMapUnmanaged(u64, std.ArrayListUnmanaged(T)),
        pending: []const T,
    ) !void {
        for (pending) |record| {
            const entry = try map.getOrPut(allocator, record.id);
            if (!entry.found_existing) entry.value_ptr.* = .empty;
            var count: usize = 0;
            for (pending) |item| {
                if (item.id == record.id) count += 1;
            }
            try entry.value_ptr.ensureUnusedCapacity(allocator, count);
        }
    }

    fn goalForWrite(self: *const KernelStore, id: GoalId) ?GoalRecord {
        return latestOf(GoalRecord, self.pending_goals.items, &self.goal_versions, id);
    }

    fn runForWrite(self: *const KernelStore, id: RunId) ?RunRecord {
        return latestOf(RunRecord, self.pending_runs.items, &self.run_versions, id);
    }

    fn conclusionForWrite(self: *const KernelStore, id: ConclusionId) ?ConclusionRecord {
        return latestOf(ConclusionRecord, self.pending_conclusions.items, &self.conclusion_versions, id);
    }

    /// Records a goal (Section 11.20) with the mode chosen by SELECT_MODE.
    pub fn putGoal(self: *KernelStore, tx: Transaction, input: GoalInput) !GoalId {
        try self.checkTransaction(tx);
        const id = self.next_goal;
        try self.stageGoal(.{
            .id = id,
            .version = 1,
            .goal_type = input.goal_type,
            .request = input.request,
            .criterion = input.criterion,
            .parent = input.parent,
            .budget = input.budget,
            .mode = input.mode.mode,
            .mode_source = input.mode.source,
            .mode_confidence = input.mode.confidence,
            .hypothesis_thresholds = input.hypothesis_thresholds,
            .wall_tolerance = input.wall_tolerance,
            .minimum_feasibility_score = input.minimum_feasibility_score,
            .feasibility_level = input.feasibility_level,
            .proportion_margin = input.proportion_margin,
            .minimum_reference_size = input.minimum_reference_size,
            .attribute_weight = input.attribute_weight,
            .reference_group = input.reference_group,
            .jump_length = input.jump_length,
            .sample_count = input.sample_count,
            .explore_budget_share = input.explore_budget_share,
        });
        return id;
    }

    /// A mode change is an explicit event (Section 11.25): a new goal version with the
    /// reason, the new mode, and an explicit source.
    pub fn changeGoalMode(self: *KernelStore, tx: Transaction, id: GoalId, mode: Mode, reason: []const u8) !void {
        try self.checkTransaction(tx);
        var record = self.goalForWrite(id) orelse return error.GoalNotFound;
        record.version = std.math.add(u32, record.version, 1) catch return error.InvalidGoal;
        record.mode = mode;
        record.mode_source = .explicit;
        record.mode_confidence = 1;
        record.mode_change_reason = reason;
        record.creation_epoch = 0;
        try self.stageGoal(record);
    }

    fn stageGoal(self: *KernelStore, record: GoalRecord) !void {
        try goals.validateGoalShape(record);
        if (record.creation_epoch != 0) return error.InvalidGoal;
        const prior = self.goalForWrite(record.id);
        if (record.version == 1) {
            if (prior != null or record.id < self.next_goal) return error.InvalidGoal;
            if (record.parent) |parent_id| {
                const parent = self.goalForWrite(parent_id) orelse return error.GoalNotFound;
                switch (record.mode_source) {
                    .inherited => if (record.mode != parent.mode) return error.InvalidGoal,
                    .outside_context => if (parent.mode == .factual) return error.InvalidGoal,
                    .inferred => if (record.mode != parent.mode) return error.InvalidGoal,
                    else => {},
                }
            }
        } else {
            const previous = prior orelse return error.GoalNotFound;
            if (record.version != previous.version +% 1) return error.InvalidGoal;
            if (record.goal_type != previous.goal_type or !std.mem.eql(u8, record.request, previous.request) or
                !std.mem.eql(u8, record.criterion, previous.criterion) or
                !std.meta.eql(record.parent, previous.parent) or !std.meta.eql(record.budget, previous.budget) or
                !std.meta.eql(record.hypothesis_thresholds, previous.hypothesis_thresholds) or
                !std.meta.eql(record.wall_tolerance, previous.wall_tolerance) or
                !std.meta.eql(record.minimum_feasibility_score, previous.minimum_feasibility_score) or
                record.feasibility_level != previous.feasibility_level or
                !std.meta.eql(record.proportion_margin, previous.proportion_margin) or
                record.minimum_reference_size != previous.minimum_reference_size or
                !std.meta.eql(record.attribute_weight, previous.attribute_weight) or
                record.jump_length != previous.jump_length or
                record.sample_count != previous.sample_count or
                !std.meta.eql(record.explore_budget_share, previous.explore_budget_share) or
                !std.mem.eql(u64, record.reference_group, previous.reference_group))
                return error.ImmutableGoalField;
            if (record.mode == previous.mode) return error.ModeUnchanged;
        }
        var copy = record;
        if (prior) |previous| {
            copy.request = previous.request;
            copy.criterion = previous.criterion;
            copy.reference_group = previous.reference_group;
        } else {
            copy.request = try self.dupe(record.request);
            copy.criterion = try self.dupe(record.criterion);
            copy.reference_group = if (record.reference_group.len == 0)
                &.{}
            else
                try self.arena.allocator().dupe(u64, record.reference_group);
        }
        if (record.mode_change_reason) |reason| copy.mode_change_reason = try self.dupe(reason);
        try self.pending_goals.append(self.allocator, copy);
        if (record.version == 1) self.next_goal = record.id + 1;
    }

    pub fn getGoal(self: *KernelStore, view: View, id: GoalId) !?GoalRecord {
        try self.consumeView(&view);
        return versionAtEpoch(GoalRecord, &self.goal_versions, id, view.epoch);
    }

    /// Starts a seeded run (Section 11.26). Without a seed, one is drawn from the
    /// operating system and recorded as an entropy seed. Nothing is journaled until
    /// recordRun commits the seed and stream positions.
    pub fn startRun(self: *KernelStore, goal: ?GoalId, seed: ?u64) !Run {
        if (self.needs_recovery) return error.RecoveryRequired;
        if (goal) |id| {
            if (self.goalForWrite(id) == null) return error.GoalNotFound;
        }
        const id = self.next_run;
        self.next_run = try std.math.add(u64, id, 1);
        return .{
            .allocator = self.allocator,
            .id = id,
            .goal = goal,
            .seed = seed orelse std.crypto.random.int(u64),
            .seed_source = if (seed == null) .entropy else .explicit,
        };
    }

    /// Journals a run's generator, seed, and the position of every stream.
    pub fn recordRun(self: *KernelStore, tx: Transaction, random_run: *const Run) !void {
        try self.checkTransaction(tx);
        const streams = try random_run.snapshot(self.allocator);
        defer self.allocator.free(streams);
        const version: u32 = if (self.runForWrite(random_run.id)) |prior|
            std.math.add(u32, prior.version, 1) catch return error.InvalidRun
        else
            1;
        try self.stageRun(.{
            .id = random_run.id,
            .version = version,
            .goal = random_run.goal,
            .algorithm = goals.rng_algorithm,
            .algorithm_version = goals.rng_version,
            .seed = random_run.seed,
            .seed_source = random_run.seed_source,
            .streams = streams,
        });
    }

    fn findStream(streams: []const StreamPosition, component: []const u8) ?u64 {
        for (streams) |stream| {
            if (std.mem.eql(u8, stream.component, component)) return stream.position;
        }
        return null;
    }

    fn stageRun(self: *KernelStore, record: RunRecord) !void {
        try goals.validateRunShape(record);
        if (record.creation_epoch != 0) return error.InvalidRun;
        if (self.runForWrite(record.id)) |previous| {
            if (record.version != previous.version +% 1) return error.InvalidRun;
            if (record.seed != previous.seed or record.seed_source != previous.seed_source or
                !std.meta.eql(record.goal, previous.goal))
                return error.ImmutableRunField;
            // Streams are kept and their counters never move backwards.
            for (previous.streams) |old| {
                const position = findStream(record.streams, old.component) orelse return error.InvalidRun;
                if (position < old.position) return error.InvalidRun;
            }
        } else {
            if (record.version != 1) return error.InvalidRun;
            if (record.goal) |goal| {
                if (self.goalForWrite(goal) == null) return error.GoalNotFound;
            }
        }
        var copy = record;
        // validateRunShape accepted only this generator, so the static name replaces
        // the caller's (or the journal parser's) buffer.
        copy.algorithm = goals.rng_algorithm;
        const streams = try self.arena.allocator().alloc(StreamPosition, record.streams.len);
        for (record.streams, streams) |stream, *target|
            target.* = .{ .component = try self.dupe(stream.component), .position = stream.position };
        copy.streams = streams;
        try self.pending_runs.append(self.allocator, copy);
        if (record.id >= self.next_run) self.next_run = record.id + 1;
    }

    pub fn getRun(self: *KernelStore, view: View, id: RunId) !?RunRecord {
        try self.consumeView(&view);
        return versionAtEpoch(RunRecord, &self.run_versions, id, view.epoch);
    }

    /// Restores a recorded run so that each stream continues where the record left off.
    /// The caller owns the returned run.
    pub fn resumeRun(self: *KernelStore, view: View, id: RunId) !?Run {
        const record = (try self.getRun(view, id)) orelse return null;
        return try Run.fromRecord(self.allocator, record);
    }

    /// The contested-dependent flag the Kernel requires: set when the confidence itself
    /// is contested or any conclusion dependency carries the flag.
    fn derivedContest(self: *const KernelStore, record: ConclusionRecord) bool {
        if (record.confidence.form == .contested) return true;
        for (record.dependencies) |dependency| {
            if (dependency.kind != .conclusion) continue;
            const target = self.conclusionForWrite(dependency.id) orelse continue;
            if (target.contested_dependent) return true;
        }
        return false;
    }

    /// Records a conclusion with its dependency record (Section 11.28). The Kernel sets
    /// the contested-dependent flag, and COMMIT enforces I8 for accepted conclusions.
    pub fn putConclusion(self: *KernelStore, tx: Transaction, input: ConclusionInput) !ConclusionId {
        try self.checkTransaction(tx);
        if (input.status == .retired) return error.InvalidConclusion;
        if (input.hypothesis and input.status != .proposed) return error.InvalidConclusion;
        const id = self.next_conclusion;
        var record: ConclusionRecord = .{
            .id = id,
            .version = 1,
            .statement = input.statement,
            .plan = input.plan,
            .status = input.status,
            .confidence = input.confidence,
            .goal = input.goal,
            .provenance = input.provenance,
            .dependencies = input.dependencies,
            .hypothesis = input.hypothesis,
            .claim = input.claim,
        };
        record.contested_dependent = self.derivedContest(record);
        try self.stageConclusion(record);
        return id;
    }

    fn nextConclusionVersion(prior: ConclusionRecord) !ConclusionRecord {
        var record = prior;
        record.version = std.math.add(u32, prior.version, 1) catch return error.InvalidConclusion;
        record.creation_epoch = 0;
        record.stale = false;
        record.reason = null;
        return record;
    }

    /// Proposed to Accepted. Phase 1 has no acceptance thresholds or held-out tests;
    /// COMMIT checks the dependency record (I8).
    pub fn acceptConclusion(self: *KernelStore, tx: Transaction, id: ConclusionId) !void {
        try self.checkTransaction(tx);
        const prior = self.conclusionForWrite(id) orelse return error.ConclusionNotFound;
        if (prior.hypothesis) return error.InvalidStatusTransition;
        if (prior.status == .retired) return error.ConclusionRetired;
        if (prior.status != .proposed) return error.InvalidStatusTransition;
        if (prior.stale) return error.StaleConclusion;
        var record = try nextConclusionVersion(prior);
        record.status = .accepted;
        record.contested_dependent = self.derivedContest(record);
        try self.stageConclusion(record);
    }

    /// Withdraws a conclusion; its dependents are marked stale at commit.
    pub fn retireConclusion(self: *KernelStore, tx: Transaction, id: ConclusionId, reason: []const u8) !void {
        try self.checkTransaction(tx);
        const prior = self.conclusionForWrite(id) orelse return error.ConclusionNotFound;
        if (prior.status == .retired) return error.ConclusionRetired;
        var record = try nextConclusionVersion(prior);
        record.status = .retired;
        record.stale = prior.stale;
        record.reason = reason;
        record.under_review = false;
        record.refuting_evidence = &.{};
        try self.stageConclusion(record);
    }

    /// Writes the result of rerunning a conclusion's recorded plan. An unchanged or
    /// changed result clears the stale flag and needs current, unretired conclusion
    /// dependencies; an accepted conclusion whose dependencies are now contested is
    /// demoted to proposed. A failed result demotes to proposed or retires, with the
    /// reason. The dependency record cannot change, so a plan that now reads other
    /// elements is retired and recorded as a new conclusion.
    pub fn applyReevaluation(self: *KernelStore, tx: Transaction, id: ConclusionId, outcome: ReevaluationOutcome) !void {
        try self.checkTransaction(tx);
        const prior = self.conclusionForWrite(id) orelse return error.ConclusionNotFound;
        if (prior.status == .retired) return error.ConclusionRetired;
        var record = try nextConclusionVersion(prior);
        switch (outcome) {
            .unchanged, .changed => {
                if (outcome == .changed) record.confidence = outcome.changed;
                for (record.dependencies) |dependency| {
                    if (dependency.kind != .conclusion) continue;
                    const target = self.conclusionForWrite(dependency.id) orelse return error.DependencyNotFound;
                    if (target.status == .retired) return error.DependencyWithdrawn;
                    if (target.stale) return error.StaleDependency;
                }
                record.contested_dependent = self.derivedContest(record);
                if (record.contested_dependent and record.status == .accepted) {
                    record.status = .proposed;
                    record.reason = conclusions.contested_demotion_reason;
                }
            },
            .failed => |failure| {
                if (failure.status != .proposed and failure.status != .retired) return error.InvalidConclusion;
                record.status = failure.status;
                record.reason = failure.reason;
                if (failure.status != .retired) record.contested_dependent = self.derivedContest(record);
            },
        }
        if (record.status != .accepted) record.under_review = false;
        try self.stageConclusion(record);
    }

    /// Shared by the API and replay. A conclusion may depend only on conclusions that
    /// already exist, and its dependency record never changes, so the dependency graph
    /// is acyclic by construction; a self-dependency is rejected as a cycle.
    fn stageConclusion(self: *KernelStore, record: ConclusionRecord) !void {
        try conclusions.validateShape(record);
        if (record.creation_epoch != 0) return error.InvalidConclusion;
        if (record.provenance) |provenance| {
            try self.validateProvenanceReference(provenance);
        } else if (self.provenance_policy == .required) {
            return error.ProvenanceRequired;
        }
        const prior = self.conclusionForWrite(record.id);
        if (prior) |previous| {
            if (previous.status == .retired) return error.ConclusionRetired;
            if (record.version != previous.version +% 1) return error.InvalidConclusion;
            if (!conclusions.sameIdentity(previous, record)) return error.ImmutableConclusionField;
            if (record.hypothesis) {
                try self.checkHypothesisTransition(previous, record);
            } else switch (record.status) {
                .accepted => if (previous.status != .accepted and previous.stale) return error.StaleConclusion,
                .proposed => if (previous.status == .accepted and record.reason == null) return error.InvalidConclusion,
                .retired => if (record.reason == null) return error.InvalidConclusion,
                else => return error.InvalidConclusion,
            }
            if (record.stale and (record.status != .retired or !previous.stale)) return error.InvalidConclusion;
        } else {
            if (record.version != 1 or record.id < self.next_conclusion) return error.InvalidConclusion;
            if (record.status == .retired or record.stale or record.reason != null) return error.InvalidConclusion;
            if (record.hypothesis) {
                if (record.status != .proposed or record.goal == null or record.under_review or
                    record.reopened_from_version != null or record.reopened_by_challenge != null or
                    record.refuting_evidence.len != 0)
                    return error.InvalidConclusion;
            } else if (record.status != .proposed and record.status != .accepted) {
                return error.InvalidConclusion;
            }
            if (record.goal) |goal| {
                if (self.goalForWrite(goal) == null) return error.GoalNotFound;
            }
            for (record.dependencies) |dependency| {
                if (dependency.kind != .conclusion) continue;
                const target = self.conclusionForWrite(dependency.id) orelse return error.DependencyNotFound;
                if (target.stale) return error.StaleDependency;
            }
        }
        if (record.status != .retired and record.contested_dependent != self.derivedContest(record))
            return error.InvalidConclusion;

        const arena = self.arena.allocator();
        var copy = record;
        if (prior) |previous| {
            copy.statement = previous.statement;
            copy.plan = previous.plan;
            copy.dependencies = previous.dependencies;
        } else {
            copy.statement = try self.dupe(record.statement);
            if (record.plan.key) |key| copy.plan.key = try self.dupe(key);
            if (record.plan.value) |value| copy.plan.value = try self.dupe(value);
            const dependencies = try arena.alloc(Dependency, record.dependencies.len);
            for (record.dependencies, dependencies) |dependency, *target| {
                target.* = dependency;
                if (dependency.key) |key| target.key = try self.dupe(key);
            }
            copy.dependencies = dependencies;
        }
        if (record.reason) |reason| copy.reason = try self.dupe(reason);
        copy.confidence.alternatives = try arena.dupe(f32, record.confidence.alternatives);
        copy.refuting_evidence = if (record.refuting_evidence.len == 0)
            &.{}
        else
            try arena.dupe(EvidenceId, record.refuting_evidence);
        try self.pending_conclusions.ensureUnusedCapacity(self.allocator, 1);
        try self.pending_conclusion_order.ensureUnusedCapacity(self.allocator, 1);
        self.pending_conclusions.appendAssumeCapacity(copy);
        self.pending_conclusion_order.appendAssumeCapacity(self.pending_seq);
        self.pending_seq += 1;
        if (prior == null) self.next_conclusion = record.id + 1;
    }

    fn hypothesisThresholds(self: *const KernelStore, record: ConclusionRecord) !HypothesisThresholds {
        const goal_id = record.goal orelse return error.ThresholdNotRecorded;
        const goal = self.goalForWrite(goal_id) orelse return error.GoalNotFound;
        return goal.hypothesis_thresholds orelse error.ThresholdNotRecorded;
    }

    fn collectEvidence(self: *KernelStore, conclusion: ConclusionId) ![]HypothesisEvidence {
        var list: std.ArrayListUnmanaged(HypothesisEvidence) = .empty;
        errdefer list.deinit(self.allocator);
        var it = self.evidence_records.iterator();
        while (it.next()) |entry| {
            if (entry.value_ptr.conclusion == conclusion) try list.append(self.allocator, entry.value_ptr.*);
        }
        for (self.pending_evidence.items) |item| {
            if (item.conclusion == conclusion) try list.append(self.allocator, item);
        }
        std.mem.sort(HypothesisEvidence, list.items, {}, struct {
            fn less(_: void, a: HypothesisEvidence, b: HypothesisEvidence) bool {
                return a.id < b.id;
            }
        }.less);
        return list.toOwnedSlice(self.allocator);
    }

    fn refutingIds(
        self: *KernelStore,
        record: ConclusionRecord,
        evidence: []const HypothesisEvidence,
        thresholds: HypothesisThresholds,
    ) ![]EvidenceId {
        var list: std.ArrayListUnmanaged(EvidenceId) = .empty;
        errdefer list.deinit(self.allocator);
        for (evidence) |item| {
            if (conclusions.meetsRefutation(record.claim, item, thresholds.refutation))
                try list.append(self.allocator, item.id);
        }
        return list.toOwnedSlice(self.allocator);
    }

    fn reasonKeptOrCleared(previous: ?[]const u8, next_reason: ?[]const u8) bool {
        if (next_reason == null) return true;
        const prior = previous orelse return false;
        return std.mem.eql(u8, prior, next_reason.?);
    }

    /// Replay and the lifecycle operations share this check. A transition that the
    /// recorded evidence and the goal's thresholds do not justify is rejected, so a
    /// journal cannot promote a hypothesis by naming the status alone.
    fn checkHypothesisTransition(self: *KernelStore, previous: ConclusionRecord, record: ConclusionRecord) !void {
        const same_review = record.under_review == previous.under_review;
        const same_refuting = std.mem.eql(EvidenceId, record.refuting_evidence, previous.refuting_evidence);
        const same_reopened = std.meta.eql(record.reopened_from_version, previous.reopened_from_version) and
            std.meta.eql(record.reopened_by_challenge, previous.reopened_by_challenge);
        if (record.status == previous.status and same_review and same_refuting and same_reopened) {
            if (!reasonKeptOrCleared(previous.reason, record.reason)) return error.InvalidStatusTransition;
            return;
        }
        if (record.status == .retired) {
            if (record.reason == null or record.under_review or record.refuting_evidence.len != 0 or !same_reopened)
                return error.InvalidConclusion;
            return;
        }
        if (previous.stale) return error.StaleConclusion;
        if (previous.status == .accepted and record.status == .proposed) {
            const reason = record.reason orelse return error.InvalidConclusion;
            if (!std.mem.eql(u8, reason, conclusions.contested_demotion_reason) or record.under_review or
                record.refuting_evidence.len != 0 or !same_reopened) return error.InvalidStatusTransition;
            return;
        }
        const evidence = try self.collectEvidence(record.id);
        defer self.allocator.free(evidence);
        if (previous.status == .proposed and record.status == .tested) {
            if (evidence.len == 0 or record.reason != null or record.under_review or
                record.refuting_evidence.len != 0 or !same_reopened) return error.InvalidStatusTransition;
            return;
        }
        const thresholds = try self.hypothesisThresholds(previous);
        if (record.status == .refuted and
            (previous.status == .tested or previous.status == .supported or
                (previous.status == .accepted and previous.under_review)))
        {
            const reason = record.reason orelse return error.InvalidConclusion;
            if (record.under_review or !same_reopened or !std.mem.eql(u8, reason, conclusions.hypothesis_refuted_reason))
                return error.InvalidStatusTransition;
            if (!conclusions.refutationSatisfied(previous, evidence, thresholds)) return error.InvalidStatusTransition;
            const ids = try self.refutingIds(previous, evidence, thresholds);
            defer self.allocator.free(ids);
            if (!std.mem.eql(EvidenceId, ids, record.refuting_evidence)) return error.InvalidStatusTransition;
            return;
        }
        if (previous.status == .tested and record.status == .supported) {
            if (record.reason != null or record.under_review or record.refuting_evidence.len != 0 or !same_reopened)
                return error.InvalidStatusTransition;
            if (conclusions.refutationSatisfied(previous, evidence, thresholds) or
                !conclusions.supportSatisfied(previous, evidence, thresholds)) return error.InvalidStatusTransition;
            return;
        }
        if (previous.status == .tested and record.status == .inconclusive) {
            const reason = record.reason orelse return error.InvalidConclusion;
            if (record.under_review or record.refuting_evidence.len != 0 or !same_reopened or
                !std.mem.eql(u8, reason, conclusions.budget_exhausted_reason)) return error.InvalidStatusTransition;
            if (conclusions.refutationSatisfied(previous, evidence, thresholds) or
                conclusions.supportSatisfied(previous, evidence, thresholds)) return error.InvalidStatusTransition;
            return;
        }
        if (previous.status == .supported and record.status == .accepted) {
            if (record.reason != null or record.under_review or record.refuting_evidence.len != 0 or !same_reopened)
                return error.InvalidStatusTransition;
            if (record.contested_dependent or record.confidence.form == .contested) return error.ContestedDependency;
            if (record.confidence.value < thresholds.acceptance or conclusions.hasDisconfirming(evidence) or
                !conclusions.heldOutConfirmed(evidence)) return error.InvalidStatusTransition;
            try self.rejectAcceptanceWalls(record.id, record.goal);
            return;
        }
        if (previous.status == .accepted and record.status == .accepted and record.under_review != previous.under_review) {
            if (record.reason != null or !same_refuting or !same_reopened) return error.InvalidStatusTransition;
            if (record.under_review) {
                if (!conclusions.hasDisconfirming(evidence)) return error.InvalidStatusTransition;
            } else if (conclusions.refutationSatisfied(previous, evidence, thresholds)) {
                return error.InvalidStatusTransition;
            }
            return;
        }
        if (previous.status == .refuted and record.status == .proposed) {
            if (record.reason != null or record.under_review or record.refuting_evidence.len != 0) return error.InvalidStatusTransition;
            if (record.reopened_from_version != previous.version) return error.InvalidStatusTransition;
            if (record.reopened_by_challenge) |challenge_id| {
                const challenge = self.challengeForWrite(challenge_id) orelse return error.ChallengeNotFound;
                if (challenge.outcome != .fell or !self.refutationUsedWall(previous, challenge.wall))
                    return error.InvalidStatusTransition;
                return;
            }
            if (!conclusions.reopenSatisfied(previous.refuting_evidence, evidence)) return error.EvidenceNotIndependent;
            return;
        }
        return error.InvalidStatusTransition;
    }

    /// Records one test of a hypothesis. The status does not change until a lifecycle
    /// operation reads the recorded evidence.
    pub fn recordHypothesisEvidence(self: *KernelStore, tx: Transaction, input: EvidenceInput) !EvidenceId {
        try self.checkTransaction(tx);
        const conclusion = self.conclusionForWrite(input.conclusion) orelse return error.ConclusionNotFound;
        if (!conclusion.hypothesis) return error.HypothesisRequired;
        if (conclusion.status == .retired) return error.ConclusionRetired;
        const id = self.next_evidence;
        self.next_evidence = try std.math.add(EvidenceId, id, 1);
        errdefer self.next_evidence = id;
        try self.stageEvidence(.{
            .id = id,
            .conclusion = input.conclusion,
            .prediction = input.prediction,
            .outcome = input.outcome,
            .confidence = input.confidence,
            .held_out = input.held_out,
            .statistical_test_failed = input.statistical_test_failed,
            .independent_of_refutation = input.independent_of_refutation,
            .elements = input.elements,
        });
        return id;
    }

    fn stageEvidence(self: *KernelStore, record: HypothesisEvidence) !void {
        const conclusion = self.conclusionForWrite(record.conclusion) orelse return error.ConclusionNotFound;
        if (!conclusion.hypothesis or conclusion.status == .retired) return error.InvalidEvidence;
        if (record.creation_epoch != 0 or record.id == 0 or record.id == std.math.maxInt(u64)) return error.InvalidEvidence;
        if (self.evidence_records.contains(record.id)) return error.InvalidEvidence;
        for (self.pending_evidence.items) |existing| if (existing.id == record.id) return error.InvalidEvidence;
        try conclusions.validateEvidence(record, conclusion.claim);
        for (record.elements) |element| try self.checkDependencyLive(element.dependency);
        const copy = try self.copyEvidence(record);
        try self.pending_evidence.ensureUnusedCapacity(self.allocator, 1);
        try self.pending_evidence_order.ensureUnusedCapacity(self.allocator, 1);
        self.pending_evidence.appendAssumeCapacity(copy);
        self.pending_evidence_order.appendAssumeCapacity(self.pending_seq);
        self.pending_seq += 1;
    }

    fn copyEvidence(self: *KernelStore, record: HypothesisEvidence) !HypothesisEvidence {
        var copy = record;
        copy.prediction = try self.dupe(std.mem.trim(u8, record.prediction, " \t\r\n"));
        const elements = try self.arena.allocator().alloc(EvidenceElement, record.elements.len);
        for (record.elements, elements) |element, *target| {
            target.* = element;
            if (element.dependency.key) |key| target.dependency.key = try self.dupe(key);
        }
        copy.elements = elements;
        return copy;
    }

    fn requireHypothesis(self: *KernelStore, id: ConclusionId) !ConclusionRecord {
        const prior = self.conclusionForWrite(id) orelse return error.ConclusionNotFound;
        if (!prior.hypothesis) return error.HypothesisRequired;
        if (prior.status == .retired) return error.ConclusionRetired;
        if (prior.stale) return error.StaleConclusion;
        return prior;
    }

    /// One legal step. Proposed becomes tested once any evidence is recorded. Tested
    /// becomes refuted when the refutation rule holds, and supported when the support
    /// rule holds and refutation does not. Thresholds come from the goal.
    pub fn advanceHypothesis(self: *KernelStore, tx: Transaction, id: ConclusionId) !ConclusionStatus {
        try self.checkTransaction(tx);
        const prior = try self.requireHypothesis(id);
        const evidence = try self.collectEvidence(id);
        defer self.allocator.free(evidence);
        var record = try nextConclusionVersion(prior);
        switch (prior.status) {
            .proposed => {
                if (evidence.len == 0) return error.NothingToAdvance;
                record.status = .tested;
            },
            .tested, .supported => {
                const thresholds = try self.hypothesisThresholds(prior);
                if (conclusions.refutationSatisfied(prior, evidence, thresholds)) {
                    record.status = .refuted;
                    record.reason = conclusions.hypothesis_refuted_reason;
                    record.refuting_evidence = try self.refutingIds(prior, evidence, thresholds);
                } else if (prior.status == .tested and conclusions.supportSatisfied(prior, evidence, thresholds)) {
                    record.status = .supported;
                } else return error.NothingToAdvance;
            },
            else => return error.NothingToAdvance,
        }
        const allocated = record.refuting_evidence;
        defer if (record.status == .refuted) self.allocator.free(allocated);
        try self.stageConclusion(record);
        return record.status;
    }

    /// Tested to inconclusive when the goal's budget is exhausted and neither the
    /// support rule nor the refutation rule holds. The caller declares the budget
    /// exhausted. The Kernel does not time the goal.
    pub fn exhaustHypothesisBudget(self: *KernelStore, tx: Transaction, id: ConclusionId) !void {
        try self.checkTransaction(tx);
        const prior = try self.requireHypothesis(id);
        if (prior.status != .tested) return error.InvalidStatusTransition;
        var record = try nextConclusionVersion(prior);
        record.status = .inconclusive;
        record.reason = conclusions.budget_exhausted_reason;
        try self.stageConclusion(record);
    }

    /// Supported to accepted. An open wall challenge blocks acceptance. A wall that has
    /// only fallen from hard to soft blocks acceptance when a hard fact remains or the
    /// recomputed score is above the goal's recorded tolerance.
    pub fn acceptHypothesis(self: *KernelStore, tx: Transaction, id: ConclusionId) !void {
        try self.checkTransaction(tx);
        const prior = try self.requireHypothesis(id);
        if (prior.status != .supported) return error.InvalidStatusTransition;
        var record = try nextConclusionVersion(prior);
        record.status = .accepted;
        try self.stageConclusion(record);
    }

    /// Accepted to under review when disconfirming evidence is recorded. The conclusion
    /// stays accepted, and dependents are not marked.
    pub fn openHypothesisReview(self: *KernelStore, tx: Transaction, id: ConclusionId) !void {
        try self.checkTransaction(tx);
        const prior = try self.requireHypothesis(id);
        if (prior.status != .accepted or prior.under_review) return error.InvalidStatusTransition;
        var record = try nextConclusionVersion(prior);
        record.under_review = true;
        try self.stageConclusion(record);
    }

    /// Review either withdraws the hypothesis, when the refutation rule now holds, or
    /// clears the review flag. Dependents are marked only when it is withdrawn.
    pub fn resolveHypothesisReview(self: *KernelStore, tx: Transaction, id: ConclusionId) !ConclusionStatus {
        try self.checkTransaction(tx);
        const prior = try self.requireHypothesis(id);
        if (prior.status != .accepted or !prior.under_review) return error.NotUnderReview;
        const evidence = try self.collectEvidence(id);
        defer self.allocator.free(evidence);
        const thresholds = try self.hypothesisThresholds(prior);
        var record = try nextConclusionVersion(prior);
        record.under_review = false;
        if (conclusions.refutationSatisfied(prior, evidence, thresholds)) {
            record.status = .refuted;
            record.reason = conclusions.hypothesis_refuted_reason;
            record.refuting_evidence = try self.refutingIds(prior, evidence, thresholds);
        }
        const allocated = record.refuting_evidence;
        defer if (record.status == .refuted) self.allocator.free(allocated);
        try self.stageConclusion(record);
        return record.status;
    }

    /// Refuted to proposed when later evidence is independent of the refuting set.
    /// Reopening never accepts the hypothesis.
    pub fn reopenHypothesis(self: *KernelStore, tx: Transaction, id: ConclusionId) !void {
        try self.checkTransaction(tx);
        const prior = try self.requireHypothesis(id);
        if (prior.status != .refuted) return error.InvalidStatusTransition;
        var record = try nextConclusionVersion(prior);
        record.status = .proposed;
        record.reopened_from_version = prior.version;
        record.reopened_by_challenge = null;
        record.refuting_evidence = &.{};
        try self.stageConclusion(record);
    }

    pub fn getHypothesisEvidence(self: *KernelStore, view: View, id: EvidenceId) !?HypothesisEvidence {
        try self.consumeView(&view);
        const record = self.evidence_records.get(id) orelse return null;
        if (record.creation_epoch > view.epoch) return null;
        return record;
    }

    /// Evidence for one hypothesis committed at or before the view's epoch, in
    /// identifier order. Pending evidence is not visible.
    pub fn listHypothesisEvidence(
        self: *KernelStore,
        view: View,
        conclusion: ConclusionId,
    ) !std.ArrayListUnmanaged(HypothesisEvidence) {
        _ = try self.validateView(&view);
        var ids: std.ArrayListUnmanaged(EvidenceId) = .empty;
        defer ids.deinit(self.allocator);
        var it = self.evidence_records.iterator();
        while (it.next()) |entry| {
            if (entry.value_ptr.conclusion == conclusion and entry.value_ptr.creation_epoch <= view.epoch)
                try ids.append(self.allocator, entry.key_ptr.*);
        }
        std.mem.sort(EvidenceId, ids.items, {}, std.sort.asc(EvidenceId));
        var result: std.ArrayListUnmanaged(HypothesisEvidence) = .empty;
        errdefer result.deinit(self.allocator);
        for (ids.items) |id| {
            try self.consumeView(&view);
            try result.append(self.allocator, self.evidence_records.get(id).?);
        }
        return result;
    }

    fn challengeForWrite(self: *const KernelStore, id: ChallengeId) ?WallChallenge {
        var latest: ?WallChallenge = null;
        if (self.challenge_versions.get(id)) |versions| {
            if (versions.items.len != 0) latest = versions.items[versions.items.len - 1];
        }
        for (self.pending_challenges.items) |record| {
            if (record.id == id) latest = record;
        }
        return latest;
    }

    fn evidenceForWrite(self: *const KernelStore, id: EvidenceId) ?HypothesisEvidence {
        if (self.evidence_records.get(id)) |record| return record;
        var index = self.pending_evidence.items.len;
        while (index > 0) {
            index -= 1;
            if (self.pending_evidence.items[index].id == id) return self.pending_evidence.items[index];
        }
        return null;
    }

    fn copyFacts(self: *KernelStore, facts: []const ContradictedFact) ![]ContradictedFact {
        const copy = try self.arena.allocator().alloc(ContradictedFact, facts.len);
        for (facts, copy) |fact, *target| {
            target.* = fact;
            if (fact.dependency.key) |key| target.dependency.key = try self.dupe(key);
        }
        return copy;
    }

    fn copyChallenge(self: *KernelStore, record: WallChallenge) !WallChallenge {
        var copy = record;
        if (record.wall.key) |key| copy.wall.key = try self.dupe(key);
        copy.contradicted = try self.copyFacts(record.contradicted);
        copy.evidence = if (record.evidence.len == 0)
            &.{}
        else
            try self.arena.allocator().dupe(u64, record.evidence);
        return copy;
    }

    fn requireChallengeEvidence(self: *const KernelStore, ids: []const EvidenceId) !void {
        if (ids.len == 0) return error.EvidenceRequired;
        for (ids, 0..) |id, index| {
            if (id == 0 or self.evidenceForWrite(id) == null) return error.InvalidEvidence;
            for (ids[0..index]) |earlier| if (earlier == id) return error.InvalidEvidence;
        }
    }

    fn stageChallenge(self: *KernelStore, record: WallChallenge) !void {
        if (record.creation_epoch != 0 or record.id == 0 or record.id == std.math.maxInt(u64) or record.version == 0)
            return error.InvalidChallenge;
        try walls.validateFacts(record.wall, record.contradicted);
        for (record.contradicted) |fact| try self.checkDependencyLive(fact.dependency);
        const prior = self.challengeForWrite(record.id);
        if (record.version == 1) {
            if (prior != null) return error.InvalidChallenge;
            if (record.outcome != .open or record.evidence.len != 0 or record.violation_score != null)
                return error.InvalidChallenge;
        } else {
            const previous = prior orelse return error.ChallengeNotFound;
            if (record.version != previous.version + 1 or previous.outcome != .open) return error.InvalidChallenge;
            if (record.candidate != previous.candidate or !record.wall.eql(previous.wall)) return error.InvalidChallenge;
            if (record.contradicted.len != previous.contradicted.len) return error.InvalidChallenge;
            for (record.contradicted, previous.contradicted) |next_fact, old_fact| {
                if (!next_fact.dependency.eql(old_fact.dependency) or next_fact.confidence != old_fact.confidence)
                    return error.InvalidChallenge;
            }
            try self.requireChallengeEvidence(record.evidence);
            switch (record.outcome) {
                .open => return error.InvalidChallenge,
                .fell => {
                    for (record.contradicted, previous.contradicted) |next_fact, old_fact| {
                        if (next_fact.grade != old_fact.grade) return error.InvalidChallenge;
                    }
                    if (record.violation_score != null) return error.InvalidChallenge;
                },
                .softened => {
                    const grades = try self.allocator.alloc(WallGrade, record.contradicted.len);
                    defer self.allocator.free(grades);
                    for (record.contradicted, 0..) |fact, index| grades[index] = fact.grade;
                    try walls.requireSoftened(previous.contradicted, previous.wall, grades);
                    const score = try walls.violationScore(record.contradicted);
                    const stored = record.violation_score orelse return error.InvalidChallenge;
                    if (stored != score) return error.InvalidChallenge;
                },
            }
        }
        const copy = try self.copyChallenge(record);
        try self.pending_challenges.ensureUnusedCapacity(self.allocator, 1);
        try self.pending_challenge_order.ensureUnusedCapacity(self.allocator, 1);
        self.pending_challenges.appendAssumeCapacity(copy);
        self.pending_challenge_order.appendAssumeCapacity(self.pending_seq);
        self.pending_seq += 1;
    }

    /// Flags a hypothesis that contradicts a recorded fact. The challenge stays open.
    /// It is not accepted on the idea alone.
    pub fn recordWallChallenge(self: *KernelStore, tx: Transaction, input: ChallengeInput) !ChallengeId {
        try self.checkTransaction(tx);
        const candidate = self.conclusionForWrite(input.candidate) orelse return error.ConclusionNotFound;
        if (!candidate.hypothesis) return error.HypothesisRequired;
        if (candidate.status == .retired) return error.ConclusionRetired;
        const id = self.next_challenge;
        self.next_challenge = try std.math.add(ChallengeId, id, 1);
        errdefer self.next_challenge = id;
        try self.stageChallenge(.{
            .id = id,
            .version = 1,
            .candidate = input.candidate,
            .wall = input.wall,
            .contradicted = input.contradicted,
        });
        return id;
    }

    fn refutationUsedWall(self: *const KernelStore, conclusion: ConclusionRecord, wall: Dependency) bool {
        for (conclusion.refuting_evidence) |evidence_id| {
            const record = self.evidenceForWrite(evidence_id) orelse continue;
            for (record.elements) |element| {
                if (element.dependency.eql(wall)) return true;
            }
        }
        return false;
    }

    fn conclusionIds(self: *KernelStore) ![]ConclusionId {
        var list: std.ArrayListUnmanaged(ConclusionId) = .empty;
        errdefer list.deinit(self.allocator);
        var it = self.conclusion_versions.keyIterator();
        while (it.next()) |id| try list.append(self.allocator, id.*);
        for (self.pending_conclusions.items) |record| {
            var seen = false;
            for (list.items) |existing| {
                if (existing == record.id) seen = true;
            }
            if (!seen) try list.append(self.allocator, record.id);
        }
        std.mem.sort(ConclusionId, list.items, {}, std.sort.asc(ConclusionId));
        return list.toOwnedSlice(self.allocator);
    }

    /// A successful challenge reopens every refuted hypothesis whose refutation used
    /// the wall. Reopening returns the hypothesis to proposed and never to accepted.
    fn reopenRefutedByWall(self: *KernelStore, challenge_id: ChallengeId, wall: Dependency) !void {
        const ids = try self.conclusionIds();
        defer self.allocator.free(ids);
        for (ids) |id| {
            const latest = self.conclusionForWrite(id) orelse continue;
            if (!latest.hypothesis or latest.status != .refuted) continue;
            if (!self.refutationUsedWall(latest, wall)) continue;
            if (latest.stale) return error.StaleConclusion;
            var record = try nextConclusionVersion(latest);
            record.status = .proposed;
            record.reopened_from_version = latest.version;
            record.reopened_by_challenge = challenge_id;
            record.refuting_evidence = &.{};
            try self.stageConclusion(record);
        }
    }

    /// Resolves an open challenge. Falling requires evidence and reopens every refuted
    /// hypothesis whose refutation used the wall. Falling only from hard to soft
    /// recomputes the violation score and does not reopen those hypotheses.
    pub fn resolveWallChallenge(self: *KernelStore, tx: Transaction, id: ChallengeId, resolution: WallResolution) !void {
        try self.checkTransaction(tx);
        const prior = self.challengeForWrite(id) orelse return error.ChallengeNotFound;
        if (prior.outcome != .open) return error.InvalidChallenge;
        var record = prior;
        record.version = try std.math.add(u32, prior.version, 1);
        record.creation_epoch = 0;
        var softened_facts: []ContradictedFact = &.{};
        var softened_allocated = false;
        defer if (softened_allocated) self.allocator.free(softened_facts);
        switch (resolution) {
            .fell => |evidence| {
                try self.requireChallengeEvidence(evidence);
                record.outcome = .fell;
                record.evidence = evidence;
                record.violation_score = null;
            },
            .softened => |softened| {
                try self.requireChallengeEvidence(softened.evidence);
                try walls.requireSoftened(prior.contradicted, prior.wall, softened.grades);
                softened_facts = try self.allocator.alloc(ContradictedFact, prior.contradicted.len);
                softened_allocated = true;
                for (prior.contradicted, softened.grades, 0..) |fact, grade, index| {
                    softened_facts[index] = fact;
                    softened_facts[index].grade = grade;
                }
                record.outcome = .softened;
                record.contradicted = softened_facts;
                record.evidence = softened.evidence;
                record.violation_score = try walls.violationScore(softened_facts);
            },
        }
        const saved_challenges = self.pending_challenges.items.len;
        const saved_challenge_order = self.pending_challenge_order.items.len;
        const saved_conclusions = self.pending_conclusions.items.len;
        const saved_conclusion_order = self.pending_conclusion_order.items.len;
        const saved_seq = self.pending_seq;
        errdefer {
            self.pending_challenges.shrinkRetainingCapacity(saved_challenges);
            self.pending_challenge_order.shrinkRetainingCapacity(saved_challenge_order);
            self.pending_conclusions.shrinkRetainingCapacity(saved_conclusions);
            self.pending_conclusion_order.shrinkRetainingCapacity(saved_conclusion_order);
            self.pending_seq = saved_seq;
        }
        try self.stageChallenge(record);
        if (record.outcome == .fell) try self.reopenRefutedByWall(id, record.wall);
    }

    fn challengesFor(self: *KernelStore, candidate: ConclusionId) ![]WallChallenge {
        var ids: std.ArrayListUnmanaged(ChallengeId) = .empty;
        defer ids.deinit(self.allocator);
        var it = self.challenge_versions.keyIterator();
        while (it.next()) |id| try ids.append(self.allocator, id.*);
        for (self.pending_challenges.items) |record| {
            var seen = false;
            for (ids.items) |existing| {
                if (existing == record.id) seen = true;
            }
            if (!seen) try ids.append(self.allocator, record.id);
        }
        std.mem.sort(ChallengeId, ids.items, {}, std.sort.asc(ChallengeId));
        var result: std.ArrayListUnmanaged(WallChallenge) = .empty;
        errdefer result.deinit(self.allocator);
        for (ids.items) |id| {
            const challenge = self.challengeForWrite(id) orelse continue;
            if (challenge.candidate == candidate) try result.append(self.allocator, challenge);
        }
        return result.toOwnedSlice(self.allocator);
    }

    fn recordedTolerance(self: *const KernelStore, goal_id: ?GoalId) !f32 {
        const id = goal_id orelse return error.ToleranceNotRecorded;
        const goal = self.goalForWrite(id) orelse return error.GoalNotFound;
        return goal.wall_tolerance orelse error.ToleranceNotRecorded;
    }

    /// Supported to accepted requires no open wall challenge. A softened wall is kept
    /// only when no contradicted fact is still hard and the recomputed score is within
    /// the tolerance recorded on the goal.
    fn rejectAcceptanceWalls(self: *KernelStore, candidate: ConclusionId, goal_id: ?GoalId) !void {
        const challenges = try self.challengesFor(candidate);
        defer self.allocator.free(challenges);
        for (challenges) |challenge| {
            if (challenge.outcome == .open) return error.OpenWallChallenge;
        }
        for (challenges) |challenge| {
            if (challenge.outcome != .softened) continue;
            if (walls.anyHard(challenge.contradicted)) return error.HardWall;
            const tolerance = try self.recordedTolerance(goal_id);
            const score = challenge.violation_score orelse return error.InvalidChallenge;
            if (score > tolerance) return error.WallToleranceExceeded;
        }
    }

    pub fn getWallChallenge(self: *KernelStore, view: View, id: ChallengeId) !?WallChallenge {
        try self.consumeView(&view);
        return versionAtEpoch(WallChallenge, &self.challenge_versions, id, view.epoch);
    }

    fn sameWorldRule(a: WorldRule, b: WorldRule) bool {
        if (a.world_id != b.world_id) return false;
        if (a.waived_check != null or b.waived_check != null) {
            if (a.waived_check == null or b.waived_check == null) return false;
            return std.mem.eql(u8, a.waived_check.?, b.waived_check.?);
        }
        if (a.fact == null or b.fact == null) return false;
        return a.fact.?.eql(b.fact.?);
    }

    fn stageWorldRule(self: *KernelStore, record: WorldRule) !void {
        try walls.validateWorldRuleShape(record);
        if (self.world_rules.contains(record.id)) return error.InvalidWorldRule;
        for (self.pending_world_rules.items) |existing| {
            if (existing.id == record.id) return error.InvalidWorldRule;
        }
        var it = self.world_rules.valueIterator();
        while (it.next()) |existing| {
            if (sameWorldRule(existing.*, record)) return error.WorldRuleExists;
        }
        for (self.pending_world_rules.items) |existing| {
            if (sameWorldRule(existing, record)) return error.WorldRuleExists;
        }
        if (record.fact) |fact| try self.checkDependencyLive(fact);
        var copy = record;
        if (record.fact) |fact| {
            var owned = fact;
            if (fact.key) |key| owned.key = try self.dupe(key);
            copy.fact = owned;
        }
        if (record.waived_check) |name| {
            copy.waived_check = try self.dupe(std.mem.trim(u8, name, " \t\r\n"));
            copy.waiver_reason = try self.dupe(std.mem.trim(u8, record.waiver_reason.?, " \t\r\n"));
        }
        try self.pending_world_rules.append(self.allocator, copy);
    }

    /// Records one world rule. The grade is the caller's. The base world has none.
    pub fn recordWorldRule(
        self: *KernelStore,
        tx: Transaction,
        world_id: WorldId,
        fact: Dependency,
        grade: WallGrade,
    ) !WorldRuleId {
        try self.checkTransaction(tx);
        const id = self.next_world_rule;
        self.next_world_rule = try std.math.add(WorldRuleId, id, 1);
        errdefer self.next_world_rule = id;
        try self.stageWorldRule(.{
            .id = id,
            .world_id = world_id,
            .fact = fact,
            .grade = grade,
        });
        return id;
    }

    /// Records a waiver of a named check. The waiver stores the reason and does not
    /// invent a score.
    pub fn recordWorldWaiver(
        self: *KernelStore,
        tx: Transaction,
        world_id: WorldId,
        check_name: []const u8,
        reason: []const u8,
    ) !WorldRuleId {
        try self.checkTransaction(tx);
        const id = self.next_world_rule;
        self.next_world_rule = try std.math.add(WorldRuleId, id, 1);
        errdefer self.next_world_rule = id;
        try self.stageWorldRule(.{
            .id = id,
            .world_id = world_id,
            .waived_check = check_name,
            .waiver_reason = reason,
        });
        return id;
    }

    pub fn getWorldRule(self: *KernelStore, view: View, id: WorldRuleId) !?WorldRule {
        try self.consumeView(&view);
        const rule = self.world_rules.get(id) orelse return null;
        if (rule.creation_epoch > view.epoch) return null;
        return rule;
    }

    fn waiverRecorded(self: *const KernelStore, view: View, world_id: WorldId, name: []const u8) bool {
        var it = self.world_rules.valueIterator();
        while (it.next()) |rule| {
            if (rule.creation_epoch > view.epoch or rule.world_id != world_id) continue;
            const check = rule.waived_check orelse continue;
            if (std.mem.eql(u8, check, name)) return true;
        }
        return false;
    }

    /// Reports a size ratio against a caller-supplied reference distribution. The
    /// margin and the minimum reference size come from the goal. Either one missing,
    /// or a short reference group, leaves the check unchecked and stores no score.
    /// When both settings are present and the group is large enough, the score is
    /// 1 on the observed range and falls in a straight line to 0 at the widened
    /// feet. A recorded waiver of the proportion check reports the waiver instead.
    pub fn proportionCheck(
        self: *KernelStore,
        view: View,
        goal_id: GoalId,
        ratio: f64,
        reference: []const f64,
        world_id: ?WorldId,
    ) !ProportionReport {
        if (!std.math.isFinite(ratio)) return error.InvalidMagnitude;
        const goal = (try self.getGoal(view, goal_id)) orelse return error.GoalNotFound;
        if (world_id) |world| {
            if (self.waiverRecorded(view, world, walls.proportion_check_name))
                return .{ .waived = true, .ratio = ratio };
        }
        return walls.proportionReport(ratio, reference, goal.proportion_margin, goal.minimum_reference_size);
    }

    /// Level 0 passes with nothing checked. A recorded higher level is reported as not
    /// checked. A goal that records no level cannot be reported.
    pub fn reportFeasibility(self: *KernelStore, view: View, goal_id: GoalId) !FeasibilityReport {
        const goal = (try self.getGoal(view, goal_id)) orelse return error.GoalNotFound;
        const level = goal.feasibility_level orelse return error.FeasibilityLevelNotRecorded;
        return walls.feasibilityReport(level);
    }

    /// Claims level 1 when every supplied proportion check is inside the widened
    /// range. The score is the smallest of those scores. Level 0 passes and ignores
    /// the checks. Level 2 is not claimed: balance needs positions. A goal that
    /// records no level cannot be claimed.
    pub fn claimFeasibility(self: *KernelStore, view: View, goal_id: GoalId, checks: walls.FeasibilityChecks) !FeasibilityReport {
        const goal = (try self.getGoal(view, goal_id)) orelse return error.GoalNotFound;
        const level = goal.feasibility_level orelse return error.FeasibilityLevelNotRecorded;
        return walls.claimFeasibility(level, checks);
    }

    /// Keeps a candidate when no hard wall applies, the violation score is at or
    /// below the goal's tolerance, and the feasibility score is at or above the
    /// minimum recorded on the goal. A missing tolerance or minimum is unchecked.
    /// The report's requested level must be the level recorded on the goal.
    /// Precedent count is not an input. Level 0 does not apply the minimum.
    pub fn keepCandidate(
        self: *KernelStore,
        view: View,
        goal_id: GoalId,
        hard_wall: bool,
        violation: ?f32,
        feasibility: FeasibilityReport,
    ) !KeepReport {
        const goal = (try self.getGoal(view, goal_id)) orelse return error.GoalNotFound;
        const level = goal.feasibility_level orelse return error.FeasibilityLevelNotRecorded;
        if (feasibility.requested != level) return error.InvalidGoal;
        return walls.keepCandidate(.{
            .hard_wall = hard_wall,
            .violation = violation,
            .tolerance = goal.wall_tolerance,
            .minimum_feasibility = goal.minimum_feasibility_score,
            .feasibility = feasibility,
        });
    }

    fn visibleObjectId(self: *KernelStore, view: *const View, id: ObjectId) !ObjectId {
        const active = try self.validateView(view);
        const record = self.getVisibleObjectAtEpoch(active, id) catch |err| switch (err) {
            error.ObjectNotFound, error.WorldHidden, error.DeprecatedHidden, error.BelowConfidenceFloor => return id,
            else => return err,
        };
        return record.id;
    }

    fn objectHardWall(facts: ?[]const ContradictedFact, object: ObjectId) bool {
        const list = facts orelse return false;
        for (list) |fact| {
            if (fact.grade == .hard and fact.dependency.kind == .object and fact.dependency.id == object) return true;
        }
        return false;
    }

    /// Facts the caller attached to objects on the path. A fact that is not an
    /// object attachment is left out: the kernel does not infer which other
    /// facts a path contradicts. An empty applicable set is a sum of zero.
    fn pathViolation(self: *KernelStore, facts: ?[]const ContradictedFact, path: []const ObjectId) !?f32 {
        const list = facts orelse return null;
        var applicable: std.ArrayListUnmanaged(ContradictedFact) = .empty;
        defer applicable.deinit(self.allocator);
        for (list) |fact| {
            if (fact.dependency.kind != .object) continue;
            for (path) |id| {
                if (id == fact.dependency.id) {
                    try applicable.append(self.allocator, fact);
                    break;
                }
            }
        }
        return try walls.violationScore(applicable.items);
    }

    /// Samples walks from the goal's recorded seeds (Section 11.21). The jump
    /// length, sample count, and explore-budget share are the goal's settings.
    /// A missing sample count or jump length draws nothing. A missing share does
    /// not become 1: the cap is the full product, and the report says the share
    /// was unchecked. Each step is a uniform choice of a visible outgoing edge
    /// on the `explorer` stream. Revisits are allowed. A caller-supplied hard
    /// wall stops the walk at that object. Soft walls contribute the existing
    /// violation sum. Novelty stays unchecked. Nothing is written to memory.
    pub fn explore(
        self: *KernelStore,
        view: View,
        random_run: *Run,
        goal_id: GoalId,
        seeds: []const ObjectId,
        facts: ?[]const ContradictedFact,
        feasibility: ?FeasibilityReport,
    ) !ExploreReport {
        const goal = (try self.getGoal(view, goal_id)) orelse return error.GoalNotFound;
        const jump_length = goal.jump_length orelse return .{
            .unchecked = true,
            .share_unchecked = goal.explore_budget_share == null,
        };
        const sample_count = goal.sample_count orelse return .{
            .unchecked = true,
            .share_unchecked = goal.explore_budget_share == null,
        };
        if (seeds.len == 0) return error.InvalidGoal;
        const budget = try goals.exploreStepBudget(sample_count, jump_length, goal.explore_budget_share);
        const keep_feasibility: FeasibilityReport = if (feasibility) |supplied| blk: {
            const level = goal.feasibility_level orelse return error.FeasibilityLevelNotRecorded;
            if (supplied.requested != level) return error.InvalidGoal;
            break :blk supplied;
        } else if (goal.feasibility_level) |level|
            try walls.feasibilityReport(level)
        else
            .{
                .requested = 0,
                .level_checked = 0,
                .unchecked = null,
                .score = null,
                .passed = false,
            };

        var candidates: std.ArrayListUnmanaged(ExploreCandidate) = .empty;
        errdefer {
            for (candidates.items) |candidate| self.allocator.free(candidate.path);
            candidates.deinit(self.allocator);
        }
        var steps_taken: u64 = 0;
        var sample_index: u32 = 0;
        while (sample_index < sample_count) : (sample_index += 1) {
            if (steps_taken >= budget) break;
            const seed_draw = try random_run.next(goals.explorer_component);
            const seed = seeds[@intCast(seed_draw % @as(u64, @intCast(seeds.len)))];
            const start = try self.visibleObjectId(&view, seed);
            var path: std.ArrayListUnmanaged(ObjectId) = .empty;
            errdefer path.deinit(self.allocator);
            try path.append(self.allocator, start);
            var hard = objectHardWall(facts, start);
            var walked: u32 = 0;
            if (!hard) {
                while (walked < jump_length and steps_taken < budget) {
                    var edges = try self.neighbors(view, path.items[path.items.len - 1], null);
                    defer edges.deinit(self.allocator);
                    if (edges.items.len == 0) break;
                    const step_draw = try random_run.next(goals.explorer_component);
                    const edge = edges.items[@intCast(step_draw % @as(u64, @intCast(edges.items.len)))];
                    const next_id = try self.visibleObjectId(&view, edge.target);
                    try path.append(self.allocator, next_id);
                    steps_taken += 1;
                    walked += 1;
                    if (objectHardWall(facts, next_id)) {
                        hard = true;
                        break;
                    }
                }
            }
            const stop: WalkStop = if (hard)
                .hard_wall
            else if (walked == jump_length)
                .jump_length
            else if (steps_taken == budget)
                .step_budget
            else
                .dead_end;
            const owned = try path.toOwnedSlice(self.allocator);
            const violation = self.pathViolation(facts, owned) catch |err| {
                self.allocator.free(owned);
                return err;
            };
            const keep = walls.keepCandidate(.{
                .hard_wall = hard,
                .violation = violation,
                .tolerance = goal.wall_tolerance,
                .minimum_feasibility = goal.minimum_feasibility_score,
                .feasibility = keep_feasibility,
            }) catch |err| {
                self.allocator.free(owned);
                return err;
            };
            candidates.append(self.allocator, .{
                .seed = start,
                .path = owned,
                .stop = stop,
                .hard_wall = hard,
                .violation = violation,
                .keep = keep,
            }) catch |err| {
                self.allocator.free(owned);
                return err;
            };
        }
        if (candidates.items.len == 0) {
            candidates.deinit(self.allocator);
            return .{
                .steps_taken = steps_taken,
                .step_budget = budget,
                .share_unchecked = goal.explore_budget_share == null,
            };
        }
        return .{
            .candidates = try candidates.toOwnedSlice(self.allocator),
            .steps_taken = steps_taken,
            .step_budget = budget,
            .unchecked = false,
            .share_unchecked = goal.explore_budget_share == null,
        };
    }

    /// Scores each candidate and tests only the survivors (Section 11.21).
    /// A survivor is a candidate the keep rule accepts. An unchecked or rejected
    /// candidate is left unrecorded. Novelty stays unchecked. Plausibility is
    /// scored only when the caller supplies relation matches, and that score
    /// does not decide survival. A survivor is stored only when the caller
    /// supplies a hypothesis that is already proposed for this goal or for no
    /// goal. Caller-supplied evidence is recorded on that hypothesis, which is
    /// then advanced at most twice. Acceptance stays on `acceptHypothesis`.
    /// The call draws no stream and writes no object, edge, or observation.
    pub fn criticReview(
        self: *KernelStore,
        tx: Transaction,
        view: View,
        goal_id: GoalId,
        candidates: []const CriticCandidate,
    ) !CriticReport {
        try self.checkTransaction(tx);
        const goal = (try self.getGoal(view, goal_id)) orelse return error.GoalNotFound;
        if (candidates.len == 0) return .{};

        var items: std.ArrayListUnmanaged(CriticItem) = .empty;
        errdefer items.deinit(self.allocator);
        const attribute_weight: ?f64 = if (goal.attribute_weight) |value| @floatCast(value) else null;
        for (candidates) |candidate| {
            const keep = try self.keepCandidate(view, goal_id, candidate.hard_wall, candidate.violation, candidate.feasibility);
            const plausibility: ?PlausibilityReport = if (candidate.relation_matches) |matches|
                try walls.relationalPlausibility(matches, candidate.attribute_matches, attribute_weight, candidate.largest_connected)
            else
                null;
            const survivor = keep.kept == true;
            var item: CriticItem = .{
                .keep = keep,
                .novelty = null,
                .plausibility = plausibility,
                .survivor = survivor,
            };
            if (survivor) {
                if (candidate.hypothesis == null) {
                    if (candidate.evidence.len > 0) return error.HypothesisRequired;
                } else {
                    const supplied = candidate.hypothesis.?;
                    if (!supplied.hypothesis or supplied.status != .proposed) return error.InvalidConclusion;
                    if (supplied.goal) |recorded| {
                        if (recorded != goal_id) return error.InvalidGoal;
                    }
                    var input = supplied;
                    input.goal = goal_id;
                    const id = try self.putConclusion(tx, input);
                    item.hypothesis = id;
                    item.status = .proposed;
                    if (candidate.evidence.len > 0) {
                        for (candidate.evidence) |piece| {
                            var evidence = piece;
                            evidence.conclusion = id;
                            _ = try self.recordHypothesisEvidence(tx, evidence);
                        }
                        const advanced = try self.advanceHypothesis(tx, id);
                        var status = advanced;
                        if (advanced == .tested) {
                            status = self.advanceHypothesis(tx, id) catch |err| switch (err) {
                                error.NothingToAdvance => advanced,
                                else => return err,
                            };
                        }
                        item.status = status;
                        item.tested = true;
                    }
                }
            }
            try items.append(self.allocator, item);
        }
        return .{ .items = try items.toOwnedSlice(self.allocator) };
    }

    /// Scores mapped relations at weight 1 and matched attributes at the weight
    /// recorded on the goal. A missing weight leaves attribute matches unchecked.
    /// The connected-structure bonus is reported unchecked. The goal must exist.
    pub fn scorePlausibility(
        self: *KernelStore,
        view: View,
        goal_id: GoalId,
        relation_matches: u32,
        attribute_matches: u32,
        largest_connected: u32,
    ) !PlausibilityReport {
        const goal = (try self.getGoal(view, goal_id)) orelse return error.GoalNotFound;
        const weight: ?f64 = if (goal.attribute_weight) |value| @floatCast(value) else null;
        return walls.relationalPlausibility(relation_matches, attribute_matches, weight, largest_connected);
    }

    /// How many visible base-graph objects in the caller-supplied reference group hold
    /// every named property at the named value. Similarity is not defined, so only this
    /// exact combination is counted. Overlay objects are not real entities and are not
    /// counted. The count is not turned into a weight.
    pub fn precedentCount(
        self: *KernelStore,
        view: View,
        group: []const ObjectId,
        combination: []const PropertyPair,
    ) !u32 {
        if (combination.len == 0) return error.InvalidPrecedent;
        var count: u32 = 0;
        for (group) |id| {
            try self.consumeView(&view);
            const active = try self.validateView(&view);
            const object = self.getVisibleObjectAtEpoch(active, id) catch |err| switch (err) {
                error.ObjectNotFound, error.WorldHidden, error.DeprecatedHidden, error.BelowConfidenceFloor => continue,
                else => return err,
            };
            if (object.world_id != 0 or object.fictional) continue;
            var matched = true;
            for (combination) |pair| {
                const property = (try self.getProperty(view, object.id, pair.key)) orelse {
                    matched = false;
                    break;
                };
                if (!std.mem.eql(u8, property.value, pair.value)) {
                    matched = false;
                    break;
                }
            }
            if (matched) count += 1;
        }
        return count;
    }

    pub const PrecedentReport = struct {
        /// Null when the goal records no reference group.
        count: ?u32,
        /// An empty group is unchecked. It is not reported as zero precedents.
        unchecked: bool,
    };

    /// Counts the goal's recorded reference group. An empty group stays unchecked
    /// so a story that names no biological group is not scored as unprecedented.
    /// Overlay objects stay excluded: a precedent is a real entity. The count is
    /// still exact and is not turned into a weight.
    pub fn precedentForGoal(
        self: *KernelStore,
        view: View,
        goal_id: GoalId,
        combination: []const PropertyPair,
    ) !PrecedentReport {
        const goal = (try self.getGoal(view, goal_id)) orelse return error.GoalNotFound;
        if (goal.reference_group.len == 0) return .{ .count = null, .unchecked = true };
        return .{
            .count = try self.precedentCount(view, goal.reference_group, combination),
            .unchecked = false,
        };
    }

    fn propertyExistsForWrite(self: *const KernelStore, object: ObjectId, key: []const u8) bool {
        for (self.pending_properties.items) |property| {
            if (property.source == object and std.mem.eql(u8, property.key, key)) return true;
        }
        const records = self.properties.get(object) orelse return false;
        for (records.items) |property| {
            if (std.mem.eql(u8, property.key, key)) return true;
        }
        return false;
    }

    fn checkDependencyLive(self: *const KernelStore, dependency: Dependency) !void {
        switch (dependency.kind) {
            .object, .outgoing, .property, .key_slot => {
                const object = self.objectForWrite(dependency.id) orelse return error.DependencyNotFound;
                if (object.status == .merged) return error.DependencyWithdrawn;
                if (dependency.kind == .property and !self.propertyExistsForWrite(dependency.id, dependency.key.?))
                    return error.DependencyNotFound;
            },
            .edge => {
                if (self.findEdge(dependency.id) == null) return error.DependencyNotFound;
                if (self.isEdgeHidden(dependency.id)) return error.DependencyWithdrawn;
            },
            .conclusion => {
                const target = self.conclusionForWrite(dependency.id) orelse return error.DependencyNotFound;
                if (target.status == .retired) return error.DependencyWithdrawn;
            },
            .derived => if (self.derivedForWrite(dependency.id) == null) return error.DependencyNotFound,
            .label => if (self.labelForWrite(dependency.id) == null) return error.DependencyNotFound,
        }
    }

    /// I8 at COMMIT. A new conclusion and every accepted version must list live
    /// dependencies in the post-commit state. An accepted version must also cover its
    /// plan and rest only on accepted, current conclusions.
    fn checkConclusionsAtCommit(self: *KernelStore) !void {
        for (self.pending_conclusions.items, 0..) |record, i| {
            const superseded = for (self.pending_conclusions.items[i + 1 ..]) |other| {
                if (other.id == record.id) break true;
            } else false;
            if (superseded or record.status == .retired) continue;
            const created = latestOf(ConclusionRecord, &.{}, &self.conclusion_versions, record.id) == null;
            if (created or record.status == .accepted) {
                for (record.dependencies) |dependency| try self.checkDependencyLive(dependency);
            }
            if (record.status != .accepted) continue;
            if (!conclusions.coversPlan(record)) return error.IncompleteDependencies;
            for (record.dependencies) |dependency| {
                if (dependency.kind != .conclusion) continue;
                const target = self.conclusionForWrite(dependency.id).?;
                if (target.status != .accepted) return error.UnacceptedDependency;
                if (target.stale) return error.StaleDependency;
            }
        }
    }

    fn prepareConclusions(self: *KernelStore) !void {
        self.pending_stale.clearRetainingCapacity();
        self.prepared_dependency_keys.clearRetainingCapacity();
        try reserveVersions(GoalRecord, self.allocator, &self.goal_versions, self.pending_goals.items);
        try reserveVersions(RunRecord, self.allocator, &self.run_versions, self.pending_runs.items);
        try reserveVersions(ConclusionRecord, self.allocator, &self.conclusion_versions, self.pending_conclusions.items);
        try self.computeStaleMarks();
        for (self.pending_stale.items) |id| {
            const latest = self.conclusionForWrite(id).?;
            _ = std.math.add(u32, latest.version, 1) catch return error.InvalidConclusion;
            const entry = try self.conclusion_versions.getOrPut(self.allocator, id);
            if (!entry.found_existing) entry.value_ptr.* = .empty;
            var count: usize = 1;
            for (self.pending_conclusions.items) |item| {
                if (item.id == id) count += 1;
            }
            try entry.value_ptr.ensureUnusedCapacity(self.allocator, count);
        }
        try self.prepareDependencyKeys();
    }

    /// The version a pending conclusion record replaces.
    fn conclusionBefore(self: *const KernelStore, position: usize) ?ConclusionRecord {
        const id = self.pending_conclusions.items[position].id;
        return latestOf(ConclusionRecord, self.pending_conclusions.items[0..position], &self.conclusion_versions, id);
    }

    /// Marks, transitively, the dependents of everything the pending transaction
    /// changes (Section 11.28). A new object version, a new property record for a key,
    /// an added or removed outgoing edge, an unlinked edge, and a changed conclusion
    /// each count as a change. A derived quantity counts when its center moves by
    /// more than `quantity_change_multiple` times the previous version's spread, or
    /// when its stored ratio-check result changes. A derived label counts when the
    /// recorded distribution changes. No descriptive word is compared.
    /// Marking does no recomputation.
    fn computeStaleMarks(self: *KernelStore) !void {
        var queue: std.ArrayListUnmanaged(Dependency) = .empty;
        defer queue.deinit(self.allocator);
        for (self.pending_objects.items) |record|
            try queue.append(self.allocator, .{ .kind = .object, .id = record.id });
        for (self.pending_edges.items) |record| {
            try queue.append(self.allocator, .{ .kind = .outgoing, .id = record.source });
            if (record.tombstone) try queue.append(self.allocator, .{ .kind = .edge, .id = record.target_edge_id.? });
        }
        for (self.pending_properties.items) |record|
            try queue.append(self.allocator, .{ .kind = .property, .id = record.source, .key = record.key });
        for (self.pending_conclusions.items, 0..) |record, position| {
            const prior = self.conclusionBefore(position) orelse continue;
            if (conclusions.isChange(prior, record))
                try queue.append(self.allocator, .{ .kind = .conclusion, .id = record.id });
        }
        // A wall that falls is a change to the fact it names. A hypothesis this same
        // transaction reopens because of that fall is the re-evaluation, so it is not
        // also marked stale. A wall that only falls from hard to soft recomputes its
        // score and does not mark dependents.
        for (self.pending_challenges.items) |challenge| {
            if (challenge.version > 1 and challenge.outcome == .fell)
                try queue.append(self.allocator, challenge.wall);
        }
        // Version 1 is the first record, not a change. The previous version is the
        // last committed one: the new version is still pending. The tolerance uses
        // that previous spread, which is the uncertainty dependents already relied on.
        // A stored check uses the discrete result. A percentile-only or foot-score
        // change that stays inside, outside, or unchecked does not mark.
        for (self.pending_derived.items) |record| {
            if (record.version == 1) continue;
            const previous = latestOf(DerivedQuantity, &.{}, &self.derived_versions, record.id) orelse continue;
            if (quantities.quantityMoved(previous.magnitude, previous.spread, record.magnitude) or
                quantities.ratioResultChanged(previous.ratio_result, record.ratio_result))
                try queue.append(self.allocator, .{ .kind = .derived, .id = record.id });
        }
        for (self.pending_labels.items) |record| {
            if (record.version == 1) continue;
            const previous = latestOf(DerivedLabel, &.{}, &self.label_versions, record.id) orelse continue;
            if (quantities.labelDistributionChanged(previous, record))
                try queue.append(self.allocator, .{ .kind = .label, .id = record.id });
        }
        var marked: std.AutoArrayHashMapUnmanaged(ConclusionId, void) = .empty;
        defer marked.deinit(self.allocator);
        while (queue.pop()) |dependency| {
            const key = try conclusions.formatKey(self.allocator, dependency);
            defer self.allocator.free(key);
            if (self.dependents.get(key)) |ids| {
                for (ids.items) |id| try self.markStale(id, dependency, &marked, &queue);
            }
            // New conclusions enter the reverse index only when they commit.
            for (self.pending_conclusions.items) |record| {
                if (record.version == 1) try self.markStale(record.id, dependency, &marked, &queue);
            }
        }
        try self.pending_stale.ensureTotalCapacity(self.allocator, marked.count());
        self.pending_stale.appendSliceAssumeCapacity(marked.keys());
        std.mem.sort(ConclusionId, self.pending_stale.items, {}, std.sort.asc(ConclusionId));
    }

    fn reopenedInsteadOfStale(self: *const KernelStore, id: ConclusionId, dependency: Dependency) bool {
        const latest = self.conclusionForWrite(id) orelse return false;
        const challenge_id = latest.reopened_by_challenge orelse return false;
        if (latest.status != .proposed) return false;
        const challenge = self.challengeForWrite(challenge_id) orelse return false;
        return challenge.outcome == .fell and challenge.wall.eql(dependency);
    }

    fn markStale(
        self: *KernelStore,
        id: ConclusionId,
        dependency: Dependency,
        marked: *std.AutoArrayHashMapUnmanaged(ConclusionId, void),
        queue: *std.ArrayListUnmanaged(Dependency),
    ) !void {
        if (marked.contains(id)) return;
        if (self.reopenedInsteadOfStale(id, dependency)) return;
        const latest = self.conclusionForWrite(id).?;
        // A conclusion that is already stale has already passed the mark upward.
        if (latest.status == .retired or latest.stale or !conclusions.listsDependency(latest, dependency)) return;
        try marked.put(self.allocator, id, {});
        try queue.append(self.allocator, .{ .kind = .conclusion, .id = id });
    }

    fn prepareDependencyKeys(self: *KernelStore) !void {
        var total: usize = 0;
        for (self.pending_conclusions.items) |record| {
            if (record.version == 1) total += record.dependencies.len;
        }
        try self.prepared_dependency_keys.ensureTotalCapacity(self.allocator, total);
        var counts: std.StringHashMapUnmanaged(usize) = .empty;
        defer counts.deinit(self.allocator);
        for (self.pending_conclusions.items) |record| {
            if (record.version != 1) continue;
            for (record.dependencies) |dependency| {
                const formatted = try conclusions.formatKey(self.allocator, dependency);
                defer self.allocator.free(formatted);
                const key = self.dependents.getKey(formatted) orelse key: {
                    const owned = try self.dupe(formatted);
                    try self.dependents.putNoClobber(self.allocator, owned, .empty);
                    break :key owned;
                };
                const count = try counts.getOrPut(self.allocator, key);
                count.value_ptr.* = if (count.found_existing) count.value_ptr.* + 1 else 1;
                try self.dependents.getPtr(key).?.ensureUnusedCapacity(self.allocator, count.value_ptr.*);
                self.prepared_dependency_keys.appendAssumeCapacity(key);
            }
        }
    }

    fn labeled(record: ConclusionRecord) ConclusionView {
        return .{ .record = record, .freshness = if (record.stale) .stale else .current };
    }

    /// The conclusion as of the view's epoch, always with its freshness label (I9).
    /// World and confidence-floor filters apply to objects and edges, not conclusions.
    pub fn getConclusion(self: *KernelStore, view: View, id: ConclusionId) !?ConclusionView {
        try self.consumeView(&view);
        const record = versionAtEpoch(ConclusionRecord, &self.conclusion_versions, id, view.epoch) orelse return null;
        return labeled(record);
    }

    fn sortedConclusionIds(self: *KernelStore) ![]ConclusionId {
        const ids = try self.allocator.alloc(ConclusionId, self.conclusion_versions.count());
        var it = self.conclusion_versions.keyIterator();
        var i: usize = 0;
        while (it.next()) |id| : (i += 1) ids[i] = id.*;
        std.mem.sort(ConclusionId, ids, {}, std.sort.asc(ConclusionId));
        return ids;
    }

    /// Conclusions at the view's epoch in identifier order, each labeled. Stale and
    /// retired conclusions are left out unless requested. Each conclusion examined
    /// costs one operation.
    pub fn listConclusions(
        self: *KernelStore,
        view: View,
        options: ConclusionListOptions,
    ) !std.ArrayListUnmanaged(ConclusionView) {
        _ = try self.validateView(&view);
        const ids = try self.sortedConclusionIds();
        defer self.allocator.free(ids);
        var result: std.ArrayListUnmanaged(ConclusionView) = .empty;
        errdefer result.deinit(self.allocator);
        for (ids) |id| {
            try self.consumeView(&view);
            const record = versionAtEpoch(ConclusionRecord, &self.conclusion_versions, id, view.epoch) orelse continue;
            if (record.stale and !options.include_stale) continue;
            if (record.status == .retired and !options.include_retired) continue;
            try result.append(self.allocator, labeled(record));
        }
        return result;
    }

    /// Unretired conclusions at the view's epoch whose plan answers the question, in
    /// identifier order, each with its freshness label (I9). Stale ones are included so
    /// the caller can report them as stale. Each conclusion examined costs one operation.
    pub fn findConclusions(
        self: *KernelStore,
        view: View,
        question: ConclusionQuestion,
    ) !std.ArrayListUnmanaged(ConclusionView) {
        _ = try self.validateView(&view);
        const ids = try self.sortedConclusionIds();
        defer self.allocator.free(ids);
        var result: std.ArrayListUnmanaged(ConclusionView) = .empty;
        errdefer result.deinit(self.allocator);
        for (ids) |id| {
            try self.consumeView(&view);
            const record = versionAtEpoch(ConclusionRecord, &self.conclusion_versions, id, view.epoch) orelse continue;
            if (record.status == .retired or !question.matches(record.plan)) continue;
            try result.append(self.allocator, labeled(record));
        }
        return result;
    }

    /// Counts one use of a conclusion that exists at the view's epoch. Usage is a
    /// statistic, not a write: it is not a journal frame and no view observes it, and
    /// it orders the stale queue (Section 11.28). A durable store rewrites the sidecar
    /// immediately, because deinit cannot report a failed flush. It costs no operation,
    /// because the caller has already read the conclusion through the view.
    pub fn recordConclusionUse(self: *KernelStore, view: View, id: ConclusionId) !void {
        _ = try self.validateView(&view);
        if (versionAtEpoch(ConclusionRecord, &self.conclusion_versions, id, view.epoch) == null)
            return error.ConclusionNotFound;
        const entry = try self.conclusion_usage.getOrPut(self.allocator, id);
        const previous: ?ConclusionUsage = if (entry.found_existing) entry.value_ptr.* else null;
        if (!entry.found_existing) entry.value_ptr.* = .{};
        entry.value_ptr.uses +|= 1;
        entry.value_ptr.last_epoch = @max(entry.value_ptr.last_epoch, view.epoch);
        self.persistUsage() catch |err| {
            if (previous) |prior| {
                entry.value_ptr.* = prior;
            } else {
                _ = self.conclusion_usage.remove(id);
            }
            return err;
        };
    }

    /// Loads the usage sidecar after replay. An empty file means no uses. A conclusion
    /// that the journal does not contain is dropped. The file is rewritten when that
    /// happens so the next open matches memory.
    fn loadUsage(self: *KernelStore) !void {
        const file = self.usage_file orelse return;
        try file.seekTo(0);
        const end = try file.getEndPos();
        if (end == 0) return;
        const bytes = try self.allocator.alloc(u8, end);
        defer self.allocator.free(bytes);
        const read = try file.readAll(bytes);
        if (read != end or !std.mem.startsWith(u8, bytes, "SMU1\n")) return error.InvalidUsage;
        var dropped = false;
        var lines = std.mem.splitScalar(u8, bytes, '\n');
        _ = lines.next();
        while (lines.next()) |line| {
            if (line.len == 0) continue;
            const parsed = try parseUsageLine(line);
            if (!self.conclusion_versions.contains(parsed.id)) {
                dropped = true;
                continue;
            }
            if (self.conclusion_usage.contains(parsed.id)) return error.InvalidUsage;
            try self.conclusion_usage.put(self.allocator, parsed.id, .{
                .uses = parsed.uses,
                .last_epoch = parsed.epoch,
            });
        }
        try file.seekTo(end);
        if (dropped) try self.persistUsage();
    }

    fn parseUsageLine(line: []const u8) !struct { id: ConclusionId, uses: u64, epoch: u64 } {
        var parts = std.mem.tokenizeAny(u8, line, " \t");
        const id_text = parts.next() orelse return error.InvalidUsage;
        const uses_text = parts.next() orelse return error.InvalidUsage;
        const epoch_text = parts.next() orelse return error.InvalidUsage;
        if (parts.next() != null) return error.InvalidUsage;
        const id = std.fmt.parseInt(ConclusionId, id_text, 10) catch return error.InvalidUsage;
        const uses = std.fmt.parseInt(u64, uses_text, 10) catch return error.InvalidUsage;
        const epoch = std.fmt.parseInt(u64, epoch_text, 10) catch return error.InvalidUsage;
        if (id == 0) return error.InvalidUsage;
        return .{ .id = id, .uses = uses, .epoch = epoch };
    }

    /// Rewrites the sidecar from memory. Identifier order keeps the file stable.
    fn persistUsage(self: *KernelStore) !void {
        const file = self.usage_file orelse return;
        const ids = try self.allocator.alloc(ConclusionId, self.conclusion_usage.count());
        defer self.allocator.free(ids);
        var index: usize = 0;
        var it = self.conclusion_usage.keyIterator();
        while (it.next()) |id| : (index += 1) ids[index] = id.*;
        std.mem.sort(ConclusionId, ids, {}, std.sort.asc(ConclusionId));
        var bytes: std.ArrayListUnmanaged(u8) = .empty;
        defer bytes.deinit(self.allocator);
        try bytes.appendSlice(self.allocator, "SMU1\n");
        for (ids) |id| {
            const usage = self.conclusion_usage.get(id).?;
            try bytes.print(self.allocator, "{d} {d} {d}\n", .{ id, usage.uses, usage.last_epoch });
        }
        try file.seekTo(0);
        try file.writeAll(bytes.items);
        try file.setEndPos(bytes.items.len);
        try file.sync();
    }

    /// Counts one access of an object visible at the view's epoch. The count is a
    /// statistic, not a write: it is not a journal frame, it does not move the
    /// epoch, and a pinned view does not observe it. A merged identifier counts
    /// the survivor that the read resolves to. A hidden object is not counted.
    /// The recorded time is the view epoch. These counts do not choose a working set.
    pub fn recordObjectUse(self: *KernelStore, view: View, id: ObjectId) !void {
        const active = try self.validateView(&view);
        const visible = try self.getVisibleObjectAtEpoch(active, id);
        const entry = try self.object_usage.getOrPut(self.allocator, visible.id);
        const previous: ?ObjectUsage = if (entry.found_existing) entry.value_ptr.* else null;
        if (!entry.found_existing) entry.value_ptr.* = .{};
        entry.value_ptr.uses +|= 1;
        entry.value_ptr.last_epoch = @max(entry.value_ptr.last_epoch, active.epoch);
        self.persistObjectUsage() catch |err| {
            if (previous) |prior| {
                entry.value_ptr.* = prior;
            } else {
                _ = self.object_usage.remove(visible.id);
            }
            return err;
        };
    }

    /// The access count of a committed object. An object that has not been counted
    /// returns zeros. An unknown identifier is rejected.
    pub fn objectUsage(self: *const KernelStore, id: ObjectId) !ObjectUsage {
        if (!self.object_versions.contains(id)) return error.ObjectNotFound;
        return self.object_usage.get(id) orelse .{};
    }

    /// Reports a working set for this view (Section 11.7). The size is the caller
    /// argument and is not stored. A hidden object is not a resident. A merged
    /// identifier is the survivor, once. The statistics are the access count and
    /// the access epoch already recorded. The call does not record a use, does
    /// not move the epoch, and does not write the journal. No storage engine is
    /// selected: the report names who would stay and who would leave.
    pub fn selectWorkingSet(
        self: *KernelStore,
        view: View,
        capacity: usize,
        policy: WorkingSetPolicy,
    ) !WorkingSet {
        const active = try self.validateView(&view);
        const Rank = struct { id: ObjectId, uses: u64, last_epoch: Epoch };
        var ranks: std.ArrayListUnmanaged(Rank) = .empty;
        defer ranks.deinit(self.allocator);
        var seen: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
        defer seen.deinit(self.allocator);
        var ids = self.object_versions.keyIterator();
        while (ids.next()) |id| {
            const record = self.getVisibleObjectAtEpoch(active, id.*) catch |err| switch (err) {
                error.ObjectNotFound, error.WorldHidden, error.DeprecatedHidden, error.BelowConfidenceFloor => continue,
                else => return err,
            };
            const entry = try seen.getOrPut(self.allocator, record.id);
            if (entry.found_existing) continue;
            const usage = self.object_usage.get(record.id) orelse ObjectUsage{};
            try ranks.append(self.allocator, .{
                .id = record.id,
                .uses = usage.uses,
                .last_epoch = usage.last_epoch,
            });
        }
        std.mem.sort(Rank, ranks.items, policy, struct {
            fn lessThan(which: WorkingSetPolicy, a: Rank, b: Rank) bool {
                switch (which) {
                    .least_recent => if (a.last_epoch != b.last_epoch) return a.last_epoch > b.last_epoch,
                    .least_frequent => if (a.uses != b.uses) return a.uses > b.uses,
                }
                return a.id < b.id;
            }
        }.lessThan);
        var ordered: std.ArrayListUnmanaged(ObjectId) = .empty;
        defer ordered.deinit(self.allocator);
        try ordered.ensureTotalCapacity(self.allocator, ranks.items.len);
        for (ranks.items) |rank| ordered.appendAssumeCapacity(rank.id);
        const keep = @min(capacity, ordered.items.len);
        const retained = try self.allocator.alloc(ObjectId, keep);
        errdefer self.allocator.free(retained);
        @memcpy(retained, ordered.items[0..keep]);
        const leave = ordered.items.len - keep;
        const released = try self.allocator.alloc(ObjectId, leave);
        for (0..leave) |index| released[index] = ordered.items[ordered.items.len - 1 - index];
        return .{ .retained = retained, .released = released };
    }

    fn loadObjectUsage(self: *KernelStore) !void {
        const file = self.object_usage_file orelse return;
        try file.seekTo(0);
        const end = try file.getEndPos();
        if (end == 0) return;
        const bytes = try self.allocator.alloc(u8, end);
        defer self.allocator.free(bytes);
        const read = try file.readAll(bytes);
        if (read != end or !std.mem.startsWith(u8, bytes, "SMO1\n")) return error.InvalidUsage;
        var dropped = false;
        var lines = std.mem.splitScalar(u8, bytes, '\n');
        _ = lines.next();
        while (lines.next()) |line| {
            if (line.len == 0) continue;
            const parsed = try parseUsageLine(line);
            if (!self.object_versions.contains(parsed.id)) {
                dropped = true;
                continue;
            }
            if (self.object_usage.contains(parsed.id)) return error.InvalidUsage;
            try self.object_usage.put(self.allocator, parsed.id, .{
                .uses = parsed.uses,
                .last_epoch = parsed.epoch,
            });
        }
        try file.seekTo(end);
        if (dropped) try self.persistObjectUsage();
    }

    fn persistObjectUsage(self: *KernelStore) !void {
        const file = self.object_usage_file orelse return;
        const ids = try self.allocator.alloc(ObjectId, self.object_usage.count());
        defer self.allocator.free(ids);
        var index: usize = 0;
        var it = self.object_usage.keyIterator();
        while (it.next()) |id| : (index += 1) ids[index] = id.*;
        std.mem.sort(ObjectId, ids, {}, std.sort.asc(ObjectId));
        var bytes: std.ArrayListUnmanaged(u8) = .empty;
        defer bytes.deinit(self.allocator);
        try bytes.appendSlice(self.allocator, "SMO1\n");
        for (ids) |id| {
            const usage = self.object_usage.get(id).?;
            try bytes.print(self.allocator, "{d} {d} {d}\n", .{ id, usage.uses, usage.last_epoch });
        }
        try file.seekTo(0);
        try file.writeAll(bytes.items);
        try file.setEndPos(bytes.items.len);
        try file.sync();
    }

    /// The re-evaluation queue at the view's epoch (Section 11.28): stale, unretired
    /// conclusions in an order set by usage, confidence, and depth. Re-evaluation needs
    /// current conclusion dependencies, so a conclusion always follows every queued
    /// conclusion it depends on. Among the conclusions whose queued dependencies are
    /// already placed, the highest demand comes first, then the highest confidence,
    /// then the shallowest chain of conclusion dependencies, then the lowest
    /// identifier. Demand is the most uses of the conclusion or of any queued
    /// conclusion that waits on it. Each conclusion examined costs one operation.
    pub fn staleQueue(self: *KernelStore, view: View) !std.ArrayListUnmanaged(StaleEntry) {
        _ = try self.validateView(&view);
        const ids = try self.sortedConclusionIds();
        defer self.allocator.free(ids);
        var depths: std.AutoHashMapUnmanaged(ConclusionId, u32) = .empty;
        defer depths.deinit(self.allocator);
        var queued: std.ArrayListUnmanaged(StaleEntry) = .empty;
        defer queued.deinit(self.allocator);
        var records: std.ArrayListUnmanaged(ConclusionRecord) = .empty;
        defer records.deinit(self.allocator);
        var positions: std.AutoHashMapUnmanaged(ConclusionId, usize) = .empty;
        defer positions.deinit(self.allocator);
        // Dependencies have smaller identifiers, so one ascending pass finds each depth.
        for (ids) |id| {
            try self.consumeView(&view);
            const record = versionAtEpoch(ConclusionRecord, &self.conclusion_versions, id, view.epoch) orelse continue;
            var depth: u32 = 0;
            for (record.dependencies) |dependency| {
                if (dependency.kind != .conclusion) continue;
                depth = @max(depth, (depths.get(dependency.id) orelse 0) + 1);
            }
            try depths.put(self.allocator, id, depth);
            if (record.stale and record.status != .retired) {
                const uses = if (self.conclusion_usage.get(id)) |usage| usage.uses else 0;
                try positions.put(self.allocator, id, queued.items.len);
                try queued.append(self.allocator, .{ .id = id, .depth = depth, .confidence = record.confidence.value, .uses = uses, .demand = uses });
                try records.append(self.allocator, record);
            }
        }
        // Dependents have larger identifiers, so one descending pass passes each
        // conclusion's final demand down to its queued dependencies, counts the queued
        // conclusions each one waits on, and counts each one's queued dependents.
        const blockers = try self.allocator.alloc(u32, queued.items.len);
        defer self.allocator.free(blockers);
        @memset(blockers, 0);
        const starts = try self.allocator.alloc(usize, queued.items.len + 1);
        defer self.allocator.free(starts);
        @memset(starts, 0);
        var index = queued.items.len;
        while (index > 0) {
            index -= 1;
            try checkTimeBudget(&view);
            for (records.items[index].dependencies) |dependency| {
                if (dependency.kind != .conclusion) continue;
                const position = positions.get(dependency.id) orelse continue;
                queued.items[position].demand = @max(queued.items[position].demand, queued.items[index].demand);
                blockers[index] += 1;
                starts[position + 1] += 1;
            }
        }
        // The queued dependents of queued conclusion p are dependents[starts[p]..starts[p + 1]].
        for (1..starts.len) |slot| starts[slot] += starts[slot - 1];
        const dependents = try self.allocator.alloc(usize, starts[queued.items.len]);
        defer self.allocator.free(dependents);
        const fill = try self.allocator.dupe(usize, starts[0..queued.items.len]);
        defer self.allocator.free(fill);
        for (records.items, 0..) |record, dependent| {
            for (record.dependencies) |dependency| {
                if (dependency.kind != .conclusion) continue;
                const position = positions.get(dependency.id) orelse continue;
                dependents[fill[position]] = dependent;
                fill[position] += 1;
            }
        }
        var ready = std.PriorityQueue(usize, []const StaleEntry, compareStale).init(self.allocator, queued.items);
        defer ready.deinit();
        for (blockers, 0..) |waiting, position| {
            if (waiting == 0) try ready.add(position);
        }
        var result: std.ArrayListUnmanaged(StaleEntry) = .empty;
        errdefer result.deinit(self.allocator);
        try result.ensureTotalCapacity(self.allocator, queued.items.len);
        while (ready.removeOrNull()) |chosen| {
            try checkTimeBudget(&view);
            result.appendAssumeCapacity(queued.items[chosen]);
            for (dependents[starts[chosen]..starts[chosen + 1]]) |dependent| {
                blockers[dependent] -= 1;
                if (blockers[dependent] == 0) try ready.add(dependent);
            }
        }
        std.debug.assert(result.items.len == queued.items.len);
        return result;
    }

    fn compareStale(entries: []const StaleEntry, a: usize, b: usize) std.math.Order {
        if (rankedBefore(entries[a], entries[b])) return .lt;
        if (rankedBefore(entries[b], entries[a])) return .gt;
        return .eq;
    }

    fn rankedBefore(a: StaleEntry, b: StaleEntry) bool {
        if (a.demand != b.demand) return a.demand > b.demand;
        if (a.confidence != b.confidence) return a.confidence > b.confidence;
        if (a.depth != b.depth) return a.depth < b.depth;
        return a.id < b.id;
    }

    fn prepareDelta(self: *KernelStore, index: *EdgeIndex, object: ObjectId, direction: Direction) !void {
        const entry = try index.getOrPut(self.allocator, object);
        if (!entry.found_existing) entry.value_ptr.* = .empty;
        if (entry.value_ptr.items.len == 0) try entry.value_ptr.append(self.allocator, .{ .from_epoch = 0 });
        var count: usize = 0;
        for (self.pending_edges.items) |item| {
            if (indexKey(item, direction) == object) count += 1;
        }
        const version = &entry.value_ptr.items[entry.value_ptr.items.len - 1];
        try version.delta.ensureUnusedCapacity(self.allocator, count);
    }

    fn appendFrame(self: *KernelStore, bytes: *std.ArrayListUnmanaged(u8), entry: JournalEntry) !void {
        const payload = try std.json.Stringify.valueAlloc(self.allocator, entry, .{});
        defer self.allocator.free(payload);
        if (payload.len > max_journal_frame) return error.JournalFrameTooLarge;
        var header: [16]u8 = undefined;
        @memcpy(header[0..4], "SMJ1");
        std.mem.writeInt(u32, header[4..8], @intCast(payload.len), .little);
        std.mem.writeInt(u32, header[8..12], std.hash.Crc32.hash(payload), .little);
        std.mem.writeInt(u32, header[12..16], std.hash.Crc32.hash(header[0..12]), .little);
        try bytes.appendSlice(self.allocator, &header);
        try bytes.appendSlice(self.allocator, payload);
    }

    fn encodeConclusionsAndEvidence(self: *KernelStore, bytes: *std.ArrayListUnmanaged(u8), id: u64) !void {
        var conclusion_index: usize = 0;
        var evidence_index: usize = 0;
        var challenge_index: usize = 0;
        while (conclusion_index < self.pending_conclusions.items.len or
            evidence_index < self.pending_evidence.items.len or
            challenge_index < self.pending_challenges.items.len)
        {
            const conclusion_seq = if (conclusion_index < self.pending_conclusion_order.items.len)
                self.pending_conclusion_order.items[conclusion_index]
            else
                std.math.maxInt(u32);
            const evidence_seq = if (evidence_index < self.pending_evidence_order.items.len)
                self.pending_evidence_order.items[evidence_index]
            else
                std.math.maxInt(u32);
            const challenge_seq = if (challenge_index < self.pending_challenge_order.items.len)
                self.pending_challenge_order.items[challenge_index]
            else
                std.math.maxInt(u32);
            if (challenge_seq <= evidence_seq and challenge_seq <= conclusion_seq) {
                try self.appendFrame(bytes, .{
                    .kind = .wall_challenge,
                    .transaction = id,
                    .wall_challenge = self.pending_challenges.items[challenge_index],
                });
                challenge_index += 1;
            } else if (evidence_seq < conclusion_seq) {
                try self.appendFrame(bytes, .{
                    .kind = .hypothesis_evidence,
                    .transaction = id,
                    .hypothesis_evidence = self.pending_evidence.items[evidence_index],
                });
                evidence_index += 1;
            } else {
                try self.appendFrame(bytes, .{
                    .kind = .conclusion,
                    .transaction = id,
                    .conclusion = self.pending_conclusions.items[conclusion_index],
                });
                conclusion_index += 1;
            }
        }
    }

    fn encodeTransaction(self: *KernelStore, id: u64, epoch: Epoch) ![]u8 {
        var bytes: std.ArrayListUnmanaged(u8) = .empty;
        errdefer bytes.deinit(self.allocator);
        try self.appendFrame(&bytes, .{ .kind = .begin, .transaction = id });
        for (self.pending_provenance.items) |record|
            try self.appendFrame(&bytes, .{ .kind = .provenance, .transaction = id, .provenance = record });
        for (self.pending_objects.items) |record|
            try self.appendFrame(&bytes, .{ .kind = .object, .transaction = id, .object = record });
        for (self.pending_edges.items) |record|
            try self.appendFrame(&bytes, .{ .kind = .edge, .transaction = id, .edge = record });
        for (self.pending_keys.items) |record|
            try self.appendFrame(&bytes, .{ .kind = .key_definition, .transaction = id, .key_definition = record });
        for (self.pending_conversions.items) |record|
            try self.appendFrame(&bytes, .{ .kind = .unit_conversion, .transaction = id, .unit_conversion = record });
        for (self.pending_observations.items) |record|
            try self.appendFrame(&bytes, .{ .kind = .observation, .transaction = id, .observation = record });
        for (self.pending_derived.items) |record|
            try self.appendFrame(&bytes, .{ .kind = .derived_quantity, .transaction = id, .derived_quantity = record });
        for (self.pending_properties.items) |record|
            try self.appendFrame(&bytes, .{ .kind = .property, .transaction = id, .property = record });
        for (self.pending_goals.items) |record|
            try self.appendFrame(&bytes, .{ .kind = .goal, .transaction = id, .goal = record });
        for (self.pending_runs.items) |record|
            try self.appendFrame(&bytes, .{ .kind = .run, .transaction = id, .run = record });
        try self.encodeConclusionsAndEvidence(&bytes, id);
        for (self.pending_world_rules.items) |record|
            try self.appendFrame(&bytes, .{ .kind = .world_rule, .transaction = id, .world_rule = record });
        for (self.pending_labels.items) |record|
            try self.appendFrame(&bytes, .{ .kind = .derived_label, .transaction = id, .derived_label = record });
        for (self.pending_stale.items) |conclusion|
            try self.appendFrame(&bytes, .{ .kind = .stale_mark, .transaction = id, .stale_mark = conclusion });
        try self.appendFrame(&bytes, .{ .kind = .commit, .transaction = id, .epoch = epoch });
        return bytes.toOwnedSlice(self.allocator);
    }

    fn replayJournal(self: *KernelStore) !void {
        const file = self.journal_file.?;
        try file.seekTo(0);
        var offset: u64 = 0;
        var last_commit: u64 = 0;
        var last_transaction: u64 = 0;
        var staged_next_edge: EdgeId = self.next_edge;
        var staged_next_provenance: ProvenanceId = self.next_provenance;
        var staged_next_observation: ObservationId = self.next_observation;
        var staged_next_derived: DerivedQuantityId = self.next_derived;
        var staged_next_evidence: EvidenceId = self.next_evidence;
        var staged_next_challenge: ChallengeId = self.next_challenge;
        var staged_next_world_rule: WorldRuleId = self.next_world_rule;
        var staged_next_label: DerivedLabelId = self.next_derived_label;
        var committed_counters = [3]u64{ self.next_goal, self.next_run, self.next_conclusion };
        var replay_marks: std.ArrayListUnmanaged(ConclusionId) = .empty;
        defer replay_marks.deinit(self.allocator);
        while (true) {
            var header: [16]u8 = undefined;
            const header_len = try file.readAll(&header);
            if (header_len == 0) break;
            if (header_len < header.len) break;
            offset += header.len;
            if (!std.mem.eql(u8, header[0..4], "SMJ1") or
                std.hash.Crc32.hash(header[0..12]) != std.mem.readInt(u32, header[12..16], .little))
                return error.JournalChecksumMismatch;
            const length = std.mem.readInt(u32, header[4..8], .little);
            if (length == 0 or length > max_journal_frame) return error.InvalidJournal;
            const payload = try self.allocator.alloc(u8, length);
            defer self.allocator.free(payload);
            const read = try file.readAll(payload);
            if (read < length) break;
            offset += length;
            if (std.hash.Crc32.hash(payload) != std.mem.readInt(u32, header[8..12], .little))
                return error.JournalChecksumMismatch;
            var parsed = std.json.parseFromSlice(JournalEntry, self.allocator, payload, .{}) catch |err| switch (err) {
                error.OutOfMemory => return error.OutOfMemory,
                else => return error.InvalidJournal,
            };
            defer parsed.deinit();
            const entry = parsed.value;
            if (entry.kind != .segment_swap and entry.swap != null) return error.InvalidJournal;
            if (entry.kind != .key_definition and entry.key_definition != null) return error.InvalidJournal;
            if (entry.kind != .provenance and entry.provenance != null) return error.InvalidJournal;
            if (entry.kind != .goal and entry.goal != null) return error.InvalidJournal;
            if (entry.kind != .run and entry.run != null) return error.InvalidJournal;
            if (entry.kind != .conclusion and entry.conclusion != null) return error.InvalidJournal;
            if (entry.kind != .stale_mark and entry.stale_mark != null) return error.InvalidJournal;
            if (entry.kind != .unit_conversion and entry.unit_conversion != null) return error.InvalidJournal;
            if (entry.kind != .observation and entry.observation != null) return error.InvalidJournal;
            if (entry.kind != .derived_quantity and entry.derived_quantity != null) return error.InvalidJournal;
            if (entry.kind != .hypothesis_evidence and entry.hypothesis_evidence != null) return error.InvalidJournal;
            if (entry.kind != .wall_challenge and entry.wall_challenge != null) return error.InvalidJournal;
            if (entry.kind != .world_rule and entry.world_rule != null) return error.InvalidJournal;
            if (entry.kind != .derived_label and entry.derived_label != null) return error.InvalidJournal;
            switch (entry.kind) {
                .begin => {
                    if (self.active_transaction != null or entry.transaction <= last_transaction or
                        entry.transaction == std.math.maxInt(u64) or entry.epoch != 0 or
                        entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    self.active_transaction = entry.transaction;
                    staged_next_edge = self.next_edge;
                    staged_next_provenance = self.next_provenance;
                    staged_next_observation = self.next_observation;
                    staged_next_derived = self.next_derived;
                    staged_next_evidence = self.next_evidence;
                    staged_next_challenge = self.next_challenge;
                    staged_next_world_rule = self.next_world_rule;
                    staged_next_label = self.next_derived_label;
                    committed_counters = .{ self.next_goal, self.next_run, self.next_conclusion };
                    replay_marks.clearRetainingCapacity();
                },
                .goal, .run, .conclusion, .stale_mark => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    const staged = switch (entry.kind) {
                        .goal => self.stageGoal(entry.goal orelse return error.InvalidJournal),
                        .run => self.stageRun(entry.run orelse return error.InvalidJournal),
                        .conclusion => self.stageConclusion(entry.conclusion orelse return error.InvalidJournal),
                        else => replay_marks.append(self.allocator, entry.stale_mark orelse return error.InvalidJournal),
                    };
                    staged catch |err| switch (err) {
                        error.OutOfMemory, error.ProvenanceRequired => return err,
                        else => return error.InvalidJournal,
                    };
                },
                .object => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    var record = entry.object orelse return error.InvalidJournal;
                    if (record.id == 0 or record.id == std.math.maxInt(u64) or record.creation_epoch != 0)
                        return error.InvalidJournal;
                    self.validateObjectRecord(record) catch |err| switch (err) {
                        error.ProvenanceRequired => return err,
                        else => return error.InvalidJournal,
                    };
                    record.name = try self.dupe(record.name);
                    record.description = try self.dupe(record.description);
                    record.labels = try self.dupeLabels(record.labels);
                    try self.pending_objects.append(self.allocator, record);
                },
                .edge => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.object != null or entry.property != null)
                        return error.InvalidJournal;
                    const record = entry.edge orelse return error.InvalidJournal;
                    if (record.id == 0 or record.id == std.math.maxInt(u64) or record.creation_epoch != 0 or
                        record.id < staged_next_edge)
                        return error.InvalidJournal;
                    staged_next_edge = record.id + 1;
                    self.validateEdgeRecord(record) catch |err| switch (err) {
                        error.OutOfMemory, error.ProvenanceRequired => return err,
                        else => return error.InvalidJournal,
                    };
                    try self.pending_edges.append(self.allocator, record);
                },
                .property => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.object != null or entry.edge != null)
                        return error.InvalidJournal;
                    const record = entry.property orelse return error.InvalidJournal;
                    if (record.creation_epoch != 0) return error.InvalidJournal;
                    self.stageProperty(.{ .id = entry.transaction }, record) catch |err| switch (err) {
                        error.OutOfMemory, error.ProvenanceRequired => return err,
                        else => return error.InvalidJournal,
                    };
                },
                .key_definition => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    const definition = entry.key_definition orelse return error.InvalidJournal;
                    if (definition.creation_epoch != 0) return error.InvalidJournal;
                    self.registerKey(.{ .id = entry.transaction }, definition) catch |err| switch (err) {
                        error.OutOfMemory => return err,
                        else => return error.InvalidJournal,
                    };
                },
                .provenance => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    var record = entry.provenance orelse return error.InvalidJournal;
                    if (record.creation_epoch != 0 or record.id < staged_next_provenance or
                        record.id == std.math.maxInt(u64) or !hasText(record.source)) return error.InvalidJournal;
                    staged_next_provenance = record.id + 1;
                    record.source = try self.dupe(record.source);
                    record.detail = try self.dupe(record.detail);
                    try self.pending_provenance.append(self.allocator, record);
                },
                .unit_conversion => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    const record = entry.unit_conversion orelse return error.InvalidJournal;
                    if (record.creation_epoch != 0) return error.InvalidJournal;
                    self.stageUnitConversion(.{ .id = entry.transaction }, record) catch |err| switch (err) {
                        error.OutOfMemory => return err,
                        else => return error.InvalidJournal,
                    };
                },
                .observation => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    const record = entry.observation orelse return error.InvalidJournal;
                    if (record.creation_epoch != 0 or record.id == 0 or record.id == std.math.maxInt(u64) or
                        record.id < staged_next_observation)
                        return error.InvalidJournal;
                    staged_next_observation = record.id + 1;
                    self.stageObservationRecord(.{ .id = entry.transaction }, record) catch |err| switch (err) {
                        error.OutOfMemory => return err,
                        else => return error.InvalidJournal,
                    };
                },
                .derived_quantity => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    const record = entry.derived_quantity orelse return error.InvalidJournal;
                    if (record.creation_epoch != 0 or record.id == 0 or record.id == std.math.maxInt(u64))
                        return error.InvalidJournal;
                    if (record.version == 1) {
                        if (record.id < staged_next_derived) return error.InvalidJournal;
                        staged_next_derived = record.id + 1;
                    } else if (self.derivedForWrite(record.id) == null) {
                        return error.InvalidJournal;
                    }
                    self.rejectDerivedMismatch(record) catch |err| switch (err) {
                        error.OutOfMemory => return err,
                        else => return error.InvalidJournal,
                    };
                    self.stageDerivedRecord(.{ .id = entry.transaction }, record) catch |err| switch (err) {
                        error.OutOfMemory => return err,
                        else => return error.InvalidJournal,
                    };
                },
                .hypothesis_evidence => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    const record = entry.hypothesis_evidence orelse return error.InvalidJournal;
                    if (record.creation_epoch != 0 or record.id == 0 or record.id == std.math.maxInt(u64) or
                        record.id < staged_next_evidence) return error.InvalidJournal;
                    staged_next_evidence = record.id + 1;
                    self.stageEvidence(record) catch |err| switch (err) {
                        error.OutOfMemory => return err,
                        else => return error.InvalidJournal,
                    };
                },
                .wall_challenge => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    const record = entry.wall_challenge orelse return error.InvalidJournal;
                    if (record.creation_epoch != 0 or record.id == 0 or record.id == std.math.maxInt(u64))
                        return error.InvalidJournal;
                    if (record.version == 1) {
                        if (record.id < staged_next_challenge) return error.InvalidJournal;
                        staged_next_challenge = record.id + 1;
                    } else if (self.challengeForWrite(record.id) == null) {
                        return error.InvalidJournal;
                    }
                    self.stageChallenge(record) catch |err| switch (err) {
                        error.OutOfMemory => return err,
                        else => return error.InvalidJournal,
                    };
                },
                .world_rule => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    const record = entry.world_rule orelse return error.InvalidJournal;
                    if (record.id < staged_next_world_rule) return error.InvalidJournal;
                    staged_next_world_rule = record.id + 1;
                    self.stageWorldRule(record) catch |err| switch (err) {
                        error.OutOfMemory => return err,
                        else => return error.InvalidJournal,
                    };
                },
                .derived_label => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        entry.epoch != 0 or entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    const record = entry.derived_label orelse return error.InvalidJournal;
                    if (record.creation_epoch != 0 or record.id == 0 or record.id == std.math.maxInt(u64))
                        return error.InvalidJournal;
                    if (record.version == 1) {
                        if (record.id < staged_next_label) return error.InvalidJournal;
                        staged_next_label = record.id + 1;
                    } else if (self.labelForWrite(record.id) == null) {
                        return error.InvalidJournal;
                    }
                    self.rejectLabelMismatch(record) catch |err| switch (err) {
                        error.OutOfMemory => return err,
                        else => return error.InvalidJournal,
                    };
                    self.stageLabelRecord(.{ .id = entry.transaction }, record) catch |err| switch (err) {
                        error.OutOfMemory => return err,
                        else => return error.InvalidJournal,
                    };
                },
                .commit => {
                    if (self.active_transaction == null or self.active_transaction.? != entry.transaction or
                        self.epoch == std.math.maxInt(u64) or entry.epoch != self.epoch + 1 or
                        entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    self.checkMergesDetached() catch |err| switch (err) {
                        error.OutOfMemory => return err,
                        else => return error.InvalidJournal,
                    };
                    self.checkConclusionsAtCommit() catch return error.InvalidJournal;
                    self.prepareCommit() catch |err| switch (err) {
                        error.OutOfMemory => return err,
                        else => return error.InvalidJournal,
                    };
                    if (!std.mem.eql(ConclusionId, self.pending_stale.items, replay_marks.items))
                        return error.InvalidJournal;
                    for (self.pending_objects.items) |record| {
                        if (record.id >= self.next_object) self.next_object = record.id + 1;
                    }
                    for (self.pending_edges.items) |record| {
                        if (record.id >= self.next_edge) self.next_edge = record.id + 1;
                    }
                    for (self.pending_provenance.items) |record| {
                        if (record.id >= self.next_provenance) self.next_provenance = record.id + 1;
                    }
                    for (self.pending_observations.items) |record| {
                        if (record.id >= self.next_observation) self.next_observation = record.id + 1;
                    }
                    for (self.pending_derived.items) |record| {
                        if (record.version == 1 and record.id >= self.next_derived)
                            self.next_derived = record.id + 1;
                    }
                    for (self.pending_evidence.items) |record| {
                        if (record.id >= self.next_evidence) self.next_evidence = record.id + 1;
                    }
                    for (self.pending_challenges.items) |record| {
                        if (record.version == 1 and record.id >= self.next_challenge)
                            self.next_challenge = record.id + 1;
                    }
                    for (self.pending_world_rules.items) |record| {
                        if (record.id >= self.next_world_rule) self.next_world_rule = record.id + 1;
                    }
                    for (self.pending_labels.items) |record| {
                        if (record.version == 1 and record.id >= self.next_derived_label)
                            self.next_derived_label = record.id + 1;
                    }
                    self.applyCommit(entry.epoch);
                    last_transaction = entry.transaction;
                    last_commit = offset;
                    self.next_transaction = entry.transaction + 1;
                },
                .segment_swap => {
                    if (self.active_transaction != null or entry.transaction <= last_transaction or
                        entry.transaction == std.math.maxInt(u64) or self.epoch == std.math.maxInt(u64) or
                        entry.epoch != self.epoch + 1 or
                        entry.object != null or entry.edge != null or entry.property != null)
                        return error.InvalidJournal;
                    const swap = entry.swap orelse return error.InvalidJournal;
                    if (swap.segment != self.next_segment or self.next_segment == std.math.maxInt(u64))
                        return error.InvalidJournal;
                    var plan = self.planSwap(swap.outgoing, swap.incoming) catch |err| switch (err) {
                        error.InvalidRegion => return error.InvalidJournal,
                        else => return err,
                    };
                    var applied = false;
                    defer plan.deinit(self.allocator, !applied);
                    if (plan.segment.outgoing.len != swap.outgoing_edges or
                        plan.segment.incoming.len != swap.incoming_edges)
                        return error.InvalidJournal;
                    try self.prepareSwap(&plan);
                    self.applySwap(&plan, entry.epoch);
                    applied = true;
                    last_transaction = entry.transaction;
                    last_commit = offset;
                    self.next_transaction = entry.transaction + 1;
                    self.reclaimRetired();
                },
            }
        }
        // Identifiers staged by an uncommitted tail are released with it.
        if (self.active_transaction != null) {
            self.next_goal, self.next_run, self.next_conclusion = committed_counters;
        }
        self.clearPending();
        if (try file.getEndPos() != last_commit) {
            try file.setEndPos(last_commit);
            try file.sync();
        }
        try file.seekTo(last_commit);
    }

    pub fn openView(self: *KernelStore) !View {
        return self.openViewWithBudget(10000);
    }

    pub fn openViewWithBudget(self: *KernelStore, budget: u32) !View {
        return self.openViewWithOptions(.{
            .operation_budget = budget,
        });
    }

    pub fn openViewWithOptions(self: *KernelStore, options: ViewOptions) !View {
        if (self.needs_recovery) return error.RecoveryRequired;
        try checkConfidence(options.confidence_floor);
        const worlds = if (options.visible_worlds) |visible| try self.arena.allocator().dupe(WorldId, visible) else null;
        const deadline = if (options.time_budget_ns) |duration|
            std.time.nanoTimestamp() + @as(i128, duration)
        else
            null;
        const id = self.next_view;
        const next_view = try std.math.add(u64, self.next_view, 1);
        const view: View = .{
            .id = id,
            .epoch = self.epoch,
            .remaining_ops = options.operation_budget,
            .remaining_edge_scans = options.edge_scan_budget,
            .deadline_ns = deadline,
            .visible_worlds = worlds,
            .confidence_floor = options.confidence_floor,
            .include_deprecated = options.include_deprecated,
        };
        try self.views.put(self.allocator, id, view);
        self.next_view = next_view;
        return view;
    }

    pub fn closeView(self: *KernelStore, view: *View) !void {
        if (view.closed) return error.ClosedView;
        const stored = self.views.get(view.id) orelse return error.InvalidView;
        if (stored.epoch != view.epoch) return error.InvalidView;
        view.closed = true;
        _ = self.views.remove(view.id);
        self.reclaimRetired();
    }

    /// The segment-swap part of CONSOLIDATE_STEP. Rows whose delta block exceeds the
    /// policy's fraction of their base row or its fixed cap are merged with their
    /// tombstones into a fresh base segment. The swap is journaled before it is applied
    /// and advances the epoch; views pinned before the swap keep reading the old rows.
    pub fn compactStep(self: *KernelStore, policy: CompactionPolicy) !?CompactionReport {
        if (self.needs_recovery) return error.RecoveryRequired;
        if (self.active_transaction != null) return error.TransactionInProgress;
        try validateCompactionPolicy(policy);
        const epoch = try std.math.add(u64, self.epoch, 1);
        const transaction = self.next_transaction;
        const next_transaction = try std.math.add(u64, transaction, 1);
        _ = try std.math.add(u64, self.next_segment, 1);

        var outgoing: std.ArrayListUnmanaged(ObjectId) = .empty;
        defer outgoing.deinit(self.allocator);
        var incoming: std.ArrayListUnmanaged(ObjectId) = .empty;
        defer incoming.deinit(self.allocator);
        try self.selectRegion(policy, &outgoing, &incoming);
        if (outgoing.items.len == 0 and incoming.items.len == 0) return null;

        var plan = try self.planSwap(outgoing.items, incoming.items);
        var applied = false;
        defer plan.deinit(self.allocator, !applied);
        try self.prepareSwap(&plan);
        if (self.journal_file) |file| {
            var bytes: std.ArrayListUnmanaged(u8) = .empty;
            defer bytes.deinit(self.allocator);
            try self.appendFrame(&bytes, .{
                .kind = .segment_swap,
                .transaction = transaction,
                .epoch = epoch,
                .swap = .{
                    .segment = plan.segment.id,
                    .outgoing = outgoing.items,
                    .incoming = incoming.items,
                    .outgoing_edges = plan.segment.outgoing.len,
                    .incoming_edges = plan.segment.incoming.len,
                },
            });
            file.writeAll(bytes.items) catch |err| {
                self.needs_recovery = true;
                return err;
            };
            file.sync() catch |err| {
                self.needs_recovery = true;
                return err;
            };
        }
        const report: CompactionReport = .{
            .segment = plan.segment.id,
            .epoch = epoch,
            .outgoing_rows = plan.outgoing.items.len,
            .incoming_rows = plan.incoming.items.len,
            .reclaimed_edges = plan.reclaimed.items.len,
        };
        self.applySwap(&plan, epoch);
        applied = true;
        self.next_transaction = next_transaction;
        self.reclaimRetired();
        return report;
    }

    fn qualifiesForCompaction(version: *const RowVersion, policy: CompactionPolicy) bool {
        const delta = version.delta.items.len;
        if (delta == 0) return false;
        if (delta > policy.delta_cap) return true;
        const base: f64 = @floatFromInt(version.count);
        return @as(f64, @floatFromInt(delta)) > @as(f64, policy.delta_fraction) * base;
    }

    fn selectRegion(
        self: *KernelStore,
        policy: CompactionPolicy,
        outgoing: *std.ArrayListUnmanaged(ObjectId),
        incoming: *std.ArrayListUnmanaged(ObjectId),
    ) !void {
        const Candidate = struct { id: ObjectId, direction: Direction };
        var candidates: std.ArrayListUnmanaged(Candidate) = .empty;
        defer candidates.deinit(self.allocator);
        for ([_]Direction{ .outgoing, .incoming }) |direction| {
            const index = if (direction == .outgoing) &self.outgoing_index else &self.incoming_index;
            var it = index.iterator();
            while (it.next()) |entry| {
                const versions = entry.value_ptr.items;
                if (versions.len == 0) continue;
                if (qualifiesForCompaction(&versions[versions.len - 1], policy))
                    try candidates.append(self.allocator, .{ .id = entry.key_ptr.*, .direction = direction });
            }
        }
        std.mem.sort(Candidate, candidates.items, {}, struct {
            fn lessThan(_: void, a: Candidate, b: Candidate) bool {
                if (a.id != b.id) return a.id < b.id;
                return @intFromEnum(a.direction) < @intFromEnum(b.direction);
            }
        }.lessThan);
        for (candidates.items[0..@min(candidates.items.len, policy.max_rows)]) |candidate| {
            const list = if (candidate.direction == .outgoing) outgoing else incoming;
            try list.append(self.allocator, candidate.id);
        }
    }

    fn checkRegion(index: *EdgeIndex, ids: []const ObjectId) !void {
        for (ids, 0..) |id, position| {
            if (position > 0 and ids[position - 1] >= id) return error.InvalidRegion;
            const version = latestVersion(index, id) orelse return error.InvalidRegion;
            if (version.delta.items.len == 0) return error.InvalidRegion;
        }
    }

    fn planSwap(self: *KernelStore, outgoing: []const ObjectId, incoming: []const ObjectId) !SwapPlan {
        try checkRegion(&self.outgoing_index, outgoing);
        try checkRegion(&self.incoming_index, incoming);
        const segment = try self.allocator.create(Segment);
        segment.* = .{ .id = self.next_segment, .epoch = 0, .outgoing = &.{}, .incoming = &.{} };
        var plan: SwapPlan = .{ .segment = segment };
        errdefer plan.deinit(self.allocator, true);
        segment.outgoing = try self.mergeRows(.outgoing, outgoing, &plan.outgoing, &plan.reclaimed);
        segment.incoming = try self.mergeRows(.incoming, incoming, &plan.incoming, null);
        return plan;
    }

    /// Merges each row's base records and delta block, dropping tombstones and the edges
    /// they hide. Rows are laid out in ascending object order, each in edge-id order.
    fn mergeRows(
        self: *KernelStore,
        direction: Direction,
        ids: []const ObjectId,
        rows: *std.ArrayListUnmanaged(RowPlan),
        reclaimed: ?*std.ArrayListUnmanaged(EdgeId),
    ) ![]EdgeRecord {
        const index = if (direction == .outgoing) &self.outgoing_index else &self.incoming_index;
        var records: std.ArrayListUnmanaged(EdgeRecord) = .empty;
        errdefer records.deinit(self.allocator);
        var hidden: std.AutoHashMapUnmanaged(EdgeId, void) = .empty;
        defer hidden.deinit(self.allocator);
        for (ids) |id| {
            const version = latestVersion(index, id).?;
            const parts = [_][]const EdgeRecord{ baseRow(version, direction), version.delta.items };
            hidden.clearRetainingCapacity();
            for (parts) |part| {
                for (part) |record| {
                    if (record.tombstone) try hidden.put(self.allocator, record.target_edge_id.?, {});
                }
            }
            const offset = records.items.len;
            for (parts) |part| {
                for (part) |record| {
                    if (record.tombstone) continue;
                    if (hidden.contains(record.id)) {
                        if (reclaimed) |list| try list.append(self.allocator, record.id);
                        continue;
                    }
                    try records.append(self.allocator, record);
                }
            }
            try rows.append(self.allocator, .{ .id = id, .offset = offset, .count = records.items.len - offset });
        }
        return records.toOwnedSlice(self.allocator);
    }

    fn prepareSwap(self: *KernelStore, plan: *SwapPlan) !void {
        for (plan.outgoing.items) |row|
            try self.outgoing_index.getPtr(row.id).?.ensureUnusedCapacity(self.allocator, 1);
        for (plan.incoming.items) |row|
            try self.incoming_index.getPtr(row.id).?.ensureUnusedCapacity(self.allocator, 1);
        try self.segments.ensureUnusedCapacity(self.allocator, 1);
    }

    fn installRows(index: *EdgeIndex, rows: []const RowPlan, segment: *Segment, epoch: Epoch) void {
        for (rows) |row| {
            var version: RowVersion = .{ .from_epoch = epoch };
            if (row.count > 0) {
                version.segment = segment;
                version.offset = row.offset;
                version.count = row.count;
                segment.references += 1;
            }
            index.getPtr(row.id).?.appendAssumeCapacity(version);
        }
    }

    fn applySwap(self: *KernelStore, plan: *SwapPlan, epoch: Epoch) void {
        plan.segment.epoch = epoch;
        installRows(&self.outgoing_index, plan.outgoing.items, plan.segment, epoch);
        installRows(&self.incoming_index, plan.incoming.items, plan.segment, epoch);
        for (plan.reclaimed.items) |id| _ = self.edge_directory.remove(id);
        self.segments.appendAssumeCapacity(plan.segment);
        self.next_segment += 1;
        self.epoch = epoch;
    }

    fn viewPinsRange(self: *const KernelStore, start: Epoch, end: Epoch) bool {
        var it = self.views.valueIterator();
        while (it.next()) |view| {
            if (view.epoch >= start and view.epoch < end) return true;
        }
        return false;
    }

    fn reclaimIndex(self: *KernelStore, index: *EdgeIndex) void {
        var it = index.valueIterator();
        while (it.next()) |versions| {
            var position: usize = 0;
            while (position + 1 < versions.items.len) {
                const start = versions.items[position].from_epoch;
                const end = versions.items[position + 1].from_epoch;
                if (self.viewPinsRange(start, end)) {
                    position += 1;
                    continue;
                }
                var old = versions.orderedRemove(position);
                old.delta.deinit(self.allocator);
                if (old.segment) |segment| segment.references -= 1;
            }
        }
    }

    /// Frees superseded row versions that no open view can read, then frees segments
    /// that no remaining row version refers to.
    fn reclaimRetired(self: *KernelStore) void {
        self.reclaimIndex(&self.outgoing_index);
        self.reclaimIndex(&self.incoming_index);
        self.reclaimRelationIndex();
        var position = self.segments.items.len;
        while (position > 0) {
            position -= 1;
            const segment = self.segments.items[position];
            if (segment.references == 0) {
                freeSegment(self.allocator, segment);
                _ = self.segments.orderedRemove(position);
            }
        }
    }

    pub fn layoutStats(self: *KernelStore) LayoutStats {
        var stats: LayoutStats = .{
            .segments = self.segments.items.len,
            .segment_records = 0,
            .retained_row_versions = 0,
            .delta_records = 0,
        };
        for (self.segments.items) |segment| stats.segment_records += segment.outgoing.len + segment.incoming.len;
        for ([_]*EdgeIndex{ &self.outgoing_index, &self.incoming_index }) |index| {
            var it = index.valueIterator();
            while (it.next()) |versions| {
                if (versions.items.len == 0) continue;
                stats.retained_row_versions += versions.items.len - 1;
                stats.delta_records += versions.items[versions.items.len - 1].delta.items.len;
            }
        }
        return stats;
    }

    fn validateView(self: *KernelStore, view: *const View) !*View {
        if (self.needs_recovery) return error.RecoveryRequired;
        if (view.closed) return error.ClosedView;
        const stored = self.views.getPtr(view.id) orelse return error.InvalidView;
        if (stored.epoch != view.epoch) return error.InvalidView;
        return stored;
    }

    pub fn remainingBudget(self: *KernelStore, view: View) !u32 {
        return (try self.validateView(&view)).remaining_ops;
    }

    pub fn remainingEdgeScans(self: *KernelStore, view: View) !?u64 {
        return (try self.validateView(&view)).remaining_edge_scans;
    }

    pub fn remainingTimeBudget(self: *KernelStore, view: View) !?u64 {
        const stored = try self.validateView(&view);
        const deadline = stored.deadline_ns orelse return null;
        const remaining = deadline - std.time.nanoTimestamp();
        if (remaining <= 0) return 0;
        return @intCast(@min(remaining, std.math.maxInt(u64)));
    }

    fn consumeView(self: *KernelStore, view: *const View) !void {
        const stored = try self.validateView(view);
        try checkTimeBudget(stored);
        if (stored.remaining_ops == 0) return error.BudgetExhausted;
        stored.remaining_ops -= 1;
    }

    fn checkTimeBudget(view: *const View) error{TimeBudgetExhausted}!void {
        if (view.deadline_ns) |deadline| {
            if (std.time.nanoTimestamp() >= deadline) return error.TimeBudgetExhausted;
        }
    }

    fn consumeEdgeScan(view: *View) !void {
        try checkTimeBudget(view);
        if (view.remaining_edge_scans) |*remaining| {
            if (remaining.* == 0) return error.BudgetExhausted;
            remaining.* -= 1;
        }
    }

    pub fn getObject(self: *KernelStore, view: View, id: ObjectId) !ObjectCore {
        try self.consumeView(&view);
        const stored = try self.validateView(&view);
        return self.getVisibleObjectAtEpoch(stored, id);
    }

    fn getObjectAtEpoch(self: *KernelStore, epoch: Epoch, id: ObjectId) !ObjectCore {
        const versions = self.object_versions.get(id) orelse return error.ObjectNotFound;
        var selected: ?ObjectCore = null;
        for (versions.items) |record| {
            if (record.creation_epoch <= epoch) selected = record;
        }
        return selected orelse error.ObjectNotFound;
    }

    fn getVisibleObjectAtEpoch(self: *KernelStore, view: *const View, id: ObjectId) !ObjectCore {
        var record = try self.getObjectAtEpoch(view.epoch, id);
        // RESOLVE_REDIRECT: merges are terminal and target only active objects, so a
        // chain visits distinct objects and is bounded by the object count.
        var hops: usize = 0;
        while (record.status == .merged) : (hops += 1) {
            if (hops >= self.object_versions.count()) return error.BrokenRedirect;
            const next = record.redirect_to orelse return error.BrokenRedirect;
            record = self.getObjectAtEpoch(view.epoch, next) catch return error.BrokenRedirect;
        }
        if (record.status == .deprecated and !view.include_deprecated) return error.DeprecatedHidden;
        if (record.confidence < view.confidence_floor) return error.BelowConfidenceFloor;
        if (record.world_id != 0 and view.visible_worlds != null and
            std.mem.indexOfScalar(WorldId, view.visible_worlds.?, record.world_id) == null)
            return error.WorldHidden;
        return record;
    }

    fn edgeVisible(self: *KernelStore, view: *const View, edge: EdgeRecord) !bool {
        if (edge.confidence < view.confidence_floor) return false;
        _ = self.getVisibleObjectAtEpoch(view, edge.source) catch |err| switch (err) {
            error.ObjectNotFound, error.WorldHidden, error.DeprecatedHidden, error.BelowConfidenceFloor => return false,
            else => return err,
        };
        _ = self.getVisibleObjectAtEpoch(view, edge.target) catch |err| switch (err) {
            error.ObjectNotFound, error.WorldHidden, error.DeprecatedHidden, error.BelowConfidenceFloor => return false,
            else => return err,
        };
        return true;
    }

    fn findEdge(self: *const KernelStore, id: EdgeId) ?EdgeRecord {
        if (self.edge_directory.get(id)) |entry| return entry.record;
        for (self.pending_edges.items) |edge| if (edge.id == id and !edge.tombstone) return edge;
        return null;
    }

    fn isEdgeHidden(self: *const KernelStore, id: EdgeId) bool {
        if (self.edge_directory.get(id)) |entry| {
            if (entry.hidden) return true;
        }
        return self.unlinkedInPendingTransaction(id);
    }

    fn unlinkedInPendingTransaction(self: *const KernelStore, id: EdgeId) bool {
        for (self.pending_edges.items) |edge| {
            if (edge.tombstone and edge.target_edge_id == id) return true;
        }
        return false;
    }

    fn pendingRelinkExists(self: *const KernelStore, previous_id: EdgeId) bool {
        for (self.pending_edges.items) |edge| {
            if (!edge.tombstone and edge.merged_from == previous_id) return true;
        }
        return false;
    }

    fn scanNewestFirst(
        self: *KernelStore,
        records: []const EdgeRecord,
        epoch: Epoch,
        view: ?*View,
        partial_on_budget: bool,
        exhausted: *?BudgetKind,
        hidden: *std.AutoHashMapUnmanaged(EdgeId, void),
        result: *std.ArrayListUnmanaged(EdgeRecord),
        limit: u32,
    ) !void {
        var index = records.len;
        while (index > 0) {
            if (limit > 0 and result.items.len >= limit) return;
            index -= 1;
            const record = records[index];
            if (view) |active| {
                consumeEdgeScan(active) catch |err| {
                    if (partial_on_budget and (err == error.BudgetExhausted or err == error.TimeBudgetExhausted)) {
                        exhausted.* = if (err == error.TimeBudgetExhausted) .time else .edge_scans;
                        return;
                    }
                    return err;
                };
            }
            if (record.creation_epoch > epoch) continue;
            if (record.tombstone) {
                try hidden.put(self.allocator, record.target_edge_id.?, {});
            } else if (!hidden.contains(record.id) and
                (if (view) |active| try self.edgeVisible(active, record) else true))
            {
                try result.append(self.allocator, record);
            }
        }
    }

    /// Reads an object's row in the requested index at an epoch: the delta block newest
    /// first (collecting tombstones), then the base row. Results are in edge-id order.
    fn collectEdges(
        self: *KernelStore,
        epoch: Epoch,
        object: ObjectId,
        direction: Direction,
        include_pending: bool,
        view: ?*View,
        partial_on_budget: bool,
        exhausted: *?BudgetKind,
        limit: u32,
    ) !std.ArrayListUnmanaged(EdgeRecord) {
        var result: std.ArrayListUnmanaged(EdgeRecord) = .empty;
        errdefer result.deinit(self.allocator);
        var hidden: std.AutoHashMapUnmanaged(EdgeId, void) = .empty;
        defer hidden.deinit(self.allocator);
        if (include_pending) {
            for (self.pending_edges.items) |edge| {
                if (edge.tombstone) try hidden.put(self.allocator, edge.target_edge_id.?, {});
            }
        }
        const index = if (direction == .outgoing) &self.outgoing_index else &self.incoming_index;
        if (versionAt(index, object, epoch)) |version| {
            try self.scanNewestFirst(version.delta.items, epoch, view, partial_on_budget, exhausted, &hidden, &result, limit);
            if (exhausted.* == null and (limit == 0 or result.items.len < limit))
                try self.scanNewestFirst(baseRow(version, direction), epoch, view, partial_on_budget, exhausted, &hidden, &result, limit);
            std.mem.reverse(EdgeRecord, result.items);
        }
        if (include_pending) {
            for (self.pending_edges.items) |edge| {
                if (limit > 0 and result.items.len >= limit) break;
                if (view) |active| {
                    consumeEdgeScan(active) catch |err| {
                        if (partial_on_budget and (err == error.BudgetExhausted or err == error.TimeBudgetExhausted)) {
                            exhausted.* = if (err == error.TimeBudgetExhausted) .time else .edge_scans;
                            break;
                        }
                        return err;
                    };
                }
                if (!edge.tombstone and indexKey(edge, direction) == object and !hidden.contains(edge.id))
                    try result.append(self.allocator, edge);
            }
        }
        return result;
    }

    fn allEdgesFrom(self: *KernelStore, epoch: Epoch, source: ObjectId, include_pending: bool) !std.ArrayListUnmanaged(EdgeRecord) {
        var exhausted: ?BudgetKind = null;
        return self.collectEdges(epoch, source, .outgoing, include_pending, null, false, &exhausted, 0);
    }

    /// Reads the requested relations of one object through the relation index. Entries
    /// are examined newest first, as in a row scan, so a budget-limited read keeps the
    /// newest edges; each examined entry, visible or not, counts as one edge scan.
    /// Results are in edge-id order.
    fn relationEdges(
        self: *KernelStore,
        view: *View,
        object: ObjectId,
        relations: []const u32,
        direction: Direction,
        partial_on_budget: bool,
        exhausted: *?BudgetKind,
        limit: u32,
    ) !std.ArrayListUnmanaged(EdgeRecord) {
        var result: std.ArrayListUnmanaged(EdgeRecord) = .empty;
        errdefer result.deinit(self.allocator);
        requested: for (relations, 0..) |relation, position| {
            if (limit > 0 and result.items.len >= limit) break;
            for (relations[0..position]) |earlier| {
                if (earlier == relation) continue :requested;
            }
            const entries = self.relation_index.get(.{ .object = object, .relation = relation, .direction = direction }) orelse
                continue;
            var index = entries.items.len;
            while (index > 0) {
                if (limit > 0 and result.items.len >= limit) break :requested;
                index -= 1;
                const entry = entries.items[index];
                consumeEdgeScan(view) catch |err| {
                    if (partial_on_budget and (err == error.BudgetExhausted or err == error.TimeBudgetExhausted)) {
                        exhausted.* = if (err == error.TimeBudgetExhausted) .time else .edge_scans;
                        break :requested;
                    }
                    return err;
                };
                if (relationEntryVisibleAt(entry, view.epoch) and try self.edgeVisible(view, entry.record))
                    try result.append(self.allocator, entry.record);
            }
        }
        std.mem.sort(EdgeRecord, result.items, {}, edgeIdLess);
        return result;
    }

    fn wouldCreateIsACycle(self: *KernelStore, source: ObjectId, target: ObjectId) !bool {
        var stack: std.ArrayListUnmanaged(ObjectId) = .{};
        defer stack.deinit(self.allocator);
        var visited: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
        defer visited.deinit(self.allocator);
        try stack.append(self.allocator, target);

        while (stack.pop()) |current| {
            if (current == source) return true;
            if ((try visited.getOrPut(self.allocator, current)).found_existing) continue;

            var edges = try self.allEdgesFrom(self.epoch, current, true);
            defer edges.deinit(self.allocator);
            for (edges.items) |edge| {
                if (edge.relation == REL_IS_A) try stack.append(self.allocator, edge.target);
            }
        }
        return false;
    }

    pub fn link(
        self: *KernelStore,
        tx: Transaction,
        source: ObjectId,
        target: ObjectId,
        relation: u32,
        strength: f32,
        confidence: f32,
    ) !EdgeId {
        return self.stageLink(tx, source, target, relation, strength, confidence, null);
    }

    pub fn linkWithProvenance(
        self: *KernelStore,
        tx: Transaction,
        source: ObjectId,
        target: ObjectId,
        relation: u32,
        strength: f32,
        confidence: f32,
        provenance: ProvenanceId,
    ) !EdgeId {
        return self.stageLink(tx, source, target, relation, strength, confidence, provenance);
    }

    fn validateEdgeRecord(self: *KernelStore, record: EdgeRecord) !void {
        try checkConfidence(record.strength);
        try checkConfidence(record.confidence);
        if (self.provenance_policy == .required and record.provenance == null) return error.ProvenanceRequired;
        if (record.provenance) |provenance| try self.validateProvenanceReference(provenance);
        if (record.tombstone) {
            const target_id = record.target_edge_id orelse return error.InvalidTombstone;
            const target = self.findEdge(target_id) orelse return error.EdgeNotFound;
            if (self.isEdgeHidden(target_id)) return error.EdgeAlreadyUnlinked;
            if (record.source != target.source or record.target != target.target or record.relation != target.relation or
                record.reference != target.reference)
                return error.InvalidTombstone;
            if (target.provenance != null and record.provenance == null) return error.MissingProvenance;
        } else {
            if (record.target_edge_id != null) return error.InvalidTombstone;
            try self.checkNotCommittedMerged(record.source);
            try self.checkNotCommittedMerged(record.target);
            if (record.merged_from) |previous_id| {
                // A relink must match what MERGE stages: one exact copy of an edge
                // tombstoned in this transaction, with only merged endpoints redirected
                // and no self-loop.
                const previous = self.findEdge(previous_id) orelse return error.EdgeNotFound;
                if (!self.unlinkedInPendingTransaction(previous_id) or self.pendingRelinkExists(previous_id) or
                    record.source == record.target or previous.relation != record.relation or
                    previous.strength != record.strength or previous.confidence != record.confidence or
                    previous.provenance != record.provenance or
                    (previous.source != record.source and !self.redirectsInto(previous.source, record.source, true)) or
                    (previous.target != record.target and !self.redirectsInto(previous.target, record.target, true)) or
                    (previous.source == record.source and previous.target == record.target))
                    return error.InvalidMergeRedirect;
            }
            if (record.provenance != null and
                (self.objectForWrite(record.source) == null or self.objectForWrite(record.target) == null))
                return error.ObjectNotFound;
            if (record.relation == REL_IS_A and try self.wouldCreateIsACycle(record.source, record.target))
                return error.IsACycle;
            const reference = try self.overlayReference(record.source, record.target);
            if (record.reference != reference) return error.ReferenceRequired;
        }
    }

    /// An overlay object referring to a base-graph object is a reference. Any other
    /// pair is not. A base object may still point at an overlay object: that is the
    /// world-claim edge the mode evaluation already stores, and a view that cannot see
    /// the overlay hides it. Two overlay worlds do not share an edge.
    fn overlayReference(self: *const KernelStore, source: ObjectId, target: ObjectId) !bool {
        const from = self.objectForWrite(source) orelse return error.ObjectNotFound;
        const to = self.objectForWrite(target) orelse return error.ObjectNotFound;
        if (from.world_id != 0 and to.world_id != 0 and from.world_id != to.world_id) return error.WorldMismatch;
        return from.world_id != 0 and to.world_id == 0;
    }

    fn stageLink(
        self: *KernelStore,
        tx: Transaction,
        source: ObjectId,
        target: ObjectId,
        relation: u32,
        strength: f32,
        confidence: f32,
        provenance: ?ProvenanceId,
    ) !EdgeId {
        try self.checkTransaction(tx);
        try self.checkWritable(source);
        try self.checkWritable(target);
        const id = self.next_edge;
        const record: EdgeRecord = .{
            .id = id,
            .source = source,
            .target = target,
            .relation = relation,
            .strength = strength,
            .confidence = confidence,
            .creation_epoch = 0,
            .provenance = provenance,
            .reference = try self.overlayReference(source, target),
        };
        try self.validateEdgeRecord(record);
        self.next_edge = try std.math.add(u64, self.next_edge, 1);
        try self.pending_edges.append(self.allocator, record);
        return id;
    }

    pub fn unlink(self: *KernelStore, tx: Transaction, edge_id: EdgeId) !void {
        try self.stageUnlink(tx, edge_id, null);
    }

    pub fn unlinkWithProvenance(self: *KernelStore, tx: Transaction, edge_id: EdgeId, provenance: ProvenanceId) !void {
        try self.stageUnlink(tx, edge_id, provenance);
    }

    fn stageUnlink(self: *KernelStore, tx: Transaction, edge_id: EdgeId, provenance: ?ProvenanceId) !void {
        try self.checkTransaction(tx);
        const edge = self.findEdge(edge_id) orelse return error.EdgeNotFound;
        const tombstone_id = self.next_edge;
        const record: EdgeRecord = .{
            .id = tombstone_id,
            .source = edge.source,
            .target = edge.target,
            .relation = edge.relation,
            .strength = edge.strength,
            .confidence = edge.confidence,
            .creation_epoch = 0,
            .tombstone = true,
            .target_edge_id = edge_id,
            .provenance = provenance,
            .reference = edge.reference,
        };
        try self.validateEdgeRecord(record);
        const next_edge = try std.math.add(u64, self.next_edge, 1);
        try self.pending_edges.append(self.allocator, record);
        self.next_edge = next_edge;
    }

    /// Stages MERGE(duplicate, survivor). The duplicate gets a terminal merged version
    /// that redirects to the survivor (I4). Its live edges are tombstoned and relinked
    /// onto the survivor with their original provenance and a merged_from trace; edges
    /// that would become self-loops are dropped. Its property records are copied to the
    /// survivor with their origin. On error the transaction's staged state is unchanged.
    pub fn mergeObject(self: *KernelStore, tx: Transaction, duplicate: ObjectId, survivor: ObjectId) !MergeReport {
        return self.stageMerge(tx, duplicate, survivor, null);
    }

    pub fn mergeObjectWithProvenance(
        self: *KernelStore,
        tx: Transaction,
        duplicate: ObjectId,
        survivor: ObjectId,
        provenance: ProvenanceId,
    ) !MergeReport {
        return self.stageMerge(tx, duplicate, survivor, provenance);
    }

    fn stageMerge(
        self: *KernelStore,
        tx: Transaction,
        duplicate: ObjectId,
        survivor: ObjectId,
        provenance: ?ProvenanceId,
    ) !MergeReport {
        try self.checkTransaction(tx);
        const saved_objects = self.pending_objects.items.len;
        const saved_edges = self.pending_edges.items.len;
        const saved_properties = self.pending_properties.items.len;
        const saved_next_edge = self.next_edge;
        errdefer {
            self.pending_objects.shrinkRetainingCapacity(saved_objects);
            self.pending_edges.shrinkRetainingCapacity(saved_edges);
            self.pending_properties.shrinkRetainingCapacity(saved_properties);
            self.next_edge = saved_next_edge;
        }

        var record = self.objectForWrite(duplicate) orelse return error.ObjectNotFound;
        record.status = .merged;
        record.redirect_to = survivor;
        record.provenance = provenance;
        record.creation_epoch = 0;
        try self.validateObjectRecord(record);

        var edges = try self.allEdgesFrom(self.epoch, duplicate, true);
        defer edges.deinit(self.allocator);
        var exhausted: ?BudgetKind = null;
        var incoming = try self.collectEdges(self.epoch, duplicate, .incoming, true, null, false, &exhausted, 0);
        defer incoming.deinit(self.allocator);
        for (incoming.items) |edge| {
            if (edge.source != duplicate) try edges.append(self.allocator, edge);
        }

        try self.pending_objects.append(self.allocator, record);
        var report: MergeReport = .{ .survivor = survivor };
        for (edges.items) |edge| {
            try self.stageUnlink(tx, edge.id, provenance);
            report.tombstoned_edges += 1;
        }
        for (edges.items) |edge| {
            var relinked = edge;
            if (relinked.source == duplicate) relinked.source = survivor;
            if (relinked.target == duplicate) relinked.target = survivor;
            if (relinked.source == relinked.target) {
                report.dropped_self_edges += 1;
                continue;
            }
            relinked.id = self.next_edge;
            relinked.creation_epoch = 0;
            relinked.merged_from = edge.id;
            try self.validateEdgeRecord(relinked);
            self.next_edge = try std.math.add(u64, self.next_edge, 1);
            try self.pending_edges.append(self.allocator, relinked);
            report.relinked_edges += 1;
        }

        if (self.properties.get(duplicate)) |committed| {
            for (committed.items) |property| try self.copyMergedProperty(property, duplicate, survivor, &report);
        }
        for (0..saved_properties) |index| {
            const property = self.pending_properties.items[index];
            if (property.source == duplicate) try self.copyMergedProperty(property, duplicate, survivor, &report);
        }
        return report;
    }

    fn copyMergedProperty(
        self: *KernelStore,
        property: Property,
        duplicate: ObjectId,
        survivor: ObjectId,
        report: *MergeReport,
    ) !void {
        var copy = property;
        copy.source = survivor;
        copy.creation_epoch = 0;
        if (copy.merged_from == null) copy.merged_from = duplicate;
        try self.validateProperty(copy);
        try self.pending_properties.append(self.allocator, copy);
        report.copied_properties += 1;
    }

    /// Inverse of a committed merge. The duplicate becomes the active object it was.
    /// Copied properties are withdrawn while the duplicate still redirects, then the
    /// active version is appended, then live edges whose merged_from trace touches the
    /// duplicate are tombstoned and recreated on their pre-merge endpoints. Later writes
    /// of another origin stay on the survivor. The journal stays append-only.
    pub fn unmergeObject(self: *KernelStore, tx: Transaction, duplicate: ObjectId) !UnmergeReport {
        try self.checkTransaction(tx);
        const merged = self.objectForWrite(duplicate) orelse return error.ObjectNotFound;
        if (merged.status != .merged) return error.InvalidMergeRedirect;
        const survivor = merged.redirect_to orelse return error.InvalidMergeRedirect;
        const saved_objects = self.pending_objects.items.len;
        const saved_edges = self.pending_edges.items.len;
        const saved_properties = self.pending_properties.items.len;
        const saved_next_edge = self.next_edge;
        errdefer {
            self.pending_objects.shrinkRetainingCapacity(saved_objects);
            self.pending_edges.shrinkRetainingCapacity(saved_edges);
            self.pending_properties.shrinkRetainingCapacity(saved_properties);
            self.next_edge = saved_next_edge;
        }

        var report: UnmergeReport = .{ .survivor = survivor };
        try self.withdrawMergedProperties(duplicate, survivor, saved_properties, &report);
        const restored = self.lastActiveVersion(duplicate) orelse return error.ObjectNotFound;
        var active = restored;
        active.status = .active;
        active.redirect_to = null;
        active.creation_epoch = 0;
        try self.validateObjectRecord(active);
        try self.pending_objects.append(self.allocator, active);
        try self.restoreMergedEdges(tx, duplicate, &report);
        return report;
    }

    fn withdrawMergedProperties(
        self: *KernelStore,
        duplicate: ObjectId,
        survivor: ObjectId,
        pending_limit: usize,
        report: *UnmergeReport,
    ) !void {
        var keys: std.ArrayListUnmanaged([]const u8) = .empty;
        defer keys.deinit(self.allocator);
        if (self.properties.get(survivor)) |committed| {
            for (committed.items) |property| try self.noteCopiedKey(&keys, property, duplicate, survivor);
        }
        for (self.pending_properties.items[0..pending_limit]) |property| {
            try self.noteCopiedKey(&keys, property, duplicate, survivor);
        }
        for (keys.items) |key| {
            const newest = self.newestCopiedProperty(survivor, duplicate, key, pending_limit) orelse continue;
            if (newest.withdrawn) continue;
            var copy = newest;
            copy.withdrawn = true;
            copy.creation_epoch = 0;
            try self.validateProperty(copy);
            try self.pending_properties.append(self.allocator, copy);
            report.withdrawn_properties += 1;
        }
    }

    fn noteCopiedKey(
        self: *KernelStore,
        keys: *std.ArrayListUnmanaged([]const u8),
        property: Property,
        duplicate: ObjectId,
        survivor: ObjectId,
    ) !void {
        if (property.source != survivor or property.merged_from != duplicate) return;
        for (keys.items) |key| if (std.mem.eql(u8, key, property.key)) return;
        try keys.append(self.allocator, property.key);
    }

    /// The newest copy of one key from the duplicate onto the survivor. Pending records
    /// are newer than committed ones. Records appended by this unmerge are not scanned.
    fn newestCopiedProperty(
        self: *const KernelStore,
        survivor: ObjectId,
        duplicate: ObjectId,
        key: []const u8,
        pending_limit: usize,
    ) ?Property {
        var index = pending_limit;
        while (index > 0) {
            index -= 1;
            const property = self.pending_properties.items[index];
            if (property.source == survivor and property.merged_from == duplicate and std.mem.eql(u8, property.key, key))
                return property;
        }
        const committed = self.properties.get(survivor) orelse return null;
        index = committed.items.len;
        while (index > 0) {
            index -= 1;
            const property = committed.items[index];
            if (property.source == survivor and property.merged_from == duplicate and std.mem.eql(u8, property.key, key))
                return property;
        }
        return null;
    }

    fn edgeFromDuplicate(edge: EdgeRecord, duplicate: ObjectId) bool {
        return edge.source == duplicate or edge.target == duplicate;
    }

    /// Live edges relinked from the duplicate, plus relinked edges that were unlinked
    /// later and therefore are not recreated.
    fn restoreMergedEdges(self: *KernelStore, tx: Transaction, duplicate: ObjectId, report: *UnmergeReport) !void {
        var live: std.ArrayListUnmanaged(EdgeRecord) = .empty;
        defer live.deinit(self.allocator);
        var directory = self.edge_directory.iterator();
        while (directory.next()) |entry| {
            const record = entry.value_ptr.record;
            const original_id = record.merged_from orelse continue;
            const original = self.findEdge(original_id) orelse continue;
            if (!edgeFromDuplicate(original, duplicate)) continue;
            if (entry.value_ptr.hidden or self.unlinkedInPendingTransaction(record.id)) {
                report.skipped_unlinked_edges += 1;
                continue;
            }
            try live.append(self.allocator, record);
        }
        for (self.pending_edges.items) |record| {
            if (record.tombstone) continue;
            const original_id = record.merged_from orelse continue;
            const original = self.findEdge(original_id) orelse continue;
            if (!edgeFromDuplicate(original, duplicate)) continue;
            if (self.unlinkedInPendingTransaction(record.id)) {
                report.skipped_unlinked_edges += 1;
                continue;
            }
            try live.append(self.allocator, record);
        }
        for (live.items) |record| {
            const original = self.findEdge(record.merged_from.?).?;
            try self.stageUnlink(tx, record.id, record.provenance);
            if (original.source == original.target) continue;
            _ = try self.stageLink(tx, original.source, original.target, original.relation, original.strength, original.confidence, original.provenance);
            report.restored_edges += 1;
        }
    }

    pub fn neighbors(
        self: *KernelStore,
        view: View,
        source: ObjectId,
        relation: ?u32,
    ) !std.ArrayListUnmanaged(EdgeRecord) {
        return self.neighborsDirected(view, source, relation, .outgoing);
    }

    pub fn neighborsDirected(
        self: *KernelStore,
        view: View,
        object: ObjectId,
        relation: ?u32,
        direction: Direction,
    ) !std.ArrayListUnmanaged(EdgeRecord) {
        return self.neighborsLimited(view, object, relation, direction, 0);
    }

    /// LIST_NEIGHBORS (Section 11.14). A limit of 0 reads every visible edge.
    /// A positive limit keeps at most that many of the newest visible edges and
    /// does not examine entries after the limit is filled. A hidden entry
    /// examined before the limit is filled still counts as an edge scan.
    /// Results are in edge-identifier order. The call writes nothing.
    pub fn neighborsLimited(
        self: *KernelStore,
        view: View,
        object: ObjectId,
        relation: ?u32,
        direction: Direction,
        limit: u32,
    ) !std.ArrayListUnmanaged(EdgeRecord) {
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        const resolved = self.getVisibleObjectAtEpoch(active, object) catch |err| switch (err) {
            error.ObjectNotFound => return .empty,
            else => return err,
        };
        var exhausted: ?BudgetKind = null;
        if (relation) |wanted|
            return self.relationEdges(active, resolved.id, &.{wanted}, direction, false, &exhausted, limit);
        return self.collectEdges(active.epoch, resolved.id, direction, false, active, false, &exhausted, limit);
    }

    /// Section 11.24. Direct components only: the source of a visible part-of
    /// edge whose target is the parent. A part of a part is not included. Each
    /// part lists visible quantity observations in identifier order, all
    /// conditions included, no summary. Functions are not a stored relation and
    /// modality layers are not stored, so neither is read. Slots are not
    /// assigned. The call writes nothing.
    pub fn decompose(self: *KernelStore, view: View, parent: ObjectId) !Decomposition {
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        const resolved = try self.getVisibleObjectAtEpoch(active, parent);
        var exhausted: ?BudgetKind = null;
        var edges = try self.relationEdges(active, resolved.id, &.{REL_PART_OF}, .incoming, false, &exhausted, 0);
        defer edges.deinit(self.allocator);
        var parts: std.ArrayListUnmanaged(DecomposedPart) = .empty;
        errdefer {
            for (parts.items) |part| if (part.quantities.len > 0) self.allocator.free(part.quantities);
            parts.deinit(self.allocator);
        }
        var seen: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
        defer seen.deinit(self.allocator);
        for (edges.items) |edge| {
            const component = self.getVisibleObjectAtEpoch(active, edge.source) catch |err| switch (err) {
                error.ObjectNotFound, error.WorldHidden, error.DeprecatedHidden, error.BelowConfidenceFloor => continue,
                else => return err,
            };
            if ((try seen.getOrPut(self.allocator, component.id)).found_existing) continue;
            const listed = try self.attachedQuantities(active, component.id);
            errdefer if (listed.len > 0) self.allocator.free(listed);
            try parts.append(self.allocator, .{
                .object = component.id,
                .edge = edge.id,
                .quantities = listed,
            });
        }
        std.mem.sort(DecomposedPart, parts.items, {}, struct {
            fn less(_: void, a: DecomposedPart, b: DecomposedPart) bool {
                return a.object < b.object;
            }
        }.less);
        if (parts.items.len == 0) {
            parts.deinit(self.allocator);
            return .{};
        }
        return .{ .parts = try parts.toOwnedSlice(self.allocator) };
    }

    /// Visible quantity observations on one resolved object, every key and every
    /// condition, in observation-identifier order.
    fn attachedQuantities(self: *KernelStore, view: *const View, object_id: ObjectId) ![]const AttachedQuantity {
        const resolved = try self.getVisibleObjectAtEpoch(view, object_id);
        var series: std.ArrayListUnmanaged(AttachedQuantity) = .empty;
        errdefer series.deinit(self.allocator);
        var it = self.observations.iterator();
        while (it.next()) |entry| {
            try checkTimeBudget(view);
            const record = entry.value_ptr.*;
            if (record.creation_epoch > view.epoch or record.confidence < view.confidence_floor) continue;
            const holder = self.getVisibleObjectAtEpoch(view, record.object) catch |err| switch (err) {
                error.ObjectNotFound, error.WorldHidden, error.DeprecatedHidden, error.BelowConfidenceFloor => continue,
                else => return err,
            };
            if (holder.id != resolved.id) continue;
            try series.append(self.allocator, .{
                .observation = record.id,
                .key = record.key,
                .magnitude = record.magnitude,
                .unit = record.unit,
                .dimension = record.dimension,
                .conditions = record.conditions,
            });
        }
        std.mem.sort(AttachedQuantity, series.items, {}, struct {
            fn less(_: void, a: AttachedQuantity, b: AttachedQuantity) bool {
                return a.observation < b.observation;
            }
        }.less);
        if (series.items.len == 0) {
            series.deinit(self.allocator);
            return &.{};
        }
        return try series.toOwnedSlice(self.allocator);
    }

    pub fn ancestors(
        self: *KernelStore,
        view: View,
        object_id: ObjectId,
    ) !std.ArrayListUnmanaged(ObjectId) {
        var distances = try self.ancestorDistances(view, object_id);
        defer distances.deinit(self.allocator);
        var result: std.ArrayListUnmanaged(ObjectId) = .{};
        errdefer result.deinit(self.allocator);
        for (distances.items[1..]) |entry| try result.append(self.allocator, entry.id);
        return result;
    }

    fn ancestorDistances(
        self: *KernelStore,
        view: View,
        object_id: ObjectId,
    ) !std.ArrayListUnmanaged(AncestorDistance) {
        _ = try self.validateView(&view);
        const active = try self.validateView(&view);
        const start = (try self.getVisibleObjectAtEpoch(active, object_id)).id;
        var result: std.ArrayListUnmanaged(AncestorDistance) = .empty;
        errdefer result.deinit(self.allocator);
        var visited: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
        defer visited.deinit(self.allocator);

        try visited.put(self.allocator, start, {});
        try result.append(self.allocator, .{ .id = start, .distance = 0 });
        var index: usize = 0;
        while (index < result.items.len) : (index += 1) {
            try self.consumeView(&view);
            const current = result.items[index];
            var scan_exhausted: ?BudgetKind = null;
            var edges = try self.relationEdges(active, current.id, &.{REL_IS_A}, .outgoing, false, &scan_exhausted, 0);
            defer edges.deinit(self.allocator);
            for (edges.items) |edge| {
                if (visited.contains(edge.target)) continue;
                try visited.put(self.allocator, edge.target, {});
                try result.append(self.allocator, .{
                    .id = edge.target,
                    .distance = try std.math.add(u32, current.distance, 1),
                });
            }
        }
        return result;
    }

    pub fn sharedAncestors(
        self: *KernelStore,
        view: View,
        left: ObjectId,
        right: ObjectId,
    ) !std.ArrayListUnmanaged(SharedAncestor) {
        var left_ancestors = try self.ancestorDistances(view, left);
        defer left_ancestors.deinit(self.allocator);
        var right_ancestors = try self.ancestorDistances(view, right);
        defer right_ancestors.deinit(self.allocator);
        var right_distances: std.AutoHashMapUnmanaged(ObjectId, u32) = .empty;
        defer right_distances.deinit(self.allocator);
        for (right_ancestors.items) |entry| try right_distances.put(self.allocator, entry.id, entry.distance);
        var result: std.ArrayListUnmanaged(SharedAncestor) = .empty;
        errdefer result.deinit(self.allocator);
        for (left_ancestors.items) |entry| {
            if (right_distances.get(entry.id)) |distance| {
                try result.append(self.allocator, .{
                    .id = entry.id,
                    .left_distance = entry.distance,
                    .right_distance = distance,
                });
            }
        }
        std.mem.sort(SharedAncestor, result.items, {}, struct {
            fn lessThan(_: void, a: SharedAncestor, b: SharedAncestor) bool {
                const a_sum = @as(u64, a.left_distance) + a.right_distance;
                const b_sum = @as(u64, b.left_distance) + b.right_distance;
                if (a_sum != b_sum) return a_sum < b_sum;
                return a.id < b.id;
            }
        }.lessThan);
        return result;
    }

    pub fn traverse(
        self: *KernelStore,
        view: View,
        start: ObjectId,
        relation_types: []const u32,
        max_depth: u32,
        max_breadth: usize,
    ) !TraversalResult {
        const active = try self.validateView(&view);
        const resolved = (try self.getVisibleObjectAtEpoch(active, start)).id;
        var result: TraversalResult = .{};
        errdefer result.deinit(self.allocator);
        var visited: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
        defer visited.deinit(self.allocator);
        try visited.put(self.allocator, resolved, {});
        try result.nodes.append(self.allocator, .{
            .id = resolved,
            .distance = 0,
            .parent_index = null,
            .edge_id = null,
        });
        checkTimeBudget(active) catch {
            result.status = .budget_exhausted;
            result.budget_exhaustion = .time;
            return result;
        };
        var frontier_start: usize = 0;
        var frontier_end: usize = 1;
        var depth: u32 = 0;
        while (depth < max_depth and frontier_start < frontier_end) : (depth += 1) {
            const next_start = result.nodes.items.len;
            for (frontier_start..frontier_end) |index| {
                self.consumeView(&view) catch |err| switch (err) {
                    error.BudgetExhausted, error.TimeBudgetExhausted => {
                        result.status = .budget_exhausted;
                        result.budget_exhaustion = if (err == error.TimeBudgetExhausted) .time else .operations;
                        return result;
                    },
                    else => return err,
                };
                const current = result.nodes.items[index].id;
                var scan_exhausted: ?BudgetKind = null;
                var edges = try self.relationEdges(active, current, relation_types, .outgoing, true, &scan_exhausted, 0);
                defer edges.deinit(self.allocator);
                var considered: usize = 0;
                for (edges.items) |edge| {
                    if (considered >= max_breadth) break;
                    considered += 1;
                    if (visited.contains(edge.target) or result.nodes.items.len - next_start >= max_breadth) continue;
                    try visited.put(self.allocator, edge.target, {});
                    try result.nodes.append(self.allocator, .{
                        .id = edge.target,
                        .distance = depth + 1,
                        .parent_index = index,
                        .edge_id = edge.id,
                    });
                }
                if (scan_exhausted) |kind| {
                    result.status = .budget_exhausted;
                    result.budget_exhaustion = kind;
                    return result;
                }
            }
            frontier_start = next_start;
            frontier_end = result.nodes.items.len;
        }
        return result;
    }

    /// Path discovery (Section 11.6). Follows the caller-supplied relationship
    /// types outward from the start, within the caller length and breadth, and
    /// returns the path bounded traversal records when the target is reached.
    /// The same visible object is a path of length 0 and is not expanded. A
    /// finished search that does not reach the target returns an empty path.
    /// A stopped search reports the budget and includes the path only when the
    /// target was already reached. The call writes nothing.
    pub fn pathBetween(
        self: *KernelStore,
        view: View,
        start: ObjectId,
        target: ObjectId,
        relation_types: []const u32,
        max_length: u32,
        max_breadth: usize,
    ) !ObjectPath {
        const active = try self.validateView(&view);
        const from = (try self.getVisibleObjectAtEpoch(active, start)).id;
        const to = (try self.getVisibleObjectAtEpoch(active, target)).id;
        if (from == to) {
            const nodes = try self.allocator.alloc(ObjectId, 1);
            nodes[0] = from;
            return .{ .nodes = nodes, .found = true };
        }
        var walked = try self.traverse(view, from, relation_types, max_length, max_breadth);
        defer walked.deinit(self.allocator);
        var at: ?usize = null;
        for (walked.nodes.items, 0..) |node, index| {
            if (node.id == to) {
                at = index;
                break;
            }
        }
        const found = at orelse return .{
            .status = switch (walked.status) {
                .ok => .ok,
                .budget_exhausted => .budget_exhausted,
            },
            .budget_exhaustion = walked.budget_exhaustion,
        };
        var indexes: std.ArrayListUnmanaged(usize) = .empty;
        defer indexes.deinit(self.allocator);
        var cursor = found;
        var guard: usize = 0;
        while (true) : (guard += 1) {
            if (guard > walked.nodes.items.len) return error.BrokenRedirect;
            try indexes.append(self.allocator, cursor);
            if (walked.nodes.items[cursor].parent_index) |parent| {
                cursor = parent;
            } else break;
        }
        const count = indexes.items.len;
        const nodes = try self.allocator.alloc(ObjectId, count);
        errdefer self.allocator.free(nodes);
        var edges: []EdgeId = &.{};
        if (count > 1) edges = try self.allocator.alloc(EdgeId, count - 1);
        errdefer if (edges.len > 0) self.allocator.free(edges);
        for (indexes.items, 0..) |_, offset| {
            const node = walked.nodes.items[indexes.items[count - 1 - offset]];
            nodes[offset] = node.id;
            if (offset > 0) edges[offset - 1] = node.edge_id orelse return error.BrokenRedirect;
        }
        return .{
            .nodes = nodes,
            .edges = edges,
            .length = @intCast(count - 1),
            .found = true,
            .status = switch (walked.status) {
                .ok => .ok,
                .budget_exhausted => .budget_exhausted,
            },
            .budget_exhaustion = walked.budget_exhaustion,
        };
    }

    /// Subgraph extraction (Section 11.6). Each caller seed is a bounded
    /// traversal with the caller relationship types, length, and breadth.
    /// An object already reached keeps the walk that reached it first. A
    /// repeated seed is not walked again. An empty seed list returns an empty
    /// region. A stopped search keeps the region reached, includes the seed
    /// whose walk stopped, and does not start a later seed. The call writes
    /// nothing.
    pub fn extractSubgraph(
        self: *KernelStore,
        view: View,
        seeds: []const ObjectId,
        relation_types: []const u32,
        max_depth: u32,
        max_breadth: usize,
    ) !Subgraph {
        const active = try self.validateView(&view);
        var resolved: std.ArrayListUnmanaged(ObjectId) = .empty;
        defer resolved.deinit(self.allocator);
        for (seeds) |seed| {
            try resolved.append(self.allocator, (try self.getVisibleObjectAtEpoch(active, seed)).id);
        }
        var included: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
        defer included.deinit(self.allocator);
        var started: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
        defer started.deinit(self.allocator);
        var listed: std.ArrayListUnmanaged(SubgraphNode) = .empty;
        errdefer listed.deinit(self.allocator);
        var stopped = false;
        var exhaustion: ?BudgetKind = null;
        for (resolved.items, 0..) |seed, seed_index| {
            if ((try started.getOrPut(self.allocator, seed)).found_existing) continue;
            var walked = try self.traverse(view, seed, relation_types, max_depth, max_breadth);
            defer walked.deinit(self.allocator);
            for (walked.nodes.items) |node| {
                if ((try included.getOrPut(self.allocator, node.id)).found_existing) continue;
                try listed.append(self.allocator, .{
                    .id = node.id,
                    .distance = node.distance,
                    .seed_index = seed_index,
                    .edge_id = node.edge_id,
                });
            }
            if (walked.status == .budget_exhausted) {
                stopped = true;
                exhaustion = walked.budget_exhaustion;
                break;
            }
        }
        return .{
            .nodes = try listed.toOwnedSlice(self.allocator),
            .status = if (stopped) .budget_exhausted else .ok,
            .budget_exhaustion = exhaustion,
        };
    }

    fn keyAtEpoch(self: *const KernelStore, key: []const u8, epoch: Epoch) ?KeyDefinition {
        const definition = self.key_definitions.get(key) orelse return null;
        return if (definition.creation_epoch <= epoch) definition else null;
    }

    pub fn getKeyDefinition(self: *KernelStore, view: View, key: []const u8) !?KeyDefinition {
        try self.consumeView(&view);
        return self.keyAtEpoch(key, view.epoch);
    }

    pub fn getProvenance(self: *KernelStore, view: View, id: ProvenanceId) !?Provenance {
        try self.consumeView(&view);
        const record = self.provenance_records.get(id) orelse return null;
        return if (record.creation_epoch <= view.epoch) record else null;
    }

    pub const ObservationInput = struct {
        object: ObjectId,
        key: []const u8,
        magnitude: f64,
        /// Unit of `magnitude`. A different unit is accepted when this transaction or
        /// an earlier one registered the conversion into the key's unit.
        unit: []const u8,
        conditions: []const u8 = "",
        method: []const u8,
        provenance: ProvenanceId,
        confidence: f32,
    };

    /// Registers one direction of a unit conversion. The factor is part of the
    /// definition the caller supplies. The opposite direction is a separate record.
    pub fn registerUnitConversion(self: *KernelStore, tx: Transaction, conversion: UnitConversion) !void {
        var record = conversion;
        record.creation_epoch = 0;
        try self.stageUnitConversion(tx, record);
    }

    fn stageUnitConversion(self: *KernelStore, tx: Transaction, record: UnitConversion) !void {
        try self.checkTransaction(tx);
        try self.validateUnitConversion(record);
        var copy = record;
        copy.dimension = try self.dupe(record.dimension);
        copy.from_unit = try self.dupe(record.from_unit);
        copy.to_unit = try self.dupe(record.to_unit);
        try self.pending_conversions.append(self.allocator, copy);
    }

    fn validateUnitConversion(self: *const KernelStore, record: UnitConversion) !void {
        if (record.creation_epoch != 0) return error.InvalidUnitConversion;
        if (!hasText(record.dimension) or !hasText(record.from_unit) or !hasText(record.to_unit))
            return error.InvalidUnitConversion;
        if (std.mem.eql(u8, record.from_unit, record.to_unit)) return error.InvalidUnitConversion;
        if (!std.math.isFinite(record.factor) or record.factor <= 0) return error.InvalidUnitConversion;
        if (self.findConversion(record.dimension, record.from_unit, record.to_unit) != null)
            return error.UnitConversionExists;
    }

    fn conversionMatches(record: UnitConversion, dimension: []const u8, from_unit: []const u8, to_unit: []const u8) bool {
        return std.mem.eql(u8, record.dimension, dimension) and
            std.mem.eql(u8, record.from_unit, from_unit) and
            std.mem.eql(u8, record.to_unit, to_unit);
    }

    fn findConversion(self: *const KernelStore, dimension: []const u8, from_unit: []const u8, to_unit: []const u8) ?UnitConversion {
        for (self.pending_conversions.items) |record| {
            if (conversionMatches(record, dimension, from_unit, to_unit)) return record;
        }
        var it = self.unit_conversions.valueIterator();
        while (it.next()) |record| {
            if (conversionMatches(record.*, dimension, from_unit, to_unit)) return record.*;
        }
        return null;
    }

    /// Records one observation in the key's unit. The magnitude is converted first
    /// when the reported unit differs. A simulated draw is not an observation and
    /// this function never stores one.
    pub fn recordObservation(self: *KernelStore, tx: Transaction, input: ObservationInput) !ObservationId {
        try self.checkTransaction(tx);
        try self.checkWritable(input.object);
        const id = self.next_observation;
        self.next_observation = try std.math.add(ObservationId, id, 1);
        errdefer self.next_observation = id;
        const record = try self.observationFromInput(input, id);
        try self.stageObservationRecord(tx, record);
        return id;
    }

    fn observationFromInput(self: *KernelStore, input: ObservationInput, id: ObservationId) !Observation {
        const definition = self.keyForWrite(input.key) orelse return error.UnregisteredPropertyKey;
        if (definition.value_type != .quantity) return error.NotAQuantity;
        const dimension = definition.dimension orelse return error.InvalidKeyDefinition;
        const unit = definition.unit orelse return error.InvalidKeyDefinition;
        if (!std.math.isFinite(input.magnitude)) return error.InvalidMagnitude;
        if (!hasText(input.unit)) return error.InvalidUnitConversion;
        const canonical = if (std.mem.eql(u8, input.unit, unit))
            input.magnitude
        else blk: {
            const conversion = self.findConversion(dimension, input.unit, unit) orelse
                return error.UnitConversionRequired;
            const converted = input.magnitude * conversion.factor;
            if (!std.math.isFinite(converted)) return error.InvalidMagnitude;
            break :blk converted;
        };
        return .{
            .id = id,
            .object = input.object,
            .key = input.key,
            .magnitude = canonical,
            .dimension = dimension,
            .unit = unit,
            .reported_magnitude = input.magnitude,
            .reported_unit = input.unit,
            .conditions = std.mem.trim(u8, input.conditions, " \t\r\n"),
            .method = std.mem.trim(u8, input.method, " \t\r\n"),
            .provenance = input.provenance,
            .confidence = input.confidence,
        };
    }

    fn stageObservationRecord(self: *KernelStore, tx: Transaction, record: Observation) !void {
        try self.checkTransaction(tx);
        try self.validateObservation(record);
        try self.pending_observations.append(self.allocator, try self.copyObservation(record));
    }

    fn copyObservation(self: *KernelStore, record: Observation) !Observation {
        var copy = record;
        copy.key = try self.dupe(record.key);
        copy.dimension = try self.dupe(record.dimension);
        copy.unit = try self.dupe(record.unit);
        copy.reported_unit = try self.dupe(record.reported_unit);
        copy.conditions = try self.dupe(record.conditions);
        copy.method = try self.dupe(record.method);
        return copy;
    }

    fn validateObservation(self: *const KernelStore, record: Observation) !void {
        if (record.creation_epoch != 0 or record.id == 0 or record.id == std.math.maxInt(u64))
            return error.InvalidObservation;
        if (!std.math.isFinite(record.magnitude) or !std.math.isFinite(record.reported_magnitude))
            return error.InvalidMagnitude;
        try checkConfidence(record.confidence);
        if (!hasText(record.method) or !hasText(record.reported_unit)) return error.MissingObservationMethod;
        try self.validateProvenanceReference(record.provenance);
        const definition = self.keyForWrite(record.key) orelse return error.UnregisteredPropertyKey;
        if (definition.value_type != .quantity) return error.NotAQuantity;
        const dimension = definition.dimension orelse return error.InvalidKeyDefinition;
        const unit = definition.unit orelse return error.InvalidKeyDefinition;
        if (!std.mem.eql(u8, record.dimension, dimension)) return error.DimensionMismatch;
        if (!std.mem.eql(u8, record.unit, unit)) return error.UnitMismatch;
        if (self.objectForWrite(record.object) == null) return error.ObjectNotFound;
        try self.checkNotCommittedMerged(record.object);
    }

    /// The observations of one object, key, and condition visible in the view.
    /// Center is the arithmetic mean and spread is the sample standard deviation.
    pub fn quantitySummary(
        self: *KernelStore,
        view: View,
        object_id: ObjectId,
        key: []const u8,
        conditions: []const u8,
    ) !QuantitySummary {
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        var series = try self.collectSeries(active, object_id, key, conditions);
        defer series.deinit(self.allocator);
        const magnitudes = try self.allocator.alloc(f64, series.items.len);
        defer self.allocator.free(magnitudes);
        for (series.items, magnitudes) |record, *magnitude| magnitude.* = record.magnitude;
        return quantities.summarize(magnitudes);
    }

    /// Compares two visible series on one quantity key (Section 11.23). Each side
    /// uses the existing arithmetic mean. The right center is the cutoff: the left
    /// side is greater only when its center is strictly above that value. Equality
    /// is not greater. An empty side returns `error.NoObservations`. A reference
    /// group is not consulted, and no descriptive word is stored. The call writes
    /// nothing.
    pub fn compareQuantity(
        self: *KernelStore,
        view: View,
        left_id: ObjectId,
        right_id: ObjectId,
        key: []const u8,
        conditions: []const u8,
    ) !quantities.QuantityComparison {
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        const definition = self.keyAtEpoch(key, active.epoch) orelse return error.UnregisteredPropertyKey;
        if (definition.value_type != .quantity) return error.NotAQuantity;
        var left_series = try self.collectSeries(active, left_id, key, conditions);
        defer left_series.deinit(self.allocator);
        var right_series = try self.collectSeries(active, right_id, key, conditions);
        defer right_series.deinit(self.allocator);
        const left_values = try self.allocator.alloc(f64, left_series.items.len);
        defer self.allocator.free(left_values);
        const right_values = try self.allocator.alloc(f64, right_series.items.len);
        defer self.allocator.free(right_values);
        for (left_series.items, left_values) |record, *magnitude| magnitude.* = record.magnitude;
        for (right_series.items, right_values) |record, *magnitude| magnitude.* = record.magnitude;
        const left = try quantities.summarize(left_values);
        const right = try quantities.summarize(right_values);
        if (!std.math.isFinite(left.center) or !std.math.isFinite(right.center)) return error.InvalidMagnitude;
        return .{
            .left = left,
            .right = right,
            .order = quantities.orderOfCenters(left.center, right.center),
        };
    }

    /// SAMPLE. Draws one recorded observation with the run's seeded stream. The draw
    /// is not stored, and the run's new position is durable only when the caller
    /// records the run.
    pub fn sampleQuantity(
        self: *KernelStore,
        view: View,
        random_run: *Run,
        component: []const u8,
        object_id: ObjectId,
        key: []const u8,
        conditions: []const u8,
    ) !QuantitySample {
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        var series = try self.collectSeries(active, object_id, key, conditions);
        defer series.deinit(self.allocator);
        if (series.items.len == 0) return error.NoObservations;
        const draw = try random_run.nextFloat(component);
        const index = try quantities.empiricalIndex(draw, series.items.len);
        const chosen = series.items[index];
        return .{
            .observation = chosen.id,
            .magnitude = chosen.magnitude,
            .unit = chosen.unit,
            .dimension = chosen.dimension,
            .stream_position = random_run.position(component),
        };
    }

    /// What-if (Section 11.23). With no accepted theory, the draw is the empirical
    /// sample. The result is marked simulated and is not stored. An accepted theory
    /// has no stated draw, so the call returns `error.UncheckedTheoryDraw` and does
    /// not move the stream. A named record that is not a hypothesis is rejected.
    /// An empty series returns `error.NoObservations` and does not move the stream.
    pub fn drawWhatIf(
        self: *KernelStore,
        view: View,
        random_run: *Run,
        component: []const u8,
        object_id: ObjectId,
        key: []const u8,
        conditions: []const u8,
        theory: ?ConclusionId,
    ) !SimulatedDraw {
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        if (theory) |id| {
            const record = versionAtEpoch(ConclusionRecord, &self.conclusion_versions, id, active.epoch) orelse return error.ConclusionNotFound;
            if (!record.hypothesis) return error.NotAHypothesis;
            if (record.status == .accepted) return error.UncheckedTheoryDraw;
        }
        var series = try self.collectSeries(active, object_id, key, conditions);
        defer series.deinit(self.allocator);
        if (series.items.len == 0) return error.NoObservations;
        const draw = try random_run.nextFloat(component);
        const index = try quantities.empiricalIndex(draw, series.items.len);
        const chosen = series.items[index];
        return .{
            .observation = chosen.id,
            .magnitude = chosen.magnitude,
            .unit = chosen.unit,
            .dimension = chosen.dimension,
            .stream_position = random_run.position(component),
            .simulated = true,
        };
    }

    fn collectSeries(
        self: *KernelStore,
        view: *const View,
        object_id: ObjectId,
        key: []const u8,
        conditions: []const u8,
    ) !std.ArrayListUnmanaged(Observation) {
        const resolved = try self.getVisibleObjectAtEpoch(view, object_id);
        const wanted = std.mem.trim(u8, conditions, " \t\r\n");
        var series: std.ArrayListUnmanaged(Observation) = .empty;
        errdefer series.deinit(self.allocator);
        var it = self.observations.iterator();
        while (it.next()) |entry| {
            try checkTimeBudget(view);
            const record = entry.value_ptr.*;
            if (record.creation_epoch > view.epoch or record.confidence < view.confidence_floor) continue;
            if (!std.mem.eql(u8, record.key, key) or !std.mem.eql(u8, record.conditions, wanted)) continue;
            const holder = self.getVisibleObjectAtEpoch(view, record.object) catch |err| switch (err) {
                error.ObjectNotFound, error.WorldHidden, error.DeprecatedHidden, error.BelowConfidenceFloor => continue,
                else => return err,
            };
            if (holder.id != resolved.id) continue;
            try series.append(self.allocator, record);
        }
        std.mem.sort(Observation, series.items, {}, struct {
            fn less(_: void, a: Observation, b: Observation) bool {
                return a.id < b.id;
            }
        }.less);
        return series;
    }

    pub const DerivedQuantityInput = struct {
        object: ObjectId,
        key: []const u8,
        left_object: ObjectId,
        left_key: []const u8,
        left_conditions: []const u8 = "",
        right_object: ObjectId,
        right_key: []const u8,
        right_conditions: []const u8 = "",
        method: []const u8,
        provenance: ProvenanceId,
        confidence: f32,
    };

    /// Records the ratio of two stored quantity series (Section 11.23). The magnitude
    /// is the left mean divided by the right mean after the right mean is converted
    /// into the left key's unit. The spread is the delta-method standard error of
    /// that ratio. The result key's dimension and unit are stored as labels. One
    /// derived quantity exists per result object and key. Later versions keep the
    /// inputs, method, provenance, and confidence from the first version.
    pub fn recordDerivedQuantity(self: *KernelStore, tx: Transaction, input: DerivedQuantityInput) !DerivedQuantityId {
        try self.checkTransaction(tx);
        try self.checkWritable(input.object);
        try self.checkWritable(input.left_object);
        try self.checkWritable(input.right_object);
        if (self.objectForWrite(input.object) == null or
            self.objectForWrite(input.left_object) == null or
            self.objectForWrite(input.right_object) == null) return error.ObjectNotFound;
        const result_key = try self.quantityKey(input.key);
        const left_key = try self.quantityKey(input.left_key);
        const right_key = try self.quantityKey(input.right_key);
        if (!std.mem.eql(u8, left_key.dimension.?, right_key.dimension.?)) return error.DimensionMismatch;
        const method = std.mem.trim(u8, input.method, " \t\r\n");
        if (!hasText(method)) return error.MissingObservationMethod;
        try self.validateProvenanceReference(input.provenance);
        try checkConfidence(input.confidence);
        if (self.findDerived(input.object, input.key) != null) return error.DerivedQuantityExists;
        const built = try self.buildDerived(input, result_key, method);
        defer self.allocator.free(built.left.observations);
        defer self.allocator.free(built.right.observations);
        const id = self.next_derived;
        self.next_derived = try std.math.add(DerivedQuantityId, id, 1);
        errdefer self.next_derived = id;
        var record = built;
        record.id = id;
        record.version = 1;
        try self.stageDerivedRecord(tx, record);
        return id;
    }

    /// The derived quantity whose result object resolves to `object_id` at the view's
    /// epoch. The stored magnitude, spread, and ratio-check result are returned as
    /// they were committed. A confidence below the view's floor hides the record.
    /// A hidden or missing result object is an error.
    pub fn getDerivedQuantity(self: *KernelStore, view: View, object_id: ObjectId, key: []const u8) !?DerivedQuantity {
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        const resolved = try self.getVisibleObjectAtEpoch(active, object_id);
        var selected: ?DerivedQuantity = null;
        var it = self.derived_versions.iterator();
        while (it.next()) |entry| {
            try checkTimeBudget(active);
            const version = versionAtEpoch(DerivedQuantity, &self.derived_versions, entry.key_ptr.*, active.epoch) orelse continue;
            if (!std.mem.eql(u8, version.key, key)) continue;
            const holder = self.getVisibleObjectAtEpoch(active, version.object) catch |err| switch (err) {
                error.ObjectNotFound, error.WorldHidden, error.DeprecatedHidden, error.BelowConfidenceFloor => continue,
                else => return err,
            };
            if (holder.id != resolved.id) continue;
            if (selected) |current| if (current.id < version.id) continue;
            selected = version;
        }
        const record = selected orelse return null;
        if (record.confidence < active.confidence_floor) return null;
        return record;
    }

    /// Records the observed distribution of a stated reference group (Section 11.23).
    /// The summary is the existing arithmetic mean, sample standard deviation, and
    /// minimum and maximum. One label exists per result object, key, and conditions.
    /// The group is fixed on the first version. A later observation in that group
    /// writes a new version at commit. No descriptive word is stored, and a conclusion
    /// is not marked, because the specification gives no boundary. An empty group
    /// writes nothing.
    pub fn recordDerivedLabel(
        self: *KernelStore,
        tx: Transaction,
        object: ObjectId,
        key: []const u8,
        conditions: []const u8,
        group: []const ObjectId,
    ) !DerivedLabelId {
        try self.checkTransaction(tx);
        try self.checkWritable(object);
        if (self.objectForWrite(object) == null) return error.ObjectNotFound;
        _ = try self.quantityKey(key);
        const wanted = std.mem.trim(u8, conditions, " \t\r\n");
        try self.validateLabelGroup(group);
        if (self.findLabel(object, key, wanted) != null) return error.DerivedLabelExists;
        const measured = try self.measureLabel(group, key, wanted);
        defer self.allocator.free(measured.observations);
        const id = self.next_derived_label;
        self.next_derived_label = try std.math.add(DerivedLabelId, id, 1);
        errdefer self.next_derived_label = id;
        try self.stageLabelRecord(tx, .{
            .id = id,
            .version = 1,
            .object = object,
            .key = key,
            .conditions = wanted,
            .group = group,
            .observations = measured.observations,
            .sample_count = @intCast(measured.observations.len),
            .center = measured.summary.center,
            .spread = measured.summary.spread,
            .minimum = measured.summary.minimum,
            .maximum = measured.summary.maximum,
        });
        return id;
    }

    /// The derived label committed for this object, key, and conditions at the view's
    /// epoch. The stored distribution is returned as it was committed. A hidden or
    /// missing result object is an error.
    pub fn getDerivedLabel(
        self: *KernelStore,
        view: View,
        object_id: ObjectId,
        key: []const u8,
        conditions: []const u8,
    ) !?DerivedLabel {
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        const resolved = try self.getVisibleObjectAtEpoch(active, object_id);
        const wanted = std.mem.trim(u8, conditions, " \t\r\n");
        var selected: ?DerivedLabel = null;
        var it = self.label_versions.iterator();
        while (it.next()) |entry| {
            try checkTimeBudget(active);
            const version = versionAtEpoch(DerivedLabel, &self.label_versions, entry.key_ptr.*, active.epoch) orelse continue;
            if (!std.mem.eql(u8, version.key, key) or !std.mem.eql(u8, version.conditions, wanted)) continue;
            const holder = self.getVisibleObjectAtEpoch(active, version.object) catch |err| switch (err) {
                error.ObjectNotFound, error.WorldHidden, error.DeprecatedHidden, error.BelowConfidenceFloor => continue,
                else => return err,
            };
            if (holder.id != resolved.id) continue;
            if (selected) |current| if (current.id < version.id) continue;
            selected = version;
        }
        return selected;
    }

    /// Reads the recorded distribution named by large or heavy (Section 11.23).
    /// Large reads `measures.size_key`. Heavy reads `measures.density_key`. The two
    /// keys must name different dimensions, so a size distribution is not returned
    /// for heavy and a density distribution is not returned for large. Small, fast,
    /// and any other word stay unchecked. No boundary is applied, no word is stored,
    /// and the call writes nothing.
    pub fn derivedLabelForWord(
        self: *KernelStore,
        view: View,
        object_id: ObjectId,
        conditions: []const u8,
        word: []const u8,
        measures: DescriptiveMeasures,
    ) !?DerivedLabel {
        const key = try quantities.keyForDescriptiveWord(word, measures);
        const active = try self.validateView(&view);
        const size_key = self.keyAtEpoch(measures.size_key, active.epoch) orelse return error.UnregisteredPropertyKey;
        const density_key = self.keyAtEpoch(measures.density_key, active.epoch) orelse return error.UnregisteredPropertyKey;
        if (size_key.value_type != .quantity or density_key.value_type != .quantity) return error.NotAQuantity;
        const size_dimension = size_key.dimension orelse return error.InvalidKeyDefinition;
        const density_dimension = density_key.dimension orelse return error.InvalidKeyDefinition;
        if (!hasText(size_dimension) or !hasText(density_dimension)) return error.InvalidKeyDefinition;
        if (std.mem.eql(u8, size_dimension, density_dimension)) return error.MeasuresNotDistinct;
        return self.getDerivedLabel(view, object_id, key, conditions);
    }

    /// Stores the discrete proportion result for a derived ratio. The goal must
    /// already be committed: a goal created in this transaction is rejected, because
    /// the derived frame is journaled before the goal frame. The margin and minimum
    /// size are snapshotted onto the ratio. The same goal, snapshot, reference, and
    /// result write no new version. A pending ratio is updated in place, so a check
    /// attached to version 1 is not a change. A later version marks dependents when
    /// the discrete result changes, including a change inside the spread tolerance.
    pub fn recordRatioCheck(
        self: *KernelStore,
        tx: Transaction,
        derived_id: DerivedQuantityId,
        goal_id: GoalId,
        reference: []const f64,
    ) !RatioCheckResult {
        try self.checkTransaction(tx);
        const current = self.derivedForWrite(derived_id) orelse return error.DerivedQuantityNotFound;
        const recorded = self.committedGoal(goal_id) orelse {
            for (self.pending_goals.items) |pending| {
                if (pending.id == goal_id) return error.InvalidGoal;
            }
            return error.GoalNotFound;
        };
        for (reference) |value| {
            if (!std.math.isFinite(value)) return error.InvalidMagnitude;
        }
        const result = try ratioCheckResult(current.magnitude, reference, recorded.proportion_margin, recorded.minimum_reference_size);
        if (self.derivedPending(derived_id)) {
            for (self.pending_derived.items) |*record| {
                if (record.id != derived_id) continue;
                const previous_goal = record.ratio_goal;
                const previous_reference = record.ratio_reference;
                const previous_margin = record.ratio_margin;
                const previous_minimum = record.ratio_minimum_size;
                const previous_result = record.ratio_result;
                const owned = try self.arena.allocator().dupe(f64, reference);
                record.ratio_goal = goal_id;
                record.ratio_reference = owned;
                record.ratio_margin = recorded.proportion_margin;
                record.ratio_minimum_size = recorded.minimum_reference_size;
                record.ratio_result = result;
                self.validateRatioCheck(record.*) catch |err| {
                    record.ratio_goal = previous_goal;
                    record.ratio_reference = previous_reference;
                    record.ratio_margin = previous_margin;
                    record.ratio_minimum_size = previous_minimum;
                    record.ratio_result = previous_result;
                    return err;
                };
                return result;
            }
            return error.DerivedQuantityNotFound;
        }
        var candidate = current;
        candidate.ratio_goal = goal_id;
        candidate.ratio_reference = reference;
        candidate.ratio_margin = recorded.proportion_margin;
        candidate.ratio_minimum_size = recorded.minimum_reference_size;
        candidate.ratio_result = result;
        if (sameRatioCheck(current, candidate)) return result;
        candidate.version = std.math.add(u32, current.version, 1) catch return error.InvalidDerivedQuantity;
        candidate.creation_epoch = 0;
        try self.stageDerivedRecord(tx, candidate);
        return result;
    }

    fn quantityKey(self: *const KernelStore, key: []const u8) !KeyDefinition {
        const definition = self.keyForWrite(key) orelse return error.UnregisteredPropertyKey;
        if (definition.value_type != .quantity) return error.NotAQuantity;
        const dimension = definition.dimension orelse return error.InvalidKeyDefinition;
        const unit = definition.unit orelse return error.InvalidKeyDefinition;
        if (!hasText(dimension) or !hasText(unit)) return error.InvalidKeyDefinition;
        return definition;
    }

    fn buildDerived(
        self: *KernelStore,
        input: DerivedQuantityInput,
        result_key: KeyDefinition,
        method: []const u8,
    ) !DerivedQuantity {
        const template = DerivedQuantity{
            .id = 0,
            .version = 1,
            .object = input.object,
            .key = input.key,
            .operation = .ratio,
            .magnitude = 0,
            .dimension = result_key.dimension.?,
            .unit = result_key.unit.?,
            .left = .{
                .object = input.left_object,
                .key = input.left_key,
                .conditions = std.mem.trim(u8, input.left_conditions, " \t\r\n"),
                .observations = &.{},
                .sample_count = 0,
            },
            .right = .{
                .object = input.right_object,
                .key = input.right_key,
                .conditions = std.mem.trim(u8, input.right_conditions, " \t\r\n"),
                .observations = &.{},
                .sample_count = 0,
            },
            .method = method,
            .provenance = input.provenance,
            .confidence = input.confidence,
        };
        const measured = try self.measureDerived(template);
        var record = template;
        record.magnitude = measured.magnitude;
        record.spread = measured.spread;
        record.left.observations = measured.left_ids;
        record.right.observations = measured.right_ids;
        record.left.sample_count = @intCast(measured.left_ids.len);
        record.right.sample_count = @intCast(measured.right_ids.len);
        return record;
    }

    const DerivedMeasure = struct {
        magnitude: f64,
        spread: f64,
        left_ids: []ObservationId,
        right_ids: []ObservationId,
    };

    fn measureDerived(self: *KernelStore, record: DerivedQuantity) !DerivedMeasure {
        const left_key = try self.quantityKey(record.left.key);
        const right_key = try self.quantityKey(record.right.key);
        var left = try self.collectWriteSeries(record.left.object, record.left.key, record.left.conditions);
        defer left.deinit(self.allocator);
        var right = try self.collectWriteSeries(record.right.object, record.right.key, record.right.conditions);
        defer right.deinit(self.allocator);
        const ratio = try self.ratioOfSeries(left_key, right_key, left.items, right.items);
        const left_ids = try self.allocator.alloc(ObservationId, left.items.len);
        errdefer self.allocator.free(left_ids);
        const right_ids = try self.allocator.alloc(ObservationId, right.items.len);
        errdefer self.allocator.free(right_ids);
        for (left.items, left_ids) |item, *id| id.* = item.id;
        for (right.items, right_ids) |item, *id| id.* = item.id;
        return .{
            .magnitude = ratio.magnitude,
            .spread = ratio.spread,
            .left_ids = left_ids,
            .right_ids = right_ids,
        };
    }

    fn ratioOfSeries(
        self: *const KernelStore,
        left_key: KeyDefinition,
        right_key: KeyDefinition,
        left: []const Observation,
        right: []const Observation,
    ) !struct { magnitude: f64, spread: f64 } {
        const left_dimension = left_key.dimension.?;
        const right_dimension = right_key.dimension.?;
        if (!std.mem.eql(u8, left_dimension, right_dimension)) return error.DimensionMismatch;
        if (left.len == 0 or right.len == 0) return error.NoObservations;
        const left_values = try self.allocator.alloc(f64, left.len);
        defer self.allocator.free(left_values);
        const right_values = try self.allocator.alloc(f64, right.len);
        defer self.allocator.free(right_values);
        for (left, left_values) |record, *slot| slot.* = record.magnitude;
        const left_unit = left_key.unit.?;
        const right_unit = right_key.unit.?;
        const factor: f64 = if (std.mem.eql(u8, left_unit, right_unit))
            1
        else blk: {
            const conversion = self.findConversion(left_dimension, right_unit, left_unit) orelse
                return error.UnitConversionRequired;
            break :blk conversion.factor;
        };
        for (right, right_values) |record, *slot| {
            const converted = record.magnitude * factor;
            if (!std.math.isFinite(converted)) return error.InvalidMagnitude;
            slot.* = converted;
        }
        return .{
            .magnitude = try quantities.ratioOfMeans(left_values, right_values),
            .spread = try quantities.ratioSpread(left_values, right_values),
        };
    }

    /// Observations committed so far, plus observations staged in this transaction.
    /// The object's merge redirect is followed, as a summary follows it for a view.
    fn collectWriteSeries(
        self: *KernelStore,
        object_id: ObjectId,
        key: []const u8,
        conditions: []const u8,
    ) !std.ArrayListUnmanaged(Observation) {
        const resolved = try self.resolveWriteObject(object_id);
        const wanted = std.mem.trim(u8, conditions, " \t\r\n");
        var series: std.ArrayListUnmanaged(Observation) = .empty;
        errdefer series.deinit(self.allocator);
        for (self.pending_observations.items) |record|
            try self.appendSeriesObservation(&series, resolved, key, wanted, record);
        var it = self.observations.iterator();
        while (it.next()) |entry|
            try self.appendSeriesObservation(&series, resolved, key, wanted, entry.value_ptr.*);
        std.mem.sort(Observation, series.items, {}, struct {
            fn less(_: void, a: Observation, b: Observation) bool {
                return a.id < b.id;
            }
        }.less);
        return series;
    }

    fn appendSeriesObservation(
        self: *const KernelStore,
        series: *std.ArrayListUnmanaged(Observation),
        resolved: ObjectId,
        key: []const u8,
        conditions: []const u8,
        record: Observation,
    ) !void {
        if (!std.mem.eql(u8, record.key, key) or !std.mem.eql(u8, record.conditions, conditions)) return;
        const holder = self.resolveWriteObject(record.object) catch |err| switch (err) {
            error.ObjectNotFound, error.BrokenRedirect => return,
        };
        if (holder != resolved) return;
        try series.append(self.allocator, record);
    }

    fn resolveWriteObject(self: *const KernelStore, id: ObjectId) !ObjectId {
        var current = id;
        var hops: usize = 0;
        const limit = self.object_versions.count() + self.pending_objects.items.len;
        while (hops <= limit) : (hops += 1) {
            const record = self.objectForWrite(current) orelse return error.ObjectNotFound;
            if (record.status != .merged) return current;
            current = record.redirect_to orelse return error.BrokenRedirect;
        }
        return error.BrokenRedirect;
    }

    fn findDerived(self: *const KernelStore, object_id: ObjectId, key: []const u8) ?DerivedQuantity {
        var index = self.pending_derived.items.len;
        while (index > 0) {
            index -= 1;
            const record = self.pending_derived.items[index];
            if (record.object == object_id and std.mem.eql(u8, record.key, key)) return record;
        }
        var it = self.derived_versions.valueIterator();
        while (it.next()) |versions| {
            if (versions.items.len == 0) continue;
            const latest = versions.items[versions.items.len - 1];
            if (latest.object == object_id and std.mem.eql(u8, latest.key, key)) return latest;
        }
        return null;
    }

    fn derivedForWrite(self: *const KernelStore, id: DerivedQuantityId) ?DerivedQuantity {
        return latestOf(DerivedQuantity, self.pending_derived.items, &self.derived_versions, id);
    }

    fn derivedPending(self: *const KernelStore, id: DerivedQuantityId) bool {
        for (self.pending_derived.items) |record| if (record.id == id) return true;
        return false;
    }

    fn committedGoal(self: *const KernelStore, id: GoalId) ?GoalRecord {
        const versions = self.goal_versions.get(id) orelse return null;
        if (versions.items.len == 0) return null;
        return self.goalForWrite(id);
    }

    /// Recomputes derived quantities after the transaction's observations are staged
    /// and before those records are journaled. A pending derived quantity is refreshed
    /// in place, so a ratio recorded in the same transaction as its observations names
    /// every observation. An already committed ratio gains one new version when its
    /// magnitude, its spread, its input lists, or its stored ratio check change.
    /// Commit fails when a ratio can no longer be computed, instead of keeping input
    /// references that no longer match. A conclusion that names the derived quantity
    /// is marked when the center moves by more than twice the previous spread, or
    /// when the stored ratio-check result changes. Twice is the recorded author
    /// hypothesis `quantity_change_multiple`. A derived label is revised separately
    /// and is not marked here.
    fn reviseDerivedQuantities(self: *KernelStore, tx: Transaction) !void {
        for (self.pending_derived.items) |*record| {
            const measured = try self.measureDerived(record.*);
            defer self.allocator.free(measured.left_ids);
            defer self.allocator.free(measured.right_ids);
            const left_ids = try self.arena.allocator().dupe(ObservationId, measured.left_ids);
            const right_ids = try self.arena.allocator().dupe(ObservationId, measured.right_ids);
            record.magnitude = measured.magnitude;
            record.spread = measured.spread;
            record.left.observations = left_ids;
            record.right.observations = right_ids;
            record.left.sample_count = @intCast(left_ids.len);
            record.right.sample_count = @intCast(right_ids.len);
            try self.refreshRatioCheck(record);
            try self.validateRatioCheck(record.*);
        }
        var ids: std.ArrayListUnmanaged(DerivedQuantityId) = .empty;
        defer ids.deinit(self.allocator);
        var it = self.derived_versions.keyIterator();
        while (it.next()) |id| try ids.append(self.allocator, id.*);
        std.mem.sort(DerivedQuantityId, ids.items, {}, struct {
            fn less(_: void, a: DerivedQuantityId, b: DerivedQuantityId) bool {
                return a < b;
            }
        }.less);
        for (ids.items) |id| {
            if (self.derivedPending(id)) continue;
            const versions = self.derived_versions.get(id) orelse continue;
            if (versions.items.len == 0) continue;
            const latest = versions.items[versions.items.len - 1];
            const measured = try self.measureDerived(latest);
            defer self.allocator.free(measured.left_ids);
            defer self.allocator.free(measured.right_ids);
            var next = latest;
            next.version = std.math.add(u32, latest.version, 1) catch return error.InvalidDerivedQuantity;
            next.creation_epoch = 0;
            next.magnitude = measured.magnitude;
            next.spread = measured.spread;
            next.left.observations = measured.left_ids;
            next.right.observations = measured.right_ids;
            next.left.sample_count = @intCast(measured.left_ids.len);
            next.right.sample_count = @intCast(measured.right_ids.len);
            try self.refreshRatioCheck(&next);
            if (latest.magnitude == next.magnitude and latest.spread == next.spread and
                std.mem.eql(ObservationId, latest.left.observations, next.left.observations) and
                std.mem.eql(ObservationId, latest.right.observations, next.right.observations) and
                sameRatioCheck(latest, next))
                continue;
            try self.stageDerivedRecord(tx, next);
        }
    }

    fn refreshRatioCheck(self: *KernelStore, record: *DerivedQuantity) !void {
        const goal_id = record.ratio_goal orelse return;
        const goal = self.goalForWrite(goal_id) orelse return error.GoalNotFound;
        record.ratio_margin = goal.proportion_margin;
        record.ratio_minimum_size = goal.minimum_reference_size;
        record.ratio_result = try ratioCheckResult(record.magnitude, record.ratio_reference, goal.proportion_margin, goal.minimum_reference_size);
    }

    fn validateRatioCheck(self: *const KernelStore, record: DerivedQuantity) !void {
        try ratioCheckAgrees(record);
        const goal_id = record.ratio_goal orelse return;
        const versions = self.goal_versions.get(goal_id) orelse return error.GoalNotFound;
        if (versions.items.len == 0) return error.GoalNotFound;
    }

    fn ratioCheckResult(
        magnitude: f64,
        reference: []const f64,
        margin: ?f32,
        minimum: ?u32,
    ) !RatioCheckResult {
        const report = try walls.proportionReport(magnitude, reference, margin, minimum);
        if (report.unchecked or report.inside_widened_range == null) return .unchecked;
        return if (report.inside_widened_range.?) .inside else .outside;
    }

    fn ratioCheckAgrees(record: DerivedQuantity) !void {
        if (record.ratio_goal == null) {
            if (record.ratio_result != null or record.ratio_reference.len != 0 or
                record.ratio_margin != null or record.ratio_minimum_size != null)
                return error.InvalidDerivedQuantity;
            return;
        }
        if (record.ratio_result == null) return error.InvalidDerivedQuantity;
        for (record.ratio_reference) |value| {
            if (!std.math.isFinite(value)) return error.InvalidMagnitude;
        }
        const expected = try ratioCheckResult(record.magnitude, record.ratio_reference, record.ratio_margin, record.ratio_minimum_size);
        if (expected != record.ratio_result.?) return error.InvalidDerivedQuantity;
    }

    fn sameRatioCheck(previous: DerivedQuantity, next: DerivedQuantity) bool {
        return std.meta.eql(previous.ratio_goal, next.ratio_goal) and
            std.mem.eql(f64, previous.ratio_reference, next.ratio_reference) and
            std.meta.eql(previous.ratio_margin, next.ratio_margin) and
            previous.ratio_minimum_size == next.ratio_minimum_size and
            previous.ratio_result == next.ratio_result;
    }

    fn rejectDerivedMismatch(self: *KernelStore, record: DerivedQuantity) !void {
        const measured = try self.measureDerived(record);
        defer self.allocator.free(measured.left_ids);
        defer self.allocator.free(measured.right_ids);
        if (record.magnitude != measured.magnitude or record.spread != measured.spread or
            record.left.sample_count != measured.left_ids.len or
            record.right.sample_count != measured.right_ids.len or
            !std.mem.eql(ObservationId, record.left.observations, measured.left_ids) or
            !std.mem.eql(ObservationId, record.right.observations, measured.right_ids))
            return error.InvalidJournal;
        // The snapshot is checked against itself. The goal frame may not be applied
        // yet, and the snapshot is not required to equal a later goal version.
        try ratioCheckAgrees(record);
    }

    fn stageDerivedRecord(self: *KernelStore, tx: Transaction, record: DerivedQuantity) !void {
        try self.checkTransaction(tx);
        try self.validateDerived(record);
        for (self.pending_derived.items) |existing| {
            if (existing.id == record.id) return error.InvalidDerivedQuantity;
        }
        try self.pending_derived.append(self.allocator, try self.copyDerived(record));
    }

    fn copyDerived(self: *KernelStore, record: DerivedQuantity) !DerivedQuantity {
        const prior = if (record.version == 1) null else self.derivedForWrite(record.id);
        var copy = record;
        if (prior) |previous| {
            copy.key = previous.key;
            copy.dimension = previous.dimension;
            copy.unit = previous.unit;
            copy.method = previous.method;
            copy.operation = previous.operation;
            copy.object = previous.object;
            copy.provenance = previous.provenance;
            copy.confidence = previous.confidence;
            copy.left.object = previous.left.object;
            copy.left.key = previous.left.key;
            copy.left.conditions = previous.left.conditions;
            copy.right.object = previous.right.object;
            copy.right.key = previous.right.key;
            copy.right.conditions = previous.right.conditions;
        } else {
            copy.key = try self.dupe(record.key);
            copy.dimension = try self.dupe(record.dimension);
            copy.unit = try self.dupe(record.unit);
            copy.method = try self.dupe(record.method);
            copy.left.key = try self.dupe(record.left.key);
            copy.left.conditions = try self.dupe(record.left.conditions);
            copy.right.key = try self.dupe(record.right.key);
            copy.right.conditions = try self.dupe(record.right.conditions);
        }
        copy.left.observations = try self.arena.allocator().dupe(ObservationId, record.left.observations);
        copy.right.observations = try self.arena.allocator().dupe(ObservationId, record.right.observations);
        copy.ratio_reference = try self.arena.allocator().dupe(f64, record.ratio_reference);
        copy.left.sample_count = @intCast(copy.left.observations.len);
        copy.right.sample_count = @intCast(copy.right.observations.len);
        copy.creation_epoch = 0;
        return copy;
    }

    fn validateDerived(self: *const KernelStore, record: DerivedQuantity) !void {
        if (record.creation_epoch != 0 or record.id == 0 or record.id == std.math.maxInt(u64) or record.version == 0)
            return error.InvalidDerivedQuantity;
        if (record.operation != .ratio) return error.InvalidDerivedQuantity;
        if (!std.math.isFinite(record.magnitude) or !std.math.isFinite(record.spread) or record.spread < 0)
            return error.InvalidMagnitude;
        if (record.left.sample_count != record.left.observations.len or
            record.right.sample_count != record.right.observations.len)
            return error.InvalidDerivedQuantity;
        try checkConfidence(record.confidence);
        if (!hasText(record.method)) return error.MissingObservationMethod;
        try self.validateProvenanceReference(record.provenance);
        const result_key = try self.quantityKey(record.key);
        if (!std.mem.eql(u8, record.dimension, result_key.dimension.?) or
            !std.mem.eql(u8, record.unit, result_key.unit.?))
            return error.InvalidDerivedQuantity;
        const left_key = try self.quantityKey(record.left.key);
        const right_key = try self.quantityKey(record.right.key);
        if (!std.mem.eql(u8, left_key.dimension.?, right_key.dimension.?)) return error.DimensionMismatch;
        if (self.objectForWrite(record.object) == null or
            self.objectForWrite(record.left.object) == null or
            self.objectForWrite(record.right.object) == null) return error.ObjectNotFound;
        try self.checkNotCommittedMerged(record.object);
        try self.checkNotCommittedMerged(record.left.object);
        try self.checkNotCommittedMerged(record.right.object);
        const prior = self.derivedForWrite(record.id);
        if (record.version == 1) {
            if (prior != null) return error.InvalidDerivedQuantity;
            if (self.findDerived(record.object, record.key) != null) return error.DerivedQuantityExists;
            try self.validateRatioCheck(record);
            return;
        }
        const previous = prior orelse return error.InvalidDerivedQuantity;
        if (record.version != previous.version + 1) return error.InvalidDerivedQuantity;
        if (record.object != previous.object or !std.mem.eql(u8, record.key, previous.key) or
            record.operation != previous.operation or record.provenance != previous.provenance or
            record.confidence != previous.confidence or !std.mem.eql(u8, record.method, previous.method))
            return error.InvalidDerivedQuantity;
        if (record.left.object != previous.left.object or !std.mem.eql(u8, record.left.key, previous.left.key) or
            !std.mem.eql(u8, record.left.conditions, previous.left.conditions) or
            record.right.object != previous.right.object or !std.mem.eql(u8, record.right.key, previous.right.key) or
            !std.mem.eql(u8, record.right.conditions, previous.right.conditions))
            return error.InvalidDerivedQuantity;
        try self.validateRatioCheck(record);
    }

    fn validateLabelGroup(self: *const KernelStore, group: []const ObjectId) !void {
        if (group.len == 0) return error.EmptyReferenceGroup;
        for (group, 0..) |id, index| {
            if (id == 0) return error.InvalidDerivedLabel;
            const resolved = try self.resolveWriteObject(id);
            for (group[0..index]) |earlier| {
                if (earlier == id) return error.InvalidDerivedLabel;
                if (try self.resolveWriteObject(earlier) == resolved) return error.InvalidDerivedLabel;
            }
        }
    }

    fn findLabel(
        self: *const KernelStore,
        object_id: ObjectId,
        key: []const u8,
        conditions: []const u8,
    ) ?DerivedLabel {
        var index = self.pending_labels.items.len;
        while (index > 0) {
            index -= 1;
            const record = self.pending_labels.items[index];
            if (record.object == object_id and std.mem.eql(u8, record.key, key) and
                std.mem.eql(u8, record.conditions, conditions))
                return record;
        }
        var it = self.label_versions.valueIterator();
        while (it.next()) |versions| {
            if (versions.items.len == 0) continue;
            const latest = versions.items[versions.items.len - 1];
            if (latest.object == object_id and std.mem.eql(u8, latest.key, key) and
                std.mem.eql(u8, latest.conditions, conditions))
                return latest;
        }
        return null;
    }

    fn labelForWrite(self: *const KernelStore, id: DerivedLabelId) ?DerivedLabel {
        return latestOf(DerivedLabel, self.pending_labels.items, &self.label_versions, id);
    }

    fn labelPending(self: *const KernelStore, id: DerivedLabelId) bool {
        for (self.pending_labels.items) |record| if (record.id == id) return true;
        return false;
    }

    const LabelMeasure = struct {
        summary: QuantitySummary,
        observations: []ObservationId,
    };

    fn measureLabel(
        self: *KernelStore,
        group: []const ObjectId,
        key: []const u8,
        conditions: []const u8,
    ) !LabelMeasure {
        var found: std.ArrayListUnmanaged(Observation) = .empty;
        defer found.deinit(self.allocator);
        for (group) |member| {
            var series = try self.collectWriteSeries(member, key, conditions);
            defer series.deinit(self.allocator);
            try found.appendSlice(self.allocator, series.items);
        }
        std.mem.sort(Observation, found.items, {}, struct {
            fn less(_: void, a: Observation, b: Observation) bool {
                return a.id < b.id;
            }
        }.less);
        const observations = try self.allocator.alloc(ObservationId, found.items.len);
        errdefer self.allocator.free(observations);
        const values = try self.allocator.alloc(f64, found.items.len);
        defer self.allocator.free(values);
        for (found.items, observations, values) |record, *id, *value| {
            id.* = record.id;
            value.* = record.magnitude;
        }
        return .{
            .summary = try quantities.summarize(values),
            .observations = observations,
        };
    }

    fn sameLabelMeasure(record: DerivedLabel, measured: LabelMeasure) bool {
        return record.center == measured.summary.center and
            record.spread == measured.summary.spread and
            record.minimum == measured.summary.minimum and
            record.maximum == measured.summary.maximum and
            record.sample_count == measured.observations.len and
            std.mem.eql(ObservationId, record.observations, measured.observations);
    }

    /// Refreshes a label recorded in this transaction and writes one new version when
    /// a committed label's distribution changes. A conclusion that names the label
    /// is marked when that new version commits.
    fn reviseDerivedLabels(self: *KernelStore, tx: Transaction) !void {
        for (self.pending_labels.items) |*record| {
            const measured = try self.measureLabel(record.group, record.key, record.conditions);
            defer self.allocator.free(measured.observations);
            record.observations = try self.arena.allocator().dupe(ObservationId, measured.observations);
            record.sample_count = @intCast(record.observations.len);
            record.center = measured.summary.center;
            record.spread = measured.summary.spread;
            record.minimum = measured.summary.minimum;
            record.maximum = measured.summary.maximum;
        }
        var ids: std.ArrayListUnmanaged(DerivedLabelId) = .empty;
        defer ids.deinit(self.allocator);
        var it = self.label_versions.keyIterator();
        while (it.next()) |id| try ids.append(self.allocator, id.*);
        std.mem.sort(DerivedLabelId, ids.items, {}, struct {
            fn less(_: void, a: DerivedLabelId, b: DerivedLabelId) bool {
                return a < b;
            }
        }.less);
        for (ids.items) |id| {
            if (self.labelPending(id)) continue;
            const versions = self.label_versions.get(id) orelse continue;
            if (versions.items.len == 0) continue;
            const latest = versions.items[versions.items.len - 1];
            const measured = try self.measureLabel(latest.group, latest.key, latest.conditions);
            defer self.allocator.free(measured.observations);
            if (sameLabelMeasure(latest, measured)) continue;
            var next = latest;
            next.version = std.math.add(u32, latest.version, 1) catch return error.InvalidDerivedLabel;
            next.creation_epoch = 0;
            next.observations = measured.observations;
            next.sample_count = @intCast(measured.observations.len);
            next.center = measured.summary.center;
            next.spread = measured.summary.spread;
            next.minimum = measured.summary.minimum;
            next.maximum = measured.summary.maximum;
            try self.stageLabelRecord(tx, next);
        }
    }

    fn rejectLabelMismatch(self: *KernelStore, record: DerivedLabel) !void {
        const measured = try self.measureLabel(record.group, record.key, record.conditions);
        defer self.allocator.free(measured.observations);
        if (!sameLabelMeasure(record, measured)) return error.InvalidJournal;
    }

    fn stageLabelRecord(self: *KernelStore, tx: Transaction, record: DerivedLabel) !void {
        try self.checkTransaction(tx);
        try self.validateLabel(record);
        try self.rejectLabelMismatch(record);
        for (self.pending_labels.items) |existing| {
            if (existing.id == record.id) return error.InvalidDerivedLabel;
        }
        try self.pending_labels.append(self.allocator, try self.copyLabel(record));
    }

    fn copyLabel(self: *KernelStore, record: DerivedLabel) !DerivedLabel {
        const prior = if (record.version == 1) null else self.labelForWrite(record.id);
        var copy = record;
        if (prior) |previous| {
            copy.object = previous.object;
            copy.key = previous.key;
            copy.conditions = previous.conditions;
            copy.group = previous.group;
        } else {
            copy.key = try self.dupe(record.key);
            copy.conditions = try self.dupe(record.conditions);
            copy.group = try self.arena.allocator().dupe(u64, record.group);
        }
        copy.observations = try self.arena.allocator().dupe(ObservationId, record.observations);
        copy.sample_count = @intCast(copy.observations.len);
        copy.creation_epoch = 0;
        return copy;
    }

    fn validateLabel(self: *const KernelStore, record: DerivedLabel) !void {
        if (record.creation_epoch != 0 or record.id == 0 or record.id == std.math.maxInt(u64) or record.version == 0)
            return error.InvalidDerivedLabel;
        if (!std.math.isFinite(record.center) or !std.math.isFinite(record.spread) or record.spread < 0 or
            !std.math.isFinite(record.minimum) or !std.math.isFinite(record.maximum) or record.minimum > record.maximum)
            return error.InvalidMagnitude;
        if (record.sample_count != record.observations.len) return error.InvalidDerivedLabel;
        _ = try self.quantityKey(record.key);
        try self.validateLabelGroup(record.group);
        if (self.objectForWrite(record.object) == null) return error.ObjectNotFound;
        try self.checkNotCommittedMerged(record.object);
        const prior = self.labelForWrite(record.id);
        if (record.version == 1) {
            if (prior != null) return error.InvalidDerivedLabel;
            if (self.findLabel(record.object, record.key, record.conditions) != null) return error.DerivedLabelExists;
            return;
        }
        const previous = prior orelse return error.InvalidDerivedLabel;
        if (record.version != previous.version + 1) return error.InvalidDerivedLabel;
        if (record.object != previous.object or !std.mem.eql(u8, record.key, previous.key) or
            !std.mem.eql(u8, record.conditions, previous.conditions) or
            !std.mem.eql(u64, record.group, previous.group))
            return error.InvalidDerivedLabel;
    }

    pub fn getProperty(self: *KernelStore, view: View, object_id: ObjectId, key: []const u8) !?Property {
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        const resolved = self.getVisibleObjectAtEpoch(active, object_id) catch |err| switch (err) {
            error.ObjectNotFound => return null,
            else => return err,
        };
        const props = self.properties.get(resolved.id) orelse return null;
        var hidden: std.ArrayListUnmanaged(ObjectId) = .empty;
        defer hidden.deinit(self.allocator);
        var index = props.items.len;
        while (index > 0) {
            index -= 1;
            const property = props.items[index];
            try checkTimeBudget(active);
            if (property.creation_epoch > active.epoch or
                property.confidence < active.confidence_floor or
                !std.mem.eql(u8, property.key, key)) continue;
            const origin = property.merged_from orelse resolved.id;
            if (try self.originWithdrawn(&hidden, origin, property.withdrawn)) continue;
            return property;
        }
        return null;
    }

    /// True when this origin's newest visible record is withdrawn, and records the
    /// origin so older records of it are skipped. A non-withdrawn record of the origin
    /// is visible. `hidden` grows only when a withdrawal is seen.
    fn originWithdrawn(
        self: *KernelStore,
        hidden: *std.ArrayListUnmanaged(ObjectId),
        origin: ObjectId,
        withdrawn: bool,
    ) !bool {
        for (hidden.items) |blocked| {
            if (blocked == origin or self.redirectsInto(origin, blocked, false)) return true;
        }
        if (!withdrawn) return false;
        try hidden.append(self.allocator, origin);
        return true;
    }

    fn storedNameScore(
        allocator: std.mem.Allocator,
        stored: []const u8,
        query: []const u8,
        normalized_query: []const u8,
        exact_only: bool,
    ) !?NameScore {
        if (std.mem.eql(u8, stored, query)) return .{ .score = exact_name_score, .kind = .exact };
        if (exact_only) return null;
        const candidate = try normalizeName(allocator, stored);
        defer allocator.free(candidate);
        if (!std.mem.eql(u8, candidate, normalized_query)) return null;
        return .{ .score = normalized_name_score, .kind = .normalized };
    }

    fn bestStoredName(
        allocator: std.mem.Allocator,
        record: ObjectCore,
        query: []const u8,
        normalized_query: []const u8,
        exact_only: bool,
    ) !?NameScore {
        var best = try storedNameScore(allocator, record.name, query, normalized_query, exact_only);
        for (record.labels) |label| {
            const scored = try storedNameScore(allocator, label.text, query, normalized_query, exact_only) orelse continue;
            if (best == null or scored.score > best.?.score) best = scored;
        }
        return best;
    }

    /// Finds objects whose name at the view's epoch matches exactly. A merged object's
    /// name acts as an alias for its survivor. Results are deduplicated and in object-id
    /// order.
    pub fn lookupByName(self: *KernelStore, view: View, name: []const u8) !std.ArrayListUnmanaged(ObjectCore) {
        var matches = try self.lookupByNameScored(view, name, .{ .exact_only = true });
        defer matches.deinit(self.allocator);
        var result: std.ArrayListUnmanaged(ObjectCore) = .empty;
        errdefer result.deinit(self.allocator);
        try result.ensureTotalCapacity(self.allocator, matches.items.len);
        for (matches.items) |match| result.appendAssumeCapacity(match.object);
        return result;
    }

    /// LOOKUP_BY_NAME with match scores. Candidates come from the name index and are
    /// checked against the name and the labels the object had at the view's epoch.
    /// An exact name or label scores 1.0 and a name equal after normalizeName scores
    /// 0.9. A label is another name of the same object. Merged names alias their
    /// survivor, which keeps its best score. An optional kind keeps only objects
    /// with that object as a proper is-a ancestor. Ordered by score, then object id.
    pub fn lookupByNameScored(
        self: *KernelStore,
        view: View,
        name: []const u8,
        options: LookupOptions,
    ) !std.ArrayListUnmanaged(NameMatch) {
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        const normalized = try normalizeName(self.allocator, name);
        defer self.allocator.free(normalized);
        var result: std.ArrayListUnmanaged(NameMatch) = .empty;
        errdefer result.deinit(self.allocator);
        const ids = self.name_index.get(normalized) orelse return result;
        candidates: for (ids.items) |id| {
            try checkTimeBudget(active);
            const record = self.getObjectAtEpoch(active.epoch, id) catch continue;
            const scored = try bestStoredName(self.allocator, record, name, normalized, options.exact_only) orelse continue;
            const visible = self.getVisibleObjectAtEpoch(active, id) catch |err| switch (err) {
                error.ObjectNotFound, error.WorldHidden, error.DeprecatedHidden, error.BelowConfidenceFloor => continue,
                else => return err,
            };
            const match: NameMatch = .{
                .object = visible,
                .score = scored.score,
                .kind = scored.kind,
            };
            for (result.items) |*existing| {
                if (existing.object.id == visible.id) {
                    if (match.score > existing.score) existing.* = match;
                    continue :candidates;
                }
            }
            try result.append(self.allocator, match);
        }
        if (options.kind) |kind| {
            const kind_id = (try self.getVisibleObjectAtEpoch(active, kind)).id;
            var kept: usize = 0;
            for (result.items) |match| {
                var distances = try self.ancestorDistances(view, match.object.id);
                defer distances.deinit(self.allocator);
                for (distances.items[1..]) |entry| {
                    if (entry.id != kind_id) continue;
                    result.items[kept] = match;
                    kept += 1;
                    break;
                }
            }
            result.shrinkRetainingCapacity(kept);
        }
        std.mem.sort(NameMatch, result.items, {}, struct {
            fn lessThan(_: void, a: NameMatch, b: NameMatch) bool {
                if (a.score != b.score) return a.score > b.score;
                return a.object.id < b.object.id;
            }
        }.lessThan);
        return result;
    }

    /// Reports I2 coverage at the view's epoch: the object versions, live relationships,
    /// and property records committed by then, and which of them lack provenance. View
    /// filters do not apply; the audit covers every committed record.
    pub fn auditProvenance(self: *KernelStore, view: View) !ProvenanceAudit {
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        var audit: ProvenanceAudit = .{ .epoch = active.epoch };
        errdefer audit.deinit(self.allocator);
        var objects = self.object_versions.keyIterator();
        while (objects.next()) |id| {
            const record = self.getObjectAtEpoch(active.epoch, id.*) catch continue;
            audit.objects += 1;
            if (record.provenance == null) try audit.objects_missing.append(self.allocator, record.id);
        }
        var relations = self.relation_index.iterator();
        while (relations.next()) |entry| {
            if (entry.key_ptr.direction != .outgoing) continue;
            for (entry.value_ptr.items) |item| {
                if (!relationEntryVisibleAt(item, active.epoch)) continue;
                audit.edges += 1;
                if (item.record.provenance == null) try audit.edges_missing.append(self.allocator, item.record.id);
            }
        }
        var properties = self.properties.valueIterator();
        while (properties.next()) |records| {
            for (records.items) |property| {
                if (property.creation_epoch > active.epoch) continue;
                audit.properties += 1;
                if (property.provenance == null) audit.properties_missing += 1;
            }
        }
        std.mem.sort(ObjectId, audit.objects_missing.items, {}, std.sort.asc(ObjectId));
        std.mem.sort(EdgeId, audit.edges_missing.items, {}, std.sort.asc(EdgeId));
        return audit;
    }

    pub fn compareObjects(self: *KernelStore, view: View, left: ObjectId, right: ObjectId) !ObjectComparison {
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        const left_id = (try self.getVisibleObjectAtEpoch(active, left)).id;
        const right_id = (try self.getVisibleObjectAtEpoch(active, right)).id;
        var comparison: ObjectComparison = .{
            .shared_keys = .{},
            .left_only_keys = .{},
            .right_only_keys = .{},
        };
        errdefer comparison.deinit(self.allocator);

        const left_props = self.properties.get(left_id);
        const right_props = self.properties.get(right_id);

        if (left_props) |lp| {
            for (lp.items) |left_property| {
                try checkTimeBudget(active);
                if (left_property.creation_epoch > active.epoch or
                    left_property.confidence < active.confidence_floor) continue;
                var found_right = false;
                if (right_props) |rp| {
                    for (rp.items) |right_property| {
                        try checkTimeBudget(active);
                        if (right_property.creation_epoch <= active.epoch and
                            right_property.confidence >= active.confidence_floor and
                            std.mem.eql(u8, left_property.key, right_property.key))
                        {
                            found_right = true;
                            break;
                        }
                    }
                }
                if (found_right) {
                    try comparison.shared_keys.append(self.allocator, left_property.key);
                } else {
                    try comparison.left_only_keys.append(self.allocator, left_property.key);
                }
            }
        }

        if (right_props) |rp| {
            for (rp.items) |right_property| {
                try checkTimeBudget(active);
                if (right_property.creation_epoch > active.epoch or
                    right_property.confidence < active.confidence_floor) continue;
                var found_left = false;
                if (left_props) |lp| {
                    for (lp.items) |left_property| {
                        try checkTimeBudget(active);
                        if (left_property.creation_epoch <= active.epoch and
                            left_property.confidence >= active.confidence_floor and
                            std.mem.eql(u8, right_property.key, left_property.key))
                        {
                            found_left = true;
                            break;
                        }
                    }
                }
                if (!found_left) {
                    try comparison.right_only_keys.append(self.allocator, right_property.key);
                }
            }
        }
        return comparison;
    }

    pub fn resolveRegisteredInheritance(
        self: *KernelStore,
        view: View,
        object_id: ObjectId,
        key: []const u8,
    ) !?InheritanceResult {
        const active = try self.validateView(&view);
        const definition = self.keyAtEpoch(key, active.epoch) orelse return error.UnregisteredPropertyKey;
        return self.resolveInheritance(view, object_id, key, definition.cardinality);
    }

    pub fn resolveInheritance(
        self: *KernelStore,
        view: View,
        object_id: ObjectId,
        key: []const u8,
        cardinality: Cardinality,
    ) !?InheritanceResult {
        const active = try self.validateView(&view);
        const definition = self.keyAtEpoch(key, active.epoch);
        if (definition) |registered| {
            if (registered.cardinality != cardinality) return error.CardinalityMismatch;
        }
        var ancestors_with_distances: std.ArrayListUnmanaged(AncestorDistance) = .empty;
        defer ancestors_with_distances.deinit(self.allocator);
        if (definition == null or definition.?.inherited) {
            ancestors_with_distances = try self.ancestorDistances(view, object_id);
        } else {
            const resolved = try self.getVisibleObjectAtEpoch(active, object_id);
            try self.consumeView(&view);
            try ancestors_with_distances.append(self.allocator, .{ .id = resolved.id, .distance = 0 });
        }
        return self.resolveAgainst(active, ancestors_with_distances.items, key, cardinality);
    }

    /// RESOLVE_INHERITANCE over precomputed ancestor distances. At each ancestor a
    /// single-valued key contributes the newest record per origin: the object's own
    /// assertion and, after merges, each merged-in origin. A direct assertion written
    /// after a merged-in record supersedes it. Different values at the nearest distance
    /// are contested, never silently picked. Multi-valued keys keep the newest record
    /// per origin and value.
    fn resolveAgainst(
        self: *KernelStore,
        active: *View,
        lineage: []const AncestorDistance,
        key: []const u8,
        cardinality: Cardinality,
    ) !?InheritanceResult {
        var candidates: std.ArrayListUnmanaged(InheritedValue) = .empty;
        defer candidates.deinit(self.allocator);

        for (lineage) |entry| {
            const props = self.properties.get(entry.id) orelse continue;
            const first = candidates.items.len;
            var hidden: std.ArrayListUnmanaged(ObjectId) = .empty;
            defer hidden.deinit(self.allocator);
            var index = props.items.len;
            records: while (index > 0) {
                index -= 1;
                const property = props.items[index];
                try checkTimeBudget(active);
                if (property.creation_epoch > active.epoch or
                    property.confidence < active.confidence_floor or
                    !std.mem.eql(u8, property.key, key)) continue;
                const origin = property.merged_from orelse entry.id;
                // A withdrawn origin contributes nothing, including its older records.
                // Another origin on the same object stays.
                if (try self.originWithdrawn(&hidden, origin, property.withdrawn)) continue :records;
                if (cardinality == .single) {
                    // Records are scanned newest first in commit order. An older record
                    // is superseded by a newer one from the same origin, or from an object
                    // its origin was merged into; the holder's own records end every chain.
                    for (candidates.items[first..]) |candidate| {
                        const newer = candidate.merged_from orelse entry.id;
                        if (newer == origin or self.redirectsInto(origin, newer, false)) continue :records;
                    }
                } else {
                    for (candidates.items[first..]) |candidate| {
                        if (candidate.merged_from == property.merged_from and
                            std.mem.eql(u8, candidate.value, property.value)) continue :records;
                    }
                }
                try candidates.append(self.allocator, .{
                    .value = property.value,
                    .source = property.source,
                    .distance = entry.distance,
                    .confidence = property.confidence,
                    .exception = property.exception,
                    .provenance = property.provenance,
                    .exception_reason = property.exception_reason,
                    .merged_from = property.merged_from,
                });
            }
        }

        if (candidates.items.len == 0) return null;

        const nearest_distance = candidates.items[0].distance;
        var result: InheritanceResult = .{ .status = .clear };
        errdefer result.deinit(self.allocator);
        for (candidates.items) |candidate| {
            if (cardinality == .multi or candidate.distance == nearest_distance) {
                try result.values.append(self.allocator, candidate);
            } else {
                try result.shadowed.append(self.allocator, candidate);
            }
        }
        std.mem.sort(InheritedValue, result.values.items, {}, struct {
            fn lessThan(_: void, a: InheritedValue, b: InheritedValue) bool {
                if (a.confidence != b.confidence) return a.confidence > b.confidence;
                if (a.source != b.source) return a.source < b.source;
                return (a.merged_from orelse 0) < (b.merged_from orelse 0);
            }
        }.lessThan);
        if (cardinality == .single) {
            const first = result.values.items[0];
            for (result.values.items[1..]) |candidate| {
                if (!std.mem.eql(u8, first.value, candidate.value)) {
                    result.status = .contested;
                    break;
                }
            }
            if (result.status != .contested) {
                if (first.exception) {
                    result.status = .exception;
                } else {
                    // A farther value is a weak override only when it contradicts the
                    // nearer value. The same value is corroboration, at any confidence.
                    // The margin stays 0.10 and is not calibrated.
                    for (result.shadowed.items) |shadow| {
                        if (shadow.confidence > first.confidence + weak_override_margin and
                            !std.mem.eql(u8, shadow.value, first.value))
                        {
                            result.status = .weak_override;
                            break;
                        }
                    }
                }
            }
        }
        return result;
    }

    /// COMPARE_OBJECTS over inherited values. Every key visible on either object or its
    /// ancestors is resolved for both objects under one view, and each entry keeps the
    /// resolved values with their sources, distances and origins as a trace (I5). A key
    /// is shared only when neither side is contested and both resolve to the same set
    /// of values. Unregistered keys are compared as single-valued and inherited. Like
    /// SHARED_ANCESTORS, the view budget is charged once per ancestor expansion; the
    /// time budget is also checked between value comparisons and before returning.
    pub fn compareInherited(self: *KernelStore, view: View, left: ObjectId, right: ObjectId) !InheritedComparison {
        const active = try self.validateView(&view);
        var left_ancestors = try self.ancestorDistances(view, left);
        defer left_ancestors.deinit(self.allocator);
        var right_ancestors = try self.ancestorDistances(view, right);
        defer right_ancestors.deinit(self.allocator);

        var seen: std.StringHashMapUnmanaged(void) = .empty;
        defer seen.deinit(self.allocator);
        var keys: std.ArrayListUnmanaged([]const u8) = .empty;
        defer keys.deinit(self.allocator);
        try self.collectComparableKeys(active, left_ancestors.items, &seen, &keys);
        try self.collectComparableKeys(active, right_ancestors.items, &seen, &keys);
        std.mem.sort([]const u8, keys.items, {}, struct {
            fn lessThan(_: void, a: []const u8, b: []const u8) bool {
                return std.mem.lessThan(u8, a, b);
            }
        }.lessThan);

        var comparison: InheritedComparison = .{
            .epoch = active.epoch,
            .left = left_ancestors.items[0].id,
            .right = right_ancestors.items[0].id,
        };
        errdefer comparison.deinit(self.allocator);
        for (keys.items) |key| {
            const definition = self.keyAtEpoch(key, active.epoch);
            const cardinality: Cardinality = if (definition) |registered| registered.cardinality else .single;
            const inherited = if (definition) |registered| registered.inherited else true;
            const left_scope = if (inherited) left_ancestors.items else left_ancestors.items[0..1];
            const right_scope = if (inherited) right_ancestors.items else right_ancestors.items[0..1];
            var left_result = try self.resolveAgainst(active, left_scope, key, cardinality);
            errdefer if (left_result) |*result| result.deinit(self.allocator);
            var right_result = try self.resolveAgainst(active, right_scope, key, cardinality);
            errdefer if (right_result) |*result| result.deinit(self.allocator);
            try comparison.entries.append(self.allocator, .{
                .key = key,
                .category = try categorize(active, left_result, right_result),
                .left = left_result,
                .right = right_result,
                .inherited = inherited,
            });
        }
        try checkTimeBudget(active);
        return comparison;
    }

    fn collectComparableKeys(
        self: *KernelStore,
        active: *View,
        lineage: []const AncestorDistance,
        seen: *std.StringHashMapUnmanaged(void),
        keys: *std.ArrayListUnmanaged([]const u8),
    ) !void {
        for (lineage) |entry| {
            const props = self.properties.get(entry.id) orelse continue;
            for (props.items) |property| {
                try checkTimeBudget(active);
                if (property.creation_epoch > active.epoch or property.confidence < active.confidence_floor) continue;
                if (entry.distance != 0) {
                    if (self.keyAtEpoch(property.key, active.epoch)) |definition| {
                        if (!definition.inherited) continue;
                    }
                }
                const slot = try seen.getOrPut(self.allocator, property.key);
                if (!slot.found_existing) try keys.append(self.allocator, property.key);
            }
        }
    }

    fn categorize(
        active: *const View,
        left: ?InheritanceResult,
        right: ?InheritanceResult,
    ) error{TimeBudgetExhausted}!ComparisonCategory {
        const left_result = left orelse return .right_only;
        const right_result = right orelse return .left_only;
        if (left_result.status == .contested or right_result.status == .contested) return .contested;
        if (try containsValues(active, left_result.values.items, right_result.values.items) and
            try containsValues(active, right_result.values.items, left_result.values.items)) return .shared;
        return .different;
    }

    fn containsValues(
        active: *const View,
        container: []const InheritedValue,
        wanted: []const InheritedValue,
    ) error{TimeBudgetExhausted}!bool {
        outer: for (wanted) |value| {
            for (container) |candidate| {
                try checkTimeBudget(active);
                if (std.mem.eql(u8, candidate.value, value.value)) continue :outer;
            }
            return false;
        }
        return true;
    }

    /// Duplicate detection over a graph region, the first half of CONSOLIDATE_STEP.
    /// Pairs are blocked on equal non-empty normalized names, equal world and fictional
    /// flag, active status, and the absence of an is-a path between the two; each
    /// remaining pair is scored under the settings. The survivor is the object with the
    /// higher confidence, then the lower identifier. Directly stored keys are resolved
    /// at distance zero with the RESOLVE_INHERITANCE rules: equal values agree, while a
    /// contested key or different single-valued values conflict. Inherited values are
    /// not compared, so shared parents count once. Ordered by score, then duplicate and
    /// survivor identifiers. The view budget is charged once per call, once per ancestor
    /// expansion, and once per scored pair.
    pub fn findDuplicates(
        self: *KernelStore,
        view: View,
        region: []const ObjectId,
        settings: DuplicateSettings,
    ) !std.ArrayListUnmanaged(DuplicateCandidate) {
        try validateDuplicateSettings(settings);
        try self.consumeView(&view);
        const active = try self.validateView(&view);
        var subjects: std.ArrayListUnmanaged(DuplicateSubject) = .empty;
        defer {
            for (subjects.items) |*subject| subject.deinit(self.allocator);
            subjects.deinit(self.allocator);
        }
        var seen: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
        defer seen.deinit(self.allocator);
        for (region) |id| {
            try checkTimeBudget(active);
            const object = self.getVisibleObjectAtEpoch(active, id) catch |err| switch (err) {
                error.ObjectNotFound, error.WorldHidden, error.DeprecatedHidden, error.BelowConfidenceFloor => continue,
                else => return err,
            };
            if (object.status != .active) continue;
            if ((try seen.getOrPut(self.allocator, object.id)).found_existing) continue;
            const normalized = try normalizeName(self.allocator, object.name);
            if (normalized.len == 0) {
                self.allocator.free(normalized);
                continue;
            }
            subjects.append(self.allocator, .{ .object = object, .normalized = normalized }) catch |err| {
                self.allocator.free(normalized);
                return err;
            };
        }
        std.mem.sort(DuplicateSubject, subjects.items, {}, struct {
            fn lessThan(_: void, a: DuplicateSubject, b: DuplicateSubject) bool {
                const order = std.mem.order(u8, a.normalized, b.normalized);
                if (order != .eq) return order == .lt;
                return a.object.id < b.object.id;
            }
        }.lessThan);

        var result: std.ArrayListUnmanaged(DuplicateCandidate) = .empty;
        errdefer result.deinit(self.allocator);
        var start: usize = 0;
        while (start < subjects.items.len) {
            var end = start + 1;
            while (end < subjects.items.len and
                std.mem.eql(u8, subjects.items[end].normalized, subjects.items[start].normalized)) end += 1;
            if (end - start > 1) {
                for (subjects.items[start..end]) |*subject| try self.loadDuplicateSubject(view, active, subject);
                for (start..end) |left| {
                    for (left + 1..end) |right| {
                        try self.consumeView(&view);
                        if (try self.scoreDuplicatePair(active, &subjects.items[left], &subjects.items[right], settings)) |candidate|
                            try result.append(self.allocator, candidate);
                    }
                }
            }
            start = end;
        }
        std.mem.sort(DuplicateCandidate, result.items, {}, struct {
            fn lessThan(_: void, a: DuplicateCandidate, b: DuplicateCandidate) bool {
                if (a.score != b.score) return a.score > b.score;
                if (a.duplicate != b.duplicate) return a.duplicate < b.duplicate;
                return a.survivor < b.survivor;
            }
        }.lessThan);
        return result;
    }

    fn loadDuplicateSubject(self: *KernelStore, view: View, active: *View, subject: *DuplicateSubject) !void {
        if (subject.loaded) return;
        subject.lineage = try self.ancestorDistances(view, subject.object.id);
        if (self.properties.get(subject.object.id)) |records| {
            for (records.items) |property| {
                try checkTimeBudget(active);
                if (property.creation_epoch > active.epoch or property.confidence < active.confidence_floor) continue;
                try subject.keys.put(self.allocator, property.key, {});
            }
        }
        subject.loaded = true;
    }

    fn scoreDuplicatePair(
        self: *KernelStore,
        active: *View,
        left: *const DuplicateSubject,
        right: *const DuplicateSubject,
        settings: DuplicateSettings,
    ) !?DuplicateCandidate {
        if (left.object.world_id != right.object.world_id or left.object.fictional != right.object.fictional) return null;
        if (left.hasAncestor(right.object.id) or right.hasAncestor(left.object.id)) return null;

        var left_parents: u32 = 0;
        var right_parents: u32 = 0;
        var shared_parents: u32 = 0;
        for (right.lineage.items[1..]) |entry| {
            if (entry.distance == 1) right_parents += 1;
        }
        for (left.lineage.items[1..]) |entry| {
            if (entry.distance != 1) continue;
            left_parents += 1;
            for (right.lineage.items[1..]) |other| {
                if (other.distance == 1 and other.id == entry.id) {
                    shared_parents += 1;
                    break;
                }
            }
        }
        const parent_union = left_parents + right_parents - shared_parents;
        const parent_overlap: f32 = if (parent_union == 0)
            0
        else
            @as(f32, @floatFromInt(shared_parents)) / @as(f32, @floatFromInt(parent_union));

        var agreeing: u32 = 0;
        var conflicting: u32 = 0;
        for (left.keys.keys()) |key| {
            if (!right.keys.contains(key)) continue;
            const cardinality: Cardinality = if (self.keyAtEpoch(key, active.epoch)) |definition| definition.cardinality else .single;
            var left_result = try self.resolveAgainst(active, left.lineage.items[0..1], key, cardinality);
            defer if (left_result) |*result| result.deinit(self.allocator);
            var right_result = try self.resolveAgainst(active, right.lineage.items[0..1], key, cardinality);
            defer if (right_result) |*result| result.deinit(self.allocator);
            switch (try categorize(active, left_result, right_result)) {
                .shared => agreeing += 1,
                .contested => conflicting += 1,
                .different => if (cardinality == .single) {
                    conflicting += 1;
                },
                .left_only, .right_only => {},
            }
        }
        const compared = agreeing + conflicting;
        const agreement: f32 = if (compared == 0)
            0
        else
            @as(f32, @floatFromInt(agreeing)) / @as(f32, @floatFromInt(compared));
        const name_score = if (std.mem.eql(u8, left.object.name, right.object.name)) exact_name_score else normalized_name_score;
        const score = settings.name_weight * name_score + settings.parent_weight * parent_overlap +
            settings.property_weight * agreement - settings.conflict_penalty * @as(f32, @floatFromInt(conflicting));
        if (!std.math.isFinite(score)) return error.InvalidDuplicateSettings;
        if (score < settings.min_score) return null;
        const left_survives = left.object.confidence > right.object.confidence or
            (left.object.confidence == right.object.confidence and left.object.id < right.object.id);
        return .{
            .duplicate = if (left_survives) right.object.id else left.object.id,
            .survivor = if (left_survives) left.object.id else right.object.id,
            .score = score,
            .name_score = name_score,
            .parent_overlap = parent_overlap,
            .agreeing_keys = agreeing,
            .conflicting_keys = conflicting,
        };
    }

    /// CONSOLIDATE_STEP for duplicates. Candidates are found under an internal view at
    /// the current epoch and merged in one transaction; each merge gets a provenance
    /// record with source "smos:consolidate" that states its scores. In one step an
    /// object merged away is not used again and a survivor is not merged away, so the
    /// remaining candidates are reported as deferred for a later step. A rejected merge
    /// leaves no staged records and is reported with its error. When a compaction policy
    /// is given, one compaction step follows; its failure is reported and does not undo
    /// the committed merges.
    pub fn consolidateRegion(
        self: *KernelStore,
        region: []const ObjectId,
        settings: DuplicateSettings,
        options: ConsolidationOptions,
    ) !ConsolidationReport {
        if (options.compaction) |policy| try validateCompactionPolicy(policy);
        if (self.needs_recovery) return error.RecoveryRequired;
        if (self.active_transaction != null) return error.TransactionInProgress;
        var candidates = found: {
            var view = try self.openViewWithOptions(options.view);
            defer self.closeView(&view) catch unreachable;
            break :found try self.findDuplicates(view, region, settings);
        };
        defer candidates.deinit(self.allocator);

        var report: ConsolidationReport = .{ .candidates = candidates.items.len };
        errdefer report.deinit(self.allocator);
        var merged_away: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
        defer merged_away.deinit(self.allocator);
        var survivors: std.AutoHashMapUnmanaged(ObjectId, void) = .empty;
        defer survivors.deinit(self.allocator);

        const tx = try self.begin();
        var open = true;
        errdefer if (open) self.rollback(tx) catch {};
        for (candidates.items) |candidate| {
            try report.skipped.ensureUnusedCapacity(self.allocator, 1);
            if (merged_away.contains(candidate.duplicate) or merged_away.contains(candidate.survivor) or
                survivors.contains(candidate.duplicate))
            {
                report.skipped.appendAssumeCapacity(.{ .candidate = candidate, .reason = error.MergeDeferred });
                continue;
            }
            try report.merges.ensureUnusedCapacity(self.allocator, 1);
            try merged_away.ensureUnusedCapacity(self.allocator, 1);
            try survivors.ensureUnusedCapacity(self.allocator, 1);
            const detail = try std.fmt.allocPrint(
                self.allocator,
                "merged {d} into {d}: score {d:.3}, name {d:.2}, parent overlap {d:.3}, agreeing keys {d}, conflicting keys {d}",
                .{
                    candidate.duplicate,
                    candidate.survivor,
                    candidate.score,
                    candidate.name_score,
                    candidate.parent_overlap,
                    candidate.agreeing_keys,
                    candidate.conflicting_keys,
                },
            );
            defer self.allocator.free(detail);
            const saved_provenance = self.pending_provenance.items.len;
            const saved_next = self.next_provenance;
            const provenance = try self.registerProvenance(tx, consolidation_source, detail);
            const merge = self.mergeObjectWithProvenance(tx, candidate.duplicate, candidate.survivor, provenance) catch |err| {
                if (err == error.OutOfMemory) return err;
                self.pending_provenance.shrinkRetainingCapacity(saved_provenance);
                self.next_provenance = saved_next;
                report.skipped.appendAssumeCapacity(.{ .candidate = candidate, .reason = err });
                continue;
            };
            merged_away.putAssumeCapacity(candidate.duplicate, {});
            survivors.putAssumeCapacity(candidate.survivor, {});
            report.merges.appendAssumeCapacity(.{ .candidate = candidate, .provenance = provenance, .report = merge });
        }
        if (report.merges.items.len == 0) {
            open = false;
            try self.rollback(tx);
        } else {
            report.epoch = try self.commit(tx);
            open = false;
        }
        if (options.compaction) |policy| {
            report.compaction = if (self.compactStep(policy)) |result|
                (if (result) |value| .{ .compacted = value } else .not_needed)
            else |err|
                .{ .failed = err };
        }
        return report;
    }
};

test "commit is epoch isolated and rollback discards staged objects" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();

    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "before", "first", 1.0);
    try store.rollback(tx);

    tx = try store.begin();
    _ = try store.putObject(tx, 1, "committed", "second", 1.0);
    _ = try store.commit(tx);
    try std.testing.expectEqual(@as(Epoch, 1), store.epoch);

    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const object = try store.getObject(view, 1);
    try std.testing.expectEqualStrings("committed", object.name);
}

test "is-a cycle is rejected" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();

    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "animal", "base", 1.0);
    _ = try store.putObject(tx, 2, "cat", "subtype", 1.0);
    _ = try store.putObject(tx, 3, "tiger", "subtype", 1.0);
    _ = try store.link(tx, 2, 1, REL_IS_A, 1.0, 1.0);
    _ = try store.link(tx, 3, 2, REL_IS_A, 1.0, 1.0);
    _ = try store.commit(tx);

    tx = try store.begin();
    try std.testing.expectError(error.IsACycle, store.link(tx, 1, 3, REL_IS_A, 1.0, 1.0));
    try store.rollback(tx);
}

test "name lookup and object comparison use committed records" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();

    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "cat", "mammal", 1.0);
    _ = try store.putObject(tx, 2, "tiger", "big cat", 1.0);
    try store.setProperty(tx, 1, "habitat", "land", 1.0);
    try store.setProperty(tx, 1, "warm_blooded", "true", 1.0);
    try store.setProperty(tx, 2, "warm_blooded", "true", 1.0);
    _ = try store.commit(tx);

    var view = try store.openView();
    defer store.closeView(&view) catch {};

    var matches = try store.lookupByName(view, "cat");
    defer matches.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), matches.items.len);
    try std.testing.expectEqual(@as(ObjectId, 1), matches.items[0].id);

    var comparison = try store.compareObjects(view, 1, 2);
    defer comparison.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), comparison.shared_keys.items.len);
    try std.testing.expectEqual(@as(usize, 1), comparison.left_only_keys.items.len);
    try std.testing.expectEqual(@as(usize, 0), comparison.right_only_keys.items.len);
}

test "inheritance resolves nearest contested weak override and exception" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();

    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "child", "child", 1.0);
    _ = try store.putObject(tx, 2, "parent", "parent", 1.0);
    _ = try store.putObject(tx, 3, "alternate", "alternate", 1.0);
    _ = try store.link(tx, 1, 2, REL_IS_A, 1.0, 1.0);
    _ = try store.link(tx, 1, 3, REL_IS_A, 1.0, 1.0);
    try store.setProperty(tx, 2, "motion", "walk", 0.8);
    try store.setProperty(tx, 3, "motion", "swim", 0.9);
    _ = try store.commit(tx);

    var view = try store.openView();
    defer store.closeView(&view) catch {};

    var contested = (try store.resolveInheritance(view, 1, "motion", .single)).?;
    defer contested.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.contested, contested.status);
    try store.closeView(&view);

    tx = try store.begin();
    try store.setPropertyException(tx, 1, "motion", "fly", 0.7);
    _ = try store.commit(tx);

    view = try store.openView();
    var exception = (try store.resolveInheritance(view, 1, "motion", .single)).?;
    defer exception.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.exception, exception.status);
    try std.testing.expectEqualStrings("fly", exception.values.items[0].value);
    try store.closeView(&view);

    tx = try store.begin();
    try store.setProperty(tx, 1, "speed", "fast", 0.70);
    try store.setProperty(tx, 2, "speed", "slow", 0.95);
    _ = try store.commit(tx);

    view = try store.openView();
    defer store.closeView(&view) catch {};
    var weak = (try store.resolveInheritance(view, 1, "speed", .single)).?;
    defer weak.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.weak_override, weak.status);
    try std.testing.expectEqualStrings("fast", weak.values.items[0].value);
}

test "diamond inheritance counts a shared ancestor once and combines multi values" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    for (1..5) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.link(tx, 4, 2, REL_IS_A, 1, 1);
    _ = try store.link(tx, 4, 3, REL_IS_A, 1, 1);
    _ = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 1, REL_IS_A, 1, 1);
    try store.setProperty(tx, 1, "covering", "fur", 0.9);
    try store.setProperty(tx, 1, "traits", "breathes", 0.9);
    try store.setProperty(tx, 1, "traits", "breathes", 0.9);
    try store.setProperty(tx, 2, "traits", "walks", 0.8);
    try store.setProperty(tx, 3, "traits", "swims", 0.7);
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var single = (try store.resolveInheritance(view, 4, "covering", .single)).?;
    defer single.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.clear, single.status);
    try std.testing.expectEqual(@as(usize, 1), single.values.items.len);
    try std.testing.expectEqual(@as(ObjectId, 1), single.values.items[0].source);
    try std.testing.expectEqual(@as(u32, 2), single.values.items[0].distance);
    var multi = (try store.resolveInheritance(view, 4, "traits", .multi)).?;
    defer multi.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.clear, multi.status);
    try std.testing.expectEqual(@as(usize, 3), multi.values.items.len);
    try std.testing.expectEqualStrings("breathes", multi.values.items[0].value);
    try std.testing.expectEqualStrings("walks", multi.values.items[1].value);
    try std.testing.expectEqualStrings("swims", multi.values.items[2].value);
    var ancestors = try store.ancestors(view, 4);
    defer ancestors.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 3), ancestors.items.len);
}

test "pinned views exclude staged and later objects properties and edges" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "old", "", 1);
    try store.setProperty(tx, 1, "color", "old", 1);
    _ = try store.commit(tx);
    var old = try store.openView();
    defer store.closeView(&old) catch unreachable;
    tx = try store.begin();
    _ = try store.putObject(tx, 2, "new", "", 1);
    try store.setProperty(tx, 1, "color", "new", 1);
    _ = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    var staged = try store.lookupByName(old, "new");
    defer staged.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), staged.items.len);
    _ = try store.commit(tx);
    try std.testing.expectError(error.ObjectNotFound, store.getObject(old, 2));
    try std.testing.expectEqualStrings("old", (try store.getProperty(old, 1, "color")).?.value);
    var edges = try store.neighbors(old, 1, null);
    defer edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), edges.items.len);
    var names = try store.lookupByName(old, "new");
    defer names.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), names.items.len);
    var latest = try store.openView();
    defer store.closeView(&latest) catch unreachable;
    try std.testing.expectEqualStrings("new", (try store.getProperty(latest, 1, "color")).?.value);
}

test "all read primitives reject closed views including copied handles" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var view = try store.openView();
    const copy = view;
    try store.closeView(&view);
    try std.testing.expectError(error.ClosedView, store.getObject(view, 1));
    try std.testing.expectError(error.InvalidView, store.neighbors(copy, 1, null));
    try std.testing.expectError(error.InvalidView, store.ancestors(copy, 1));
    try std.testing.expectError(error.InvalidView, store.getProperty(copy, 1, "x"));
    try std.testing.expectError(error.InvalidView, store.lookupByName(copy, "x"));
    try std.testing.expectError(error.InvalidView, store.compareObjects(copy, 1, 2));
    try std.testing.expectError(error.InvalidView, store.resolveInheritance(copy, 1, "x", .single));
    try std.testing.expectError(error.InvalidView, store.compareInherited(copy, 1, 2));
}

test "rollback removes staged properties and edges and rejects stale transactions" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "one", "", 1);
    _ = try store.putObject(tx, 2, "two", "", 1);
    _ = try store.commit(tx);
    try std.testing.expectError(error.InactiveTransaction, store.commit(tx));
    tx = try store.begin();
    try std.testing.expectError(error.TransactionInProgress, store.begin());
    try store.setProperty(tx, 1, "x", "y", 1);
    _ = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    try store.rollback(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expect((try store.getProperty(view, 1, "x")) == null);
    var edges = try store.neighbors(view, 1, null);
    defer edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), edges.items.len);
}

test "rollback returns identifiers reserved by the transaction" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    const kept = try store.putObject(tx, 0, "kept", "", 1);
    _ = try store.commit(tx);

    const transaction_mark = store.next_transaction;
    const object_mark = store.next_object;
    const edge_mark = store.next_edge;
    const provenance_mark = store.next_provenance;
    const goal_mark = store.next_goal;
    const conclusion_mark = store.next_conclusion;
    tx = try store.begin();
    var random_run = try store.startRun(null, 7);
    defer random_run.deinit();
    const run_mark = store.next_run;
    const dropped = try store.putObject(tx, 0, "dropped", "", 1);
    _ = try store.link(tx, dropped, kept, REL_IS_A, 1, 1);
    _ = try store.registerProvenance(tx, "synthetic:dropped", "");
    _ = try store.putGoal(tx, .{
        .goal_type = .answer,
        .request = "what is kept",
        .criterion = "a name",
        .budget = unit_goal_budget,
        .mode = selectMode(.{ .explicit = .factual }).selected,
    });
    _ = try store.putConclusion(tx, .{
        .statement = "kept exists",
        .plan = .{ .kind = .is_a, .subject = dropped, .target = kept },
        .confidence = exactConfidence(0.5),
        .dependencies = &.{ .{ .kind = .object, .id = dropped }, .{ .kind = .object, .id = kept } },
    });
    try std.testing.expect(store.next_object > object_mark);
    try std.testing.expect(store.next_edge > edge_mark);
    try std.testing.expect(store.next_provenance > provenance_mark);
    try std.testing.expect(store.next_goal > goal_mark);
    try std.testing.expect(store.next_conclusion > conclusion_mark);
    try store.rollback(tx);

    try std.testing.expectEqual(transaction_mark, store.next_transaction);
    try std.testing.expectEqual(object_mark, store.next_object);
    try std.testing.expectEqual(edge_mark, store.next_edge);
    try std.testing.expectEqual(provenance_mark, store.next_provenance);
    try std.testing.expectEqual(goal_mark, store.next_goal);
    try std.testing.expectEqual(conclusion_mark, store.next_conclusion);
    // startRun issued this id before the transaction could journal it.
    try std.testing.expectEqual(run_mark, store.next_run);

    tx = try store.begin();
    try std.testing.expectEqual(transaction_mark, tx.id);
    const reused = try store.putObject(tx, 0, "reused", "", 1);
    try std.testing.expectEqual(object_mark, reused);
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    try std.testing.expectEqualStrings("reused", (try store.getObject(view, reused)).name);
    try std.testing.expectError(error.ObjectNotFound, store.getObject(view, reused + 1));
}

test "is-a rejects self and staged longer cycles" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    for (1..4) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    try std.testing.expectError(error.IsACycle, store.link(tx, 1, 1, REL_IS_A, 1, 1));
    _ = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    _ = try store.link(tx, 2, 3, REL_IS_A, 1, 1);
    try std.testing.expectError(error.IsACycle, store.link(tx, 3, 1, REL_IS_A, 1, 1));
    try store.rollback(tx);
}

test "contested values are retained and ordered with shadowed values" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    for (1..5) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    _ = try store.link(tx, 1, 3, REL_IS_A, 1, 1);
    _ = try store.link(tx, 2, 4, REL_IS_A, 1, 1);
    try store.setProperty(tx, 2, "x", "low", 0.4);
    try store.setProperty(tx, 3, "x", "high", 0.9);
    try store.setProperty(tx, 4, "x", "shadow", 1);
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var result = (try store.resolveInheritance(view, 1, "x", .single)).?;
    defer result.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.contested, result.status);
    try std.testing.expectEqual(@as(usize, 2), result.values.items.len);
    try std.testing.expectEqualStrings("high", result.values.items[0].value);
    try std.testing.expectEqualStrings("low", result.values.items[1].value);
    try std.testing.expectEqual(@as(usize, 1), result.shadowed.items.len);
    try std.testing.expectEqualStrings("shadow", result.shadowed.items[0].value);
}

test "weak override margin boundary and explicit exception" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "child", "", 1);
    _ = try store.putObject(tx, 2, "parent", "", 1);
    _ = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    const keys = [_][]const u8{ "below", "at", "above", "exception" };
    const confidences = [_]f32{ 0.59, 0.5 + weak_override_margin, 0.61, 1 };
    for (keys, confidences) |key, confidence| {
        try store.setProperty(tx, 2, key, "parent", confidence);
        if (std.mem.eql(u8, key, "exception")) {
            try store.setPropertyException(tx, 1, key, "child", 0.5);
        } else {
            try store.setProperty(tx, 1, key, "child", 0.5);
        }
    }
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    const expected = [_]InheritanceStatus{ .clear, .clear, .weak_override, .exception };
    for (keys, expected) |key, status| {
        var result = (try store.resolveInheritance(view, 1, key, .single)).?;
        defer result.deinit(std.testing.allocator);
        try std.testing.expectEqual(status, result.status);
        try std.testing.expectEqual(@as(usize, 1), result.shadowed.items.len);
    }
}

test "equal values corroborate and a different value past the margin is still a weak override" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "child", "", 1);
    _ = try store.putObject(tx, 2, "parent", "", 1);
    _ = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    try store.setProperty(tx, 1, "legs", "4", 0.5);
    try store.setProperty(tx, 2, "legs", "4", 1);
    try store.setProperty(tx, 1, "diet", "fish", 0.5);
    try store.setProperty(tx, 2, "diet", "meat", 1);
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var agreed = (try store.resolveInheritance(view, 1, "legs", .single)).?;
    defer agreed.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.clear, agreed.status);
    try std.testing.expectEqualStrings("4", agreed.values.items[0].value);
    var contradicted = (try store.resolveInheritance(view, 1, "diet", .single)).?;
    defer contradicted.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.weak_override, contradicted.status);
    try std.testing.expectEqualStrings("fish", contradicted.values.items[0].value);
}

test "durable journal replays committed records and discards an uncommitted tail" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        const tx = try store.begin();
        _ = try store.putObject(tx, 1, "animal", "parent", 1);
        _ = try store.putObject(tx, 2, "cat", "child", 0.9);
        _ = try store.link(tx, 2, 1, REL_IS_A, 0.8, 0.9);
        try store.setProperty(tx, 1, "covering", "fur", 0.9);
        _ = try store.commit(tx);
        const unfinished = try store.begin();
        _ = try store.putObject(unfinished, 3, "uncommitted", "", 1);
        var tail: std.ArrayListUnmanaged(u8) = .empty;
        defer tail.deinit(std.testing.allocator);
        try store.appendFrame(&tail, .{ .kind = .begin, .transaction = unfinished.id });
        try store.appendFrame(&tail, .{
            .kind = .object,
            .transaction = unfinished.id,
            .object = store.pending_objects.items[0],
        });
        try store.journal_file.?.writeAll(tail.items);
        try store.journal_file.?.sync();
    }
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        try std.testing.expectEqual(@as(Epoch, 1), store.epoch);
        var view = try store.openView();
        defer store.closeView(&view) catch unreachable;
        try std.testing.expectEqualStrings("cat", (try store.getObject(view, 2)).name);
        try std.testing.expectError(error.ObjectNotFound, store.getObject(view, 3));
        var edges = try store.neighbors(view, 2, REL_IS_A);
        defer edges.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 1), edges.items.len);
        var inherited = (try store.resolveInheritance(view, 2, "covering", .single)).?;
        defer inherited.deinit(std.testing.allocator);
        try std.testing.expectEqualStrings("fur", inherited.values.items[0].value);
        const tx = try store.begin();
        try std.testing.expectEqual(@as(ObjectId, 3), try store.putObject(tx, 0, "dog", "", 1));
        _ = try store.commit(tx);
    }
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        try std.testing.expectEqual(@as(Epoch, 2), store.epoch);
        var view = try store.openView();
        defer store.closeView(&view) catch unreachable;
        try std.testing.expectEqualStrings("dog", (try store.getObject(view, 3)).name);
    }
}

test "journal recovery truncates a torn tail and rejects a corrupted frame" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        const tx = try store.begin();
        _ = try store.putObject(tx, 1, "saved", "", 1);
        _ = try store.commit(tx);
        try store.journal_file.?.writeAll(&.{ 0x11, 0x22, 0x33 });
        try store.journal_file.?.sync();
    }
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        try std.testing.expectEqual(@as(Epoch, 1), store.epoch);
        var view = try store.openView();
        defer store.closeView(&view) catch unreachable;
        try std.testing.expectEqualStrings("saved", (try store.getObject(view, 1)).name);
    }
    {
        const file = try tmp.dir.openFile("journal", .{ .mode = .read_write });
        defer file.close();
        try file.seekTo(16);
        var byte: [1]u8 = undefined;
        try std.testing.expectEqual(@as(usize, 1), try file.readAll(&byte));
        byte[0] ^= 1;
        try file.seekTo(16);
        try file.writeAll(&byte);
        try file.sync();
    }
    try std.testing.expectError(error.JournalChecksumMismatch, KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal"));
}

test "a recovered journal equals its committed prefix byte for byte and a second replay leaves it unchanged" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    // An uncommitted transaction followed by a torn frame, written after the store closes.
    var tail: std.ArrayListUnmanaged(u8) = .empty;
    defer tail.deinit(std.testing.allocator);
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var tx = try store.begin();
        _ = try store.putObject(tx, 1, "animal", "", 1);
        _ = try store.putObject(tx, 2, "cat", "", 0.9);
        const edge = try store.link(tx, 2, 1, REL_IS_A, 1, 0.9);
        try store.setProperty(tx, 1, "legs", "4", 0.9);
        _ = try store.commit(tx);
        tx = try store.begin();
        try store.unlink(tx, edge);
        try store.setProperty(tx, 2, "diet", "meat", 0.8);
        _ = try store.commit(tx);
        const unfinished = try store.begin();
        _ = try store.putObject(unfinished, 3, "uncommitted", "", 1);
        try store.appendFrame(&tail, .{ .kind = .begin, .transaction = unfinished.id });
        try store.appendFrame(&tail, .{ .kind = .object, .transaction = unfinished.id, .object = store.pending_objects.items[0] });
        try tail.appendSlice(std.testing.allocator, &.{ 0x11, 0x22, 0x33 });
        try store.rollback(unfinished);
    }
    const committed = try tmp.dir.readFileAlloc(std.testing.allocator, "journal", max_journal_frame);
    defer std.testing.allocator.free(committed);
    {
        const file = try tmp.dir.openFile("journal", .{ .mode = .read_write });
        defer file.close();
        try file.seekFromEnd(0);
        try file.writeAll(tail.items);
        try file.sync();
    }
    {
        const torn = try tmp.dir.readFileAlloc(std.testing.allocator, "journal", max_journal_frame);
        defer std.testing.allocator.free(torn);
        try std.testing.expectEqual(committed.len + tail.items.len, torn.len);
    }

    const State = struct { epoch: Epoch, next_object: u64, next_edge: u64, next_transaction: u64 };
    var states: [2]State = undefined;
    for (&states) |*state| {
        {
            var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
            defer store.deinit();
            var view = try store.openView();
            defer store.closeView(&view) catch {};
            try std.testing.expectError(error.ObjectNotFound, store.getObject(view, 3));
            var edges = try store.neighbors(view, 2, REL_IS_A);
            defer edges.deinit(std.testing.allocator);
            try std.testing.expectEqual(@as(usize, 0), edges.items.len);
            var diet = (try store.resolveInheritance(view, 2, "diet", .single)).?;
            defer diet.deinit(std.testing.allocator);
            try std.testing.expectEqualStrings("meat", diet.values.items[0].value);
            var legs = try store.resolveInheritance(view, 2, "legs", .single);
            defer if (legs) |*found| found.deinit(std.testing.allocator);
            try std.testing.expect(legs == null);
            state.* = .{ .epoch = store.epoch, .next_object = store.next_object, .next_edge = store.next_edge, .next_transaction = store.next_transaction };
        }
        const bytes = try tmp.dir.readFileAlloc(std.testing.allocator, "journal", max_journal_frame);
        defer std.testing.allocator.free(bytes);
        try std.testing.expectEqualSlices(u8, committed, bytes);
    }
    try std.testing.expectEqual(@as(Epoch, 2), states[0].epoch);
    try std.testing.expectEqual(states[0], states[1]);
}

test "durable rollback is absent after reopening" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        const tx = try store.begin();
        _ = try store.putObject(tx, 1, "discarded", "", 1);
        try store.rollback(tx);
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expectError(error.ObjectNotFound, store.getObject(view, 1));
}

test "replay rejects a mismatched commit without modifying the journal" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var length: u64 = 0;
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        const tx = try store.begin();
        _ = try store.putObject(tx, 1, "saved", "", 1);
        _ = try store.commit(tx);
        var tail: std.ArrayListUnmanaged(u8) = .empty;
        defer tail.deinit(std.testing.allocator);
        try store.appendFrame(&tail, .{ .kind = .begin, .transaction = 2 });
        try store.appendFrame(&tail, .{ .kind = .commit, .transaction = 3, .epoch = 2 });
        try store.journal_file.?.writeAll(tail.items);
        try store.journal_file.?.sync();
        length = try store.journal_file.?.getEndPos();
    }
    try std.testing.expectError(error.InvalidJournal, KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal"));
    const file = try tmp.dir.openFile("journal", .{});
    defer file.close();
    try std.testing.expectEqual(length, try file.getEndPos());
}

test "allocation failure before journaling leaves the commit unapplied" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var failing = std.testing.FailingAllocator.init(std.testing.allocator, .{});
    var store = try KernelStore.openDurable(failing.allocator(), tmp.dir, "journal");
    defer store.deinit();
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "pending", "", 1);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    failing.fail_index = failing.alloc_index + 1;
    try std.testing.expectError(error.OutOfMemory, store.commit(tx));
    failing.fail_index = std.math.maxInt(usize);
    try std.testing.expectEqual(@as(Epoch, 0), store.epoch);
    try std.testing.expectEqual(@as(u64, 0), try store.journal_file.?.getEndPos());
    try std.testing.expectError(error.ObjectNotFound, store.getObject(view, 1));
    try store.rollback(tx);
}

test "replay discards a transaction with a partially written payload" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        const tx = try store.begin();
        _ = try store.putObject(tx, 1, "saved", "", 1);
        _ = try store.commit(tx);
        const pending = try store.begin();
        _ = try store.putObject(pending, 2, "unfinished", "", 1);
        var begin_frame: std.ArrayListUnmanaged(u8) = .empty;
        defer begin_frame.deinit(std.testing.allocator);
        var object_frame: std.ArrayListUnmanaged(u8) = .empty;
        defer object_frame.deinit(std.testing.allocator);
        try store.appendFrame(&begin_frame, .{ .kind = .begin, .transaction = pending.id });
        try store.appendFrame(&object_frame, .{
            .kind = .object,
            .transaction = pending.id,
            .object = store.pending_objects.items[0],
        });
        try store.journal_file.?.writeAll(begin_frame.items);
        try store.journal_file.?.writeAll(object_frame.items[0..17]);
        try store.journal_file.?.sync();
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expectEqualStrings("saved", (try store.getObject(view, 1)).name);
    try std.testing.expectError(error.ObjectNotFound, store.getObject(view, 2));
}

test "unlink respects pinned views and parallel edge identity across graph reads" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "child", "", 1);
    _ = try store.putObject(tx, 2, "parent", "", 1);
    try store.setProperty(tx, 2, "covering", "fur", 1);
    const first = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    const second = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    _ = try store.commit(tx);
    var old = try store.openView();
    defer store.closeView(&old) catch unreachable;

    tx = try store.begin();
    try store.unlink(tx, first);
    var staged_view = try store.openView();
    defer store.closeView(&staged_view) catch unreachable;
    var staged = try store.neighbors(staged_view, 1, REL_IS_A);
    defer staged.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), staged.items.len);
    _ = try store.commit(tx);

    var middle = try store.openView();
    defer store.closeView(&middle) catch unreachable;
    var one = try store.neighbors(middle, 1, REL_IS_A);
    defer one.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), one.items.len);
    try std.testing.expectEqual(second, one.items[0].id);
    var inherited = (try store.resolveInheritance(middle, 1, "covering", .single)).?;
    defer inherited.deinit(std.testing.allocator);
    try std.testing.expectEqualStrings("fur", inherited.values.items[0].value);

    tx = try store.begin();
    try store.unlink(tx, second);
    _ = try store.commit(tx);
    var newest = try store.openView();
    defer store.closeView(&newest) catch unreachable;
    var before = try store.neighbors(old, 1, REL_IS_A);
    defer before.deinit(std.testing.allocator);
    var after = try store.neighbors(newest, 1, REL_IS_A);
    defer after.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), before.items.len);
    try std.testing.expectEqual(@as(usize, 0), after.items.len);
    var ancestors = try store.ancestors(newest, 1);
    defer ancestors.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), ancestors.items.len);
    try std.testing.expect((try store.resolveInheritance(newest, 1, "covering", .single)) == null);
}

test "unlink validates edge identity and cycle checks see staged removals" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "a", "", 1);
    _ = try store.putObject(tx, 2, "b", "", 1);
    const edge = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    _ = try store.commit(tx);

    tx = try store.begin();
    try std.testing.expectError(error.EdgeNotFound, store.unlink(tx, 999));
    try store.unlink(tx, edge);
    try std.testing.expectError(error.EdgeAlreadyUnlinked, store.unlink(tx, edge));
    _ = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
    try store.rollback(tx);
    tx = try store.begin();
    try std.testing.expectError(error.IsACycle, store.link(tx, 2, 1, REL_IS_A, 1, 1));
    const staged = try store.link(tx, 2, 1, REL_PART_OF, 1, 1);
    try store.unlink(tx, staged);
    try std.testing.expectError(error.EdgeAlreadyUnlinked, store.unlink(tx, staged));
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var outgoing = try store.neighbors(view, 1, null);
    defer outgoing.deinit(std.testing.allocator);
    var other = try store.neighbors(view, 2, null);
    defer other.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), outgoing.items.len);
    try std.testing.expectEqual(@as(usize, 0), other.items.len);
}

test "journal replays unlink and preserves edge identifiers across reopen" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var edge: EdgeId = 0;
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var tx = try store.begin();
        _ = try store.putObject(tx, 1, "a", "", 1);
        _ = try store.putObject(tx, 2, "b", "", 1);
        edge = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
        _ = try store.commit(tx);
        tx = try store.begin();
        try store.unlink(tx, edge);
        _ = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
        _ = try store.commit(tx);
    }
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var view = try store.openView();
        defer store.closeView(&view) catch unreachable;
        var forward = try store.neighbors(view, 1, null);
        defer forward.deinit(std.testing.allocator);
        var reverse = try store.neighbors(view, 2, null);
        defer reverse.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 0), forward.items.len);
        try std.testing.expectEqual(@as(usize, 1), reverse.items.len);
        const tx = try store.begin();
        try std.testing.expectError(error.EdgeAlreadyUnlinked, store.unlink(tx, edge));
        const fresh = try store.link(tx, 1, 2, REL_PART_OF, 1, 1);
        try std.testing.expect(fresh > reverse.items[0].id);
        _ = try store.commit(tx);
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var forward = try store.neighbors(view, 1, null);
    defer forward.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), forward.items.len);
    try std.testing.expectEqual(REL_PART_OF, forward.items[0].relation);
}

test "uncommitted tombstone is discarded during journal recovery" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var tx = try store.begin();
        _ = try store.putObject(tx, 1, "a", "", 1);
        _ = try store.putObject(tx, 2, "b", "", 1);
        const edge = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
        _ = try store.commit(tx);
        tx = try store.begin();
        try store.unlink(tx, edge);
        var tail: std.ArrayListUnmanaged(u8) = .empty;
        defer tail.deinit(std.testing.allocator);
        try store.appendFrame(&tail, .{ .kind = .begin, .transaction = tx.id });
        try store.appendFrame(&tail, .{ .kind = .edge, .transaction = tx.id, .edge = store.pending_edges.items[0] });
        try store.journal_file.?.writeAll(tail.items);
        try store.journal_file.?.sync();
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var edges = try store.neighbors(view, 1, REL_IS_A);
    defer edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), edges.items.len);
}

test "replay rejects unknown and duplicate tombstones without modifying the journal" {
    for ([_]bool{ false, true }) |duplicate| {
        var tmp = std.testing.tmpDir(.{});
        defer tmp.cleanup();
        var journal_length: u64 = 0;
        {
            var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
            defer store.deinit();
            var tx = try store.begin();
            _ = try store.putObject(tx, 1, "a", "", 1);
            _ = try store.putObject(tx, 2, "b", "", 1);
            const edge = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
            _ = try store.commit(tx);
            if (duplicate) {
                tx = try store.begin();
                try store.unlink(tx, edge);
                _ = try store.commit(tx);
            }

            const tx_id = store.next_transaction;
            var tail: std.ArrayListUnmanaged(u8) = .empty;
            defer tail.deinit(std.testing.allocator);
            try store.appendFrame(&tail, .{ .kind = .begin, .transaction = tx_id });
            try store.appendFrame(&tail, .{ .kind = .edge, .transaction = tx_id, .edge = .{
                .id = store.next_edge,
                .source = 1,
                .target = 2,
                .relation = REL_IS_A,
                .strength = 1,
                .confidence = 1,
                .creation_epoch = 0,
                .tombstone = true,
                .target_edge_id = if (duplicate) edge else 999,
            } });
            try store.appendFrame(&tail, .{ .kind = .commit, .transaction = tx_id, .epoch = store.epoch + 1 });
            try store.journal_file.?.writeAll(tail.items);
            try store.journal_file.?.sync();
            journal_length = try store.journal_file.?.getEndPos();
        }
        try std.testing.expectError(error.InvalidJournal, KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal"));
        const file = try tmp.dir.openFile("journal", .{});
        defer file.close();
        try std.testing.expectEqual(journal_length, try file.getEndPos());
    }
}

test "journal replay accepts edge records written before tombstones were added" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        const tx = try store.begin();
        _ = try store.putObject(tx, 1, "a", "", 1);
        _ = try store.putObject(tx, 2, "b", "", 1);
        _ = try store.commit(tx);
        var bytes: std.ArrayListUnmanaged(u8) = .empty;
        defer bytes.deinit(std.testing.allocator);
        try store.appendFrame(&bytes, .{ .kind = .begin, .transaction = 2 });
        const payload =
            \\{"kind":"edge","transaction":2,"epoch":0,"object":null,"edge":{"id":1,"source":1,"target":2,"relation":1,"strength":1,"confidence":1,"creation_epoch":0,"tombstone":false},"property":null}
        ;
        var header: [16]u8 = undefined;
        @memcpy(header[0..4], "SMJ1");
        std.mem.writeInt(u32, header[4..8], @intCast(payload.len), .little);
        std.mem.writeInt(u32, header[8..12], std.hash.Crc32.hash(payload), .little);
        std.mem.writeInt(u32, header[12..16], std.hash.Crc32.hash(header[0..12]), .little);
        try bytes.appendSlice(std.testing.allocator, &header);
        try bytes.appendSlice(std.testing.allocator, payload);
        try store.appendFrame(&bytes, .{ .kind = .commit, .transaction = 2, .epoch = 2 });
        try store.journal_file.?.writeAll(bytes.items);
        try store.journal_file.?.sync();
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var edges = try store.neighbors(view, 1, REL_IS_A);
    defer edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), edges.items.len);
    try std.testing.expect(edges.items[0].provenance == null);
    const tx = try store.begin();
    try store.unlink(tx, edges.items[0].id);
    _ = try store.commit(tx);
}

test "bounded traversal returns shortest traced paths with per-level breadth limits" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    for (1..8) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.link(tx, 1, 7, REL_PART_OF, 1, 1);
    const e12 = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    const e13 = try store.link(tx, 1, 3, REL_IS_A, 1, 1);
    _ = try store.link(tx, 1, 4, REL_IS_A, 1, 1);
    const e25 = try store.link(tx, 2, 5, REL_IS_A, 1, 1);
    const e36 = try store.link(tx, 3, 6, REL_IS_A, 1, 1);
    _ = try store.link(tx, 6, 5, REL_IS_A, 1, 1);
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var result = try store.traverse(view, 1, &.{REL_IS_A}, 3, 2);
    defer result.deinit(std.testing.allocator);
    try std.testing.expectEqual(.ok, result.status);
    try std.testing.expectEqual(@as(usize, 5), result.nodes.items.len);
    const ids = [_]ObjectId{ 1, 2, 3, 5, 6 };
    const depths = [_]u32{ 0, 1, 1, 2, 2 };
    const parents = [_]?usize{ null, 0, 0, 1, 2 };
    const edges = [_]?EdgeId{ null, e12, e13, e25, e36 };
    for (result.nodes.items, ids, depths, parents, edges) |node, id, depth, parent, edge| {
        try std.testing.expectEqual(id, node.id);
        try std.testing.expectEqual(depth, node.distance);
        try std.testing.expectEqual(parent, node.parent_index);
        try std.testing.expectEqual(edge, node.edge_id);
    }
    var depth_zero = try store.traverse(view, 1, &.{REL_IS_A}, 0, 2);
    defer depth_zero.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), depth_zero.nodes.items.len);
    var depth_one = try store.traverse(view, 1, &.{REL_IS_A}, 1, 2);
    defer depth_one.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 3), depth_one.nodes.items.len);
    var breadth_zero = try store.traverse(view, 1, &.{REL_IS_A}, 2, 0);
    defer breadth_zero.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), breadth_zero.nodes.items.len);
    var different_type = try store.traverse(view, 1, &.{REL_PART_OF}, 1, 2);
    defer different_type.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(ObjectId, 7), different_type.nodes.items[1].id);
}

test "shared ancestors use shortest distances including the starting object" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    for (1..6) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.link(tx, 1, 3, REL_IS_A, 1, 1);
    _ = try store.link(tx, 1, 5, REL_IS_A, 1, 1);
    _ = try store.link(tx, 2, 3, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 4, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 5, REL_IS_A, 1, 1);
    _ = try store.link(tx, 5, 4, REL_IS_A, 1, 1);
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var shared = try store.sharedAncestors(view, 1, 2);
    defer shared.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 3), shared.items.len);
    try std.testing.expectEqualDeep(SharedAncestor{ .id = 3, .left_distance = 1, .right_distance = 1 }, shared.items[0]);
    try std.testing.expectEqualDeep(SharedAncestor{ .id = 5, .left_distance = 1, .right_distance = 2 }, shared.items[1]);
    try std.testing.expectEqualDeep(SharedAncestor{ .id = 4, .left_distance = 2, .right_distance = 2 }, shared.items[2]);
    var self_shared = try store.sharedAncestors(view, 1, 1);
    defer self_shared.deinit(std.testing.allocator);
    try std.testing.expectEqualDeep(SharedAncestor{ .id = 1, .left_distance = 0, .right_distance = 0 }, self_shared.items[0]);
}

test "graph expansion budgets are shared by copied handles and return explicit partial traversal" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    for (1..4) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    _ = try store.link(tx, 2, 3, REL_IS_A, 1, 1);
    _ = try store.commit(tx);
    var view = try store.openViewWithBudget(2);
    defer store.closeView(&view) catch unreachable;
    var result = try store.traverse(view, 1, &.{REL_IS_A}, 3, 5);
    defer result.deinit(std.testing.allocator);
    try std.testing.expectEqual(.budget_exhausted, result.status);
    try std.testing.expectEqual(@as(usize, 3), result.nodes.items.len);
    try std.testing.expectEqual(@as(u32, 0), try store.remainingBudget(view));
    var forged = view;
    forged.remaining_ops = 10000;
    try std.testing.expectError(error.BudgetExhausted, store.getObject(forged, 1));
    var other = try store.openViewWithBudget(3);
    defer store.closeView(&other) catch unreachable;
    var ancestors = try store.ancestors(other, 1);
    defer ancestors.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), ancestors.items.len);
    try std.testing.expectEqual(@as(u32, 0), try store.remainingBudget(other));
    try std.testing.expectError(error.BudgetExhausted, store.ancestors(other, 1));
}

test "view policies filter worlds deprecated objects and below-floor records" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "node", "", 0.95);
    _ = try store.putObjectWithOptions(tx, 2, "node", "", 0.8, .{ .world_id = 7, .fictional = true });
    _ = try store.putObjectWithOptions(tx, 3, "node", "", 0.9, .{ .world_id = 8 });
    _ = try store.putObjectWithOptions(tx, 4, "node", "", 0.9, .{ .status = .deprecated });
    _ = try store.putObject(tx, 5, "node", "", 0.6);
    _ = try store.link(tx, 1, 2, REL_PART_OF, 1, 0.8);
    _ = try store.link(tx, 1, 2, REL_SIMILAR_TO, 1, 0.4);
    _ = try store.link(tx, 1, 3, REL_PART_OF, 1, 0.9);
    _ = try store.link(tx, 1, 4, REL_PART_OF, 1, 0.9);
    _ = try store.link(tx, 1, 5, REL_PART_OF, 1, 0.9);
    try store.setProperty(tx, 1, "low", "hidden", 0.4);
    try store.setProperty(tx, 1, "high", "visible", 0.7);
    try std.testing.expectError(error.FictionalOutsideWorld, store.putObjectWithOptions(tx, 6, "node", "", 1, .{ .fictional = true }));
    try std.testing.expectError(error.FictionalOutsideWorld, store.putObjectWithOptions(tx, 2, "node", "", 0.8, .{ .fictional = true }));
    _ = try store.commit(tx);

    var worlds = [_]WorldId{7};
    var view = try store.openViewWithOptions(.{
        .visible_worlds = &worlds,
        .confidence_floor = 0.7,
    });
    defer store.closeView(&view) catch unreachable;
    worlds[0] = 8;

    try std.testing.expectEqual(@as(WorldId, 0), (try store.getObject(view, 1)).world_id);
    try std.testing.expectEqual(@as(WorldId, 7), (try store.getObject(view, 2)).world_id);
    try std.testing.expectError(error.WorldHidden, store.getObject(view, 3));
    try std.testing.expectError(error.DeprecatedHidden, store.getObject(view, 4));
    try std.testing.expectError(error.BelowConfidenceFloor, store.getObject(view, 5));

    var edges = try store.neighbors(view, 1, null);
    defer edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), edges.items.len);
    try std.testing.expectEqual(REL_PART_OF, edges.items[0].relation);
    try std.testing.expectEqual(@as(ObjectId, 2), edges.items[0].target);
    try std.testing.expect((try store.getProperty(view, 1, "low")) == null);
    try std.testing.expectEqualStrings("visible", (try store.getProperty(view, 1, "high")).?.value);
    try std.testing.expectError(error.WorldHidden, store.getProperty(view, 3, "anything"));

    var names = try store.lookupByName(view, "node");
    defer names.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), names.items.len);

    var with_deprecated = try store.openViewWithOptions(.{
        .include_deprecated = true,
        .operation_budget = 10,
    });
    defer store.closeView(&with_deprecated) catch unreachable;
    try std.testing.expectEqual(Status.deprecated, (try store.getObject(with_deprecated, 4)).status);
    var default_view = try store.openView();
    defer store.closeView(&default_view) catch unreachable;
    try std.testing.expectError(error.DeprecatedHidden, store.getObject(default_view, 4));
    const invalid_tx = try store.begin();
    try std.testing.expectError(error.RedirectRequired, store.putObjectWithOptions(
        invalid_tx,
        6,
        "merged",
        "",
        1,
        .{ .status = .merged },
    ));
    try store.rollback(invalid_tx);
}

test "edge scan budgets bound neighbor reads and return partial traversals" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    for (1..4) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    _ = try store.link(tx, 1, 3, REL_IS_A, 1, 1);
    _ = try store.commit(tx);

    var neighbors_view = try store.openViewWithOptions(.{
        .operation_budget = 10,
        .edge_scan_budget = 1,
    });
    defer store.closeView(&neighbors_view) catch unreachable;
    try std.testing.expectError(error.BudgetExhausted, store.neighbors(neighbors_view, 1, null));
    try std.testing.expectEqual(@as(?u64, 0), try store.remainingEdgeScans(neighbors_view));

    var traversal_view = try store.openViewWithOptions(.{
        .operation_budget = 10,
        .edge_scan_budget = 1,
    });
    defer store.closeView(&traversal_view) catch unreachable;
    var traversal = try store.traverse(traversal_view, 1, &.{REL_IS_A}, 1, 5);
    defer traversal.deinit(std.testing.allocator);
    try std.testing.expectEqual(.budget_exhausted, traversal.status);
    try std.testing.expectEqual(BudgetKind.edge_scans, traversal.budget_exhaustion.?);
    try std.testing.expectEqual(@as(usize, 2), traversal.nodes.items.len);
    try std.testing.expectEqual(@as(?u64, 0), try store.remainingEdgeScans(traversal_view));

    var ancestor_view = try store.openViewWithOptions(.{
        .operation_budget = 10,
        .edge_scan_budget = 1,
    });
    defer store.closeView(&ancestor_view) catch unreachable;
    try std.testing.expectError(error.BudgetExhausted, store.ancestors(ancestor_view, 1));
    try std.testing.expectEqual(@as(?u64, 0), try store.remainingEdgeScans(ancestor_view));
}

test "time budgets expire reads and report traversal exhaustion" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "node", "", 1);
    _ = try store.commit(tx);

    var read_view = try store.openViewWithOptions(.{ .time_budget_ns = 0 });
    defer store.closeView(&read_view) catch unreachable;
    try std.testing.expectEqual(@as(?u64, 0), try store.remainingTimeBudget(read_view));
    try std.testing.expectError(error.TimeBudgetExhausted, store.getObject(read_view, 1));

    var traversal_view = try store.openViewWithOptions(.{
        .operation_budget = 10,
        .time_budget_ns = 0,
    });
    defer store.closeView(&traversal_view) catch unreachable;
    var traversal = try store.traverse(traversal_view, 1, &.{REL_IS_A}, 0, 5);
    defer traversal.deinit(std.testing.allocator);
    try std.testing.expectEqual(.budget_exhausted, traversal.status);
    try std.testing.expectEqual(BudgetKind.time, traversal.budget_exhaustion.?);
    try std.testing.expectEqual(@as(usize, 1), traversal.nodes.items.len);
}

test "shared ancestors and inheritance enforce budget per unique expansion" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    for (1..4) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    _ = try store.link(tx, 2, 3, REL_IS_A, 1, 1);
    try store.setProperty(tx, 3, "kind", "value", 1);
    _ = try store.commit(tx);
    var insufficient = try store.openViewWithBudget(4);
    defer store.closeView(&insufficient) catch unreachable;
    try std.testing.expectError(error.BudgetExhausted, store.sharedAncestors(insufficient, 1, 2));
    var exact = try store.openViewWithBudget(5);
    defer store.closeView(&exact) catch unreachable;
    var shared = try store.sharedAncestors(exact, 1, 2);
    defer shared.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), shared.items.len);
    try std.testing.expectEqual(@as(u32, 0), try store.remainingBudget(exact));
    var inheritance_view = try store.openViewWithBudget(3);
    defer store.closeView(&inheritance_view) catch unreachable;
    var result = (try store.resolveInheritance(inheritance_view, 1, "kind", .single)).?;
    defer result.deinit(std.testing.allocator);
    try std.testing.expectEqualStrings("value", result.values.items[0].value);
    try std.testing.expectEqual(@as(u32, 0), try store.remainingBudget(inheritance_view));
}

test "traversal honors view epochs tombstones and closed handles" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "a", "", 1);
    _ = try store.putObject(tx, 2, "b", "", 1);
    const edge = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    _ = try store.commit(tx);
    var old = try store.openView();
    defer store.closeView(&old) catch unreachable;
    tx = try store.begin();
    try store.unlink(tx, edge);
    _ = try store.commit(tx);
    var latest = try store.openView();
    var before = try store.traverse(old, 1, &.{REL_IS_A}, 1, 2);
    defer before.deinit(std.testing.allocator);
    var after = try store.traverse(latest, 1, &.{REL_IS_A}, 1, 2);
    defer after.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), before.nodes.items.len);
    try std.testing.expectEqual(@as(usize, 1), after.nodes.items.len);
    const copied = latest;
    try store.closeView(&latest);
    try std.testing.expectError(error.InvalidView, store.traverse(copied, 1, &.{REL_IS_A}, 1, 2));
    try std.testing.expectError(error.InvalidView, store.sharedAncestors(copied, 1, 2));
    try std.testing.expectError(error.ObjectNotFound, store.traverse(old, 999, &.{REL_IS_A}, 1, 2));
}

test "simple reads consume view budget without allowing copied handles to reset it" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "a", "", 1);
    _ = try store.commit(tx);
    var view = try store.openViewWithBudget(2);
    defer store.closeView(&view) catch unreachable;
    var edges = try store.neighbors(view, 1, null);
    defer edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(u32, 1), try store.remainingBudget(view));
    _ = try store.getObject(view, 1);
    try std.testing.expectEqual(@as(u32, 0), try store.remainingBudget(view));
    try std.testing.expectError(error.BudgetExhausted, store.getProperty(view, 1, "x"));
}

test "traversal terminates on non-inheritance cycles and empty relation filters" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "a", "", 1);
    _ = try store.putObject(tx, 2, "b", "", 1);
    _ = try store.link(tx, 1, 2, REL_PART_OF, 1, 1);
    _ = try store.link(tx, 2, 1, REL_PART_OF, 1, 1);
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var result = try store.traverse(view, 1, &.{REL_PART_OF}, 20, 2);
    defer result.deinit(std.testing.allocator);
    try std.testing.expectEqual(.ok, result.status);
    try std.testing.expectEqual(@as(usize, 2), result.nodes.items.len);
    var empty = try store.traverse(view, 1, &.{}, 5, 2);
    defer empty.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), empty.nodes.items.len);
}

const compact_all: CompactionPolicy = .{ .delta_fraction = 0, .delta_cap = 0, .max_rows = 1000 };

/// Serializes every read primitive's result for the given objects under one view so
/// that two layouts can be compared for identical observable behavior.
fn graphSnapshot(store: *KernelStore, view: View, ids: []const ObjectId) ![]u8 {
    const allocator = std.testing.allocator;
    var out: std.ArrayListUnmanaged(u8) = .empty;
    errdefer out.deinit(allocator);
    for (ids) |id| {
        for ([_]Direction{ .outgoing, .incoming }) |direction| {
            var edges = try store.neighborsDirected(view, id, null, direction);
            defer edges.deinit(allocator);
            try out.print(allocator, "{d} {s}:", .{ id, @tagName(direction) });
            for (edges.items) |edge| try out.print(allocator, " {d}", .{edge.id});
            try out.append(allocator, '\n');
        }
        var ancestors = try store.ancestors(view, id);
        defer ancestors.deinit(allocator);
        try out.print(allocator, "{d} ancestors:", .{id});
        for (ancestors.items) |ancestor| try out.print(allocator, " {d}", .{ancestor});
        try out.append(allocator, '\n');
        var walk = try store.traverse(view, id, &.{ REL_IS_A, REL_PART_OF, REL_SIMILAR_TO }, 4, 8);
        defer walk.deinit(allocator);
        try out.print(allocator, "{d} walk:", .{id});
        for (walk.nodes.items) |node| try out.print(allocator, " {d}/{d}/{?d}", .{ node.id, node.distance, node.edge_id });
        try out.append(allocator, '\n');
        for ([_]Cardinality{ .single, .multi }, [_][]const u8{ "covering", "traits" }) |cardinality, key| {
            var inherited = (try store.resolveInheritance(view, id, key, cardinality)) orelse continue;
            defer inherited.deinit(allocator);
            try out.print(allocator, "{d} {s} {s}:", .{ id, key, @tagName(inherited.status) });
            for (inherited.values.items) |value| try out.print(allocator, " {s}@{d}", .{ value.value, value.source });
            try out.append(allocator, '\n');
        }
    }
    var shared = try store.sharedAncestors(view, ids[0], ids[1]);
    defer shared.deinit(allocator);
    try out.print(allocator, "shared:", .{});
    for (shared.items) |entry| try out.print(allocator, " {d}/{d}/{d}", .{ entry.id, entry.left_distance, entry.right_distance });
    try out.append(allocator, '\n');
    return out.toOwnedSlice(allocator);
}

test "compaction preserves graph results for pinned and new views" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    for (1..7) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.link(tx, 4, 2, REL_IS_A, 1, 1);
    _ = try store.link(tx, 4, 3, REL_IS_A, 1, 1);
    _ = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 1, REL_IS_A, 1, 1);
    const removed = try store.link(tx, 4, 5, REL_PART_OF, 1, 1);
    _ = try store.link(tx, 6, 4, REL_SIMILAR_TO, 1, 1);
    try store.setProperty(tx, 1, "covering", "fur", 0.9);
    try store.setProperty(tx, 2, "traits", "walks", 0.8);
    try store.setProperty(tx, 3, "traits", "swims", 0.7);
    _ = try store.commit(tx);
    tx = try store.begin();
    try store.unlink(tx, removed);
    _ = try store.commit(tx);
    tx = try store.begin();
    _ = try store.link(tx, 5, 1, REL_IS_A, 1, 1);
    _ = try store.commit(tx);

    const ids = [_]ObjectId{ 2, 3, 4, 5, 6 };
    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};
    const before = try graphSnapshot(&store, pinned, &ids);
    defer std.testing.allocator.free(before);
    try std.testing.expect(std.mem.indexOf(u8, before, "4 outgoing: 1 2\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, before, "5 incoming:\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, before, "4 covering clear: fur@1\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, before, "4 traits clear: walks@2 swims@3\n") != null);

    const report = (try store.compactStep(compact_all)).?;
    try std.testing.expectEqual(@as(SegmentId, 1), report.segment);
    try std.testing.expectEqual(@as(Epoch, 4), report.epoch);
    try std.testing.expectEqual(@as(usize, 1), report.reclaimed_edges);
    try std.testing.expectEqual(@as(Epoch, 4), store.epoch);
    try std.testing.expect(store.layoutStats().retained_row_versions > 0);
    try std.testing.expectEqual(@as(usize, 0), store.layoutStats().delta_records);

    var fresh = try store.openView();
    defer store.closeView(&fresh) catch {};
    const pinned_after = try graphSnapshot(&store, pinned, &ids);
    defer std.testing.allocator.free(pinned_after);
    const fresh_after = try graphSnapshot(&store, fresh, &ids);
    defer std.testing.allocator.free(fresh_after);
    try std.testing.expectEqualStrings(before, pinned_after);
    try std.testing.expectEqualStrings(before, fresh_after);

    try store.closeView(&pinned);
    try std.testing.expectEqual(@as(usize, 0), store.layoutStats().retained_row_versions);
    const fresh_final = try graphSnapshot(&store, fresh, &ids);
    defer std.testing.allocator.free(fresh_final);
    try std.testing.expectEqualStrings(before, fresh_final);
    try std.testing.expect((try store.compactStep(compact_all)) == null);
}

test "pinned views keep reclaimed edges until they close and shared segments stay alive" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    for (1..4) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    const first = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    const second = try store.link(tx, 1, 3, REL_PART_OF, 1, 1);
    _ = try store.commit(tx);
    _ = (try store.compactStep(compact_all)).?;
    try std.testing.expectEqualDeep(LayoutStats{
        .segments = 1,
        .segment_records = 4,
        .retained_row_versions = 0,
        .delta_records = 0,
    }, store.layoutStats());

    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};
    tx = try store.begin();
    try store.unlink(tx, first);
    _ = try store.commit(tx);
    const report = (try store.compactStep(compact_all)).?;
    try std.testing.expectEqual(@as(usize, 1), report.outgoing_rows);
    try std.testing.expectEqual(@as(usize, 1), report.incoming_rows);
    try std.testing.expectEqual(@as(usize, 1), report.reclaimed_edges);
    try std.testing.expectEqualDeep(LayoutStats{
        .segments = 2,
        .segment_records = 5,
        .retained_row_versions = 2,
        .delta_records = 0,
    }, store.layoutStats());

    var fresh = try store.openView();
    defer store.closeView(&fresh) catch {};
    var old_out = try store.neighbors(pinned, 1, null);
    defer old_out.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), old_out.items.len);
    try std.testing.expectEqual(first, old_out.items[0].id);
    var old_in = try store.neighborsDirected(pinned, 2, null, .incoming);
    defer old_in.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), old_in.items.len);
    var new_out = try store.neighbors(fresh, 1, null);
    defer new_out.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), new_out.items.len);
    try std.testing.expectEqual(second, new_out.items[0].id);
    var new_in = try store.neighborsDirected(fresh, 2, null, .incoming);
    defer new_in.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), new_in.items.len);
    var old_ancestors = try store.ancestors(pinned, 1);
    defer old_ancestors.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), old_ancestors.items.len);
    var new_ancestors = try store.ancestors(fresh, 1);
    defer new_ancestors.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), new_ancestors.items.len);

    try store.closeView(&pinned);
    try std.testing.expectEqualDeep(LayoutStats{
        .segments = 2,
        .segment_records = 5,
        .retained_row_versions = 0,
        .delta_records = 0,
    }, store.layoutStats());
    var still_shared = try store.neighborsDirected(fresh, 3, null, .incoming);
    defer still_shared.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), still_shared.items.len);
    try std.testing.expectEqual(second, still_shared.items[0].id);

    try store.closeView(&fresh);
    tx = try store.begin();
    try store.unlink(tx, second);
    _ = try store.commit(tx);
    _ = (try store.compactStep(compact_all)).?;
    try std.testing.expectEqualDeep(LayoutStats{
        .segments = 0,
        .segment_records = 0,
        .retained_row_versions = 0,
        .delta_records = 0,
    }, store.layoutStats());
}

test "compaction policy selects rows by delta fraction cap and region limit" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    for (1..5) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.link(tx, 1, 2, REL_PART_OF, 1, 1);
    _ = try store.link(tx, 1, 3, REL_PART_OF, 1, 1);
    _ = try store.link(tx, 1, 4, REL_PART_OF, 1, 1);
    _ = try store.link(tx, 2, 3, REL_PART_OF, 1, 1);
    _ = try store.commit(tx);

    try std.testing.expectError(error.InvalidCompactionPolicy, store.compactStep(.{
        .delta_fraction = std.math.nan(f32),
        .delta_cap = 0,
        .max_rows = 1,
    }));
    try std.testing.expectError(error.InvalidCompactionPolicy, store.compactStep(.{ .delta_fraction = -1, .delta_cap = 0, .max_rows = 1 }));
    try std.testing.expectError(error.InvalidCompactionPolicy, store.compactStep(.{ .delta_fraction = 0, .delta_cap = 0, .max_rows = 0 }));
    tx = try store.begin();
    try std.testing.expectError(error.TransactionInProgress, store.compactStep(compact_all));
    try store.rollback(tx);

    var report = (try store.compactStep(.{ .delta_fraction = 0, .delta_cap = 0, .max_rows = 2 })).?;
    try std.testing.expectEqual(@as(usize, 2), report.outgoing_rows);
    try std.testing.expectEqual(@as(usize, 0), report.incoming_rows);
    report = (try store.compactStep(compact_all)).?;
    try std.testing.expectEqual(@as(usize, 0), report.outgoing_rows);
    try std.testing.expectEqual(@as(usize, 3), report.incoming_rows);
    try std.testing.expect((try store.compactStep(compact_all)) == null);

    tx = try store.begin();
    _ = try store.link(tx, 1, 2, REL_SIMILAR_TO, 1, 1);
    _ = try store.commit(tx);
    try std.testing.expect((try store.compactStep(.{ .delta_fraction = 1, .delta_cap = 10, .max_rows = 10 })) == null);
    report = (try store.compactStep(.{ .delta_fraction = 0.5, .delta_cap = 10, .max_rows = 10 })).?;
    try std.testing.expectEqual(@as(usize, 0), report.outgoing_rows);
    try std.testing.expectEqual(@as(usize, 1), report.incoming_rows);
    report = (try store.compactStep(.{ .delta_fraction = 1, .delta_cap = 0, .max_rows = 10 })).?;
    try std.testing.expectEqual(@as(usize, 1), report.outgoing_rows);
    try std.testing.expectEqual(@as(usize, 0), report.incoming_rows);
    try std.testing.expect((try store.compactStep(compact_all)) == null);
}

test "incoming neighbors use the target index under view rules" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "wetland", "habitat", 1);
    _ = try store.putObject(tx, 2, "heron", "bird", 1);
    _ = try store.putObject(tx, 3, "frog", "amphibian", 1);
    const heron_lives = try store.link(tx, 2, 1, REL_PART_OF, 1, 1);
    _ = try store.link(tx, 3, 1, REL_PART_OF, 1, 1);
    _ = try store.link(tx, 3, 2, REL_SIMILAR_TO, 1, 1);
    var staged_view = try store.openView();
    defer store.closeView(&staged_view) catch {};
    var staged = try store.neighborsDirected(staged_view, 1, null, .incoming);
    defer staged.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), staged.items.len);
    _ = try store.commit(tx);

    var view = try store.openView();
    defer store.closeView(&view) catch {};
    var residents = try store.neighborsDirected(view, 1, null, .incoming);
    defer residents.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), residents.items.len);
    try std.testing.expectEqual(@as(ObjectId, 2), residents.items[0].source);
    try std.testing.expectEqual(@as(ObjectId, 3), residents.items[1].source);
    var similar = try store.neighborsDirected(view, 2, REL_SIMILAR_TO, .incoming);
    defer similar.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), similar.items.len);
    var part_of = try store.neighborsDirected(view, 2, REL_PART_OF, .incoming);
    defer part_of.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), part_of.items.len);

    tx = try store.begin();
    try store.unlink(tx, heron_lives);
    _ = try store.commit(tx);
    var later = try store.openView();
    var remaining = try store.neighborsDirected(later, 1, null, .incoming);
    defer remaining.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), remaining.items.len);
    try std.testing.expectEqual(@as(ObjectId, 3), remaining.items[0].source);
    var pinned = try store.neighborsDirected(view, 1, null, .incoming);
    defer pinned.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), pinned.items.len);
    try store.closeView(&later);
    try std.testing.expectError(error.ClosedView, store.neighborsDirected(later, 1, null, .incoming));
}

test "journal replays segment swaps and preserves layout across reopen" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const ids = [_]ObjectId{ 1, 2, 3, 4 };
    var removed: EdgeId = 0;
    var expected: []u8 = &.{};
    defer std.testing.allocator.free(expected);
    var expected_stats: LayoutStats = undefined;
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var tx = try store.begin();
        for (1..5) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
        removed = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
        _ = try store.link(tx, 1, 3, REL_PART_OF, 1, 1);
        _ = try store.link(tx, 4, 1, REL_IS_A, 1, 1);
        try store.setProperty(tx, 2, "covering", "fur", 1);
        _ = try store.commit(tx);
        _ = (try store.compactStep(compact_all)).?;
        tx = try store.begin();
        try store.unlink(tx, removed);
        _ = try store.link(tx, 3, 2, REL_IS_A, 1, 1);
        _ = try store.commit(tx);
        const partial = (try store.compactStep(.{ .delta_fraction = 0, .delta_cap = 0, .max_rows = 1 })).?;
        try std.testing.expectEqual(@as(SegmentId, 2), partial.segment);
        try std.testing.expectEqual(@as(usize, 1), partial.outgoing_rows);
        try std.testing.expectEqual(@as(usize, 1), partial.reclaimed_edges);
        tx = try store.begin();
        _ = try store.putObject(tx, 5, "late", "", 1);
        _ = try store.commit(tx);
        try std.testing.expectEqual(@as(Epoch, 5), store.epoch);
        var view = try store.openView();
        expected = try graphSnapshot(&store, view, &ids);
        try store.closeView(&view);
        expected_stats = store.layoutStats();
        try std.testing.expect(expected_stats.delta_records > 0);
    }
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        try std.testing.expectEqual(@as(Epoch, 5), store.epoch);
        try std.testing.expectEqualDeep(expected_stats, store.layoutStats());
        var view = try store.openView();
        const replayed = try graphSnapshot(&store, view, &ids);
        defer std.testing.allocator.free(replayed);
        try std.testing.expectEqualStrings(expected, replayed);
        try store.closeView(&view);
        const tx = try store.begin();
        try std.testing.expectError(error.EdgeNotFound, store.unlink(tx, removed));
        try store.rollback(tx);
        const report = (try store.compactStep(compact_all)).?;
        try std.testing.expectEqual(@as(SegmentId, 3), report.segment);
        try std.testing.expectEqual(@as(Epoch, 6), report.epoch);
        expected_stats = store.layoutStats();
        try std.testing.expectEqual(@as(usize, 0), expected_stats.delta_records);
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    try std.testing.expectEqual(@as(Epoch, 6), store.epoch);
    try std.testing.expectEqualDeep(expected_stats, store.layoutStats());
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const replayed = try graphSnapshot(&store, view, &ids);
    defer std.testing.allocator.free(replayed);
    try std.testing.expectEqualStrings(expected, replayed);
}

test "replay rejects invalid segment swaps and tombstones for reclaimed edges" {
    const Variant = enum {
        valid,
        wrong_epoch,
        wrong_segment,
        inside_transaction,
        unsorted_region,
        unknown_row,
        count_mismatch,
        reclaimed_tombstone,
    };
    for (std.enums.values(Variant)) |variant| {
        var tmp = std.testing.tmpDir(.{});
        defer tmp.cleanup();
        var journal_length: u64 = 0;
        {
            var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
            defer store.deinit();
            var tx = try store.begin();
            for (1..4) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
            const first = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
            _ = try store.link(tx, 1, 3, REL_PART_OF, 1, 1);
            _ = try store.commit(tx);
            var tail: std.ArrayListUnmanaged(u8) = .empty;
            defer tail.deinit(std.testing.allocator);
            var transaction = store.next_transaction;
            if (variant == .reclaimed_tombstone) {
                tx = try store.begin();
                try store.unlink(tx, first);
                _ = try store.commit(tx);
                _ = (try store.compactStep(compact_all)).?;
                transaction = store.next_transaction;
                try store.appendFrame(&tail, .{ .kind = .begin, .transaction = transaction });
                try store.appendFrame(&tail, .{ .kind = .edge, .transaction = transaction, .edge = .{
                    .id = store.next_edge,
                    .source = 1,
                    .target = 2,
                    .relation = REL_IS_A,
                    .strength = 1,
                    .confidence = 1,
                    .creation_epoch = 0,
                    .tombstone = true,
                    .target_edge_id = first,
                } });
                try store.appendFrame(&tail, .{ .kind = .commit, .transaction = transaction, .epoch = store.epoch + 1 });
            } else {
                if (variant == .inside_transaction) {
                    try store.appendFrame(&tail, .{ .kind = .begin, .transaction = transaction });
                    transaction += 1;
                }
                const one = [_]ObjectId{1};
                const two = [_]ObjectId{ 1, 2 };
                const sorted = [_]ObjectId{ 2, 3 };
                const unsorted = [_]ObjectId{ 3, 2 };
                const outgoing: []const ObjectId = if (variant == .unknown_row) &two else &one;
                const incoming: []const ObjectId = if (variant == .unsorted_region) &unsorted else &sorted;
                try store.appendFrame(&tail, .{
                    .kind = .segment_swap,
                    .transaction = transaction,
                    .epoch = store.epoch + @as(Epoch, if (variant == .wrong_epoch) 2 else 1),
                    .swap = .{
                        .segment = if (variant == .wrong_segment) 2 else store.next_segment,
                        .outgoing = outgoing,
                        .incoming = incoming,
                        .outgoing_edges = if (variant == .count_mismatch) 1 else 2,
                        .incoming_edges = 2,
                    },
                });
            }
            try store.journal_file.?.writeAll(tail.items);
            try store.journal_file.?.sync();
            journal_length = try store.journal_file.?.getEndPos();
        }
        if (variant == .valid) {
            var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
            defer store.deinit();
            try std.testing.expectEqual(@as(Epoch, 2), store.epoch);
            try std.testing.expectEqualDeep(LayoutStats{
                .segments = 1,
                .segment_records = 4,
                .retained_row_versions = 0,
                .delta_records = 0,
            }, store.layoutStats());
            continue;
        }
        try std.testing.expectError(error.InvalidJournal, KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal"));
        const file = try tmp.dir.openFile("journal", .{});
        defer file.close();
        try std.testing.expectEqual(journal_length, try file.getEndPos());
    }
}

test "compaction allocation failures leave the journal and layout unchanged" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var second: EdgeId = 0;
    {
        var failing = std.testing.FailingAllocator.init(std.testing.allocator, .{});
        var store = try KernelStore.openDurable(failing.allocator(), tmp.dir, "journal");
        defer store.deinit();
        var tx = try store.begin();
        for (1..4) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
        const first = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
        second = try store.link(tx, 1, 3, REL_PART_OF, 1, 1);
        _ = try store.commit(tx);
        tx = try store.begin();
        try store.unlink(tx, first);
        _ = try store.commit(tx);
        const length = try store.journal_file.?.getEndPos();
        const stats = store.layoutStats();
        var failures: usize = 0;
        var report: ?CompactionReport = null;
        while (report == null) : (failures += 1) {
            if (failures > 1000) return error.TestUnexpectedResult;
            failing.fail_index = failing.alloc_index + failures;
            report = store.compactStep(compact_all) catch |err| {
                try std.testing.expectEqual(error.OutOfMemory, err);
                try std.testing.expectEqual(@as(Epoch, 2), store.epoch);
                try std.testing.expectEqual(length, try store.journal_file.?.getEndPos());
                try std.testing.expectEqualDeep(stats, store.layoutStats());
                continue;
            };
        }
        failing.fail_index = std.math.maxInt(usize);
        try std.testing.expect(failures > 3);
        try std.testing.expectEqual(@as(Epoch, 3), store.epoch);
        try std.testing.expect(try store.journal_file.?.getEndPos() > length);
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    try std.testing.expectEqual(@as(Epoch, 3), store.epoch);
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    var edges = try store.neighbors(view, 1, null);
    defer edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), edges.items.len);
    try std.testing.expectEqual(second, edges.items[0].id);
}

test "compaction and commit refuse without side effects when the epoch cannot advance" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var tx = try store.begin();
        for (1..4) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
        const first = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
        _ = try store.link(tx, 1, 3, REL_PART_OF, 1, 1);
        _ = try store.commit(tx);
        tx = try store.begin();
        try store.unlink(tx, first);
        _ = try store.commit(tx);
    }
    const journal = try tmp.dir.readFileAlloc(std.testing.allocator, "journal", max_journal_frame);
    defer std.testing.allocator.free(journal);
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        const stats = store.layoutStats();
        try std.testing.expect(stats.delta_records > 0);
        const length = try store.journal_file.?.getEndPos();
        const next_transaction = store.next_transaction;
        const next_segment = store.next_segment;

        // Stands in for a store whose epoch counter is exhausted.
        store.epoch = std.math.maxInt(Epoch);
        try std.testing.expectError(error.Overflow, store.compactStep(compact_all));
        try std.testing.expectEqualDeep(stats, store.layoutStats());
        try std.testing.expectEqual(next_transaction, store.next_transaction);
        try std.testing.expectEqual(next_segment, store.next_segment);
        const tx = try store.begin();
        _ = try store.putObject(tx, 4, "late", "", 1);
        try std.testing.expectError(error.Overflow, store.commit(tx));
        try store.rollback(tx);
        try std.testing.expectEqual(@as(Epoch, std.math.maxInt(Epoch)), store.epoch);
        try std.testing.expectEqual(length, try store.journal_file.?.getEndPos());
        try std.testing.expect(!store.needs_recovery);
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        try std.testing.expectError(error.ObjectNotFound, store.getObject(view, 4));
    }
    {
        const after = try tmp.dir.readFileAlloc(std.testing.allocator, "journal", max_journal_frame);
        defer std.testing.allocator.free(after);
        try std.testing.expectEqualSlices(u8, journal, after);
    }

    // Reopened at the journaled epoch, the same request compacts, so the refusal came
    // from the epoch alone, and nothing from the refused commit was published.
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    try std.testing.expectEqual(@as(Epoch, 2), store.epoch);
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    try std.testing.expectError(error.ObjectNotFound, store.getObject(view, 4));
    try std.testing.expect((try store.compactStep(compact_all)) != null);
    try std.testing.expectEqual(@as(Epoch, 3), store.epoch);
}

test "registered keys and provenance commit atomically with pinned views and rollback" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "node", "", 1);
    _ = try store.commit(tx);
    var old = try store.openView();
    defer store.closeView(&old) catch unreachable;

    tx = try store.begin();
    const definition: KeyDefinition = .{
        .key = "tag",
        .value_type = .text,
        .cardinality = .single,
        .inherited = true,
        .creation_epoch = 999,
    };
    try store.registerKey(tx, definition);
    const provenance = try store.registerProvenance(tx, "synthetic:test", "A controlled assertion");
    try store.setRegisteredProperty(tx, 1, "tag", "special", 0.4, .{
        .provenance = provenance,
        .exception_reason = "An explicitly marked test exception",
    });
    try std.testing.expect((try store.getKeyDefinition(old, "tag")) == null);
    try std.testing.expect((try store.getProvenance(old, provenance)) == null);
    try std.testing.expect((try store.getProperty(old, 1, "tag")) == null);
    try std.testing.expectError(error.PropertyMetadataRequired, store.setProperty(tx, 1, "tag", "bypass", 1));
    try std.testing.expectError(error.PropertyMetadataRequired, store.setPropertyException(tx, 1, "tag", "bypass", 1));
    try std.testing.expectError(error.KeyAlreadyRegistered, store.registerKey(tx, definition));
    _ = try store.commit(tx);

    try std.testing.expect((try store.getKeyDefinition(old, "tag")) == null);
    try std.testing.expect((try store.getProvenance(old, provenance)) == null);
    try std.testing.expect((try store.getProperty(old, 1, "tag")) == null);
    try std.testing.expectError(error.UnregisteredPropertyKey, store.resolveRegisteredInheritance(old, 1, "tag"));
    var view = try store.openView();
    defer if (!view.closed) store.closeView(&view) catch unreachable;
    try std.testing.expectEqual(@as(Epoch, 2), (try store.getKeyDefinition(view, "tag")).?.creation_epoch);
    const evidence = (try store.getProvenance(view, provenance)).?;
    try std.testing.expectEqualStrings("synthetic:test", evidence.source);
    try std.testing.expectEqual(@as(Epoch, 2), evidence.creation_epoch);
    var result = (try store.resolveRegisteredInheritance(view, 1, "tag")).?;
    defer result.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.exception, result.status);
    try std.testing.expectEqual(provenance, result.values.items[0].provenance.?);
    try std.testing.expectEqualStrings("An explicitly marked test exception", result.values.items[0].exception_reason.?);

    tx = try store.begin();
    try store.registerKey(tx, .{ .key = "discard", .value_type = .text, .cardinality = .single, .inherited = true });
    const discarded = try store.registerProvenance(tx, "synthetic:discard", "");
    try store.setRegisteredProperty(tx, 1, "discard", "gone", 1, .{ .provenance = discarded });
    try store.rollback(tx);
    try std.testing.expect((try store.getKeyDefinition(view, "discard")) == null);
    try std.testing.expect((try store.getProvenance(view, discarded)) == null);
    try std.testing.expect((try store.getProperty(view, 1, "discard")) == null);

    var limited = try store.openViewWithBudget(1);
    defer store.closeView(&limited) catch unreachable;
    _ = try store.getKeyDefinition(limited, "tag");
    try std.testing.expectError(error.BudgetExhausted, store.getProvenance(limited, provenance));
    const copy = view;
    try store.closeView(&view);
    try std.testing.expectError(error.ClosedView, store.getKeyDefinition(view, "tag"));
    try std.testing.expectError(error.ClosedView, store.getProvenance(view, provenance));
    try std.testing.expectError(error.ClosedView, store.resolveRegisteredInheritance(view, 1, "tag"));
    try std.testing.expectError(error.InvalidView, store.resolveRegisteredInheritance(copy, 1, "tag"));
}

test "registered properties validate types owners and exception evidence without changing legacy keys" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    for (1..4) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.link(tx, 3, 1, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 2, REL_IS_A, 1, 1);
    const definitions = [_]KeyDefinition{
        .{ .key = "number", .value_type = .number, .cardinality = .single, .inherited = true },
        .{ .key = "flag", .value_type = .boolean, .cardinality = .single, .inherited = true },
        .{ .key = "code", .value_type = .enumeration, .cardinality = .single, .inherited = true, .allowed_values = &.{ "warm", "cold" } },
        .{ .key = "mass", .value_type = .quantity, .cardinality = .single, .inherited = true, .dimension = "mass", .unit = "kg" },
    };
    for (definitions) |definition| try store.registerKey(tx, definition);
    const invalid = [_]KeyDefinition{
        .{ .key = " ", .value_type = .text, .cardinality = .single, .inherited = true },
        .{ .key = "bad", .value_type = .quantity, .cardinality = .single, .inherited = true },
        .{ .key = "bad", .value_type = .text, .cardinality = .single, .inherited = true, .unit = "kg" },
        .{ .key = "bad", .value_type = .enumeration, .cardinality = .single, .inherited = true },
        .{ .key = "bad", .value_type = .enumeration, .cardinality = .single, .inherited = true, .allowed_values = &.{ "same", "same" } },
    };
    for (invalid) |definition| try std.testing.expectError(error.InvalidKeyDefinition, store.registerKey(tx, definition));
    try std.testing.expectError(error.InvalidProvenance, store.registerProvenance(tx, " \t", ""));
    const provenance = try store.registerProvenance(tx, "synthetic:types", "");
    const metadata: PropertyMetadata = .{ .provenance = provenance };
    try std.testing.expectError(error.UnregisteredPropertyKey, store.setRegisteredProperty(tx, 1, "unknown", "x", 1, metadata));
    try std.testing.expectError(error.ObjectNotFound, store.setRegisteredProperty(tx, 99, "flag", "true", 1, metadata));
    try std.testing.expectError(error.ProvenanceNotFound, store.setRegisteredProperty(tx, 1, "flag", "true", 1, .{ .provenance = 0 }));
    try std.testing.expectError(error.MissingExceptionReason, store.setRegisteredProperty(tx, 1, "flag", "true", 1, .{
        .provenance = provenance,
        .exception_reason = " ",
    }));
    try std.testing.expectError(error.InvalidConfidence, store.setRegisteredProperty(tx, 1, "flag", "true", std.math.nan(f32), metadata));
    try std.testing.expectError(error.InvalidPropertyValue, store.setRegisteredProperty(tx, 1, "flag", "yes", 1, metadata));
    try std.testing.expectError(error.InvalidPropertyValue, store.setRegisteredProperty(tx, 1, "code", "other", 1, metadata));
    for ([_][]const u8{ "NaN", "inf", "not-a-number", "1e9999" }) |value| {
        try std.testing.expectError(error.InvalidPropertyValue, store.setRegisteredProperty(tx, 1, "number", value, 1, metadata));
    }
    try store.setRegisteredProperty(tx, 1, "number", "1.00", 0.8, metadata);
    try store.setRegisteredProperty(tx, 2, "number", "1e0", 0.7, metadata);
    try store.setRegisteredProperty(tx, 1, "flag", "true", 1, metadata);
    try store.setRegisteredProperty(tx, 1, "code", "warm", 1, metadata);
    try store.setRegisteredProperty(tx, 1, "mass", "1.25", 1, metadata);
    try store.setProperty(tx, 1, "legacy", "unchanged", 1);
    try std.testing.expectError(error.PropertyKeyInUse, store.registerKey(tx, .{
        .key = "legacy",
        .value_type = .text,
        .cardinality = .single,
        .inherited = true,
    }));
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var result = (try store.resolveRegisteredInheritance(view, 3, "number")).?;
    defer result.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.clear, result.status);
    try std.testing.expectEqual(@as(usize, 2), result.values.items.len);
    try std.testing.expectEqualStrings(result.values.items[0].value, result.values.items[1].value);
    try std.testing.expectEqualStrings("kg", (try store.getKeyDefinition(view, "mass")).?.unit.?);
    try std.testing.expectEqualStrings("unchanged", (try store.getProperty(view, 1, "legacy")).?.value);
    tx = try store.begin();
    try std.testing.expectError(error.KeyAlreadyRegistered, store.registerKey(tx, definitions[0]));
    try std.testing.expectError(error.PropertyKeyInUse, store.registerKey(tx, .{
        .key = "legacy",
        .value_type = .boolean,
        .cardinality = .multi,
        .inherited = false,
    }));
    try store.rollback(tx);
}

test "registered cardinality and inheritance flags govern reads and preserve provenance" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "parent", "", 1);
    _ = try store.putObject(tx, 2, "child", "", 1);
    _ = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
    try store.registerKey(tx, .{ .key = "traits", .value_type = .text, .cardinality = .multi, .inherited = true });
    try store.registerKey(tx, .{ .key = "local", .value_type = .text, .cardinality = .single, .inherited = false });
    const provenance = try store.registerProvenance(tx, "synthetic:inheritance", "");
    try store.setRegisteredProperty(tx, 1, "traits", "walks", 0.9, .{ .provenance = provenance });
    try store.setRegisteredProperty(tx, 1, "traits", "swims", 0.8, .{ .provenance = provenance });
    try store.setRegisteredProperty(tx, 2, "traits", "climbs", 0.7, .{ .provenance = provenance });
    try store.setRegisteredProperty(tx, 1, "local", "parent-only", 1, .{ .provenance = provenance });
    _ = try store.commit(tx);
    var pinned = try store.openView();
    defer store.closeView(&pinned) catch unreachable;
    var single_op = try store.openViewWithBudget(1);
    defer store.closeView(&single_op) catch unreachable;
    try std.testing.expect((try store.resolveRegisteredInheritance(single_op, 2, "local")) == null);
    try std.testing.expectEqual(@as(u32, 0), try store.remainingBudget(single_op));
    try std.testing.expectError(error.CardinalityMismatch, store.resolveInheritance(pinned, 2, "traits", .single));
    var multi = (try store.resolveRegisteredInheritance(pinned, 2, "traits")).?;
    defer multi.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.clear, multi.status);
    try std.testing.expectEqual(@as(usize, 3), multi.values.items.len);
    for (multi.values.items) |value| try std.testing.expectEqual(provenance, value.provenance.?);
    tx = try store.begin();
    try store.setRegisteredProperty(tx, 2, "local", "child-only", 0.2, .{ .provenance = provenance });
    _ = try store.commit(tx);
    try std.testing.expect((try store.resolveRegisteredInheritance(pinned, 2, "local")) == null);
    var latest = try store.openViewWithBudget(1);
    defer store.closeView(&latest) catch unreachable;
    var local = (try store.resolveRegisteredInheritance(latest, 2, "local")).?;
    defer local.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.clear, local.status);
    try std.testing.expectEqualStrings("child-only", local.values.items[0].value);
    try std.testing.expectEqual(@as(usize, 0), local.shadowed.items.len);
}

test "journal replays registered metadata and discards uncommitted metadata tails" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var provenance: ProvenanceId = 0;
    var tail_provenance: ProvenanceId = 0;
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var tx = try store.begin();
        _ = try store.putObject(tx, 1, "node", "", 1);
        try store.registerKey(tx, .{
            .key = "tone",
            .value_type = .enumeration,
            .cardinality = .single,
            .inherited = true,
            .allowed_values = &.{ "old", "new" },
        });
        provenance = try store.registerProvenance(tx, "synthetic:durable", "Source detail survives reopening");
        try store.setRegisteredProperty(tx, 1, "tone", "old", 0.9, .{ .provenance = provenance });
        _ = try store.commit(tx);
        var pinned = try store.openView();
        defer store.closeView(&pinned) catch unreachable;
        tx = try store.begin();
        try store.setRegisteredProperty(tx, 1, "tone", "new", 0.4, .{
            .provenance = provenance,
            .exception_reason = "Synthetic correction",
        });
        _ = try store.commit(tx);
        const old = (try store.getProperty(pinned, 1, "tone")).?;
        try std.testing.expectEqualStrings("old", old.value);
        try std.testing.expect(old.exception_reason == null);
        tx = try store.begin();
        try store.registerKey(tx, .{ .key = "rollback", .value_type = .text, .cardinality = .single, .inherited = true });
        _ = try store.registerProvenance(tx, "synthetic:rollback", "");
        try store.rollback(tx);

        var tail: std.ArrayListUnmanaged(u8) = .empty;
        defer tail.deinit(std.testing.allocator);
        const transaction = store.next_transaction;
        tail_provenance = store.next_provenance;
        try store.appendFrame(&tail, .{ .kind = .begin, .transaction = transaction });
        try store.appendFrame(&tail, .{ .kind = .key_definition, .transaction = transaction, .key_definition = .{
            .key = "tail",
            .value_type = .text,
            .cardinality = .single,
            .inherited = true,
        } });
        try store.appendFrame(&tail, .{ .kind = .provenance, .transaction = transaction, .provenance = .{
            .id = tail_provenance,
            .source = "synthetic:tail",
            .detail = "",
        } });
        try store.appendFrame(&tail, .{ .kind = .property, .transaction = transaction, .property = .{
            .source = 1,
            .key = "tail",
            .value = "discarded",
            .confidence = 1,
            .registered_key = true,
            .provenance = tail_provenance,
        } });
        try store.journal_file.?.writeAll(tail.items);
        try store.journal_file.?.sync();
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    try std.testing.expectEqual(@as(Epoch, 2), store.epoch);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var result = (try store.resolveRegisteredInheritance(view, 1, "tone")).?;
    defer result.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.exception, result.status);
    try std.testing.expectEqualStrings("new", result.values.items[0].value);
    try std.testing.expectEqualStrings("Synthetic correction", result.values.items[0].exception_reason.?);
    try std.testing.expectEqual(provenance, result.values.items[0].provenance.?);
    try std.testing.expectEqualStrings("Source detail survives reopening", (try store.getProvenance(view, provenance)).?.detail);
    const definition = (try store.getKeyDefinition(view, "tone")).?;
    try std.testing.expectEqualStrings("new", definition.allowed_values[1]);
    try std.testing.expect((try store.getKeyDefinition(view, "rollback")) == null);
    try std.testing.expect((try store.getKeyDefinition(view, "tail")) == null);
    try std.testing.expect((try store.getProvenance(view, tail_provenance)) == null);
    try std.testing.expect((try store.getProperty(view, 1, "tail")) == null);
    const tx = try store.begin();
    const next = try store.registerProvenance(tx, "synthetic:next", "");
    try std.testing.expect(next > provenance);
    try store.rollback(tx);
}

test "replay rejects invalid registered metadata without modifying the journal" {
    const Variant = enum {
        invalid_value,
        missing_reason,
        missing_provenance,
        unknown_key,
        missing_owner,
        legacy_bypass,
        duplicate_key,
        invalid_key,
        invalid_provenance,
        wrong_payload,
    };
    for (std.enums.values(Variant)) |variant| {
        var tmp = std.testing.tmpDir(.{});
        defer tmp.cleanup();
        {
            var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
            defer store.deinit();
            const tx = try store.begin();
            _ = try store.putObject(tx, 1, "node", "", 1);
            const definition: KeyDefinition = .{ .key = "flag", .value_type = .boolean, .cardinality = .single, .inherited = true };
            try store.registerKey(tx, definition);
            const provenance = try store.registerProvenance(tx, "synthetic:valid", "");
            _ = try store.commit(tx);
            var bytes: std.ArrayListUnmanaged(u8) = .empty;
            defer bytes.deinit(std.testing.allocator);
            const transaction = store.next_transaction;
            try store.appendFrame(&bytes, .{ .kind = .begin, .transaction = transaction });
            switch (variant) {
                .duplicate_key => try store.appendFrame(&bytes, .{
                    .kind = .key_definition,
                    .transaction = transaction,
                    .key_definition = definition,
                }),
                .invalid_key => try store.appendFrame(&bytes, .{ .kind = .key_definition, .transaction = transaction, .key_definition = .{
                    .key = "bad",
                    .value_type = .quantity,
                    .cardinality = .single,
                    .inherited = true,
                } }),
                .invalid_provenance => try store.appendFrame(&bytes, .{ .kind = .provenance, .transaction = transaction, .provenance = .{
                    .id = store.next_provenance,
                    .source = "",
                    .detail = "",
                } }),
                else => {
                    var property: Property = .{
                        .key = "flag",
                        .value = "true",
                        .confidence = 1,
                        .source = 1,
                        .registered_key = true,
                        .provenance = provenance,
                    };
                    switch (variant) {
                        .invalid_value => property.value = "yes",
                        .missing_reason => property.exception = true,
                        .missing_provenance => property.provenance = null,
                        .unknown_key => property.key = "unknown",
                        .missing_owner => property.source = 99,
                        .legacy_bypass => {
                            property.registered_key = false;
                            property.provenance = null;
                        },
                        else => {},
                    }
                    try store.appendFrame(&bytes, .{
                        .kind = .property,
                        .transaction = transaction,
                        .property = property,
                        .provenance = if (variant == .wrong_payload)
                            .{ .id = store.next_provenance, .source = "synthetic:extra", .detail = "" }
                        else
                            null,
                    });
                },
            }
            try store.appendFrame(&bytes, .{ .kind = .commit, .transaction = transaction, .epoch = 2 });
            try store.journal_file.?.writeAll(bytes.items);
            try store.journal_file.?.sync();
        }
        const before = try tmp.dir.readFileAlloc(std.testing.allocator, "journal", max_journal_frame);
        defer std.testing.allocator.free(before);
        try std.testing.expectError(error.InvalidJournal, KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal"));
        const after = try tmp.dir.readFileAlloc(std.testing.allocator, "journal", max_journal_frame);
        defer std.testing.allocator.free(after);
        try std.testing.expectEqualSlices(u8, before, after);
    }
}

test "metadata commit allocation failures leave no published records or journal frames" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var provenance: ProvenanceId = 0;
    {
        var failing = std.testing.FailingAllocator.init(std.testing.allocator, .{});
        var store = try KernelStore.openDurable(failing.allocator(), tmp.dir, "journal");
        defer store.deinit();
        const tx = try store.begin();
        try store.registerKey(tx, .{ .key = "tag", .value_type = .text, .cardinality = .single, .inherited = true });
        provenance = try store.registerProvenance(tx, "synthetic:oom", "");
        _ = try store.putObjectWithProvenance(tx, 1, "parent", "", 1, provenance);
        _ = try store.putObjectWithProvenance(tx, 2, "child", "", 1, provenance);
        _ = try store.linkWithProvenance(tx, 2, 1, REL_IS_A, 1, 1, provenance);
        try store.setRegisteredProperty(tx, 1, "tag", "saved", 1, .{ .provenance = provenance });
        var view = try store.openView();
        defer store.closeView(&view) catch unreachable;
        var failures: usize = 0;
        while (true) : (failures += 1) {
            if (failures > 1000) return error.TestUnexpectedResult;
            failing.fail_index = failing.alloc_index + failures;
            _ = store.commit(tx) catch |err| {
                try std.testing.expectEqual(error.OutOfMemory, err);
                try std.testing.expectEqual(@as(Epoch, 0), store.epoch);
                try std.testing.expectEqual(@as(u64, 0), try store.journal_file.?.getEndPos());
                try std.testing.expect((try store.getKeyDefinition(view, "tag")) == null);
                try std.testing.expect((try store.getProvenance(view, provenance)) == null);
                try std.testing.expect((try store.getProperty(view, 1, "tag")) == null);
                try std.testing.expectError(error.ObjectNotFound, store.getObject(view, 1));
                var edges = try store.neighbors(view, 2, null);
                defer edges.deinit(failing.allocator());
                try std.testing.expectEqual(@as(usize, 0), edges.items.len);
                continue;
            };
            break;
        }
        failing.fail_index = std.math.maxInt(usize);
        try std.testing.expect(failures > 3);
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expectEqualStrings("saved", (try store.getProperty(view, 1, "tag")).?.value);
    try std.testing.expectEqualStrings("synthetic:oom", (try store.getProvenance(view, provenance)).?.source);
    try std.testing.expect((try store.getKeyDefinition(view, "tag")) != null);
    try std.testing.expectEqual(provenance, (try store.getObject(view, 1)).provenance.?);
    var edges = try store.neighbors(view, 2, null);
    defer edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), edges.items.len);
    try std.testing.expectEqual(provenance, edges.items[0].provenance.?);
}

test "legacy journal objects and properties retain missing metadata without fabricated provenance" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        const tx = try store.begin();
        _ = try store.putObject(tx, 1, "node", "", 1);
        _ = try store.commit(tx);
        var bytes: std.ArrayListUnmanaged(u8) = .empty;
        defer bytes.deinit(std.testing.allocator);
        try store.appendFrame(&bytes, .{ .kind = .begin, .transaction = 2 });
        const payloads = [_][]const u8{
            \\{"kind":"object","transaction":2,"object":{"id":2,"name":"legacy-object","description":"","confidence":1,"creation_epoch":0}}
            ,
            \\{"kind":"property","transaction":2,"property":{"key":"legacy","value":"saved","confidence":0.8,"source":1,"creation_epoch":0,"exception":true}}
            ,
        };
        for (payloads) |payload| {
            var header: [16]u8 = undefined;
            @memcpy(header[0..4], "SMJ1");
            std.mem.writeInt(u32, header[4..8], @intCast(payload.len), .little);
            std.mem.writeInt(u32, header[8..12], std.hash.Crc32.hash(payload), .little);
            std.mem.writeInt(u32, header[12..16], std.hash.Crc32.hash(header[0..12]), .little);
            try bytes.appendSlice(std.testing.allocator, &header);
            try bytes.appendSlice(std.testing.allocator, payload);
        }
        try store.appendFrame(&bytes, .{ .kind = .commit, .transaction = 2, .epoch = 2 });
        try store.journal_file.?.writeAll(bytes.items);
        try store.journal_file.?.sync();
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expect((try store.getObject(view, 2)).provenance == null);
    try std.testing.expectEqual(@as(usize, 0), (try store.getObject(view, 2)).labels.len);
    const property = (try store.getProperty(view, 1, "legacy")).?;
    try std.testing.expect(!property.registered_key);
    try std.testing.expect(property.provenance == null);
    try std.testing.expect(property.exception_reason == null);
    var inherited = (try store.resolveInheritance(view, 1, "legacy", .single)).?;
    defer inherited.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.exception, inherited.status);
    try std.testing.expect(inherited.values.items[0].provenance == null);
}

test "object and relationship provenance is epoch pinned and cannot be silently removed" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var empty = try store.openView();
    defer store.closeView(&empty) catch unreachable;
    var tx = try store.begin();
    const original = try store.registerProvenance(tx, "synthetic:original", "Initial object and relationship evidence");
    _ = try store.putObjectWithProvenance(tx, 1, "parent", "", 1, original);
    _ = try store.putObjectWithProvenance(tx, 2, "child", "", 1, original);
    const edge = try store.linkWithProvenance(tx, 2, 1, REL_IS_A, 1, 0.9, original);
    try std.testing.expectError(error.ObjectNotFound, store.getObject(empty, 2));
    try std.testing.expect((try store.getProvenance(empty, original)) == null);
    _ = try store.commit(tx);
    try std.testing.expectError(error.ObjectNotFound, store.getObject(empty, 2));
    var pinned = try store.openView();
    defer store.closeView(&pinned) catch unreachable;
    var incoming = try store.neighborsDirected(pinned, 1, null, .incoming);
    defer incoming.deinit(std.testing.allocator);
    try std.testing.expectEqual(original, incoming.items[0].provenance.?);

    tx = try store.begin();
    const correction = try store.registerProvenance(tx, "synthetic:correction", "A newer assertion");
    _ = try store.putObjectWithProvenance(tx, 2, "renamed", "", 0.8, correction);
    try std.testing.expectError(error.MissingProvenance, store.putObject(tx, 2, "strip-staged", "", 1));
    _ = try store.commit(tx);
    try std.testing.expectEqualStrings("child", (try store.getObject(pinned, 2)).name);
    try std.testing.expectEqual(original, (try store.getObject(pinned, 2)).provenance.?);
    try std.testing.expect((try store.getProvenance(pinned, correction)) == null);
    var fresh = try store.openView();
    defer store.closeView(&fresh) catch unreachable;
    const updated = try store.getObject(fresh, 2);
    try std.testing.expectEqualStrings("renamed", updated.name);
    try std.testing.expectEqual(correction, updated.provenance.?);
    try std.testing.expectEqualStrings("synthetic:correction", (try store.getProvenance(fresh, updated.provenance.?)).?.source);

    tx = try store.begin();
    try std.testing.expectError(error.MissingProvenance, store.putObject(tx, 2, "strip-committed", "", 1));
    try std.testing.expectError(error.MissingProvenance, store.unlink(tx, edge));
    try store.unlinkWithProvenance(tx, edge, correction);
    try std.testing.expectEqual(correction, store.pending_edges.items[0].provenance.?);
    try store.rollback(tx);
    var retained = try store.neighbors(fresh, 2, null);
    defer retained.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), retained.items.len);
    try std.testing.expectEqual(original, retained.items[0].provenance.?);
}

test "provenance mutations validate evidence endpoints and roll back as a unit" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    try std.testing.expectError(error.ProvenanceNotFound, store.putObjectWithProvenance(tx, 1, "unknown", "", 1, 99));
    const provenance = try store.registerProvenance(tx, "synthetic:rollback", "");
    _ = try store.putObjectWithProvenance(tx, 1, "parent", "", 1, provenance);
    _ = try store.putObjectWithProvenance(tx, 2, "child", "", 1, provenance);
    try std.testing.expectError(error.ObjectNotFound, store.linkWithProvenance(tx, 99, 1, REL_IS_A, 1, 1, provenance));
    try std.testing.expectError(error.ObjectNotFound, store.linkWithProvenance(tx, 2, 99, REL_IS_A, 1, 1, provenance));
    try std.testing.expectError(error.ProvenanceNotFound, store.linkWithProvenance(tx, 2, 1, REL_IS_A, 1, 1, 0));
    try std.testing.expectError(error.InvalidConfidence, store.linkWithProvenance(tx, 2, 1, REL_IS_A, 2, 1, provenance));
    const edge = try store.linkWithProvenance(tx, 2, 1, REL_IS_A, 1, 1, provenance);
    try std.testing.expectError(error.IsACycle, store.linkWithProvenance(tx, 1, 2, REL_IS_A, 1, 1, provenance));
    try std.testing.expectError(error.IsACycle, store.linkWithProvenance(tx, 1, 1, REL_IS_A, 1, 1, provenance));
    try std.testing.expectError(error.ProvenanceNotFound, store.unlinkWithProvenance(tx, edge, 99));
    try std.testing.expectError(error.EdgeNotFound, store.unlinkWithProvenance(tx, 99, provenance));
    try store.unlinkWithProvenance(tx, edge, provenance);
    try std.testing.expectError(error.EdgeAlreadyUnlinked, store.unlinkWithProvenance(tx, edge, provenance));
    try store.rollback(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expectError(error.ObjectNotFound, store.getObject(view, 1));
    try std.testing.expect((try store.getProvenance(view, provenance)) == null);
    var edges = try store.neighbors(view, 2, null);
    defer edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), edges.items.len);
    try std.testing.expectError(error.InactiveTransaction, store.putObjectWithProvenance(tx, 1, "stale", "", 1, provenance));
}

test "only the newest unused provenance record can be discarded and replay keeps identifiers dense" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var older: ProvenanceId = 0;
    var newest: ProvenanceId = 0;
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        const tx = try store.begin();
        const used = try store.registerProvenance(tx, "synthetic:used", "");
        _ = try store.putObjectWithProvenance(tx, 1, "kept", "", 1, used);
        try std.testing.expectError(error.ProvenanceInUse, store.discardProvenance(tx, used));
        older = try store.registerProvenance(tx, "synthetic:older", "");
        newest = try store.registerProvenance(tx, "synthetic:newest", "");
        try std.testing.expectError(error.ProvenanceNotDiscardable, store.discardProvenance(tx, older));
        try store.discardProvenance(tx, newest);
        try std.testing.expectEqual(newest, store.next_provenance);
        try std.testing.expectError(error.ProvenanceNotDiscardable, store.discardProvenance(tx, newest));
        try store.discardProvenance(tx, older);
        const reused = try store.registerProvenance(tx, "synthetic:reused", "");
        try std.testing.expectEqual(older, reused);
        _ = try store.putObjectWithProvenance(tx, 2, "second", "", 1, reused);
        _ = try store.commit(tx);
        try std.testing.expectError(error.InactiveTransaction, store.discardProvenance(tx, reused));
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expectEqualStrings("synthetic:reused", (try store.getProvenance(view, older)).?.source);
    try std.testing.expect((try store.getProvenance(view, newest)) == null);
    try std.testing.expectEqual(older + 1, store.next_provenance);
}

test "compaction and replay preserve object link and removal provenance" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var original: ProvenanceId = 0;
    var correction: ProvenanceId = 0;
    var kept: EdgeId = 0;
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var tx = try store.begin();
        original = try store.registerProvenance(tx, "synthetic:taxonomy", "Original assertions");
        for (1..4) |id| _ = try store.putObjectWithProvenance(tx, @intCast(id), "node", "", 1, original);
        const removed = try store.linkWithProvenance(tx, 2, 1, REL_IS_A, 1, 1, original);
        kept = try store.linkWithProvenance(tx, 3, 1, REL_IS_A, 1, 1, original);
        _ = try store.commit(tx);
        var pinned = try store.openView();
        defer store.closeView(&pinned) catch unreachable;
        _ = (try store.compactStep(compact_all)).?;
        tx = try store.begin();
        correction = try store.registerProvenance(tx, "synthetic:withdrawal", "Withdrawal and corrected object description");
        _ = try store.putObjectWithProvenance(tx, 2, "corrected", "", 0.8, correction);
        try store.unlinkWithProvenance(tx, removed, correction);
        _ = try store.commit(tx);
        const delta = latestVersion(&store.outgoing_index, 2).?.delta.items;
        try std.testing.expectEqual(@as(usize, 1), delta.len);
        try std.testing.expect(delta[0].tombstone);
        try std.testing.expectEqual(correction, delta[0].provenance.?);
        _ = (try store.compactStep(compact_all)).?;
        try std.testing.expectEqual(@as(Epoch, 4), store.epoch);
        var old_edges = try store.neighbors(pinned, 2, null);
        defer old_edges.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 1), old_edges.items.len);
        try std.testing.expectEqual(original, old_edges.items[0].provenance.?);
        try std.testing.expectEqual(original, (try store.getObject(pinned, 2)).provenance.?);
        try std.testing.expect((try store.getProvenance(pinned, correction)) == null);
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    try std.testing.expectEqual(@as(Epoch, 4), store.epoch);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    const object = try store.getObject(view, 2);
    try std.testing.expectEqualStrings("corrected", object.name);
    try std.testing.expectEqual(correction, object.provenance.?);
    try std.testing.expectEqualStrings("synthetic:withdrawal", (try store.getProvenance(view, correction)).?.source);
    var outgoing = try store.neighbors(view, 3, REL_IS_A);
    defer outgoing.deinit(std.testing.allocator);
    var incoming = try store.neighborsDirected(view, 1, REL_IS_A, .incoming);
    defer incoming.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), outgoing.items.len);
    try std.testing.expectEqual(@as(usize, 1), incoming.items.len);
    try std.testing.expectEqual(kept, incoming.items[0].id);
    try std.testing.expectEqual(original, incoming.items[0].provenance.?);
    try std.testing.expectEqual(original, outgoing.items[0].provenance.?);
    var removed = try store.neighbors(view, 2, null);
    defer removed.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), removed.items.len);
}

test "replay rejects unknown or downgraded entity provenance without modifying the journal" {
    const Variant = enum {
        valid,
        unknown_object_source,
        zero_object_source,
        object_downgrade,
        invalid_object_confidence,
        unknown_edge_source,
        missing_endpoint,
        invalid_edge_confidence,
        unknown_unlink_source,
        unlink_downgrade,
    };
    for (std.enums.values(Variant)) |variant| {
        var tmp = std.testing.tmpDir(.{});
        defer tmp.cleanup();
        {
            var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
            defer store.deinit();
            const tx = try store.begin();
            const provenance = try store.registerProvenance(tx, "synthetic:valid", "");
            _ = try store.putObjectWithProvenance(tx, 1, "parent", "", 1, provenance);
            _ = try store.putObjectWithProvenance(tx, 2, "child", "", 1, provenance);
            const edge = try store.linkWithProvenance(tx, 2, 1, REL_IS_A, 1, 1, provenance);
            _ = try store.commit(tx);
            var bytes: std.ArrayListUnmanaged(u8) = .empty;
            defer bytes.deinit(std.testing.allocator);
            const transaction = store.next_transaction;
            try store.appendFrame(&bytes, .{ .kind = .begin, .transaction = transaction });
            switch (variant) {
                .valid, .unknown_object_source, .zero_object_source, .object_downgrade, .invalid_object_confidence => {
                    var record: ObjectCore = .{
                        .id = 2,
                        .name = "next",
                        .description = "",
                        .confidence = 1,
                        .creation_epoch = 0,
                        .provenance = provenance,
                    };
                    switch (variant) {
                        .unknown_object_source => record.provenance = 99,
                        .zero_object_source => record.provenance = 0,
                        .object_downgrade => record.provenance = null,
                        .invalid_object_confidence => record.confidence = 2,
                        else => {},
                    }
                    try store.appendFrame(&bytes, .{ .kind = .object, .transaction = transaction, .object = record });
                },
                else => {
                    var record: EdgeRecord = .{
                        .id = store.next_edge,
                        .source = 2,
                        .target = 1,
                        .relation = REL_IS_A,
                        .strength = 1,
                        .confidence = 1,
                        .creation_epoch = 0,
                        .provenance = provenance,
                    };
                    switch (variant) {
                        .unknown_edge_source => record.provenance = 99,
                        .missing_endpoint => record.target = 99,
                        .invalid_edge_confidence => record.confidence = -1,
                        .unknown_unlink_source, .unlink_downgrade => {
                            record.tombstone = true;
                            record.target_edge_id = edge;
                            record.provenance = if (variant == .unknown_unlink_source) 99 else null;
                        },
                        else => unreachable,
                    }
                    try store.appendFrame(&bytes, .{ .kind = .edge, .transaction = transaction, .edge = record });
                },
            }
            try store.appendFrame(&bytes, .{ .kind = .commit, .transaction = transaction, .epoch = 2 });
            try store.journal_file.?.writeAll(bytes.items);
            try store.journal_file.?.sync();
        }
        const before = try tmp.dir.readFileAlloc(std.testing.allocator, "journal", max_journal_frame);
        defer std.testing.allocator.free(before);
        if (variant == .valid) {
            var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
            defer store.deinit();
            var view = try store.openView();
            defer store.closeView(&view) catch unreachable;
            try std.testing.expectEqualStrings("next", (try store.getObject(view, 2)).name);
            try std.testing.expect((try store.getObject(view, 2)).provenance != null);
        } else {
            try std.testing.expectError(error.InvalidJournal, KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal"));
        }
        const after = try tmp.dir.readFileAlloc(std.testing.allocator, "journal", max_journal_frame);
        defer std.testing.allocator.free(after);
        try std.testing.expectEqualSlices(u8, before, after);
    }
}

test "incomplete entity provenance transactions are discarded during recovery" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var abandoned: ProvenanceId = 0;
    var committed_length: u64 = 0;
    var kept: EdgeId = 0;
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var tx = try store.begin();
        const provenance = try store.registerProvenance(tx, "synthetic:committed", "");
        _ = try store.putObjectWithProvenance(tx, 1, "parent", "", 1, provenance);
        _ = try store.putObjectWithProvenance(tx, 2, "child", "", 1, provenance);
        kept = try store.linkWithProvenance(tx, 2, 1, REL_IS_A, 1, 1, provenance);
        _ = try store.commit(tx);
        committed_length = try store.journal_file.?.getEndPos();
        tx = try store.begin();
        abandoned = try store.registerProvenance(tx, "synthetic:abandoned", "");
        _ = try store.putObjectWithProvenance(tx, 3, "ghost", "", 1, abandoned);
        _ = try store.linkWithProvenance(tx, 3, 1, REL_IS_A, 1, 1, abandoned);
        try store.unlinkWithProvenance(tx, kept, abandoned);
        var tail: std.ArrayListUnmanaged(u8) = .empty;
        defer tail.deinit(std.testing.allocator);
        try store.appendFrame(&tail, .{ .kind = .begin, .transaction = tx.id });
        for (store.pending_provenance.items) |record|
            try store.appendFrame(&tail, .{ .kind = .provenance, .transaction = tx.id, .provenance = record });
        for (store.pending_objects.items) |record|
            try store.appendFrame(&tail, .{ .kind = .object, .transaction = tx.id, .object = record });
        for (store.pending_edges.items) |record|
            try store.appendFrame(&tail, .{ .kind = .edge, .transaction = tx.id, .edge = record });
        try store.journal_file.?.writeAll(tail.items);
        try store.journal_file.?.sync();
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    try std.testing.expectEqual(@as(Epoch, 1), store.epoch);
    try std.testing.expectEqual(committed_length, try store.journal_file.?.getEndPos());
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expect((try store.getProvenance(view, abandoned)) == null);
    try std.testing.expectError(error.ObjectNotFound, store.getObject(view, 3));
    var edges = try store.neighbors(view, 2, null);
    defer edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), edges.items.len);
    try std.testing.expectEqual(kept, edges.items[0].id);
    try std.testing.expectEqualStrings("synthetic:committed", (try store.getProvenance(view, edges.items[0].provenance.?)).?.source);
}

fn edgeMergedFrom(edges: []const EdgeRecord, previous: ?EdgeId) ?EdgeRecord {
    for (edges) |edge| {
        if (edge.merged_from == previous) return edge;
    }
    return null;
}

test "merge redirects reads names edges and inheritance through the survivor" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "animal", "", 1);
    _ = try store.putObject(tx, 2, "cat", "", 1);
    _ = try store.putObject(tx, 3, "feline", "", 1);
    _ = try store.putObject(tx, 4, "tabby", "", 1);
    const kept = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
    const moved_out = try store.link(tx, 3, 1, REL_IS_A, 1, 0.8);
    const moved_in = try store.link(tx, 4, 3, REL_IS_A, 1, 0.9);
    _ = try store.link(tx, 3, 2, REL_SIMILAR_TO, 1, 1);
    try store.setProperty(tx, 1, "covering", "fur", 0.9);
    try store.setProperty(tx, 3, "sound", "meow", 0.9);
    _ = try store.commit(tx);
    var pinned = try store.openView();
    defer store.closeView(&pinned) catch unreachable;

    tx = try store.begin();
    try std.testing.expectEqualDeep(MergeReport{
        .survivor = 2,
        .tombstoned_edges = 3,
        .relinked_edges = 2,
        .dropped_self_edges = 1,
        .copied_properties = 1,
    }, try store.mergeObject(tx, 3, 2));
    try std.testing.expectEqualStrings("feline", (try store.getObject(pinned, 3)).name);
    _ = try store.commit(tx);

    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    const redirected = try store.getObject(view, 3);
    try std.testing.expectEqual(@as(ObjectId, 2), redirected.id);
    try std.testing.expectEqualStrings("cat", redirected.name);
    try std.testing.expectEqual(@as(ObjectId, 3), (try store.getObject(pinned, 3)).id);
    var aliases = try store.lookupByName(view, "feline");
    defer aliases.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), aliases.items.len);
    try std.testing.expectEqual(@as(ObjectId, 2), aliases.items[0].id);

    var outgoing = try store.neighbors(view, 3, null);
    defer outgoing.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), outgoing.items.len);
    try std.testing.expectEqual(kept, edgeMergedFrom(outgoing.items, null).?.id);
    const relinked = edgeMergedFrom(outgoing.items, moved_out).?;
    try std.testing.expectEqual(@as(ObjectId, 2), relinked.source);
    try std.testing.expectEqual(@as(ObjectId, 1), relinked.target);
    try std.testing.expectEqual(@as(f32, 0.8), relinked.confidence);
    var incoming = try store.neighborsDirected(view, 2, null, .incoming);
    defer incoming.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), incoming.items.len);
    try std.testing.expectEqual(@as(ObjectId, 4), incoming.items[0].source);
    try std.testing.expectEqual(moved_in, incoming.items[0].merged_from.?);
    var old_edges = try store.neighbors(pinned, 3, null);
    defer old_edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), old_edges.items.len);

    var sound = (try store.resolveInheritance(view, 4, "sound", .single)).?;
    defer sound.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.clear, sound.status);
    try std.testing.expectEqual(@as(usize, 1), sound.values.items.len);
    try std.testing.expectEqual(@as(ObjectId, 2), sound.values.items[0].source);
    try std.testing.expectEqual(@as(u32, 1), sound.values.items[0].distance);
    try std.testing.expectEqual(@as(ObjectId, 3), sound.values.items[0].merged_from.?);
    var old_sound = (try store.resolveInheritance(pinned, 4, "sound", .single)).?;
    defer old_sound.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(ObjectId, 3), old_sound.values.items[0].source);
    try std.testing.expect(old_sound.values.items[0].merged_from == null);
    var covering = (try store.resolveInheritance(view, 3, "covering", .single)).?;
    defer covering.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(ObjectId, 1), covering.values.items[0].source);
    try std.testing.expectEqual(@as(u32, 1), covering.values.items[0].distance);

    var same = try store.compareInherited(view, 3, 2);
    defer same.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(ObjectId, 2), same.left);
    try std.testing.expectEqual(@as(ObjectId, 2), same.right);
    try std.testing.expectEqual(@as(usize, 2), same.entries.items.len);
    for (same.entries.items) |entry| try std.testing.expectEqual(ComparisonCategory.shared, entry.category);

    const ids = [_]ObjectId{ 3, 4, 2, 1 };
    const pinned_before = try graphSnapshot(&store, pinned, &ids);
    defer std.testing.allocator.free(pinned_before);
    const fresh_before = try graphSnapshot(&store, view, &ids);
    defer std.testing.allocator.free(fresh_before);
    try std.testing.expect(!std.mem.eql(u8, pinned_before, fresh_before));
    _ = (try store.compactStep(compact_all)).?;
    const pinned_after = try graphSnapshot(&store, pinned, &ids);
    defer std.testing.allocator.free(pinned_after);
    const fresh_after = try graphSnapshot(&store, view, &ids);
    defer std.testing.allocator.free(fresh_after);
    try std.testing.expectEqualStrings(pinned_before, pinned_after);
    try std.testing.expectEqualStrings(fresh_before, fresh_after);
    var compacted = try store.neighborsDirected(view, 2, null, .incoming);
    defer compacted.deinit(std.testing.allocator);
    try std.testing.expectEqual(moved_in, compacted.items[0].merged_from.?);
}

test "merge validation rejects invalid redirects and leaves staged state unchanged" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    const provenance = try store.registerProvenance(tx, "synthetic:merge", "");
    _ = try store.putObject(tx, 1, "animal", "", 1);
    _ = try store.putObject(tx, 2, "mammal", "", 1);
    _ = try store.putObject(tx, 3, "cat", "", 1);
    _ = try store.putObjectWithOptions(tx, 4, "dragon", "", 1, .{ .world_id = 7, .fictional = true });
    _ = try store.putObjectWithOptions(tx, 5, "retired", "", 1, .{ .status = .deprecated });
    _ = try store.putObjectWithProvenance(tx, 6, "sourced", "", 1, provenance);
    _ = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 2, REL_IS_A, 1, 1);
    _ = try store.commit(tx);

    tx = try store.begin();
    try store.setProperty(tx, 3, "sound", "meow", 1);
    const objects = store.pending_objects.items.len;
    const edges = store.pending_edges.items.len;
    const properties = store.pending_properties.items.len;
    const next_edge = store.next_edge;
    try std.testing.expectError(error.InvalidMergeRedirect, store.mergeObject(tx, 1, 1));
    try std.testing.expectError(error.ObjectNotFound, store.mergeObject(tx, 99, 1));
    try std.testing.expectError(error.ObjectNotFound, store.mergeObject(tx, 1, 99));
    try std.testing.expectError(error.WorldMismatch, store.mergeObject(tx, 4, 1));
    try std.testing.expectError(error.InvalidMergeRedirect, store.mergeObject(tx, 1, 5));
    try std.testing.expectError(error.MissingProvenance, store.mergeObject(tx, 6, 1));
    // Merging animal into cat would relink "mammal is-a animal" as "mammal is-a cat".
    try std.testing.expectError(error.IsACycle, store.mergeObject(tx, 1, 3));
    try std.testing.expectEqual(objects, store.pending_objects.items.len);
    try std.testing.expectEqual(edges, store.pending_edges.items.len);
    try std.testing.expectEqual(properties, store.pending_properties.items.len);
    try std.testing.expectEqual(next_edge, store.next_edge);

    try std.testing.expectEqualDeep(MergeReport{
        .survivor = 2,
        .tombstoned_edges = 1,
        .dropped_self_edges = 1,
        .copied_properties = 1,
    }, try store.mergeObject(tx, 3, 2));
    try std.testing.expectError(error.ObjectMerged, store.mergeObject(tx, 3, 1));
    try std.testing.expectError(error.InvalidMergeRedirect, store.mergeObject(tx, 1, 3));
    try std.testing.expectError(error.ObjectMerged, store.putObject(tx, 3, "cat", "", 1));
    try std.testing.expectError(error.ObjectMerged, store.link(tx, 3, 1, REL_PART_OF, 1, 1));
    try std.testing.expectError(error.ObjectMerged, store.link(tx, 1, 3, REL_PART_OF, 1, 1));
    try std.testing.expectError(error.ObjectMerged, store.setProperty(tx, 3, "sound", "purr", 1));
    try std.testing.expectError(error.RedirectRequired, store.putObjectWithOptions(tx, 7, "direct", "", 1, .{ .status = .merged }));
    _ = try store.commit(tx);

    tx = try store.begin();
    try std.testing.expectError(error.ObjectMerged, store.putObject(tx, 3, "cat", "", 1));
    try std.testing.expectError(error.ObjectMerged, store.link(tx, 1, 3, REL_PART_OF, 1, 1));
    try std.testing.expectError(error.ObjectMerged, store.setProperty(tx, 3, "sound", "purr", 1));
    try std.testing.expectError(error.ObjectMerged, store.mergeObject(tx, 3, 1));
    _ = try store.mergeObjectWithProvenance(tx, 6, 1, provenance);
    try store.rollback(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expectEqual(@as(ObjectId, 6), (try store.getObject(view, 6)).id);
    const sound = (try store.getProperty(view, 3, "sound")).?;
    try std.testing.expectEqual(@as(ObjectId, 2), sound.source);
    try std.testing.expectEqual(@as(ObjectId, 3), sound.merged_from.?);
}

test "merged values stay contested until a later direct write supersedes them" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    try store.registerKey(tx, .{ .key = "traits", .value_type = .text, .cardinality = .multi, .inherited = true });
    const provenance = try store.registerProvenance(tx, "synthetic:merge-values", "");
    _ = try store.putObject(tx, 1, "cat", "", 1);
    _ = try store.putObject(tx, 2, "feline", "", 1);
    _ = try store.putObject(tx, 3, "tabby", "", 1);
    _ = try store.link(tx, 3, 1, REL_IS_A, 1, 1);
    try store.setProperty(tx, 1, "sound", "meow", 0.9);
    try store.setProperty(tx, 2, "sound", "purr", 0.8);
    try store.setProperty(tx, 1, "diet", "meat", 0.9);
    try store.setProperty(tx, 2, "diet", "meat", 0.7);
    try store.setRegisteredProperty(tx, 1, "traits", "agile", 0.9, .{ .provenance = provenance });
    try store.setRegisteredProperty(tx, 2, "traits", "nocturnal", 0.8, .{ .provenance = provenance });
    _ = try store.commit(tx);
    tx = try store.begin();
    _ = try store.mergeObject(tx, 2, 1);
    _ = try store.commit(tx);
    var merged = try store.openView();
    defer store.closeView(&merged) catch unreachable;

    var sound = (try store.resolveInheritance(merged, 3, "sound", .single)).?;
    defer sound.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.contested, sound.status);
    try std.testing.expectEqual(@as(usize, 2), sound.values.items.len);
    try std.testing.expectEqualStrings("meow", sound.values.items[0].value);
    try std.testing.expect(sound.values.items[0].merged_from == null);
    try std.testing.expectEqualStrings("purr", sound.values.items[1].value);
    try std.testing.expectEqual(@as(ObjectId, 1), sound.values.items[1].source);
    try std.testing.expectEqual(@as(ObjectId, 2), sound.values.items[1].merged_from.?);
    try std.testing.expectEqual(@as(u32, 1), sound.values.items[1].distance);
    var diet = (try store.resolveInheritance(merged, 3, "diet", .single)).?;
    defer diet.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.clear, diet.status);
    try std.testing.expectEqual(@as(usize, 2), diet.values.items.len);
    var traits = (try store.resolveRegisteredInheritance(merged, 3, "traits")).?;
    defer traits.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.clear, traits.status);
    try std.testing.expectEqual(@as(usize, 2), traits.values.items.len);
    try std.testing.expectEqualStrings("nocturnal", traits.values.items[1].value);
    try std.testing.expectEqual(@as(ObjectId, 2), traits.values.items[1].merged_from.?);
    try std.testing.expectEqual(provenance, traits.values.items[1].provenance.?);

    tx = try store.begin();
    try store.setProperty(tx, 1, "sound", "meow", 0.95);
    _ = try store.commit(tx);
    var settled = try store.openView();
    defer store.closeView(&settled) catch unreachable;
    var resolved = (try store.resolveInheritance(settled, 3, "sound", .single)).?;
    defer resolved.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.clear, resolved.status);
    try std.testing.expectEqual(@as(usize, 1), resolved.values.items.len);
    try std.testing.expectEqual(@as(f32, 0.95), resolved.values.items[0].confidence);
    var still_pinned = (try store.resolveInheritance(merged, 3, "sound", .single)).?;
    defer still_pinned.deinit(std.testing.allocator);
    try std.testing.expectEqual(InheritanceStatus.contested, still_pinned.status);
}

test "merge supersession follows write order and chained redirects" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    const names = [_][]const u8{ "dog", "hound", "cat", "kitty", "lion", "big-cat", "felid", "puma", "cougar", "catamount" };
    for (names, 1..) |name, id| _ = try store.putObject(tx, @intCast(id), name, "", 1);
    try store.setProperty(tx, 1, "sound", "bark", 0.9);
    try store.setProperty(tx, 2, "sound", "howl", 0.9);
    try store.setProperty(tx, 3, "sound", "meow", 0.9);
    try store.setProperty(tx, 4, "sound", "mew", 0.9);
    try store.setProperty(tx, 5, "sound", "roar", 0.9);
    try store.setProperty(tx, 6, "sound", "growl", 0.9);
    try store.setProperty(tx, 8, "sound", "hiss", 0.9);
    try store.setProperty(tx, 9, "sound", "scream", 0.9);
    _ = try store.commit(tx);

    tx = try store.begin();
    _ = try store.mergeObject(tx, 2, 1);
    try store.setProperty(tx, 1, "sound", "woof", 0.9);
    try store.setProperty(tx, 3, "sound", "purr", 0.9);
    _ = try store.mergeObject(tx, 4, 3);
    _ = try store.mergeObject(tx, 5, 6);
    _ = try store.mergeObject(tx, 8, 9);
    _ = try store.commit(tx);
    tx = try store.begin();
    try store.setProperty(tx, 6, "sound", "rumble", 0.9);
    _ = try store.commit(tx);
    tx = try store.begin();
    _ = try store.mergeObject(tx, 6, 7);
    _ = try store.mergeObject(tx, 9, 10);
    _ = try store.commit(tx);

    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    const cases = [_]struct { ObjectId, InheritanceStatus, []const []const u8 }{
        .{ 1, .clear, &.{"woof"} },
        .{ 3, .contested, &.{ "mew", "purr" } },
        .{ 5, .clear, &.{"rumble"} },
        .{ 8, .contested, &.{ "hiss", "scream" } },
    };
    for (cases) |case| {
        var result = (try store.resolveInheritance(view, case[0], "sound", .single)).?;
        defer result.deinit(std.testing.allocator);
        try std.testing.expectEqual(case[1], result.status);
        try std.testing.expectEqual(case[2].len, result.values.items.len);
        for (case[2]) |expected| {
            var found = false;
            for (result.values.items) |value| found = found or std.mem.eql(u8, value.value, expected);
            try std.testing.expect(found);
        }
    }
    try std.testing.expectEqual(@as(ObjectId, 7), (try store.getObject(view, 5)).id);
    var aliases = try store.lookupByName(view, "lion");
    defer aliases.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(ObjectId, 7), aliases.items[0].id);
}

test "merges replay after reopening and invalid merge journals are rejected" {
    {
        var tmp = std.testing.tmpDir(.{});
        defer tmp.cleanup();
        var relinked: EdgeId = 0;
        {
            var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
            defer store.deinit();
            var tx = try store.begin();
            const provenance = try store.registerProvenance(tx, "synthetic:durable-merge", "");
            _ = try store.putObjectWithProvenance(tx, 1, "animal", "", 1, provenance);
            _ = try store.putObjectWithProvenance(tx, 2, "cat", "", 1, provenance);
            _ = try store.putObjectWithProvenance(tx, 3, "feline", "", 1, provenance);
            _ = try store.linkWithProvenance(tx, 3, 1, REL_IS_A, 1, 1, provenance);
            try store.setProperty(tx, 3, "sound", "meow", 1);
            _ = try store.commit(tx);
            tx = try store.begin();
            relinked = store.next_edge + 1;
            _ = try store.mergeObjectWithProvenance(tx, 3, 2, provenance);
            _ = try store.commit(tx);
        }
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        try std.testing.expectEqual(@as(Epoch, 2), store.epoch);
        var view = try store.openView();
        defer store.closeView(&view) catch unreachable;
        try std.testing.expectEqual(@as(ObjectId, 2), (try store.getObject(view, 3)).id);
        var edges = try store.neighbors(view, 3, null);
        defer edges.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 1), edges.items.len);
        try std.testing.expectEqual(relinked, edges.items[0].id);
        try std.testing.expect(edges.items[0].merged_from != null);
        try std.testing.expectEqual(@as(ObjectId, 3), (try store.getProperty(view, 2, "sound")).?.merged_from.?);
        const tx = try store.begin();
        try std.testing.expectError(error.ObjectMerged, store.putObject(tx, 3, "feline", "", 1));
        try store.rollback(tx);
    }

    const Variant = enum {
        valid,
        missing_redirect,
        self_redirect,
        inactive_target,
        edges_remain,
        unredirected_edge,
        unrelated_origin,
        stripped_provenance,
        altered_confidence,
        self_loop,
        duplicate_relink,
        resurrected_edge,
    };
    for (std.enums.values(Variant)) |variant| {
        var tmp = std.testing.tmpDir(.{});
        defer tmp.cleanup();
        var edge: EdgeId = 0;
        var provenance: ProvenanceId = 0;
        {
            var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
            defer store.deinit();
            var tx = try store.begin();
            provenance = try store.registerProvenance(tx, "synthetic:crafted-merge", "");
            _ = try store.putObject(tx, 1, "animal", "", 1);
            _ = try store.putObject(tx, 2, "cat", "", 1);
            _ = try store.putObject(tx, 3, "feline", "", 1);
            _ = try store.putObjectWithOptions(tx, 4, "retired", "", 1, .{ .status = .deprecated });
            edge = try store.linkWithProvenance(tx, 3, 1, REL_IS_A, 1, 1, provenance);
            const similar = try store.link(tx, 3, 2, REL_SIMILAR_TO, 1, 1);
            const removed = try store.link(tx, 3, 1, REL_PART_OF, 1, 1);
            _ = try store.commit(tx);
            tx = try store.begin();
            try store.unlink(tx, removed);
            _ = try store.commit(tx);
            var bytes: std.ArrayListUnmanaged(u8) = .empty;
            defer bytes.deinit(std.testing.allocator);
            const transaction = store.next_transaction;
            try store.appendFrame(&bytes, .{ .kind = .begin, .transaction = transaction });
            var object: ObjectCore = .{
                .id = 3,
                .name = "feline",
                .description = "",
                .status = .merged,
                .confidence = 1,
                .creation_epoch = 0,
                .redirect_to = 2,
            };
            switch (variant) {
                .missing_redirect => object.redirect_to = null,
                .self_redirect => object.redirect_to = 3,
                .inactive_target => object.redirect_to = 4,
                else => {},
            }
            try store.appendFrame(&bytes, .{ .kind = .object, .transaction = transaction, .object = object });
            if (variant != .edges_remain) {
                var next_id = store.next_edge;
                for ([_]EdgeId{ edge, similar }) |target_edge_id| {
                    const old = store.findEdge(target_edge_id).?;
                    try store.appendFrame(&bytes, .{ .kind = .edge, .transaction = transaction, .edge = .{
                        .id = next_id,
                        .source = old.source,
                        .target = old.target,
                        .relation = old.relation,
                        .strength = 1,
                        .confidence = 1,
                        .creation_epoch = 0,
                        .tombstone = true,
                        .target_edge_id = target_edge_id,
                        .provenance = old.provenance,
                    } });
                    next_id += 1;
                }
                const relink: EdgeRecord = .{
                    .id = next_id,
                    .source = if (variant == .unredirected_edge) 4 else 2,
                    .target = 1,
                    .relation = REL_IS_A,
                    .strength = 1,
                    .confidence = if (variant == .altered_confidence) 0.5 else 1,
                    .creation_epoch = 0,
                    .provenance = if (variant == .stripped_provenance) null else provenance,
                    .merged_from = edge,
                };
                try store.appendFrame(&bytes, .{ .kind = .edge, .transaction = transaction, .edge = relink });
                var extra: ?EdgeRecord = switch (variant) {
                    // MERGE drops the would-be self-loop instead of relinking it.
                    .self_loop => .{
                        .id = 0,
                        .source = 2,
                        .target = 2,
                        .relation = REL_SIMILAR_TO,
                        .strength = 1,
                        .confidence = 1,
                        .creation_epoch = 0,
                        .merged_from = similar,
                    },
                    .duplicate_relink => relink,
                    // The part-of edge was unlinked before this transaction.
                    .resurrected_edge => .{
                        .id = 0,
                        .source = 2,
                        .target = 1,
                        .relation = REL_PART_OF,
                        .strength = 1,
                        .confidence = 1,
                        .creation_epoch = 0,
                        .merged_from = removed,
                    },
                    else => null,
                };
                if (extra) |*record| {
                    record.id = next_id + 1;
                    try store.appendFrame(&bytes, .{ .kind = .edge, .transaction = transaction, .edge = record.* });
                }
            }
            try store.appendFrame(&bytes, .{ .kind = .property, .transaction = transaction, .property = .{
                .key = "sound",
                .value = "meow",
                .confidence = 1,
                .source = 2,
                .merged_from = if (variant == .unrelated_origin) 1 else 3,
            } });
            try store.appendFrame(&bytes, .{ .kind = .commit, .transaction = transaction, .epoch = store.epoch + 1 });
            try store.journal_file.?.writeAll(bytes.items);
            try store.journal_file.?.sync();
        }
        const before = try tmp.dir.readFileAlloc(std.testing.allocator, "journal", max_journal_frame);
        defer std.testing.allocator.free(before);
        if (variant == .valid) {
            var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
            defer store.deinit();
            var view = try store.openView();
            defer store.closeView(&view) catch unreachable;
            try std.testing.expectEqual(@as(ObjectId, 2), (try store.getObject(view, 3)).id);
            var edges = try store.neighbors(view, 2, null);
            defer edges.deinit(std.testing.allocator);
            try std.testing.expectEqual(@as(usize, 1), edges.items.len);
            try std.testing.expectEqual(edge, edges.items[0].merged_from.?);
            try std.testing.expectEqual(provenance, edges.items[0].provenance.?);
        } else {
            try std.testing.expectError(error.InvalidJournal, KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal"));
        }
        const after = try tmp.dir.readFileAlloc(std.testing.allocator, "journal", max_journal_frame);
        defer std.testing.allocator.free(after);
        try std.testing.expectEqualSlices(u8, before, after);
    }
}

test "merge allocation failures leave staged state unchanged" {
    var failing = std.testing.FailingAllocator.init(std.testing.allocator, .{});
    var store = try KernelStore.init(failing.allocator());
    defer store.deinit();
    var tx = try store.begin();
    for (1..5) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.link(tx, 3, 1, REL_IS_A, 1, 1);
    _ = try store.link(tx, 4, 3, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 2, REL_SIMILAR_TO, 1, 1);
    try store.setProperty(tx, 3, "sound", "meow", 1);
    _ = try store.commit(tx);
    tx = try store.begin();
    try store.setProperty(tx, 3, "diet", "meat", 1);
    var failures: usize = 0;
    while (true) : (failures += 1) {
        const objects = store.pending_objects.items.len;
        const edges = store.pending_edges.items.len;
        const properties = store.pending_properties.items.len;
        const next_edge = store.next_edge;
        failing.fail_index = failing.alloc_index + failures;
        const result = store.mergeObject(tx, 3, 2);
        failing.fail_index = std.math.maxInt(usize);
        if (result) |report| {
            try std.testing.expectEqual(@as(usize, 2), report.relinked_edges);
            try std.testing.expectEqual(@as(usize, 2), report.copied_properties);
            break;
        } else |err| {
            try std.testing.expectEqual(error.OutOfMemory, err);
            try std.testing.expectEqual(objects, store.pending_objects.items.len);
            try std.testing.expectEqual(edges, store.pending_edges.items.len);
            try std.testing.expectEqual(properties, store.pending_properties.items.len);
            try std.testing.expectEqual(next_edge, store.next_edge);
        }
    }
    try std.testing.expect(failures > 0);
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expectEqual(@as(ObjectId, 2), (try store.getObject(view, 3)).id);
}

test "unmerge restores the recorded object and leaves a later survivor write in place" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "animal", "", 1);
    _ = try store.putObject(tx, 2, "cat", "", 1);
    _ = try store.putObject(tx, 3, "feline", "", 1);
    _ = try store.putObject(tx, 4, "tabby", "", 1);
    const kept = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
    const moved_out = try store.link(tx, 3, 1, REL_IS_A, 1, 0.8);
    const moved_in = try store.link(tx, 4, 3, REL_IS_A, 1, 0.9);
    const similar = try store.link(tx, 3, 2, REL_SIMILAR_TO, 1, 1);
    const part = try store.link(tx, 3, 1, REL_PART_OF, 1, 1);
    try store.setProperty(tx, 2, "covering", "fur", 0.9);
    try store.setProperty(tx, 3, "sound", "meow", 0.9);
    _ = try store.commit(tx);

    tx = try store.begin();
    const pending_objects = store.pending_objects.items.len;
    const pending_edges = store.pending_edges.items.len;
    const pending_properties = store.pending_properties.items.len;
    const next_edge = store.next_edge;
    try std.testing.expectError(error.InvalidMergeRedirect, store.unmergeObject(tx, 3));
    try std.testing.expectError(error.ObjectNotFound, store.unmergeObject(tx, 99));
    try std.testing.expectEqual(pending_objects, store.pending_objects.items.len);
    try std.testing.expectEqual(pending_edges, store.pending_edges.items.len);
    try std.testing.expectEqual(pending_properties, store.pending_properties.items.len);
    try std.testing.expectEqual(next_edge, store.next_edge);
    try store.rollback(tx);

    tx = try store.begin();
    try std.testing.expectEqualDeep(MergeReport{
        .survivor = 2,
        .tombstoned_edges = 4,
        .relinked_edges = 3,
        .dropped_self_edges = 1,
        .copied_properties = 1,
    }, try store.mergeObject(tx, 3, 2));
    try std.testing.expectError(error.ObjectMerged, store.putObject(tx, 3, "feline", "", 1));
    _ = try store.commit(tx);

    var merged_view = try store.openView();
    defer store.closeView(&merged_view) catch unreachable;
    var relinked_part: EdgeId = 0;
    {
        var edges = try store.neighbors(merged_view, 2, REL_PART_OF);
        defer edges.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 1), edges.items.len);
        try std.testing.expectEqual(part, edges.items[0].merged_from.?);
        relinked_part = edges.items[0].id;
    }
    tx = try store.begin();
    try store.unlink(tx, relinked_part);
    _ = try store.commit(tx);

    tx = try store.begin();
    try std.testing.expectEqual(UnmergeReport{
        .survivor = 2,
        .restored_edges = 2,
        .withdrawn_properties = 1,
        .skipped_unlinked_edges = 1,
    }, try store.unmergeObject(tx, 3));
    // The reactivation is already staged, so a second unmerge is not a merge.
    try std.testing.expectError(error.InvalidMergeRedirect, store.unmergeObject(tx, 3));
    _ = try store.commit(tx);

    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    const restored = try store.getObject(view, 3);
    try std.testing.expectEqual(@as(ObjectId, 3), restored.id);
    try std.testing.expectEqual(Status.active, restored.status);
    try std.testing.expectEqualStrings("feline", restored.name);
    try std.testing.expect(restored.redirect_to == null);
    try std.testing.expectEqualStrings("fur", (try store.getProperty(view, 2, "covering")).?.value);
    try std.testing.expect((try store.getProperty(view, 2, "sound")) == null);
    const own = (try store.getProperty(view, 3, "sound")).?;
    try std.testing.expectEqualStrings("meow", own.value);
    try std.testing.expect(own.merged_from == null);

    // The view pinned at the merge still sees the copy and the redirect.
    const copied = (try store.getProperty(merged_view, 2, "sound")).?;
    try std.testing.expectEqualStrings("meow", copied.value);
    try std.testing.expectEqual(@as(ObjectId, 3), copied.merged_from.?);
    try std.testing.expectEqual(@as(ObjectId, 2), (try store.getObject(merged_view, 3)).id);

    var feline_edges = try store.neighbors(view, 3, null);
    defer feline_edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), feline_edges.items.len);
    try std.testing.expectEqual(REL_IS_A, feline_edges.items[0].relation);
    try std.testing.expectEqual(@as(ObjectId, 1), feline_edges.items[0].target);
    try std.testing.expectEqual(@as(f32, 0.8), feline_edges.items[0].confidence);
    try std.testing.expect(feline_edges.items[0].merged_from == null);
    try std.testing.expect(feline_edges.items[0].id != moved_out);
    var parts = try store.neighbors(view, 3, REL_PART_OF);
    defer parts.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), parts.items.len);
    var dropped = try store.neighbors(view, 3, REL_SIMILAR_TO);
    defer dropped.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), dropped.items.len);
    try std.testing.expect(store.findEdge(similar) != null);
    var incoming = try store.neighborsDirected(view, 3, REL_IS_A, .incoming);
    defer incoming.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), incoming.items.len);
    try std.testing.expectEqual(@as(ObjectId, 4), incoming.items[0].source);
    try std.testing.expect(incoming.items[0].merged_from == null);
    try std.testing.expect(incoming.items[0].id != moved_in);
    try std.testing.expectEqual(@as(f32, 0.9), incoming.items[0].confidence);
    var cat_edges = try store.neighbors(view, 2, REL_IS_A);
    defer cat_edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), cat_edges.items.len);
    try std.testing.expectEqual(kept, cat_edges.items[0].id);

    var aliases = try store.lookupByName(view, "feline");
    defer aliases.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(ObjectId, 3), aliases.items[0].id);

    var inherited = (try store.resolveInheritance(view, 4, "sound", .single)).?;
    defer inherited.deinit(std.testing.allocator);
    try std.testing.expectEqualStrings("meow", inherited.values.items[0].value);
    try std.testing.expectEqual(@as(ObjectId, 3), inherited.values.items[0].source);

    // A later write whose origin is the survivor stays. The withdrawn copy does not return.
    tx = try store.begin();
    try store.setProperty(tx, 2, "sound", "purr", 0.95);
    _ = try store.commit(tx);
    var later = try store.openView();
    defer store.closeView(&later) catch unreachable;
    const purr = (try store.getProperty(later, 2, "sound")).?;
    try std.testing.expectEqualStrings("purr", purr.value);
    try std.testing.expect(purr.merged_from == null);
    try std.testing.expectEqual(@as(f32, 0.95), purr.confidence);
    try std.testing.expectEqualStrings("meow", (try store.getProperty(merged_view, 2, "sound")).?.value);
    try std.testing.expect((try store.getProperty(view, 2, "sound")) == null);
    try std.testing.expectEqualStrings("meow", (try store.getProperty(later, 3, "sound")).?.value);

    tx = try store.begin();
    _ = try store.putObject(tx, 3, "feline", "restored", 1);
    _ = try store.commit(tx);
    var named = try store.openView();
    defer store.closeView(&named) catch unreachable;
    try std.testing.expectEqualStrings("restored", (try store.getObject(named, 3)).description);
}

test "unmerge replays the reactivation and the withdrawal" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var tx = try store.begin();
        _ = try store.putObject(tx, 1, "animal", "", 1);
        _ = try store.putObject(tx, 2, "cat", "", 1);
        _ = try store.putObject(tx, 3, "feline", "", 1);
        _ = try store.link(tx, 3, 1, REL_IS_A, 1, 0.8);
        _ = try store.link(tx, 3, 2, REL_SIMILAR_TO, 1, 1);
        try store.setProperty(tx, 3, "sound", "meow", 0.9);
        _ = try store.commit(tx);
        tx = try store.begin();
        _ = try store.mergeObject(tx, 3, 2);
        _ = try store.commit(tx);
        tx = try store.begin();
        const report = try store.unmergeObject(tx, 3);
        try std.testing.expectEqual(@as(usize, 1), report.restored_edges);
        try std.testing.expectEqual(@as(usize, 1), report.withdrawn_properties);
        try std.testing.expectEqual(@as(usize, 0), report.skipped_unlinked_edges);
        _ = try store.commit(tx);
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expectEqual(@as(ObjectId, 3), (try store.getObject(view, 3)).id);
    try std.testing.expectEqualStrings("feline", (try store.getObject(view, 3)).name);
    try std.testing.expect((try store.getProperty(view, 2, "sound")) == null);
    try std.testing.expectEqualStrings("meow", (try store.getProperty(view, 3, "sound")).?.value);
    var edges = try store.neighbors(view, 3, REL_IS_A);
    defer edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), edges.items.len);
    try std.testing.expectEqual(@as(ObjectId, 1), edges.items[0].target);
    try std.testing.expectEqual(@as(f32, 0.8), edges.items[0].confidence);
    var similar = try store.neighbors(view, 3, REL_SIMILAR_TO);
    defer similar.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), similar.items.len);
    const tx = try store.begin();
    try std.testing.expectError(error.InvalidMergeRedirect, store.unmergeObject(tx, 3));
    try std.testing.expectEqual(@as(ObjectId, 3), try store.putObject(tx, 3, "feline", "restored", 1));
    try store.rollback(tx);
    try std.testing.expectEqualStrings("", (try store.getObject(view, 3)).description);
}

test "unmerge allocation failures leave staged state unchanged" {
    var failing = std.testing.FailingAllocator.init(std.testing.allocator, .{});
    var store = try KernelStore.init(failing.allocator());
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "animal", "", 1);
    _ = try store.putObject(tx, 2, "cat", "", 1);
    _ = try store.putObject(tx, 3, "feline", "", 1);
    _ = try store.link(tx, 3, 1, REL_IS_A, 1, 1);
    try store.setProperty(tx, 3, "sound", "meow", 1);
    _ = try store.commit(tx);
    tx = try store.begin();
    _ = try store.mergeObject(tx, 3, 2);
    _ = try store.commit(tx);
    tx = try store.begin();
    var failures: usize = 0;
    while (true) : (failures += 1) {
        const objects = store.pending_objects.items.len;
        const edges = store.pending_edges.items.len;
        const properties = store.pending_properties.items.len;
        const next_edge = store.next_edge;
        failing.fail_index = failing.alloc_index + failures;
        const result = store.unmergeObject(tx, 3);
        failing.fail_index = std.math.maxInt(usize);
        if (result) |report| {
            try std.testing.expectEqual(@as(usize, 1), report.restored_edges);
            try std.testing.expectEqual(@as(usize, 1), report.withdrawn_properties);
            break;
        } else |err| {
            try std.testing.expectEqual(error.OutOfMemory, err);
            try std.testing.expectEqual(objects, store.pending_objects.items.len);
            try std.testing.expectEqual(edges, store.pending_edges.items.len);
            try std.testing.expectEqual(properties, store.pending_properties.items.len);
            try std.testing.expectEqual(next_edge, store.next_edge);
        }
    }
    try std.testing.expect(failures > 0);
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expectEqual(@as(ObjectId, 3), (try store.getObject(view, 3)).id);
    try std.testing.expect((try store.getProperty(view, 2, "sound")) == null);
}

fn comparisonEntry(comparison: InheritedComparison, key: []const u8) ?InheritedComparisonEntry {
    for (comparison.entries.items) |entry| {
        if (std.mem.eql(u8, entry.key, key)) return entry;
    }
    return null;
}

test "inherited comparison reports categories with source and distance traces" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    try store.registerKey(tx, .{ .key = "habitat", .value_type = .text, .cardinality = .multi, .inherited = true });
    try store.registerKey(tx, .{ .key = "tag", .value_type = .text, .cardinality = .single, .inherited = false });
    const provenance = try store.registerProvenance(tx, "synthetic:comparison", "");
    const names = [_][]const u8{ "animal", "cat", "dog", "pet", "guard" };
    for (names, 1..) |name, id| _ = try store.putObject(tx, @intCast(id), name, "", 1);
    _ = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 1, REL_IS_A, 1, 1);
    _ = try store.link(tx, 2, 4, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 4, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 5, REL_IS_A, 1, 1);
    try store.setProperty(tx, 1, "covering", "fur", 0.9);
    try store.setRegisteredProperty(tx, 1, "habitat", "land", 0.9, .{ .provenance = provenance });
    try store.setRegisteredProperty(tx, 2, "habitat", "house", 0.8, .{ .provenance = provenance });
    try store.setRegisteredProperty(tx, 1, "tag", "root", 1, .{ .provenance = provenance });
    try store.setRegisteredProperty(tx, 3, "tag", "k9", 1, .{ .provenance = provenance });
    try store.setProperty(tx, 4, "temper", "calm", 0.8);
    try store.setProperty(tx, 5, "temper", "alert", 0.8);
    try store.setProperty(tx, 2, "sound", "meow", 0.9);
    try store.setProperty(tx, 3, "sound", "bark", 0.9);
    try store.setProperty(tx, 2, "diet", "meat", 0.9);
    try store.setProperty(tx, 3, "diet", "meat", 0.6);
    try store.setProperty(tx, 2, "whiskers", "long", 0.9);
    try store.setProperty(tx, 3, "tricks", "fetch", 0.9);
    _ = try store.commit(tx);

    var pinned = try store.openView();
    defer store.closeView(&pinned) catch unreachable;
    var comparison = try store.compareInherited(pinned, 2, 3);
    defer comparison.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(Epoch, 1), comparison.epoch);
    try std.testing.expectEqual(@as(ObjectId, 2), comparison.left);
    try std.testing.expectEqual(@as(ObjectId, 3), comparison.right);
    const expected = [_]struct { []const u8, ComparisonCategory }{
        .{ "covering", .shared },
        .{ "diet", .shared },
        .{ "habitat", .different },
        .{ "sound", .different },
        .{ "tag", .right_only },
        .{ "temper", .contested },
        .{ "tricks", .right_only },
        .{ "whiskers", .left_only },
    };
    try std.testing.expectEqual(expected.len, comparison.entries.items.len);
    for (expected, comparison.entries.items) |want, entry| {
        try std.testing.expectEqualStrings(want[0], entry.key);
        try std.testing.expectEqual(want[1], entry.category);
    }
    const covering = comparisonEntry(comparison, "covering").?;
    try std.testing.expectEqual(@as(ObjectId, 1), covering.left.?.values.items[0].source);
    try std.testing.expectEqual(@as(u32, 1), covering.left.?.values.items[0].distance);
    try std.testing.expectEqual(@as(u32, 1), covering.right.?.values.items[0].distance);
    const temper = comparisonEntry(comparison, "temper").?;
    try std.testing.expectEqual(InheritanceStatus.clear, temper.left.?.status);
    try std.testing.expectEqual(InheritanceStatus.contested, temper.right.?.status);
    try std.testing.expectEqual(@as(usize, 2), temper.right.?.values.items.len);
    try std.testing.expectEqual(@as(usize, 2), comparisonEntry(comparison, "habitat").?.left.?.values.items.len);
    try std.testing.expect(comparisonEntry(comparison, "tag").?.left == null);

    tx = try store.begin();
    try store.setProperty(tx, 3, "sound", "meow", 0.9);
    _ = try store.commit(tx);
    var later = try store.openView();
    defer store.closeView(&later) catch unreachable;
    var updated = try store.compareInherited(later, 2, 3);
    defer updated.deinit(std.testing.allocator);
    try std.testing.expectEqual(ComparisonCategory.shared, comparisonEntry(updated, "sound").?.category);
    var repeated = try store.compareInherited(pinned, 2, 3);
    defer repeated.deinit(std.testing.allocator);
    try std.testing.expectEqual(ComparisonCategory.different, comparisonEntry(repeated, "sound").?.category);

    var filtered_view = try store.openViewWithOptions(.{ .confidence_floor = 0.85 });
    defer store.closeView(&filtered_view) catch unreachable;
    var filtered = try store.compareInherited(filtered_view, 2, 3);
    defer filtered.deinit(std.testing.allocator);
    try std.testing.expectEqual(ComparisonCategory.left_only, comparisonEntry(filtered, "diet").?.category);
    try std.testing.expectEqual(ComparisonCategory.shared, comparisonEntry(filtered, "habitat").?.category);
    try std.testing.expect(comparisonEntry(filtered, "temper") == null);

    // Cat expands cat, animal and pet; dog expands dog, animal, pet and guard.
    var insufficient = try store.openViewWithBudget(6);
    defer store.closeView(&insufficient) catch unreachable;
    try std.testing.expectError(error.BudgetExhausted, store.compareInherited(insufficient, 2, 3));
    var exact = try store.openViewWithBudget(7);
    defer store.closeView(&exact) catch unreachable;
    var budgeted = try store.compareInherited(exact, 2, 3);
    defer budgeted.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(u32, 0), try store.remainingBudget(exact));
    try std.testing.expectError(error.ObjectNotFound, store.compareInherited(later, 2, 99));

    // A deadline that expires after ancestor expansion still stops value comparison.
    var expired = pinned;
    expired.deadline_ns = 0;
    try std.testing.expectError(
        error.TimeBudgetExhausted,
        KernelStore.categorize(&expired, covering.left, covering.right),
    );
    try std.testing.expectEqual(ComparisonCategory.shared, try KernelStore.categorize(&pinned, covering.left, covering.right));
}

/// Checks that every relation-filtered read through the relation index returns exactly
/// the edges, in the same order, that an unfiltered row scan returns for that relation.
fn expectRelationIndexMatchesRows(store: *KernelStore, view: View, ids: []const ObjectId) !void {
    const allocator = std.testing.allocator;
    for (ids) |id| {
        for ([_]Direction{ .outgoing, .incoming }) |direction| {
            var all = try store.neighborsDirected(view, id, null, direction);
            defer all.deinit(allocator);
            for ([_]u32{ REL_IS_A, REL_PART_OF, REL_SIMILAR_TO, REL_CAUSES }) |relation| {
                var indexed = try store.neighborsDirected(view, id, relation, direction);
                defer indexed.deinit(allocator);
                var expected: std.ArrayListUnmanaged(EdgeId) = .empty;
                defer expected.deinit(allocator);
                for (all.items) |edge| {
                    if (edge.relation == relation) try expected.append(allocator, edge.id);
                }
                try std.testing.expectEqual(expected.items.len, indexed.items.len);
                for (expected.items, indexed.items) |want, got| try std.testing.expectEqual(want, got.id);
            }
        }
    }
}

test "relation index matches row scans across epochs unlinks merges compaction and replay" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const ids = [_]ObjectId{ 1, 2, 3, 4, 5, 6 };
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var tx = try store.begin();
        for (ids) |id| _ = try store.putObject(tx, id, "node", "", 1);
        _ = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
        _ = try store.link(tx, 3, 1, REL_IS_A, 1, 1);
        const removed = try store.link(tx, 4, 2, REL_PART_OF, 1, 1);
        _ = try store.link(tx, 4, 2, REL_PART_OF, 0.5, 0.5);
        _ = try store.link(tx, 4, 3, REL_SIMILAR_TO, 1, 1);
        _ = try store.link(tx, 5, 4, REL_CAUSES, 1, 1);
        _ = try store.link(tx, 6, 3, REL_IS_A, 1, 1);
        _ = try store.commit(tx);
        var early = try store.openView();
        defer store.closeView(&early) catch {};
        tx = try store.begin();
        try store.unlink(tx, removed);
        _ = try store.link(tx, 4, 1, REL_IS_A, 1, 1);
        _ = try store.commit(tx);
        var middle = try store.openView();
        defer store.closeView(&middle) catch {};
        tx = try store.begin();
        _ = try store.mergeObject(tx, 6, 2);
        _ = try store.commit(tx);
        var merged = try store.openView();
        defer store.closeView(&merged) catch {};
        for ([_]View{ early, middle, merged }) |view| try expectRelationIndexMatchesRows(&store, view, &ids);

        _ = (try store.compactStep(compact_all)).?;
        var compacted = try store.openView();
        defer store.closeView(&compacted) catch {};
        for ([_]View{ early, middle, merged, compacted }) |view| try expectRelationIndexMatchesRows(&store, view, &ids);
        var early_parts = try store.neighbors(early, 4, REL_PART_OF);
        defer early_parts.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 2), early_parts.items.len);
        var parts = try store.neighbors(compacted, 4, REL_PART_OF);
        defer parts.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 1), parts.items.len);
        var parents = try store.neighbors(compacted, 2, REL_IS_A);
        defer parents.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 2), parents.items.len);
        try std.testing.expectEqual(@as(ObjectId, 3), parents.items[1].target);
        try std.testing.expect(store.relationIndexStats().retired_entries > 0);
        try store.closeView(&early);
        try store.closeView(&middle);
        try std.testing.expectEqual(@as(usize, 0), store.relationIndexStats().retired_entries);
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    try expectRelationIndexMatchesRows(&store, view, &ids);
    try std.testing.expectEqualDeep(
        RelationIndexStats{ .keys = 11, .entries = 14, .retired_entries = 0 },
        store.relationIndexStats(),
    );
}

test "relation index examines only the requested relation under edge scan budgets" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "part", "", 1);
    _ = try store.putObject(tx, 2, "kind", "", 1);
    _ = try store.putObject(tx, 3, "whole", "", 1);
    _ = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    for (0..50) |_| _ = try store.link(tx, 1, 3, REL_PART_OF, 1, 1);
    _ = try store.commit(tx);

    var view = try store.openViewWithOptions(.{ .edge_scan_budget = 1 });
    defer store.closeView(&view) catch unreachable;
    var parents = try store.neighbors(view, 1, REL_IS_A);
    defer parents.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), parents.items.len);
    try std.testing.expectEqual(@as(?u64, 0), try store.remainingEdgeScans(view));

    var ancestor_view = try store.openViewWithOptions(.{ .edge_scan_budget = 1 });
    defer store.closeView(&ancestor_view) catch unreachable;
    var ancestors = try store.ancestors(ancestor_view, 1);
    defer ancestors.deinit(std.testing.allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{2}, ancestors.items);

    var walk_view = try store.openViewWithOptions(.{ .edge_scan_budget = 1 });
    defer store.closeView(&walk_view) catch unreachable;
    var walk = try store.traverse(walk_view, 1, &.{ REL_IS_A, REL_IS_A }, 3, 5);
    defer walk.deinit(std.testing.allocator);
    try std.testing.expectEqual(.ok, walk.status);
    try std.testing.expectEqual(@as(usize, 2), walk.nodes.items.len);

    var row_view = try store.openViewWithOptions(.{ .edge_scan_budget = 50 });
    defer store.closeView(&row_view) catch unreachable;
    try std.testing.expectError(error.BudgetExhausted, store.neighbors(row_view, 1, null));

    var part_view = try store.openViewWithOptions(.{ .edge_scan_budget = 100 });
    defer store.closeView(&part_view) catch unreachable;
    var parts = try store.neighbors(part_view, 1, REL_PART_OF);
    defer parts.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 50), parts.items.len);
    var wholes = try store.neighborsDirected(part_view, 3, REL_PART_OF, .incoming);
    defer wholes.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 50), wholes.items.len);
    try std.testing.expectEqual(@as(?u64, 0), try store.remainingEdgeScans(part_view));
}

test "relation index retires unlinked entries until no pinned view can read them" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "a", "", 1);
    _ = try store.putObject(tx, 2, "b", "", 1);
    const first = try store.link(tx, 1, 2, REL_PART_OF, 1, 1);
    const second = try store.link(tx, 1, 2, REL_CAUSES, 1, 1);
    _ = try store.commit(tx);
    try std.testing.expectEqualDeep(RelationIndexStats{ .keys = 4, .entries = 4, .retired_entries = 0 }, store.relationIndexStats());

    tx = try store.begin();
    try store.unlink(tx, second);
    _ = try store.commit(tx);
    try std.testing.expectEqualDeep(RelationIndexStats{ .keys = 2, .entries = 2, .retired_entries = 0 }, store.relationIndexStats());

    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};
    tx = try store.begin();
    try store.unlink(tx, first);
    _ = try store.commit(tx);
    try std.testing.expectEqualDeep(RelationIndexStats{ .keys = 2, .entries = 2, .retired_entries = 2 }, store.relationIndexStats());
    var fresh = try store.openView();
    defer store.closeView(&fresh) catch unreachable;
    var old = try store.neighborsDirected(pinned, 2, REL_PART_OF, .incoming);
    defer old.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), old.items.len);
    var current = try store.neighborsDirected(fresh, 2, REL_PART_OF, .incoming);
    defer current.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), current.items.len);
    try store.closeView(&pinned);
    try std.testing.expectEqualDeep(RelationIndexStats{ .keys = 0, .entries = 0, .retired_entries = 0 }, store.relationIndexStats());

    // A relationship added and removed in one transaction is never readable or retained.
    tx = try store.begin();
    const transient = try store.link(tx, 1, 2, REL_SIMILAR_TO, 1, 1);
    try store.unlink(tx, transient);
    _ = try store.commit(tx);
    try std.testing.expectEqualDeep(RelationIndexStats{ .keys = 0, .entries = 0, .retired_entries = 0 }, store.relationIndexStats());
}

test "automatic compaction follows commits under its policy and replays" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const policy: CompactionPolicy = .{ .delta_fraction = 10, .delta_cap = 2, .max_rows = 100 };
    try std.testing.expectError(error.InvalidCompactionPolicy, KernelStore.initWithOptions(std.testing.allocator, .{
        .auto_compaction = .{ .delta_fraction = std.math.nan(f32), .delta_cap = 0, .max_rows = 1 },
    }));
    var final_stats: LayoutStats = undefined;
    {
        var store = try KernelStore.openDurableWithOptions(std.testing.allocator, tmp.dir, "journal", .{ .auto_compaction = policy });
        defer store.deinit();
        // A delta on an empty base row exceeds any fraction of it, so new rows compact.
        var tx = try store.begin();
        for (1..4) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
        _ = try store.link(tx, 1, 2, REL_PART_OF, 1, 1);
        try std.testing.expectEqual(@as(Epoch, 1), try store.commit(tx));
        const first = store.last_auto_compaction.compacted;
        try std.testing.expectEqual(@as(Epoch, 2), first.epoch);
        try std.testing.expectEqual(@as(usize, 1), first.outgoing_rows);
        try std.testing.expectEqual(@as(usize, 1), first.incoming_rows);

        tx = try store.begin();
        try store.setProperty(tx, 1, "color", "grey", 1);
        try std.testing.expectEqual(@as(Epoch, 3), try store.commit(tx));
        try std.testing.expect(store.last_auto_compaction == .not_needed);

        var pinned = try store.openView();
        defer store.closeView(&pinned) catch {};
        tx = try store.begin();
        _ = try store.link(tx, 1, 2, REL_CAUSES, 1, 1);
        try std.testing.expectEqual(@as(Epoch, 4), try store.commit(tx));
        try std.testing.expect(store.last_auto_compaction == .not_needed);
        try std.testing.expectEqual(@as(usize, 2), store.layoutStats().delta_records);

        tx = try store.begin();
        _ = try store.link(tx, 1, 2, REL_SIMILAR_TO, 1, 1);
        _ = try store.link(tx, 1, 2, REL_SIMILAR_TO, 0.5, 0.5);
        try std.testing.expectEqual(@as(Epoch, 5), try store.commit(tx));
        const second = store.last_auto_compaction.compacted;
        try std.testing.expectEqual(@as(Epoch, 6), second.epoch);
        try std.testing.expectEqual(@as(usize, 1), second.outgoing_rows);
        try std.testing.expectEqual(@as(usize, 1), second.incoming_rows);
        try std.testing.expectEqual(@as(Epoch, 6), store.epoch);
        try std.testing.expectEqualDeep(
            LayoutStats{ .segments = 2, .segment_records = 10, .retained_row_versions = 2, .delta_records = 0 },
            store.layoutStats(),
        );
        var old = try store.neighbors(pinned, 1, null);
        defer old.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 1), old.items.len);
        try store.closeView(&pinned);
        try std.testing.expectEqualDeep(
            LayoutStats{ .segments = 1, .segment_records = 8, .retained_row_versions = 0, .delta_records = 0 },
            store.layoutStats(),
        );

        try store.setAutoCompaction(null);
        try std.testing.expect(store.last_auto_compaction == .disabled);
        tx = try store.begin();
        _ = try store.link(tx, 1, 3, REL_CAUSES, 1, 1);
        try std.testing.expectEqual(@as(Epoch, 7), try store.commit(tx));
        try std.testing.expect(store.last_auto_compaction == .disabled);
        final_stats = store.layoutStats();
        try std.testing.expectEqualDeep(
            LayoutStats{ .segments = 1, .segment_records = 8, .retained_row_versions = 0, .delta_records = 2 },
            final_stats,
        );
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    try std.testing.expectEqual(@as(Epoch, 7), store.epoch);
    try std.testing.expectEqualDeep(final_stats, store.layoutStats());
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var edges = try store.neighbors(view, 1, null);
    defer edges.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 5), edges.items.len);
}

test "required provenance policy rejects unsourced writes and unsourced journals" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var legacy = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "legacy");
        defer legacy.deinit();
        const tx = try legacy.begin();
        _ = try legacy.putObject(tx, 1, "unsourced", "", 1);
        _ = try legacy.commit(tx);
    }
    const legacy_length = length: {
        const file = try tmp.dir.openFile("legacy", .{});
        defer file.close();
        break :length try file.getEndPos();
    };
    try std.testing.expectError(
        error.ProvenanceRequired,
        KernelStore.openDurableWithOptions(std.testing.allocator, tmp.dir, "legacy", .{ .provenance_policy = .required }),
    );
    {
        const file = try tmp.dir.openFile("legacy", .{});
        defer file.close();
        try std.testing.expectEqual(legacy_length, try file.getEndPos());
    }

    {
        var store = try KernelStore.openDurableWithOptions(std.testing.allocator, tmp.dir, "strict", .{ .provenance_policy = .required });
        defer store.deinit();
        const tx = try store.begin();
        try std.testing.expectError(error.ProvenanceRequired, store.putObject(tx, 1, "cat", "", 1));
        const source = try store.registerProvenance(tx, "synthetic:strict", "");
        _ = try store.putObjectWithProvenance(tx, 1, "cat", "", 1, source);
        _ = try store.putObjectWithProvenance(tx, 2, "animal", "", 1, source);
        _ = try store.putObjectWithProvenance(tx, 3, "feline", "", 1, source);
        try std.testing.expectError(error.ProvenanceRequired, store.link(tx, 1, 2, REL_IS_A, 1, 1));
        const edge = try store.linkWithProvenance(tx, 1, 2, REL_IS_A, 1, 1, source);
        try std.testing.expectError(error.ProvenanceRequired, store.setProperty(tx, 1, "legs", "4", 1));
        try std.testing.expectError(error.ProvenanceRequired, store.setPropertyException(tx, 1, "legs", "4", 1));
        try store.registerKey(tx, .{ .key = "legs", .value_type = .number, .cardinality = .single, .inherited = true });
        try store.setRegisteredProperty(tx, 1, "legs", "4", 1, .{ .provenance = source });
        try std.testing.expectError(error.ProvenanceRequired, store.unlink(tx, edge));
        try std.testing.expectError(error.ProvenanceRequired, store.mergeObject(tx, 3, 1));
        _ = try store.mergeObjectWithProvenance(tx, 3, 1, source);
        _ = try store.commit(tx);
    }
    var store = try KernelStore.openDurableWithOptions(std.testing.allocator, tmp.dir, "strict", .{ .provenance_policy = .required });
    defer store.deinit();
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    var audit = try store.auditProvenance(view);
    defer audit.deinit(std.testing.allocator);
    try std.testing.expect(audit.complete());
    try std.testing.expectEqual(@as(usize, 3), audit.objects);
    try std.testing.expectEqual(@as(usize, 1), audit.edges);
    try std.testing.expectEqual(@as(usize, 1), audit.properties);
    try std.testing.expectEqual(@as(ObjectId, 1), (try store.getObject(view, 3)).id);
}

test "provenance audit reports unsourced records at the view epoch" {
    const allocator = std.testing.allocator;
    var store = try KernelStore.init(allocator);
    defer store.deinit();
    var tx = try store.begin();
    const source = try store.registerProvenance(tx, "synthetic:audit", "");
    _ = try store.putObjectWithProvenance(tx, 1, "sourced", "", 1, source);
    _ = try store.putObject(tx, 2, "unsourced", "", 1);
    _ = try store.linkWithProvenance(tx, 1, 2, REL_PART_OF, 1, 1, source);
    const bare = try store.link(tx, 2, 1, REL_CAUSES, 1, 1);
    try store.setProperty(tx, 2, "color", "grey", 1);
    try store.registerKey(tx, .{ .key = "size", .value_type = .text, .cardinality = .single, .inherited = false });
    try store.setRegisteredProperty(tx, 1, "size", "small", 1, .{ .provenance = source });
    _ = try store.commit(tx);
    var pinned = try store.openView();
    defer store.closeView(&pinned) catch unreachable;
    tx = try store.begin();
    _ = try store.putObject(tx, 3, "later", "", 1);
    try store.unlinkWithProvenance(tx, bare, source);
    _ = try store.commit(tx);
    var later = try store.openView();
    defer store.closeView(&later) catch unreachable;

    var before = try store.auditProvenance(pinned);
    defer before.deinit(allocator);
    try std.testing.expect(!before.complete());
    try std.testing.expectEqual(@as(Epoch, 1), before.epoch);
    try std.testing.expectEqual(@as(usize, 2), before.objects);
    try std.testing.expectEqualSlices(ObjectId, &.{2}, before.objects_missing.items);
    try std.testing.expectEqual(@as(usize, 2), before.edges);
    try std.testing.expectEqualSlices(EdgeId, &.{bare}, before.edges_missing.items);
    try std.testing.expectEqual(@as(usize, 2), before.properties);
    try std.testing.expectEqual(@as(usize, 1), before.properties_missing);

    var after = try store.auditProvenance(later);
    defer after.deinit(allocator);
    try std.testing.expectEqual(@as(usize, 3), after.objects);
    try std.testing.expectEqualSlices(ObjectId, &.{ 2, 3 }, after.objects_missing.items);
    try std.testing.expectEqual(@as(usize, 1), after.edges);
    try std.testing.expectEqual(@as(usize, 0), after.edges_missing.items.len);
    try std.testing.expectEqual(@as(usize, 1), after.properties_missing);
}

const ExpectedMatch = struct { id: ObjectId, score: f32 };

fn expectNameMatches(matches: []const NameMatch, expected: []const ExpectedMatch) !void {
    try std.testing.expectEqual(expected.len, matches.len);
    for (expected, matches) |want, got| {
        try std.testing.expectEqual(want.id, got.object.id);
        try std.testing.expectEqual(want.score, got.score);
    }
}

test "scored name lookup normalizes names filters kinds and honors view epochs and merges" {
    const allocator = std.testing.allocator;
    const normalized = try normalizeName(allocator, "  Big_Cat--Family\tName ");
    defer allocator.free(normalized);
    try std.testing.expectEqualStrings("big cat family name", normalized);

    var store = try KernelStore.init(allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "animal", "", 1);
    _ = try store.putObject(tx, 2, "cat", "", 1);
    _ = try store.putObject(tx, 3, "Snow Leopard", "", 1);
    _ = try store.putObject(tx, 4, "snow_leopard", "", 1);
    _ = try store.putObject(tx, 5, "SNOW  LEOPARD", "", 1);
    _ = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 2, REL_IS_A, 1, 1);
    _ = try store.link(tx, 5, 1, REL_IS_A, 1, 1);
    _ = try store.commit(tx);

    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    tx = try store.begin();
    _ = try store.putObject(tx, 6, "Snow Leopard", "", 1);
    {
        var staged = try store.lookupByNameScored(view, "Snow Leopard", .{});
        defer staged.deinit(allocator);
        try expectNameMatches(staged.items, &.{ .{ .id = 3, .score = 1.0 }, .{ .id = 4, .score = 0.9 }, .{ .id = 5, .score = 0.9 } });
    }
    _ = try store.commit(tx);
    var fresh = try store.openView();
    defer store.closeView(&fresh) catch unreachable;
    {
        var old = try store.lookupByNameScored(view, "Snow Leopard", .{});
        defer old.deinit(allocator);
        try std.testing.expectEqual(@as(usize, 3), old.items.len);
        var current = try store.lookupByNameScored(fresh, "Snow Leopard", .{});
        defer current.deinit(allocator);
        try expectNameMatches(current.items, &.{
            .{ .id = 3, .score = 1.0 }, .{ .id = 6, .score = 1.0 },
            .{ .id = 4, .score = 0.9 }, .{ .id = 5, .score = 0.9 },
        });
        try std.testing.expectEqual(NameMatchKind.normalized, current.items[2].kind);
        var cats = try store.lookupByNameScored(fresh, "snow leopard", .{ .kind = 2 });
        defer cats.deinit(allocator);
        try expectNameMatches(cats.items, &.{.{ .id = 3, .score = 0.9 }});
        var animals = try store.lookupByNameScored(fresh, "snow leopard", .{ .kind = 1 });
        defer animals.deinit(allocator);
        try expectNameMatches(animals.items, &.{ .{ .id = 3, .score = 0.9 }, .{ .id = 5, .score = 0.9 } });
        var exact = try store.lookupByName(fresh, "snow_leopard");
        defer exact.deinit(allocator);
        try std.testing.expectEqual(@as(usize, 1), exact.items.len);
        try std.testing.expectEqual(@as(ObjectId, 4), exact.items[0].id);
        try std.testing.expectError(error.ObjectNotFound, store.lookupByNameScored(fresh, "cat", .{ .kind = 99 }));
    }

    tx = try store.begin();
    _ = try store.putObject(tx, 4, "Panthera uncia", "", 1);
    _ = try store.mergeObject(tx, 5, 3);
    _ = try store.commit(tx);
    var after = try store.openView();
    {
        var renamed = try store.lookupByNameScored(after, "snow_leopard", .{});
        defer renamed.deinit(allocator);
        try expectNameMatches(renamed.items, &.{ .{ .id = 3, .score = 0.9 }, .{ .id = 6, .score = 0.9 } });
        var alias = try store.lookupByNameScored(after, "SNOW  LEOPARD", .{});
        defer alias.deinit(allocator);
        try expectNameMatches(alias.items, &.{ .{ .id = 3, .score = 1.0 }, .{ .id = 6, .score = 0.9 } });
        var new_name = try store.lookupByNameScored(after, "panthera uncia", .{});
        defer new_name.deinit(allocator);
        try expectNameMatches(new_name.items, &.{.{ .id = 4, .score = 0.9 }});
        var pinned_name = try store.lookupByName(fresh, "snow_leopard");
        defer pinned_name.deinit(allocator);
        try std.testing.expectEqual(@as(ObjectId, 4), pinned_name.items[0].id);
    }
    try store.closeView(&after);
    try std.testing.expectError(error.ClosedView, store.lookupByNameScored(after, "cat", .{}));
}

fn expectCandidate(
    actual: DuplicateCandidate,
    duplicate: ObjectId,
    survivor: ObjectId,
    score: f32,
    agreeing: u32,
    conflicting: u32,
) !void {
    try std.testing.expectEqual(duplicate, actual.duplicate);
    try std.testing.expectEqual(survivor, actual.survivor);
    try std.testing.expectApproxEqAbs(score, actual.score, 1e-5);
    try std.testing.expectEqual(agreeing, actual.agreeing_keys);
    try std.testing.expectEqual(conflicting, actual.conflicting_keys);
}

const unit_duplicate_settings: DuplicateSettings = .{
    .name_weight = 1,
    .parent_weight = 1,
    .property_weight = 1,
    .conflict_penalty = 1,
    .min_score = 2.5,
};

test "duplicate detection blocks pairs scores candidates and charges the view budget" {
    const allocator = std.testing.allocator;
    var store = try KernelStore.init(allocator);
    defer store.deinit();
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "animal", "", 1);
    _ = try store.putObject(tx, 2, "mammal", "", 1);
    _ = try store.putObject(tx, 3, "feline", "", 1);
    _ = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 2, REL_IS_A, 1, 1);
    _ = try store.putObject(tx, 10, "Tiger", "", 0.9);
    _ = try store.putObject(tx, 11, "tiger", "", 0.95);
    _ = try store.putObject(tx, 12, "TIGER", "", 0.5);
    _ = try store.putObjectWithOptions(tx, 13, "tiger", "", 1, .{ .world_id = 2 });
    // Same world as 13, differing only in the fictional flag.
    _ = try store.putObjectWithOptions(tx, 14, "tiger", "", 1, .{ .world_id = 2, .fictional = true });
    _ = try store.putObjectWithOptions(tx, 15, "tiger", "", 1, .{ .status = .deprecated });
    _ = try store.putObject(tx, 16, "Big Tiger", "", 1);
    _ = try store.putObject(tx, 17, "", "", 1);
    _ = try store.putObject(tx, 18, "tiger", "", 0.95);
    _ = try store.putObject(tx, 19, "tiger", "", 1);
    _ = try store.putObject(tx, 20, "", "", 1);
    for ([_]ObjectId{ 10, 11, 12, 18 }) |id| _ = try store.link(tx, id, 3, REL_IS_A, 1, 1);
    _ = try store.link(tx, 18, 2, REL_IS_A, 1, 1);
    _ = try store.link(tx, 19, 11, REL_IS_A, 1, 1);
    for ([_]ObjectId{ 10, 11 }) |id| {
        try store.setProperty(tx, id, "legs", "4", 1);
        try store.setProperty(tx, id, "stripes", "true", 1);
    }
    try store.setProperty(tx, 12, "legs", "3", 1);
    _ = try store.commit(tx);

    const region = [_]ObjectId{ 3, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 99, 10 };
    var settings = unit_duplicate_settings;
    settings.min_score = 1.2;
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    {
        var candidates = try store.findDuplicates(view, &region, settings);
        defer candidates.deinit(allocator);
        try std.testing.expectEqual(@as(usize, 4), candidates.items.len);
        try expectCandidate(candidates.items[0], 10, 11, 2.9, 2, 0);
        try std.testing.expectEqual(normalized_name_score, candidates.items[0].name_score);
        try std.testing.expectEqual(@as(f32, 1), candidates.items[0].parent_overlap);
        try expectCandidate(candidates.items[1], 18, 11, 1.5, 0, 0);
        try std.testing.expectEqual(exact_name_score, candidates.items[1].name_score);
        try std.testing.expectEqual(@as(f32, 0.5), candidates.items[1].parent_overlap);
        try expectCandidate(candidates.items[2], 10, 18, 1.4, 0, 0);
        try expectCandidate(candidates.items[3], 12, 18, 1.4, 0, 0);
    }
    {
        settings.min_score = -100;
        var all = try store.findDuplicates(view, &region, settings);
        defer all.deinit(allocator);
        try std.testing.expectEqual(@as(usize, 9), all.items.len);
        for (all.items) |candidate| {
            const low = @min(candidate.duplicate, candidate.survivor);
            const high = @max(candidate.duplicate, candidate.survivor);
            try std.testing.expect(!(low == 11 and high == 19));
            for ([_]ObjectId{ 13, 14, 15, 16, 17, 20 }) |blocked|
                try std.testing.expect(candidate.duplicate != blocked and candidate.survivor != blocked);
            if (low == 10 and high == 12) try expectCandidate(candidate, 12, 10, 0.9, 0, 1);
        }
    }

    var bad = unit_duplicate_settings;
    bad.parent_weight = -1;
    try std.testing.expectError(error.InvalidDuplicateSettings, store.findDuplicates(view, &region, bad));
    bad = unit_duplicate_settings;
    bad.min_score = std.math.nan(f32);
    try std.testing.expectError(error.InvalidDuplicateSettings, store.findDuplicates(view, &region, bad));

    var small = try store.openViewWithBudget(3);
    defer store.closeView(&small) catch {};
    try std.testing.expectError(error.BudgetExhausted, store.findDuplicates(small, &region, settings));
    try store.closeView(&view);
    try std.testing.expectError(error.ClosedView, store.findDuplicates(view, &region, settings));
}

test "consolidation merges scored duplicates with provenance defers chained pairs and replays" {
    const allocator = std.testing.allocator;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const region = [_]ObjectId{ 1, 10, 11, 12, 20, 21, 30, 31 };
    var first_provenance: ProvenanceId = 0;
    {
        var store = try KernelStore.openDurable(allocator, tmp.dir, "journal");
        defer store.deinit();
        const tx = try store.begin();
        _ = try store.putObject(tx, 1, "feline", "", 1);
        _ = try store.putObject(tx, 10, "Tiger", "", 0.8);
        _ = try store.putObject(tx, 11, "tiger", "", 0.9);
        _ = try store.putObject(tx, 12, "TIGER", "", 0.95);
        _ = try store.putObject(tx, 20, "lion", "", 0.9);
        _ = try store.putObject(tx, 21, "Lion", "", 0.7);
        _ = try store.putObject(tx, 30, "cat", "", 1);
        _ = try store.putObject(tx, 31, "cat", "", 1);
        for ([_]ObjectId{ 10, 11, 12, 20, 21, 30 }) |id| _ = try store.link(tx, id, 1, REL_IS_A, 1, 1);
        _ = try store.link(tx, 31, 30, REL_IS_A, 1, 1);
        _ = try store.link(tx, 10, 21, REL_SIMILAR_TO, 1, 1);
        for ([_]ObjectId{ 10, 11, 12 }) |id| try store.setProperty(tx, id, "legs", "4", 1);
        for ([_]ObjectId{ 10, 11 }) |id| try store.setProperty(tx, id, "stripes", "true", 1);
        for ([_]ObjectId{ 20, 21 }) |id| try store.setProperty(tx, id, "mane", "true", 1);
        _ = try store.commit(tx);

        var first = try store.consolidateRegion(&region, unit_duplicate_settings, .{});
        defer first.deinit(allocator);
        try std.testing.expectEqual(@as(?Epoch, 2), first.epoch);
        try std.testing.expectEqual(@as(usize, 4), first.candidates);
        try std.testing.expect(first.compaction == .disabled);
        try std.testing.expectEqual(@as(usize, 2), first.merges.items.len);
        try expectCandidate(first.merges.items[0].candidate, 10, 11, 2.9, 2, 0);
        try std.testing.expectEqual(@as(usize, 2), first.merges.items[0].report.copied_properties);
        try expectCandidate(first.merges.items[1].candidate, 21, 20, 2.9, 1, 0);
        try std.testing.expectEqual(@as(usize, 2), first.skipped.items.len);
        try expectCandidate(first.skipped.items[0].candidate, 10, 12, 2.9, 1, 0);
        try expectCandidate(first.skipped.items[1].candidate, 11, 12, 2.9, 1, 0);
        for (first.skipped.items) |skipped| try std.testing.expectEqual(@as(anyerror, error.MergeDeferred), skipped.reason);
        first_provenance = first.merges.items[0].provenance;

        var view = try store.openView();
        defer store.closeView(&view) catch {};
        const record = (try store.getProvenance(view, first_provenance)).?;
        try std.testing.expectEqualStrings(consolidation_source, record.source);
        try std.testing.expectEqualStrings(
            "merged 10 into 11: score 2.900, name 0.90, parent overlap 1.000, agreeing keys 2, conflicting keys 0",
            record.detail,
        );
        try std.testing.expectEqual(@as(ObjectId, 11), (try store.getObject(view, 10)).id);
        var similar = try store.neighbors(view, 11, REL_SIMILAR_TO);
        defer similar.deinit(allocator);
        try std.testing.expectEqual(@as(usize, 1), similar.items.len);
        try std.testing.expectEqual(@as(ObjectId, 20), similar.items[0].target);
        try store.closeView(&view);

        var second = try store.consolidateRegion(&region, unit_duplicate_settings, .{
            .compaction = .{ .delta_fraction = 0, .delta_cap = 1, .max_rows = 100 },
        });
        defer second.deinit(allocator);
        try std.testing.expectEqual(@as(?Epoch, 3), second.epoch);
        try std.testing.expectEqual(@as(usize, 1), second.candidates);
        try std.testing.expectEqual(@as(usize, 1), second.merges.items.len);
        try expectCandidate(second.merges.items[0].candidate, 11, 12, 2.9, 1, 0);
        try std.testing.expectEqual(@as(usize, 0), second.skipped.items.len);
        try std.testing.expectEqual(@as(Epoch, 4), second.compaction.compacted.epoch);

        var third = try store.consolidateRegion(&region, unit_duplicate_settings, .{});
        defer third.deinit(allocator);
        try std.testing.expectEqual(@as(?Epoch, null), third.epoch);
        try std.testing.expectEqual(@as(usize, 0), third.candidates);
        try std.testing.expectEqual(@as(Epoch, 4), store.epoch);
        try std.testing.expectEqual(@as(?u64, null), store.active_transaction);
    }
    var store = try KernelStore.openDurable(allocator, tmp.dir, "journal");
    defer store.deinit();
    try std.testing.expectEqual(@as(Epoch, 4), store.epoch);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expectEqual(@as(ObjectId, 12), (try store.getObject(view, 10)).id);
    try std.testing.expectEqualStrings(consolidation_source, (try store.getProvenance(view, first_provenance)).?.source);
    var similar = try store.neighbors(view, 12, REL_SIMILAR_TO);
    defer similar.deinit(allocator);
    try std.testing.expectEqual(@as(usize, 1), similar.items.len);
    try std.testing.expectEqual(@as(ObjectId, 20), similar.items[0].target);
    var names = try store.lookupByName(view, "Tiger");
    defer names.deinit(allocator);
    try std.testing.expectEqual(@as(usize, 1), names.items.len);
    try std.testing.expectEqual(@as(ObjectId, 12), names.items[0].id);
    var stripes = (try store.resolveInheritance(view, 12, "stripes", .single)).?;
    defer stripes.deinit(allocator);
    try std.testing.expectEqualStrings("true", stripes.values.items[0].value);
    var cats = try store.lookupByName(view, "cat");
    defer cats.deinit(allocator);
    try std.testing.expectEqual(@as(usize, 2), cats.items.len);
}

test "consolidation reports rejected merges without staging their records" {
    const allocator = std.testing.allocator;
    var store = try KernelStore.init(allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 40, "x", "", 0.5);
    _ = try store.putObject(tx, 41, "x", "", 0.9);
    _ = try store.putObject(tx, 42, "y", "", 0.5);
    _ = try store.putObject(tx, 43, "y", "", 0.9);
    _ = try store.link(tx, 40, 43, REL_IS_A, 1, 1);
    _ = try store.link(tx, 42, 41, REL_IS_A, 1, 1);
    _ = try store.commit(tx);
    const region = [_]ObjectId{ 40, 41, 42, 43 };
    const settings: DuplicateSettings = .{
        .name_weight = 1,
        .parent_weight = 0,
        .property_weight = 0,
        .conflict_penalty = 0,
        .min_score = 0.5,
    };

    tx = try store.begin();
    try std.testing.expectError(error.TransactionInProgress, store.consolidateRegion(&region, settings, .{}));
    try store.rollback(tx);
    try std.testing.expectError(error.InvalidCompactionPolicy, store.consolidateRegion(&region, settings, .{
        .compaction = .{ .delta_fraction = -1, .delta_cap = 0, .max_rows = 1 },
    }));
    try std.testing.expectError(error.BudgetExhausted, store.consolidateRegion(&region, settings, .{
        .view = .{ .operation_budget = 1 },
    }));
    try std.testing.expectEqual(@as(?u64, null), store.active_transaction);
    try std.testing.expectEqual(@as(usize, 0), store.views.count());

    var report = try store.consolidateRegion(&region, settings, .{});
    defer report.deinit(allocator);
    try std.testing.expectEqual(@as(?Epoch, 2), report.epoch);
    try std.testing.expectEqual(@as(usize, 1), report.merges.items.len);
    try expectCandidate(report.merges.items[0].candidate, 40, 41, 1, 0, 0);
    try std.testing.expectEqual(@as(usize, 1), report.skipped.items.len);
    try expectCandidate(report.skipped.items[0].candidate, 42, 43, 1, 0, 0);
    try std.testing.expectEqual(@as(anyerror, error.IsACycle), report.skipped.items[0].reason);
    const provenance = report.merges.items[0].provenance;
    try std.testing.expectEqual(provenance + 1, store.next_provenance);

    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expect((try store.getProvenance(view, provenance)) != null);
    try std.testing.expect((try store.getProvenance(view, provenance + 1)) == null);
    const unmerged = try store.getObject(view, 42);
    try std.testing.expectEqual(@as(ObjectId, 42), unmerged.id);
    try std.testing.expectEqual(Status.active, unmerged.status);
    var parents = try store.neighbors(view, 41, REL_IS_A);
    defer parents.deinit(allocator);
    try std.testing.expectEqual(@as(usize, 1), parents.items.len);
    try std.testing.expectEqual(@as(ObjectId, 43), parents.items[0].target);
    var none = try store.neighbors(view, 43, REL_IS_A);
    defer none.deinit(allocator);
    try std.testing.expectEqual(@as(usize, 0), none.items.len);
}

test "consolidation allocation failures leave the journal and store unchanged" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const region = [_]ObjectId{ 1, 10, 11 };
    {
        var failing = std.testing.FailingAllocator.init(std.testing.allocator, .{});
        var store = try KernelStore.openDurable(failing.allocator(), tmp.dir, "journal");
        defer store.deinit();
        const tx = try store.begin();
        _ = try store.putObject(tx, 1, "feline", "", 1);
        _ = try store.putObject(tx, 10, "Tiger", "", 0.8);
        _ = try store.putObject(tx, 11, "tiger", "", 0.9);
        for ([_]ObjectId{ 10, 11 }) |id| {
            _ = try store.link(tx, id, 1, REL_IS_A, 1, 1);
            try store.setProperty(tx, id, "legs", "4", 1);
        }
        _ = try store.commit(tx);
        const journal_size = try store.journal_file.?.getEndPos();
        var failures: usize = 0;
        while (true) : (failures += 1) {
            if (failures > 2000) return error.TestUnexpectedResult;
            failing.fail_index = failing.alloc_index + failures;
            var report = store.consolidateRegion(&region, unit_duplicate_settings, .{}) catch |err| {
                failing.fail_index = std.math.maxInt(usize);
                try std.testing.expectEqual(error.OutOfMemory, err);
                try std.testing.expectEqual(@as(Epoch, 1), store.epoch);
                try std.testing.expectEqual(journal_size, try store.journal_file.?.getEndPos());
                try std.testing.expectEqual(@as(?u64, null), store.active_transaction);
                try std.testing.expectEqual(@as(usize, 0), store.views.count());
                try std.testing.expectEqual(@as(usize, 0), store.pending_objects.items.len);
                try std.testing.expectEqual(@as(usize, 0), store.pending_edges.items.len);
                try std.testing.expectEqual(@as(usize, 0), store.pending_properties.items.len);
                try std.testing.expectEqual(@as(usize, 0), store.pending_provenance.items.len);
                continue;
            };
            defer report.deinit(failing.allocator());
            failing.fail_index = std.math.maxInt(usize);
            try std.testing.expectEqual(@as(usize, 1), report.merges.items.len);
            break;
        }
        try std.testing.expect(failures > 5);
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    try std.testing.expectEqual(@as(Epoch, 2), store.epoch);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    try std.testing.expectEqual(@as(ObjectId, 11), (try store.getObject(view, 10)).id);
}

const unit_goal_budget: GoalBudget = .{ .depth = 4, .breadth = 8, .time_ms = 1000 };
const legs_plan: ConclusionPlan = .{ .kind = .property_value, .subject = 2, .key = "legs", .value = "4" };
const cat_is_animal: ConclusionPlan = .{ .kind = .is_a, .subject = 2, .target = 1 };
const legs_dependencies = [_]Dependency{
    .{ .kind = .object, .id = 2 },
    .{ .kind = .property, .id = 2, .key = "legs" },
};

fn exactConfidence(value: f32) ConclusionConfidence {
    return .{ .value = value };
}

/// Epoch 1: animal (1), cat (2), cat is-a animal, and cat.legs = 4.
fn conclusionFixture(store: *KernelStore) !EdgeId {
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "animal", "", 1);
    _ = try store.putObject(tx, 2, "cat", "", 1);
    const edge = try store.link(tx, 2, 1, REL_IS_A, 1, 0.9);
    try store.setProperty(tx, 2, "legs", "4", 0.9);
    _ = try store.commit(tx);
    return edge;
}

fn expectConclusion(
    store: *KernelStore,
    view: View,
    id: ConclusionId,
    version: u32,
    status: ConclusionStatus,
    freshness: Freshness,
) !ConclusionRecord {
    const found = (try store.getConclusion(view, id)) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(version, found.record.version);
    try std.testing.expectEqual(status, found.record.status);
    try std.testing.expectEqual(freshness, found.freshness);
    try std.testing.expectEqual(freshness == .stale, found.record.stale);
    return found.record;
}

fn expectConclusionCommitError(store: *KernelStore, expected: anyerror, input: ConclusionInput) !void {
    const tx = try store.begin();
    _ = try store.putConclusion(tx, input);
    try std.testing.expectError(expected, store.commit(tx));
    try store.rollback(tx);
}

test "conclusion commits require complete live and accepted dependency records" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const edge = try conclusionFixture(&store);
    {
        const tx = try store.begin();
        _ = try store.putObject(tx, 3, "kitty", "", 1);
        _ = try store.commit(tx);
    }
    const next = store.next_conclusion;
    {
        const tx = try store.begin();
        try std.testing.expectError(error.DependencyCycle, store.putConclusion(tx, .{
            .statement = "cat has four legs",
            .plan = legs_plan,
            .confidence = exactConfidence(0.9),
            .dependencies = &.{.{ .kind = .conclusion, .id = next }},
        }));
        try std.testing.expectError(error.DependencyNotFound, store.putConclusion(tx, .{
            .statement = "cat has four legs",
            .plan = legs_plan,
            .confidence = exactConfidence(0.9),
            .dependencies = &.{.{ .kind = .conclusion, .id = next + 5 }},
        }));
        try std.testing.expectError(error.InvalidDependency, store.putConclusion(tx, .{
            .statement = "cat has four legs",
            .plan = legs_plan,
            .confidence = exactConfidence(0.9),
            .dependencies = &.{ legs_dependencies[0], legs_dependencies[0] },
        }));
        try std.testing.expectError(error.ContestedDependency, store.putConclusion(tx, .{
            .statement = "cat has four legs",
            .plan = legs_plan,
            .status = .accepted,
            .confidence = .{ .form = .contested, .value = 0, .alternatives = &.{ 0.6, 0.4 } },
            .dependencies = &legs_dependencies,
        }));
        try std.testing.expectEqual(next, store.next_conclusion);
        try std.testing.expectEqual(@as(usize, 0), store.pending_conclusions.items.len);
        try store.rollback(tx);
    }
    try expectConclusionCommitError(&store, error.IncompleteDependencies, .{
        .statement = "cat has four legs",
        .plan = legs_plan,
        .status = .accepted,
        .confidence = exactConfidence(0.9),
        .dependencies = &.{},
    });
    try expectConclusionCommitError(&store, error.IncompleteDependencies, .{
        .statement = "cat has four legs",
        .plan = legs_plan,
        .status = .accepted,
        .confidence = exactConfidence(0.9),
        .dependencies = &.{.{ .kind = .object, .id = 2 }},
    });
    try expectConclusionCommitError(&store, error.IncompleteDependencies, .{
        .statement = "a cat is an animal",
        .plan = cat_is_animal,
        .status = .accepted,
        .confidence = exactConfidence(0.9),
        .dependencies = &.{ .{ .kind = .object, .id = 2 }, .{ .kind = .edge, .id = edge } },
    });
    try expectConclusionCommitError(&store, error.DependencyNotFound, .{
        .statement = "cat is grey",
        .plan = .{ .kind = .property_value, .subject = 2, .key = "color", .value = "grey" },
        .confidence = exactConfidence(0.5),
        .dependencies = &.{.{ .kind = .property, .id = 2, .key = "color" }},
    });
    try expectConclusionCommitError(&store, error.DependencyNotFound, .{
        .statement = "a missing object",
        .plan = legs_plan,
        .confidence = exactConfidence(0.5),
        .dependencies = &.{.{ .kind = .object, .id = 99 }},
    });
    {
        // The edge is unlinked by the transaction that records the conclusion.
        const tx = try store.begin();
        try store.unlink(tx, edge);
        _ = try store.putConclusion(tx, .{
            .statement = "a cat is an animal",
            .plan = cat_is_animal,
            .confidence = exactConfidence(0.9),
            .dependencies = &.{.{ .kind = .edge, .id = edge }},
        });
        try std.testing.expectError(error.DependencyWithdrawn, store.commit(tx));
        try store.rollback(tx);
    }
    {
        const tx = try store.begin();
        _ = try store.mergeObject(tx, 3, 2);
        _ = try store.putConclusion(tx, .{
            .statement = "kitty has four legs",
            .plan = .{ .kind = .property_value, .subject = 3, .key = "legs", .value = "4" },
            .confidence = exactConfidence(0.9),
            .dependencies = &.{.{ .kind = .object, .id = 3 }},
        });
        try std.testing.expectError(error.DependencyWithdrawn, store.commit(tx));
        try store.rollback(tx);
    }
    const tx = try store.begin();
    const proposed = try store.putConclusion(tx, .{
        .statement = "cat has four legs",
        .plan = legs_plan,
        .confidence = exactConfidence(0.9),
        .dependencies = &legs_dependencies,
    });
    _ = try store.commit(tx);
    const is_a_dependencies = [_]Dependency{
        .{ .kind = .object, .id = 2 },
        .{ .kind = .object, .id = 1 },
        .{ .kind = .conclusion, .id = proposed },
    };
    try expectConclusionCommitError(&store, error.UnacceptedDependency, .{
        .statement = "a four-legged cat is an animal",
        .plan = cat_is_animal,
        .status = .accepted,
        .confidence = exactConfidence(0.8),
        .dependencies = &is_a_dependencies,
    });
    {
        const accept = try store.begin();
        try store.acceptConclusion(accept, proposed);
        try std.testing.expectError(error.InvalidStatusTransition, store.acceptConclusion(accept, proposed));
        _ = try store.putConclusion(accept, .{
            .statement = "a four-legged cat is an animal",
            .plan = cat_is_animal,
            .status = .accepted,
            .confidence = exactConfidence(0.8),
            .dependencies = &is_a_dependencies,
        });
        _ = try store.commit(accept);
    }
    {
        const retire = try store.begin();
        try store.retireConclusion(retire, proposed, "superseded by a survey");
        _ = try store.commit(retire);
    }
    try expectConclusionCommitError(&store, error.DependencyWithdrawn, .{
        .statement = "cats walk",
        .plan = legs_plan,
        .confidence = exactConfidence(0.5),
        .dependencies = &.{.{ .kind = .conclusion, .id = proposed }},
    });
}

test "stale marks pass upward transitively while pinned views keep earlier versions" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    _ = try conclusionFixture(&store);
    var tx = try store.begin();
    const legs = try store.putConclusion(tx, .{
        .statement = "cat has four legs",
        .plan = legs_plan,
        .status = .accepted,
        .confidence = exactConfidence(0.9),
        .dependencies = &legs_dependencies,
    });
    const quadruped = try store.putConclusion(tx, .{
        .statement = "cats are quadrupeds",
        .plan = legs_plan,
        .confidence = exactConfidence(0.95),
        .dependencies = &legs_dependencies,
    });
    const animal = try store.putConclusion(tx, .{
        .statement = "a four-legged cat is an animal",
        .plan = cat_is_animal,
        .status = .accepted,
        .confidence = exactConfidence(0.8),
        .dependencies = &.{ .{ .kind = .object, .id = 2 }, .{ .kind = .object, .id = 1 }, .{ .kind = .conclusion, .id = legs } },
    });
    const walks = try store.putConclusion(tx, .{
        .statement = "cats walk on four legs",
        .plan = legs_plan,
        .confidence = exactConfidence(0.5),
        .dependencies = &.{.{ .kind = .conclusion, .id = animal }},
    });
    const unrelated = try store.putConclusion(tx, .{
        .statement = "animals are living things",
        .plan = .{ .kind = .property_value, .subject = 1, .key = "kind", .value = "living" },
        .confidence = exactConfidence(0.7),
        .dependencies = &.{.{ .kind = .object, .id = 1 }},
    });
    _ = try store.commit(tx);
    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};

    tx = try store.begin();
    try store.setProperty(tx, 2, "legs", "3", 0.6);
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch {};

    _ = try expectConclusion(&store, pinned, legs, 1, .accepted, .current);
    _ = try expectConclusion(&store, pinned, walks, 1, .proposed, .current);
    _ = try expectConclusion(&store, view, legs, 2, .accepted, .stale);
    _ = try expectConclusion(&store, view, quadruped, 2, .proposed, .stale);
    _ = try expectConclusion(&store, view, animal, 2, .accepted, .stale);
    _ = try expectConclusion(&store, view, walks, 2, .proposed, .stale);
    _ = try expectConclusion(&store, view, unrelated, 1, .proposed, .current);

    var current = try store.listConclusions(view, .{});
    defer current.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), current.items.len);
    try std.testing.expectEqual(unrelated, current.items[0].record.id);
    var everything = try store.listConclusions(view, .{ .include_stale = true });
    defer everything.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 5), everything.items.len);
    var earlier = try store.listConclusions(pinned, .{});
    defer earlier.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 5), earlier.items.len);
    for (earlier.items) |item| try std.testing.expectEqual(Freshness.current, item.freshness);

    var queue = try store.staleQueue(view);
    defer queue.deinit(std.testing.allocator);
    const expected = [_]StaleEntry{
        .{ .id = quadruped, .depth = 0, .confidence = 0.95 },
        .{ .id = legs, .depth = 0, .confidence = 0.9 },
        .{ .id = animal, .depth = 1, .confidence = 0.8 },
        .{ .id = walks, .depth = 2, .confidence = 0.5 },
    };
    try std.testing.expectEqual(expected.len, queue.items.len);
    for (expected, queue.items) |want, got| try std.testing.expectEqual(want, got);

    // A conclusion that is already stale is not marked again.
    tx = try store.begin();
    try store.setProperty(tx, 2, "legs", "4", 0.9);
    try std.testing.expectError(error.StaleConclusion, store.acceptConclusion(tx, walks));
    try std.testing.expectError(error.StaleDependency, store.putConclusion(tx, .{
        .statement = "cats run",
        .plan = legs_plan,
        .confidence = exactConfidence(0.5),
        .dependencies = &.{.{ .kind = .conclusion, .id = legs }},
    }));
    // A conclusion recorded with a change to its own dependency is stale once committed.
    const same = try store.putConclusion(tx, .{
        .statement = "animals are counted",
        .plan = .{ .kind = .property_value, .subject = 1, .key = "count", .value = "many" },
        .confidence = exactConfidence(0.4),
        .dependencies = &.{.{ .kind = .object, .id = 1 }},
    });
    _ = try store.putObject(tx, 1, "animal", "a living thing", 1);
    _ = try store.commit(tx);
    var later = try store.openView();
    defer store.closeView(&later) catch {};
    _ = try expectConclusion(&store, later, legs, 2, .accepted, .stale);
    _ = try expectConclusion(&store, later, walks, 2, .proposed, .stale);
    _ = try expectConclusion(&store, later, same, 1, .proposed, .stale);
    _ = try expectConclusion(&store, later, unrelated, 2, .proposed, .stale);
    _ = try expectConclusion(&store, view, unrelated, 1, .proposed, .current);

    const copy = later;
    try store.closeView(&later);
    try std.testing.expectError(error.ClosedView, store.getConclusion(later, legs));
    try std.testing.expectError(error.InvalidView, store.getConclusion(copy, legs));
    try std.testing.expectError(error.InvalidView, store.listConclusions(copy, .{}));
    try std.testing.expectError(error.InvalidView, store.staleQueue(copy));
    try std.testing.expectError(error.InvalidView, store.getGoal(copy, 1));
    try std.testing.expectError(error.InvalidView, store.getRun(copy, 1));
    try std.testing.expectError(error.InvalidView, store.resumeRun(copy, 1));
}

test "usage orders the stale queue behind dependencies and returns from the sidecar" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var base: ConclusionId = 0;
    var top: ConclusionId = 0;
    var high: ConclusionId = 0;
    var other: ConclusionId = 0;
    var journal_size: u64 = 0;
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        _ = try conclusionFixture(&store);
        var tx = try store.begin();
        base = try store.putConclusion(tx, .{
            .statement = "cat has four legs",
            .plan = legs_plan,
            .status = .accepted,
            .confidence = exactConfidence(0.6),
            .dependencies = &legs_dependencies,
        });
        top = try store.putConclusion(tx, .{
            .statement = "a four-legged cat is an animal",
            .plan = cat_is_animal,
            .confidence = exactConfidence(0.7),
            .dependencies = &.{ .{ .kind = .object, .id = 2 }, .{ .kind = .object, .id = 1 }, .{ .kind = .conclusion, .id = base } },
        });
        high = try store.putConclusion(tx, .{
            .statement = "cats are quadrupeds",
            .plan = legs_plan,
            .confidence = exactConfidence(0.95),
            .dependencies = &legs_dependencies,
        });
        _ = try store.commit(tx);
        var before = try store.openView();
        defer store.closeView(&before) catch {};
        tx = try store.begin();
        other = try store.putConclusion(tx, .{
            .statement = "cats stand on four legs",
            .plan = .{ .kind = .property_value, .subject = 2, .key = "legs", .value = "3" },
            .confidence = exactConfidence(0.9),
            .dependencies = &legs_dependencies,
        });
        _ = try store.commit(tx);
        tx = try store.begin();
        try store.setProperty(tx, 2, "legs", "3", 0.95);
        _ = try store.commit(tx);
        var view = try store.openView();
        defer store.closeView(&view) catch {};

        // Without usage, confidence orders the ready conclusions, and a dependent waits
        // for its dependency even when its own confidence is higher.
        var unused = try store.staleQueue(view);
        defer unused.deinit(std.testing.allocator);
        const by_confidence = [_]ConclusionId{ high, other, base, top };
        for (by_confidence, unused.items) |want, got| try std.testing.expectEqual(want, got.id);

        // The question matches whatever value a plan recorded; stale ones are labeled.
        var legs_question = try store.findConclusions(view, .{ .kind = .property_value, .subject = 2, .key = "legs" });
        defer legs_question.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 3), legs_question.items.len);
        for (legs_question.items, [_]ConclusionId{ base, high, other }) |item, id| {
            try std.testing.expectEqual(id, item.record.id);
            try std.testing.expectEqual(Freshness.stale, item.freshness);
        }
        var earlier = try store.findConclusions(before, .{ .kind = .property_value, .subject = 2, .key = "legs" });
        defer earlier.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 2), earlier.items.len);
        for (earlier.items) |item| try std.testing.expectEqual(Freshness.current, item.freshness);
        var none = try store.findConclusions(view, .{ .kind = .is_a, .subject = 2, .target = 2 });
        defer none.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 0), none.items.len);

        journal_size = try store.journal_file.?.getEndPos();
        for (0..3) |_| try store.recordConclusionUse(view, top);
        try store.recordConclusionUse(view, other);
        try std.testing.expectEqual(journal_size, try store.journal_file.?.getEndPos());
        try std.testing.expectError(error.ConclusionNotFound, store.recordConclusionUse(before, other));
        try std.testing.expectError(error.ConclusionNotFound, store.recordConclusionUse(view, 99));
        try std.testing.expectEqual(ConclusionUsage{ .uses = 3, .last_epoch = view.epoch }, store.conclusion_usage.get(top).?);

        // The most used dependent lifts its dependency, which still goes first.
        var used = try store.staleQueue(view);
        defer used.deinit(std.testing.allocator);
        const expected = [_]StaleEntry{
            .{ .id = base, .depth = 0, .confidence = 0.6, .uses = 0, .demand = 3 },
            .{ .id = top, .depth = 1, .confidence = 0.7, .uses = 3, .demand = 3 },
            .{ .id = other, .depth = 0, .confidence = 0.9, .uses = 1, .demand = 1 },
            .{ .id = high, .depth = 0, .confidence = 0.95, .uses = 0, .demand = 0 },
        };
        try std.testing.expectEqual(expected.len, used.items.len);
        for (expected, used.items) |want, got| try std.testing.expectEqual(want, got);

        // Counting a use is not a write: the pinned view and the journal are unchanged.
        var pinned = try store.findConclusions(before, .{ .kind = .is_a, .subject = 2, .target = 1 });
        defer pinned.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 1), pinned.items.len);
        try std.testing.expectEqual(@as(u32, 1), pinned.items[0].record.version);
        const copy = view;
        try store.closeView(&view);
        try std.testing.expectError(error.ClosedView, store.recordConclusionUse(view, top));
        try std.testing.expectError(error.InvalidView, store.findConclusions(copy, .{ .kind = .is_a, .subject = 2, .target = 1 }));
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    try std.testing.expectEqual(journal_size, try store.journal_file.?.getEndPos());
    try std.testing.expectEqual(ConclusionUsage{ .uses = 3, .last_epoch = store.epoch }, store.conclusion_usage.get(top).?);
    try std.testing.expectEqual(ConclusionUsage{ .uses = 1, .last_epoch = store.epoch }, store.conclusion_usage.get(other).?);
    try std.testing.expect(store.conclusion_usage.get(high) == null);
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    var queue = try store.staleQueue(view);
    defer queue.deinit(std.testing.allocator);
    const restored = [_]StaleEntry{
        .{ .id = base, .depth = 0, .confidence = 0.6, .uses = 0, .demand = 3 },
        .{ .id = top, .depth = 1, .confidence = 0.7, .uses = 3, .demand = 3 },
        .{ .id = other, .depth = 0, .confidence = 0.9, .uses = 1, .demand = 1 },
        .{ .id = high, .depth = 0, .confidence = 0.95, .uses = 0, .demand = 0 },
    };
    try std.testing.expectEqual(restored.len, queue.items.len);
    for (restored, queue.items) |want, got| try std.testing.expectEqual(want, got);
    _ = try expectConclusion(&store, view, top, 2, .proposed, .stale);
}

test "stale marking counts outgoing edges removals and property keys but not incoming edges" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const edge = try conclusionFixture(&store);
    var tx = try store.begin();
    _ = try store.putObject(tx, 3, "pet", "", 1);
    try store.setProperty(tx, 2, "color", "grey", 0.8);
    _ = try store.commit(tx);
    tx = try store.begin();
    const plan: ConclusionPlan = .{ .kind = .is_a, .subject = 2, .target = 1 };
    var ids: [6]ConclusionId = undefined;
    const dependencies = [_]Dependency{
        .{ .kind = .outgoing, .id = 1 },
        .{ .kind = .outgoing, .id = 2 },
        .{ .kind = .edge, .id = edge },
        .{ .kind = .property, .id = 2, .key = "color" },
        .{ .kind = .property, .id = 2, .key = "legs" },
        .{ .kind = .object, .id = 2 },
    };
    for (&ids, dependencies) |*id, dependency| {
        id.* = try store.putConclusion(tx, .{
            .statement = "a cat is an animal",
            .plan = plan,
            .confidence = exactConfidence(0.5),
            .dependencies = &.{dependency},
        });
    }
    _ = try store.commit(tx);

    const Step = struct { stale: [6]bool };
    const steps = [_]Step{
        .{ .stale = .{ false, false, false, false, false, false } },
        .{ .stale = .{ false, false, false, true, false, false } },
        .{ .stale = .{ false, true, false, true, false, false } },
        .{ .stale = .{ false, true, true, true, false, false } },
    };
    for (steps, 0..) |step, index| {
        tx = try store.begin();
        switch (index) {
            0 => _ = try store.link(tx, 3, 1, REL_IS_A, 1, 1),
            1 => try store.setProperty(tx, 2, "color", "black", 0.9),
            2 => _ = try store.link(tx, 2, 3, REL_IS_A, 1, 1),
            else => try store.unlink(tx, edge),
        }
        _ = try store.commit(tx);
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        for (ids, step.stale) |id, stale| {
            const found = (try store.getConclusion(view, id)).?;
            try std.testing.expectEqual(stale, found.record.stale);
        }
    }
}

test "re-evaluation clears stale flags passes changes upward and demotes contested conclusions" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    _ = try conclusionFixture(&store);
    var tx = try store.begin();
    const base = try store.putConclusion(tx, .{
        .statement = "cat has four legs",
        .plan = legs_plan,
        .status = .accepted,
        .confidence = exactConfidence(0.9),
        .dependencies = &legs_dependencies,
    });
    const middle = try store.putConclusion(tx, .{
        .statement = "a four-legged cat is an animal",
        .plan = cat_is_animal,
        .status = .accepted,
        .confidence = exactConfidence(0.8),
        .dependencies = &.{ .{ .kind = .object, .id = 2 }, .{ .kind = .object, .id = 1 }, .{ .kind = .conclusion, .id = base } },
    });
    const top = try store.putConclusion(tx, .{
        .statement = "cats walk on four legs",
        .plan = legs_plan,
        .confidence = exactConfidence(0.5),
        .dependencies = &.{.{ .kind = .conclusion, .id = middle }},
    });
    _ = try store.commit(tx);
    tx = try store.begin();
    try store.setProperty(tx, 2, "legs", "3", 0.6);
    _ = try store.commit(tx);

    // Dependencies are re-evaluated first; the queue order allows one transaction.
    tx = try store.begin();
    try std.testing.expectError(error.StaleDependency, store.applyReevaluation(tx, middle, .unchanged));
    try store.applyReevaluation(tx, base, .unchanged);
    try store.applyReevaluation(tx, middle, .{ .changed = exactConfidence(0.7) });
    _ = try store.commit(tx);
    {
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        _ = try expectConclusion(&store, view, base, 3, .accepted, .current);
        const record = try expectConclusion(&store, view, middle, 3, .accepted, .current);
        try std.testing.expectEqual(@as(f32, 0.7), record.confidence.value);
        _ = try expectConclusion(&store, view, top, 2, .proposed, .stale);
    }
    tx = try store.begin();
    try store.applyReevaluation(tx, top, .unchanged);
    _ = try store.commit(tx);

    // A changed result passes the mark to every dependent.
    tx = try store.begin();
    try store.applyReevaluation(tx, base, .{ .changed = exactConfidence(0.6) });
    _ = try store.commit(tx);
    {
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        _ = try expectConclusion(&store, view, base, 4, .accepted, .current);
        _ = try expectConclusion(&store, view, middle, 4, .accepted, .stale);
        _ = try expectConclusion(&store, view, top, 4, .proposed, .stale);
    }

    tx = try store.begin();
    try std.testing.expectError(error.InvalidConclusion, store.applyReevaluation(tx, top, .{
        .failed = .{ .reason = "cannot accept a failure", .status = .accepted },
    }));
    try store.applyReevaluation(tx, middle, .{ .failed = .{ .reason = "the plan no longer holds" } });
    try store.applyReevaluation(tx, top, .{ .failed = .{ .reason = "withdrawn", .status = .retired } });
    try std.testing.expectError(error.ConclusionRetired, store.applyReevaluation(tx, top, .unchanged));
    try std.testing.expectError(error.ConclusionRetired, store.retireConclusion(tx, top, "again"));
    try std.testing.expectError(error.ConclusionRetired, store.acceptConclusion(tx, top));
    try std.testing.expectError(error.InvalidStatusTransition, store.acceptConclusion(tx, base));
    _ = try store.commit(tx);
    {
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        const demoted = try expectConclusion(&store, view, middle, 5, .proposed, .current);
        try std.testing.expectEqualStrings("the plan no longer holds", demoted.reason.?);
        _ = try expectConclusion(&store, view, top, 5, .retired, .current);
        var listed = try store.listConclusions(view, .{});
        defer listed.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 2), listed.items.len);
        var with_retired = try store.listConclusions(view, .{ .include_retired = true });
        defer with_retired.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 3), with_retired.items.len);
    }

    // A contested result demotes an accepted conclusion, and the flag passes upward.
    tx = try store.begin();
    const lower = try store.putConclusion(tx, .{
        .statement = "cat has three legs",
        .plan = .{ .kind = .property_value, .subject = 2, .key = "legs", .value = "3" },
        .status = .accepted,
        .confidence = exactConfidence(0.8),
        .dependencies = &legs_dependencies,
    });
    const upper = try store.putConclusion(tx, .{
        .statement = "a three-legged cat is an animal",
        .plan = cat_is_animal,
        .status = .accepted,
        .confidence = exactConfidence(0.7),
        .dependencies = &.{ .{ .kind = .object, .id = 2 }, .{ .kind = .object, .id = 1 }, .{ .kind = .conclusion, .id = lower } },
    });
    _ = try store.commit(tx);
    tx = try store.begin();
    try store.applyReevaluation(tx, lower, .{
        .changed = .{ .form = .contested, .value = 0, .alternatives = &.{ 0.6, 0.4 } },
    });
    _ = try store.commit(tx);
    tx = try store.begin();
    try store.applyReevaluation(tx, upper, .unchanged);
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const contested = try expectConclusion(&store, view, lower, 2, .proposed, .current);
    try std.testing.expect(contested.contested_dependent);
    try std.testing.expectEqualStrings(conclusions.contested_demotion_reason, contested.reason.?);
    try std.testing.expectEqualSlices(f32, &.{ 0.6, 0.4 }, contested.confidence.alternatives);
    const dependent = try expectConclusion(&store, view, upper, 3, .proposed, .current);
    try std.testing.expect(dependent.contested_dependent);
    try std.testing.expectEqualStrings(conclusions.contested_demotion_reason, dependent.reason.?);
    tx = try store.begin();
    try std.testing.expectError(error.ContestedDependency, store.acceptConclusion(tx, upper));
    try store.rollback(tx);
}

test "conclusions goals and runs roll back together and replay from the journal" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const seed: u64 = 0xDEADBEEFCAFEF00D;
    var expected_draw: u64 = 0;
    var run_id: RunId = 0;
    var goal_id: GoalId = 0;
    var tail_goal: GoalId = 0;
    var tail_conclusion: ConclusionId = 0;
    var legs: ConclusionId = 0;
    var animal: ConclusionId = 0;
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        _ = try conclusionFixture(&store);
        var tx = try store.begin();
        goal_id = try store.putGoal(tx, .{
            .goal_type = .answer,
            .request = "how many legs does a cat have",
            .criterion = "a count with its source",
            .budget = unit_goal_budget,
            .mode = selectMode(.{ .explicit = .factual }).selected,
        });
        legs = try store.putConclusion(tx, .{
            .statement = "cat has four legs",
            .plan = legs_plan,
            .status = .accepted,
            .confidence = exactConfidence(0.9),
            .goal = goal_id,
            .dependencies = &legs_dependencies,
        });
        animal = try store.putConclusion(tx, .{
            .statement = "a four-legged cat is an animal",
            .plan = cat_is_animal,
            .confidence = .{ .form = .interval, .value = 0.6, .upper = 0.8 },
            .goal = goal_id,
            .dependencies = &.{ .{ .kind = .object, .id = 2 }, .{ .kind = .object, .id = 1 }, .{ .kind = .conclusion, .id = legs } },
        });
        _ = try store.commit(tx);

        var run = try store.startRun(goal_id, seed);
        defer run.deinit();
        run_id = run.id;
        for (0..3) |_| _ = try run.next("dedup");
        _ = try run.next("sample");
        tx = try store.begin();
        try store.recordRun(tx, &run);
        _ = try store.commit(tx);
        expected_draw = try run.next("dedup");

        tx = try store.begin();
        const dropped_goal = try store.putGoal(tx, .{
            .goal_type = .explain,
            .request = "why do cats purr",
            .criterion = "a cited mechanism",
            .budget = unit_goal_budget,
            .mode = selectMode(.{}).selected,
        });
        const dropped = try store.putConclusion(tx, .{
            .statement = "cats purr",
            .plan = legs_plan,
            .confidence = exactConfidence(0.5),
            .dependencies = &.{.{ .kind = .object, .id = 2 }},
        });
        try store.recordRun(tx, &run);
        try store.rollback(tx);
        try std.testing.expectEqual(@as(usize, 0), store.pending_goals.items.len);
        try std.testing.expectEqual(@as(usize, 0), store.pending_runs.items.len);
        try std.testing.expectEqual(@as(usize, 0), store.pending_conclusions.items.len);
        {
            var view = try store.openView();
            defer store.closeView(&view) catch {};
            try std.testing.expect((try store.getGoal(view, dropped_goal)) == null);
            try std.testing.expect((try store.getConclusion(view, dropped)) == null);
            try std.testing.expectEqual(@as(u32, 1), (try store.getRun(view, run_id)).?.version);
        }

        tx = try store.begin();
        try store.setProperty(tx, 2, "legs", "3", 0.6);
        _ = try store.commit(tx);
        tx = try store.begin();
        try store.changeGoalMode(tx, goal_id, .brainstorm, "the user asked for ideas");
        _ = try store.commit(tx);

        const unfinished = try store.begin();
        tail_goal = try store.putGoal(unfinished, .{
            .goal_type = .answer,
            .request = "unfinished",
            .criterion = "never committed",
            .budget = unit_goal_budget,
            .mode = selectMode(.{}).selected,
        });
        tail_conclusion = try store.putConclusion(unfinished, .{
            .statement = "unfinished",
            .plan = legs_plan,
            .confidence = exactConfidence(0.5),
            .dependencies = &.{.{ .kind = .object, .id = 1 }},
        });
        var frames: std.ArrayListUnmanaged(u8) = .empty;
        defer frames.deinit(std.testing.allocator);
        try store.appendFrame(&frames, .{ .kind = .begin, .transaction = unfinished.id });
        try store.appendFrame(&frames, .{ .kind = .goal, .transaction = unfinished.id, .goal = store.pending_goals.items[0] });
        try store.appendFrame(&frames, .{
            .kind = .conclusion,
            .transaction = unfinished.id,
            .conclusion = store.pending_conclusions.items[0],
        });
        try store.journal_file.?.writeAll(frames.items);
        try store.journal_file.?.sync();
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    try std.testing.expectEqual(@as(Epoch, 5), store.epoch);
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const goal = (try store.getGoal(view, goal_id)).?;
    try std.testing.expectEqual(@as(u32, 2), goal.version);
    try std.testing.expectEqual(Mode.brainstorm, goal.mode);
    try std.testing.expectEqual(ModeSource.explicit, goal.mode_source);
    try std.testing.expectEqualStrings("the user asked for ideas", goal.mode_change_reason.?);
    try std.testing.expectEqualStrings("how many legs does a cat have", goal.request);
    try std.testing.expect((try store.getGoal(view, tail_goal)) == null);
    try std.testing.expect((try store.getConclusion(view, tail_conclusion)) == null);
    try std.testing.expectEqual(goal_id + 1, store.next_goal);
    try std.testing.expectEqual(animal + 1, store.next_conclusion);
    const legs_record = try expectConclusion(&store, view, legs, 2, .accepted, .stale);
    try std.testing.expectEqual(@as(?u64, goal_id), legs_record.goal);
    const animal_record = try expectConclusion(&store, view, animal, 2, .proposed, .stale);
    try std.testing.expectEqual(@as(?f32, 0.8), animal_record.confidence.upper);
    try std.testing.expectEqual(@as(usize, 3), animal_record.dependencies.len);

    var resumed = (try store.resumeRun(view, run_id)).?;
    defer resumed.deinit();
    try std.testing.expectEqual(seed, resumed.seed);
    try std.testing.expectEqual(@as(u64, 3), resumed.position("dedup"));
    try std.testing.expectEqual(@as(u64, 1), resumed.position("sample"));
    try std.testing.expectEqual(expected_draw, try resumed.next("dedup"));

    // The rebuilt reverse index still marks dependents after replay.
    var tx = try store.begin();
    try store.applyReevaluation(tx, legs, .unchanged);
    _ = try store.commit(tx);
    tx = try store.begin();
    try store.setProperty(tx, 2, "legs", "4", 0.9);
    _ = try store.commit(tx);
    var after = try store.openView();
    defer store.closeView(&after) catch {};
    _ = try expectConclusion(&store, after, legs, 4, .accepted, .stale);
}

test "replay rejects journals whose stale marks differ from the recomputed marks" {
    const Variant = enum { exact, missing, extra };
    for ([_]Variant{ .exact, .missing, .extra }) |variant| {
        var tmp = std.testing.tmpDir(.{});
        defer tmp.cleanup();
        var length: u64 = 0;
        var legs: ConclusionId = 0;
        {
            var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
            defer store.deinit();
            _ = try conclusionFixture(&store);
            var tx = try store.begin();
            legs = try store.putConclusion(tx, .{
                .statement = "cat has four legs",
                .plan = legs_plan,
                .confidence = exactConfidence(0.9),
                .dependencies = &legs_dependencies,
            });
            const other = try store.putConclusion(tx, .{
                .statement = "animals exist",
                .plan = .{ .kind = .property_value, .subject = 1, .key = "kind", .value = "living" },
                .confidence = exactConfidence(0.7),
                .dependencies = &.{.{ .kind = .object, .id = 1 }},
            });
            _ = try store.commit(tx);
            tx = try store.begin();
            try store.setProperty(tx, 2, "legs", "3", 0.6);
            var frames: std.ArrayListUnmanaged(u8) = .empty;
            defer frames.deinit(std.testing.allocator);
            try store.appendFrame(&frames, .{ .kind = .begin, .transaction = tx.id });
            try store.appendFrame(&frames, .{ .kind = .property, .transaction = tx.id, .property = store.pending_properties.items[0] });
            if (variant != .missing)
                try store.appendFrame(&frames, .{ .kind = .stale_mark, .transaction = tx.id, .stale_mark = legs });
            if (variant == .extra)
                try store.appendFrame(&frames, .{ .kind = .stale_mark, .transaction = tx.id, .stale_mark = other });
            try store.appendFrame(&frames, .{ .kind = .commit, .transaction = tx.id, .epoch = store.epoch + 1 });
            try store.rollback(tx);
            try store.journal_file.?.writeAll(frames.items);
            try store.journal_file.?.sync();
            length = try store.journal_file.?.getEndPos();
        }
        if (variant == .exact) {
            var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
            defer store.deinit();
            var view = try store.openView();
            defer store.closeView(&view) catch {};
            _ = try expectConclusion(&store, view, legs, 2, .proposed, .stale);
            continue;
        }
        try std.testing.expectError(error.InvalidJournal, KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal"));
        const file = try tmp.dir.openFile("journal", .{});
        defer file.close();
        try std.testing.expectEqual(length, try file.getEndPos());
    }
}

test "goals record the selected mode and mode changes are explicit versioned events" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    var tx = try store.begin();
    const game = try store.putGoal(tx, .{
        .goal_type = .achieve,
        .request = "run a dragon story",
        .criterion = "the story reaches an ending",
        .budget = unit_goal_budget,
        .mode = selectMode(.{ .explicit = .fiction }).selected,
    });
    const scene = try store.putGoal(tx, .{
        .goal_type = .achieve,
        .request = "describe the dragon",
        .criterion = "one paragraph",
        .parent = game,
        .budget = unit_goal_budget,
        .mode = selectMode(.{ .parent_mode = .fiction }).selected,
    });
    const fact = try store.putGoal(tx, .{
        .goal_type = .answer,
        .request = "how far away is the moon",
        .criterion = "a distance with a source",
        .parent = game,
        .budget = unit_goal_budget,
        .mode = selectMode(.{ .parent_mode = .fiction, .real_world_question = true }).selected,
    });
    try std.testing.expectError(error.InvalidGoal, store.putGoal(tx, .{
        .goal_type = .answer,
        .request = "a child that claims the wrong inherited mode",
        .criterion = "rejected",
        .parent = game,
        .budget = unit_goal_budget,
        .mode = .{ .mode = .factual, .source = .inherited, .confidence = 1 },
    }));
    try std.testing.expectError(error.InvalidGoal, store.putGoal(tx, .{
        .goal_type = .answer,
        .request = "outside a context that is already factual",
        .criterion = "rejected",
        .parent = fact,
        .budget = unit_goal_budget,
        .mode = .{ .mode = .factual, .source = .outside_context, .confidence = 1 },
    }));
    try std.testing.expectError(error.GoalNotFound, store.putGoal(tx, .{
        .goal_type = .answer,
        .request = "a child of a missing goal",
        .criterion = "rejected",
        .parent = 99,
        .budget = unit_goal_budget,
        .mode = selectMode(.{ .parent_mode = .fiction }).selected,
    }));
    const fallback = try store.putGoal(tx, .{
        .goal_type = .answer,
        .request = "what is a cat",
        .criterion = "a definition",
        .budget = unit_goal_budget,
        .mode = selectMode(.{}).selected,
    });
    try std.testing.expectEqual(fallback, fact + 1);
    _ = try store.commit(tx);
    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};

    tx = try store.begin();
    try std.testing.expectError(error.ModeUnchanged, store.changeGoalMode(tx, game, .fiction, "same mode"));
    try std.testing.expectError(error.InvalidGoal, store.changeGoalMode(tx, game, .brainstorm, "  "));
    try std.testing.expectError(error.GoalNotFound, store.changeGoalMode(tx, 99, .brainstorm, "missing"));
    try store.changeGoalMode(tx, game, .brainstorm, "the user asked for ideas");
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch {};

    const before = (try store.getGoal(pinned, game)).?;
    try std.testing.expectEqual(@as(u32, 1), before.version);
    try std.testing.expectEqual(Mode.fiction, before.mode);
    try std.testing.expect(before.mode_change_reason == null);
    const after = (try store.getGoal(view, game)).?;
    try std.testing.expectEqual(@as(u32, 2), after.version);
    try std.testing.expectEqual(Mode.brainstorm, after.mode);
    try std.testing.expectEqual(ModeSource.explicit, after.mode_source);
    try std.testing.expectEqualStrings("the user asked for ideas", after.mode_change_reason.?);
    // A mode change applies to its goal; existing subgoals keep their recorded modes.
    const child = (try store.getGoal(view, scene)).?;
    try std.testing.expectEqual(Mode.fiction, child.mode);
    try std.testing.expectEqual(ModeSource.inherited, child.mode_source);
    const outside = (try store.getGoal(view, fact)).?;
    try std.testing.expectEqual(Mode.factual, outside.mode);
    try std.testing.expectEqual(ModeSource.outside_context, outside.mode_source);
    const default = (try store.getGoal(view, fallback)).?;
    try std.testing.expectEqual(ModeSource.fallback, default.mode_source);
    try std.testing.expect(default.mode_confidence == null);

    tx = try store.begin();
    var changed = after;
    changed.version = 3;
    changed.request = "another story";
    changed.mode = .fiction;
    changed.creation_epoch = 0;
    try std.testing.expectError(error.ImmutableGoalField, store.stageGoal(changed));
    try store.rollback(tx);
}

fn writeSeededRun(dir: std.fs.Dir, path: []const u8, seed: u64) !RunId {
    var store = try KernelStore.openDurable(std.testing.allocator, dir, path);
    defer store.deinit();
    var tx = try store.begin();
    const goal = try store.putGoal(tx, .{
        .goal_type = .predict,
        .request = "roll two dice",
        .criterion = "two faces",
        .budget = unit_goal_budget,
        .mode = selectMode(.{ .explicit = .fiction }).selected,
    });
    _ = try store.commit(tx);
    var run = try store.startRun(goal, seed);
    defer run.deinit();
    for (0..3) |_| _ = try run.next("dice");
    _ = try run.nextFloat("explorer");
    tx = try store.begin();
    try store.recordRun(tx, &run);
    _ = try store.commit(tx);
    return run.id;
}

test "seeded runs resume exactly and give byte-identical journals for the same seed" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const seed: u64 = 0xDEADBEEFCAFEF00D;
    const run_id = try writeSeededRun(tmp.dir, "first", seed);
    _ = try writeSeededRun(tmp.dir, "second", seed);
    _ = try writeSeededRun(tmp.dir, "other", seed +% 1);
    const first = try tmp.dir.readFileAlloc(std.testing.allocator, "first", max_journal_frame);
    defer std.testing.allocator.free(first);
    const second = try tmp.dir.readFileAlloc(std.testing.allocator, "second", max_journal_frame);
    defer std.testing.allocator.free(second);
    const other = try tmp.dir.readFileAlloc(std.testing.allocator, "other", max_journal_frame);
    defer std.testing.allocator.free(other);
    try std.testing.expectEqualSlices(u8, first, second);
    try std.testing.expect(!std.mem.eql(u8, first, other));

    var reference_store = try KernelStore.init(std.testing.allocator);
    defer reference_store.deinit();
    try std.testing.expectError(error.GoalNotFound, reference_store.startRun(99, seed));
    var reference = try reference_store.startRun(null, seed);
    defer reference.deinit();
    var dice: [5]u64 = undefined;
    for (&dice) |*draw| draw.* = try reference.next("dice");

    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "first");
    defer store.deinit();
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const record = (try store.getRun(view, run_id)).?;
    try std.testing.expectEqualStrings(goals.rng_algorithm, record.algorithm);
    try std.testing.expectEqual(goals.rng_version, record.algorithm_version);
    try std.testing.expectEqual(seed, record.seed);
    try std.testing.expectEqual(SeedSource.explicit, record.seed_source);
    var resumed = (try store.resumeRun(view, run_id)).?;
    defer resumed.deinit();
    try std.testing.expectEqual(@as(u64, 3), resumed.position("dice"));
    try std.testing.expectEqual(@as(u64, 1), resumed.position("explorer"));
    try std.testing.expectEqual(dice[3], try resumed.next("dice"));
    try std.testing.expectEqual(dice[4], try resumed.next("dice"));

    // Later records keep every stream and never move a counter backwards.
    var tx = try store.begin();
    const valid: RunRecord = .{
        .id = run_id,
        .version = 2,
        .goal = record.goal,
        .algorithm = goals.rng_algorithm,
        .algorithm_version = goals.rng_version,
        .seed = seed,
        .seed_source = .explicit,
        .streams = &.{ .{ .component = "dice", .position = 3 }, .{ .component = "explorer", .position = 1 } },
    };
    var backwards = valid;
    backwards.streams = &.{ .{ .component = "dice", .position = 2 }, .{ .component = "explorer", .position = 1 } };
    try std.testing.expectError(error.InvalidRun, store.stageRun(backwards));
    var dropped = valid;
    dropped.streams = &.{.{ .component = "dice", .position = 3 }};
    try std.testing.expectError(error.InvalidRun, store.stageRun(dropped));
    var reseeded = valid;
    reseeded.seed = seed +% 1;
    try std.testing.expectError(error.ImmutableRunField, store.stageRun(reseeded));
    try store.stageRun(valid);
    try store.rollback(tx);

    tx = try store.begin();
    try store.recordRun(tx, &resumed);
    var entropy = try store.startRun(null, null);
    defer entropy.deinit();
    try std.testing.expectEqual(SeedSource.entropy, entropy.seed_source);
    _ = try entropy.next("explorer");
    try store.recordRun(tx, &entropy);
    _ = try store.commit(tx);
    var later = try store.openView();
    defer store.closeView(&later) catch {};
    const advanced = (try store.getRun(later, run_id)).?;
    try std.testing.expectEqual(@as(u32, 2), advanced.version);
    try std.testing.expectEqual(@as(?u64, 5), KernelStore.findStream(advanced.streams, "dice"));
    const recorded = (try store.getRun(later, entropy.id)).?;
    try std.testing.expectEqual(entropy.seed, recorded.seed);
    try std.testing.expectEqual(SeedSource.entropy, recorded.seed_source);
}

test "commit allocation failures with stale marks leave conclusions and the journal unchanged" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var legs: ConclusionId = 0;
    var animal: ConclusionId = 0;
    var follow: ConclusionId = 0;
    {
        var failing = std.testing.FailingAllocator.init(std.testing.allocator, .{});
        var store = try KernelStore.openDurable(failing.allocator(), tmp.dir, "journal");
        defer store.deinit();
        _ = try conclusionFixture(&store);
        var tx = try store.begin();
        legs = try store.putConclusion(tx, .{
            .statement = "cat has four legs",
            .plan = legs_plan,
            .status = .accepted,
            .confidence = exactConfidence(0.9),
            .dependencies = &legs_dependencies,
        });
        animal = try store.putConclusion(tx, .{
            .statement = "a four-legged cat is an animal",
            .plan = cat_is_animal,
            .confidence = exactConfidence(0.8),
            .dependencies = &.{ .{ .kind = .object, .id = 2 }, .{ .kind = .object, .id = 1 }, .{ .kind = .conclusion, .id = legs } },
        });
        _ = try store.commit(tx);
        const journal_size = try store.journal_file.?.getEndPos();
        var failures: usize = 0;
        while (true) : (failures += 1) {
            if (failures > 2000) return error.TestUnexpectedResult;
            tx = try store.begin();
            try store.setProperty(tx, 2, "legs", "3", 0.6);
            follow = try store.putConclusion(tx, .{
                .statement = "cats walk on four legs",
                .plan = legs_plan,
                .confidence = exactConfidence(0.5),
                .dependencies = &.{.{ .kind = .conclusion, .id = animal }},
            });
            failing.fail_index = failing.alloc_index + failures;
            const epoch = store.commit(tx) catch |err| {
                failing.fail_index = std.math.maxInt(usize);
                try std.testing.expectEqual(error.OutOfMemory, err);
                try std.testing.expectEqual(@as(Epoch, 2), store.epoch);
                try std.testing.expectEqual(journal_size, try store.journal_file.?.getEndPos());
                try std.testing.expectEqual(@as(usize, 1), store.conclusion_versions.get(legs).?.items.len);
                try std.testing.expectEqual(@as(usize, 1), store.conclusion_versions.get(animal).?.items.len);
                try store.rollback(tx);
                continue;
            };
            failing.fail_index = std.math.maxInt(usize);
            try std.testing.expectEqual(@as(Epoch, 3), epoch);
            break;
        }
        try std.testing.expect(failures > 5);
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        _ = try expectConclusion(&store, view, legs, 2, .accepted, .stale);
        _ = try expectConclusion(&store, view, animal, 2, .proposed, .stale);
        _ = try expectConclusion(&store, view, follow, 1, .proposed, .stale);
    }
    var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
    defer store.deinit();
    try std.testing.expectEqual(@as(Epoch, 3), store.epoch);
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    _ = try expectConclusion(&store, view, legs, 2, .accepted, .stale);
    _ = try expectConclusion(&store, view, animal, 2, .proposed, .stale);
    _ = try expectConclusion(&store, view, follow, 1, .proposed, .stale);
}

// Reasoning Engine (Sections 11.8, 11.20 and 11.28) ------------------------------------

const ReasoningDiamond = struct { tiger_big_cat: EdgeId, tiger_carnivore: EdgeId };

/// Epoch 1: animal (1), mammal (2), big cat (3), carnivore (4) and tiger (5). A tiger is a
/// big cat (0.8) and a carnivore (0.7), both are mammals (1.0), and mammals are animals
/// (0.9), so the two paths from tiger to animal share their last edge (Section 11.28).
fn reasoningDiamond(store: *KernelStore) !ReasoningDiamond {
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "animal", "", 1);
    _ = try store.putObject(tx, 2, "mammal", "", 1);
    _ = try store.putObject(tx, 3, "big cat", "", 1);
    _ = try store.putObject(tx, 4, "carnivore", "", 1);
    _ = try store.putObject(tx, 5, "tiger", "", 1);
    const tiger_big_cat = try store.link(tx, 5, 3, REL_IS_A, 1, 0.8);
    const tiger_carnivore = try store.link(tx, 5, 4, REL_IS_A, 1, 0.7);
    _ = try store.link(tx, 3, 2, REL_IS_A, 1, 1.0);
    _ = try store.link(tx, 4, 2, REL_IS_A, 1, 1.0);
    _ = try store.link(tx, 2, 1, REL_IS_A, 1, 0.9);
    _ = try store.commit(tx);
    return .{ .tiger_big_cat = tiger_big_cat, .tiger_carnivore = tiger_carnivore };
}

/// Epoch 1: animal (1), cat (2), pet (3) and predator (4). A cat is a pet (0.9) and a
/// predator (0.8), and both are animals. Pets eat kibble (0.7) and predators meat (0.6);
/// both have four legs (0.9 and 0.8).
fn reasoningLineage(store: *KernelStore) !void {
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "animal", "", 1);
    _ = try store.putObject(tx, 2, "cat", "", 1);
    _ = try store.putObject(tx, 3, "pet", "", 1);
    _ = try store.putObject(tx, 4, "predator", "", 1);
    _ = try store.link(tx, 2, 3, REL_IS_A, 1, 0.9);
    _ = try store.link(tx, 2, 4, REL_IS_A, 1, 0.8);
    _ = try store.link(tx, 3, 1, REL_IS_A, 1, 1);
    _ = try store.link(tx, 4, 1, REL_IS_A, 1, 1);
    try store.setProperty(tx, 3, "diet", "kibble", 0.7);
    try store.setProperty(tx, 4, "diet", "meat", 0.6);
    try store.setProperty(tx, 3, "legs", "4", 0.9);
    try store.setProperty(tx, 4, "legs", "4", 0.8);
    _ = try store.commit(tx);
}

fn countDependencies(dependencies: []const Dependency, kind: DependencyKind) usize {
    var count: usize = 0;
    for (dependencies) |dependency| count += @intFromBool(dependency.kind == kind);
    return count;
}

fn listsKeyed(dependencies: []const Dependency, kind: DependencyKind, id: u64, key: []const u8) bool {
    const wanted: Dependency = .{ .kind = kind, .id = id, .key = key };
    for (dependencies) |dependency| {
        if (dependency.eql(wanted)) return true;
    }
    return false;
}

/// Replays every recorded step under a view pinned at the trace's epoch and expects the
/// same result, so the trace is a record of executed calls and not a reconstruction.
fn expectFaithfulTrace(store: *KernelStore, view: View, trace: []const reasoning.TraceStep) !void {
    for (trace) |step| {
        try std.testing.expectEqual(view.epoch, step.epoch);
        switch (step.primitive) {
            .get_object => try std.testing.expectEqual(step.resolved.?, (try store.getObject(view, step.object)).id),
            .key_definition => _ = try store.getKeyDefinition(view, step.key.?),
            .resolve_inheritance => {
                var result = try store.resolveInheritance(view, step.object, step.key.?, step.cardinality.?);
                defer if (result) |*found| found.deinit(store.allocator);
                if (result) |found| {
                    try std.testing.expectEqual(step.status.?, found.status);
                    try std.testing.expectEqual(step.sources.len, found.values.items.len);
                    for (found.values.items, step.sources) |value, source| try std.testing.expectEqual(source, value.source);
                } else {
                    try std.testing.expect(step.status == null);
                }
            },
            .neighbors => {
                var edges = try store.neighbors(view, step.object, step.relation.?);
                defer edges.deinit(store.allocator);
                try std.testing.expectEqual(step.edges.len, edges.items.len);
                for (edges.items, step.edges) |edge, id| try std.testing.expectEqual(id, edge.id);
            },
            .compare_objects => {
                var result = try store.compareInherited(view, step.object, step.other.?);
                defer result.deinit(store.allocator);
                var holders: std.ArrayListUnmanaged(ObjectId) = .empty;
                defer holders.deinit(std.testing.allocator);
                for (result.entries.items) |entry| {
                    for ([_]?InheritanceResult{ entry.left, entry.right }) |side| {
                        const found = side orelse continue;
                        for (found.values.items) |value| try holders.append(std.testing.allocator, value.source);
                    }
                }
                std.mem.sort(ObjectId, holders.items, {}, std.sort.asc(ObjectId));
                var unique: usize = 0;
                for (holders.items) |id| {
                    if (unique != 0 and holders.items[unique - 1] == id) continue;
                    holders.items[unique] = id;
                    unique += 1;
                }
                try std.testing.expectEqualSlices(ObjectId, holders.items[0..unique], step.sources);
            },
        }
    }
}

fn proposeDeduction(store: *KernelStore, deduction: *const reasoning.Deduction) !ConclusionId {
    const tx = try store.begin();
    errdefer store.rollback(tx) catch {};
    const id = try store.putConclusion(tx, try deduction.proposal(null, null));
    _ = try store.commit(tx);
    return id;
}

/// Reruns a conclusion under a view at the current epoch and commits the outcome.
fn reevaluateCommitted(store: *KernelStore, id: ConclusionId) !reasoning.Reevaluation {
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const tx = try store.begin();
    errdefer store.rollback(tx) catch {};
    var result = try reasoning.reevaluate(store, view, tx, id, .{});
    errdefer result.deinit();
    _ = try store.commit(tx);
    return result;
}

test "is-a deduction combines overlapping paths and records a faithful trace" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    _ = try reasoningDiamond(&store);
    var view = try store.openViewWithBudget(100);
    defer store.closeView(&view) catch {};

    var deduction = try reasoning.deduceIsA(&store, view, 5, 1, .{});
    defer deduction.deinit();
    try std.testing.expectEqual(reasoning.Outcome.derived, deduction.outcome);
    try std.testing.expectEqualStrings("tiger is-a animal", deduction.statement);
    const confidence = deduction.confidence.?;
    try std.testing.expectEqual(conclusions.ConfidenceForm.exact, confidence.form);
    // Conditioning on the shared edge: 0.9 * (1 - 0.2 * 0.3).
    try std.testing.expectApproxEqAbs(@as(f32, 0.846), confidence.value, 1e-6);
    try std.testing.expectEqual(@as(usize, 2), deduction.derivations.len);
    // Two GET_OBJECT calls and one NEIGHBORS call for each of the four objects expanded;
    // the target is not expanded. Every recorded call charged the view once.
    try std.testing.expectEqual(@as(usize, 6), deduction.trace.len);
    try std.testing.expectEqual(@as(u32, 94), try store.remainingBudget(view));
    try std.testing.expectEqual(@as(usize, 0), deduction.dead_ends);
    try std.testing.expectEqual(@as(usize, 14), deduction.dependencies.len);
    try std.testing.expectEqual(@as(usize, 5), countDependencies(deduction.dependencies, .object));
    try std.testing.expectEqual(@as(usize, 4), countDependencies(deduction.dependencies, .outgoing));
    try std.testing.expectEqual(@as(usize, 5), countDependencies(deduction.dependencies, .edge));
    try expectFaithfulTrace(&store, view, deduction.trace);

    // Above the shared-element cap: the best single path and the disjoint rule.
    var interval = try reasoning.deduceIsA(&store, view, 5, 1, .{ .shared_cap = 0 });
    defer interval.deinit();
    try std.testing.expectEqual(conclusions.ConfidenceForm.interval, interval.confidence.?.form);
    try std.testing.expectApproxEqAbs(@as(f32, 0.72), interval.confidence.?.value, 1e-6);
    try std.testing.expectApproxEqAbs(@as(f32, 0.8964), interval.confidence.?.upper.?, 1e-6);

    // The reverse direction has no path; the expanded animal is a dead end.
    var reverse = try reasoning.deduceIsA(&store, view, 1, 5, .{});
    defer reverse.deinit();
    try std.testing.expectEqual(reasoning.Outcome.no_derivation, reverse.outcome);
    try std.testing.expectEqualStrings("no is-a path from the subject reaches the target", reverse.reason.?);
    try std.testing.expectEqual(@as(usize, 1), reverse.dead_ends);
    try std.testing.expectError(error.NothingDerived, reverse.proposal(null, null));

    // The proposal commits with a complete and live dependency record (I8).
    const id = try proposeDeduction(&store, &deduction);
    {
        var current = try store.openView();
        defer store.closeView(&current) catch {};
        const record = try expectConclusion(&store, current, id, 1, .proposed, .current);
        try std.testing.expectEqualStrings("tiger is-a animal", record.statement);
        try std.testing.expectEqual(@as(usize, 14), record.dependencies.len);
    }

    // A merged subject resolves to its survivor, and the plan records the survivor.
    {
        const tx = try store.begin();
        _ = try store.putObject(tx, 6, "tigris", "", 1);
        _ = try store.commit(tx);
    }
    {
        const tx = try store.begin();
        _ = try store.mergeObject(tx, 6, 5);
        _ = try store.commit(tx);
    }
    var current = try store.openView();
    defer store.closeView(&current) catch {};
    var merged = try reasoning.deduceIsA(&store, current, 6, 1, .{});
    defer merged.deinit();
    try std.testing.expectEqual(reasoning.Outcome.derived, merged.outcome);
    try std.testing.expectEqual(@as(ObjectId, 5), merged.plan.subject);
    try std.testing.expectEqual(@as(ObjectId, 6), merged.trace[0].object);
    try std.testing.expectEqual(@as(ObjectId, 5), merged.trace[0].resolved.?);
    try std.testing.expectEqualStrings("tiger is-a animal", merged.statement);
}

test "re-evaluation reruns recorded plans and retires superseded or underived conclusions" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const diamond = try reasoningDiamond(&store);
    const id = blk: {
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        var deduction = try reasoning.deduceIsA(&store, view, 5, 1, .{});
        defer deduction.deinit();
        break :blk try proposeDeduction(&store, &deduction);
    };
    {
        const tx = try store.begin();
        try store.acceptConclusion(tx, id);
        _ = try store.commit(tx);
    }

    // A new version of an object on a path marks the conclusion stale; the rerun reads
    // the same elements and gives the same confidence, so the flag clears.
    {
        const tx = try store.begin();
        _ = try store.putObject(tx, 3, "big cat", "a large felid", 1);
        _ = try store.commit(tx);
    }
    {
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        _ = try expectConclusion(&store, view, id, 3, .accepted, .stale);
    }

    // A rerun stopped by a budget writes nothing.
    {
        var limited = try store.openViewWithBudget(3);
        defer store.closeView(&limited) catch {};
        const tx = try store.begin();
        var result = try reasoning.reevaluate(&store, limited, tx, id, .{});
        defer result.deinit();
        try std.testing.expect(result.outcome == null);
        try std.testing.expectEqual(reasoning.Outcome.incomplete, result.deduction.outcome);
        try std.testing.expectEqual(reasoning.Limit.operations, result.deduction.limit.?);
        try store.rollback(tx);
    }
    {
        var result = try reevaluateCommitted(&store, id);
        defer result.deinit();
        try std.testing.expect(result.outcome.? == .unchanged);
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        _ = try expectConclusion(&store, view, id, 4, .accepted, .current);
    }

    // Removing one path leaves a derivation that no longer reads every recorded element,
    // and the record cannot drop the withdrawn edge, so the conclusion is retired as
    // superseded and the rerun can be proposed as a new conclusion.
    {
        const tx = try store.begin();
        try store.unlink(tx, diamond.tiger_big_cat);
        _ = try store.commit(tx);
    }
    const narrowed = blk: {
        var result = try reevaluateCommitted(&store, id);
        defer result.deinit();
        try std.testing.expectEqualStrings(reasoning.superseded_reason, result.outcome.?.failed.reason);
        try std.testing.expectEqual(ConclusionStatus.retired, result.outcome.?.failed.status);
        try std.testing.expectApproxEqAbs(@as(f32, 0.63), result.deduction.confidence.?.value, 1e-6);
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        const record = try expectConclusion(&store, view, id, 6, .retired, .current);
        try std.testing.expectEqualStrings(reasoning.superseded_reason, record.reason.?);
        break :blk try proposeDeduction(&store, &result.deduction);
    };

    // A new path reads an edge the record does not list: superseded again.
    {
        const tx = try store.begin();
        _ = try store.link(tx, 4, 1, REL_IS_A, 1, 0.5);
        _ = try store.commit(tx);
    }
    const replacement = blk: {
        var result = try reevaluateCommitted(&store, narrowed);
        defer result.deinit();
        try std.testing.expectEqualStrings(reasoning.superseded_reason, result.outcome.?.failed.reason);
        try std.testing.expectEqual(reasoning.Outcome.derived, result.deduction.outcome);
        // Both paths share the tiger-carnivore edge: 0.7 * (1 - 0.1 * 0.5).
        try std.testing.expectApproxEqAbs(@as(f32, 0.665), result.deduction.confidence.?.value, 1e-6);
        break :blk try proposeDeduction(&store, &result.deduction);
    };

    // Without any path the replacement is retired with the engine's reason.
    {
        const tx = try store.begin();
        try store.unlink(tx, diamond.tiger_carnivore);
        _ = try store.commit(tx);
    }
    {
        var result = try reevaluateCommitted(&store, replacement);
        defer result.deinit();
        try std.testing.expectEqual(reasoning.Outcome.no_derivation, result.deduction.outcome);
        try std.testing.expectEqual(@as(usize, 1), result.deduction.dead_ends);
        try std.testing.expectEqualStrings("no is-a path from the subject reaches the target", result.outcome.?.failed.reason);
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        _ = try expectConclusion(&store, view, replacement, 3, .retired, .current);
    }

    // A rerun needs a view at the current epoch, a known conclusion, and one not retired.
    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};
    {
        const tx = try store.begin();
        _ = try store.putObject(tx, 7, "lion", "", 1);
        _ = try store.commit(tx);
    }
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const tx = try store.begin();
    try std.testing.expectError(error.ViewNotCurrent, reasoning.reevaluate(&store, pinned, tx, replacement, .{}));
    try std.testing.expectError(error.ConclusionRetired, reasoning.reevaluate(&store, view, tx, replacement, .{}));
    try std.testing.expectError(error.ConclusionNotFound, reasoning.reevaluate(&store, view, tx, 999, .{}));
    try store.rollback(tx);
}

/// Proposes a deduction that also rests on an earlier conclusion as a premise.
fn proposeOnPremise(store: *KernelStore, deduction: *const reasoning.Deduction, premise: ConclusionId) !ConclusionId {
    var input = try deduction.proposal(null, null);
    const dependencies = try std.testing.allocator.alloc(Dependency, input.dependencies.len + 1);
    defer std.testing.allocator.free(dependencies);
    @memcpy(dependencies[0..input.dependencies.len], input.dependencies);
    dependencies[input.dependencies.len] = .{ .kind = .conclusion, .id = premise };
    input.dependencies = dependencies;
    const tx = try store.begin();
    errdefer store.rollback(tx) catch {};
    const id = try store.putConclusion(tx, input);
    _ = try store.commit(tx);
    return id;
}

test "re-evaluation follows a chain of conclusions in queue order and retires one whose premise is retired" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    _ = try reasoningDiamond(&store);
    var premise_deduction, var chained_deduction, var other_deduction = blk: {
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        break :blk .{
            try reasoning.deduceIsA(&store, view, 5, 2, .{}),
            try reasoning.deduceIsA(&store, view, 5, 1, .{}),
            try reasoning.deduceIsA(&store, view, 3, 1, .{}),
        };
    };
    defer premise_deduction.deinit();
    defer chained_deduction.deinit();
    defer other_deduction.deinit();
    const premise = try proposeDeduction(&store, &premise_deduction);
    const chained = try proposeOnPremise(&store, &chained_deduction, premise);
    const other = try proposeOnPremise(&store, &other_deduction, premise);

    // A new version of an object both read marks both stale; the premise is queued
    // first, and its dependent cannot be re-evaluated while the premise is stale.
    {
        const tx = try store.begin();
        _ = try store.putObject(tx, 3, "big cat", "a large felid", 1);
        _ = try store.commit(tx);
    }
    {
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        var queue = try store.staleQueue(view);
        defer queue.deinit(std.testing.allocator);
        try std.testing.expectEqual(@as(usize, 3), queue.items.len);
        try std.testing.expectEqual(premise, queue.items[0].id);
        const tx = try store.begin();
        defer store.rollback(tx) catch {};
        try std.testing.expectError(error.StaleDependency, reasoning.reevaluate(&store, view, tx, chained, .{}));
    }
    for ([_]ConclusionId{ premise, chained, other }) |id| {
        var result = try reevaluateCommitted(&store, id);
        defer result.deinit();
        try std.testing.expect(result.outcome.? == .unchanged);
    }
    {
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        _ = try expectConclusion(&store, view, chained, 3, .proposed, .current);
    }

    // Retiring the premise marks its dependents stale. The Kernel refuses to make one
    // current again, and the rerun retires it with the reason.
    {
        const tx = try store.begin();
        try store.retireConclusion(tx, premise, "withdrawn by the test");
        _ = try store.commit(tx);
    }
    {
        const tx = try store.begin();
        defer store.rollback(tx) catch {};
        try std.testing.expectError(error.DependencyWithdrawn, store.applyReevaluation(tx, other, .unchanged));
    }
    var result = try reevaluateCommitted(&store, chained);
    defer result.deinit();
    try std.testing.expectEqualStrings(reasoning.premise_retired_reason, result.outcome.?.failed.reason);
    try std.testing.expectEqual(reasoning.Outcome.derived, result.deduction.outcome);
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const record = try expectConclusion(&store, view, chained, 5, .retired, .current);
    try std.testing.expectEqualStrings(reasoning.premise_retired_reason, record.reason.?);
}

test "property deduction follows inheritance outcomes and lists key slots for absent records" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    try reasoningLineage(&store);
    var view = try store.openView();
    defer store.closeView(&view) catch {};

    // Agreement: two nearest holders of the same value are independent derivations.
    const legs_id = blk: {
        var legs = try reasoning.deduceProperty(&store, view, 2, "legs", null, .{});
        defer legs.deinit();
        try std.testing.expectEqual(reasoning.Outcome.derived, legs.outcome);
        try std.testing.expectEqualStrings("cat legs = 4", legs.statement);
        try std.testing.expectEqualStrings("4", legs.plan.value.?);
        try std.testing.expectEqual(conclusions.ConfidenceForm.exact, legs.confidence.?.form);
        // 1 - (1 - 0.9 * 0.9)(1 - 0.8 * 0.8)
        try std.testing.expectApproxEqAbs(@as(f32, 0.9316), legs.confidence.?.value, 1e-6);
        try std.testing.expectEqual(@as(usize, 7), legs.trace.len);
        try expectFaithfulTrace(&store, view, legs.trace);
        break :blk try proposeDeduction(&store, &legs);
    };

    // A new record of the key on a holder changes the confidence but not the elements
    // read, so the conclusion keeps its record and takes the recomputed confidence.
    {
        const tx = try store.begin();
        try store.setProperty(tx, 3, "legs", "4", 0.5);
        _ = try store.commit(tx);
    }
    {
        var result = try reevaluateCommitted(&store, legs_id);
        defer result.deinit();
        try std.testing.expect(result.outcome.? == .changed);
        var after = try store.openView();
        defer store.closeView(&after) catch {};
        const record = try expectConclusion(&store, after, legs_id, 3, .proposed, .current);
        // 1 - (1 - 0.9 * 0.5)(1 - 0.8 * 0.8), equal to a deduction from scratch.
        try std.testing.expectApproxEqAbs(@as(f32, 0.802), record.confidence.value, 1e-6);
        var scratch = try reasoning.deduceProperty(&store, after, 2, "legs", "4", .{});
        defer scratch.deinit();
        try std.testing.expect(record.confidence.eql(scratch.confidence.?));
    }

    // Contested: each value is reported once with its confidence, highest first.
    var diet = try reasoning.deduceProperty(&store, view, 2, "diet", null, .{});
    defer diet.deinit();
    try std.testing.expectEqual(reasoning.Outcome.derived, diet.outcome);
    try std.testing.expectEqualStrings("cat diet = kibble", diet.statement);
    const contested = diet.confidence.?;
    try std.testing.expectEqual(conclusions.ConfidenceForm.contested, contested.form);
    try std.testing.expectEqual(@as(f32, 0), contested.value);
    try std.testing.expectEqual(@as(usize, 2), diet.alternatives.len);
    try std.testing.expectEqualStrings("kibble", diet.alternatives[0].value);
    try std.testing.expectApproxEqAbs(@as(f32, 0.63), diet.alternatives[0].confidence, 1e-6);
    try std.testing.expectEqualStrings("meat", diet.alternatives[1].value);
    try std.testing.expectApproxEqAbs(@as(f32, 0.48), diet.alternatives[1].confidence, 1e-6);
    try std.testing.expectEqualSlices(f32, &.{ diet.alternatives[0].confidence, diet.alternatives[1].confidence }, contested.alternatives);
    // Lineage objects that hold no record of the key are listed as key slots.
    try std.testing.expectEqual(@as(usize, 14), diet.dependencies.len);
    try std.testing.expect(listsKeyed(diet.dependencies, .key_slot, 2, "diet"));
    try std.testing.expect(listsKeyed(diet.dependencies, .key_slot, 1, "diet"));
    try std.testing.expect(listsKeyed(diet.dependencies, .property, 3, "diet"));
    try std.testing.expect(listsKeyed(diet.dependencies, .property, 4, "diet"));
    try expectFaithfulTrace(&store, view, diet.trace);

    // A contested conclusion can be proposed but not accepted.
    const id = try proposeDeduction(&store, &diet);
    {
        const tx = try store.begin();
        try std.testing.expectError(error.ContestedDependency, store.acceptConclusion(tx, id));
        try store.rollback(tx);
    }

    // A nearer record fills the subject's key slot and marks the conclusion stale; the
    // rerun finds the key resolves to another value and retires it.
    {
        const tx = try store.begin();
        try store.setProperty(tx, 2, "diet", "meat", 0.9);
        _ = try store.commit(tx);
    }
    {
        var current = try store.openView();
        defer store.closeView(&current) catch {};
        _ = try expectConclusion(&store, current, id, 2, .proposed, .stale);
    }
    {
        var result = try reevaluateCommitted(&store, id);
        defer result.deinit();
        try std.testing.expectEqualStrings("the key resolves to another value", result.outcome.?.failed.reason);
        try std.testing.expectEqual(ConclusionStatus.retired, result.outcome.?.failed.status);
    }
    var current = try store.openView();
    defer store.closeView(&current) catch {};
    {
        var own = try reasoning.deduceProperty(&store, current, 2, "diet", null, .{});
        defer own.deinit();
        try std.testing.expectEqualStrings("cat diet = meat", own.statement);
        try std.testing.expectEqual(conclusions.ConfidenceForm.exact, own.confidence.?.form);
        try std.testing.expectApproxEqAbs(@as(f32, 0.9), own.confidence.?.value, 1e-6);
    }

    // A requested value the key does not resolve to, and a key with no record.
    {
        var wrong = try reasoning.deduceProperty(&store, current, 2, "legs", "3", .{});
        defer wrong.deinit();
        try std.testing.expectEqual(reasoning.Outcome.no_derivation, wrong.outcome);
        try std.testing.expectEqualStrings("the key resolves to another value", wrong.reason.?);
        var missing = try reasoning.deduceProperty(&store, current, 2, "wings", null, .{});
        defer missing.deinit();
        try std.testing.expectEqual(reasoning.Outcome.no_derivation, missing.outcome);
        try std.testing.expectEqualStrings("no record of the key in the subject's lineage", missing.reason.?);
    }

    // Weak override, exception, multi-valued and non-inherited keys.
    {
        const tx = try store.begin();
        try store.registerKey(tx, .{ .key = "habitat", .value_type = .text, .cardinality = .multi, .inherited = true });
        try store.registerKey(tx, .{ .key = "serial", .value_type = .text, .cardinality = .single, .inherited = false });
        _ = try store.commit(tx);
    }
    {
        const tx = try store.begin();
        const source = try store.registerProvenance(tx, "test", "reasoning fixture");
        _ = try store.putObject(tx, 5, "dog", "", 1);
        _ = try store.putObject(tx, 6, "penguin", "", 1);
        _ = try store.link(tx, 5, 1, REL_IS_A, 1, 1);
        _ = try store.link(tx, 6, 1, REL_IS_A, 1, 1);
        try store.setProperty(tx, 1, "legs", "4", 0.95);
        try store.setProperty(tx, 5, "legs", "3", 0.5);
        try store.setPropertyException(tx, 6, "legs", "2", 0.8);
        try store.setRegisteredProperty(tx, 3, "habitat", "house", 0.8, .{ .provenance = source });
        try store.setRegisteredProperty(tx, 4, "habitat", "forest", 0.7, .{ .provenance = source });
        try store.setRegisteredProperty(tx, 2, "serial", "c-1", 1, .{ .provenance = source });
        _ = try store.commit(tx);
    }
    var latest = try store.openView();
    defer store.closeView(&latest) catch {};
    {
        // The weak override and the more confident value it shadows are both reported.
        var weak = try reasoning.deduceProperty(&store, latest, 5, "legs", null, .{});
        defer weak.deinit();
        try std.testing.expectEqualStrings("dog legs = 3", weak.statement);
        try std.testing.expectEqual(conclusions.ConfidenceForm.contested, weak.confidence.?.form);
        try std.testing.expectEqual(@as(usize, 2), weak.alternatives.len);
        try std.testing.expectEqualStrings("4", weak.alternatives[0].value);
        try std.testing.expectApproxEqAbs(@as(f32, 0.95), weak.alternatives[0].confidence, 1e-6);
        try std.testing.expectEqualStrings("3", weak.alternatives[1].value);
        try std.testing.expectApproxEqAbs(@as(f32, 0.5), weak.alternatives[1].confidence, 1e-6);

        // An explicit exception is never weak, even under a more confident ancestor.
        var exception = try reasoning.deduceProperty(&store, latest, 6, "legs", null, .{});
        defer exception.deinit();
        try std.testing.expectEqualStrings("penguin legs = 2", exception.statement);
        try std.testing.expectEqual(conclusions.ConfidenceForm.exact, exception.confidence.?.form);
        try std.testing.expectApproxEqAbs(@as(f32, 0.8), exception.confidence.?.value, 1e-6);

        // Multi-valued: each value is concluded from its own holders.
        var forest = try reasoning.deduceProperty(&store, latest, 2, "habitat", "forest", .{});
        defer forest.deinit();
        try std.testing.expectEqual(conclusions.ConfidenceForm.exact, forest.confidence.?.form);
        try std.testing.expectApproxEqAbs(@as(f32, 0.56), forest.confidence.?.value, 1e-6);
        var sea = try reasoning.deduceProperty(&store, latest, 2, "habitat", "sea", .{});
        defer sea.deinit();
        try std.testing.expectEqualStrings("no record in the lineage holds the value", sea.reason.?);

        // Non-inherited: only the subject is read, with no NEIGHBORS call.
        var serial = try reasoning.deduceProperty(&store, latest, 2, "serial", null, .{});
        defer serial.deinit();
        try std.testing.expectEqualStrings("cat serial = c-1", serial.statement);
        try std.testing.expectEqual(@as(usize, 3), serial.trace.len);
        try std.testing.expectEqual(@as(usize, 2), serial.dependencies.len);
        try std.testing.expect(listsKeyed(serial.dependencies, .property, 2, "serial"));
        try expectFaithfulTrace(&store, latest, serial.trace);
        var unheld = try reasoning.deduceProperty(&store, latest, 3, "serial", null, .{});
        defer unheld.deinit();
        try std.testing.expectEqual(reasoning.Outcome.no_derivation, unheld.outcome);
    }

    // The more confident animal record agrees with the nearer value, so it is
    // corroboration rather than a weak override. The animal was already a key slot of
    // the recorded conclusion, and the rerun stays exact and unchanged.
    {
        var result = try reevaluateCommitted(&store, legs_id);
        defer result.deinit();
        try std.testing.expect(result.outcome.? == .unchanged);
        try std.testing.expectEqual(conclusions.ConfidenceForm.exact, result.deduction.confidence.?.form);
        try std.testing.expectEqual(@as(usize, 0), result.deduction.alternatives.len);
    }
}

test "deduction stops at limits concludes nothing and rejects invalid requests" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    _ = try reasoningDiamond(&store);
    const Case = struct { options: ViewOptions, search: reasoning.Options = .{}, limit: reasoning.Limit, steps: usize };
    const cases = [_]Case{
        .{ .options = .{ .operation_budget = 3 }, .limit = .operations, .steps = 3 },
        .{ .options = .{}, .search = .{ .max_depth = 1 }, .limit = .depth, .steps = 3 },
        .{ .options = .{}, .search = .{ .max_paths = 1 }, .limit = .paths, .steps = 6 },
        .{ .options = .{ .time_budget_ns = 0 }, .limit = .time, .steps = 0 },
        .{ .options = .{ .edge_scan_budget = 1 }, .limit = .edge_scans, .steps = 2 },
        // NEIGHBORS spends the last operation and then runs out of edge scans.
        .{ .options = .{ .operation_budget = 3, .edge_scan_budget = 1 }, .limit = .edge_scans, .steps = 2 },
    };
    for (cases) |case| {
        var view = try store.openViewWithOptions(case.options);
        defer store.closeView(&view) catch {};
        var deduction = try reasoning.deduceIsA(&store, view, 5, 1, case.search);
        defer deduction.deinit();
        try std.testing.expectEqual(reasoning.Outcome.incomplete, deduction.outcome);
        try std.testing.expectEqual(case.limit, deduction.limit.?);
        try std.testing.expectEqual(case.steps, deduction.trace.len);
        try std.testing.expect(deduction.reason != null);
        try std.testing.expect(deduction.confidence == null);
        try std.testing.expectError(error.NothingDerived, deduction.proposal(null, null));
    }

    var view = try store.openView();
    defer store.closeView(&view) catch {};
    try std.testing.expectError(error.InvalidOptions, reasoning.deduceIsA(&store, view, 5, 1, .{ .max_depth = 0 }));
    try std.testing.expectError(error.InvalidOptions, reasoning.deduceIsA(&store, view, 5, 1, .{ .max_paths = 0 }));
    try std.testing.expectError(error.SharedCapTooLarge, reasoning.deduceIsA(&store, view, 5, 1, .{ .shared_cap = reasoning.max_shared_cap + 1 }));
    try std.testing.expectError(error.InvalidPlan, reasoning.deduceIsA(&store, view, 5, 5, .{}));
    try std.testing.expectError(error.ObjectNotFound, reasoning.deduceIsA(&store, view, 99, 1, .{}));
    try std.testing.expectError(error.ObjectNotFound, reasoning.deduceProperty(&store, view, 99, "legs", null, .{}));

    var closed = try store.openView();
    const copy = closed;
    try store.closeView(&closed);
    try std.testing.expectError(error.ClosedView, reasoning.deduceIsA(&store, closed, 5, 1, .{}));
    try std.testing.expectError(error.InvalidView, reasoning.deduceProperty(&store, copy, 5, "legs", null, .{}));
}

/// Epoch 1: animal (1), cat (2), bigcat (3), tiger (4) and lion (5). A tiger is a cat;
/// a lion is a cat and a bigcat; cats and bigcats are animals. Cats say meow and
/// bigcats roar at the same distance from a lion.
fn reasoningFelids(store: *KernelStore) !void {
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "animal", "", 1);
    _ = try store.putObject(tx, 2, "cat", "", 1);
    _ = try store.putObject(tx, 3, "bigcat", "", 1);
    _ = try store.putObject(tx, 4, "tiger", "", 1);
    _ = try store.putObject(tx, 5, "lion", "", 1);
    _ = try store.link(tx, 2, 1, REL_IS_A, 1, 1);
    _ = try store.link(tx, 3, 1, REL_IS_A, 1, 1);
    _ = try store.link(tx, 4, 2, REL_IS_A, 1, 1);
    _ = try store.link(tx, 5, 2, REL_IS_A, 1, 1);
    _ = try store.link(tx, 5, 3, REL_IS_A, 1, 1);
    try store.setProperty(tx, 1, "legs", "4", 1);
    try store.setProperty(tx, 2, "diet", "meat", 0.9);
    try store.setProperty(tx, 2, "sound", "meow", 0.8);
    try store.setProperty(tx, 3, "sound", "roar", 0.8);
    try store.setProperty(tx, 4, "habitat", "jungle", 0.9);
    try store.setProperty(tx, 4, "stripes", "yes", 0.9);
    try store.setProperty(tx, 5, "habitat", "savanna", 0.9);
    try store.setProperty(tx, 5, "mane", "yes", 0.9);
    _ = try store.commit(tx);
}

test "comparison reads both lineages, keeps contested keys, and records a faithful trace" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    try reasoningFelids(&store);
    var view = try store.openViewWithBudget(100);
    defer store.closeView(&view) catch {};

    var comparison = try reasoning.compare(&store, view, 4, 5, .{});
    defer comparison.deinit();
    try std.testing.expectEqual(reasoning.ComparisonOutcome.compared, comparison.outcome);
    try std.testing.expect(comparison.reason == null and comparison.limit == null);
    try std.testing.expectEqual(view.epoch, comparison.epoch);
    const Expected = struct { key: []const u8, category: ComparisonCategory };
    const expected = [_]Expected{
        .{ .key = "diet", .category = .shared },
        .{ .key = "habitat", .category = .different },
        .{ .key = "legs", .category = .shared },
        .{ .key = "mane", .category = .right_only },
        .{ .key = "sound", .category = .contested },
        .{ .key = "stripes", .category = .left_only },
    };
    try std.testing.expectEqual(expected.len, comparison.entries.len);
    for (comparison.entries, expected) |entry, wanted| {
        try std.testing.expectEqualStrings(wanted.key, entry.key);
        try std.testing.expectEqual(wanted.category, entry.category);
    }
    try std.testing.expectEqual(@as(usize, 1), comparison.count(.contested));
    // The contested side keeps both values; none is chosen.
    const sound = comparison.entries[4];
    try std.testing.expectEqual(InheritanceStatus.clear, sound.left.?.status);
    try std.testing.expectEqual(InheritanceStatus.contested, sound.right.?.status);
    try std.testing.expectEqual(@as(usize, 2), sound.right.?.values.len);
    try std.testing.expect(comparison.entries[3].left == null);
    try std.testing.expect(comparison.entries[5].right == null);

    // Two object reads, five lineage reads with the shared ancestors read once, and
    // COMPARE_OBJECTS naming every holder of a compared value.
    const primitives = [_]reasoning.Primitive{ .get_object, .get_object, .neighbors, .neighbors, .neighbors, .neighbors, .neighbors, .compare_objects };
    try std.testing.expectEqual(primitives.len, comparison.trace.len);
    for (comparison.trace, primitives) |step, primitive| try std.testing.expectEqual(primitive, step.primitive);
    const expanded = [_]ObjectId{ 4, 2, 1, 5, 3 };
    for (comparison.trace[2..7], expanded) |step, id| try std.testing.expectEqual(id, step.object);
    const last = comparison.trace[7];
    try std.testing.expectEqual(@as(ObjectId, 4), last.object);
    try std.testing.expectEqual(@as(?ObjectId, 5), last.other);
    try std.testing.expectEqualSlices(ObjectId, &.{ 1, 2, 3, 4, 5 }, last.sources);
    try std.testing.expectEqual(@as(usize, 1), comparison.dead_ends);
    try expectFaithfulTrace(&store, view, comparison.trace);

    // A later commit is not seen through the pinned view (I7).
    {
        const tx = try store.begin();
        try store.setProperty(tx, 5, "stripes", "no", 0.9);
        _ = try store.commit(tx);
    }
    var pinned = try reasoning.compare(&store, view, 4, 5, .{});
    defer pinned.deinit();
    try std.testing.expectEqual(ComparisonCategory.left_only, pinned.entries[5].category);
    var current_view = try store.openView();
    defer store.closeView(&current_view) catch {};
    var current = try reasoning.compare(&store, current_view, 4, 5, .{});
    defer current.deinit();
    try std.testing.expectEqual(ComparisonCategory.different, current.entries[5].category);
    try std.testing.expectEqual(current_view.epoch, current.trace[7].epoch);

    try std.testing.expectError(error.InvalidPlan, reasoning.compare(&store, view, 4, 4, .{}));
    try std.testing.expectError(error.ObjectNotFound, reasoning.compare(&store, view, 4, 99, .{}));
    try std.testing.expectError(error.InvalidOptions, reasoning.compare(&store, view, 4, 5, .{ .max_depth = 0 }));
}

test "comparison stops at a limit and reports no keys" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    try reasoningFelids(&store);

    // 14 operations complete the comparison: 2 object reads, 5 lineage reads, and 7
    // ancestor expansions inside COMPARE_OBJECTS.
    {
        var view = try store.openViewWithBudget(14);
        defer store.closeView(&view) catch {};
        var comparison = try reasoning.compare(&store, view, 4, 5, .{});
        defer comparison.deinit();
        try std.testing.expectEqual(reasoning.ComparisonOutcome.compared, comparison.outcome);
    }
    const Case = struct { budget: u32, search: reasoning.Options, limit: reasoning.Limit, steps: usize };
    const cases = [_]Case{
        .{ .budget = 13, .search = .{}, .limit = .operations, .steps = 7 },
        .{ .budget = 2, .search = .{}, .limit = .operations, .steps = 2 },
        .{ .budget = 100, .search = .{ .max_depth = 1 }, .limit = .depth, .steps = 3 },
    };
    for (cases) |case| {
        var view = try store.openViewWithBudget(case.budget);
        defer store.closeView(&view) catch {};
        var comparison = try reasoning.compare(&store, view, 4, 5, case.search);
        defer comparison.deinit();
        try std.testing.expectEqual(reasoning.ComparisonOutcome.incomplete, comparison.outcome);
        try std.testing.expectEqual(case.limit, comparison.limit.?);
        try std.testing.expect(comparison.reason != null);
        try std.testing.expectEqual(@as(usize, 0), comparison.entries.len);
        try std.testing.expectEqual(case.steps, comparison.trace.len);
        for (comparison.trace) |step| try std.testing.expect(step.primitive != .compare_objects);
    }

    var closed = try store.openView();
    try store.closeView(&closed);
    try std.testing.expectError(error.ClosedView, reasoning.compare(&store, closed, 4, 5, .{}));
}

const comparison_statement = "4 compared with 5; shared:diet,legs; different:habitat; contested:sound; left_only:stripes; right_only:mane";

test "a comparison plan re-evaluates by category and retires when an object is gone" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    try reasoningFelids(&store);
    const id = blk: {
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        var deduction = try reasoning.deduceComparison(&store, view, 4, 5, .{});
        defer deduction.deinit();
        try std.testing.expectEqual(reasoning.Outcome.derived, deduction.outcome);
        try std.testing.expectEqual(conclusions.PlanKind.comparison, deduction.plan.kind);
        try std.testing.expectEqual(@as(ObjectId, 4), deduction.plan.subject);
        try std.testing.expectEqual(@as(?ObjectId, 5), deduction.plan.target);
        try std.testing.expectEqualStrings(comparison_statement, deduction.statement);
        try std.testing.expectEqual(conclusions.ConfidenceForm.contested, deduction.confidence.?.form);
        try std.testing.expectEqual(@as(usize, 1), deduction.confidence.?.alternatives.len);
        try std.testing.expectApproxEqAbs(@as(f32, 0.8), deduction.confidence.?.alternatives[0], 1e-6);
        try std.testing.expect(countDependencies(deduction.dependencies, .object) >= 2);
        break :blk try proposeDeduction(&store, &deduction);
    };
    {
        var result = try reevaluateCommitted(&store, id);
        defer result.deinit();
        try std.testing.expect(result.outcome.? == .unchanged);
        try std.testing.expectEqualStrings(comparison_statement, result.deduction.statement);
    }

    // A rename does not change the plan statement, because the statement names ids.
    {
        const tx = try store.begin();
        _ = try store.putObject(tx, 4, "panthera tigris", "a striped cat", 1);
        _ = try store.commit(tx);
    }
    {
        var result = try reevaluateCommitted(&store, id);
        defer result.deinit();
        try std.testing.expect(result.outcome.? == .unchanged);
        try std.testing.expectEqualStrings(comparison_statement, result.deduction.statement);
    }

    // A higher leading confidence on the contested key changes the confidence only.
    {
        const tx = try store.begin();
        try store.setProperty(tx, 3, "sound", "roar", 0.95);
        _ = try store.commit(tx);
    }
    {
        var result = try reevaluateCommitted(&store, id);
        defer result.deinit();
        const confidence = result.outcome.?.changed;
        try std.testing.expectEqual(conclusions.ConfidenceForm.contested, confidence.form);
        try std.testing.expectEqual(@as(usize, 1), confidence.alternatives.len);
        try std.testing.expectApproxEqAbs(@as(f32, 0.95), confidence.alternatives[0], 1e-6);
        try std.testing.expectEqualStrings(comparison_statement, result.deduction.statement);
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        const record = (try store.getConclusion(view, id)).?;
        try std.testing.expectEqual(ConclusionStatus.proposed, record.record.status);
        try std.testing.expectEqual(Freshness.current, record.freshness);
        try std.testing.expectEqualStrings(comparison_statement, record.record.statement);
        try std.testing.expectApproxEqAbs(@as(f32, 0.95), record.record.confidence.alternatives[0], 1e-6);
    }

    // A new category supersedes the conclusion. The stored statement stays the old one.
    {
        const tx = try store.begin();
        try store.setProperty(tx, 5, "stripes", "no", 0.9);
        _ = try store.commit(tx);
    }
    {
        var result = try reevaluateCommitted(&store, id);
        defer result.deinit();
        try std.testing.expectEqualStrings(reasoning.superseded_reason, result.outcome.?.failed.reason);
        try std.testing.expectEqual(ConclusionStatus.retired, result.outcome.?.failed.status);
        try std.testing.expect(std.mem.indexOf(u8, result.deduction.statement, "left_only:none") != null);
        try std.testing.expect(!std.mem.eql(u8, comparison_statement, result.deduction.statement));
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        const record = (try store.getConclusion(view, id)).?;
        try std.testing.expectEqual(ConclusionStatus.retired, record.record.status);
        try std.testing.expectEqualStrings(comparison_statement, record.record.statement);
        try std.testing.expectEqualStrings(reasoning.superseded_reason, record.record.reason.?);
    }

    var view = try store.openView();
    defer store.closeView(&view) catch {};
    var missing = try reasoning.deduceComparison(&store, view, 4, 99, .{});
    defer missing.deinit();
    try std.testing.expectEqual(reasoning.Outcome.no_derivation, missing.outcome);
    try std.testing.expectEqualStrings("an object of the comparison is not in memory", missing.reason.?);
    try std.testing.expectError(error.NothingDerived, missing.proposal(null, null));
}

test "quantity observations convert, summarize, and a sample is not stored" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    {
        const tx = try store.begin();
        const provenance = try store.registerProvenance(tx, "test:scale", "a scale");
        try store.registerKey(tx, .{
            .key = "mass",
            .value_type = .quantity,
            .cardinality = .single,
            .inherited = false,
            .dimension = "mass",
            .unit = "kg",
        });
        const cat = try store.putObject(tx, 0, "cat", "", 1);
        const probe = try store.recordObservation(tx, .{
            .object = cat,
            .key = "mass",
            .magnitude = 1,
            .unit = "kg",
            .method = "scale",
            .provenance = provenance,
            .confidence = 1,
        });
        try std.testing.expectEqual(@as(ObservationId, 1), probe);
        try store.rollback(tx);
    }
    try std.testing.expectEqual(@as(ObservationId, 1), store.next_observation);
    try std.testing.expectEqual(@as(ObjectId, 1), store.next_object);

    const tx = try store.begin();
    const provenance = try store.registerProvenance(tx, "test:scale", "a scale");
    try store.registerKey(tx, .{
        .key = "mass",
        .value_type = .quantity,
        .cardinality = .single,
        .inherited = false,
        .dimension = "mass",
        .unit = "kg",
    });
    try store.registerKey(tx, .{ .key = "diet", .value_type = .text, .cardinality = .single, .inherited = false });
    try store.registerUnitConversion(tx, .{ .dimension = "mass", .from_unit = "block", .to_unit = "kg", .factor = 0.5 });
    try std.testing.expectError(error.UnitConversionExists, store.registerUnitConversion(tx, .{
        .dimension = "mass",
        .from_unit = "block",
        .to_unit = "kg",
        .factor = 0.5,
    }));
    try std.testing.expectError(error.InvalidUnitConversion, store.registerUnitConversion(tx, .{
        .dimension = "mass",
        .from_unit = "kg",
        .to_unit = "kg",
        .factor = 1,
    }));
    try std.testing.expectError(error.InvalidUnitConversion, store.registerUnitConversion(tx, .{
        .dimension = "mass",
        .from_unit = "slab",
        .to_unit = "kg",
        .factor = 0,
    }));
    const cat = try store.putObject(tx, 0, "cat", "", 1);
    const input: KernelStore.ObservationInput = .{
        .object = cat,
        .key = "mass",
        .magnitude = 2,
        .unit = "block",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    };
    try std.testing.expectError(error.InvalidMagnitude, store.recordObservation(tx, .{
        .object = cat,
        .key = "mass",
        .magnitude = std.math.nan(f64),
        .unit = "kg",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    }));
    try std.testing.expectError(error.MissingObservationMethod, store.recordObservation(tx, .{
        .object = cat,
        .key = "mass",
        .magnitude = 1,
        .unit = "kg",
        .method = " ",
        .provenance = provenance,
        .confidence = 0.9,
    }));
    try std.testing.expectError(error.NotAQuantity, store.recordObservation(tx, .{
        .object = cat,
        .key = "diet",
        .magnitude = 1,
        .unit = "kg",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    }));
    try std.testing.expectError(error.UnitConversionRequired, store.recordObservation(tx, .{
        .object = cat,
        .key = "mass",
        .magnitude = 1,
        .unit = "slab",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    }));
    try std.testing.expectError(error.ProvenanceNotFound, store.recordObservation(tx, .{
        .object = cat,
        .key = "mass",
        .magnitude = 1,
        .unit = "kg",
        .method = "scale",
        .provenance = 99,
        .confidence = 0.9,
    }));
    try std.testing.expectError(error.ObjectNotFound, store.recordObservation(tx, .{
        .object = 99,
        .key = "mass",
        .magnitude = 1,
        .unit = "kg",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    }));
    try std.testing.expectEqual(@as(ObservationId, 1), store.next_observation);

    const first = try store.recordObservation(tx, input);
    const second = try store.recordObservation(tx, .{
        .object = cat,
        .key = "mass",
        .magnitude = 3,
        .unit = "block",
        .method = " scale ",
        .provenance = provenance,
        .confidence = 0.9,
    });
    const juvenile = try store.recordObservation(tx, .{
        .object = cat,
        .key = "mass",
        .magnitude = 18,
        .unit = "block",
        .conditions = " juvenile ",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    });
    const quiet = try store.recordObservation(tx, .{
        .object = cat,
        .key = "mass",
        .magnitude = 100,
        .unit = "block",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.2,
    });
    const direct = try store.recordObservation(tx, .{
        .object = cat,
        .key = "mass",
        .magnitude = 4,
        .unit = "kg",
        .conditions = "direct",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    });
    try std.testing.expectError(error.ProvenanceInUse, store.discardProvenance(tx, provenance));
    _ = try store.commit(tx);

    try std.testing.expectEqual(@as(ObservationId, 1), first);
    try std.testing.expectEqual(@as(ObservationId, 2), second);
    const stored_first = store.observations.get(first).?;
    try std.testing.expectEqual(@as(f64, 1), stored_first.magnitude);
    try std.testing.expectEqual(@as(f64, 2), stored_first.reported_magnitude);
    try std.testing.expectEqualStrings("block", stored_first.reported_unit);
    try std.testing.expectEqualStrings("kg", stored_first.unit);
    try std.testing.expectEqualStrings("mass", stored_first.dimension);
    try std.testing.expectEqualStrings("scale", store.observations.get(second).?.method);
    try std.testing.expectEqual(@as(f64, 1.5), store.observations.get(second).?.magnitude);
    try std.testing.expectEqualStrings("juvenile", store.observations.get(juvenile).?.conditions);
    try std.testing.expectEqual(@as(f64, 4), store.observations.get(direct).?.magnitude);
    try std.testing.expectEqual(@as(f64, 4), store.observations.get(direct).?.reported_magnitude);

    var filtered = try store.openViewWithOptions(.{ .confidence_floor = 0.5 });
    defer store.closeView(&filtered) catch {};
    const summary = try store.quantitySummary(filtered, cat, "mass", "");
    try std.testing.expectEqual(@as(u64, 2), summary.sample_count);
    try std.testing.expectApproxEqAbs(@as(f64, 1.25), summary.center, 1e-12);
    try std.testing.expectApproxEqAbs(@sqrt(0.125), summary.spread, 1e-12);
    try std.testing.expectEqual(@as(f64, 1), summary.minimum);
    try std.testing.expectEqual(@as(f64, 1.5), summary.maximum);
    const young = try store.quantitySummary(filtered, cat, "mass", " juvenile ");
    try std.testing.expectEqual(@as(u64, 1), young.sample_count);
    try std.testing.expectEqual(@as(f64, 9), young.center);
    try std.testing.expectEqual(@as(f64, 0), young.spread);
    var open = try store.openView();
    defer store.closeView(&open) catch {};
    const with_quiet = try store.quantitySummary(open, cat, "mass", "");
    try std.testing.expectEqual(@as(u64, 3), with_quiet.sample_count);
    _ = quiet;

    const epoch_before = store.epoch;
    const next_before = store.next_observation;
    const count_before = store.observations.count();
    var left = try store.startRun(null, 42);
    defer left.deinit();
    var right = try store.startRun(null, 42);
    defer right.deinit();
    const draw_a = try store.sampleQuantity(filtered, &left, "sample", cat, "mass", "");
    const draw_b = try store.sampleQuantity(filtered, &right, "sample", cat, "mass", "");
    try std.testing.expectEqual(draw_a.observation, draw_b.observation);
    try std.testing.expectEqual(draw_a.magnitude, draw_b.magnitude);
    try std.testing.expectEqual(@as(u64, 1), draw_a.stream_position);
    try std.testing.expect(draw_a.observation == first or draw_a.observation == second);
    var untouched = try store.startRun(null, 42);
    defer untouched.deinit();
    try std.testing.expectError(error.NoObservations, store.sampleQuantity(filtered, &untouched, "sample", cat, "mass", "none"));
    try std.testing.expectEqual(@as(u64, 0), untouched.position("sample"));
    try std.testing.expectEqual(epoch_before, store.epoch);
    try std.testing.expectEqual(next_before, store.next_observation);
    try std.testing.expectEqual(count_before, store.observations.count());

    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};
    const pinned_summary = try store.quantitySummary(pinned, cat, "mass", "");
    {
        const later = try store.begin();
        _ = try store.recordObservation(later, .{
            .object = cat,
            .key = "mass",
            .magnitude = 8,
            .unit = "kg",
            .method = "scale",
            .provenance = provenance,
            .confidence = 0.9,
        });
        _ = try store.commit(later);
    }
    const pinned_after = try store.quantitySummary(pinned, cat, "mass", "");
    try std.testing.expectEqual(pinned_summary.sample_count, pinned_after.sample_count);
    var fresh = try store.openView();
    defer store.closeView(&fresh) catch {};
    const fresh_summary = try store.quantitySummary(fresh, cat, "mass", "");
    try std.testing.expectEqual(pinned_summary.sample_count + 1, fresh_summary.sample_count);

    var limited = try store.openViewWithBudget(0);
    defer store.closeView(&limited) catch {};
    try std.testing.expectError(error.BudgetExhausted, store.quantitySummary(limited, cat, "mass", ""));
    var closed = try store.openView();
    try store.closeView(&closed);
    try std.testing.expectError(error.ClosedView, store.quantitySummary(closed, cat, "mass", ""));
    try std.testing.expectError(error.ObjectNotFound, store.quantitySummary(fresh, 99, "mass", ""));
}

test "quantity observations replay and follow a one-level merge" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var run_id: RunId = 0;
    var stream_position: u64 = 0;
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        const tx = try store.begin();
        const provenance = try store.registerProvenance(tx, "test:scale", "a scale");
        try store.registerKey(tx, .{
            .key = "mass",
            .value_type = .quantity,
            .cardinality = .single,
            .inherited = false,
            .dimension = "mass",
            .unit = "kg",
        });
        try store.registerUnitConversion(tx, .{ .dimension = "mass", .from_unit = "block", .to_unit = "kg", .factor = 0.5 });
        _ = try store.putObject(tx, 1, "cat", "", 1);
        _ = try store.putObject(tx, 2, "copy", "", 1);
        _ = try store.recordObservation(tx, .{
            .object = 1,
            .key = "mass",
            .magnitude = 2,
            .unit = "block",
            .method = "scale",
            .provenance = provenance,
            .confidence = 0.9,
        });
        _ = try store.recordObservation(tx, .{
            .object = 1,
            .key = "mass",
            .magnitude = 3,
            .unit = "block",
            .method = "scale",
            .provenance = provenance,
            .confidence = 0.9,
        });
        _ = try store.commit(tx);

        var pinned = try store.openView();
        defer store.closeView(&pinned) catch {};
        const before = try store.quantitySummary(pinned, 1, "mass", "");
        try std.testing.expectEqual(@as(u64, 2), before.sample_count);
        const added = try store.begin();
        _ = try store.recordObservation(added, .{
            .object = 1,
            .key = "mass",
            .magnitude = 4,
            .unit = "kg",
            .method = "scale",
            .provenance = provenance,
            .confidence = 0.9,
        });
        _ = try store.commit(added);
        const pinned_after = try store.quantitySummary(pinned, 1, "mass", "");
        try std.testing.expectEqual(@as(u64, 2), pinned_after.sample_count);

        var view = try store.openView();
        defer store.closeView(&view) catch {};
        var random_run = try store.startRun(null, 7);
        defer random_run.deinit();
        const sample = try store.sampleQuantity(view, &random_run, "sample", 1, "mass", "");
        const recorded = try store.begin();
        try store.recordRun(recorded, &random_run);
        _ = try store.commit(recorded);
        run_id = random_run.id;
        stream_position = sample.stream_position;
        try std.testing.expectEqual(@as(usize, 3), store.observations.count());

        const merging = try store.begin();
        _ = try store.recordObservation(merging, .{
            .object = 2,
            .key = "mass",
            .magnitude = 5,
            .unit = "kg",
            .method = "scale",
            .provenance = provenance,
            .confidence = 0.9,
        });
        _ = try store.mergeObject(merging, 2, 1);
        try std.testing.expectError(error.ObjectMerged, store.recordObservation(merging, .{
            .object = 2,
            .key = "mass",
            .magnitude = 6,
            .unit = "kg",
            .method = "scale",
            .provenance = provenance,
            .confidence = 0.9,
        }));
        _ = try store.commit(merging);
        var merged_view = try store.openView();
        defer store.closeView(&merged_view) catch {};
        const through_survivor = try store.quantitySummary(merged_view, 1, "mass", "");
        try std.testing.expectEqual(@as(u64, 4), through_survivor.sample_count);
        try std.testing.expectEqual(@as(f64, 1), through_survivor.minimum);
        try std.testing.expectEqual(@as(f64, 5), through_survivor.maximum);
    }
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        const summary = try store.quantitySummary(view, 1, "mass", "");
        try std.testing.expectEqual(@as(u64, 4), summary.sample_count);
        try std.testing.expectEqual(@as(f64, 1), summary.minimum);
        try std.testing.expectEqual(@as(f64, 5), summary.maximum);
        var resumed = (try store.resumeRun(view, run_id)).?;
        defer resumed.deinit();
        try std.testing.expectEqual(stream_position, resumed.position("sample"));
        const again = try store.begin();
        const provenance = store.provenance_records.get(1).?.id;
        const added = try store.recordObservation(again, .{
            .object = 1,
            .key = "mass",
            .magnitude = 2,
            .unit = "block",
            .method = "scale",
            .provenance = provenance,
            .confidence = 0.9,
        });
        _ = try store.commit(again);
        try std.testing.expectEqual(@as(f64, 1), store.observations.get(added).?.magnitude);
        const rejected = try store.begin();
        try std.testing.expectError(error.ObjectMerged, store.recordObservation(rejected, .{
            .object = 2,
            .key = "mass",
            .magnitude = 1,
            .unit = "kg",
            .method = "scale",
            .provenance = provenance,
            .confidence = 0.9,
        }));
        try store.rollback(rejected);
    }
}

fn testLengthKey(store: *KernelStore, tx: Transaction, key: []const u8, unit: []const u8) !void {
    try store.registerKey(tx, .{
        .key = key,
        .value_type = .quantity,
        .cardinality = .single,
        .inherited = false,
        .dimension = "length",
        .unit = unit,
    });
}

fn testRatioKey(store: *KernelStore, tx: Transaction, key: []const u8) !void {
    try store.registerKey(tx, .{
        .key = key,
        .value_type = .quantity,
        .cardinality = .single,
        .inherited = false,
        .dimension = "ratio",
        .unit = "1",
    });
}

fn testObserve(
    store: *KernelStore,
    tx: Transaction,
    object: ObjectId,
    key: []const u8,
    magnitude: f64,
    unit: []const u8,
    provenance: ProvenanceId,
) !ObservationId {
    return store.recordObservation(tx, .{
        .object = object,
        .key = key,
        .magnitude = magnitude,
        .unit = unit,
        .method = "caliper",
        .provenance = provenance,
        .confidence = 0.9,
    });
}

test "a derived ratio stores its inputs and a later observation writes a new version" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    {
        const tx = try store.begin();
        const provenance = try store.registerProvenance(tx, "test:caliper", "a caliper");
        try testLengthKey(&store, tx, "head", "cm");
        try testLengthKey(&store, tx, "body", "cm");
        try testRatioKey(&store, tx, "head_to_body");
        const cat = try store.putObject(tx, 0, "cat", "", 1);
        _ = try testObserve(&store, tx, cat, "head", 2, "cm", provenance);
        _ = try store.recordObservation(tx, .{
            .object = cat,
            .key = "body",
            .magnitude = 2,
            .unit = "cm",
            .conditions = " adult ",
            .method = "caliper",
            .provenance = provenance,
            .confidence = 0.9,
        });
        const id = try store.recordDerivedQuantity(tx, .{
            .object = cat,
            .key = "head_to_body",
            .left_object = cat,
            .left_key = "head",
            .right_object = cat,
            .right_key = "body",
            .right_conditions = " adult ",
            .method = " caliper ",
            .provenance = provenance,
            .confidence = 0.9,
        });
        try std.testing.expectEqual(@as(DerivedQuantityId, 1), id);
        try std.testing.expectEqualStrings("adult", store.pending_derived.items[0].right.conditions);
        try std.testing.expectEqualStrings("caliper", store.pending_derived.items[0].method);
        try store.rollback(tx);
    }
    try std.testing.expectEqual(@as(DerivedQuantityId, 1), store.next_derived);
    try std.testing.expectEqual(@as(ObservationId, 1), store.next_observation);
    try std.testing.expectEqual(@as(ObjectId, 1), store.next_object);

    const tx = try store.begin();
    const provenance = try store.registerProvenance(tx, "test:caliper", "a caliper");
    try testLengthKey(&store, tx, "head", "cm");
    try testLengthKey(&store, tx, "body", "cm");
    try testLengthKey(&store, tx, "left_cm", "cm");
    try testLengthKey(&store, tx, "right_half", "halfcm");
    try testLengthKey(&store, tx, "noise_left", "cm");
    try testLengthKey(&store, tx, "noise_right", "cm");
    try testLengthKey(&store, tx, "wing", "cm");
    try testLengthKey(&store, tx, "tail", "cm");
    try testRatioKey(&store, tx, "head_to_body");
    try testRatioKey(&store, tx, "scaled");
    try testRatioKey(&store, tx, "noise_ratio");
    try testRatioKey(&store, tx, "wing_ratio");
    try store.registerKey(tx, .{
        .key = "mass",
        .value_type = .quantity,
        .cardinality = .single,
        .inherited = false,
        .dimension = "mass",
        .unit = "kg",
    });
    try store.registerKey(tx, .{ .key = "diet", .value_type = .text, .cardinality = .single, .inherited = false });
    try store.registerUnitConversion(tx, .{ .dimension = "length", .from_unit = "cm", .to_unit = "halfcm", .factor = 2 });
    const cat = try store.putObject(tx, 0, "cat", "", 1);
    const bird = try store.putObject(tx, 0, "bird", "", 1);
    const ratio: KernelStore.DerivedQuantityInput = .{
        .object = cat,
        .key = "head_to_body",
        .left_object = cat,
        .left_key = "head",
        .right_object = cat,
        .right_key = "body",
        .method = "caliper",
        .provenance = provenance,
        .confidence = 0.9,
    };
    try std.testing.expectError(error.ObjectNotFound, store.recordDerivedQuantity(tx, .{
        .object = 99,
        .key = "head_to_body",
        .left_object = cat,
        .left_key = "head",
        .right_object = cat,
        .right_key = "body",
        .method = "caliper",
        .provenance = provenance,
        .confidence = 0.9,
    }));
    try std.testing.expectError(error.UnregisteredPropertyKey, store.recordDerivedQuantity(tx, .{
        .object = cat,
        .key = "missing",
        .left_object = cat,
        .left_key = "head",
        .right_object = cat,
        .right_key = "body",
        .method = "caliper",
        .provenance = provenance,
        .confidence = 0.9,
    }));
    try std.testing.expectError(error.NotAQuantity, store.recordDerivedQuantity(tx, .{
        .object = cat,
        .key = "diet",
        .left_object = cat,
        .left_key = "head",
        .right_object = cat,
        .right_key = "body",
        .method = "caliper",
        .provenance = provenance,
        .confidence = 0.9,
    }));
    try std.testing.expectError(error.ProvenanceNotFound, store.recordDerivedQuantity(tx, .{
        .object = cat,
        .key = "head_to_body",
        .left_object = cat,
        .left_key = "head",
        .right_object = cat,
        .right_key = "body",
        .method = "caliper",
        .provenance = 99,
        .confidence = 0.9,
    }));
    try std.testing.expectError(error.MissingObservationMethod, store.recordDerivedQuantity(tx, .{
        .object = cat,
        .key = "head_to_body",
        .left_object = cat,
        .left_key = "head",
        .right_object = cat,
        .right_key = "body",
        .method = " ",
        .provenance = provenance,
        .confidence = 0.9,
    }));
    try std.testing.expectError(error.DimensionMismatch, store.recordDerivedQuantity(tx, .{
        .object = cat,
        .key = "head_to_body",
        .left_object = cat,
        .left_key = "head",
        .right_object = cat,
        .right_key = "mass",
        .method = "caliper",
        .provenance = provenance,
        .confidence = 0.9,
    }));
    try std.testing.expectError(error.NoObservations, store.recordDerivedQuantity(tx, ratio));
    try std.testing.expectEqual(@as(DerivedQuantityId, 1), store.next_derived);
    try std.testing.expectEqual(@as(ObservationId, 1), store.next_observation);

    _ = try testObserve(&store, tx, cat, "noise_left", 1, "cm", provenance);
    _ = try testObserve(&store, tx, cat, "noise_left", -1, "cm", provenance);
    _ = try testObserve(&store, tx, cat, "noise_right", 2, "cm", provenance);
    try std.testing.expectError(error.InvalidMagnitude, store.recordDerivedQuantity(tx, .{
        .object = cat,
        .key = "noise_ratio",
        .left_object = cat,
        .left_key = "noise_right",
        .right_object = cat,
        .right_key = "noise_left",
        .method = "caliper",
        .provenance = provenance,
        .confidence = 0.9,
    }));
    try std.testing.expectEqual(@as(DerivedQuantityId, 1), store.next_derived);

    const head_a = try testObserve(&store, tx, cat, "head", 2, "cm", provenance);
    const body_a = try testObserve(&store, tx, cat, "body", 2, "cm", provenance);
    const observations_before = store.pending_observations.items.len;
    const epoch_before = store.epoch;
    const derived = try store.recordDerivedQuantity(tx, ratio);
    try std.testing.expectEqual(observations_before, store.pending_observations.items.len);
    try std.testing.expectEqual(@as(usize, 0), store.observations.count());
    try std.testing.expectEqual(epoch_before, store.epoch);
    try std.testing.expectApproxEqAbs(@as(f64, 1), store.pending_derived.items[0].magnitude, 1e-12);
    try std.testing.expectEqualSlices(ObservationId, &.{head_a}, store.pending_derived.items[0].left.observations);
    const head_b = try testObserve(&store, tx, cat, "head", 4, "cm", provenance);
    const body_b = try testObserve(&store, tx, cat, "body", 2, "cm", provenance);
    try std.testing.expectError(error.DerivedQuantityExists, store.recordDerivedQuantity(tx, ratio));
    try std.testing.expectError(error.ProvenanceInUse, store.discardProvenance(tx, provenance));
    try std.testing.expectEqual(@as(DerivedQuantityId, 2), store.next_derived);

    const left_a = try testObserve(&store, tx, cat, "left_cm", 3, "cm", provenance);
    const left_b = try testObserve(&store, tx, cat, "left_cm", 3, "cm", provenance);
    const right_a = try testObserve(&store, tx, cat, "right_half", 4, "halfcm", provenance);
    const right_b = try testObserve(&store, tx, cat, "right_half", 4, "halfcm", provenance);
    try std.testing.expectError(error.UnitConversionRequired, store.recordDerivedQuantity(tx, .{
        .object = cat,
        .key = "scaled",
        .left_object = cat,
        .left_key = "left_cm",
        .right_object = cat,
        .right_key = "right_half",
        .method = "caliper",
        .provenance = provenance,
        .confidence = 0.9,
    }));
    try store.registerUnitConversion(tx, .{ .dimension = "length", .from_unit = "halfcm", .to_unit = "cm", .factor = 0.5 });
    const scaled = try store.recordDerivedQuantity(tx, .{
        .object = cat,
        .key = "scaled",
        .left_object = cat,
        .left_key = "left_cm",
        .right_object = cat,
        .right_key = "right_half",
        .method = "caliper",
        .provenance = provenance,
        .confidence = 0.9,
    });
    try std.testing.expectEqual(@as(DerivedQuantityId, 2), scaled);
    _ = try store.commit(tx);

    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const stored = (try store.getDerivedQuantity(view, cat, "head_to_body")).?;
    try std.testing.expectEqual(@as(u32, 1), stored.version);
    try std.testing.expectApproxEqAbs(@as(f64, 1.5), stored.magnitude, 1e-12);
    try std.testing.expectEqual(@as(f64, 0.5), stored.spread);
    try std.testing.expectEqual(@as(u64, 2), stored.left.sample_count);
    try std.testing.expectEqual(@as(u64, 2), stored.right.sample_count);
    try std.testing.expectEqualSlices(ObservationId, &.{ head_a, head_b }, stored.left.observations);
    try std.testing.expectEqualSlices(ObservationId, &.{ body_a, body_b }, stored.right.observations);
    try std.testing.expectEqualStrings("ratio", stored.dimension);
    try std.testing.expectEqualStrings("1", stored.unit);
    try std.testing.expect((try store.getProperty(view, cat, "head_to_body")) == null);
    try std.testing.expectEqual(@as(usize, 11), store.observations.count());
    const converted = (try store.getDerivedQuantity(view, cat, "scaled")).?;
    try std.testing.expectApproxEqAbs(@as(f64, 1.5), converted.magnitude, 1e-12);
    try std.testing.expectEqual(@as(f64, 0), converted.spread);
    try std.testing.expectEqualSlices(ObservationId, &.{ left_a, left_b }, converted.left.observations);
    try std.testing.expectEqualSlices(ObservationId, &.{ right_a, right_b }, converted.right.observations);
    var strict = try store.openViewWithOptions(.{ .confidence_floor = 0.95 });
    defer store.closeView(&strict) catch {};
    try std.testing.expect((try store.getDerivedQuantity(strict, cat, "head_to_body")) == null);
    {
        const again = try store.begin();
        try std.testing.expectError(error.DerivedQuantityExists, store.recordDerivedQuantity(again, ratio));
        try store.rollback(again);
    }

    const wing_tx = try store.begin();
    _ = try testObserve(&store, wing_tx, bird, "wing", 2, "cm", provenance);
    _ = try testObserve(&store, wing_tx, bird, "wing", 4, "cm", provenance);
    _ = try testObserve(&store, wing_tx, bird, "tail", 2, "cm", provenance);
    _ = try testObserve(&store, wing_tx, bird, "tail", 2, "cm", provenance);
    const wing_ratio = try store.recordDerivedQuantity(wing_tx, .{
        .object = bird,
        .key = "wing_ratio",
        .left_object = bird,
        .left_key = "wing",
        .right_object = bird,
        .right_key = "tail",
        .method = "caliper",
        .provenance = provenance,
        .confidence = 0.9,
    });
    _ = try store.commit(wing_tx);
    try std.testing.expectEqual(@as(DerivedQuantityId, 3), wing_ratio);
    try std.testing.expectEqual(@as(u32, 1), (try store.getDerivedQuantity(view, cat, "head_to_body")).?.version);

    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};
    const bad = try store.begin();
    _ = try testObserve(&store, bad, cat, "head", 6, "cm", provenance);
    _ = try testObserve(&store, bad, bird, "tail", -4, "cm", provenance);
    try std.testing.expectError(error.InvalidMagnitude, store.commit(bad));
    try std.testing.expectEqual(@as(usize, 1), store.pending_derived.items.len);
    try std.testing.expectEqual(derived, store.pending_derived.items[0].id);
    try std.testing.expectEqual(@as(u32, 2), store.pending_derived.items[0].version);
    try std.testing.expectError(error.InvalidMagnitude, store.commit(bad));
    try std.testing.expectEqual(@as(usize, 1), store.pending_derived.items.len);
    try store.rollback(bad);
    const unchanged = (try store.getDerivedQuantity(view, cat, "head_to_body")).?;
    try std.testing.expectEqual(@as(u32, 1), unchanged.version);
    try std.testing.expectApproxEqAbs(@as(f64, 1.5), unchanged.magnitude, 1e-12);

    const later = try store.begin();
    _ = try testObserve(&store, later, cat, "head", 6, "cm", provenance);
    _ = try store.commit(later);
    const pinned_record = (try store.getDerivedQuantity(pinned, cat, "head_to_body")).?;
    try std.testing.expectEqual(@as(u32, 1), pinned_record.version);
    try std.testing.expectApproxEqAbs(@as(f64, 1.5), pinned_record.magnitude, 1e-12);
    try std.testing.expectEqual(@as(u64, 2), pinned_record.left.sample_count);
    var fresh = try store.openView();
    defer store.closeView(&fresh) catch {};
    const revised = (try store.getDerivedQuantity(fresh, cat, "head_to_body")).?;
    try std.testing.expectEqual(@as(u32, 2), revised.version);
    try std.testing.expectApproxEqAbs(@as(f64, 2), revised.magnitude, 1e-12);
    try std.testing.expectEqual(try quantities.ratioSpread(&.{ 2, 4, 6 }, &.{ 2, 2 }), revised.spread);
    try std.testing.expectEqual(@as(u64, 3), revised.left.sample_count);
    try std.testing.expectEqual(@as(u64, 2), revised.right.sample_count);
    try std.testing.expectError(error.ObjectNotFound, store.getDerivedQuantity(fresh, 99, "head_to_body"));
}

test "a derived ratio replays with the observations that produced it" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        const tx = try durable.begin();
        const provenance = try durable.registerProvenance(tx, "test:caliper", "a caliper");
        try testLengthKey(&durable, tx, "head", "cm");
        try testLengthKey(&durable, tx, "body", "cm");
        try testRatioKey(&durable, tx, "head_to_body");
        _ = try durable.putObject(tx, 1, "cat", "", 1);
        _ = try durable.putObject(tx, 2, "copy", "", 1);
        const head_a = try testObserve(&durable, tx, 2, "head", 2, "cm", provenance);
        const body_a = try testObserve(&durable, tx, 2, "body", 2, "cm", provenance);
        const derived = try durable.recordDerivedQuantity(tx, .{
            .object = 1,
            .key = "head_to_body",
            .left_object = 2,
            .left_key = "head",
            .right_object = 2,
            .right_key = "body",
            .method = "caliper",
            .provenance = provenance,
            .confidence = 0.9,
        });
        const head_b = try testObserve(&durable, tx, 2, "head", 4, "cm", provenance);
        const body_b = try testObserve(&durable, tx, 2, "body", 2, "cm", provenance);
        _ = try durable.commit(tx);
        var view = try durable.openView();
        defer durable.closeView(&view) catch {};
        const stored = (try durable.getDerivedQuantity(view, 1, "head_to_body")).?;
        try std.testing.expectEqual(derived, stored.id);
        try std.testing.expectApproxEqAbs(@as(f64, 1.5), stored.magnitude, 1e-12);
        try std.testing.expectEqual(@as(f64, 0.5), stored.spread);
        try std.testing.expectEqualSlices(ObservationId, &.{ head_a, head_b }, stored.left.observations);
        try std.testing.expectEqualSlices(ObservationId, &.{ body_a, body_b }, stored.right.observations);
    }
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        var view = try durable.openView();
        defer durable.closeView(&view) catch {};
        const stored = (try durable.getDerivedQuantity(view, 1, "head_to_body")).?;
        try std.testing.expectEqual(@as(u32, 1), stored.version);
        try std.testing.expectApproxEqAbs(@as(f64, 1.5), stored.magnitude, 1e-12);
        try std.testing.expectEqual(@as(f64, 0.5), stored.spread);
        try std.testing.expectEqual(@as(u64, 2), stored.left.sample_count);
        const provenance = durable.provenance_records.get(1).?.id;
        const added = try durable.begin();
        _ = try testObserve(&durable, added, 2, "head", 6, "cm", provenance);
        _ = try durable.commit(added);
    }
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        var view = try durable.openView();
        defer durable.closeView(&view) catch {};
        const stored = (try durable.getDerivedQuantity(view, 1, "head_to_body")).?;
        try std.testing.expectEqual(@as(u32, 2), stored.version);
        try std.testing.expectApproxEqAbs(@as(f64, 2), stored.magnitude, 1e-12);
        try std.testing.expectEqual(try quantities.ratioSpread(&.{ 2, 4, 6 }, &.{ 2, 2 }), stored.spread);
        try std.testing.expectEqual(@as(u64, 3), stored.left.sample_count);
        const provenance = durable.provenance_records.get(1).?.id;
        const merging = try durable.begin();
        try testLengthKey(&durable, merging, "snout", "cm");
        try testLengthKey(&durable, merging, "torso", "cm");
        try testRatioKey(&durable, merging, "snout_ratio");
        _ = try testObserve(&durable, merging, 2, "snout", 2, "cm", provenance);
        _ = try testObserve(&durable, merging, 2, "snout", 4, "cm", provenance);
        _ = try testObserve(&durable, merging, 2, "torso", 2, "cm", provenance);
        _ = try testObserve(&durable, merging, 2, "torso", 2, "cm", provenance);
        _ = try durable.recordDerivedQuantity(merging, .{
            .object = 1,
            .key = "snout_ratio",
            .left_object = 2,
            .left_key = "snout",
            .right_object = 2,
            .right_key = "torso",
            .method = "caliper",
            .provenance = provenance,
            .confidence = 0.9,
        });
        _ = try durable.mergeObject(merging, 2, 1);
        try std.testing.expectError(error.ObjectMerged, testObserve(&durable, merging, 2, "snout", 6, "cm", provenance));
        try std.testing.expectError(error.ObjectMerged, durable.recordDerivedQuantity(merging, .{
            .object = 2,
            .key = "snout_ratio",
            .left_object = 1,
            .left_key = "snout",
            .right_object = 1,
            .right_key = "torso",
            .method = "caliper",
            .provenance = provenance,
            .confidence = 0.9,
        }));
        _ = try durable.commit(merging);
    }
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        var view = try durable.openView();
        defer durable.closeView(&view) catch {};
        const through_survivor = (try durable.getDerivedQuantity(view, 1, "snout_ratio")).?;
        try std.testing.expectEqual(@as(u32, 1), through_survivor.version);
        try std.testing.expectApproxEqAbs(@as(f64, 1.5), through_survivor.magnitude, 1e-12);
        try std.testing.expectEqual(@as(u64, 2), through_survivor.left.sample_count);
        try std.testing.expectEqual(@as(u64, 2), through_survivor.right.sample_count);
        const through_duplicate = (try durable.getDerivedQuantity(view, 2, "snout_ratio")).?;
        try std.testing.expectEqual(through_survivor.id, through_duplicate.id);
        const head = (try durable.getDerivedQuantity(view, 1, "head_to_body")).?;
        try std.testing.expectEqual(@as(u32, 2), head.version);
        const provenance = durable.provenance_records.get(1).?.id;
        const rejected = try durable.begin();
        try std.testing.expectError(error.ObjectMerged, testObserve(&durable, rejected, 2, "head", 1, "cm", provenance));
        try durable.rollback(rejected);
    }
}

const RatioMove = struct {
    left_key: []const u8,
    right_key: []const u8,
    ratio_key: []const u8,
    left_before: [2]f64,
    right_before: [2]f64,
    added: f64,
    magnitude_after: f64,
    /// True when the new center is strictly farther than twice the previous spread.
    mark: bool,
};

fn expectRatioMoves(
    store: *KernelStore,
    view: View,
    cat: ObjectId,
    moves: []const RatioMove,
    derived_ids: []const DerivedQuantityId,
    conclusion_ids: []const ConclusionId,
    control: ConclusionId,
) !void {
    for (moves, derived_ids, conclusion_ids) |move, derived_id, conclusion_id| {
        const stored = (try store.getDerivedQuantity(view, cat, move.ratio_key)).?;
        const left_after = [_]f64{ move.left_before[0], move.left_before[1], move.added };
        try std.testing.expectEqual(derived_id, stored.id);
        try std.testing.expectEqual(@as(u32, 2), stored.version);
        try std.testing.expectEqual(move.magnitude_after, stored.magnitude);
        try std.testing.expectEqual(try quantities.ratioSpread(&left_after, &move.right_before), stored.spread);
        try std.testing.expectEqual(@as(u64, 3), stored.left.sample_count);
        if (move.mark) {
            _ = try expectConclusion(store, view, conclusion_id, 2, .proposed, .stale);
        } else {
            _ = try expectConclusion(store, view, conclusion_id, 1, .proposed, .current);
        }
    }
    _ = try expectConclusion(store, view, control, 1, .proposed, .current);
}

test "a derived ratio marks a conclusion only past twice its previous spread" {
    // From {2, 4} over {2, 2} the center is 1.5 and the spread is 0.5, so twice
    // that spread is 1. Adding 3 keeps the center. Adding 9 moves it to 2.5, a
    // distance of exactly 1, which stays unmarked. Adding 12 moves it to 3.
    // A constant series has spread 0: another copy of the same value does not
    // mark, and any other center does.
    const moves = [_]RatioMove{
        .{ .left_key = "head_hold", .right_key = "body_hold", .ratio_key = "ratio_hold", .left_before = .{ 2, 4 }, .right_before = .{ 2, 2 }, .added = 3, .magnitude_after = 1.5, .mark = false },
        .{ .left_key = "head_edge", .right_key = "body_edge", .ratio_key = "ratio_edge", .left_before = .{ 2, 4 }, .right_before = .{ 2, 2 }, .added = 9, .magnitude_after = 2.5, .mark = false },
        .{ .left_key = "head_move", .right_key = "body_move", .ratio_key = "ratio_move", .left_before = .{ 2, 4 }, .right_before = .{ 2, 2 }, .added = 12, .magnitude_after = 3, .mark = true },
        .{ .left_key = "head_list", .right_key = "body_list", .ratio_key = "ratio_list", .left_before = .{ 4, 4 }, .right_before = .{ 2, 2 }, .added = 4, .magnitude_after = 2, .mark = false },
        .{ .left_key = "head_zero", .right_key = "body_zero", .ratio_key = "ratio_zero", .left_before = .{ 4, 4 }, .right_before = .{ 2, 2 }, .added = 10, .magnitude_after = 3, .mark = true },
    };
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var cat: ObjectId = 0;
    var derived_ids: [moves.len]DerivedQuantityId = undefined;
    var conclusion_ids: [moves.len]ConclusionId = undefined;
    var control: ConclusionId = 0;
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        const tx = try durable.begin();
        const provenance = try durable.registerProvenance(tx, "test:caliper", "a caliper");
        cat = try durable.putObject(tx, 0, "cat", "", 1);
        for (moves) |move| {
            try testLengthKey(&durable, tx, move.left_key, "cm");
            try testLengthKey(&durable, tx, move.right_key, "cm");
            try testRatioKey(&durable, tx, move.ratio_key);
        }
        _ = try durable.commit(tx);
        const base = try durable.begin();
        for (moves) |move| {
            for (move.left_before) |magnitude| _ = try testObserve(&durable, base, cat, move.left_key, magnitude, "cm", provenance);
            for (move.right_before) |magnitude| _ = try testObserve(&durable, base, cat, move.right_key, magnitude, "cm", provenance);
        }
        for (moves, 0..) |move, index| {
            derived_ids[index] = try durable.recordDerivedQuantity(base, .{
                .object = cat,
                .key = move.ratio_key,
                .left_object = cat,
                .left_key = move.left_key,
                .right_object = cat,
                .right_key = move.right_key,
                .method = "caliper",
                .provenance = provenance,
                .confidence = 0.9,
            });
            const dependency = [_]Dependency{.{ .kind = .derived, .id = derived_ids[index] }};
            conclusion_ids[index] = try durable.putConclusion(base, .{
                .statement = "the recorded ratio is the one this conclusion used",
                .plan = .{ .kind = .property_value, .subject = cat, .key = "note", .value = "held" },
                .confidence = exactConfidence(0.9),
                .dependencies = &dependency,
            });
        }
        const object_only = [_]Dependency{.{ .kind = .object, .id = cat }};
        control = try durable.putConclusion(base, .{
            .statement = "the cat remains whether or not a ratio moves",
            .plan = .{ .kind = .property_value, .subject = cat, .key = "note", .value = "held" },
            .confidence = exactConfidence(0.9),
            .dependencies = &object_only,
        });
        _ = try durable.commit(base);
        var pinned = try durable.openView();
        defer durable.closeView(&pinned) catch {};
        for (moves, derived_ids) |move, derived_id| {
            const stored = (try durable.getDerivedQuantity(pinned, cat, move.ratio_key)).?;
            try std.testing.expectEqual(derived_id, stored.id);
            try std.testing.expectEqual(@as(u32, 1), stored.version);
            try std.testing.expectEqual(try quantities.ratioSpread(&move.left_before, &move.right_before), stored.spread);
        }
        const changed = try durable.begin();
        for (moves) |move| _ = try testObserve(&durable, changed, cat, move.left_key, move.added, "cm", provenance);
        _ = try durable.commit(changed);
        const kept = (try durable.getDerivedQuantity(pinned, cat, moves[2].ratio_key)).?;
        try std.testing.expectEqual(@as(u32, 1), kept.version);
        try std.testing.expectEqual(@as(f64, 1.5), kept.magnitude);
        try std.testing.expectEqual(@as(f64, 0.5), kept.spread);
        _ = try expectConclusion(&durable, pinned, conclusion_ids[2], 1, .proposed, .current);
        var fresh = try durable.openView();
        defer durable.closeView(&fresh) catch {};
        try expectRatioMoves(&durable, fresh, cat, &moves, &derived_ids, &conclusion_ids, control);
    }
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        var view = try durable.openView();
        defer durable.closeView(&view) catch {};
        try expectRatioMoves(&durable, view, cat, &moves, &derived_ids, &conclusion_ids, control);
    }
}

const CheckMove = struct {
    left_key: []const u8,
    right_key: []const u8,
    ratio_key: []const u8,
    /// A strict goal requires four reference values, so three stay unchecked.
    strict: bool,
    /// The wide reference keeps a center of 3 inside the widened range.
    wide: bool,
    added: f64,
    magnitude_after: f64,
    before: RatioCheckResult,
    after: RatioCheckResult,
    mark: bool,
};

fn expectCheckedRatio(
    store: *KernelStore,
    view: View,
    cat: ObjectId,
    key: []const u8,
    derived_id: DerivedQuantityId,
    version: u32,
    magnitude: f64,
    result: RatioCheckResult,
    goal: GoalId,
    reference: []const f64,
    minimum: u32,
    conclusion: ConclusionId,
    conclusion_version: u32,
    freshness: Freshness,
) !void {
    const stored = (try store.getDerivedQuantity(view, cat, key)).?;
    try std.testing.expectEqual(derived_id, stored.id);
    try std.testing.expectEqual(version, stored.version);
    try std.testing.expectEqual(magnitude, stored.magnitude);
    try std.testing.expectEqual(result, stored.ratio_result.?);
    try std.testing.expectEqual(goal, stored.ratio_goal.?);
    try std.testing.expectEqual(@as(f32, 0.25), stored.ratio_margin.?);
    try std.testing.expectEqual(minimum, stored.ratio_minimum_size.?);
    try std.testing.expectEqualSlices(f64, reference, stored.ratio_reference);
    _ = try expectConclusion(store, view, conclusion, conclusion_version, .proposed, freshness);
}

test "a changed ratio-check result marks a conclusion inside the spread tolerance" {
    // Previous center 1.5 and spread 0.5, so a distance of 1 stays inside the
    // center rule. The fit reference widens to [0.25, 1.75]. The foot 1.75 is
    // inside with score 0. 2.5 is outside. The wide reference keeps 3 inside.
    const fit_reference = [_]f64{ 0.5, 1.0, 1.5 };
    const wide_reference = [_]f64{ 0.5, 1.5, 3.0 };
    const checks = [_]CheckMove{
        .{ .left_key = "head_hold", .right_key = "body_hold", .ratio_key = "ratio_hold", .strict = false, .wide = false, .added = 3, .magnitude_after = 1.5, .before = .inside, .after = .inside, .mark = false },
        .{ .left_key = "head_foot", .right_key = "body_foot", .ratio_key = "ratio_foot", .strict = false, .wide = false, .added = 4.5, .magnitude_after = 1.75, .before = .inside, .after = .inside, .mark = false },
        .{ .left_key = "head_flip", .right_key = "body_flip", .ratio_key = "ratio_flip", .strict = false, .wide = false, .added = 9, .magnitude_after = 2.5, .before = .inside, .after = .outside, .mark = true },
        .{ .left_key = "head_center", .right_key = "body_center", .ratio_key = "ratio_center", .strict = false, .wide = true, .added = 12, .magnitude_after = 3, .before = .inside, .after = .inside, .mark = true },
        .{ .left_key = "head_open", .right_key = "body_open", .ratio_key = "ratio_open", .strict = true, .wide = false, .added = 3, .magnitude_after = 1.5, .before = .unchecked, .after = .unchecked, .mark = false },
    };
    try std.testing.expect(!quantities.quantityMoved(1.5, 0.5, 1.5));
    try std.testing.expect(!quantities.quantityMoved(1.5, 0.5, 1.75));
    try std.testing.expect(!quantities.quantityMoved(1.5, 0.5, 2.5));
    try std.testing.expect(quantities.quantityMoved(1.5, 0.5, 3));
    const foot = try walls.proportionReport(1.75, &fit_reference, 0.25, 3);
    try std.testing.expect(foot.inside_widened_range.?);
    try std.testing.expectEqual(@as(f64, 0), foot.score.?);
    const outside = try walls.proportionReport(2.5, &fit_reference, 0.25, 3);
    try std.testing.expect(!outside.inside_widened_range.?);
    const center = try walls.proportionReport(3.0, &wide_reference, 0.25, 3);
    try std.testing.expect(center.inside_widened_range.?);
    const short = try walls.proportionReport(1.5, &fit_reference, 0.25, 4);
    try std.testing.expect(short.unchecked);
    try std.testing.expect(short.inside_widened_range == null);

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var cat: ObjectId = 0;
    var fit: GoalId = 0;
    var strict: GoalId = 0;
    var derived_ids: [checks.len]DerivedQuantityId = undefined;
    var conclusion_ids: [checks.len]ConclusionId = undefined;
    var control: ConclusionId = 0;
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        const tx = try durable.begin();
        const provenance = try durable.registerProvenance(tx, "test:caliper", "a caliper");
        cat = try durable.putObject(tx, 0, "cat", "", 1);
        for (checks) |move| {
            try testLengthKey(&durable, tx, move.left_key, "cm");
            try testLengthKey(&durable, tx, move.right_key, "cm");
            try testRatioKey(&durable, tx, move.ratio_key);
        }
        fit = try durable.putGoal(tx, .{
            .goal_type = .explain,
            .request = "is the ratio inside the widened group",
            .criterion = "a reference of at least three",
            .budget = unit_goal_budget,
            .mode = selectMode(.{ .explicit = .factual }).selected,
            .proportion_margin = 0.25,
            .minimum_reference_size = 3,
        });
        strict = try durable.putGoal(tx, .{
            .goal_type = .explain,
            .request = "is the ratio inside a larger group",
            .criterion = "a reference of at least four",
            .budget = unit_goal_budget,
            .mode = selectMode(.{ .explicit = .factual }).selected,
            .proportion_margin = 0.25,
            .minimum_reference_size = 4,
        });
        _ = try durable.commit(tx);

        const base = try durable.begin();
        for (checks) |move| {
            for ([_]f64{ 2, 4 }) |magnitude| _ = try testObserve(&durable, base, cat, move.left_key, magnitude, "cm", provenance);
            for ([_]f64{ 2, 2 }) |magnitude| _ = try testObserve(&durable, base, cat, move.right_key, magnitude, "cm", provenance);
        }
        for (checks, 0..) |move, index| {
            const goal = if (move.strict) strict else fit;
            const reference: []const f64 = if (move.wide) &wide_reference else &fit_reference;
            derived_ids[index] = try durable.recordDerivedQuantity(base, .{
                .object = cat,
                .key = move.ratio_key,
                .left_object = cat,
                .left_key = move.left_key,
                .right_object = cat,
                .right_key = move.right_key,
                .method = "caliper",
                .provenance = provenance,
                .confidence = 0.9,
            });
            const outcome = try durable.recordRatioCheck(base, derived_ids[index], goal, reference);
            try std.testing.expectEqual(move.before, outcome);
            const dependency = [_]Dependency{.{ .kind = .derived, .id = derived_ids[index] }};
            conclusion_ids[index] = try durable.putConclusion(base, .{
                .statement = "the recorded ratio is the one this conclusion used",
                .plan = .{ .kind = .property_value, .subject = cat, .key = "note", .value = "held" },
                .confidence = exactConfidence(0.9),
                .dependencies = &dependency,
            });
        }
        const object_only = [_]Dependency{.{ .kind = .object, .id = cat }};
        control = try durable.putConclusion(base, .{
            .statement = "the cat remains whether or not a ratio check flips",
            .plan = .{ .kind = .property_value, .subject = cat, .key = "note", .value = "held" },
            .confidence = exactConfidence(0.9),
            .dependencies = &object_only,
        });
        _ = try durable.commit(base);

        const repeat = try durable.begin();
        const same = try durable.recordRatioCheck(repeat, derived_ids[0], fit, &fit_reference);
        try std.testing.expectEqual(RatioCheckResult.inside, same);
        try std.testing.expectEqual(@as(usize, 0), durable.pending_derived.items.len);
        _ = try durable.commit(repeat);

        const missing_ratio = try durable.begin();
        try std.testing.expectError(error.DerivedQuantityNotFound, durable.recordRatioCheck(missing_ratio, 0, fit, &fit_reference));
        try durable.rollback(missing_ratio);
        const missing_goal = try durable.begin();
        try std.testing.expectError(error.GoalNotFound, durable.recordRatioCheck(missing_goal, derived_ids[0], 0, &fit_reference));
        try durable.rollback(missing_goal);
        const not_finite = try durable.begin();
        const bad_reference = [_]f64{ 0.5, std.math.nan(f64), 1.5 };
        try std.testing.expectError(error.InvalidMagnitude, durable.recordRatioCheck(not_finite, derived_ids[0], fit, &bad_reference));
        try durable.rollback(not_finite);
        const same_transaction = try durable.begin();
        const fresh_goal = try durable.putGoal(same_transaction, .{
            .goal_type = .explain,
            .request = "a goal created beside the check",
            .criterion = "not yet committed",
            .budget = unit_goal_budget,
            .mode = selectMode(.{ .explicit = .factual }).selected,
            .proportion_margin = 0.25,
            .minimum_reference_size = 3,
        });
        try std.testing.expectError(error.InvalidGoal, durable.recordRatioCheck(same_transaction, derived_ids[0], fresh_goal, &fit_reference));
        try durable.rollback(same_transaction);

        var pinned = try durable.openView();
        defer durable.closeView(&pinned) catch {};
        for (checks, derived_ids, conclusion_ids) |move, derived_id, conclusion_id| {
            const goal = if (move.strict) strict else fit;
            const reference: []const f64 = if (move.wide) &wide_reference else &fit_reference;
            const minimum: u32 = if (move.strict) 4 else 3;
            try expectCheckedRatio(&durable, pinned, cat, move.ratio_key, derived_id, 1, 1.5, move.before, goal, reference, minimum, conclusion_id, 1, .current);
            const stored = (try durable.getDerivedQuantity(pinned, cat, move.ratio_key)).?;
            try std.testing.expectEqual(@as(f64, 0.5), stored.spread);
        }
        _ = try expectConclusion(&durable, pinned, control, 1, .proposed, .current);

        const changed = try durable.begin();
        for (checks) |move| _ = try testObserve(&durable, changed, cat, move.left_key, move.added, "cm", provenance);
        _ = try durable.commit(changed);
        for (checks, derived_ids, conclusion_ids) |move, derived_id, conclusion_id| {
            const goal = if (move.strict) strict else fit;
            const reference: []const f64 = if (move.wide) &wide_reference else &fit_reference;
            const minimum: u32 = if (move.strict) 4 else 3;
            try expectCheckedRatio(&durable, pinned, cat, move.ratio_key, derived_id, 1, 1.5, move.before, goal, reference, minimum, conclusion_id, 1, .current);
        }
        var fresh = try durable.openView();
        defer durable.closeView(&fresh) catch {};
        for (checks, derived_ids, conclusion_ids) |move, derived_id, conclusion_id| {
            const goal = if (move.strict) strict else fit;
            const reference: []const f64 = if (move.wide) &wide_reference else &fit_reference;
            const minimum: u32 = if (move.strict) 4 else 3;
            const freshness: Freshness = if (move.mark) .stale else .current;
            const conclusion_version: u32 = if (move.mark) 2 else 1;
            try expectCheckedRatio(&durable, fresh, cat, move.ratio_key, derived_id, 2, move.magnitude_after, move.after, goal, reference, minimum, conclusion_id, conclusion_version, freshness);
        }
        _ = try expectConclusion(&durable, fresh, control, 1, .proposed, .current);

        var open_index: usize = 0;
        for (checks, 0..) |move, index| {
            if (move.strict) open_index = index;
        }
        const retarget = try durable.begin();
        const became = try durable.recordRatioCheck(retarget, derived_ids[open_index], fit, &fit_reference);
        try std.testing.expectEqual(RatioCheckResult.inside, became);
        _ = try durable.commit(retarget);
        try expectCheckedRatio(&durable, pinned, cat, checks[open_index].ratio_key, derived_ids[open_index], 1, 1.5, .unchecked, strict, &fit_reference, 4, conclusion_ids[open_index], 1, .current);
        var later = try durable.openView();
        defer durable.closeView(&later) catch {};
        try expectCheckedRatio(&durable, later, cat, checks[open_index].ratio_key, derived_ids[open_index], 3, 1.5, .inside, fit, &fit_reference, 3, conclusion_ids[open_index], 2, .stale);
        _ = try expectConclusion(&durable, later, control, 1, .proposed, .current);
        for (checks, derived_ids, conclusion_ids) |move, derived_id, conclusion_id| {
            if (move.strict) continue;
            const reference: []const f64 = if (move.wide) &wide_reference else &fit_reference;
            const freshness: Freshness = if (move.mark) .stale else .current;
            const conclusion_version: u32 = if (move.mark) 2 else 1;
            try expectCheckedRatio(&durable, later, cat, move.ratio_key, derived_id, 2, move.magnitude_after, move.after, fit, reference, 3, conclusion_id, conclusion_version, freshness);
        }
    }
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        var view = try durable.openView();
        defer durable.closeView(&view) catch {};
        var open_index: usize = 0;
        for (checks, 0..) |move, index| {
            if (move.strict) open_index = index;
        }
        try expectCheckedRatio(&durable, view, cat, checks[open_index].ratio_key, derived_ids[open_index], 3, 1.5, .inside, fit, &fit_reference, 3, conclusion_ids[open_index], 2, .stale);
        _ = try expectConclusion(&durable, view, control, 1, .proposed, .current);
        for (checks, derived_ids, conclusion_ids) |move, derived_id, conclusion_id| {
            if (move.strict) continue;
            const reference: []const f64 = if (move.wide) &wide_reference else &fit_reference;
            const freshness: Freshness = if (move.mark) .stale else .current;
            const conclusion_version: u32 = if (move.mark) 2 else 1;
            try expectCheckedRatio(&durable, view, cat, move.ratio_key, derived_id, 2, move.magnitude_after, move.after, fit, reference, 3, conclusion_id, conclusion_version, freshness);
        }
    }
}

const hypothesis_thresholds: HypothesisThresholds = .{
    .support = 0.6,
    .refutation = 0.8,
    .acceptance = 0.9,
    .minimum_confirming = 2,
};
const hypothesis_dependencies = [_]Dependency{
    .{ .kind = .object, .id = 2 },
    .{ .kind = .object, .id = 1 },
};
const animal_element: EvidenceElement = .{ .dependency = .{ .kind = .object, .id = 1 }, .confidence = 0.9 };
const cat_element: EvidenceElement = .{ .dependency = .{ .kind = .object, .id = 2 }, .confidence = 0.9 };

fn hypothesisGoal(store: *KernelStore, tx: Transaction, thresholds: ?HypothesisThresholds) !GoalId {
    return store.putGoal(tx, .{
        .goal_type = .explain,
        .request = "is a cat an animal",
        .criterion = "a tested hypothesis",
        .budget = unit_goal_budget,
        .mode = selectMode(.{ .explicit = .factual }).selected,
        .hypothesis_thresholds = thresholds,
    });
}

fn putHypothesis(store: *KernelStore, tx: Transaction, goal: GoalId, claim: HypothesisClaim) !ConclusionId {
    return store.putConclusion(tx, .{
        .statement = "cat is an animal",
        .plan = cat_is_animal,
        .confidence = exactConfidence(0.95),
        .goal = goal,
        .hypothesis = true,
        .claim = claim,
        .dependencies = &hypothesis_dependencies,
    });
}

fn testEvidence(
    store: *KernelStore,
    tx: Transaction,
    conclusion: ConclusionId,
    outcome: EvidenceOutcome,
    confidence: f32,
    element: EvidenceElement,
    held_out: bool,
    independent: bool,
    failed: ?bool,
) !EvidenceId {
    return store.recordHypothesisEvidence(tx, .{
        .conclusion = conclusion,
        .prediction = "cat is an animal",
        .outcome = outcome,
        .confidence = confidence,
        .held_out = held_out,
        .independent_of_refutation = independent,
        .statistical_test_failed = failed,
        .elements = &.{element},
    });
}

test "a hypothesis moves only through recorded evidence and goal thresholds" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    _ = try conclusionFixture(&store);

    {
        const tx = try store.begin();
        try std.testing.expectError(error.InvalidGoal, hypothesisGoal(&store, tx, .{
            .support = 0.8,
            .refutation = 0.8,
            .acceptance = 0.7,
            .minimum_confirming = 1,
        }));
        try store.rollback(tx);
    }
    {
        const tx = try store.begin();
        const goal = try hypothesisGoal(&store, tx, hypothesis_thresholds);
        const id = try putHypothesis(&store, tx, goal, .universal);
        const evidence = try testEvidence(&store, tx, id, .confirming, 0.95, animal_element, true, false, null);
        try std.testing.expectEqual(@as(EvidenceId, 1), evidence);
        try std.testing.expectError(error.InvalidEvidence, testEvidence(&store, tx, id, .disconfirming, 0.95, cat_element, false, false, true));
        try store.rollback(tx);
        try std.testing.expectEqual(@as(EvidenceId, 1), store.next_evidence);
        try std.testing.expectEqual(@as(ConclusionId, 1), store.next_conclusion);
    }
    {
        const tx = try store.begin();
        const goal = try hypothesisGoal(&store, tx, hypothesis_thresholds);
        const id = try putHypothesis(&store, tx, goal, .universal);
        _ = try testEvidence(&store, tx, id, .confirming, 0.95, animal_element, false, false, null);
        _ = try testEvidence(&store, tx, id, .confirming, 0.95, cat_element, false, false, null);
        try std.testing.expectEqual(ConclusionStatus.tested, try store.advanceHypothesis(tx, id));
        try std.testing.expectError(error.NothingToAdvance, store.advanceHypothesis(tx, id));
        _ = try testEvidence(&store, tx, id, .confirming, 0.95, animal_element, true, false, null);
        _ = try testEvidence(&store, tx, id, .confirming, 0.95, cat_element, true, false, null);
        try std.testing.expectError(error.InvalidStatusTransition, store.exhaustHypothesisBudget(tx, id));
        try std.testing.expectEqual(ConclusionStatus.supported, try store.advanceHypothesis(tx, id));
        try store.rollback(tx);
    }
    {
        const tx = try store.begin();
        const goal = try hypothesisGoal(&store, tx, hypothesis_thresholds);
        const id = try putHypothesis(&store, tx, goal, .universal);
        _ = try testEvidence(&store, tx, id, .confirming, 0.95, animal_element, true, false, null);
        try std.testing.expectEqual(ConclusionStatus.tested, try store.advanceHypothesis(tx, id));
        _ = try testEvidence(&store, tx, id, .confirming, 0.95, cat_element, true, false, null);
        _ = try testEvidence(&store, tx, id, .disconfirming, 0.5, cat_element, false, false, null);
        try std.testing.expectError(error.NothingToAdvance, store.advanceHypothesis(tx, id));
        const refuting = try testEvidence(&store, tx, id, .disconfirming, 0.95, cat_element, false, false, null);
        try std.testing.expectEqual(ConclusionStatus.refuted, try store.advanceHypothesis(tx, id));
        const refuted = store.conclusionForWrite(id).?;
        try std.testing.expectEqualSlices(EvidenceId, &.{refuting}, refuted.refuting_evidence);
        try std.testing.expectError(error.EvidenceNotIndependent, store.reopenHypothesis(tx, id));
        _ = try testEvidence(&store, tx, id, .neutral, 0.9, cat_element, false, true, null);
        try std.testing.expectError(error.EvidenceNotIndependent, store.reopenHypothesis(tx, id));
        _ = try testEvidence(&store, tx, id, .neutral, 0.9, animal_element, false, true, null);
        try store.reopenHypothesis(tx, id);
        const reopened = store.conclusionForWrite(id).?;
        try std.testing.expectEqual(ConclusionStatus.proposed, reopened.status);
        try std.testing.expectEqual(refuted.version, reopened.reopened_from_version.?);
        try std.testing.expectError(error.InvalidStatusTransition, store.acceptConclusion(tx, id));
        try store.rollback(tx);
    }
    {
        const tx = try store.begin();
        const goal = try hypothesisGoal(&store, tx, hypothesis_thresholds);
        const id = try putHypothesis(&store, tx, goal, .statistical);
        _ = try testEvidence(&store, tx, id, .disconfirming, 0.95, cat_element, false, false, false);
        try std.testing.expectEqual(ConclusionStatus.tested, try store.advanceHypothesis(tx, id));
        try std.testing.expectError(error.NothingToAdvance, store.advanceHypothesis(tx, id));
        try store.exhaustHypothesisBudget(tx, id);
        try std.testing.expectEqual(ConclusionStatus.inconclusive, store.conclusionForWrite(id).?.status);
        try std.testing.expectError(error.NothingToAdvance, store.advanceHypothesis(tx, id));
        _ = try testEvidence(&store, tx, id, .disconfirming, 0.95, cat_element, false, false, true);
        try std.testing.expectError(error.NothingToAdvance, store.advanceHypothesis(tx, id));
        try store.rollback(tx);
    }
    {
        const tx = try store.begin();
        const goal = try hypothesisGoal(&store, tx, null);
        const id = try putHypothesis(&store, tx, goal, .universal);
        _ = try testEvidence(&store, tx, id, .confirming, 0.95, animal_element, true, false, null);
        try std.testing.expectEqual(ConclusionStatus.tested, try store.advanceHypothesis(tx, id));
        try std.testing.expectError(error.ThresholdNotRecorded, store.advanceHypothesis(tx, id));
        try store.rollback(tx);
    }
}

test "a hypothesis transition replays with the evidence that justified it" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var hypothesis: ConclusionId = 0;
    var dependent: ConclusionId = 0;
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        _ = try conclusionFixture(&durable);
        const tx = try durable.begin();
        const goal = try hypothesisGoal(&durable, tx, hypothesis_thresholds);
        hypothesis = try putHypothesis(&durable, tx, goal, .universal);
        _ = try testEvidence(&durable, tx, hypothesis, .confirming, 0.95, animal_element, true, false, null);
        _ = try testEvidence(&durable, tx, hypothesis, .confirming, 0.95, cat_element, true, false, null);
        try std.testing.expectEqual(ConclusionStatus.tested, try durable.advanceHypothesis(tx, hypothesis));
        _ = try durable.commit(tx);
    }
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        var view = try durable.openView();
        defer durable.closeView(&view) catch {};
        const record = (try durable.getConclusion(view, hypothesis)).?;
        try std.testing.expectEqual(ConclusionStatus.tested, record.record.status);
        try std.testing.expectEqual(@as(u32, 2), record.record.version);
        var evidence = try durable.listHypothesisEvidence(view, hypothesis);
        defer evidence.deinit(durable.allocator);
        try std.testing.expectEqual(@as(usize, 2), evidence.items.len);
        const tx = try durable.begin();
        try std.testing.expectEqual(ConclusionStatus.supported, try durable.advanceHypothesis(tx, hypothesis));
        try durable.acceptHypothesis(tx, hypothesis);
        _ = try durable.commit(tx);
        const linked = try durable.begin();
        dependent = try durable.putConclusion(linked, .{
            .statement = "a cat being an animal is in use",
            .plan = cat_is_animal,
            .confidence = exactConfidence(0.9),
            .dependencies = &.{ .{ .kind = .object, .id = 2 }, .{ .kind = .object, .id = 1 }, .{ .kind = .conclusion, .id = hypothesis } },
        });
        _ = try testEvidence(&durable, linked, hypothesis, .disconfirming, 0.5, cat_element, false, false, null);
        try durable.openHypothesisReview(linked, hypothesis);
        _ = try durable.commit(linked);
    }
    var pinned_epoch: Epoch = 0;
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        var pinned = try durable.openView();
        defer durable.closeView(&pinned) catch {};
        pinned_epoch = pinned.epoch;
        const before = (try durable.getConclusion(pinned, hypothesis)).?;
        try std.testing.expectEqual(ConclusionStatus.accepted, before.record.status);
        try std.testing.expect(before.record.under_review);
        const tx = try durable.begin();
        _ = try testEvidence(&durable, tx, hypothesis, .disconfirming, 0.95, cat_element, false, false, null);
        try std.testing.expectEqual(ConclusionStatus.refuted, try durable.resolveHypothesisReview(tx, hypothesis));
        _ = try durable.commit(tx);
        const kept = (try durable.getConclusion(pinned, hypothesis)).?;
        try std.testing.expectEqual(ConclusionStatus.accepted, kept.record.status);
        try std.testing.expect(kept.record.under_review);
        var fresh = try durable.openView();
        defer durable.closeView(&fresh) catch {};
        const refuted = (try durable.getConclusion(fresh, hypothesis)).?;
        try std.testing.expectEqual(ConclusionStatus.refuted, refuted.record.status);
        try std.testing.expectEqual(@as(usize, 1), refuted.record.refuting_evidence.len);
        _ = try expectConclusion(&durable, fresh, dependent, 2, .proposed, .stale);
        _ = try expectConclusion(&durable, pinned, dependent, 1, .proposed, .current);
        const again = try durable.begin();
        _ = try testEvidence(&durable, again, hypothesis, .neutral, 0.9, animal_element, false, true, null);
        try durable.reopenHypothesis(again, hypothesis);
        _ = try durable.commit(again);
    }
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        var view = try durable.openView();
        defer durable.closeView(&view) catch {};
        const record = (try durable.getConclusion(view, hypothesis)).?;
        try std.testing.expectEqual(ConclusionStatus.proposed, record.record.status);
        try std.testing.expectEqual(@as(u32, 6), record.record.reopened_from_version.?);
        var evidence = try durable.listHypothesisEvidence(view, hypothesis);
        defer evidence.deinit(durable.allocator);
        try std.testing.expectEqual(@as(usize, 5), evidence.items.len);
        try std.testing.expect(view.epoch > pinned_epoch);
    }
}

fn measuredGoal(
    store: *KernelStore,
    tx: Transaction,
    tolerance: ?f32,
    level: ?u8,
    margin: ?f32,
    minimum: ?u32,
) !GoalId {
    return store.putGoal(tx, .{
        .goal_type = .explain,
        .request = "is a cat an animal",
        .criterion = "a tested hypothesis",
        .budget = unit_goal_budget,
        .mode = selectMode(.{ .explicit = .factual }).selected,
        .hypothesis_thresholds = hypothesis_thresholds,
        .wall_tolerance = tolerance,
        .feasibility_level = level,
        .proportion_margin = margin,
        .minimum_reference_size = minimum,
    });
}

fn supportHypothesis(store: *KernelStore, tx: Transaction, goal: GoalId) !ConclusionId {
    const id = try putHypothesis(store, tx, goal, .universal);
    _ = try testEvidence(store, tx, id, .confirming, 0.95, animal_element, true, false, null);
    _ = try testEvidence(store, tx, id, .confirming, 0.95, cat_element, true, false, null);
    try std.testing.expectEqual(ConclusionStatus.tested, try store.advanceHypothesis(tx, id));
    try std.testing.expectEqual(ConclusionStatus.supported, try store.advanceHypothesis(tx, id));
    return id;
}

const cat_wall: Dependency = .{ .kind = .object, .id = 2 };
const animal_wall: Dependency = .{ .kind = .object, .id = 1 };

fn challengeFact(dependency: Dependency, confidence: f32, grade: WallGrade) ContradictedFact {
    return .{ .dependency = dependency, .confidence = confidence, .grade = grade };
}

test "a wall challenge, an overlay reference, and the specified checks" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const animal_edge = try conclusionFixture(&store);

    {
        const tx = try store.begin();
        try std.testing.expectError(error.InvalidGoal, measuredGoal(&store, tx, -0.25, null, null, null));
        try std.testing.expectError(error.InvalidGoal, measuredGoal(&store, tx, null, 5, null, null));
        try std.testing.expectError(error.InvalidGoal, measuredGoal(&store, tx, null, null, -0.25, null));
        try store.rollback(tx);
    }
    {
        const tx = try store.begin();
        _ = try store.putObjectWithOptions(tx, 4, "spirit", "", 1, .{ .world_id = 7, .fictional = true });
        _ = try store.putObjectWithOptions(tx, 5, "shade", "", 1, .{ .world_id = 8, .fictional = true });
        _ = try store.putObjectWithOptions(tx, 6, "kin", "", 1, .{ .world_id = 7, .fictional = true });
        const overlay = try store.link(tx, 4, 2, REL_IS_A, 1, 0.9);
        const claim = try store.link(tx, 2, 4, REL_SIMILAR_TO, 1, 0.9);
        const same_world = try store.link(tx, 4, 6, REL_SIMILAR_TO, 1, 0.9);
        try std.testing.expectError(error.WorldMismatch, store.link(tx, 4, 5, REL_SIMILAR_TO, 1, 0.9));
        try std.testing.expect(store.findEdge(overlay).?.reference);
        try std.testing.expect(!store.findEdge(animal_edge).?.reference);
        try std.testing.expect(!store.findEdge(claim).?.reference);
        try std.testing.expect(!store.findEdge(same_world).?.reference);
        try store.setProperty(tx, 4, "coat", "gold", 0.9);
        _ = try store.commit(tx);
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        try std.testing.expect(store.findEdge(overlay).?.reference);
        try std.testing.expect((try store.getProperty(view, 2, "coat")) == null);
        try std.testing.expect((try store.resolveInheritance(view, 2, "coat", .single)) == null);
        const coat = (try store.getProperty(view, 4, "coat")).?;
        try std.testing.expectEqualStrings("gold", coat.value);
        var inherited = (try store.resolveInheritance(view, 4, "legs", .single)).?;
        defer inherited.deinit(store.allocator);
        try std.testing.expectEqual(InheritanceStatus.clear, inherited.status);
        try std.testing.expectEqualStrings("4", inherited.values.items[0].value);
        try std.testing.expectEqual(@as(ObjectId, 2), inherited.values.items[0].source);
    }
    {
        const tx = try store.begin();
        const goal = try measuredGoal(&store, tx, 0.5, null, null, null);
        const id = try putHypothesis(&store, tx, goal, .universal);
        const facts = [_]ContradictedFact{challengeFact(cat_wall, 0.25, .hard)};
        _ = try store.recordWallChallenge(tx, .{ .candidate = id, .wall = cat_wall, .contradicted = &facts });
        try std.testing.expectEqual(@as(ChallengeId, 2), store.next_challenge);
        try store.rollback(tx);
        try std.testing.expectEqual(@as(ChallengeId, 1), store.next_challenge);
        try std.testing.expectEqual(@as(ConclusionId, 1), store.next_conclusion);
    }
    {
        const tx = try store.begin();
        const goal = try measuredGoal(&store, tx, null, null, null, null);
        const id = try supportHypothesis(&store, tx, goal);
        const facts = [_]ContradictedFact{challengeFact(cat_wall, 0.25, .hard)};
        const challenge = try store.recordWallChallenge(tx, .{ .candidate = id, .wall = cat_wall, .contradicted = &facts });
        try std.testing.expectError(error.OpenWallChallenge, store.acceptHypothesis(tx, id));
        try std.testing.expectError(error.EvidenceRequired, store.resolveWallChallenge(tx, challenge, .{ .fell = &.{} }));
        const evidence = try testEvidence(&store, tx, id, .neutral, 0.5, animal_element, false, false, null);
        try store.resolveWallChallenge(tx, challenge, .{ .softened = .{ .grades = &.{.soft}, .evidence = &.{evidence} } });
        try std.testing.expectError(error.ToleranceNotRecorded, store.acceptHypothesis(tx, id));
        try store.rollback(tx);
    }
    {
        const tx = try store.begin();
        const goal = try measuredGoal(&store, tx, 0.5, null, null, null);
        const id = try supportHypothesis(&store, tx, goal);
        const facts = [_]ContradictedFact{
            challengeFact(cat_wall, 0.25, .hard),
            challengeFact(animal_wall, 0.25, .hard),
        };
        const challenge = try store.recordWallChallenge(tx, .{ .candidate = id, .wall = cat_wall, .contradicted = &facts });
        const evidence = try testEvidence(&store, tx, id, .neutral, 0.5, animal_element, false, false, null);
        try store.resolveWallChallenge(tx, challenge, .{ .softened = .{
            .grades = &.{ .soft, .hard },
            .evidence = &.{evidence},
        } });
        try std.testing.expectError(error.HardWall, store.acceptHypothesis(tx, id));
        try store.rollback(tx);
    }
    {
        const tx = try store.begin();
        const goal = try measuredGoal(&store, tx, 0.0, null, null, null);
        const id = try supportHypothesis(&store, tx, goal);
        const facts = [_]ContradictedFact{challengeFact(cat_wall, 0.25, .hard)};
        const challenge = try store.recordWallChallenge(tx, .{ .candidate = id, .wall = cat_wall, .contradicted = &facts });
        const evidence = try testEvidence(&store, tx, id, .neutral, 0.5, animal_element, false, false, null);
        try store.resolveWallChallenge(tx, challenge, .{ .softened = .{ .grades = &.{.soft}, .evidence = &.{evidence} } });
        try std.testing.expectError(error.WallToleranceExceeded, store.acceptHypothesis(tx, id));
        try store.rollback(tx);
        try std.testing.expectEqual(@as(ChallengeId, 1), store.next_challenge);
    }
    var accepted_id: ConclusionId = 0;
    var softened: ChallengeId = 0;
    {
        const tx = try store.begin();
        const goal = try measuredGoal(&store, tx, 0.5, null, null, null);
        accepted_id = try supportHypothesis(&store, tx, goal);
        const facts = [_]ContradictedFact{challengeFact(cat_wall, 0.25, .hard)};
        softened = try store.recordWallChallenge(tx, .{ .candidate = accepted_id, .wall = cat_wall, .contradicted = &facts });
        const evidence = try testEvidence(&store, tx, accepted_id, .neutral, 0.5, animal_element, false, false, null);
        try store.resolveWallChallenge(tx, softened, .{ .softened = .{ .grades = &.{.soft}, .evidence = &.{evidence} } });
        try store.acceptHypothesis(tx, accepted_id);
        _ = try store.commit(tx);
    }
    {
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        const accepted = (try store.getConclusion(view, accepted_id)).?;
        try std.testing.expectEqual(ConclusionStatus.accepted, accepted.record.status);
        try std.testing.expect(!accepted.record.stale);
        const challenge = (try store.getWallChallenge(view, softened)).?;
        try std.testing.expectEqual(ChallengeOutcome.softened, challenge.outcome);
        try std.testing.expectApproxEqAbs(@as(f32, 0.25), challenge.violation_score.?, 0);
        try std.testing.expect(!walls.anyHard(challenge.contradicted));
    }
    var level_none: GoalId = 0;
    var level_zero: GoalId = 0;
    var level_one: GoalId = 0;
    var proportion_goal: GoalId = 0;
    var no_margin: GoalId = 0;
    var no_size: GoalId = 0;
    var weighted: GoalId = 0;
    var kept_goal: GoalId = 0;
    {
        const tx = try store.begin();
        level_none = try measuredGoal(&store, tx, null, null, null, null);
        level_zero = try measuredGoal(&store, tx, null, 0, null, null);
        level_one = try measuredGoal(&store, tx, null, 1, null, null);
        proportion_goal = try measuredGoal(&store, tx, null, null, 0.25, 3);
        no_margin = try measuredGoal(&store, tx, null, null, null, 3);
        no_size = try measuredGoal(&store, tx, null, null, 0.25, null);
        try std.testing.expectError(error.InvalidGoal, store.putGoal(tx, .{
            .goal_type = .explain,
            .request = "is a cat an animal",
            .criterion = "a tested hypothesis",
            .budget = unit_goal_budget,
            .mode = selectMode(.{ .explicit = .factual }).selected,
            .attribute_weight = 1,
        }));
        try std.testing.expectError(error.InvalidGoal, store.putGoal(tx, .{
            .goal_type = .explain,
            .request = "is a cat an animal",
            .criterion = "a tested hypothesis",
            .budget = unit_goal_budget,
            .mode = selectMode(.{ .explicit = .factual }).selected,
            .minimum_feasibility_score = -0.25,
        }));
        kept_goal = try store.putGoal(tx, .{
            .goal_type = .explain,
            .request = "is a cat an animal",
            .criterion = "a tested hypothesis",
            .budget = unit_goal_budget,
            .mode = selectMode(.{ .explicit = .factual }).selected,
            .wall_tolerance = 0,
            .feasibility_level = 1,
            .minimum_feasibility_score = 0.5,
        });
        weighted = try store.putGoal(tx, .{
            .goal_type = .explain,
            .request = "is a cat an animal",
            .criterion = "a tested hypothesis",
            .budget = unit_goal_budget,
            .mode = selectMode(.{ .explicit = .factual }).selected,
            .attribute_weight = 0.5,
        });
        _ = try store.commit(tx);
    }
    const reference = [_]f64{ 0.5, 1.0, 1.5 };
    {
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        try std.testing.expectError(error.FeasibilityLevelNotRecorded, store.reportFeasibility(view, level_none));
        const passed = try store.reportFeasibility(view, level_zero);
        try std.testing.expect(passed.passed);
        try std.testing.expectEqual(@as(u8, 0), passed.level_checked);
        try std.testing.expectEqual(@as(u32, 0), passed.unchecked.?);
        try std.testing.expect(passed.score == null);
        const higher = try store.reportFeasibility(view, level_one);
        try std.testing.expect(!higher.passed);
        try std.testing.expectEqual(@as(u8, 0), higher.level_checked);
        try std.testing.expect(higher.unchecked == null);
        try std.testing.expect(higher.score == null);
        const proportion = try store.proportionCheck(view, proportion_goal, 1.0, &reference, null);
        try std.testing.expect(!proportion.waived);
        try std.testing.expect(!proportion.unchecked);
        try std.testing.expectEqual(@as(f64, 1), proportion.score.?);
        try std.testing.expectApproxEqAbs(@as(f64, 2.0 / 3.0), proportion.percentile.?, 1e-12);
        try std.testing.expect(proportion.inside_widened_range.?);
        const falling = try store.proportionCheck(view, proportion_goal, 1.625, &reference, null);
        try std.testing.expect(falling.inside_widened_range.?);
        try std.testing.expectEqual(@as(f64, 0.5), falling.score.?);
        const foot = try store.proportionCheck(view, proportion_goal, 1.75, &reference, null);
        try std.testing.expect(foot.inside_widened_range.?);
        try std.testing.expectEqual(@as(f64, 0), foot.score.?);
        const outside = try store.proportionCheck(view, proportion_goal, 2.0, &reference, null);
        try std.testing.expect(!outside.inside_widened_range.?);
        try std.testing.expectEqual(@as(f64, 0), outside.score.?);
        const short = try store.proportionCheck(view, proportion_goal, 1.0, reference[0..2], null);
        try std.testing.expect(short.unchecked);
        try std.testing.expect(short.percentile == null);
        try std.testing.expect(short.score == null);
        const missing_margin = try store.proportionCheck(view, no_margin, 1.0, &reference, null);
        try std.testing.expect(missing_margin.unchecked);
        try std.testing.expect(missing_margin.percentile != null);
        try std.testing.expect(missing_margin.inside_widened_range == null);
        try std.testing.expect(missing_margin.score == null);
        const missing_size = try store.proportionCheck(view, no_size, 1.0, &reference, null);
        try std.testing.expect(missing_size.unchecked);
        try std.testing.expect(missing_size.percentile == null);
        try std.testing.expect(missing_size.score == null);
        try std.testing.expectError(error.FeasibilityLevelNotRecorded, store.claimFeasibility(view, level_none, .{}));
        const ignored = try store.claimFeasibility(view, level_zero, .{ .proportions = &.{proportion} });
        try std.testing.expect(ignored.passed);
        try std.testing.expectEqual(@as(u8, 0), ignored.level_checked);
        try std.testing.expect(ignored.score == null);
        const claimed = try store.claimFeasibility(view, level_one, .{ .proportions = &.{ proportion, falling } });
        try std.testing.expect(claimed.passed);
        try std.testing.expectEqual(@as(u8, 1), claimed.requested);
        try std.testing.expectEqual(@as(u8, 1), claimed.level_checked);
        try std.testing.expectEqual(@as(f64, 0.5), claimed.score.?);
        try std.testing.expectEqual(@as(u32, 0), claimed.unchecked.?);
        const relations_only = try store.scorePlausibility(view, level_none, 2, 0, 4);
        try std.testing.expectEqual(@as(f64, 2), relations_only.score.?);
        try std.testing.expectEqual(@as(u32, 1), relations_only.unchecked);
        try std.testing.expect(relations_only.connected_bonus == null);
        try std.testing.expectEqual(@as(u32, 4), relations_only.largest_connected);
        const both_terms = try store.scorePlausibility(view, weighted, 2, 2, 3);
        try std.testing.expectEqual(@as(f64, 3), both_terms.score.?);
        try std.testing.expectEqual(@as(f64, 1), both_terms.attribute_score.?);
        try std.testing.expectEqual(@as(u32, 1), both_terms.unchecked);
        const missing_weight = try store.scorePlausibility(view, level_none, 2, 2, 1);
        try std.testing.expect(missing_weight.score == null);
        try std.testing.expectEqual(@as(f64, 2), missing_weight.relation_score);
        try std.testing.expectEqual(@as(u32, 2), missing_weight.unchecked);
        try std.testing.expectError(error.GoalNotFound, store.scorePlausibility(view, 0, 1, 0, 0));
        try std.testing.expect(!claimed.checks_failed);
        const kept = try store.keepCandidate(view, kept_goal, false, 0, claimed);
        try std.testing.expect(kept.kept.?);
        try std.testing.expect(kept.violation_within_tolerance.?);
        try std.testing.expect(kept.feasibility_met.?);
        try std.testing.expectEqual(@as(u32, 0), kept.unchecked);
        const open_minimum = try store.keepCandidate(view, level_one, false, 0, claimed);
        try std.testing.expect(open_minimum.kept == null);
        try std.testing.expect(open_minimum.violation_within_tolerance == null);
        try std.testing.expect(open_minimum.feasibility_met == null);
        try std.testing.expectEqual(@as(u32, 2), open_minimum.unchecked);
        try std.testing.expectError(error.GoalNotFound, store.keepCandidate(view, 0, false, 0, claimed));
        try std.testing.expectError(error.InvalidGoal, store.keepCandidate(view, kept_goal, false, 0, passed));
    }
    {
        const tx = try store.begin();
        try std.testing.expectError(error.InvalidWorldRule, store.recordWorldWaiver(tx, 0, "proportion", "the base world has no waiver"));
        const waiver = try store.recordWorldWaiver(tx, 7, " proportion ", " story world ");
        try std.testing.expectError(error.WorldRuleExists, store.recordWorldWaiver(tx, 7, "proportion", "again"));
        _ = try store.commit(tx);
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        const rule = (try store.getWorldRule(view, waiver)).?;
        try std.testing.expectEqualStrings("proportion", rule.waived_check.?);
        try std.testing.expectEqualStrings("story world", rule.waiver_reason.?);
        const waived = try store.proportionCheck(view, proportion_goal, 1.0, &reference, 7);
        try std.testing.expect(waived.waived);
        try std.testing.expect(waived.score == null);
        try std.testing.expect(waived.percentile == null);
        try std.testing.expectError(error.InvalidMagnitude, store.proportionCheck(view, proportion_goal, std.math.nan(f64), &reference, 7));
        const counted = try store.proportionCheck(view, proportion_goal, 1.0, &reference, null);
        try std.testing.expect(!counted.waived);
        try std.testing.expect(!counted.unchecked);
    }
    {
        const tx = try store.begin();
        _ = try store.putObject(tx, 3, "dog", "", 1);
        try store.setProperty(tx, 3, "legs", "4", 0.9);
        try store.setProperty(tx, 3, "tail", "long", 0.9);
        try store.setProperty(tx, 4, "legs", "4", 0.9);
        try store.setProperty(tx, 5, "legs", "4", 0.9);
        const goal_shape = GoalInput{
            .goal_type = .explain,
            .request = "is a cat an animal",
            .criterion = "a tested hypothesis",
            .budget = unit_goal_budget,
            .mode = selectMode(.{ .explicit = .factual }).selected,
        };
        try std.testing.expectError(error.InvalidGoal, store.putGoal(tx, .{
            .goal_type = goal_shape.goal_type,
            .request = goal_shape.request,
            .criterion = goal_shape.criterion,
            .budget = goal_shape.budget,
            .mode = goal_shape.mode,
            .reference_group = &.{0},
        }));
        try std.testing.expectError(error.InvalidGoal, store.putGoal(tx, .{
            .goal_type = goal_shape.goal_type,
            .request = goal_shape.request,
            .criterion = goal_shape.criterion,
            .budget = goal_shape.budget,
            .mode = goal_shape.mode,
            .reference_group = &.{ 1, 1 },
        }));
        const campaign = try store.putGoal(tx, applyModeProfile(goal_shape, .{
            .mode = .fiction,
            .reference_group = &.{ 1, 2, 3 },
        }));
        try store.changeGoalMode(tx, campaign, .brainstorm, "the writer asks for proposals");
        _ = try store.commit(tx);
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        try std.testing.expectError(error.InvalidPrecedent, store.precedentCount(view, &.{2}, &.{}));
        const count = try store.precedentCount(view, &.{ 1, 2, 3, 4, 5, 99 }, &.{.{ .key = "legs", .value = "4" }});
        try std.testing.expectEqual(@as(u32, 2), count);
        const legs = [_]PropertyPair{.{ .key = "legs", .value = "4" }};
        const open_group = try store.precedentForGoal(view, level_one, &legs);
        try std.testing.expect(open_group.unchecked);
        try std.testing.expect(open_group.count == null);
        const grouped = try store.precedentForGoal(view, campaign, &legs);
        try std.testing.expect(!grouped.unchecked);
        try std.testing.expectEqual(@as(u32, 2), grouped.count.?);
        const again = (try store.getGoal(view, campaign)).?;
        try std.testing.expectEqual(Mode.brainstorm, again.mode);
        try std.testing.expect(std.mem.eql(u64, again.reference_group, &.{ 1, 2, 3 }));
        try std.testing.expect(again.feasibility_level == null);
        try std.testing.expectError(error.GoalNotFound, store.precedentForGoal(view, 0, &legs));
    }
}

fn expectFallenWall(
    store: *KernelStore,
    hypothesis: ConclusionId,
    dependent: ConclusionId,
    challenge: ChallengeId,
    overlay_edge: EdgeId,
    animal_edge: EdgeId,
    proportion_goal: GoalId,
    waiver: WorldRuleId,
) !void {
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const record = (try store.getConclusion(view, hypothesis)).?;
    try std.testing.expectEqual(ConclusionStatus.proposed, record.record.status);
    try std.testing.expectEqual(@as(u32, 4), record.record.version);
    try std.testing.expectEqual(@as(u32, 3), record.record.reopened_from_version.?);
    try std.testing.expectEqual(challenge, record.record.reopened_by_challenge.?);
    try std.testing.expect(!record.record.stale);
    try std.testing.expectEqual(Freshness.current, record.freshness);
    _ = try expectConclusion(store, view, dependent, 2, .proposed, .stale);
    try std.testing.expect(store.findEdge(overlay_edge).?.reference);
    try std.testing.expect(!store.findEdge(animal_edge).?.reference);
    const stored = (try store.getWallChallenge(view, challenge)).?;
    try std.testing.expectEqual(ChallengeOutcome.fell, stored.outcome);
    try std.testing.expectEqual(@as(u32, 2), stored.version);
    try std.testing.expect(stored.violation_score == null);
    const rule = (try store.getWorldRule(view, waiver)).?;
    try std.testing.expectEqualStrings("proportion", rule.waived_check.?);
    const ratios = [_]f64{ 0.5, 1.0, 1.5 };
    const report = try store.proportionCheck(view, proportion_goal, 1.0, &ratios, 7);
    try std.testing.expect(report.waived);
    try std.testing.expect(report.score == null);
    const feasible = try store.reportFeasibility(view, proportion_goal);
    try std.testing.expect(feasible.passed);
    try std.testing.expect(feasible.score == null);
    try std.testing.expectEqual(@as(u32, 0), feasible.unchecked.?);
}

test "a fallen wall reopens the refuted hypothesis and replays" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var hypothesis: ConclusionId = 0;
    var dependent: ConclusionId = 0;
    var overlay_edge: EdgeId = 0;
    var animal_edge: EdgeId = 0;
    var proportion_goal: GoalId = 0;
    var challenge: ChallengeId = 0;
    var waiver: WorldRuleId = 0;
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        animal_edge = try conclusionFixture(&durable);
        const tx = try durable.begin();
        _ = try durable.putObjectWithOptions(tx, 4, "spirit", "", 1, .{ .world_id = 7, .fictional = true });
        overlay_edge = try durable.link(tx, 4, 2, REL_IS_A, 1, 0.9);
        const goal = try hypothesisGoal(&durable, tx, hypothesis_thresholds);
        hypothesis = try putHypothesis(&durable, tx, goal, .universal);
        _ = try testEvidence(&durable, tx, hypothesis, .confirming, 0.95, animal_element, false, false, null);
        try std.testing.expectEqual(ConclusionStatus.tested, try durable.advanceHypothesis(tx, hypothesis));
        _ = try testEvidence(&durable, tx, hypothesis, .disconfirming, 0.95, cat_element, false, false, null);
        try std.testing.expectEqual(ConclusionStatus.refuted, try durable.advanceHypothesis(tx, hypothesis));
        dependent = try durable.putConclusion(tx, .{
            .statement = "cats remain",
            .plan = legs_plan,
            .confidence = exactConfidence(0.9),
            .dependencies = &.{ .{ .kind = .object, .id = 2 }, .{ .kind = .property, .id = 2, .key = "legs" } },
        });
        proportion_goal = try durable.putGoal(tx, .{
            .goal_type = .explain,
            .request = "how large is the head",
            .criterion = "a recorded proportion",
            .budget = unit_goal_budget,
            .mode = selectMode(.{ .explicit = .factual }).selected,
            .proportion_margin = 0.25,
            .minimum_reference_size = 3,
            .feasibility_level = 0,
        });
        _ = try durable.commit(tx);
    }
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        var before = try durable.openView();
        const prior = (try durable.getConclusion(before, hypothesis)).?;
        try std.testing.expectEqual(ConclusionStatus.refuted, prior.record.status);
        try std.testing.expectEqual(@as(u32, 3), prior.record.version);
        try std.testing.expect(durable.findEdge(overlay_edge).?.reference);
        const ratios = [_]f64{ 0.5, 1.0, 1.5 };
        const plain = try durable.proportionCheck(before, proportion_goal, 1.0, &ratios, 7);
        try std.testing.expect(!plain.waived);
        try std.testing.expect(!plain.unchecked);
        durable.closeView(&before) catch {};
        const tx = try durable.begin();
        const facts = [_]ContradictedFact{challengeFact(cat_wall, 0.5, .hard)};
        challenge = try durable.recordWallChallenge(tx, .{
            .candidate = hypothesis,
            .wall = cat_wall,
            .contradicted = &facts,
        });
        const evidence = try testEvidence(&durable, tx, hypothesis, .neutral, 0.5, animal_element, false, true, null);
        try durable.resolveWallChallenge(tx, challenge, .{ .fell = &.{evidence} });
        waiver = try durable.recordWorldWaiver(tx, 7, "proportion", "story world");
        _ = try durable.commit(tx);
        try expectFallenWall(&durable, hypothesis, dependent, challenge, overlay_edge, animal_edge, proportion_goal, waiver);
    }
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        try expectFallenWall(&durable, hypothesis, dependent, challenge, overlay_edge, animal_edge, proportion_goal, waiver);
    }
}

fn exploreGoal(
    store: *KernelStore,
    tx: Transaction,
    jump: ?u32,
    samples: ?u32,
    share: ?f32,
    tolerance: ?f32,
    level: ?u8,
) !GoalId {
    return store.putGoal(tx, .{
        .goal_type = .achieve,
        .request = "walk outward",
        .criterion = "a recorded path",
        .budget = unit_goal_budget,
        .mode = selectMode(.{ .explicit = .brainstorm }).selected,
        .wall_tolerance = tolerance,
        .feasibility_level = level,
        .jump_length = jump,
        .sample_count = samples,
        .explore_budget_share = share,
    });
}

test "the explorer samples seeded walks and does not store them" {
    try std.testing.expectEqualStrings("explorer", explorer_component);
    try std.testing.expectEqual(@as(u64, 6), try exploreStepBudget(3, 2, 1));
    try std.testing.expectEqual(@as(u64, 6), try exploreStepBudget(3, 2, null));
    try std.testing.expectEqual(@as(u64, 3), try exploreStepBudget(3, 2, 0.5));
    try std.testing.expectEqual(@as(u64, 3), try exploreStepBudget(7, 1, 0.5));
    try std.testing.expectEqual(@as(u64, 0), try exploreStepBudget(1, 1, 0.1));

    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const names = [_][]const u8{ "start", "mid", "far", "tail", "end", "gate", "wall", "beyond", "lone" };
    const tx = try store.begin();
    for (names, 0..) |name, index| _ = try store.putObject(tx, index + 1, name, "", 1);
    _ = try store.link(tx, 1, 2, REL_CAUSES, 1, 1);
    _ = try store.link(tx, 2, 3, REL_CAUSES, 1, 1);
    _ = try store.link(tx, 3, 4, REL_CAUSES, 1, 1);
    _ = try store.link(tx, 4, 5, REL_CAUSES, 1, 1);
    _ = try store.link(tx, 6, 7, REL_CAUSES, 1, 1);
    _ = try store.link(tx, 7, 8, REL_CAUSES, 1, 1);
    try std.testing.expectError(error.InvalidGoal, exploreGoal(&store, tx, 0, 1, null, null, null));
    try std.testing.expectError(error.InvalidGoal, exploreGoal(&store, tx, 1, 0, null, null, null));
    try std.testing.expectError(error.InvalidGoal, exploreGoal(&store, tx, 1, 1, 0, null, null));
    try std.testing.expectError(error.InvalidGoal, exploreGoal(&store, tx, 1, 1, 1.5, null, null));
    try std.testing.expectError(error.InvalidGoal, exploreGoal(&store, tx, 1, 1, std.math.nan(f32), null, null));
    const budget_goal = try exploreGoal(&store, tx, 2, 3, 0.5, 1, 0);
    const wall_goal = try exploreGoal(&store, tx, 4, 1, null, 0, 0);
    const soft_goal = try exploreGoal(&store, tx, 2, 1, null, 0.5, 0);
    const open_goal = try exploreGoal(&store, tx, null, null, null, null, null);
    const tiny_goal = try exploreGoal(&store, tx, 1, 1, 0.1, null, 0);
    const choose_goal = try exploreGoal(&store, tx, 1, 1, null, 1, 0);
    _ = try store.commit(tx);

    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const objects_before = store.next_object;
    const edges_before = store.next_edge;
    const observations_before = store.next_observation;
    const epoch_before = store.epoch;

    var first_run = try store.startRun(budget_goal, 11);
    defer first_run.deinit();
    var first = try store.explore(view, &first_run, budget_goal, &.{1}, null, null);
    defer first.deinit(store.allocator);
    try std.testing.expect(!first.unchecked);
    try std.testing.expect(!first.share_unchecked);
    try std.testing.expect(first.novelty_unchecked);
    try std.testing.expect(first.plausibility_unchecked);
    try std.testing.expectEqual(@as(?u64, 3), first.step_budget);
    try std.testing.expectEqual(@as(u64, 3), first.steps_taken);
    try std.testing.expectEqual(@as(u64, 5), first_run.position(explorer_component));
    try std.testing.expectEqual(@as(usize, 2), first.candidates.len);
    try std.testing.expectEqualSlices(ObjectId, &.{ 1, 2, 3 }, first.candidates[0].path);
    try std.testing.expectEqual(WalkStop.jump_length, first.candidates[0].stop);
    try std.testing.expect(first.candidates[0].novelty == null);
    try std.testing.expect(first.candidates[0].plausibility == null);
    try std.testing.expect(first.candidates[0].violation == null);
    try std.testing.expect(first.candidates[0].keep.kept == null);
    try std.testing.expectEqualSlices(ObjectId, &.{ 1, 2 }, first.candidates[1].path);
    try std.testing.expectEqual(WalkStop.step_budget, first.candidates[1].stop);

    var replay = try store.startRun(budget_goal, 11);
    defer replay.deinit();
    var second = try store.explore(view, &replay, budget_goal, &.{1}, null, null);
    defer second.deinit(store.allocator);
    try std.testing.expectEqual(@as(usize, first.candidates.len), second.candidates.len);
    for (first.candidates, second.candidates) |left, right| {
        try std.testing.expectEqualSlices(ObjectId, left.path, right.path);
        try std.testing.expectEqual(left.stop, right.stop);
    }

    var shifted = try store.startRun(budget_goal, 11);
    defer shifted.deinit();
    _ = try shifted.next("critic");
    _ = try shifted.next("critic");
    var third = try store.explore(view, &shifted, budget_goal, &.{1}, null, null);
    defer third.deinit(store.allocator);
    for (first.candidates, third.candidates) |left, right| {
        try std.testing.expectEqualSlices(ObjectId, left.path, right.path);
    }
    try std.testing.expectEqual(@as(u64, 2), shifted.position("critic"));
    try std.testing.expectEqual(@as(u64, 5), shifted.position(explorer_component));

    const drawn = first_run.position(explorer_component);
    var open = try store.explore(view, &first_run, open_goal, &.{}, null, null);
    defer open.deinit(store.allocator);
    try std.testing.expect(open.unchecked);
    try std.testing.expect(open.share_unchecked);
    try std.testing.expect(open.step_budget == null);
    try std.testing.expectEqual(@as(usize, 0), open.candidates.len);
    try std.testing.expectEqual(drawn, first_run.position(explorer_component));

    var tiny_run = try store.startRun(tiny_goal, 11);
    defer tiny_run.deinit();
    var tiny = try store.explore(view, &tiny_run, tiny_goal, &.{1}, null, null);
    defer tiny.deinit(store.allocator);
    try std.testing.expect(!tiny.unchecked);
    try std.testing.expectEqual(@as(?u64, 0), tiny.step_budget);
    try std.testing.expectEqual(@as(usize, 0), tiny.candidates.len);
    try std.testing.expectEqual(@as(u64, 0), tiny.steps_taken);
    try std.testing.expectEqual(@as(u64, 0), tiny_run.position(explorer_component));

    const hard_facts = [_]ContradictedFact{
        .{ .dependency = .{ .kind = .object, .id = 7 }, .confidence = 0.5, .grade = .hard },
    };
    var wall_run = try store.startRun(wall_goal, 11);
    defer wall_run.deinit();
    var wall = try store.explore(view, &wall_run, wall_goal, &.{6}, &hard_facts, null);
    defer wall.deinit(store.allocator);
    try std.testing.expect(wall.share_unchecked);
    try std.testing.expectEqual(@as(?u64, 4), wall.step_budget);
    try std.testing.expectEqual(@as(usize, 1), wall.candidates.len);
    try std.testing.expectEqualSlices(ObjectId, &.{ 6, 7 }, wall.candidates[0].path);
    try std.testing.expect(wall.candidates[0].hard_wall);
    try std.testing.expectEqual(WalkStop.hard_wall, wall.candidates[0].stop);
    try std.testing.expectEqual(@as(?bool, false), wall.candidates[0].keep.kept);
    try std.testing.expect(wall.candidates[0].novelty == null);
    try std.testing.expectEqual(@as(u64, 2), wall_run.position(explorer_component));

    var planted = try store.startRun(wall_goal, 11);
    defer planted.deinit();
    var planted_wall = try store.explore(view, &planted, wall_goal, &.{7}, &hard_facts, null);
    defer planted_wall.deinit(store.allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{7}, planted_wall.candidates[0].path);
    try std.testing.expectEqual(WalkStop.hard_wall, planted_wall.candidates[0].stop);
    try std.testing.expectEqual(@as(?bool, false), planted_wall.candidates[0].keep.kept);
    try std.testing.expectEqual(@as(u64, 1), planted.position(explorer_component));

    const soft_facts = [_]ContradictedFact{
        .{ .dependency = .{ .kind = .object, .id = 2 }, .confidence = 0.25, .grade = .soft },
        .{ .dependency = .{ .kind = .object, .id = 3 }, .confidence = 0.25, .grade = .soft },
    };
    var soft_run = try store.startRun(soft_goal, 11);
    defer soft_run.deinit();
    var soft = try store.explore(view, &soft_run, soft_goal, &.{1}, &soft_facts, null);
    defer soft.deinit(store.allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{ 1, 2, 3 }, soft.candidates[0].path);
    try std.testing.expectEqual(WalkStop.jump_length, soft.candidates[0].stop);
    try std.testing.expectEqual(@as(f32, 0.5), soft.candidates[0].violation.?);
    try std.testing.expectEqual(@as(?bool, true), soft.candidates[0].keep.kept);
    try std.testing.expect(soft.candidates[0].plausibility == null);

    const property_facts = [_]ContradictedFact{
        .{ .dependency = .{ .kind = .property, .id = 2, .key = "coat" }, .confidence = 0.5, .grade = .hard },
    };
    var property_run = try store.startRun(soft_goal, 11);
    defer property_run.deinit();
    var property = try store.explore(view, &property_run, soft_goal, &.{1}, &property_facts, null);
    defer property.deinit(store.allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{ 1, 2, 3 }, property.candidates[0].path);
    try std.testing.expect(!property.candidates[0].hard_wall);
    try std.testing.expectEqual(@as(f32, 0), property.candidates[0].violation.?);
    try std.testing.expectEqual(@as(?bool, true), property.candidates[0].keep.kept);

    try std.testing.expectError(error.InvalidGoal, store.explore(view, &soft_run, soft_goal, &.{}, null, null));

    const choice_seed = 99;
    const choice_draw = goals.counterDraw(goals.streamKey(choice_seed, explorer_component), 0);
    const choice_seeds = [_]ObjectId{ 1, 9 };
    const expected_seed = choice_seeds[@as(usize, @intCast(choice_draw % @as(u64, choice_seeds.len)))];
    var choice_run = try store.startRun(choose_goal, choice_seed);
    defer choice_run.deinit();
    var chosen = try store.explore(view, &choice_run, choose_goal, &choice_seeds, null, null);
    defer chosen.deinit(store.allocator);
    try std.testing.expectEqual(expected_seed, chosen.candidates[0].path[0]);
    try std.testing.expectEqual(@as(usize, 1), chosen.candidates.len);

    var dead_run = try store.startRun(choose_goal, 11);
    defer dead_run.deinit();
    var dead = try store.explore(view, &dead_run, choose_goal, &.{9}, null, null);
    defer dead.deinit(store.allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{9}, dead.candidates[0].path);
    try std.testing.expectEqual(WalkStop.dead_end, dead.candidates[0].stop);
    try std.testing.expectEqual(@as(u64, 1), dead_run.position(explorer_component));

    try std.testing.expectEqual(objects_before, store.next_object);
    try std.testing.expectEqual(edges_before, store.next_edge);
    try std.testing.expectEqual(observations_before, store.next_observation);
    try std.testing.expectEqual(@as(usize, 0), store.observations.count());
    try std.testing.expectEqual(epoch_before, store.epoch);
    try std.testing.expectEqual(@as(usize, 0), store.pending_objects.items.len);

    const mode_tx = try store.begin();
    try store.changeGoalMode(mode_tx, budget_goal, .fiction, "a story");
    _ = try store.commit(mode_tx);
    var later = try store.openView();
    defer store.closeView(&later) catch {};
    const revised = (try store.getGoal(later, budget_goal)).?;
    try std.testing.expectEqual(Mode.fiction, revised.mode);
    try std.testing.expectEqual(@as(?u32, 2), revised.jump_length);
    try std.testing.expectEqual(@as(?u32, 3), revised.sample_count);
    try std.testing.expectEqual(@as(?f32, 0.5), revised.explore_budget_share);
    try std.testing.expectEqual(objects_before, store.next_object);
    try std.testing.expectEqual(observations_before, store.next_observation);
}

fn criticHypothesis(goal_id: ?GoalId) ConclusionInput {
    return .{
        .statement = "cat is an animal",
        .plan = cat_is_animal,
        .confidence = exactConfidence(0.95),
        .goal = goal_id,
        .hypothesis = true,
        .dependencies = &hypothesis_dependencies,
    };
}

test "the critic scores candidates and tests only the survivors" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    _ = try conclusionFixture(&store);

    const goal_tx = try store.begin();
    const goal = try store.putGoal(goal_tx, .{
        .goal_type = .explain,
        .request = "is a cat an animal",
        .criterion = "a tested hypothesis",
        .budget = unit_goal_budget,
        .mode = selectMode(.{ .explicit = .brainstorm }).selected,
        .hypothesis_thresholds = hypothesis_thresholds,
        .wall_tolerance = 0.5,
        .feasibility_level = 0,
        .attribute_weight = 0.25,
    });
    _ = try store.commit(goal_tx);

    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const level0 = try walls.feasibilityReport(0);
    const level1 = try walls.feasibilityReport(1);
    const objects_before = store.next_object;
    const edges_before = store.next_edge;
    const observations_before = store.next_observation;
    const conclusions_before = store.next_conclusion;
    const evidence_before = store.next_evidence;
    var draw = try store.startRun(goal, 11);
    defer draw.deinit();
    const runs_before = store.next_run;

    const animal_elements = [_]EvidenceElement{animal_element};
    const cat_elements = [_]EvidenceElement{cat_element};
    const disconfirming = [_]EvidenceInput{.{
        .conclusion = 0,
        .prediction = "cat is an animal",
        .outcome = .disconfirming,
        .confidence = 0.9,
        .elements = &animal_elements,
    }};
    {
        const tx = try store.begin();
        const mismatch = [_]CriticCandidate{
            .{
                .violation = 0,
                .feasibility = level1,
                .hypothesis = criticHypothesis(null),
                .evidence = &disconfirming,
            },
        };
        try std.testing.expectError(error.InvalidGoal, store.criticReview(tx, view, goal, &mismatch));
        try store.rollback(tx);
        try std.testing.expectEqual(conclusions_before, store.next_conclusion);
        try std.testing.expectEqual(evidence_before, store.next_evidence);
    }
    {
        const tx = try store.begin();
        const hard = [_]CriticCandidate{
            .{
                .hard_wall = true,
                .violation = 0,
                .feasibility = level0,
                .hypothesis = criticHypothesis(null),
                .evidence = &disconfirming,
            },
        };
        var report = try store.criticReview(tx, view, goal, &hard);
        defer report.deinit(store.allocator);
        try std.testing.expect(report.novelty_unchecked);
        try std.testing.expectEqual(@as(usize, 1), report.items.len);
        try std.testing.expectEqual(@as(?bool, false), report.items[0].keep.kept);
        try std.testing.expect(!report.items[0].survivor);
        try std.testing.expect(report.items[0].hypothesis == null);
        try std.testing.expect(!report.items[0].tested);
        try std.testing.expect(report.items[0].novelty == null);
        try store.rollback(tx);
        try std.testing.expectEqual(conclusions_before, store.next_conclusion);
        try std.testing.expectEqual(evidence_before, store.next_evidence);
    }
    {
        const tx = try store.begin();
        const exact = [_]CriticCandidate{
            .{
                .violation = 0.5,
                .feasibility = level0,
                .hypothesis = criticHypothesis(null),
                .evidence = &disconfirming,
            },
        };
        var report = try store.criticReview(tx, view, goal, &exact);
        defer report.deinit(store.allocator);
        try std.testing.expect(report.items[0].survivor);
        try std.testing.expect(report.items[0].tested);
        try std.testing.expectEqual(ConclusionStatus.refuted, report.items[0].status.?);
        const id = report.items[0].hypothesis.?;
        _ = try store.commit(tx);
        var after = try store.openView();
        defer store.closeView(&after) catch {};
        const record = try expectConclusion(&store, after, id, 3, .refuted, .current);
        try std.testing.expectEqualStrings(conclusions.hypothesis_refuted_reason, record.reason.?);
        try std.testing.expectEqual(goal, record.goal.?);
        try std.testing.expectEqual(@as(f32, 0.95), record.confidence.value);
    }
    {
        const before_conclusion = store.next_conclusion;
        const before_evidence = store.next_evidence;
        const tx = try store.begin();
        const open = [_]CriticCandidate{
            .{
                .feasibility = level0,
                .hypothesis = criticHypothesis(goal),
                .evidence = &disconfirming,
            },
        };
        var report = try store.criticReview(tx, view, goal, &open);
        defer report.deinit(store.allocator);
        try std.testing.expect(report.items[0].keep.kept == null);
        try std.testing.expect(!report.items[0].survivor);
        try std.testing.expect(report.items[0].hypothesis == null);
        try store.rollback(tx);
        try std.testing.expectEqual(before_conclusion, store.next_conclusion);
        try std.testing.expectEqual(before_evidence, store.next_evidence);
    }
    const confirming = [_]EvidenceInput{
        .{
            .conclusion = 0,
            .prediction = "cat is an animal",
            .outcome = .confirming,
            .confidence = 0.95,
            .held_out = true,
            .elements = &animal_elements,
        },
        .{
            .conclusion = 0,
            .prediction = "cat is an animal",
            .outcome = .confirming,
            .confidence = 0.95,
            .held_out = true,
            .elements = &cat_elements,
        },
    };
    {
        const tx = try store.begin();
        const kept = [_]CriticCandidate{
            .{
                .violation = 0,
                .feasibility = level0,
                .hypothesis = criticHypothesis(goal),
                .evidence = &confirming,
            },
        };
        var report = try store.criticReview(tx, view, goal, &kept);
        defer report.deinit(store.allocator);
        try std.testing.expectEqual(ConclusionStatus.supported, report.items[0].status.?);
        try std.testing.expect(report.items[0].tested);
        const id = report.items[0].hypothesis.?;
        _ = try store.commit(tx);
        var after = try store.openView();
        defer store.closeView(&after) catch {};
        const record = try expectConclusion(&store, after, id, 3, .supported, .current);
        try std.testing.expect(record.reason == null);
    }
    {
        const one = [_]EvidenceInput{.{
            .conclusion = 0,
            .prediction = "cat is an animal",
            .outcome = .confirming,
            .confidence = 0.95,
            .held_out = true,
            .elements = &animal_elements,
        }};
        const tx = try store.begin();
        const partial = [_]CriticCandidate{
            .{
                .violation = 0,
                .feasibility = level0,
                .hypothesis = criticHypothesis(null),
                .evidence = &one,
            },
        };
        var report = try store.criticReview(tx, view, goal, &partial);
        defer report.deinit(store.allocator);
        try std.testing.expectEqual(ConclusionStatus.tested, report.items[0].status.?);
        const id = report.items[0].hypothesis.?;
        _ = try store.commit(tx);
        var after = try store.openView();
        defer store.closeView(&after) catch {};
        const record = try expectConclusion(&store, after, id, 2, .tested, .current);
        try std.testing.expect(record.reason == null);
    }
    {
        const before_conclusion = store.next_conclusion;
        const tx = try store.begin();
        const mapped = [_]CriticCandidate{
            .{
                .violation = 0,
                .feasibility = level0,
                .relation_matches = 2,
                .attribute_matches = 1,
                .largest_connected = 3,
            },
        };
        var report = try store.criticReview(tx, view, goal, &mapped);
        defer report.deinit(store.allocator);
        try std.testing.expect(report.items[0].survivor);
        try std.testing.expect(report.items[0].hypothesis == null);
        try std.testing.expect(!report.items[0].tested);
        try std.testing.expect(report.items[0].novelty == null);
        const score = report.items[0].plausibility.?;
        try std.testing.expectEqual(@as(f64, 2.25), score.score.?);
        try std.testing.expect(score.connected_bonus == null);
        try std.testing.expectEqual(@as(u32, 3), score.largest_connected);
        try store.rollback(tx);
        try std.testing.expectEqual(before_conclusion, store.next_conclusion);
    }
    {
        const before_conclusion = store.next_conclusion;
        const tx = try store.begin();
        const proposed = [_]CriticCandidate{
            .{
                .violation = 0,
                .feasibility = level0,
                .hypothesis = criticHypothesis(null),
            },
        };
        var report = try store.criticReview(tx, view, goal, &proposed);
        defer report.deinit(store.allocator);
        try std.testing.expectEqual(ConclusionStatus.proposed, report.items[0].status.?);
        try std.testing.expect(!report.items[0].tested);
        const id = report.items[0].hypothesis.?;
        _ = try store.commit(tx);
        var after = try store.openView();
        defer store.closeView(&after) catch {};
        _ = try expectConclusion(&store, after, id, 1, .proposed, .current);
        try std.testing.expect(before_conclusion != store.next_conclusion);
    }
    {
        const before_conclusion = store.next_conclusion;
        const before_evidence = store.next_evidence;
        const tx = try store.begin();
        const bare = [_]CriticCandidate{
            .{
                .violation = 0,
                .feasibility = level0,
                .evidence = &disconfirming,
            },
        };
        try std.testing.expectError(error.HypothesisRequired, store.criticReview(tx, view, goal, &bare));
        try store.rollback(tx);
        try std.testing.expectEqual(before_conclusion, store.next_conclusion);
        try std.testing.expectEqual(before_evidence, store.next_evidence);
    }
    {
        const before_conclusion = store.next_conclusion;
        const tx = try store.begin();
        var foreign = criticHypothesis(null);
        foreign.goal = goal + 1;
        const other = [_]CriticCandidate{
            .{
                .violation = 0,
                .feasibility = level0,
                .hypothesis = foreign,
            },
        };
        try std.testing.expectError(error.InvalidGoal, store.criticReview(tx, view, goal, &other));
        try store.rollback(tx);
        try std.testing.expectEqual(before_conclusion, store.next_conclusion);
    }
    {
        const tx = try store.begin();
        var empty = try store.criticReview(tx, view, goal, &.{});
        defer empty.deinit(store.allocator);
        try std.testing.expectEqual(@as(usize, 0), empty.items.len);
        try std.testing.expect(empty.novelty_unchecked);
        try store.rollback(tx);
    }

    try std.testing.expectEqual(@as(u64, 0), draw.position("critic"));
    try std.testing.expectEqual(@as(u64, 0), draw.position(explorer_component));
    try std.testing.expectEqual(runs_before, store.next_run);
    try std.testing.expectEqual(objects_before, store.next_object);
    try std.testing.expectEqual(edges_before, store.next_edge);
    try std.testing.expectEqual(observations_before, store.next_observation);
    try std.testing.expectEqual(@as(usize, 0), store.observations.count());
    try std.testing.expectEqual(@as(usize, 0), store.pending_conclusions.items.len);
    try std.testing.expectEqual(@as(usize, 0), store.pending_evidence.items.len);
}

test "a label in another language names the same object" {
    const allocator = std.testing.allocator;
    var store = try KernelStore.init(allocator);
    defer store.deinit();
    const french = [_]ObjectLabel{
        .{ .language = "fr", .text = "chat" },
        .{ .language = "es", .text = "gato" },
    };
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "felid", "", 1);
    _ = try store.putObject(tx, 2, "cat", "", 1);
    _ = try store.commit(tx);
    var pinned = try store.openView();
    defer store.closeView(&pinned) catch unreachable;

    tx = try store.begin();
    try std.testing.expectError(error.InvalidObjectLabel, store.putLabels(tx, 2, &.{.{ .language = " ", .text = "chat" }}));
    try std.testing.expectError(error.InvalidObjectLabel, store.putLabels(tx, 2, &.{
        .{ .language = "fr", .text = "chat" },
        .{ .language = "fr", .text = "chat" },
    }));
    try std.testing.expectError(error.ObjectNotFound, store.putLabels(tx, 9, &french));
    try std.testing.expectEqual(@as(usize, 0), store.pending_objects.items.len);
    try store.putLabels(tx, 2, &french);
    _ = try store.commit(tx);

    var current = try store.openView();
    defer store.closeView(&current) catch unreachable;
    {
        var absent = try store.lookupByNameScored(pinned, "chat", .{});
        defer absent.deinit(allocator);
        try std.testing.expectEqual(@as(usize, 0), absent.items.len);
        var exact = try store.lookupByNameScored(current, "chat", .{});
        defer exact.deinit(allocator);
        try expectNameMatches(exact.items, &.{.{ .id = 2, .score = 1.0 }});
        try std.testing.expectEqual(NameMatchKind.exact, exact.items[0].kind);
        var folded = try store.lookupByNameScored(current, "Gato", .{});
        defer folded.deinit(allocator);
        try expectNameMatches(folded.items, &.{.{ .id = 2, .score = normalized_name_score }});
        var named = try store.lookupByNameScored(current, "cat", .{});
        defer named.deinit(allocator);
        try expectNameMatches(named.items, &.{.{ .id = 2, .score = 1.0 }});
    }

    tx = try store.begin();
    _ = try store.putObject(tx, 3, "bank", "", 1);
    try store.putLabels(tx, 3, &.{.{ .language = "en", .text = "chat" }});
    _ = try store.commit(tx);
    var tied_view = try store.openView();
    defer store.closeView(&tied_view) catch unreachable;
    {
        var tied = try store.lookupByNameScored(tied_view, "chat", .{});
        defer tied.deinit(allocator);
        try expectNameMatches(tied.items, &.{ .{ .id = 2, .score = 1.0 }, .{ .id = 3, .score = 1.0 } });
        var earlier = try store.lookupByNameScored(current, "chat", .{});
        defer earlier.deinit(allocator);
        try expectNameMatches(earlier.items, &.{.{ .id = 2, .score = 1.0 }});
    }

    tx = try store.begin();
    _ = try store.putObject(tx, 2, "domestic cat", "", 1);
    _ = try store.commit(tx);
    var renamed = try store.openView();
    defer store.closeView(&renamed) catch unreachable;
    const kept = try store.getObject(renamed, 2);
    try std.testing.expectEqual(@as(usize, 2), kept.labels.len);
    try std.testing.expectEqualStrings("fr", kept.labels[0].language);
    try std.testing.expectEqualStrings("chat", kept.labels[0].text);
    {
        var still = try store.lookupByNameScored(renamed, "chat", .{});
        defer still.deinit(allocator);
        try expectNameMatches(still.items, &.{ .{ .id = 2, .score = 1.0 }, .{ .id = 3, .score = 1.0 } });
        var old_name = try store.lookupByNameScored(renamed, "cat", .{});
        defer old_name.deinit(allocator);
        try std.testing.expectEqual(@as(usize, 0), old_name.items.len);
    }
    {
        var earlier = try store.lookupByNameScored(current, "cat", .{});
        defer earlier.deinit(allocator);
        try expectNameMatches(earlier.items, &.{.{ .id = 2, .score = 1.0 }});
    }

    tx = try store.begin();
    _ = try store.putObjectWithOptions(tx, 3, "bank", "", 1, .{ .labels = &.{} });
    _ = try store.commit(tx);
    tx = try store.begin();
    const edges_before = store.next_edge;
    const observations_before = store.next_observation;
    _ = try store.mergeObject(tx, 2, 1);
    _ = try store.commit(tx);
    try std.testing.expectEqual(edges_before, store.next_edge);
    try std.testing.expectEqual(observations_before, store.next_observation);
    var merged = try store.openView();
    defer store.closeView(&merged) catch unreachable;
    {
        var alias = try store.lookupByNameScored(merged, "chat", .{});
        defer alias.deinit(allocator);
        try expectNameMatches(alias.items, &.{.{ .id = 1, .score = 1.0 }});
    }
    tx = try store.begin();
    _ = try store.unmergeObject(tx, 2);
    _ = try store.commit(tx);
    var restored = try store.openView();
    defer store.closeView(&restored) catch unreachable;
    {
        var again = try store.lookupByNameScored(restored, "chat", .{});
        defer again.deinit(allocator);
        try expectNameMatches(again.items, &.{.{ .id = 2, .score = 1.0 }});
        try std.testing.expectEqual(@as(usize, 2), (try store.getObject(restored, 2)).labels.len);
    }

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var durable = try KernelStore.openDurable(allocator, tmp.dir, "journal");
        defer durable.deinit();
        const write = try durable.begin();
        _ = try durable.putObject(write, 1, "cat", "", 1);
        try durable.putLabels(write, 1, &.{.{ .language = "fr", .text = "chat" }});
        _ = try durable.commit(write);
    }
    {
        var durable = try KernelStore.openDurable(allocator, tmp.dir, "journal");
        defer durable.deinit();
        var view = try durable.openView();
        defer durable.closeView(&view) catch unreachable;
        var found = try durable.lookupByNameScored(view, "chat", .{});
        defer found.deinit(allocator);
        try expectNameMatches(found.items, &.{.{ .id = 1, .score = 1.0 }});
        try std.testing.expectEqualStrings("fr", (try durable.getObject(view, 1)).labels[0].language);
    }
}

test "an object access count records the view epoch and is not a write" {
    const allocator = std.testing.allocator;
    var store = try KernelStore.init(allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "felid", "", 1);
    _ = try store.putObject(tx, 2, "cat", "", 1);
    _ = try store.putObjectWithOptions(tx, 3, "old", "", 1, .{ .status = .deprecated });
    _ = try store.putObjectWithOptions(tx, 4, "story", "", 1, .{ .world_id = 2, .fictional = true });
    _ = try store.commit(tx);
    var pinned = try store.openView();
    defer store.closeView(&pinned) catch unreachable;
    const epoch_before = store.epoch;
    const objects_before = store.next_object;
    const edges_before = store.next_edge;
    const observations_before = store.next_observation;

    try std.testing.expectError(error.ObjectNotFound, store.recordObjectUse(pinned, 9));
    try std.testing.expectError(error.ObjectNotFound, store.objectUsage(9));
    try store.recordObjectUse(pinned, 2);
    try store.recordObjectUse(pinned, 2);
    const counted = try store.objectUsage(2);
    try std.testing.expectEqual(@as(u64, 2), counted.uses);
    try std.testing.expectEqual(pinned.epoch, counted.last_epoch);
    try std.testing.expectEqual(@as(u64, 0), (try store.objectUsage(1)).uses);
    try std.testing.expectError(error.DeprecatedHidden, store.recordObjectUse(pinned, 3));
    try std.testing.expectEqual(@as(u64, 0), (try store.objectUsage(3)).uses);
    var base = try store.openViewWithOptions(.{ .visible_worlds = &.{0} });
    defer store.closeView(&base) catch unreachable;
    try std.testing.expectError(error.WorldHidden, store.recordObjectUse(base, 4));
    try std.testing.expectEqual(@as(u64, 0), (try store.objectUsage(4)).uses);

    tx = try store.begin();
    _ = try store.mergeObject(tx, 2, 1);
    _ = try store.commit(tx);
    var merged = try store.openView();
    defer store.closeView(&merged) catch unreachable;
    try store.recordObjectUse(merged, 2);
    try std.testing.expectEqual(@as(u64, 1), (try store.objectUsage(1)).uses);
    try std.testing.expectEqual(merged.epoch, (try store.objectUsage(1)).last_epoch);
    try std.testing.expectEqual(@as(u64, 2), (try store.objectUsage(2)).uses);
    try std.testing.expectEqual(pinned.epoch, (try store.objectUsage(2)).last_epoch);

    try std.testing.expectEqual(epoch_before, pinned.epoch);
    try std.testing.expectEqual(objects_before, store.next_object);
    try std.testing.expectEqual(edges_before, store.next_edge);
    try std.testing.expectEqual(observations_before, store.next_observation);
    try std.testing.expectEqual(@as(usize, 0), store.observations.count());

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var durable = try KernelStore.openDurable(allocator, tmp.dir, "journal");
        defer durable.deinit();
        const write = try durable.begin();
        _ = try durable.putObject(write, 1, "cat", "", 1);
        _ = try durable.commit(write);
        var view = try durable.openView();
        defer durable.closeView(&view) catch unreachable;
        const journal_end = try durable.journal_file.?.getEndPos();
        try durable.recordObjectUse(view, 1);
        try std.testing.expectEqual(journal_end, try durable.journal_file.?.getEndPos());
        try std.testing.expectEqual(@as(Epoch, 1), durable.epoch);
    }
    {
        var durable = try KernelStore.openDurable(allocator, tmp.dir, "journal");
        defer durable.deinit();
        const loaded = try durable.objectUsage(1);
        try std.testing.expectEqual(@as(u64, 1), loaded.uses);
        try std.testing.expectEqual(@as(Epoch, 1), loaded.last_epoch);
        try std.testing.expectEqual(@as(Epoch, 1), durable.epoch);
    }
}

test "a working set names a fixed policy and writes nothing" {
    const allocator = std.testing.allocator;
    var store = try KernelStore.init(allocator);
    defer store.deinit();
    var tx = try store.begin();
    _ = try store.putObject(tx, 1, "felid", "", 1);
    _ = try store.putObject(tx, 2, "cat", "", 1);
    _ = try store.putObject(tx, 3, "lion", "", 1);
    _ = try store.putObject(tx, 4, "tiger", "", 1);
    _ = try store.putObjectWithOptions(tx, 5, "old", "", 1, .{ .status = .deprecated });
    _ = try store.putObjectWithOptions(tx, 6, "story", "", 1, .{ .world_id = 2, .fictional = true });
    _ = try store.commit(tx);

    var early = try store.openViewWithOptions(.{ .visible_worlds = &.{0} });
    defer store.closeView(&early) catch unreachable;
    try store.recordObjectUse(early, 1);
    try store.recordObjectUse(early, 1);
    try store.recordObjectUse(early, 2);
    tx = try store.begin();
    _ = try store.putObject(tx, 1, "felid", "noted", 1);
    _ = try store.commit(tx);
    var later = try store.openViewWithOptions(.{ .visible_worlds = &.{0} });
    defer store.closeView(&later) catch unreachable;
    try store.recordObjectUse(later, 3);
    try store.recordObjectUse(later, 3);
    try store.recordObjectUse(later, 3);
    try store.recordObjectUse(later, 2);

    const epoch_before = store.epoch;
    const objects_before = store.next_object;
    const edges_before = store.next_edge;
    const observations_before = store.next_observation;
    const budget_before = try store.remainingBudget(later);
    const uses_before = (try store.objectUsage(1)).uses;

    var recent = try store.selectWorkingSet(later, 2, .least_recent);
    defer recent.deinit(allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{ 2, 3 }, recent.retained);
    try std.testing.expectEqualSlices(ObjectId, &.{ 4, 1 }, recent.released);

    var frequent = try store.selectWorkingSet(later, 2, .least_frequent);
    defer frequent.deinit(allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{ 3, 1 }, frequent.retained);
    try std.testing.expectEqualSlices(ObjectId, &.{ 4, 2 }, frequent.released);

    var none = try store.selectWorkingSet(later, 0, .least_recent);
    defer none.deinit(allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{}, none.retained);
    try std.testing.expectEqualSlices(ObjectId, &.{ 4, 1, 3, 2 }, none.released);

    var all = try store.selectWorkingSet(later, 9, .least_frequent);
    defer all.deinit(allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{ 3, 1, 2, 4 }, all.retained);
    try std.testing.expectEqualSlices(ObjectId, &.{}, all.released);

    var wide = try store.openView();
    defer store.closeView(&wide) catch unreachable;
    var with_story = try store.selectWorkingSet(wide, 9, .least_frequent);
    defer with_story.deinit(allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{ 3, 1, 2, 4, 6 }, with_story.retained);
    try std.testing.expect(std.mem.indexOfScalar(ObjectId, with_story.retained, 5) == null);

    try std.testing.expectEqual(epoch_before, store.epoch);
    try std.testing.expectEqual(objects_before, store.next_object);
    try std.testing.expectEqual(edges_before, store.next_edge);
    try std.testing.expectEqual(observations_before, store.next_observation);
    try std.testing.expectEqual(@as(usize, 0), store.observations.count());
    try std.testing.expectEqual(budget_before, try store.remainingBudget(later));
    try std.testing.expectEqual(uses_before, (try store.objectUsage(1)).uses);
    try std.testing.expectEqual(later.epoch, (try store.objectUsage(2)).last_epoch);

    var closed = try store.openView();
    store.closeView(&closed) catch unreachable;
    try std.testing.expectError(error.ClosedView, store.selectWorkingSet(closed, 1, .least_recent));

    tx = try store.begin();
    _ = try store.mergeObject(tx, 4, 1);
    _ = try store.commit(tx);
    var merged = try store.openViewWithOptions(.{ .visible_worlds = &.{0} });
    defer store.closeView(&merged) catch unreachable;
    var after = try store.selectWorkingSet(merged, 9, .least_recent);
    defer after.deinit(allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{ 2, 3, 1 }, after.retained);
    try std.testing.expect(std.mem.indexOfScalar(ObjectId, after.retained, 4) == null);
}

test "an inferred mode can be recorded and cannot silently change its parent" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const decision = try inferMode(.{ .proposal = .{ .mode = .fiction, .confidence = 0.8 } });
    const tx = try store.begin();
    const story = try store.putGoal(tx, .{
        .goal_type = .achieve,
        .request = "tell a dragon story",
        .criterion = "the story reaches an ending",
        .budget = unit_goal_budget,
        .mode = decision.selected,
    });
    const scene = try store.putGoal(tx, .{
        .goal_type = .achieve,
        .request = "describe the dragon",
        .criterion = "one paragraph",
        .parent = story,
        .budget = unit_goal_budget,
        .mode = (try inferMode(.{
            .parent_mode = .fiction,
            .proposal = .{ .mode = .fiction, .confidence = 0.5 },
        })).selected,
    });
    try std.testing.expectError(error.InvalidGoal, store.putGoal(tx, .{
        .goal_type = .answer,
        .request = "switch the scene without an explicit change",
        .criterion = "rejected",
        .parent = story,
        .budget = unit_goal_budget,
        .mode = .{ .mode = .factual, .source = .inferred, .confidence = 1 },
    }));
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;
    const recorded = (try store.getGoal(view, story)).?;
    try std.testing.expectEqual(Mode.fiction, recorded.mode);
    try std.testing.expectEqual(ModeSource.inferred, recorded.mode_source);
    try std.testing.expectEqual(@as(?f32, 0.8), recorded.mode_confidence);
    const child = (try store.getGoal(view, scene)).?;
    try std.testing.expectEqual(Mode.fiction, child.mode);
    try std.testing.expectEqual(ModeSource.inferred, child.mode_source);
    try std.testing.expectEqual(@as(?f32, 0.5), child.mode_confidence);
}

test "a derived label records the group distribution and no descriptive word" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        {
            const tx = try store.begin();
            const provenance = try store.registerProvenance(tx, "test:scale", "a scale");
            try store.registerKey(tx, .{
                .key = "mass",
                .value_type = .quantity,
                .cardinality = .single,
                .inherited = false,
                .dimension = "mass",
                .unit = "kg",
            });
            const cat = try store.putObject(tx, 0, "cat", "", 1);
            const left = try store.putObject(tx, 0, "left", "", 1);
            _ = try testObserve(&store, tx, left, "mass", 2, "kg", provenance);
            const id = try store.recordDerivedLabel(tx, cat, "mass", "", &.{left});
            try std.testing.expectEqual(@as(DerivedLabelId, 1), id);
            try store.rollback(tx);
        }
        try std.testing.expectEqual(@as(DerivedLabelId, 1), store.next_derived_label);
        try std.testing.expectEqual(@as(usize, 0), store.pending_labels.items.len);

        const tx = try store.begin();
        const provenance = try store.registerProvenance(tx, "test:scale", "a scale");
        try store.registerKey(tx, .{
            .key = "mass",
            .value_type = .quantity,
            .cardinality = .single,
            .inherited = false,
            .dimension = "mass",
            .unit = "kg",
        });
        try store.registerKey(tx, .{ .key = "diet", .value_type = .text, .cardinality = .single, .inherited = false });
        const cat = try store.putObject(tx, 0, "cat", "", 1);
        const left = try store.putObject(tx, 0, "left", "", 1);
        const dragon = try store.putObjectWithOptions(tx, 0, "dragon", "", 1, .{ .world_id = 1, .fictional = true });
        const right = try store.putObject(tx, 0, "right", "", 1);
        const gap = try store.putObject(tx, 0, "gap", "", 1);
        const group = [_]ObjectId{ left, dragon, right };
        try std.testing.expectError(error.EmptyReferenceGroup, store.recordDerivedLabel(tx, cat, "mass", "", &.{}));
        try std.testing.expectError(error.InvalidDerivedLabel, store.recordDerivedLabel(tx, cat, "mass", "", &.{ 0, left }));
        try std.testing.expectError(error.InvalidDerivedLabel, store.recordDerivedLabel(tx, cat, "mass", "", &.{ left, left }));
        try std.testing.expectError(error.ObjectNotFound, store.recordDerivedLabel(tx, cat, "mass", "", &.{99}));
        try std.testing.expectError(error.NotAQuantity, store.recordDerivedLabel(tx, cat, "diet", "", &group));
        try std.testing.expectError(error.NoObservations, store.recordDerivedLabel(tx, cat, "mass", "", &.{gap}));
        try std.testing.expectEqual(@as(DerivedLabelId, 1), store.next_derived_label);
        try std.testing.expectEqual(@as(usize, 0), store.pending_labels.items.len);

        _ = try testObserve(&store, tx, cat, "mass", 100, "kg", provenance);
        const left_id = try testObserve(&store, tx, left, "mass", 2, "kg", provenance);
        const dragon_id = try testObserve(&store, tx, dragon, "mass", 6, "kg", provenance);
        const right_id = try testObserve(&store, tx, right, "mass", 4, "kg", provenance);
        const adult_id = try store.recordObservation(tx, .{
            .object = left,
            .key = "mass",
            .magnitude = 9,
            .unit = "kg",
            .conditions = " adult ",
            .method = "scale",
            .provenance = provenance,
            .confidence = 0.9,
        });
        const id = try store.recordDerivedLabel(tx, cat, "mass", "", &group);
        const adult = try store.recordDerivedLabel(tx, cat, "mass", " adult ", &group);
        try std.testing.expectError(error.DerivedLabelExists, store.recordDerivedLabel(tx, cat, "mass", "", &group));
        try std.testing.expectEqual(@as(DerivedLabelId, 1), id);
        try std.testing.expectEqual(@as(DerivedLabelId, 2), adult);
        try std.testing.expectEqualStrings("adult", store.pending_labels.items[1].conditions);
        _ = try store.commit(tx);

        var early = try store.openView();
        defer store.closeView(&early) catch {};
        const stored = (try store.getDerivedLabel(early, cat, "mass", "")).?;
        try std.testing.expectEqual(@as(u32, 1), stored.version);
        try std.testing.expectEqual(@as(u64, 3), stored.sample_count);
        try std.testing.expectApproxEqAbs(@as(f64, 4), stored.center, 1e-12);
        try std.testing.expectApproxEqAbs(@as(f64, 2), stored.spread, 1e-12);
        try std.testing.expectEqual(@as(f64, 2), stored.minimum);
        try std.testing.expectEqual(@as(f64, 6), stored.maximum);
        try std.testing.expectEqualSlices(ObjectId, &group, stored.group);
        try std.testing.expectEqualSlices(ObservationId, &.{ left_id, dragon_id, right_id }, stored.observations);
        const conditioned = (try store.getDerivedLabel(early, cat, "mass", "adult")).?;
        try std.testing.expectEqual(@as(u64, 1), conditioned.sample_count);
        try std.testing.expectEqual(@as(f64, 9), conditioned.center);
        try std.testing.expectEqual(@as(f64, 0), conditioned.spread);
        try std.testing.expectEqualSlices(ObservationId, &.{adult_id}, conditioned.observations);

        const added = try store.begin();
        const extra = try testObserve(&store, added, left, "mass", 8, "kg", provenance);
        _ = try store.commit(added);
        const pinned = (try store.getDerivedLabel(early, cat, "mass", "")).?;
        try std.testing.expectEqual(@as(u32, 1), pinned.version);
        try std.testing.expectEqual(@as(u64, 3), pinned.sample_count);
        var latest = try store.openView();
        defer store.closeView(&latest) catch {};
        const revised = (try store.getDerivedLabel(latest, cat, "mass", "")).?;
        try std.testing.expectEqual(@as(u32, 2), revised.version);
        try std.testing.expectEqual(@as(u64, 4), revised.sample_count);
        try std.testing.expectApproxEqAbs(@as(f64, 5), revised.center, 1e-12);
        try std.testing.expectEqualSlices(ObjectId, &group, revised.group);
        try std.testing.expectEqualSlices(ObservationId, &.{ left_id, dragon_id, right_id, extra }, revised.observations);
        const adult_again = (try store.getDerivedLabel(latest, cat, "mass", "adult")).?;
        try std.testing.expectEqual(@as(u32, 1), adult_again.version);
        try std.testing.expectEqual(@as(u64, 1), adult_again.sample_count);
    }
    {
        var store = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer store.deinit();
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        const revised = (try store.getDerivedLabel(view, 1, "mass", "")).?;
        try std.testing.expectEqual(@as(u32, 2), revised.version);
        try std.testing.expectEqual(@as(u64, 4), revised.sample_count);
        try std.testing.expectApproxEqAbs(@as(f64, 5), revised.center, 1e-12);
        try std.testing.expectEqual(@as(f64, 2), revised.minimum);
        try std.testing.expectEqual(@as(f64, 8), revised.maximum);
        const adult = (try store.getDerivedLabel(view, 1, "mass", "adult")).?;
        try std.testing.expectEqual(@as(u32, 1), adult.version);
        try std.testing.expectEqual(@as(f64, 9), adult.center);
    }
}

test "large and heavy read separate distributions and assign no word" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const measures = DescriptiveMeasures{ .size_key = "length", .density_key = "density" };
    const tx = try store.begin();
    const provenance = try store.registerProvenance(tx, "test:scale", "a scale");
    try store.registerKey(tx, .{
        .key = "length",
        .value_type = .quantity,
        .cardinality = .single,
        .inherited = false,
        .dimension = "length",
        .unit = "m",
    });
    try store.registerKey(tx, .{
        .key = "density",
        .value_type = .quantity,
        .cardinality = .single,
        .inherited = false,
        .dimension = "density",
        .unit = "kg/m3",
    });
    try store.registerKey(tx, .{
        .key = "span",
        .value_type = .quantity,
        .cardinality = .single,
        .inherited = false,
        .dimension = "length",
        .unit = "m",
    });
    try store.registerKey(tx, .{ .key = "diet", .value_type = .text, .cardinality = .single, .inherited = false });
    const cat = try store.putObject(tx, 0, "cat", "", 1);
    const left = try store.putObject(tx, 0, "left", "", 1);
    const mid = try store.putObject(tx, 0, "mid", "", 1);
    const right = try store.putObject(tx, 0, "right", "", 1);
    const group = [_]ObjectId{ left, mid, right };
    _ = try testObserve(&store, tx, left, "length", 1, "m", provenance);
    _ = try testObserve(&store, tx, mid, "length", 3, "m", provenance);
    _ = try testObserve(&store, tx, right, "length", 5, "m", provenance);
    _ = try testObserve(&store, tx, left, "density", 2, "kg/m3", provenance);
    _ = try testObserve(&store, tx, mid, "density", 2, "kg/m3", provenance);
    _ = try testObserve(&store, tx, right, "density", 8, "kg/m3", provenance);
    _ = try store.recordDerivedLabel(tx, cat, "length", "", &group);
    _ = try store.recordDerivedLabel(tx, cat, "density", "", &group);
    _ = try store.commit(tx);
    try std.testing.expectEqual(@as(DerivedLabelId, 3), store.next_derived_label);

    var view = try store.openViewWithBudget(1);
    defer store.closeView(&view) catch {};
    try std.testing.expectError(error.UncheckedDescriptiveWord, store.derivedLabelForWord(view, cat, "", "fast", measures));
    try std.testing.expectError(error.UncheckedDescriptiveWord, store.derivedLabelForWord(view, cat, "", "small", measures));
    const size = (try store.derivedLabelForWord(view, cat, "", " LARGE ", measures)).?;
    try std.testing.expectEqualStrings("length", size.key);
    try std.testing.expectEqual(@as(u64, 3), size.sample_count);
    try std.testing.expectApproxEqAbs(@as(f64, 3), size.center, 1e-12);
    try std.testing.expectEqual(@as(f64, 1), size.minimum);
    try std.testing.expectEqual(@as(f64, 5), size.maximum);
    try std.testing.expectError(error.BudgetExhausted, store.derivedLabelForWord(view, cat, "", "heavy", measures));

    var again = try store.openView();
    defer store.closeView(&again) catch {};
    const dense = (try store.derivedLabelForWord(again, cat, "", "heavy", measures)).?;
    try std.testing.expectEqualStrings("density", dense.key);
    try std.testing.expectEqual(@as(u64, 3), dense.sample_count);
    try std.testing.expectApproxEqAbs(@as(f64, 4), dense.center, 1e-12);
    try std.testing.expectEqual(@as(f64, 2), dense.minimum);
    try std.testing.expectEqual(@as(f64, 8), dense.maximum);
    try std.testing.expect(size.id != dense.id);
    try std.testing.expectError(error.MeasuresNotDistinct, store.derivedLabelForWord(again, cat, "", "large", .{ .size_key = "length", .density_key = "length" }));
    try std.testing.expectError(error.MeasuresNotDistinct, store.derivedLabelForWord(again, cat, "", "heavy", .{ .size_key = "length", .density_key = "span" }));
    try std.testing.expectError(error.NotAQuantity, store.derivedLabelForWord(again, cat, "", "large", .{ .size_key = "diet", .density_key = "density" }));
    try std.testing.expectError(error.UnregisteredPropertyKey, store.derivedLabelForWord(again, cat, "", "heavy", .{ .size_key = "length", .density_key = "missing" }));
    try std.testing.expectEqual(@as(DerivedLabelId, 3), store.next_derived_label);
    try std.testing.expectEqual(@as(usize, 0), store.pending_labels.items.len);

    const added = try store.begin();
    _ = try testObserve(&store, added, left, "length", 7, "m", provenance);
    _ = try store.commit(added);
    const pinned_size = (try store.derivedLabelForWord(again, cat, "", "large", measures)).?;
    const pinned_dense = (try store.derivedLabelForWord(again, cat, "", "heavy", measures)).?;
    try std.testing.expectEqual(@as(u32, 1), pinned_size.version);
    try std.testing.expectApproxEqAbs(@as(f64, 3), pinned_size.center, 1e-12);
    try std.testing.expectEqual(@as(u32, 1), pinned_dense.version);
    try std.testing.expectApproxEqAbs(@as(f64, 4), pinned_dense.center, 1e-12);
    var latest = try store.openView();
    defer store.closeView(&latest) catch {};
    const revised_size = (try store.derivedLabelForWord(latest, cat, "", "large", measures)).?;
    const revised_dense = (try store.derivedLabelForWord(latest, cat, "", "heavy", measures)).?;
    try std.testing.expectEqual(@as(u32, 2), revised_size.version);
    try std.testing.expectEqual(@as(u64, 4), revised_size.sample_count);
    try std.testing.expectEqual(@as(u32, 1), revised_dense.version);
    try std.testing.expectApproxEqAbs(@as(f64, 4), revised_dense.center, 1e-12);
}

test "a quantity comparison uses the other center as its cutoff" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    const provenance = try store.registerProvenance(tx, "test:scale", "a scale");
    try store.registerKey(tx, .{
        .key = "mass",
        .value_type = .quantity,
        .cardinality = .single,
        .inherited = false,
        .dimension = "mass",
        .unit = "kg",
    });
    try store.registerKey(tx, .{
        .key = "density",
        .value_type = .quantity,
        .cardinality = .single,
        .inherited = false,
        .dimension = "density",
        .unit = "kg/m3",
    });
    try store.registerKey(tx, .{ .key = "diet", .value_type = .text, .cardinality = .single, .inherited = false });
    const cat = try store.putObject(tx, 0, "cat", "", 1);
    const dog = try store.putObject(tx, 0, "dog", "", 1);
    const gap = try store.putObject(tx, 0, "gap", "", 1);
    _ = try testObserve(&store, tx, cat, "mass", 10, "kg", provenance);
    _ = try testObserve(&store, tx, dog, "mass", 2, "kg", provenance);
    _ = try testObserve(&store, tx, cat, "density", 1, "kg/m3", provenance);
    _ = try testObserve(&store, tx, dog, "density", 9, "kg/m3", provenance);
    _ = try store.recordObservation(tx, .{
        .object = cat,
        .key = "mass",
        .magnitude = 4,
        .unit = "kg",
        .conditions = "adult",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    });
    _ = try store.recordObservation(tx, .{
        .object = dog,
        .key = "mass",
        .magnitude = 6,
        .unit = "kg",
        .conditions = "adult",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    });
    _ = try store.commit(tx);

    var once = try store.openViewWithBudget(1);
    defer store.closeView(&once) catch {};
    const heavier = try store.compareQuantity(once, cat, dog, "mass", "");
    try std.testing.expectEqual(QuantityOrder.greater, heavier.order);
    try std.testing.expectApproxEqAbs(@as(f64, 10), heavier.left.center, 1e-12);
    try std.testing.expectApproxEqAbs(@as(f64, 2), heavier.right.center, 1e-12);
    try std.testing.expectError(error.BudgetExhausted, store.compareQuantity(once, dog, cat, "mass", ""));

    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const lighter = try store.compareQuantity(view, dog, cat, "mass", "");
    try std.testing.expectEqual(QuantityOrder.less, lighter.order);
    const same = try store.compareQuantity(view, cat, cat, "mass", "");
    try std.testing.expectEqual(QuantityOrder.equal, same.order);
    try std.testing.expect(same.order != .greater);
    const denser = try store.compareQuantity(view, dog, cat, "density", "");
    try std.testing.expectEqual(QuantityOrder.greater, denser.order);
    try std.testing.expectApproxEqAbs(@as(f64, 9), denser.left.center, 1e-12);
    try std.testing.expectEqual(QuantityOrder.less, (try store.compareQuantity(view, cat, dog, "density", "")).order);
    try std.testing.expectError(error.NoObservations, store.compareQuantity(view, gap, dog, "mass", ""));
    try std.testing.expectError(error.NoObservations, store.compareQuantity(view, cat, dog, "mass", "juvenile"));
    try std.testing.expectEqual(QuantityOrder.less, (try store.compareQuantity(view, cat, dog, "mass", "adult")).order);
    try std.testing.expectApproxEqAbs(@as(f64, 4), (try store.compareQuantity(view, cat, dog, "mass", "adult")).left.center, 1e-12);
    try std.testing.expectError(error.NotAQuantity, store.compareQuantity(view, cat, dog, "diet", ""));
    try std.testing.expectError(error.UnregisteredPropertyKey, store.compareQuantity(view, cat, dog, "missing", ""));
    try std.testing.expectEqual(@as(DerivedLabelId, 1), store.next_derived_label);
    try std.testing.expectEqual(@as(usize, 0), store.pending_labels.items.len);

    const added = try store.begin();
    _ = try testObserve(&store, added, dog, "mass", 30, "kg", provenance);
    _ = try store.commit(added);
    const pinned = try store.compareQuantity(view, cat, dog, "mass", "");
    try std.testing.expectEqual(QuantityOrder.greater, pinned.order);
    try std.testing.expectApproxEqAbs(@as(f64, 2), pinned.right.center, 1e-12);
    var latest = try store.openView();
    defer store.closeView(&latest) catch {};
    const revised = try store.compareQuantity(latest, cat, dog, "mass", "");
    try std.testing.expectEqual(QuantityOrder.less, revised.order);
    try std.testing.expectApproxEqAbs(@as(f64, 16), revised.right.center, 1e-12);
}

test "a what-if draw is an empirical sample marked simulated and is not stored" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    _ = try conclusionFixture(&store);
    const cat: ObjectId = 2;
    const setup = try store.begin();
    const provenance = try store.registerProvenance(setup, "test:scale", "a scale");
    try store.registerKey(setup, .{
        .key = "mass",
        .value_type = .quantity,
        .cardinality = .single,
        .inherited = false,
        .dimension = "mass",
        .unit = "kg",
    });
    const first = try testObserve(&store, setup, cat, "mass", 2, "kg", provenance);
    const second = try testObserve(&store, setup, cat, "mass", 4, "kg", provenance);
    const third = try testObserve(&store, setup, cat, "mass", 6, "kg", provenance);
    const goal = try hypothesisGoal(&store, setup, hypothesis_thresholds);
    const proposed = try putHypothesis(&store, setup, goal, .universal);
    const theory = try putHypothesis(&store, setup, goal, .universal);
    _ = try testEvidence(&store, setup, theory, .confirming, 0.95, animal_element, true, false, null);
    _ = try testEvidence(&store, setup, theory, .confirming, 0.95, cat_element, true, false, null);
    try std.testing.expectEqual(ConclusionStatus.tested, try store.advanceHypothesis(setup, theory));
    const plain = try store.putConclusion(setup, .{
        .statement = "a cat has mass",
        .plan = cat_is_animal,
        .confidence = exactConfidence(0.9),
        .dependencies = &hypothesis_dependencies,
    });
    try store.acceptConclusion(setup, plain);
    _ = try store.commit(setup);
    const accept = try store.begin();
    try std.testing.expectEqual(ConclusionStatus.supported, try store.advanceHypothesis(accept, theory));
    try store.acceptHypothesis(accept, theory);
    _ = try store.commit(accept);

    const next_before = store.next_observation;
    const count_before = store.observations.count();
    var empirical = try store.startRun(null, 42);
    defer empirical.deinit();
    var matched = try store.startRun(null, 42);
    defer matched.deinit();
    var view = try store.openViewWithBudget(2);
    defer store.closeView(&view) catch {};
    const sampled = try store.sampleQuantity(view, &empirical, "draw", cat, "mass", "");
    const simulated = try store.drawWhatIf(view, &matched, "draw", cat, "mass", "", null);
    try std.testing.expect(simulated.simulated);
    try std.testing.expectEqual(sampled.observation, simulated.observation);
    try std.testing.expectEqual(sampled.magnitude, simulated.magnitude);
    try std.testing.expectEqual(sampled.stream_position, simulated.stream_position);
    try std.testing.expect(simulated.observation == first or simulated.observation == second or simulated.observation == third);
    try std.testing.expectEqual(next_before, store.next_observation);
    try std.testing.expectEqual(count_before, store.observations.count());
    try std.testing.expectError(error.BudgetExhausted, store.drawWhatIf(view, &matched, "draw", cat, "mass", "", null));

    var again = try store.openView();
    defer store.closeView(&again) catch {};
    var from_proposed = try store.startRun(null, 42);
    defer from_proposed.deinit();
    const proposed_draw = try store.drawWhatIf(again, &from_proposed, "draw", cat, "mass", "", proposed);
    try std.testing.expect(proposed_draw.simulated);
    try std.testing.expectEqual(sampled.observation, proposed_draw.observation);
    var blocked = try store.startRun(null, 42);
    defer blocked.deinit();
    try std.testing.expectError(error.UncheckedTheoryDraw, store.drawWhatIf(again, &blocked, "draw", cat, "mass", "", theory));
    try std.testing.expectEqual(@as(u64, 0), blocked.position("draw"));
    var other = try store.startRun(null, 42);
    defer other.deinit();
    try std.testing.expectError(error.NotAHypothesis, store.drawWhatIf(again, &other, "draw", cat, "mass", "", plain));
    try std.testing.expectEqual(@as(u64, 0), other.position("draw"));
    try std.testing.expectError(error.ConclusionNotFound, store.drawWhatIf(again, &other, "draw", cat, "mass", "", 99));
    try std.testing.expectEqual(@as(u64, 0), other.position("draw"));
    var empty = try store.startRun(null, 42);
    defer empty.deinit();
    try std.testing.expectError(error.NoObservations, store.drawWhatIf(again, &empty, "draw", cat, "mass", "none", null));
    try std.testing.expectEqual(@as(u64, 0), empty.position("draw"));
    try std.testing.expectEqual(next_before, store.next_observation);
    try std.testing.expectEqual(count_before, store.observations.count());

    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};
    const later = try store.begin();
    _ = try testObserve(&store, later, cat, "mass", 100, "kg", provenance);
    _ = try store.commit(later);
    var pinned_run = try store.startRun(null, 42);
    defer pinned_run.deinit();
    const pinned_draw = try store.drawWhatIf(pinned, &pinned_run, "draw", cat, "mass", "", null);
    try std.testing.expectEqual(sampled.observation, pinned_draw.observation);
    try std.testing.expect(pinned_draw.simulated);
    const pinned_summary = try store.quantitySummary(pinned, cat, "mass", "");
    try std.testing.expectEqual(@as(u64, 3), pinned_summary.sample_count);
    var newest = try store.openView();
    defer store.closeView(&newest) catch {};
    const newest_summary = try store.quantitySummary(newest, cat, "mass", "");
    try std.testing.expectEqual(@as(u64, 4), newest_summary.sample_count);
}

test "a changed derived label marks only a conclusion that names it" {
    try std.testing.expectEqual(@as(f64, 2), quantities.quantity_change_multiple);
    const group = [_]ObjectId{ 2, 3 };
    const observations = [_]ObservationId{ 1, 2 };
    const base = DerivedLabel{
        .id = 1,
        .version = 1,
        .object = 1,
        .key = "mass",
        .conditions = "",
        .group = &group,
        .observations = &observations,
        .sample_count = 2,
        .center = 3,
        .spread = 1,
        .minimum = 2,
        .maximum = 4,
    };
    try std.testing.expect(!quantities.labelDistributionChanged(base, base));
    var moved = base;
    moved.center = 5;
    try std.testing.expect(quantities.labelDistributionChanged(base, moved));
    var wider = base;
    wider.spread = 3;
    try std.testing.expect(quantities.labelDistributionChanged(base, wider));
    var lower = base;
    lower.minimum = 1;
    try std.testing.expect(quantities.labelDistributionChanged(base, lower));
    var higher = base;
    higher.maximum = 7;
    try std.testing.expect(quantities.labelDistributionChanged(base, higher));
    var counted = base;
    counted.sample_count = 3;
    try std.testing.expect(quantities.labelDistributionChanged(base, counted));
    const swapped = [_]ObservationId{ 1, 3 };
    var listed = base;
    listed.observations = &swapped;
    try std.testing.expect(quantities.labelDistributionChanged(base, listed));
    const other_group = [_]ObjectId{ 4, 5 };
    var renamed = base;
    renamed.version = 2;
    renamed.object = 9;
    renamed.key = "density";
    renamed.conditions = "adult";
    renamed.group = &other_group;
    try std.testing.expect(!quantities.labelDistributionChanged(base, renamed));

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var cat: ObjectId = 0;
    var label: DerivedLabelId = 0;
    var named: ConclusionId = 0;
    var other: ConclusionId = 0;
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        const setup = try durable.begin();
        const provenance = try durable.registerProvenance(setup, "test:scale", "a scale");
        try durable.registerKey(setup, .{
            .key = "mass",
            .value_type = .quantity,
            .cardinality = .single,
            .inherited = false,
            .dimension = "mass",
            .unit = "kg",
        });
        cat = try durable.putObject(setup, 0, "cat", "", 1);
        const left = try durable.putObject(setup, 0, "left", "", 1);
        const right = try durable.putObject(setup, 0, "right", "", 1);
        _ = try testObserve(&durable, setup, left, "mass", 2, "kg", provenance);
        _ = try testObserve(&durable, setup, right, "mass", 4, "kg", provenance);
        _ = try durable.commit(setup);
        const tx = try durable.begin();
        const members = [_]ObjectId{ left, right };
        label = try durable.recordDerivedLabel(tx, cat, "mass", "", &members);
        const naming = [_]Dependency{
            .{ .kind = .label, .id = label },
            .{ .kind = .object, .id = cat },
            .{ .kind = .object, .id = left },
            .{ .kind = .object, .id = right },
        };
        const unnamed = [_]Dependency{
            .{ .kind = .object, .id = cat },
            .{ .kind = .object, .id = left },
            .{ .kind = .object, .id = right },
        };
        const plan = ConclusionPlan{ .kind = .property_value, .subject = cat, .key = "mass", .value = "held" };
        named = try durable.putConclusion(tx, .{
            .statement = "the recorded group distribution is the one this conclusion used",
            .plan = plan,
            .confidence = exactConfidence(0.9),
            .dependencies = &naming,
        });
        other = try durable.putConclusion(tx, .{
            .statement = "the cat remains whether or not that distribution changes",
            .plan = plan,
            .confidence = exactConfidence(0.9),
            .dependencies = &unnamed,
        });
        _ = try durable.commit(tx);
        try std.testing.expectEqual(@as(u64, 3), durable.next_observation);

        var first = try durable.openView();
        defer durable.closeView(&first) catch {};
        const stored = (try durable.getDerivedLabel(first, cat, "mass", "")).?;
        try std.testing.expectEqual(@as(u32, 1), stored.version);
        try std.testing.expectEqual(@as(u64, 2), stored.sample_count);
        try std.testing.expectApproxEqAbs(@as(f64, 3), stored.center, 1e-12);
        _ = try expectConclusion(&durable, first, named, 1, .proposed, .current);
        _ = try expectConclusion(&durable, first, other, 1, .proposed, .current);

        const aside = try durable.begin();
        _ = try durable.recordObservation(aside, .{
            .object = left,
            .key = "mass",
            .magnitude = 9,
            .unit = "kg",
            .conditions = " adult ",
            .method = "scale",
            .provenance = provenance,
            .confidence = 0.9,
        });
        _ = try durable.commit(aside);
        try std.testing.expectEqual(@as(u64, 4), durable.next_observation);
        var held = try durable.openView();
        defer durable.closeView(&held) catch {};
        const unchanged = (try durable.getDerivedLabel(held, cat, "mass", "")).?;
        try std.testing.expectEqual(@as(u32, 1), unchanged.version);
        try std.testing.expectEqual(@as(u64, 2), unchanged.sample_count);
        _ = try expectConclusion(&durable, held, named, 1, .proposed, .current);
        _ = try expectConclusion(&durable, held, other, 1, .proposed, .current);

        var pinned = try durable.openView();
        defer durable.closeView(&pinned) catch {};
        const changed = try durable.begin();
        _ = try testObserve(&durable, changed, left, "mass", 8, "kg", provenance);
        _ = try durable.commit(changed);
        try std.testing.expectEqual(@as(u64, 5), durable.next_observation);
        try std.testing.expectEqual(@as(usize, 4), durable.observations.count());
        const pinned_label = (try durable.getDerivedLabel(pinned, cat, "mass", "")).?;
        try std.testing.expectEqual(@as(u32, 1), pinned_label.version);
        try std.testing.expectApproxEqAbs(@as(f64, 3), pinned_label.center, 1e-12);
        _ = try expectConclusion(&durable, pinned, named, 1, .proposed, .current);
        _ = try expectConclusion(&durable, pinned, other, 1, .proposed, .current);

        var latest = try durable.openView();
        defer durable.closeView(&latest) catch {};
        const revised = (try durable.getDerivedLabel(latest, cat, "mass", "")).?;
        try std.testing.expectEqual(@as(u32, 2), revised.version);
        try std.testing.expectEqual(@as(u64, 3), revised.sample_count);
        try std.testing.expectApproxEqAbs(@as(f64, 14.0 / 3.0), revised.center, 1e-12);
        _ = try expectConclusion(&durable, latest, named, 2, .proposed, .stale);
        _ = try expectConclusion(&durable, latest, other, 1, .proposed, .current);
    }
    {
        var durable = try KernelStore.openDurable(std.testing.allocator, tmp.dir, "journal");
        defer durable.deinit();
        var view = try durable.openView();
        defer durable.closeView(&view) catch {};
        const revised = (try durable.getDerivedLabel(view, cat, "mass", "")).?;
        try std.testing.expectEqual(@as(u32, 2), revised.version);
        try std.testing.expectEqual(@as(u64, 3), revised.sample_count);
        try std.testing.expectApproxEqAbs(@as(f64, 14.0 / 3.0), revised.center, 1e-12);
        _ = try expectConclusion(&durable, view, named, 2, .proposed, .stale);
        _ = try expectConclusion(&durable, view, other, 1, .proposed, .current);

        const before_conclusion = durable.next_conclusion;
        const before_label = durable.next_derived_label;
        const before_observation = durable.next_observation;
        const missing = [_]Dependency{.{ .kind = .label, .id = 99 }};
        try expectConclusionCommitError(&durable, error.DependencyNotFound, .{
            .statement = "a missing label is not a live dependency",
            .plan = .{ .kind = .property_value, .subject = cat, .key = "mass", .value = "held" },
            .confidence = exactConfidence(0.9),
            .dependencies = &missing,
        });
        try std.testing.expectEqual(before_conclusion, durable.next_conclusion);
        try std.testing.expectEqual(before_label, durable.next_derived_label);
        try std.testing.expectEqual(before_observation, durable.next_observation);
        try std.testing.expectEqual(@as(usize, 0), durable.pending_conclusions.items.len);
        _ = try expectConclusion(&durable, view, named, 2, .proposed, .stale);
        _ = try expectConclusion(&durable, view, other, 1, .proposed, .current);
    }
}

test "a parent decomposes into its direct parts and their quantities" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    const provenance = try store.registerProvenance(tx, "test:scale", "a scale");
    try store.registerKey(tx, .{
        .key = "mass",
        .value_type = .quantity,
        .cardinality = .single,
        .inherited = false,
        .dimension = "mass",
        .unit = "kg",
    });
    try store.registerKey(tx, .{
        .key = "length",
        .value_type = .quantity,
        .cardinality = .single,
        .inherited = false,
        .dimension = "length",
        .unit = "cm",
    });
    const body = try store.putObject(tx, 0, "body", "", 1);
    const torso = try store.putObject(tx, 0, "torso", "", 1);
    const head = try store.putObject(tx, 0, "head", "", 1);
    const animal = try store.putObject(tx, 0, "animal", "", 1);
    const head_edge = try store.link(tx, head, torso, REL_PART_OF, 1, 1);
    const torso_edge = try store.link(tx, torso, body, REL_PART_OF, 1, 1);
    const body_edge = try store.link(tx, body, animal, REL_PART_OF, 1, 1);
    const similar = try store.link(tx, head, body, REL_SIMILAR_TO, 1, 1);
    const kind = try store.link(tx, body, animal, REL_IS_A, 1, 1);
    const torso_open = try store.recordObservation(tx, .{
        .object = torso,
        .key = "mass",
        .magnitude = 4,
        .unit = "kg",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    });
    const torso_adult = try store.recordObservation(tx, .{
        .object = torso,
        .key = "mass",
        .magnitude = 9,
        .unit = "kg",
        .conditions = "adult",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    });
    const head_length = try store.recordObservation(tx, .{
        .object = head,
        .key = "length",
        .magnitude = 2,
        .unit = "cm",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    });
    const body_mass = try store.recordObservation(tx, .{
        .object = body,
        .key = "mass",
        .magnitude = 11,
        .unit = "kg",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    });
    _ = try store.commit(tx);

    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const objects = store.next_object;
    const edges = store.next_edge;
    const observed = store.next_observation;
    var body_parts = try store.decompose(view, body);
    defer body_parts.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), body_parts.parts.len);
    try std.testing.expectEqual(torso, body_parts.parts[0].object);
    try std.testing.expectEqual(torso_edge, body_parts.parts[0].edge);
    try std.testing.expect(body_parts.parts[0].edge != similar);
    try std.testing.expectEqual(@as(usize, 2), body_parts.parts[0].quantities.len);
    try std.testing.expectEqual(torso_open, body_parts.parts[0].quantities[0].observation);
    try std.testing.expectEqual(@as(f64, 4), body_parts.parts[0].quantities[0].magnitude);
    try std.testing.expectEqualStrings("mass", body_parts.parts[0].quantities[0].key);
    try std.testing.expectEqualStrings("kg", body_parts.parts[0].quantities[0].unit);
    try std.testing.expectEqualStrings("mass", body_parts.parts[0].quantities[0].dimension);
    try std.testing.expectEqualStrings("", body_parts.parts[0].quantities[0].conditions);
    try std.testing.expectEqual(torso_adult, body_parts.parts[0].quantities[1].observation);
    try std.testing.expectEqual(@as(f64, 9), body_parts.parts[0].quantities[1].magnitude);
    try std.testing.expectEqualStrings("adult", body_parts.parts[0].quantities[1].conditions);
    try std.testing.expect(body_parts.parts[0].quantities[0].observation != body_mass);
    try std.testing.expect(body_parts.parts[0].quantities[1].observation != body_mass);

    var torso_parts = try store.decompose(view, torso);
    defer torso_parts.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), torso_parts.parts.len);
    try std.testing.expectEqual(head, torso_parts.parts[0].object);
    try std.testing.expectEqual(head_edge, torso_parts.parts[0].edge);
    try std.testing.expectEqual(@as(usize, 1), torso_parts.parts[0].quantities.len);
    try std.testing.expectEqual(head_length, torso_parts.parts[0].quantities[0].observation);
    try std.testing.expectEqual(@as(f64, 2), torso_parts.parts[0].quantities[0].magnitude);
    try std.testing.expectEqualStrings("length", torso_parts.parts[0].quantities[0].key);
    try std.testing.expectEqualStrings("cm", torso_parts.parts[0].quantities[0].unit);
    try std.testing.expectEqualStrings("length", torso_parts.parts[0].quantities[0].dimension);

    var head_parts = try store.decompose(view, head);
    defer head_parts.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), head_parts.parts.len);

    var animal_parts = try store.decompose(view, animal);
    defer animal_parts.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), animal_parts.parts.len);
    try std.testing.expectEqual(body, animal_parts.parts[0].object);
    try std.testing.expectEqual(body_edge, animal_parts.parts[0].edge);
    try std.testing.expect(animal_parts.parts[0].edge != kind);
    try std.testing.expectEqual(@as(usize, 1), animal_parts.parts[0].quantities.len);
    try std.testing.expectEqual(body_mass, animal_parts.parts[0].quantities[0].observation);

    try std.testing.expectError(error.ObjectNotFound, store.decompose(view, 99));
    try std.testing.expectEqual(objects, store.next_object);
    try std.testing.expectEqual(edges, store.next_edge);
    try std.testing.expectEqual(observed, store.next_observation);

    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};
    const added = try store.begin();
    const tail = try store.putObject(added, 0, "tail", "", 1);
    const tail_edge = try store.link(added, tail, body, REL_PART_OF, 1, 1);
    const duplicate = try store.link(added, torso, body, REL_PART_OF, 1, 1);
    const torso_later = try store.recordObservation(added, .{
        .object = torso,
        .key = "mass",
        .magnitude = 7,
        .unit = "kg",
        .method = "scale",
        .provenance = provenance,
        .confidence = 0.9,
    });
    _ = try store.commit(added);
    try std.testing.expect(torso_edge < duplicate);

    var pinned_parts = try store.decompose(pinned, body);
    defer pinned_parts.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), pinned_parts.parts.len);
    try std.testing.expectEqual(torso, pinned_parts.parts[0].object);
    try std.testing.expectEqual(torso_edge, pinned_parts.parts[0].edge);
    try std.testing.expectEqual(@as(usize, 2), pinned_parts.parts[0].quantities.len);
    try std.testing.expectEqual(torso_open, pinned_parts.parts[0].quantities[0].observation);
    try std.testing.expectEqual(torso_adult, pinned_parts.parts[0].quantities[1].observation);

    var before_unlink = try store.openView();
    defer store.closeView(&before_unlink) catch {};
    var latest_parts = try store.decompose(before_unlink, body);
    defer latest_parts.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), latest_parts.parts.len);
    try std.testing.expect(latest_parts.parts[0].object < latest_parts.parts[1].object);
    try std.testing.expectEqual(torso, latest_parts.parts[0].object);
    try std.testing.expectEqual(torso_edge, latest_parts.parts[0].edge);
    try std.testing.expectEqual(@as(usize, 3), latest_parts.parts[0].quantities.len);
    try std.testing.expectEqual(torso_open, latest_parts.parts[0].quantities[0].observation);
    try std.testing.expectEqual(torso_adult, latest_parts.parts[0].quantities[1].observation);
    try std.testing.expectEqual(torso_later, latest_parts.parts[0].quantities[2].observation);
    try std.testing.expectEqual(@as(f64, 7), latest_parts.parts[0].quantities[2].magnitude);
    try std.testing.expectEqual(tail, latest_parts.parts[1].object);
    try std.testing.expectEqual(tail_edge, latest_parts.parts[1].edge);
    try std.testing.expectEqual(@as(usize, 0), latest_parts.parts[1].quantities.len);

    const drop = try store.begin();
    try store.unlink(drop, tail_edge);
    _ = try store.commit(drop);
    var still = try store.decompose(before_unlink, body);
    defer still.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), still.parts.len);
    try std.testing.expectEqual(tail, still.parts[1].object);
    try std.testing.expectEqual(tail_edge, still.parts[1].edge);
    var after_unlink = try store.openView();
    defer store.closeView(&after_unlink) catch {};
    var dropped = try store.decompose(after_unlink, body);
    defer dropped.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), dropped.parts.len);
    try std.testing.expectEqual(torso, dropped.parts[0].object);
    try std.testing.expectEqual(torso_edge, dropped.parts[0].edge);

    const fiction = try store.begin();
    const wing = try store.putObjectWithOptions(fiction, 0, "wing", "", 1, .{ .world_id = 3, .fictional = true });
    const wing_edge = try store.link(fiction, wing, body, REL_PART_OF, 1, 1);
    _ = try store.commit(fiction);
    var open_wing = try store.openView();
    defer store.closeView(&open_wing) catch {};
    var with_wing = try store.decompose(open_wing, body);
    defer with_wing.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), with_wing.parts.len);
    try std.testing.expectEqual(torso, with_wing.parts[0].object);
    try std.testing.expectEqual(wing, with_wing.parts[1].object);
    try std.testing.expectEqual(wing_edge, with_wing.parts[1].edge);
    var base_only = try store.openViewWithOptions(.{ .visible_worlds = &.{0} });
    defer store.closeView(&base_only) catch {};
    var without_wing = try store.decompose(base_only, body);
    defer without_wing.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1), without_wing.parts.len);
    try std.testing.expectEqual(torso, without_wing.parts[0].object);

    var tight = try store.openViewWithBudget(1);
    defer store.closeView(&tight) catch {};
    var once = try store.decompose(tight, body);
    defer once.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), once.parts.len);
    try std.testing.expectEqual(torso, once.parts[0].object);
    try std.testing.expectEqual(wing, once.parts[1].object);
    try std.testing.expectError(error.BudgetExhausted, store.decompose(tight, body));

    const hidden_tx = try store.begin();
    const ghost = try store.putObjectWithOptions(hidden_tx, 0, "ghost", "", 1, .{ .world_id = 4 });
    _ = try store.commit(hidden_tx);
    var see_ghost = try store.openView();
    defer store.closeView(&see_ghost) catch {};
    var ghost_parts = try store.decompose(see_ghost, ghost);
    defer ghost_parts.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), ghost_parts.parts.len);
    var hide_ghost = try store.openViewWithOptions(.{ .visible_worlds = &.{0} });
    defer store.closeView(&hide_ghost) catch {};
    try std.testing.expectError(error.WorldHidden, store.decompose(hide_ghost, ghost));
}

test "a neighbor limit keeps the newest visible edges and stops the scan" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    _ = try store.putObject(tx, 1, "part", "", 1);
    _ = try store.putObject(tx, 2, "other", "", 1);
    _ = try store.putObject(tx, 3, "whole", "", 1);
    const isa = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    const p1 = try store.link(tx, 1, 3, REL_PART_OF, 1, 1);
    const p2 = try store.link(tx, 1, 3, REL_PART_OF, 1, 1);
    const p3 = try store.link(tx, 1, 3, REL_PART_OF, 1, 1);
    const p4 = try store.link(tx, 1, 3, REL_PART_OF, 1, 1);
    const similar = try store.link(tx, 1, 2, REL_SIMILAR_TO, 1, 1);
    _ = try store.commit(tx);
    try std.testing.expect(p1 < p2 and p2 < p3 and p3 < p4 and p4 < similar);

    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};
    const added = try store.begin();
    const p5 = try store.link(added, 1, 3, REL_PART_OF, 1, 0.2);
    _ = try store.commit(added);
    try std.testing.expect(similar < p5);

    const objects = store.next_object;
    const edges = store.next_edge;
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    var all = try store.neighborsDirected(view, 1, REL_PART_OF, .outgoing);
    defer all.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 5), all.items.len);
    try std.testing.expectEqual(p1, all.items[0].id);
    try std.testing.expectEqual(p5, all.items[4].id);

    var newest = try store.neighborsLimited(view, 1, REL_PART_OF, .outgoing, 2);
    defer newest.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), newest.items.len);
    try std.testing.expectEqual(p4, newest.items[0].id);
    try std.testing.expectEqual(p5, newest.items[1].id);
    try std.testing.expect(newest.items[0].id != isa and newest.items[0].id != similar);

    var across = try store.neighborsLimited(view, 1, null, .outgoing, 2);
    defer across.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), across.items.len);
    try std.testing.expectEqual(similar, across.items[0].id);
    try std.testing.expectEqual(p5, across.items[1].id);

    var incoming = try store.neighborsLimited(view, 3, REL_PART_OF, .incoming, 2);
    defer incoming.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), incoming.items.len);
    try std.testing.expectEqual(p4, incoming.items[0].id);
    try std.testing.expectEqual(p5, incoming.items[1].id);

    var unlimited = try store.neighborsLimited(view, 1, REL_PART_OF, .outgoing, 0);
    defer unlimited.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 5), unlimited.items.len);

    var pinned_kept = try store.neighborsLimited(pinned, 1, REL_PART_OF, .outgoing, 2);
    defer pinned_kept.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), pinned_kept.items.len);
    try std.testing.expectEqual(p3, pinned_kept.items[0].id);
    try std.testing.expectEqual(p4, pinned_kept.items[1].id);

    var raised = try store.openViewWithOptions(.{ .confidence_floor = 0.5 });
    defer store.closeView(&raised) catch {};
    var visible = try store.neighborsLimited(raised, 1, REL_PART_OF, .outgoing, 2);
    defer visible.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), visible.items.len);
    try std.testing.expectEqual(p3, visible.items[0].id);
    try std.testing.expectEqual(p4, visible.items[1].id);

    var tight = try store.openViewWithOptions(.{ .edge_scan_budget = 2 });
    defer store.closeView(&tight) catch {};
    var stopped = try store.neighborsLimited(tight, 1, REL_PART_OF, .outgoing, 2);
    defer stopped.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), stopped.items.len);
    try std.testing.expectEqual(p4, stopped.items[0].id);
    try std.testing.expectEqual(p5, stopped.items[1].id);
    try std.testing.expectEqual(@as(?u64, 0), try store.remainingEdgeScans(tight));
    var over = try store.openViewWithOptions(.{ .edge_scan_budget = 2 });
    defer store.closeView(&over) catch {};
    try std.testing.expectError(error.BudgetExhausted, store.neighborsLimited(over, 1, REL_PART_OF, .outgoing, 0));

    var hidden_budget = try store.openViewWithOptions(.{ .confidence_floor = 0.5, .edge_scan_budget = 2 });
    defer store.closeView(&hidden_budget) catch {};
    try std.testing.expectError(error.BudgetExhausted, store.neighborsLimited(hidden_budget, 1, REL_PART_OF, .outgoing, 2));
    var hidden_ok = try store.openViewWithOptions(.{ .confidence_floor = 0.5, .edge_scan_budget = 3 });
    defer store.closeView(&hidden_ok) catch {};
    var hidden_kept = try store.neighborsLimited(hidden_ok, 1, REL_PART_OF, .outgoing, 2);
    defer hidden_kept.deinit(std.testing.allocator);
    try std.testing.expectEqual(p3, hidden_kept.items[0].id);
    try std.testing.expectEqual(p4, hidden_kept.items[1].id);
    try std.testing.expectEqual(@as(?u64, 0), try store.remainingEdgeScans(hidden_ok));
    try std.testing.expectEqual(objects, store.next_object);
    try std.testing.expectEqual(edges, store.next_edge);

    var before_unlink = try store.openView();
    defer store.closeView(&before_unlink) catch {};
    const drop = try store.begin();
    try store.unlink(drop, p5);
    _ = try store.commit(drop);
    var still = try store.neighborsLimited(before_unlink, 1, REL_PART_OF, .outgoing, 2);
    defer still.deinit(std.testing.allocator);
    try std.testing.expectEqual(p4, still.items[0].id);
    try std.testing.expectEqual(p5, still.items[1].id);
    var after = try store.openView();
    defer store.closeView(&after) catch {};
    var dropped = try store.neighborsLimited(after, 1, REL_PART_OF, .outgoing, 2);
    defer dropped.deinit(std.testing.allocator);
    try std.testing.expectEqual(p3, dropped.items[0].id);
    try std.testing.expectEqual(p4, dropped.items[1].id);

    var once = try store.openViewWithBudget(1);
    defer store.closeView(&once) catch {};
    var first = try store.neighborsLimited(once, 1, REL_PART_OF, .outgoing, 2);
    defer first.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 2), first.items.len);
    try std.testing.expectError(error.BudgetExhausted, store.neighborsLimited(once, 1, REL_PART_OF, .outgoing, 2));

    const edges_after_unlink = store.next_edge;
    var missing = try store.neighborsLimited(view, 99, REL_PART_OF, .outgoing, 2);
    defer missing.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), missing.items.len);
    try std.testing.expectEqual(objects, store.next_object);
    try std.testing.expectEqual(edges_after_unlink, store.next_edge);
}

test "a path between two objects follows the traced outward walk and stops at the caller length" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    for (1..9) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.putObjectWithOptions(tx, 9, "fiction", "", 1, .{ .world_id = 4, .fictional = true });
    _ = try store.putObjectWithOptions(tx, 10, "old", "", 1, .{ .status = .deprecated });
    const part = try store.link(tx, 1, 7, REL_PART_OF, 1, 1);
    const e12 = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    const e13 = try store.link(tx, 1, 3, REL_IS_A, 1, 1);
    const e14 = try store.link(tx, 1, 4, REL_IS_A, 1, 1);
    const e25 = try store.link(tx, 2, 5, REL_IS_A, 1, 1);
    const e36 = try store.link(tx, 3, 6, REL_IS_A, 1, 1);
    const e65 = try store.link(tx, 6, 5, REL_IS_A, 1, 1);
    const e19 = try store.link(tx, 1, 9, REL_IS_A, 1, 1);
    _ = try store.commit(tx);
    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};
    const added = try store.begin();
    const e18 = try store.link(added, 1, 8, REL_IS_A, 1, 0.2);
    _ = try store.commit(added);

    var view = try store.openView();
    defer store.closeView(&view) catch {};
    var reached = try store.pathBetween(view, 1, 5, &.{REL_IS_A}, 3, 2);
    defer reached.deinit(std.testing.allocator);
    try std.testing.expect(reached.found);
    try std.testing.expectEqual(.ok, reached.status);
    try std.testing.expectEqual(@as(u32, 2), reached.length);
    try std.testing.expectEqualSlices(ObjectId, &.{ 1, 2, 5 }, reached.nodes);
    try std.testing.expectEqualSlices(EdgeId, &.{ e12, e25 }, reached.edges);

    var other = try store.pathBetween(view, 1, 6, &.{REL_IS_A}, 3, 2);
    defer other.deinit(std.testing.allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{ 1, 3, 6 }, other.nodes);
    try std.testing.expectEqualSlices(EdgeId, &.{ e13, e36 }, other.edges);

    var held = try store.pathBetween(view, 1, 4, &.{REL_IS_A}, 3, 2);
    defer held.deinit(std.testing.allocator);
    try std.testing.expect(!held.found);
    try std.testing.expectEqual(.ok, held.status);
    try std.testing.expectEqual(@as(usize, 0), held.nodes.len);
    var wide = try store.pathBetween(view, 1, 4, &.{REL_IS_A}, 1, 3);
    defer wide.deinit(std.testing.allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{ 1, 4 }, wide.nodes);
    try std.testing.expectEqualSlices(EdgeId, &.{e14}, wide.edges);

    var short = try store.pathBetween(view, 1, 5, &.{REL_IS_A}, 1, 2);
    defer short.deinit(std.testing.allocator);
    try std.testing.expect(!short.found);
    var zero = try store.pathBetween(view, 1, 2, &.{REL_IS_A}, 0, 2);
    defer zero.deinit(std.testing.allocator);
    try std.testing.expect(!zero.found);
    var same = try store.pathBetween(view, 1, 1, &.{REL_IS_A}, 0, 0);
    defer same.deinit(std.testing.allocator);
    try std.testing.expect(same.found);
    try std.testing.expectEqual(@as(u32, 0), same.length);
    try std.testing.expectEqualSlices(ObjectId, &.{1}, same.nodes);
    try std.testing.expectEqual(@as(usize, 0), same.edges.len);

    var wrong = try store.pathBetween(view, 1, 7, &.{REL_IS_A}, 1, 2);
    defer wrong.deinit(std.testing.allocator);
    try std.testing.expect(!wrong.found);
    var composition = try store.pathBetween(view, 1, 7, &.{REL_PART_OF}, 1, 1);
    defer composition.deinit(std.testing.allocator);
    try std.testing.expectEqualSlices(EdgeId, &.{part}, composition.edges);

    var later = try store.pathBetween(view, 1, 8, &.{REL_IS_A}, 1, 8);
    defer later.deinit(std.testing.allocator);
    try std.testing.expectEqualSlices(EdgeId, &.{e18}, later.edges);
    var earlier = try store.pathBetween(pinned, 1, 8, &.{REL_IS_A}, 1, 8);
    defer earlier.deinit(std.testing.allocator);
    try std.testing.expect(!earlier.found);
    var raised = try store.openViewWithOptions(.{ .confidence_floor = 0.5 });
    defer store.closeView(&raised) catch {};
    var hidden_edge = try store.pathBetween(raised, 1, 8, &.{REL_IS_A}, 1, 8);
    defer hidden_edge.deinit(std.testing.allocator);
    try std.testing.expect(!hidden_edge.found);

    var fiction = try store.pathBetween(view, 1, 9, &.{REL_IS_A}, 1, 8);
    defer fiction.deinit(std.testing.allocator);
    try std.testing.expectEqualSlices(EdgeId, &.{e19}, fiction.edges);
    var base_only = try store.openViewWithOptions(.{ .visible_worlds = &.{0} });
    defer store.closeView(&base_only) catch {};
    try std.testing.expectError(error.WorldHidden, store.pathBetween(base_only, 1, 9, &.{REL_IS_A}, 1, 8));
    try std.testing.expectError(error.DeprecatedHidden, store.pathBetween(view, 1, 10, &.{REL_IS_A}, 1, 1));
    try std.testing.expectError(error.ObjectNotFound, store.pathBetween(view, 1, 99, &.{REL_IS_A}, 1, 1));
    try std.testing.expectError(error.ObjectNotFound, store.pathBetween(view, 99, 1, &.{REL_IS_A}, 1, 1));

    var once = try store.openViewWithBudget(1);
    defer store.closeView(&once) catch {};
    var direct = try store.pathBetween(once, 1, 2, &.{REL_IS_A}, 1, 2);
    defer direct.deinit(std.testing.allocator);
    try std.testing.expect(direct.found);
    try std.testing.expectEqual(.ok, direct.status);
    try std.testing.expectEqualSlices(ObjectId, &.{ 1, 2 }, direct.nodes);
    try std.testing.expectEqual(@as(u32, 0), try store.remainingBudget(once));
    var stopped = try store.pathBetween(once, 1, 5, &.{REL_IS_A}, 3, 2);
    defer stopped.deinit(std.testing.allocator);
    try std.testing.expect(!stopped.found);
    try std.testing.expectEqual(.budget_exhausted, stopped.status);
    try std.testing.expectEqual(@as(?BudgetKind, .operations), stopped.budget_exhaustion);
    var identity = try store.pathBetween(once, 1, 1, &.{REL_IS_A}, 3, 2);
    defer identity.deinit(std.testing.allocator);
    try std.testing.expect(identity.found);
    try std.testing.expectEqual(.ok, identity.status);

    var before_unlink = try store.openView();
    defer store.closeView(&before_unlink) catch {};
    const drop = try store.begin();
    try store.unlink(drop, e12);
    _ = try store.commit(drop);
    var still = try store.pathBetween(before_unlink, 1, 5, &.{REL_IS_A}, 3, 2);
    defer still.deinit(std.testing.allocator);
    try std.testing.expectEqualSlices(EdgeId, &.{ e12, e25 }, still.edges);
    var after = try store.openView();
    defer store.closeView(&after) catch {};
    var around = try store.pathBetween(after, 1, 5, &.{REL_IS_A}, 3, 2);
    defer around.deinit(std.testing.allocator);
    try std.testing.expectEqualSlices(ObjectId, &.{ 1, 3, 6, 5 }, around.nodes);
    try std.testing.expectEqualSlices(EdgeId, &.{ e13, e36, e65 }, around.edges);

    const objects = store.next_object;
    const edges = store.next_edge;
    var quiet = try store.pathBetween(view, 1, 5, &.{REL_IS_A}, 3, 2);
    defer quiet.deinit(std.testing.allocator);
    try std.testing.expect(quiet.found);
    try std.testing.expectEqual(objects, store.next_object);
    try std.testing.expectEqual(edges, store.next_edge);
}

test "a subgraph is the bounded region around the caller seeds" {
    var store = try KernelStore.init(std.testing.allocator);
    defer store.deinit();
    const tx = try store.begin();
    for (1..7) |id| _ = try store.putObject(tx, @intCast(id), "node", "", 1);
    _ = try store.putObjectWithOptions(tx, 7, "fiction", "", 1, .{ .world_id = 4, .fictional = true });
    _ = try store.putObjectWithOptions(tx, 8, "old", "", 1, .{ .status = .deprecated });
    _ = try store.putObject(tx, 9, "later", "", 1);
    const e12 = try store.link(tx, 1, 2, REL_IS_A, 1, 1);
    const e13 = try store.link(tx, 1, 3, REL_IS_A, 1, 1);
    const e14 = try store.link(tx, 1, 4, REL_IS_A, 1, 1);
    _ = try store.link(tx, 2, 5, REL_IS_A, 1, 1);
    const e65 = try store.link(tx, 6, 5, REL_IS_A, 1, 1);
    _ = try store.link(tx, 1, 6, REL_PART_OF, 1, 1);
    const e17 = try store.link(tx, 1, 7, REL_IS_A, 1, 1);
    _ = try store.commit(tx);
    var pinned = try store.openView();
    defer store.closeView(&pinned) catch {};
    const added = try store.begin();
    const e19 = try store.link(added, 1, 9, REL_IS_A, 1, 0.2);
    _ = try store.commit(added);

    var view = try store.openView();
    defer store.closeView(&view) catch {};
    var region = try store.extractSubgraph(view, &.{ 1, 6 }, &.{REL_IS_A}, 1, 2);
    defer region.deinit(std.testing.allocator);
    try std.testing.expectEqual(.ok, region.status);
    try std.testing.expectEqual(@as(usize, 5), region.nodes.len);
    try std.testing.expectEqual(SubgraphNode{ .id = 1, .distance = 0, .seed_index = 0, .edge_id = null }, region.nodes[0]);
    try std.testing.expectEqual(SubgraphNode{ .id = 2, .distance = 1, .seed_index = 0, .edge_id = e12 }, region.nodes[1]);
    try std.testing.expectEqual(SubgraphNode{ .id = 3, .distance = 1, .seed_index = 0, .edge_id = e13 }, region.nodes[2]);
    try std.testing.expectEqual(SubgraphNode{ .id = 6, .distance = 0, .seed_index = 1, .edge_id = null }, region.nodes[3]);
    try std.testing.expectEqual(SubgraphNode{ .id = 5, .distance = 1, .seed_index = 1, .edge_id = e65 }, region.nodes[4]);

    var one = try store.extractSubgraph(view, &.{1}, &.{REL_IS_A}, 1, 2);
    defer one.deinit(std.testing.allocator);
    var walked = try store.traverse(view, 1, &.{REL_IS_A}, 1, 2);
    defer walked.deinit(std.testing.allocator);
    try std.testing.expectEqual(walked.nodes.items.len, one.nodes.len);
    for (one.nodes, walked.nodes.items) |node, step| {
        try std.testing.expectEqual(step.id, node.id);
        try std.testing.expectEqual(step.distance, node.distance);
        try std.testing.expectEqual(step.edge_id, node.edge_id);
        try std.testing.expectEqual(@as(usize, 0), node.seed_index);
    }
    var repeated = try store.extractSubgraph(view, &.{ 1, 1 }, &.{REL_IS_A}, 1, 2);
    defer repeated.deinit(std.testing.allocator);
    try std.testing.expectEqual(one.nodes.len, repeated.nodes.len);

    var empty = try store.extractSubgraph(view, &.{}, &.{REL_IS_A}, 1, 2);
    defer empty.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 0), empty.nodes.len);
    try std.testing.expectEqual(.ok, empty.status);

    var wide = try store.extractSubgraph(view, &.{1}, &.{REL_IS_A}, 1, 8);
    defer wide.deinit(std.testing.allocator);
    var saw_later = false;
    var saw_fiction = false;
    for (wide.nodes) |node| {
        if (node.id == 9 and node.edge_id == e19) saw_later = true;
        if (node.id == 7 and node.edge_id == e17) saw_fiction = true;
        try std.testing.expect(node.id != 6);
    }
    try std.testing.expect(saw_later);
    try std.testing.expect(saw_fiction);
    var earlier = try store.extractSubgraph(pinned, &.{1}, &.{REL_IS_A}, 1, 8);
    defer earlier.deinit(std.testing.allocator);
    for (earlier.nodes) |node| try std.testing.expect(node.id != 9);
    var raised = try store.openViewWithOptions(.{ .confidence_floor = 0.5 });
    defer store.closeView(&raised) catch {};
    var hidden_edge = try store.extractSubgraph(raised, &.{1}, &.{REL_IS_A}, 1, 8);
    defer hidden_edge.deinit(std.testing.allocator);
    for (hidden_edge.nodes) |node| try std.testing.expect(node.id != 9);
    var base_only = try store.openViewWithOptions(.{ .visible_worlds = &.{0} });
    defer store.closeView(&base_only) catch {};
    var visible_base = try store.extractSubgraph(base_only, &.{1}, &.{REL_IS_A}, 1, 8);
    defer visible_base.deinit(std.testing.allocator);
    for (visible_base.nodes) |node| try std.testing.expect(node.id != 7);

    try std.testing.expectError(error.ObjectNotFound, store.extractSubgraph(view, &.{ 1, 99 }, &.{REL_IS_A}, 1, 2));
    try std.testing.expectError(error.DeprecatedHidden, store.extractSubgraph(view, &.{8}, &.{REL_IS_A}, 1, 1));
    try std.testing.expectError(error.WorldHidden, store.extractSubgraph(base_only, &.{7}, &.{REL_IS_A}, 1, 1));

    var once = try store.openViewWithBudget(1);
    defer store.closeView(&once) catch {};
    var partial = try store.extractSubgraph(once, &.{ 1, 6 }, &.{REL_IS_A}, 1, 2);
    defer partial.deinit(std.testing.allocator);
    try std.testing.expectEqual(.budget_exhausted, partial.status);
    try std.testing.expectEqual(@as(?BudgetKind, .operations), partial.budget_exhaustion);
    try std.testing.expectEqual(@as(usize, 4), partial.nodes.len);
    try std.testing.expectEqual(@as(ObjectId, 1), partial.nodes[0].id);
    try std.testing.expectEqual(@as(ObjectId, 6), partial.nodes[3].id);
    try std.testing.expectEqual(@as(u32, 0), partial.nodes[3].distance);
    try std.testing.expect(partial.nodes[3].edge_id == null);

    var before_unlink = try store.openView();
    defer store.closeView(&before_unlink) catch {};
    const drop = try store.begin();
    try store.unlink(drop, e12);
    _ = try store.commit(drop);
    var still = try store.extractSubgraph(before_unlink, &.{1}, &.{REL_IS_A}, 1, 2);
    defer still.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(ObjectId, 2), still.nodes[1].id);
    var after = try store.openView();
    defer store.closeView(&after) catch {};
    var dropped = try store.extractSubgraph(after, &.{1}, &.{REL_IS_A}, 1, 2);
    defer dropped.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(ObjectId, 3), dropped.nodes[1].id);
    try std.testing.expectEqual(e13, dropped.nodes[1].edge_id);
    try std.testing.expectEqual(@as(ObjectId, 4), dropped.nodes[2].id);
    try std.testing.expectEqual(e14, dropped.nodes[2].edge_id);

    const kept_objects = store.next_object;
    const kept_edges = store.next_edge;
    var quiet = try store.extractSubgraph(view, &.{ 1, 6 }, &.{REL_IS_A}, 1, 2);
    defer quiet.deinit(std.testing.allocator);
    try std.testing.expectEqual(.ok, quiet.status);
    try std.testing.expectEqual(kept_objects, store.next_object);
    try std.testing.expectEqual(kept_edges, store.next_edge);
}
