<!--
    Project: fb-linter upstream audit
    File: TERMINATING-CONTINUE-POLICY.md
    Purpose: Document compiler-resolved terminating CONTINUE advice.
    Responsibilities: Upstream scope, native evidence, tests and qualification limits.
    This file intentionally does NOT claim an installed or whole-tree release.
-->
# Terminating continue policy

`FBL-LOOP-020` completes the useful FreeBASIC behavior of LLVM's
`bugprone-terminating-continue`. It is explicitly selected, including selection
of its loop family. It is not enabled by a default profile and has no fix.

The upstream [check](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/terminating-continue.html)
and [implementation](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/bugprone/TerminatingContinueCheck.cpp)
review a continue in a post-tested loop with a false literal condition. The
native BASIC counterpart includes `Loop While 0` and `Loop Until -1`.
This implementation also accepts the compiler's folded constants, conversions,
floating signed zero and nonzero floating conditions. It never evaluates a
condition with a second BASIC interpreter.

## Native proof and boundaries

Accepted keyword identities and `ST` identify the actual CONTINUE grammar.
QB uses `__Continue`; its native keyword spelling is handled independently of
the source dialect's type widths. There is no SOP continue record in this
producer, so no invented statement-control receipt is required.

The proof follows these existing records:

| Evidence | Responsibility |
| --- | --- |
| `ST`, native keyword `T`/`K` | Accepted CONTINUE statement, not source text |
| `OWN`, `CN`, `CB`, native `N` branch | Unconditional transfer and its statement owner |
| `CE`, `CL` | Resolved destination label in the same native phase |
| Destination node `OWN`, `BLK`, `BEND` | The DO block's actual closer |
| `loop-condition-kind`, `loop-condition-expression` | Post-test grammar and original selected predicate |
| Typed `E`, constant `C` | Folded false WHILE or true UNTIL, without host arithmetic |
| `FILE`, `SRC`, mapped `LOC`/macro invocation | Fresh physical bytes and actual reporting anchor |

`Continue Do, Do` can target an outer DO rather than the nearest enclosing
loop. `Continue Do` can cross a FOR, WHILE or SELECT block. Resolved labels
handle both cases without guessing from indentation or nesting proximity.
Continuing an inner dynamic loop does not inherit an outer terminating
condition. Pre-tested, unconditional, continuing constant and dynamic loops
remain quiet. EXIT, GOTO and generated jumps are not CONTINUE findings.

Complete loop coverage and native branch receipts are required before reporting.
Every accepted CONTINUE must have one observed unconditional transfer. Missing
or contradictory receipts refuse the root instead of producing a partial
finding set. Fresh source validation also runs for zero-finding models.
Expanded statements anchor the actual macro invocation; source-local suppression
and duplicate-site consumption use the normal reporting machinery.

No reachability claim is made. A syntactically accepted unreachable continue
can still express the wrong intent, just as in the upstream check. No claim
that replacing it with EXIT preserves predicate effects, cleanup order or
future changes is made. The existing post-tested-loop style check remains
separate and unchanged.

Input rows are limited to one million. The existing native index has its own
node, edge and eight-million-operation limits; remaining work uses the shared
formal-span budget. Per-root arrays own scratch, do not modify wire records and
are released on return. Reporting is preflighted and atomic. The accepted
model and its consumers remain synchronous.

## Qualification

`test_terminating_continue.ps1` passes 42 cases and independently accepts 16
native frontends. It covers Windows and Linux x86-64 inputs, four dialects,
six encodings, logical Line remapping, continuations, opening and closing
macros, nested and multi-level loops, automatic destructor cleanup, includes,
configuration, ignores, suppression consumption, duplicate roots and advice-only
fix controls. Damaged capabilities, conditions, constant payloads, transfer
receipts, labels and source revisions refuse atomically. A stale zero-finding
model also refuses. An unrelated lexical selection does not require a compiler.

`audit-tools/test-terminating-continue-native.ps1` does not invoke the linter.
The independent compiler reader validates six full models across GCC, GAS,
GAS64 and LLVM frontends on win32 and Linux x86-64. Each model observes 22
continue transfers and the fixture's 11 terminating sites. Full/off program
emission bytes match at the same output identity. Two SDK-linked Windows
executions independently confirm body counts, multi-level targets, numeric
conversion, floating truth, dynamic iteration and destructor cleanup. These
are not native Linux execution results.

The stable candidate is pinned by
`UPSTREAM-AUDIT-TERMINATING-CONTINUE-155-BUILD-04.json`; the focused and native
receipts are `...-FOCUSED-05.json` and `...-NATIVE-03.json`.
The installed `.099` linter and SDK remain untouched. No FBC source change or
rebuild was needed. Shared source drift after the build is reported separately
and is not whole-tree qualification.

The adjacent post-tested-loop suite passes all 29 cases on the same image.
Core product CLI output, discovery, configuration, stdin, warning budgets and
non-writing repair contracts also pass. The separate full product CLI
semantic-recovery branch fails: the current shared FBL310 path does not emit
the expected MissingSemanticName diagnostic from a rejected model produced by
the frozen compiler. The frozen `.147` image passes that suite. This case
selects only FBL310, so FBL-LOOP-020 is inactive; no fix or release qualification
is claimed for the shared diagnostic path owned by the heuristic-conversion lane.
The loop-condition suite also fails its continued-line suppression at 18.
That exact failure reproduces on `.147` and with the new rule explicitly
ignored. Neither failure is hidden by the scoped CLI result or counted as a pass.

Earlier failures remain in the receipts: include ordering in the first build,
an invalid PowerShell pipeline, unprefixed QB fixture keywords, an early test
colliding with the candidate link, and invalid config syntax. The first native
controller used an incorrect emission extension and the checkout compiler's
ambient linker instead of the SDK linker. Its failure is preserved; the final
controller requires actual output files and uses the explicitly pinned SDK for
native execution. These attempts are not counted as passing cases.

The installed strict lexical review has no errors. Its standalone include
review emits shared-context symbol advice; the explicit FBL310-isolated review
retains one complexity advisory for the main atomic pass and two intentional
fixture advisories for shared cleanup counters and a skipped FOR counter. This is not semantic
self-qualification or a warning-free claim.

All authored work stays in `C:\fblint`. No tree copy, executable archive,
compiler installation or E: scratch tree was created. Test scratch is removed
after native completion. Two exploratory generated files remain pending after
guarded tool-policy deletion rejection: `audit-tools/terminating-continue-probe.tsv`
(734,080 bytes) and `.c` (1,346 bytes). No alternate deletion mechanism was tried.

<!-- end of TERMINATING-CONTINUE-POLICY.md -->
