<!--
    Project: fb-linter
    File: NUMERIC-PAIRS-CHECKS.md
    Purpose: Describe original unsigned ABS and paired relation checks.
    Responsibilities: Compiler inputs, selected domains and coverage limits.
    This file intentionally does NOT claim whole-tree or release qualification.
-->

# Original numeric pairs

`FBL-NUM-025` remains an explicitly selected policy. It reviews built-in signed
ABS followed by an unsigned cast or assignment. The selected ABS result width
comes from the compiler's target type table. A promoted narrow input cannot
reach the wider signed minimum. Exact constants, enums, parser snapshots,
parentheses, original calls, fields and array elements are handled without
reading type names from source text. Widening before ABS can establish safety;
a conversion after ABS cannot repair an already overflowing signed operation.
Enums follow native INTEGER storage: CLngInt widens an enum on Win32, while
on a 64-bit target the signed minimum remains reachable after that conversion.
Floating or unsigned ABS and signed destinations remain outside this policy.
An unrelated expression merely containing ABS is not a direct conversion pair.

`FBL-BOOL-016` compares original operand forests with canonical typed storage
keys. Fields retain their receiver; array values retain the owner, descriptor,
offset and selected indexes. Stable local leaves, constants, casts and complete
built-in expression trees can form a repeated pair. Calls, unknown pointee
reads, shared/static/extern storage and reference parameters remain excluded.
Equality of a FIELD symbol alone never establishes equality of two receivers.

Selected numeric promotions must agree across both comparisons. Integer,
floating, enum, string and matching pointer domains retain their actual
comparison behavior. IEEE relations use an additional unordered state: five
paired combinations have a single equivalent relation, but `< Or >` cannot
be replaced by `<>` for unrestricted floating values. This advice offers no
automatic rewrite. Unevaluated queries produce no findings.
String literals, concatenations, fixed strings, ZString and WString storage,
and selected mixed narrow/wide comparisons use the compiler's own semantics.
Boolean equality is accepted; ordering requires an explicit integer conversion.

Capability 105, `original-comparison-storage-trees`, exports one immutable
forest per original comparison using `comparison-storage` and
`comparison-tree:<identity>` properties. These reuse the assignment forest's
16-field node layout and the logical snapshot pool's shared 64 MiB budget.
Capability 103 and its logical clients retain their existing behavior. Export
consumes no executable ASTs, and forests are independently checked for native
ownership, exact typed roots, unique reachable nodes and bounded depth/counts.

Checkpoint `.179` qualifies both upstream targets. Each selected target has
40 positive diagnostic sites. All 26 focused cases, 26 original comparison
cases, 36 neighboring logical cases, eight selected-rule operational refusals,
four full/off emission equalities and 2,244 native Windows relation observations
pass. The original Clippy implementations are pinned in
`UPSTREAM-AUDIT-NUMERIC-PAIRS-179-UPSTREAM.json`.

The expanded fixed-string oracle exposed an existing gas64 crash. An address
fold into the first of two DWORD stores removed the register setup needed by
the second store. Both stores in the eight-byte nonzero fill are now protected
from that optimization. The preserved compiler reproduces the failure; current
GCC and gas64 pass byte-fill, adjacent-storage and repeated-initialization
controls in `tests/string/fixed-eight-byte-fill.bas`.

The qualification receipt is `UPSTREAM-AUDIT-NUMERIC-PAIRS-179-QUALIFICATION.json`.
Existing numeric-policy observations match the preserved and current compiler
providers. Their older aggregate expectations remain unchanged. Core CLI tests
pass; the optional unresolved-name text expectation fails with both providers
and remains recorded. Later externally owned errno source changes are outside
this private-image qualification. Installed tools are preserved; whole-tree,
combined-release and native Linux execution qualification remain separate.

<!-- end of NUMERIC-PAIRS-CHECKS.md -->
