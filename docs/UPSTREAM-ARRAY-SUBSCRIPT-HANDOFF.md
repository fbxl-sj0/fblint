# Direct array indexing: private integration handoff

Qualified 2026-10-29, medium worker 01a11122-c112-7b00-9ebe-3a57f9e92562.
Private root: C:\fblint\build\simplify-array-subscript-work.
This is the native-array portion of the reserved clang-tidy
readability-simplify-subscript-expr family. Shared composition, interfaces,
inventory, final acceptance and installation remain integration-owned.

## Behavior

Proposed explicit informational lint FBL-ARR-018 recognizes immediate indexing
through the original builtin VarPtr or address-of of an array element.
Original element, address, array-storage and bound-query facts establish the
actual receiver, rank and origin. Pointer conversions must retain the exact
compiler-selected type, including qualification and nominal subtype. Receiver
keys distinguish fields of different live instances. No meaning comes from
variable spelling or reversing a lowered byte offset.

Three forms receive advice:

- A compiler-proved, effect-free zero offset selects the original array element
  directly. This also covers non-first origins, multidimensional arrays and
  an effectful original element index, whose evaluation is retained once.
- A one-dimensional buffer at a proved zero lower bound admits direct array
  indexing with the original offset.
- A one-dimensional buffer at a nonzero or runtime lower bound admits review
  of direct indexing after the compiler-selected integer conversion of the
  offset, followed by adding the original lower bound.

Runtime bound queries must refer to the same array storage and receiver, select
dimension one, and have effect-free dimension input. A compiler-folded constant
query can independently prove a fixed origin, including a query on another
fixed array. Ordinary pointer views starting at a non-first element remain
quiet except for the zero-offset form. Nonzero flattened multidimensional views
have no generally simpler single-subscript replacement and remain quiet.

The general offset must have a compiler-proven pure source key. Unknown calls,
changed pointee types, changed qualification, nominal pointer conversions,
scalar buffers and interior-field views remain quiet. Allocation, origin,
null/bounds checks, evaluation and selected integer conversions must be retained
when reviewing the advice. No automatic rewrite or access-safety claim is made.
Unevaluated queries remain quiet.

The offset conversion order is material: on the actual native compiler,
VarPtr(a(5))[0.5] agrees with a(5 + CInt(0.5)), while a(5 + 0.5) selects another
element. The message explicitly requires conversion before addition. QB tests
also preserve its narrower INTEGER keyword rather than assuming a CInt spelling
universally describes the compiler's internal index domain.

## Inputs and adoption

Consumer: build/simplify-array-subscript-work/fb_linter.exe, SHA256
385BDE0A8187670657F268D2911E6C96A70DE0A06E6848D2B9CDA52A27D7FA2B.
Producer: build/floating-angle-work/compiler/fbc-label-scope.exe, SHA256
C66B3B9158C014F33E8A2816EB25F2D30F46A2593D6D9EF57FCDA6B766FD4809.

simplify-array-subscript-adoption.patch, SHA256
C1B44BB5D9B623708E4C65FC47CB82097CB67D8672120D18F08BC1527AB1890A,
contains one new implementation module, eight wiring/policy/generated source
files and two generated CSV documents. It applies above the sealed native-string
SUBSCRIPT-READY01 parent AA61EF1C, whose preceding floating and integer packets
remain unchanged. Only eight editable wiring files were copied. The resolved
665-source graph reuses every unchanged source in place.

The rule requires ten complete semantic capabilities, including original
pointer and array subscripts, lvalue indexing, exact array storage and bound
queries. No compiler or schema change was needed. The parent's label-lifetime
producer repair remains a dependency. Both source paths in the current compiler
use hCheckIntegerIndex; original selected array indices and target metadata
retain the actual domains. No linter overload resolver or name heuristic is added.

The original LLVM checker/test/documentation/license reference remains in the
sealed native-string parent at revision
6097412457a14310a3ca58e9f9e009e253643472. No source archive was downloaded again.

## Focused evidence

ARRAY-SUBSCRIPT-READY01.json seals the exact following receipts:

- BUILD01: warning-free private O0 build, stable captured inputs.
- NATIVE01: nine analyses across Win64, Win32 and Linux semantic targets.
  All 72 expected physical rule/line/column sites match, 24 per target: 21
  modern cases and three QB cases. Refusal fixtures remain quiet. Coverage
  includes fixed, dynamic, negative/nonzero bounds, field receivers, nominal
  aggregates, pointer/String elements, grouping, macros and writes.
- CONTROLS01: 33 checks cover ten unavailable capabilities, eight missing
  pointer/array/storage/query receipts, atomic refusal, no fix, stale source,
  suppression, physical includes/#Line, binary transport, engine/semantic
  exclusion, five BOM encodings plus ordinary UTF-8, and jobs 1/4.
- RUNTIME01: 1632 actual Windows comparisons with checks enabled, including
  dynamic bounds -12 through 12, reads/writes, all half-unit offsets through
  15, multidimensional zero displacement, one-time evaluation of an original
  index, field-instance and floating-conversion counterexamples, aggregate,
  pointer and embedded-NUL String elements, and fixed negative lower bounds.
  Model targets are not three native OS execution claims.
- NEIGHBOR01: the sealed parent's 14 string findings remain byte-for-byte
  identical on one retained bundle; a mixed-selector two-root analysis matches
  all 35 expected string/array sites. No unrelated family matrix was repeated.
- LINT01: installed strict source lint accepts all twelve BASIC implementation,
  generated and fixture files with zero diagnostics. The runtime harness's
  one stdout protocol line has a documented narrow FBL012 suppression.
- ADOPTION01: four checks prove captured patch preimages, application, exact
  postimages and registry idempotence. The eleven-file patch is unapplied.

Native tests reuse the tiny sealed prefix and existing SDK archive in place.
One candidate image is overwritten on build, and one small runtime image is
retained. No full source/runtime tree is copied. Unpinned generated backend
output is removed within this private root before sealing.

## Remaining ownership

The upstream family reservation remains with this worker for meaningful
custom-container contracts. A user type's data method and overloaded subscript
must not be assumed equivalent by name. Those forms require an explicit
contract and actual compiler binding/conversion/access evidence. Neither this
packet nor the native-string packet claims that work is complete.

CompleteTargets is empty, InventoryCredit is zero, and shared sources and
installed tools remain unchanged. Combined acceptance and original-row review
remain with the dedicated integration task. The global migration remains open.

End of UPSTREAM-ARRAY-SUBSCRIPT-HANDOFF.md.
