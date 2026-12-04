<!-- Project: fb-linter native array bulk copying
File: UPSTREAM-BULK-COPY-HANDOFF.md
Purpose: Transfer the native contiguous-copy implementation to integration.
Responsibilities: Original predicate, native proof, acceptance and adoption hooks.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Contiguous element-copy loops

This medium-worker packet implements the native FreeBASIC analogue of Clippy
`manual_memcpy`, proposed explicit-only informational rule `FBL-ARR-017`.
Work is private under `C:\fblint\build\manual-memcpy-work`. Dedicated
integration owns shared inputs, combined acceptance, installation and inventory.

The original
[checker](https://github.com/rust-lang/rust-clippy/blob/aa80f9e2cf8e01661a1b679f65d3831b05b58c16/clippy_lints/src/loops/manual_memcpy.rs),
both UI fixture families, expected/fixed output and licenses are retained in
`upstream-sources.json`. The checker recognizes affine indexed assignments,
multiple copy statements and independently initialized auxiliary counters. It
chooses Rust `copy_from_slice` or `clone_from_slice` from the element type.
FreeBASIC has no corresponding standard generic clone operation. Its public
CRT `memcpy` binding instead requires compatible raw representations and
nonoverlapping regions. The native analogue proves those additional conditions.

## Product modules

`fb_linter_bulk_copy_inputs.bi` proves original integer index expressions,
constant fixed bounds, lifetime containment, representation compatibility and
source/native exposure. `fb_linter_bulk_copy.bi` closes complete loop bodies,
validates auxiliary counters and publishes findings atomically.

The rule supports source-local fixed one-dimensional arrays with compatible
integer, enum, Boolean or pointer elements. Const qualifications preserve scalar
representation. Managed/fixed strings, aggregates with assignment or lifetime
contracts and floating copies remain outside the raw-byte recommendation.
Parameters, shared/static storage, unknown dynamic extents, escaped storage,
unproven aliases and unknown operations stay quiet. No user collection or copy
API is recognized by spelling.

Selected scalar FOR facts supply finite reached endpoints and unit positive or
negative steps. The terminal NEXT value must fit its native type. Original
subscript operands prove a counter plus or minus an integral constant, with
every intermediate value fitting its actual type. Both complete regions must
fit their declared bounds and the byte count must fit target UInteger/size_t.

An auxiliary counter requires a known dominating initializer in the enclosing
block, one unconditional unit update and no escape. Before/after update order
changes its first indexed value. Source and destination traversal directions
must agree, so an opposite-direction reversal is not presented as a byte copy.
Multiple updates, unknown initializers, wrapping final updates and extra runtime
work refuse the candidate. Native SCOPE wrappers and compile-time constants do
not invent runtime statements.

Multiple copy statements qualify together only when destinations are distinct
and no destination is another copy's source. These guards prevent a bulk-copy
reordering from changing later iterations. Original source use joins, parsed
address inputs and selected native ARG/formal modes independently prevent a
lost binding or disputed partial ACC role from hiding an exposed array.

The first prototype mistook compiler descriptor setup for a user escape. The
repair uses source addresses and actual arguments while retaining scalar FOR
protection. Descriptor initialization never grants source alias identity.
Completely unrecognized body statements prevent a finding.

No automatic rewrite is supplied. The advisory explicitly retains bound
evaluation, initialization and final counter state. The original checker also
marks its suggestion as unspecified applicability. The native rule does not
promise that arbitrary loop deletion preserves those effects.

## Existing compiler facts

The installed 4B11C854 semantic producer supplies all necessary observations:
scalar FOR counters/bounds/selected steps/entry, original assignments and storage
trees, exact array selections/bounds, source bindings, pointer address operands,
selected ARG/formal modes, source ownership and physical/macro locations.
`COPY-INPUT-PROBE02.json` records the measured original cases. No fbc change,
new capability, public reader change or producer rebuild is required.

The consumer requires every used capability and complete required input groups.
Missing/contradictory facts refuse atomically, before publishing any information
finding. Source hashes are checked before publication. All scratch is local to
the synchronous model context, with a traversal budget, depth/site limits and a
combined allocation guard. Debug details use the existing `TraceLog` mechanism.

## Qualification

`BULK-COPY-READY01.json` is the final authority for hashes and acceptance. It
combines these current-image receipts:

- `BULK-COPY-NATIVE04.json`: ten controls, three marked basic sites on
  Win64/Win32/Linux, binary/text, jobs1/4, checked compilation, remapping,
  include ownership, actual export and empty roots.
- `BULK-COPY-AUX02.json`: ten controls, five marked auxiliary/scope sites
  across the same matrix, with opposite-direction, double-update and escape
  negatives.
- `BULK-COPY-EDGES01.json`: four target/transport controls, three marked
  const/pointer/negative-bound sites and string, address, reference, conversion
  and wrapping-counter negatives.
- `BULK-COPY-CONTRACTS01.json`: 19 controls, including genuine roundtrip,
  eleven capability refusals, missing counters/assignments/subscripts/types,
  erased array binding, reduced model and independent exposure after ACC roles
  are deliberately changed to reads.
- `BULK-COPY-PROTOCOL01.json`: five controls covering explanation, nonwriting
  fix, actual two-root ordered jobs1/4 parity and no heuristic fallback.
- `BULK-COPY-RUNTIME03.json`: two checked native executions, through SDK and
  semantic compiler objects with SDK linking. Each runs upward-offset,
  reverse-subrange and before-update auxiliary loop/memcpy comparisons,
  including untouched elements and observed counter states.
- `BULK-COPY-RETAINED01.json`: six current-image replays of separately retained
  base/aux models on three targets.

The total is 56 focused controls. The base and auxiliary controllers originally
used the same optional retained filenames; their temporary native test models
were separate and their passing results remain valid. Use RETAINED01 and its
root-specific `retained/base` and `retained/aux` paths, rather than those earlier
optional retained links. Earlier prototype failures are historical and excluded
from acceptance. No unrelated broad test was run.

## Integration

Copy the two product modules and apply `bulk-copy-adoption.patch` through normal
shared-source review. Its minimal hooks add the explicit-only rule dispatch,
explanation, catalogue ID and contract retention. Do not copy private main,
semantic, constructor dependency or catalogue snapshots over shared sources.

The installed compiler can be reused. Qualify the combined source, promote and
check the installed pair before any inventory adoption. This private packet
closes zero inventory rows and preserves earlier ready packets.

<!-- end of UPSTREAM-BULK-COPY-HANDOFF.md -->
