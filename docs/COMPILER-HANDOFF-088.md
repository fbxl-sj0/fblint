# Unary operand coverage handoff

The user confirmed that another task is editing FBC. No compiler source,
compiler image or shared installation is changed by the .088 linter batch.
The consumer and its tests use the pinned E: compiler image with SHA256
`83166DEAB34BAB87AE9538ADA337FAE61B1C652BED53ECD355675EF5C6D30160`.

FBL-NUM-040 uses existing native E/EX/LOC facts to distinguish repeated
built-in signs from overloaded calls. Folded constants, unary-plus removal,
grouping and physical continuations are supported. The compiler source
reference points are `parser/expressions/parser-expr-unary.bas`,
`ast/nodes/ast-node-uop.bas` and `tooling/semantic-expressions.bas`.

`tools/unary-sign-gaps.bas` compiles. Three of its four cases are now covered
by existing receipts; the wholly generated pair still has no unary graph:

| Physical line | Native expression | Consumer result |
| --- | --- | --- |
| 10 | `double_signs(macro_value)` | Missing both unary identities and edges |
| 11 | `single_plus +3` | Detected through E/EX and MR invocation origin |
| 12 | `++macro_value` | Detected through outer EX and retained inner E operation |
| 13 | `--macro_value` | Detected through outer EX, constant E and native O dispatch |

Please retain unary expression identities and their operand edges even when
the expression includes nonphysical tokens. Each operation needs actual
built-in/overloaded classification after native overload selection. A folded
result must retain its parsed unary operation and operand identity. Attach
normal macro MR ancestry for generated operator tokens and mapped operator
LOC for physical tokens independently of whether the entire expression is
physical. Grouping needs the same identity continuity across these cases.

Add a coverage capability when this observation set is complete. Existing
`source-operand-graph = partial` alone cannot establish complete unary
coverage. New facts should be additive, with explicit unavailable/partial
states for older producers. Test nested, discarded and inactive expansions,
repeated includes, #line, all six encodings, UDT overloads returning both
UDT and numeric results, and target/dialect controls before publication.

No local macro expander or weakened compiler replay-equivalence guard is
requested. The separate numeric suffix replay defect and .087 statement
boundary requests remain outstanding in their existing handoff documents.

<!-- end of COMPILER-HANDOFF-088.md -->
