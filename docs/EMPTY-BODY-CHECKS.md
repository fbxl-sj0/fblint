<!--
    Project: fb-linter
    File: EMPTY-BODY-CHECKS.md
    Purpose: Define the compiler-owned empty control-body policy.
    Responsibilities: Body weights, ownership, reporting and transport limits.
    This file intentionally does NOT prescribe deleting control expressions.
-->

# Empty control bodies

Ruleset 2026.10.046 upgrades five existing diagnostics using the accepted
schema-27 compiler model. It does not add diagnostic IDs or change FBC.

| Rule | Body inspected |
| --- | --- |
| `FBL-CF-008` | IF/ELSEIF arm |
| `FBL-CF-009` | ELSE arm |
| `FBL-CASE-010` | Normal or As Const CASE clause |
| `FBL-LOOP-012` | DO or WHILE body |
| `FBL-LOOP-013` | FOR body, including pointer and overloaded iterators |

## What supplies body content

Accepted calls, assignments, transfers, nested executable control headers,
storage declarations and assembly lines supply content. `Dim`, `Var`, `Static`
and `Redim` remain content even when an initializer is trivial or `Any`:
FreeBASIC declarations can initialize storage, evaluate bounds or invoke
constructors. Comments, labels, compile-only declarations, closers and branch
separators do not supply content. A bare empty ASM container supplies none.
An empty nested executable construct is still a statement in its parent body.

The condition or iterator header is not part of its own body. Compiler-generated
cleanup and helper loops cannot fill an otherwise empty source body. Selected
preprocessing, includes, expansions, continuations and colon-separated forms
use actual ST/STE and BLK/BEND ownership, not a physical-source approximation.
QB's inline `THEN :` grammar is different from modern/fblite grammar. Numeric
THEN/ELSE and IF GOTO transfers remain body content.

## Reporting and safety

Structured clauses report at their actual header. Inline ELSE has no independent
statement dispatch and reports at the enclosing IF header. Expanded headers use
their real physical macro invocation when available. A proven body without
physical provenance is reported at line zero, explicitly unlocated.

These are review warnings, not proof that a construct is useless or never
terminates. Condition calls, iterator operators, final counters, synchronization
and hardware polling can be intentional. No automatic deletion or pause/yield
insertion is offered. Ordinary rule selection, ignore and suppression policies
still apply.

The collector is single-threaded and root-owned. It rebuilds derived scratch
without changing wire records or aliases. Statement/block/node/relation and
scope budgets are checked; missing required inline ownership fails analysis
before any empty-body finding is emitted. Current compiler-owned coverage
requires the authoritative schema-27 producer. Older supported transports and
`--no-semantic` retain the previous limited source checks, not equivalent
coverage. `test_empty_body_rules.ps1` and its native production-reader harness
exercise this policy directly.

The native iterator fixture also exposed an unrelated installed-FBC cleanup
defect: an inline IF/ELSE with destructor-bearing arrays executed both arrays'
cleanup. That form remains in an uncalled routine for semantic coverage. The
runtime assertions use separate inline-THEN and structured bodies and verify
the actual iterator/condition effects and three selected cleanup calls. FBC
was not changed to make those checks pass.

<!-- end of EMPTY-BODY-CHECKS.md -->
