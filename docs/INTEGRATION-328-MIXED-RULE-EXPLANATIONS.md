# Ruleset .328: suppression, numeric and placement explanations

Ruleset `.328` gives `FBL-DOC-SUP-002`, `FBL-NUM-008` and `FBL-PTR-023`
specific summaries of their parser, expression and ownership boundaries.
Finding eligibility, rule IDs, profiles and upstream dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-DOC-SUP-002` | A parsed file-level lint suppression uses DISABLE-FILE, IGNORE-FILE or ALLOW-FILE. These forms are unsupported; use a supported line-scoped command instead. No file-wide suppression is applied. |
| `FBL-NUM-008` | A compiler-selected built-in numeric bitwise AND/OR has exactly one direct, ungrouped comparison operand. Review the compiler-selected precedence; explicit grouping documents intent, while floating, Boolean and overloaded operations are excluded. |
| `FBL-PTR-023` | Managed placement construction has no observed destructor for its stable local result or its original target storage; automatic local cleanup is recognized. |

`FBL-DOC-SUP-002` rejects the parsed file-level suppression verbs; only
supported line-scoped commands apply. `FBL-NUM-008` requires one direct,
ungrouped comparison operand in a built-in numeric bitwise operation. `FBL-PTR-023`
checks a stable local result or original placement target for a matching
destructor call. Compiler-observed automatic local cleanup counts; absence of a
matching call prompts cleanup review but does not prove an all-path leak.

VS Code displays these explanations through Explain Inspection, hovers and
Browse Inspection Rules. Stable IDs and JSONL remain available to editor and
AI clients; no extension source change is required for these summaries.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_328` has SHA-256
`69cafec7e7ace1522f23024193a0aceb0c5ec89bab48685529a1b8534e53e320` and reports ruleset `2026.12.328` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All three explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.
