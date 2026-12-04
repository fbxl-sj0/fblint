<!-- Project: fb-linter upstream audit
File: UPSTREAM-UNIT-COMPARISON-HANDOFF.md
Purpose: Hand off the qualified native integer unit-comparison consumer.
Responsibilities: Exact proof boundaries, stable inputs, evidence and owner hooks.
This file intentionally does NOT claim combined installation or inventory credit.
-->

# Integer unit-comparison handoff, 2026-10-15

Ready for combined qualification: Clippy int_plus_one, proposed explicit-only
informational FBL-NUM-051. The authoritative inventory is 595 open, comprising
319 deferred and 276 partial. This target remains deferred until combined and
installed acceptance. The ready loop/union handoffs remain unchanged.

## Policy and native proof

The [original Clippy source](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/int_plus_one.rs)
matches inclusive comparisons with a unit increment/decrement and recommends
a strict comparison. It covers either comparison direction and either
adjusted operand, including 1+x and -1+x spellings. Its early syntax pass does
not prove FreeBASIC's integer overflow or conversion behavior.

The FB counterpart requires original native binary operations and selected
numeric operand snapshots. It handles all those operand arrangements, grouped
expressions and native constant-only unit expressions. A folded value of one
alone is insufficient: SemanticConstantPure must prove the original unit
expression loses no evaluation. Original and selected constant snapshots are
checked through the actual integer coercion, including type-changing casts.
Source -1 converted to an unsigned maximum does not qualify as a non-wrapping
decrement in addition.

Base value domains come from native primitive widths/constants and bounded
explicit cast chains. Mathematical unit steps use unsigned magnitudes and
signs, never overflowing signed host arithmetic. Every endpoint must stay
inside the arithmetic result type. Both original and adjusted values must
also retain their mathematical values in the selected comparison type.
An unsigned conversion that changes ordering is excluded. Folded arithmetic
results are cross-checked against the proved input domain.

The rule does not assume that replacing the expression with a plain source
comparison would retain implicit promotions. Its message explicitly requires
preserving selected conversions and operand evaluation. This matters when
removing +1 would change the compiler's common integer type. No fix is offered.
Floating/Boolean/enum/pointer arithmetic and overloaded binary operations stay
quiet, as do full-width variables whose possible endpoints permit wrapping.
No guard, branch, interprocedural range or arbitrary expression-range proof is
invented. Narrow return types and explicit casts can establish real bounds;
calls are not discarded or treated as pure merely because their result fits.

Required capabilities are typed-source-expressions, parsed-expression-origins,
selected-numeric-operands, lowered-ast and macro-reference-origins. Complete
constant-expression loading is explicitly enabled for this selected rule.
Existing epoch-bound expression APIs and integral-domain helpers are reused;
no producer or shared reader change is required. Reporting verifies FILE
identities and exact native physical comparison operators or macro invocation
sites. Includes, remapping, encoded columns, suppression and atomic staging
use the established reporting path. Work, cast depth and site count are bounded.

## Stable inputs

All eight authored inputs are under `C:\fblint\build\unit-comparison-work`.

| File | SHA-256 |
| --- | --- |
| fb_linter_unit_comparisons.bi | 825D16FF9B605337A00AD91D4853E88F72670D01DC36A97383EF2D0A96756D27 |
| test_unit_comparisons.bas | D0D1CCC9B599F893B2AFAD49E44BE9C79101E56B74065234457FFC579E4C133F |
| test_unit_comparison_edges.bas | 52AA38DF0B47BE8D7EE0A854104E5F56BD529607F3BD8B276A6347EBFCD15A33 |
| test_unit_comparison_equivalence.bas | 91B8559591B368F9D861AC4465D6C20D0C0B425D8C8558CDC3C4D876EA3D755E |
| qualify-unit-comparisons.py | 46C9E23F1189E49E8E717FA0EDA1FA63B92E8A0C184866EFAEC43613A389D344 |
| qualify-unit-comparison-edges.py | 83A5BD30649BF02ADC0F8AF770495BC1ABA20B66435EF31DC461018D186804DC |
| qualify-unit-comparison-policy.py | 942B2EB6DDE237C657519E7A14F10F73D37C99B397AF6F7F98DEEB1ED575ABC7 |
| qualify-unit-comparison-runtime.py | E3CDE676EECA526358186110C2B8DB5F2F88354C17C9B1B49F76EACB4189220D |

The one fixed private image is
`C:\fblint\fb_linter_unit_comparison_candidate.exe`, SHA-256
E7A87B37B92A694B45B21F44278EB9A090225B8E24DF08ECBA4AB2472A7ED0AA.
The producer is existing `bin/fbc-semantic.exe`, SHA-256
17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C.
No compiler build or installed-image replacement was performed by this worker.

## Accepted focused evidence

All four final receipt pin sets still match. There are 31 focused controls:

- UNIT-COMPARISON-QA03.json: 20 CLI cases, 16 independent native models,
  12 exact baseline sites. Jobs 1/4, no fix, compilerless quiet, fresh compiler,
  Linux/Win64/Win32/FreeBSD/DOS frontend contexts, all four dialects, five BOM
  encodings, renamed operands, #LINE and suppression. Legacy fixtures use
  actual QB extension spelling and an explicitly selected Long unit literal.
  SHA-256 67DFE2829F5A1AF147A0C327B185D769568FDFC936FA83FF46299EC026093F42.
- UNIT-COMPARISON-EDGES03.json: four controls. Nine exact sites cover signed
  and unsigned 64-bit endpoints, cast chains, constant folding and a narrow
  function return. Full-width wrapping, unsigned -1 conversion, changed-order
  comparison conversion, overloaded operations and pointer controls stay
  quiet. Three atomic refusals cover unavailable selected operands, missing
  selected input and a changed selected unit value. The changed-value model
  is independently accepted but refused by the consumer with no findings.
  SHA-256 32A6FFC0219A8C8CE0A5F1480746D71E3A3C83412BBE2EF63A6678B37CBD4A88.
- UNIT-COMPARISON-POLICY02.json: six controls. CLI explanation, style-default
  opt-in, exact physical include sites, accepted empty input, unavailable
  capability refusal even in an empty context and stale source refusal.
  SHA-256 3888A32C6FF899F5723C9F332294E7A5D2212ACAE656B05B0F76B0670E211276.
- UNIT-COMPARISON-RUNTIME02.json: native Win64 compile and execution, zero
  compiler output/errors and exit zero. All 666,624 comparisons agree:
  256*261 signed input pairs across eight shapes, and 256*258 unsigned input
  pairs across two increment shapes. Selected wide conversions are retained.
  This is observed execution, not an inferred result. Other targets have
  frontend acceptance, not native runtime qualification.
  SHA-256 0C35776E878B8A451D21157303DF3C1A873512EAD1D6DC2E391FF6D4DFE1538E.

UNIT-COMPARISON-QA02-BUILD.json pins the clean warning-enabled replacement
build, one emitted C and zero drift during frontend source reading. The
integration owner's 17 canonical .240 changes occurred after GCC began and
are explicitly retained in SharedSourceDrift. This is qualification of the
captured private image, not a claim that the live whole source matches it.
No third image build was done merely to follow those unrelated shared edits.
QA03 reuses this exact image after a test-only legacy fixture correction.
Build receipt SHA-256
00B51D339A37E9397911B442E58C53FFFE2C6BBACD50484CD662C4C60F3CA10B.

QA01 and EDGES01 retain the discovered cross-type constant-consistency defect.
The final consumer checks the actual coercion rather than silently skipping a
changed unit. QA01/QA02 also preserve legacy fixture expectation errors: QB
extension spellings differ, and deprecated mode can widen Long arithmetic to
native Integer. Those were harness fixes, not compiler changes.

Installed strict static lint of the module and all three authored BASIC
fixtures reports files=4, errors=0, warnings=0, info=0. Only the bounded
equivalence fixture was executed. Pointer/overload and wrapping counterexample
fixtures were not executed. Temporary build, model and runtime directories
were removed automatically. One candidate image and authored inputs/receipts
remain; there are no generated C/ASM/object files in the work directory.

## Owner integration

Place the consumer in src/, three fixtures in fixtures/ and four controllers
in audit-tools/. Adjust sibling module/fixture resolution in the controllers
for canonical placement. Include fb_linter_unit_comparisons.bi after
fb_linter_default_call_rules.bi and dispatch
FblintRunContextRule(RunUnitComparisonChecks, FilePath) after
RunDefaultArgumentCallChecks. Register NUM-051 immediately after NUM-050 and
increment the catalog count. Add this guard to SemanticConstantRulesEnabled:

    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-NUM-051", "num") Then Return -1

No new ContractRules selector is required. RuleSummaryText:

> Explicit selection: review non-wrapping integer unit adjustments in inclusive comparisons. Preserve selected conversions and evaluation; no automatic rewrite.

Document the proof boundaries and no-fix policy in RULES.md. Qualify the actual
combined source snapshot and installed live selection before mapping Clippy
int_plus_one to NUM-051. Update the durable generator override and run the
existing fresh/stale/already-mapped reducer controls. The old deferred rationale
is addressed by native selected types and checked integer domains, not by
assuming that all FB integer arithmetic is unbounded. Credit one upstream row
only after acceptance. Do not delay the already-qualified loop/union integration
or interrupt its active protected scans for this later handoff.

<!-- end of UPSTREAM-UNIT-COMPARISON-HANDOFF.md -->
