<!--
Project: fb-linter semantic infrastructure
File: SEMANTIC-NATIVE-ACTIONS.md
Purpose: Describe native evaluation and storage-view query contracts.
Responsibilities: Ownership, guarded actions, effect boundaries and adoption.
This file intentionally does NOT claim complete def/use or initialization rules.
-->

# Native actions and storage views

Batch .116 adds `src/fb_linter_semantic_native_actions.bi`. It connects the
accepted schema-27 N/NP/PH tree to the compiler's EV evaluation receipts.
The compiler is not changed or rebuilt. The audit remains at **804 open**,
429 deferred and 375 partial. No upstream entry closes through this layer alone.

Batch .117 adds [native value/location projections](SEMANTIC-NATIVE-ACCESS.md)
above this index. They retain guarded call stages, address/exposure roles and
copyback source identities. EV order is not a physical memory-read timestamp;
the higher layer exposes that limitation explicitly rather than feeding an
unsound initialization solver. The open count remains 804.

## Query contracts

`SemanticNativeActionsBuild` owns node links and child-action lists. It checks
complete evaluation closure against the actual assignment, argument, call and
IIF load contracts, not serializer arrival order. Other nodes retain their
checked left/right load order. Missing, additional or altered receipts refuse
the entire snapshot; failed builds leave no usable partial output.

Assignments evaluate their RHS before their destination. Calls evaluate their
native argument chain rather than recursively evaluating the ARG sibling links.
Profiling, call-target and copyback actions retain separate native stage labels.
Call execution itself is not a child EV record: consumers must place its own
effect between pre-call and post-call stages, not blindly use tree postorder.

IIF exposes the condition, alternative true/false arms, and selected result.
Its structural LINK wrappers are not unconditional evaluations of both arms.
Equal ordinals form a group without an established internal order.
`HasOrderTies` flags such groups. Neither ordinals nor possible paths establish
that an action actually occurs on every program path.

`SemanticNativeStorageAt` identifies an offset-zero primitive value view with
the same native type, nominal subtype and width as its referenced variable.
`SemanticNativeStoreAt` identifies a complete assignment to that view, or an
exact-width constant-size memory fill. It preserves the native initialization
flag separately from ordinary reassignment and from memory-fill evidence.

These are spatial receipts, not read-role or definite-initialization claims.
A variable symbol's length can be an array **element** size. `WholeView` does
not mean whole array, scalar source variable, nonescaped storage, or a write
that executes on every path. Source access-role and expression/node coverage
remain partial. No scalar classification is inferred from absent array rows.
Fields, dynamic indexes and implicit/explicit pointer indirection remain outside
this exact direct-view query. Unknown storage does not become a guessed alias.

`SemanticNativeEffectBarrier` reports a node's own conservative effect boundary.
All calls, including runtime calls, remain call barriers. Indirect/partial
memory, assembly, conditional transfers and unsupported actions are separate
barriers. Zero says nothing about descendants, aliases, termination or purity
of an enclosing expression. A provider must inspect all evaluated actions and
interpret argument/address contexts before manufacturing read or write events.

Unphased initializer trees retain metadata, not fabricated evaluation receipts.
Consumers must also check PH's observed/emitted distinction before execution
proofs. An unused private body is not an executed entry point.

## Ownership and bounds

Snapshots own arrays and copied strings. They belong to one synchronous accepted
model epoch; reset, rejection, suspension and restoration invalidate them.
Restoration requires reacquisition even if identities are unchanged. Accepted
snapshots are read-only. No thread may reset the shared reader during a query.

The consumer limits are 131,072 nodes, 524,288 actions and 2,097,152 model rows.
Normal ordered groups append in constant time, including large argument lists.
Late auxiliary groups use bounded insertion. Every build and traversal charges
the shared work budget and refuses exhaustion without retaining partial state.

`SemanticFlowChargeWork` replaces decrement-before-validation in the existing
flow graph and fact solver. Invalid negative budgets, including signed minimum,
are refused unchanged. Valid positive accounting and the existing -1 exhausted
sentinel are preserved. Bulk native-index charges are checked before subtraction.

## Qualification

`native-access-116/test.ps1` builds the small runtime-checked production API
driver and checks 12 real frontend models: four dialects and Win64, Win32 and
Linux x64. Independent wire projections check every node link, action ordinal
and guard. Controls distinguish default clear from ANY, direct stores from
indirect/partial stores, and call barriers from purity. Five repaired-count
damage cases test meaningful refusal rather than a stale footer count.
There are 144 API guards across the models, including stale epochs and budgets.
The QB pointer fixture uses the compiler's `__Ptr` extension spelling.

The signed-budget defect was reproduced against a real accepted model before
repair. The final driver checks 30 budget boundaries. The full existing graph,
dominance, cycle, loop and may/must oracle is rerun separately, not replaced
by these new projections. Input fixtures are never executed. Linux coverage
is frontend coverage, not execution on Linux.

The aggregate registration now keeps `integral_comparisons` in its literal
suite list. Execution order and the 111-suite set do not change. The verification
helper can now discover that suite instead of overlooking a later prefix
assignment. These standalone native/flow infrastructure drivers are still
separate qualification gates, not newly registered aggregate suites.

Current results, source pins, selected product regressions and limitations are
recorded in `UPSTREAM-INFRASTRUCTURE-116-QUALIFICATION.json`. No full aggregate
rerun, compiler-source qualification or shared installation is implied.

## Next provider

Build region-aware value-read, address/escape and store events using these
actions, then connect them to the owned .108 CFG. Preserve possible versus
guaranteed actions, call stage boundaries, and unknown alias/callee effects.
Keep definite bad reads, possible bad paths and missing knowledge distinct.
The .108 adoption queue remains open; this layer is not its completed provider.

<!-- end of SEMANTIC-NATIVE-ACTIONS.md -->
