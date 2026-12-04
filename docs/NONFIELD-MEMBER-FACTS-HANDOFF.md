<!--
Project: fb-linter common compiler integration
File: NONFIELD-MEMBER-FACTS-HANDOFF.md
Purpose: Hand off original non-field member roles to the parked union consumer.
Responsibilities: Wire contract, exact producer/reader evidence and remaining work.
This file intentionally does NOT close or install the union-access rule.
-->

# Non-field member facts, 2026-10-15

Private producer: `bin/fbc-audit-members.exe`, SHA-256
B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8.
Installed producer remains 17C0FE; the earlier 5D2F80 source-memory producer and
private nodecap9 images remain untouched. No compiler promotion is implied.

Capability 117 is `selected-nonfield-member-roles`. It is available only in full
models with macro provenance. Capability 115 remains field-only. The selected
non-FIELD symbol owns immutable K observations:

- `selected-nonfield-binding-<B ordinal>`: role TAB receiver aggregate S identity.
- `selected-nonfield-reference-<reference identity>`: role TAB receiver TAB MI.
- `selected-nonfield-count:<module>`: complete count on the global namespace,
  including zero for an available empty family.

Existing B/MR occurrences are reused. The receiver is the actual aggregate type
used by object lookup, including before inherited-owner conversion, not a guessed
variable or the member's declaration owner. `expression` preserves object member
grammar through constant folding and static-call instance removal. `type` covers
type-member queries and calls resolved through a type qualifier. `symbol` has
receiver zero and covers other identifier resolution, including direct references
to type-qualified static data/constants with no object parser path. None of these
roles asserts evaluation, storage safety or an active union field.

A call-local borrowed type pointer records the receiver before conversion.
Implicit THIS construction supplies the actual implicit receiver. Only the
selected callee emits its B; explicit constructor/destructor calls no longer emit
an extra unselected overload-head reference. Nested calls have independent lists,
so a mixed-role macro never inherits its outer call's receiver by a shared anchor.
Static variable lookup passes its receiver through the existing variable binding
hook. Enum declaration-owner chains are bounded at 64; procedure locals are not
aggregate members. No source spelling or final-AST offset inference is used.

`NONFIELD-MEMBER-COMPILER01.json` records the successful zero-drift build of all
260 compiler inputs. Registered independent QA03 passes four focused tests across
GCC, Clang and LLVM: 22 exact physical and ten macro occurrences, implicit THIS,
selected static/instance overloads, inherited receivers, queries, reduced modes,
empty families, enum owners, binary/text parity and unchanged backend emission.
All 42 malformed controls refuse, including identical duplicate K observations.
QA01/QA02 retain earlier validator and harness failures; they are not acceptance.

`NONFIELD-MEMBER-RELATED-REGRESSION01.json` passes five existing GCC checks for
field roles and damage, source-memory applications and damage, and selected
virtual-call operations. This is related regression evidence, not a broad gate.
Six compiler files passed source lint; the final fixture and common reader pass
lint02 without findings. Two earlier macro-parenthesis advisories were resolved
with narrow fixture suppressions because type parameters must remain bare.

The common native reader is `src/fb_linter_semantic_nonfield_members.bi`.
It checks exact B/MR associations, same-module aggregate receivers, enum owner
chains, immutable keys and complete coverage before accepting a model. Its row
bitmap is allocated only when an observation needs marks. `COMBINED-239-NONFIELD01`
passes three producer/transport controls and 14 atomic corruptions on the actual
combined candidate. ENUM-MEMBERS01 accepts three additional actual enum references;
FIELD01 passes four legacy-field compatibility controls. The build/image and
installed status are authoritative in the combined .239 receipts.

The parked consumer under `build/union-policy-work` is still field-only and
incomplete. Reuse the existing non-field B/MR facts above for object-qualified
methods, static variables and constants, plus applicable enum/other members.
Join the receiver aggregate to native U kinds and the original S owner chain;
keep anonymous promotion and ordinary nested-record boundaries exact. Reuse the
existing LOC/MR source sites and builtin OffsetOf exclusion. Require complete
capability 117 rather than treating old producer omissions as clean results.
The reader prerequisite is integrated independently of that diagnostic.

Required before closing cppcoreguidelines-pro-type-union-access: extend the
consumer, qualify its complete field/non-field and mixed-macro matrix, then
qualify and install a coherent compiler/linter pair that supplies both 115/117.
The installed 17C0FE producer cannot supply those new facts. No DESIGN-015 rule
or inventory credit is claimed by this prerequisite. Source holds are released.

<!-- end of NONFIELD-MEMBER-FACTS-HANDOFF.md -->
