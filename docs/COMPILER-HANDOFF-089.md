# Generated operator declaration locations and origins

No compiler edits, rebuilds or installation were performed for ruleset .089.
The other compiler task owns that work. This is a location-quality request,
not a prerequisite for the new operator-policy diagnostic to count overloads.

The pinned image SHA256 is
`83166DEAB34BAB87AE9538ADA337FAE61B1C652BED53ECD355675EF5C6D30160`.
`tools/operator-policy-probe.bas` and `tools/operator-policy-nested-probe.bas`
retain accepted native examples.

When a generated procedure header has equal logical opening and ending
coordinates, `hSemanticModelExportDeclaration()` returns before marking the
symbol declared. Its final `T` origin can therefore be `compiler` even though
the parser accepted a user operator. A nested macro body retains its `F`
operator identity, owned `BLK` and `MR construct ... start` invocation, so the
linter can recover that body honestly. A wholly generated zero-formal
prototype can retain its `F/T` identity without a declaration or body site.
FBL-DESIGN-011 reports that prototype as explicitly unlocated.

An additive improvement could retain original procedure declaration identity
and macro ancestry even when no physical extent exists. Mark a real accepted
source declaration independently of whether `DCL/LOC` can represent its range.
Do not conflate unmarked source with compiler synthesis. Keep physical `LOC`
and macro invocation anchors separate, and retain canonical prototype/body
relations. Current clients should continue to reject invented editable ranges.

Audit other consumers of `T` origin before changing producer semantics. Some
existing linter rules treat `compiler` as an exclusion; this new rule does not.
The current compiler synthesizes only same-type `Let` operator contracts,
which the policy excludes by resolved copy signature instead of origin.

The numeric preprocessor suffix loss, statement-boundary receipts and wholly
generated unary operand gap from handoffs .086 through .088 remain separate.

<!-- end of COMPILER-HANDOFF-089.md -->
