<!--
    Project: fb-linter
    File: CONDITIONAL-RESULT-CHECKS.md
    Purpose: Describe compiler-owned conditional-result policies and their limits.
    Responsibilities: Evidence, conversions, evaluation order and verification.
    This file intentionally does NOT promise automatic source rewrites.
-->

# Compiler-owned conditional results

Ruleset 2026.10.052 strengthens three existing policies and shares their
evidence with constant-condition checking. It does not add diagnostic IDs or
change FBC. Older accepted semantic transports retain the existing limited
consumers; the coverage below requires schema 27.

| Policy | Compiler-confirmed proposition |
| --- | --- |
| FBL-BOOL-024 | IIf arms produce opposite Boolean constants. |
| FBL-BOOL-015 | If alternatives assign/return opposite Boolean constants for the same result. |
| FBL-BOOL-017 | IIf or owned If arms produce integral 1/0 for the same result. |
| FBL-BOOL-007 | The complete IIf condition is constant, independently of its result arms. |

024 and 017 require explicit selection. 015 retains its existing policy.
007 follows the existing strict/selected constant-test policy. Ignore and
source/header suppressions apply independently. Missing required evidence
fails the whole staged Boolean family, rather than publishing partial findings.

## IIf argument roles

Schema 27 has no three-operand EX receipt for IIf. The compiler nevertheless
observes each complete argument before its enclosing result, including arms
discarded by constant folding. A bounded postorder containment index recovers
the three maximal argument spans from accepted E/LOC records and their actual
statement/source owners. It does not parse or evaluate an expression.

The keyword at the compiler's mapped byte offset distinguishes IIf from
groups and other folded intrinsics. An identifier binding at that exact offset
excludes an ordinary callable named IIf after Option NoKeyword. Raw bytes are
checked against FILE's SHA-256 revision before consulting them. BOM-aware
ASCII reads use byte offsets, not UTF-16 columns as character indices.

Arm constants and types come from C/NT, not names, literal spelling or a
variable initializer. Named/computed constants, nested expressions,
continuations, included bodies and mapped #Line positions are supported.
The complete original IIf result type is retained in advice, including
constant folding that selects one arm before normal dynamic type unification.
Same-valued or mutable arms are not opposite-constant claims.

## If result and destination ownership

ST/STE and BLK/BEND delimit accepted arms. Ordered compiler scopes partition
inline alternatives; body allocation order is not assumed to be arm order.
ElseIf followed by Else can supply a pair, as can a direct returning guard
followed by a return in its enclosing block. Extra actions, labels and
compile-time declarations prevent the simplification claim.

The result must be one source assignment or return in each arm. Destination
keys compare bound symbols, complete node types/payloads and all actual child
edges. In particular, call arguments are compared: Destination(1) and
Destination(2) are different targets. Variables, fields, indices and supported
dereference/call targets do not depend on test-fixture names.

Selected setters/LET, construction/copyback, checked or opaque destinations,
same-valued branch removal and constructor-wrapped return equivalence still
need separate proofs. Their related upstream branch mappings stay partial.
The old clang-tidy modernize-use-bool-literals mapping is removed: replacing
integer-to-Boolean literals is a different check from simplifying Boolean IIf
arms and remains deferred.

## Conversions and evaluation

FreeBASIC True is -1. Converting a condition to Boolean preserves Boolean
results, but converting Boolean directly to Integer does not produce 1/0.
017 therefore suggests Abs(CInt(normalized Boolean)), with inversion when
the true arm is zero, then the original result conversion. Pointer truth uses
a full-width comparison with zero. QB advice uses the prefixed intrinsics.
Floating 1.0/0.0 arms and already-Boolean assignment targets are not 017 claims.

UDT conditions can select an integer or pointer cast even when the type also
provides a Boolean cast. The advice retains the same compiler-selected cast
instead of substituting CBool(UDT). A statement If destroys condition
temporaries before evaluating a destination, whereas an IIf retains its
expression's temporary lifetimes. Flattening either form must preserve that
order and existing scopes. No automatic rewrite is offered.

## Expansions and limits

Missing macro operands use the same compiler's preprocessed input only after
the complete parsed statement and typed pre-load AST frame match the original.
A macro in a result arm also routes its enclosing conditional to that proved
model. Findings retain the original statement anchor, never a temporary path.

FBC -pp can omit integer literal suffixes, lose non-ASCII units or flatten
incompatible include encodings. If that changes the typed program, analysis
fails explicitly. These producer limits are not permission to infer values or
accept a different program. They are documented, not fixed by rebuilding FBC.

Consumer budgets include 250,000 expressions/statements, one million bindings
or nodes, 16 MiB of source/destination-key text, eight million branch work units
and destination depth 64. Limits are checked before allocation or traversal;
they are analysis bounds, not restrictions on the language.

## Verification and sources

test_conditional_results.ps1 checks independently marked locations, deliberate
counterexamples, selection/ignore, renaming, suppressions, six encodings,
Windows/Linux-selected models, QB, bound names, source revision mismatch and
missing NT/C/OWN/Q/LOC or assignment ownership. Native oracles check values,
widths, evaluation counts, destination order and UDT cast/cleanup behavior.
SHA-256 tests include known vectors and 130 binary-string padding boundaries
cross-checked against .NET. test_all.ps1 includes the new suite.

Windows-hosted Linux models and front-end builds are not native Linux
execution. A focused pass is not a complete test_all.ps1 pass; the audit ledger
records the exact binary, frozen inputs and measured verification.

The expression policies adapt [Ruff SIM210](https://docs.astral.sh/ruff/rules/if-expr-with-true-false/),
[Ruff SIM211](https://docs.astral.sh/ruff/rules/if-expr-with-false-true/) and
[Pylint R1719](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/simplifiable-if-expression.html).
The branch policies adapt [Ruff SIM103](https://docs.astral.sh/ruff/rules/needless-bool/),
[Pylint R1703](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/simplifiable-if-statement.html),
[Clippy needless_bool and needless_bool_assign](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/needless_bool.rs),
[Clippy bool_to_int_with_if](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/bool_to_int_with_if.rs)
and [Rubberduck BooleanAssignedInIfElse](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/BooleanAssignedInIfElseInspection.cs).
The distinct deferred check is [clang-tidy modernize-use-bool-literals](https://clang.llvm.org/extra/clang-tidy/checks/modernize/use-bool-literals.html).

<!-- end of CONDITIONAL-RESULT-CHECKS.md -->
