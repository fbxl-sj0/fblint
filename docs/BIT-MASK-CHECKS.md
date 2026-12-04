<!--
    Project: fb-linter
    File: BIT-MASK-CHECKS.md
    Purpose: Describe compiler-valued constant and ineffective mask comparisons.
    Responsibilities: Selected conversions, original inputs and coverage limits.
    This file intentionally does NOT claim whole-tree or release qualification.
-->

# Integer mask comparisons

`FBL-NUM-019` proves a constant result using forced integer bits and selected
numeric ranges. It handles built-in AND/OR/XOR comparisons, all six relations,
zero masks, signed negative masks and values retained before constant folding.
Compiler-owned operand selections determine promotions and comparison types.
Named constants, folded calculations and explicit casts use their actual values.

`FBL-NUM-035` identifies OR/XOR bits that cannot affect crossing an aligned
comparison boundary. This includes non-power-of-two boundaries: changing only
bits zero through two cannot affect whether an integer is below 24. Greater-than
and less-or-equal use the successor boundary. Signed order, zero and negative
boundaries, narrowing, truncation and sign extension retain their actual types.
Masks reaching the boundary remain quiet. Equality is a separate forced-bit proof.

Both rules consume original EX operations, selected E operands, exact C values
and target Y type records. The implementation does not parse source expressions
or reproduce the compiler's promotion rules. A bounded cast chain preserves
conversion order. Calls, fields and arrays can supply the unknown operand;
diagnostics never authorize removal of its side effects. Overloaded operators,
unevaluated queries, inactive inputs and nonconstant masks cannot establish these
proofs. Stronger constant-result advice takes precedence over unchanged-boundary
advice. An enabled type-boundary policy retains its own constant comparisons.

The original Clippy source and fixtures are pinned to commit
`932444c1ed6d3060d80d432dbaa7a67dcfae5a55` in
`UPSTREAM-AUDIT-BIT-MASK-184-UPSTREAM.json`. The unsigned fixture projection
contains 224 vectors on each frontend target. Separate FreeBASIC controls cover
signed values, named constants, narrow shifted values, overloads, native widths,
macros and explicit conversions. Rust's 128-bit integer and external procedural
macro policies have no direct FreeBASIC analogue.

Malformed genuine models exposed three contract gaps. Both readers now reject
raw N/E datatypes outside the unsigned 32-bit carrier, C integers outside their
signed or unsigned 64-bit carrier, and selected numeric facts under an explicitly
unavailable capability. Bounds are checked before native conversion. The existing
Cva_List invalid-type sentinel remains accepted; older models without the numeric
capability retain their structural validation. These are reader repairs and
require no exporter change or compiler rebuild.

Qualification uses 26 focused controls with 43 positive sites per target,
six encodings, root/include/suppression cases and ordered serial/four-worker
parity. Four frontend models preserve full/off emission bytes. Two Windows
native backends execute 22,876 independent observations, including five quiet
counterexamples on each backend. Six legacy fixture cases, nine atomic damaged
model refusals, 35 unchanged explicitly selected numeric comparison controls,
two existing varargs contract tests and core CLI checks provide additional
coverage. The receipt is `UPSTREAM-AUDIT-BIT-MASK-184-QUALIFICATION.json`.

The unscoped strict numeric runner retains separate API/assignment operational
gaps and remains unqualified. Later externally owned source changes are outside
the private-image qualification. Installed tools are preserved; whole-tree,
combined-release and native Linux execution qualification remain separate.

<!-- end of BIT-MASK-CHECKS.md -->
