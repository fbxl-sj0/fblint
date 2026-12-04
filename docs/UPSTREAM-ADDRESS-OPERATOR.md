<!--
    Project: fb-linter upstream audit
    File: UPSTREAM-ADDRESS-OPERATOR.md
    Purpose: Record the native address-overload policy and its qualification.
    Responsibilities: Scope, original reference behavior, evidence and limits.
    This file intentionally does NOT claim a combined release or rewrite APIs.
-->

# Address-overload policy

Checkpoint `.200` maps clang-tidy `google-runtime-operator` to independently
selected `FBL-DESIGN-013`. Default, strict and style profiles do not enable it.

The [original matcher](https://github.com/llvm/llvm-project/blob/61ccfbfca52d078e1aa92f0d53ea6b3eee7dee59/clang-tools-extra/clang-tidy/google/OverloadedUnaryAndCheck.cpp)
selects unary C++ address overloads, not all operators. Its
[controls](https://github.com/llvm/llvm-project/blob/61ccfbfca52d078e1aa92f0d53ea6b3eee7dee59/clang-tools-extra/test/clang-tidy/checkers/google/overloaded-unary-and.cpp)
distinguish zero-argument member and one-argument freestanding unary overloads
from binary overloads. The native spelling is `Operator @`, not FreeBASIC
concatenation `&` or bitwise `And`. FreeBASIC requires this operator to be a
member; the freestanding form is tested as a compiler rejection, not accepted
lint input. C++ templates have no corresponding native generic declaration.
The original rule does not exempt public APIs. A project can use normal
explicit selection, ignoring or source suppressions to express an exception.

## Implementation

The isolated selector passes compiler kind `address-of` to the existing
operator-contract stage. Actual procedure identities, canonical aliases,
prototype/body ownership, visibility and generated declaration observations
decide coverage. Ordinary functions with address-like names or linkage aliases
are not operators. Built-in address expressions and all other operators stay
quiet. `FBL-DESIGN-011` retains its broader policy and copy-LET exception.

There is one warning per canonical overload. Fresh native declaration sites
are preferred; generated bodies can use a verified macro invocation. A wholly
generated prototype-only overload without an exported physical site produces
an explicitly unlocated warning. No expansion bytes are presented as editable
source, no signature is guessed, and no API rewrite is offered.

The independent compiler reader also needed a small repair. A valid
`Const Operator` definition starts with CONST and has a procedure-typing
receipt, not a variable type group. Procedure headers are now validated before
declaration coverage checks. Only those validated headers are exempt from the
variable-group requirement. Removing a real variable type group still fails
independent validation. This changes only reader code in `semantic_procedures.py`,
`semantic_declarations.py` and the two validator calls in `sidecar.py`.
The compiler exporter and installed compiler images are unchanged.

## Qualification

Private image `fb_linter_address_operator_candidate.exe`:
`F6F9C128AA09F50CA3D75436EF464215A73FB54E4D66894809109657F79CAA79`.
The source-read-qualified BUILD01 receipt records the tested source snapshot.

The [qualification receipt](UPSTREAM-AUDIT-ADDRESS-OPERATOR-200-QUALIFICATION.json)
joins 37 focused controls, four independently read win32/win64/Linux GCC and
win64 GAS64 models, nine canonical address overloads per model and four full/off
emission equalities. Public/private/const members, namespace ownership,
prototype/body merging, generated declarations and bodies, ordinary aliases,
inactive input, all six encodings, non-BMP columns, continuation, physical
includes, logical remapping and suppressions participate. Five incomplete,
damaged or stale models refuse without findings. A complete older contract
without the optional symbol-capability label remains accepted.

Ordered findings from the broader operator policy are identical to the
preserved `.198` image. The existing operator suite passes all 99 cases and
eight native frontends using the concurrently qualified float-input producer.
The new seven-case suite is registered in `test_all.ps1`; it passes separately.
Product CLI and all 34 construct cases pass. A native Windows execution
confirms an address overload can select a field instead of object storage.
Six-file installed static lint reports zero errors and 87 reviewed advisories.
The new selector module has no findings; the shared pre-existing staged pass
has a complexity advisory and retains its bounded validation/publication design.
Three fresh/stale/already-mapped reducer controls preserve the durable mapping.
The reusable `check-reviewed-inventory.ps1` now provides these controls for
future batches without another per-target copy or a network inventory refresh.

An older frozen producer lacks capability 110 required by the concurrent
float-literal policy. Its unisolated broader style-profile regression failed
for that reason. The new selector's older-producer style gate explicitly
excludes those two unrelated float rules; the full existing operator suite,
including its style gate, passes with the newer producer. This is not an
unisolated older-producer or combined-release qualification.

Installed tools, prior qualified images and the migration recovery archive are
unchanged. C:\fblint remains the sole working tree and E:\fblint-audit-active is
absent. Automatic test scratch is removed and generated linter C is absent.
Deletion of the initial `build\address-operator-200-measure` directory was
blocked by tool policy. Its three generated files total 895,489 bytes and are
listed and hashed in the receipt; no alternative deletion route was attempted.
No native Linux execution, full-tree test pass or combined release is claimed.

<!-- end of UPSTREAM-ADDRESS-OPERATOR.md -->
