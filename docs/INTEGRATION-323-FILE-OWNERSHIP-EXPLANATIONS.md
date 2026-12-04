# Ruleset .323: file ownership and session explanations

Ruleset `.323` replaces generic summaries for `FBL-IO-003`, `FBL-IO-004` and
`FBL-IO-017` with the boundaries of their compiler-selected ownership and
file-session checks. Finding eligibility, rule IDs, profiles and upstream
dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-IO-003` | A compiler-observed path after a disk OPEN that could succeed reaches routine exit without a known CLOSE or returned unit. The ownership analysis follows the selected unit and OPEN status; unknown effects and escaped units do not establish a local leak. |
| `FBL-IO-004` | An explicit early routine exit can be reached while a successfully opened local disk unit remains unclosed. The finding follows the OPEN successful state and the same compiler-observed path; unknown effects do not establish the leak. |
| `FBL-IO-017` | Two selected FreeFile calls store results in different compiler-confirmed source locals with no intervening selected file-session event on a unique predecessor path. FreeFile reports an available unit but does not reserve it, so both calls may return the same number; ambiguous control flow or unknown effects remain unclassified. |

The ownership rules distinguish a possible successful OPEN path reaching an
exit from an explicit early exit, and require the same unit/status facts to
show an unclosed local file. Unknown effects and escaped ownership remain
unproved. The FreeFile rule compares successive stored results on a unique
compiler-control-flow predecessor path because querying an available unit
does not reserve it.

VS Code displays these explanations through Explain Inspection, hovers and
Browse Inspection Rules. Stable IDs and JSONL remain available to editor and
AI clients; no extension source change is required for these summaries.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_323` has SHA-256
`f06093afb18f0dfeb98d6290d067983f13e4bceccb5706bf475ffdb2b553b942` and reports ruleset `2026.12.323` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All three explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.
