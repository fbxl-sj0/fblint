<!--
Project: fb-linter upstream coverage
File: INTEGRATION-264-OBJECT-COPY.md
Purpose: Record native copy policies, compiler inputs and remaining analyzer gaps.
Responsibilities: Product ownership, exact qualification and bounded acceptance.
This file intentionally does NOT claim complete C++ equivalence or Clang speed parity.
-->

# Native object copy policies, 2026.10.264

The optimized .264 core and its dedicated semantic producer are installed.
All three public products pass automatic compiler/engine discovery controls.
Two native implementation policies close and two analyzer entries receive partial
coverage. The accepted ledger is 113 complete and 473 open; the full goal remains
active.

| Upstream entry | Native rule | Reviewed disposition |
| --- | --- | --- |
| bugprone-unhandled-self-assignment | FBL-ASSIGN-008 | Native Operator Let implementation policy |
| cert-oop54-cpp | FBL-ASSIGN-008, all-field option | Native implementation policy |
| clang-analyzer-cplusplus.SelfAssignment | FBL-ASSIGN-009 | Partial: bounded pointer-field lifetime paths |
| clang-analyzer-cplusplus.ArrayDelete | FBL-PTR-046 | Partial: direct local New[] provenance |

ASSIGN-008 belongs to the lint product. It checks source-defined copy operators,
direct declared fields, whole-body identity guards, early identity exits and
complete copy-first/per-field Swap. The default pointer/fixed-array filter can
be disabled with
`--no-unhandled-self-assignment-warn-only-if-suspicious-field`, or the equivalent
false configuration value. The CERT alias uses that all-field policy. This
does not replace the earlier direct self-assignment check, ASSIGN-005.

ASSIGN-009 belongs to the analyzer. It assumes the copy source aliases This and
follows finite correlated paths for pointer-field reads and repeated releases
after release. Guards, copy-before-release, replacement-before-use and unrelated
fields are independently quiet. The domain retains at most 63 predicates,
32 alternatives per block and 16,384 blocks per procedure. Opaque user transfers
remain conservative. Exact primitive scalar NEW guards use compiler temporary,
branch, constant, allocation-kind and datatype receipts. Arbitrary aggregate or
custom lifetime behavior, a general non-aliased domain and interprocedural
ownership are outside this subset.

PTR-046 also belongs to the analyzer. It compares allocated and static array
element sizes and destructor dispatch on stable local acquisitions. Escaped,
reassigned, zero/one-element, exact-type and qualified equal-size virtual paths
are quiet controls. Returned allocations and general pointer/reference aliases
remain open. FreeBASIC destruction rules are used for the native counterpart.
All three rules require explicit selection and offer no automatic rewrite.

The [upstream copy policy](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/unhandled-self-assignment.html)
and [analyzer predicates](https://clang.llvm.org/docs/analyzer/checkers.html)
are the comparison boundaries. Prepared private packets and their original
finding locations are preserved; the private PTR-046 self-assignment alias is
remapped only in the frozen controller adapter. PTR-046 now names array deletion.

## Compiler and shared inputs

Nested NEW lowering formerly committed seven declaration-only initializer
observations for compiler temporaries in the original copy fixture. The compiler
now retains operand capture but excludes temporary destinations when committing
that declaration observation. Source DIM/VAR initializers remain. Ten focused
compiler contracts pass on GCC, Clang and LLVM output. The original generated C
and the focused enabled/disabled backend outputs are byte-identical. No runtime
library is changed.

Declared field membership uses counted source metadata rather than generated
dynamic-array descriptors. The common source-fingerprint verifier now has a
neutral name and serves both the previous FFI providers and these consumers.
Unavailable capabilities, damaged source bindings and stale source hashes must
fail atomically before publication.

## Complexity and qualification

The copy policy previously sorted direct statements by physical line number
with an unbudgeted quadratic loop. Physical locations restart in included files,
so that sort also reversed a copy and a later included swap. The consumer now
keeps parser observation order. The old warning is captured in
`include-order-preparation.json`; the authored quiet regression passes. This
removes that sort, not every whole-model scan, and is not a cross-tool speed claim.

The maintained suite has eight modes, seven BAS fixtures and one BI fragment.
It retains all 30 expected finding instances at 24 distinct positive sites plus
the quiet include control. Twenty-five actual CLI model controls pass on the
optimized candidate. Six cache/configuration controls and three source
preservation controls pass. Strict source review covers 22 current BASIC inputs
with zero findings. All five paired promotion/restoration helper controls pass.
Eight affected suites pass: product CLI, copy operations, heap lifetime,
analysis architecture, native adoption, procedure/storage policies, FFI policies
and object copy policies. The broader assignment suite rejects an effectful-accessor
storage forest on all four old/new reader and producer combinations. That existing
failure is retained; no assignment-suite pass is claimed. Twenty-seven installed
controls verify versions, all eight modes and public product ownership without
compiler or engine overrides. The inventory reducer preserves every accepted
disposition in fresh, stale and current scenarios. Evidence is under
`build/backlog-20261021/stage19-object-copy`.

## Installed identities

Core SHA-256: `F6AB45FCBA412197724EE7EC26DB4AA45D44816885DA7EDAC267332E6703E0F5`.

Semantic producer SHA-256: `052B98FA1DC2E258E24C18781A43DAD96A373E3F307689A52F71A29105F06F4B`.

The compiler discovery pointer is unchanged. One .263 core and its previous
producer are retained for paired rollback. Superseded owned candidate cores
were retired with exact identity and process checks. The two aborted builds
left no owned C/assembly temporaries. The core has 619 pinned source inputs,
796 diagnostic IDs (705 lint /91 analyzer), 348 providers (294 lint /50
analyzer /four shared), and 233 registered suites. These counts are not a
whole-suite qualification or a Clang performance comparison.

<!-- end of INTEGRATION-264-OBJECT-COPY.md -->
