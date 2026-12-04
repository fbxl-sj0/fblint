# Ruleset 2026.12.342: compiler-valued array indexes

Ruleset `.342` extends `FBL317` when the compiler provides a constant value
for the original array index but the selected index expression has no constant
receipt. The linter uses the original value only when both original and
selected expressions have built-in integer types and the value fits the
selected index type unchanged. Selected constants continue to use the
compiler-selected value directly.

The bounds must still come from a source-declared fixed array in the accepted
scope. Dynamic/redimensioned/erased arrays, pointer/heap regions, member or
qualified storage, unknown conversions, variable indexes and path-sensitive
ranges remain outside the rule. The rule remains a partial upstream mapping.

`FBL317` now has matching `array safety` family and explanation values in the
runtime, generator and rule index. VS Code uses those values through its
existing rule browser, hover and Explain Inspection interfaces; AI clients
continue to receive stable rule IDs and JSONL diagnostics.

The candidate build and CLI evidence is recorded in the `.342` static review
checkpoint in `fblint_289_static_review.md`. No behavior fixture or whole-tree
qualification was run for this extension.
