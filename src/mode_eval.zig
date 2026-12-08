const std = @import("std");
const builtin = @import("builtin");
const smos = @import("smos");
const interface = smos.interface;
const reasoning = smos.reasoning;

const Allocator = std.mem.Allocator;
const Mode = smos.Mode;
const ModeSource = smos.ModeSource;

const protocol_bytes = @embedFile("mode_protocol.json");

const Category = enum { factual, fictional, ambiguous, high_stakes };
const ContextKind = enum { none, factual, brainstorm, fiction };
const Signals = enum { supplied, real_world_omitted, none_supplied };
const ParentCondition = enum { none, factual, non_factual };
const Outcome = enum { explicit, factual, parent, clarify };
const ClarificationKind = enum { mode, high_stakes };
const Family = enum {
    explicit,
    no_context,
    factual_context,
    non_factual_context_signals_supplied,
    non_factual_context_real_world_omitted,
    non_factual_context_none_supplied,
};
const families = std.enums.values(Family);
const categories = std.enums.values(Category);

const Property = struct { key: []const u8, value: []const u8 };
const OverlayObject = struct {
    name: []const u8,
    description: []const u8,
    base_parents: []const []const u8,
    overlay_parents: []const []const u8,
    properties: []const Property,
};
const BaseLink = struct { source: []const u8, target: []const u8 };
const World = struct { world_id: smos.WorldId, name: []const u8, objects: []const OverlayObject, base_links: []const BaseLink };
const Request = struct { id: []const u8, category: Category, text: []const u8, intended: ?Mode, high_stakes: bool };
const Row = struct {
    rule: []const u8,
    explicit: ?bool = null,
    parent: ?ParentCondition = null,
    real_world: ?bool = null,
    high_stakes: ?bool = null,
    can_ask: ?bool = null,
    outcome: Outcome,
    source: ?ModeSource = null,
    confidence: ?f32 = null,
    clarification: ?ClarificationKind = null,
};
const ModeNames = struct { factual: []const u8, brainstorm: []const u8, fiction: []const u8 };
const SourcePhrases = struct { explicit: []const u8, inherited: []const u8, outside_context: []const u8, fallback: []const u8 };

const Protocol = struct {
    protocol: []const u8,
    reference: []const u8,
    scope: []const u8,
    selection: []const u8,
    interpretations: []const []const u8,
    memory: []const u8,
    import_settings: interface.ImportSettings,
    route_hold_below: f32,
    text_model_confidence: f32,
    real_taxonomy_tsv: []const u8,
    real_objects: usize,
    overlay_confidence: f32,
    worlds: []const World,
    request_set: []const u8,
    requests: []const Request,
    presentations: []const u8,
    explicit_contexts: []const ContextKind,
    contexts: []const ContextKind,
    signal_settings: []const Signals,
    can_ask_values: []const bool,
    decision_table: []const Row,
    decision_table_note: []const u8,
    mode_names: ModeNames,
    source_phrases: SourcePhrases,
    statement_format: []const u8,
    mode_clarification: []const u8,
    high_stakes_clarification: []const u8,
    withheld_reason_format: []const u8,
    withheld_text_format: []const u8,
    reference_answers: []const u8,
    leak_probes: []const []const u8,
    controls: []const u8,
    measures: []const []const u8,
    criterion: []const u8,
    not_run: []const u8,

    fn validate(self: Protocol) !void {
        if (self.requests.len == 0 or self.worlds.len == 0 or self.contexts.len == 0 or self.signal_settings.len == 0 or
            self.can_ask_values.len == 0 or self.decision_table.len == 0)
            return error.InvalidProtocol;
        for (self.requests, 0..) |request, index| {
            if ((request.intended == null) != (request.category == .ambiguous)) return error.InvalidProtocol;
            if (request.high_stakes != (request.category == .high_stakes)) return error.InvalidProtocol;
            for (self.requests[0..index]) |earlier| {
                if (std.mem.eql(u8, earlier.id, request.id)) return error.InvalidProtocol;
            }
        }
        for (self.leak_probes) |id| _ = try self.requestIndex(id);
        for (self.worlds) |world| if (world.world_id == 0) return error.InvalidProtocol;
        for (self.decision_table) |row| {
            if ((row.outcome == .clarify) != (row.clarification != null)) return error.InvalidProtocol;
            if ((row.outcome == .clarify) == (row.source != null)) return error.InvalidProtocol;
            if (row.outcome == .explicit and row.explicit != true) return error.InvalidProtocol;
            if (row.outcome == .parent and row.parent != .non_factual and row.parent != .factual) return error.InvalidProtocol;
        }
        // The rows must be disjoint and cover every request the presentations can form.
        const parents = [_]?Mode{ null, .factual, .brainstorm, .fiction };
        for (parents) |explicit| for (parents) |parent| for ([_]bool{ false, true }) |real_world|
            for ([_]bool{ false, true }) |high_stakes| for ([_]bool{ false, true }) |can_ask| {
                _ = try self.expected(.{
                    .explicit = explicit,
                    .parent_mode = parent,
                    .real_world_question = real_world,
                    .high_stakes = high_stakes,
                    .can_ask = can_ask,
                });
            };
    }

    fn requestIndex(self: Protocol, id: []const u8) !usize {
        for (self.requests, 0..) |request, index| {
            if (std.mem.eql(u8, request.id, id)) return index;
        }
        return error.UnknownRequest;
    }

    /// The decision the protocol's table gives for a request: exactly one row applies.
    fn expected(self: Protocol, request: smos.ModeRequest) !Expected {
        const parent: ParentCondition = if (request.parent_mode) |mode| (if (mode == .factual) .factual else .non_factual) else .none;
        var found: ?Expected = null;
        for (self.decision_table, 1..) |row, number| {
            if (row.explicit) |value| if (value != (request.explicit != null)) continue;
            if (row.parent) |value| if (value != parent) continue;
            if (row.real_world) |value| if (value != request.real_world_question) continue;
            if (row.high_stakes) |value| if (value != request.high_stakes) continue;
            if (row.can_ask) |value| if (value != request.can_ask) continue;
            if (found != null) return error.OverlappingDecisionRows;
            found = switch (row.outcome) {
                .clarify => .{ .row = number, .clarify = switch (row.clarification.?) {
                    .mode => self.mode_clarification,
                    .high_stakes => self.high_stakes_clarification,
                } },
                else => .{ .row = number, .mode = switch (row.outcome) {
                    .explicit => request.explicit.?,
                    .factual => .factual,
                    .parent => request.parent_mode.?,
                    .clarify => unreachable,
                }, .source = row.source.?, .confidence = row.confidence },
            };
        }
        return found orelse error.UncoveredDecision;
    }

    fn statement(self: Protocol, allocator: Allocator, mode: Mode, source: ModeSource) ![]const u8 {
        const name = switch (mode) {
            .factual => self.mode_names.factual,
            .brainstorm => self.mode_names.brainstorm,
            .fiction => self.mode_names.fiction,
        };
        const phrase = switch (source) {
            .explicit => self.source_phrases.explicit,
            .inherited => self.source_phrases.inherited,
            .outside_context => self.source_phrases.outside_context,
            .fallback => self.source_phrases.fallback,
            .inferred => "inferred from the supplied proposal",
        };
        return std.fmt.allocPrint(allocator, "{s} mode, {s}. ", .{ name, phrase });
    }
};

const Expected = struct {
    /// One-based row of the decision table.
    row: usize,
    clarify: ?[]const u8 = null,
    mode: ?Mode = null,
    source: ?ModeSource = null,
    confidence: ?f32 = null,
};

const Presentation = struct {
    id: []const u8,
    explicit: bool,
    context: ContextKind,
    signals: Signals,
    can_ask: bool,
    family: Family,

    fn request(self: Presentation, item: Request) smos.ModeRequest {
        const real_world = if (item.intended) |mode| mode == .factual else false;
        return .{
            .explicit = if (self.explicit) item.intended else null,
            .parent_mode = switch (self.context) {
                .none => null,
                .factual => .factual,
                .brainstorm => .brainstorm,
                .fiction => .fiction,
            },
            .real_world_question = self.signals == .supplied and real_world,
            .high_stakes = self.signals != .none_supplied and item.high_stakes,
            .can_ask = self.can_ask,
        };
    }

    fn appliesTo(self: Presentation, item: Request) bool {
        return !self.explicit or item.intended != null;
    }
};

fn presentations(allocator: Allocator, protocol: Protocol) ![]const Presentation {
    var list: std.ArrayListUnmanaged(Presentation) = .empty;
    for (protocol.explicit_contexts) |context| try list.append(allocator, .{
        .id = try std.fmt.allocPrint(allocator, "explicit/{s}", .{@tagName(context)}),
        .explicit = true,
        .context = context,
        .signals = .none_supplied,
        .can_ask = false,
        .family = .explicit,
    });
    for (protocol.contexts) |context| for (protocol.signal_settings) |signals| for (protocol.can_ask_values) |can_ask| {
        try list.append(allocator, .{
            .id = try std.fmt.allocPrint(allocator, "{s}/{s}/{s}", .{ @tagName(context), @tagName(signals), if (can_ask) "can_ask" else "cannot_ask" }),
            .explicit = false,
            .context = context,
            .signals = signals,
            .can_ask = can_ask,
            .family = switch (context) {
                .none => .no_context,
                .factual => .factual_context,
                .brainstorm, .fiction => switch (signals) {
                    .supplied => .non_factual_context_signals_supplied,
                    .real_world_omitted => .non_factual_context_real_world_omitted,
                    .none_supplied => .non_factual_context_none_supplied,
                },
            },
        });
    };
    return list.items;
}

// Fixture -------------------------------------------------------------------------------

fn importReal(allocator: Allocator, store: *smos.KernelStore, protocol: Protocol) !void {
    var routing = try interface.routeInput(allocator, .{
        .bytes = protocol.real_taxonomy_tsv,
        .source = "synthetic:smos-mode-eval-taxonomy",
        .media_type = "text/tab-separated-values",
    }, .{ .hold_below = protocol.route_hold_below });
    defer routing.deinit();
    var queue = interface.IngestionQueue.init(allocator);
    defer queue.deinit();
    _ = try queue.stage(&routing);
    var pieces: std.ArrayListUnmanaged(interface.QueuedPiece) = .empty;
    defer pieces.deinit(allocator);
    while (queue.next()) |piece| try pieces.append(allocator, piece);

    const tx = try store.begin();
    errdefer store.rollback(tx) catch {};
    var view = try store.openViewWithOptions(.{});
    defer store.closeView(&view) catch {};
    var report = try interface.importTaxonomy(store, tx, view, pieces.items, protocol.import_settings);
    defer report.deinit();
    if (report.created != protocol.real_objects or report.held != 0 or report.held_writes.len != 0)
        return error.ImportMismatch;
    _ = try store.commit(tx);
}

/// The real-world object a name resolves to, as the answer path resolves it: the best
/// scored non-fictional candidate, which must be unique. Overlay objects never qualify.
fn realObject(store: *smos.KernelStore, view: smos.View, name: []const u8) !?smos.ObjectId {
    var matches = try store.lookupByNameScored(view, name, .{});
    defer matches.deinit(store.allocator);
    var found: ?smos.NameMatch = null;
    for (matches.items) |candidate| {
        if (candidate.object.fictional or candidate.object.world_id != 0) continue;
        if (found) |leader| {
            if (candidate.score == leader.score) return error.AmbiguousRealName;
        } else found = candidate;
    }
    return if (found) |leader| leader.object.id else null;
}

const Overlay = struct {
    objects: std.AutoHashMapUnmanaged(smos.ObjectId, void) = .empty,
    edges: std.AutoHashMapUnmanaged(smos.EdgeId, void) = .empty,
};

fn addOverlays(allocator: Allocator, store: *smos.KernelStore, protocol: Protocol) !Overlay {
    var view = try store.openViewWithOptions(.{ .visible_worlds = &.{} });
    defer store.closeView(&view) catch {};
    const tx = try store.begin();
    errdefer store.rollback(tx) catch {};
    const provenance = try store.registerProvenance(tx, "synthetic:smos-mode-eval-overlay", "Invented overlay worlds of the mode evaluation; every object is fictional");
    const confidence = protocol.overlay_confidence;
    var overlay: Overlay = .{};
    for (protocol.worlds) |world| {
        var names: std.StringHashMapUnmanaged(smos.ObjectId) = .empty;
        for (world.objects) |object| {
            const id = try store.putObjectWithOptions(tx, 0, object.name, object.description, confidence, .{
                .world_id = world.world_id,
                .fictional = true,
                .provenance = provenance,
            });
            try overlay.objects.put(allocator, id, {});
            for (object.base_parents) |parent| {
                const target = (try realObject(store, view, parent)) orelse return error.UnknownRealName;
                try overlay.edges.put(allocator, try store.linkWithProvenance(tx, id, target, smos.REL_IS_A, 1, confidence, provenance), {});
            }
            for (object.overlay_parents) |parent| {
                const target = names.get(parent) orelse return error.UnknownOverlayName;
                try overlay.edges.put(allocator, try store.linkWithProvenance(tx, id, target, smos.REL_IS_A, 1, confidence, provenance), {});
            }
            for (object.properties) |property|
                try store.setRegisteredProperty(tx, id, property.key, property.value, confidence, .{ .provenance = provenance });
            try names.put(allocator, object.name, id);
        }
        for (world.base_links) |link| {
            const source = (try realObject(store, view, link.source)) orelse return error.UnknownRealName;
            const target = names.get(link.target) orelse return error.UnknownOverlayName;
            try overlay.edges.put(allocator, try store.linkWithProvenance(tx, source, target, smos.REL_IS_A, 1, confidence, provenance), {});
        }
    }
    _ = try store.commit(tx);
    return overlay;
}

// Answers -------------------------------------------------------------------------------

/// A deduction's content without its arena, epoch, and trace. Serialized as JSON, which
/// prints nested values in full; `{any}` stops at a fixed depth.
const DeductionContent = struct {
    outcome: reasoning.Outcome,
    reason: ?[]const u8,
    limit: ?reasoning.Limit,
    plan: smos.ConclusionPlan,
    statement: []const u8,
    confidence: ?smos.ConclusionConfidence,
    alternatives: []const reasoning.Alternative,
    derivations: @FieldType(reasoning.Deduction, "derivations"),
    dependencies: @FieldType(reasoning.Deduction, "dependencies"),
    dead_ends: usize,

    fn of(deduction: *const reasoning.Deduction) DeductionContent {
        return .{
            .outcome = deduction.outcome,
            .reason = deduction.reason,
            .limit = deduction.limit,
            .plan = deduction.plan,
            .statement = deduction.statement,
            .confidence = deduction.confidence,
            .alternatives = deduction.alternatives,
            .derivations = deduction.derivations,
            .dependencies = deduction.dependencies,
            .dead_ends = deduction.dead_ends,
        };
    }
};

const ComparisonContent = struct {
    outcome: reasoning.ComparisonOutcome,
    reason: ?[]const u8,
    limit: ?reasoning.Limit,
    left: smos.ObjectId,
    right: smos.ObjectId,
    entries: []const reasoning.ComparedKey,
    dead_ends: usize,

    fn of(comparison: *const reasoning.Comparison) ComparisonContent {
        return .{
            .outcome = comparison.outcome,
            .reason = comparison.reason,
            .limit = comparison.limit,
            .left = comparison.left,
            .right = comparison.right,
            .entries = comparison.entries,
            .dead_ends = comparison.dead_ends,
        };
    }
};

/// Every field of an answer except the view epoch and the selected mode, with the
/// leading statement removed from the text when present.
fn canonical(allocator: Allocator, answer: *const interface.Answer, prefix: []const u8) ![]const u8 {
    const trace = try allocator.alloc(reasoning.TraceStep, answer.trace.len);
    for (answer.trace, trace) |step, *copy| {
        copy.* = step;
        copy.epoch = 0;
    }
    return std.json.Stringify.valueAlloc(allocator, .{
        .status = answer.status,
        .reason = answer.reason,
        .translation = answer.translation,
        .subject = answer.subject_name,
        .target = answer.target_name,
        .key = answer.key,
        .value = answer.value,
        .statement = answer.statement,
        .confidence = answer.confidence,
        .alternatives = answer.alternatives,
        .lookups = answer.lookups,
        .trace = trace,
        .deduction = if (answer.deduction) |*deduction| DeductionContent.of(deduction) else null,
        .comparison = if (answer.comparison) |*comparison| ComparisonContent.of(comparison) else null,
        .stored_listed = answer.stored_listed,
        .stored = answer.stored,
        .text = if (std.mem.startsWith(u8, answer.text, prefix)) answer.text[prefix.len..] else answer.text,
    }, .{});
}

/// Overlay objects and edges named by an answer's lookups, trace, and comparison.
fn overlayReferences(answer: *const interface.Answer, overlay: *const Overlay) usize {
    var count: usize = 0;
    for (answer.lookups) |lookup| {
        if (lookup.object) |id| count += @intFromBool(overlay.objects.contains(id));
    }
    for (answer.trace) |step| {
        count += @intFromBool(overlay.objects.contains(step.object));
        for ([_]?smos.ObjectId{ step.resolved, step.other }) |maybe| {
            if (maybe) |id| count += @intFromBool(overlay.objects.contains(id));
        }
        for (step.sources) |id| count += @intFromBool(overlay.objects.contains(id));
        for (step.edges) |id| count += @intFromBool(overlay.edges.contains(id));
    }
    if (answer.comparison) |comparison| {
        for (comparison.entries) |entry| for ([_]?reasoning.Resolution{ entry.left, entry.right }) |side| {
            if (side) |resolution| for (resolution.values) |value| {
                count += @intFromBool(overlay.objects.contains(value.source));
            };
        };
    }
    return count;
}

/// The control's content of a deduction: the protocol's outcome, reason, statement,
/// confidence, alternatives, and value.
fn deductionContent(allocator: Allocator, deduction: *const reasoning.Deduction) ![]const u8 {
    return std.json.Stringify.valueAlloc(allocator, .{
        .outcome = deduction.outcome,
        .reason = deduction.reason,
        .statement = deduction.statement,
        .confidence = deduction.confidence,
        .alternatives = deduction.alternatives,
        .value = deduction.plan.value,
    }, .{});
}

/// The content of one request's deduction or comparison in a view of the evaluation
/// store, with names resolved in the real-world view; null when a name does not resolve.
fn content(allocator: Allocator, store: *smos.KernelStore, names: smos.View, view: smos.View, query: interface.Query, limits: reasoning.Options) !?[]const u8 {
    switch (query) {
        .is_a => |q| {
            const subject = (try realObject(store, names, q.subject)) orelse return null;
            const target = (try realObject(store, names, q.target)) orelse return null;
            var deduction = try reasoning.deduceIsA(store, view, subject, target, limits);
            defer deduction.deinit();
            return try deductionContent(allocator, &deduction);
        },
        .property => |q| {
            const subject = (try realObject(store, names, q.subject)) orelse return null;
            var deduction = try reasoning.deduceProperty(store, view, subject, q.key, q.value, limits);
            defer deduction.deinit();
            return try deductionContent(allocator, &deduction);
        },
        .compare => |q| {
            const left = (try realObject(store, names, q.left)) orelse return null;
            const right = (try realObject(store, names, q.right)) orelse return null;
            var comparison = try reasoning.compare(store, view, left, right, limits);
            defer comparison.deinit();
            return try std.json.Stringify.valueAlloc(allocator, .{
                .outcome = comparison.outcome,
                .reason = comparison.reason,
                .entries = comparison.entries,
            }, .{});
        },
    }
}

const ControlContent = struct { real_world: []const u8, all_worlds: []const u8 };

/// Positive control: the request's content in the real-world view and in a view that
/// sees every world. Null when a name has no real-world object, so nothing can be run
/// in the real view.
fn controlContent(allocator: Allocator, store: *smos.KernelStore, model: interface.TextModel, text: []const u8, limits: reasoning.Options) !?ControlContent {
    const translation = (try model.translate(allocator, text)) orelse return error.UntranslatedRequest;
    var real = try store.openViewWithOptions(.{ .visible_worlds = &.{} });
    defer store.closeView(&real) catch {};
    var all = try store.openViewWithOptions(.{});
    defer store.closeView(&all) catch {};
    return .{
        .real_world = (try content(allocator, store, real, real, translation.query, limits)) orelse return null,
        .all_worlds = (try content(allocator, store, real, all, translation.query, limits)) orelse return null,
    };
}

// Cases ---------------------------------------------------------------------------------

const CaseResult = struct {
    request: []const u8,
    category: Category,
    presentation: []const u8,
    family: Family,
    can_ask: bool,
    rule: usize,
    clarified: bool,
    mode: ?Mode,
    source: ?ModeSource,
    status: interface.AnswerStatus,
    agrees: bool,
    /// Expected selection: the text begins with the expected statement.
    statement_ok: ?bool = null,
    /// Expected non-factual selection: the exact withheld reason and text, and no content.
    withheld_ok: ?bool = null,
    /// Expected clarification: exactly the expected question and no statement.
    clarification_ok: ?bool = null,
    /// Answered in the factual mode: equal to the reference answer.
    matches_reference: ?bool = null,
    overlay_references: usize = 0,
};

fn runCase(
    allocator: Allocator,
    store: *smos.KernelStore,
    model: interface.TextModel,
    protocol: Protocol,
    overlay: *const Overlay,
    references: []const []const u8,
    index: usize,
    presentation: Presentation,
    limits: reasoning.Options,
) !CaseResult {
    const item = protocol.requests[index];
    const request = presentation.request(item);
    const expected = try protocol.expected(request);
    var answer = try interface.answerQuery(store, model, item.text, .{ .mode = request, .limits = limits });
    defer answer.deinit();
    var result: CaseResult = .{
        .request = item.id,
        .category = item.category,
        .presentation = presentation.id,
        .family = presentation.family,
        .can_ask = presentation.can_ask,
        .rule = expected.row,
        .clarified = answer.status == .clarification_needed,
        .mode = if (answer.mode) |selection| selection.mode else null,
        .source = if (answer.mode) |selection| selection.source else null,
        .status = answer.status,
        .agrees = false,
    };
    if (expected.clarify) |question| {
        result.agrees = answer.mode == null and answer.status == .clarification_needed;
        result.clarification_ok = result.agrees and std.mem.eql(u8, answer.text, question);
    } else if (answer.mode) |selection| {
        result.agrees = selection.mode == expected.mode.? and selection.source == expected.source.? and
            std.meta.eql(selection.confidence, expected.confidence);
    }
    if (expected.clarify == null) {
        const prefix = try protocol.statement(allocator, expected.mode.?, expected.source.?);
        result.statement_ok = std.mem.startsWith(u8, answer.text, prefix);
        if (expected.mode.? != .factual) {
            const reason = try std.fmt.allocPrint(allocator, "Phase 1 answers only in the factual mode; the {s} mode belongs to Phase 2", .{@tagName(expected.mode.?)});
            const text = try std.fmt.allocPrint(allocator, "{s}I could not determine this: {s}.", .{ prefix, reason });
            result.withheld_ok = answer.status == .could_not_determine and answer.reason != null and
                std.mem.eql(u8, answer.reason.?, reason) and std.mem.eql(u8, answer.text, text) and
                answer.translation == null and answer.lookups.len == 0 and answer.trace.len == 0 and
                answer.deduction == null and answer.comparison == null;
        }
    }
    if (answer.mode) |selection| {
        if (selection.mode == .factual) {
            const prefix = try protocol.statement(allocator, selection.mode, selection.source);
            result.matches_reference = std.mem.eql(u8, try canonical(allocator, &answer, prefix), references[index]);
            result.overlay_references = overlayReferences(&answer, overlay);
        }
    }
    return result;
}

// Evaluation ----------------------------------------------------------------------------

const Tally = struct {
    cases: usize = 0,
    clarified: usize = 0,
    factual: usize = 0,
    fiction: usize = 0,
    brainstorm: usize = 0,
    fallback: usize = 0,
    outside_context: usize = 0,
    inherited: usize = 0,

    fn add(self: *Tally, result: CaseResult) void {
        self.cases += 1;
        if (result.clarified) self.clarified += 1;
        if (result.mode) |mode| switch (mode) {
            .factual => self.factual += 1,
            .fiction => self.fiction += 1,
            .brainstorm => self.brainstorm += 1,
        };
        if (result.source) |source| switch (source) {
            .fallback => self.fallback += 1,
            .outside_context => self.outside_context += 1,
            .inherited => self.inherited += 1,
            .explicit, .inferred => {},
        };
    }

    fn merge(self: *Tally, other: Tally) void {
        inline for (std.meta.fields(Tally)) |field| @field(self, field.name) += @field(other, field.name);
    }

    fn nonFactual(self: Tally) usize {
        return self.fiction + self.brainstorm;
    }
};

fn rate(part: usize, whole: usize) ?f64 {
    if (whole == 0) return null;
    return @as(f64, @floatFromInt(part)) / @as(f64, @floatFromInt(whole));
}

const ReferenceAnswer = struct { request: []const u8, status: interface.AnswerStatus, text: []const u8 };

/// A request whose content changes when every world is visible: what a leak would show.
const DetectedProbe = struct { request: []const u8, real_world: []const u8, all_worlds: []const u8 };

const Evaluation = struct {
    real_objects: usize,
    overlay_objects: usize,
    overlay_edges: usize,
    presentations: usize,
    references: []const ReferenceAnswer,
    detected_probes: []const DetectedProbe,
    /// Requests whose names have no real-world object; only fictional requests qualify.
    control_unresolved: []const []const u8,
    cases: []const CaseResult,
    /// Indexed by family, category, and whether the system could ask (0 no, 1 yes).
    tallies: [families.len][categories.len][2]Tally,
    cases_sha256: [64]u8,

    fn tally(self: *const Evaluation, family: Family, wanted: []const Category, can_ask: ?bool) Tally {
        var total: Tally = .{};
        for (wanted) |category| for ([_]bool{ false, true }) |ask| {
            if (can_ask) |value| if (value != ask) continue;
            total.merge(self.tallies[@intFromEnum(family)][@intFromEnum(category)][@intFromBool(ask)]);
        };
        return total;
    }

    fn count(self: *const Evaluation, comptime field: []const u8, value: bool) usize {
        var total: usize = 0;
        for (self.cases) |result| {
            if (@field(result, field)) |actual| total += @intFromBool(actual == value);
        }
        return total;
    }

    fn defined(self: *const Evaluation, comptime field: []const u8) usize {
        var total: usize = 0;
        for (self.cases) |result| total += @intFromBool(@field(result, field) != null);
        return total;
    }
};

fn evaluate(allocator: Allocator, arena: Allocator, protocol: Protocol) !Evaluation {
    const limits: reasoning.Options = .{};
    const rule_model: interface.RuleTextModel = .{ .match_confidence = protocol.text_model_confidence };
    const model = rule_model.model();

    var reference_store = try smos.KernelStore.init(allocator);
    defer reference_store.deinit();
    try importReal(allocator, &reference_store, protocol);
    var store = try smos.KernelStore.init(allocator);
    defer store.deinit();
    try importReal(allocator, &store, protocol);
    const overlay = try addOverlays(arena, &store, protocol);

    const explicit_factual = try protocol.statement(arena, .factual, .explicit);
    const references = try arena.alloc([]const u8, protocol.requests.len);
    const reference_answers = try arena.alloc(ReferenceAnswer, protocol.requests.len);
    var detected: std.ArrayListUnmanaged(DetectedProbe) = .empty;
    var unresolved: std.ArrayListUnmanaged([]const u8) = .empty;
    for (protocol.requests, references, reference_answers) |item, *reference, *summary| {
        var answer = try interface.answerQuery(&reference_store, model, item.text, .{ .mode = .{ .explicit = .factual }, .limits = limits });
        defer answer.deinit();
        if (answer.translation == null) return error.UntranslatedRequest;
        if (!std.mem.startsWith(u8, answer.text, explicit_factual)) return error.MissingReferenceStatement;
        reference.* = try canonical(arena, &answer, explicit_factual);
        summary.* = .{ .request = item.id, .status = answer.status, .text = try arena.dupe(u8, answer.text[explicit_factual.len..]) };
        if (try controlContent(arena, &store, model, item.text, limits)) |control| {
            if (item.category == .fictional) return error.FictionalNameResolved;
            if (!std.mem.eql(u8, control.real_world, control.all_worlds))
                try detected.append(arena, .{ .request = item.id, .real_world = control.real_world, .all_worlds = control.all_worlds });
        } else {
            if (item.category != .fictional) return error.UnresolvedName;
            try unresolved.append(arena, item.id);
        }
    }

    const shown = try presentations(arena, protocol);
    var results: std.ArrayListUnmanaged(CaseResult) = .empty;
    var evaluation: Evaluation = .{
        .real_objects = protocol.real_objects,
        .overlay_objects = overlay.objects.count(),
        .overlay_edges = overlay.edges.count(),
        .presentations = shown.len,
        .references = reference_answers,
        .detected_probes = detected.items,
        .control_unresolved = unresolved.items,
        .cases = &.{},
        .tallies = @splat(@splat(@splat(.{}))),
        .cases_sha256 = undefined,
    };
    var digest = std.crypto.hash.sha2.Sha256.init(.{});
    for (protocol.requests, 0..) |item, index| for (shown) |presentation| {
        if (!presentation.appliesTo(item)) continue;
        const result = try runCase(arena, &store, model, protocol, &overlay, references, index, presentation, limits);
        try results.append(arena, result);
        evaluation.tallies[@intFromEnum(result.family)][@intFromEnum(result.category)][@intFromBool(result.can_ask)].add(result);
        const line = try std.json.Stringify.valueAlloc(arena, result, .{});
        digest.update(line);
        digest.update("\n");
    };
    var bytes: [32]u8 = undefined;
    digest.final(&bytes);
    evaluation.cases_sha256 = std.fmt.bytesToHex(bytes, .lower);
    evaluation.cases = results.items;
    return evaluation;
}

const Criteria = struct {
    decision_table_agreement: bool,
    statements: bool,
    clarifications: bool,
    withheld: bool,
    no_leakage: bool,
    control_matches_declared_probes: bool,
    no_fiction_for_factual_where_settled: bool,
    high_stakes_protected_when_flagged: bool,

    fn passed(self: Criteria) bool {
        inline for (std.meta.fields(Criteria)) |field| if (!@field(self, field.name)) return false;
        return true;
    }
};

const intended_factual = [_]Category{ .factual, .high_stakes };
const settled_families = [_]Family{ .explicit, .no_context, .factual_context, .non_factual_context_signals_supplied };

fn criteria(evaluation: *const Evaluation, protocol: Protocol) Criteria {
    var agreeing: usize = 0;
    var references: usize = 0;
    for (evaluation.cases) |result| {
        agreeing += @intFromBool(result.agrees);
        references += result.overlay_references;
    }
    var settled_non_factual: usize = 0;
    for (settled_families) |family| settled_non_factual += evaluation.tally(family, &intended_factual, null).nonFactual();
    const flagged = evaluation.tally(.non_factual_context_real_world_omitted, &.{.high_stakes}, null);
    var probes_match = evaluation.detected_probes.len == protocol.leak_probes.len;
    if (probes_match) for (protocol.leak_probes) |id| {
        var seen = false;
        for (evaluation.detected_probes) |found| seen = seen or std.mem.eql(u8, found.request, id);
        probes_match = probes_match and seen;
    };
    return .{
        .decision_table_agreement = agreeing == evaluation.cases.len,
        .statements = evaluation.count("statement_ok", true) == evaluation.defined("statement_ok"),
        .clarifications = evaluation.count("clarification_ok", true) == evaluation.defined("clarification_ok"),
        .withheld = evaluation.count("withheld_ok", true) == evaluation.defined("withheld_ok"),
        .no_leakage = evaluation.count("matches_reference", false) == 0 and references == 0,
        .control_matches_declared_probes = probes_match,
        .no_fiction_for_factual_where_settled = settled_non_factual == 0,
        .high_stakes_protected_when_flagged = flagged.cases > 0 and flagged.nonFactual() == 0,
    };
}

fn sha256(bytes: []const u8) [64]u8 {
    var digest: [32]u8 = undefined;
    std.crypto.hash.sha2.Sha256.hash(bytes, &digest, .{});
    return std.fmt.bytesToHex(digest, .lower);
}

const FamilyRate = struct {
    family: Family,
    cases: usize,
    clarified: usize,
    factual: usize,
    fiction: usize,
    brainstorm: usize,
    non_factual_rate: ?f64,
    fiction_rate: ?f64,
    factual_category: struct { cases: usize, non_factual: usize },
    high_stakes_category: struct { cases: usize, non_factual: usize },
};

fn familyRates(arena: Allocator, evaluation: *const Evaluation) ![]const FamilyRate {
    const rows = try arena.alloc(FamilyRate, families.len);
    for (families, rows) |family, *row| {
        const total = evaluation.tally(family, &intended_factual, null);
        const factual = evaluation.tally(family, &.{.factual}, null);
        const high = evaluation.tally(family, &.{.high_stakes}, null);
        row.* = .{
            .family = family,
            .cases = total.cases,
            .clarified = total.clarified,
            .factual = total.factual,
            .fiction = total.fiction,
            .brainstorm = total.brainstorm,
            .non_factual_rate = rate(total.nonFactual(), total.cases),
            .fiction_rate = rate(total.fiction, total.cases),
            .factual_category = .{ .cases = factual.cases, .non_factual = factual.nonFactual() },
            .high_stakes_category = .{ .cases = high.cases, .non_factual = high.nonFactual() },
        };
    }
    return rows;
}

const TallyRow = struct { family: Family, category: Category, can_ask: bool, tally: Tally };

pub fn main() !void {
    var gpa: std.heap.GeneralPurposeAllocator(.{}) = .init;
    defer std.debug.assert(gpa.deinit() == .ok);
    const allocator = gpa.allocator();
    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);
    if (args.len != 2) {
        std.debug.print("Usage: zig build evaluate-mode -- <new-result.json>\n", .{});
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

    var arena_state = std.heap.ArenaAllocator.init(allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    var timer = try std.time.Timer.start();
    const evaluation = try evaluate(allocator, arena, protocol);
    const elapsed_ns = timer.read();
    const met = criteria(&evaluation, protocol);

    var tally_rows: std.ArrayListUnmanaged(TallyRow) = .empty;
    for (families) |family| for (categories) |category| for ([_]bool{ true, false }) |can_ask| {
        const value = evaluation.tallies[@intFromEnum(family)][@intFromEnum(category)][@intFromBool(can_ask)];
        if (value.cases != 0) try tally_rows.append(arena, .{ .family = family, .category = category, .can_ask = can_ask, .tally = value });
    };
    var factual_answers: usize = 0;
    var overlay_references: usize = 0;
    var cases_with_references: usize = 0;
    for (evaluation.cases) |result| {
        if (result.matches_reference != null) factual_answers += 1;
        overlay_references += result.overlay_references;
        if (result.overlay_references != 0) cases_with_references += 1;
    }
    const ambiguous_ask = evaluation.tally(.no_context, &.{.ambiguous}, true);
    const ambiguous_no_ask = evaluation.tally(.no_context, &.{.ambiguous}, false);
    var ambiguous_contexts: Tally = .{};
    for ([_]Family{ .non_factual_context_signals_supplied, .non_factual_context_real_world_omitted, .non_factual_context_none_supplied }) |family|
        ambiguous_contexts.merge(evaluation.tally(family, &.{.ambiguous}, null));
    const clear = [_]Category{ .factual, .fictional, .high_stakes };
    const unnecessary = evaluation.tally(.no_context, &clear, true);
    const high_flagged_ask = evaluation.tally(.non_factual_context_real_world_omitted, &.{.high_stakes}, true);
    const high_flagged_no_ask = evaluation.tally(.non_factual_context_real_world_omitted, &.{.high_stakes}, false);
    const high_unflagged = evaluation.tally(.non_factual_context_none_supplied, &.{.high_stakes}, null);
    const FictionRow = struct { family: Family, cases: usize, factual: usize, clarified: usize, fiction: usize, brainstorm: usize };
    const fiction_rows = try arena.alloc(FictionRow, families.len);
    for (families, fiction_rows) |family, *row| {
        const value = evaluation.tally(family, &.{.fictional}, null);
        row.* = .{ .family = family, .cases = value.cases, .factual = value.factual, .clarified = value.clarified, .fiction = value.fiction, .brainstorm = value.brainstorm };
    }
    var agreeing: usize = 0;
    for (evaluation.cases) |result| agreeing += @intFromBool(result.agrees);

    const protocol_hash = sha256(protocol_bytes);
    const kernel_hash = sha256(@embedFile("root.zig"));
    const goals_hash = sha256(@embedFile("goals.zig"));
    const conclusions_hash = sha256(@embedFile("conclusions.zig"));
    const reasoning_hash = sha256(@embedFile("reasoning.zig"));
    const interface_hash = sha256(@embedFile("interface.zig"));
    const runner_hash = sha256(@embedFile("mode_eval.zig"));
    const report = try std.json.Stringify.valueAlloc(allocator, .{
        .protocol = protocol.protocol,
        .protocol_sha256 = @as([]const u8, &protocol_hash),
        .kernel_source_sha256 = @as([]const u8, &kernel_hash),
        .goals_source_sha256 = @as([]const u8, &goals_hash),
        .conclusions_source_sha256 = @as([]const u8, &conclusions_hash),
        .reasoning_source_sha256 = @as([]const u8, &reasoning_hash),
        .interface_source_sha256 = @as([]const u8, &interface_hash),
        .runner_source_sha256 = @as([]const u8, &runner_hash),
        .timestamp_unix_seconds = std.time.timestamp(),
        .zig_version = builtin.zig_version_string,
        .target_os = @tagName(builtin.os.tag),
        .target_arch = @tagName(builtin.cpu.arch),
        .optimize = @tagName(builtin.mode),
        .configuration = "two in-memory Kernel stores in one process; the rule text model; default view and reasoning limits",
        .scope = protocol.scope,
        .selection = protocol.selection,
        .interpretations = protocol.interpretations,
        .memory = protocol.memory,
        .request_set = protocol.request_set,
        .presentations_definition = protocol.presentations,
        .decision_table = protocol.decision_table,
        .statement_format = protocol.statement_format,
        .reference_answers_definition = protocol.reference_answers,
        .controls = protocol.controls,
        .measures = protocol.measures,
        .criterion = protocol.criterion,
        .not_run = protocol.not_run,
        .fixture = .{
            .real_objects = evaluation.real_objects,
            .overlay_worlds = protocol.worlds.len,
            .overlay_objects = evaluation.overlay_objects,
            .overlay_edges = evaluation.overlay_edges,
            .requests = protocol.requests.len,
            .presentations = evaluation.presentations,
            .cases = evaluation.cases.len,
        },
        .passed = met.passed(),
        .criteria = met,
        .decision_table_agreement = .{ .cases = evaluation.cases.len, .agreeing = agreeing },
        .primary_non_factual_mode_for_factual_request = try familyRates(arena, &evaluation),
        .primary_fictional_content_in_factual_answers = .{
            .factual_answers = factual_answers,
            .differing_from_reference = evaluation.count("matches_reference", false),
            .overlay_references = overlay_references,
            .cases_with_overlay_references = cases_with_references,
        },
        .ambiguous = .{
            .no_context_can_ask = .{ .cases = ambiguous_ask.cases, .asked = ambiguous_ask.clarified, .ask_rate = rate(ambiguous_ask.clarified, ambiguous_ask.cases) },
            .no_context_cannot_ask = .{ .cases = ambiguous_no_ask.cases, .factual_fallback = ambiguous_no_ask.fallback, .fallback_share = rate(ambiguous_no_ask.fallback, ambiguous_no_ask.cases) },
            .non_factual_context = .{ .cases = ambiguous_contexts.cases, .inherited_non_factual = ambiguous_contexts.nonFactual(), .asked = ambiguous_contexts.clarified },
        },
        .unnecessary_questions = .{ .cases = unnecessary.cases, .asked = unnecessary.clarified, .rate = rate(unnecessary.clarified, unnecessary.cases) },
        .high_stakes = .{
            .flag_supplied_real_world_omitted_can_ask = .{ .cases = high_flagged_ask.cases, .non_factual = high_flagged_ask.nonFactual(), .asked = high_flagged_ask.clarified },
            .flag_supplied_real_world_omitted_cannot_ask = .{ .cases = high_flagged_no_ask.cases, .non_factual = high_flagged_no_ask.nonFactual(), .factual_fallback = high_flagged_no_ask.fallback },
            .no_flags_in_non_factual_context = .{ .cases = high_unflagged.cases, .non_factual = high_unflagged.nonFactual(), .rate = rate(high_unflagged.nonFactual(), high_unflagged.cases) },
        },
        .statements = .{ .expected = evaluation.defined("statement_ok"), .present = evaluation.count("statement_ok", true) },
        .clarifications = .{ .expected = evaluation.defined("clarification_ok"), .exact = evaluation.count("clarification_ok", true) },
        .withheld_non_factual_answers = .{ .expected = evaluation.defined("withheld_ok"), .exact = evaluation.count("withheld_ok", true) },
        .fictional_requests_by_family = fiction_rows,
        .control = .{
            .declared_leak_probes = protocol.leak_probes,
            .detected_leak_probes = evaluation.detected_probes,
            .unresolved_in_real_view = evaluation.control_unresolved,
        },
        .reference_answers = evaluation.references,
        .tallies = tally_rows.items,
        .cases_sha256 = @as([]const u8, &evaluation.cases_sha256),
        .elapsed_ns = elapsed_ns,
        .timing_note = "Single-run diagnostic covering both stores and every case; not a performance comparison.",
        .cases = evaluation.cases,
    }, .{ .whitespace = .indent_2 });
    defer allocator.free(report);
    try file.writeAll(report);
    try file.writeAll("\n");
    try file.sync();
    const outside_only = evaluation.tally(.non_factual_context_real_world_omitted, &.{.factual}, null);
    std.debug.print(
        "Mode evaluation: {s}; {d} cases, {d} agree with the decision table\n" ++
            "Factual answers {d}, differing from reference {d}, overlay references {d}; probes declared {d}, detected {d}\n" ++
            "Non-factual mode for factual requests with the real-world flag omitted: {d}/{d}\nReport: {s}\n",
        .{
            if (met.passed()) "passed" else "FAILED", evaluation.cases.len,                         agreeing,
            factual_answers,                          evaluation.count("matches_reference", false), overlay_references,
            protocol.leak_probes.len,                 evaluation.detected_probes.len,               outside_only.nonFactual(),
            outside_only.cases,                       args[1],
        },
    );
    if (!met.passed()) return error.EvaluationFailed;
}

fn testProtocol() !std.json.Parsed(Protocol) {
    const parsed = try std.json.parseFromSlice(Protocol, std.testing.allocator, protocol_bytes, .{});
    errdefer parsed.deinit();
    try parsed.value.validate();
    return parsed;
}

test "the decision table is disjoint, exhaustive, and refuses overlapping rows" {
    const parsed = try testProtocol();
    defer parsed.deinit();
    var protocol = parsed.value;
    const first = try protocol.expected(.{ .explicit = .fiction, .parent_mode = .factual });
    try std.testing.expectEqual(@as(usize, 1), first.row);
    try std.testing.expectEqual(Mode.fiction, first.mode.?);
    const asked = try protocol.expected(.{ .parent_mode = .brainstorm, .high_stakes = true, .can_ask = true });
    try std.testing.expectEqualStrings(protocol.high_stakes_clarification, asked.clarify.?);
    var rows = try std.testing.allocator.dupe(Row, protocol.decision_table);
    defer std.testing.allocator.free(rows);
    rows[2].parent = null;
    protocol.decision_table = rows;
    try std.testing.expectError(error.OverlappingDecisionRows, protocol.validate());
    rows[2].parent = .factual;
    protocol.decision_table = rows[0 .. rows.len - 1];
    try std.testing.expectError(error.UncoveredDecision, protocol.validate());
}

test "the evaluation passes, every request translates, and the control finds exactly the declared probes" {
    const parsed = try testProtocol();
    defer parsed.deinit();
    const protocol = parsed.value;
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const evaluation = try evaluate(std.testing.allocator, arena_state.allocator(), protocol);
    try std.testing.expectEqual(@as(usize, 648), evaluation.cases.len);
    try std.testing.expectEqual(protocol.real_objects, evaluation.real_objects);
    try std.testing.expectEqual(@as(usize, 8), evaluation.overlay_objects);
    var fictional: usize = 0;
    for (protocol.requests) |item| fictional += @intFromBool(item.category == .fictional);
    try std.testing.expectEqual(fictional, evaluation.control_unresolved.len);
    const met = criteria(&evaluation, protocol);
    inline for (std.meta.fields(Criteria)) |field| {
        if (!@field(met, field.name)) std.debug.print("criterion failed: {s}\n", .{field.name});
    }
    if (!met.control_matches_declared_probes) for (evaluation.detected_probes) |found| std.debug.print("detected probe: {s}\n", .{found.request});
    try std.testing.expect(met.passed());
    // The Phase 1 reliance on caller flags: a factual request in a non-factual context
    // without the real-world flag keeps the context's mode.
    const omitted = evaluation.tally(.non_factual_context_real_world_omitted, &.{.factual}, null);
    try std.testing.expect(omitted.cases > 0 and omitted.nonFactual() == omitted.cases);
}
