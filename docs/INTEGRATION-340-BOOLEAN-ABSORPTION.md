# Ruleset 2026.12.340: stable-local Boolean absorption

Ruleset `.340` extends the existing explicit `FBL-BOOL-020` analysis with a
narrow one-level absorption proof, such as `a And (a Or b)` and
`a AndAlso (a OrElse b)`.

The repeated atom must resolve to the same compiler-bound local Boolean value
with the same nested-`Not` parity. The remaining operand must also be a
compiler-bound local Boolean value. Grouping is allowed. Eager `And`/`Or` and
short-circuit `AndAlso`/`OrElse` must stay within their own matching families.
The advice uses the existing result-type preservation helper and does not
rewrite source.

This proof excludes calls, properties, fields, indices, aliases, shared/static/
ByRef/external storage, mixed operator families and deeper absorption. It
reduces one subset of the Boolean simplification backlog; upstream mappings
remain partial and no inventory credit is claimed.

The VS Code rule browser, hover and Explain Inspection receive the expanded
`FBL-BOOL-020` summary through `--engine all --explain FBL-BOOL-020`. Stable
rule IDs and JSONL diagnostics remain available to AI clients.

The full-source candidate build and CLI evidence are recorded in the `.340`
checkpoint of `fblint_289_static_review.md`. No focused behavior suite or
whole-tree qualification was run for this extension.
