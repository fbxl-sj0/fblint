<!--
Project: fb-linter semantic comparison origins
File: UPSTREAM-COMPARISON-CHAIN-ORIGINS-HANDOFF.md
Purpose: Hand off compiler-backed comparison components and exact origins.
Responsibilities: Source proof, regression evidence and bounded adoption.
This file intentionally does NOT install tools or award inventory credit.
-->

# Comparison-chain origins, 2026-11-08

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:/fblint/build/comparison-chain-origins-work`. Parent private-field-use READY
`3879EC70B9E3A00986F8338C0437AFCCEF76C029757E181AD07333119512A91F`.

Existing FBL-BOOL-013 now joins original compiler EX comparison operands into
one component. Explicit groups, casts, calls and other operators end a
component. Constant folding retains the original operands. No source tokenizer
or reconstructed precedence decides what compares with what.

The previous implementation vetoed a whole component when any operator was
expanded from a macro. The replacement retains operator expression identities
separately from reporting locations: two operators in one macro invocation
remain distinct even when both map to the same anchor. MR operator origins,
expansion ancestry and fresh source spelling prove macro invocations. Physical
operators retain exact LOC origins; #Line uses its physical LOC instead of
mistaking a logical path for a macro. Mixed macro/physical components use the
second original occurrence as the one reporting site. Original statement input
counts close macro operands independently of the physical O receipts.

Selected overloaded comparisons retain their actual E target and matching F
operator identity. Their components receive manual-review advice acknowledging
intentional operator chaining. Builtin messages and physical-only sites remain
unchanged. No automatic rewrite, duplicated evaluation or required AndAlso
replacement is introduced. Fresh bytes are checked even for clean models.
Missing capabilities, origins, counts, overload identities or source freshness
refuse atomically before publishing findings.

Qualification: 48 focused checks, on consumer `AEB7BC88A004586FB9FC72039ADD6E3CD936E2E498A117EEBE3DD1BC9E98A376` and reused producer
`C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.

- 19 actual-export cases cover all six comparisons, mixed precedence and
  longer components, constant folding, explicit boundaries, assignment/condition/
  return/SizeOf contexts, nested and argument macros, selected overloads,
  physical #Line, continuation and colon statements. Win64, Win32 and Linux,
  stable-v1 binary models, Clang/LLVM/GAS64/GAS backends and all six supported
  Unicode encodings retain exact paths, lines and columns.
- 12 damaged-model cases refuse with zero findings. These include all six
  required capabilities, missing macro operands/origins and original counts,
  a count-adjusted macro operand omission, missing selected overload identity
  and a missing physical remapping location.
- 13 CLI/native cases cover automatic export, jobs, ignore, no semantics,
  unchanged fixes, suppression, preserved default activation, stale roots and
  included headers. Two real roots sharing a header produce one warning at
  jobs 1 and 2. Native execution prints COMPARISON_CHAIN_NATIVE -1 6, proving
  unchanged comparison-result semantics and one evaluation of each call.
- 3 exact predecessor comparisons preserve all twelve builtin physical
  sites/messages while repairing seven macro cases and three overload cases
  missed by the sealed parent on identical compiler bundles.
- One adoption check replays 4 logical changes byte-exactly. Strict installed
  lint covers 29 BASIC files with 0 errors and
  11 baseline-matching advisories. Registry discovery retains
  893 IDs and 444 providers and leaves analyzer ownership unchanged.

The checked streamed build took 150.010 seconds: 831 pinned graph inputs,
889 actual includes, runtime checks enabled, zero diagnostics and zero
input drift. Nine existing regex archives are reverified in place without
copies. Existing compiler facts suffice; compiler, reader grammar and model
format changes are zero.

Adoption uses `comparison-chain-origins-consumer-adoption.patch` and the exact
preimages in the adoption receipt. Four logical changes update the existing
logical provider, explanation, model-required catalog and input gate. One
unchanged include ancestor preserves private lookup. Merge REGISTRATION01.json
into the reviewed engine model-check policy and regenerate the combined
catalog/input requirements. Keep the existing dispatch, provider, rule ID and
default selection. Compose with concurrent changes instead of replacing files
from this private overlay.

Official LLVM checker/header/test/license files are retained under upstream at
revision `14f8ac90350a8a1c5238beb24e4e6286d560a250`; UPSTREAM01.json pins their bytes. The source
recognizes builtin and selected overloaded comparisons, preserves explicit
grouping and permits macro analysis by default. This implementation uses
FreeBASIC original operands and numeric comparison-result semantics. LLVM's
C++ operand notes, IgnoreMacros option and automatic fixes are not claimed.

New legacy-dialect and whole-corpus qualification remain open. Shared
application, combined/current-source acceptance, installation and inventory
credit are zero. Dedicated integration owns those actions. Sealing removes
generated C/assembly/objects and retains one current consumer plus the small
native checker. All sealed parents and peer reservations remain intact. No
unrelated broad tests ran; the full campaign remains open.

<!-- end of UPSTREAM-COMPARISON-CHAIN-ORIGINS-HANDOFF.md -->
