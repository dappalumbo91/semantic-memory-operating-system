# Semantic Memory Operating System (SMOS)

SMOS is a Zig prototype of a memory kernel. Facts live as explicit objects, relationships, and properties. A view is pinned to an epoch, so a later write does not change what that view already saw. Reasoning stores a conclusion with the dependencies that produced it, and a later change marks that conclusion stale. A language model sits at the edge. It does not own the memory.

The specification is [`Semantic Memory Operating System (SMOS).docx`](Semantic%20Memory%20Operating%20System%20(SMOS).docx) (Damian Palumbo, December 2026). This repository is package `smos` 0.1.0, Zig 0.15.2, text only. Where the uncompiled Appendix A listing and `src/` disagree, the specification governs.

The long development record, with every slice and its test count, is [`STATUS.md`](STATUS.md).

These results are conformance checks on synthetic data. They do not establish real-world accuracy, and they do not compare SMOS with another system.

## Architecture

Five layers share one store. A caller opens a view, and every read is taken at that view's epoch.

```text
interface          route text, import a taxonomy, answer a question
goals and modes    factual, fiction, brainstorm, research; walls; feasibility
reasoning          deductions, overlap confidence, stored conclusions
graph              is-a, part-of, similar-to, causes; inheritance; traversal
kernel             objects, edges, journal, epochs, budgets
```

**Kernel.** Objects, edges, and properties are staged in a transaction and become visible at commit. Commit writes checksummed frames to a journal (`SMJ1`) and can be replayed. Rollback returns the identifiers that transaction reserved. A view can hide worlds, deprecated objects, and edges under a confidence floor, and it can run out of operations, edge scans, or time. The base world is world 0. A fictional object belongs to an overlay world.

**Graph.** The kernel relations are is-a, part-of, similar-to, and causes. Is-a rejects a cycle. Inheritance walks nearest distance, keeps an equal-distance conflict as contested, and treats equal values as corroboration. A weak override is a farther different value whose confidence exceeds the winner by more than the margin 0.10. That margin is an uncalibrated setting. Neighbor reads, bounded traversal, path finding, and subgraph extraction are reads. They write nothing.

**Edge layout.** Each direction keeps an immutable base segment and a per-row delta block. Compaction folds delta rows back into a base segment and keeps the old segment until no open view needs it. Section 14 compared this layout, as a model, with a gapped array. Correctness passed. The pre-set rule for keeping base-and-delta was not met. The author kept base-and-delta and deferred a layout change until calibration on real workloads.

**Reasoning.** A deduction or a comparison records a plan, a trace of the kernel calls it made, and the objects and edges it read. Overlapping derivations combine confidence, and a contested element taints the result. A conclusion that depends on a changed fact is marked stale. Re-evaluation reruns the stored plan. Use counts sit beside the journal and are not journal frames, so replay stays byte-identical.

**Goals and modes.** A mode changes walls, tolerance, the reference group, and how deep a feasibility check goes. It does not change the memory engine. Factual mode hardens known facts. Fiction mode softens biology and physics and hardens the invented world's rules. The default answer path stays factual. A non-factual answer is available only when the caller opts in, and it is labeled as a proposal. It is not stored as knowledge. `selectMode` is explicit. `inferMode` is a separate step: it can adopt a mode the caller supplies with a confidence, and it does not read the request text.

**Interface.** Screen 1 and Screen 2 route input into an ingestion queue or a holding channel. One taxonomy adapter imports a table. Exact or normalized name is the only automatic match. The shipped text model is a fixed-rule placeholder with four English question forms. The answer path selects a mode, resolves names, runs the reasoning engine, and returns text that begins with the mode.

## What is built

Phase 1, the groups in Section 11.29, is implemented and covered by unit tests: storage, the graph engine, inheritance, views and budgets, provenance, merges and unmerge, reasoning, conclusions, the interface, and mode selection.

Phase 2 is in the kernel through subgraph extraction. Each slice was unit-tested. None of them was scored as a new Section 14 measurement.

- Quantity observations, registered unit conversions, epoch-pinned summaries, and an empirical sample that is not stored
- A derived ratio of two arithmetic means, with the delta-method standard error
- A hypothesis lifecycle. Thresholds are stored on the goal and have no defaults. The kernel does not run a statistical test
- Wall challenges, overlay reference edges, and world rules
- Feasibility level 0 with nothing checked. Level 1 from caller-supplied proportion checks. Level 2 when proportion, limb load, head-mass share, static balance, and movement all pass. Levels 3 and 4 are not claimed
- The Explorer samples walks and does not store them. The Critic scores a candidate with the keep rule and tests only a survivor
- Screen 3 matches a whole piece to one real-world name. A tie at the caller threshold is assigned only when exactly one candidate has one recorded structural step to a sense this item already assigned
- Labels, object access counts, and an explicit working set by recency or by frequency
- Derived labels for a caller-supplied reference group. Large reads a size key. Heavy reads a density key of a different dimension. No word is stored
- A pairwise quantity comparison that uses the other recorded center as the cutoff. Equality is not greater
- An empirical what-if, marked simulated and not stored. A draw from an accepted theory is not specified
- Direct-part decomposition, a bounded neighbor read, a path between two objects, and the bounded region around one or more seeds

## Results

### Unit suite, 8 December 2026

Debug and ReleaseSafe each passed 186 of 186 tests, 165 of them in the main binary. `zig fmt --check src build.zig` reported no changes. The host was Windows 11, Zig 0.15.2, an AMD Ryzen 7 8700F, and about 32 GB of RAM.

The December 6 suite, on the frozen kernel, was 134 of 134 tests, 113 of them in the main binary. The count grew as each later rule was added. The per-slice record is in [`STATUS.md`](STATUS.md).

### Section 14, frozen on 6 December 2026

Seven protocols, 48 reports. Protocols and runners were hashed before the counted runs. Reports were created once and are not overwritten. The kernel that produced them is `117c04eb0663d3aa8199f1786d5c8a4d9904c577ba258349470f7fff21a81113`, archived in [`evaluation/phase1-baseline-2026-12-06-source.zip`](evaluation/phase1-baseline-2026-12-06-source.zip).

| Evaluation | Size | Result |
| --- | --- | --- |
| Inheritance | 20 cases | 20/20 passed; 2/2 contested cases preserved |
| Confidence over overlap | 300 conclusions | 300/300 passed; exact 694/694; intervals 206/206 |
| Staleness and re-evaluation | 500 trials | 500/500 passed; recall 1; missed 0 |
| Mode selection and fallback | 648 cases | 648/648 agree with the decision table |
| Deterministic replay | 100 seeds | 100/100 passed; schedules identical; replay clean |
| View isolation | 20 seeds, 20,000 reads per driver | 20/20 passed; held views had 0 mismatches |
| Layout comparison | 2 sizes, 3 configurations | Correctness passed. The decision rule was **not met** |

The first six passed in Debug and ReleaseSafe. Layout timings are interpreted only in ReleaseFast. On that build, base-and-delta with compaction did not beat the gapped array on the pre-set update hypotheses, so the rule for keeping the layout was not met. That negative result stands. The layout was not changed.

### Current-source check, 8 December 2026

The demo, both unit suites, and the seven harnesses were run again on the current source. Reports are in [`evaluation/rerun-2026-12-08/`](evaluation/rerun-2026-12-08/). The write-up is [`evaluation/rerun-2026-12-08/RUN.md`](evaluation/rerun-2026-12-08/RUN.md). Every command exited 0. This check does not replace the December 6 record. The current kernel hash is `e98624ac96c0d0e81a2f27da4f64437865e220baeaf677300010a752093645d7`.

The demo builds a small taxonomy and answers four questions in factual mode. Tiger is an animal (confidence 0.810). Its diet is meat (0.900). The comparison with Lion shares diet and differs on habitat. "Is a Tiger a cat?" abstains, because no is-a path reaches the target.

The six conformance harnesses passed again in Debug and ReleaseSafe, at the same scored totals as December 6, with two measured shifts that did not fail a rule:

- Staleness still passed 500/500 with recall 1 and missed 0. The affected count was 1133, against 1140 in the frozen final report. The mark count stayed 2287.
- Held views still had 0 mismatches and 0 torn sessions. The scripted unpinned control still detected all 20 seeds. Its mismatch count was 3805, against 3746 on December 6. Its torn-session count stayed 1824.

Layout ReleaseFast passed correctness again. The decision rule was not met. The three memory-trace digests match the frozen ReleaseFast traces, and the layout model digest is unchanged.

## What stays open

These are unspecified in the paper, or they are deferred on purpose. The prototype does not invent a number for them.

- Numeric calibration: the weak-override margin 0.10, compaction settings, duplicate weights, and import cutoffs
- A layout change. Base-and-delta stays until calibration
- A learned classifier that reads request text, and learned routing or text models
- Slot mining, blend slots, modality layers, and image or audio understanding
- A draw from an accepted theory, graded coherence, a derived-confidence formula, and the connected-structure bonus
- Feasibility levels 3 and 4, including growth, reproduction, and a similar-mass window
- Single-writer locking inside the kernel, and physical power-loss durability
- Migrating older journals onto required provenance

## Build and run

Zig 0.15.0 or newer. This tree was built with 0.15.2.

```powershell
zig fmt --check src build.zig
zig build run
zig build test --summary all
zig build test -Doptimize=ReleaseSafe --summary all
```

`zig build run` constructs an in-memory store, imports a small synthetic taxonomy, and asks the four questions above.

An evaluation writes a new report and refuses to overwrite an existing one. Pass a new path. A stopped run can leave an empty file.

```powershell
zig build evaluate -- evaluation\inheritance-local.json
zig build evaluate-overlap -- evaluation\overlap-local.json
zig build evaluate-staleness -- evaluation\staleness-local.json
zig build evaluate-mode -- evaluation\mode-local.json
zig build evaluate-replay -- evaluation\replay-local.json
zig build evaluate-isolation -- evaluation\isolation-local.json
zig build evaluate-layout -Doptimize=ReleaseFast -- evaluation\layout-local.json
```

Add `-Doptimize=ReleaseSafe` before `--` to evaluate that build. Layout timings are judged only in ReleaseFast, and only on an otherwise idle machine. Isolation takes about two minutes in Debug. The commands and their costs are also in [`STATUS.md`](STATUS.md).

## Layout of the tree

| Path | Contents |
| --- | --- |
| `src/root.zig` | Kernel store |
| `src/reasoning.zig` | Deductions, overlap confidence, traces |
| `src/conclusions.zig` | Stored conclusions and staleness |
| `src/goals.zig` | Goals, modes, seeded runs |
| `src/quantities.zig` | Observations, derived ratios, labels |
| `src/walls.zig` | Walls, coherence, the Explorer and the Critic |
| `src/interface.zig` | Routing, import, answers |
| `src/layouts.zig` | Base-and-delta and gapped models used by the layout comparison |
| `src/*_eval.zig` | Section 14 runners |
| `evaluation/` | Frozen December 6 reports, the baseline archive, and the 8 December check |
| `STATUS.md` | Development record |
| `Semantic Memory Operating System (SMOS).docx` | Specification |
| `LICENSE` | Apache License 2.0 |

## Author

Damian Arthur Palumbo. The prototype and the December 2026 specification were prepared as one project. The December 6 reports are the Phase 1 measurement. Later kernel edits are recorded in the unit suite and in the 8 December check.

## License

[Apache License 2.0](LICENSE). Copyright 2026 Damian Arthur Palumbo.
