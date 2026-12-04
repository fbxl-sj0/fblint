<!-- Project: fb-linter pointer parameter constness
File: UPSTREAM-CONST-POINTEE-HANDOFF.md
Purpose: Hand over the private primitive-pointee constness consumer.
Responsibilities: Exact semantic boundaries, adoption hooks and evidence.
This file intentionally does NOT install tools or close inventory.
-->

# Const pointee parameters, 2026-10-15

Proposed explicit-only warning `FBL-API-033`, category `api`, adapts clang-tidy
[`readability-non-const-parameter`](https://clang.llvm.org/extra/clang-tidy/checks/readability/non-const-parameter.html).
The original [NonConstParameterCheck.cpp](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/readability/NonConstParameterCheck.cpp)
and header are retained under `build/const-pointee-work`. This is inspection
of the original implementation, not a differential clang-tidy executable test.

## Predicate

A referenced source ByVal parameter must have exactly one native pointer
level and a primitive integer/floating/Boolean pointee. Its immediate pointee
must not already be Const. ByRef pointers, descriptors, unused parameters,
Any Ptr, pointers to pointers, enums and aggregates stay outside the policy.
Virtual/overriding, opaque and NAKED bodies are excluded. Const protecting a
pointer value is distinct from Const protecting the data it addresses.

Original assignment destinations reject pointee writes. Pointer stores,
initializers, arithmetic, conditional arms, calls and results retain the
upstream conservative escape policy. Passing the pointer to another routine
stays quiet, including a declared Const-pointer routine; the checker does not
infer arbitrary callee effects. Reading a dereferenced scalar remains eligible.
Pointer movement with += does not require mutable pointed-to data. The
upstream's conservative pointer self-assignment arithmetic boundary remains.

Actual source ByRef formals control argument effects. Native ARG passing-mode
is an ABI choice and cannot substitute for the selected G slot. Reference
variable initialization binds an address directly; the native destination's
REF attribute and declared type retain that information even when there is no
ordinary source assignment. Mutable reference aliases/results are escapes;
Const scalar references and Const-pointer results remain valid controls.
Address cancellation through @*p does not hide a mutable escape. These native
alias/reference adaptations prevent unsafe suggestions beyond a literal copy
of the original C++ expression walker.

The accepted source body and native namespace/signatures must support the
proposed qualifier. Existing overload conflicts are excluded using source
owner identity, declared procedure name, procedure/operator kind, calling
convention and every accepted parameter type/mode/rank. Distinct anonymous
operator families use the native operator code. Non-overloaded procedures
avoid a whole-symbol-table conflict scan.

The warning describes permitted Const typing, not a whole-program purity
guarantee. Intentional casts can remove Const. All declarations, callbacks and
ABI contracts still need review; there is no automatic signature rewrite.

## Facts and publication

Existing `bin/fbc-semantic.exe` B73 supplies all required facts. No compiler,
reader or RTL change/build is needed. Original assignment/result counts,
selected call inputs, parameter/body storage identities and independently
anchored pointer groups are mandatory. A missing G body variable must refuse
the context, not silently remove one recommendation. Storage type, owner and
ByVal status must agree with the formal. Bound-expression identities retain
actual native variable/statement ownership.

Generic EX coverage can be unavailable for accepted standalone calls or
indexed writes. The independent complete assignment/call contracts own those
effects; unavailable generic EX never establishes that a statement is pure.
Opaque source code cannot supply a positive constness proof. Working indexes
belong to the current context. Physical source fingerprints and an atomic
finding-publication plan precede all diagnostics. Macro formals report their
actual outer invocation; included and remapped subjects keep physical sites.

## Adoption and qualification

The sole rule module is `fb_linter_const_pointee.bi`.
`build_pointee_candidate.py` records exact private include, dispatcher,
description, catalogue and full-native-retention hooks. There are no new
options. Generated main/catalogue/reader inputs and the fixed image remain in
`build/const-pointee-work`. The fixed image SHA-256 is
`03D9B36AAD38F3D5BD83E6D9AFCDAAE8B59111395487C18547FB1160171996C8`.

`CONST-POINTEE-READY01.json` combines40 final focused controls:
`CONST-POINTEE-NATIVE03.json` (ten), `CONST-POINTEE-CONTRACTS04.json`
(twelve), `CONST-POINTEE-EDGES03.json` (fifteen) and three retained-model/
source-lint controls. The gates cover:

- Seven exact main and twelve boundary sites cover scalar/indexed reads,
  comparisons, pointer movement, read-only aliases, source ByRef calls,
  mutable aliases/results, const results, prototypes, methods, operators,
  overload collisions and opaque/unused/type controls.
- Jobs1/4, Win64 binary, Win32/Linux frontends, physical remap, included code,
  generated dereferences/formals and live generation preserve ownership.
- Damaged groups, returns, arguments, logical G signatures, missing/wrong
  body storage, legacy unanchored pointer groups, capabilities and origins
  refuse atomically. Removing one redundant refreshed G row is not corruption;
  logical signature controls remove or alter every refresh of that identity.
- Native compilation accepts both complete Const counterparts after matching
  declarations are updated. Four otherwise identical controls reject changes
  that introduce a write, mutable reference alias/result or overload collision.
  The executed runtime proves pointer movement and scalar reads through Const
  data while allocated storage remains unchanged.
- Live suppression, unchanged fix bytes, renamed identities and disabled
  semantics pass. Both retained full models recheck their independently marked
  source sites. All four authored FB files have clean strict source lint.

Earlier exploratory receipts retain the source/ABI mode distinction, reference
binding/result fixes, missing-body-variable refusal and generic-coverage
qualification correction. They are not additional final controls. The original
operator-family collision case also remains in the final boundary fixture.

The accepted private inputs are frozen after the ready receipt succeeds.
Dedicated integration owns shared adoption, combined/installed qualification,
promotion and inventory/generator disposition. No shared source/object/RTL,
compiler, installed image, inventory or version change is claimed here. This
is not a whole-source sweep or native Linux execution qualification.

<!-- end of UPSTREAM-CONST-POINTEE-HANDOFF.md -->
