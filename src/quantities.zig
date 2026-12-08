//! Quantity observations, empirical samples, and derived ratios (Sections 11.15 and 11.23).
//!
//! A summary uses the arithmetic mean as its center and the sample standard
//! deviation, with Bessel's correction, as its spread. A sample draws uniformly
//! from the recorded observations, which is their empirical distribution. Neither
//! choice is a calibrated threshold, and a draw is not an observation.
//!
//! A derived ratio stores the quotient of two such means, the delta-method
//! standard error of that quotient, and the observation identifiers that entered
//! each mean. The two series are treated as independent. Confidence stays the
//! caller's value: Section 11.23 also names sample count, spread, and trust in
//! the source, and it does not give the combination weights.
//!
//! A derived label stores the stated reference group and that same summary of
//! the group's observations. A descriptive word is not stored. A later version
//! marks a conclusion that names the label when that recorded distribution
//! changes. No boundary is applied. Large names a caller-supplied size key and
//! heavy names a caller-supplied density key of a different dimension. The call
//! returns that distribution.
//! A comparison of two objects uses the other center as its cutoff. Strictly
//! greater is the only greater result. Equality is not greater.
//! A what-if with no accepted theory draws one empirical observation, marks it
//! simulated, and does not store it. A draw from an accepted theory is not
//! specified.
const std = @import("std");

pub const ObservationId = u64;

pub const Observation = struct {
    id: ObservationId,
    object: u64,
    key: []const u8,
    /// Magnitude in the registered key's unit.
    magnitude: f64,
    dimension: []const u8,
    unit: []const u8,
    /// Magnitude as reported, before conversion into the key's unit.
    reported_magnitude: f64,
    reported_unit: []const u8,
    /// Empty when the observation is not restricted to a circumstance such as age.
    conditions: []const u8,
    method: []const u8,
    provenance: u64,
    confidence: f32,
    creation_epoch: u64 = 0,
};

pub const UnitConversion = struct {
    dimension: []const u8,
    from_unit: []const u8,
    to_unit: []const u8,
    /// Multiply a magnitude in `from_unit` by this factor to obtain `to_unit`.
    factor: f64,
    creation_epoch: u64 = 0,
};

pub const Summary = struct {
    sample_count: u64,
    center: f64,
    spread: f64,
    minimum: f64,
    maximum: f64,
};

pub const Sample = struct {
    observation: ObservationId,
    magnitude: f64,
    unit: []const u8,
    dimension: []const u8,
    /// Position of the component stream after the draw.
    stream_position: u64,
};

/// One empirical draw labeled simulated. It is not an observation.
pub const SimulatedDraw = struct {
    observation: ObservationId,
    magnitude: f64,
    unit: []const u8,
    dimension: []const u8,
    stream_position: u64,
    simulated: bool = true,
};

pub const DerivedQuantityId = u64;

pub const DerivedOperation = enum {
    ratio,
};

/// Discrete outcome of a proportion check stored on a derived ratio.
/// `unchecked` is a stored result. A null field means no check is stored.
pub const RatioCheckResult = enum { unchecked, inside, outside };

pub const DerivedSide = struct {
    object: u64,
    key: []const u8,
    /// Empty when the series is not restricted to a circumstance such as age.
    conditions: []const u8,
    /// Observation identifiers that entered the mean, in identifier order.
    observations: []const ObservationId,
    sample_count: u64,
};

pub const DerivedQuantity = struct {
    id: DerivedQuantityId,
    version: u32,
    object: u64,
    /// A registered quantity key. Its dimension and unit are labels, not a computed dimension.
    key: []const u8,
    operation: DerivedOperation = .ratio,
    /// Left mean divided by the right mean, after the right mean is in the left key's unit.
    magnitude: f64,
    /// Delta-method standard error of `magnitude`. Zero when neither mean has a
    /// sample variance. A missing journal field reads as zero.
    spread: f64 = 0,
    dimension: []const u8,
    unit: []const u8,
    left: DerivedSide,
    right: DerivedSide,
    method: []const u8,
    provenance: u64,
    confidence: f32,
    creation_epoch: u64 = 0,
    /// Goal that supplied the margin and the minimum reference size. Null means no
    /// check is stored. The goal must already be committed before the check is recorded.
    ratio_goal: ?u64 = null,
    /// Reference magnitudes, in the result's unit. Empty when no check is stored.
    ratio_reference: []const f64 = &.{},
    /// Snapshot of the goal's proportion margin used for `ratio_result`.
    ratio_margin: ?f32 = null,
    /// Snapshot of the goal's minimum reference size.
    ratio_minimum_size: ?u32 = null,
    /// Discrete check. Null only when no check is stored. `unchecked` is a stored result.
    ratio_result: ?RatioCheckResult = null,
};

pub const DerivedLabelId = u64;

/// The distribution recorded for one object, key, and circumstance (Section 11.23).
/// Words such as large, small, heavy, or fast are not fields. No boundary is stored.
pub const DerivedLabel = struct {
    id: DerivedLabelId,
    version: u32,
    object: u64,
    key: []const u8,
    /// Empty when the series is not restricted to a circumstance such as age.
    conditions: []const u8,
    /// The stated reference group, in the order the caller gave.
    group: []const u64,
    /// Observation identifiers that entered the summary, in identifier order.
    observations: []const ObservationId,
    sample_count: u64,
    center: f64,
    spread: f64,
    minimum: f64,
    maximum: f64,
    creation_epoch: u64 = 0,
};

/// True when a later label record differs in the stored distribution. The
/// comparison is the center, the spread, the minimum, the maximum, the sample
/// count, and the observation identifiers. The object, the key, the conditions,
/// and the group are identity and are not a change. No descriptive word is read.
pub fn labelDistributionChanged(previous: DerivedLabel, next: DerivedLabel) bool {
    return previous.center != next.center or
        previous.spread != next.spread or
        previous.minimum != next.minimum or
        previous.maximum != next.maximum or
        previous.sample_count != next.sample_count or
        !std.mem.eql(ObservationId, previous.observations, next.observations);
}

/// The two quantity keys a descriptive word may read. Large reads `size_key`.
/// Heavy reads `density_key`. The keys are caller-supplied and are not a threshold.
pub const DescriptiveMeasures = struct {
    size_key: []const u8,
    density_key: []const u8,
};

/// Large selects the size key. Heavy selects the density key. Any other word,
/// including small and fast, stays unchecked. The same key for both measures is
/// rejected. The returned slice is the caller's key, not a stored word.
pub fn keyForDescriptiveWord(word: []const u8, measures: DescriptiveMeasures) error{ UncheckedDescriptiveWord, MeasuresNotDistinct }![]const u8 {
    const trimmed = std.mem.trim(u8, word, " \t\r\n");
    const size = std.ascii.eqlIgnoreCase(trimmed, "large");
    const density = std.ascii.eqlIgnoreCase(trimmed, "heavy");
    if (!size and !density) return error.UncheckedDescriptiveWord;
    if (std.mem.eql(u8, measures.size_key, measures.density_key)) return error.MeasuresNotDistinct;
    return if (size) measures.size_key else measures.density_key;
}

/// Order of two centers. The right center is the cutoff. Equality is not greater.
pub const QuantityOrder = enum { greater, less, equal };

/// The two existing summaries and their order. No descriptive word is stored.
pub const QuantityComparison = struct {
    left: Summary,
    right: Summary,
    order: QuantityOrder,
};

/// `greater` only when the left center is strictly above the right center.
pub fn orderOfCenters(left_center: f64, right_center: f64) QuantityOrder {
    if (left_center > right_center) return .greater;
    if (left_center < right_center) return .less;
    return .equal;
}

/// The ratio of two arithmetic means. `right_in_left_unit` is already expressed in
/// the left series' unit. An empty side has no mean. A zero or non-finite divisor,
/// or a non-finite quotient, is rejected.
pub fn ratioOfMeans(left: []const f64, right_in_left_unit: []const f64) error{ NoObservations, InvalidMagnitude }!f64 {
    const numerator = try summarize(left);
    const denominator = try summarize(right_in_left_unit);
    if (denominator.center == 0 or !std.math.isFinite(denominator.center) or !std.math.isFinite(numerator.center))
        return error.InvalidMagnitude;
    const ratio = numerator.center / denominator.center;
    if (!std.math.isFinite(ratio)) return error.InvalidMagnitude;
    return ratio;
}

/// Author hypothesis recorded on December 7, 2026. Two is the integer form of
/// the conventional normal 95 percent critical value, 1.96. It is not fitted
/// to development data, and Section 14 does not measure it.
pub const quantity_change_multiple: f64 = 2;

/// True when a new center has moved far enough that a conclusion depending on
/// the previous version should be marked. The comparison is strict, so a move
/// of exactly `quantity_change_multiple` previous spreads stays unmarked. A
/// previous spread of zero marks any nonzero move, because twice zero is zero.
pub fn quantityMoved(previous_center: f64, previous_spread: f64, new_center: f64) bool {
    const delta = new_center - previous_center;
    const distance = if (delta < 0) -delta else delta;
    return distance > quantity_change_multiple * previous_spread;
}

/// True when a stored ratio-check outcome appears or changes. Null means no check
/// is stored, which is different from a stored `unchecked` result. A missing check
/// on both versions is not a change. A score-only movement is not visible here.
pub fn ratioResultChanged(previous: ?RatioCheckResult, next: ?RatioCheckResult) bool {
    if (previous) |before| {
        const after = next orelse return true;
        return before != after;
    }
    return next != null;
}

/// Standard error of a ratio of independent sample means by the delta method.
/// The variance of a mean is s²/n, with the Bessel sample deviation from
/// `summarize`, and it is 0 when that side has fewer than two observations.
/// Var(R) ≈ Var(x̄)/ȳ² + x̄²·Var(ȳ)/ȳ⁴. The absolute form stays finite when the
/// numerator mean is zero. A zero or non-finite divisor is rejected.
pub fn ratioSpread(left: []const f64, right_in_left_unit: []const f64) error{ NoObservations, InvalidMagnitude }!f64 {
    const numerator = try summarize(left);
    const denominator = try summarize(right_in_left_unit);
    if (denominator.center == 0 or !std.math.isFinite(denominator.center) or !std.math.isFinite(numerator.center))
        return error.InvalidMagnitude;
    const variance_of_mean = struct {
        fn apply(summary: Summary) f64 {
            if (summary.sample_count < 2) return 0;
            const count: f64 = @floatFromInt(summary.sample_count);
            return (summary.spread * summary.spread) / count;
        }
    }.apply;
    const y = denominator.center;
    const y_squared = y * y;
    const variance = variance_of_mean(numerator) / y_squared +
        (numerator.center * numerator.center) * variance_of_mean(denominator) / (y_squared * y_squared);
    if (!std.math.isFinite(variance) or variance < 0) return error.InvalidMagnitude;
    const spread = @sqrt(variance);
    if (!std.math.isFinite(spread)) return error.InvalidMagnitude;
    return spread;
}

pub fn empiricalIndex(draw: f64, count: usize) error{ NoObservations, InvalidDraw }!usize {
    if (count == 0) return error.NoObservations;
    if (!std.math.isFinite(draw) or draw < 0 or draw >= 1) return error.InvalidDraw;
    const scaled = draw * @as(f64, @floatFromInt(count));
    const index: usize = @intFromFloat(@floor(scaled));
    return @min(index, count - 1);
}

pub fn summarize(values: []const f64) error{ NoObservations, InvalidMagnitude }!Summary {
    if (values.len == 0) return error.NoObservations;
    var minimum = values[0];
    var maximum = values[0];
    var sum: f64 = 0;
    for (values) |value| {
        if (!std.math.isFinite(value)) return error.InvalidMagnitude;
        sum += value;
        if (value < minimum) minimum = value;
        if (value > maximum) maximum = value;
    }
    const center = sum / @as(f64, @floatFromInt(values.len));
    var spread: f64 = 0;
    if (values.len >= 2) {
        var square: f64 = 0;
        for (values) |value| {
            const delta = value - center;
            square += delta * delta;
        }
        spread = @sqrt(square / @as(f64, @floatFromInt(values.len - 1)));
    }
    return .{
        .sample_count = values.len,
        .center = center,
        .spread = spread,
        .minimum = minimum,
        .maximum = maximum,
    };
}

test "a summary is the mean and sample deviation and a draw stays inside the sample" {
    const summary = try summarize(&.{ 1, 3 });
    try std.testing.expectEqual(@as(u64, 2), summary.sample_count);
    try std.testing.expectApproxEqAbs(@as(f64, 2), summary.center, 1e-12);
    try std.testing.expectApproxEqAbs(@sqrt(2.0), summary.spread, 1e-12);
    try std.testing.expectEqual(@as(f64, 1), summary.minimum);
    try std.testing.expectEqual(@as(f64, 3), summary.maximum);
    try std.testing.expectEqual(@as(usize, 0), try empiricalIndex(0, 2));
    try std.testing.expectEqual(@as(usize, 1), try empiricalIndex(0.5, 2));
    try std.testing.expectEqual(@as(usize, 1), try empiricalIndex(0.999, 2));
    try std.testing.expectError(error.InvalidDraw, empiricalIndex(1, 2));
    try std.testing.expectError(error.NoObservations, summarize(&.{}));
}

test "a ratio of means divides the two centers" {
    try std.testing.expectApproxEqAbs(@as(f64, 1.5), try ratioOfMeans(&.{ 2, 4 }, &.{ 2, 2 }), 1e-12);
    try std.testing.expectError(error.NoObservations, ratioOfMeans(&.{}, &.{1}));
    try std.testing.expectError(error.NoObservations, ratioOfMeans(&.{1}, &.{}));
    try std.testing.expectError(error.InvalidMagnitude, ratioOfMeans(&.{ 1, 1 }, &.{ 1, -1 }));
}

test "a ratio spread is the delta-method standard error and the mark uses twice that spread" {
    try std.testing.expectEqual(@as(f64, 0.5), try ratioSpread(&.{ 2, 4 }, &.{ 2, 2 }));
    try std.testing.expectEqual(@as(f64, 0), try ratioSpread(&.{ 3, 3 }, &.{ 2, 2 }));
    try std.testing.expectEqual(@as(f64, 0), try ratioSpread(&.{4}, &.{2}));
    try std.testing.expectEqual(@as(f64, 0), try ratioOfMeans(&.{ 2, -2 }, &.{ 2, 2 }));
    try std.testing.expectEqual(@as(f64, 1), try ratioSpread(&.{ 2, -2 }, &.{ 2, 2 }));
    try std.testing.expectError(error.InvalidMagnitude, ratioSpread(&.{ 1, 1 }, &.{ 1, -1 }));
    try std.testing.expectEqual(@as(f64, 2), quantity_change_multiple);
    try std.testing.expect(!quantityMoved(1.5, 0.5, 1.5));
    try std.testing.expect(!quantityMoved(1.5, 0.5, 2.5));
    try std.testing.expect(quantityMoved(1.5, 0.5, 3));
    try std.testing.expect(!quantityMoved(2, 0, 2));
    try std.testing.expect(quantityMoved(2, 0, 3));
}

test "the other center is the cutoff and equality is not greater" {
    try std.testing.expectEqual(QuantityOrder.greater, orderOfCenters(6, 4));
    try std.testing.expectEqual(QuantityOrder.less, orderOfCenters(4, 6));
    try std.testing.expectEqual(QuantityOrder.equal, orderOfCenters(4, 4));
    try std.testing.expect(orderOfCenters(4, 4) != .greater);
}

test "large reads the size key and heavy reads the density key" {
    const measures = DescriptiveMeasures{ .size_key = "length", .density_key = "density" };
    try std.testing.expectEqualStrings("length", try keyForDescriptiveWord("large", measures));
    try std.testing.expectEqualStrings("length", try keyForDescriptiveWord(" LARGE ", measures));
    try std.testing.expectEqualStrings("density", try keyForDescriptiveWord("heavy", measures));
    try std.testing.expectEqualStrings("density", try keyForDescriptiveWord(" Heavy ", measures));
    try std.testing.expectError(error.UncheckedDescriptiveWord, keyForDescriptiveWord("small", measures));
    try std.testing.expectError(error.UncheckedDescriptiveWord, keyForDescriptiveWord("fast", measures));
    try std.testing.expectError(error.UncheckedDescriptiveWord, keyForDescriptiveWord("heavier", measures));
    try std.testing.expectError(error.UncheckedDescriptiveWord, keyForDescriptiveWord(" ", measures));
    const same = DescriptiveMeasures{ .size_key = "length", .density_key = "length" };
    try std.testing.expectError(error.MeasuresNotDistinct, keyForDescriptiveWord("large", same));
    try std.testing.expectError(error.UncheckedDescriptiveWord, keyForDescriptiveWord("fast", same));
}

test "a ratio-check result changes only when the stored outcome changes" {
    try std.testing.expect(!ratioResultChanged(null, null));
    try std.testing.expect(ratioResultChanged(null, .inside));
    try std.testing.expect(!ratioResultChanged(.inside, .inside));
    try std.testing.expect(ratioResultChanged(.inside, .outside));
    try std.testing.expect(!ratioResultChanged(.unchecked, .unchecked));
    try std.testing.expect(ratioResultChanged(.inside, .unchecked));
    try std.testing.expect(ratioResultChanged(.outside, null));
}
