<!--
    Project: fb-linter upstream rule audit
    File: UPSTREAM-AUDIT-PUTENV-STACK-202.md
    Purpose: Record the diagnostic boundary and private qualification of the
             FreeBASIC adaptation of clang-analyzer-security.PutenvStackArray.
    Responsibilities: Source pins, C identity, storage lifetime, pointer flow,
                      helper summaries, semantic requirements, limits and tests.
    This file intentionally does NOT claim native Linux execution, automatic
    rewriting or complete Clang Static Analyzer parity.
-->

# Putenv automatic-storage escape, checkpoint .202

## Status

`FBL-PTR-043` was privately qualified on an isolated O1 candidate, then
integrated, qualified, promoted and mapped in ruleset `2026.10.223`. Installed
ruleset `.226` retains the same module, fixture and controller hashes and
explains the rule successfully. The coherent `.223` product preserved all 18
exact sites, the bounded refusal controls and the 247-finding ordered default
baseline in 23.860337 seconds with zero input drift.

The private checkpoint evidence below remains the rule-specific proof. Product
qualification and installation are recorded in
`INTEGRATION-RELEASE-223-QUALIFICATION.json` and
`INTEGRATION-RELEASE-223-INSTALL.json`; the mapped inventory row is recorded in
`INTEGRATION-RELEASE-223-INVENTORY.json`.

The private product reports ruleset `2026.10.222` because it was generated
before the integration owner assigned `.222` to
`suspicious_operation_groupings`. That private label is not a release claim.
The coherent shared ruleset for this rule became `.223`.

## Pinned upstream reference

The implementation was checked against llvm-project commit
`35a10827d093d5890948c9ac362ac546464a67bc`.

| Upstream file | Local pinned copy | SHA-256 |
| --- | --- | --- |
| `clang/lib/StaticAnalyzer/Checkers/PutenvStackArrayChecker.cpp` | `build/putenv_stack_work/upstream_PutenvStackArrayChecker.cpp` | `074038929A8C922DB85708B5E1CEE01850845EB968C218C943256F4EF77929D7` |
| `clang/test/Analysis/putenv-stack-array.c` | `build/putenv_stack_work/upstream_putenv-stack-array.c` | `0A26E29328C2B34D5544CB901089FD5F6CE1E09B19D7228207D387923E9A3260` |

The upstream checker recognizes an exact `putenv` call and reports a pointer
whose region is stack storage because the C library retains that pointer after
the call returns. This adaptation preserves the retained-pointer boundary, but
uses FreeBASIC compiler facts rather than trying to reproduce Clang regions
from source text.

## Exact C interface boundary

A sink must be a compiler-selected, bodyless external C function with the
case-sensitive linker alias `putenv`. It must have exactly one character-
pointer formal, no hidden receiver, C calling convention and a 32-bit integer
result. Both the ordinary `ByVal As ZString Ptr` declaration and FreeBASIC's
source-level `ByRef As ZString` C declaration are covered when the selected
ABI contract is exact.

Wrong case, wrong arity, an `Any Ptr` formal, a pointer result, a local body or
an ordinary FreeBASIC procedure is quiet. This prevents names and declarations
that merely resemble the C interface from becoming sinks.

## Storage classification

The rule reports only when all retained alternatives proven at the call are
automatic or compiler-created temporary storage. It understands:

- fixed-length local `ZString` values and byte arrays;
- fields and subarrays inside automatic user-defined types;
- addresses preserved through casts and pointer arithmetic;
- `StrPtr` of a local dynamic `String`;
- temporary dynamic strings materialized for a `ByRef As ZString` argument;
- direct pointer aliases and branch or `IIf` joins.

Static locals, shared variables, external variables, heap allocations, string
literals, null pointers and unresolved origins are quiet. A join containing a
nonautomatic or unknown alternative is also quiet because the diagnostic says
that short lifetime is proved, not merely possible.

FreeBASIC lowers top-level executable code through a generated procedure and
marks module variables with the compiler owner `{MODLEVEL}`. Those source
variables have process lifetime and are classified as nonautomatic even though
their lowered statements have a procedure owner. Conversely, compiler-created
local string temporaries are automatic even when the selected argument reaches
them through a lowered sequence node.

## Pointer flow and helper summaries

Procedure-local pointer assignments are evaluated in compiler control-flow and
expression order. Pointer-preserving casts, offsets, conditional expressions
and ordinary internal observation retain the classification. An opaque bodyless
call with a `ByRef` or `ByDesc` formal invalidates the affected pointer alias,
even when the lowered argument node itself is recorded as by-value. This avoids
publishing a warning after an unknown external routine could have replaced the
pointer.

Internal helper procedures receive formal-position summaries. A formal is
marked only when it reaches an exact sink. Summary edges are then closed to a
fixed point, allowing direct and transitive helpers while keeping unrelated
formal positions quiet. Unknown indirect dispatch and arbitrary memory aliases
are not guessed.

## Source origins and atomic publication

Physical diagnostics require the compiler's original selected argument,
expression origin, source binding and symbol identity. Macro-generated calls
require a verified macro invocation and are attributed to the invocation site.
The diagnostic is:

> putenv retains this pointer after the call, but compiler control flow proves
> that it refers to automatic or temporary storage whose lifetime is too short;
> use storage that remains valid for every later environment access.

Findings are staged. Missing capabilities, selected arguments, source
expressions, storage evidence or control-flow edges reject the semantic context
with exit 2 when semantic proof is required. No partial warning set is
published.

## Resource limits

| Resource | Limit |
| --- | ---: |
| Exact `putenv` calls | 4,096 |
| Summary edges | 16,384 |
| Sparse state cells | 262,144 |
| Staged findings | 4,096 |
| Work units | 96 times the semantic identity ceiling |

Separate low-limit products prove that every boundary refuses atomically with
exit 2 and zero findings. Summary-edge deduplication and owner-chain walks also
spend from the common work budget, so hostile or damaged models cannot bypass
the bound through repeated relationships.

## Private qualification

The exact O1 candidate is
`485C4A91D05B15C8863B3EE7CB5F3027AB7B0DE4EE6AC14C61D393BE11026423`
and is 9,556,284 bytes. It was built from module SHA-256
`D1BB5772441FE6F04328A2C1AE33DD5E196FD7AEC66D591A63BF70FD6D4B93EF`.
It is an isolated candidate and was not installed.

`test_putenv_stack_semantics.ps1` passes 33 cases and 18 exact fixture sites:

- Windows and Linux frontend direct runs and frozen bundle replays agree;
- all six supported physical encodings pass for each frontend target;
- physical includes and macro invocation attribution pass;
- suppression, ignore, semantic-disabled and non-writing fix behavior pass;
- one-worker and four-worker finding output is byte-identical;
- state, call, edge, finding and work ceilings refuse atomically;
- damaged capability, source expression, selected argument and control-flow
  evidence refuses atomically with no finding publication.

The Windows model has 26,470 rows, two exact contracts, two compiler string
temporaries, 243 source links, 123 control edges, two macro rows and four helper
bodies. The Linux frontend model has 26,514 rows with the same semantic counts.
The controller receipt is
`build/putenv_stack_work/full-controller-receipt.json`, SHA-256
`A80EA0C1A49F5835893FCD9550ABF2291F9DE54A0B396B1792D7400A4E372F03`.

The final candidate also replays the earlier pinned probe bundle at exactly the
nine expected lines: 40, 41, 42, 43, 44, 47, 53, 56 and 69. The replay CSV
SHA-256 is
`E18A1BCB73C7E8FCA5DDD01AB768BF59573EB3318758BDFEF11D8EB2351D9794`.

Installed ruleset `.221` reviewed the current module and fixture with semantic
analysis disabled: two files, zero errors, zero warnings and zero information
findings. The input hashes were unchanged by that review.

The machine-readable record is
`docs/UPSTREAM-AUDIT-PUTENV-STACK-202-PRIVATE-QUALIFICATION.json`.

## Remaining limits

- The upstream C `main` exception is not copied. FreeBASIC module storage is
  classified by compiler ownership instead of a source procedure name.
- The analysis summarizes formal-to-sink flow, not arbitrary pointer escape
  through unknown memory or callbacks.
- Environment mutation and concurrent access after `putenv` are outside this
  lifetime rule. `FBL-PTR-041` owns modeled C library buffer invalidation.
- Linux frontend facts are qualified, but native Linux execution was not run.
- No source rewrite is offered because correct replacement storage and cleanup
  depend on program ownership policy.
- Shared integration, inventory closure, combined qualification and installed
  image replacement are not part of checkpoint `.202`.
- This checkpoint required no FreeBASIC compiler source or binary change.

<!-- end of UPSTREAM-AUDIT-PUTENV-STACK-202.md -->
