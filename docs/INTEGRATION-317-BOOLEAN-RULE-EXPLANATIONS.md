# Ruleset .317: Boolean rule explanations

Ruleset `.317` replaces generic summaries for `FBL-BOOL-001` through `004`,
`006`, and `010` through `012` with descriptions of their existing compiler-
selected predicates. It does not change finding eligibility, IDs, messages,
profiles or safe fixes.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-BOOL-001`, `FBL-BOOL-003` | A pointer guard and related access use eager `And` or `Or`; the access is not skipped. The suggested short-circuit operator depends on guard polarity and order. |
| `FBL-BOOL-002` | An array-bound check and the corresponding read use eager `And`, so the read is not skipped when the guard fails. |
| `FBL-BOOL-004` | A built-in equality compares a compiler-confirmed Boolean with integer literal `1`; FreeBASIC True is `-1`. |
| `FBL-BOOL-006` | Built-in `Not` is applied directly to an ungrouped comparison. Group the comparison when the intended operation is to negate its result. |
| `FBL-BOOL-010` | An `ElseIf` integer range is wholly covered by the immediately preceding `If`/`ElseIf` range on the same stable local. Width, sign and range facts must prove it. |
| `FBL-BOOL-011` | Eager `Or` combines a comparison with a nonzero integer constant. The result is truthy when evaluated, but both operands still evaluate. |
| `FBL-BOOL-012` | Distinct-value comparisons on the same stable integer local form an always-true not-equal `Or` or an always-false equality `And`, when compiler ranges prove the relation. |

The summaries distinguish eager and short-circuit operations and avoid
name-based type guesses. VS Code uses them through Explain Inspection and
Browse Inspection Rules; diagnostics retain stable rule IDs and JSONL remains
available to editor agents.

The `.317` candidate remains separate from the Linux `.292` default and
packaged Windows `.280` commands. No behavior fixture, whole-tree suite or
release promotion is claimed for this explanation update.
