# Current-source check, 2026-12-08

This directory is a fresh run of the demo, the unit suite, and the seven existing harnesses on the source as it stood after subgraph extraction. The runners created these reports with exclusive create. No frozen Section 14 report was rewritten. The December 6 baseline archive was not opened or replaced.

This run is not the Section 14 measurement. That measurement stays the December 6 reports. Their kernel hash is `117c04eb0663d3aa8199f1786d5c8a4d9904c577ba258349470f7fff21a81113`. This source hashes to `e98624ac96c0d0e81a2f27da4f64437865e220baeaf677300010a752093645d7`. Protocol digests match the frozen reports. The layout model digest matches too: `ee50ddc794ba7071f584b27bc852239be6af2ba550b926d6b82c69c32ce2bf46`. Zig 0.15.2, Windows x86_64. The machine was not isolated.

Every command exited 0. `zig fmt --check src build.zig` printed `fmt-ok`.

## Demo

`zig build run` printed:

- cat, id 2, source `synthetic:smos-demo`, is-a edge 1, view epoch 1
- Import: 3 created, 0 matched, 0 held; 3 links and 4 properties staged
- Is a Tiger an animal? Factual mode, by default. Yes: Tiger is-a animal, confidence 0.810. Trace of 6 steps.
- What is the diet of a Tiger? Factual mode. The diet of Tiger is meat, confidence 0.900. Trace of 7 steps.
- Is a Tiger a cat? Factual mode. No determination: no is-a path from the subject reaches the target.
- How does a Tiger compare with a Lion? Factual mode. Shared diet, different habitat, contested none. Trace of 9 steps.

## Unit suite

Debug and ReleaseSafe each: 17/17 steps succeeded; 186/186 tests passed. The main binary passed 165. The following counts were 1, 2, 3, 3, 2, 2, and 8.

## Harnesses

Debug, then ReleaseSafe for the six conformance harnesses. Layout was Debug, where the decision rule is not interpreted, and ReleaseFast, where it is. Layout was not run in ReleaseSafe.

| Check | Debug | ReleaseSafe |
| --- | --- | --- |
| Inheritance | 20/20 passed; 2/2 contested preserved | same |
| Overlap | 300/300; exact 694/694; intervals 206/206; not derived 0 | same |
| Staleness | 500/500; affected 1133; marked 2287; missed 0; recall 1; precision 0.4954088325317009; scratch mismatches 0/7070 | same totals |
| Replay | 100/100; schedules identical 100; replay clean 100; perturbations isolated 100; shared-stream control detected 100; completion-order sums differing 71; distinct journals 100 | same |
| Mode | passed; 648/648 agree; factual answers 324; differing from reference 0; overlay references 0; probes 7/7; omitted real-world flag 24/24 | same |
| Isolation | 20/20 seeds; journals identical in 20; held-view mismatches 0; held-view torn sessions 0 | same for the scripted rows |

Layout Debug passed correctness at both sizes, with 0 mismatches. Its decision rule was not interpreted. Layout ReleaseFast passed correctness. The decision rule was not met. The failed hypotheses on this machine were small H1b contradicted and large H1b contradicted. H1a, H3, and H4 were supported. H2 was inconclusive. The three trace digests match the frozen ReleaseFast traces:

- base_delta_nocompact `ff19eb6fed3cd089eee244950527a75188fd80ef3732c17d4ef2424af70f9205`
- base_delta_compact `bed8142324c8e7f6ea24319e5335354d6aef546a79940e513ac32b94e9f43a3e`
- gapped `9385dbca0f2b1e764a843557f1da184a4fcb4d894796906aa17700b809d05deb`

## Differences from the frozen reports

The pass rules that the frozen reports met are still met. Two measured counts moved, and the layout timing split moved. None of those movements failed a harness. No kernel change was made from them.

Staleness, against `staleness-phase1-final-debug.json`: trials stayed 500/500, marks stayed 2287, missed stayed 0, and recall stayed 1. Affected moved from 1140 to 1133. Answer-changed moved from 519 to 510. The shift is in unlink_edge (affected 476 to 474) and add_property (affected 86 to 81, changed 15 to 11). Add_edge, object_version, and retire_conclusion match the frozen totals. Debug and ReleaseSafe match each other. Precision is reported and is not the pass rule. It moved from 0.4984696108439003 to 0.4954088325317009.

Isolation, against `isolation-phase1-debug.json`: held views still match their pinned epoch. Scripted error_reads moved from 2130 to 1781 on the isolation driver and from 2080 to 1710 on the control. The scripted control still detected all 20 seeds. Its mismatches moved from 3746 to 3805. Its torn sessions stayed 1824. Commits 1361, rollbacks 239, and swaps 444 are unchanged. Debug and ReleaseSafe agree on every scripted count. Threaded control counts differ between builds and from the frozen report, which is the operating system's interleaving. Both builds detected all 20 threaded control seeds, and both isolation drivers stayed at 0 mismatches and 0 torn sessions.

Layout ReleaseFast, against `layout-phase1-releasefast.json`: correctness passed and the decision stayed not met. The frozen failed list was small H1b inconclusive, small H2 contradicted, large H1b contradicted, and large H2 contradicted. This run's failed list is small H1b contradicted and large H1b contradicted. H2 was inconclusive, so it was not contradicted. The rule still requires H1b to be supported at both sizes. The trace bytes match, and the layout model digest matches, so the timing split is this machine after the other checks. The layout was not changed.

## Left as they are

The base-and-delta layout stays. The December 6 reports stay the Section 14 record. No new numeric hypothesis was added.
