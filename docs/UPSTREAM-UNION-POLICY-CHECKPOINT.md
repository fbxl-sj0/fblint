<!-- Project: fb-linter upstream audit
File: UPSTREAM-UNION-POLICY-CHECKPOINT.md
Purpose: Preserve the union consumer and its remaining whole-rule prerequisite.
Responsibilities: Native evidence, exact staged inputs and honest coverage limits.
This file intentionally does NOT close the upstream target or claim installation.
-->

# Union policy checkpoint, 2026-10-15

Target: clang-tidy cppcoreguidelines-pro-type-union-access, proposed explicit-only
FBL-DESIGN-015. The easy worker owns the staged consumer under
`build/union-policy-work`; shared compiler/reader changes stay owner-controlled.
No inventory credit is due from a passing field-only matrix.
The worker subsequently retired the incomplete private C381F1 image after
checking its exact hash and confirming no process used it. Sources, receipts
and reproducible fixtures remain; build a new image when the whole consumer
is completed. The old binary is not required for integration or rollback.

## Implemented field consumer

`fb_linter_union_policy.bi` consumes the owner's qualified selected-member
expression/type roles and receiver identities. Original S ownership and native
U aggregate kinds distinguish named unions, anonymous union promotion and
anonymous records within unions. Only native anonymous chains are traversed;
ordinary records nested in unions do not inherit a union-access warning.
Type-member queries remain quiet. Genuine object selections inside SizeOf,
TypeOf and macro expressions remain selected. The compiler-owned builtin
OffsetOf expansion is excluded using the selected MD/T identity and origin,
while a source macro redefinition of OffsetOf is not exempted by its name.
Source hashes, physical binding/macro sites, root-local bounded scratch and
atomic finding staging use existing shared helpers. There is no source callee
guess, active-field analysis, layout-offset comparison or automatic rewrite.

The private compiler is the unchanged owner Compiler03:
`bin/fbc-audit-integration.exe`, SHA-256
`B6E9B1AF13B29241C91200EAC7B7C07D4F9A649F0A35F09CD2E306C7EAD21B71`.
No compiler was rebuilt or installed by this worker.

`UNION-POLICY-QA01-BUILD.json` records a clean private build, observed GCC
boundary, zero source-read drift and private image
`C381F1850ABA3E46430A1F1FAA473DD380B35BF18E441F7873C29671F045EA81`.
The module hash is
`3B455118DA94300E49A2C48AF5766D855B6CA20D04DFED18E92E2D32F7456A48`.
Two later shared reader edits (fbc-semantic-binary.bi and
fbc-semantic-elements.bi) are retained in the receipt, not erased or treated as
source-read drift. This private image is not the live source or installed pair.
The initial fixture has 14 independently annotated field sites. Its QB,
deprecated and fblite native controls are accepted before the one private
build. QA01 is terminal and not qualified: 16 CLI cases and 14 independent
models were recorded before the shared sidecar.py hash changed during the
renamed-source case. The completed cases include five targets, six encodings
and four dialects, with all 14 baseline sites. No rerun or image rebuild was
started just to repair that later reader drift. Remaining matrix cases still
need qualification after the source contract and whole consumer are stable.

Three authored BASIC files (consumer and two fixtures) pass installed strict
static lint with files=3, errors=0, warnings=0, info=0.

## Additional whole-rule edge, not a repeat of the old field prerequisite

The [upstream matcher](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/cppcoreguidelines/ProTypeUnionAccessCheck.cpp)
selects MemberExpr on union objects without restricting the member declaration
to a data field. FreeBASIC accepts object-qualified methods, static variables
and constants in UNIONs. They must not disappear from a whole-target assessment.

`test_union_members.bas` supplies one instance-method call, object-qualified
static data and a constant, plus type-qualified static/constant controls.
`UNION-NONFIELD-OCCURRENCE-PREREQUISITE02.json` independently accepts the native
model and records all five exact B references by their actual symbol identities.
There are zero selected-member occurrence groups on those three declarations.
The actual candidate accepts this model and reports only the genuine implicit
field access inside the method, at 15:12. It misses the three independently
annotated object-qualified method/static/constant sites at 18:41, 19:14 and
20:29. Type-qualified static/constant controls remain quiet. This is a real
consumer coverage gap, not an inference from absent metadata alone.
The exporter explicitly returns from hSemanticModelMemberSelection when
symbIsField is false; the reader deliberately validates field class 12 only.
That is valid field coverage, not complete object-member coverage.

Existing facts must be reused rather than duplicated: B references and S/T
owners already exist; the instance call has an original E CALL bound to the
method, and its receiver may be recoverable through existing call arguments.
Static accesses lower to a plain variable. Constants fold without a referenced
constant E symbol in this control. Type-qualified and object-qualified uses
share their declaration identity, so declaration owner alone does not prove
the object-expression role. The absent selected-member groups do not establish
that every other possible fact is absent. Review retained original inputs
first before extending the producer.

Required completion evidence:

1. Distinguish object versus type qualification for each non-field occurrence,
   including repeated static/constant symbols in one mixed-role macro.
2. Retain method/static/constant object selections and their actual receiver,
   including implicit This where accepted. Type-only qualification stays quiet.
3. Preserve builtin OffsetOf and genuine type-query exclusions, source-redefined
   macros, anonymous chains and already-qualified field coverage.
4. Refuse incomplete coverage atomically, with producer/reader observation
   closure if a new capability is needed. Preserve existing field contracts.
5. Extend the consumer and fixture, then qualify the whole target and the
   actual combined/installed pair before mapping the inventory row.

Do not promote this field-only image as a complete implementation. The open
count is unchanged by this checkpoint. Existing ready no-malloc and T201
handoffs retain release priority; this prerequisite does not invalidate them.

<!-- end of UPSTREAM-UNION-POLICY-CHECKPOINT.md -->
