<!--
Project: fb-linter
File: SEMANTIC-FLOW-INFRASTRUCTURE.md
Purpose: Describe reusable native graph and finite dataflow contracts.
Responsibilities: Consumer boundaries, proof semantics, test evidence and adoption.
This file intentionally does NOT count mathematical infrastructure as completed rules.
-->

# Shared control-flow infrastructure

This document records the .108/.117 infrastructure checkpoints. Their counts
and adoption queue are historical. Current product ownership and capability
limits are in [the analysis architecture investigation](ANALYSIS-ARCHITECTURE-20261021.md)
and [the analysis capability map](ANALYSIS-CAPABILITIES.md). The old expression
and flow oracle adapters depend on retired scratch drivers; the current test
runner does not claim they have been rerun. See [test routing](TESTING.md).

Ruleset 2026.10.108 adds an owned procedure graph and a forward may/must solver.
It uses the compiler's existing schema-27 PH/NP, CB/CN, CE/CL, native node
properties and selected statement tokens. FBC was neither changed nor rebuilt.

The .117 checkpoint had 804 open entries. The .116 checked work charging repaired
the signed-minimum budget overflow while preserving positive accounting and the
-1 exhausted sentinel. Its recorded oracle covered 81 cases and 3,556,594
comparisons; that historical result does not qualify the present source.
[Native actions and storage views](SEMANTIC-NATIVE-ACTIONS.md) add guarded
child evaluation and exact store receipts. [Native value/location access](SEMANTIC-NATIVE-ACCESS.md)
retains call stages and copyback source identities, but deliberately does not
equate tree visits with physical read timestamps. These layers are not a
complete read/write, alias or initialization provider.

The .108 snapshot's 811 unfinished inventory entries included 327 rationales mentioning flow,
paths, lifetimes, aliases, effects, reachability, loops or initialization.
Twenty-four explicitly mention definite initialization, dominance, all-path
proofs, path sensitivity or reaching definitions. These overlapping keyword
counts motivate the shared layer; they are not counts of newly completed rules.

## Contracts and ownership

| API | Responsibility | What it does not establish |
| --- | --- | --- |
| `SemanticFlowIndexBuild` | Validate native transfer receipts once and own their topology | Purity or effects of callees |
| `SemanticFlowGraphBuild` | Copy one phase, resolve predecessors/successors and compute structural indexes | That the procedure is actually called |
| `SemanticFlowReachable` | Possible paths in the observed graph | Feasibility of runtime conditions |
| `SemanticFlowDominates` | All observed entry paths to a reachable block cross another block | That either block executes or the procedure terminates |
| `SemanticFlowInCycle`, `SemanticFlowNaturalLoop` | SCC cycle membership and backedge-specific natural loops | That a cycle runs repeatedly, or that every cycle has one header |
| `SemanticFlowProblemInit`, `SemanticFlowProblemSet`, `SemanticFlowSolve` | Bounded gen/kill equations and may/must joins | Which native events generate or kill a rule's facts |
| `SemanticFlowFact` | Before/after facts for reachable blocks in a matching solution | Source edits or diagnostics without normal publication checks |

The global control reader previously left edge chains and resolved targets in
shared row scratch. The new index owns numeric node/edge arrays, phase heads and
legacy-flow flags. Phase graphs retain their own topology, reverse postorder,
dominator tree and SCC membership. Re-indexing scratch does not alter a graph.
Accepted snapshots are read-only; fact providers own separate problems.

Every graph, problem and solution belongs to one accepted model epoch. Model
reset, rejection, suspension and restoration invalidate old derived state.
Restoration requires reacquisition, even if IDs are unchanged. No background
thread may reset or mutate the synchronous reader during a query.

Boolean build functions use the existing BASIC success convention. Structural
queries and `SemanticFlowFact` instead return **1**, **0**, or **-1 (unknown)**.
Compare these explicitly. A BASIC truth test would mistake unknown for true.
Unreachable blocks have unknown fact states, not vacuous MUST truth.

## Conservative graph semantics

Conditional branches retain both compiler edges. Transfer kinds are not guessed
to mean true or false; a constraint provider must inspect the actual native
branch/comparison. External calls may return, but are not assumed pure.
Procedure exit and program END retain separate virtual-exit edge kinds.

Reachable assembly, unresolved indirect transfers, nested expression flow,
legacy ON/RESUME/GOSUB and observed-only phases prohibit dominance and solved
fact claims. A known cycle can still be identified as a structural cycle in an
opaque graph; failure to find one is unknown rather than proof of acyclicity.
Unused private bodies are not silently treated as executed entry points.
The existing exact GAS jump-table lowering is preserved by the copied topology;
the new matrix described below exercises GCC emission.

Dominators use an iterative immediate-dominator tree in reverse postorder, not
a quadratic block-by-block bit matrix. SCCs use nonrecursive reverse-graph
walks. Natural loops require a real tail-to-header edge and header dominance;
irreducible cycles remain SCCs without fabricated natural-loop headers.

## Fact providers and fixed points

A fact ordinal has meaning only in its provider. Possible future meanings
include a specific local's initialization, an outstanding resource, a reaching
definition, or a guard value. These meanings are not interchangeable.
The tests deliberately use abstract facts, not fictional initialization claims.

The transfer equation is `OUT = GEN union (IN minus KILL)`. MAY joins use union;
MUST joins use intersection. Entry facts participate as a virtual predecessor,
including when an edge returns to entry. MUST starts from the full finite
universe and converges downward; MAY starts empty and converges upward.
Only reachable predecessors participate. The solver stores before/after states
and resets all outputs after refusal or exhausted work.

Providers still need actual native event evidence, evaluation order and a
conservative policy for unknown writes, escaped storage and calls. A solved
abstract problem is not proof that its provider is complete. In particular,
an allocation receipt does not prove allocation success, and an imported
procedure declaration does not prove that it closes or preserves a resource.

Budgets cap graphs at 131,072 blocks, 524,288 edges and 2,097,152 model rows.
There are at most 4,096 fact ordinals. The four flat gen/kill/in/out vectors use
at most four MiB altogether, plus small entry/scratch vectors. A shared work
budget bounds traversals and fixed-point convergence. No recursion, per-pass
allocation chain or executable-version archive is used.

## Validation

`test_semantic_flow.bas` includes the production reader, graph and solver. Its
small runtime-checked build takes a few seconds. `test_semantic_flow.ps1` uses
an independent C# oracle with removal-based dominance, path-based cycle tests
and scalar boolean fixed points in a different iteration order. Native wire
records independently cross-check the projected node identities, phase slots,
edge multiplicity and opaque-flow coverage before querying the oracle.

The complete run passed **81 cases and 3,556,594 independent comparisons**.
The 72 native matrix cases cover four dialects, Win64, Win32 and Linux x64,
and six encodings. Semantic export did not change generated C bytes. Additional
cases cover repaired completion counts on damaged CN/CB/CL/CE receipts, a
separate older producer, program END, macros, GOSUB and legacy error flow.
Runtime tests also check 64-bit word boundaries, padding, stale handles, malformed
problem shapes, empty arrays and budget refusal. Test fixtures are never executed.
Linux coverage here is frontend/emission coverage, not execution on Linux.

For cheap iterations in the active SSD tree, run `test_semantic_flow.ps1 -Quick`.
It rebuilds only the small driver and exercises one matrix combination plus
the damaged-model and legacy controls. `-SkipBuild` is appropriate only when
the driver's recorded source pins still match. The full 72-combination run is
the qualification gate, not a prerequisite for every provider edit. These
standalone infrastructure tests are not yet registered in `test_all.ps1`.

QB fixtures use native result assignment and separate initialization, plus
`__Continue`, `__IIf` and `__Asm`. Initial modern-mode fixture spellings were
corrected before the full matrix. The standalone build also caught a forbidden
jump across an array declaration; moving declarations before cleanup branches
fixed it. Full integration caught a global `Failed` identifier collision, fixed
with procedure-specific cleanup labels. These failures are not passing evidence.

Source lint covers eight changed BASIC files with zero errors and 53 reviewed
warnings. The array-bound advice does not recognize the explicit empty-array,
lower-bound and capacity guards; runtime refusal tests cover those guards.
Packed declarations follow adjacent reader style. The uninitialized/dead-code
fixture findings are deliberate controls. Existing main-file advice is unchanged.
No production suppression was added.

The optimized linter build has zero FBC warnings. GCC reports the twelve inherited
warnings and one `CAPACITY` warning in the new appender. The capacity assignment
is inside the same growth branch and precedes every read; the branch has no jump
past it. The native driver repeatedly exercises growth with runtime checks.
This reviewed warning is recorded, not described as a warning-free GCC build.

Detailed source pins, receipts and affected-suite results are recorded in
`UPSTREAM-INFRASTRUCTURE-108-QUALIFICATION.json` and `infrastructure-108/`.
No full aggregate rerun, shared installation or compiler-source qualification
is implied by the selected-suite gate.

The initial affected gate also exposed a negative-test defect in branch
inversion. It removed a statement's `opening-token` location while leaving
the separate `range` location used by the consumer intact. The repaired test
removes the required range and checks that every mutation actually changes
native evidence. Its fresh full-suite rerun is combined with the other
unchanged, pinned passing suites. The original failure remains in the receipt;
this test-only repair does not require another linter or compiler build.

## Next adoption

[flow-adoption-queue-108.csv](flow-adoption-queue-108.csv) records the exact
entries and remaining provider work. Begin with source-confirmed, nonescaped
scalar initialization and finite local def/use before heap regions or external
library contracts. Use the .107 typed expression queries for original operands,
types and reporting origins; use this layer for graph placement and joins.

The layer does not add symbolic range solving, backward liveness, postdominance,
termination, points-to analysis or external API contracts. Those are still
separate gaps. All inventory dispositions remain unchanged at 811 unfinished.
Shared compiler and linter installations remain untouched while compiler work
is owned by the other task. All new build/test scratch is on E:.

<!-- end of SEMANTIC-FLOW-INFRASTRUCTURE.md -->
