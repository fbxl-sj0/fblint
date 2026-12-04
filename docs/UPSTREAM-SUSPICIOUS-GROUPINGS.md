<!--
    Project: fb-linter upstream audit
    File: UPSTREAM-SUSPICIOUS-GROUPINGS.md
    Purpose: Explain compiler-bound related-operation review.
    Responsibilities: Pattern, semantic boundaries and qualification evidence.
    This file intentionally does NOT infer programmer intent or authorize edits.
-->

# Suspicious operation groupings

`FBL-NUM-050` reviews related built-in operations for an exceptional pair of
operand identities. It follows Clippy's `suspicious_operation_groupings` at
commit `932444c1ed6d3060d80d432dbaa7a67dcfae5a55`; the implementation and original
tests are pinned in `UPSTREAM-AUDIT-SUSPICIOUS-GROUPINGS-201-UPSTREAM.json`.
The upstream rule is a nursery advisory with known unusual-expression false
positives. A warning asks for review; it does not prove intent or authorize a
replacement. FreeBASIC strict/default numeric analysis and explicit selection
include this rule. Suppress intentional patterns at their operator sites.

The consumer walks original EX operands and their parsed source predecessors.
It compares typed operand shapes and ordered canonical symbol identities,
including nested fields, named constants, array storage and index inputs.
Related child operations are collected in parser order, with parentheses and
unary wrappers handled as the upstream traversal handles them. Mixed groups
are checked together and by operator kind. Dedicated repeated-operand rules
own equal operands for operations which already have a stronger diagnosis.
Pending findings are deduplicated by original expression identity.

Source call operands retain their selected procedure or pointer identity,
formal modes and types, original written argument inputs, defaults and
receivers. Native ARG order follows the ABI, so formal ordinals establish
explicit argument order. Hidden This is outside the ordinary parameter table;
virtual signatures copy it into their first explicit slot and retain a separate
static-target relation. The consumer respects these compiler layouts. It does
not require pure calls, stable values or private storage because it compares
identities and offers no rewrite. Calls, conversions and evaluation order stay
untouched.

Unsupported shapes, overloaded operators, differing types or structures,
unevaluated input and macro-generated operators do not establish a pattern.
Cdecl variadic tails use the native CALL argument count and reversed ARG chain
to recover written order. Each fixed slot must agree with its selected formal;
tail arguments share the final vararg marker but keep distinct written slots.
Hidden receivers are outside that order. Original input paths retain the actual
caller types rather than treating the untyped marker or default promotions as
a formal type contract. Empty tails and direct, indirect and virtual calls are
covered. Missing, inconsistent or cyclic argument chains refuse atomically.
Complete required capabilities, original inputs and physical reporting origins
are mandatory. Missing evidence, excessive depth or exhausted shared work
budget refuses before any pending finding is published. Local call argument
allocation is charged to that budget before allocation. Method receivers never
stand in for explicit argument slots.

The `.222` fixture translates all 24 positive examples in the pinned upstream
UI test and adds FreeBASIC array and scalar cases. Its scalar three-pair case
has two distinct operator sites, so the matrix expects 29 findings rather than
counting one finding per positive source line. Focused qualification also
covers six encodings, three dialects, two compiler targets, physical line
remapping, call arguments and operands, defaults, ByRef barriers, indirect
calls, direct and virtual method receivers, suppression, quiet controls,
genuine replay and atomic damaged/stale/unavailable-model refusals. Current
receipts determine which checks have actually passed; this description alone
is not qualification. Native Linux execution and automatic fixes are not claimed.

The `.225` extension adds five exact variadic fixture sites, ordered jobs 1/4
parity across six encodings and Windows/Linux compiler facts, direct and virtual
method receivers, and quiet order/arity/type/target controls. Four damaged or
stale-model controls refuse before pending findings are published. Qualification:
`VARIADIC-GROUPING-225-FOCUSED02.json` (33 cases) and
`VARIADIC-GROUPING-225-EXISTING01.json` (42 existing cases).

<!-- end of UPSTREAM-SUSPICIOUS-GROUPINGS.md -->
