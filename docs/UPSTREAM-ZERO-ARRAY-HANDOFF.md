# Redundant native array initialization: FBL-ARR-014

Medium worker packet, 2026-10-16. Private qualification only; dedicated
integration owns adoption, combined/installed acceptance and inventory credit.

Clippy `slow_vector_initialization` is the upstream reference. The retained
checker and three UI files are pinned in
`build/zero-array-work/upstream-sources.json` at revision
`3bab72760884584f001c58f05cfe63c27db5158b`. Clippy recognizes fresh vector
allocation followed by a matching-length zero resize/extend. The FreeBASIC
analogue recognizes a full-range explicit zero-fill loop immediately following
native allocation which already clears its numeric storage.

## Adoption

Copy these two product modules from `build/zero-array-work` into `src`:

- `fb_linter_zero_array.bi`
- `fb_linter_zero_array_inputs.bi`

Apply `zero-array-adoption.patch` from the fblint root. It records only the
include, per-context runner, explanation, explicit contract-retention hook and
catalogue insertion/count. The private harness, reader copies and object-init
dependency shadow are build scaffolding, not replacements for shared files.
The policy uses existing array-storage, memory-size, numeric-conversion,
FOR, source-location and atomic-publication helpers available before the
assertions include. There is no new semantic schema or compiler producer.

The image is `build/zero-array-work/fb_linter_zero_array_candidate.exe`.
Its final identity and all adoption inputs are in `ZERO-ARRAY-READY01.json`.
This rule is explicit-only and supplies no automatic rewrite.

## Semantic boundary

- One-dimensional, fresh local dynamic arrays of built-in integer, Boolean,
  enum, floating or pointer elements. Separate DIM/REDIM and combined
  declaring DIM/REDIM forms are supported. Earlier array uses/escapes exclude
  the site, as do SHARED, STATIC, EXTERN, BYDESC and reference storage.
- The selected runtime call must be `fb_ArrayRedimEx`, with runtime origin,
  cdecl formals, matching descriptor/element length, rank one, nonzero clear
  argument other than space fill, and no managed-string path. PRESERVE and
  object/constructor allocation calls do not satisfy that contract.
- The next direct source statement in the same block must be FOR. Its counter
  must be a signed integral variable declared in that header. The body must
  contain exactly one original assignment: the same array indexed by that
  counter, storing positive zero. It must have no other source statements.
- Bounds must be the same array's dimension-one LBOUND/UBOUND in either
  direction, through lossless conversions, or the exact constant allocation
  bounds. Selected STEP is exactly +1 or -1. Known constant shapes also prove
  that NEXT remains inside the counter type. Partial/narrowed/scaled bounds,
  steps and indices do not establish the proposition.
- The negative floating zero bit pattern is excluded. Original store/index,
  bound and statement origins preserve macro/generated exclusions. Verified
  source hashes protect physical locations, including includes and #LINE.
- Assembly, GOTO/GOSUB, legacy ON and RESUME exclude their procedure. Each
  accepted root owns its bounded indexes and pending findings. All required
  capabilities and source revisions are checked before publication.

The diagnostic is conditional on successful native allocation and explicitly
preserves error handling and counter behavior. It does not promise that
deleting the whole loop is always equivalent. In particular, explicit constant
bounds may access an unallocated array after ignored allocation failure;
LBOUND/UBOUND of an unallocated array return 0/-1. The checked runtime fixture
demonstrates observable existing-counter and negative-zero differences.

Conservative exclusions remain intentional: higher-dimensional nested fills,
predeclared counters even if later dead, managed/UDT arrays, arbitrary zero
calculations and non-adjacent initialization. This packet does not establish
general alias analysis, allocation success or a universal loop-deletion proof.

## Runtime defect found during measurement

`array-redim-null-check.patch` belongs in the fbc checkout and is independent
of the semantic consumer. The current `src/rtlib/array_redim.c` calls memset
on the space-fill malloc result before testing it for NULL. Move only that
fill after the existing common NULL check. The private repaired copy is
`build/zero-array-work/rtl/array_redim.c`.

`qualify_zero_rtl.py` compiles the actual original/repaired allocator with
deterministic allocator failure and the real RTL bounds/core helpers. The
original exits with access violation 3221225477. The repair returns OUTOFMEM
and passes nine allocation/clearing/constructor/bounds/error controls. No large
allocation, shared RTL object, installed runtime or compiler image was changed.
Integration must adopt and qualify this runtime repair in its normal scope.

## Focused evidence

`ZERO-ARRAY-READY01.json` combines the final build, native, boundary, contract,
protocol, runtime and retained-model receipts and rechecks every pin. Build
inputs remain stable during compilation and qualification. Earlier baseline
and boundary receipts retain the discovered snapshot, counter-overflow and
macro-origin misses; they are not acceptance evidence for the final image.

The native gate checks exact independently marked sites across Win64/Win32/
Linux, text/binary transport, jobs 1/4, checked compilation, physical #LINE,
include ownership, live compiler invocation and an empty unit. The boundary
fixture covers primitive domains and exclusions, including both combined
declaration forms. Contract controls remove required capabilities, original
ownership, header locations and loop ends, and supply reduced binding exports.
They require atomic refusal with no findings. Protocol controls exercise a
real two-root jobs 1/4 invocation, explanation, nonwriting --fix and no source
heuristic fallback. Checked SDK and current semantic-producer programs execute
the original/direct paths and the observable exclusions.

Three retained real model/diagnostic pairs are replayed before READY. The five
authored product/fixture BASIC files pass installed strict source lint with
zero errors, warnings and info. This is focused rule/RTL evidence, not a
compiler-tree, whole-linter or installed-pair acceptance run. No inventory
row is closed here; earlier worker packets remain frozen.

<!-- end of UPSTREAM-ZERO-ARRAY-HANDOFF.md -->
