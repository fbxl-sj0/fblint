# Selected member role facts, 2026-10-15

The common producer and reader contract is ready for the union-policy worker.
This contribution adds no public rule and closes no upstream inventory row.

Private compiler: `bin/fbc-audit-integration.exe`, SHA-256
`B6E9B1AF13B29241C91200EAC7B7C07D4F9A649F0A35F09CD2E306C7EAD21B71`.
Installed producer `bin/fbc-semantic.exe` remains 17C0FE and does not advertise
the new capability. The qualified combined .237 reader is SHA-256
`AA000BF904288986FF350E9B8AE1501F659AE8788E3C5FAF82447270BA82182A`.

## Contract

Require schema-27 per-module `selected-member-roles=available`. Full export
with macro provenance provides it. Bindings-only, expressions-only and
macro-compact export mark it unavailable and omit these properties.

The actual selected FIELD symbol owns each immutable K property:

| Property | Decoded payload |
| --- | --- |
| `selected-member-binding-<B ordinal>` | role TAB receiver S identity |
| `selected-member-reference-<reference identity>` | role TAB receiver S identity TAB MI identity |
| `selected-member-count:<module identity>` on the global namespace | independent total, including zero |

Payloads occupy one escaped K value. The first form claims an exact existing
B reference. The second claims the exact existing
`MR symbol <FIELD> <MI> reference-<identity>`. Preserve their existing LOC/MR
origins for publication; this extension does not invent physical ranges.

`expression` and `type` identify the parser's object-member and type-member
grammars. Their receiver is the aggregate used for lookup, independently of
the selected field's declaring owner. This matters for anonymous/inherited
members. `symbol` has receiver zero and identifies references outside those
grammars, such as an assembler field offset. It is not an object expression.
Unevaluated object expressions still have expression role. No role proves
execution, active union state or lifetime safety.

Intermediate selections are captured before lowering. Two uses of one field
in a mixed expression/type macro have distinct occurrence properties; their
shared field and invocation identities must not substitute for the role.
Builtin OffsetOf remains an expression in FreeBASIC because it expands a
macro. Use the actual selected MD/T definition and origin if the policy
distinguishes it from an ordinary source macro or source redefinition.

The native reader validates complete B/MR coverage, same-module identities,
canonical bounded numbers, immutable keys and module counts before exposing
accepted facts. An enabled consumer must refuse unavailable coverage instead
of guessing a role from source, final AST nodes or overlapping field offsets.

## Evidence and ownership

- `SELECTED-MEMBER-COMPILER03.json`: private incremental compiler build,
  actual exit zero, zero source drift; installed producer unchanged.
- `SELECTED-MEMBER-PRODUCER-QA05.json`: registered independent-reader tests on
  GCC, Clang and LLVM, exact physical selections/receivers and mixed/nested
  macro roles, exact binary/text parity, unchanged backend emission, three
  unavailable export modes per backend, 42 corruption refusals and no drift.
- `COMBINED-237-MEMBER-ROLES03.json`: actual combined reader accepts genuine
  text/binary and legacy-producer models, then atomically rejects all fourteen
  corruptions, including duplicate observations. Seventeen controls pass.
- `SELECTED-MEMBER-SOURCE-LINT01.jsonl`: both affected compiler BASIC files,
  zero warnings. `COMBINED-237-SOURCE-LINT01.jsonl`: seven affected linter and
  fixture BASIC files, zero warnings.

QA01/02 caught initial wire-encoding mistakes. QA03 caught a binary/text
max-error-option mismatch in the test harness. Native ROLES01 used distinct
backend output paths and therefore distinct context facts; ROLES02 exposed
the missing duplicate check in the independent reader. The final receipts
above supersede those failures. No fixture was executed.

Compiler edits are confined to `tooling/semantic-model.bas` and
`parser/expressions/parser-expr-variable.bas`; the serial module observer
retains no AST pointers. The independent validator is
`tests/semantic-sidecar/semantic_member_selections.py`, with registered cases
in `member_selection_inputs.py` and `test_sidecar.py`. The native validator is
`src/fb_linter_semantic_member_selections.bi`, linked from the shared graph
reader, with immutable-key refusal in `fb_linter_semantic_schema27.bi`.
The schema documentation describes the wire contract.

The private compiler also retains the earlier virtual selected-operation and
REDIM observations. Its capacity qualification and promotion remain separate.
The easy worker owns FBL-DESIGN-015; no union consumer or inventory closure is
claimed here. Shared source holds are released. Two later capacity-reader
edits were preserved outside the .237 build snapshot; live entire source is
not claimed qualified by that image.

The original B6E9B1 private-image identity above is historical. The fixed
compiler slot now contains 5D2F80E3 after source-memory integration; current
image and source-snapshot boundaries are in SOURCE-MEMORY-FACTS-HANDOFF.md.
No installed compiler replacement is implied.

<!-- end of SELECTED-MEMBER-FACTS-HANDOFF.md -->
