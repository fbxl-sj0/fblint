# Divide-zero storage and call completion handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-DIVIDE-ZERO-HANDOFF.md`

Purpose: Freeze the private FreeBASIC completion and qualification evidence for
clang-analyzer `core.DivideZero`.

Responsibilities: Record the upstream predicate, conservative FreeBASIC
mapping, exact evidence, refusal boundaries and dedicated integration steps.

This file intentionally does not claim shared adoption, installed-tool
acceptance, official inventory credit or completion of the broader audit.

## Upstream rule

The reference is pinned to LLVM revision
`1f54b8458a00666e04831071b718befca263e559`:

- [implementation](https://github.com/llvm/llvm-project/blob/1f54b8458a00666e04831071b718befca263e559/clang/lib/StaticAnalyzer/Checkers/DivZeroChecker.cpp)
- [documentation](https://clang.llvm.org/docs/analyzer/checkers.html#core-dividezero-c-c)
- [LLVM license](https://github.com/llvm/llvm-project/blob/1f54b8458a00666e04831071b718befca263e559/LICENSE.TXT)

`UPSTREAM-LLVM.json` pins the repository, checker path and revision. The local
checker source is SHA-256
`6C40D94307A6C55B7E69B6FB30323BED3409AEA040F7BE881C3D39BC29250832`.

LLVM splits the denominator state and reports ordinary division by zero only
when the nonzero state is infeasible. Its sibling taint frontend reports a
possibly-zero external value. This packet implements the definite-zero
predicate. Existing `FBL-SEC-026` remains responsible for tainted divisors.

FreeBASIC floating `/` is intentionally excluded because it does not share the
integer runtime-failure contract. The mapped operators are built-in integer
division (`\`) and `Mod`.

## FreeBASIC implementation

`fb_linter_divide_zero_storage_rules.bi` extends existing `FBL-NUM-046`; it
does not add a diagnostic ID. Existing direct local scalar flow remains in
`fb_linter_divide_zero_rules.bi`.

The new pass consumes accepted schema-27 compiler facts and:

- enumerates integer leaves of finalized, non-union, lifecycle-free local
  records, including nested records;
- enumerates bounded fixed integer array elements and joins all possible
  targets for symbolic subscripts;
- resolves compiler-proven direct `ByRef` aliases without guessing source
  names or arbitrary pointer provenance;
- follows assignments, zero fills, equality guards, branches, joins and loops
  with a zero, nonzero and opaque state lattice;
- summarizes bounded direct integer functions returning constants, a formal,
  an `IIf`, or multiple consistently proved returns;
- transfers exact `ByVal` actuals and exact `ByRef` effects, including helpers
  which definitely write zero or nonzero on every exit;
- stages each source expression across all applicable storage targets and
  reports only when the joined divisor state is exactly zero;
- publishes through existing `NumericSemanticReport` at the compiler-linked
  physical `\` or `Mod` expression.

The pass remains quiet for unknown or conditional mutation, unresolved,
virtual, indirect and external calls, dynamic arrays, unions, bit fields,
field arrays, lifecycle-bearing records, arbitrary pointer aliases and
uncertain narrowing. Formal roots are analyzed only to build call effects and
are never reported directly. A comparison can refine an opaque integer to an
exact arm state because the comparison establishes the current value.

Every participating module must advertise procedure linkage, source call
bindings, selected call-argument inputs and function-result inputs. Each
observed storage phase must advertise assignment-storage trees, and arrays
also require array-storage inputs. Missing or malformed evidence fails closed.
No compiler or independent-reader change is required.

## Focused qualification

`DIVIDE-ZERO-QUALIFICATION01.json`, SHA-256
`627011AA2C05832FDEC4CE026D655B6E887366793914D4756E1499D1DCAF3D01`,
records 19 passing cases against optimized candidate SHA-256
`30296EAEC1A431E882829ADF25C587B79C9FE9B2E9AFCF5EB630592A970905B0`.

The completion fixture emits exactly 13 findings. Positive cases cover direct
and nested record fields, exact and all-zero symbolic fixed-array elements, a
direct alias write, equality refinement from an opaque producer, a definite
`ByRef` write, all-zero branch joins, a loop-carried write, constant and
`ByVal` direct results, `IIf` summaries and multiple-return summaries. Quiet
controls cover nonzero storage, mixed symbolic elements, mixed joins, mixed
result summaries, conditional `ByRef` mutation and dynamic arrays.

Exact sites agree under Win64 text with jobs 1 and 4, Win32 text, Linux text,
Win64 binary and a live Win64 compiler invocation. The analyze and combined
engines include all 13 sites; the lint engine, explicit ignore and disabled
semantics exclude them. Suppression removes all findings, and `--fix` leaves
the fixture byte-identical. Damaged required capability and node-parent
relationship bundles both fail closed with exit 2 and zero findings. The
installed linter reports zero source-only findings for the module, wiring and
fixture.

The existing scalar fixture preserves all 12 established marked sites and now
emits exactly three intentional additions: its direct helper that returns zero
and the record-field and fixed-array cases previously documented as outside
the scalar model. Its writable `ByRef`, direct formal, static/shared storage,
floating division and uncertain narrowing controls remain quiet.

The optimized compiler emitted pre-existing GCC `maybe-uninitialized`
warnings in unrelated snapshot modules. Neither new divide-zero source file
appeared in those warnings. No unrelated broad suite was run.

## Frozen private inputs

All implementation and test work is under
`build/divide-zero-completion-work`.

| File | SHA-256 |
| --- | --- |
| `candidate/src/fb_linter_divide_zero_storage_rules.bi` | `83E7F60ED620F59758FF9C8888F0FA8115F4621F5A7757043CB29BF28145A2B1` |
| `candidate/src/fb_linter_divide_zero_rules.bi` | `1405FE692F480B6DBE4823FE6086A6F8AE7302B20F1C82BA63ECCEA2DFE079DC` |
| `candidate/fb_linter-divide-zero.exe` | `30296EAEC1A431E882829ADF25C587B79C9FE9B2E9AFCF5EB630592A970905B0` |
| `divide_zero_storage.bas` | `EED65E4C9271C8F63B00EC8E3F6B61354C17F06D55BDE1CC2E8158CAFEAE5946` |
| `qualify_divide_zero.ps1` | `9D539A1E63E6646A699523383324964BAA7693AE2DC191740C2C2F1C7A78638F` |
| `DIVIDE-ZERO-QUALIFICATION01.json` | `627011AA2C05832FDEC4CE026D655B6E887366793914D4756E1499D1DCAF3D01` |
| `UPSTREAM-LLVM.json` | `9B5E465D3416B8DC5D7C5B3D3C27820340748E1B26C49E4D4707F6C9458B6A7A` |
| `upstream/DivZeroChecker.cpp` | `6C40D94307A6C55B7E69B6FB30323BED3409AEA040F7BE881C3D39BC29250832` |
| `upstream/LLVM-LICENSE.txt` | `8D85C1057D742E597985C7D4E6320B015A9139385CFF4CBAE06FFC0EBE89AFEE` |

The receipt pins all four semantic bundle pairs. At qualification time the
compiler was SHA-256
`A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`
and the unchanged installed linter was SHA-256
`6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`.

## Dedicated integration steps

The shared `fb_linter.bas` and `fb_linter_divide_zero_rules.bi` still match the
private snapshot base at handoff time. Integration should:

1. copy the new storage module into shared `src`;
2. add the one include and one `RunDivideStorageChecks` call shown by the
   candidate wiring file, rather than replacing the shared file wholesale;
3. update the catalogue description and upstream inventory rationale to
   replace the old aggregate/interprocedural exclusions with the bounded scope
   above;
4. build and qualify the current combined candidate before installation;
5. retain the exact source, installed-image and compiler hashes in the
   combined receipt.

The shared compiler, reader, main, catalogue, dispatch, generated inventory
and installed images remain integration-owned.

<!-- end of UPSTREAM-DIVIDE-ZERO-HANDOFF.md -->
