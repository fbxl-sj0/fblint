# Ruleset .324: loop rule explanations

Ruleset `.324` replaces generic summaries for `FBL-LOOP-001`, `FBL-LOOP-005`
and `FBL-LOOP-009` with their compiler-warning, diagnostic and array-bound
triggers. Finding eligibility, rule IDs, profiles and upstream dispositions
are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-LOOP-001` | The compiler emits FB_WARNINGMSG_FORENDTOOBIG for a compiler-selected FOR whose end limit is too large for its counter type. Review counter-boundary overflow; the warning does not establish that the loop runs or that a wrap occurred. |
| `FBL-LOOP-005` | A structured compiler diagnostic rejects a NEXT counter binding for its associated FOR. The finding uses the compiler physical diagnostic location and complete diagnostic set; source spelling alone is not used to infer a mismatch. |
| `FBL-LOOP-009` | A compiler-selected ReDim Preserve occurs inside a loop and an upper-bound expression adds one to an integer expression. Calls with an observed multiplicative or left-shift growth term stay quiet; nested-loop resizing is a separate FBL-ARR-008 policy. |

`FBL-LOOP-001` is tied to the compiler warning that a FOR end value exceeds
the counter type; it does not claim an observed wrap. `FBL-LOOP-005` uses a
structured compiler diagnostic for a rejected NEXT binding. `FBL-LOOP-009`
requires an actual compiler-selected ReDim Preserve in a loop, an integer
upper-bound expression with unit growth, and no observed geometric growth;
nested loops remain covered separately by FBL-ARR-008.

VS Code displays these explanations through Explain Inspection, hovers and
Browse Inspection Rules. Stable IDs and JSONL remain available to editor and
AI clients; no extension source change is required for these summaries.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_324` has SHA-256
`6608e7928c112e129b2de55a3261965bbdf58d17dc46f94c03d7d304e3095b1f` and reports ruleset `2026.12.324` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All three explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.
