<!-- Project: fb-linter upstream audit
File: UPSTREAM-POINTER-CONST-API-LANGUAGE-HANDOFF.md
Purpose: Record the actual applicability of Clippy pointer-constness API advice.
Responsibilities: Original predicate, native evidence and a bounded disposition.
This file intentionally does NOT remove const-loss checks or change inventory.
-->

# Pointer constness API review, 2026-10-15

Ready for owner acceptance: classify Clippy ptr_cast_constness as not applicable.
The authoritative inventory remains 595 open. No diagnostic ID is proposed,
and no row has been closed by this worker.

## Original policy, not an inferred safety claim

The [original matcher](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/casts/ptr_cast_constness.rs)
checks raw-pointer conversions with unchanged pointee type but different
constness. It recommends Rust's type-preserving cast_const/cast_mut methods.
Its additional null-pointer cases recommend null/null_mut directly instead
of converting between their const and mutable results. The general suggestion
also depends on the configured Rust version having those methods.

It is not a warning that changing constness is inherently unsafe: its predicate
includes adding Const. The existing deferred rationale incorrectly turned an
API-specific spelling preference into a missing const-correctness safety rule.

FreeBASIC uses native CAST/CPTR syntax with an explicit destination pointer
type. It has no generic raw-pointer cast_const/cast_mut method surface or
the referenced standard null/null_mut constructor pair. CPTR is pointer-only,
not constness-only: it does not supply the same type-preserving contract as
the Rust methods. Recommending CPTR over CAST would be a different policy.
Native typed null construction is CPTR(TargetPointerType, 0), not selection
between the Rust library constructors. Generic redundant-conversion advice
must not be presented as this Rust-specific library preference.

Current parser/expressions/parser-expr-unary.bas routes CAST to hCast(0, ...)
and CPTR to hCast(AST_CONVOPT_PTRONLY, ...). Member lookup requires an actual
UDT/aggregate rather than attaching built-in methods to a primitive pointer.
Both the Rust dot spelling and FreeBASIC's arrow spelling were tested; the
conclusion does not follow merely from using the wrong member-access syntax.
User-written wrapper methods are ordinary project APIs, not generic raw-pointer
intrinsics to identify by name.

Const-loss safety remains a separate concern. Existing FBL426 and the partially
mapped const-cast/shared-borrow policies are unchanged. This disposition must
not retire, broaden or claim completion of those checks, nor introduce a
warning on legitimate qualifier additions or typed null construction.

## Native evidence

POINTER-CONST-API-REVIEW03.json passes 44 native controls:

- Eight independently accepted full models: Linux and Win64 across fb, qb,
  deprecated and fblite. CAST and CPTR both accept pointer-only qualifier
  additions/removals; native T records retain the distinct qualified types.
  Mutable, const and converted null pointers are included.
- Thirty-two exact rejection controls: cast_const and cast_mut through both
  dot and arrow access, for each dialect/target pair. The already-accepted
  cast fixture is unchanged except for one added method expression. Primitive
  pointers do not acquire those methods through the alternative FB spelling.
- Four actual native Win64 compile/executions, one per dialect. All seven
  pointer identity, typed-null and read-only value checks pass, each printing
  POINTER_CONST_API_NATIVE_OK and exiting zero. Nothing writes through a
  cast-away-Const pointer. Compilation uses -w all and -exx and is clean.

QB controls use actual __CPtr/__Cast/__Ptr keyword spellings and separate
declaration/assignment statements. REVIEW01 preserves the initial modern-DIM
initializer harness error; it is not a language result. REVIEW02 established
the dot cases; REVIEW03 adds the necessary arrow controls. No compiler was
rebuilt, installed or edited. Model/compiler/linter shared build inputs were
not changed. The source fixture also passes installed strict static lint:
files=1, errors=0, warnings=0, info=0.

Final receipt SHA-256:
E369F4F3951AD09245F6130F51AF7EAB5C7F5B6FE931AFA40776A6ED4FCE6F57.
All final input pins still match, with zero drift. Existing producer 17C0FE
and native build compiler D9F46B2C were reused. Temporary models, C/object
files and four executable subjects were removed automatically.

## Stable authored inputs and owner action

Both inputs are under `C:\fblint\build\pointer-const-api-review`:

| File | SHA-256 |
| --- | --- |
| test_pointer_const_api.bas | E46DFFA9DBE58EC2D402609239DAADDA427F48434FBC4BDC80BD0C6EB27AB128 |
| qualify-pointer-const-api.py | ABFAF52C76A0ACE692E094B5A8664F7ACA5425DB4E6FFB9C1BEE72C21C1C559F |

After acceptance, apply the existing owner-controlled not-applicable reducer
to ptr_cast_constness and add the durable generator override with the exact
API-specific rationale above. Run its existing fresh/stale/already-reviewed
controls. This is one applicability disposition, not 44 inventory closures.
No source diagnostic, compiler capability or runtime method needs adding to
imitate an unavailable Rust library API. Preserve existing FBL426 coverage
and the ready unit-comparison/loop/union release inputs.

<!-- end of UPSTREAM-POINTER-CONST-API-LANGUAGE-HANDOFF.md -->
