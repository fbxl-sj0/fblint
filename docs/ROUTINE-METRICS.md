<!--
    Project: fb-linter
    File: ROUTINE-METRICS.md
    Purpose: Describe compiler-owned routine return, statement and branch budgets.
    Responsibilities: Counting policy, configuration, evidence and limitations.
    This file intentionally does NOT define a control-flow complexity formula.
-->

# Routine metrics

Ruleset 2026.10.045 uses accepted schema-27 parser boundaries to measure written
routine bodies. It does not count physical lines or lowered compiler nodes.

| Rule | Policy | Default | Zero |
| --- | --- | ---: | --- |
| FBL-DESIGN-005 | Explicit routine returns and procedure exits | 6 | Report any |
| FBL-DESIGN-008 | Compiler-owned routine body statements | 50 | Disable |
| FBL-DESIGN-009 | Written control-flow arms | 12 | Report any |

These policies are enabled by the style profile or explicit rule selection. The strict
profile does not enable these size policies by default. Configuration keys
`max-returns`, `max-statements` and `max-branches` have matching command-line options. Command-line
values override project configuration.

## Counting policy

RETURN counts only when the effective statement options make it a routine
return, rather than a GOSUB return. EXIT counts only when its resolved branch
target exits that routine. Loop exits, END and implicit fallthrough do not add
returns. Written unreachable transfers still count: this is a source-size
policy, not an execution prediction.

The statement budget counts accepted declarations, operations, control headers,
Case/ElseIf clauses and explicit transfers once. Labels, pure closing statements,
Else separators, aggregate members and assembly instructions do not count.
An assembly block counts as one statement. Colon statements and continuations
follow compiler dispatch boundaries. FreeBASIC weights intentionally differ from
Pylint/Ruff's Python statement formulas.

Included and expanded routines belong to their compiler-confirmed procedure.
Only the selected preprocessing branch contributes. Methods, constructors,
destructors, properties and operators use the same ownership rules.

The branch budget counts each If, ElseIf and Else arm, each Case clause, and
each For, Do and While loop once. Select is a container, not another branch.
Several alternatives or a range in one Case still form one clause. Scope,
With, labels, jumps and assembly instructions do not add branches. Written
unreachable arms still count. Short-circuit expressions and lowered compiler
helper branches, including array-destruction loops, do not count.

Inline ELSE has no separate parser-dispatch record. The collector uses the
compiler-owned IF boundary and ordered root scope transitions: THEN ends before
the parser emits the skip-ELSE jump. Destructors run before that scope-end marker.
The accepted IF GOTO and legacy numeric THEN/ELSE forms retain their distinct
ownership. No physical-source scan is used to guess those missing dispatches.

FreeBASIC Else followed by a nested If counts two written arms, unlike Python's
AST normalization of an elif chain. The policy implements the useful FreeBASIC
branch-size check; it does not claim an identical cross-language formula.

## Evidence and limits

Missing required keyword identities, effective GOSUB policy or EXIT targets
cause an analysis failure, not a guessed count. Statement-only selection does
not depend on return-only facts. Bounded work and record limits also fail analysis
when exceeded. The root owns the temporary aliases and scratch counters.
The branch pass requires procedure phases, keyword identities and parser-owned
inline scope/transfer evidence. Missing required facts also fail analysis. It
uses a bounded local procedure index without replacing another rule's aliases.

Expanded routine reports use a compiler-recorded physical macro invocation when
one is available. Without that provenance, the finding explicitly has no physical
location. The linter does not invent a declaration range from replacement text.

FBL-DESIGN-008 and FBL-DESIGN-009 require the current schema-27 compiler model. Older supported
transports do not run this metric; FBL-DESIGN-005 retains its limited source-based
fallback. None of these rules claims CFG, reachability or cognitive-complexity analysis.

`test_statement_metrics.ps1` checks exact counts, six root/include encodings,
Windows/Linux target models, independent selection, configuration, missing
reflections and native modern/QB fixture execution. Linux and Naked transfer
cases on Windows are compiler front-end coverage, not native Linux execution.

`test_branch_metrics.ps1` checks exact routine-header counts, six root/include
encodings, Windows/Linux selected preprocessing, threshold boundaries, methods,
macros, inline cleanup, QB/fblite numeric labels, configuration and missing
ownership/keyword/site controls. Native modern/QB fixtures exercise checked
builds. Its Linux and high-level Naked transfers are front-end coverage only.

<!-- end of ROUTINE-METRICS.md -->
