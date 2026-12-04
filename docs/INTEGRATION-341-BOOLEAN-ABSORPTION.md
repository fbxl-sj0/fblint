# Ruleset 2026.12.341: nested Boolean absorption

Ruleset `.341` extends `FBL-BOOL-020` from a one-level absorption check to a
bounded tree using the same complementary built-in operator. Examples include:

- `a And ((a Or b) Or c)`
- `a Or ((a And b) And c)`
- the corresponding `AndAlso`/`OrElse` forms

The repeated atom must have the same compiler binding and nested-`Not` parity.
Every leaf in the nested tree must be a stable local Boolean value, and every
internal node must use the same built-in operator. A 64-level depth cap and
the existing lookup budget bound traversal.

Calls, fields, indices, aliases, mixed operators, unsupported leaves and trees
at or beyond the cap are not reported. Eager and short-circuit families remain
distinct. The advice preserves the original result type and does not rewrite
source. Inventory mappings remain partial; this subset does not claim general
Boolean minimization.

VS Code continues to receive the rule through its CLI list, hover and Explain
Inspection interfaces. Stable IDs and JSONL remain available to AI clients.

The candidate is `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_341`;
its build and CLI evidence are recorded in the `.341` static review checkpoint
in `fblint_289_static_review.md`. No behavior fixture or whole-tree
qualification was run for this extension.
