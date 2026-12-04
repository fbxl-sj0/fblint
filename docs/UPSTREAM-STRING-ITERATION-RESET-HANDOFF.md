<!--
Project: fb-linter native String iteration policy
File: UPSTREAM-STRING-ITERATION-RESET-HANDOFF.md
Purpose: Hand off compiler-typed descriptor growth and reset proofs.
Responsibilities: Exact behavior, qualification and bounded adoption.
This file intentionally does NOT install tools or award inventory credit.
-->

# String iteration resets, 2026-11-08

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:/fblint/build/string-iteration-reset-work`. Parent comparison-chain READY
`09259A04C828B81080C843475474932DE6CFCFB8F7C6C4AB713916B3C569FB0F`.

FBL-STR-008 and legacy FBL503 no longer suppress growth using FreshOwners and
source adjacency. The shared provider also retains FBL-STR-015 priority.
No rule ID, provider, default membership or dispatch is added.

The exact predecessor missed native managed Strings because it required raw
datatype17, while this compiler exports datatype19. Source T storage families,
native NT primitive/pointer shapes, canonical VAR identities and G formal
passing modes now prove direct local, shared and implicit formal descriptors.
Neither a source name nor a guessed ordinal supplies their type.

Selected concatenations carrying the old descriptor in any operand are growth
operations, including prepend and multi-operand forms. They cannot masquerade
as independent assignments. Native wide/narrow concatenations retain their
selected input order. Compiler-owned pointer temporaries bridge wide results
to narrow assignment, with their selected cleanup consumed separately.

Reset suppression uses the shared source procedure graph and forward MUST
flow. Every native cycle containing a use gets an independent proof; an inner
GOTO cycle cannot borrow an outer reset. Conversely, an inner backedge does
not erase a valid outer reset before a later outer append. Branch joins,
bypassed initialization, copy dependencies and native reachability determine
facts. An append preserves a fresh value only when its other inputs are fresh.
Monotone gens/kill removal do not bootstrap cyclic copies into proof.

Independent replacements, complete native zero initialization and selected
bounded scalar/character constructors establish new bounded values. Initialized,
unescaped local and owned ByVal inputs can supply invariant values only after
native dominance and absence of writes prove that status for the cycle.
Borrowed/shared/exposed descriptors retain alias barriers. PRINT consumes its
argument without retaining its descriptor, but its installed hooks can perform
other effects, so it still invalidates uncertain alias facts. Unexposed locals
survive unrelated calls that cannot reach them. No external callee purity or
ByRef nonaliasing is invented.

All accepted source bytes, including headers and clean inputs, are checked
before analysis. All three rule IDs publish physical statement/macro locations
through one staged plan. Missing types, formal modes, runtime sizes, source
bodies, transfers or freshness refuse atomically. Scratch, depth, native cycle,
fact and solver work are bounded. No automatic rewrite is introduced.

Qualification: 49 focused checks on consumer `50B389FE72DBACA8AE250504655C5AD3ED50743E7B47B0A51025281206167916` and reused producer
`C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.

- 16 actual-export cases cover cumulative/prepend/mixed growth, independent
  and conditional resets, copies, per-iteration declarations, nested loops,
  GOTO bypasses/cycles, shadowing, fixed/array storage boundaries, macro and
  physical #Line origins. Win64/Win32/Linux, all six Unicode encodings,
  stable-v1 binary and Clang/LLVM/GAS64/GAS retain the authored sites.
- 3 target cases cover invariant ByVal/local payloads, copy dependencies,
  bounded self-derived replacements, unexposed locals, exposed storage,
  possible ByRef aliases and borrowed values crossing output hooks.
- 10 damaged-model cases refuse with zero findings, including adjusted
  source-body counts, missing native/source type views, formal modes, constant
  size values, native transfers and all required flow capabilities.
- 17 cases cover automatic export, jobs, legacy one-per-loop ownership,
  ignore/no-semantics, unchanged fixes, suppression, STR015 priority, the three
  original canonical append/reset/fixed-buffer fixtures, stale clean/dirty
  roots and headers. Two roots sharing a header deduplicate at jobs1/2.
  Native execution prints STRING_ITERATION_NATIVE xxxxyyyy 4, preserving
  actual String contents and exactly one evaluation of each appended call.
- 2 identical-bundle comparisons prove concrete repairs: the sealed
  predecessor reports zero growth sites on the nine-site native fixture and
  the two-site Unicode fixture. The new provider reports their authored sites.
- One adoption check replays all 5 logical changes byte-exactly. Strict
  installed lint covers 29 BASIC files with 0 errors and
  7 exact baseline advisories. Registry discovery retains
  893 IDs/444 providers and analyzer ownership is unchanged.

The checked streamed build took 107.339 seconds with 832 pinned graph inputs,
890 actual includes, runtime checks enabled, zero diagnostics and zero
input drift. Nine existing archives are reverified in place without copies.
Existing compiler facts suffice: compiler, reader grammar and wire-format
changes are zero.

Adoption uses `string-iteration-reset-consumer-adoption.patch` and the exact
preimages in its receipt. Five logical changes add the flow helper and update
the existing append provider, explanation/include placement, selected catalog
and input gate. One unchanged ancestor preserves private lookup. The main
append include now follows physical-source verification dependencies. Merge
REGISTRATION01.json into the existing model-check policy and regenerate the
combined catalog/input requirements. Preserve dispatch, defaults, repeat
priority and all peer registrations; compose concurrent sources by preimage.

The official LLVM inefficient-string-concatenation checker/header/test/license
are retained at revision `14f8ac90350a8a1c5238beb24e4e6286d560a250` under upstream. They serve as
reference for selected self-use in any operand, including prepend. This packet
does not claim unrestricted C++ temporary-allocation/style equivalence or
Clippy's outside-loop restriction policy.

Activation remains potential growth inside an accepted lexical loop. This
packet does not prove every loop executes multiple times or predict runtime
allocation cost. Unmodeled value producers, opaque/irreducible control and
uncertain aliases cannot justify suppression. Explicit reference variables,
array/field descriptors, arbitrary pointers, new legacy dialect and whole-
corpus qualification remain open. Shared application, combined/current-source
acceptance, installation and inventory credit are zero. Dedicated integration
owns those actions. Sealing removes generated intermediates, retaining one
current consumer and one small native checker. Sealed parents and peer work
remain intact. No unrelated broad tests ran; the full campaign remains open.

<!-- end of UPSTREAM-STRING-ITERATION-RESET-HANDOFF.md -->
