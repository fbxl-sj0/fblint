# Ruleset .332: core policy rule explanations

Ruleset `.332` gives `FBL100`, `FBL102`, `FBL103`, `FBL104`, `FBL110`,
`FBL111`, `FBL112` and `FBL113` specific summaries and family labels based on
their current source emitters. Finding eligibility, IDs and upstream
dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL100` | A FreeBASIC .bas or .bi source line starts with #INCLUDE without the ONCE modifier. Use #INCLUDE ONCE for reusable modules; other file extensions are outside this check. |
| `FBL102` | A compiler-resolved fb_Shell runtime call is selected. Review command construction, input, status handling and execution authority; this advisory does not prove the command is vulnerable or untrusted. |
| `FBL103` | When FBL-IO-001 is disabled, a selected disk OPEN in OUTPUT or APPEND mode uses FBL103 if its status is discarded without an immediate compiler-observed ERR read. This narrower legacy rule does not prove the OPEN failed. |
| `FBL104` | A compiler-selected DIM group declares more than one symbol and includes a concrete initializer. This is readability advice, not a correctness diagnosis; mixed typing has its own policy. |
| `FBL110` | A compiler-owned routine exceeds the configured max-routine-lines count of accepted code lines. The threshold is configurable; the count is not a runtime-cost estimate. |
| `FBL111` | A routine exceeds the configured structured-branch complexity score: a base of one plus accepted IF/FOR/DO/WHILE/SELECT blocks. This is not a path-count or McCabe metric, and Boolean operands are not counted. |
| `FBL112` | A structured compiler error reports end of source while a procedure remains open in its parser stack. Review a missing or misplaced procedure end; the finding uses the compiler diagnostic and physical location, not a text match. |
| `FBL113` | A compiler-selected Select Case has more clauses than max-case-fanout, but only groups whose nested structured-block weight is at least five are measured. It counts accepted clauses, not path complexity or case-body cost. |

The checks distinguish source include style, selected Shell calls, discarded
OUTPUT/APPEND OPEN status, initialized DIM groups, accepted routine-line counts,
structured complexity, compiler-rejected unclosed procedures and high-complexity
CASE fanout. The summaries state their configured thresholds and do not claim
runtime impact beyond what each compiler fact establishes.

VS Code receives the corrected families through `--list-rules` and the
explanations through `--explain` for Browse Inspection Rules, hover and Explain
Inspection. Stable IDs and JSONL remain available to editor and AI clients.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_332` has SHA-256
`f1827c5d4827105fc61af6f566d1da8c8a6bfbff0f06392c1a1dcaf114ed4d91` and reports ruleset `2026.12.332` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All eight explanations match the
runtime, generator and rule index; `--list-rules` shows the intended families.
The VS Code-style `--engine all --list-rules` and `--engine all --explain`
calls work; JSONL and check listing are available. PowerShell is unavailable,
so the generator `-Check` mode was not run. No behavior fixture, whole-tree
suite or release promotion is claimed. The Linux default remains `.292`,
packaged Windows remains `.280`, and upstream inventory dispositions are
unchanged.
