<!--
Project: fb-linter canonical integration
File: INTEGRATION-276-CANONICAL.md
Purpose: Identify the qualified source checkpoint and its pending installation.
Responsibilities: Product behavior, exact artifacts, focused proof and remaining limits.
This file intentionally does NOT claim completed upstream coverage or an installed release.
-->

# Qualified canonical checkpoint, 2026.10.276

The reviewed changes are in the canonical fblint and compiler sources. The
optimized linter and matching semantic compiler are qualified. Installed tools
remain on .273: a final ownership check found another qualification run using
the public compiler, so the installer returned before replacing any executable.

The existing lint, analyzer and combined commands keep one shared core. The
20 reviewed numeric diagnostic IDs now declare their compiler-input requirement
independently of engine ownership. Explicit selection with semantic analysis
enabled requires accepted facts; missing, old or rejected facts return exit 2
and text output includes the error. Explicit no-semantic and default optional
scans retain their existing contracts. Other provider input requirements still
need review.

The compiler captures actual numeric inputs before conversion folding or
lowering. One shared conversion stream replaces destination-specific graph
scanners while preserving parser provenance for reporting. Numeric conversion
type domains include Boolean and 128-bit integers; exact magnitude decoding
remains bounded to 64 bits. The normal CONST parser rejects lowered nodes with
no compile-time value carrier before accessing their value union. Ordinary wide
variables still execute correctly.

The semantic product uses the existing stable-v1 datatype default. Ordinary
compiler builds retain native defaults, and explicit native/stable overrides
produce identical program code. No runtime library was rebuilt. The compiler
repository documents the contract in docs/semantic-numeric-conversions.md and
indexes it from docs/README.md; changelog.txt and two normal compile-fail tests
are synchronized.

## Exact artifacts

- Optimized linter: build/backlog-20261021/stage33-canonical-integration/canonical-optimized-linter/fb_linter.exe
- SHA-256: CAB2F5D10097268D7E90EBCDB6AF85144ED55DCBEB04B3056FA42B6C098EE50E
- Semantic compiler: build/backlog-20261021/stage33-canonical-integration/canonical-producer/stable-profile/fbc-semantic.exe
- SHA-256: 2230BEACF4F1EE58379399AC633C0C2839D54122D2A47F7E5F64B8B423D3F405

The source build pins 649 declared inputs. Actual include tracing confirms 646
project files and 64 external headers, including the new catalogue and input
requirements. The current Make graph rebuilt 189 compiler objects; the dedicated
semantic profile replaces only its ABI-selector object and reuses 188.

## Focused qualification

All 13 paired phases pass. They cover 51 input-contract cases, 36 truth/range
cases, 10 retained-input controls, 48 maintained conversion contexts, 27 legacy
numeric cases, 60 explicit-conversion cases, 197 policy cases and two 144-pair
target matrices. Adjacent floating/integer suites pass 39/53 cases. Semantic
availability passes 35. Profiling, call-cache ownership and budgets, binary/text
and jobs 1/4 parity, product defaults and partitioning, suppressions, discovery
and diagnostic dispatch pass their four existing core suites.

The independent native wire-reader suite passes 468 cases against this exact
compiler and the matching stable-v1 reference. Eight parent/off/on backend
comparisons preserve code and diagnostics. Six normal compile-fail target
cases pass. Two actual Win64 programs validate ordinary constants and wide
variables. Strict source review is clean for 33 BASIC files and controls.

The SDK stores runtime libraries in lib/win64, while the current compiler driver
expects lib/freebasic/win64. Native value controls therefore execute actual
merged-compiler C linked through the unchanged SDK. Failed direct-link
transcripts remain; no SDK-directory or driver-link repair is claimed.

No hosted CI, native Linux execution, whole-compiler semantic lint sweep,
full 128-bit constant evaluator or comparative Clang speed result is claimed.
The original inventory remains 130 complete and 456 open. This checkpoint takes
no coverage credit; narrowing entries still need acceptance review against the
new type-domain support and the remaining exact-value limits.

## Continuation and rollback

[Qualification](../build/backlog-20261021/stage33-canonical-integration/qualification.json)
records the source and artifact identities. The later
[installation deferral](../build/backlog-20261021/stage33-canonical-integration/installation-deferred.json)
is authoritative for current installation readiness; it supersedes the earlier
clear ownership snapshot without changing its historical receipt.

[Continuation](../build/backlog-20261021/stage33-canonical-integration/CONTINUATION.json)
records the next actions. The paired installer rechecks current source/public
pins and ownership, reuses one verified rollback image for all three identical
old linter commands, and keeps one compiler rollback image. Both rollback
versions were executed and their hashes match the untouched public products.
It verifies configured compiler discovery and actual diagnostics after a switch.
Do not repeat the completed suites on this unchanged pair merely to resume.

<!-- end of INTEGRATION-276-CANONICAL.md -->
