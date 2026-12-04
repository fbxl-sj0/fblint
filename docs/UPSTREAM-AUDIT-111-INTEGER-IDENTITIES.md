# Native integer identity operations

File: UPSTREAM-AUDIT-111-INTEGER-IDENTITIES.md

Ruleset 2026.10.111 replaces FBL-NUM-028's source-range approximation with
compiler-owned original and selected expressions. The old publisher and its
two dedicated predicate helpers were removed. Adjacent numeric rules retain
their shared helpers. This rule remains opt-in, with no automatic fix and no
change to default profiles.

The useful integral cases are addition, multiplication, Or and Xor on either
side; right-hand subtraction, integer division, Shl and Shr; full-width And
masks; and constant remainders that equal the retained operand. Intentional
`1 Shl 0` bit-mask spelling is left alone. FreeBASIC `/` and `^`, floating
results and user-defined operators are not integral identities. QB's escaped
shift keywords use actual parser receipts, not identifier guessing.

Named, computed, radix and macro constants use native values. Discarded
operands require [constant-only evaluation proof](SEMANTIC-CONSTANT-CONTEXT.md).
The retained original operand and result must have the same exact native type,
including the selected replacement type. Required promotions are therefore
not treated as removable identities merely because widths match. Selected
constant snapshots with unchanged types must also agree.

The [storage guard](SEMANTIC-VALUE-CONTEXT.md) checks actual selected ByRef
formals and transparent outer and inner wrappers. Variables, fields, indexing,
dereferences and ByRef returns cannot lose an original value copy. Ordinary
calls, already-computed values and genuine conversions have separate positive
controls. Retained evaluation is not duplicated or dropped.

Reporting is staged until all candidates pass. Physical native operators are
matched to fresh decoded source bytes. Generated operators use verified macro
invocation anchors. Includes, multiple operators, continuations, #line mappings,
six source encodings, supplementary UTF-16 columns and decoded suppressions
use the existing ownership and deduplication paths.

The product's established `windows` target still selects Win32. Native-width
64-bit endpoint controls use the Linux x86-64 frontend; ordinary policy tests
separately cover Win64, Win32 and Linux. Nothing here changes target defaults,
rebuilds FBC, executes a Linux binary or overwrites a shared installation.

Qualification and the remaining count are recorded separately in
[the qualification receipt](UPSTREAM-AUDIT-111-QUALIFICATION.json) and
[the derived progress ledger](audit-progress.json). A rule is counted closed
only after fixed-image gates pass. Infrastructure-only work is not a closure.

The intended upstream proposition was checked against
[Clippy's official implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/operators/identity_op.rs).
FreeBASIC adaptations preserve its integral identities while accounting for
native promotion, reference copies, escaped QB keywords and division syntax.

<!-- end of UPSTREAM-AUDIT-111-INTEGER-IDENTITIES.md -->
