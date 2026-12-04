<!-- Project: fb-linter common compiler integration
File: UPSTREAM-MACRO-CALL-PROVENANCE-HANDOFF.md
Purpose: Preserve qualified source macro-call facts for the existing CF-013 work.
Responsibilities: Producer/reader contracts, exact evidence and remaining consumer work.
This file intentionally does NOT claim complete recursion coverage or inventory credit.
-->

# Macro call provenance prerequisite, 2026-10-15

Private compiler `bin/fbc-audit-callrefs.exe`, SHA-256
`6411AEA0DC2A152EF0765365FCDDBD62553DADFDCC311CED34483F5161163AB5`,
repairs the missing exact macro call identity reproduced in
`SOURCE-CALL-MACRO-CURRENT-PROBE01.json`. The installed B73 compiler is unchanged.
`SOURCE-CALL-MACRO-REPAIRED01.json` verifies the original fixture now has one
exact selected-call link and a matching module closure.

Capability 118, `source-call-macro-references`, is available only for full
models with macro provenance. A CALL node's immutable
`source-call-macro-reference` property identifies its original symbol MR
`reference-N` observation. Direct targets and virtual static targets must
agree with that observation and the invocation module. Physical B identities
and H source-binding links keep their existing behavior. No source spelling,
logical coordinate or neighboring declaration establishes an association.

The existing AST binding field carries a negative MR identity internally on
CALL nodes only; positive values remain physical B ordinals. Layout and code
generation are unchanged. A namespace-owned
`source-call-macro-count:<module-id>` closure counts surviving associations,
including cloned nodes and zero-count modules. Reduced/compact models omit
this family and declare it unavailable. The producer rejects capacity overflow;
both readers reject malformed identities, inconsistent targets and counts.

`MACRO-CALL-COMPILER01.json` records the private compiler build with zero source
drift. Focused producer tests pass for GCC, Clang and LLVM with unchanged backend
output and exact text/binary facts. Two-module closures, selected overloads,
virtual calls, macro-defined recursion, legacy physical bindings and existing
source-memory application tests pass. An indirect callback macro stays accepted
without acquiring a direct-call link. The recursive subjects were not executed.

`MACRO-CALL-NATIVE01.json` records 14 passing controls on combined .242 candidate
BD09C9B7: text/binary, legacy B73, compact and empty acceptance, plus nine atomic
refusals. The native validator is `src/fb_linter_semantic_macro_calls.bi`;
the independent validator is `tests/semantic-sidecar/semantic_macro_calls.py`
in the compiler tree. No whole-source/capacity qualification is claimed.

Continue the existing CF-013 handoff with its preserved physical definition
header patch, `build/hard-recursion-work/owner-definition-locations.patch`.
Keep the original hard-worker modules unchanged. Add the validated exact MR
path alongside physical H/B calls in owner staging, then requalify the stronger
collector against the current producer, including the macro-defined self cycle.
Prior native source-memory receipts do not qualify a changed collector.
Constructor, destructor, iterator, copy and generated-call gaps remain separate
requirements before whole `misc-no-recursion` closure. No recursion inventory
credit or compiler installation is claimed by this prerequisite.

Owner continuation: `build/recursion-owner-work` now contains the stronger
physical-header collector and exact MR edges without altering the original
three hard-worker modules. Its O0/-mt build is clean with zero source drift;
static lint is clean. `RECURSION-OWNER-MACRO-NATIVE01.json` records a failed
acceptance gate that safely refuses missing operator definition provenance. The independent
`RECURSION-OPERATOR-HEADER-GAP01.json` identifies four ABI definition inputs
without either LOC or MR. `parser-proc.bas` initializes their source location
only for SUB/FUNCTION/PROPERTY. Capture a separate original special-member
header token for ABI observations; keep identifier binding behavior intact.
Requalify this chosen collector after that compiler repair. No consumer or
whole-recursion qualification is claimed yet.

<!-- end of UPSTREAM-MACRO-CALL-PROVENANCE-HANDOFF.md -->
