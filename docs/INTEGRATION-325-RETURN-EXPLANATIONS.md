# Ruleset .325: function result rule explanations

Ruleset `.325` replaces generic summaries for `FBL-RET-002`, `005`, `006`
and `007` with the compiler-flow and source-structure boundaries used by
these return policies. Finding eligibility, rule IDs, profiles and upstream
dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-RET-002` | A compiler-selected function assigns its result variable but has a reachable exit path with no result assignment. Complete compiler control flow is required; functions with no result writes or explicit Return values are outside this check. |
| `FBL-RET-005` | A compiler-selected function mixes result-variable assignments and Return expressions. One unconditional result assignment before the first Return and before any IF/SELECT is accepted as a default; other mixtures are flagged for consistency review, not proof of incorrect result values. |
| `FBL-RET-006` | A compiler-resolved function directly calls itself but has no accepted IF or SELECT branch. Review whether another termination condition is clear; this structural check does not prove infinite recursion or that a base case is absent in every possible form. |
| `FBL-RET-007` | A compiler-accepted Exit Sub/Function is before a source label in the same procedure whose name contains CLEANUP or EXIT. This is a naming-based cleanup review prompt; it does not prove the exit bypasses required work or that cleanup is needed. |

`FBL-RET-002` requires an assigned result variable and a reachable function
exit path that misses a write; functions using explicit Return values are
outside this branch of the check. `FBL-RET-005` allows one unconditional
result-variable default before any branch and before the first Return, while
reviewing other mixed styles. `FBL-RET-006` is a structural self-call heuristic,
not proof of nontermination. `FBL-RET-007` uses cleanup-like label names to
prompt review and does not prove cleanup is required or bypassed.

VS Code displays these explanations through Explain Inspection, hovers and
Browse Inspection Rules. Stable IDs and JSONL remain available to editor and
AI clients; no extension source change is required for these summaries.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_325` has SHA-256
`44f0d97a01e258ea67729b30c7b370004439ffaab9e941a426b8cfa36c773ff8` and reports ruleset `2026.12.325` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All four explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.
