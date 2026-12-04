# Existing NUM-050 integration handoff, .225

Project: fb-linter semantic rule integration
File: VARIADIC-GROUPING-225-HANDOFF.md
Purpose: Record the current qualified pair and the completed variadic operand gap.
Responsibilities: Tool identities, focused evidence and the remaining reserved action.
This file intentionally does not reserve another family or close the overall goal.

Current tool update: `.226` supersedes this installed linter and uses the same
semantic compiler. Its current identities and qualification are recorded in
`CALL-ARGUMENT-226-HANDOFF.md`. The `.225` linter below is now the fixed rollback.
The following record describes the prior qualified variadic-support release.

| Tool | Path | SHA-256 |
| --- | --- | --- |
| Installed linter | `C:\fblint\fb_linter.exe` | `A9345C1CBE9B6555893DDD77901549F5FB6E27BFFD39DF32CFBA639756DF2078` |
| Semantic compiler | `C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe` | `E8930592CBA7C9A3B1DA295175A81FBC0D7E32C16C75418130A5DE2CDF15D209` |

The adjacent compiler pointer and producer are unchanged from `.224`.
The fixed integration candidate matches the installed linter. The one fixed
linter rollback retains `.224`; the compiler rollback slot was not modified.
The ordinary compiler and preserved `.199` producer remain unchanged.

NUM-050 now compares Cdecl variadic call operands using native CALL counts,
reversed ARG chains, selected fixed formals and original typed input paths.
Tail arguments sharing one untyped formal have distinct written ordinals.
Hidden receivers stay separate. Call identity, tail order, arity, original
input types and structural differences remain part of the comparison.
No purity claim, replacement, value-stability assumption or native execution
change is introduced. The compiler already supplied the required facts.

`VARIADIC-GROUPING-225-QUALIFICATION.json` pins these focused proofs:

- 33 new cases: five matrix sites, jobs 1/4 ordered parity across six encodings
  and Windows/Linux compiler facts, empty/repeated tails, nested and indirect
  calls, direct/virtual receivers, suppression and quiet shape controls.
- Four atomic refusals for damaged counts, missing original inputs and stale
  source. The independent reader accepts the two damaged count models; the
  native consumer rejects them. Dual-reader count rejection is not claimed.
- All 42 existing NUM-050 cases pass, including the 29 upstream matrix sites.
- One idle all-default gate: 23.207491 seconds, 247 unchanged ordered findings.
- Four installed automatic compiler-discovery smokes: version, variadic
  findings, callbacks and strict branch dispatch, with zero operational errors.
- Source-qualified build with zero drift; all 784 qualification pins match
  before promotion. New rule module/fixture static lint is clean. The main
  file retains 58 existing static advisories outside its version-only change.

No unrelated broad matrix, compiler rebuild or inventory regeneration ran.
Native Linux execution is not claimed. The first focused run's receiver fixture
was rejected because a type containing only a method was empty; the corrected
run is `VARIADIC-GROUPING-225-FOCUSED02.json`. The first log is historical and
is not passing evidence.

The existing NUM-041 easy-worker reservation is untouched. That worker should
consume `macro-numeric-payloads` and `original-float-provenance` as documented
in `NUMERIC-MACRO-224-HANDOFF.md`, update its old generated-prefix uncertainty
guard, and qualify the complete rounding adapter/controller on this pair.
Hand back exact files and current pins before another shared integration build.
Shared inputs must stay stable throughout subsequent qualification.

This extension closes no additional audit row. There are still 626 open
upstream entries, and the overall rule-implementation goal remains active.

<!-- end of VARIADIC-GROUPING-225-HANDOFF.md -->
