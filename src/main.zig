const std = @import("std");
const smos = @import("smos");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    var store = try smos.KernelStore.init(allocator);
    defer store.deinit();

    const tx = try store.begin();
    const provenance = try store.registerProvenance(tx, "synthetic:smos-demo", "Illustrative taxonomy, not an external dataset");
    const animal = try store.putObjectWithProvenance(tx, 1, "animal", "Taxonomic class", 1.0, provenance);
    const cat = try store.putObjectWithProvenance(tx, 2, "cat", "Taxonomic class", 1.0, provenance);
    _ = try store.linkWithProvenance(tx, cat, animal, smos.REL_IS_A, 1.0, 1.0, provenance);
    _ = try store.commit(tx);

    var view = try store.openView();
    defer store.closeView(&view) catch unreachable;

    const cat_record = try store.getObject(view, cat);
    std.debug.print("SMOS Phase 1: {s} (id={d})\n", .{ cat_record.name, cat_record.id });
    const object_source = (try store.getProvenance(view, cat_record.provenance orelse return error.MissingProvenance)) orelse return error.ProvenanceNotFound;
    var edges = try store.neighbors(view, cat, smos.REL_IS_A);
    defer edges.deinit(allocator);
    if (edges.items.len != 1) return error.UnexpectedRelationshipCount;
    const edge = edges.items[0];
    const edge_source = (try store.getProvenance(view, edge.provenance orelse return error.MissingProvenance)) orelse return error.ProvenanceNotFound;
    std.debug.print("Object source: {s}; is-a edge {d} source: {s}; view epoch: {d}\n", .{
        object_source.source, edge.id, edge_source.source, view.epoch,
    });

    // Interface layer: route a small synthetic table, import it against memory, and ask
    // questions through the placeholder rule text model.
    const interface = smos.interface;
    const table =
        "name\tparent\tconfidence\tdiet\thabitat\n" ++
        "Mammal\tanimal\t0.9\t\t\n" ++
        "Tiger\tMammal\t0.9\tmeat\tjungle\n" ++
        "Lion\tMammal\t0.9\tmeat\tsavanna\n";
    var routing = try interface.routeInput(allocator, .{
        .bytes = table,
        .source = "synthetic:smos-demo-table",
        .media_type = "text/tab-separated-values",
    }, .{ .hold_below = 0.7 });
    defer routing.deinit();
    var queue = interface.IngestionQueue.init(allocator);
    defer queue.deinit();
    _ = try queue.stage(&routing);
    var pieces: std.ArrayListUnmanaged(interface.QueuedPiece) = .empty;
    defer pieces.deinit(allocator);
    while (queue.next()) |piece| try pieces.append(allocator, piece);

    const import_tx = try store.begin();
    var import_view = try store.openViewWithOptions(.{});
    defer store.closeView(&import_view) catch unreachable;
    var report = interface.importTaxonomy(&store, import_tx, import_view, pieces.items, .{
        .default_confidence = 0.8,
        .confidence_cap = 0.9,
        .match_threshold = 0.9,
    }) catch |err| {
        store.rollback(import_tx) catch {};
        return err;
    };
    defer report.deinit();
    _ = try store.commit(import_tx);
    std.debug.print("Import: {d} created, {d} matched, {d} held; {d} links and {d} properties staged\n", .{
        report.created, report.matched, report.held, report.links_staged, report.properties_staged,
    });

    const rule_model: interface.RuleTextModel = .{ .match_confidence = 0.9 };
    for ([_][]const u8{ "Is a Tiger an animal?", "What is the diet of a Tiger?", "Is a Tiger a cat?", "How does a Tiger compare with a Lion?" }) |question| {
        var answer = try interface.answerQuery(&store, rule_model.model(), question, .{});
        defer answer.deinit();
        std.debug.print("Q: {s}\nA: {s}\n", .{ question, answer.text });
    }
}
