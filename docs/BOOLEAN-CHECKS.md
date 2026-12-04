<!--
    Project: fb-linter
    File: BOOLEAN-CHECKS.md
    Purpose: Describe compiler-owned Boolean checks and their evidence limits.
    Responsibilities: Explain policies, macro recovery and verification scope.
    This file intentionally does NOT promise automatic source rewrites.
-->

# Compiler-owned Boolean checks

Ruleset 2026.10.049 shares one schema-27 expression graph among four existing
diagnostics. No diagnostic ID or FBC change is required.

Ruleset 2026.10.050 reuses that graph for the broader Boolean comparison check
and two independent opt-in [comparison conventions](COMPARISON-CHECKS.md).
Physical comparison O/EX closure is now checked without mistaking call argument
wrappers for new operators. The original four policies are unchanged.

Checkpoint .185 completes four [upstream Boolean comparison targets](UPSTREAM-BOOLEAN-COMPARISONS.md)
through `FBL-BOOL-014`. Original typed inputs cover folded comparisons and
compound macro values; unevaluated SIZEOF inputs stay quiet. Enabled and
disabled multiline/custom assertions use compiler identities and the existing
guarded assertion query. Comparison-only preparation can use complete original
H/E/EX coverage without an unnecessary preprocessing replay. Genuine replay's
exact frame matcher is unchanged. Missing or contradictory facts fail before
publication. Result type and one evaluation are preserved; no automatic rewrite
or new compiler build is required.

Ruleset 2026.10.051 adds [compiler-owned Boolean algebra](BOOLEAN-ALGEBRA-CHECKS.md).
Three existing physical-line checks now use this operand graph, and three
independent checks cover double Not, evaluation-preserving De Morgan forms
and the unordered case in negated floating comparisons.
Not and logical operators also require physical O/EX receipt closure.

`FBL-DESIGN-002` counts the recursive clauses of parsed IF/ELSEIF conditions.
The default limit is five, and explicit selection remains required. Parentheses
preserve their child's count. Built-in AndAlso/OrElse combine child counts;
And/Or combine them only for normalized Boolean operands. Integer masks,
overloaded operators, calls, NOT, casts and comparisons are single atoms.
Logical integer truth tests still count as clauses. Continuations and include
files use compiler ownership rather than a physical-line approximation.

`FBL-NUM-007` follows built-in Boolean And/Or operands. The right side must have
positive safe-evaluation evidence: scalar integral/Boolean/pointer loads,
compiler-folded constants, groups, NOT, safe integral comparisons and logical
compounds of such values. The left side can contain a call because the proposed
short-circuit form still evaluates it. Calls on the right, indexing,
dereferencing, unknown casts, potentially trapping arithmetic, and runtime
floating-point/string operations are not assumed safe. No function-purity or
concurrency contract is invented. This is advice, not an automatic rewrite.
Clippy's Rust rule uses different operand shapes, so its mapping stays partial.

`FBL-BOOL-027` requires a compiler-owned comparison and compiler values for both
operands and the complete result. EX preserves the operator even after the
compiler folds its E node to CONST and clears the operator-kind field. Numeric,
byte-string and wide-string values come from C facts, not variable initializers.
Runtime operands, overloads, comments and inactive preprocessing are not claims.
Assignments, returns, arguments and nested comparisons share this query.

`FBL-BOOL-007` uses owned IF/ELSEIF expressions, not a shorter constant child.
Ruleset 2026.10.052 replaces its schema-27 physical IIf test-role consumer with
the same [compiler-owned argument roles](CONDITIONAL-RESULT-CHECKS.md) used by
opposite Boolean and integer result policies. Folded, continued, included,
mapped and proved-expanded IIf tests share that query. General Boolean
minimization remains separate work; the broad mappings stay partial.

## Missing macro operands

The installed compiler can accept a macro-only condition without exporting an
E operand graph, because the expression's physical source range collapses.
The consumer asks the same compiler for its preprocessed input, then asks it
to export a full model of that input. This does not introduce a macro parser.

The expanded model must identify the requested input and the same producer.
Parsed statement counts, token identities and categories must match. Every
pre-load AST node must match its original statement/parent position, operator,
type, stable source binding, constant value and relevant class payload.
Literal storage names and compiler-temporary names are not source identities;
their types, values and graph positions still participate in the comparison.
Only proved missing queries are consumed, and reporting retains the original
statement or macro-invocation anchor rather than temporary-file coordinates.
Repeated unlocated operators at one anchor can coalesce as one source claim.

FBC's -pp output must not be combined with -r: that combination appends backend
code to the preprocessed BASIC. The standalone -pp output also drops the input
BOM. A Unicode root's output receives a UTF-8 BOM to preserve wide-literal
parsing before the typed proof. Mixed include encodings or non-ASCII units that
the compiler's byte output cannot reproduce can still fail the proof. That is
an explicit analysis error, not permission to accept different semantics or
report a clean run. FBC itself is not modified to fill this producer gap.

The original index, aliases and scratch fields are restored on every secondary
query outcome. Only reserved temporary siblings are deleted. Header
suppressions are initialized independently of the later physical constant
pass, and findings at the same original header site are deduplicated across
roots.

## Bounded failure behavior

The consumer allows 250,000 expressions/operand records and parsed statements,
one million clauses in a condition, one million N records before frame capture,
and 16 MiB of replay payload or generated Unicode input. These are consumer
budgets, not FBC limits.
Missing NT, required OWN, keyword identities or needed operands, failed
compiler queries, mismatched frames, and exhausted budgets fail this rule
family before any of its staged findings are published. Record order separately
proves statement ownership, so removing a leaf OWN does not silently succeed.

## Regression entry points

Run `test_boolean_rules.ps1` against an explicit binary. Its source section
checks reviewed sites on Windows/Linux-selected models and six source
encodings; its policy section covers legacy findings and root/header
suppression isolation. The receipt section uses real win32/win64/Linux exports,
damaged receipts, repeatable production-reader queries and budget controls.
`test_constant_rules.ps1` retains the full older comparison/IIf contracts,
including intentional new macro findings. Native fixtures use -w all -exx.

Windows-hosted Linux models/front-end compilation are not native Linux
execution. A focused suite pass is not a complete test_all.ps1 pass. The audit
checkpoint records the exact shipped binary, frozen inputs and measured cases.

The clause policy adapts [Ruff PLR0916](https://docs.astral.sh/ruff/rules/too-many-boolean-expressions/)
and [Pylint R0916](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/too-many-boolean-expressions.html).
The constant-comparison policy adapts [Ruff PLR0133](https://docs.astral.sh/ruff/rules/comparison-of-constant/)
and [Pylint R0133](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/comparison-of-constants.html).
These are shared FreeBASIC implementations, not four independent new checks.

<!-- end of BOOLEAN-CHECKS.md -->
