# Ruleset .311: array safety rule explanations

Ruleset `.311` expands the runtime and catalog summaries for the existing
`FBL-ARR-002` through `FBL-ARR-013` checks. It does not change rule
eligibility, IDs, messages, profiles or safe fixes.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-ARR-002` | A constant-shape `ReDim Preserve` changes a lower bound relative to the preceding resize of the same array. |
| `FBL-ARR-003` | A constant-shape `ReDim Preserve` changes an inner dimension upper bound relative to the preceding resize. |
| `FBL-ARR-004` | A local dynamic-array element read occurs before allocation is observed on the analyzed path. |
| `FBL-ARR-005`, `FBL-ARR-006` | A compiler-selected FOR counter starts at zero or one while the indexed dimension has a different resolved lower bound. |
| `FBL-ARR-007` | An element read follows `Erase` of dynamic storage without an intervening resize. |
| `FBL-ARR-008` | A compiler-selected dynamic resize occurs in nested loops without detected geometric capacity growth. This is review advice, not a performance guarantee. |
| `FBL-ARR-009` | A local array is written and later resized without `Preserve`, discarding existing elements on the analyzed path. |
| `FBL-ARR-010` | A direct call supplies fixed storage to a source procedure that unconditionally resizes the corresponding fixed-array `BYDESC` parameter. |
| `FBL-ARR-011` | A compiler-selected constant index is outside resolved dimension bounds. Unknown bounds and unevaluated accesses are quiet. |
| `FBL-ARR-012` | A proved compiler-selected Rnd index range exceeds a resolved dimension bound. |
| `FBL-ARR-013` | A stable compiler-selected FOR index range exceeds the indexed array dimension bounds. |

The summaries state the major conservative boundaries and do not suggest
automatic rewrites. VS Code's Explain Inspection and Browse Inspection Rules
consume these summaries from the candidate CLI; Problems keeps the existing
rule IDs, and JSONL remains available to editor agents.

The `.311` candidate remains separate from the Linux `.292` default and
packaged Windows `.280` commands. No focused behavior fixture, whole-tree
suite or release promotion is claimed for this explanation update.
