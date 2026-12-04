# Signed integer magnitude: integration handoff

Qualified 2026-10-29 by medium worker 01a11122-c112-7b00-9ebe-3a57f9e92562.
Private root: C:\fblint\build\integer-abs-work.
Shared source composition, acceptance, inventory and installation remain
integration-owned. This patch has not been applied to shared production inputs.

## Result and semantic proof

FBL-NUM-058 now recognizes manual signed integer Abs and -Abs choices, from
Byte through Integer<128>. Both original arms must select the same stable pure
input, with exactly one original builtin unary negation. IIf expressions must
retain the actual signed common result domain. Complete IF assignments,
one-arm in-place assignments, returns and function-result assignments retain
the existing separate destination conversions and complete-arm contracts.

The rule reads compiler type, storage, original expression, selected comparison,
negation-result, branch and binding facts. It neither parses source text to
infer meaning nor computes a host-language negation. Compiler-proven array
elements, record fields, macros and reversed zero comparisons are covered.

Comparison selection matters: signed inputs compared against 0ULL may compare
as unsigned. Such choices remain quiet. Signed comparisons and integer-to-float
zero comparisons are accepted when their selected domains preserve sign/zero.
Unsigned inputs, Boolean inputs, pointers, overloads, unmatched subjects,
unknown effects, shared/static inputs and incomplete arms remain quiet.

Advice follows actual negation promotion. Byte and Short promote safely on all
three tested targets. Long promotes safely on 64-bit targets, but remains a
same-width signed domain on Win32. Same-width cases explicitly warn about the
signed minimum; the implementation never tries to evaluate its magnitude.
Signed 128-bit cases retain that warning. Recommendations preserve input
evaluation and existing destination conversions. There is no automatic edit.

## Exact patch and dependencies

Consumer: build/integer-abs-work/fb_linter.exe, SHA256
DC34B12D6D03B7C958D5D896D35B4B8E5D8AABB88C047D7B15AC2BDB132A5BCB.
Producer: build/floating-angle-work/compiler/fbc-label-scope.exe, SHA256
C66B3B9158C014F33E8A2816EB25F2D30F46A2593D6D9EF57FCDA6B766FD4809.

integer-abs-adoption.patch changes four implementation files:

- src/fb_linter_floating_accuracy.bi
- src/fb_linter_floating_accuracy_inputs.bi
- src/fb_linter_floating_abs_flow.bi
- src/fb_linter_integer_abs_inputs.bi, new

Patch SHA256:
0D2D647F1C373EA0CB379AD53D5A205F3C1B3EFBEE0D5857A3EEF59475A9ABBA.

Apply above the five sealed floating packets: FLOATING-ACCURACY, FLOATING-CALL,
ABS-FLOW, NATURAL-LOG and ANGLE. INTEGER-ABS-BASE01.json retains their full
READY identities; sealing rechecks their complete manifests. The repaired
producer from ANGLE is required. Its three-file compiler patch remains a
separate integration dependency. This packet adds no compiler or schema change.

The source graph is inherited, with only the small private overlay copied.
The main source is byte-identical to its parent. Generated registry outputs
remain unchanged. Four dry-run checks prove patch preimages, application,
postimages and registry consistency. No new rule ID is introduced.

## Focused evidence

INTEGER-ABS-READY01.json seals these receipts against the exact final consumer:

- BUILD01: warning-free O0 build, unchanged captured inputs.
- NATIVE01: 45 analyses across Win64, Win32 and Linux semantic targets, matching
  all 501 expected physical rule/line/column sites. Each target has 29 annotated
  integer sites and 137 preserved floating sites. One formerly floating-only
  negative fixture now correctly yields an integer finding, bringing each
  target to 167 sites, a net increase of 30. Immutable old fixtures are unchanged.
- TYPES01: 18 actual NEG/IIf/Abs type agreements, plus three fixture analyses.
  Unsigned promotion differences are retained in the compiler models.
- CONTROLS01: 26 checks covering unavailable capabilities, missing comparison
  selection and expression/statement receipts, atomic refusal, selectors,
  no automatic fixes, stale input, suppression, physical includes and #Line,
  binary transport, integer independence from a source fabs body and jobs 1/4.
- RUNTIME01: 131,606 native comparisons, including every Byte/Short value,
  safe Long/LongInt edges and widening the signed 64-bit minimum before Abs.
  No same-width signed-minimum operation is executed. Native execution is
  Windows evidence; the three-target model checks are not three OS executions.
- LINT01: installed strict source lint accepts all nine implementation/fixture
  BASIC files with zero errors, warnings or informational findings.
- ADOPTION01: four application/registry checks; applied=false, inventory=0.

The native runtime program uses the same repaired compiler. Its normal-layout
prefix contains only the SDK's small linker script and startup object; it
searches the existing SDK archive in place. The older archive predates 128-bit
helpers, so one current int128.c file is compiled privately with warnings as
errors. No runtime archive or complete compiler tree is copied or rebuilt.
RUNTIME01 pins that source, object, exact compiler, SDK inputs and executable.

The only repeat of the related family matrix followed the final consumer change
that avoids multiplication when checking storage width. No unrelated broad
suite was run. Pinned evidence is retained; unpinned generated backend output
is removed within this private root before sealing.

## Scope review and ownership

FLOATING-FAMILY-COVERAGE.md compares all original Clippy floating checker
modules with the six private packets. It preserves the general powi and
arbitrary-base log API boundaries and target library assumptions rather than
inventing callable FreeBASIC interfaces or identifying user helpers by name.
Integration owns final applicability review and original-row closure.

This packet closes the reserved signed integer custom-abs implementation gap.
It does not constitute installed acceptance or complete the global migration.
CompleteTargets remains empty and InventoryCredit remains zero. The medium
worker has released this reservation; no new upstream target is reserved here.

End of UPSTREAM-INTEGER-ABS-HANDOFF.md.
