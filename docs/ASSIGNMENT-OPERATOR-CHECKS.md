# Assignment operator checks

`FBL-ASSIGN-003` reviews built-in reassignment of a pure expression containing
its destination exactly once. `FBL-ASSIGN-004` warns when compound assignment
repeats its destination in the same right-hand operation. Both use accepted
compiler assignment inputs, original EX operators and typed storage forests.
Neither parses operators or names from source text, and neither edits source.

All FreeBASIC compound operators are considered: arithmetic, integer division,
remainder, bitwise operations, shifts, power, concatenation and short-circuit
AndAlso/OrElse. Scalar numeric domains, Boolean and enum values, strings,
fields, array elements and pointer dereferences use their native contracts.
Pointer addition/subtraction requires a scalar element count; the lowered byte
stride does not supply the original source operand.

Only genuinely commutative operations can match the target on the right.
Subtraction, division, remainder, shifts, power, implication, concatenation and
short-circuit operators preserve operand order. Floating addition/multiplication
permit the repeated-target warning, but not commuted rewrite advice. Written
casts of the matching operand are excluded; compiler-selected promotions are
distinct from those source casts. Overloaded operations remain excluded.

Compiler capability `original-logical-storage-trees` retains original logical
operand trees before branch/IIF lowering consumes them. They are metadata,
not executable graph roots. Nested logical inputs retain their order and
must have built-in numeric/pointer truth conversion and pure storage. An
unknown call or address computation prevents rewrite advice. The compound
warning can retain an unknown other operand because it offers no rewrite.

The production and independent readers check native EX ownership, module and
symbol identities, original operand types, complete forests and bounded node
counts. Missing or damaged required facts cause an operational failure before
findings are published. Physical revisions and assignment destination origins
are validated; macro findings use the accepted invocation site.

The new transport records are `K expression <id> logical-storage` with decoded
payload `left-root TAB right-root TAB node-count`, and `logical-tree:<node-id>`
properties on that same expression. Node payloads share assignment storage's
16 fields: class, dtype, subtype, symbol, operator, options, byte offset, index
scale, three conversion flags, constant kind/value, two children and coverage.
The native EX supplies the original operand identities and their module. Root
one is the left input; preorder identities increase along edges. Each forest
contains at most 65,536 nodes and depth 64; the compiler owns at most 64 MiB
of logical snapshot slots and payloads per module, released on reset.

Tests: `test_numeric_assignment_semantics.py` preserves the original encoded,
macro, include and BYREF cases. `test_assignment_operators_extended.py` checks
the operator families, target domains, storage places and quiet controls.
Native value/evaluation and damaged-record controllers live in `audit-tools`.

<!-- end of ASSIGNMENT-OPERATOR-CHECKS.md -->
