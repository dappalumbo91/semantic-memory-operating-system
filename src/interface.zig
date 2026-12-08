//! The interface layer (Sections 11.9, 11.17, 11.18, and 11.29): rule-based
//! Screens 1 and 2 of the Input Allocator with the holding channel, Screen 3 name
//! and label matching, one-step definition-and-function selection among tied senses,
//! an ingestion queue, one import adapter for a taxonomy with name-based
//! entity resolution, and a replaceable text model for query translation and
//! generation. Routing and sense matching never write to memory. The import adapter
//! stages its writes in the caller's transaction through the Kernel's API, and
//! answering a question only reads.
const std = @import("std");
const smos = @import("root.zig");
const reasoning = @import("reasoning.zig");
const goals = @import("goals.zig");

const Allocator = std.mem.Allocator;
const KernelStore = smos.KernelStore;
const ObjectId = smos.ObjectId;
const ProvenanceId = smos.ProvenanceId;

// Input Allocator types (Section 11.17) -----------------------------------------------

pub const Modality = enum { text, tabular, code, image, audio, unknown };
pub const Structure = enum { structured, unstructured, not_assessed };
/// The trust level of the item's source as declared by the caller. Routing records it
/// and never raises it.
pub const SourceTrust = enum { unknown, unverified, verified };
pub const TableFormat = enum { tsv, csv };
/// Phase 1 channels: the taxonomy import adapter, the text model's query translation,
/// and the holding channel for review.
pub const Channel = enum { taxonomy_import, text_query, holding };
pub const Granularity = enum { item, header, row, heading, sentence };
/// Dispatch order of the ingestion queue: lower values are dispatched first.
pub const Priority = enum(u8) { interactive = 0, ingestion = 1, review = 2 };
pub const Screen = enum { format, structure, sense };

/// One screen's decision, kept as provenance so the path an item took through the
/// cascade can be inspected.
pub const ScreenDecision = struct {
    screen: Screen,
    rule: []const u8,
    decision: []const u8,
    confidence: f32,
};

pub const RawItem = struct {
    bytes: []const u8,
    source: []const u8,
    media_type: ?[]const u8 = null,
    encoding: ?[]const u8 = null,
    file_name: ?[]const u8 = null,
    trust: SourceTrust = .unknown,
};

pub const RouteSettings = struct {
    /// Routed pieces below this confidence go to the holding channel. It has no
    /// default because the threshold is a design setting the caller fixes.
    hold_below: f32,
};

/// Fixed rule confidences. They are uncalibrated settings: a declared media type is
/// trusted more than a file extension, and an extension more than a content check.
pub const media_type_confidence: f32 = 1.0;
pub const extension_confidence: f32 = 0.9;
pub const content_confidence: f32 = 0.6;
pub const table_rule_confidence: f32 = 1.0;
pub const heading_rule_confidence: f32 = 1.0;
pub const sentence_rule_confidence: f32 = 0.9;

/// A piece of an item, identified by its byte range in the item.
pub const Piece = struct {
    start: usize,
    end: usize,
    granularity: Granularity,
    /// Text items: the number of headings at or before the piece.
    section: u32 = 0,
    channel: Channel,
    /// The lower of the item's format confidence and the piece's Screen 2 rule.
    confidence: f32,
    priority: Priority,
    decision: ?ScreenDecision = null,
    held_reason: ?[]const u8 = null,
    /// Screen 3. The one real-world object whose whole-piece name won. Null when
    /// the piece was not claimed, or when the match was held.
    sense: ?ObjectId = null,
    /// The real-world objects tied for the best name score. Empty until Screen 3
    /// claims the piece.
    senses: []const ObjectId = &.{},
    /// Screen 3's own decision. Screen 2's decision stays in `decision`.
    sense_decision: ?ScreenDecision = null,
};

/// The result of routing one item. It owns copies of the item's bytes and source.
pub const Routing = struct {
    arena: *std.heap.ArenaAllocator,
    source: []const u8 = "",
    bytes: []const u8 = "",
    trust: SourceTrust,
    modality: Modality = .unknown,
    table_format: ?TableFormat = null,
    structure: Structure = .not_assessed,
    format_confidence: f32 = 0,
    /// Screen 1 decisions for the whole item, in order.
    screens: []const ScreenDecision = &.{},
    /// Tables: the accepted header's column names.
    schema: []const []const u8 = &.{},
    pieces: []Piece = &.{},

    pub fn deinit(self: *Routing) void {
        const child = self.arena.child_allocator;
        self.arena.deinit();
        child.destroy(self.arena);
    }

    pub fn pieceText(self: *const Routing, piece: Piece) []const u8 {
        return self.bytes[piece.start..piece.end];
    }
};

const held_whole_item_reason = "the item has no content";

/// ROUTE for Phase 1: Screen 1 classifies the item by declared media type, file
/// extension, or content, checks its encoding, and records its source's trust; Screen 2
/// splits tables into a header and rows and text into headings and sentences. Every
/// piece is either routed to a channel or held with a reason; nothing is discarded.
pub fn routeInput(allocator: Allocator, item: RawItem, settings: RouteSettings) !Routing {
    if (std.math.isNan(settings.hold_below) or settings.hold_below < 0 or settings.hold_below > 1)
        return error.InvalidRouteSettings;
    if (!hasText(item.source)) return error.MissingSource;
    const arena = try allocator.create(std.heap.ArenaAllocator);
    arena.* = std.heap.ArenaAllocator.init(allocator);
    var routing: Routing = .{ .arena = arena, .trust = item.trust };
    errdefer routing.deinit();
    const a = arena.allocator();
    routing.source = try a.dupe(u8, item.source);
    routing.bytes = try a.dupe(u8, item.bytes);

    var screens: std.ArrayListUnmanaged(ScreenDecision) = .empty;
    var pieces: std.ArrayListUnmanaged(Piece) = .empty;
    const reason = try screenFormat(a, &routing, item, &screens);
    routing.screens = screens.items;
    if (reason) |why| {
        try pieces.append(a, heldWhole(routing.bytes.len, routing.format_confidence, why));
    } else switch (routing.modality) {
        .tabular => {
            routing.structure = .structured;
            try screenTable(a, &routing, &pieces);
        },
        .text => {
            routing.structure = .unstructured;
            try screenText(a, routing.bytes, &pieces);
        },
        else => unreachable,
    }
    if (pieces.items.len == 0) try pieces.append(a, heldWhole(routing.bytes.len, routing.format_confidence, held_whole_item_reason));

    for (pieces.items) |*piece| {
        if (piece.decision) |decision| piece.confidence = @min(routing.format_confidence, decision.confidence);
        if (piece.channel != .holding and piece.confidence < settings.hold_below) {
            piece.channel = .holding;
            piece.held_reason = try std.fmt.allocPrint(
                a,
                "routed with confidence {d:.2}, below the holding threshold {d:.2}",
                .{ piece.confidence, settings.hold_below },
            );
        }
        piece.priority = switch (piece.channel) {
            .text_query => .interactive,
            .taxonomy_import => .ingestion,
            .holding => .review,
        };
    }
    routing.pieces = pieces.items;
    return routing;
}

pub const sense_name_rule = "whole-piece name";
pub const sense_definition_rule = "definition and function";
pub const sense_assigned = "assigned";
pub const sense_held = "held";
pub const sense_hold_ambiguous = "the name matches more than one real-world object, and Screen 3 does not choose a sense";
pub const sense_hold_below = "the name match is below the holding threshold, and Screen 3 does not assign it";

fn listedSense(ids: []const ObjectId, id: ObjectId) bool {
    return std.mem.indexOfScalar(ObjectId, ids, id) != null;
}

fn edgeEnd(edge: smos.EdgeRecord, direction: smos.Direction) ObjectId {
    return if (direction == .outgoing) edge.target else edge.source;
}

/// One recorded step from the candidate to a context object (Section 12).
/// Definition is an is-a link, including a shared direct parent. Function is a
/// part-of, similar-to, or causes link. A further ancestor is not walked.
fn senseAnchored(
    store: *KernelStore,
    view: smos.View,
    candidate: ObjectId,
    context: []const ObjectId,
) !bool {
    if (context.len == 0) return false;
    var parents = try store.neighbors(view, candidate, smos.REL_IS_A);
    defer parents.deinit(store.allocator);
    for (parents.items) |edge| {
        if (listedSense(context, edge.target)) return true;
    }
    var children = try store.neighborsDirected(view, candidate, smos.REL_IS_A, .incoming);
    defer children.deinit(store.allocator);
    for (children.items) |edge| {
        if (listedSense(context, edge.source)) return true;
    }
    for (context) |other| {
        if (other == candidate) continue;
        var other_parents = try store.neighbors(view, other, smos.REL_IS_A);
        defer other_parents.deinit(store.allocator);
        for (other_parents.items) |theirs| {
            for (parents.items) |mine| {
                if (theirs.target == mine.target) return true;
            }
        }
    }
    const functions = [_]u32{ smos.REL_PART_OF, smos.REL_SIMILAR_TO, smos.REL_CAUSES };
    for (functions) |relation| {
        for ([_]smos.Direction{ .outgoing, .incoming }) |direction| {
            var edges = try store.neighborsDirected(view, candidate, relation, direction);
            defer edges.deinit(store.allocator);
            for (edges.items) |edge| {
                const other = edgeEnd(edge, direction);
                if (other != candidate and listedSense(context, other)) return true;
            }
        }
    }
    return false;
}

/// Screen 3 (Section 11.17). The trimmed piece is matched to visible real-world
/// objects by the existing name rule. A label is another name of the same object.
/// One object at the top score is recorded when that score is at or above the
/// caller threshold. Exact equality assigns. Where that score is a tie at or
/// above the threshold, a candidate is kept when one recorded step of definition
/// or function reaches another sense this item already assigned. Exactly one such
/// candidate is assigned. None, or more than one, leaves the tie held. A score
/// below the threshold stays held, and this step does not raise it. The recorded
/// confidence stays the name score. A piece that Screen 2 already held keeps that
/// reason. A routed piece that Screen 3 refuses is moved to the holding channel.
/// The subject area stays unchecked. The call writes nothing.
pub fn resolveSenses(
    store: *KernelStore,
    view: smos.View,
    routing: *Routing,
    hold_below: f32,
) !void {
    if (std.math.isNan(hold_below) or hold_below < 0 or hold_below > 1) return error.InvalidRouteSettings;
    const a = routing.arena.allocator();
    for (routing.pieces) |*piece| {
        const text = std.mem.trim(u8, routing.pieceText(piece.*), " \t\r\n");
        if (text.len == 0) continue;
        var matches = try store.lookupByNameScored(view, text, .{});
        defer matches.deinit(store.allocator);
        var best: ?f32 = null;
        var count: usize = 0;
        for (matches.items) |candidate| {
            if (candidate.object.fictional) continue;
            if (best == null or candidate.score > best.?) {
                best = candidate.score;
                count = 1;
            } else if (candidate.score == best.?) count += 1;
        }
        const score = best orelse continue;
        const senses = try a.alloc(ObjectId, count);
        var written: usize = 0;
        var winner: ObjectId = 0;
        for (matches.items) |candidate| {
            if (candidate.object.fictional or candidate.score != score) continue;
            senses[written] = candidate.object.id;
            winner = candidate.object.id;
            written += 1;
        }
        piece.senses = senses;
        const assign = written == 1 and score >= hold_below;
        const defer_tie = written > 1 and score >= hold_below;
        piece.sense = if (assign) winner else null;
        if (!assign and !defer_tie and piece.channel != .holding) {
            piece.channel = .holding;
            piece.priority = .review;
            piece.held_reason = if (written > 1) sense_hold_ambiguous else sense_hold_below;
        }
        piece.sense_decision = .{
            .screen = .sense,
            .rule = sense_name_rule,
            .decision = if (assign) sense_assigned else sense_held,
            .confidence = score,
        };
    }
    var context: std.ArrayListUnmanaged(ObjectId) = .empty;
    defer context.deinit(store.allocator);
    for (routing.pieces) |piece| {
        if (piece.sense) |id| try context.append(store.allocator, id);
    }
    for (routing.pieces) |*piece| {
        if (piece.sense != null or piece.senses.len < 2) continue;
        const decision = piece.sense_decision orelse continue;
        if (decision.confidence < hold_below or !std.mem.eql(u8, decision.rule, sense_name_rule)) continue;
        var chosen: ?ObjectId = null;
        var anchored: usize = 0;
        for (piece.senses) |id| {
            if (try senseAnchored(store, view, id, context.items)) {
                anchored += 1;
                chosen = id;
            }
        }
        if (anchored == 1) {
            piece.sense = chosen;
            piece.sense_decision = .{
                .screen = .sense,
                .rule = sense_definition_rule,
                .decision = sense_assigned,
                .confidence = decision.confidence,
            };
        } else if (piece.channel != .holding) {
            piece.channel = .holding;
            piece.priority = .review;
            piece.held_reason = sense_hold_ambiguous;
        }
    }
}

fn heldWhole(len: usize, confidence: f32, reason: []const u8) Piece {
    return .{
        .start = 0,
        .end = len,
        .granularity = .item,
        .channel = .holding,
        .confidence = confidence,
        .priority = .review,
        .held_reason = reason,
    };
}

fn hasText(value: []const u8) bool {
    return std.mem.trim(u8, value, " \t\r\n").len != 0;
}

// Screen 1: format, encoding, and trust -----------------------------------------------

const Format = struct {
    modality: Modality,
    table_format: ?TableFormat = null,
};

fn mediaEssence(media_type: []const u8) []const u8 {
    const end = std.mem.indexOfScalar(u8, media_type, ';') orelse media_type.len;
    return std.mem.trim(u8, media_type[0..end], " \t");
}

fn mediaCharset(media_type: []const u8) ?[]const u8 {
    var parameters = std.mem.splitScalar(u8, media_type, ';');
    _ = parameters.next();
    while (parameters.next()) |parameter| {
        const trimmed = std.mem.trim(u8, parameter, " \t");
        const equals = std.mem.indexOfScalar(u8, trimmed, '=') orelse continue;
        if (!std.ascii.eqlIgnoreCase(std.mem.trim(u8, trimmed[0..equals], " \t"), "charset")) continue;
        return std.mem.trim(u8, trimmed[equals + 1 ..], " \t\"");
    }
    return null;
}

fn mediaTypeFormat(essence: []const u8) ?Format {
    const eql = std.ascii.eqlIgnoreCase;
    const startsWith = std.ascii.startsWithIgnoreCase;
    if (eql(essence, "text/tab-separated-values")) return .{ .modality = .tabular, .table_format = .tsv };
    if (eql(essence, "text/csv")) return .{ .modality = .tabular, .table_format = .csv };
    if (eql(essence, "text/plain") or eql(essence, "text/markdown")) return .{ .modality = .text };
    if (startsWith(essence, "text/x-") or eql(essence, "application/javascript")) return .{ .modality = .code };
    if (startsWith(essence, "image/")) return .{ .modality = .image };
    if (startsWith(essence, "audio/")) return .{ .modality = .audio };
    return null;
}

const ExtensionRule = struct { extension: []const u8, format: Format };

const extension_rules = [_]ExtensionRule{
    .{ .extension = ".tsv", .format = .{ .modality = .tabular, .table_format = .tsv } },
    .{ .extension = ".csv", .format = .{ .modality = .tabular, .table_format = .csv } },
    .{ .extension = ".txt", .format = .{ .modality = .text } },
    .{ .extension = ".md", .format = .{ .modality = .text } },
    .{ .extension = ".zig", .format = .{ .modality = .code } },
    .{ .extension = ".py", .format = .{ .modality = .code } },
    .{ .extension = ".c", .format = .{ .modality = .code } },
    .{ .extension = ".js", .format = .{ .modality = .code } },
    .{ .extension = ".png", .format = .{ .modality = .image } },
    .{ .extension = ".jpg", .format = .{ .modality = .image } },
    .{ .extension = ".jpeg", .format = .{ .modality = .image } },
    .{ .extension = ".wav", .format = .{ .modality = .audio } },
    .{ .extension = ".mp3", .format = .{ .modality = .audio } },
};

fn extensionFormat(file_name: []const u8) ?ExtensionRule {
    const extension = std.fs.path.extension(file_name);
    if (extension.len == 0) return null;
    for (extension_rules) |rule| {
        if (std.ascii.eqlIgnoreCase(extension, rule.extension)) return rule;
    }
    return null;
}

fn formatName(format: Format) []const u8 {
    if (format.table_format) |table| return switch (table) {
        .tsv => "tabular (TSV)",
        .csv => "tabular (CSV)",
    };
    return @tagName(format.modality);
}

const supported_encodings = [_][]const u8{ "utf-8", "utf8", "us-ascii", "ascii" };

/// Screen 1. Records each decision in `screens` and returns the reason when the whole
/// item is held.
fn screenFormat(
    a: Allocator,
    routing: *Routing,
    item: RawItem,
    screens: *std.ArrayListUnmanaged(ScreenDecision),
) !?[]const u8 {
    const reason = try classifyFormat(a, routing, item, screens);
    try screens.append(a, .{
        .screen = .format,
        .rule = "source trust",
        .decision = try std.fmt.allocPrint(a, "{s} source; routing never raises it", .{@tagName(item.trust)}),
        .confidence = 1,
    });
    return reason;
}

fn classifyFormat(
    a: Allocator,
    routing: *Routing,
    item: RawItem,
    screens: *std.ArrayListUnmanaged(ScreenDecision),
) !?[]const u8 {
    var format: Format = undefined;
    if (item.media_type) |media_type| {
        const essence = mediaEssence(media_type);
        format = mediaTypeFormat(essence) orelse
            return try std.fmt.allocPrint(a, "the declared media type {s} is not recognized", .{essence});
        routing.format_confidence = media_type_confidence;
        try screens.append(a, .{
            .screen = .format,
            .rule = "media type",
            .decision = try std.fmt.allocPrint(a, "{s} is {s}", .{ essence, formatName(format) }),
            .confidence = media_type_confidence,
        });
    } else if (if (item.file_name) |file_name| extensionFormat(file_name) else null) |rule| {
        format = rule.format;
        routing.format_confidence = extension_confidence;
        try screens.append(a, .{
            .screen = .format,
            .rule = "file extension",
            .decision = try std.fmt.allocPrint(a, "{s} is {s}", .{ std.fs.path.extension(item.file_name.?), formatName(format) }),
            .confidence = extension_confidence,
        });
    } else {
        if (std.mem.indexOfScalar(u8, item.bytes, 0) != null or !std.unicode.utf8ValidateSlice(item.bytes))
            return "neither the declared metadata nor the content identifies the format";
        format = .{ .modality = .text };
        routing.format_confidence = content_confidence;
        try screens.append(a, .{
            .screen = .format,
            .rule = "content",
            .decision = "valid UTF-8 without NUL bytes is read as text",
            .confidence = content_confidence,
        });
    }
    routing.modality = format.modality;
    routing.table_format = format.table_format;

    switch (format.modality) {
        .text, .tabular, .code => {
            const declared = item.encoding orelse if (item.media_type) |media_type| mediaCharset(media_type) else null;
            if (declared) |encoding| {
                const supported = for (supported_encodings) |name| {
                    if (std.ascii.eqlIgnoreCase(encoding, name)) break true;
                } else false;
                if (!supported)
                    return try std.fmt.allocPrint(a, "the declared encoding {s} is not supported in Phase 1", .{encoding});
            }
            if (!std.unicode.utf8ValidateSlice(item.bytes)) return "the bytes are not valid UTF-8";
            try screens.append(a, .{
                .screen = .format,
                .rule = "encoding",
                .decision = if (declared) |encoding|
                    try std.fmt.allocPrint(a, "declared {s}; the bytes are valid UTF-8", .{encoding})
                else
                    "none declared; the bytes are valid UTF-8",
                .confidence = 1,
            });
        },
        .image, .audio, .unknown => {},
    }
    return switch (format.modality) {
        .text, .tabular => null,
        .code, .image, .audio, .unknown => try std.fmt.allocPrint(a, "no Phase 1 channel handles {s} items", .{@tagName(format.modality)}),
    };
}

// Screen 2: structure and granularity -------------------------------------------------

const Line = struct { start: usize, end: usize };

/// Splits on line feeds and drops a carriage return before each one.
fn splitLines(a: Allocator, bytes: []const u8) ![]Line {
    var lines: std.ArrayListUnmanaged(Line) = .empty;
    var start: usize = 0;
    while (start <= bytes.len) {
        const feed = std.mem.indexOfScalarPos(u8, bytes, start, '\n') orelse bytes.len;
        var end = feed;
        if (end > start and bytes[end - 1] == '\r') end -= 1;
        try lines.append(a, .{ .start = start, .end = end });
        start = feed + 1;
    }
    return lines.items;
}

const quoted_csv_reason = "quoted CSV fields are not supported in Phase 1";

fn screenTable(a: Allocator, routing: *Routing, pieces: *std.ArrayListUnmanaged(Piece)) !void {
    const table = routing.table_format.?;
    const delimiter: u8 = if (table == .tsv) '\t' else ',';
    var header: ?usize = null;
    var accepted = false;
    for (try splitLines(a, routing.bytes)) |line| {
        const text = routing.bytes[line.start..line.end];
        if (!hasText(text)) continue;
        if (header == null) {
            header = std.mem.count(u8, text, &[_]u8{delimiter}) + 1;
            const why = try headerReason(a, text, delimiter, table);
            accepted = why == null;
            if (accepted) {
                const names = try a.alloc([]const u8, header.?);
                var fields = std.mem.splitScalar(u8, text, delimiter);
                for (names) |*name| name.* = std.mem.trim(u8, fields.next().?, " \t");
                routing.schema = names;
            }
            try pieces.append(a, .{
                .start = line.start,
                .end = line.end,
                .granularity = .header,
                .channel = if (accepted) .taxonomy_import else .holding,
                .confidence = 0,
                .priority = .review,
                .decision = .{
                    .screen = .structure,
                    .rule = "table header",
                    .decision = if (accepted)
                        try std.fmt.allocPrint(a, "a header of {d} columns with name and parent", .{header.?})
                    else
                        why.?,
                    .confidence = table_rule_confidence,
                },
                .held_reason = why,
            });
            continue;
        }
        const fields = std.mem.count(u8, text, &[_]u8{delimiter}) + 1;
        const why: ?[]const u8 = if (!accepted)
            "the table's header was not accepted"
        else if (table == .csv and std.mem.indexOfScalar(u8, text, '"') != null)
            quoted_csv_reason
        else if (fields != header.?)
            try std.fmt.allocPrint(a, "the row has {d} fields and the header has {d}", .{ fields, header.? })
        else
            null;
        try pieces.append(a, .{
            .start = line.start,
            .end = line.end,
            .granularity = .row,
            .channel = if (why == null) .taxonomy_import else .holding,
            .confidence = 0,
            .priority = .review,
            .decision = .{
                .screen = .structure,
                .rule = "table row",
                .decision = why orelse try std.fmt.allocPrint(a, "a row of {d} fields matching the header", .{fields}),
                .confidence = table_rule_confidence,
            },
            .held_reason = why,
        });
    }
}

fn headerReason(a: Allocator, text: []const u8, delimiter: u8, table: TableFormat) !?[]const u8 {
    if (table == .csv and std.mem.indexOfScalar(u8, text, '"') != null) return quoted_csv_reason;
    var names: std.ArrayListUnmanaged([]const u8) = .empty;
    var fields = std.mem.splitScalar(u8, text, delimiter);
    while (fields.next()) |field| {
        const name = std.mem.trim(u8, field, " \t");
        if (name.len == 0) return "the table header has an empty or repeated column name";
        for (names.items) |other| {
            if (std.ascii.eqlIgnoreCase(other, name)) return "the table header has an empty or repeated column name";
        }
        try names.append(a, name);
    }
    var has_name = false;
    var has_parent = false;
    for (names.items) |name| {
        if (std.ascii.eqlIgnoreCase(name, "name")) has_name = true;
        if (std.ascii.eqlIgnoreCase(name, "parent")) has_parent = true;
    }
    if (!has_name or !has_parent)
        return "no Phase 1 import adapter accepts this table schema; the taxonomy adapter needs name and parent columns";
    return null;
}

const heading_reason = "headings are kept for review; no Phase 1 channel takes them";
const statement_reason = "Phase 1 has no channel that extracts facts from text; perception belongs to Phase 2";

/// Text: a line starting with '#' is a heading and opens a new section; paragraphs are
/// separated by blank lines or headings and split into sentences. A sentence ends at
/// '.', '?', or '!' followed by whitespace or the end of the paragraph.
fn screenText(a: Allocator, bytes: []const u8, pieces: *std.ArrayListUnmanaged(Piece)) !void {
    var section: u32 = 0;
    var block: ?Line = null;
    for (try splitLines(a, bytes)) |line| {
        const text = bytes[line.start..line.end];
        const leading = text.len - std.mem.trimLeft(u8, text, " \t").len;
        const trimmed = std.mem.trim(u8, text, " \t");
        if (trimmed.len == 0 or trimmed[0] == '#') {
            if (block) |paragraph| try splitSentences(a, bytes, paragraph, section, pieces);
            block = null;
            if (trimmed.len == 0) continue;
            section += 1;
            const start = line.start + leading;
            try pieces.append(a, .{
                .start = start,
                .end = start + trimmed.len,
                .granularity = .heading,
                .section = section,
                .channel = .holding,
                .confidence = 0,
                .priority = .review,
                .decision = .{ .screen = .structure, .rule = "heading", .decision = heading_reason, .confidence = heading_rule_confidence },
                .held_reason = heading_reason,
            });
            continue;
        }
        if (block) |*paragraph| paragraph.end = line.end else block = line;
    }
    if (block) |paragraph| try splitSentences(a, bytes, paragraph, section, pieces);
}

fn splitSentences(a: Allocator, bytes: []const u8, paragraph: Line, section: u32, pieces: *std.ArrayListUnmanaged(Piece)) !void {
    var start = paragraph.start;
    var index = paragraph.start;
    while (index < paragraph.end) : (index += 1) {
        const terminator = switch (bytes[index]) {
            '.', '?', '!' => true,
            else => false,
        };
        if (!terminator) continue;
        if (index + 1 < paragraph.end and !std.ascii.isWhitespace(bytes[index + 1])) continue;
        try appendSentence(a, bytes, start, index + 1, section, pieces);
        start = index + 1;
    }
    try appendSentence(a, bytes, start, paragraph.end, section, pieces);
}

fn appendSentence(a: Allocator, bytes: []const u8, start: usize, end: usize, section: u32, pieces: *std.ArrayListUnmanaged(Piece)) !void {
    const whitespace = " \t\r\n";
    const text = bytes[start..end];
    const trimmed = std.mem.trim(u8, text, whitespace);
    if (trimmed.len == 0) return;
    const first = start + (text.len - std.mem.trimLeft(u8, text, whitespace).len);
    const question = trimmed[trimmed.len - 1] == '?';
    try pieces.append(a, .{
        .start = first,
        .end = first + trimmed.len,
        .granularity = .sentence,
        .section = section,
        .channel = if (question) .text_query else .holding,
        .confidence = 0,
        .priority = .review,
        .decision = .{
            .screen = .structure,
            .rule = "sentence",
            .decision = if (question) "a sentence ending in a question mark goes to query translation" else statement_reason,
            .confidence = sentence_rule_confidence,
        },
        .held_reason = if (question) null else statement_reason,
    });
}

// Ingestion queue (Section 11.17, Stage and Hold) -------------------------------------

/// A staged piece. It owns copies of its bytes, source, schema, and screen decisions,
/// so it stays linked to its item after the routing is released.
pub const QueuedPiece = struct {
    item: u64,
    /// The piece's position in its item.
    index: usize,
    source: []const u8,
    /// The piece's own bytes.
    bytes: []const u8,
    /// The piece's byte range in its item.
    start: usize,
    end: usize,
    granularity: Granularity,
    section: u32,
    channel: Channel,
    confidence: f32,
    priority: Priority,
    held_reason: ?[]const u8,
    modality: Modality,
    table_format: ?TableFormat,
    schema: []const []const u8,
    trust: SourceTrust,
    /// The item's Screen 1 decisions, the piece's Screen 2 decision, then Screen 3
    /// when it claimed the piece.
    screens: []const ScreenDecision,
    sense: ?ObjectId = null,
    senses: []const ObjectId = &.{},
};

pub const IngestionQueue = struct {
    arena: std.heap.ArenaAllocator,
    pending: std.ArrayListUnmanaged(QueuedPiece) = .empty,
    holding: std.ArrayListUnmanaged(QueuedPiece) = .empty,
    next_item: u64 = 1,

    pub fn init(allocator: Allocator) IngestionQueue {
        return .{ .arena = std.heap.ArenaAllocator.init(allocator) };
    }

    pub fn deinit(self: *IngestionQueue) void {
        self.arena.deinit();
    }

    /// Places every piece of a routed item in the queue: routed pieces wait for
    /// dispatch, and held pieces go to the holding channel for review. Staging is all
    /// or nothing. Returns the item's number.
    pub fn stage(self: *IngestionQueue, routing: *const Routing) !u64 {
        const a = self.arena.allocator();
        const item = self.next_item;
        const following = try std.math.add(u64, item, 1);
        const source = try a.dupe(u8, routing.source);
        const schema = try a.alloc([]const u8, routing.schema.len);
        for (routing.schema, schema) |column, *copy| copy.* = try a.dupe(u8, column);
        const copies = try a.alloc(QueuedPiece, routing.pieces.len);
        var routed: usize = 0;
        for (routing.pieces, copies, 0..) |piece, *copy, index| {
            const sense_slot: usize = @intFromBool(piece.sense_decision != null);
            const decisions = try a.alloc(ScreenDecision, routing.screens.len + @intFromBool(piece.decision != null) + sense_slot);
            for (routing.screens, 0..) |decision, at| decisions[at] = try copyDecision(a, decision);
            var next_decision = routing.screens.len;
            if (piece.decision) |decision| {
                decisions[next_decision] = try copyDecision(a, decision);
                next_decision += 1;
            }
            if (piece.sense_decision) |decision| decisions[next_decision] = try copyDecision(a, decision);
            const senses = if (piece.senses.len == 0) &.{} else try a.dupe(ObjectId, piece.senses);
            copy.* = .{
                .item = item,
                .index = index,
                .source = source,
                .bytes = try a.dupe(u8, routing.pieceText(piece)),
                .start = piece.start,
                .end = piece.end,
                .granularity = piece.granularity,
                .section = piece.section,
                .channel = piece.channel,
                .confidence = piece.confidence,
                .priority = piece.priority,
                .held_reason = if (piece.held_reason) |reason| try a.dupe(u8, reason) else null,
                .modality = routing.modality,
                .table_format = routing.table_format,
                .schema = schema,
                .trust = routing.trust,
                .screens = decisions,
                .sense = piece.sense,
                .senses = senses,
            };
            if (piece.channel != .holding) routed += 1;
        }
        try self.pending.ensureUnusedCapacity(a, routed);
        try self.holding.ensureUnusedCapacity(a, copies.len - routed);
        for (copies) |copy| {
            if (copy.channel == .holding) self.holding.appendAssumeCapacity(copy) else self.pending.appendAssumeCapacity(copy);
        }
        self.next_item = following;
        return item;
    }

    /// The next routed piece: the lowest priority value first, and within a priority,
    /// the piece staged first.
    pub fn next(self: *IngestionQueue) ?QueuedPiece {
        if (self.pending.items.len == 0) return null;
        var best: usize = 0;
        for (self.pending.items, 0..) |piece, index| {
            if (@intFromEnum(piece.priority) < @intFromEnum(self.pending.items[best].priority)) best = index;
        }
        return self.pending.orderedRemove(best);
    }

    /// The holding channel: every held piece with its reason, kept for review.
    pub fn held(self: *const IngestionQueue) []const QueuedPiece {
        return self.holding.items;
    }
};

fn copyDecision(a: Allocator, decision: ScreenDecision) !ScreenDecision {
    return .{
        .screen = decision.screen,
        .rule = try a.dupe(u8, decision.rule),
        .decision = try a.dupe(u8, decision.decision),
        .confidence = decision.confidence,
    };
}

// Taxonomy import adapter (Section 11.18) ---------------------------------------------

pub const ImportSettings = struct {
    /// Confidence of a row that gives none.
    default_confidence: f32,
    /// Imported data does not receive the trust of verified knowledge, so every
    /// imported confidence is capped.
    confidence_cap: f32,
    /// The lowest name-lookup score accepted as a match with an existing object.
    match_threshold: f32,

    fn validate(settings: ImportSettings) !void {
        for ([_]f32{ settings.default_confidence, settings.confidence_cap, settings.match_threshold }) |value| {
            if (std.math.isNan(value) or value < 0 or value > 1) return error.InvalidImportSettings;
        }
    }
};

pub const RowStatus = enum {
    /// The first row of a name not found in memory: a new object is staged.
    created,
    /// The first row of a name that matches one object in memory.
    matched_memory,
    /// A later row of a name already defined in the batch.
    matched_batch,
    held,
};

pub const ImportedRow = struct {
    item: u64,
    piece: usize,
    name: []const u8,
    status: RowStatus,
    object: ?ObjectId = null,
    match_score: ?f32 = null,
    /// Registered when the row staged at least one write.
    provenance: ?ProvenanceId = null,
    confidence: f32 = 0,
    reason: ?[]const u8 = null,
};

pub const WriteKind = enum { link, property };

/// A write of an accepted row that the Kernel refused; the rest of the row stands.
pub const HeldWrite = struct {
    /// Index into the report's rows.
    row: usize,
    kind: WriteKind,
    /// The parent name or the property key.
    target: []const u8,
    reason: []const u8,
};

pub const ImportReport = struct {
    arena: *std.heap.ArenaAllocator,
    rows: []const ImportedRow = &.{},
    held_writes: []const HeldWrite = &.{},
    registered_keys: []const []const u8 = &.{},
    created: usize = 0,
    /// Rows matched in memory or in the batch.
    matched: usize = 0,
    held: usize = 0,
    links_staged: usize = 0,
    /// Links already in memory or already staged by an earlier row of the batch.
    links_existing: usize = 0,
    properties_staged: usize = 0,
    /// Values already in memory or already staged by an earlier row of the batch.
    properties_existing: usize = 0,

    pub fn deinit(self: *ImportReport) void {
        const child = self.arena.child_allocator;
        self.arena.deinit();
        child.destroy(self.arena);
    }
};

/// The taxonomy import adapter. Each row names an entity, its is-a parents (separated
/// by ';'), and optionally a confidence, a description, and property values in other
/// columns. Entity resolution runs against the batch and against memory before
/// anything is staged: a name matches an existing object only when exactly one
/// real-world object scores at or above the threshold, and a tie is held, never
/// guessed. A held row holds every row that depends on it. The adapter stages objects,
/// is-a links, and property values with one provenance record per row in the caller's
/// transaction; the caller commits it, or rolls it back on an error. A row registers
/// its provenance record only when the Kernel accepts one of its writes. A value that
/// differs from the one an object already holds for a single-valued key, in memory or
/// from an earlier row, is held as a conflict and the existing value is kept: conflicts
/// are flagged and preserved, never silently overwritten (Sections 11.7 and 11.12).
/// A new name is held, not created and not merged, when an existing base-world object
/// shares one of its direct parents, agrees on at least one direct property, and
/// conflicts on none. Several such objects are counted and none is chosen. Exact and
/// normalized name matches are unchanged, and no numeric cutoff is added.
pub fn importTaxonomy(
    store: *KernelStore,
    tx: smos.Transaction,
    view: smos.View,
    pieces: []const QueuedPiece,
    settings: ImportSettings,
) !ImportReport {
    try settings.validate();
    for (pieces) |piece| {
        if (piece.channel != .taxonomy_import) return error.WrongChannel;
        switch (piece.granularity) {
            .header, .row => {},
            else => return error.WrongChannel,
        }
        if (piece.schema.len == 0 or piece.table_format == null) return error.MissingSchema;
    }
    const arena = try store.allocator.create(std.heap.ArenaAllocator);
    arena.* = std.heap.ArenaAllocator.init(store.allocator);
    var report: ImportReport = .{ .arena = arena };
    errdefer report.deinit();
    var scratch = std.heap.ArenaAllocator.init(store.allocator);
    defer scratch.deinit();
    var adapter: Adapter = .{
        .store = store,
        .tx = tx,
        .view = view,
        .a = scratch.allocator(),
        .out = arena.allocator(),
        .settings = settings,
        .report = &report,
    };
    for (pieces) |*piece| {
        if (piece.granularity == .row) try adapter.rows.append(adapter.a, try adapter.parse(piece));
    }
    try adapter.assignEntities();
    try adapter.resolveParents();
    try adapter.holdStructural();
    try adapter.cascadeHolds();
    try adapter.stageObjects();
    try adapter.stageLinks();
    try adapter.stageProperties();
    try adapter.finish();
    return report;
}

const Field = struct { key: []const u8, value: []const u8 };

const ParentRef = struct {
    name: []const u8,
    entity: ?usize = null,
    object: ?ObjectId = null,
};

const Row = struct {
    piece: *const QueuedPiece,
    name: []const u8 = "",
    normalized: []const u8 = "",
    description: []const u8 = "",
    confidence: f32 = 0,
    parents: []ParentRef = &.{},
    fields: []const Field = &.{},
    entity: ?usize = null,
    reason: ?[]const u8 = null,
    provenance: ?ProvenanceId = null,
};

const Entity = struct {
    first_row: usize,
    status: RowStatus = .created,
    object: ?ObjectId = null,
    score: ?f32 = null,
};

const MemoryMatch = union(enum) {
    none,
    unique: struct { object: ObjectId, score: f32 },
    tied: usize,
};

/// A write the batch has already decided, with the Kernel's refusal reason if it was
/// refused, so a repeat of it in a later row gets the same outcome.
const StagedLink = struct { pair: [2]ObjectId, refused: ?[]const u8 = null };
const StagedProperty = struct { object: ObjectId, key: []const u8, value: []const u8, refused: ?[]const u8 = null };
const cycle_reason = "the link would form an is-a cycle";

const Adapter = struct {
    store: *KernelStore,
    tx: smos.Transaction,
    view: smos.View,
    /// Working state, released when the import returns.
    a: Allocator,
    /// The report's arena.
    out: Allocator,
    settings: ImportSettings,
    report: *ImportReport,
    rows: std.ArrayListUnmanaged(Row) = .empty,
    entities: std.ArrayListUnmanaged(Entity) = .empty,
    entity_index: std.StringHashMapUnmanaged(usize) = .{},
    held_writes: std.ArrayListUnmanaged(HeldWrite) = .empty,
    registered: std.ArrayListUnmanaged([]const u8) = .empty,
    key_states: std.StringHashMapUnmanaged(?smos.Cardinality) = .{},
    known_parents: std.AutoHashMapUnmanaged(ObjectId, []const ObjectId) = .{},
    staged_links: std.ArrayListUnmanaged(StagedLink) = .empty,
    staged_properties: std.ArrayListUnmanaged(StagedProperty) = .empty,

    fn parse(self: *Adapter, piece: *const QueuedPiece) !Row {
        var row: Row = .{ .piece = piece };
        const delimiter: u8 = if (piece.table_format.? == .tsv) '\t' else ',';
        const count = std.mem.count(u8, piece.bytes, &[_]u8{delimiter}) + 1;
        if (count != piece.schema.len) {
            row.reason = try std.fmt.allocPrint(self.out, "the row has {d} fields and the header has {d}", .{ count, piece.schema.len });
            return row;
        }
        var parent_text: []const u8 = "";
        var confidence_text: []const u8 = "";
        var fields: std.ArrayListUnmanaged(Field) = .empty;
        var values = std.mem.splitScalar(u8, piece.bytes, delimiter);
        for (piece.schema) |column| {
            const value = std.mem.trim(u8, values.next().?, " \t\r\n");
            if (std.ascii.eqlIgnoreCase(column, "name")) {
                row.name = value;
            } else if (std.ascii.eqlIgnoreCase(column, "parent")) {
                parent_text = value;
            } else if (std.ascii.eqlIgnoreCase(column, "confidence")) {
                confidence_text = value;
            } else if (std.ascii.eqlIgnoreCase(column, "description")) {
                row.description = value;
            } else if (value.len != 0) {
                try fields.append(self.a, .{ .key = column, .value = value });
            }
        }
        row.fields = fields.items;
        row.normalized = try smos.normalizeName(self.a, row.name);
        if (row.normalized.len == 0) {
            row.reason = "the row has no name";
            return row;
        }
        var parents: std.ArrayListUnmanaged(ParentRef) = .empty;
        var names = std.mem.splitScalar(u8, parent_text, ';');
        while (names.next()) |parent| {
            const trimmed = std.mem.trim(u8, parent, " \t");
            if (trimmed.len != 0) try parents.append(self.a, .{ .name = trimmed });
        }
        row.parents = parents.items;
        var given: ?f32 = null;
        if (confidence_text.len != 0) {
            const parsed = std.fmt.parseFloat(f32, confidence_text) catch {
                row.reason = "the confidence is not a number";
                return row;
            };
            if (std.math.isNan(parsed) or parsed < 0 or parsed > 1) {
                row.reason = "the confidence is outside 0 to 1";
                return row;
            }
            given = parsed;
        }
        row.confidence = @min(given orelse self.settings.default_confidence, self.settings.confidence_cap);
        return row;
    }

    /// Every row with a name belongs to an entity, which the first row of that name
    /// defines. Each entity whose first row is not held is matched against memory.
    fn assignEntities(self: *Adapter) !void {
        for (self.rows.items, 0..) |*row, index| {
            if (row.normalized.len == 0) continue;
            const entry = try self.entity_index.getOrPut(self.a, row.normalized);
            if (!entry.found_existing) {
                entry.value_ptr.* = self.entities.items.len;
                try self.entities.append(self.a, .{ .first_row = index });
            }
            row.entity = entry.value_ptr.*;
        }
        for (self.entities.items) |*entity| {
            const first = &self.rows.items[entity.first_row];
            if (first.reason != null) continue;
            switch (try self.matchInMemory(first.name)) {
                .none => entity.status = .created,
                .unique => |found| {
                    entity.status = .matched_memory;
                    entity.object = found.object;
                    entity.score = found.score;
                },
                .tied => |count| first.reason = try std.fmt.allocPrint(self.out, "{d} objects in memory match the name", .{count}),
            }
        }
    }

    /// A parent is resolved in the batch first and then in memory.
    fn resolveParents(self: *Adapter) !void {
        for (self.rows.items) |*row| {
            if (row.reason != null) continue;
            for (row.parents) |*parent| {
                const normalized = try smos.normalizeName(self.a, parent.name);
                if (std.mem.eql(u8, normalized, row.normalized)) {
                    row.reason = "the row names itself as a parent";
                    break;
                }
                if (self.entity_index.get(normalized)) |entity| {
                    parent.entity = entity;
                    continue;
                }
                switch (try self.matchInMemory(parent.name)) {
                    .none => {
                        row.reason = try std.fmt.allocPrint(self.out, "the parent \"{s}\" is not in the batch or in memory", .{parent.name});
                        break;
                    },
                    .unique => |found| parent.object = found.object,
                    .tied => |count| {
                        row.reason = try std.fmt.allocPrint(self.out, "the parent \"{s}\" matches {d} objects in memory", .{ parent.name, count });
                        break;
                    },
                }
            }
        }
    }

    /// After parents resolve, hold an unmatched name that structurally agrees with an
    /// existing object. Name matches and name ties are left to assignEntities.
    fn holdStructural(self: *Adapter) !void {
        for (self.entities.items) |*entity| {
            if (entity.status != .created) continue;
            const row = &self.rows.items[entity.first_row];
            if (row.reason != null or row.fields.len == 0) continue;
            var candidates: std.ArrayListUnmanaged(ObjectId) = .empty;
            for (row.parents) |parent| {
                const parent_id = parent.object orelse continue;
                var edges = try self.store.neighborsDirected(self.view, parent_id, smos.REL_IS_A, .incoming);
                defer edges.deinit(self.store.allocator);
                for (edges.items) |edge| {
                    if (std.mem.indexOfScalar(ObjectId, candidates.items, edge.source) != null) continue;
                    const object = self.store.getObject(self.view, edge.source) catch continue;
                    if (object.id != edge.source or object.status != .active or object.world_id != 0 or object.fictional)
                        continue;
                    if (try self.structurallyAgrees(row, edge.source)) try candidates.append(self.a, edge.source);
                }
            }
            if (candidates.items.len == 0) continue;
            row.reason = try std.fmt.allocPrint(self.out, "held: {d} existing objects share a parent and an agreeing property", .{candidates.items.len});
        }
    }

    /// True when the row and the object share one direct key with the same value and
    /// no direct key with a different value. Keys the object does not hold are not shared.
    fn structurallyAgrees(self: *Adapter, row: *const Row, object: ObjectId) !bool {
        var agreements: usize = 0;
        for (row.fields) |field| {
            const existing = (try self.store.getProperty(self.view, object, field.key)) orelse continue;
            const value = try self.storedForm(field.key, field.value);
            if (!std.mem.eql(u8, existing.value, value)) return false;
            agreements += 1;
        }
        return agreements > 0;
    }

    /// Holds spread until nothing changes: an entity whose first row is held is held,
    /// and so is every row of a held entity and every row with a held batch parent.
    fn cascadeHolds(self: *Adapter) !void {
        var changed = true;
        while (changed) {
            changed = false;
            for (self.entities.items) |*entity| {
                if (entity.status == .held or self.rows.items[entity.first_row].reason == null) continue;
                entity.status = .held;
                entity.object = null;
                entity.score = null;
                changed = true;
            }
            for (self.rows.items) |*row| {
                if (row.reason != null) continue;
                if (row.entity) |entity| {
                    if (self.entities.items[entity].status == .held) {
                        row.reason = "the first row of this name was held";
                        changed = true;
                        continue;
                    }
                }
                for (row.parents) |parent| {
                    const entity = parent.entity orelse continue;
                    if (self.entities.items[entity].status != .held) continue;
                    row.reason = try std.fmt.allocPrint(self.out, "the parent \"{s}\" was held", .{parent.name});
                    changed = true;
                    break;
                }
            }
        }
    }

    fn matchInMemory(self: *Adapter, name: []const u8) !MemoryMatch {
        var matches = try self.store.lookupByNameScored(self.view, name, .{});
        defer matches.deinit(self.store.allocator);
        var top: ?smos.NameMatch = null;
        var count: usize = 0;
        for (matches.items) |candidate| {
            if (candidate.score < self.settings.match_threshold) continue;
            if (candidate.object.world_id != 0 or candidate.object.fictional) continue;
            if (top) |leader| {
                if (candidate.score == leader.score) count += 1;
            } else {
                top = candidate;
                count = 1;
            }
        }
        const found = top orelse return .none;
        if (count > 1) return .{ .tied = count };
        return .{ .unique = .{ .object = found.object.id, .score = found.score } };
    }

    /// One provenance record per row, registered when the row stages its first write.
    fn provenanceFor(self: *Adapter, index: usize) !ProvenanceId {
        const row = &self.rows.items[index];
        if (row.provenance) |id| return id;
        const piece = row.piece;
        var parts: std.ArrayListUnmanaged([]const u8) = .empty;
        try parts.append(self.a, "taxonomy import adapter");
        try parts.append(self.a, try std.fmt.allocPrint(self.a, "item {d}, piece {d}, bytes {d}..{d}", .{ piece.item, piece.index, piece.start, piece.end }));
        try parts.append(self.a, try std.fmt.allocPrint(self.a, "trust: {s} source", .{@tagName(piece.trust)}));
        try parts.append(self.a, try std.fmt.allocPrint(self.a, "imported confidence capped at {d:.2}", .{self.settings.confidence_cap}));
        for (piece.screens) |decision| {
            try parts.append(self.a, try std.fmt.allocPrint(self.a, "{s} screen, {s}: {s} ({d:.2})", .{
                @tagName(decision.screen),
                decision.rule,
                decision.decision,
                decision.confidence,
            }));
        }
        const detail = try std.mem.join(self.a, "; ", parts.items);
        const id = try self.store.registerProvenance(self.tx, piece.source, detail);
        row.provenance = id;
        return id;
    }

    fn stageObjects(self: *Adapter) !void {
        for (self.entities.items) |*entity| {
            if (entity.status != .created) continue;
            const row = self.rows.items[entity.first_row];
            const provenance = try self.provenanceFor(entity.first_row);
            entity.object = try self.store.putObjectWithProvenance(self.tx, 0, row.name, row.description, row.confidence, provenance);
        }
    }

    fn stageLinks(self: *Adapter) !void {
        for (self.rows.items, 0..) |row, index| {
            if (row.reason != null) continue;
            const entity = self.entities.items[row.entity.?];
            const child = entity.object.?;
            for (row.parents) |parent| {
                const target = if (parent.entity) |other| self.entities.items[other].object.? else parent.object.?;
                const pair = [2]ObjectId{ child, target };
                const prior: ?StagedLink = for (self.staged_links.items) |seen| {
                    if (std.mem.eql(ObjectId, &seen.pair, &pair)) break seen;
                } else null;
                if (prior) |seen| {
                    if (seen.refused) |why| try self.holdWrite(index, .link, parent.name, why) else self.report.links_existing += 1;
                    continue;
                }
                if (entity.status == .matched_memory and try self.hasParent(child, target)) {
                    try self.staged_links.append(self.a, .{ .pair = pair });
                    self.report.links_existing += 1;
                    continue;
                }
                const fresh = self.rows.items[index].provenance == null;
                const provenance = try self.provenanceFor(index);
                const linked = blk: {
                    _ = self.store.linkWithProvenance(self.tx, child, target, smos.REL_IS_A, 1, row.confidence, provenance) catch |err| switch (err) {
                        error.IsACycle => break :blk false,
                        else => return err,
                    };
                    break :blk true;
                };
                if (!linked) {
                    if (fresh) try self.releaseProvenance(index);
                    try self.staged_links.append(self.a, .{ .pair = pair, .refused = cycle_reason });
                    try self.holdWrite(index, .link, parent.name, cycle_reason);
                    continue;
                }
                try self.staged_links.append(self.a, .{ .pair = pair });
                self.report.links_staged += 1;
            }
        }
    }

    fn hasParent(self: *Adapter, child: ObjectId, target: ObjectId) !bool {
        const targets = self.known_parents.get(child) orelse blk: {
            var edges = try self.store.neighbors(self.view, child, smos.REL_IS_A);
            defer edges.deinit(self.store.allocator);
            const found = try self.a.alloc(ObjectId, edges.items.len);
            for (edges.items, found) |edge, *slot| slot.* = edge.target;
            try self.known_parents.put(self.a, child, found);
            break :blk found;
        };
        return std.mem.indexOfScalar(ObjectId, targets, target) != null;
    }

    /// Withdraws the provenance record the row registered for a write the Kernel refused.
    fn releaseProvenance(self: *Adapter, index: usize) !void {
        const row = &self.rows.items[index];
        try self.store.discardProvenance(self.tx, row.provenance.?);
        row.provenance = null;
    }

    fn stageProperties(self: *Adapter) !void {
        for (self.rows.items, 0..) |row, index| {
            if (row.reason != null) continue;
            const entity = self.entities.items[row.entity.?];
            const object = entity.object.?;
            for (row.fields) |field| {
                const cardinality = try self.keyCardinality(field.key) orelse {
                    const why = try std.fmt.allocPrint(self.out, "the key \"{s}\" is already used by unregistered properties", .{field.key});
                    try self.holdWrite(index, .property, field.key, why);
                    continue;
                };
                const value = try self.storedForm(field.key, field.value);
                const prior: ?StagedProperty = for (self.staged_properties.items) |seen| {
                    if (seen.object == object and std.mem.eql(u8, seen.key, field.key) and std.mem.eql(u8, seen.value, value)) break seen;
                } else null;
                if (prior) |seen| {
                    if (seen.refused) |why| try self.holdWrite(index, .property, field.key, why) else self.report.properties_existing += 1;
                    continue;
                }
                const write: StagedProperty = .{ .object = object, .key = field.key, .value = value };
                const conflict: ?[]const u8 = blk: {
                    if (cardinality == .single) {
                        for (self.staged_properties.items) |seen| {
                            if (seen.refused != null or seen.object != object or !std.mem.eql(u8, seen.key, field.key)) continue;
                            break :blk try std.fmt.allocPrint(self.out, "the value \"{s}\" conflicts with \"{s}\" from an earlier row of the batch", .{ field.value, seen.value });
                        }
                    }
                    if (entity.status != .matched_memory) break :blk null;
                    switch (try self.valueInMemory(object, field.key, field.value, value, cardinality)) {
                        .absent => break :blk null,
                        .same => {
                            try self.staged_properties.append(self.a, write);
                            self.report.properties_existing += 1;
                            continue;
                        },
                        .conflict => |why| break :blk why,
                    }
                };
                if (conflict) |why| {
                    var held = write;
                    held.refused = why;
                    try self.staged_properties.append(self.a, held);
                    try self.holdWrite(index, .property, field.key, why);
                    continue;
                }
                const fresh = self.rows.items[index].provenance == null;
                const provenance = try self.provenanceFor(index);
                const staged = blk: {
                    self.store.setRegisteredProperty(self.tx, object, field.key, field.value, row.confidence, .{ .provenance = provenance }) catch |err| switch (err) {
                        error.InvalidPropertyValue => break :blk false,
                        else => return err,
                    };
                    break :blk true;
                };
                if (!staged) {
                    if (fresh) try self.releaseProvenance(index);
                    const why = try std.fmt.allocPrint(self.out, "the value \"{s}\" is not valid for the key \"{s}\"", .{ field.value, field.key });
                    var refused = write;
                    refused.refused = why;
                    try self.staged_properties.append(self.a, refused);
                    try self.holdWrite(index, .property, field.key, why);
                    continue;
                }
                try self.staged_properties.append(self.a, write);
                self.report.properties_staged += 1;
            }
        }
    }

    const MemoryValue = union(enum) { absent, same, conflict: []const u8 };

    /// The value as the Kernel would store it, so "4.0" for a number key compares equal
    /// to a stored "4". A number that does not parse is kept as written; the Kernel
    /// refuses it when it is staged.
    fn storedForm(self: *Adapter, key: []const u8, value: []const u8) ![]const u8 {
        const definition = (try self.store.getKeyDefinition(self.view, key)) orelse
            (try self.store.keyDefinitionForWrite(self.tx, key)) orelse return value;
        return smos.storedValue(self.out, definition.value_type, value) catch |err| switch (err) {
            error.InvalidPropertyValue => value,
            else => err,
        };
    }

    /// Compares an imported value, given as written and in stored form, with the
    /// object's own values in the view: values held at distance 0, including values
    /// merged into the object. For a single-valued key a different own value, or own
    /// values that are already contested, is a conflict; a multi-valued key takes another
    /// value without conflict.
    fn valueInMemory(self: *Adapter, object: ObjectId, key: []const u8, written: []const u8, value: []const u8, cardinality: smos.Cardinality) !MemoryValue {
        if ((try self.store.getKeyDefinition(self.view, key)) == null) return .absent;
        var resolved = (try self.store.resolveInheritance(self.view, object, key, cardinality)) orelse return .absent;
        defer resolved.deinit(self.store.allocator);
        var held: ?[]const u8 = null;
        for (resolved.values.items) |candidate| {
            if (candidate.distance != 0) continue;
            if (cardinality == .multi) {
                if (std.mem.eql(u8, candidate.value, value)) return .same;
                continue;
            }
            if (resolved.status == .contested)
                return .{ .conflict = try std.fmt.allocPrint(self.out, "the object's values for the key \"{s}\" are contested in memory", .{key}) };
            held = candidate.value;
        }
        const current = held orelse return .absent;
        if (std.mem.eql(u8, current, value)) return .same;
        return .{ .conflict = try std.fmt.allocPrint(self.out, "the value \"{s}\" conflicts with \"{s}\" in memory", .{ written, current }) };
    }

    /// The cardinality of a key, or null when the key cannot be used. A key missing from
    /// the view's committed state and from the transaction is registered as a
    /// single-valued, inherited text key; null when unregistered properties already
    /// use it.
    fn keyCardinality(self: *Adapter, key: []const u8) !?smos.Cardinality {
        if (self.key_states.get(key)) |known| return known;
        const cardinality: ?smos.Cardinality = blk: {
            if (try self.store.getKeyDefinition(self.view, key)) |definition| break :blk definition.cardinality;
            if (try self.store.keyDefinitionForWrite(self.tx, key)) |definition| break :blk definition.cardinality;
            self.store.registerKey(self.tx, .{ .key = key, .value_type = .text, .cardinality = .single, .inherited = true }) catch |err| switch (err) {
                error.PropertyKeyInUse => break :blk null,
                else => return err,
            };
            try self.registered.append(self.a, try self.out.dupe(u8, key));
            break :blk .single;
        };
        try self.key_states.put(self.a, key, cardinality);
        return cardinality;
    }

    fn holdWrite(self: *Adapter, row: usize, kind: WriteKind, target: []const u8, reason: []const u8) !void {
        try self.held_writes.append(self.a, .{ .row = row, .kind = kind, .target = try self.out.dupe(u8, target), .reason = reason });
    }

    fn finish(self: *Adapter) !void {
        const rows = try self.out.alloc(ImportedRow, self.rows.items.len);
        for (self.rows.items, rows, 0..) |row, *out, index| {
            var status: RowStatus = .held;
            var entity: ?Entity = null;
            if (row.reason == null) {
                entity = self.entities.items[row.entity.?];
                status = if (entity.?.first_row == index) entity.?.status else .matched_batch;
            }
            out.* = .{
                .item = row.piece.item,
                .piece = row.piece.index,
                .name = try self.out.dupe(u8, row.name),
                .status = status,
                .object = if (entity) |found| found.object else null,
                .match_score = if (status == .matched_memory) entity.?.score else null,
                .provenance = row.provenance,
                .confidence = row.confidence,
                .reason = row.reason,
            };
            switch (status) {
                .created => self.report.created += 1,
                .matched_memory, .matched_batch => self.report.matched += 1,
                .held => self.report.held += 1,
            }
        }
        self.report.rows = rows;
        self.report.held_writes = try self.out.dupe(HeldWrite, self.held_writes.items);
        self.report.registered_keys = try self.out.dupe([]const u8, self.registered.items);
    }
};

// Text model: query translation and generation (Sections 11.9 and 11.18) ---------------

pub const IsAQuery = struct { subject: []const u8, target: []const u8 };
pub const PropertyQuery = struct { subject: []const u8, key: []const u8, value: ?[]const u8 = null };
pub const CompareQuery = struct { left: []const u8, right: []const u8 };
pub const Query = union(enum) { is_a: IsAQuery, property: PropertyQuery, compare: CompareQuery };

/// A structured query with the model's confidence in its translation.
pub const Translation = struct { query: Query, confidence: f32 };

/// The replaceable text model at the interface. It translates a question into a
/// structured query and turns a structured answer into text. It never reads or writes
/// memory: names are resolved and conclusions are derived by the Kernel and the
/// Reasoning Engine, so replacing the model changes only the wording.
pub const TextModel = struct {
    context: *const anyopaque,
    vtable: *const VTable,

    pub const VTable = struct {
        name: []const u8,
        /// Null when the model cannot translate the question.
        translate: *const fn (context: *const anyopaque, allocator: Allocator, question: []const u8) anyerror!?Translation,
        generate: *const fn (context: *const anyopaque, allocator: Allocator, answer: *const Answer) anyerror![]const u8,
    };

    pub fn modelName(self: TextModel) []const u8 {
        return self.vtable.name;
    }

    pub fn translate(self: TextModel, allocator: Allocator, question: []const u8) !?Translation {
        return self.vtable.translate(self.context, allocator, question);
    }

    pub fn generate(self: TextModel, allocator: Allocator, answer: *const Answer) ![]const u8 {
        return self.vtable.generate(self.context, allocator, answer);
    }
};

/// A fixed-rule text model for Phase 1. It translates four English forms, "is [a] X
/// a/an Y", "what is [the] K of [a] X", "compare [a] X and/with/to [a] Y", and "how
/// does [a] X compare with/to [a] Y", and generates fixed sentences. It is a placeholder
/// for a learned model and is not evaluated as one.
pub const RuleTextModel = struct {
    /// The confidence reported for every translation it makes.
    match_confidence: f32,

    pub const model_name = "smos-rule-text-model-1";
    const rule_vtable: TextModel.VTable = .{ .name = model_name, .translate = &translateRule, .generate = &generateRule };

    pub fn model(self: *const RuleTextModel) TextModel {
        return .{ .context = self, .vtable = &rule_vtable };
    }

    fn translateRule(context: *const anyopaque, allocator: Allocator, question: []const u8) anyerror!?Translation {
        const self: *const RuleTextModel = @ptrCast(@alignCast(context));
        var words: std.ArrayListUnmanaged([]const u8) = .empty;
        defer words.deinit(allocator);
        var tokens = std.mem.tokenizeAny(u8, question, " \t\r\n?");
        while (tokens.next()) |word| try words.append(allocator, word);
        const w = words.items;
        if (w.len < 4) return null;
        const eql = std.ascii.eqlIgnoreCase;
        if (eql(w[0], "is")) {
            var index = w.len - 2;
            while (index > 1) : (index -= 1) {
                if (!eql(w[index], "a") and !eql(w[index], "an")) continue;
                const subject = try joinWords(allocator, stripArticle(w[1..index]));
                const target = try joinWords(allocator, w[index + 1 ..]);
                return .{ .query = .{ .is_a = .{ .subject = subject, .target = target } }, .confidence = self.match_confidence };
            }
            return null;
        }
        if (eql(w[0], "what") and eql(w[1], "is")) {
            var index = w.len - 2;
            while (index > 2) : (index -= 1) {
                if (!eql(w[index], "of")) continue;
                const key = try joinWords(allocator, stripArticle(w[2..index]));
                const subject = try joinWords(allocator, stripArticle(w[index + 1 ..]));
                return .{ .query = .{ .property = .{ .subject = subject, .key = key } }, .confidence = self.match_confidence };
            }
            return null;
        }
        if (eql(w[0], "compare")) {
            for (2..w.len - 1) |index| {
                if (!eql(w[index], "and") and !eql(w[index], "with") and !eql(w[index], "to")) continue;
                return try compareTranslation(allocator, w[1..index], w[index + 1 ..], self.match_confidence);
            }
            return null;
        }
        if (w.len >= 6 and eql(w[0], "how") and (eql(w[1], "does") or eql(w[1], "do"))) {
            for (3..w.len - 2) |index| {
                if (!eql(w[index], "compare")) continue;
                if (!eql(w[index + 1], "with") and !eql(w[index + 1], "to")) return null;
                return try compareTranslation(allocator, w[2..index], w[index + 2 ..], self.match_confidence);
            }
        }
        return null;
    }

    fn compareTranslation(allocator: Allocator, left: []const []const u8, right: []const []const u8, confidence: f32) !Translation {
        return .{ .query = .{ .compare = .{
            .left = try joinWords(allocator, stripArticle(left)),
            .right = try joinWords(allocator, stripArticle(right)),
        } }, .confidence = confidence };
    }

    fn generateRule(context: *const anyopaque, allocator: Allocator, answer: *const Answer) anyerror![]const u8 {
        _ = context;
        const body = switch (answer.status) {
            .clarification_needed => try allocator.dupe(u8, answer.reason.?),
            .could_not_determine => try std.fmt.allocPrint(allocator, "I could not determine this: {s}.", .{answer.reason.?}),
            .answered => switch (answer.translation.?.query) {
                .is_a => try std.fmt.allocPrint(allocator, "Yes: {s}, with {s}. The trace has {d} executed steps.", .{
                    answer.statement.?,
                    try confidenceText(allocator, answer.confidence.?),
                    answer.steps(),
                }),
                .property => try std.fmt.allocPrint(allocator, "The {s} of {s} is {s}, with {s}. The trace has {d} executed steps.", .{
                    answer.key.?,
                    answer.subject_name.?,
                    answer.value.?,
                    try confidenceText(allocator, answer.confidence.?),
                    answer.steps(),
                }),
                .compare => try comparisonText(allocator, answer),
            },
            .contested => blk: {
                var values: std.ArrayListUnmanaged([]const u8) = .empty;
                for (answer.alternatives) |alternative| {
                    try values.append(allocator, try std.fmt.allocPrint(allocator, "{s} ({d:.3})", .{ alternative.value, alternative.confidence }));
                }
                break :blk try std.fmt.allocPrint(allocator, "Contested: the {s} of {s} has conflicting values {s}; none is chosen. The trace has {d} executed steps.", .{
                    answer.key.?,
                    answer.subject_name.?,
                    try std.mem.join(allocator, ", ", values.items),
                    answer.steps(),
                });
            },
        };
        return std.mem.concat(allocator, u8, &.{ body, try storedText(allocator, answer) });
    }
};

/// A note on the stored conclusions that answer the same question, stale ones labeled.
fn storedText(allocator: Allocator, answer: *const Answer) ![]const u8 {
    if (answer.stored.len == 0) return "";
    var parts: std.ArrayListUnmanaged([]const u8) = .empty;
    for (answer.stored) |item| {
        try parts.append(allocator, try std.fmt.allocPrint(allocator, "conclusion {d} ({s}, {s})", .{
            item.id, @tagName(item.status), @tagName(item.freshness),
        }));
    }
    return std.fmt.allocPrint(allocator, " Stored conclusions on this question: {s}; a stale conclusion is not used.", .{
        try std.mem.join(allocator, ", ", parts.items),
    });
}

fn stripArticle(words: []const []const u8) []const []const u8 {
    if (words.len < 2) return words;
    for ([_][]const u8{ "a", "an", "the" }) |article| {
        if (std.ascii.eqlIgnoreCase(words[0], article)) return words[1..];
    }
    return words;
}

fn joinWords(allocator: Allocator, words: []const []const u8) ![]const u8 {
    return std.mem.join(allocator, " ", words);
}

fn confidenceText(allocator: Allocator, confidence: smos.ConclusionConfidence) ![]const u8 {
    return switch (confidence.form) {
        .interval => std.fmt.allocPrint(allocator, "confidence between {d:.3} and {d:.3}", .{ confidence.value, confidence.upper.? }),
        else => std.fmt.allocPrint(allocator, "confidence {d:.3}", .{confidence.value}),
    };
}

/// Lists the keys of each comparison category; contested keys are named, not resolved.
fn comparisonText(allocator: Allocator, answer: *const Answer) ![]const u8 {
    const comparison = &answer.comparison.?;
    const categories = [_]smos.ComparisonCategory{ .shared, .different, .contested, .left_only, .right_only };
    var parts: [categories.len][]const u8 = undefined;
    for (categories, &parts) |category, *part| {
        var keys: std.ArrayListUnmanaged([]const u8) = .empty;
        for (comparison.entries) |entry| {
            if (entry.category == category) try keys.append(allocator, entry.key);
        }
        part.* = if (keys.items.len == 0) "none" else try std.mem.join(allocator, ", ", keys.items);
    }
    return std.fmt.allocPrint(allocator, "{s} compared with {s}: shared: {s}; different: {s}; contested: {s}; only {s}: {s}; only {s}: {s}. The trace has {d} executed steps.", .{
        answer.subject_name.?, answer.target_name.?, parts[0],             parts[1], parts[2],
        answer.subject_name.?, parts[3],             answer.target_name.?, parts[4], answer.steps(),
    });
}

// Answering a question (Phase 1 interface) --------------------------------------------

pub const AnswerStatus = enum {
    /// A complete search derived the conclusion, or a complete comparison was made. A
    /// comparison that finds contested keys is answered and lists them as contested.
    answered,
    /// The values conflict; each is reported with its confidence and none is chosen.
    contested,
    /// Nothing is concluded; `reason` says why.
    could_not_determine,
    /// The user must choose a mode first.
    clarification_needed,
};

/// One LOOKUP_BY_NAME call made while answering.
pub const NameLookup = struct {
    name: []const u8,
    /// Set when exactly one object has the best score.
    object: ?ObjectId = null,
    score: ?f32 = null,
    /// Real-world candidates returned.
    matches: usize = 0,
};

pub const AnswerOptions = struct {
    mode: goals.ModeRequest = .{},
    /// Factual answers and brainstorm proposals read only the real world, so
    /// `visible_worlds` is replaced. A fiction proposal keeps a list the caller set.
    view: smos.ViewOptions = .{},
    limits: reasoning.Options = .{},
    /// When false, a non-factual mode is withheld. That is the Phase 1 answer path,
    /// and it is what the frozen mode evaluation measures. When true, an explicitly
    /// selected non-factual mode is answered as a labeled proposal and is not staged.
    allow_nonfactual: bool = false,
};

/// A stored conclusion as an answer reports it, copied into the answer.
pub const StoredConclusion = struct {
    id: smos.ConclusionId,
    version: u32,
    statement: []const u8,
    status: smos.ConclusionStatus,
    confidence: smos.ConclusionConfidence,
    freshness: smos.Freshness,
};

pub const Answer = struct {
    arena: *std.heap.ArenaAllocator,
    question: []const u8 = "",
    model: []const u8 = "",
    mode: ?goals.ModeSelection = null,
    translation: ?Translation = null,
    status: AnswerStatus = .could_not_determine,
    reason: ?[]const u8 = null,
    epoch: ?smos.Epoch = null,
    lookups: []const NameLookup = &.{},
    subject_name: ?[]const u8 = null,
    target_name: ?[]const u8 = null,
    key: ?[]const u8 = null,
    value: ?[]const u8 = null,
    /// The concluded statement of an answered question. A contested answer has none,
    /// because the Reasoning Engine's statement names one of the alternatives.
    statement: ?[]const u8 = null,
    confidence: ?smos.ConclusionConfidence = null,
    alternatives: []const reasoning.Alternative = &.{},
    /// The Reasoning Engine's executed primitive calls (I5).
    trace: []const reasoning.TraceStep = &.{},
    deduction: ?reasoning.Deduction = null,
    comparison: ?reasoning.Comparison = null,
    /// Stored conclusions that answer the same question at the answer's epoch, each
    /// with its freshness label (I9). The answer rests on its own derivation: a current
    /// one is reported beside it, and a stale one is reported as stale and never used.
    stored: []const StoredConclusion = &.{},
    /// False when the view's budget ran out before the stored conclusions were listed.
    stored_listed: bool = false,
    text: []const u8 = "",
    /// Set when a non-factual mode was answered as a proposal. The proposal is not
    /// knowledge, and `proposal` refuses to stage it.
    proposal_only: bool = false,

    pub fn deinit(self: *Answer) void {
        if (self.deduction) |*deduction| deduction.deinit();
        if (self.comparison) |*comparison| comparison.deinit();
        const child = self.arena.child_allocator;
        self.arena.deinit();
        child.destroy(self.arena);
    }

    /// Executed steps: the name lookups and the Reasoning Engine's primitive calls.
    pub fn steps(self: *const Answer) usize {
        return self.lookups.len + self.trace.len;
    }

    /// The conclusion the answer rests on, as a candidate for the Kernel. A comparison
    /// proposes the plan on the comparison. The answer's displayed statement stays
    /// empty; the plan statement is the category text.
    pub fn proposal(self: *const Answer, goal: ?smos.GoalId, provenance: ?ProvenanceId) !smos.ConclusionInput {
        if (self.status != .answered) return error.NothingDerived;
        if (self.proposal_only) return error.ProposalNotKnowledge;
        if (self.comparison) |comparison| return comparison.proposal(goal, provenance);
        const deduction = self.deduction orelse return error.NoConclusionPlan;
        return deduction.proposal(goal, provenance);
    }
};

/// Answers a question through the text model, the Kernel's name lookup, and the
/// Reasoning Engine: select the mode, translate the question, resolve each name in a
/// real-world view, deduce or compare, and generate text from the structured answer.
/// Answering writes nothing to memory; it counts a use of each stored conclusion that
/// answers the same question, which orders the stale queue. Any name that does not
/// resolve to exactly one object stops the answer with a reason; Phase 1 has no sense
/// resolution.
pub fn answerQuery(store: *KernelStore, text_model: TextModel, question: []const u8, options: AnswerOptions) !Answer {
    const arena = try store.allocator.create(std.heap.ArenaAllocator);
    arena.* = std.heap.ArenaAllocator.init(store.allocator);
    var answer: Answer = .{ .arena = arena };
    errdefer answer.deinit();
    const a = arena.allocator();
    answer.question = try a.dupe(u8, question);
    answer.model = try a.dupe(u8, text_model.modelName());
    try resolveAnswer(store, text_model, &answer, options);
    const generated = try text_model.generate(a, &answer);
    // The interface, not the text model, states the selected mode, so no model can omit it.
    // A proposal is labeled here so the text model cannot present it as stored knowledge.
    const proposal_label = "This is a labeled proposal and is not stored as knowledge. ";
    answer.text = if (answer.mode) |selection| blk: {
        const statement = try modeStatement(a, selection);
        if (answer.proposal_only) break :blk try std.mem.concat(a, u8, &.{ statement, proposal_label, generated });
        break :blk try std.mem.concat(a, u8, &.{ statement, generated });
    } else generated;
    return answer;
}

/// The statement that begins the text of every answer with a selected mode (Section 11.25).
pub fn modeStatement(allocator: Allocator, selection: goals.ModeSelection) ![]const u8 {
    const name = switch (selection.mode) {
        .factual => "Factual",
        .brainstorm => "Brainstorm",
        .fiction => "Fiction",
    };
    const how = switch (selection.source) {
        .explicit => "as requested",
        .inherited => "continued from the enclosing context",
        .outside_context => "outside the current context",
        .fallback => "by default",
        .inferred => "inferred from the supplied proposal",
    };
    return std.fmt.allocPrint(allocator, "{s} mode, {s}. ", .{ name, how });
}

fn resolveAnswer(store: *KernelStore, text_model: TextModel, answer: *Answer, options: AnswerOptions) !void {
    const a = answer.arena.allocator();
    switch (goals.selectMode(options.mode)) {
        .clarify => |message| {
            answer.status = .clarification_needed;
            answer.reason = message;
            return;
        },
        .selected => |selection| {
            answer.mode = selection;
            if (selection.mode != .factual and !options.allow_nonfactual) {
                answer.reason = try std.fmt.allocPrint(a, "Phase 1 answers only in the factual mode; the {s} mode belongs to Phase 2", .{@tagName(selection.mode)});
                return;
            }
            if (selection.mode != .factual) answer.proposal_only = true;
        },
    }
    const translated = (try text_model.translate(a, answer.question)) orelse {
        answer.reason = "the text model could not translate the question into a structured query";
        return;
    };
    try validateTranslation(translated);
    answer.translation = translated;

    var view_options = options.view;
    const keep_named_worlds = answer.proposal_only and answer.mode.?.mode == .fiction and options.view.visible_worlds != null;
    if (!keep_named_worlds) view_options.visible_worlds = &.{};
    var view = try store.openViewWithOptions(view_options);
    defer store.closeView(&view) catch {};
    answer.epoch = view.epoch;
    var lookups: std.ArrayListUnmanaged(NameLookup) = .empty;
    var question: smos.ConclusionQuestion = undefined;
    switch (translated.query) {
        .is_a => |query| {
            const subject = (try resolveName(store, view, answer, &lookups, query.subject)) orelse return;
            const target = (try resolveName(store, view, answer, &lookups, query.target)) orelse return;
            answer.subject_name = try a.dupe(u8, subject.name);
            answer.target_name = try a.dupe(u8, target.name);
            if (subject.id == target.id) {
                answer.reason = "the question asks whether an object is itself";
                return;
            }
            answer.deduction = try reasoning.deduceIsA(store, view, subject.id, target.id, options.limits);
            question = .{ .kind = .is_a, .subject = subject.id, .target = target.id };
        },
        .property => |query| {
            const subject = (try resolveName(store, view, answer, &lookups, query.subject)) orelse return;
            answer.subject_name = try a.dupe(u8, subject.name);
            answer.key = try a.dupe(u8, query.key);
            answer.deduction = try reasoning.deduceProperty(store, view, subject.id, query.key, query.value, options.limits);
            question = .{ .kind = .property_value, .subject = subject.id, .key = answer.key };
        },
        .compare => |query| {
            const left = (try resolveName(store, view, answer, &lookups, query.left)) orelse return;
            const right = (try resolveName(store, view, answer, &lookups, query.right)) orelse return;
            answer.subject_name = try a.dupe(u8, left.name);
            answer.target_name = try a.dupe(u8, right.name);
            if (left.id == right.id) {
                answer.reason = "the question compares an object with itself";
                return;
            }
            answer.comparison = try reasoning.compare(store, view, left.id, right.id, options.limits);
            const comparison = &answer.comparison.?;
            answer.trace = comparison.trace;
            if (comparison.outcome != .compared) {
                answer.reason = comparison.reason;
                return;
            }
            answer.status = .answered;
            question = .{ .kind = .comparison, .subject = comparison.left, .target = comparison.right };
            if (!answer.proposal_only) try listStored(store, view, answer, question);
            return;
        },
    }
    const deduction = &answer.deduction.?;
    answer.trace = deduction.trace;
    if (!answer.proposal_only) try listStored(store, view, answer, question);
    if (deduction.confidence) |confidence| {
        if (confidence.form == .contested) {
            answer.status = .contested;
            answer.confidence = confidence;
            answer.alternatives = deduction.alternatives;
            return;
        }
    }
    if (deduction.outcome != .derived) {
        answer.reason = deduction.reason;
        return;
    }
    answer.status = .answered;
    answer.statement = deduction.statement;
    answer.confidence = deduction.confidence;
    if (deduction.plan.kind == .property_value) answer.value = deduction.plan.value;
}

/// Lists the stored conclusions that answer the question and counts a use of each.
fn listStored(store: *KernelStore, view: smos.View, answer: *Answer, question: smos.ConclusionQuestion) !void {
    const a = answer.arena.allocator();
    var found = store.findConclusions(view, question) catch |err| switch (err) {
        error.BudgetExhausted, error.TimeBudgetExhausted => return,
        else => return err,
    };
    defer found.deinit(store.allocator);
    const stored = try a.alloc(StoredConclusion, found.items.len);
    for (found.items, stored) |item, *copy| {
        var confidence = item.record.confidence;
        confidence.alternatives = try a.dupe(f32, confidence.alternatives);
        copy.* = .{
            .id = item.record.id,
            .version = item.record.version,
            .statement = try a.dupe(u8, item.record.statement),
            .status = item.record.status,
            .confidence = confidence,
            .freshness = item.freshness,
        };
        try store.recordConclusionUse(view, item.record.id);
    }
    answer.stored = stored;
    answer.stored_listed = true;
}

fn validateTranslation(translation: Translation) !void {
    if (std.math.isNan(translation.confidence) or translation.confidence < 0 or translation.confidence > 1)
        return error.InvalidTranslation;
    switch (translation.query) {
        .is_a => |query| if (!hasText(query.subject) or !hasText(query.target)) return error.InvalidTranslation,
        .property => |query| {
            if (!hasText(query.subject) or !hasText(query.key)) return error.InvalidTranslation;
            if (query.value) |wanted| {
                if (!hasText(wanted)) return error.InvalidTranslation;
            }
        },
        .compare => |query| if (!hasText(query.left) or !hasText(query.right)) return error.InvalidTranslation,
    }
}

/// LOOKUP_BY_NAME for one name of the question. Fictional objects are skipped. On no
/// match, a tie, or an exhausted budget, the answer's reason is set and null returned.
fn resolveName(
    store: *KernelStore,
    view: smos.View,
    answer: *Answer,
    lookups: *std.ArrayListUnmanaged(NameLookup),
    name: []const u8,
) !?smos.ObjectCore {
    const a = answer.arena.allocator();
    var matches = store.lookupByNameScored(view, name, .{}) catch |err| switch (err) {
        error.BudgetExhausted, error.TimeBudgetExhausted => {
            answer.reason = "the view's budget was exhausted during name lookup";
            return null;
        },
        else => return err,
    };
    defer matches.deinit(store.allocator);
    var top: ?smos.NameMatch = null;
    var tied: usize = 0;
    var candidates: usize = 0;
    for (matches.items) |candidate| {
        if (candidate.object.fictional) continue;
        candidates += 1;
        if (top) |leader| {
            if (candidate.score == leader.score) tied += 1;
        } else {
            top = candidate;
            tied = 1;
        }
    }
    var record: NameLookup = .{ .name = try a.dupe(u8, name), .matches = candidates };
    if (top) |leader| {
        record.score = leader.score;
        if (tied == 1) record.object = leader.object.id;
    }
    try lookups.append(a, record);
    answer.lookups = lookups.items;
    const found = top orelse {
        answer.reason = try std.fmt.allocPrint(a, "no real-world object in memory is named \"{s}\"", .{name});
        return null;
    };
    if (tied > 1) {
        answer.reason = try std.fmt.allocPrint(a, "the name \"{s}\" matches {d} objects equally well, and Phase 1 resolves entities by name only", .{ name, tied });
        return null;
    }
    return found.object;
}

// Tests --------------------------------------------------------------------------------

const testing = std.testing;
const route_settings: RouteSettings = .{ .hold_below = 0.7 };
const import_settings: ImportSettings = .{ .default_confidence = 0.8, .confidence_cap = 0.9, .match_threshold = 0.9 };
const test_model: RuleTextModel = .{ .match_confidence = 0.9 };
const tsv_type = "text/tab-separated-values";

const taxonomy_tsv =
    "name\tparent\tconfidence\tdiet\n" ++
    "animal\t\t\t\n" ++
    "Mammal\tAnimal\t0.95\t\n" ++
    "Cat\tMammal\t0.99\tmeat\n" ++
    "Tiger\tCat\t\t\n" ++
    "Lion\tcat\t0.85\t\n" ++
    "cat\tAnimal\t\t\n" ++
    "Ghost\tUnknown Thing\t\t\n" ++
    "Spirit\tGhost\t\t\n" ++
    "\tAnimal\t\t\n" ++
    "Bad\tAnimal\t1.5\t\n";

const crlf_tsv = "name\tparent\r\nCat\tAnimal\r\n\r\nDog\tAnimal\textra\r\nCow\tAnimal";
const notes_text = "# Big cats\nIs a Tiger an Animal? Tigers hunt at night.\n\nWhat is the diet of a Tiger?\n# Notes\nUnfinished thought";

/// Every non-whitespace byte lies in exactly one piece, and no byte in two.
fn expectCovered(routing: *const Routing) !void {
    for (routing.bytes, 0..) |byte, index| {
        var count: usize = 0;
        for (routing.pieces) |piece| {
            if (index >= piece.start and index < piece.end) count += 1;
        }
        if (std.ascii.isWhitespace(byte)) {
            try testing.expect(count <= 1);
        } else {
            try testing.expectEqual(@as(usize, 1), count);
        }
    }
}

fn expectHeldWhole(routing: *const Routing, reason: []const u8) !void {
    try testing.expectEqual(@as(usize, 1), routing.pieces.len);
    const piece = routing.pieces[0];
    try testing.expectEqual(Granularity.item, piece.granularity);
    try testing.expectEqual(Channel.holding, piece.channel);
    try testing.expectEqual(Priority.review, piece.priority);
    try testing.expectEqual(@as(usize, 0), piece.start);
    try testing.expectEqual(routing.bytes.len, piece.end);
    try testing.expectEqualStrings(reason, piece.held_reason.?);
}

fn seedObject(store: *KernelStore, name: []const u8, options: smos.ObjectOptions) !ObjectId {
    const tx = try store.begin();
    var with = options;
    with.provenance = try store.registerProvenance(tx, "test:seed", "seeded by the test");
    const id = try store.putObjectWithOptions(tx, 0, name, "", 0.9, with);
    _ = try store.commit(tx);
    return id;
}

/// Routes a TSV item, stages it, drains the queue, imports every routed piece in one
/// transaction, and commits.
fn importText(store: *KernelStore, tsv: []const u8, settings: ImportSettings) !ImportReport {
    var routing = try routeInput(testing.allocator, .{ .bytes = tsv, .source = "test:taxonomy.tsv", .media_type = tsv_type }, route_settings);
    defer routing.deinit();
    var queue = IngestionQueue.init(testing.allocator);
    defer queue.deinit();
    _ = try queue.stage(&routing);
    var pieces: std.ArrayListUnmanaged(QueuedPiece) = .empty;
    defer pieces.deinit(testing.allocator);
    while (queue.next()) |piece| try pieces.append(testing.allocator, piece);
    const tx = try store.begin();
    var view = try store.openViewWithOptions(.{});
    defer store.closeView(&view) catch {};
    var report = importTaxonomy(store, tx, view, pieces.items, settings) catch |err| {
        store.rollback(tx) catch {};
        return err;
    };
    errdefer report.deinit();
    _ = try store.commit(tx);
    return report;
}

const Snapshot = struct {
    epoch: smos.Epoch,
    next_object: u64,
    next_edge: u64,
    next_provenance: u64,
    next_conclusion: u64,

    fn take(store: *const KernelStore) Snapshot {
        return .{
            .epoch = store.epoch,
            .next_object = store.next_object,
            .next_edge = store.next_edge,
            .next_provenance = store.next_provenance,
            .next_conclusion = store.next_conclusion,
        };
    }
};

/// A second text model for the replaceability test: "isa X Y" and "prop X key".
const CommandTextModel = struct {
    confidence: f32,

    const command_vtable: TextModel.VTable = .{ .name = "test-command-model", .translate = &translateCommand, .generate = &generateCommand };

    fn textModel(self: *const CommandTextModel) TextModel {
        return .{ .context = self, .vtable = &command_vtable };
    }

    fn translateCommand(context: *const anyopaque, allocator: Allocator, question: []const u8) anyerror!?Translation {
        const self: *const CommandTextModel = @ptrCast(@alignCast(context));
        var words = std.mem.tokenizeScalar(u8, question, ' ');
        const verb = words.next() orelse return null;
        const first = words.next() orelse return null;
        const second = words.next() orelse return null;
        if (std.mem.eql(u8, verb, "isa"))
            return .{ .query = .{ .is_a = .{ .subject = try allocator.dupe(u8, first), .target = try allocator.dupe(u8, second) } }, .confidence = self.confidence };
        if (std.mem.eql(u8, verb, "prop"))
            return .{ .query = .{ .property = .{ .subject = try allocator.dupe(u8, first), .key = try allocator.dupe(u8, second) } }, .confidence = self.confidence };
        return null;
    }

    fn generateCommand(context: *const anyopaque, allocator: Allocator, answer: *const Answer) anyerror![]const u8 {
        _ = context;
        return std.fmt.allocPrint(allocator, "[{s}] {s}", .{ @tagName(answer.status), answer.statement orelse answer.reason orelse "" });
    }
};

test "Screen 1 routes by declared media type, then file extension, then content" {
    {
        var routing = try routeInput(testing.allocator, .{
            .bytes = "name\tparent\nCat\tAnimal\n",
            .source = "test:declared",
            .media_type = "Text/Tab-Separated-Values; charset=\"UTF-8\"",
        }, route_settings);
        defer routing.deinit();
        try expectCovered(&routing);
        try testing.expectEqual(Modality.tabular, routing.modality);
        try testing.expectEqual(TableFormat.tsv, routing.table_format.?);
        try testing.expectEqual(Structure.structured, routing.structure);
        try testing.expectEqual(@as(f32, 1), routing.format_confidence);
        try testing.expectEqual(@as(usize, 3), routing.screens.len);
        try testing.expectEqualStrings("media type", routing.screens[0].rule);
        try testing.expectEqualStrings("Text/Tab-Separated-Values is tabular (TSV)", routing.screens[0].decision);
        try testing.expectEqualStrings("declared UTF-8; the bytes are valid UTF-8", routing.screens[1].decision);
        try testing.expectEqualStrings("unknown source; routing never raises it", routing.screens[2].decision);
        try testing.expectEqual(@as(usize, 2), routing.pieces.len);
        try testing.expectEqual(Channel.taxonomy_import, routing.pieces[1].channel);
    }
    {
        var routing = try routeInput(testing.allocator, .{
            .bytes = "name\tparent\nCat\tAnimal",
            .source = "test:extension",
            .file_name = "data/Taxonomy.TSV",
            .trust = .verified,
        }, route_settings);
        defer routing.deinit();
        try testing.expectEqual(Modality.tabular, routing.modality);
        try testing.expectEqual(@as(f32, 0.9), routing.format_confidence);
        try testing.expectEqualStrings("file extension", routing.screens[0].rule);
        try testing.expectEqualStrings("verified source; routing never raises it", routing.screens[2].decision);
        try testing.expectEqual(@as(f32, 0.9), routing.pieces[1].confidence);
        try testing.expectEqual(Channel.taxonomy_import, routing.pieces[1].channel);
        try testing.expectEqual(Priority.ingestion, routing.pieces[1].priority);
    }
    {
        // No usable metadata: the content check reads text at 0.6, below the threshold.
        var routing = try routeInput(testing.allocator, .{
            .bytes = "Is a cat an animal?",
            .source = "test:content",
            .file_name = "notes.xyz",
        }, route_settings);
        defer routing.deinit();
        try testing.expectEqual(Modality.text, routing.modality);
        try testing.expectEqualStrings("content", routing.screens[0].rule);
        try testing.expectEqual(@as(usize, 1), routing.pieces.len);
        try testing.expectEqual(@as(f32, 0.6), routing.pieces[0].confidence);
        try testing.expectEqual(Channel.holding, routing.pieces[0].channel);
        try testing.expectEqualStrings("routed with confidence 0.60, below the holding threshold 0.70", routing.pieces[0].held_reason.?);
    }
    try testing.expectError(error.MissingSource, routeInput(testing.allocator, .{ .bytes = "x", .source = " \t" }, route_settings));
    try testing.expectError(error.InvalidRouteSettings, routeInput(testing.allocator, .{ .bytes = "x", .source = "test:x" }, .{ .hold_below = std.math.nan(f32) }));
    try testing.expectError(error.InvalidRouteSettings, routeInput(testing.allocator, .{ .bytes = "x", .source = "test:x" }, .{ .hold_below = 1.5 }));
}

test "Screen 1 holds whole items that no Phase 1 channel can take, with a reason" {
    const Case = struct { item: RawItem, reason: []const u8, structure: Structure = .not_assessed };
    const cases = [_]Case{
        .{ .item = .{ .bytes = "\x89PNG", .source = "test:png", .media_type = "image/png" }, .reason = "no Phase 1 channel handles image items" },
        .{ .item = .{ .bytes = "const x = 1;", .source = "test:zig", .file_name = "main.zig" }, .reason = "no Phase 1 channel handles code items" },
        .{ .item = .{ .bytes = "PK", .source = "test:zip", .media_type = "application/zip" }, .reason = "the declared media type application/zip is not recognized" },
        .{ .item = .{ .bytes = "caf\xe9", .source = "test:latin", .media_type = "text/plain; charset=ISO-8859-1" }, .reason = "the declared encoding ISO-8859-1 is not supported in Phase 1" },
        .{ .item = .{ .bytes = "caf\xe9", .source = "test:invalid", .media_type = "text/plain" }, .reason = "the bytes are not valid UTF-8" },
        .{ .item = .{ .bytes = "a\x00b", .source = "test:nul" }, .reason = "neither the declared metadata nor the content identifies the format" },
        .{ .item = .{ .bytes = "", .source = "test:empty", .media_type = "text/plain" }, .reason = "the item has no content", .structure = .unstructured },
        .{ .item = .{ .bytes = "\n \r\n", .source = "test:blank", .media_type = tsv_type }, .reason = "the item has no content", .structure = .structured },
    };
    for (cases) |entry| {
        var routing = try routeInput(testing.allocator, entry.item, route_settings);
        defer routing.deinit();
        try expectHeldWhole(&routing, entry.reason);
        try testing.expectEqual(entry.structure, routing.structure);
        try testing.expectEqualStrings("source trust", routing.screens[routing.screens.len - 1].rule);
    }
}

test "Screen 2 splits a table into a header and rows and holds what does not fit" {
    {
        var routing = try routeInput(testing.allocator, .{ .bytes = crlf_tsv, .source = "test:crlf", .media_type = tsv_type }, route_settings);
        defer routing.deinit();
        try expectCovered(&routing);
        try testing.expectEqual(@as(usize, 2), routing.schema.len);
        try testing.expectEqualStrings("parent", routing.schema[1]);
        const Expected = struct { text: []const u8, granularity: Granularity, channel: Channel };
        const expected = [_]Expected{
            .{ .text = "name\tparent", .granularity = .header, .channel = .taxonomy_import },
            .{ .text = "Cat\tAnimal", .granularity = .row, .channel = .taxonomy_import },
            .{ .text = "Dog\tAnimal\textra", .granularity = .row, .channel = .holding },
            .{ .text = "Cow\tAnimal", .granularity = .row, .channel = .taxonomy_import },
        };
        try testing.expectEqual(expected.len, routing.pieces.len);
        for (routing.pieces, expected) |piece, want| {
            try testing.expectEqualStrings(want.text, routing.pieceText(piece));
            try testing.expectEqual(want.granularity, piece.granularity);
            try testing.expectEqual(want.channel, piece.channel);
        }
        try testing.expectEqualStrings("the row has 3 fields and the header has 2", routing.pieces[2].held_reason.?);
        try testing.expectEqual(Priority.review, routing.pieces[2].priority);
        try testing.expectEqual(@as(f32, 1), routing.pieces[3].confidence);
    }
    {
        var routing = try routeInput(testing.allocator, .{ .bytes = "id,label\n1,cat\n", .source = "test:csv", .media_type = "text/csv" }, route_settings);
        defer routing.deinit();
        try expectCovered(&routing);
        try testing.expectEqual(@as(usize, 2), routing.pieces.len);
        try testing.expectEqualStrings(
            "no Phase 1 import adapter accepts this table schema; the taxonomy adapter needs name and parent columns",
            routing.pieces[0].held_reason.?,
        );
        try testing.expectEqualStrings("the table's header was not accepted", routing.pieces[1].held_reason.?);
        try testing.expectEqual(@as(usize, 0), routing.schema.len);
    }
    {
        var routing = try routeInput(testing.allocator, .{ .bytes = "name,parent\n\"Cat, Big\",Animal\nDog,Animal", .source = "test:quoted", .media_type = "text/csv" }, route_settings);
        defer routing.deinit();
        try expectCovered(&routing);
        try testing.expectEqual(@as(usize, 3), routing.pieces.len);
        try testing.expectEqualStrings(quoted_csv_reason, routing.pieces[1].held_reason.?);
        try testing.expectEqual(Channel.taxonomy_import, routing.pieces[2].channel);
    }
    {
        var routing = try routeInput(testing.allocator, .{ .bytes = "Name\tname\tparent\nCat\tCat\tAnimal", .source = "test:repeated", .media_type = tsv_type }, route_settings);
        defer routing.deinit();
        try testing.expectEqualStrings("the table header has an empty or repeated column name", routing.pieces[0].held_reason.?);
        try testing.expectEqual(Channel.holding, routing.pieces[1].channel);
    }
}

test "Screen 2 splits text into headings and sentences and sends questions to query translation" {
    var routing = try routeInput(testing.allocator, .{ .bytes = notes_text, .source = "test:notes", .media_type = "text/markdown" }, route_settings);
    defer routing.deinit();
    try expectCovered(&routing);
    try testing.expectEqual(Structure.unstructured, routing.structure);
    const Expected = struct { text: []const u8, granularity: Granularity, section: u32, channel: Channel };
    const expected = [_]Expected{
        .{ .text = "# Big cats", .granularity = .heading, .section = 1, .channel = .holding },
        .{ .text = "Is a Tiger an Animal?", .granularity = .sentence, .section = 1, .channel = .text_query },
        .{ .text = "Tigers hunt at night.", .granularity = .sentence, .section = 1, .channel = .holding },
        .{ .text = "What is the diet of a Tiger?", .granularity = .sentence, .section = 1, .channel = .text_query },
        .{ .text = "# Notes", .granularity = .heading, .section = 2, .channel = .holding },
        .{ .text = "Unfinished thought", .granularity = .sentence, .section = 2, .channel = .holding },
    };
    try testing.expectEqual(expected.len, routing.pieces.len);
    for (routing.pieces, expected) |piece, want| {
        try testing.expectEqualStrings(want.text, routing.pieceText(piece));
        try testing.expectEqual(want.granularity, piece.granularity);
        try testing.expectEqual(want.section, piece.section);
        try testing.expectEqual(want.channel, piece.channel);
    }
    try testing.expectEqual(@as(f32, 0.9), routing.pieces[1].confidence);
    try testing.expectEqual(Priority.interactive, routing.pieces[1].priority);
    try testing.expectEqualStrings(heading_reason, routing.pieces[0].held_reason.?);
    try testing.expectEqualStrings(statement_reason, routing.pieces[2].held_reason.?);

    // A period inside a number does not end a sentence.
    var numbers = try routeInput(testing.allocator, .{ .bytes = "A cat weighs 4.5 kg. Is it heavy?", .source = "test:numbers", .media_type = "text/plain" }, route_settings);
    defer numbers.deinit();
    try testing.expectEqual(@as(usize, 2), numbers.pieces.len);
    try testing.expectEqualStrings("A cat weighs 4.5 kg.", numbers.pieceText(numbers.pieces[0]));
}

test "the ingestion queue dispatches by priority and keeps held pieces with their origin" {
    var queue = IngestionQueue.init(testing.allocator);
    defer queue.deinit();
    {
        var table = try routeInput(testing.allocator, .{ .bytes = crlf_tsv, .source = "test:crlf", .media_type = tsv_type }, route_settings);
        defer table.deinit();
        try testing.expectEqual(@as(u64, 1), try queue.stage(&table));
        var notes = try routeInput(testing.allocator, .{ .bytes = notes_text, .source = "test:notes", .media_type = "text/markdown" }, route_settings);
        defer notes.deinit();
        try testing.expectEqual(@as(u64, 2), try queue.stage(&notes));
    }
    // The routings are released; the queued copies remain.
    const order = [_][2]usize{ .{ 2, 1 }, .{ 2, 3 }, .{ 1, 0 }, .{ 1, 1 }, .{ 1, 3 } };
    for (order, 0..) |want, position| {
        const piece = queue.next().?;
        try testing.expectEqual(@as(u64, want[0]), piece.item);
        try testing.expectEqual(want[1], piece.index);
        if (position == 0) try testing.expectEqualStrings("Is a Tiger an Animal?", piece.bytes);
    }
    try testing.expect(queue.next() == null);
    const parked = queue.held();
    try testing.expectEqual(@as(usize, 5), parked.len);
    try testing.expectEqualStrings("Dog\tAnimal\textra", parked[0].bytes);
    try testing.expectEqualStrings("the row has 3 fields and the header has 2", parked[0].held_reason.?);
    try testing.expectEqualStrings("test:crlf", parked[0].source);
    try testing.expectEqual(@as(usize, 2), parked[0].schema.len);
    try testing.expectEqual(@as(usize, 4), parked[0].screens.len);
    try testing.expectEqualStrings("table row", parked[0].screens[3].rule);
    try testing.expectEqual(@as(u64, 2), parked[1].item);
    try testing.expectEqual(Granularity.heading, parked[1].granularity);
}

test "the taxonomy adapter resolves names in the batch and in memory, caps confidence, and records provenance" {
    var store = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer store.deinit();
    {
        var report = try importText(&store, taxonomy_tsv, import_settings);
        defer report.deinit();
        try testing.expectEqual(@as(usize, 10), report.rows.len);
        try testing.expectEqual(@as(usize, 5), report.created);
        try testing.expectEqual(@as(usize, 1), report.matched);
        try testing.expectEqual(@as(usize, 4), report.held);
        try testing.expectEqual(@as(usize, 5), report.links_staged);
        try testing.expectEqual(@as(usize, 0), report.links_existing);
        try testing.expectEqual(@as(usize, 1), report.properties_staged);
        try testing.expectEqual(@as(usize, 0), report.held_writes.len);
        try testing.expectEqual(@as(usize, 1), report.registered_keys.len);
        try testing.expectEqualStrings("diet", report.registered_keys[0]);

        const statuses = [_]RowStatus{ .created, .created, .created, .created, .created, .matched_batch, .held, .held, .held, .held };
        const objects = [_]?ObjectId{ 1, 2, 3, 4, 5, 3, null, null, null, null };
        for (report.rows, statuses, objects, 0..) |row, status, object, index| {
            try testing.expectEqual(status, row.status);
            try testing.expectEqual(object, row.object);
            try testing.expectEqual(index + 1, row.piece);
            try testing.expectEqual(@as(u64, 1), row.item);
        }
        try testing.expectEqualStrings("the parent \"Unknown Thing\" is not in the batch or in memory", report.rows[6].reason.?);
        try testing.expectEqualStrings("the parent \"Ghost\" was held", report.rows[7].reason.?);
        try testing.expectEqualStrings("the row has no name", report.rows[8].reason.?);
        try testing.expectEqualStrings("the confidence is outside 0 to 1", report.rows[9].reason.?);
        try testing.expectEqual(@as(f32, 0.9), report.rows[1].confidence);
        try testing.expectEqual(@as(f32, 0.9), report.rows[2].confidence);
        try testing.expectEqual(@as(f32, 0.8), report.rows[3].confidence);
        try testing.expectEqual(@as(f32, 0.85), report.rows[4].confidence);
        try testing.expect(report.rows[6].provenance == null);

        var view = try store.openViewWithOptions(.{});
        defer store.closeView(&view) catch {};
        try testing.expectEqualStrings("animal", (try store.getObject(view, 1)).name);
        var audit = try store.auditProvenance(view);
        defer audit.deinit(store.allocator);
        try testing.expect(audit.complete());
        const tiger = (try store.getProvenance(view, report.rows[3].provenance.?)).?;
        try testing.expectEqualStrings("test:taxonomy.tsv", tiger.source);
        try testing.expect(std.mem.startsWith(u8, tiger.detail, "taxonomy import adapter; item 1, piece 4, bytes "));
        try testing.expect(std.mem.indexOf(u8, tiger.detail, "trust: unknown source; imported confidence capped at 0.90") != null);
        try testing.expect(std.mem.indexOf(u8, tiger.detail, "structure screen, table row: a row of 4 fields matching the header (1.00)") != null);
        var lion = try store.neighbors(view, 5, smos.REL_IS_A);
        defer lion.deinit(store.allocator);
        try testing.expectEqual(@as(usize, 1), lion.items.len);
        try testing.expectEqual(@as(ObjectId, 3), lion.items[0].target);

        var is_a = try reasoning.deduceIsA(&store, view, 4, 1, .{});
        defer is_a.deinit();
        try testing.expectApproxEqAbs(@as(f32, 0.7696), is_a.confidence.?.value, 1e-5);
        var diet = try reasoning.deduceProperty(&store, view, 4, "diet", null, .{});
        defer diet.deinit();
        try testing.expectEqualStrings("meat", diet.plan.value.?);
        try testing.expectApproxEqAbs(@as(f32, 0.72), diet.confidence.?.value, 1e-5);
    }

    // Importing the same table again matches every name and stages nothing new.
    const before = Snapshot.take(&store);
    var again = try importText(&store, taxonomy_tsv, import_settings);
    defer again.deinit();
    try testing.expectEqual(@as(usize, 0), again.created);
    try testing.expectEqual(@as(usize, 6), again.matched);
    try testing.expectEqual(@as(usize, 4), again.held);
    try testing.expectEqual(@as(usize, 0), again.links_staged);
    try testing.expectEqual(@as(usize, 5), again.links_existing);
    try testing.expectEqual(@as(usize, 0), again.properties_staged);
    try testing.expectEqual(@as(usize, 1), again.properties_existing);
    try testing.expectEqual(@as(usize, 0), again.registered_keys.len);
    try testing.expectEqual(RowStatus.matched_memory, again.rows[0].status);
    try testing.expectEqual(@as(?f32, 1.0), again.rows[0].match_score);
    try testing.expectEqual(RowStatus.matched_batch, again.rows[5].status);
    const after = Snapshot.take(&store);
    try testing.expectEqual(before.next_object, after.next_object);
    try testing.expectEqual(before.next_edge, after.next_edge);
    try testing.expectEqual(before.next_provenance, after.next_provenance);
}

test "the taxonomy adapter holds ambiguous names, cycles, and invalid values instead of guessing" {
    var store = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer store.deinit();
    for ([_][]const u8{ "Jaguar", "Jaguar", "Puma", "Puma" }) |name| _ = try seedObject(&store, name, .{});
    {
        const tx = try store.begin();
        try store.registerKey(tx, .{ .key = "legs", .value_type = .number, .cardinality = .single, .inherited = true });
        _ = try store.commit(tx);
    }
    const tsv = "name\tparent\tlegs\n" ++ "Puma\t\t\n" ++ "Ocelot\tJaguar\t\n" ++ "Cat\tFeline\tfour\n" ++ "Feline\tCat\t\n";
    var report = try importText(&store, tsv, import_settings);
    defer report.deinit();
    try testing.expectEqual(RowStatus.held, report.rows[0].status);
    try testing.expectEqualStrings("2 objects in memory match the name", report.rows[0].reason.?);
    try testing.expectEqual(RowStatus.held, report.rows[1].status);
    try testing.expectEqualStrings("the parent \"Jaguar\" matches 2 objects in memory", report.rows[1].reason.?);
    try testing.expectEqual(@as(?ObjectId, 5), report.rows[2].object);
    try testing.expectEqual(@as(?ObjectId, 6), report.rows[3].object);
    try testing.expectEqual(@as(usize, 1), report.links_staged);
    try testing.expectEqual(@as(usize, 0), report.properties_staged);
    try testing.expectEqual(@as(usize, 2), report.held_writes.len);
    try testing.expectEqual(@as(usize, 3), report.held_writes[0].row);
    try testing.expectEqual(WriteKind.link, report.held_writes[0].kind);
    try testing.expectEqualStrings("Cat", report.held_writes[0].target);
    try testing.expectEqualStrings("the link would form an is-a cycle", report.held_writes[0].reason);
    try testing.expectEqual(@as(usize, 2), report.held_writes[1].row);
    try testing.expectEqual(WriteKind.property, report.held_writes[1].kind);
    try testing.expectEqualStrings("the value \"four\" is not valid for the key \"legs\"", report.held_writes[1].reason);

    const tx = try store.begin();
    defer store.rollback(tx) catch {};
    var view = try store.openViewWithOptions(.{});
    defer store.closeView(&view) catch {};
    const question: QueuedPiece = .{
        .item = 1,
        .index = 0,
        .source = "test:question",
        .bytes = "Is a Cat an Animal?",
        .start = 0,
        .end = 19,
        .granularity = .sentence,
        .section = 0,
        .channel = .text_query,
        .confidence = 0.9,
        .priority = .interactive,
        .held_reason = null,
        .modality = .text,
        .table_format = null,
        .schema = &.{},
        .trust = .unknown,
        .screens = &.{},
    };
    try testing.expectError(error.WrongChannel, importTaxonomy(&store, tx, view, &.{question}, import_settings));
    try testing.expectError(error.InvalidImportSettings, importTaxonomy(&store, tx, view, &.{}, .{
        .default_confidence = 0.8,
        .confidence_cap = 1.2,
        .match_threshold = 0.9,
    }));
}

test "an unmatched import is held when an existing object shares a parent and an agreeing property" {
    var store = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer store.deinit();
    var base = try importText(&store, "name\tparent\tlegs\nAnimal\t\t\nCat\tAnimal\t4\nDog\tAnimal\t4\n", import_settings);
    defer base.deinit();
    try testing.expectEqual(@as(usize, 3), base.created);
    try testing.expectEqual(@as(usize, 0), base.held);
    const cat = base.rows[1].object.?;

    var held = try importText(&store, "name\tparent\tlegs\nHousecat\tAnimal\t4\n", import_settings);
    defer held.deinit();
    try testing.expectEqual(@as(usize, 0), held.created);
    try testing.expectEqual(@as(usize, 0), held.matched);
    try testing.expectEqual(@as(usize, 1), held.held);
    try testing.expectEqual(RowStatus.held, held.rows[0].status);
    try testing.expect(held.rows[0].object == null);
    try testing.expectEqualStrings("held: 2 existing objects share a parent and an agreeing property", held.rows[0].reason.?);

    var conflict = try importText(&store, "name\tparent\tlegs\nKitten\tAnimal\t3\n", import_settings);
    defer conflict.deinit();
    try testing.expectEqual(RowStatus.created, conflict.rows[0].status);
    try testing.expect(conflict.rows[0].object != null);
    try testing.expectEqual(@as(usize, 1), conflict.properties_staged);

    var unique = try importText(&store, "name\tparent\tcolor\nBird\tAnimal\tblue\n", import_settings);
    defer unique.deinit();
    try testing.expectEqual(RowStatus.created, unique.rows[0].status);

    var bare = try importText(&store, "name\tparent\nCub\tAnimal\n", import_settings);
    defer bare.deinit();
    try testing.expectEqual(RowStatus.created, bare.rows[0].status);
    try testing.expectEqual(@as(usize, 1), bare.links_staged);
    try testing.expectEqual(@as(usize, 0), bare.properties_staged);

    // A name match is still taken. Structural agreement does not replace it.
    var named = try importText(&store, "name\tparent\tlegs\nCat\tAnimal\t4\n", import_settings);
    defer named.deinit();
    try testing.expectEqual(RowStatus.matched_memory, named.rows[0].status);
    try testing.expectEqual(cat, named.rows[0].object.?);
    try testing.expectEqual(@as(usize, 0), named.created);
    try testing.expectEqual(@as(usize, 1), named.properties_existing);

    // A fictional sibling is not a candidate, so the one real sibling is the hold.
    var story = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer story.deinit();
    var animals = try importText(&story, "name\tparent\tlegs\nAnimal\t\t\nCat\tAnimal\t4\n", import_settings);
    defer animals.deinit();
    const animal = animals.rows[0].object.?;
    {
        const tx = try story.begin();
        const provenance = try story.registerProvenance(tx, "test:dragon", "fictional sibling");
        const dragon = try story.putObjectWithOptions(tx, 0, "Dragon", "", 0.9, .{
            .world_id = 2,
            .fictional = true,
            .provenance = provenance,
        });
        _ = try story.linkWithProvenance(tx, dragon, animal, smos.REL_IS_A, 1, 0.9, provenance);
        try story.setRegisteredProperty(tx, dragon, "legs", "4", 0.9, .{ .provenance = provenance });
        _ = try story.commit(tx);
    }
    var one = try importText(&story, "name\tparent\tlegs\nHousecat\tAnimal\t4\n", import_settings);
    defer one.deinit();
    try testing.expectEqual(RowStatus.held, one.rows[0].status);
    try testing.expectEqualStrings("held: 1 existing objects share a parent and an agreeing property", one.rows[0].reason.?);
    try testing.expect(one.rows[0].object == null);
}

test "answering a question translates it, resolves names, deduces with a trace, and only reads" {
    var store = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer store.deinit();
    var report = try importText(&store, taxonomy_tsv, import_settings);
    report.deinit();
    const before = Snapshot.take(&store);
    const rule_model = test_model.model();

    var is_a = try answerQuery(&store, rule_model, "Is a Tiger an Animal?", .{});
    defer is_a.deinit();
    try testing.expectEqual(AnswerStatus.answered, is_a.status);
    try testing.expectEqual(goals.ModeSource.fallback, is_a.mode.?.source);
    try testing.expectEqualStrings(RuleTextModel.model_name, is_a.model);
    try testing.expectEqualStrings("Tiger is-a animal", is_a.statement.?);
    try testing.expectApproxEqAbs(@as(f32, 0.7696), is_a.confidence.?.value, 1e-5);
    try testing.expectEqual(@as(usize, 2), is_a.lookups.len);
    try testing.expectEqual(@as(?ObjectId, 1), is_a.lookups[1].object);
    try testing.expectEqual(@as(?f32, 0.9), is_a.lookups[1].score);
    try testing.expect(is_a.trace.len > 0);
    {
        var view = try store.openViewWithOptions(.{});
        defer store.closeView(&view) catch {};
        var direct = try reasoning.deduceIsA(&store, view, 4, 1, .{});
        defer direct.deinit();
        try testing.expect(direct.confidence.?.eql(is_a.confidence.?));
        try testing.expectEqual(direct.trace.len, is_a.trace.len);
    }
    const expected_is_a = try std.fmt.allocPrint(testing.allocator, "Factual mode, by default. Yes: Tiger is-a animal, with confidence 0.770. The trace has {d} executed steps.", .{is_a.steps()});
    defer testing.allocator.free(expected_is_a);
    try testing.expectEqualStrings(expected_is_a, is_a.text);
    const input = try is_a.proposal(null, null);
    try testing.expectEqualStrings("Tiger is-a animal", input.statement);

    var diet = try answerQuery(&store, rule_model, "What is the diet of a Tiger?", .{});
    defer diet.deinit();
    try testing.expectEqual(AnswerStatus.answered, diet.status);
    try testing.expectEqualStrings("meat", diet.value.?);
    try testing.expectApproxEqAbs(@as(f32, 0.72), diet.confidence.?.value, 1e-5);
    const expected_diet = try std.fmt.allocPrint(testing.allocator, "Factual mode, by default. The diet of Tiger is meat, with confidence 0.720. The trace has {d} executed steps.", .{diet.steps()});
    defer testing.allocator.free(expected_diet);
    try testing.expectEqualStrings(expected_diet, diet.text);

    // Replacing the text model changes the wording, not the answer.
    const command: CommandTextModel = .{ .confidence = 1 };
    var swapped = try answerQuery(&store, command.textModel(), "isa Tiger Animal", .{});
    defer swapped.deinit();
    try testing.expectEqual(is_a.status, swapped.status);
    try testing.expectEqualStrings(is_a.statement.?, swapped.statement.?);
    try testing.expect(swapped.confidence.?.eql(is_a.confidence.?));
    try testing.expectEqual(is_a.trace.len, swapped.trace.len);
    try testing.expectEqualStrings("test-command-model", swapped.model);
    try testing.expectEqualStrings("Factual mode, by default. [answered] Tiger is-a animal", swapped.text);

    try testing.expectEqual(before, Snapshot.take(&store));
}

test "an answer reports stored conclusions with their labels, never rests on a stale one, and counts uses" {
    var store = try KernelStore.init(testing.allocator);
    defer store.deinit();
    var report = try importText(&store, taxonomy_tsv, import_settings);
    report.deinit();
    const rule_model = test_model.model();
    const question = "What is the diet of a Tiger?";

    var first = try answerQuery(&store, rule_model, question, .{});
    defer first.deinit();
    try testing.expect(first.stored_listed);
    try testing.expectEqual(@as(usize, 0), first.stored.len);
    const tiger = first.lookups[0].object.?;
    var tx = try store.begin();
    const stored = try store.putConclusion(tx, try first.proposal(null, null));
    _ = try store.commit(tx);

    var current = try answerQuery(&store, rule_model, question, .{});
    defer current.deinit();
    try testing.expectEqual(AnswerStatus.answered, current.status);
    try testing.expectEqual(@as(usize, 1), current.stored.len);
    try testing.expectEqual(stored, current.stored[0].id);
    try testing.expectEqual(smos.Freshness.current, current.stored[0].freshness);
    try testing.expectEqualStrings("Tiger diet = meat", current.stored[0].statement);
    const current_text = try std.fmt.allocPrint(testing.allocator, "Factual mode, by default. The diet of Tiger is meat, with confidence 0.720. The trace has {d} executed steps. Stored conclusions on this question: conclusion {d} (proposed, current); a stale conclusion is not used.", .{ current.steps(), stored });
    defer testing.allocator.free(current_text);
    try testing.expectEqualStrings(current_text, current.text);
    try testing.expectEqual(@as(u64, 1), store.conclusion_usage.get(stored).?.uses);

    tx = try store.begin();
    const source = try store.registerProvenance(tx, "test:edit", "the test rewrites Tiger");
    _ = try store.putObjectWithOptions(tx, tiger, "Tiger", "a large cat", 0.9, .{ .provenance = source });
    _ = try store.commit(tx);
    const before = Snapshot.take(&store);
    var stale = try answerQuery(&store, rule_model, question, .{});
    defer stale.deinit();
    try testing.expectEqual(AnswerStatus.answered, stale.status);
    try testing.expectEqualStrings("meat", stale.value.?);
    try testing.expectEqual(smos.Freshness.stale, stale.stored[0].freshness);
    try testing.expect(std.mem.endsWith(u8, stale.text, "Stored conclusions on this question: conclusion 1 (proposed, stale); a stale conclusion is not used."));
    try testing.expectEqual(@as(u64, 2), store.conclusion_usage.get(stored).?.uses);
    try testing.expectEqual(before, Snapshot.take(&store));
    {
        var view = try store.openView();
        defer store.closeView(&view) catch {};
        var queue = try store.staleQueue(view);
        defer queue.deinit(testing.allocator);
        try testing.expectEqual(@as(usize, 1), queue.items.len);
        try testing.expectEqual(@as(u64, 2), queue.items[0].uses);
    }

    // At the smallest budget that answers, nothing is left to list the stored conclusions.
    var budget: u32 = 1;
    while (true) : (budget += 1) {
        var tight = try answerQuery(&store, rule_model, question, .{ .view = .{ .operation_budget = budget } });
        defer tight.deinit();
        if (tight.status != .answered) continue;
        try testing.expect(!tight.stored_listed);
        try testing.expectEqual(@as(usize, 0), tight.stored.len);
        try testing.expectEqual(@as(u64, 2), store.conclusion_usage.get(stored).?.uses);
        break;
    }
    var enough = try answerQuery(&store, rule_model, question, .{ .view = .{ .operation_budget = budget + 1 } });
    defer enough.deinit();
    try testing.expect(enough.stored_listed);
    try testing.expectEqual(@as(u64, 3), store.conclusion_usage.get(stored).?.uses);

    // A comparison lists stored conclusions for its own plan. The diet conclusion
    // does not answer it, and looking does not count another use.
    var comparison = try answerQuery(&store, rule_model, "compare Tiger and Lion", .{});
    defer comparison.deinit();
    try testing.expect(comparison.stored_listed);
    try testing.expectEqual(@as(usize, 0), comparison.stored.len);
    try testing.expectEqual(@as(u64, 3), store.conclusion_usage.get(stored).?.uses);
}

test "an answer that cannot be determined says why and concludes nothing" {
    var store = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer store.deinit();
    var report = try importText(&store, taxonomy_tsv, import_settings);
    report.deinit();
    _ = try seedObject(&store, "Jaguar", .{});
    _ = try seedObject(&store, "Jaguar", .{});
    _ = try seedObject(&store, "Dragon", .{ .world_id = 2, .fictional = true });
    _ = try seedObject(&store, "Griffin", .{ .world_id = 2 });
    const before = Snapshot.take(&store);
    const rule_model = test_model.model();

    const Case = struct { question: []const u8, reason: []const u8 };
    const cases = [_]Case{
        .{ .question = "Is a Unicorn an Animal?", .reason = "no real-world object in memory is named \"Unicorn\"" },
        .{ .question = "Tell me about tigers.", .reason = "the text model could not translate the question into a structured query" },
        .{ .question = "Is an Animal a Tiger?", .reason = "no is-a path from the subject reaches the target" },
        .{ .question = "Is a Tiger a Tiger?", .reason = "the question asks whether an object is itself" },
        .{ .question = "Is a Jaguar an Animal?", .reason = "the name \"Jaguar\" matches 2 objects equally well, and Phase 1 resolves entities by name only" },
        .{ .question = "Is a Dragon an Animal?", .reason = "no real-world object in memory is named \"Dragon\"" },
        .{ .question = "Is a Griffin an Animal?", .reason = "no real-world object in memory is named \"Griffin\"" },
        .{ .question = "What is the color of a Tiger?", .reason = "no record of the key in the subject's lineage" },
    };
    for (cases) |entry| {
        var answer = try answerQuery(&store, rule_model, entry.question, .{});
        defer answer.deinit();
        try testing.expectEqual(AnswerStatus.could_not_determine, answer.status);
        try testing.expectEqualStrings(entry.reason, answer.reason.?);
        try testing.expect(answer.confidence == null);
        try testing.expectError(error.NothingDerived, answer.proposal(null, null));
        const expected = try std.fmt.allocPrint(testing.allocator, "Factual mode, by default. I could not determine this: {s}.", .{entry.reason});
        defer testing.allocator.free(expected);
        try testing.expectEqualStrings(expected, answer.text);
    }

    var starved = try answerQuery(&store, rule_model, "Is a Tiger an Animal?", .{ .view = .{ .operation_budget = 1 } });
    defer starved.deinit();
    try testing.expectEqualStrings("the view's budget was exhausted during name lookup", starved.reason.?);
    try testing.expectEqual(@as(usize, 1), starved.lookups.len);
    var stopped = try answerQuery(&store, rule_model, "Is a Tiger an Animal?", .{ .view = .{ .operation_budget = 2 } });
    defer stopped.deinit();
    try testing.expectEqual(AnswerStatus.could_not_determine, stopped.status);
    try testing.expectEqualStrings("the view's operation budget was exhausted", stopped.reason.?);
    try testing.expectEqual(reasoning.Outcome.incomplete, stopped.deduction.?.outcome);

    try testing.expectEqual(before, Snapshot.take(&store));
}

test "a contested answer reports each value with its confidence and chooses none" {
    var store = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer store.deinit();
    const tsv = "name\tparent\tconfidence\tdiet\n" ++
        "Animal\t\t0.9\t\n" ++
        "Tiger\tAnimal\t0.9\tmeat\n" ++
        "Lion\tAnimal\t0.8\tfish\n" ++
        "Liger\tTiger;Lion\t0.9\t\n";
    var report = try importText(&store, tsv, import_settings);
    report.deinit();
    var answer = try answerQuery(&store, test_model.model(), "What is the diet of a Liger?", .{});
    defer answer.deinit();
    try testing.expectEqual(AnswerStatus.contested, answer.status);
    try testing.expect(answer.value == null);
    try testing.expectEqual(@as(usize, 2), answer.alternatives.len);
    try testing.expectEqualStrings("meat", answer.alternatives[0].value);
    try testing.expectApproxEqAbs(@as(f32, 0.81), answer.alternatives[0].confidence, 1e-5);
    try testing.expectEqualStrings("fish", answer.alternatives[1].value);
    try testing.expectApproxEqAbs(@as(f32, 0.72), answer.alternatives[1].confidence, 1e-5);
    try testing.expectError(error.NothingDerived, answer.proposal(null, null));
    const expected = try std.fmt.allocPrint(
        testing.allocator,
        "Factual mode, by default. Contested: the diet of Liger has conflicting values meat (0.810), fish (0.720); none is chosen. The trace has {d} executed steps.",
        .{answer.steps()},
    );
    defer testing.allocator.free(expected);
    try testing.expectEqualStrings(expected, answer.text);
    try testing.expect(answer.statement == null);

    // The contested outcome does not depend on the text model.
    const command: CommandTextModel = .{ .confidence = 1 };
    var swapped = try answerQuery(&store, command.textModel(), "prop Liger diet", .{});
    defer swapped.deinit();
    try testing.expectEqual(AnswerStatus.contested, swapped.status);
    try testing.expect(swapped.statement == null and swapped.value == null);
    try testing.expectEqual(@as(usize, 2), swapped.alternatives.len);
    try testing.expectEqualStrings("meat", swapped.alternatives[0].value);
    try testing.expectEqualStrings("fish", swapped.alternatives[1].value);
}

test "a comparison question compares inherited values with a trace and only reads" {
    var store = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer store.deinit();
    const tsv = "name\tparent\tconfidence\tlegs\tdiet\tsound\thabitat\tstripes\tmane\n" ++
        "Animal\t\t\t4\t\t\t\t\t\n" ++
        "Cat\tAnimal\t\t\tmeat\tmeow\t\t\t\n" ++
        "Bigcat\tAnimal\t\t\t\troar\t\t\t\n" ++
        "Tiger\tCat\t\t\t\t\tjungle\tyes\t\n" ++
        "Lion\tCat;Bigcat\t\t\t\t\tsavanna\t\tyes\n";
    var report = try importText(&store, tsv, import_settings);
    report.deinit();
    const before = Snapshot.take(&store);
    const rule_model = test_model.model();

    var answer = try answerQuery(&store, rule_model, "How does a Tiger compare with a Lion?", .{});
    defer answer.deinit();
    try testing.expectEqual(AnswerStatus.answered, answer.status);
    try testing.expectEqualStrings("Tiger", answer.subject_name.?);
    try testing.expectEqualStrings("Lion", answer.target_name.?);
    const comparison = &answer.comparison.?;
    try testing.expectEqual(reasoning.ComparisonOutcome.compared, comparison.outcome);
    const categories = [_]smos.ComparisonCategory{ .shared, .different, .shared, .right_only, .contested, .left_only };
    const keys = [_][]const u8{ "diet", "habitat", "legs", "mane", "sound", "stripes" };
    try testing.expectEqual(keys.len, comparison.entries.len);
    for (comparison.entries, keys, categories) |entry, key, category| {
        try testing.expectEqualStrings(key, entry.key);
        try testing.expectEqual(category, entry.category);
    }
    try testing.expectEqual(@as(usize, 2), answer.lookups.len);
    try testing.expectEqual(answer.trace.len, comparison.trace.len);
    try testing.expectEqual(reasoning.Primitive.compare_objects, answer.trace[answer.trace.len - 1].primitive);
    const expected = try std.fmt.allocPrint(
        testing.allocator,
        "Factual mode, by default. Tiger compared with Lion: shared: diet, legs; different: habitat; contested: sound; only Tiger: stripes; only Lion: mane. The trace has {d} executed steps.",
        .{answer.steps()},
    );
    defer testing.allocator.free(expected);
    try testing.expectEqualStrings(expected, answer.text);
    // The displayed answer stays a sentence. The plan statement is the category text.
    try testing.expect(answer.statement == null and answer.confidence == null);
    const proposed = try answer.proposal(null, null);
    try testing.expectEqual(smos.conclusions.PlanKind.comparison, proposed.plan.kind);
    try testing.expectEqual(comparison.left, proposed.plan.subject);
    try testing.expectEqual(comparison.right, proposed.plan.target.?);
    try testing.expect(proposed.plan.key == null and proposed.plan.value == null);
    try testing.expect(std.mem.indexOf(u8, proposed.statement, "contested:sound") != null);
    try testing.expectEqual(smos.conclusions.ConfidenceForm.contested, proposed.confidence.form);
    try testing.expectEqual(@as(f32, 0), proposed.confidence.value);
    try testing.expect(proposed.confidence.alternatives.len > 0);
    try testing.expect(proposed.dependencies.len > 0);

    // The other phrasing translates to the same query; an empty category reads "none".
    var phrased = try answerQuery(&store, rule_model, "compare a Tiger to a Cat", .{});
    defer phrased.deinit();
    try testing.expectEqual(AnswerStatus.answered, phrased.status);
    try testing.expectEqualStrings("Cat", phrased.target_name.?);
    const expected_phrased = try std.fmt.allocPrint(
        testing.allocator,
        "Factual mode, by default. Tiger compared with Cat: shared: diet, legs, sound; different: none; contested: none; only Tiger: habitat, stripes; only Cat: none. The trace has {d} executed steps.",
        .{phrased.steps()},
    );
    defer testing.allocator.free(expected_phrased);
    try testing.expectEqualStrings(expected_phrased, phrased.text);
    const phrased_proposal = try phrased.proposal(null, null);
    try testing.expectEqual(smos.conclusions.PlanKind.comparison, phrased_proposal.plan.kind);
    try testing.expectEqual(smos.conclusions.ConfidenceForm.exact, phrased_proposal.confidence.form);
    try testing.expectEqual(@as(f32, 1), phrased_proposal.confidence.value);
    try testing.expectEqual(@as(usize, 0), phrased_proposal.confidence.alternatives.len);

    const Case = struct { question: []const u8, reason: []const u8 };
    const cases = [_]Case{
        .{ .question = "compare Tiger and Tiger", .reason = "the question compares an object with itself" },
        .{ .question = "compare a Tiger with a Unicorn", .reason = "no real-world object in memory is named \"Unicorn\"" },
        .{ .question = "how does Tiger compare", .reason = "the text model could not translate the question into a structured query" },
    };
    for (cases) |entry| {
        var refused = try answerQuery(&store, rule_model, entry.question, .{});
        defer refused.deinit();
        try testing.expectEqual(AnswerStatus.could_not_determine, refused.status);
        try testing.expectEqualStrings(entry.reason, refused.reason.?);
        try testing.expect(refused.comparison == null);
        try testing.expectError(error.NothingDerived, refused.proposal(null, null));
    }

    // Two lookups, then 14 operations: 2 object reads, 5 lineage reads, and 7 ancestor
    // expansions inside COMPARE_OBJECTS. One fewer stops before anything is compared.
    var full = try answerQuery(&store, rule_model, "compare Tiger and Lion", .{ .view = .{ .operation_budget = 16 } });
    defer full.deinit();
    try testing.expectEqual(AnswerStatus.answered, full.status);
    var stopped = try answerQuery(&store, rule_model, "compare Tiger and Lion", .{ .view = .{ .operation_budget = 15 } });
    defer stopped.deinit();
    try testing.expectEqual(AnswerStatus.could_not_determine, stopped.status);
    try testing.expectEqualStrings("the view's operation budget was exhausted", stopped.reason.?);
    try testing.expectError(error.NothingDerived, stopped.proposal(null, null));
    try testing.expectEqual(reasoning.ComparisonOutcome.incomplete, stopped.comparison.?.outcome);
    try testing.expectEqual(@as(usize, 0), stopped.comparison.?.entries.len);
    try testing.expectEqual(@as(usize, 7), stopped.trace.len);
    try testing.expectEqualStrings("Factual mode, by default. I could not determine this: the view's operation budget was exhausted.", stopped.text);

    try testing.expectEqual(before, Snapshot.take(&store));
}

test "a repeated write in a batch gets the outcome of its first occurrence" {
    var store = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer store.deinit();
    {
        const tx = try store.begin();
        try store.registerKey(tx, .{ .key = "legs", .value_type = .number, .cardinality = .single, .inherited = true });
        _ = try store.commit(tx);
    }
    const tsv = "name\tparent\tlegs\n" ++
        "Animal\t\t\n" ++
        "A\tB\t\n" ++
        "B\tA\t\n" ++
        "b\tA\t\n" ++
        "Cat\t\tfour\n" ++
        "cat\t\tfour\n" ++
        "Dog\tAnimal\t4\n" ++
        "dog\tAnimal\t4\n";
    var report = try importText(&store, tsv, import_settings);
    defer report.deinit();
    try testing.expectEqual(@as(usize, 5), report.created);
    try testing.expectEqual(@as(usize, 3), report.matched);
    try testing.expectEqual(@as(usize, 0), report.held);
    // Five link requests and four property requests, each counted exactly once.
    try testing.expectEqual(@as(usize, 2), report.links_staged);
    try testing.expectEqual(@as(usize, 1), report.links_existing);
    try testing.expectEqual(@as(usize, 1), report.properties_staged);
    try testing.expectEqual(@as(usize, 1), report.properties_existing);
    try testing.expectEqual(@as(usize, 4), report.held_writes.len);
    const rows = [_]usize{ 2, 3, 4, 5 };
    const kinds = [_]WriteKind{ .link, .link, .property, .property };
    const reasons = [_][]const u8{
        "the link would form an is-a cycle",
        "the link would form an is-a cycle",
        "the value \"four\" is not valid for the key \"legs\"",
        "the value \"four\" is not valid for the key \"legs\"",
    };
    for (report.held_writes, rows, kinds, reasons) |held_write, row, kind, reason| {
        try testing.expectEqual(row, held_write.row);
        try testing.expectEqual(kind, held_write.kind);
        try testing.expectEqualStrings(reason, held_write.reason);
    }
    // One provenance record per created object; the refused repeats did not reach the
    // Kernel, so they registered none.
    try testing.expectEqual(@as(u64, 6), store.next_provenance);
}

test "the taxonomy adapter holds conflicting values and registers provenance only for accepted writes" {
    var store = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer store.deinit();
    var ids: [5]ObjectId = undefined;
    {
        const tx = try store.begin();
        const seed = try store.registerProvenance(tx, "test:seed", "seeded by the test");
        try store.registerKey(tx, .{ .key = "diet", .value_type = .text, .cardinality = .single, .inherited = true });
        try store.registerKey(tx, .{ .key = "habitat", .value_type = .text, .cardinality = .multi, .inherited = true });
        for (&ids, [_][]const u8{ "Cat", "Feline", "Dog", "Lion", "Panthera leo" }) |*id, name|
            id.* = try store.putObjectWithProvenance(tx, 0, name, "", 0.9, seed);
        _ = try store.linkWithProvenance(tx, ids[1], ids[0], smos.REL_IS_A, 1, 0.9, seed);
        try store.setRegisteredProperty(tx, ids[0], "diet", "meat", 0.9, .{ .provenance = seed });
        try store.setRegisteredProperty(tx, ids[0], "habitat", "forest", 0.9, .{ .provenance = seed });
        try store.setRegisteredProperty(tx, ids[0], "habitat", "grassland", 0.9, .{ .provenance = seed });
        try store.setRegisteredProperty(tx, ids[3], "diet", "meat", 0.9, .{ .provenance = seed });
        try store.setRegisteredProperty(tx, ids[4], "diet", "fish", 0.9, .{ .provenance = seed });
        _ = try store.commit(tx);
        const merge = try store.begin();
        _ = try store.mergeObjectWithProvenance(merge, ids[4], ids[3], seed);
        _ = try store.commit(merge);
    }
    const before = Snapshot.take(&store);
    const tsv = "name\tparent\tdiet\thabitat\n" ++
        "Cat\tFeline\t\t\n" ++
        "cat\t\tfish\tforest\n" ++
        "CAT\t\tmeat\tdesert\n" ++
        "Dog\t\tbones\t\n" ++
        "dog\t\tkibble\t\n" ++
        "Lion\t\tmeat\t\n";
    var report = try importText(&store, tsv, import_settings);
    defer report.deinit();
    const statuses = [_]RowStatus{ .matched_memory, .matched_batch, .matched_batch, .matched_memory, .matched_batch, .matched_memory };
    for (report.rows, statuses) |row, status| try testing.expectEqual(status, row.status);
    try testing.expectEqual(@as(usize, 0), report.links_staged);
    // The older value of a multi-valued key and the value already held both count as
    // existing; another multi-valued value and a value for an empty key are staged.
    try testing.expectEqual(@as(usize, 2), report.properties_existing);
    try testing.expectEqual(@as(usize, 2), report.properties_staged);
    try testing.expectEqual(@as(usize, 4), report.held_writes.len);
    const rows = [_]usize{ 0, 1, 4, 5 };
    const kinds = [_]WriteKind{ .link, .property, .property, .property };
    const reasons = [_][]const u8{
        "the link would form an is-a cycle",
        "the value \"fish\" conflicts with \"meat\" in memory",
        "the value \"kibble\" conflicts with \"bones\" from an earlier row of the batch",
        "the object's values for the key \"diet\" are contested in memory",
    };
    for (report.held_writes, rows, kinds, reasons) |held_write, row, kind, reason| {
        try testing.expectEqual(row, held_write.row);
        try testing.expectEqual(kind, held_write.kind);
        try testing.expectEqualStrings(reason, held_write.reason);
    }
    // Only the two rows with an accepted write registered provenance; the row whose
    // only write was the refused link withdrew its record.
    for (report.rows, [_]bool{ false, false, true, true, false, false }) |row, registered|
        try testing.expectEqual(registered, row.provenance != null);
    try testing.expectEqual(before.next_provenance + 2, store.next_provenance);

    var view = try store.openViewWithOptions(.{});
    defer store.closeView(&view) catch {};
    try testing.expectEqualStrings("meat", (try store.getProperty(view, ids[0], "diet")).?.value);
    try testing.expectEqualStrings("bones", (try store.getProperty(view, ids[2], "diet")).?.value);
    var habitats = (try store.resolveInheritance(view, ids[0], "habitat", .multi)).?;
    defer habitats.deinit(store.allocator);
    try testing.expectEqual(@as(usize, 3), habitats.values.items.len);
    var lion = (try store.resolveInheritance(view, ids[3], "diet", .single)).?;
    defer lion.deinit(store.allocator);
    try testing.expectEqual(smos.InheritanceStatus.contested, lion.status);
    var audit = try store.auditProvenance(view);
    defer audit.deinit(store.allocator);
    try testing.expect(audit.complete());
}

test "the taxonomy adapter compares numbers in the form the Kernel stores them" {
    var store = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer store.deinit();
    const cat = blk: {
        const tx = try store.begin();
        const seed = try store.registerProvenance(tx, "test:seed", "seeded by the test");
        try store.registerKey(tx, .{ .key = "legs", .value_type = .number, .cardinality = .single, .inherited = true });
        try store.registerKey(tx, .{ .key = "weights", .value_type = .quantity, .cardinality = .multi, .inherited = true, .dimension = "mass", .unit = "kg" });
        const id = try store.putObjectWithProvenance(tx, 0, "Cat", "", 0.9, seed);
        try store.setRegisteredProperty(tx, id, "legs", "4", 0.9, .{ .provenance = seed });
        try store.setRegisteredProperty(tx, id, "weights", "4", 0.9, .{ .provenance = seed });
        _ = try store.commit(tx);
        break :blk id;
    };
    // "4.0", "4e0" and "4.00" are the stored "4"; only a different number conflicts.
    const tsv = "name\tparent\tlegs\tweights\n" ++
        "Cat\t\t4.0\t4e0\n" ++
        "Dog\t\t4\t\n" ++
        "dog\t\t4.00\t\n" ++
        "DOG\t\t5\t\n";
    var report = try importText(&store, tsv, import_settings);
    defer report.deinit();
    try testing.expectEqual(@as(usize, 3), report.properties_existing);
    try testing.expectEqual(@as(usize, 1), report.properties_staged);
    try testing.expectEqual(@as(usize, 1), report.held_writes.len);
    try testing.expectEqual(@as(usize, 3), report.held_writes[0].row);
    try testing.expectEqualStrings("the value \"5\" conflicts with \"4\" from an earlier row of the batch", report.held_writes[0].reason);

    var view = try store.openViewWithOptions(.{});
    defer store.closeView(&view) catch {};
    var weights = (try store.resolveInheritance(view, cat, "weights", .multi)).?;
    defer weights.deinit(store.allocator);
    try testing.expectEqual(@as(usize, 1), weights.values.items.len);
    const dog = report.rows[1].object.?;
    try testing.expectEqualStrings("4", (try store.getProperty(view, dog, "legs")).?.value);
}

test "answering uses the factual mode and leaves the other modes to Phase 2" {
    var store = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer store.deinit();
    var report = try importText(&store, taxonomy_tsv, import_settings);
    report.deinit();
    const rule_model = test_model.model();
    const question = "Is a Tiger an Animal?";

    var fiction = try answerQuery(&store, rule_model, question, .{ .mode = .{ .explicit = .fiction } });
    defer fiction.deinit();
    try testing.expectEqual(AnswerStatus.could_not_determine, fiction.status);
    try testing.expectEqualStrings("Phase 1 answers only in the factual mode; the fiction mode belongs to Phase 2", fiction.reason.?);
    try testing.expectEqual(goals.ModeSource.explicit, fiction.mode.?.source);
    try testing.expect(fiction.translation == null);
    try testing.expectEqual(@as(usize, 0), fiction.lookups.len);
    try testing.expectEqualStrings("Fiction mode, as requested. I could not determine this: Phase 1 answers only in the factual mode; the fiction mode belongs to Phase 2.", fiction.text);

    var ask = try answerQuery(&store, rule_model, question, .{ .mode = .{ .can_ask = true } });
    defer ask.deinit();
    try testing.expectEqual(AnswerStatus.clarification_needed, ask.status);
    try testing.expectEqualStrings(goals.mode_clarification, ask.text);

    var outside = try answerQuery(&store, rule_model, question, .{ .mode = .{ .parent_mode = .fiction, .real_world_question = true } });
    defer outside.deinit();
    try testing.expectEqual(AnswerStatus.answered, outside.status);
    try testing.expectEqual(goals.ModeSource.outside_context, outside.mode.?.source);
    try testing.expect(std.mem.startsWith(u8, outside.text, "Factual mode, outside the current context. Yes: Tiger is-a animal"));

    var inherited = try answerQuery(&store, rule_model, question, .{ .mode = .{ .parent_mode = .brainstorm } });
    defer inherited.deinit();
    try testing.expectEqual(goals.ModeSource.inherited, inherited.mode.?.source);
    try testing.expectEqualStrings("Phase 1 answers only in the factual mode; the brainstorm mode belongs to Phase 2", inherited.reason.?);
    try testing.expect(std.mem.startsWith(u8, inherited.text, "Brainstorm mode, continued from the enclosing context. "));

    // A high-stakes request inside a game asks, or answers factually when it cannot ask.
    var unsure = try answerQuery(&store, rule_model, question, .{ .mode = .{ .parent_mode = .fiction, .high_stakes = true, .can_ask = true } });
    defer unsure.deinit();
    try testing.expectEqual(AnswerStatus.clarification_needed, unsure.status);
    try testing.expectEqualStrings(goals.high_stakes_clarification, unsure.text);
    var strict = try answerQuery(&store, rule_model, question, .{ .mode = .{ .parent_mode = .fiction, .high_stakes = true } });
    defer strict.deinit();
    try testing.expectEqual(AnswerStatus.answered, strict.status);
    try testing.expect(std.mem.startsWith(u8, strict.text, "Factual mode, by default. Yes: Tiger is-a animal"));

    const overconfident: RuleTextModel = .{ .match_confidence = 1.5 };
    try testing.expectError(error.InvalidTranslation, answerQuery(&store, overconfident.model(), question, .{}));
}

test "an explicit non-factual mode can be answered as a labeled proposal" {
    var store = try KernelStore.initWithOptions(testing.allocator, .{ .provenance_policy = .required });
    defer store.deinit();
    var report = try importText(&store, taxonomy_tsv, import_settings);
    report.deinit();
    const rule_model = test_model.model();
    const question = "Is a Tiger an Animal?";

    var withheld = try answerQuery(&store, rule_model, question, .{ .mode = .{ .explicit = .fiction } });
    defer withheld.deinit();
    try testing.expect(!withheld.proposal_only);
    try testing.expectEqual(AnswerStatus.could_not_determine, withheld.status);
    try testing.expect(!withheld.stored_listed);
    try testing.expectError(error.NothingDerived, withheld.proposal(null, null));

    var fiction = try answerQuery(&store, rule_model, question, .{
        .mode = .{ .explicit = .fiction },
        .allow_nonfactual = true,
    });
    defer fiction.deinit();
    try testing.expect(fiction.proposal_only);
    try testing.expectEqual(AnswerStatus.answered, fiction.status);
    try testing.expect(std.mem.indexOf(u8, fiction.text, "Fiction mode") != null);
    try testing.expect(std.mem.indexOf(u8, fiction.text, "This is a labeled proposal and is not stored as knowledge.") != null);
    try testing.expect(std.mem.indexOf(u8, fiction.text, "belongs to Phase 2") == null);
    try testing.expect(!fiction.stored_listed);
    try testing.expectError(error.ProposalNotKnowledge, fiction.proposal(null, null));

    var brainstorm = try answerQuery(&store, rule_model, question, .{
        .mode = .{ .explicit = .brainstorm },
        .allow_nonfactual = true,
    });
    defer brainstorm.deinit();
    try testing.expect(brainstorm.proposal_only);
    try testing.expectEqual(AnswerStatus.answered, brainstorm.status);
    try testing.expect(std.mem.indexOf(u8, brainstorm.text, "Brainstorm mode") != null);
    try testing.expect(!brainstorm.stored_listed);
    try testing.expectError(error.ProposalNotKnowledge, brainstorm.proposal(null, null));

    var factual = try answerQuery(&store, rule_model, question, .{ .allow_nonfactual = true });
    defer factual.deinit();
    try testing.expect(!factual.proposal_only);
    try testing.expectEqual(AnswerStatus.answered, factual.status);
    try testing.expect(factual.stored_listed);
    _ = try factual.proposal(null, null);
}

fn pieceTextEquals(routing: *const Routing, text: []const u8) ?Piece {
    for (routing.pieces) |piece| {
        if (std.mem.eql(u8, routing.pieceText(piece), text)) return piece;
    }
    return null;
}

test "Screen 3 assigns one real-world name and holds a tie or a low score" {
    var store = try KernelStore.init(testing.allocator);
    defer store.deinit();
    const cat = try seedObject(&store, "cat", .{});
    const cat_question = try seedObject(&store, "cat?", .{});
    const bank_a = try seedObject(&store, "bank?", .{});
    const bank_b = try seedObject(&store, "bank?", .{});
    _ = try seedObject(&store, "ghost", .{ .world_id = 2, .fictional = true });
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const objects_before = store.next_object;
    const edges_before = store.next_edge;
    const observations_before = store.next_observation;
    const epoch_before = store.epoch;

    const item = "cat\n\ncat?\n\nbank?\n\nghost\n\nIs a Tiger an Animal?\n";
    var routing = try routeInput(testing.allocator, .{ .bytes = item, .source = "test:senses", .media_type = "text/plain" }, route_settings);
    defer routing.deinit();
    try resolveSenses(&store, view, &routing, route_settings.hold_below);

    const named = pieceTextEquals(&routing, "cat").?;
    try testing.expectEqual(cat, named.sense.?);
    try testing.expectEqualSlices(ObjectId, &.{cat}, named.senses);
    try testing.expectEqualStrings(sense_assigned, named.sense_decision.?.decision);
    try testing.expectEqual(smos.exact_name_score, named.sense_decision.?.confidence);
    try testing.expectEqual(Channel.holding, named.channel);
    try testing.expectEqualStrings(statement_reason, named.held_reason.?);

    const asked = pieceTextEquals(&routing, "cat?").?;
    try testing.expectEqual(cat_question, asked.sense.?);
    try testing.expectEqual(Channel.text_query, asked.channel);
    try testing.expect(asked.held_reason == null);

    const tied = pieceTextEquals(&routing, "bank?").?;
    try testing.expect(tied.sense == null);
    try testing.expectEqualSlices(ObjectId, &.{ bank_a, bank_b }, tied.senses);
    try testing.expectEqual(Channel.holding, tied.channel);
    try testing.expectEqualStrings(sense_hold_ambiguous, tied.held_reason.?);
    try testing.expectEqualStrings(sense_held, tied.sense_decision.?.decision);
    try testing.expectEqual(Screen.sense, tied.sense_decision.?.screen);

    const story = pieceTextEquals(&routing, "ghost").?;
    try testing.expect(story.sense == null);
    try testing.expectEqual(@as(usize, 0), story.senses.len);
    try testing.expect(story.sense_decision == null);
    try testing.expectEqualStrings(statement_reason, story.held_reason.?);

    const sentence = pieceTextEquals(&routing, "Is a Tiger an Animal?").?;
    try testing.expect(sentence.sense == null);
    try testing.expect(sentence.sense_decision == null);
    try testing.expectEqual(Channel.text_query, sentence.channel);

    var queue = IngestionQueue.init(testing.allocator);
    defer queue.deinit();
    _ = try queue.stage(&routing);
    var saw_tie = false;
    for (queue.held()) |held| {
        if (!std.mem.eql(u8, held.bytes, "bank?")) continue;
        saw_tie = true;
        try testing.expect(held.sense == null);
        try testing.expectEqualSlices(ObjectId, &.{ bank_a, bank_b }, held.senses);
        try testing.expectEqual(Screen.sense, held.screens[held.screens.len - 1].screen);
        try testing.expectEqual(smos.exact_name_score, held.screens[held.screens.len - 1].confidence);
    }
    try testing.expect(saw_tie);

    var low = try routeInput(testing.allocator, .{ .bytes = "Cat", .source = "test:senses", .media_type = "text/plain" }, route_settings);
    defer low.deinit();
    try resolveSenses(&store, view, &low, 0.95);
    const folded = pieceTextEquals(&low, "Cat").?;
    try testing.expect(folded.sense == null);
    try testing.expectEqualSlices(ObjectId, &.{cat}, folded.senses);
    try testing.expectEqual(smos.normalized_name_score, folded.sense_decision.?.confidence);
    try testing.expectEqualStrings(sense_held, folded.sense_decision.?.decision);
    try testing.expectEqualStrings(statement_reason, folded.held_reason.?);

    var equal = try routeInput(testing.allocator, .{ .bytes = "Cat", .source = "test:senses", .media_type = "text/plain" }, route_settings);
    defer equal.deinit();
    try resolveSenses(&store, view, &equal, smos.normalized_name_score);
    try testing.expectEqual(cat, pieceTextEquals(&equal, "Cat").?.sense.?);

    var bad = try routeInput(testing.allocator, .{ .bytes = "cat", .source = "test:senses", .media_type = "text/plain" }, route_settings);
    defer bad.deinit();
    try testing.expectError(error.InvalidRouteSettings, resolveSenses(&store, view, &bad, std.math.nan(f32)));
    try testing.expect(pieceTextEquals(&bad, "cat").?.sense_decision == null);

    try testing.expectEqual(objects_before, store.next_object);
    try testing.expectEqual(edges_before, store.next_edge);
    try testing.expectEqual(observations_before, store.next_observation);
    try testing.expectEqual(@as(usize, 0), store.observations.count());
    try testing.expectEqual(epoch_before, store.epoch);
}

test "Screen 3 selects one tied sense by definition or function" {
    var store = try KernelStore.init(testing.allocator);
    defer store.deinit();
    const river = try seedObject(&store, "river", .{});
    const land = try seedObject(&store, "bank", .{});
    const money_bank = try seedObject(&store, "bank", .{});
    const money = try seedObject(&store, "money", .{});
    const felid = try seedObject(&store, "felid", .{});
    const mammal = try seedObject(&store, "mammal", .{});
    const cat = try seedObject(&store, "cat", .{});
    const catfish = try seedObject(&store, "cat", .{});
    const winged = try seedObject(&store, "winged", .{});
    const bat = try seedObject(&store, "bat", .{});
    const club = try seedObject(&store, "bat", .{});
    var tx = try store.begin();
    _ = try store.link(tx, land, river, smos.REL_PART_OF, 1, 1);
    _ = try store.link(tx, money_bank, money, smos.REL_CAUSES, 1, 1);
    _ = try store.link(tx, cat, felid, smos.REL_IS_A, 1, 1);
    _ = try store.link(tx, felid, mammal, smos.REL_IS_A, 1, 1);
    _ = try store.link(tx, bat, mammal, smos.REL_IS_A, 1, 1);
    _ = try store.link(tx, winged, mammal, smos.REL_IS_A, 1, 1);
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const objects_before = store.next_object;
    const edges_before = store.next_edge;
    const observations_before = store.next_observation;
    const epoch_before = store.epoch;

    var by_river = try routeInput(testing.allocator, .{ .bytes = "river\n\nbank", .source = "test:senses", .media_type = "text/plain" }, route_settings);
    defer by_river.deinit();
    try resolveSenses(&store, view, &by_river, route_settings.hold_below);
    const bank = pieceTextEquals(&by_river, "bank").?;
    try testing.expectEqual(land, bank.sense.?);
    try testing.expectEqualSlices(ObjectId, &.{ land, money_bank }, bank.senses);
    try testing.expectEqualStrings(sense_definition_rule, bank.sense_decision.?.rule);
    try testing.expectEqualStrings(sense_assigned, bank.sense_decision.?.decision);
    try testing.expectEqual(smos.exact_name_score, bank.sense_decision.?.confidence);
    try testing.expectEqualStrings(statement_reason, bank.held_reason.?);

    var by_money = try routeInput(testing.allocator, .{ .bytes = "money\n\nbank", .source = "test:senses", .media_type = "text/plain" }, route_settings);
    defer by_money.deinit();
    try resolveSenses(&store, view, &by_money, route_settings.hold_below);
    try testing.expectEqual(money_bank, pieceTextEquals(&by_money, "bank").?.sense.?);

    var by_felid = try routeInput(testing.allocator, .{ .bytes = "felid\n\ncat", .source = "test:senses", .media_type = "text/plain" }, route_settings);
    defer by_felid.deinit();
    try resolveSenses(&store, view, &by_felid, route_settings.hold_below);
    const named_cat = pieceTextEquals(&by_felid, "cat").?;
    try testing.expectEqual(cat, named_cat.sense.?);
    try testing.expectEqualStrings(sense_definition_rule, named_cat.sense_decision.?.rule);

    var by_wing = try routeInput(testing.allocator, .{ .bytes = "winged\n\nbat", .source = "test:senses", .media_type = "text/plain" }, route_settings);
    defer by_wing.deinit();
    try resolveSenses(&store, view, &by_wing, route_settings.hold_below);
    const named_bat = pieceTextEquals(&by_wing, "bat").?;
    try testing.expectEqual(bat, named_bat.sense.?);
    try testing.expectEqualSlices(ObjectId, &.{ bat, club }, named_bat.senses);

    var by_mammal = try routeInput(testing.allocator, .{ .bytes = "mammal\n\ncat", .source = "test:senses", .media_type = "text/plain" }, route_settings);
    defer by_mammal.deinit();
    try resolveSenses(&store, view, &by_mammal, route_settings.hold_below);
    const distant = pieceTextEquals(&by_mammal, "cat").?;
    try testing.expect(distant.sense == null);
    try testing.expectEqualSlices(ObjectId, &.{ cat, catfish }, distant.senses);
    try testing.expectEqualStrings(statement_reason, distant.held_reason.?);
    try testing.expectEqualStrings(sense_name_rule, distant.sense_decision.?.rule);

    var both = try routeInput(testing.allocator, .{ .bytes = "river\n\nbank", .source = "test:senses", .media_type = "text/plain" }, route_settings);
    defer both.deinit();
    tx = try store.begin();
    _ = try store.link(tx, money_bank, river, smos.REL_SIMILAR_TO, 1, 1);
    _ = try store.commit(tx);
    var later = try store.openView();
    defer store.closeView(&later) catch {};
    try resolveSenses(&store, later, &both, route_settings.hold_below);
    const still = pieceTextEquals(&both, "bank").?;
    try testing.expect(still.sense == null);
    try testing.expectEqualStrings(sense_name_rule, still.sense_decision.?.rule);

    var low = try routeInput(testing.allocator, .{ .bytes = "river?\n\nBank", .source = "test:senses", .media_type = "text/plain" }, route_settings);
    defer low.deinit();
    try resolveSenses(&store, later, &low, 0.95);
    const folded = pieceTextEquals(&low, "Bank").?;
    try testing.expect(folded.sense == null);
    try testing.expectEqualStrings(statement_reason, folded.held_reason.?);
    try testing.expectEqualStrings(sense_name_rule, folded.sense_decision.?.rule);
    try testing.expectEqual(smos.normalized_name_score, folded.sense_decision.?.confidence);

    try testing.expectEqual(objects_before, store.next_object);
    try testing.expectEqual(edges_before + 1, store.next_edge);
    try testing.expectEqual(observations_before, store.next_observation);
    try testing.expectEqual(@as(usize, 0), store.observations.count());
    try testing.expectEqual(epoch_before + 1, store.epoch);
}

test "Screen 3 assigns a label in another language" {
    var store = try KernelStore.init(testing.allocator);
    defer store.deinit();
    const cat = try seedObject(&store, "cat", .{});
    const tx = try store.begin();
    try store.putLabels(tx, cat, &.{.{ .language = "fr", .text = "chat" }});
    _ = try store.commit(tx);
    var view = try store.openView();
    defer store.closeView(&view) catch {};
    const objects_before = store.next_object;
    const edges_before = store.next_edge;
    const observations_before = store.next_observation;
    const epoch_before = store.epoch;

    var routing = try routeInput(testing.allocator, .{ .bytes = "chat", .source = "test:labels", .media_type = "text/plain" }, route_settings);
    defer routing.deinit();
    try resolveSenses(&store, view, &routing, route_settings.hold_below);
    const named = pieceTextEquals(&routing, "chat").?;
    try testing.expectEqual(cat, named.sense.?);
    try testing.expectEqualSlices(ObjectId, &.{cat}, named.senses);
    try testing.expectEqualStrings(sense_name_rule, named.sense_decision.?.rule);
    try testing.expectEqual(smos.exact_name_score, named.sense_decision.?.confidence);
    try testing.expectEqual(Channel.holding, named.channel);
    try testing.expectEqualStrings(statement_reason, named.held_reason.?);

    try testing.expectEqual(objects_before, store.next_object);
    try testing.expectEqual(edges_before, store.next_edge);
    try testing.expectEqual(observations_before, store.next_observation);
    try testing.expectEqual(epoch_before, store.epoch);
}
