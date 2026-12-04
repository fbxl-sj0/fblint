<!--
    Project: fb-linter upstream rule audit
    File: UPSTREAM-AUDIT-ENVIRONMENT-POINTER-194.md
    Purpose: Record the diagnostic boundary and private qualification of the
             FreeBASIC adaptation of clang-analyzer-security.cert.env.InvalidPtr.
    Responsibilities: Source pins, invalidation families, C identity rules,
                      pointer flow, semantic requirements, limits and evidence.
    This file intentionally does NOT claim shared integration, installation,
    native Linux execution or complete Clang Static Analyzer parity.
-->

# Environment pointer invalidation, checkpoint .194

## Status

`FBL-PTR-041` is privately qualified on a warning-enabled O1 candidate. The
shared include, selector, dispatcher, catalog, explanation, version and
inventory closure remain outside this isolated checkpoint while other workers
own overlapping shared files. The private candidate was not installed.

The adaptation is deliberately classified as partial. It implements the
useful FreeBASIC FFI portion of the upstream checker with compiler-confirmed C
identities and control flow. It does not claim Clang Static Analyzer's complete
symbolic region model.

## Pinned upstream reference

The implementation was checked against llvm-project commit
`35a10827d093d5890948c9ac362ac546464a67bc`.

| Upstream file | Local pinned copy | SHA-256 |
| --- | --- | --- |
| `clang/lib/StaticAnalyzer/Checkers/cert/InvalidPtrChecker.cpp` | `build/environment_pointer_work/upstream_InvalidPtrChecker.cpp` | `7128FAFC97DCA61C4CFFF623EADEF77C0A625523E67BC62FE745914B29D77624` |
| `clang/test/Analysis/cert/env31-c.c` | `build/environment_pointer_work/upstream_env31-c.c` | `05EA1B98FFFE88B181720E0BCCB38A3D0B99E79C1D1583DF1EE823D7F5766E60` |
| `clang/test/Analysis/cert/env34-c.c` | `build/environment_pointer_work/upstream_env34-c.c` | `9011A279D0B7492E13AB01C0927D818058CBFB00BD973C5F0F7F452CC41D9FDA` |
| `clang/test/Analysis/cert/env34-c-cert-examples.c` | `build/environment_pointer_work/upstream_env34-c-cert-examples.c` | `EA863D9BD5559D81215BE586D051CB876748089C0D8EDBDCBDDFE20C56E4F19A` |

## Invalidation state machine

Each tracked pointer has three possible states on a retained control-flow path:

| State | Meaning |
| --- | --- |
| Absent | The local does not currently identify a modeled library buffer. |
| Valid | The local identifies the current result for one modeled family. |
| Invalid | A later call may have invalidated that backing storage. |

The modeled source and invalidation families are:

| Source | Invalidation rule |
| --- | --- |
| `getenv` | `setenv`, `unsetenv`, `putenv`, `_putenv_s` and `_wputenv_s` invalidate an earlier environment pointer. |
| `strerror` | A later exact `strerror` call invalidates the earlier result. |
| `setlocale` | A later exact `setlocale` call invalidates the earlier result. |
| `localeconv` | A later exact `localeconv` call invalidates the earlier result. |
| `asctime` | A later exact `asctime` call invalidates the earlier result. |

The upstream default does not treat a later `getenv` call as an invalidator.
The optional upstream `InvalidatingGetEnv` policy is therefore not silently
enabled. Family isolation is retained: for example, `strerror` does not make an
older `asctime` result invalid.

The diagnostic is published when an invalid result can reach a pointer
dereference, pointer index, or an argument to a bodyless external call. The
message is:

> compiler control flow permits this C library-owned pointer to be used after
> a later C library call may have invalidated its backing storage; copy the
> data or reacquire the pointer after that call.

## FreeBASIC C identity boundary

Only a compiler-selected direct call to a bodyless external C procedure can be
a source or invalidator. The external linker alias is exact and case-sensitive.
Fixed arity, return shape, parameter ABI types and hidden receiver state must
all agree with the modeled contract. A local FreeBASIC implementation, a
wrong-case alias, or a declaration with a merely similar spelling is quiet.

This boundary prevents ordinary FreeBASIC `Environ`, user wrappers and local
procedures from being confused with the C interfaces. It also avoids guessing
from tokens when overload selection or ABI conversion has already chosen a
different procedure.

## Pointer flow and uses

Procedure-local aliases are propagated through assignments, casts, pointer
arithmetic and compiler-lowered conditional `IIf` expressions. Reacquisition
restores validity. Assignment of an unrelated pointer or local buffer removes
the modeled identity. Branches and loops merge the three state alternatives,
so a use is reported if a reachable path carries an invalid result.

Call evaluation follows compiler expression and statement phases rather than
source-text order. A true `ByRef As ZString Ptr` argument is treated as a
possible pointer replacement after its incoming value has been checked. A
ByRef character argument is a use of the pointed-to storage instead. Address
exposure and unresolved alias behavior remain conservative.

## Source origins and atomic publication

Every physical variable read must have a source binding that resolves to the
same compiler symbol. Macro-generated reads instead require a verified macro
invocation and the corresponding compiler expression identity. Dereference,
index and call-argument reports use the exact compiler input expression, which
preserves the physical invocation point through casts and macros.

Findings are staged until all relevant source calls, input expressions,
bindings, control-flow edges and source hashes have been checked. Missing,
ambiguous or contradictory evidence rejects the whole semantic context instead
of publishing a partial result.

## Resource limits

| Resource | Limit |
| --- | ---: |
| Modeled source calls | 4,096 |
| Sparse state cells | 262,144 |
| Work units | 64 times the semantic identity ceiling |

The focused controller builds separate low-limit candidates and proves that
each boundary fails atomically with exit 2 and zero findings.

## Private qualification

The exact O1 candidate is
`BC357F741080C69541550D16E6C67F5A657A0A1E252706050B88A9A9FBFDA3B8`
and is 8,814,515 bytes. It was built with `-w all -exx -O 1`. The build
completed with 70 existing GCC warning lines and no warning line naming the
environment-pointer module or one of its functions.

`test_environment_pointer_semantics.ps1` passed 31 cases and 19 exact sites:

- Windows and Linux frontend direct runs and genuine bundle replays agree;
- all six supported physical encodings pass for each frontend target;
- physical includes, macro invocation sites, suppression, ignore,
  semantic-disabled and non-writing fix behavior pass;
- one-worker and four-worker CSV output is byte-identical;
- source, state and work ceilings refuse atomically;
- damaged capability, source-link, control-flow and alias evidence refuses
  atomically with no finding publication.

The Windows direct, Windows replay, Linux direct, Linux replay and both ordered
worker runs share CSV SHA-256
`7C6348674D5BDC09BE985418906E93398BF2B6F20194FB943EB98B3B56E589A1`.
The controller receipt is
`build/environment_pointer_work/private-qualification-o1.json`, SHA-256
`1D2077103ED261CBFBF34BFB37EDB471866423704D1B32725D4EA9194FFDFA1B`.
It pins twelve inputs and records two independently summarized native fact
sets.

The Windows model has 31,598 rows, 448 source links, 154 control edges and four
macro rows. The Linux frontend model has 31,642 rows with the same link, edge
and macro counts. A separate Python reader accepted the fresh final Windows
model with 2,799 symbols, 1,028 nodes, 391 expressions, 109 capabilities and
two macro invocations.

The installed linter reviewed the module and fixture with semantic analysis
disabled: 2 files, 0 errors, 69 warnings and 0 information findings. All 69 are
the expected `FBL310` missing-includer-context warnings from checking the
standalone include module. A dedicated `FBL111` selection reports zero
complexity findings.

Adjacent regressions also pass with the same O1 private candidate:

- string-borrow semantics: 34 cases and 25 exact sites;
- heap-lifetime semantics: 35 cases;
- null-pointer-flow semantics: 26 cases and 15 exact sites;
- general pointer semantics: 97 cases.

The C library contracts controller is not counted as adjacent evidence because
its `FBL-API-027` module belongs to a different private product. Its absence
from this isolated candidate is a product-composition boundary, not an
environment-pointer regression result.

The machine-readable audit record is
`docs/UPSTREAM-AUDIT-ENVIRONMENT-POINTER-194-PRIVATE-QUALIFICATION.json`.

## Remaining limits

- The upstream handling of the C `main` environment-vector argument is not
  included because FreeBASIC does not expose that C entry signature here.
- `putenv` stack-storage escape is intentionally left to the separate
  `PutenvStackArray` target.
- The analysis is intraprocedural. It does not infer arbitrary interprocedural
  pointer aliases or ownership through unknown memory.
- The optional strict policy in which a later `getenv` invalidates an earlier
  result remains disabled, matching the upstream default.
- Linux frontend facts are qualified, but native Linux execution was not
  performed.
- No automatic repair is offered for an invalid library-owned pointer.
- Shared integration, inventory disposition closure and installed-image
  replacement are not part of this private qualification.
- This checkpoint required no FreeBASIC compiler source or binary change.

<!-- end of UPSTREAM-AUDIT-ENVIRONMENT-POINTER-194.md -->
