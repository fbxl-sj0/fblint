<!--
    Project: fb-linter
    File: COMPARISON-CHECKS.md
    Purpose: Document compiler-owned comparison policies and their limits.
    Responsibilities: Independent conventions, evidence, result values and tests.
    This file intentionally does NOT promise automatic source rewrites.
-->

# Compiler-owned comparison policies

Ruleset 2026.10.050 adds two opt-in conventions and broadens the existing
Boolean-literal check. All three use the same schema-27 operand graph and
proved preprocessing query as the [Boolean family](BOOLEAN-CHECKS.md).
FBC is not changed or rebuilt.

`FBL-BOOL-028` prefers a runtime value on the left and a compiler constant on
the right of a built-in comparison. It covers all six comparison operators.
Both constants and variable-left comparisons remain quiet. This adapts
[Pylint C2201](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/misplaced-comparison-constant.html)
and [Ruff SIM300](https://docs.astral.sh/ruff/rules/yoda-conditions/).
FreeBASIC's declared and folded constants replace guesses based on uppercase
names. Ordered comparisons must reverse direction when operands are moved.
There is no automatic swap, and overloaded operators are excluded.

`FBL-BOOL-029` prefers explicit integer truth conversion to built-in equality
or inequality with compiler-valued zero. This adapts the optional
[Pylint C1805](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/use-implicit-booleaness-not-comparison-to-zero.html)
convention. Integer masks, array loads, calls, named/folded zero and unsigned
values are supported. Boolean, floating, pointer, string and UDT operands are
not integer truth tests for this policy.

| Existing expression | Value-preserving form |
| --- | --- |
| `value <> 0` or `0 <> value` | `CInt(CBool(value))` |
| `value = 0` or `0 = value` | `CInt(Not CBool(value))` |

The conversion matters. FreeBASIC comparisons produce -1 or 0. Replacing
`value <> 0` with a raw integer can change an assignment, argument or arithmetic
result. `Not value` is bitwise negation for an integer, not a zero test. The
suggested expressions evaluate the runtime value once; calls are not assumed
pure and are not removed.

The outer conversion also preserves type, not only value. CBool returns
Boolean, whereas an integer comparison returns Integer. Without the outer
conversion an overloaded call can select a different function, and arithmetic
can become invalid. QB's CInt returns Short and CBool needs the `__` prefix.
QB suggestions instead use `__Cast(__TypeOf(original comparison), ...)`, for
example `__Cast(__TypeOf(value <> 0), __CBool(value))`. TYPEOF is unevaluated;
this keeps the exact original result type without evaluating `value` twice.

`FBL-BOOL-014` now follows compiler operands for one normalized Boolean value
compared with one exact Boolean constant. It no longer requires a bare variable
on a single physical line. Calls, groups, casts, compound logic and comparison
values are supported. The actual constant type and -1/0 value select direct
use or `Not`; spelling a numeric constant `True` does not make it Boolean.
Operand and comparison-result types are checked separately. Normalized Integer
expressions are not automatically changed to Boolean: the complete comparison
can retain Integer too. A cast is suggested only when those types differ.
Two dynamic operands, two constants and overloads remain quiet. Ordinary
ordered Boolean comparisons are errors in the installed compiler, not missing
runtime refactorings. Older models and disabled assertions retain their narrow
physical recovery. Disabled multiline/custom assertions remain a coverage gap.

## Evidence and reporting

EX contains parser operand order. FBC may move a constant to the right in the
lowered AST and invert an ordered operator, so the final AST order is not
evidence of source placement. NT supplies operand types; C supplies exact
constant values; OWN associates each expression with its parsed statement.

The shared reader joins each physical built-in comparison O receipt to its
exact EX operator site. It does not demand a second operator from extra call
argument wrappers. Missing needed operand/type/ownership/value receipts cause
an analysis error before this family publishes its staged findings. Operator
counts, key text and hash-probe work are bounded independently.

Missing macro operands are recovered only after the same compiler's expanded
input reproduces the original typed pre-load frame. Findings use original
operator sites or the original statement anchor, never temporary paths.
Multiple expanded comparisons at one anchor can coalesce as one source claim.
Preprocessing/encoding changes that fail the frame proof are explicit analysis
errors, not silently clean results. Suppressions apply to included sources too.

The new conventions require explicit selection, even with the strict profile:

```powershell
& C:\fblint\fb_linter.exe --select FBL-BOOL-028,FBL-BOOL-029 project.bas
```

## Verification

`test_comparison_rules.ps1` checks reviewed exact sites and deliberate quiet
cases across six encodings and Windows/Linux-selected compiler models. Its
policy section checks independent selection, ignore behavior, suppressions,
multiple roots, QB/fblite and native value/evaluation-count equivalence. Its
receipt section exports win32/win64/Linux models and damages individual needed
EX, NT, C and OWN receipts. These target-selected exports are not native Linux
execution. The suite is wired into `test_all.ps1`; adding it does not by itself
prove that every regression suite passes.

<!-- end of COMPARISON-CHECKS.md -->
