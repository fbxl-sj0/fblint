# Taint storage and direct-call completion handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-TAINT-STORAGE-HANDOFF.md`

Purpose: Freeze the private FreeBASIC completion and qualification evidence for
clang-analyzer `optin.taint.GenericTaint`, `optin.taint.TaintedAlloc` and
`optin.taint.TaintedDiv`.

Responsibilities: Record the upstream model, conservative FreeBASIC mapping,
exact evidence, refusal boundaries and dedicated integration steps.

This file intentionally does not claim shared adoption, installed-tool
acceptance, official inventory credit or completion of the broader audit.

## Upstream rules

The reference is pinned to LLVM revision
`468782c725d8f58ee11466b187bc3d7b0f7e3a98`:

- [generic taint checker](https://github.com/llvm/llvm-project/blob/468782c725d8f58ee11466b187bc3d7b0f7e3a98/clang/lib/StaticAnalyzer/Checkers/GenericTaintChecker.cpp)
- [taint state implementation](https://github.com/llvm/llvm-project/blob/468782c725d8f58ee11466b187bc3d7b0f7e3a98/clang/lib/StaticAnalyzer/Checkers/Taint.cpp)
- [taint interface](https://github.com/llvm/llvm-project/blob/468782c725d8f58ee11466b187bc3d7b0f7e3a98/clang/include/clang/StaticAnalyzer/Checkers/Taint.h)
- [upstream regression fixture](https://github.com/llvm/llvm-project/blob/468782c725d8f58ee11466b187bc3d7b0f7e3a98/clang/test/Analysis/taint-generic.c)

`upstream/UPSTREAM-LLVM.json` pins the repository paths, URLs, revision, byte
counts and SHA-256 values. The local generic checker source is SHA-256
`0578E9E250CAA44E0596AE2D845B1DA0F400F6D6E034E2CB46C766DBFAF24930`.

LLVM associates taint with storage regions and symbolic values, propagates it
through modeled expressions and calls, and checks sink-specific constraints.
The existing FreeBASIC rules already map the applicable source, propagation
and sink APIs to `FBL-SEC-024`, `FBL-SEC-025` and `FBL-SEC-026`. Their missing
surface was compiler-proven aggregate storage and bounded direct procedures.

## FreeBASIC implementation

`fb_linter_taint_storage_rules.bi` extends the three existing diagnostic IDs;
it does not add a rule or duplicate the established local scalar engine.

The new analyze pass consumes accepted schema-27 compiler facts and:

- enumerates scalar leaves of finalized, non-union, lifecycle-free local
  records, including nested records;
- enumerates bounded fixed scalar arrays and requires exact element identity;
- resolves compiler-proven direct `ByRef` aliases without source-name guesses;
- reuses the established taint call classifier, ABI checks and source/sink
  tables instead of maintaining a second API catalogue;
- follows ordered assignments, compiler zero fills, recognized C memory
  clears, comparisons, branches, joins and loops;
- keeps origin, zero and allocation-range propositions independent, so a guard
  can prove a bound or nonzero value without pretending to sanitize origin;
- summarizes direct scalar functions that return a source, a constant, one
  formal, an `IIf`, or multiple consistently representable returns;
- transfers exact `ByVal` actuals and definite scalar `ByRef` effects;
- treats conditional or unresolved mutation as opaque and suppresses a report;
- stages findings until every call or expression has a verified physical
  source location, then publishes through the existing rule messages.

The generic sink rule reports a tainted record field or fixed-array element at
the existing ABI-verified command, loader or format-string call. The allocation
rule requires both taint and absence of a proved safe extent or product. The
division rule requires both taint and absence of a proved nonzero divisor.

Observed-only private procedures are analyzed because they retain a validated
compiler CFG and remain security-review source. Emitted procedures with
unknown reachability, opaque operations, embedded assembly, or unknown control
edges are refused. Missing required capabilities or malformed model relations
fail closed under `--require-semantic`.

Variable array indices, dynamic arrays, unions, bit fields, field arrays,
lifecycle-bearing records, arbitrary pointer aliases, cross-root aggregate
copies, unresolved, virtual, indirect or external mutation, and uncertain
narrowing remain quiet. Formal roots are analyzed only to construct direct-call
effects and are never reported by this pass.

No compiler or independent-reader change is required.

## Focused qualification

`TAINT-STORAGE-QUALIFICATION01.json`, SHA-256
`B075A3529C7BFB016847942D2919CC98D9D9282385BF24AC10BB0313FA0AA1FE`,
records 20 passing cases against candidate SHA-256
`E89540CB79442CE379D95CF1BE54434A74660B13889D3FA51927F13F2B77A2C2`.

The completion fixture emits exactly 15 findings: 2 `FBL-SEC-024`, 5
`FBL-SEC-025` and 8 `FBL-SEC-026`. Positive cases cover record fields, fixed
arrays, direct aliases, runtime output sources, direct tainted returns,
identity `ByVal` returns, definite tainted `ByRef` effects, mixed direct-return
paths, branch joins and loop-carried state.

Quiet controls cover nonzero divisor guards, nested allocation bounds,
overwritten command values, independent record fields and array elements,
ABI-verified whole-record zero fill, definite clean `ByRef` effects,
conditional `ByRef` mutation, unknown aggregate mutation and variable array
indices.

Exact sites agree under Win64 text with jobs 1 and 4, Win32 text, Linux text,
Win64 binary and a live Win64 compiler invocation. Analyze and combined engines
include all 15 sites; the lint engine and disabled semantics exclude them.
Individual selection produces exactly 2, 5 and 8 sites, and ignoring
`FBL-SEC-025` preserves the other 10. Suppression removes every finding, and
`--fix` leaves the fixture byte-identical. Damaged capability and node-parent
bundles both fail closed with exit 2 and zero findings. The installed linter
reports zero source-only findings for the new module and fixture.

The semantic compiler remained SHA-256
`A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`.
The unchanged installed linter remained SHA-256
`6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`.
No unrelated broad suite was run.

## Frozen private inputs

All implementation and test work is under
`build/taint-storage-flow-completion-work`.

| File | SHA-256 |
| --- | --- |
| `candidate/src/fb_linter_taint_storage_rules.bi` | `6DD6027F7D15328884860A61A7D14F1BBC879317AEDA7F34F34F10193F777E5A` |
| `candidate/src/fb_linter.bas` | `0D2090C107B57007E59335F9D710B803295ABEA4066956874221B83216ECB245` |
| `candidate/src/fb_linter_check_dispatch.bi` | `7308EE8DAEB469AD014112797F2981D12885AA54048F7683536DDBD42958AEF3` |
| `candidate/fb_linter-taint-storage-o0.exe` | `E89540CB79442CE379D95CF1BE54434A74660B13889D3FA51927F13F2B77A2C2` |
| `taint_storage_flow.bas` | `5D5BAA8D22FCA56BB0D8EE76475B4182BA9B129982A4D2586B091FAC44EB4187` |
| `qualify_taint_storage.ps1` | `76089A3E3FC06F4C08F3C50C98E627B7EDCF3CDB8537F70A3D414EBCC4BA1DDF` |
| `TAINT-STORAGE-QUALIFICATION01.json` | `B075A3529C7BFB016847942D2919CC98D9D9282385BF24AC10BB0313FA0AA1FE` |
| `upstream/UPSTREAM-LLVM.json` | `E9BE5AE6D40A099E5E3A9C9A502C6A3C141F7A51BE181D2B3A8344E8E79C6A2A` |
| `upstream/clang__lib__StaticAnalyzer__Checkers__GenericTaintChecker.cpp` | `0578E9E250CAA44E0596AE2D845B1DA0F400F6D6E034E2CB46C766DBFAF24930` |
| `upstream/clang__lib__StaticAnalyzer__Checkers__Taint.cpp` | `5E58188DD366F477E8D4EB9BC47A92A7E0D700F11C167F415EC81E41A7764FF6` |
| `upstream/clang__include__clang__StaticAnalyzer__Checkers__Taint.h` | `DE7AB82ADD2CCA2F9AEE98DE8D90674E57CD414B453FA683D1EB131ED86E85F6` |
| `upstream/clang__test__Analysis__taint-generic.c` | `57E39BFD7C13C321DD241538651EDF9B775AA4F32D01B529D1976D2F6A6165E6` |

The qualification receipt pins all four semantic bundle pairs. At
qualification time the shared `fb_linter.bas` was SHA-256
`280A4320880625055306D929F609322E06098FCAC83797F2527564ABFC1AF197`
and shared dispatch was SHA-256
`59E21E603A469C09F5AFB5334737EFD5EDC3C66798502359E0EFB043471F6196`.

## Dedicated integration steps

Integration should:

1. copy the new storage module into shared `src`;
2. add `#Include Once "fb_linter_taint_storage_rules.bi"` immediately after
   the existing taint module include;
3. call `RunTaintStorageChecks` in analyze dispatch immediately after
   `RunTaintChecks`;
4. update the three catalogue descriptions and upstream inventory rationale to
   replace the old aggregate/interprocedural exclusions with the bounded scope
   above;
5. build and qualify the current combined candidate before installation;
6. retain exact source, installed-image and compiler hashes in the combined
   receipt.

The shared compiler, reader, main, catalogue, dispatch, generated inventory
and installed images remain integration-owned.

<!-- end of UPSTREAM-TAINT-STORAGE-HANDOFF.md -->
