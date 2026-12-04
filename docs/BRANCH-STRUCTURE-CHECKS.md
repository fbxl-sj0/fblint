<!--
    Project: fb-linter
    File: BRANCH-STRUCTURE-CHECKS.md
    Purpose: Explain compiler-owned conditional-wrapper analysis.
    Responsibilities: Policy contracts, evidence, lifetime limits and verification.
    This file intentionally does NOT claim automatic rewrites or a full audit.
-->

# Compiler-owned conditional wrappers

These policies are included in installed ruleset 2026.10.064. Their affected
suite passes in the .064 gate; the initial reader failures and successful
repair run are recorded separately. This does not claim a fresh full aggregate.
FBC was not changed or rebuilt for that release.

FBL-BOOL-033 detects a sole nested If whose two tests can use short-circuit
AndAlso, in the original order. FBL-BOOL-034 detects an Else body containing
only a nested If that can become ElseIf. Both are independent opt-in style
policies. Neither is a source-only approximation or an automatic edit.

## Structural proof

Accepted ST/STE and BLK/BEND facts own each body. The shared conditional-body
index handles structured and inline arms; arm allocation order is not treated
as branch order. A header-indexed table finds the sole actual nested If in
linear work, rather than searching for the next indented source line.
The statement slots use the same STE/parsed sequence as the shared replay
frame. An unmatched parser dispatch attempt within a valid procedure-pointer
call is not a second accepted statement and cannot shift later reporting.

Another action, declaration, label or explicit wrapper scope in the outer
body prevents the claim. Compile-time Const declarations count too. Inner
body declarations and alternatives are retained, not moved into the parent
scope. An outer alternative or an inner alternative prevents 033; a final
ElseIf with no following alternative can still supply its outer test.
034 retains all alternatives of its nested If. A longer 033 chain reports
one outermost supported chain, not one finding for each adjacent pair.

Included bodies, continuations and compiler-mapped physical reporting sites
do not depend on fixture names. Macro queries use the existing same-compiler
preprocessing replay only after its complete statement and typed AST frame
match the original. Missing required evidence fails the staged family before
findings publish.
When a child macro needs replay, every accepted arm in its enclosing If is
queried in that same proved frame. ElseIf/Else share the If block but have
different headers; marking only the opening If leaves later arms incomplete.

## Conditions and cleanup

033 supports compiler-confirmed numeric, Boolean, enum and pointer values.
Advice normalizes each test with a parenthesized comparison against zero
before AndAlso. This avoids changing truth when the two operands have
different numeric or pointer types. Each condition still evaluates once,
and the second evaluates only when the first is true. UDT condition overloads
need a separate selected-conversion proof and are not yet covered by 033.
034 changes neither the expression nor its selected condition conversion.

FreeBASIC statement If destroys its condition temporaries before evaluating
the nested test. AndAlso lowers through an IIf and can retain the left
temporary while evaluating the right operand. Thus a superficially identical
truth table is not enough. The analysis indexes compiler-selected destructor
calls and managed-string cleanup by their statement owners. Temporary-
destructor receipts at the original expression range provide another check.
A cleanup-sensitive outer test remains nested, including a scalar field read
from a temporary UDT and compiler-remapped source locations.

Body scope, labels and comments must survive any manual refactor. There is no
automatic rewrite that discards them. Statement, node and cleanup queries
share explicit bounded-work failure paths; exhausting a budget is not a clean
analysis result.

## Verification

test_branch_structure.ps1 checks independently marked physical locations,
included bodies, both policies independently, ignore and suppression behavior,
renamed variables, default/source-only silence and accepted or damaged real
models. Its encoding section covers unmarked bytes and UTF-8/16/32 BOMs on
Windows-hosted Windows and Linux semantic targets. That is not native Linux
execution.

The native oracle checks values and call order for numeric conditions and
ElseIf flattening, pointer truth with a zero low byte, and a counterexample
whose destructor trace changes when conditions are combined. The native
UDT ElseIf cases also compare the selected Integer cast and its call trace
against a disagreeing Boolean cast, without attempting to merge UDT tests.
Candidate results are recorded separately from installed-release verification. A
full-regression or upstream-completion claim requires its own passing evidence.

## Upstream definitions

The branch-structure policies adapt [Ruff SIM102](https://docs.astral.sh/ruff/rules/collapsible-if/),
[Ruff PLR5501](https://docs.astral.sh/ruff/rules/collapsible-else-if/),
[Pylint R5501](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/else-if-used.html)
and [Clippy's conditional-wrapper checks](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/collapsible_if.rs).
The [clang-tidy nested-If implementation](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/readability/RedundantNestedIfCheck.cpp)
also distinguishes mergeable structure from unsafe conversions and scopes.
These definitions motivate the policies; they do not supply FreeBASIC type
or lifetime evidence.

<!-- end of BRANCH-STRUCTURE-CHECKS.md -->
