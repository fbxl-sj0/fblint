<!--
Project: fb-linter semantic array policies
File: UPSTREAM-SAME-ITEM-APPEND-HANDOFF.md
Purpose: Hand off repeated-item append detection for dedicated integration.
Responsibilities: Storage/value proof, measured qualification and adoption limits.
This file intentionally does NOT install tools or award inventory credit.
-->

# Repeated-item append, 2026-11-08

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562.
Private root: C:/fblint/build/same-item-append-work.
Parent: array-growth recurrence READY C1B3796FBBBCB0EE006553AF422602948145DD9476FDF28357BC028918B4E14D.

New explicit analyzer FBL-ARR-024 implements the FreeBASIC counterpart of
Clippy same_item_push. It proves a native rank-one ReDim Preserve and a later
assignment to that exact array's final element inside a repeating FOR loop.
The stored value must be invariant. The message asks the user to review
allocating the final extent and filling it, preserving bounds, existing
contents and loop effects. There is no automatic rewrite. Existing FBL523
allocation-cost advice is independent and remains unchanged.

The rule uses original assignment operands, parsed expression provenance,
selected numeric/String constants, counter and step identities, native
storage effects, descriptor relations, selected runtime calls and CFG paths.
Values may be literals, folded/enum constants, private captured scalar/ByVal
values, or per-iteration locals initialized from invariant values. Native
String content includes empty strings and embedded NUL. Writes, escaping
addresses and selected user conversions prevent invariant-value proof.

UBound(target)+1 followed by target(UBound(target)) and exact counter-indexed
unit growth are supported. Explicit lower bounds must be invariant or the
same array's LBound. Omitted lower bounds require the selected native typed
constant, even though no written lower-bound expression exists. Known zero/
one-iteration ranges and shrinking counter-indexed growth remain quiet.

Array identity includes the receiver and native field offset. Fixed borrowed
record fields are supported. Unproved record constructor/receiver address
lifetimes remain conservative. Separate private unescaped
arrays may have independent writes; extra writes or observations of the
growing array prevent advice. Compiler declaration zeroing and own-descriptor
address setup are distinguished from address exposure. Taking an element's
address exposes its native subscript's array identity. Control-flow branches,
early exits, multiple growth operations and opaque storage remain quiet.

All required capabilities are checked. Missing assignment, subscript,
descriptor, native lower value or physical-report facts refuse the root
without publishing a partial set. Native input closure and bounds are
validated by the existing reader. Source bytes are verified twice, sites
are mapped to physical statements/macro invocations, and publication is
admitted atomically. Work/depth and scratch memory are bounded; scratch
belongs to one accepted root and process.

Consumer: 78F5ED4DA0CE5B4CA3723F60FA25994B0D12AAE44E2529BC5D3086CF47785707.
Producer: C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF, reused unchanged. The compiler already exports the
necessary facts; no compiler, wire format, reader grammar or validation edit.
Private registry/catalog/dispatch add this explicit analyzer. Default rule
membership and existing engine ownership do not change.

All 33 focused checks pass:

- 3 target checks on Win64, Win32 and Linux each match
  24 exact findings. The generated matrix
  has 38 parameterized cases plus conditional, borrowed
  record-field and whole-macro/physical-remapping fixtures. It includes
  mutation, aliases, moving lower bounds, wrong indices, observed arrays,
  repeated resizes, counter writes and iteration-count negatives.
- 9 unavailable/damaged controls return operational error
  2 with zero findings: four capability removals, positive assignment,
  quiet subscript index, descriptor relation, native default lower value
  and physical report site.
- One record-receiver check retains a fixed borrowed-field positive and rejects a
  call that can erase the array through its containing record.
- 15 workflow checks cover auto export, workers, ignore,
  suppression, stale-source refusal, UTF BOM encodings, binary/GAS64 bundles,
  native bindings and shared-header jobs1/2 deduplication. Five additional
  operations verify no-semantic/fix usage refusals, registry, explanation
  and actual native execution. Native output: SAME_ITEM_APPEND_NATIVE 3 28 ababab.
- 4 predecessor/neighbor checks preserve all 20 existing
  array-policy findings and all 25 configured NAME006 findings byte-for-byte.
- Exact adoption replay reproduces eight logical source changes in ten
  physical overlays. Strict installed lint covers 23 owned
  modules/fixtures: errors0, warnings7.
  New production advice is zero; inherited main/catalog advice matches the
  sealed predecessor. The seven warnings are one long existing explanation
  and six matches on existing password-rule names/documentation. Fixtures
  have zero advice. Exact output and preimage comparisons are retained.

Final runtime-checked streamed build: 136.202 seconds,
source graph839/includes897, zero compiler diagnostics and zero source drift.
One consumer and one small native executable are retained. Nine SDK archives
are reused in place. Generated C/object scratch remains in the owned
E:/fblint-same-item-intermediates-20261108 directory; implementation sources,
canonical scripts, fixtures and accepted models are all in C:/fblint.

Automatic approval rejected deleting generated files and staging/removing
the working image, with no detailed reason supplied. Transparent compression
preserves those files and hashes: 94927980 physical
bytes saved in this final retention pass, 57193128
physical bytes retained among the listed files, zero deletion. Exact paths
are recorded in INTERMEDIATE-RETENTION01.json. No peer scratch is altered.

Adopt same-item-append-consumer-adoption.patch using the exact preimages and
after hashes in SAME-ITEM-APPEND-ADOPTION-LINT01.json. Compose against current
integration sources and preserve peer edits. The two new focused modules
own input/effect indexing and rule proof/publication respectively.

Original Clippy checker, tests and Apache/MIT licenses are pinned under
upstream at revision 64329b08d6be3e6b5a56c0676a8b03243227adc3. Reference:
https://github.com/rust-lang/rust-clippy/blob/64329b08d6be3e6b5a56c0676a8b03243227adc3/clippy_lints/src/loops/same_item_push.rs

This packet covers native FOR/ReDim array construction. Generic container
push APIs, arbitrary pointer/indexed record receivers, conditional append
counts, opaque user conversions and allocation success require separate
proofs. It does not claim full Rust collection/Clone equivalence. Dedicated
integration owns shared composition, combined/current-source acceptance,
installation and official inventory credit, all zero here. No unrelated
broad tests ran. The broader rule implementation goal remains active.

<!-- end of UPSTREAM-SAME-ITEM-APPEND-HANDOFF.md -->
