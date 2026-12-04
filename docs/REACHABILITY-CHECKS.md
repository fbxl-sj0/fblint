<!--
    Project: fb-linter
    File: REACHABILITY-CHECKS.md
    Purpose: Document compiler-owned runtime reachability checks.
    Responsibilities: Evidence, diagnostics, conservative boundaries and tests.
    This file intentionally does NOT promise whole-program termination proofs.
-->

# Reachability checks

Ruleset 2026.10.048 uses the accepted schema-27 compiler graph for `FBL610`,
`FBL-CF-001` and `FBL-LOOP-007`. The first two IDs retain their existing public
names for the same dead-operation check. `FBL-LOOP-007` requires explicit rule
or family selection. None of these checks automatically changes source.

## Dead operations

Every observed procedure starts at its own compiler entry, including unused
private routines. Not calling a routine does not make its body unreachable.
Resolved jumps, labels, IF/CASE dispatch, loop transfers and program END are
followed through the observed CB/CN/CE/CL graph. GAS constant-case tables use
their actual bounds and destinations rather than the container's fallthrough.

A statement is reported only when all of its source-owned runtime roots are
unreachable. Labels, structural scope/debug nodes and compile-only or hoisted
declarations do not independently establish dead execution. ELSE and CASE
headers are not blamed for a preceding arm's generated skip branch.

## Nonrepeating loops

The check starts after the compiler's iteration-body scope entry and asks
whether any path reaches that entry again before leaving the current loop.
FOR's counter scope is distinct from its iteration scope. Pointer and
overloaded counters, nested loops, multi-counter NEXT, multi-level EXIT and
CONTINUE, and resolved GOTO destinations retain their compiler identities.

An inner loop can be nonrepeating even when an outer loop enters it again.
The warning describes iterations of that loop construct, not how many times
its source line executes during the entire program. An unreachable body is
not reported as a nonrepeating loop. Conditions retain all observed paths;
there is no guessed constant condition or iteration-count calculation.

## Local no-return calls

An observed local procedure is summarized as no-return only when its graph
cannot reach a procedure-exit receipt and has no unresolved flow. Summaries
are propagated to a fixed point, starting with actual END or closed-loop
evidence. Recursion by itself does not establish a no-return contract.

Only direct calls to those proven bodies terminate their enclosing operation.
The compiler's EV evaluation edges, not AST child order, establish whether a
nested call always executes. Arguments, conditions, call targets and cleanup
participate. Conditional IIF arms do not become unconditional termination.
Virtual dispatch, unknown callbacks, imported routines and declarations
without an observed body are not guessed from their names.

## Unknown and incomplete evidence

Reachable opaque assembly or unresolved transfers prevent proofs for that
procedure. Source-owned ON, RESUME and GOSUB are also runtime-managed control,
not ordinary graph edges. GAS can lower GOSUB as CALL/RET while GCC lowers it
through setjmp/longjmp and runtime helpers. Both forms remain unknown for
these checks, including loop re-entry and local no-return summaries.

Required keyword, scope-owner, target and edge receipts are checked before
findings are published. Missing evidence or exhausted work/size budgets
produces an analysis error, not a partially clean result. Each root owns its
derived arrays; queries do not alter the compiler's canonical alias index.

Selected preprocessing, continuations, macros and includes use accepted
compiler statements. Physical statement or macro-invocation coordinates are
reported where available. Missing expansion coordinates remain explicitly
unlocated instead of inventing a source line.

Older transports and `--no-semantic` retain the limited logical-statement
fallback for FBL610/FBL-CF-001. Its column-one sites are not compiler-grade
coordinates. The former source-only first-statement guess for FBL-LOOP-007
has been removed. `--show-semantic` can expose compiler-fact status without
requiring it; `--require-semantic` enforces availability.

## Verification

`test_reachability_rules.ps1` runs source, receipt, evaluation and loop sections
against one pinned binary and compiler pair. It checks six source encodings,
Windows/Linux-selected preprocessing, exact sites, individual rule selection,
ignore, suppression, independent roots, includes, win32/win64/Linux model
replay, missing receipts and reader budgets. The production-reader harness
repeats the same graph and no-return queries. Native runtime-checked fixtures
cover pointer/UDT loop counters and multi-level transfers.

Linux coverage here is compiler-front-end coverage and graph replay on
Windows, not execution of a native Linux linter. Focused tests do not stand
in for a complete run of `test_all.ps1`.

<!-- end of REACHABILITY-CHECKS.md -->
