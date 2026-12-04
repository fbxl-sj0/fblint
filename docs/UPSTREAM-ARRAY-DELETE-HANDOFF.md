# FBL-PTR-046 array-delete handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-ARRAY-DELETE-HANDOFF.md`

Purpose: Freeze the private implementation and qualification evidence for
Clang Static Analyzer `cplusplus.ArrayDelete` and its clang-tidy alias.

Responsibilities: Record the upstream predicate, the FreeBASIC lowering,
the conservative rule boundary, exact inputs and remaining integration gates.

This file intentionally does not claim shared adoption, installed-tool
qualification, inventory closure or release acceptance.

## Upstream rule

The implementation is pinned to LLVM revision
`7f0b1efb8ad6fc81ae6d8958c747c22d934aa259` and these authoritative inputs:

- [clang-analyzer-cplusplus.ArrayDelete documentation](https://clang.llvm.org/extra/clang-tidy/checks/clang-analyzer/cplusplus.ArrayDelete.html)
- [Clang Static Analyzer checker documentation](https://clang.llvm.org/docs/analyzer/checkers.html#cplusplus-arraydelete-c)
- [pinned checker source](https://github.com/llvm/llvm-project/blob/7f0b1efb8ad6fc81ae6d8958c747c22d934aa259/clang/lib/StaticAnalyzer/Checkers/CXXDeleteChecker.cpp)
- [pinned checker tests](https://github.com/llvm/llvm-project/blob/7f0b1efb8ad6fc81ae6d8958c747c22d934aa259/clang/test/Analysis/ArrayDelete.cpp)

The upstream checker obtains the static pointee type from the typed region and
the tracked dynamic pointee type from its base symbolic region. It requires
defined C++ records, `delete[]`, and a proved derived-to-base relationship.
It then reports because C++ makes array deletion through a different static
element type undefined. The checker corresponds to CERT EXP51-CPP.

The upstream test covers direct, returned, passed and multiply derived values,
as well as exact derived-pointer controls. FreeBASIC does not have the same
undefined-behavior rule, so copying only the type-mismatch predicate would
over-report. The FreeBASIC implementation instead proves a concrete lowering
failure.

## FreeBASIC lowering and rule boundary

The proposed explicit-only warning is `FBL-PTR-046`, category `ptr`.

The compiler sources establish the language-specific behavior:

- `src/compiler/parser/intrinsics/parser-quirk-mem.bas:286-295` takes the
  `Delete[]` data type and subtype from the static pointer expression.
- `src/compiler/ast/nodes/ast-node-mem.bas:227-239` allocates
  `elements * sizeof(allocated type)` and adds the count cookie when required.
- `src/compiler/ast/nodes/ast-node-mem.bas:321-360` creates the destructor
  iterator with the static pointer type, advances it with static pointer
  arithmetic and invokes the selected destructor on each addressed element.
- `src/compiler/ast/nodes/ast-node-mem.bas:381-411` chooses destructor-list
  construction and the deallocator from the static `Delete[]` expression.

Those facts yield two reportable FreeBASIC failures:

1. For a destructor-bearing array that may contain multiple elements, unequal
   static and allocated element sizes make the destructor loop use the wrong
   stride.
2. Even with one element or equal sizes, differing destructors are unsafe when
   the static destructor is not proved virtual.

`fb_linter_array_delete.bi` requires an accepted complete schema-27 model,
`parsed-storage-families` and `parsed-expression-origins`. It uses compiler
facts for `New[]`, `Delete[]`, element count, pointer types, aggregate layouts,
inheritance, destructors, vtable slots and source locations. The existing B73
compiler exposes all required facts. No compiler change is needed.

The consumer accepts only a stable local pointer with one proved `New[]`
acquisition. It supports declaration initializers and a later compiler-owned
assignment. It refuses aliases, escapes, calls that may retain the pointer,
address-taking, pointer writes, reassignments, placement allocation,
incomplete layouts, broken inheritance, incomplete locations and exhausted
work budgets. Later-acquisition analysis starts at the acquisition statement,
so the compiler's earlier zero-initialization is not mistaken for an escape.
Findings are planned and validated before atomic publication.

Unknown array counts are treated as possibly multiple only after all other
ownership and type proofs succeed. Constant zero stays quiet. Constant one
cannot trigger a stride finding, but it can trigger a destructor-dispatch
finding. Same static and allocated types, exact derived pointers, same-size
derived arrays with a virtual base destructor, escaped owners and reassigned
owners stay quiet. Scalar `New` followed by `Delete[]` remains solely owned by
`FBL-PTR-032`. No automatic rewrite is offered.

## Frozen private inputs

All work is contained in `build/array-delete-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_array_delete.bi` | `7DD224F409CE0ACDAA31D394EAC8961A02983A9A39845E0C7CA0FDE11427A0F3` |
| `compile_array_delete.bas` | `95147A073624968FE934F1D0506B669FEB239E14C8DA28A4D0D0EEB143328914` |
| `array_delete_probe.bas` | `5CA28547853FE4F26EE66178A5AE283626873970A783DC1D9399C3B6FC3BA183` |
| `array_delete_runtime.bas` | `A225BB0EB9D4B4AF3F66A8C8C77115047AB40D47FDF876AC96A2EA2FE078B42E` |
| `array_delete_probe.fbcsem` | `04DB21C3011AEAF8C3545259456712DF32545ABC9D39C625B04CB2F6A800988F` |
| `array_delete_probe.fbcdia` | `F7AACCF759E829B2D54C62B8B9329CE643BE641A68C942DF1ADDA21CB8E10595` |
| `qualify_array_delete.py` | `18A4990A8C1F33FD045D528CC5D95A2EF751E9E8A6FD77735DC0F06105D329F8` |
| `qualify_array_delete_malformed.py` | `95980AC7A3E850E3DA1E3FBDFC4EBB7A4CD7E382AA23D714314E68519B2996B6` |
| `qualify_array_delete_private.py` | `53151793DFB80879DB66144EA34CE694D6CD18D0D432CE74E05A7790140E52A0` |
| `qualify_array_delete_live.py` | `591AA6106B3B7CFD98F09F7D4281245AA4EDCC995D7B0DAF789AF266741B8076` |

The focused receipts and evidence-only candidate are also frozen:

| File | SHA-256 |
| --- | --- |
| `ARRAY-DELETE-PREDICATE01.json` | `46D82FF683C708DDC426774EFFA09D2020BC907416A1598F52D1452896891108` |
| `ARRAY-DELETE-MALFORMED01.json` | `E238A049D4B3A6393C79CCB2DC87078AF56D6DC8310A67B16504869CF0C9DC71` |
| `ARRAY-DELETE-PRIVATE01.json` | `90B2BEE28FCE82EA02DA1F54813D297C78F76C19BDD0A008F773753074FBCD22` |
| `ARRAY-DELETE-LIVE01.json` | `814A6E6FA6F409232D2389D210FF4E97F9B87482FB7701990583F55CD798257C` |
| `fb_linter_array_delete_candidate.exe` | `9B3576D15DE70B916E5B881BF54D08D04453B4FD3FD0A79EB81124BFDC3A371D` |

The evidence-only private integration inputs are:

| File | SHA-256 |
| --- | --- |
| `fb_linter_array_delete_private.bas` | `3CE3A5ABA3392253EC40ED4A442E205E1A7F1547061BEB45BD04B0A875EF629B` |
| `fb_linter_rule_catalog.bi` | `A8A7983D4D976BA9916E8673AA349672618F2E422A8A36C861C2090F4C708AC1` |
| `fb_linter_semantic.bi` | `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305` |
| `fb_linter_semantic_contracts.bi` | `6E2E9774BD9BF016855E105370723F1D576F0D04EED9650C26578BA9C6C23B29` |

These private integration copies are reference material only. They must not
replace current shared files.

The compiler was
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
The installed linter remained SHA-256
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`.

## Focused qualification

`ARRAY-DELETE-PREDICATE01.json` independently evaluates the compiler model
without importing or executing the FreeBASIC consumer. It records three exact
findings:

- line 40, direct `New ArrayDerived[3]` through `ArrayBase Ptr`, with 16-byte
  static and 48-byte allocated strides;
- line 46, the same stride failure after a later assignment;
- line 104, one equal-size element released through a non-virtual base
  destructor, which isolates the destructor-dispatch failure.

The seven quiet release sites cover an unknown parameter, same static and
dynamic type, exact derived pointer, equal-size virtual destruction, the
separately owned scalar/array mismatch, escaped ownership and reassignment.

`array_delete_runtime.bas` confirms the important FreeBASIC exception to the
C++ rule: three equal-size derived elements released through a virtual base
pointer invoke both the derived and base destructors three times. This justifies
keeping that case quiet instead of copying C++ undefined behavior wholesale.

`ARRAY-DELETE-MALFORMED01.json` records eight fail-closed mutations: missing
storage capability, missing finalized layout, a wrong base relationship,
inconsistent type layout, missing allocation subtype, an invalid assignment
binding, a wrong release owner and a missing completion footer.

`ARRAY-DELETE-LIVE01.json` records exact jobs 1 and 4 parity, all three sites,
seven quiet controls, semantic acceptance, explicit-only activation,
no-semantic quiet and the rule explanation. `ARRAY-DELETE-PRIVATE01.json`
records the narrow consumer compile, byte-for-byte model and diagnostics
reproduction, independent predicate, native runtime control, all malformed
refusals, zero-finding source lint for four authored FreeBASIC files, unchanged
guarded inputs and removal of temporary outputs.

Model reproduction must retain the basename
`array_delete_probe.generated.c`. FreeBASIC includes the output basename in a
compiler-created module constructor, so an arbitrary basename is not a
byte-identical reproduction.

No shared source, compiler source, semantic reader, main, catalog, version,
inventory, build input or installed image was changed.

## Dedicated integration steps

The dedicated integration task is the sole owner of these actions:

1. Recheck the frozen hashes, then copy only `fb_linter_array_delete.bi` to
   `src/fb_linter_array_delete.bi`.
2. Include it immediately after `fb_linter_memory_family_rules.bi`, where the
   ownership machinery is available. Call `RunArrayDeleteChecks` immediately
   after `RunMemoryFamilyChecks` on an accepted semantic context.
3. Activate `FBL-PTR-046` in the semantic-contract selection gate.
4. Register `FBL-PTR-046` as an explicit-only `ptr` warning. Its explanation
   must name the static-stride and destructor-dispatch failures, exact semantic
   requirements, stable local ownership and the absence of an automatic fix.
5. Map `clang-analyzer-cplusplus.ArrayDelete` and
   `cplusplus.ArrayDelete` to `FBL-PTR-046` in the migration inventory. Keep
   `FBL-PTR-032` as the owner of scalar/array form mismatches.
6. Build one combined candidate without changing the shared compiler or any
   frozen worker handoff.
7. Run `qualify_array_delete_live.py` against the combined candidate with B73
   and `C:\Nextcloud\games\FreeBASIC_packages\fbc\inc`. It checks three exact
   findings, seven quiet sites, jobs 1 and 4 identity, explicit-only policy,
   no-semantic quiet and explanation text.
8. Run the normal combined and installed acceptance gates. Reconcile the
   authoritative inventory count only after both succeed.

No inventory credit is claimed by this handoff. The authoritative open count
remains 590 until the dedicated integration task records accepted adoption.

<!-- end of UPSTREAM-ARRAY-DELETE-HANDOFF.md -->
