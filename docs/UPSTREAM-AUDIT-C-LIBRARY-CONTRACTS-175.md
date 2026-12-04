<!--
    Project: fb-linter upstream rule audit
    File: UPSTREAM-AUDIT-C-LIBRARY-CONTRACTS-175.md
    Purpose: Record the diagnostic boundary and private qualification of the
             FreeBASIC adaptation of clang-analyzer-unix.StdCLibraryFunctions.
    Responsibilities: Source pins, contract coverage, overlap decisions,
                      semantic requirements, limits and qualification evidence.
    This file intentionally does NOT claim shared integration, installation,
    native Linux execution or complete path-sensitive C analyzer parity.
-->

# C library contract policy, checkpoint .175

## Status

`FBL-API-027` is privately qualified on a warning-enabled O1 candidate. The
shared include, semantic selector, dispatcher, explanation and inventory
closure remain deferred while checkpoints `.176` and `.177` own overlapping
shared files. The private candidate was not installed.

The current adaptation is deliberately classified as partial. It implements
the portable pre-call diagnostics that can be proved from current FreeBASIC
semantic facts. It does not pretend that constant and fixed-storage proofs are
equivalent to Clang Static Analyzer's general symbolic range and region model.

## Pinned upstream reference

The implementation was checked against llvm-project commit
`35a10827d093d5890948c9ac362ac546464a67bc`.

| Upstream file | Local pinned copy | SHA-256 |
| --- | --- | --- |
| `clang/lib/StaticAnalyzer/Checkers/StdLibraryFunctionsChecker.cpp` | `build/c_library_contract_work/upstream_StdLibraryFunctionsChecker.cpp` | `B6877293A2878A2AE19DC082F43924F3F11B8BDE64F455F05C1B4AA1D302F3D5` |
| `clang/test/Analysis/std-c-library-functions.c` | `build/c_library_contract_work/upstream_std-c-library-functions.c` | `FD24FA5C391225F2885EF7EF18D51ECFA61AF18755A30E8F310A6D61C050BAE2` |

The upstream checker has two distinct responsibilities:

- `Summary::ArgConstraint` entries are pre-call contracts. A definitely
  violated range, non-null or buffer-size constraint can produce the checker's
  invalid-argument report.
- summary cases, return constraints, invalidation and errno constraints refine
  the symbolic state after a call. They support later analysis and do not, by
  themselves, define another invalid-argument diagnostic.

`FBL-API-027` implements the first boundary. Return-value and errno modelling
are not silently reclassified as lint warnings.

## Maintained FreeBASIC contract table

The table contains 187 argument constraints for 126 distinct, case-sensitive C
aliases. A mechanical recount of the five builders produced the following
totals:

| Group | Aliases | Constraints | Scope |
| --- | ---: | ---: | --- |
| Core | 19 | 24 | character, environment and independent stdio arguments |
| Path | 23 | 31 | paths, descriptors, process execution and options |
| Metadata | 40 | 65 | metadata, directories, mapping and transfer buffers |
| Socket | 17 | 31 | descriptors, socket addresses and transfer buffers |
| Time | 27 | 36 | time objects, fixed result buffers and pthread objects |
| Total | 126 | 187 | portable FreeBASIC-relevant preconditions |

The source rejects an empty alias, malformed signature, conflicting signature,
duplicate constraint, impossible argument ordinal or an over-capacity table
before examining calls. The validated rows are then indexed in 257 bounded
hash buckets.

## Procedure and ABI identity

Only compiler-selected direct calls to bodyless external procedures are
eligible. A source spelling that merely resembles a C function is insufficient.
The external alias comparison is exact and case-sensitive, which prevents a
FreeBASIC procedure such as `GETENV` from being mistaken for the C symbol
`getenv`.

Compact signatures store a return kind, `/`, then formal kinds:

| Code | Required semantic shape |
| --- | --- |
| `v` | `Sub`, with no return value |
| `i` | signed 32-bit C integer |
| `u` | unsigned 32-bit C integer |
| `n` | signed integral scalar from 1 through 8 bytes |
| `a` | signed or unsigned integral scalar from 1 through 8 bytes |
| `s` | unsigned pointer-sized scalar, such as `size_t` |
| `p` | pointer of the target pointer width |
| `c` | narrow character pointer |
| `C` | pointer to a narrow character pointer |
| `w` | wide character pointer represented by `WString Ptr` |
| `x` | deliberately unconstrained formal or return type |
| `*` | final FreeBASIC `Vararg` formal |

The checker requires the exact formal count and effective pointer depth,
including `ByRef`. Normal entries require C calling convention. Win64
`Stdcall` is accepted only where the compiler target proves the platform ABI is
the same. `open` and `openat` use a narrow, separately validated variadic path:
their fixed prefix and final `Vararg` formal must match, the procedure must
remain bodyless, and no other variadic alias is admitted.

## Definite violation proofs

### Ranges

Converted integral constants come from compiler semantic values rather than
source text. Values use a sign plus unsigned magnitude, so checking negative
sentinels and full-width unsigned bounds does not rely on signed overflow.
Ranges are inclusive and may carry one explicit exception such as `EOF`.
Directory-descriptor contracts conservatively accept `AT_FDCWD` as `-100`
when the imported header's target macro value is not retained.

### Null arguments

The checker reports only a pointer value that the compiler-backed pointer flow
proves is zero. Unknown values, ordinary pointer variables and calls with an
inexact ABI remain quiet.

### Buffer sizes

Requested bytes may be a fixed constant, a constant size argument, or the
checked product of two constant arguments. Multiplication is guarded before it
can overflow `ULongInt`.

Available capacity is accepted only from compiler-owned fixed storage:

- addressed scalar or fixed-string storage with a known byte size;
- fixed arrays with validated ranks, inclusive bounds and element sizes;
- compiler-selected array subscripts and address offsets whose remaining
  extent can be computed safely;
- narrow `ZString` storage under its compiler-reported object extent.

Unknown provenance, heap capacity, rebound pointers and an invalid or
overflowing extent do not produce a speculative buffer warning.

### Reachability and reporting

Calls must occur in a reachable compiler control-flow block. No-return facts
are honored. At most the first proven precondition violation is reported for a
call, matching the upstream pre-call checker's one-report boundary.

The diagnostic is located at the compiler-retained original argument. Macro
expansions are reported at the physical invocation and labelled as such. Every
referenced source is hash-verified before a staged finding can be published.

## Ownership and overlap decisions

| Behavior | Existing owner | `FBL-API-027` decision |
| --- | --- | --- |
| `FILE Ptr` ownership, close/use state, EOF, error and seek state | `FBL-IO-023` | Excluded for operations owned by the stream policy. Independent paths, modes, descriptors, position objects and storage extents remain eligible. |
| Constant CRT mode syntax | `FBL-IO-022` | Excluded. A non-null mode pointer is a contract; validating mode characters is not. |
| Raw `Clear` or C `memset` misuse | `FBL-MEM-003`, `FBL-PTR-024`, `FBL-PTR-027`, `FBL-PTR-028` | Excluded. Those rules retain raw-memory semantics and fill/size diagnostics. |
| General null dereference and pointer arithmetic flow | `FBL-PTR-001`, `FBL-PTR-002`, `FBL-PTR-003`, `FBL-PTR-035` | Not duplicated. This rule checks a callee's explicit non-null argument contract. |
| Heap ownership, release families and escaped storage | pointer lifetime policies | Excluded from capacity inference. |
| Dangerous or obsolete C interfaces | `FBL-SEC-009`, `FBL-SEC-011` through `FBL-SEC-013`, `FBL-SEC-019` through `FBL-SEC-022` | The security policy remains independent. A definite argument-contract violation may still be reported when it is a different defect. |
| Tainted values crossing security boundaries | security and taint policies | Excluded. This rule uses constants and definite fixed-storage facts only. |

## Atomic failure and resource limits

The module refuses the entire context instead of publishing partial findings
when a required capability, source digest, original argument, origin, pointer
address, array subscript, call index or control-flow fact is missing or
inconsistent.

The explicit limits are:

| Resource | Limit |
| --- | ---: |
| Contract rows | 384 |
| Findings per context | 4096 |
| Arguments per selected call | 16 |
| Alias hash buckets | 257 |
| Array rank | 32 |
| Semantic work units | 4,000,000 |

Finding storage grows geometrically only within the fixed 4096-entry ceiling.
A publication plan is completed before any finding is committed.

## Private qualification

The exact O1 candidate is
`6CBBC47E1C641B5E0D85B1AA97824B5E978CC61550830EB2287F57E47660C356`
and is 8,496,399 bytes. It was built with `-w all -exx -O 1`. The whole-product
build has 65 existing GCC warnings and zero warning lines naming the new module
or any `CLibrary` function.

`test_c_library_contracts.ps1` passed 35 cases and 41 exact diagnostic sites:

- 21 core sites agree across Windows/gas, Windows/gcc and Linux/gcc frontend
  models;
- 16 fixed-buffer sites agree across Windows/gcc and Linux/gcc;
- 4 reachable control-flow, include and macro sites agree across Windows/gcc
  and Linux/gcc;
- UTF-8, UTF-8 BOM, UTF-16 LE/BE and UTF-32 LE/BE pass for both selected
  targets;
- native semantic emission equals semantic-disabled emission in all five fact
  sets;
- suppression, ignore, semantic-disabled and non-writing fix modes pass;
- one-worker and four-worker CSV results are byte-identical;
- failed compilation and genuine model replay behave as specified;
- five transport failures plus damaged capability, argument-input and source
  hash models refuse atomically with no findings.

The module and all four owned fixtures each lint at 0 errors, 0 warnings and 0
info under the installed linter's compiler-independent self-review. All three
`.bas` fixtures also compile successfully with the installed `fbc.exe -r`.

The receipt is
`build/c_library_contract_work/c_library_contract_receipt.json`, SHA-256
`DDD4381A5F84FD0FEACA7D26673559F5347CE7501ECE26D934CA210B1438500E`.
The machine-readable audit record is
`docs/UPSTREAM-AUDIT-C-LIBRARY-CONTRACTS-175-PRIVATE-QUALIFICATION.json`.

## Remaining limits

- General symbolic inequalities and branch-dependent ranges are not yet
  inferred. Only definite converted constants are rejected.
- Dynamic allocation extents and interprocedural buffer provenance are not yet
  used for capacity diagnostics.
- The portable 126-alias table does not claim every platform extension or
  target-conditioned summary present in LLVM.
- Return constraints, memory invalidation and errno state remain analyzer
  support rather than standalone lint diagnostics.
- The `AT_FDCWD` fallback can suppress a finding on an exotic target whose
  value is not `-100`; it cannot create a false positive.
- Linux frontend facts and emission parity are qualified, but native Linux
  execution was not performed.
- Shared integration, inventory disposition and installed-image replacement
  are not part of this private qualification.

<!-- end of UPSTREAM-AUDIT-C-LIBRARY-CONTRACTS-175.md -->
