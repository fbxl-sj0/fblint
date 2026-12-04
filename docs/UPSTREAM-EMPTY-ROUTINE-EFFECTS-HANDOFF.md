<!--
Project: fb-linter routine body policy
File: UPSTREAM-EMPTY-ROUTINE-EFFECTS-HANDOFF.md
Purpose: Hand off compiler-backed declaration and execution classification.
Responsibilities: Qualified behavior, exact preimages and remaining boundaries.
This file intentionally does NOT install tools or award inventory credit.
-->

# Empty routine effects, 2026-11-08

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:/fblint/build/empty-routine-effects-work`. Parent constant-clamp READY
`F6FBF7527D8AA968EF0BA2182EF4227B8CCDF8F46890B218357B65F4BB6636EE`.

Existing FBL-METH-001 now combines accepted source statements with complete
native execution. Harmless DIM/STATIC defaults, CONST, local types/enums,
type aliases, USING, labels and lexical scopes no longer hide an empty routine.
Fixed numeric arrays, plain records, fixed Strings with native space padding
and explicit ANY declarations participate when their actual setup remains local.
Explicit initialization remains source work even when folded to a constant.
Calls, cleanup, nonlocal writes and unknown native operations remain meaningful.
No callee purity is inferred and no code is automatically removed.

This repairs a false positive too: a constructor or destructor with no written
statements can perform real member construction/cleanup. The sealed parent
reports both Holder lifecycle definitions as empty on the direct fixture;
their selected native calls now prevent that claim. The parent reports only
five sites on that fixture, including these two false positives. The new
implementation reports seventeen genuine empty routines, retaining the three
correct old sites and adding fourteen declaration/label/scope cases.

Native N also contains dormant static/field/default-argument templates. Actual
pre-load PH/CB/CN execution distinguishes them from procedure work. Counted
native-procedure-state snapshots identify hidden module/function-name save
slots. Only compiler-owned runtime calls, their exact save/restore storage and
closing-statement ownership qualify as error-location bookkeeping. Source
calls sharing names do not acquire that status. AST literal-text nodes emit IR
comments; inline assembly remains meaningful. Work and scratch remain bounded.

Physical publication uses immutable staged sites. Ordinary physical ST records
provide their accepted source/file positions. LOC records supply separate
physical #Line mappings, and MR/MI ancestry supplies macro invocation anchors.
Missing locations refuse before publication. This repairs the old possibility
of a line-zero diagnostic and a partly planned batch under source remapping.
Every accepted FILE, including clean roots and headers, is verified first.

All 51 focused checks pass on consumer `47BA7A7D17B31BFFE26E592ABBE4B3872E08E4FC5B5CD53174B6F959960E3712` and reused producer
`C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`:

- 21 direct checks cover seventeen sites plus initialization, lifecycle,
  text/array cleanup, calls, returns, empty controls, assembly and nonreturning
  counterexamples. Win64/Win32/Linux, checked/debug and checked/no-debug builds,
  macro/continued/colon/#Line sites, six encodings, stable-v1 binary,
  fblite/QB and Clang/LLVM/GAS64/GAS are qualified.
- 14 unavailable or damaged models refuse with zero findings. Required
  declarations, phases, native kinds, initialization/fill contracts, counted
  runtime state, bookkeeping ownership and report locations are covered.
- 12 workflow checks cover automatic export, jobs, ignore, no semantics,
  unchanged fixes, suppression, stale clean/dirty roots and headers. Two roots
  sharing a physical header deduplicate at jobs1/2. Checked native execution
  prints EMPTY_ROUTINE_NATIVE 133, including an effectful initializer and three
  complete constructor/destructor lifetimes.
- 3 checks compare the exact parent, combine the neighboring empty-IF
  rule and preserve NUM063's sixteen locations/messages on its sealed bundle.
- One adoption check replays all 6 logical edits byte-exactly. Strict
  installed lint covers 29 BASIC files: 0 errors,
  7 advisories, with matching baseline signatures.

The streamed build took 105.120 seconds with 834 pinned graph inputs,
892 actual includes, runtime checks enabled, zero diagnostics and no
input drift. Nine link archives are reused in place. Existing compiler facts
suffice; compiler, reader and wire-format changes are zero.

Adoption uses empty-routine-effects-consumer-adoption.patch and its exact
preimages. Six logical edits add the helper and update the existing provider,
main explanation, selected model catalog/input gate and declarator request.
Seven physical overlays include one unchanged ancestor. Registry remains
894 IDs/445 providers; model-required count becomes119.
REGISTRATION01.json supplies the existing provider's model requirement for
combined regeneration. Preserve dispatch, default membership and peer changes.

The original Rubberduck checker, tests and license are retained under upstream
at fae50adab188126a5e7d2a1cefc3328cc18af482. Its tests explicitly include labels,
CONST and ordinary DIM declarations. FreeBASIC initialization and cleanup need
the additional native distinction documented above. VBA project/interface
contracts are not invented. Potentially effectful cleanup or unknown native
work keeps a routine quiet; no general no-effect/callee analysis is claimed.

Shared source application, combined/current-source acceptance, installation and
inventory credit are zero. Dedicated integration owns those actions. Sealing
removes generated intermediates and retains one current consumer and one small
native checker. Sealed parents and peer reservations remain intact. No unrelated
broad tests ran; the full upstream-rule campaign remains active.

<!-- end of UPSTREAM-EMPTY-ROUTINE-EFFECTS-HANDOFF.md -->
