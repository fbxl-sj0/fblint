<!--
Project: fb-linter
File: SEMANTIC-NATIVE-ACCESS.md
Purpose: Describe native value/location projections and their proof boundaries.
Responsibilities: Ownership, guarded stages, storage views, tests and next consumers.
This file intentionally does NOT equate AST visits with physical memory reads.
-->

# Native value and location access

Ruleset 2026.10.117 adds `fb_linter_semantic_native_access.bi` above the
[native action index](SEMANTIC-NATIVE-ACTIONS.md). It reads accepted schema-27
facts, not another approximation of BASIC syntax. The audit remains at 804
open entries: 429 deferred and 375 partial. This infrastructure closes no
whole upstream rule and does not yet supply a rule-specific def/use solver.

## Owned phase projection

`SemanticNativeAccessBuild` copies one PH into bounded root, scope and event
arrays. CB ordinals and CN identities supply the roots. An explicit stack
visits the checked EV actions without recursion. Each event keeps its native
node, symbol, root, block and guard-scope identities. Every phase node must
be covered; the structural IIF LINK wrappers are accounted for without
inventing an evaluation of both alternatives.

Projections belong to one live native index and accepted model epoch. Reader
reset, suspension, restoration or index reset invalidates them. Restoration
requires reacquisition even when numeric IDs are unchanged. The reader and
derived projections are synchronous, read-only snapshots, not thread-safe
mutable caches. Failed builds erase partial output. Query outputs are cleared
before invalid/stale requests are refused.

Events and scopes each have a limit of 524,288 entries. These are resource
ceilings, not evidence that a larger model is safe. All traversal, append and
guard-chain work uses the checked shared budget. Signed-minimum and other
negative input budgets are refused without decrement or wraparound.

`SemanticNativeAccessScopeHasGuard` returns 1 for membership, 0 for absence,
and -1 for unknown/refused work. Membership does not establish that a runtime
condition is true. Other build/query APIs use the existing BASIC success
convention. Consumers must not confuse the two conventions.

## Operand roles and effects

- An assignment visits its RHS value dependency and LHS location before its
  store receipt. Compiler ISINI metadata is retained separately.
- FIELD computes a location through its child. IDX.l computes the index;
  IDX.r supplies base VAR metadata, not an old element-value read. DEREF
  uses its pointer value without treating a destination as a pointee read.
- ADDROF computes a location/address without reading its old contents. A
  lowered OFFSET has an address event but no invented referent extent.
- A declaration marker precedes its clear/initializer child. Placing it
  after the stores would let a future client incorrectly erase fresh facts.
- A CALL owns its ARG chain. Its own effect falls after arguments,
  profile-begin and call-target, but before profile-end and copybacks.
  Passing a pointer value does not expose the pointer variable's own slot.
  Explicit ADDROF can identify a possible exposed view, not prove retention.
- String copybacks compute destination locations. Their source temporary is
  the actual H relation. A separate copyback event retains that identity and
  opaque call/memory effects; hidden RTL conversion/allocation is not a
  primitive full store or an initialization proof.
- IIF alternatives keep their enclosing guard chain. Order ties belong to
  the relevant ordinal group, not every stage of the parent call. Unknown
  operand roles remain unknown touches/effects, not fabricated reads.

An emitted PH and an observed private body remain distinct. Neither proves
that the procedure was called or that a particular event executes.

## Spatial receipts are not object classifications

A known region requires a native primitive VAR whose node and symbol types,
subtypes and element widths agree. It records the actual byte offset and
view width, including nonzero-offset views. An implicit ByRef pointer slot
does not acquire the referent's type or extent.

`Region.Known` and `WholeView` establish only that spatial view. They do not
prove a scalar variable, a whole array/object, in-bounds storage, no aliases,
no prior escape or a definite initialized state. Fields, indexed/dereferenced
referents, managed objects and unresolved layouts remain unknown. Partial
fills and non-fill byte operations retain conservative memory effects.

## Value dependencies are not physical read timestamps

`astLoad(VAR)` may return a memory vreg instead of loading bytes. The C
backend can cache pure expressions and arguments until the consuming
statement is emitted. Therefore an EV visit before a call does not prove
that the corresponding memory is read before the call.

The real `read_timing.bas` frontend output demonstrates both cases:

```c
int64 vr$0 = CHANGEVALUE( );
RESULTVALUE$0 = CURRENTVALUE$ + vr$0;
int64 vr$2 = CHANGEVALUE( );
PAIRVALUES( CURRENTVALUE$, vr$2 );
```

These selected statements are retained in `read-timing-emission.log`; the
test records the emitted file hash and never executes the fixture. The
event is named `VALUE_USE`, not an ordered read, and `ReadTimingKnown` stays
zero. An initialization/reaching-definition client must first prove the
backend's consuming interval or the absence of relevant intervening effects.
In-place operators and implicit bounds/pointer-check temporary stores are
also not a complete read/write inventory supplied by this layer.

## Reader repair and evidence

Real two-string-copyback models arrive in reverse auxiliary ordinal order.
The old reader incorrectly required arrival order to equal ordinal order.
The repaired reader requires agreement with H metadata, an in-range unique
ordinal set, and the declared total count. It still rejects duplicates,
out-of-range ordinals, mismatched metadata and missing source relations.
No producer, schema version or FBC rebuild was needed.

`native-access-117/test.ps1` passes 76 native cases: a 72-case matrix of four
dialects, three targets and six encodings; three profiled copyback cases;
and one deferred-read case. The independent raw-wire oracle checks 25,386
root/scope/event rows. There are 1,240 API/stale/budget guards and six damaged
models. Matrix cases also prove enabling semantic export leaves emitted C
unchanged, using the same output basename for both runs. Linux coverage is
frontend model coverage, not native Linux execution. Fixtures are not run.

## Next consumer work

The next shared requirements are backend-aware consuming intervals,
source-confirmed scalar/array membership, possible exposure tracking and
conservative alias/effect handling. Only after those contracts are tested
should a rule feed initialization or reaching-definition gen/kill facts
into the existing flow solver. Infrastructure tests, mathematical checks
and partial coverage must never be counted as whole upstream closures.

<!-- end of SEMANTIC-NATIVE-ACCESS.md -->
