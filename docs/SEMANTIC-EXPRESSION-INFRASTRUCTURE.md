<!--
Project: fb-linter
File: SEMANTIC-EXPRESSION-INFRASTRUCTURE.md
Purpose: Explain shared compiler-fact queries for the remaining upstream audit.
Responsibilities: Contracts, adoption order, regression evidence and honest limits.
This file intentionally does NOT count infrastructure as completed diagnostics.
-->

# Shared expression infrastructure

Ruleset 2026.10.107 adds a reusable consumer layer over the compiler's additive
schema-27 parser receipts. The producer already supplies these observations;
this batch does not edit or rebuild the shared compiler.

The old reader retained expression K properties but did not validate their
groups. Individual rules consequently had to reconstruct ownership and types
from raw numbered fields, or stay restricted to physical source text. The new
reader validates the groups before any rule can use them. Typed queries then
preserve the distinctions that those rules need.

| Compiler fact | Shared query | Important distinction |
| --- | --- | --- |
| E and NT | `SemanticExpressionRead`, `SemanticExpressionSameType` | Symbol identity is not nominal subtype; equal bytes are not equal types |
| EX and selected numeric inputs | `SemanticExpressionGetOperation` | Original input, coerced input and result remain separate |
| Native numeric atom | `SemanticExpressionGetLiteral`, `SemanticExpressionFindLiteral` | A named constant or same-value folded calculation is not a literal |
| Contributing parser observation | `SemanticExpressionPredecessor` | Provenance is not value equivalence, execution or aliasing |
| Assignment and unevaluated size input | `SemanticExpressionAssignment`, `SemanticExpressionGetSizeQuery` | Destination type is not RHS type; SIZEOF input is not executed |
| Parsed string and caller inputs | `SemanticExpressionGetStringIntrinsic`, `SemanticCallArgumentInput` | Original arguments survive folding and ABI conversion |
| Physical or expanded origin | `SemanticExpressionGetOrigin` | A macro invocation is a reporting anchor, not editable expansion bytes |

## Consumer contract

Only consume a query's outputs after a successful return. Missing capability
or evidence means unknown, not false. Queries do not enable a compiler-less
approximation. Clients still need the existing authoritative compiler/version
check and fresh FILE revisions before publishing source diagnostics.

Handles are local to one accepted model epoch. Reset, rejection, secondary-model
suspension and restoration invalidate existing handles. Reacquire them after
restoration. This avoids accidental reuse when another model has the same
expression IDs. The reader remains synchronous and owns all indexed strings.

Recognized property groups require complete, consistent observations and real
owners. Duplicate identical K values are accepted; conflicting values, wrong
domains, forward/foreign operands and malformed selected types are rejected.
E/NT type and pointer widths are cross-checked. Unknown additive properties and
older schema-27 producers remain accepted without acquiring invented facts.

Literal-origin traversal crosses only type/value-preserving grouping and
operator-free precedence observations. It stops at arithmetic, casts, signs
and intrinsics even when the resulting value equals an earlier literal.
Neither this traversal nor a predecessor link is a general expression rewrite.

## First production client

FBL-NUM-041 now uses these shared queries when parsed literal receipts are
available. It supports actual macro-provided floating literals, macro-generated
Int/Fix calls and grouping without scanning replacement strings. The old direct
physical path remains for older producers. Single narrowing, named/computed
values, exact type/value checks, decoded suppressions and atomic publication
keep their original safeguards. No source rewrite is enabled.

## Validation and iteration cost

`test_expression_facts.bas` includes the production readers and query layer.
It can be rebuilt in a few seconds without rebuilding the complete linter or
FBC. `test_expression_facts.ps1` exercises its native projections and damaged
receipts. In this audit, the pinned compiler is under `infrastructure-107/`;
the separately pinned older compiler links the driver and complete linter.

The complete infrastructure run passed 178 cases. Its 72 native cases cover
four dialects, Win64/Win32/Linux x64 and six source encodings, with identical
generated C when export is disabled or enabled. The remaining cases cover
missing/conflicting groups, bad identities, argument bounds, stale handles,
additive compatibility and an older producer. QB uses its actual native keyword
spellings, including `__Ptr`, `__SizeOf`, `Chr$` and `__Trim`.

The first QB matrix attempt used modern-mode keyword spellings and failed
before semantic testing. Correcting that test generator produced the complete
passing matrix. This was a fixture error, not a compiler defect.

The .107 smoke reports four expected rounding sites, including both macro
forms and grouping, and none for the narrowing/computed controls. The existing
79-case rounding regression also passes on the older producer. Source lint
covers eight changed BASIC files: zero errors and 57 reviewed warnings.
Packed declarations follow adjacent reader style, the closed receipt dispatcher
has defensive branch complexity, and the TRIM fixture intentionally trims both
ends. Existing main-file/header warnings are not new defects.

Detailed receipts, source pins and gate results are retained in
`infrastructure-107/` and the qualification document for this batch. Linux here
means native compiler/frontend and emission coverage, not execution on Linux.

All fourteen selected product regression suites passed against the final .107
image. This is an affected-suite gate, not a fresh run of all 105 aggregate
suites. The newest compiler snapshot emits the required models, but its driver
link attempt failed opening `fbextra.x`; the unchanged older compiler links the
driver and linter successfully. The snapshot is not qualified for installation.
Shared compiler and linter installations were left untouched while another
compiler-editing task owns the shared tree.

## Next adoption queue and remaining infrastructure

The inventory's 811 unfinished entries include 229 rationales mentioning
expressions/constants, 102 mentioning macros, and 287 mentioning flow/lifetime
analysis. These keyword counts overlap; they are not counts of completed or
automatically unlocked rules.

The first explicit adoption queue contains eleven entries: Clippy identity_op,
erasing_op, modulo_one, unnecessary_cast, invalid_upcast_comparisons and
unused_rounding; clang-tidy integer-division, sizeof-expression,
implicit-widening-of-multiplication-result and misplaced-widening-cast; and
Ruff RUF057. Their original/selected type, value or operand facts are now
accessible through one tested interface. Each still needs its own semantic
policy, side-effect/overflow constraints where relevant, and rule regressions.
Start with integer rounding and simple integral identities before broad flow.
The exact entries and remaining policies are recorded in
[expression-adoption-queue-107.csv](expression-adoption-queue-107.csv).

This layer does not add path-sensitive dataflow, alias/effect analysis or
external-library contracts. Those remain separate infrastructure projects.
Canonical numeric text is not original spelling; incomplete/truncated canonical
text cannot prove a decimal property. Token-presentation rules still need
original consumed spelling and source ownership, not a replacement-text scan.
The audit disposition is not changed merely because shared infrastructure exists.

The next shared layer is documented in
[SEMANTIC-FLOW-INFRASTRUCTURE.md](SEMANTIC-FLOW-INFRASTRUCTURE.md). It supplies
owned procedure graphs, dominance, cycle membership and may/must fact joins.
It does not turn expression identity into alias or call-effect evidence.

<!-- end of SEMANTIC-EXPRESSION-INFRASTRUCTURE.md -->
