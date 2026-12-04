# Ruleset .321: CASE and control-flow explanations

Ruleset `.321` replaces generic summaries for `FBL-CASE-009`, `FBL-CF-003`,
`FBL-CF-004` and `FBL-CF-006` with descriptions of their compiler-owned
expression, resource and control-flow boundaries. Finding eligibility, rule
IDs, profiles and upstream dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-CASE-009` | A compiler-selected CASE alternative is a built-in bitwise OR tree whose operands are original decimal integer literals. Use comma-separated alternatives; explicit grouping can document an intentional combined mask. Named constants, radix literals, floating values and other expressions are outside this check. |
| `FBL-CF-003` | A compiler-selected unconditional GOTO leaves a successfully acquired local file or raw allocation unreleased on a compiler-observed path to routine exit. Automatic UDT destructor cleanup is not treated as a manual leak; incomplete ownership or control-flow facts do not produce a finding. |
| `FBL-CF-004` | A compiler-selected ON ERROR handler label is reachable by ordinary fallthrough from its procedure entry. The check requires accepted handler targets and control-flow data; it does not infer error-handler behavior from source spelling alone. |
| `FBL-CF-006` | A compiler-selected GOSUB target label is reachable by ordinary fallthrough from procedure entry. Review whether normal execution can enter the subroutine body before a GOSUB; the compiler dispatch edge itself is not treated as fallthrough. |

`FBL-CASE-009` requires the original decimal literal OR tree and leaves named
constants, radix literals and explicitly grouped masks quiet. `FBL-CF-003`
reports a manual local-resource leak only when a selected GOTO path and
ownership model establish it. The handler rules distinguish compiler-selected
ON ERROR and GOSUB targets, and report only ordinary fallthrough reachability
from procedure entry. Incomplete compiler data is not presented as a finding.

VS Code displays these explanations through Explain Inspection, hover and
Browse Inspection Rules. Its existing CLI integration retains stable rule IDs
and JSONL output for editor and AI clients; no extension source change is
required for these summaries.


The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_321` has SHA-256
`55ab4c5f8f4551cdcaa747e83cc6a6c3cf4275609a9c9f53fa275473ad87fe32` and reports ruleset `2026.12.321` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All four explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.
