<!--
    Project: fb-linter Boolean readability checks
    File: CONDITIONAL-READABILITY-CHECKS.md
    Purpose: Document explicit advice for If/Else assignments and IIf expressions.
    Responsibilities: Rule scope, compiler evidence, exclusions and editor behavior.
    This file intentionally does NOT claim universal rewrites or upstream coverage.
-->

# Conditional readability checks

Rules `FBL-BOOL-046` and `FBL-BOOL-047` are explicit-only lint checks. They use
compiler-owned schema-27 expressions, bindings, types and statement ownership.
They provide advice and do not emit automatic repairs.

Select a rule with `--select FBL-BOOL-046` or `--select FBL-BOOL-047`, or add the
ID to the project's `fblint.toml` selection. Both rules require an accepted
compiler model. Incomplete input produces an analysis failure for an explicit
selection; the check does not fall back to matching source text.

## FBL-BOOL-046: same-destination If/Else values

The check looks for a physical `If` with one `Else` arm where each arm contains
one accepted built-in assignment to the same compiler-bound destination. The
condition, destination and values must have compatible compiler types. The
condition and both values must fall within the check's bounded pure-expression
grammar. This makes the diagnostic a readability suggestion for considering
`IIf`, not a claim that every two-arm assignment should be rewritten.

Calls, macro-expanded branch bodies, multiple statements, nested control flow,
ambiguous destinations, non-built-in stores and values with managed cleanup
effects stay quiet. Scope ownership and source assignment receipts are indexed
with bounded per-run arrays before any finding is published.

## FBL-BOOL-047: inverted IIf condition

The check reviews a compiler-selected `IIf` whose condition is built-in Boolean
`Not`, or `Not` applied to a built-in comparison with canonical truth results.
The expression and both result arms must retain the same accepted compiler
type. Swapping the arms can remove the negation while preserving evaluation of
the condition once. This is advice only; no expression is rewritten.

Integer bitwise complement is not treated as Boolean inversion. Unresolved
expressions, unsupported types, incomplete IIf inputs and missing source
locations do not produce an approximate finding.

## VS Code and automation

`--explain FBL-BOOL-046` and `--explain FBL-BOOL-047` provide the rule summary,
selection command and suppression form. JSONL reports identify findings by
rule ID. The VS Code extension can present them through standard diagnostics
and its inspection details; there is no Quick Fix because neither check marks a
rewrite safe.

The historical upstream audit reserved BOOL-043 for a different rule identity,
and the current product uses BOOL-045 for identical IIf arms. These checks use
BOOL-046 and BOOL-047 to keep those identities distinct. No upstream inventory
credit is claimed for this integration.

<!-- end of CONDITIONAL-READABILITY-CHECKS.md -->
