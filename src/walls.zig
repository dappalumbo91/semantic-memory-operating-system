//! Recorded constraint walls, overlay references, and the checks Section 11.28
//! specifies without a numeric cutoff (Sections 11.21, 11.22, and 11.24).
//!
//! A violation score is the sum of the confidences of the facts a candidate
//! contradicts. Hard and soft are grades the caller records. The kernel does not
//! choose a confidence cutoff. A goal's tolerance has no default. The blend
//! coherence check is pass or fail and names the unmet items. A graded coherence
//! score, a slot-sampling weight, a proportion fall shape, and a precedent
//! similarity limit are not specified, so none is computed.
//!
//! A candidate is kept when no hard wall applies, its violation score is at or
//! below the recorded tolerance, and its feasibility score is at or above the
//! minimum recorded with the goal. Those settings have no defaults. Precedent
//! count is a separate soft weight and is not an input. Level 0 has no score,
//! so the minimum is not applied there.
const std = @import("std");
const conclusions = @import("conclusions.zig");

pub const Dependency = conclusions.Dependency;

pub const WallGrade = enum { hard, soft };

pub const ChallengeId = u64;
pub const WorldRuleId = u64;

pub const ChallengeOutcome = enum { open, fell, softened };

/// One fact a candidate contradicts. The confidence and the grade are recorded by
/// the caller. The kernel sums the confidences and does not decide which grade a
/// confidence deserves.
pub const ContradictedFact = struct {
    dependency: Dependency,
    confidence: f32,
    grade: WallGrade,
};

pub const WallChallenge = struct {
    id: ChallengeId,
    version: u32,
    /// The hypothesis the challenge flags.
    candidate: u64,
    /// The fact the challenge says is the wall.
    wall: Dependency,
    contradicted: []const ContradictedFact,
    outcome: ChallengeOutcome = .open,
    /// Evidence the resolution rests on. Empty while the challenge is open.
    evidence: []const u64 = &.{},
    /// Set only when the wall falls from hard to soft. The sum of the contradicted
    /// confidences. No other formula is stored.
    violation_score: ?f32 = null,
    creation_epoch: u64 = 0,
};

pub const PropertyPair = struct {
    key: []const u8,
    value: []const u8,
};

pub const ChallengeInput = struct {
    candidate: u64,
    wall: Dependency,
    contradicted: []const ContradictedFact,
};

pub const SoftenedResolution = struct {
    /// One grade per contradicted fact, in the same order. A grade may change only
    /// from hard to soft, and the wall itself must be one of those changes.
    grades: []const WallGrade,
    evidence: []const u64,
};

pub const WallResolution = union(enum) {
    fell: []const u64,
    softened: SoftenedResolution,
};

/// A rule of one overlay world, or a recorded waiver of a named check. The grade is
/// the caller's. A waiver names the check and stores the reason. It does not invent
/// a score.
pub const WorldRule = struct {
    id: WorldRuleId,
    world_id: u32,
    fact: ?Dependency = null,
    grade: ?WallGrade = null,
    waived_check: ?[]const u8 = null,
    waiver_reason: ?[]const u8 = null,
    creation_epoch: u64 = 0,
};

pub const proportion_check_name = "proportion";

pub const SlotFill = struct {
    name: []const u8,
    required: bool,
    filled: bool,
    /// True when the slot has no attachment, or the attachment is satisfied with a
    /// compatible attachment type.
    attachment_satisfied: bool,
    function_tags: []const []const u8 = &.{},
};

pub const BlendLink = struct {
    name: []const u8,
    kind: enum { requires, excludes },
    /// A requires link that the candidate does not meet, or an excludes link that is
    /// active. The caller records which. The kernel does not mine a support threshold.
    blocking: bool,
};

pub const CoherenceReport = struct {
    passed: bool,
    unmet: std.ArrayListUnmanaged([]const u8) = .empty,

    pub fn deinit(self: *CoherenceReport, allocator: std.mem.Allocator) void {
        self.unmet.deinit(allocator);
    }
};

pub const ProportionReport = struct {
    waived: bool = false,
    /// True when the recorded minimum size or the recorded margin is missing, or the
    /// reference group is smaller than the recorded minimum. A missing setting is not
    /// replaced with a default.
    unchecked: bool = false,
    ratio: f64,
    reference_count: u32 = 0,
    minimum: ?f64 = null,
    maximum: ?f64 = null,
    /// The share of reference values at or below the ratio. This is not a 0–100 score
    /// and it is separate from the fall score.
    percentile: ?f64 = null,
    /// Whether the ratio lies inside the observed minimum and maximum widened by the
    /// recorded absolute margin. Null when that margin is not recorded. The boundary
    /// counts as inside.
    inside_widened_range: ?bool = null,
    /// Author hypothesis for the fall shape the specification leaves as a setting:
    /// 1 on the observed range, a straight line to 0 at each widened foot, and 0
    /// outside. Null when the check is waived, a margin or minimum size is missing,
    /// or the reference is shorter than that size.
    score: ?f64 = null,
};

pub const FeasibilityReport = struct {
    requested: u8,
    /// The deepest level whose specified checks all passed. Level 2 is not claimed:
    /// balance needs positions, and that check is not specified.
    level_checked: u8,
    /// Zero at level 0, where there is nothing to check. Null when the requested
    /// level's items were not enumerated.
    unchecked: ?u32,
    /// The minimum score among the checks at or below the claimed level. Null when
    /// no level with a score was claimed.
    score: ?f64 = null,
    passed: bool,
    /// A specified check failed. A hole, a waiver, or a missing check does not set
    /// this. Level 1 looks only at proportion checks. A mechanical failure sets it
    /// when the requested level is 2 or higher.
    checks_failed: bool = false,
};

pub const MechanicalScale = struct {
    length: f64,
    cross_section: f64,
    mass: f64,
};

/// Proportion checks for level 1, and the level-2 ratios the specification names.
/// A missing ratio was not stored and is unchecked, not guessed. Balance is the
/// static support test. Movement is the extrapolated center of mass. Both stay
/// unchecked until positions are supplied. Level 3 is not claimed here.
pub const FeasibilityChecks = struct {
    proportions: []const ProportionReport = &.{},
    limb_load: ?ProportionReport = null,
    head_mass_share: ?ProportionReport = null,
    balance: ?BalanceReport = null,
    movement: ?BalanceReport = null,
};

fn hasText(value: []const u8) bool {
    return std.mem.trim(u8, value, " \t\r\n").len != 0;
}

fn finiteUnit(value: f32) bool {
    return std.math.isFinite(value) and value >= 0 and value <= 1;
}

fn dependencyShape(dependency: Dependency) !void {
    if (dependency.id == 0) return error.InvalidDependency;
    if (dependency.kind == .property or dependency.kind == .key_slot) {
        const key = dependency.key orelse return error.InvalidDependency;
        if (!hasText(key)) return error.InvalidDependency;
    } else if (dependency.key != null) {
        return error.InvalidDependency;
    }
}

/// The sum of the confidences of the contradicted facts. Hard facts are included.
/// A hard grade rejects a candidate separately. It does not change the sum.
pub fn violationScore(facts: []const ContradictedFact) error{InvalidConfidence}!f32 {
    var sum: f32 = 0;
    for (facts) |fact| {
        if (!finiteUnit(fact.confidence)) return error.InvalidConfidence;
        sum += fact.confidence;
    }
    if (!std.math.isFinite(sum)) return error.InvalidConfidence;
    return sum;
}

pub fn anyHard(facts: []const ContradictedFact) bool {
    for (facts) |fact| if (fact.grade == .hard) return true;
    return false;
}

pub fn validateFacts(wall: Dependency, facts: []const ContradictedFact) !void {
    if (facts.len == 0) return error.InvalidChallenge;
    try dependencyShape(wall);
    var found_wall = false;
    for (facts, 0..) |fact, index| {
        if (!finiteUnit(fact.confidence)) return error.InvalidConfidence;
        try dependencyShape(fact.dependency);
        if (fact.dependency.eql(wall)) found_wall = true;
        for (facts[0..index]) |earlier| {
            if (earlier.dependency.eql(fact.dependency)) return error.InvalidChallenge;
        }
    }
    if (!found_wall) return error.InvalidChallenge;
}

/// Grades may stay, or move from hard to soft. The wall itself must move from hard
/// to soft. No grade may move from soft to hard.
pub fn requireSoftened(before: []const ContradictedFact, wall: Dependency, grades: []const WallGrade) !void {
    if (before.len != grades.len or before.len == 0) return error.InvalidChallenge;
    var wall_softened = false;
    for (before, grades) |fact, grade| {
        if (fact.grade == grade) continue;
        if (fact.grade != .hard or grade != .soft) return error.InvalidChallenge;
        if (fact.dependency.eql(wall)) wall_softened = true;
    }
    if (!wall_softened) return error.InvalidChallenge;
}

pub fn validateWorldRuleShape(rule: WorldRule) !void {
    if (rule.id == 0 or rule.id == std.math.maxInt(u64) or rule.world_id == 0 or rule.creation_epoch != 0)
        return error.InvalidWorldRule;
    if (rule.waived_check) |name| {
        const reason = rule.waiver_reason orelse return error.InvalidWorldRule;
        if (rule.fact != null or rule.grade != null or !hasText(name) or !hasText(reason))
            return error.InvalidWorldRule;
        return;
    }
    if (rule.fact == null or rule.grade == null or rule.waiver_reason != null) return error.InvalidWorldRule;
    try dependencyShape(rule.fact.?);
}

fn appendUnmet(report: *CoherenceReport, allocator: std.mem.Allocator, name: []const u8) !void {
    for (report.unmet.items) |existing| if (std.mem.eql(u8, existing, name)) return;
    try report.unmet.append(allocator, name);
}

/// Pass or fail. Required slots are filled, attachments are satisfied, no requires
/// link is unmet, no excludes link is active, and at least one function tag of the
/// intended role is present. The unmet names are the caller's slot, link, and role
/// names. A graded score is not computed.
pub fn checkCoherence(
    allocator: std.mem.Allocator,
    slots: []const SlotFill,
    links: []const BlendLink,
    role_name: []const u8,
    role_tags: []const []const u8,
) !CoherenceReport {
    if (!hasText(role_name)) return error.InvalidCoherence;
    var report: CoherenceReport = .{ .passed = true };
    errdefer report.deinit(allocator);
    for (slots) |slot| {
        if (!hasText(slot.name)) return error.InvalidCoherence;
        if (slot.required and !slot.filled) {
            try appendUnmet(&report, allocator, slot.name);
            report.passed = false;
        }
        if (!slot.attachment_satisfied) {
            try appendUnmet(&report, allocator, slot.name);
            report.passed = false;
        }
    }
    for (links) |link| {
        if (!hasText(link.name)) return error.InvalidCoherence;
        if (link.blocking) {
            try appendUnmet(&report, allocator, link.name);
            report.passed = false;
        }
    }
    var role_present = false;
    for (slots) |slot| {
        for (slot.function_tags) |tag| {
            for (role_tags) |role| {
                if (std.mem.eql(u8, tag, role)) role_present = true;
            }
        }
    }
    if (!role_present) {
        try appendUnmet(&report, allocator, role_name);
        report.passed = false;
    }
    return report;
}

/// Linear membership of `ratio` on the observed range, widened by `margin`.
/// The score is 1 on [minimum, maximum] and 0 at and beyond the feet. A margin
/// of zero is rectangular: 1 inside the observed range, including its ends, and
/// 0 outside.
fn linearFall(ratio: f64, minimum: f64, maximum: f64, margin: f64) f64 {
    if (ratio >= minimum and ratio <= maximum) return 1;
    if (margin == 0) return 0;
    if (ratio < minimum) {
        const foot = minimum - margin;
        if (ratio <= foot) return 0;
        return (ratio - foot) / margin;
    }
    const foot = maximum + margin;
    if (ratio >= foot) return 0;
    return (foot - ratio) / margin;
}

/// Reports the percentile and, when a margin and a sufficient reference are
/// recorded, whether the ratio sits inside the widened range. The fall score is
/// the straight line between the observed extremes and those feet. A waived
/// check, a missing setting, or a short reference leaves the score null.
pub fn proportionReport(
    ratio: f64,
    reference: []const f64,
    margin: ?f32,
    minimum_reference_size: ?u32,
) error{ InvalidMagnitude, InvalidGoal }!ProportionReport {
    if (!std.math.isFinite(ratio)) return error.InvalidMagnitude;
    var report: ProportionReport = .{ .ratio = ratio, .reference_count = @intCast(reference.len) };
    if (reference.len > 0) {
        var minimum = reference[0];
        var maximum = reference[0];
        for (reference) |value| {
            if (!std.math.isFinite(value)) return error.InvalidMagnitude;
            if (value < minimum) minimum = value;
            if (value > maximum) maximum = value;
        }
        report.minimum = minimum;
        report.maximum = maximum;
    }
    const minimum_size = minimum_reference_size orelse {
        report.unchecked = true;
        return report;
    };
    if (reference.len < minimum_size) {
        report.unchecked = true;
        return report;
    }
    if (reference.len == 0) {
        report.unchecked = true;
        return report;
    }
    var at_or_below: u32 = 0;
    for (reference) |value| {
        if (value <= ratio) at_or_below += 1;
    }
    report.percentile = @as(f64, @floatFromInt(at_or_below)) / @as(f64, @floatFromInt(reference.len));
    const recorded_margin = margin orelse {
        report.unchecked = true;
        return report;
    };
    if (!std.math.isFinite(recorded_margin) or recorded_margin < 0) return error.InvalidGoal;
    const widening: f64 = recorded_margin;
    const low = report.minimum.? - widening;
    const high = report.maximum.? + widening;
    if (!std.math.isFinite(low) or !std.math.isFinite(high)) return error.InvalidMagnitude;
    report.inside_widened_range = ratio >= low and ratio <= high;
    report.score = linearFall(ratio, report.minimum.?, report.maximum.?, widening);
    return report;
}

fn finiteNonNegative(value: f64) bool {
    return std.math.isFinite(value) and value >= 0;
}

/// Geometric similarity as stated for level 2: length scales by `scale`,
/// cross-section by its square, and mass by its cube. The common frame is the
/// caller's scale. A non-positive scale is rejected.
pub fn scaleGeometric(
    length: f64,
    cross_section: f64,
    mass: f64,
    scale: f64,
) error{InvalidMagnitude}!MechanicalScale {
    if (!finiteNonNegative(length) or !finiteNonNegative(cross_section) or
        !finiteNonNegative(mass) or !std.math.isFinite(scale) or scale <= 0)
        return error.InvalidMagnitude;
    const area_factor = scale * scale;
    const scaled = MechanicalScale{
        .length = length * scale,
        .cross_section = cross_section * area_factor,
        .mass = mass * area_factor * scale,
    };
    if (!std.math.isFinite(scaled.length) or !std.math.isFinite(scaled.cross_section) or
        !std.math.isFinite(scaled.mass))
        return error.InvalidMagnitude;
    return scaled;
}

/// Supported mass divided by the limb cross-section. A zero section has no load.
pub fn limbLoad(supported_mass: f64, limb_cross_section: f64) error{InvalidMagnitude}!f64 {
    if (!finiteNonNegative(supported_mass) or !std.math.isFinite(limb_cross_section) or limb_cross_section <= 0)
        return error.InvalidMagnitude;
    const load = supported_mass / limb_cross_section;
    if (!std.math.isFinite(load)) return error.InvalidMagnitude;
    return load;
}

/// Head mass divided by body mass.
pub fn headMassShare(head_mass: f64, body_mass: f64) error{InvalidMagnitude}!f64 {
    if (!finiteNonNegative(head_mass) or !std.math.isFinite(body_mass) or body_mass <= 0)
        return error.InvalidMagnitude;
    const share = head_mass / body_mass;
    if (!std.math.isFinite(share)) return error.InvalidMagnitude;
    return share;
}

pub const PlanPoint = struct {
    x: f64,
    y: f64,
};

/// Whether the vertical through the center of mass meets the support polygon.
/// Alexander, Integrative and Comparative Biology 42 (2002): a standing body is
/// statically stable when that line passes through the polygon of its supports.
/// The boundary counts as inside. Fewer than three points, or a polygon with no
/// area, has no support to test, so the check is unchecked. This is the published
/// static criterion. It is not a fitted number. Movement is a separate check and
/// is not specified here.
pub const BalanceReport = struct {
    inside_support: ?bool = null,
    unchecked: bool,
};

fn planFinite(point: PlanPoint) bool {
    return std.math.isFinite(point.x) and std.math.isFinite(point.y);
}

fn onPlanSegment(a: PlanPoint, b: PlanPoint, point: PlanPoint) bool {
    const cross = (b.x - a.x) * (point.y - a.y) - (b.y - a.y) * (point.x - a.x);
    if (cross != 0) return false;
    const along = (point.x - a.x) * (b.x - a.x) + (point.y - a.y) * (b.y - a.y);
    if (along < 0) return false;
    const length_squared = (b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y);
    return along <= length_squared;
}

fn supportArea(support: []const PlanPoint) f64 {
    var sum: f64 = 0;
    for (support, 0..) |point, index| {
        const next = support[(index + 1) % support.len];
        sum += point.x * next.y - next.x * point.y;
    }
    return sum;
}

fn rayCrosses(a: PlanPoint, b: PlanPoint, point: PlanPoint) bool {
    if ((a.y > point.y) == (b.y > point.y)) return false;
    const crossing = a.x + (point.y - a.y) * (b.x - a.x) / (b.y - a.y);
    return point.x < crossing;
}

pub fn balanceCheck(center_x: f64, center_y: f64, support: []const PlanPoint) error{InvalidMagnitude}!BalanceReport {
    if (!std.math.isFinite(center_x) or !std.math.isFinite(center_y)) return error.InvalidMagnitude;
    for (support) |point| if (!planFinite(point)) return error.InvalidMagnitude;
    if (support.len < 3 or supportArea(support) == 0) return .{ .inside_support = null, .unchecked = true };
    const center = PlanPoint{ .x = center_x, .y = center_y };
    for (support, 0..) |point, index| {
        if (onPlanSegment(point, support[(index + 1) % support.len], center)) {
            return .{ .inside_support = true, .unchecked = false };
        }
    }
    var crossings: u32 = 0;
    for (support, 0..) |point, index| {
        if (rayCrosses(point, support[(index + 1) % support.len], center)) crossings += 1;
    }
    return .{ .inside_support = crossings % 2 == 1, .unchecked = false };
}

/// Dynamic balance. Hof, Gazendam, and Sinke, Journal of Biomechanics 38 (2005):
/// the extrapolated center of mass is the ground projection plus velocity divided
/// by the pendulum eigenfrequency, and it is stable when that point meets the
/// base of support. The eigenfrequency is sqrt(g / leg length). The caller
/// supplies it, so this check does not choose a value for gravity or a unit.
/// The boundary counts as inside. A missing or degenerate polygon stays unchecked.
pub fn movementCheck(
    center_x: f64,
    center_y: f64,
    velocity_x: f64,
    velocity_y: f64,
    omega: f64,
    support: []const PlanPoint,
) error{InvalidMagnitude}!BalanceReport {
    if (!std.math.isFinite(velocity_x) or !std.math.isFinite(velocity_y) or
        !std.math.isFinite(omega) or omega <= 0) return error.InvalidMagnitude;
    return balanceCheck(
        center_x + velocity_x / omega,
        center_y + velocity_y / omega,
        support,
    );
}

/// The mass-rate relation fitted to one reference group. Glazier, Proceedings
/// of the Royal Society B 289 (2022): the exponent is the slope of a log-linear
/// plot, and the exponents compiled there are ordinary least-squares slopes.
/// The slope is computed from the supplied pairs. It is not a fixed 3/4 or 2/3.
/// Fewer than two pairs, or every mass the same, stays unchecked. The comparison
/// with animals of similar mass is not specified, so this fit does not pass or
/// fail a candidate and does not claim level 3.
pub const MetabolicFit = struct {
    exponent: ?f64 = null,
    intercept: ?f64 = null,
    unchecked: bool,
};

pub fn metabolicFit(mass: []const f64, rate: []const f64) error{InvalidMagnitude}!MetabolicFit {
    if (mass.len != rate.len) return error.InvalidMagnitude;
    if (mass.len < 2) return .{ .unchecked = true };
    var count: f64 = 0;
    var sum_x: f64 = 0;
    var sum_y: f64 = 0;
    var sum_xx: f64 = 0;
    var sum_xy: f64 = 0;
    for (mass, rate) |body_mass, metabolic_rate| {
        if (!std.math.isFinite(body_mass) or !std.math.isFinite(metabolic_rate) or
            body_mass <= 0 or metabolic_rate <= 0) return error.InvalidMagnitude;
        const x = @log(body_mass);
        const y = @log(metabolic_rate);
        count += 1;
        sum_x += x;
        sum_y += y;
        sum_xx += x * x;
        sum_xy += x * y;
    }
    const denominator = count * sum_xx - sum_x * sum_x;
    if (denominator == 0 or !std.math.isFinite(denominator)) return .{ .unchecked = true };
    const exponent = (count * sum_xy - sum_x * sum_y) / denominator;
    const intercept = (sum_y - exponent * sum_x) / count;
    if (!std.math.isFinite(exponent) or !std.math.isFinite(intercept)) return .{ .unchecked = true };
    return .{ .exponent = exponent, .intercept = intercept, .unchecked = false };
}

const CheckOutcome = enum { pass, fail, hole, skip };

fn outcomeOf(report: ProportionReport) CheckOutcome {
    if (report.waived) return .skip;
    if (report.unchecked or report.score == null or report.inside_widened_range == null) return .hole;
    if (!report.inside_widened_range.?) return .fail;
    return .pass;
}

fn mechanicalHole(report: ?ProportionReport) u32 {
    const item = report orelse return 1;
    return switch (outcomeOf(item)) {
        .pass, .fail => 0,
        .hole, .skip => 1,
    };
}

fn balanceHole(report: ?BalanceReport) u32 {
    const item = report orelse return 1;
    if (item.unchecked or item.inside_support == null) return 1;
    return 0;
}

/// Claims the deepest level whose checks all passed. Level 0 passes with nothing
/// supplied. Level 1 is claimed when every supplied proportion check is inside the
/// widened range; its score is the smallest of those scores. An empty proportion
/// list does not claim level 1. Level 2 is claimed when level 1 passes and the
/// limb load, the head-mass share, static balance, and movement each pass. A
/// missing one of those stays unchecked. A request of 3 or 4 leaves the unchecked
/// count empty: organs, growth, the similar-mass comparison, and external
/// simulation are not enumerated here. A failed proportion check sets
/// `checks_failed`. A failed mechanical check does too, but only when the request
/// is 2 or higher. A supplied balance or movement failure does too. A hole does not.
pub fn claimFeasibility(requested: u8, checks: FeasibilityChecks) error{InvalidGoal}!FeasibilityReport {
    if (requested > 4) return error.InvalidGoal;
    if (requested == 0) return .{
        .requested = 0,
        .level_checked = 0,
        .unchecked = 0,
        .score = null,
        .passed = true,
    };
    var holes: u32 = 0;
    var failed = false;
    var scored: u32 = 0;
    var weakest: f64 = std.math.inf(f64);
    for (checks.proportions) |report| {
        switch (outcomeOf(report)) {
            .skip => {},
            .hole => holes += 1,
            .fail => failed = true,
            .pass => {
                scored += 1;
                if (report.score.? < weakest) weakest = report.score.?;
            },
        }
    }
    const level1 = scored > 0 and holes == 0 and !failed;
    var checks_failed = failed;
    if (requested >= 2) {
        if (checks.limb_load) |report| {
            if (outcomeOf(report) == .fail) checks_failed = true;
        }
        if (checks.head_mass_share) |report| {
            if (outcomeOf(report) == .fail) checks_failed = true;
        }
        if (checks.balance) |report| {
            if (report.inside_support) |inside| {
                if (!inside) checks_failed = true;
            }
        }
        if (checks.movement) |report| {
            if (report.inside_support) |inside| {
                if (!inside) checks_failed = true;
            }
        }
    }
    const limb_pass = if (checks.limb_load) |report| outcomeOf(report) == .pass else false;
    const head_pass = if (checks.head_mass_share) |report| outcomeOf(report) == .pass else false;
    const balance_pass = if (checks.balance) |report|
        !report.unchecked and (report.inside_support orelse false)
    else
        false;
    const movement_pass = if (checks.movement) |report|
        !report.unchecked and (report.inside_support orelse false)
    else
        false;
    const level2 = requested >= 2 and level1 and limb_pass and head_pass and balance_pass and movement_pass;
    var score: ?f64 = if (level1) weakest else null;
    if (level2) {
        const limb_score = checks.limb_load.?.score.?;
        const head_score = checks.head_mass_share.?.score.?;
        if (limb_score < score.?) score = limb_score;
        if (head_score < score.?) score = head_score;
    }
    const enumerated = checks.proportions.len > 0 or checks.limb_load != null or
        checks.head_mass_share != null or checks.balance != null or checks.movement != null;
    const unchecked: ?u32 = if (requested >= 3 or !enumerated)
        null
    else if (requested == 1)
        holes
    else
        holes + balanceHole(checks.balance) + balanceHole(checks.movement) +
            mechanicalHole(checks.limb_load) + mechanicalHole(checks.head_mass_share);
    return .{
        .requested = requested,
        .level_checked = if (level2) 2 else if (level1) 1 else 0,
        .unchecked = unchecked,
        .score = score,
        .passed = (level1 and requested == 1) or (level2 and requested == 2),
        .checks_failed = checks_failed,
    };
}

pub const KeepInput = struct {
    hard_wall: bool = false,
    violation: ?f32 = null,
    tolerance: ?f32 = null,
    minimum_feasibility: ?f32 = null,
    feasibility: FeasibilityReport,
};

pub const KeepReport = struct {
    kept: ?bool,
    hard_wall: bool,
    /// Null when the tolerance or the violation score was not recorded.
    violation_within_tolerance: ?bool,
    /// Null when the feasibility gate could not be decided.
    feasibility_met: ?bool,
    unchecked: u32,
};

/// Keeps a candidate when no hard wall applies, the violation score is at or
/// below the tolerance, and the feasibility score is at or above the minimum.
/// Exact equality keeps. A specified failure rejects even when another gate is
/// unchecked. A missing tolerance, violation, or minimum leaves that gate
/// unchecked and does not invent a value. Precedent count is a separate soft
/// weight and is not an input. Level 0 has no score, so the minimum is not
/// applied there.
pub fn keepCandidate(input: KeepInput) error{ InvalidGoal, InvalidConfidence, InvalidMagnitude }!KeepReport {
    var unchecked: u32 = 0;
    const violation_within: ?bool = blk: {
        const tolerance = input.tolerance orelse {
            unchecked += 1;
            break :blk null;
        };
        const violation = input.violation orelse {
            unchecked += 1;
            break :blk null;
        };
        if (!std.math.isFinite(tolerance) or tolerance < 0) return error.InvalidGoal;
        if (!std.math.isFinite(violation) or violation < 0) return error.InvalidConfidence;
        break :blk violation <= tolerance;
    };
    const feasibility_met: ?bool = blk: {
        const report = input.feasibility;
        if (report.checks_failed) break :blk false;
        if (!report.passed) {
            unchecked += 1;
            break :blk null;
        }
        if (report.requested == 0) break :blk true;
        const score = report.score orelse {
            unchecked += 1;
            break :blk null;
        };
        const minimum = input.minimum_feasibility orelse {
            unchecked += 1;
            break :blk null;
        };
        if (!std.math.isFinite(minimum) or minimum < 0) return error.InvalidGoal;
        if (!std.math.isFinite(score)) return error.InvalidMagnitude;
        break :blk score >= @as(f64, minimum);
    };
    const violation_rejected = violation_within != null and !violation_within.?;
    const feasibility_rejected = feasibility_met != null and !feasibility_met.?;
    const kept: ?bool = if (input.hard_wall or violation_rejected or feasibility_rejected)
        false
    else if (violation_within == null or feasibility_met == null)
        null
    else
        true;
    return .{
        .kept = kept,
        .hard_wall = input.hard_wall,
        .violation_within_tolerance = violation_within,
        .feasibility_met = feasibility_met,
        .unchecked = unchecked,
    };
}

/// Section 11.28. A mapped relation has this weight. A matched attribute has a
/// lower weight, and that weight is a caller setting with no default. This 1 is
/// the specification's stated weight, not a fitted value.
pub const relation_weight: f64 = 1;

pub const PlausibilityReport = struct {
    relation_matches: u32,
    attribute_matches: u32,
    /// Size of the largest connected mapped structure. It is recorded with the
    /// score. The bonus that would grow with it is not computed.
    largest_connected: u32,
    relation_score: f64,
    /// Null when attribute matches are present and the goal recorded no weight.
    attribute_score: ?f64,
    /// Always null. The growth function is not specified, so the bonus is not guessed.
    connected_bonus: ?f64 = null,
    /// Relation score plus attribute score. Null when the attribute term was not scored.
    score: ?f64,
    /// One for the connected-structure bonus, plus one when attributes have no weight.
    unchecked: u32,
};

/// Scores mapped relations at weight 1 and matched attributes at the caller's
/// lower weight. An attribute match with no recorded weight is unchecked. The
/// connected-structure bonus stays unchecked for every input, including a
/// connected size of zero, because the specification does not give its growth.
pub fn relationalPlausibility(
    relation_matches: u32,
    attribute_matches: u32,
    attribute_weight: ?f64,
    largest_connected: u32,
) error{InvalidGoal}!PlausibilityReport {
    if (attribute_weight) |weight| {
        if (!std.math.isFinite(weight) or weight < 0 or weight >= relation_weight) return error.InvalidGoal;
    }
    const relation_score = @as(f64, @floatFromInt(relation_matches)) * relation_weight;
    if (!std.math.isFinite(relation_score)) return error.InvalidGoal;
    const attribute_score: ?f64 = if (attribute_matches == 0)
        0
    else if (attribute_weight) |weight|
        @as(f64, @floatFromInt(attribute_matches)) * weight
    else
        null;
    if (attribute_score) |part| if (!std.math.isFinite(part)) return error.InvalidGoal;
    const score = if (attribute_score) |part| relation_score + part else null;
    var unchecked: u32 = 1;
    if (attribute_matches > 0 and attribute_weight == null) unchecked += 1;
    return .{
        .relation_matches = relation_matches,
        .attribute_matches = attribute_matches,
        .largest_connected = largest_connected,
        .relation_score = relation_score,
        .attribute_score = attribute_score,
        .connected_bonus = null,
        .score = score,
        .unchecked = unchecked,
    };
}

/// Level 0 checks nothing and passes. A higher requested level is not claimed
/// when no checks are supplied. Use `claimFeasibility` once the proportion
/// checks have been run.
pub fn feasibilityReport(requested: u8) error{InvalidGoal}!FeasibilityReport {
    if (requested > 4) return error.InvalidGoal;
    if (requested == 0) return .{
        .requested = 0,
        .level_checked = 0,
        .unchecked = 0,
        .score = null,
        .passed = true,
    };
    return .{
        .requested = requested,
        .level_checked = 0,
        .unchecked = null,
        .score = null,
        .passed = false,
    };
}

test "a violation score is the sum of contradicted confidences" {
    const facts = [_]ContradictedFact{
        .{ .dependency = .{ .kind = .object, .id = 1 }, .confidence = 0.25, .grade = .hard },
        .{ .dependency = .{ .kind = .object, .id = 2 }, .confidence = 0.5, .grade = .soft },
    };
    try std.testing.expectApproxEqAbs(@as(f32, 0.75), try violationScore(&facts), 0);
    try std.testing.expect(anyHard(&facts));
    try requireSoftened(&facts, facts[0].dependency, &.{ .soft, .soft });
    try std.testing.expectError(error.InvalidChallenge, requireSoftened(&facts, facts[1].dependency, &.{ .hard, .soft }));
}

test "coherence names every unmet item and does not grade it" {
    const slots = [_]SlotFill{
        .{ .name = "head", .required = true, .filled = false, .attachment_satisfied = false, .function_tags = &.{} },
        .{ .name = "torso", .required = true, .filled = true, .attachment_satisfied = true, .function_tags = &.{"walk"} },
    };
    const links = [_]BlendLink{
        .{ .name = "jaw", .kind = .requires, .blocking = true },
        .{ .name = "tusks", .kind = .excludes, .blocking = true },
        .{ .name = "snout", .kind = .requires, .blocking = false },
    };
    var report = try checkCoherence(std.testing.allocator, &slots, &links, "graze", &.{"graze"});
    defer report.deinit(std.testing.allocator);
    try std.testing.expect(!report.passed);
    try std.testing.expectEqual(@as(usize, 4), report.unmet.items.len);
    try std.testing.expectEqualStrings("head", report.unmet.items[0]);
    try std.testing.expectEqualStrings("jaw", report.unmet.items[1]);
    try std.testing.expectEqualStrings("tusks", report.unmet.items[2]);
    try std.testing.expectEqualStrings("graze", report.unmet.items[3]);

    const filled = [_]SlotFill{
        .{ .name = "head", .required = true, .filled = true, .attachment_satisfied = true, .function_tags = &.{"graze"} },
    };
    var passed = try checkCoherence(std.testing.allocator, &filled, &.{}, "graze", &.{"graze"});
    defer passed.deinit(std.testing.allocator);
    try std.testing.expect(passed.passed);
    try std.testing.expectEqual(@as(usize, 0), passed.unmet.items.len);
}

test "a proportion check reports the share, the widened range, and a linear fall" {
    const reference = [_]f64{ 0.5, 1.0, 1.5 };
    const inside = try proportionReport(1.0, &reference, 0.25, 3);
    try std.testing.expect(!inside.unchecked);
    try std.testing.expectEqual(@as(f64, 1), inside.score.?);
    try std.testing.expectApproxEqAbs(@as(f64, 2.0 / 3.0), inside.percentile.?, 1e-12);
    try std.testing.expect(inside.inside_widened_range.?);
    const falling = try proportionReport(1.625, &reference, 0.25, 3);
    try std.testing.expect(falling.inside_widened_range.?);
    try std.testing.expectEqual(@as(f64, 0.5), falling.score.?);
    const foot = try proportionReport(1.75, &reference, 0.25, 3);
    try std.testing.expect(foot.inside_widened_range.?);
    try std.testing.expectEqual(@as(f64, 0), foot.score.?);
    const outside = try proportionReport(2.0, &reference, 0.25, 3);
    try std.testing.expect(!outside.inside_widened_range.?);
    try std.testing.expectEqual(@as(f64, 0), outside.score.?);
    const rectangular = try proportionReport(1.5, &reference, 0, 3);
    try std.testing.expect(rectangular.inside_widened_range.?);
    try std.testing.expectEqual(@as(f64, 1), rectangular.score.?);
    const rectangular_out = try proportionReport(2.0, &reference, 0, 3);
    try std.testing.expect(!rectangular_out.inside_widened_range.?);
    try std.testing.expectEqual(@as(f64, 0), rectangular_out.score.?);
    const short = try proportionReport(1.0, &reference, 0.25, 4);
    try std.testing.expect(short.unchecked);
    try std.testing.expect(short.percentile == null);
    try std.testing.expect(short.score == null);
    const no_margin = try proportionReport(1.0, &reference, null, 3);
    try std.testing.expect(no_margin.unchecked);
    try std.testing.expect(no_margin.percentile != null);
    try std.testing.expect(no_margin.inside_widened_range == null);
    try std.testing.expect(no_margin.score == null);
    const no_size = try proportionReport(1.0, &reference, 0.25, null);
    try std.testing.expect(no_size.unchecked);
    try std.testing.expect(no_size.percentile == null);
    try std.testing.expect(no_size.score == null);

    const none = try feasibilityReport(0);
    try std.testing.expect(none.passed);
    try std.testing.expectEqual(@as(u8, 0), none.level_checked);
    try std.testing.expectEqual(@as(u32, 0), none.unchecked.?);
    try std.testing.expect(none.score == null);
    const higher = try feasibilityReport(1);
    try std.testing.expect(!higher.passed);
    try std.testing.expectEqual(@as(u8, 0), higher.level_checked);
    try std.testing.expect(higher.unchecked == null);
    try std.testing.expect(higher.score == null);
}

test "level 1 is claimed from proportion checks and level 2 stays open" {
    const scaled = try scaleGeometric(2, 4, 8, 0.5);
    try std.testing.expectEqual(@as(f64, 1), scaled.length);
    try std.testing.expectEqual(@as(f64, 1), scaled.cross_section);
    try std.testing.expectEqual(@as(f64, 1), scaled.mass);
    const grown = try scaleGeometric(1, 1, 1, 2);
    try std.testing.expectEqual(@as(f64, 2), grown.length);
    try std.testing.expectEqual(@as(f64, 4), grown.cross_section);
    try std.testing.expectEqual(@as(f64, 8), grown.mass);
    const zeros = try scaleGeometric(0, 0, 0, 1);
    try std.testing.expectEqual(@as(f64, 0), zeros.length);
    try std.testing.expectEqual(@as(f64, 0), zeros.cross_section);
    try std.testing.expectEqual(@as(f64, 0), zeros.mass);
    try std.testing.expectError(error.InvalidMagnitude, scaleGeometric(2, 4, 8, 0));
    try std.testing.expectError(error.InvalidMagnitude, scaleGeometric(2, 4, 8, -1));
    try std.testing.expectError(error.InvalidMagnitude, scaleGeometric(-1, 4, 8, 1));
    try std.testing.expectError(error.InvalidMagnitude, scaleGeometric(2, 4, 8, std.math.nan(f64)));
    try std.testing.expectError(error.InvalidMagnitude, scaleGeometric(1e300, 1, 1, 1e10));

    try std.testing.expectEqual(@as(f64, 2), try limbLoad(8, 4));
    try std.testing.expectEqual(@as(f64, 0), try limbLoad(0, 4));
    try std.testing.expectError(error.InvalidMagnitude, limbLoad(8, 0));
    try std.testing.expectEqual(@as(f64, 0.25), try headMassShare(2, 8));
    try std.testing.expectEqual(@as(f64, 0), try headMassShare(0, 8));
    try std.testing.expectError(error.InvalidMagnitude, headMassShare(2, 0));

    const reference = [_]f64{ 0.5, 1.0, 1.5 };
    const inside = try proportionReport(1.0, &reference, 0.25, 3);
    const falling = try proportionReport(1.625, &reference, 0.25, 3);
    const foot = try proportionReport(1.75, &reference, 0.25, 3);
    const outside = try proportionReport(2.0, &reference, 0.25, 3);
    const short = try proportionReport(1.0, &reference, 0.25, 4);
    const waived: ProportionReport = .{ .waived = true, .ratio = 1 };
    const both = [_]ProportionReport{ inside, falling };

    const claimed = try claimFeasibility(1, .{ .proportions = &both });
    try std.testing.expect(claimed.passed);
    try std.testing.expectEqual(@as(u8, 1), claimed.level_checked);
    try std.testing.expectEqual(@as(f64, 0.5), claimed.score.?);
    try std.testing.expectEqual(@as(u32, 0), claimed.unchecked.?);

    const at_foot = try claimFeasibility(1, .{ .proportions = &.{foot} });
    try std.testing.expect(at_foot.passed);
    try std.testing.expectEqual(@as(f64, 0), at_foot.score.?);

    const failed = try claimFeasibility(1, .{ .proportions = &.{outside} });
    try std.testing.expect(!failed.passed);
    try std.testing.expectEqual(@as(u8, 0), failed.level_checked);
    try std.testing.expect(failed.score == null);
    try std.testing.expectEqual(@as(u32, 0), failed.unchecked.?);

    const hole = try claimFeasibility(1, .{ .proportions = &.{short} });
    try std.testing.expect(!hole.passed);
    try std.testing.expect(hole.score == null);
    try std.testing.expectEqual(@as(u32, 1), hole.unchecked.?);

    const mixed = try claimFeasibility(1, .{ .proportions = &.{ inside, short } });
    try std.testing.expect(!mixed.passed);
    try std.testing.expectEqual(@as(u32, 1), mixed.unchecked.?);
    try std.testing.expect(mixed.score == null);

    const empty = try claimFeasibility(1, .{});
    try std.testing.expect(!empty.passed);
    try std.testing.expectEqual(@as(u8, 0), empty.level_checked);
    try std.testing.expect(empty.unchecked == null);
    try std.testing.expect(empty.score == null);

    const level2_open = try claimFeasibility(2, .{ .proportions = &.{inside} });
    try std.testing.expect(!level2_open.passed);
    try std.testing.expectEqual(@as(u8, 1), level2_open.level_checked);
    try std.testing.expectEqual(@as(f64, 1), level2_open.score.?);
    try std.testing.expectEqual(@as(u32, 4), level2_open.unchecked.?);

    const balance_only = try claimFeasibility(2, .{
        .proportions = &.{inside},
        .limb_load = falling,
        .head_mass_share = inside,
    });
    try std.testing.expect(!balance_only.passed);
    try std.testing.expectEqual(@as(u8, 1), balance_only.level_checked);
    try std.testing.expectEqual(@as(u32, 2), balance_only.unchecked.?);
    try std.testing.expectEqual(@as(f64, 1), balance_only.score.?);

    const mechanical_hole = try claimFeasibility(2, .{
        .proportions = &.{inside},
        .limb_load = short,
        .head_mass_share = waived,
    });
    try std.testing.expect(!mechanical_hole.passed);
    try std.testing.expectEqual(@as(u8, 1), mechanical_hole.level_checked);
    try std.testing.expectEqual(@as(u32, 4), mechanical_hole.unchecked.?);

    const level1_failed = try claimFeasibility(2, .{
        .proportions = &.{outside},
        .limb_load = outside,
    });
    try std.testing.expect(!level1_failed.passed);
    try std.testing.expectEqual(@as(u8, 0), level1_failed.level_checked);
    try std.testing.expect(level1_failed.score == null);
    try std.testing.expectEqual(@as(u32, 3), level1_failed.unchecked.?);

    const bare = try claimFeasibility(2, .{});
    try std.testing.expect(!bare.passed);
    try std.testing.expectEqual(@as(u8, 0), bare.level_checked);
    try std.testing.expect(bare.unchecked == null);

    const metabolic = try claimFeasibility(3, .{ .proportions = &both });
    try std.testing.expect(!metabolic.passed);
    try std.testing.expectEqual(@as(u8, 1), metabolic.level_checked);
    try std.testing.expect(metabolic.unchecked == null);
    try std.testing.expectEqual(@as(f64, 0.5), metabolic.score.?);

    const with_waiver = try claimFeasibility(1, .{ .proportions = &.{ waived, falling } });
    try std.testing.expect(with_waiver.passed);
    try std.testing.expectEqual(@as(f64, 0.5), with_waiver.score.?);
    try std.testing.expectEqual(@as(u32, 0), with_waiver.unchecked.?);

    const only_waived = try claimFeasibility(1, .{ .proportions = &.{waived} });
    try std.testing.expect(!only_waived.passed);
    try std.testing.expectEqual(@as(u8, 0), only_waived.level_checked);
    try std.testing.expect(only_waived.score == null);
    try std.testing.expectEqual(@as(u32, 0), only_waived.unchecked.?);

    try std.testing.expectError(error.InvalidGoal, claimFeasibility(5, .{}));
    const none = try claimFeasibility(0, .{ .proportions = &.{outside} });
    try std.testing.expect(none.passed);
    try std.testing.expectEqual(@as(u8, 0), none.level_checked);
    try std.testing.expectEqual(@as(u32, 0), none.unchecked.?);
    try std.testing.expect(none.score == null);
}

test "a candidate is kept only inside the tolerance and at the feasibility minimum" {
    const level0 = try feasibilityReport(0);
    const fantasy = try keepCandidate(.{
        .violation = 0.25,
        .tolerance = 0.5,
        .minimum_feasibility = 1,
        .feasibility = level0,
    });
    try std.testing.expect(fantasy.kept.?);
    try std.testing.expect(fantasy.violation_within_tolerance.?);
    try std.testing.expect(fantasy.feasibility_met.?);
    try std.testing.expectEqual(@as(u32, 0), fantasy.unchecked);

    const hard = try keepCandidate(.{
        .hard_wall = true,
        .violation = 0,
        .tolerance = 1,
        .feasibility = level0,
    });
    try std.testing.expect(!hard.kept.?);
    try std.testing.expect(hard.hard_wall);
    try std.testing.expect(hard.feasibility_met.?);

    const equal = try keepCandidate(.{
        .violation = 0.5,
        .tolerance = 0.5,
        .feasibility = level0,
    });
    try std.testing.expect(equal.kept.?);

    const over = try keepCandidate(.{
        .violation = 0.5,
        .tolerance = 0.25,
        .feasibility = level0,
    });
    try std.testing.expect(!over.kept.?);
    try std.testing.expect(!over.violation_within_tolerance.?);
    try std.testing.expect(over.feasibility_met.?);

    const open_tolerance = try keepCandidate(.{
        .violation = 0,
        .feasibility = level0,
    });
    try std.testing.expect(open_tolerance.kept == null);
    try std.testing.expect(open_tolerance.violation_within_tolerance == null);
    try std.testing.expect(open_tolerance.feasibility_met.?);
    try std.testing.expectEqual(@as(u32, 1), open_tolerance.unchecked);

    const hard_open = try keepCandidate(.{
        .hard_wall = true,
        .violation = 0,
        .feasibility = level0,
    });
    try std.testing.expect(!hard_open.kept.?);
    try std.testing.expectEqual(@as(u32, 1), hard_open.unchecked);

    const wide_sum = try keepCandidate(.{
        .violation = 1.5,
        .tolerance = 2,
        .feasibility = level0,
    });
    try std.testing.expect(wide_sum.kept.?);

    const reference = [_]f64{ 0.5, 1.0, 1.5 };
    const inside = try proportionReport(1.0, &reference, 0.25, 3);
    const falling = try proportionReport(1.625, &reference, 0.25, 3);
    const foot = try proportionReport(1.75, &reference, 0.25, 3);
    const outside = try proportionReport(2.0, &reference, 0.25, 3);
    const short = try proportionReport(1.0, &reference, 0.25, 4);
    const both = [_]ProportionReport{ inside, falling };

    const claimed = try claimFeasibility(1, .{ .proportions = &both });
    try std.testing.expect(!claimed.checks_failed);
    try std.testing.expectEqual(@as(f64, 0.5), claimed.score.?);
    const at_minimum = try keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .minimum_feasibility = 0.5,
        .feasibility = claimed,
    });
    try std.testing.expect(at_minimum.kept.?);
    try std.testing.expect(at_minimum.feasibility_met.?);

    const above_one = try keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .minimum_feasibility = 2,
        .feasibility = claimed,
    });
    try std.testing.expect(!above_one.kept.?);
    try std.testing.expect(!above_one.feasibility_met.?);

    const at_foot = try claimFeasibility(1, .{ .proportions = &.{foot} });
    try std.testing.expect(at_foot.passed);
    try std.testing.expect(!at_foot.checks_failed);
    try std.testing.expectEqual(@as(f64, 0), at_foot.score.?);
    const foot_kept = try keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .minimum_feasibility = 0,
        .feasibility = at_foot,
    });
    try std.testing.expect(foot_kept.kept.?);
    const foot_rejected = try keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .minimum_feasibility = 0.25,
        .feasibility = at_foot,
    });
    try std.testing.expect(!foot_rejected.kept.?);
    try std.testing.expect(!foot_rejected.feasibility_met.?);

    const no_minimum = try keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .feasibility = claimed,
    });
    try std.testing.expect(no_minimum.kept == null);
    try std.testing.expect(no_minimum.violation_within_tolerance.?);
    try std.testing.expect(no_minimum.feasibility_met == null);
    try std.testing.expectEqual(@as(u32, 1), no_minimum.unchecked);

    const failed = try claimFeasibility(1, .{ .proportions = &.{outside} });
    try std.testing.expect(failed.checks_failed);
    try std.testing.expect(!failed.passed);
    const rejected_check = try keepCandidate(.{
        .violation = 0,
        .tolerance = 0.5,
        .minimum_feasibility = 0,
        .feasibility = failed,
    });
    try std.testing.expect(!rejected_check.kept.?);
    try std.testing.expect(!rejected_check.feasibility_met.?);
    try std.testing.expectEqual(@as(u32, 0), rejected_check.unchecked);

    const level2_open = try claimFeasibility(2, .{ .proportions = &.{inside} });
    try std.testing.expect(!level2_open.checks_failed);
    try std.testing.expect(!level2_open.passed);
    try std.testing.expect(level2_open.score != null);
    const balance_hole = try keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .minimum_feasibility = 0,
        .feasibility = level2_open,
    });
    try std.testing.expect(balance_hole.kept == null);
    try std.testing.expect(balance_hole.feasibility_met == null);
    try std.testing.expectEqual(@as(u32, 1), balance_hole.unchecked);

    const mechanical_fail = try claimFeasibility(2, .{
        .proportions = &.{inside},
        .limb_load = outside,
    });
    try std.testing.expect(mechanical_fail.checks_failed);
    try std.testing.expect(!mechanical_fail.passed);
    try std.testing.expectEqual(@as(u8, 1), mechanical_fail.level_checked);
    const mechanical_rejected = try keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .minimum_feasibility = 0,
        .feasibility = mechanical_fail,
    });
    try std.testing.expect(!mechanical_rejected.kept.?);
    try std.testing.expect(!mechanical_rejected.feasibility_met.?);
    try std.testing.expectEqual(@as(u32, 0), mechanical_rejected.unchecked);

    const hole = try claimFeasibility(1, .{ .proportions = &.{short} });
    try std.testing.expect(!hole.checks_failed);
    try std.testing.expect(!hole.passed);
    const open_hole = try keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .minimum_feasibility = 0,
        .feasibility = hole,
    });
    try std.testing.expect(open_hole.kept == null);
    try std.testing.expect(open_hole.feasibility_met == null);

    const over_and_open = try keepCandidate(.{
        .violation = 0.5,
        .tolerance = 0.25,
        .minimum_feasibility = 0,
        .feasibility = hole,
    });
    try std.testing.expect(!over_and_open.kept.?);
    try std.testing.expect(over_and_open.feasibility_met == null);
    try std.testing.expectEqual(@as(u32, 1), over_and_open.unchecked);

    try std.testing.expectError(error.InvalidGoal, keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .minimum_feasibility = -0.25,
        .feasibility = claimed,
    }));
    try std.testing.expectError(error.InvalidGoal, keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .minimum_feasibility = std.math.nan(f32),
        .feasibility = claimed,
    }));
    try std.testing.expectError(error.InvalidConfidence, keepCandidate(.{
        .violation = -0.25,
        .tolerance = 0,
        .minimum_feasibility = 0,
        .feasibility = claimed,
    }));
    var nan_score = claimed;
    nan_score.score = std.math.nan(f64);
    try std.testing.expectError(error.InvalidMagnitude, keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .minimum_feasibility = 0,
        .feasibility = nan_score,
    }));
}

test "static balance uses the support polygon and a missing polygon stays unchecked" {
    const feet = [_]PlanPoint{
        .{ .x = 0, .y = 0 },
        .{ .x = 4, .y = 0 },
        .{ .x = 0, .y = 4 },
    };
    const standing = try balanceCheck(1, 1, &feet);
    try std.testing.expect(!standing.unchecked);
    try std.testing.expect(standing.inside_support.?);
    const edge = try balanceCheck(2, 2, &feet);
    try std.testing.expect(edge.inside_support.?);
    const vertex = try balanceCheck(0, 0, &feet);
    try std.testing.expect(vertex.inside_support.?);
    const leaning = try balanceCheck(3, 3, &feet);
    try std.testing.expect(!leaning.unchecked);
    try std.testing.expect(!leaning.inside_support.?);
    const outside = try balanceCheck(-1, 1, &feet);
    try std.testing.expect(!outside.inside_support.?);

    const short = try balanceCheck(1, 1, feet[0..2]);
    try std.testing.expect(short.unchecked);
    try std.testing.expect(short.inside_support == null);
    const flat = [_]PlanPoint{
        .{ .x = 0, .y = 0 },
        .{ .x = 2, .y = 0 },
        .{ .x = 4, .y = 0 },
    };
    const degenerate = try balanceCheck(1, 0, &flat);
    try std.testing.expect(degenerate.unchecked);
    try std.testing.expectError(error.InvalidMagnitude, balanceCheck(std.math.nan(f64), 1, &feet));

    const reference = [_]f64{ 0.5, 1.0, 1.5 };
    const inside = try proportionReport(1.0, &reference, 0.25, 3);
    const supported = try claimFeasibility(2, .{ .proportions = &.{inside}, .balance = standing });
    try std.testing.expect(!supported.checks_failed);
    try std.testing.expect(!supported.passed);
    try std.testing.expectEqual(@as(u8, 1), supported.level_checked);
    try std.testing.expectEqual(@as(u32, 3), supported.unchecked.?);
    const open = try claimFeasibility(2, .{ .proportions = &.{inside} });
    try std.testing.expectEqual(@as(u32, 4), open.unchecked.?);
    const fallen = try claimFeasibility(2, .{ .proportions = &.{inside}, .balance = leaning });
    try std.testing.expect(fallen.checks_failed);
    try std.testing.expect(!fallen.passed);
    const rejected = try keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .minimum_feasibility = 0,
        .feasibility = fallen,
    });
    try std.testing.expect(!rejected.kept.?);
    const ignored = try claimFeasibility(1, .{ .proportions = &.{inside}, .balance = leaning });
    try std.testing.expect(!ignored.checks_failed);
    try std.testing.expect(ignored.passed);
}

test "dynamic balance uses the extrapolated center and a metabolic slope does not claim level 3" {
    const feet = [_]PlanPoint{
        .{ .x = 0, .y = 0 },
        .{ .x = 4, .y = 0 },
        .{ .x = 0, .y = 4 },
    };
    const still = try movementCheck(1, 1, 0, 0, 1, &feet);
    try std.testing.expect(still.inside_support.?);
    const walking = try movementCheck(1, 1, 4, 4, 2, &feet);
    try std.testing.expect(!walking.unchecked);
    try std.testing.expect(!walking.inside_support.?);
    const short = try movementCheck(1, 1, 0, 0, 1, feet[0..2]);
    try std.testing.expect(short.unchecked);
    try std.testing.expectError(error.InvalidMagnitude, movementCheck(1, 1, 0, 0, 0, &feet));
    try std.testing.expectError(error.InvalidMagnitude, movementCheck(1, 1, 0, 0, -1, &feet));
    try std.testing.expectError(error.InvalidMagnitude, movementCheck(1, 1, std.math.nan(f64), 0, 1, &feet));

    const reference = [_]f64{ 0.5, 1.0, 1.5 };
    const inside = try proportionReport(1.0, &reference, 0.25, 3);
    const falling = try proportionReport(1.625, &reference, 0.25, 3);
    const standing = try balanceCheck(1, 1, &feet);
    const claimed = try claimFeasibility(2, .{
        .proportions = &.{inside},
        .limb_load = falling,
        .head_mass_share = inside,
        .balance = standing,
        .movement = still,
    });
    try std.testing.expect(claimed.passed);
    try std.testing.expect(!claimed.checks_failed);
    try std.testing.expectEqual(@as(u8, 2), claimed.level_checked);
    try std.testing.expectEqual(@as(u32, 0), claimed.unchecked.?);
    try std.testing.expectEqual(@as(f64, 0.5), claimed.score.?);
    const kept = try keepCandidate(.{
        .violation = 0,
        .tolerance = 0,
        .minimum_feasibility = 0.5,
        .feasibility = claimed,
    });
    try std.testing.expect(kept.kept.?);
    const tripped = try claimFeasibility(2, .{
        .proportions = &.{inside},
        .limb_load = falling,
        .head_mass_share = inside,
        .balance = standing,
        .movement = walking,
    });
    try std.testing.expect(tripped.checks_failed);
    try std.testing.expect(!tripped.passed);
    try std.testing.expectEqual(@as(u8, 1), tripped.level_checked);

    const higher = try claimFeasibility(3, .{
        .proportions = &.{inside},
        .limb_load = inside,
        .head_mass_share = inside,
        .balance = standing,
        .movement = still,
    });
    try std.testing.expect(!higher.passed);
    try std.testing.expectEqual(@as(u8, 2), higher.level_checked);
    try std.testing.expect(higher.unchecked == null);

    const masses = [_]f64{ 1, 4, 16 };
    const rates = [_]f64{ 1, 2, 4 };
    const fitted = try metabolicFit(&masses, &rates);
    try std.testing.expect(!fitted.unchecked);
    try std.testing.expectApproxEqAbs(@as(f64, 0.5), fitted.exponent.?, 1e-9);
    try std.testing.expectApproxEqAbs(@as(f64, 0), fitted.intercept.?, 1e-9);
    const flat_mass = [_]f64{ 4, 4 };
    const flat_rate = [_]f64{ 1, 8 };
    const same = try metabolicFit(&flat_mass, &flat_rate);
    try std.testing.expect(same.unchecked);
    try std.testing.expect(same.exponent == null);
    const one_mass = [_]f64{2};
    const one_rate = [_]f64{1};
    const lone = try metabolicFit(&one_mass, &one_rate);
    try std.testing.expect(lone.unchecked);
    const no_mass = [_]f64{};
    const no_rate = [_]f64{};
    const empty_fit = try metabolicFit(&no_mass, &no_rate);
    try std.testing.expect(empty_fit.unchecked);
    try std.testing.expectError(error.InvalidMagnitude, metabolicFit(&masses, rates[0..2]));
    try std.testing.expectError(error.InvalidMagnitude, metabolicFit(&[_]f64{ 1, 0 }, &[_]f64{ 1, 1 }));
    try std.testing.expectError(error.InvalidMagnitude, metabolicFit(&[_]f64{ 1, std.math.nan(f64) }, &[_]f64{ 1, 1 }));
}

test "a relation weighs 1 and the connected-structure bonus stays unchecked" {
    const relations = try relationalPlausibility(2, 0, null, 4);
    try std.testing.expectEqual(@as(f64, 1), relation_weight);
    try std.testing.expectEqual(@as(f64, 2), relations.relation_score);
    try std.testing.expectEqual(@as(f64, 0), relations.attribute_score.?);
    try std.testing.expectEqual(@as(f64, 2), relations.score.?);
    try std.testing.expect(relations.connected_bonus == null);
    try std.testing.expectEqual(@as(u32, 1), relations.unchecked);
    try std.testing.expectEqual(@as(u32, 4), relations.largest_connected);

    const weighted = try relationalPlausibility(2, 2, 0.5, 3);
    try std.testing.expectEqual(@as(f64, 1), weighted.attribute_score.?);
    try std.testing.expectEqual(@as(f64, 3), weighted.score.?);
    try std.testing.expectEqual(@as(u32, 1), weighted.unchecked);
    try std.testing.expect(weighted.connected_bonus == null);

    const zero_weight = try relationalPlausibility(1, 4, 0, 2);
    try std.testing.expectEqual(@as(f64, 0), zero_weight.attribute_score.?);
    try std.testing.expectEqual(@as(f64, 1), zero_weight.score.?);
    try std.testing.expectEqual(@as(u32, 1), zero_weight.unchecked);

    const missing = try relationalPlausibility(2, 2, null, 1);
    try std.testing.expectEqual(@as(f64, 2), missing.relation_score);
    try std.testing.expect(missing.attribute_score == null);
    try std.testing.expect(missing.score == null);
    try std.testing.expect(missing.connected_bonus == null);
    try std.testing.expectEqual(@as(u32, 2), missing.unchecked);

    try std.testing.expectError(error.InvalidGoal, relationalPlausibility(1, 1, 1, 0));
    try std.testing.expectError(error.InvalidGoal, relationalPlausibility(1, 1, -0.25, 0));
    try std.testing.expectError(error.InvalidGoal, relationalPlausibility(1, 0, std.math.nan(f64), 0));
}
