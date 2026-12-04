<!--
Project: fb-linter Const ByRef return policy
File: UPSTREAM-CONST-REF-SUBOBJECTS-HANDOFF.md
Purpose: Hand off exact borrowed aggregate subobject reference detection.
Responsibilities: Source/native proof, predecessor compatibility and adoption.
This file intentionally does NOT install tools or award inventory credit.
-->

# Const ByRef subobject returns, 2026-11-07

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:\fblint\build\const-ref-subobjects-work`. Current chain parent READY:
`E77B6BA4CF22749BA383C5A72934556FF6D0E64920DCBF3F4BCFD02E3076211F`.
Qualified direct-reference source parent READY:
`BDA49536866157F929623488635D1FBDC9558B01B70E021574ED32B60DBB46EA`.

FBL-RET-009 now also diagnoses a ByRef result borrowing an inline field or
fixed-array element of a written Const ByRef record parameter. Such parameters
can bind compiler-created temporaries; returning a field reference does not
extend the argument's lifetime. This is a useful FreeBASIC extension beyond the
pinned Clang check's direct-reference matcher, not a claim that Clang matches
all member expressions or that every caller passes a temporary.

The existing qualified direct-reference provider is composed from its exact
pinned source. The legacy generic result-rule publisher is removed, and one
explicit engine owns the diagnostic. The rule stays opt-in with no new ID or
default membership change. Registry/dispatch overlays are private; integration
owns composition with the shared engine catalogue.

The subobject proof joins the accepted result expression to its typed native
pre-load FIELD through source-expression origins and exact statement/procedure
ownership. It follows inline storage to the actual by-reference record body
variable. Fixed-array offsets retain that base address. A second pointer load,
a user cast, a global/local base or an unproved alias cannot establish this
relationship. Complete G signatures then prove the written Const ByRef formal,
its owner and exact result type. Implicit receivers remain excluded. No names,
source order, byte-offset guessing, writable global cache or second parser are
used. Missing required origins/signatures fail atomically before publication.

Existing compiler facts suffice. Compiler, reader grammar and wire-format
changes are zero. Consumer SHA256:
`6D46CF0197DD1D4D840C92B1394AEA48DEA2247B5CF43CFF9DCBCBDB7B3AE829`.
Reused producer `unused-procedures-work/compiler/fbc-procedure-contexts.exe`
SHA256 `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The final checked streamed build takes 121.513 seconds, with 826 source
graph inputs, 884 actual includes, zero diagnostics and zero input drift.
Nine existing regex archives are pinned/reverified without copies.

All 44 focused checks pass:

- Eight direct cases cover Win64/Win32/Linux text, Linux stable-v1 binary,
  Clang/LLVM/GAS/GAS64 and ten exact line/column sites. Nested fields, fixed
  arrays, String descriptors, pointer slots, assignments, unused private bodies,
  grouping, continuations, colon statements and macro invocations report.
  Mutable records, value copies, globals and pointer pointees/receivers stay
  quiet. The actual current-chain predecessor reports one of these ten sites;
  nine additional subobject sites are now found.
- Nine compatibility/scope cases re-export the original pinned source oracles
  with the current producer. All eleven original main sites and six original
  shape sites retain their exact columns across three targets. The original
  main fixture also gains its omitted member site. Four namespace, renamed
  formal, method and overload sites agree across targets; unions, nested
  fixed-array records and the implicit-receiver control are covered.
- Ten damaged capability/signature/phase/result-operation/native-origin models
  refuse with no findings. Source/native storage is never guessed when absent.
- Fifteen CLI/native/neighbor cases cover automatic export, workers, ignore,
  no-semantics, unchanged fixes, suppression, ordinary default silence, stale
  source and exact unchanged RET001/002/005/006 findings. Two actual roots
  sharing a header report one physical site at jobs 1/2.
- Two adoption checks replay both delivery routes byte-exactly. Strict installed
  lint covers 17 BASIC files with zero errors and seven inherited advisories,
  exactly matching parent preimages. No new advisory is introduced.

Safe native execution prints `CONST_REF_SUBOBJECT_NATIVE 7 0`: a persistent
object's returned field reference reads 7 while the object is alive; a second
call accepts a temporary whose destructor has run by the following statement.
The expired address is captured with VarPtr but never dereferenced. This proves
the actual temporary-binding/lifetime premise without executing a dangling read.

The full `const-ref-subobjects-consumer-adoption.patch` has six logical changes:
main include/explanation, engine catalogue, dispatch, generic result publisher,
qualified const-reference provider and the new subobject-origin helper. One
unchanged include ancestor is retained to ensure correct private include lookup.

If the integration tree already has the earlier qualified provider, use
`const-ref-subobjects-provider-delta.patch` for its two provider/helper changes.
Compose the updated explanation separately and keep exactly one engine entry.
Both routes have exact preimages and passed git apply --check plus byte replay.
The small delta does not add a second engine or reapply legacy removal.
Combined/current-source acceptance remains integration-owned.

Original Clang source/test/docs/license are reused in place from
`build/const-ref-return-work/upstream-sources.json`, pinned LLVM revision
`adfd81be40d889d9bf44c0bcaea61b52fc52cbd3`. Its direct matcher review remains
in `docs/UPSTREAM-CONST-REF-RETURN-HANDOFF.md`. Compatibility uses fresh exports
and the current consumer; the historical provider executable is absent.

Arbitrary pointer ownership, aliases, returned calls, character-buffer lifetime
and new legacy dialect qualification remain open. No rewrite or whole-upstream
inspection equivalence is claimed. Generated C/objects are removed at sealing;
one current consumer and a small native checker are retained, with no archives.
Shared application, combined/current-source acceptance, installation and
original inventory credit are zero. Dedicated integration owns those actions.
The broader rule campaign remains active; all peer reservations are preserved.

<!-- end of UPSTREAM-CONST-REF-SUBOBJECTS-HANDOFF.md -->
