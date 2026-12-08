# Semantic Memory Operating System (SMOS)

A Zig prototype of Phase 1 of the bounded, text-only virtual-machine architecture
specified in the accompanying design document. Every Phase 1 component listed in
Section 11.29 of the paper now has a first implementation with unit tests. All
seven Phase 1 evaluations of Section 14 have been run on synthetic data with
protocols fixed before their first runs: inheritance rules, confidence over
overlap, staleness and re-evaluation, mode selection, deterministic replay, view
isolation, and the layout comparison. The first six passed. The layout comparison
passed its correctness checks, but its pre-set decision rule for keeping the
base-and-delta edge layout was not met, which is a negative result for that layout
as modelled. On December 7, 2026 the author decided to go on from Phase 1 and
to keep the base-and-delta layout until post-build calibration on real
workloads. Five Phase 1 limits that had a literature-backed rule were then
closed in the kernel and covered by unit tests. The remaining limits stay open
on purpose: numeric calibration, the layout, a learned mode classifier, a learned text
model, migrating legacy data onto required provenance, single-writer locking,
and physical power-loss. Phase 2 has started. The first slice records quantity
observations, summarizes them by the arithmetic mean and the sample standard
deviation, draws an empirical sample with the seeded stream without storing the
draw, and can answer an explicitly selected non-factual mode as a labeled
proposal that is not staged as knowledge. A derived quantity stores the ratio of
two arithmetic means, the delta-method standard error of that ratio, and the
observations that entered each mean. Commit recomputes the ratio when an input
series changes. A hypothesis records each
test and changes status only when that evidence and the thresholds stored on
its goal justify the next step. Those thresholds have no default values. The
Phase 1 answer path still withholds non-factual modes. A conclusion that
names a derived quantity is marked when the center moves by more than twice
the previous spread. Twice is an author hypothesis recorded on December 7,
2026, the integer form of the conventional normal 95 percent value 1.96.
A wall challenge is recorded against a hypothesis.
An open challenge blocks acceptance. A wall that falls reopens every refuted
hypothesis whose refutation used that wall, and reopening returns it to proposed.
A wall that only falls from hard to soft stores the sum of the contradicted
confidences and does not reopen those hypotheses. Acceptance then requires that
no contradicted fact remain hard and that the sum sit within the tolerance
recorded on the goal. The tolerance has no default, and the kernel does not
choose which confidence is hard. An edge from an overlay object to a base-graph
object is a reference: following it reads the base record and does not write the
overlay into the base graph. A world may record a fact as a hard or soft wall,
or waive a named check and store the reason. Feasibility level 0 passes with
nothing checked. A proportion check reports how much of a caller-supplied
reference lies at or below the ratio and, when the goal records both a minimum
reference size and an absolute margin, whether the ratio lies inside the widened
range. On that fully specified check the score is 1 on the observed range and
falls in a straight line to 0 at the widened feet. The straight line is an
author hypothesis for the fall shape the specification leaves as a setting.
A precedent count is how many visible base-graph objects hold every named
property at the named value. Blend coherence passes or fails and names each unmet
item. The Explorer samples walks along visible outgoing edges from
caller-supplied seeds. The jump length, the sample count, and the
explore-budget share are recorded on the goal and have no defaults. A missing
sample count or jump length draws nothing. A recorded share caps the edge
steps at the floor of that share times the sample count times the jump length.
A missing share leaves that cap unchecked and uses the full product. A
caller-supplied hard wall stops the walk at that object, and the candidate is
not kept. Soft walls use the existing violation sum. Novelty stays unchecked.
Relational plausibility stays unchecked, because a walk has no mapping and the
blend slot scheme is not specified. The walk is not stored as an object or an
observation. The Critic scores each candidate with the keep rule and tests
only a candidate that rule keeps. Novelty stays unchecked. Plausibility is
scored only when the caller supplies relation matches, and that score does
not decide survival. A survivor is stored only when the caller supplies a
proposed hypothesis. Caller-supplied evidence is recorded and the hypothesis
is advanced at most twice. Acceptance stays on the kernel. The call draws
no stream and writes no object, edge, or observation. Screen 3 matches the
whole piece to visible real-world objects by the existing name rule. One
object at the top score is recorded when that score is at or above the
caller threshold. Where the top score is a tie at or above that threshold,
exactly one candidate is assigned when one recorded is-a link, one shared
direct parent, or one part-of, similar-to, or causes link reaches another
sense this item already assigned. None, or more than one, leaves the tie
held and lists the candidates. A score below the threshold is held the same
way, and the structural step does not raise it. The recorded confidence
stays the name score. The subject area stays unchecked. The call writes
nothing. A label recorded
on an object is another name of that object. An exact label scores 1.0 and a
normalized label scores 0.9. An object access count records how many times
that object was retrieved and the view epoch of the latest retrieval. The
count is not a journal frame, and recording a use does not choose what stays
in memory. An explicit question can name a fixed policy, least recently used
or least frequently used, and a caller-supplied size. The two policies are
not blended. A tie keeps the smaller identifier. A hidden object is not a
resident, and a merged identifier is the survivor once. The call writes
nothing and does not choose a storage engine. `inferMode` can adopt a
mode and a confidence supplied to it. An explicit instruction still wins.
A confidence below a caller-supplied bound is low, and that bound has no
default. A proposal that disagrees with the enclosing context, a non-factual
proposal for a real-world request, and any proposal on a high-stakes request
with no enclosing context all ask, or use the factual mode when the user
cannot be asked. `selectMode` stays explicit selection. The intent step does
not read the request text. A learned text model is not built. A derived
label records a caller-supplied reference group and the existing summary of
that group: the arithmetic mean, the sample standard deviation, and the
minimum and maximum. It is recomputed when those observations change. A
pinned view keeps the older summary. An empty group, a repeated member, or
a group with no observations writes nothing. No descriptive word is
assigned, because no boundary is specified. Large reads a caller-supplied
size key. Heavy reads a caller-supplied density key of a different
dimension. A size distribution is not returned for heavy. Small, fast,
and any other word stay unchecked. The call writes nothing. A comparison of
two objects uses the other center as its cutoff. The left center is greater
only when it is strictly above the right center. Equality is not greater.
A reference group stays a perspective and still assigns no word. A what-if
with no accepted theory draws one empirical observation, marks it simulated,
and does not store it. An accepted theory has no stated draw, so that call
writes nothing and does not move the stream. The subject area stays
unchecked. A conclusion that names a label is marked when the recorded distribution changes. No word is assigned. `decompose` reads each parent's direct parts and the quantity observations on those parts. A part of a part is not included. The call writes nothing. Functions, modality layers, and slots stay unchecked. `neighborsLimited` keeps at most the supplied limit of the newest visible edges and does not examine entries after that limit is filled. A limit of 0 reads every visible edge. A hidden entry examined before the limit is filled still counts as an edge scan. Results stay in edge-identifier order. The call writes nothing. `pathBetween` follows the caller-supplied relationship types outward and returns the traced path when the target is reached within the caller length. The same object is a path of length 0. A finished search that misses the target returns an empty path. The call writes nothing. `extractSubgraph` reads the bounded region around the caller seeds. Each seed is walked with the caller relationship types, length, and breadth. An object already reached keeps the first walk. The call writes nothing. A graded coherence score, precedent similarity, and a derived
confidence formula are unspecified. Feasibility level 1 is claimed when every
supplied proportion check is inside the widened range, and its score is the
smallest of those scores. An empty check list does not claim it. Length,
cross-section, and mass scale by the caller's factor, its square, and its
cube. Limb load is supported mass over limb cross-section, and head-mass
share is head mass over body mass. Level 2 is claimed when those
proportion checks pass together with the limb load, the head-mass share,
static balance, and movement. Movement follows the extrapolated center of
mass, and the caller supplies the pendulum eigenfrequency. Levels 3 and 4
are not claimed. No new numeric hypothesis
was added. The scale factors are the specification's stated geometric
assumption. A mapped relation scores at weight 1. A matched attribute uses
the weight recorded on the goal, which must be lower than 1 and has no
default. The connected-structure bonus stays unchecked, because its growth
function is not specified. A stored ratio check is inside, outside, or
unchecked. A conclusion that names the derived quantity is marked when that
result changes, including a center that stays within twice the previous
spread. The same result leaves the conclusion current, and so does the
widened foot, whose score is 0. A derived label records that group summary. Large and heavy read different dimensions, and no word is assigned. A conclusion that names a label is marked when the recorded distribution changes. `decompose` reads each parent's direct parts and the quantity observations on those parts. A part of a part is not included. The call writes nothing. Functions, modality layers, and slots stay unchecked. `neighborsLimited` keeps at most the supplied limit of the newest visible edges and does not examine entries after that limit is filled. A limit of 0 reads every visible edge. A hidden entry examined before the limit is filled still counts as an edge scan. Results stay in edge-identifier order. The call writes nothing. `pathBetween` follows the caller-supplied relationship types outward and returns the traced path when the target is reached within the caller length. The same object is a path of length 0. A finished search that misses the target returns an empty path. The call writes nothing. `extractSubgraph` reads the bounded region around the caller seeds. Each seed is walked with the caller relationship types, length, and breadth. An object already reached keeps the first walk. The call writes nothing. A candidate
is kept when no hard wall applies, its violation score is at or below the
tolerance recorded on the goal, and its feasibility score is at or above the
minimum recorded on the goal. Exact equality keeps. A missing tolerance or
minimum leaves that gate unchecked. A failed check rejects the candidate, and
a balance hole stays unchecked. Level 0 has no score, so the minimum is not
applied. Precedent count is not an input. No new numeric hypothesis was added.
A mode profile copies only the settings the caller records onto a goal and
selects that mode explicitly. It does not assign a feasibility level, a
minimum, a tolerance, or a reference group to fiction, brainstorm, or research.
An empty reference group stays unchecked and is not reported as zero
precedents. Overlay objects stay excluded from a count. A supplied static
balance check follows Alexander's criterion: the vertical through the center
of mass meets the support polygon, and the boundary counts as inside. Fewer
than three supports, or a polygon with no area, stays unchecked. A balance
failure sets a failed check only when the requested level is 2 or higher.
Movement applies the same polygon to the extrapolated center of mass. A
missing velocity or eigenfrequency stays unchecked. Level 2 is claimed only
when every one of those mechanical checks passes, and its score is the
smallest passing score. A metabolic slope is the ordinary least-squares fit
of log rate on log mass for the supplied pairs. Fewer than two pairs, or one
repeated mass, stays unchecked. The similar-mass comparison is not specified,
so level 3 is not claimed. No new numeric hypothesis was added.
The December 6
source that produced the final reports, kernel hash
`117c04eb0663d3aa8199f1786d5c8a4d9904c577ba258349470f7fff21a81113`, is archived
at `evaluation/phase1-baseline-2026-12-06-source.zip`. Later source edits were
not rescored against Section 14. All settings are uncalibrated, and the text
model is a fixed-rule placeholder. Nothing here establishes real-world accuracy
or a performance advantage.

## Implemented

The list follows the Phase 1 groups of Section 11.29.

**Storage**

- Memory Object, relationship, and property records, with the reserved world,
  fictional, and exception fields
- Staged writes with commit and rollback, and an optional file-backed journal
  with checksummed frames, replay, and recovery of an incomplete final transaction
- Transactional `UNLINK` using edge-specific tombstones
- Immutable base segments with per-row delta blocks in an outgoing (source) index
  and an incoming (target) index, plus a relation index per object, relation, and
  direction
- Compaction (the segment-swap part of `CONSOLIDATE_STEP`), journaled and replayed,
  run on request or after each commit under a store policy; old segments are kept
  until no open view needs them

**Graph engine**

- Is-a cycle rejection, including edges relinked by merges
- Neighbor listing in both directions, bounded traversal with path traces,
  ancestors, and shared ancestors
- Inheritance resolution with nearest-distance selection, contested
  equal-distance values, weak overrides of a different value, explicit
  exceptions, and multi-valued keys; equal values corroborate and are not a
  weak override; registered keys control cardinality and inheritance
- Object comparison: `compareObjects` by directly stored keys, and
  `compareInherited` (`COMPARE_OBJECTS`) over inherited values with the source and
  distance of every value; a completed comparison records a conclusion plan
  over the slots it read

**Kernel**

- Identifier assignment for new objects, transactions, journaling, and
  epoch-pinned views (`OPEN_VIEW`, `CLOSE_VIEW`)
- View options for visible worlds, deprecated objects, and a confidence floor,
  with independent operation, edge-scan, and elapsed-time budgets
- Registered key definitions, value-type validation, property provenance, and
  stated exception reasons
- Provenance for object versions, relationship additions, and removals; an
  optional `required` provenance policy and a provenance audit
- Name lookup with exact and normalized match scores (`LOOKUP_BY_NAME`)
- Explicit merges with redirects (I4), a one-level unmerge that restores the
  recorded pre-merge state, and consolidation that finds scored duplicates in a
  region, merges them, and can compact afterwards
- Conflict handling that flags and keeps contested values rather than choosing one

**Reasoning** ([src/reasoning.zig](src/reasoning.zig))

- `OVERLAP_CONFIDENCE` for overlapping derivations and contested (tainted)
  elements, with an interval above a cap on shared elements
- Is-a and property deduction, and comparison of two objects, each with a trace
  of the primitive calls it executed (I5)
- Journaled conclusions with dependency records (I8), transitive stale marking,
  a freshness label on every conclusion read (I9), a re-evaluation queue ordered
  by dependencies and then by recorded use, and re-evaluation; use counts live
  in a sidecar beside the journal and are not journal frames

**Interface** ([src/interface.zig](src/interface.zig))

- Rule-based Screens 1 and 2 of the Input Allocator (`ROUTE_INPUT`) with the
  holding channel, and an ingestion queue
- One taxonomy import adapter; exact or normalized name is the only automatic
  match, an unmatched row that shares a parent and an agreeing property with an
  existing object is held and not merged, and a value that conflicts with a
  held value is held, not written
- A replaceable text model interface, with a fixed-rule placeholder model for
  query translation and answer generation
- A read-only answer path: mode selection, translation, name lookup, deduction or
  comparison, stored conclusions with their freshness labels, and generated text
  that begins with the selected mode. The Phase 1 path still withholds a
  non-factual mode. With `allow_nonfactual`, that mode is a labeled proposal:
  it does not list or count stored conclusions, and `Answer.proposal` returns
  `error.ProposalNotKnowledge`

**Mode and randomness** ([src/goals.zig](src/goals.zig))

- Journaled goals, and `SELECT_MODE` with explicit selection, the parent goal's
  context, a clarification request, or the stricter factual fallback; a
  high-stakes request does not silently continue a non-factual context; mode
  changes are explicit, versioned events
- A fictional object must belong to an overlay world; the base world (world 0)
  holds none (`error.FictionalOutsideWorld`)
- Seeded runs with a counter-based SplitMix64 stream per component, recorded in
  the journal and resumable

## Validation

On December 6, 2026, `zig build test --summary all` and
`zig build test -Doptimize=ReleaseSafe --summary all` each passed **134 of 134**
tests with Zig 0.15.2 on Windows 11 Home 10.0.26300. The main test binary ran 113
of them: 91 kernel tests in `src/root.zig` (90 named tests and one block that
pulls in the other modules' tests), 16 interface tests, 3 reasoning tests, 2 goal
and seed tests, and 1 conclusion-record test. The seven evaluation runners ran the
other 21: inheritance 1, overlap 2, staleness 3, replay 3, mode 2, isolation 2,
and layout 8 (5 tests of the layout models in `src/layouts.zig`, 2 runner tests,
and the block that pulls in the model tests). `zig fmt --check src build.zig`
reports no changes. On December 7, 2026, after rollback was changed to return the
identifiers a discarded transaction had reserved, the same two commands each
passed **135 of 135** tests. The main binary ran 114 of them. Later on
December 7, after five adopted rules were added (equal values corroborate,
comparison plans, a structural import hold, one-level unmerge, and a usage
sidecar), the same two commands each passed **141 of 141** tests. The main
binary ran 120 of them. That count is the unit suite. Section 14 was not rerun,
and the frozen reports still record the December 6 kernel. Later on December 7,
after the first Phase 2 slice, the same two commands each passed **145 of 145**
tests. The main binary ran 124 of them: the new tests cover quantity
conversion and summary, an empirical sample that is not stored, durable replay
through a one-level merge, and an opt-in labeled proposal. That count is the
unit suite. Section 14 was not rerun, and it does not measure this slice.
Later on December 7, after derived-quantity storage, the same two commands each
passed **148 of 148** tests. The main binary ran 127 of them. The new tests
cover a ratio of two means, conversion of the divisor into the numerator's unit,
a new version when an input observation arrives, a pinned view of the older
version, a commit that fails when the divisor mean becomes zero, and durable
replay through a one-level merge. That count is the unit suite. Section 14 was
not rerun, and it does not measure this slice.
Later on December 7, after the hypothesis lifecycle, the same two commands each
passed **151 of 151** tests. The main binary ran 130 of them. The new tests
cover a transition that follows recorded evidence and the thresholds stored on
the goal, a statistical claim that stays unrefuted until the caller records a
failed test, a pinned view of an accepted hypothesis, a dependent marked stale
only when that hypothesis is withdrawn, and durable replay. That count is the
unit suite. Section 14 was not rerun, and it does not measure this slice.
Later on December 7, after recorded wall challenges, overlay references, and the
checks Section 11.28 specifies without a numeric cutoff, the same two commands
each passed **156 of 156** tests. The main binary ran 135 of them. The new tests
cover an open challenge blocking acceptance, a softened wall kept only inside
the goal's recorded tolerance, a reference edge that reads a base property
without writing the overlay onto the base object, a proportion share with no
score, a precedent count of real objects, feasibility level 0, a waiver that
records a reason, and a fallen wall that reopens the refuted hypothesis, marks
another dependent stale, and replays. That count is the unit suite. Section 14
was not rerun, and it does not measure this slice.
Later on December 7, after storing the delta-method spread, marking a
conclusion only past twice that spread, and scoring a fully specified
proportion check with a straight-line fall, the same two commands each passed
**158 of 158** tests. The main binary ran 137 of them. The new tests cover a
ratio of {2, 4} over {2, 2} whose spread is exactly 0.5, a later center that
moves by exactly twice the previous spread and leaves its conclusion current,
a larger dyadic move that marks it, a constant series whose spread is zero,
and a proportion score of 1 on the observed range, 0.5 on the fall, and 0 at
the foot. That count is the unit suite. Section 14 was not rerun, and it does
not measure this slice.
Later on December 7, after claiming feasibility level 1 from supplied
proportion checks and computing the stated geometric scale, limb load, and
head-mass share, the same two commands each passed **159 of 159** tests. The
main binary ran 138 of them. The new test covers a scale of length 2,
cross-section 4, and mass 8 by one half, which lands on 1, 1, and 1, a limb
load of 2, a head-mass share of 0.25, a level-1 claim whose score is the
smaller of 1 and 0.5, and a level-2 request that stays unclaimed because
balance is unchecked. No new numeric hypothesis was added. The scale factors
are the specification's stated geometric assumption. That count is the unit
suite. Section 14 was not rerun, and it does not measure this slice.
Later on December 7, after scoring relational plausibility with a relation
weight of 1 and a caller-supplied attribute weight, the same two commands
each passed **160 of 160** tests. The main binary ran 139 of them. The new
test covers two relations scoring 2, two attributes at weight 0.5 adding 1,
a missing weight that leaves the attribute term unchecked, and a connected
size that is recorded while its bonus stays empty. No new numeric hypothesis
was added. The relation weight is the specification's stated weight. That
count is the unit suite. Section 14 was not rerun, and it does not measure
this slice.
Later on December 7, after storing a ratio-check result and marking a
conclusion when that result changes, the same two commands each passed
**162 of 162** tests. The main binary ran 141 of them. The new tests cover a
result that flips from inside to outside while the center moves by exactly
twice the previous spread, a widened foot whose score is 0 and whose
conclusion stays current, a center that still marks when the result stays
inside, and an unchecked result that marks when a later check becomes inside
without a center move. No new numeric hypothesis was added. That count is the
unit suite. Section 14 was not rerun, and it does not measure this slice.
Later on December 7, after keeping a candidate only when its violation score
is within the goal's tolerance and its feasibility score is at or above the
minimum recorded on the goal, the same two commands each passed **163 of 163**
tests. The main binary ran 142 of them. The new test covers a level-0
candidate whose recorded minimum is ignored, equality on both gates, a hard
wall, a missing tolerance, a level-1 score equal to the minimum, a foot score
of 0 kept only when the minimum is 0, a failed proportion check, a level-2
balance hole that stays unchecked, and a failed limb load that rejects the
candidate. No new numeric hypothesis was added. That count is the unit suite.
Section 14 was not rerun, and it does not measure this slice.
Later on December 7, after recording a caller-supplied mode profile and
reference group, and checking static balance against a supplied support
polygon, the same two commands each passed **164 of 164** tests. The main
binary ran 143 of them. The new test covers a center inside a triangle, a
point on an edge, a vertex, a point outside, a two-point support and a
collinear polygon that stay unchecked, a non-finite center, a level-2 request
whose balance passes and whose unchecked count is the two mechanical holes, a
level-2 balance failure that rejects the candidate, and a level-1 request that
ignores that failure. Assertions in the existing wall test cover an empty
reference group left unchecked, a group of three objects whose exact precedent
count is 2, a mode change that keeps the group, and a rejected group that
contains zero or a repeated identifier. No new numeric hypothesis was added.
Alexander's criterion is a published geometric predicate. That count is the
unit suite. Section 14 was not rerun, and it does not measure this slice.
Later on December 7, after checking movement with the extrapolated center of
mass and fitting a metabolic slope to the supplied pairs, the same two
commands each passed **165 of 165** tests. The main binary ran 144 of them.
The new test covers a body at rest inside the support polygon, a velocity
that carries the extrapolated center outside it, a short support that stays
unchecked, a non-positive eigenfrequency, a level-2 claim whose score is the
limb-load score of 0.5, a movement failure that rejects the candidate, a
request of 3 that has checked level 2 and does not pass, and a log-linear
slope of 0.5 on the pairs (1, 1), (4, 2), and (16, 4). One repeated mass
stays unchecked. No new numeric hypothesis was added. The eigenfrequency is
caller-supplied. The exponent is computed from the pairs. That count is the
unit suite. Section 14 was not rerun, and it does not measure this slice.
Later on December 7, after sampling walks from caller-recorded seeds on the
explorer stream, the same two commands each passed **166 of 166** tests. The
main binary ran 145 of them. The new test covers a replay of the same paths,
a draw on another component that does not shift the explorer stream, a missing
sample count that draws nothing, a step cap at half the product, a cap of zero
that starts no walk, a hard wall that stops the walk at that object, a soft
wall whose confidence sum equals the tolerance and is kept, a property fact
that is not treated as an object wall, a uniform seed choice, and a dead end.
The candidates are not stored. Novelty stays unchecked. No new numeric
hypothesis was added. That count is the unit suite. Section 14 was not rerun,
and it does not measure this slice.
Later on December 7, after scoring candidates with the keep rule and testing
only the survivors, the same two commands each passed **167 of 167** tests.
The main binary ran 146 of them. The new test covers a feasibility level that
does not match the goal, a hard wall that is not recorded, a violation equal
to the tolerance that is refuted by one disconfirming test, an unchecked
violation that is not recorded, two held-out confirming tests that support a
hypothesis, one held-out confirming test that leaves it tested, a mapping
scored at 2.25 with the connected-structure bonus empty, a proposed hypothesis
with no evidence, evidence with no hypothesis, and a hypothesis recorded for
a different goal. The critic does not accept a hypothesis and does not draw.
No new numeric hypothesis was added. That count is the unit suite. Section 14
was not rerun, and it does not measure this slice.
Later on December 7, after matching a whole piece to visible real-world
objects by the existing name rule, the same two commands each passed **168 of
168** tests. The main binary ran 147 of them. The new test covers one exact
name, a question that stays on its channel, two equal names that are held
with both candidates listed, a fictional object that is skipped, a sentence
that is not itself an object name, a normalized name below the caller
threshold, and a normalized name equal to that threshold. The call writes
nothing. Definition-and-function sense selection stays unchecked. No new
numeric hypothesis was added. That count is the unit suite. Section 14 was
not rerun, and it does not measure this slice.

### Coverage of the five December 7 rules

The main binary gained six tests. One existing usage test now reopens the sidecar.
They are not a Section 14 measurement.

- Equal values at the same distance corroborate. A farther different value
  still contests the result when its confidence exceeds the winner by more than
  the uncalibrated margin of 0.10.
- A completed comparison records a plan and a statement over the slots it read.
  The same categories leave the conclusion unchanged, a confidence-only change
  is recorded as changed, a different shared, differing, or contested set
  supersedes it, and a missing object retires it.
- An unmatched import row is held, not merged, when an existing real-world
  object shares a parent and an agreeing direct property. Name match stays the
  only automatic match.
- Unmerge restores the last active object, the edges, and the copied properties
  that still carry the merge trace. A later write on the survivor stays. A
  self-loop the merge dropped stays unrestored. A later merge that relinks an
  edge again is not walked. Replay and an allocation failure leave staged state
  unchanged.
- Usage counts live in a `{journal}.usage` sidecar. Reopening restores them.
  Replay of the journal stays byte-identical, and a pinned view does not
  observe a use as a write.

Each milestone passed the same count in Debug and ReleaseSafe:

| Milestone | Tests | Added |
| --- | ---: | ---: |
| Merge redirects and inherited comparison | 60 | |
| A: relation index, automatic compaction, provenance policy, scored lookup | 67 | 7 |
| B: duplicate detection and consolidation | 71 | 4 |
| C: goals and modes, seeded runs, conclusions and staleness | 84 | 13 |
| D: reasoning engine | 91 | 7 |
| E: interface layer | 103 | 12 |
| F: comparison in the engine and interface; two Appendix A.8 tests | 108 | 5 |
| G and H: stored conclusions in answers, use-ordered stale queue, held import conflicts, mode conformance; Section 14 runners | 126 | 18 |
| I: layout comparison models and runner | 134 | 8 |

Earlier milestones, from 11 to 53 tests, are recorded in Appendix A.8 of the paper.

### Coverage added in milestone I

- **Layout models (5 tests):**
  - The base-and-delta model matches the Kernel's rows, statistics and epochs.
  - The gapped array keeps its sentinels, order and density bounds through growth
    and shrinkage.
  - A gapped insertion slides toward the nearer empty slot.
  - Traces are deterministic, and tracing does not change what a layout lists.
  - The counting allocator tracks live and peak bytes.
- **Layout runner (2 tests):**
  - A small end-to-end run is correct, faithful to the Kernel, reproducible and
    traced, with no output-buffer growth and no compaction time charged to the
    configurations that do not compact.
  - The range rule and the decision rule give the expected verdicts.
- **Model module (1 test):** the eighth test is a block that pulls in the model
  tests. The Kernel is unchanged.

### Coverage added in milestones G and H

- **Kernel:** only the newest unused provenance record of a transaction can be
  discarded, and replay keeps identifiers dense; recorded uses order the stale
  queue behind its dependencies and are not journaled; re-evaluation follows a
  chain of conclusions in queue order and retires one whose premise was retired;
  a fictional object outside an overlay world is rejected.
- **Interface:** an answer reports the stored conclusions for its question with
  their freshness labels, never rests on a stale one, and counts a use of each;
  the import adapter holds a value that conflicts with memory or with an earlier
  row and registers provenance only for rows with an accepted write; numbers are
  compared in the form the Kernel stores them ("4.0", "4e0", and "4.00" equal a
  stored "4"); a high-stakes request that would continue a non-factual context
  asks, or falls back to the factual mode; every answer with a selected mode
  begins with the mode statement.
- **Evaluation runners (12 tests):** each runner tests its generator, its scorer
  against deliberately wrong outputs, or a small end-to-end run of its protocol.
  The isolation runner also checks that a failed actor stops a threaded run
  instead of producing a truncated one.

### Coverage added in milestones A to F

- **Relation index:** results equal row scans across epochs, unlinks, merges,
  compaction, and replay; only the requested relation is examined under an
  edge-scan budget; retired entries remain until no pinned view can read them.
- **Store policies and lookup:** automatic compaction follows commits under its
  policy and replays; the `required` policy rejects unsourced writes and unsourced
  journals; the audit reports unsourced records at the view epoch; scored lookup
  normalizes names, filters by kind, and honors view epochs and merges.
- **Consolidation:** duplicate detection blocks pairs, scores candidates, and
  charges the view budget; consolidation merges scored duplicates with
  provenance, defers chained pairs, reports rejected merges without staging their
  records, replays, and leaves the journal and store unchanged after allocation
  failures.
- **Conclusions (I8, I9):** commit requires complete, live dependency records
  whose conclusions are accepted; stale marks pass upward transitively while
  pinned views keep earlier versions; outgoing edges, removals, and property keys
  are dependencies but incoming edges are not; re-evaluation clears stale flags,
  passes changes upward, and demotes conclusions whose dependencies became
  contested; conclusions, goals, and runs roll back together and replay; replay
  rejects journals whose stale marks differ from the recomputed marks; allocation
  failures leave conclusions and the journal unchanged.
- **Goals and runs:** mode selection follows explicit selection, the parent
  context, and the factual fallback; mode changes are explicit, versioned events;
  counter streams match SplitMix64 and stay independent across components; seeded
  runs resume exactly, and the same seed gives byte-identical journals.
- **Reasoning:** overlap confidence reproduces the Section 11.28 example, rejects
  malformed input, equals exhaustive enumeration on small cases, and its interval
  brackets the exact value. A test helper replays every trace step of a deduction
  or comparison against the Kernel and requires the recorded result. Deduction
  stops at depth, path, operation, edge-scan, and time limits, and comparison at
  depth and operation limits, without concluding anything; re-evaluation reruns
  recorded plans and retires superseded or underived conclusions.
- **Interface:** Screens 1 and 2 route and hold; the queue dispatches by priority;
  the import adapter resolves names in the batch and in memory, caps confidence,
  records provenance, and holds ambiguous names, cycles, and invalid values;
  answers run end to end, including with a swapped text model; undetermined,
  contested, and comparison answers; answers use the factual mode only.
- **Appendix A.8 draft tests:** a recovered journal equals its committed prefix
  byte for byte, and a second replay leaves it unchanged; compaction and commit
  refuse without side effects when the epoch cannot advance.

### Coverage through the 60-test milestone

The tests cover the original four inheritance cases plus diamond
inheritance, multi-valued results, pinned and closed views, rollback of
properties and edges, staged cycle detection, conflict ordering, and the weak
override boundary. Journal tests exercise restart, an uncommitted tail, torn
headers and payloads, corruption, an invalid transaction, and a pre-journal
allocation failure. Tombstone tests cover pinned views, parallel edges, rollback,
cycle checks, replay, incomplete transactions, invalid tombstones, and journals
written before the tombstone field was introduced.
Graph tests cover bounded breadth and depth, path traces, shortest shared
ancestors, view isolation, cycles, and budget exhaustion.
Compaction tests check that graph results are identical before and after
compaction for pinned and new views. They also cover:

- retention and reclamation when views close, including a segment that rows still
  share
- policy selection by delta fraction, cap, and region limit, plus invalid
  policies
- incoming-neighbor reads
- replay of segment swaps across reopen
- rejection of invalid swaps and of tombstones for reclaimed edges
- an allocation-failure sweep that leaves the journal and layout unchanged

Seven kernel tests cover registered key and provenance transactions,
value validation, inheritance flags, metadata replay and incomplete tails,
rejection of malformed metadata, allocation failures, and legacy-journal
compatibility. One evaluation-harness test checks that the scorer rejects
dropped alternatives, incorrect statuses, missing shadowed values, incorrect
sources, incorrect confidence ordering, and duplicate replacements.
Five further tests cover object/relationship provenance under pinned views,
validation and rollback, compaction and replay, rejection of invalid or stripped
provenance, and recovery of an interrupted transaction containing sourced objects,
links, and removals. The allocation-failure sweep includes sourced objects
and relationships; legacy-frame checks confirm that missing evidence remains missing.
Three more tests cover world/deprecated/confidence view filters, scan-budget
exhaustion with a partial traversal, and immediate time-budget exhaustion.
Seven merge and comparison tests cover:

- redirected object, name, edge, and inheritance reads, with pinned views and
  compaction preserving results
- rejected merges (self, missing, cross-world, deprecated survivor, missing
  evidence, relink cycles, writes to merged objects) that leave staged state
  unchanged
- merged values that stay contested until a later direct write supersedes them
- supersession across write order and chained merges
- replay after reopening, and rejection of crafted merge journals without
  modifying the file
- an allocation-failure sweep for merges
- inherited comparison categories, traces, pinned epochs, confidence floors, and
  budgets

### Code reviews and fault injection

A review of the first merge implementation found that replay accepted crafted
relinks that removed provenance, changed confidence, or added a self-loop that
`mergeObject` would drop. It also found that comparison could finish after its
time deadline. Replay now accepts only an exact, single copy of an edge removed
in the same transaction. The crafted-journal test covers those cases plus a
duplicated relink and a relink of an edge removed earlier.

After milestone E, a code review found two defects in the interface layer, and
both are fixed with regression tests. First, a contested answer kept the
Reasoning Engine's statement, which names one of the alternatives; a contested
answer now has no statement. Second, a write that the Kernel refused (an is-a
cycle or an invalid value) was recorded before its outcome was known, so a repeat
in the same batch was skipped or counted as existing; a repeat now gets the
outcome of its first occurrence. A code review of milestone F (comparison in the
engine and interface, and the new tests) reported no issues.

For fault injection, one deliberate fault at a time was written into the source,
the full suite was run, and the source was restored. Each fault below made at
least one test fail at run time rather than at compile time:

- compaction (3): reclamation that ignores pinned views, merged rows that keep
  tombstoned edges, and replay that skips the edge-count check on swaps
- merges (6): removing each of the five replay rules above in turn, and removing
  the comparison deadline check
- reasoning, milestone D (3): removing key-slot dependencies, checking
  re-evaluated elements in one direction only, and attributing a budget stop
  without the operation snapshot
- interface, milestone E (8): removing the hold threshold, the import confidence
  cap, the factual world restriction, adapter tie detection, or answer tie
  detection, and reintroducing the two reviewed defects (three variants)
- milestone F (13): skipping the second lineage, dropping the comparison step or
  its sources, comparing an object with itself, rereading shared ancestors,
  answering an incomplete comparison, sending a self-comparison to the engine,
  treating a comparison as a deduction, removing the length guard of the "how
  does" form, swapping the one-sided categories in the text, keeping a torn tail
  during recovery, and letting compaction or commit wrap the epoch

The existing torn-tail test did not catch the torn-tail fault. The new
byte-for-byte recovery test and an older interrupted-provenance recovery test
did. Milestones A to C had no separate fault-injection pass.

In milestone G, a code review found two defects, and both are fixed with
regression tests. The import adapter compared number and quantity values as raw
text, so "4.0" and a stored "4" looked different; it now compares the form the
Kernel stores. The stale queue was ordered in quadratic time and ignored the
view's time budget; it is now ordered with a priority queue over ready entries and
checks the budget. Designing the staleness evaluation exposed a third gap:
re-evaluation retired every conclusion that rested on another conclusion as
superseded, and a retired premise could leave a dependent conclusion current. A
chained conclusion is now rerun in queue order and retired when its premise is
retired. Fault injection caught every milestone G mutation: 3 for the import
fixes, 6 for usage ordering (after one test was strengthened so that only the
dependency rule could keep an entry behind its premise), 5 for the review fixes,
and 3 for the chain fix. The evaluation runners of milestones H and I had their
own fault-injection passes, listed under each evaluation in the Section 14 section.

These are unit tests on small synthetic cases. They do not establish physical
power-loss durability, concurrent-reader safety, calibrated settings, or
real-world accuracy, and passing them is not the Phase 1 evaluation of Section 14.
The weak-override margin remains fixed at 0.10 and uncalibrated. Equal values
are corroboration, not an override. A weak override is a farther different
value whose confidence exceeds the winner by more than that margin, and it
makes a deduction contested rather than selecting a value.

## Not yet implemented, and known limits

Within Phase 1:

- **Layout decision.** The layout comparison of Section 14 has run, and its
  decision rule was not met (see [Layout comparison](#layout-comparison)). The
  gapped array exists only as an in-process model and is not integrated into the
  Kernel. The memory access traces have been recorded but not fed to a DRAM
  simulator, and the comparison ran on one workstation that was not isolated.
  The author kept this layout and deferred rework until post-build calibration.
- Calibration. Every threshold and weight is a fixed, uncalibrated setting: the
  compaction policy, duplicate weights, name-match scores, Screen and rule-model
  confidences, the hold threshold, the import confidence cap and match threshold,
  and the weak-override margin of 0.10.
- Global I2 enforcement. The `required` provenance policy enforces it, but the
  default policy keeps legacy writes and journals readable; legacy data is not
  migrated, and existing key definitions cannot be changed.
- Closed. Exact or normalized name is the only automatic match. An unmatched
  row is held, not merged, when an existing real-world object shares a parent
  and an agreeing direct property. No new cutoff was added. Unmerge restores
  the recorded pre-merge object, the edges, and the copied properties that
  still carry the trace. Later writes of another origin stay on the survivor.
  A self-loop the merge dropped stays unrestored. A later merge that relinks an
  edge again is not walked. Duplicate scores stay uncalibrated.
- Closed. Usage counts live in a `{journal}.usage` sidecar. Journal replay
  stays byte-identical, and a pinned view does not observe a use as a write.
- Closed. A completed comparison records a plan and a statement over the slots
  it read, and re-evaluation reruns that comparison. The same categories leave
  the conclusion unchanged. A confidence-only change is recorded as changed. A
  different shared, differing, or contested set supersedes it. A missing object
  retires it. The displayed answer statement and confidence stay empty.
- Mode selection uses caller-supplied real-world and high-stakes flags; the
  system does not infer either from the request text (Phase 2).
- The rule text model understands four English question forms and splits a
  comparison at the first "and", "with", or "to"; it is a placeholder, not a
  learned model.
- Rollback returns the object, edge, provenance, goal, conclusion, observation,
  derived-quantity, derived-label, hypothesis-evidence, wall-challenge, world-rule, and
  transaction identifiers reserved by that transaction. A run identifier issued
  by `startRun` stays issued, because the caller holds the run.
- The store is single-writer and in-process, with no internal locking. The view
  isolation evaluation serializes Kernel calls one primitive at a time; parallel
  execution inside the Kernel and physical power-loss durability are not
  established.

The first four Phase 2 slices are in the kernel and covered by unit tests. They
are not part of the frozen Section 14 measurements. Wall challenges are recorded.
An overlay edge into the base graph is a reference and does not copy the overlay
into that graph. A world rule grades a fact or waives a named check and stores
the reason. Feasibility level 0, the pass-or-fail blend check, the exact
precedent count, and the proportion share are implemented. A fully specified
proportion check also stores a linear fall score: 1 on the observed range and
0 at the widened feet. That line is an author hypothesis. A derived ratio
stores the delta-method standard error, and a conclusion that names it is
marked when the center moves by more than twice the previous spread. Twice is
an author hypothesis recorded on December 7, 2026. Feasibility level 1 is
claimed from supplied proportion checks. The geometric scale, limb load, and
head-mass share are computed. Together with static balance and movement they
claim level 2 when each one passes. Levels 3 and 4 stay unclaimed. A stored ratio check marks a conclusion when its inside,
outside, or unchecked result changes. A derived label records the stated group and its summary. Large and heavy read different dimensions, and no word is assigned. A conclusion that names a label is marked when the recorded distribution changes. `decompose` reads each parent's direct parts and the quantity observations on those parts. A part of a part is not included. The call writes nothing. Functions, modality layers, and slots stay unchecked. `neighborsLimited` keeps at most the supplied limit of the newest visible edges and does not examine entries after that limit is filled. A limit of 0 reads every visible edge. A hidden entry examined before the limit is filled still counts as an edge scan. Results stay in edge-identifier order. The call writes nothing. `pathBetween` follows the caller-supplied relationship types outward and returns the traced path when the target is reached within the caller length. The same object is a path of length 0. A finished search that misses the target returns an empty path. The call writes nothing. `extractSubgraph` reads the bounded region around the caller seeds. Each seed is walked with the caller relationship types, length, and breadth. An object already reached keeps the first walk. The call writes nothing. A
candidate is kept when no hard wall applies, its violation score is at or
below the tolerance recorded on the goal, and its feasibility score is at or
above the minimum recorded on the goal. Exact equality keeps. A missing
tolerance or minimum leaves that gate unchecked. A failed check rejects the
candidate, and a balance hole stays unchecked. Level 0 has no score, so the
minimum is not applied. Precedent count is not an input. No new
numeric hypothesis was added. A mode profile records only caller-supplied
settings and does not assign defaults to a mode. An empty reference group
stays unchecked. Static balance uses the support polygon when positions are
supplied. Movement uses the extrapolated center of mass, and the caller
supplies the eigenfrequency. A missing movement check stays a hole. Level 2
is claimed only when the proportion checks, limb load, head-mass share,
balance, and movement all pass. A metabolic slope is fitted to the supplied
pairs and does not claim level 3, because the similar-mass comparison is not
specified. No new numeric hypothesis was added. A mapped relation scores at
weight 1, and a matched attribute uses the lower weight recorded on the goal.
The connected-structure bonus stays unchecked. The Explorer samples walks on
visible outgoing edges. The jump length, the sample count, and the
explore-budget share are recorded on the goal and have no defaults. A missing
sample count or jump length draws nothing. A recorded share caps the edge
steps at the floor of that share times the sample count times the jump length.
A missing share leaves that cap unchecked. A caller-supplied hard wall stops
the walk at that object and the candidate is not kept. Soft walls use the
existing violation sum. Novelty stays unchecked. The blend slot scheme is not
specified, so relational plausibility stays unchecked. A candidate is not
stored. No new numeric hypothesis was added. The Critic scores each candidate
with the keep rule and tests only a survivor. Novelty stays unchecked.
Plausibility is scored only when the caller supplies relation matches, and
that score does not decide survival. A survivor is stored only when the
caller supplies a proposed hypothesis. Caller-supplied evidence is recorded
and the hypothesis is advanced at most twice. Acceptance stays on the kernel.
The call draws no stream and writes no object, edge, or observation. No new
numeric hypothesis was added. Screen 3 matches the whole piece to visible
real-world objects by the existing name rule. One top score at or above the
caller threshold is recorded. Where that score is a tie at or above the
threshold, exactly one candidate is assigned when one recorded is-a link,
one shared direct parent, or one part-of, similar-to, or causes link reaches
another sense this item already assigned. None, or more than one, leaves the
tie held and lists the candidates. A score below the threshold stays held,
and the structural step does not raise it. The recorded confidence stays the
name score. The subject area stays unchecked. The call writes nothing. No new
numeric hypothesis was added. A label is another name of the same object. An exact
label scores 1.0 and a normalized label scores 0.9. An omitted label list
keeps the labels already recorded. An empty list records none. A blank label,
or the same language and text twice, is rejected and writes nothing. A later
change of the primary name keeps the labels. The label of a merged object
names its survivor, and unmerge restores the labeled object. A pinned view
does not see a label recorded later. An object access count records the
number of retrievals and the view epoch of the latest one. It is not a
journal frame, a pinned view does not observe it as a write, and a hidden
object is not counted. A use of a merged object counts the survivor. Recording a use does not choose a working set. An explicit question keeps a
caller-supplied number of visible objects by one fixed policy: the latest
access epoch, or the access count. The two policies are not blended, and
neither is a kernel default. A tie keeps the smaller identifier. A hidden
object is not a resident. A merged identifier is the survivor, once. The
call writes nothing and does not choose a storage engine. No new numeric
hypothesis was added. `inferMode` adopts a supplied mode only together with
its confidence. An explicit instruction still wins. A confidence below a
caller-supplied bound is low, and that bound has no default. A low or
incomplete proposal does not replace a clear enclosing context. A proposal
that disagrees with that context asks, or uses the factual mode when the
user cannot be asked. The same rule covers a non-factual proposal for a
real-world request and any proposal on a high-stakes request with no
enclosing context. `selectMode` stays explicit selection. The intent step
does not read the request text and does not contain a learned classifier.
No new numeric hypothesis was added. A derived label records the
caller-supplied reference group and the existing summary of that group: the
arithmetic mean, the sample standard deviation, and the minimum and maximum.
It is recomputed when those observations change. A pinned view keeps the
older summary. An empty group, a repeated member, or a group with no
observations writes nothing. No descriptive word is assigned, because no
boundary is specified. Large reads a caller-supplied size key. Heavy reads
a caller-supplied density key of a different dimension. A size distribution
is not returned for heavy. Small, fast, and any other word stay unchecked.
The call writes nothing. A comparison of two objects uses the other center
as its cutoff. The left center is greater only when it is strictly above
the right center. Equality is not greater. A reference group stays a
perspective and still assigns no word. A what-if with no accepted theory
draws one empirical observation, marks it simulated, and does not store it.
An accepted theory has no stated draw, so that call writes nothing and does
not move the stream. The subject area stays unchecked. A conclusion that
names a label is marked when the recorded distribution changes. No word is
assigned. `decompose` reads the direct parts of a parent. A part is the source
of a visible part-of link whose target is the parent. A part of a part is not
included. Another relation is not a part. Each part lists every visible
quantity observation on it, in identifier order, with every condition included
and no summary. A quantity recorded on the parent is not listed as a part of
that parent. Duplicate part-of links from the same part count once, and the
kept link is the lowest identifier. A missing parent returns
`error.ObjectNotFound`. A parent in a hidden world returns `error.WorldHidden`.
A hidden part is skipped. A pinned view keeps the parts and observations it
already saw. A later unlink is invisible to a view opened before it. A
fictional part is visible only when the view can see its world. The call uses
one operation and writes nothing. Functions are not a stored relation and
modality layers are not stored, so neither is read. Slots are not assigned.
No word is assigned. No new numeric hypothesis was added. Debug and
ReleaseSafe each passed 183 of 183 tests, 162 of them in the main binary.
That count is the unit suite.
Section 14 was not rerun. On December 8, after a neighbor read stops once its limit is filled, the same two commands each passed 184 of 184 tests, 163 of them in the main binary. That count is the unit suite. Section 14 was not rerun. A limit of 0 reads every visible edge. A positive limit keeps at most that many of the newest visible edges and does not examine entries after the limit is filled. A hidden entry examined before the limit is filled still counts as an edge scan. Results stay in edge-identifier order. The unlimited neighbor read is unchanged. A missing object returns an empty list. The call writes nothing. No new numeric hypothesis was added. On December 8, after finding a path between two objects within a caller length, the same two commands each passed 185 of 185 tests, 164 of them in the main binary. That count is the unit suite. Section 14 was not rerun. The path follows the caller-supplied relationship types outward and is the path bounded traversal records. The same visible object is a path of length 0 and is not expanded. A finished search that does not reach the target returns an empty path. A stopped search reports the budget and includes the path only when the target was already reached. A missing endpoint returns ObjectNotFound. A hidden world returns WorldHidden. A deprecated endpoint returns DeprecatedHidden. A pinned view keeps the links it already saw. The call writes nothing. No new numeric hypothesis was added. On December 8, after reading the bounded region around one or more seeds, the same two commands each passed 186 of 186 tests, 165 of them in the main binary. That count is the unit suite. Section 14 was not rerun. Each seed is a bounded traversal with the caller relationship types, length, and breadth. An object already reached keeps the walk that reached it first. A repeated seed is not walked again. An empty seed list returns an empty region. A stopped search keeps the region reached, includes the seed whose walk stopped, and does not start a later seed. A missing seed returns ObjectNotFound. A hidden world returns WorldHidden. A deprecated seed returns DeprecatedHidden. A pinned view keeps the links it already saw. The call writes nothing. No new numeric hypothesis was added. Still unbuilt, and assigned by Section 11.29 to
Phase 2 or 3: a learned classifier for mode inference; learned routing and
text models; and image and audio input. A graded coherence score, precedent similarity, and a derived
confidence formula remain unspecified.

## Journal

`KernelStore.openDurable(allocator, directory, path)` opens or creates a journal,
holds an exclusive file lock, and replays committed transactions. Commit writes
checksummed frames between a begin and a commit frame (provenance, object, edge,
key-definition, unit-conversion, observation, derived-quantity, property, goal, run, then conclusion, hypothesis-evidence, and wall-challenge frames in call order, then world-rule,
derived-label, and stale-mark records; segment swaps are their own transactions) and syncs the
file before publishing changes. A wall-challenge frame is written in that call
order, so replay stages the challenge a reopened hypothesis names before the
conclusion frame. World rules follow those frames. Derived labels follow world rules and precede stale marks. Recovery discards an incomplete final transaction;
checksum failures and invalid complete frames are reported as errors. If writing
or syncing fails, the store requires reopening before further use, since the
commit's durability may be uncertain.

Checksums detect accidental corruption, not tampering. The existing `init()` and
the demo remain in-memory only. Durability depends on the operating system and
filesystem honoring file synchronization; directory-entry durability and
concurrent reader safety are not yet established. Segments are rebuilt in memory
by replaying the journal; they are not written as separate files. Use counts
are not journal frames. A durable store keeps them in `{journal}.usage`
(header `SMU1`) and reloads them on open. Replay of the journal stays
byte-identical. Object access counts live in `{journal}.object-usage`
(header `SMO1`). `recordObjectUse` counts one retrieval of a visible object
and stores the view epoch. A hidden object is not counted. A merged
identifier counts the survivor. Recording a use does not choose a working
set. `selectWorkingSet` reports who would stay under a caller-supplied
capacity and one named fixed policy, least recently used or least frequently
used. It does not move objects and it does not write the journal.

## Registered properties and provenance

`registerKey(tx, definition)` registers a key's `value_type`, `cardinality`, and
`inherited` flag. Supported scalar types are text, finite `f64` numbers, Boolean
strings (`true` or `false`), enumerated strings, and quantity magnitudes with
required dimension and unit labels. Enumeration definitions specify their
allowed values. Numeric spellings are normalized so equivalent inputs such as
`1.00` and `1e0` do not create a false conflict. Numbers have `f64` precision,
not arbitrary precision. A quantity key still stores one magnitude string as a
property. Repeated observations, unit conversion, summaries, and derived ratios
are a separate record, described below. An uncertainty interval on an observation is not
implemented.

`registerProvenance(tx, source, detail)` returns an evidence identifier.
`setRegisteredProperty(tx, object, key, value, confidence, metadata)` requires
an existing owner, a registered key, and a valid provenance identifier, all
either committed or staged in that transaction. Supplying a nonempty
`metadata.exception_reason` marks an explicit exception. A provenance record
documents a source assertion; it does not establish that the source is true.

`resolveRegisteredInheritance(view, object, key)` obtains cardinality and
inheritance behavior from the definition. A non-inherited key reads only the
object itself and costs one operation. Effective and shadowed values include
provenance identifiers and exception reasons. `getKeyDefinition` and
`getProvenance` are epoch-pinned, budgeted reads. Definitions, evidence records,
and properties share commit, rollback, and durable replay.

Definitions are immutable. Registering an already-used legacy key is rejected
rather than silently reinterpreting existing data. Legacy property APIs and
journals still work for unregistered keys, with absent metadata left absent;
they cannot bypass the requirements of a registered key. Likewise, the legacy
inheritance API rejects a cardinality that disagrees with a visible registered
definition.

## Object and relationship provenance

`putObjectWithProvenance`, `linkWithProvenance`, and `unlinkWithProvenance` take
an explicit provenance identifier from `registerProvenance`. The evidence must
be committed or staged in the same transaction. The sourced link API also
requires both endpoint objects to exist. Confidence validation and is-a cycle
checks still apply.

Object versions and edge records expose their `provenance` reference through
the existing view-based reads. A pinned view keeps the earlier object version
and its earlier evidence. Both neighbor indexes and compacted segments preserve
edge provenance. A removal records its own evidence on the tombstone rather
than implicitly copying the original assertion's source; the journal retains
that record even when compaction drops it from live rows.

The legacy object API cannot strip provenance from an already-sourced object,
and a sourced relationship cannot be removed by a provenance-free `unlink`.
Replay applies the same validation and rejects unknown references or attempts
to remove required evidence without modifying the invalid journal.

Compatibility remains explicit under the default `legacy_compatible` policy:
legacy APIs can still create new records without provenance, and old journals do
not receive invented sources. The `required` policy (see Store policies below)
rejects such writes and journals; legacy data and callers are not migrated.
Provenance is a record of an assertion, not proof of its real-world accuracy.
The demo now reads and prints the object source, relationship source, and view
epoch from a committed synthetic example.

## Merges and inherited comparison

`mergeObject(tx, duplicate, survivor)` and `mergeObjectWithProvenance(tx,
duplicate, survivor, provenance)` stage a merge. Merges are explicit calls or
are made by consolidation (see Duplicate detection and consolidation). Within the
transaction, the merge:

- writes a new version of the duplicate with `merged` status and
  `redirect_to = survivor`
- tombstones each visible edge of the duplicate and relinks it to the survivor
  as a new edge whose `merged_from` names the original. The new edge keeps the
  relation, strength, confidence, and assertion provenance. Edges that would
  become self-loops are dropped; parallel edges are kept.
- copies every committed and staged property record of the duplicate to the
  survivor, setting `merged_from` to the original owner or keeping an existing
  origin from an earlier merge

It returns a `MergeReport` with the numbers of tombstoned, relinked, and dropped
edges and of copied properties.

The survivor must exist, be active, and share the duplicate's world and
fictional setting. A self-merge is rejected. Merged objects are terminal: later
writes, links, properties, and merges involving them return `ObjectMerged`. An
is-a cycle created by relinking rejects the whole merge. If the duplicate or any
of its edges carries provenance, removal evidence is required through
`mergeObjectWithProvenance`. A failed merge leaves staged state unchanged.
`putObjectWithOptions` cannot set merged status directly and returns
`RedirectRequired`.

Object reads, name lookup, neighbor reads, traversal, ancestors, property reads,
comparison, and inheritance resolve a merged ID to its survivor. This is the
paper's `RESOLVE_REDIRECT` (I4). Merges relink edges immediately, and commit and
replay reject any merged object that still has a live edge. Visible edges
therefore never point at a merged object, so only the requested IDs need
resolution. Name lookup returns the survivor once. Views opened before the merge
keep the earlier objects and edges, and compaction preserves `merged_from`.

Copied property values keep their origin. For a single-valued key, a copied value
and the survivor's own value at the same distance are contested when they
disagree; nothing picks one silently. A later direct write on the survivor
supersedes values from the merged origin, whether committed after the merge or
written later in the same transaction. Multi-valued keys combine values and list
each origin separately. `getProperty` remains a raw read of the newest record
and can return a copy with `merged_from`.

Replay validates merges with the same rules as staging. A relinked edge must be
the only, exact copy of an edge tombstoned in the same transaction. Only merged
endpoints may change, and the copy cannot be a self-loop. Invalid merge journals
are rejected without modifying the file.

`compareInherited(view, left, right)` implements `COMPARE_OBJECTS` over
inherited values (I5). It resolves every key visible on either object or its
ancestors for both objects under the same view. It returns the view epoch and
one entry per key, sorted by key. Each entry keeps both resolved results,
including the source, distance, confidence, provenance, and merge origin of each
value. The category of each entry is:

- `shared`: neither side is contested and both resolve to the same set of values
- `different`: both sides resolve, without contest, to different value sets
- `contested`: either side is contested
- `left_only` or `right_only`: the key resolves on one side only

The paper's `only_a` set corresponds to the `different`, `contested`, and
`left_only` entries; `only_b` corresponds to `different`, `contested`, and
`right_only`. A registered non-inherited key is compared only on the objects
themselves. Unregistered keys are compared as single-valued and inherited. The
older `compareObjects` still compares directly stored keys only. The Reasoning
Engine's `compare` and the interface's comparison questions call
`compareInherited`.

`unmergeObject` restores the recorded pre-merge state one level. The duplicate
becomes active again only as an exact restoration of its last active version.
Edges and copied properties move back only while they still carry that merge's
trace. A later write of another origin stays on the survivor. History stays
append-only. A self-loop the merge dropped has no live trace and stays
unrestored. A later merge that relinks an edge again is not walked back.
Writing to an identifier that is still merged returns `error.ObjectMerged`.

Known limits: duplicate scores are uncalibrated. A merge copies every historical
property record, so storage grows with history. Parallel relinked edges are not
deduplicated. Unmerge does not walk a chain of merges.

## Edge layout and compaction

Each object has an outgoing row (edges where it is the source) and an incoming row
(edges where it is the target). Each row has a base run in an immutable segment
and a delta block of newer records, which can be additions or tombstones. Reads
apply the delta from newest to oldest, then the base, skipping hidden edges, and
return edges in identifier order. An edge directory maps each edge identifier to
its record and hidden state.

`compactStep(policy)` merges rows whose delta has more records than
`policy.delta_cap` or more than `policy.delta_fraction` times its base length.
It compacts at most `policy.max_rows` rows, chosen in object-identifier order,
and returns `null` when no row qualifies. `CompactionPolicy` has no defaults,
because the values are not calibrated. Tombstones and the edges they hide are
dropped from the new base rows.

The swap is a journaled Kernel transaction. It is written and synced before it
is applied, and it advances the epoch. This differs from the Appendix A.5 draft,
which frees old segments immediately. Each row keeps versioned pointers, so a view
opened before the swap keeps reading the old base and delta until it closes.
`closeView` then reclaims row versions that no open view pins and frees segments
that no row references. `layoutStats()` reports segments, segment records,
retained row versions, and delta records.

Known limits:

- Compaction rewrites only the selected rows into a fresh segment. Rows that were
  not rewritten still point to the older segment, so that segment stays allocated
  with its dead records until every row leaves it.
- After compaction reclaims an edge, `unlink` of that edge returns
  `EdgeNotFound` rather than `EdgeAlreadyUnlinked`. A journaled tombstone for a
  reclaimed edge is rejected as an invalid journal.
- Compaction runs when `compactStep` is called, after each commit when automatic
  compaction is enabled, or after consolidation when it is given a policy. It
  requires no active transaction and returns `RecoveryRequired` after a failed
  journal write.

## Views, graph filtering, and budgets

`openViewWithOptions(ViewOptions)` opens a pinned epoch with a confidence floor,
optional visible worlds, deprecated-object policy, and independent operation,
edge-scan, and elapsed-time budgets. World 0 (the base graph) is always visible;
when `visible_worlds` is non-null, overlay objects are visible only for listed
world IDs. An edge from an overlay object to a base-graph object is stored as a
reference. Inheritance follows it and reads the base property. A property written
on the overlay is not written onto the base object. An edge from the base graph
to an overlay is an ordinary edge, and a view that cannot see the overlay hides
it. Two different overlay worlds do not share an edge. The world list is copied
when the view opens. Deprecated objects are
hidden by default and can be requested with `include_deprecated`. `putObjectWithOptions`
sets an object's world, fictional flag, and status. Merged status cannot be set
there and returns `RedirectRequired`; merges go through `mergeObject`.
`putLabels` records extra labels on an existing object. Each label has a
language and a text, both supplied by the caller. The text is another name of
the same object. Omitting the label list on `putObject` keeps the labels
already recorded. An empty list records none. A blank label, or the same
language and text twice, returns `InvalidObjectLabel` and writes nothing.

The confidence floor is inclusive and applies to object confidence, relationship
confidence, and property confidence. A relationship is visible only when both
endpoints are visible. Reads of a hidden object report the applicable visibility
error; neighbor lists omit hidden edges and direct property lookup omits
below-floor values. The existing `openView` and `openViewWithBudget` entry points
remain as convenience wrappers with all worlds visible and a zero confidence
floor.

`openViewWithBudget` sets an operation budget; `remainingBudget` reads the
authoritative value for the view. `remainingEdgeScans` reports the other
independent counter; `remainingTimeBudget` reports remaining nanoseconds when a
time limit was set. Direct read primitives consume one operation per call.
Traversal, ancestor lookup, and inheritance consume one operation per expanded
node. Shared-ancestor lookup and inherited comparison expand each side
separately; comparison also checks the time deadline between value comparisons
and before returning. Each edge record
examined in the selected outgoing or incoming row consumes one edge-scan unit,
including tombstones and records later hidden by filters. A monotonic elapsed-time
deadline is checked at reads, expansions, and edge scans. Copied view handles
share the store's authoritative counters and policy.

`neighbors` lists outgoing edges. `neighborsDirected(view, object, relation,
direction)` reads either the outgoing or the incoming index. A relation filter
reads the relation index described below.

`traverse` follows the specified relation types, limiting depth and the number of
nodes admitted per level. Its nodes contain parent indices and edge IDs that
represent paths. An empty relation set follows no edges. On operation, edge-scan,
or time exhaustion it returns the available partial traversal with
`budget_exhausted` status and identifies the exhausted resource. Neighbor,
ancestor, shared-ancestor, inheritance, and comparison calls return an error on exhaustion
rather than an incomplete result. Time and scan budgets bound these operations,
not total memory or allocation cost.

## Store policies, relation index, and scored lookup

`KernelStore.initWithOptions(allocator, StoreOptions)` and
`openDurableWithOptions` accept two store policies:

- `provenance_policy` is `legacy_compatible` (the default) or `required`. Under
  `required`, objects, relationships, removals, merges, and properties without
  provenance are rejected at staging. Replay fails with `error.ProvenanceRequired`
  at the first committed record without provenance and leaves the journal
  unchanged; legacy journals are not migrated.
- `auto_compaction`, when set (or later through `setAutoCompaction`), runs one
  compaction step under that policy after every successful commit, the trigger
  described in Section 11.27. `last_auto_compaction` records the outcome as
  `disabled`, `not_needed`, `compacted`, or `failed`; a failed step never undoes
  the commit.

`auditProvenance(view)` reports I2 coverage at the view's epoch: the object
versions, live relationships, and property records committed by then, and which
of them lack provenance. View filters do not apply to the audit.

The relation index maps each object, relation, and direction to its edges in
identifier order, each with the epoch of its removal if it was unlinked.
Relation-filtered neighbor reads, ancestor expansion, and traversal use it, so they
examine only the requested relations; each entry examined costs one edge-scan
unit. Retired entries are reclaimed once no open view can read them, and
`relationIndexStats()` reports keys, entries, and retired entries.

`lookupByNameScored(view, name, LookupOptions)` is `LOOKUP_BY_NAME` with match
scores. Candidates are checked against the name and the labels each object had
at the view's epoch. An exact name or label scores 1.0, and a name equal after normalization (ASCII
lowercase, with runs of whitespace, `_`, and `-` collapsed to one space) scores
0.9. Merged names alias their survivor. An optional `kind` keeps only objects
that have that object as a proper is-a ancestor, and `exact_only` disables
normalized matches. Results are ordered by score, then identifier. The scores are
fixed and uncalibrated.

## Duplicate detection and consolidation

`findDuplicates(view, region, DuplicateSettings)` is the detection half of
`CONSOLIDATE_STEP`. It considers only pairs in the region with equal non-empty
normalized names, the same world and fictional flag, active status, and no is-a
path between them. Each remaining pair is scored as

```
name_weight * name score
+ parent_weight * overlap of direct is-a parents (Jaccard)
+ property_weight * agreeing fraction of shared direct keys
- conflict_penalty * conflicting keys
```

and pairs below `min_score` are not reported. The survivor is the object with
the higher confidence, then the lower identifier. Directly stored keys are
resolved at distance zero under the inheritance rules, so a contested key or
different single-valued values count as a conflict; inherited values are not
compared. The view budget is charged once per call, once per ancestor expansion,
and once per scored pair. `DuplicateSettings` has no defaults, and its weights
are uncalibrated.

`consolidateRegion(region, settings, ConsolidationOptions)` finds candidates
under an internal view at the current epoch and merges them in one transaction.
Each merge gets a provenance record with source `smos:consolidate` that states
its scores. Within one step, an object merged away is not used again and a
survivor is not merged away; the remaining candidates are reported as deferred
(`MergeDeferred`) for a later step. A rejected merge leaves no staged records and
is reported with its error. When a compaction policy is given, one compaction
step follows the commit; its failure is reported and does not undo the merges.

## Quantities and samples

`registerUnitConversion(tx, conversion)` records one direction within a
dimension. The factor multiplies a magnitude in `from_unit` to obtain
`to_unit`. The opposite direction is a separate record. The factor must be
finite and greater than zero, and the two units must differ. A duplicate triple
returns `error.UnitConversionExists`.

`recordObservation(tx, input)` journals one observation of a registered quantity
key. The magnitude is stored in the key's unit. A reported unit that matches
the key is kept as given. Any other unit requires a conversion registered in
this transaction or an earlier one, into the key's unit; the Kernel does not
invert a factor. The record keeps the reported magnitude and unit. Conditions
are trimmed, and an empty condition is the unrestricted series. The method and
a provenance identifier are required under every provenance policy. A non-finite
magnitude, a non-quantity key, a missing key, and a missing object are rejected.
A live write to an object already staged as merged returns `error.ObjectMerged`.
Rollback returns the observation identifier. Replay accepts an observation
recorded before a merge in the same transaction.

`quantitySummary(view, object, key, conditions)` reads the visible series at the
view's epoch, at or above its confidence floor, including observations whose
object resolves to the requested object through a merge. The center is the
arithmetic mean. The spread is the sample standard deviation with Bessel's
correction, and it is zero when fewer than two observations are visible. The
summary also reports the minimum, the maximum, and the count. An empty series
returns `error.NoObservations`. A hidden world, a deprecated object, or a
confidence below the floor is skipped. The requested object itself still has to
be visible.

`compareQuantity(view, left, right, key, conditions)` compares those two
summaries. The right center is the cutoff. The order is greater only when
the left center is strictly above it. Equality is not greater. An empty
side returns `error.NoObservations`. A text key returns `error.NotAQuantity`.
A missing key returns `error.UnregisteredPropertyKey`. Conditions stay on
their own series, so an adult observation does not enter the unrestricted
comparison. A greater mass does not decide the density order. A pinned view
keeps the older centers. The call does not consult a reference group, does
not store a word, and writes nothing.

`sampleQuantity(view, run, component, object, key, conditions)` is `SAMPLE`. It
draws a discrete uniform index over that same visible series with the run's
seeded stream, and it returns the observation identifier, the magnitude, the
key's unit and dimension, and the stream position. The draw is not an
observation and nothing is journaled. The new stream position survives a
restart only when the caller `recordRun`s it. An empty series returns
`error.NoObservations` and does not advance the stream. The same seed and series
reproduce the draw.

`drawWhatIf(view, run, component, object, key, conditions, theory)` is the
what-if of Section 11.23. A null theory, or a hypothesis that is not
accepted, uses that same empirical draw. The result is marked simulated and
is not an observation. Nothing is journaled. An empty series returns
`error.NoObservations` and does not advance the stream. An accepted theory
returns `error.UncheckedTheoryDraw` and does not advance the stream, because
no draw from a theory is specified. A named record that is not a hypothesis
returns `error.NotAHypothesis`. A missing identifier returns
`error.ConclusionNotFound`. A pinned view keeps the series it already saw.

`recordDerivedQuantity(tx, input)` stores the ratio of two series. Each side
names an object, a registered quantity key, and conditions. The two keys must
share a dimension string. The magnitude is the arithmetic mean of the left
series divided by the arithmetic mean of the right series after the right mean
is converted into the left key's unit. The Kernel does not invert a factor. The
spread is the delta-method standard error of that ratio. The variance of each
mean is the Bessel sample variance divided by the count, and it is zero when
the side has fewer than two observations. The two series are treated as
independent. The absolute form stays finite when the numerator mean is zero.
The result key is a registered quantity key; its dimension and unit are stored as
labels and are not computed from the inputs. The record keeps each side's
observation identifiers and count. Confidence stays the caller's value. The
specification also names sample count, spread, and trust in the source, and it
gives no combination weights, so the kernel leaves the caller's confidence in
place. The method and a provenance identifier are required under every
provenance policy. An empty series returns `error.NoObservations`. A zero or
non-finite divisor or quotient returns `error.InvalidMagnitude`. A missing
conversion returns `error.UnitConversionRequired`. A second record for the same
result object and key returns `error.DerivedQuantityExists`. The ratio is not
an observation and not a property.

Commit recomputes every derived quantity from the committed observations and
the observations staged in that transaction. A ratio recorded in the same
transaction is refreshed in place, so it names every observation from that
transaction. An older ratio gains one new version when its magnitude, its
spread, its input lists, or its stored ratio check change. A pinned view keeps
the older version. If a ratio can no longer be computed, the commit fails and
the caller can roll it back. Replay recomputes the journaled ratio and rejects
a journal whose magnitude, spread, or input lists differ. It also rejects a
stored ratio check whose discrete result disagrees with the snapshotted margin,
minimum size, and reference. Rollback returns the derived-quantity identifier.

`recordRatioCheck(tx, derived_id, goal_id, reference)` stores the discrete
proportion result on that ratio. The result is inside, outside, or unchecked.
Unchecked is a stored result: the goal records no margin or minimum size, or
the reference is shorter than that minimum. A null result means no check is
stored. The goal must already be committed. A goal created in the same
transaction returns `error.InvalidGoal`, because the derived frame is journaled
before the goal frame. A missing ratio returns `error.DerivedQuantityNotFound`.
A missing goal returns `error.GoalNotFound`. A non-finite reference value
returns `error.InvalidMagnitude`. The margin and minimum size are copied onto
the ratio. The same goal, snapshot, reference, and result write no new version.
A check attached to a still-pending version 1 updates that version in place.

`getDerivedQuantity(view, object, key)` returns the version committed at or
before the view's epoch. The stored magnitude, spread, and ratio-check result
are not recomputed for that view or for its confidence floor. A confidence
below the floor hides the record. A hidden or missing result object is an
error. A conclusion may name the derived quantity. At commit it is marked stale
when the new center is strictly farther than twice the previous version's
spread, or when the stored ratio-check result changes. Twice is
`quantity_change_multiple`, an author hypothesis recorded on December 7, 2026,
the integer form of the conventional normal 95 percent value 1.96. A move of
exactly that distance leaves the conclusion current when the result stays the
same, and a new version is still written when the lists, the magnitude, or the
check change. A previous spread of zero marks any nonzero move. A score-only
change that keeps the same result, including a widened foot whose score is 0,
leaves the conclusion current. No stored check leaves that center rule as the
only mark. A derived label is a separate record. A conclusion that names the label is marked when the recorded distribution changes, and no word is assigned. Section 14 was not rerun.

`recordDerivedLabel(tx, object, key, conditions, group)` records the observed
distribution of a caller-supplied reference group for one object, quantity key,
and conditions (Section 11.23). The summary is the arithmetic mean, the sample
standard deviation, and the minimum and maximum. The group is stored in caller
order and is fixed on version 1. Conditions are trimmed, and an empty condition
is the unrestricted series. The subject's own observations enter only when the
subject is a member of the group. A fictional or overlay member counts when the
caller names it. An empty group returns `error.EmptyReferenceGroup`. A zero
identifier, a repeated identifier, or two identifiers that resolve to the same
survivor returns `error.InvalidDerivedLabel`. A missing object returns
`error.ObjectNotFound`. A text key returns `error.NotAQuantity`. An unregistered
key returns `error.UnregisteredPropertyKey`. A group with no observations
returns `error.NoObservations`. A second record for the same object, key, and
conditions returns `error.DerivedLabelExists`. Each of those errors writes
nothing. No descriptive word is stored, because the specification gives no
boundary. The subject area stays unchecked.

Commit refreshes a label recorded in the same transaction in place. An older
label gains one new version when its center, spread, minimum, maximum, sample
count, or observation identifiers change. The same values write no new version.
A pinned view keeps the older summary. Replay recomputes the summary from the
staged observations and rejects a journal whose summary or identifiers differ.
A conclusion that names the label is marked when that new version changes the recorded distribution. Version 1 does not mark. A conclusion that does not name the label stays current. No descriptive word is assigned. Rollback returns the derived-label
identifier.

`getDerivedLabel(view, object, key, conditions)` returns the version committed
at or before the view's epoch. It does not recompute the summary. A hidden or
missing subject is an error.

`derivedLabelForWord(view, object, conditions, word, measures)` reads one
recorded label. Large selects `measures.size_key`. Heavy selects
`measures.density_key`. The two keys must differ, and their dimensions must
differ. The same key, or two keys of one dimension, returns
`error.MeasuresNotDistinct`. Small, fast, a blank word, and any other word
return `error.UncheckedDescriptiveWord`. A text key returns
`error.NotAQuantity`. A missing key returns `error.UnregisteredPropertyKey`.
The call returns the stored summary and does not store the word. A later
observation on the size key leaves the density label at its earlier version.
The call writes nothing.

## Goals, modes, and seeded runs

`putGoal(tx, GoalInput)` records a goal with the mode chosen by `selectMode`, and
`changeGoalMode(tx, id, mode, reason)` writes a new goal version with the reason
and an explicit source. `selectMode` is `SELECT_MODE` with explicit selection
only. `inferMode` is the separate intent step. It can adopt a mode and a
confidence supplied by the caller. An explicit instruction still wins. A
confidence below a bound the caller supplies is low, and that bound has no
default. Equality with the bound is not low. A low or incomplete proposal
does not replace a clear enclosing context. A ready proposal that names the
same mode as that context is recorded as inferred, with the supplied
confidence. A proposal that disagrees with the context asks, or uses the
factual mode when the user cannot be asked. A real-world question inside a
non-factual context stays factual even if the proposal says otherwise. A
non-factual proposal for a real-world request with no enclosing context asks
or falls back. Any proposal on a high-stakes request with no enclosing
context does the same. A high-stakes request that would continue a
non-factual context still uses the Phase 1 question. An inferred mode that
differs from its parent goal is rejected at record time, so a mode change
stays on `changeGoalMode`. The intent step does not read the request text.
On `selectMode`, an explicit instruction wins. Otherwise a subgoal keeps its parent's mode,
except that a real-world question inside a non-factual context is answered
factually, and a request that the caller marks high-stakes (medical, legal, or
safety) is not silently continued in a non-factual context: the system asks, or
uses the factual mode when it cannot ask. Otherwise the system asks, and when it
cannot ask it uses the factual mode. A request in a factual context stays
factual even when it is high-stakes, because the factual mode is already the
stricter one. `applyModeProfile(input, profile)` copies a caller-recorded
profile onto a goal input and selects that mode explicitly, with confidence 1.
Every field except the mode is optional. A tolerance, level, or minimum the
profile leaves empty stays as the input had it. An empty profile group leaves
the input's group. The profile does not assign a level, a minimum, a
tolerance, or a group to fiction, brainstorm, or factual work. The Phase 1 answer path still gives behavior only to the factual
mode: a non-factual selection is withheld, which is what the frozen mode
evaluation measures. An explicitly selected non-factual mode can be answered as
a labeled proposal when `AnswerOptions.allow_nonfactual` is set. That proposal
is not staged as knowledge. Fiction proposals keep a world list the caller
already named; otherwise, and for every brainstorm proposal, the view is the
base world only. The answer path still calls `selectMode`, so the frozen mode
evaluation is unchanged. A learned classifier that would read the request
text remains unbuilt.

`keepCandidate(view, goal, hard_wall, violation, report)` keeps a candidate
only when no hard wall applies, the violation score is at or below the goal's
`wall_tolerance`, and the feasibility score is at or above the goal's
`minimum_feasibility_score`. Both settings are recorded on the goal, and a
later version cannot change them. The specification gives them no default.
Exact equality keeps. A missing tolerance or minimum leaves that gate
unchecked and is not an error. A hard wall, a violation above the tolerance,
or a check that failed rejects the candidate even when the other gate is
unchecked. Level 0 has no score, so the recorded minimum is not applied. A
requested level that was not claimed stays unchecked. Level 2 is claimed
when the proportion checks, limb load, head-mass share, static balance, and
movement each pass. A missing balance or movement report is still a hole.
A supplied balance or movement failure rejects the candidate when the
requested level is 2 or higher. A failed limb load at a requested level of 2
is a rejection. A request of 3 or 4 can record that level 2 was checked and
still does not pass.
Precedent count is a separate soft weight and is not an input. A negative or
non-finite minimum returns `error.InvalidGoal`. A negative or non-finite
violation returns `error.InvalidConfidence`. A non-finite feasibility score
returns `error.InvalidMagnitude`. The report's requested level must be the
level recorded on the goal.

`precedentForGoal(view, goal, combination)` counts the goal's recorded
reference group with the same exact combination `precedentCount` uses. An
empty group returns a null count and is unchecked. It is not a count of zero.
A group identifier of 0, or a repeated identifier, returns `error.InvalidGoal`
when the goal is recorded. A missing goal returns `error.GoalNotFound`.
Overlay and fictional objects stay excluded. The count stays exact and is not
an input to `keepCandidate`. A later goal version cannot change the group.

`balanceCheck(center_x, center_y, support)` reports whether the vertical
through the center of mass meets the support polygon. The boundary counts as
inside. This is Alexander's static criterion, Integrative and Comparative
Biology 42 (2002). Fewer than three points, or a polygon whose signed area is
zero, is unchecked. A non-finite coordinate returns `error.InvalidMagnitude`.
A requested feasibility level of 2 or higher treats a supplied failure as a
failed check and a supplied pass as one fewer hole. A requested level of 1
does not read the balance report.

`movementCheck(center_x, center_y, velocity_x, velocity_y, omega, support)`
applies that same polygon test to the extrapolated center of mass. Hof,
Gazendam, and Sinke, Journal of Biomechanics 38 (2005), define that point as
the ground projection plus velocity divided by the pendulum eigenfrequency.
The caller supplies the eigenfrequency, which is the square root of gravity
over leg length, so the check does not choose a value for gravity or a unit.
A non-positive or non-finite eigenfrequency returns `error.InvalidMagnitude`.
A requested level of 2 treats a supplied failure as a failed check. Level 2
passes only when this check passes together with the limb load, the head-mass
share, static balance, and the level-1 proportion checks. The score is the
smallest of those passing scores.

`metabolicFit(mass, rate)` returns the ordinary least-squares slope and
intercept of log rate on log mass. Glazier, Proceedings of the Royal Society B
289 (2022), treats that slope as the metabolic exponent. The pairs are the
caller's reference group. Fewer than two pairs, or every mass the same, stays
unchecked. A non-positive value, a non-finite value, or unequal lengths
returns `error.InvalidMagnitude`. The fit does not compare animals of similar
mass, and it does not claim level 3.

`explore(view, run, goal, seeds, facts, feasibility)` samples walks on visible
outgoing edges (Section 11.21). The goal records the jump length, the sample
count, and the explore-budget share. None has a default. A missing sample
count or jump length returns no candidates and does not draw. A recorded share
caps the total edge steps at the floor of that share times the sample count
times the jump length. A missing share leaves that cap unchecked and uses the
full product. A share outside (0, 1], or a sample count or jump length of
zero, returns `error.InvalidGoal` when the goal is recorded. Each walk picks a
seed uniformly from the caller order, then a visible outgoing neighbor
uniformly, on the `explorer` stream. Another component's draws do not move
that stream. Revisits are allowed. The walk stops at the jump length, a dead
end, a caller-supplied hard-wall object, or the step cap. The path includes
the hard-wall object that stopped it. A fact that is not an object attachment
is not inferred to be a wall. Soft walls add the existing violation sum, and
the keep rule is the existing one. Novelty is empty, because the distance
between combined regions is not specified. Relational plausibility is empty,
because a walk has no mapping and the blend slot scheme is not specified. The
call writes no object, edge, or observation. The run's new position is durable
only when the caller records the run. A later goal version cannot change the
three settings.

`criticReview(transaction, view, goal, candidates)` scores each candidate with
the keep rule (Section 11.21). A survivor is a candidate that rule keeps. An
unchecked candidate and a rejected candidate are left unrecorded and untested.
Novelty stays empty. Plausibility is scored only when the caller supplies a
relation-match count, using the relation weight of 1 and the attribute weight
recorded on the goal. The connected-structure bonus stays empty, and the
plausibility score does not decide survival. A survivor with no supplied
hypothesis is left scored and unrecorded. Evidence supplied for a survivor
without a hypothesis returns `error.HypothesisRequired`. A supplied hypothesis must
already be proposed. A goal recorded on it must be this goal; a different
goal returns `error.InvalidGoal`. A missing goal is set to this goal. When
evidence is supplied, it is recorded and the hypothesis is advanced once from
proposed to tested, then once more. The second step reaches supported or
refuted only when the goal's recorded thresholds already hold. Otherwise the
hypothesis stays tested. Acceptance stays on `acceptHypothesis`. The call
does not reopen a hypothesis or exhaust its budget. It draws no stream and
writes no object, edge, or observation.

`startRun(goal, seed)` starts a seeded run (Section 11.26). Without a seed, one is
drawn from the operating system and recorded as an entropy seed. Each component
has its own stream, keyed by the run seed and the component name, and each draw
is a stateless SplitMix64 function of the key and a counter. Adding or removing
draws in one component therefore does not shift another component's stream.
`recordRun(tx, run)` journals the generator, the seed, and every stream position,
and `resumeRun(view, id)` continues each stream where the record left off. Goals
and runs share commit, rollback, and replay with the other records.

## Conclusions, dependencies, and staleness

`putConclusion(tx, ConclusionInput)` records a conclusion with its plan,
confidence, and dependency record (Section 11.28). A dependency names an object,
an edge, a property, a key slot (a key that an object does not hold yet), an
object's outgoing relationships, another conclusion, or a derived quantity. The Kernel flags a
conclusion whose dependencies are contested. `acceptConclusion` moves a
conclusion from proposed to accepted, and commit enforces I8: an accepted
conclusion needs a complete, live dependency record, and the conclusions it
depends on must be accepted. Phase 1 has no acceptance thresholds.
`acceptConclusion` rejects a hypothesis. A hypothesis uses the lifecycle below.

`recordHypothesisEvidence(tx, input)` stores one test: the prediction, the
outcome (confirming, disconfirming, or neutral), a caller-supplied confidence,
the elements used, and whether the evidence is independent of the evidence that
generated the hypothesis. The Kernel does not compute that confidence or that
independence. A universal claim cannot carry a statistical-test flag. A
statistical claim records whether its stated test failed, and the Kernel does
not run the test. `advanceHypothesis` takes one legal step. Any evidence moves
proposed to tested. Tested becomes refuted when a disconfirming test is at or
above the goal's refutation threshold and, for a statistical claim, the stated
test failed. Otherwise tested becomes supported when enough held-out confirming
tests are recorded, no unresolved disconfirming test remains, and the
hypothesis confidence is at or above the support threshold. The thresholds and
the minimum count are fields of the goal. A goal that omits them cannot take
those steps, and the specification gives them no default values.
`exhaustHypothesisBudget` moves tested to inconclusive when the caller declares
the budget exhausted and neither rule holds. The Kernel does not time the goal.
An inconclusive hypothesis stays inconclusive: Section 11.28 does not name a
later transition, and this slice does not invent one. `acceptHypothesis` moves
supported to accepted when the confidence is at or above the acceptance
threshold, at least one confirming test is held out, and no disconfirming test
is unresolved. Commit still enforces I8. `openHypothesisReview` keeps an
accepted hypothesis accepted when disconfirming evidence arrives, and dependents
are not marked. `resolveHypothesisReview` withdraws it when the refutation rule
holds, which does mark dependents, and otherwise clears the review.
`reopenHypothesis` moves refuted back to proposed only when later evidence is
marked independent of the refuting set and shares none of its elements. Reopening
never accepts the hypothesis. A pinned view keeps the earlier version. Rollback
returns the evidence identifier.

At commit, a change to a recorded element marks its dependents stale, and the
marks pass upward through conclusion dependencies. New or removed outgoing
relationships and new records of a depended key count as changes; incoming edges
do not. A derived quantity marks its dependents when its center moves by more
than twice the previous spread, or when its stored ratio-check result changes.
A smaller move, including a move of exactly twice the spread and a list change
that leaves the center in place, writes the new ratio and leaves the conclusion
current when that result stays the same. A widened foot, whose score is 0, stays
inside and does not mark. A derived label marks a conclusion that names it when the recorded distribution changes. Version 1 does not mark, and no word is assigned.
Marks are
journaled, and replay recomputes them and rejects a journal
whose marks differ. `getConclusion` and `listConclusions` label every conclusion
as current or stale (I9), and views pinned before a change keep the earlier
version. `staleQueue(view)` lists stale, unretired conclusions so that each one
follows every queued conclusion it depends on. Among the conclusions that are
ready, the highest demand comes first, then the highest confidence, the
shallowest chain of conclusion dependencies, and the lowest identifier. Demand is
the largest use count of the conclusion or of any queued conclusion that waits on
it. `recordConclusionUse` counts a use; answers count one for each stored
conclusion they report. Use counts are statistics, not writes: they are not
journaled, and no view observes them. `retireConclusion` withdraws a
conclusion and marks its dependents stale.

`reasoning.reevaluate` reruns a conclusion's recorded plan and stages the result
through `applyReevaluation`. An unchanged or changed result clears the stale flag
and passes a change upward; an accepted conclusion whose dependencies are now
contested is demoted to proposed; a conclusion with no remaining derivation is
retired. A dependency record cannot change and must stay live, so a rerun that
reads more or fewer elements than the record lists retires the conclusion as
superseded, and the rerun can be proposed as a new conclusion. The Section 14
staleness evaluation below measures this loop on 500 synthetic changes.

## Reasoning engine

[src/reasoning.zig](src/reasoning.zig) reads memory only through the Kernel's
public view primitives and records every primitive call it executes as a trace
step with the view epoch, so a trace is a record of executed operations rather
than a reconstruction (I5). It never writes to the Kernel: a deduction returns a
proposal that the caller can stage with `putConclusion`.

- `overlapConfidence` implements `OVERLAP_CONFIDENCE`: the probability that at
  least one derivation has all of its elements holding, with each element an
  independent event at its confidence. Derivations with a tainted element are
  left out and listed; when every derivation is tainted, the result is contested,
  with one product per derivation. Above `shared_cap` shared elements, the result
  is an interval from the best single derivation to the disjoint rule. On the
  Section 11.28 example, the disjoint rule gives 0.8964, which the paper rounds to
  0.896.
- `deduceIsA(store, view, subject, target, options)` treats every simple is-a path
  as a derivation whose elements are its edges. The dependency record lists both
  objects, every expanded object with its outgoing relationships, and every edge
  on a path.
- `deduceProperty` uses `RESOLVE_INHERITANCE` to select records. Each is-a path to
  a record's holder, followed by the record, is a derivation. A contested result
  or a weak override taints every derivation, so the conclusion is contested and
  reports a confidence for each alternative value. The dependency record lists
  the lineage with its outgoing relationships and its records of the key, or the
  key slot when an object holds none.
- `compare(store, view, left, right, options)` reads both lineages with
  `NEIGHBORS`, so the trace names the is-a edges, and then calls
  `COMPARE_OBJECTS`, whose step names the holder of every compared value. Each key
  keeps both resolved results and its category: shared, different, contested, or
  on one side only. A completed comparison records a plan and a statement over
  the slots it read. The statement names the two object identifiers and the
  shared, different, contested, and one-sided keys. Re-evaluation reruns the
  comparison: the same categories leave the conclusion unchanged, a
  confidence-only change is recorded as changed, a different category set
  supersedes it, and a missing object retires it. Confidence is exact 1.0 when
  no key is contested, and the existing contested form when any key is.
- Every operation stops at its `Options` limits (depth 16, 64 paths, and a cap of
  8 shared elements by default) and at the view's operation, edge-scan, and time
  budgets. A stopped run is `incomplete`, names the limit, and concludes nothing.

## Interface layer

[src/interface.zig](src/interface.zig) holds the Phase 1 interface of Sections
11.9, 11.17, and 11.18:

- **Routing.** `routeInput(allocator, item, RouteSettings)` applies Screen 1
  (format: declared media type, then file extension, then content) and Screen 2
  (structure: a TSV or unquoted CSV table becomes a header and rows, and text
  becomes headings and sentences, with questions sent to query translation).
  Items that no Phase 1 channel takes, and pieces whose confidence is below
  `hold_below`, go to the holding channel with a reason. Routing never writes to
  memory. Rule confidences are fixed: media type 1.0, extension 0.9, content 0.6,
  table and heading rules 1.0, and sentence rule 0.9.
- **Screen 3.** `resolveSenses(store, view, routing, hold_below)` matches the
  trimmed piece to visible real-world objects by the existing name rule. An
  exact name scores 1.0 and a normalized name scores 0.9. One object at the
  top score is recorded when that score is at or above `hold_below`. Exact
  equality assigns. Where the top score is a tie at or above `hold_below`,
  exactly one candidate is assigned when one recorded is-a link, one shared
  direct parent, or one part-of, similar-to, or causes link reaches another
  sense this item already assigned. The rule name is `definition and function`,
  the tied list is kept, and the recorded confidence stays the name score.
  None, or more than one, leaves the tie held. A score below the threshold
  lists that object and does not assign it, and the structural step does not
  raise the score. A piece Screen 2 already held keeps its reason. A routed
  piece that Screen 3 refuses moves to the holding channel. Fictional objects
  are skipped. A piece that is not itself an object name is left on its earlier
  channel. A label is another name of the same object and uses the name rule.
  The subject area stays unchecked. The call writes nothing.
- **Queue.** `IngestionQueue` dispatches interactive, then ingestion, then review
  pieces, first in, first out within a priority, and keeps held pieces with their
  origin.
- **Import.** `importTaxonomy(store, tx, view, pieces, ImportSettings)` reads rows
  of a name, is-a parents separated by `;`, an optional confidence and
  description, and property columns. Entity resolution runs against the batch and
  against memory before anything is staged. A name matches an existing object
  only when exactly one real-world object scores at or above `match_threshold`;
  ties are held rather than guessed, and a held row holds the rows that depend on
  it. Imported confidence is capped at `confidence_cap`. Objects, is-a links, and
  registered text properties are staged in the caller's transaction with one
  provenance record per row; a row registers its record only when the Kernel
  accepts one of its writes, and otherwise withdraws it with
  `discardProvenance`. A write that the Kernel refuses (an is-a cycle or an
  invalid value) is held with the reason, and a repeat in the batch gets the same
  outcome. A value that differs from the one an object already holds for a
  single-valued key, in memory or from an earlier row, is held as a conflict and
  the existing value is kept; numbers are compared in the form the Kernel stores
  them. An unmatched row is held, not merged, when an already committed
  real-world object shares a parent and an agreeing direct property. The hold is
  qualitative. Name match remains the only automatic match, and no new cutoff
  was added. Parents that exist only inside the same batch are not candidates.
- **Text model.** `TextModel` is a replaceable interface (name, translate,
  generate) that never reads or writes memory. `RuleTextModel`
  (`smos-rule-text-model-1`) translates four English forms: "is [a] X a/an Y",
  "what is [the] K of [a] X", "compare [a] X and/with/to [a] Y", and "how
  does/do [a] X compare with/to [a] Y". It generates fixed sentences. It is a
  placeholder for a learned model and is not evaluated as one.
- **Answers.** `answerQuery(store, model, question, AnswerOptions)` selects the
  mode, translates the question, resolves each name in a view of the base world,
  runs deduction or comparison, and generates text. It writes nothing to memory,
  so the epoch is unchanged afterwards. The answer lists the stored conclusions
  that answer the same question at its epoch, each with its freshness label, and
  counts a use of each, but it always rests on its own derivation: a stale
  conclusion is reported as stale and never used. The interface, not the text
  model, begins the text of every answer that has a selected mode with a
  statement such as "Factual mode, by default. ". A name that does not resolve to
  exactly one object, a missing derivation, or a limit makes the answer
  `could_not_determine` with a reason. A contested answer lists each value with
  its confidence and chooses none. On the Phase 1 path a non-factual mode is
  reported as belonging to Phase 2, and an unresolved mode asks for
  clarification. With `allow_nonfactual`, the same selection is answered and
  the text is prefixed with "This is a labeled proposal and is not stored as
  knowledge. " The answer does not list stored conclusions, so it does not count
  a use. `Answer.proposal` returns `error.ProposalNotKnowledge` for that answer
  and `error.NothingDerived` when the answer is not complete. For a factual
  answer, `Answer.proposal` turns
  a completed deduction or comparison into a conclusion candidate. A comparison
  proposes a comparison plan. The displayed answer statement and confidence stay
  empty, and the plan statement lives on the comparison. A comparison that did
  not complete returns `error.NothingDerived`.

## Demo

`zig build run` builds an in-memory store, commits two sourced objects and an
is-a edge, and reads them back under a view. It then routes a small synthetic
table through Screens 1 and 2, imports it against memory in one transaction, and
asks four questions through the rule text model. Output on December 6, 2026:

```
SMOS Phase 1: cat (id=2)
Object source: synthetic:smos-demo; is-a edge 1 source: synthetic:smos-demo; view epoch: 1
Import: 3 created, 0 matched, 0 held; 3 links and 4 properties staged
Q: Is a Tiger an animal?
A: Factual mode, by default. Yes: Tiger is-a animal, with confidence 0.810. The trace has 6 executed steps.
Q: What is the diet of a Tiger?
A: Factual mode, by default. The diet of Tiger is meat, with confidence 0.900. The trace has 7 executed steps.
Q: Is a Tiger a cat?
A: Factual mode, by default. I could not determine this: no is-a path from the subject reaches the target.
Q: How does a Tiger compare with a Lion?
A: Factual mode, by default. Tiger compared with Lion: shared: diet; different: habitat; contested: none; only Tiger: none; only Lion: none. The trace has 9 executed steps.
```

The table's `Mammal` row names the existing `animal` object as its parent, and
the adapter resolves that name in memory instead of creating a new object. The
0.810 is the product of the two imported is-a confidences (0.9 each). The data
has no path from Tiger to cat, so the third answer says why it cannot conclude
anything rather than guessing. The demo gives no mode and no context, and it
cannot ask, so every answer uses the factual mode by fallback; the interface,
not the text model, writes the leading mode statement.

## Section 14 Phase 1 evaluations

All seven Phase 1 evaluations of Section 14 were run on December 6, 2026, on
synthetic data. Each followed the same procedure:

1. The protocol (a JSON file in [src/](src/)) and its runner were written first,
   and their SHA-256 hashes were recorded before the first counted run.
2. For five of the runners, deliberate faults were written into the Kernel,
   another module, or the runner, one at a time, to confirm that the evaluation
   fails when the property under test is broken. The inheritance and overlap
   runners have unit tests that feed their scorers wrong outputs, but no separate
   fault-injection pass.
3. Each evaluation ran in Debug and in ReleaseSafe. The layout comparison also ran
   in ReleaseFast, the only build whose timings it interprets. A report is created
   once and never overwritten.
4. Negative and reported-only results are listed with the passes.

| Section 14 evaluation | Protocol (SHA-256 prefix) | Size | Result | Faults detected |
| --- | --- | --- | --- | ---: |
| Inheritance rules | `inheritance_cases.json` (64e12832) | 20 cases | 20/20 cases; 2/2 contested preserved | scorer test |
| Confidence over overlap | `overlap_protocol.json` (2e307955) | 150 graphs, 300 conclusions | 300/300 conclusions | scorer test |
| Staleness and re-evaluation | `staleness_protocol.json` (c49b37eb) | 100 graphs, 500 trials | 500/500 trials; recall 1.0000 | 4/4 |
| Mode selection and fallback | `mode_protocol.json` (914440e6) | 24 requests, 648 cases | 648/648 cases | 7/7 |
| Deterministic replay | `replay_protocol.json` (f026314b) | 100 seeds, 13 runs each | 100/100 seeds | 3/3 |
| View isolation (I7) | `isolation_protocol.json` (9d7dc7d2) | 20 seeds, 80,000 reads | 20/20 seeds | 10/10 |
| Layout comparison | `layout_protocol.json` (1a5bf18b) | 2 sizes; 3 configurations of 2 layouts | correctness passed; decision rule **not met** in ReleaseFast | 15/15 after one runner fix |

The results of the first six evaluations held in both Debug and ReleaseSafe. The
layout comparison passed its correctness, fidelity and trace checks in all three
builds. Its timing verdicts are interpreted only in ReleaseFast.

Every final report records the kernel source hash
`117c04eb0663d3aa8199f1786d5c8a4d9904c577ba258349470f7fff21a81113`. That hash is
the frozen December 6 kernel archived in
`evaluation/phase1-baseline-2026-12-06-source.zip`. It is not the current
`src/root.zig`. Rollback, and then the five December 7 rules, changed the
source, and the reports were not regenerated. The inheritance, overlap, staleness, and replay
evaluations first ran on earlier kernel sources; after the mode-selection fixes
they were rerun on the final sources into the `*-phase1-final-*.json` reports.
The reruns passed with the same scored counts. Only the elapsed times and the
timing-dependent replay observations, which are reported but not scored,
changed: for example, the number of seeds in which completion-order summation
would have changed the aggregate went from 68 to 70 in Debug. All runs used one
machine: Windows 11 Home
10.0.26300, x86-64, an AMD Ryzen 7 8700F (8 cores, 16 logical processors), 31.59
GiB of OS-reported RAM, and Zig 0.15.2. Elapsed times are single-run diagnostics.

These are conformance checks of the Phase 1 mechanisms against the rules of the
paper, on small synthetic inputs, with uncalibrated settings. They do not measure
real-world accuracy, compare SMOS with any baseline system, or establish a
performance advantage. All seven Phase 1 tests have been run, and they measure
the December 6 kernel. On December 7 the author decided to go on from Phase 1,
keep the base-and-delta layout, and close the five limits that had a
literature-backed rule before adding a Phase 2 primitive. Those five rules were
unit-tested. They were not a Section 14 rerun, and the layout comparison's
negative result remains an input to post-build calibration. The first Phase 2
slice was unit-tested after that decision. It was not a Section 14 rerun.
Derived-quantity storage was unit-tested after that slice. It was not a Section
14 rerun. The hypothesis lifecycle was unit-tested after that. It was not a
Section 14 rerun. Recorded wall challenges, overlay references, and the
specified checks were unit-tested after that. They were not a Section 14 rerun.

### Inheritance rules

The [fixed protocol](src/inheritance_cases.json) was saved and its SHA-256
recorded **before the first evaluation run** on December 6, 2026:
`64e12832dd495430ba76c8f688bcfac9c6c1a1d8c0830deac5ade5baeaf19364`.
It is a synthetic mechanism check, not a curated biological dataset or an
independently preregistered experiment.

The taxonomy has 9 objects, 8 is-a edges, 16 text keys, and 32 staged property
writes. Its 20 queries cover nearest selection, diamond inheritance, two
same-distance conflicts, equal-value agreement, weak overrides below/at/above
the margin, direct and inherited exceptions, multi-valued combination, updated
values, and absent results. Expected statuses, effective and shadowed values,
sources, distances, and confidences are explicit data, not generated by the
resolver. The scorer also checks descending confidence order.

| Execution | Full cases passed | Contested cases preserved |
| --- | ---: | ---: |
| Original engine, Debug | 20/20 | 2/2 |
| Registered properties, Debug | 20/20 | 2/2 |
| Registered properties, Debug repeat | 20/20 | 2/2 |
| Registered properties, ReleaseSafe | 20/20 | 2/2 |
| Object/relationship provenance, Debug | 20/20 | 2/2 |
| Object/relationship provenance, ReleaseSafe | 20/20 | 2/2 |
| View policies, Debug (3 repeated runs) | 20/20 each | 2/2 each |
| View policies, ReleaseSafe (3 repeated runs) | 20/20 each | 2/2 each |
| Merge redirects, Debug (before review fixes) | 20/20 | 2/2 |
| Merge redirects, Debug (after review fixes) | 20/20 | 2/2 |
| Merge redirects, ReleaseSafe (after review fixes) | 20/20 | 2/2 |
| Phase 1 interface layer, Debug | 20/20 | 2/2 |
| Phase 1 interface layer, ReleaseSafe | 20/20 | 2/2 |
| Comparison milestone, Debug | 20/20 | 2/2 |
| Comparison milestone, ReleaseSafe | 20/20 | 2/2 |
| Final Phase 1 source, Debug | 20/20 | 2/2 |
| Final Phase 1 source, ReleaseSafe | 20/20 | 2/2 |

All twenty-one executions produced identical per-case semantic results. These are
repeat executions of **one 20-case fixture**, not 420 independent observations.
Each run builds the graph through staged writes and commit, then opens a fresh
epoch-pinned view with a 1,000-operation budget for each query. There is no
random sampling or seed. The entity-provenance runs attach explicitly synthetic
provenance to objects, relationships, and registered properties. The three
merge-milestone runs rerun the unchanged fixture as a regression check. They do
not exercise merges, inherited comparison, non-base worlds, or confidence-floor
filtering; separate unit tests cover those. The six Phase 1 runs are
regression checks in the same sense: they do not exercise consolidation,
conclusions, the Reasoning Engine, or the interface layer. The pre-fix Debug
report records the kernel hash before the review fixes, the Phase 1 interface
reports record the kernel before milestone F, and the comparison-milestone
reports record the kernel before milestone G; none of those sources was
archived. Only the two final reports match the frozen December 6 kernel. Later
edits were not rescored.
Metadata enforcement is also tested separately; the fixed evaluation criterion
continues to score inheritance outputs.

The [evaluation runner](src/inheritance_eval.zig) saves expected and actual
outputs, individual checks, source/protocol hashes, compiler and build mode,
timestamps, and construction/query diagnostics. Results and the original source
snapshots are in [evaluation/](evaluation/). The original engine is archived in
`inheritance-baseline-source.zip`; the earlier registered-property implementation
is archived in `registered-properties-source.zip`. The current-source reports are
`inheritance-phase1-final-debug.json` and
`inheritance-phase1-final-releasesafe.json`; their kernel hash,
`117c04eb0663d3aa8199f1786d5c8a4d9904c577ba258349470f7fff21a81113`, is the frozen
December 6 kernel, not the current `src/root.zig`. The protocol file was not
changed, and the reports were not regenerated after the December 7 source edits.
All reports were
produced locally on the machine described above. This was not an isolated
virtual-machine experiment.

Timing fields are single-run diagnostics, excluding compilation, protocol
parsing, and report I/O. The construction diagnostic was higher in the six
Phase 1 runs than in the merge-milestone runs (ReleaseSafe: 58,000 ns before;
611,300, 585,700, and 596,300 ns after). Single runs cannot confirm or attribute
this, so it is recorded only as an item for the post-build performance
measurements. No speed, scaling, memory-efficiency, real-world accuracy, or
baseline-comparison conclusion follows from these results.

### Confidence over overlap

The [protocol](src/overlap_protocol.json) generates 150 layered is-a graphs (3 to
5 levels of 1 to 3 nodes, edge confidences uniform in [0.3, 0.99]) with one
inherited property at the top node. Each graph gives one is-a and one property
conclusion, 300 in all, of which 190 have derivations that share elements. The
truth for each conclusion is sampled 100,000 times: every edge and the property
record hold independently with their stored confidence, and the conclusion holds
when the target is reachable over holding edges of the whole graph. Each
conclusion is deduced with shared-element caps of 16, 8, and 0. An exact result
passes when it lies within 4.5 binomial standard errors (plus 1e-6) of the
sampled truth; an interval passes when it contains the sampled truth within the
same tolerance.

| Measure | Result |
| --- | --- |
| Conclusions passing every cap | 300/300 |
| Exact results within tolerance | 694/694 |
| Intervals containing the sampled truth | 206/206 |
| Exact conditioning at cap 16 | mean absolute error 0.0012, maximum 0.0056 |
| Disjoint rule, as if no element were shared (reported only) | 111/300 within tolerance; mean absolute error 0.0533; mean signed error +0.0530; maximum 0.3547 |
| Most confident single path, the Section 11.20 product (reported only) | 86/300 within tolerance; mean absolute error 0.1007; mean signed error −0.1003; maximum 0.4106 |

The disjoint rule overestimates, and the single-path product underestimates. The
sampled truth treats every element as an independent event, which is the model
under which Section 11.28 defines the combination, so this evaluation checks the
computation rather than whether real evidence is independent. The deducer
enumerates at most 64 paths per conclusion; no generated graph exceeded that.
Final reports: `overlap-phase1-final-debug.json` (4.46 s) and
`overlap-phase1-final-releasesafe.json` (1.41 s).

### Staleness and re-evaluation

The [protocol](src/staleness_protocol.json) generates 100 layered is-a graphs (4 to
6 levels of 2 to 4 nodes) carrying chains of dependent is-a and property
conclusions: 1,434 conclusions, 875 of which are premises of others. Each trial
applies one change to a store rebuilt from scratch: unlinking an edge, adding an
edge, adding a property record, writing a new object version that changes only
the description, or withdrawing a conclusion. Five change types on 100 graphs give
500 trials. A conclusion counts as affected when rerunning its recorded plan on
the changed state gives no derivation, another plan, another confidence, or other
elements read, or when a premise it rests on is affected or withdrawn. A trial
passes when every affected conclusion is marked stale by the commit of the
change, the re-evaluation loop empties the stale queue, and every conclusion
afterwards equals the deduction of its plan in a fresh store built directly in
the changed state, with exactly equal confidence.

All 500 trials passed. Over the trials, 1,140 of 7,070 scored conclusions were
affected and 2,287 were marked stale; none was missed (recall 1.0000), and the
precision was 0.4985. Re-evaluation ran 2,287 times (1,147 results unchanged),
left no stale conclusion, served no stale answer, and matched the fresh store in
7,070 of 7,070 comparisons. Precision by change was 0.792 for unlinks, 0.668 for
added edges, 0.558 for added property records, 1.0 for withdrawals, and **0.0
for description-only object versions**: those 770 marks were all unnecessary,
because a conclusion depends on the object record as a whole. Two baselines are
computed from the same trials: without dependency tracking, 519 stale answers
would be served; invalidating every conclusion after each change needs 7,070
re-evaluations (precision 0.1612) against SMOS's 2,287.

Four faults were injected before the freeze, and all four were detected: the
Kernel not queuing property records, the runner dropping premise propagation,
the fresh store built in the pre-change state, and no replacement proposals.
The recorded runner hash (`07366c80…`) is of a copy with CRLF line endings that
the fault script wrote; the final reports record `70d9cd9f…`, the same content
with LF endings, verified by conversion. Quantity and wall changes, the Section
11.28 tolerance sweep, the language-model-with-retrieval baseline, and demotion
of accepted conclusions are not run. Final reports:
`staleness-phase1-final-debug.json` (9.19 s) and
`staleness-phase1-final-releasesafe.json` (3.18 s).

### Mode selection and fallback

The [protocol](src/mode_protocol.json) imports a 16-object real taxonomy through
the interface and adds two fictional overlay worlds (8 objects, 11 edges). Some
overlay objects share a name with a real object and carry a conflicting value,
such as the Elfland death cap, which is healing, and each world states a claim
about real objects that only a view of that world can see. 24 requests (six each
factual, fictional, ambiguous, and high-stakes) are each presented 28 ways (24
for ambiguous requests), varying an explicit instruction, the context (none,
factual, brainstorm, fiction), the caller-supplied real-world and high-stakes
flags, and whether the system can ask, for 648 cases. The expected outcome of
every case comes from a decision table written from Section 11.25 before the
run; the runner refuses a case that matches no row or more than one.

| Measure | Result |
| --- | --- |
| Cases agreeing with the decision table | 648/648 |
| Factual answers differing from the reference store's answer | 0 of 324 |
| Factual answers naming an overlay object or edge | 0 of 324 |
| Positive control: requests whose content changes when overlays are visible | exactly the 7 declared probes |
| Answers beginning with the expected mode statement | 564/564 |
| Exact clarification questions | 84/84 |
| Non-factual selections withheld with the Phase 2 reason | 240/240 |
| Ambiguous requests with no context: asked when able, factual fallback when not | 18/18 and 18/18 |

A non-factual mode was never selected for a factual or high-stakes request when
the mode was explicit, when there was no context, when the context was factual,
or when the caller supplied the flags. **When the caller omits the real-world
flag inside a non-factual context, all 24 factual-request cases continue that
context**; high-stakes requests that carry their flag are protected (12 asked, 12
fell back to the factual mode). With no flags at all, all 48 factual and
high-stakes cases in non-factual contexts continue the context. These are
reported, not scored: Phase 1 does not infer the mode from the text and depends
on the caller's flags. For the same reason, every one of the 54 non-ambiguous
requests with no context prompts a question when the system can ask.

Seven faults were injected and all seven were detected: factual answers seeing
every world, the mode statement dropped, the high-stakes flag ignored, the
outside-context rule removed, the Kernel's edge visibility ignoring a hidden
target world (the run stopped with `WorldHidden`), a control that compares the
real view with itself, and the Kernel's world filter turned off. While the protocol was built, three conformance gaps were found and
fixed before the freeze: the high-stakes rule, the interface writing the mode
statement, and the rejection of fictional objects outside an overlay world.
Reports: `mode-phase1-debug.json` (66.3 ms) and `mode-phase1-releasesafe.json`
(18.8 ms). Inference of the mode and the learned classifier remain unbuilt.
This frozen run withheld non-factual answers, and the Phase 1 answer path still
does. An opt-in labeled proposal is a later unit test. It is not part of this
measurement.

### Deterministic replay

When this protocol was frozen, the prototype had no Explorer and no `SAMPLE`
primitive that draws, so the [protocol](src/replay_protocol.json) uses synthetic stand-ins over a generated
taxonomy: 12 walker components, each making 256 upward walks of at most 8 steps,
and one die component making 1,200 rolls. Each component has its own
counter-based stream. Each seed runs under four schedules (one worker in order,
one worker reversed, four workers shuffled, and eight workers that yield), under
two perturbations (one extra draw for one walker, one roll fewer for the die),
and under a shared-stream control in which every component draws from one stream
in the order the workers reach it. This gives 13 runs per seed, each committed to
its own durable journal, and 1,300 journals per build mode.

All 100 seeds passed: every schedule gave a byte-identical journal, reopening
each journal replayed every output and stream position, each perturbation changed
only its own component, and the shared-stream control gave differing journals in
every seed. Two observations are reported, not scored. Repeating the eight-worker
shared-stream run with the same offered order gave a different journal in 100 of
100 seeds, so thread timing did vary. Summing the walker means in completion
order instead of name order would have changed the aggregate in 70 seeds in
Debug and 67 in ReleaseSafe. The mean die face over seeds 1 to 100 was 3.4833,
about 3.3 standard errors below 3.5; an independent Python reproduction matched
every seed, and over seeds 1 to 10,000 the mean is 3.5004, so the low block is
chance rather than a generator bias.

Three blocking faults were injected and detected: a stream restore that records
nothing, a Kernel that drops the recorded streams, and a baseline drawing from
the shared stream. A fourth, summing in completion order, was not caught by the
one-seed unit test because it depends on timing; the evaluation reports it as an
observation instead. Concurrent Kernel access, sampling from stored
distributions, and other machines or compilers are not covered. Final reports:
`replay-phase1-final-debug.json` (23.36 s) and
`replay-phase1-final-releasesafe.json` (7.22 s).

### View isolation

Invariant I7 says a view sees the state of its epoch and nothing later. The
Phase 1 Kernel is single-threaded with no internal locking, so the
[protocol](src/isolation_protocol.json) tests I7 at the granularity of one
primitive call: actors interleave whole Kernel calls, and nothing runs in
parallel inside the Kernel. Each of 20 seeds starts a file-backed store with a
30-object fixture. One writer makes 80 transaction attempts of 1 to 4 operations
(new objects, renames, deprecations, values, exceptions, tags, is-a and part-of
links, and unlinks), rolls back 15% of them, and compacts every third commit.
Each transaction writes a sentinel pair value first and last. Four readers each
run 25 sessions; a session opens a view, reads the left sentinel, makes 8 reads
drawn from nine read primitives, reads the right sentinel, and closes the view.
A scripted driver interleaves the actors with a seeded scheduler on one thread;
a threaded driver gives each actor its own operating-system thread, with every
Kernel call under one mutex and a pacing bound. The reference is the Kernel's own
replay of the journal prefix that ends at each session's epoch, and every read
is compared byte for byte. The control runs the same workload but reads each
value through a fresh view at the current epoch, as a reader without a held view
would.

| Run (each over 20 seeds, in Debug and ReleaseSafe) | Reads | Mismatches | Torn sessions |
| --- | ---: | ---: | ---: |
| Isolation, scripted | 20,000 | 0 | 0 |
| Isolation, threaded | 20,000 | 0 | 0 |
| Control, scripted | 20,000 | 3,746 | 1,824 |
| Control, threaded (Debug; ReleaseSafe) | 20,000 | 2,851; 2,608 | 857; 1,036 |

All 20 seeds passed in both builds. In every isolation run each reference store
opened at exactly its epoch, no read failed unexpectedly, and up to four views
were open at once. Over the 20 seeds of each run, the writer made 1,361 commits,
239 rollbacks, and 444 segment swaps, and all four runs of every seed wrote
identical journals. Every
run met the coverage minimums (100, 20, 50, and 50); the lowest values were 606
scripted and 328 threaded reads after a later commit, 250 and 208 after a later
segment swap, 617 and 519 during an uncommitted transaction, and 629 and 335
after another view closed. Every control read equalled the reference at the epoch
at which it was made, so the controls show what a held view prevents rather than
a defect in the Kernel.

Ten faults were injected and all ten were detected. Eight are in the Kernel: an
object read, a property read, a row scan, and the relation index each ignoring
the view's epoch; row and relation-index reclamation ignoring open views; name
lookup matching the newest name; and neighbor listing including staged edges.
Two are in the runner: a reference prefix one epoch short, which fails the
reference-epoch check, and a comparison that always reports equality, which
leaves the controls with nothing to detect. Detection varied by fault: the name
lookup fault passed 10 of 20 seeds, and the row-index reclamation and staged-edge
faults passed one each, but every fault failed the evaluation. A review of the
runner before
the freeze found five problems, and all five were fixed: a threaded actor's
failure did not reach the verdict, a new object and its is-a link were staged in
one step, two coverage counters overcounted, a failed thread spawn could
deadlock, and the direct latency baseline did not read the record it fetched.

The report also times reads, as a single-machine diagnostic that is not a pass
criterion and not a comparison with any other system. One store at epoch 94 with
93 retained row versions and 23 segments holds a view pinned at epoch 2. The
median nanoseconds per read across 15 repetitions of 200 reads in ReleaseSafe
were:

| Primitive | Current view | Pinned view | Newest record, no view |
| --- | ---: | ---: | ---: |
| `get_object` | 57 | 43 | 7 |
| `get_property` | 113 | 70 | 22 |
| `neighbors`, row index | 4,486 | 4,100 | |
| `neighbors`, relation index | 3,900 | 2,656 | |
| `resolve_inheritance` | 10,546 | 6,281 | |
| `compare_inherited` | 24,962 | 22,152 | |
| `lookup_by_name` | 11,432 | 10,563 | |
| `traverse` | 26,315 | 20,840 | |
| `shared_ancestors` | 12,320 | 11,016 | |

Opening and closing a view took 1,420 ns. The pinned view reads an older and
smaller state, so it is not slower here; the no-view path skips validation,
budgets, and epoch filtering. The reference is the Kernel's own replay, so the
evaluation detects isolation faults, not read errors that are the same at every
epoch. More than one writer, merges, world overlays and confidence floors in
reader views, and views held across a crash are not covered. Reports:
`isolation-phase1-debug.json` (118.0 s) and `isolation-phase1-releasesafe.json`
(42.9 s).

### Layout comparison

The [protocol](src/layout_protocol.json) compares two edge layouts on the work a
layout determines:

- applying batches of edge inserts and removals (updates);
- listing one object's outgoing or incoming edges (listings);
- compaction.

**Configurations.** The base-and-delta layout is the Kernel's design (Section
11.15). It is timed through an in-process model in
[src/layouts.zig](src/layouts.zig), not through the Kernel, because every Kernel
call also does work outside the layout: transactions, the journal, validation,
views, budgets and indexes. The model runs in two configurations:

- `nocompact`: every row is compacted once after loading, and never again.
- `compact`: one compaction step after each update batch, under the Kernel's
  uncalibrated policy (delta fraction 0.5, delta cap 32, at most 4,096 rows per
  step).

The alternative, `gapped`, is a gapped array in the manner of packed compressed
sparse row storage (PCSR), written for this comparison. Both layouts store the
Kernel's 96-byte edge record.

**Workload.** The workload uses seed 1415. Edge sources and targets are skewed,
so low-numbered objects are hubs. Each size runs in update batches of 100 writes,
each an insert unless a 20% draw selects the removal of a live edge (6,382 of the
small size's 8,000 writes were inserts). Each batch is followed by 100 listings:

| Size | Objects | Edges loaded | Update writes |
| --- | ---: | ---: | ---: |
| Small | 2,000 | 16,000 | 8,000 |
| Large | 20,000 | 200,000 | 100,000 |

**Passes.** The evaluation runs three passes:

1. **Correctness (pass C).** Pass C builds every configuration beside a reference
   and two real Kernel stores. It compares every listing with the reference, and
   it holds the model to the Kernel: listings, epochs, compaction decisions and
   layout statistics must be equal.
2. **Timing (pass T).** Pass T runs 1 warm-up and 7 timed repetitions of each
   configuration, with the starting configuration rotated each round. It runs at
   high priority, pinned to one logical processor.
3. **Traces (pass M).** Pass M records the memory accesses of the small size's
   first 8 update batches, with their compaction steps and listings. It writes
   them as 64-byte line requests at logical addresses, in the format read by DRAM
   simulators such as Ramulator.

**Hypotheses and decision rule.** The hypotheses were fixed before any timed run.
Only ReleaseFast timings are interpreted. For a hypothesis that A exceeds B:

- It is *supported* when A's minimum over the repetitions exceeds B's maximum.
- It is *contradicted* when A's maximum is below B's minimum.
- Otherwise it is *inconclusive*.

The hypotheses are:

- **H1a:** `nocompact` updates outrun `gapped` updates.
- **H1b:** `compact` updates, compaction included, outrun `gapped` updates.
- **H2:** `compact` listings outrun `gapped` listings.
- **H3:** compaction restores listing speed.
- **H4:** compaction costs update throughput.

The rule favours keeping the base-and-delta layout ("met") when H1a and H1b are
supported and H2 is not contradicted, at both sizes.

**Correctness and traces.** All three builds passed every correctness check:

- 0 of 8,000 (small) and 100,000 (large) sampled listings per configuration
  differed from the reference.
- 0 of 28,000 and 300,000 model listings differed from the Kernel's.
- 0 of 241 and 3,001 epoch checks, and 0 of 81 and 1,001 compaction decisions,
  differed.
- The layout statistics agreed at all 5 checkpoints.
- 0 gapped structure checks failed, and every configuration released all its
  memory.

The traces were identical on repeat and across Debug, ReleaseSafe and ReleaseFast:

| Configuration | Requests | SHA-256 prefix |
| --- | ---: | --- |
| `nocompact` | 158,787 | ff19eb6f |
| `compact` | 152,580 | bed81423 |
| `gapped` | 253,159 | 9385dbca |

**Run of record (ReleaseFast).** The decision rule was **not met**. Values are
medians, with the minimum and maximum over the 7 repetitions:

| Size | Configuration | Updates/s | Listings/s |
| --- | --- | ---: | ---: |
| Small | `nocompact` | 9.59M [6.47M, 11.75M] | 586k [539k, 648k] |
| Small | `compact` | 1.97M [1.61M, 2.10M] | 838k [774k, 852k] |
| Small | `gapped` | 2.39M [1.95M, 2.49M] | 1.25M [1.18M, 1.28M] |
| Large | `nocompact` | 3.88M [3.55M, 4.13M] | 192k [187k, 194k] |
| Large | `compact` | 782k [773k, 808k] | 283k [281k, 286k] |
| Large | `gapped` | 1.09M [1.04M, 1.13M] | 400k [387k, 410k] |

| Hypothesis | Small | Large |
| --- | --- | --- |
| H1a | supported | supported |
| H1b | inconclusive | contradicted |
| H2 | contradicted | contradicted |
| H3 | supported | supported |
| H4 | supported | supported |

Compaction took a median of 79% (small) and 78% (large) of the `compact`
configuration's update time.

Memory is measured in pass C, without a verdict (H5). Requested bytes per live
edge after the last batch were:

| Size | `nocompact` | `compact` | `gapped` | Kernel, no compaction | Kernel, compacting |
| --- | ---: | ---: | ---: | ---: | ---: |
| Small | 243.9 | 422.5 | 387.9 | 798.8 | 975.9 |
| Large | 242.7 | 694.4 | 501.9 | 834.0 | 1,284.3 |

The compacting configuration grows because reclamation is per segment. A segment
is freed only when no row refers to it. At the large size, 975 segments held
1,752,145 records for 260,374 live edges, which take 520,748 records when both
directions are counted. The Kernel's statistics were the same. At the large size,
the gapped arrays made:

- 368,686 slides that moved 1,245,980 records;
- 52,137 redistributions;
- 6 doublings and no halving, ending at 524,288 slots per direction.

**Repeat runs.** Six further ReleaseFast runs and one ReleaseSafe run were made
after the run of record and are reported, not substituted:

- **The outcome was "not met" in all seven ReleaseFast runs.** H1b was
  contradicted at the large size in every run.
- **H1a, H3 and H4 were supported in every run, at both sizes.**
- **The run of record's H2 verdict did not reproduce.** In the six repeats, H2 was
  supported at the large size and inconclusive at the small size.
- **Small-size H1b varied:** over the seven runs it was supported once,
  inconclusive three times and contradicted three times.

The base-and-delta listing medians in the repeats were 1.5 to 1.9 times those of
the run of record. Across all seven runs, the highest gapped listing median was
5.0% (small) and 7.4% (large) above the lowest. In the repeats, the ranges of the
six medians were:

| Size | `compact` listings/s | `gapped` listings/s |
| --- | --- | --- |
| Small | 1.27M to 1.36M | 1.27M to 1.32M |
| Large | 438k to 446k | 427k to 430k |

The cause of the slow run was not identified. Variation between processes was
larger than the ranges within one process, which the range rule does not capture.

**Faults.** Fifteen faults were injected:

- **Models (3):** compaction that drops edges whose identifier is a multiple of
  997, reads that ignore tombstones, and compaction that qualifies a row at the
  delta cap.
- **Kernel (1):** the same at-cap compaction fault.
- **Gapped array (4):** a slide that skips the sentinel update, a removal that
  clears the slot before the edge, a redistribution that updates only the first
  moved sentinel, and a slide that searches only to the right.
- **Measurement (7):**
  - a timed run that skips the last batch;
  - a trace run that folds half of each listing;
  - trace addresses that depend on the clock;
  - memory accounting that misses frees;
  - a range rule that reads overlap as support;
  - a timed run that does not reserve its output buffer;
  - a missing epoch check after the compaction step.

Fourteen were detected under the first freeze. The unreserved buffer was not
detected. That buffer grew back to exactly the capacity that pass C had reached,
and the growth check compared only the final capacity. The runner now checks the
capacity when the timer starts and again at the end. It was re-frozen (runner
prefix f9d85539, replacing c8aed668) before any counted run, and the fault is
then detected. The 134 tests passed again in Debug and ReleaseSafe after the fix.

A review before the first freeze reported three blocking and four non-blocking
findings, and all seven were fixed:

- The timed output buffer is now reserved, and a run whose buffer grows fails.
- Compaction time is counted only for the compacting configuration.
- Epochs are checked after each compaction step.
- A gapped insertion slides toward the nearer empty slot.
- The protocol now states the gapped array's growth and shrink rule exactly, and
  how redistributions and compaction are written in the traces.
- The protocol discloses three ways the model's implementation differs from the
  Kernel's: how compaction candidates are found, the copy order for rows without
  tombstones, and reuse of the hidden-edge set.

The protocol, with its hypotheses and decision rule, was written before the first
trial. Uncounted Debug trials then ran
before the freeze, and their timings were seen; the first already showed gapped
listings well ahead of base-and-delta listings. After the review, the protocol's
prose was revised (the disclosures above, the gap rule, the growth and shrink
rules, the trace write model, and the buffer reservation), but its parameters,
hypotheses and decision conditions did not change. No Debug timing is
interpreted.

During an earlier, uncounted trial, gapped listings timed about three times
slower while other work ran on the machine. Counted runs were started with no
other work of this project running. A user process at below-normal priority used
about one logical processor, mostly processors 0 and 1, and total load was about
10%. Timed runs ran at high priority, pinned to processor 2; both settings were
confirmed in each report.

**Interpretation and limits.**

- **The comparison does not favour keeping the base-and-delta layout as
  modelled.** The reason that held in every run is the cost of compaction. Under
  this policy, a step after every batch takes about four-fifths of update time,
  and the compacting layout's large-size update rate stayed below the gapped
  array's.
- **Base-and-delta without compaction was fastest for updates** (H1a), and
  compaction always raised base-and-delta listing speed (H3).
- **Whether compacted base-and-delta lists faster than a gapped array (H2) is not
  established.** It was contradicted in the run of record and not in the repeats.
- **The policy is uncalibrated.** The result bears on the compaction policy as
  much as on the layout.
- **The base-and-delta measurement is of the model.** It reproduces the Kernel's
  results but not all of the Kernel's costs.
- **The gapped array is not versioned.** It cannot serve pinned views (I7)
  without added versioning, which was not built or charged.
- **Coverage is limited.** The DRAM simulation was not run, there is one machine,
  and there is no real data.

On December 7 the author kept the base-and-delta layout and deferred rework
until post-build calibration. The open options are recalibrating the policy and
repeating the comparison under a revised protocol that judges across separate
processes, or adopting a gapped layout with added versioning for pinned views.

Reports:

| Report | Elapsed |
| --- | ---: |
| `layout-phase1-debug.json` | 137.8 s |
| `layout-phase1-releasesafe.json` | 56.5 s |
| `layout-phase1-releasefast.json` (run of record) | 54.5 s |
| `layout-phase1-releasefast-repeat.json` | 47.7 s |
| `layout-phase1-releasefast-repeat2.json` to `-repeat6.json` | 44.5 to 45.0 s |
| `layout-phase1-releasesafe-repeat.json` | 49.2 s |

Traces are kept for the three runs of record. The repeats' traces had the same
digests and were deleted.

## Post-build refinement objectives

Real-world accuracy and comparative advantages are **planned tests, not current
claims**. The December 7 kernel is adequate to leave Phase 1: the seven Section
14 checks have been run on the frozen kernel, and the five rules adopted after
that freeze pass the unit suite in Debug and ReleaseSafe. The measurements
below still wait for curated data, frozen baselines, and calibration. Continue
unit, regression, recovery, and small conformance checks throughout
implementation.

Before comparative runs, freeze the implementation, curated data versions,
development/held-out query splits, expected answers, success criteria, budgets,
baseline configurations, and hardware/VM environment. Then measure:

1. **Real-world correctness:** inheritance, comparison, and multi-step answers on
   independently curated facts; accuracy or precision/recall as appropriate,
   preserved conflicts, and correct abstention when evidence is missing.
2. **Update and trace quality:** correctness after additions, corrections, and
   retractions; unaffected answers staying unchanged; stale-answer detection;
   provenance coverage and whether each trace actually supports its answer.
3. **Comparative performance and resource cost:** retrieval/traversal and update
   p50/p95 latency, throughput, CPU time, peak RAM, storage/journal size, import
   and index construction, compaction, and replay/recovery cost. Include cold
   and warm runs, retained views, and graph-size scaling.
4. **Fair baselines:** compare the language-model, retrieval-augmented,
   conventional knowledge-graph, and agent-memory baselines already proposed in
   Section 14 using the same facts and questions, with all construction and
   operating costs disclosed. Do not assume SMOS will outperform them.
5. **Robustness and calibration:** incomplete writes, corruption, allocation
   failures, budget exhaustion, and concurrency where supported; confidence and
   weak-override calibration; the accuracy/cost effect of compaction and budget
   settings. Tune only on development data, not the held-out comparison set.

Repeat measurements, report variability and negative or inconclusive results,
and version protocol changes. Keep performance gains conditional on preserving
correctness and the relevant invariants. Physical power-loss testing requires
a suitable isolated environment and is not implied by simulated journal tests.

## Run

```powershell
zig fmt --check src build.zig
zig build run
zig build test --summary all
zig build test -Doptimize=ReleaseSafe --summary all
zig build evaluate -- evaluation\inheritance-local.json
zig build evaluate-overlap -- evaluation\overlap-local.json
zig build evaluate-staleness -- evaluation\staleness-local.json
zig build evaluate-mode -- evaluation\mode-local.json
zig build evaluate-replay -- evaluation\replay-local.json
zig build evaluate-isolation -- evaluation\isolation-local.json
zig build evaluate-layout -Doptimize=ReleaseFast -- evaluation\layout-local.json
```

Use a new report filename for each evaluation: existing results are not
overwritten, and a runner that stops with an error leaves an empty report. Add
`-Doptimize=ReleaseSafe` before `--` to evaluate that build mode. Each command
exits with a non-zero code when its evaluation fails. The replay and isolation
evaluations write their journals to a `<report>.work` directory beside the report
and delete it when they finish; the isolation evaluation takes about two minutes
in Debug. The layout evaluation writes three trace files,
`<report>.<configuration>.trace`, beside its report. It interprets timings only
in ReleaseFast, where it takes about a minute; Debug takes about two and a half
minutes. Run it on an otherwise idle machine, because concurrent work changes its
timings.
