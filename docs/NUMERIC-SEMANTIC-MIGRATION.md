# Numeric semantic migration

The numeric pass replaces source heuristics for FBL-NUM-001, 002, 003, 005,
013, 014, 018, FBL404 through FBL408, FBL420 and FBL431. Types come from E and
the selected module's Y table, values from C, and operands from EX. No variable
name, type spelling, decimal point or fixed literal implies a type or value.

The matching FBC extension exports `numeric-assignment-targets` and paired
expression K properties for accepted primitive numeric assignments and
initializers. These preserve the original RHS type before conversion and
TYPEINI lowering. Intrinsic casts retain their original EX operand. The updated
readers reject incomplete, conflicting, pointer and aggregate destination facts.
Older schema-27 readers that disallow expression K need the reader update too.

Compiler-selected integer promotions matter. A Long product can use 64-bit
native Integer arithmetic on Win64, while Win32 selects a narrower result.
`32767 + 1` is not intrinsically an overflow. Exact representable constants do
not trigger narrowing advice. Overloaded operations and unknown numeric types
do not establish findings. Integer-overflow analysis uses bounded unsigned
magnitudes and checks intermediate arithmetic before evaluating it.

Floating equality excludes exact positive or negative zero sentinels. Negative
Int/Fix advice requires a compiler-known negative operand. Abs advice requires
the selected operand type's exact signed minimum. Rounding advice follows a
built-in integer cast whose original operand adds an exact 0.5 value.

FBL420 retains the legacy narrowing ID alongside FBL-NUM-003. FBL407 yields to
FBL-NUM-013 when both are enabled. FBL406 retains its portability-profile gate.
There are no automatic arithmetic or conversion rewrites.

The checks require a successful, authoritative full model. With semantics
disabled, failed compilation or a standalone header, these rules stay quiet.
Missing assignment coverage cannot establish an assignment warning; selected
or required-semantic analysis records the unavailable capability. Independent
operation checks remain available. Source locations use the shared physical
and macro-origin reporter and decoded suppressions, including included files.

`test_numeric_semantics.ps1` checks exact sites, quiet controls, two selected
targets and six source encodings. FBC's
`build_scripts/test-compiler-numeric-assignments.py` checks three target models,
six encodings, compact modes and damaged receipts. Overflow fixtures are
compiled for observation and are never executed.

The policy pass also replaces FBL-NUM-015, 017, 022, 025, 027, 028, 030, 031,
032, 033, 036 and 039. It uses original EX operands, including folded constants,
macro expansions and compound assignments. Signed unit-remainder overflow uses
the selected result width; a narrower signed input cannot reach its minimum.
Widening advice uses the actual arithmetic result type before the cast.
Floating arithmetic and integer division policies remain distinct. Erasing and
identity advice explicitly retains operand side effects and the result type.
There are no automatic rewrites.

Parser predecessor links exclude unevaluated size-query inputs. Capability
checks require original expression origins, macro expressions and compound
operators, with original numeric destinations when unsigned-Abs advice is
selected. Bounds of 128 levels and four million work steps apply to each root;
publication follows successful completion. The shared included-suppression
cache is initialized before semantic passes and released after root analysis.

`test_numeric_policies.ps1` checks each policy independently, defaults,
includes, suppressions, targets and encodings. The arithmetic regression
suite retains compound and target-width cases and now covers macro origins.
FBC's macro and compound expression suites check three targets and six
encodings, compact availability and byte-identical disabled/full generation.

The comparison pass replaces FBL-NUM-004, 006, 008, 019, 020, 021 and 035.
Original operands retain their declared types; selected E/C observations retain
the actual compiler conversions. Signedness advice therefore follows the
selected comparison type, including target promotions. Shift counts are checked
after numeric conversion and before normalization. Precedence advice follows an
ungrouped comparison used by And/Or, without guessing flags from variable names.
Range and mask proofs use exact unsigned magnitudes, conservatively widen unknown
conversion ranges and retain operand evaluation. Repeated-binding advice covers
ordinary local integers, excluding shared, static and reference storage.

The literal pass replaces FBL-NUM-009, 023 and 029. Parser K observations retain
literal identity, kind, canonical radix/text and text completeness. Named and
computed constants retain their values without becoming direct literals.
Whole decimal floating literals are compared with exact integer decimal output
from their stored IEEE bits. The maximum finite binary64 integer needs 309 digits;
larger written values establish loss without enormous allocations. Fractional
or incomplete token text does not establish a whole-number proof. Accepted
floating destinations are also checked for literal conversion loss.

`test_numeric_comparisons.ps1` passes 33 target/encoding/policy cases and
`test_numeric_literals.ps1` passes 25. The matching compiler selection and literal
suites each check 20 cases, including unchanged generated bytes and unavailable
compact capabilities. The old token dispatches for these ten IDs and the
FBL-NUM-007 fallback have been removed. Required capabilities and bounded,
atomic publication apply to both passes.

The random pass replaces FBL-NUM-011, 012 and 034, and FBL403 and FBL432.
Selected runtime identities distinguish actual Rnd/Randomize/Timer operations
from user procedures with similar names. Absence of a Randomize observation
is reported once per module and does not establish program-wide call order.
The -1 seed and omitted seed use the runtime's time-based sentinel too.
Direct literal seeds with the default algorithm are distinguished from named
constants; explicit algorithm selections remain outside that convention.
Security-name advice examines the canonical assignment destination and remains
a naming policy. It does not prove that a value has a cryptographic role.
`test_numeric_random.ps1` passes 57 cases, including targets, encodings, individual
selectors, defaults, disabled semantics, includes and first-call suppression.

Other remaining heuristic families are separate work. This document does not
claim a complete migration.

FBL-NUM-038 now uses parsed built-in floating comparisons and canonical selected
CRT constructors from the compiler's `crt/math.bi` declarations. Same-named
application definitions, foreign declarations, procedure pointers, overloaded
comparisons and compound NaN expressions remain outside this direct-call rule.
The source parser and line dispatcher have been removed. The dedicated suite
passes 25 cases across two targets, six encodings, includes, defaults, disabled
semantics, suppressions, macros and continuations. FBC marks `#line` locations
nonphysical; they are not guessed into physical diagnostic coordinates.

FBL430 now follows original shift operands and compiler evaluation/control edges.
It checks known out-of-range counts before masking, and observes selected runtime
Command/Environ inputs through their numeric/length conversions. Local writes,
two-sided guards, short-circuit conditions, joins, resets and compound masks are
evaluated in compiler load order. GAS in-place operators can replace ASSIGN
wrappers; AST_OPOPT_ALLOCRES distinguishes a separate result from a write.
Address-escaped storage, unknown procedures and opaque phases remain outside
this bounded local analysis. Source-name input guessing has been removed.
The focused suite passed 20 cases; byte-length regression passed 21 cases again.

FBL421 shares the selected-comparison promotion proof with FBL-NUM-004. The
expanded comparison suite passed 35 cases, including its independent selector.
FBL425 consumes original scalar FOR steps before counter conversion and accepts
only compiler-valued negative steps for unsigned counters. Unknown step signs,
implicit positive steps, signed counters and overloaded UDT iteration stay quiet.
FBL434 checks the compiler's actual Single type and canonical declaration name;
the name is an explicit precision-review policy and proves no runtime purpose.
The two-rule loop/declaration suite passed 19 cases across two targets, six
encodings, includes, defaults, disabled semantics and suppressions.

FBL410 reviews a built-in numeric arithmetic result implicitly normalized to a
Boolean assignment destination. FBC rejects arithmetic directly on Boolean
operands, so that old source-spelling case had no valid arithmetic model.
Comparisons, explicit CBool/casts, constants, scalar truth conversion and
overloads remain quiet. The dedicated assignment suite passed 19 cases.
FBL752 uses the same actual target pointer-width proof as FBL-PTR-015;
native Integer fits the target, while narrower accepted integer casts can lose
address bits. The expanded pointer suite passed all 92 cases.

Checkpoint `.188` completes four upstream numeric policies through
FBL-NUM-036, FBL-NUM-027, FBL-NUM-039 and FBL-NUM-032. Floating negation,
compiler-selected promotions and original folded/macro-generated operations now
participate. Physical compiler locations preserve findings after `#line`, and
selected policies refuse incomplete locations or reduced operand models before
publishing. Existing numeric advice retains parity with the previous qualified
image. See [typed policies and exact qualification](UPSTREAM-NUMERIC-POLICIES.md)
for the floating exception caveat, measured gates and release limits. No FBC
change, rebuild or installed-image replacement was needed.

Checkpoint `.190` completes the independent FBL-NUM-029 decimal-mask and
FBL-NUM-015 modulo portability policies. Per-literal token magnitudes, native
typed values and exact constant-reference bindings replace the remaining mask
approximation; actual selected Mod operands establish signs and conversions.
Direct-zero comparison exemption is configurable. Seven neighboring literal
sites and all 70 qualified `.188` policy sites retain parity. See
[numeric review policies and limits](UPSTREAM-NUMERIC-REVIEW.md). The reproduced
full-profile API-anchor failure with the reused producer remains separate from
these focused completions. FBC and installed images are unchanged by this batch.

<!-- end of NUMERIC-SEMANTIC-MIGRATION.md -->
