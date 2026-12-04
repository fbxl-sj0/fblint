# Installed rule coverage, 2026.10.246

Project: fb-linter

File: `INTEGRATION-246-RULE-COVERAGE.md`

Purpose: Record the first installed batch against the full remaining-rule goal.

Responsibilities: Product identities, coverage credit, qualification and rollback.

This file intentionally does not claim completion of the remaining inventory,
whole-tree compiler qualification, or execution of cross-target probe programs.

## Installed products

The three entry points share SHA-256
`83DB2C645CA727FD17BD9B04AF886195317E8E24EBC437756CF957A67C6DED66`:

| Command | Default engine | Diagnostic IDs |
| --- | --- | ---: |
| `fb_lint.exe` | lint | 635 |
| `fb_analyzer.exe` | analyze | 76 |
| `fb_linter.exe` | all | 711 |

The semantic compiler remains
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977`.
Compiler discovery still uses the shared `fb_linter.compiler` pointer.

The active goal began with 586 partial/deferred entries. This batch adds 15
explicit diagnostics across 12 providers and 16 upstream entries. Thirteen
entries are now mapped; three received implementations with demonstrated
remaining gaps. Current inventory: 398 mapped, 279 partial, 294 deferred and
2131 not applicable, totaling 3102 entries. There are **573 open entries**.

The [complete starting backlog](REMAINING-COVERAGE-20261021.csv) retains all 586
identities, their starting/current dispositions and remaining scope. It must
remain the goal ledger; finishing this release does not complete the goal.

`INSTALLED-UPSTREAM-DISPOSITIONS.json` is applied after historical generator
overrides. The real reducer passes fresh/stale/current controls for all sixteen
entries and preserves unrelated reviews. The dashboard, CSV and full goal ledger
agree. Its older 628 count was reconciled to the pre-goal 586 separately; only
the thirteen newly accepted entries are credited to this batch.

## Added checks

| Provider | Rules | Engine |
| --- | --- | --- |
| Core Foundation ownership and null arguments | FBL-LIFE-004, FBL-API-034 | analyze |
| CFNumber integral storage width | FBL-API-032 | lint |
| chroot working-directory transition | FBL-SEC-034 | analyze |
| fixed-address memory access | FBL-PTR-050 | analyze |
| allocator result versus SizeOf type | FBL-PTR-048 | lint |
| constructor initialization of Any fields | FBL-INIT-004 | analyze |
| derived-to-base value slicing | FBL-UDT-002 | lint |
| unconditional direct recursion | FBL-DESIGN-020 | analyze |
| MPI request lifecycle | FBL-PAIR-008 | analyze |
| representation-sensitive memcmp | FBL-MEM-005 | lint |
| declaration boundary spacing | FBL-FMT-037, FBL-FMT-038, FBL-FMT-039 | lint |
| native debugger/trap policy | FBL-DBG-001 | lint |

All new IDs require explicit selection. Reviewed defaults live alongside engine
ownership in `src/fb_linter_engine_policy.json`; the generated catalogue and both
normal/direct publication gates enforce that policy. Constructor analysis
explicitly reuses the existing initialization model. Spacing owns its pending
finding record. Allocation-size indexing ignores unrelated ordinary calls whose
lowering legitimately creates multiple source-expression relations.

The upstream baseline uses retained primary implementations and tests. For
example, [Clang's checker documentation](https://clang.llvm.org/docs/analyzer/checkers.html)
describes the CFNumber, retain/release, fixed-address, MPI and allocation checks.
The [pinned CFNumber implementation](https://github.com/llvm/llvm-project/blob/83ee07799c341b60965f07892f7bb3d175da05be/clang/lib/StaticAnalyzer/Checkers/BasicObjCFoundationChecks.cpp)
also excludes nonintegral storage from its width predicate. Per-packet handoffs
retain exact upstream revisions, licenses and source hashes.

## Remaining scope demonstrated by native probes

These accepted Linux models currently produce no finding for their selected rule:

- `scope_probes/array_member.bas`: a fixed array field declared `= Any` remains
  unset after its constructor. FBL-INIT-004 currently covers scalar/pointer fields.
- `scope_probes/c_malloc.bas`: a directly imported C `malloc` result is cast to a
  pointee type incompatible with its SizeOf argument. FBL-PTR-048 currently
  identifies the Allocate/CAllocate/ReAllocate intrinsics.
- `scope_probes/pointer_mpi_request.bas`: pointer-valued MPI request storage is
  reused without completion. FBL-PAIR-008 currently requires integral requests.

Those three entries remain partial. Their source hashes, accepted-model status
and observed findings are in `build/backlog-20261021/scope-review.json`.

## Verification

`build/backlog-20261021/rule-qualification.json` seals the following evidence:

- 498 unchanged compiled-source inputs and three identical optimized images;
- 14 focused packet controllers, including allocation malformed/transport cases;
- ten normal regression suites: CLI, compiler diagnostics, pointer semantics,
  context/core caches, architecture, maintained adoption, diagnostic contracts,
  external bundles and internal parallelism;
- 61 maintained adoption controls with 102 expected positive findings across
  twelve probes, including explicit defaults and both engine ownership gates;
- strict source-only lint on 18 changed/generated BASIC files: zero errors,
  warnings and information, honoring existing justified self-check suppressions;
- real promotion and forced sharing-failure restoration in a small owned tree.

`installed-controls.json` records six installed controls: discovery for all three
products and 35 real findings using their defaults, automatic compiler discovery
and no explicit engine/compiler argument.

The canonical fbc Python reader advanced to a different primitive table during
qualification. The independent policy tests therefore use an exact reader
snapshot from `3585aea87ff143bc80892f3dd8e7066f73fe033b`, validated against the
pinned compiler's 27 primitive entries. Its 41 Python files total about 450 KB.
The newer compiler worktree was preserved. This acceptance describes the pinned
compiler/linter pair, not every later compiler build or datatype ABI.

## Rollback

`tools/promote-products.ps1` checks source/tool pins and active readers, stages
the three images, replaces them atomically and retains one old shared image:

`build/backlog-20261021/installed-2026.10.245-fb_linter.exe`

Its SHA-256 is
`1FDF5200E9EA6FC47E487F280C11FA6222216C505DFB7177ED4684971EB7F5ED`.
The old executable identified .245 before promotion. `installation.json` records
successful promotion and `InstalledControlsPending: false`; helper controls prove
restoration after a failure replacing the second entry point. The compiler and
discovery pointer are unchanged.

<!-- end of INTEGRATION-246-RULE-COVERAGE.md -->
