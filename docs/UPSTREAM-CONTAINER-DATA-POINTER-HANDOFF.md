# Container data pointer semantic packet, 2026-10-29

Owner: medium implementation worker `01a11122-c112-7b00-9ebe-3a57f9e92562`.
Private root: `C:\fblint\build\container-data-pointer-work`.
Integration and current-source acceptance remain with the dedicated integration
owner. No production source, installed image or original inventory credit was
changed by this packet.

clang-tidy `readability-container-data-pointer` is implemented as explicit
informational rule **FBL-ARR-020**. It reviews built-in `VarPtr(container[0])`
and `@container[0]` against a real accessible zero-formal `Data` accessor.
Grouping, inherited accessors, const receivers and persistent member/array
receivers are covered. The existing `data-subscript-equivalent-types` option
must assert the storage, origin, lifetime and API effect equivalence of the
exact canonical receiver type. Its default is empty. A member named `Data`
does not establish that contract. The rule does not rewrite source.

The compiler observes the original typed UDT receiver and index before call
lowering. It resolves the prospective accessor with member lookup and the
ordinary overload scorer, in silent semantic probe mode. It records access,
receiver qualification, declared language return type and ByRef status. No
hypothetical call AST is built. Independent receiver/index source edges and
per-module counts make missing, substituted and orphan observations fail
closed before finding publication. The additive capability is
`container-data-pointer-inputs`; the payload is
`K expression <indexed-result E> container-data-pointer-input <escaped v1>`.
The helper documents all thirteen fields.

Consumer checks require a genuine built-in element address, compiler-selected
ByRef indexer, pure integral zero, ByVal nonpointer integral formal, stable
persistent receiver and an accessor returning exactly the same qualified
pointer type. Nonzero and floating indexes, inaccessible or ambiguous getters,
noncallable shadowing members, optional/required getter formals, incompatible
const receivers, pointer-typed/ByRef index formals and temporary receivers are
quiet. Native arrays and strings have no generic Data accessor and receive no
invented replacement.

Qualification is recorded in the private JSON receipts:

| Receipt | Result |
| --- | --- |
| DATA-POINTER-PRODUCER01.json | Three compiler units; exact normalized parent-image reproduction; retained parent ABI/runtime graph |
| DATA-POINTER-QUALIFY01.json | Nine analyses; 54 exact expected sites; 111 accessor observations; Win64, Win32 and Linux; binary demand transport |
| DATA-POINTER-QUALIFY01.json | Generated C and compiler diagnostics unchanged for all nine source/target pairs; 2,304 independent Win64 runtime comparisons |
| DATA-POINTER-CONTROLS01.json | 33 checks covering malformed/missing inputs, atomic refusal, configuration, suppression, includes, CRLF/BOM and changed source |
| DATA-POINTER-NEIGHBORS01.json | FBL-ARR-018, FBL-STR-037 and FBL-ARR-019 preserve all 36 expected sites |
| DATA-POINTER-LINT01.json | 19 actual BASIC files; strict lint has zero findings |
| DATA-POINTER-ADOPTION01.json | Eleven-file consumer delta; exact application/postimages and idempotent registry generation |
| DATA-POINTER-COMPILER-ADOPTION01.json | Five-file compiler delta; exact sealed-parent application/postimages |

The parent is `simplify-container-subscript-work/CONTAINER-SUBSCRIPT-READY01.json`,
SHA256 `1D041931804F7F2EC661E59E3B8DA0F79312318F7EE765F78015071B39667440`.
Preserve its receiver qualification fix, declarations and native input facts.
The new consumer is `fb_linter.exe`, SHA256
`EB4B3AF263BF5B68D213617F3964FDC1058ACCE7BC16CF0D742E86B87F331C16`.
The new producer is `compiler/fbc-container-data-pointer.exe`, SHA256
`D8AAE4398D894893B4E2D2BBE29C0C6B1D217003E7B0B5735C153E4CAA3D0C06`.

Apply `container-data-pointer-adoption.patch` above the consumer parent;
SHA256 `6FE7AF1EB475E38FDA89F2D843B572DE0FED617D2C3370A4E373193BB3659CD6`.
The compiler delta is `compiler/container-data-pointer.patch`, SHA256
`445E22493742603A42215A62BDE660C56710C8252AB2FF5B57F3C36AEC03B0F7`.
It changes the variable-expression parser, semantic expression/model owners,
their public declaration include and one new focused helper. Its exact
preimages are the sealed parent, rather than the current compiler checkout.
The read-only current-tree check reports context mismatches in
`semantic-expressions.bi`, `semantic-expressions.bas` and `semantic-model.bas`.
Reconcile these with the parent's current-source adoption and the integration
owner's newer interfaces. This worker has not built or accepted that combined
current-source pair and has not installed either image.

The original LLVM checker, header, test and documentation are retained under
`upstream/`, pinned to revision
`6097412457a14310a3ca58e9f9e009e253643472` in `UPSTREAM-LLVM.json`. The manifest
also pins the retained LLVM license in the string-subscript parent. The
original checker and its documented container configuration were reviewed;
the FreeBASIC adaptation adds the explicit library contract and typed proofs.

`DATA-POINTER-READY01.json` seals this packet and its receipts. Qualified private
implementation is complete; shared integration, original-row disposition and
installed acceptance remain pending. The global semantic migration goal
remains active. No successor target is reserved here.

<!-- end of UPSTREAM-CONTAINER-DATA-POINTER-HANDOFF.md -->
