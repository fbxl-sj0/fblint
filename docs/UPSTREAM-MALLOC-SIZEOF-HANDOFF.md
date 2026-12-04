# FBL-PTR-048 malloc SizeOf type-mismatch handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-MALLOC-SIZEOF-HANDOFF.md`

Purpose: Freeze the private implementation and qualification evidence for
Clang Static Analyzer `unix.MallocSizeof` and its clang-tidy alias.

Responsibilities: Record the upstream predicate, the FreeBASIC semantic
mapping, conservative refusal boundaries, exact inputs and integration gates.

This file intentionally does not claim shared adoption, installed-tool
qualification, inventory closure or release acceptance.

## Upstream rule

The implementation is pinned to LLVM revision
`f83b23d069c32b5712562bbad39f3b8037299454` and these authoritative inputs:

- [pinned MallocSizeofChecker source](https://github.com/llvm/llvm-project/blob/f83b23d069c32b5712562bbad39f3b8037299454/clang/lib/StaticAnalyzer/Checkers/MallocSizeofChecker.cpp)
- [pinned checker tests](https://github.com/llvm/llvm-project/blob/f83b23d069c32b5712562bbad39f3b8037299454/clang/test/Analysis/malloc-sizeof.c)
- [clang-tidy alias documentation](https://clang.llvm.org/extra/clang-tidy/checks/clang-analyzer/unix.MallocSizeof.html)

The upstream checker recognizes direct `malloc`, `calloc` and `realloc`
calls whose result is converted to a non-void pointer. It visits every
integral or unscoped-enum argument and follows multiplication, parentheses
and implicit casts. An argument is eligible only when that traversal finds
exactly one `sizeof`. It reports when the result pointee type is incompatible
with the `sizeof` operand type.

Compatibility is based on type identity, not equal byte size. Pointer layers
are compared recursively, `void *` is compatible with another pointer at the
corresponding layer, arrays compare through their element type, and a simple
standard-layout one-field record can wrap the exact scalar type. Qualifiers do
not create an allocation-size mismatch. Unrelated scalars and records remain
incompatible even when they have the same size.

The proposed FreeBASIC mapping is the explicit-only warning `FBL-PTR-048`,
category `ptr`. Existing `FBL-PTR-004` and `FBL-PTR-005` retain their current
allocation and broad `SizeOf` behavior. The new rule only reports the exact
destination-pointee versus `SizeOf` operand-type mismatch.

## FreeBASIC implementation

`fb_linter_malloc_sizeof.bi` uses accepted schema-27 facts only. Allocators
must be compiler-selected runtime calls with these exact name and alias pairs:

- `ALLOCATE` and `malloc`, with one argument;
- `CALLOCATE` and `calloc`, with two arguments;
- `REALLOCATE` and `realloc`, with two arguments.

User procedures with the same FreeBASIC names remain quiet. The consumer does
not infer identities, receiver types or `SizeOf` operands from source text.

The receiver comes from the assignment target or the complete chain of
compiler conversion parents. This covers declarations, ordinary assignment,
fields, array elements, dereferenced destinations, procedure returns, typed
arguments and explicit pointer casts. An outer `Any Ptr` conversion defines
an intentionally untyped destination. `Any Ptr` at a recursive pointer layer
matches another pointer, consistent with upstream `void *` handling.

Type comparison uses complete compiler dtypes and canonical subtypes. It
keeps pointer depth significant, ignores Const for allocation sizing, rejects
unrelated same-width scalar types, and preserves distinct UDT identities.
A non-union UDT with no base or virtual table is compatible with a scalar only
when it has exactly one non-array field, the field occupies the full record,
and that field type is recursively compatible. Compiler canonicalization
makes primitive and UDT aliases behave like their underlying types.

FreeBASIC `Byte Ptr` and `UByte Ptr` destinations are excluded as intentional
raw-storage views. This is the one deliberate language adaptation beyond the
upstream C predicate. An untyped `Any Ptr` destination is also quiet because
there is no destination element type to contradict.

Every integral allocator argument is checked independently. The traversal
uses compiler-owned original expression and `SizeOf` provenance. It follows
only parentheses and multiplication, stops at other operators, and requires
exactly one `SizeOf` in that argument. Thus element-count multiplication and
nested multiplication work, addition remains outside the rule, and two
`SizeOf` queries in one argument remain quiet. A `Callocate` can report both
arguments at the same physical call site when both independently mismatch.

The rule requires these capabilities for every module:

- `size-query-inputs`
- `selected-call-argument-inputs`
- `parsed-expression-origins`
- `macro-reference-origins`

Call-expression relations are indexed once under a bounded work budget.
Ambiguous receiver types, ambiguous call-expression provenance, incomplete
query records, invalid canonical types, missing argument expressions, missing
physical locations, exhausted work or recursion bounds, and unavailable
capabilities record an analysis failure. Findings are staged and published
atomically, so a failed model cannot leak partial results. No automatic
rewrite is offered.

Existing compiler B73 supplies all required facts. No compiler source or
compiler binary change is part of this handoff.

## Frozen private inputs

All work is contained in `build/malloc-sizeof-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_malloc_sizeof.bi` | `930ECDC8B5B98B9019A540E598AD8536D0C2AE122B4C0954B7AED813CD9069EE` |
| `fb_linter_malloc_sizeof_private.bas` | `52455A441EFCBEF89360E0799D0CA56EE8591CFBE8A575164ECEE68C3C973F98` |
| `malloc_sizeof_probe.bas` | `515B09752607E842E8E03F723AFB01AF623DD1E808FE24BAB307F06FEFEE33C4` |
| `malloc_sizeof_edges.bas` | `9E0572C4A4606E52521FCD59CA821712610DC508E24FAC92211458EC4F29DBFF` |
| `malloc_sizeof_include.bi` | `BDBF88A840A3C0A6C57574EEEAF7CE0C0B941C5F1A84B8C6E3722BC7FA5CE674` |
| `malloc_sizeof_probe.fbcsem` | `6CC0DD0C8BFE54333F0F27807908114E5488B103DE7756CD37461C4B46137AC7` |
| `malloc_sizeof_probe.fbcdia` | `954ECCBC5547D0231ED074C1F0C5D9241DD0E2E405DFECF0DA648E5FBA01DCF9` |
| `malloc_sizeof_edges.fbcsem` | `C975DEE86605AF759991A90C4F85FB717B831FFEEFD6A8DDC84CCE121F5E564A` |
| `malloc_sizeof_edges.fbcdia` | `F5381758E5DD3AF037D3E1DE144F5AC2D4FBA1B91F10D250F4ED4849EA1FAAE0` |
| `qualify_malloc_sizeof_live.py` | `C7EB8CD03474270455BD903646D951F8DAB3136316835A958F3BB97C45E69532` |
| `qualify_malloc_sizeof_malformed.py` | `A0193C9B7338A068BE8248B31135C2511B221AD8CD8D88002E57C4603EF49ADC` |
| `qualify_malloc_sizeof_transport.py` | `242BEE818B198F90E490504DC7C57A5C103BD14D5D8A68682BD139DDCAD5D2FF` |
| `prepare_malloc_sizeof_handoff.py` | `5C956182F2B1AE7D161D19132D773FF1E3CF5DB3FC765F62D6C4BBD0BBDDCF9D` |

Focused receipts and the evidence-only candidate are frozen:

| File | SHA-256 |
| --- | --- |
| `MALLOC-SIZEOF-LIVE01.json` | `E1659A8B3FAA04AB5DB7A8CDF07F2512B0B9E932DBAE976B59023EF16D0D6716` |
| `MALLOC-SIZEOF-MALFORMED01.json` | `7696289BBA099F11B213D863496DE3BA95DAEAB8A7B0BF8830B00AF4B4739A68` |
| `MALLOC-SIZEOF-TRANSPORT01.json` | `2C2B20363BAFF750683827D1EA9946F75E5FA17AD040E6A2C35325B473D54066` |
| `MALLOC-SIZEOF-READY01.json` | `70BE6D7EF437B3CFBB267D7318CCD5D9BC68EFF357A3D07025307550E757C8A1` |
| `fb_linter_malloc_sizeof_candidate.exe` | `CE4A16039B9A392B013749065F5A148B79F1489566AAB5E82A538B5ACEEC6376` |

The compiler is
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
The installed linter remained SHA-256
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`.

## Focused qualification

`MALLOC-SIZEOF-LIVE01.json` records these positive controls:

- eleven exact baseline findings at lines 62 through 68, 79, 92 and twice at
  line 93;
- seven exact receiver-edge findings, including the physical included macro
  site at `malloc_sizeof_include.bi:10:36`;
- exact jobs 1 and 4 parity;
- exact Win32, Win64 and Linux parity;
- private selection gating, no-semantic quiet and live suppression behavior;
- semantic acceptance 1 and operational errors 0 in every positive run.

The compatible controls cover scalar and UDT identity, multiplication,
reallocation, pointer-to-pointer allocation, recursive `Any Ptr`, untyped and
byte storage, array `SizeOf`, the one-field wrapper, primitive and UDT aliases,
and Const. Mismatch controls cover different scalar types, same-width scalar
types, different one-field records, multi-field records, pointer depth in both
directions, nested multiplication, inner explicit casts, and both `Callocate`
arguments. Two queries, addition, an outer `Any Ptr` cast, correct returns,
untyped arguments and user-defined allocator lookalikes stay quiet.

The private shell reuses `FBL-PTR-046`, so default explicit-only catalog
policy cannot be represented without colliding with that existing rule. The
live controller instead proves the consumer's selection gate by selecting a
different rule. Dedicated integration must register `FBL-PTR-048` as
explicit-only and prove that policy on the combined image.

`MALLOC-SIZEOF-MALFORMED01.json` records 18 atomic refusals: four missing
capabilities, missing completion footer, each of five missing `SizeOf` query
fields, each of five invalid query fields, missing and conflicting
call-expression relations, and a missing call-argument expression. Every case
published zero findings.

`MALLOC-SIZEOF-TRANSPORT01.json` records exact binary and text transport
parity for all eleven baseline findings. `MALLOC-SIZEOF-READY01.json` records
a successful private candidate rebuild, candidate and compiler hashes pinned
across all behavioral receipts, byte-for-byte reproduction of both positive
models and diagnostics, zero-finding source lint for all five authored
FreeBASIC files, unchanged shared inputs and removal of temporary outputs.

The compiler output basename must stay `malloc_sizeof_probe.generated.c` or
`malloc_sizeof_edges.generated.c` when reproducing the frozen text models.
FreeBASIC records the backend output basename in generated module metadata.
The rebuilt PE hash is intentionally not treated as a reproducibility claim;
behavioral receipts pin the evidence-only candidate itself.

No shared source, compiler source, semantic reader, main, catalogue, version,
inventory, build input or installed image was changed.

## Dedicated integration steps

The dedicated integration task is the sole owner of these actions:

1. Recheck every frozen hash, then copy only
   `fb_linter_malloc_sizeof.bi` to `src/fb_linter_malloc_sizeof.bi`.
2. Include it immediately after `fb_linter_memory_size_rules.bi` and call
   `RunMallocSizeofChecks` immediately after `RunMemorySizeChecks` on an
   accepted semantic context.
3. Activate `FBL-PTR-048` in the semantic-contract selection gate.
4. Register `FBL-PTR-048` as an explicit-only `ptr` warning. Its explanation
   must state that exact type identity matters even at equal byte size, name
   the three runtime allocators, distinguish raw Byte storage, keep
   `FBL-PTR-004` and `FBL-PTR-005` separate, and say that no automatic rewrite
   is available.
5. Map `clang-analyzer-unix.MallocSizeof` and `unix.MallocSizeof` to
   `FBL-PTR-048` in the migration inventory. Do not change existing mappings
   for `FBL-PTR-004` or `FBL-PTR-005`.
6. Build one combined candidate without changing B73 or another frozen worker
   handoff.
7. Run all four private controllers against the combined candidate. Remove the
   `MALLOC_SIZEOF_PRIVATE_RULE_ALIAS` define or parameterize the controllers
   to select and expect `FBL-PTR-048`. The ready controller's private rebuild
   step remains evidence-only and should not replace the combined build.
8. Add a combined-image control proving that `FBL-PTR-048` is quiet by default
   and active only under explicit selection.
9. Run the normal combined and installed acceptance gates. Reconcile the
   authoritative inventory count only after both succeed.

No inventory credit is claimed by this handoff. The authoritative open count
remains 590 until the dedicated integration task records accepted adoption.

<!-- end of UPSTREAM-MALLOC-SIZEOF-HANDOFF.md -->
