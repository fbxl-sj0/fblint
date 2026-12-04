# Ruleset .329: legacy formatting and layout rule explanations

Ruleset `.329` gives `FBL014` and `FBL015` rule-specific summaries and corrects
the `FBL014` family label. `FBL014` is emitted by the binary-documentation
check for records used in selected raw transfers; `FBL015` checks configured
indentation width. Finding eligibility, rule IDs, profiles and upstream
dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL014` | A source-defined record type used by a compiler-selected raw GET/PUT transfer lacks a recognized layout marker in its type comment. The accepted markers are LAYOUT:, BINARY LAYOUT:, LAYOUT DOCUMENTED and RECORD SIZE:. This documents native storage layout, not a serialized wire format. |
| `FBL015` | On code-bearing lines, leading spaces are not a multiple of the configured indentation width. Tab-indented lines and labels are skipped; the file-level finding reports the total and first offending line. Non-code lines and preprocessor or assembly bodies are outside this count. |

The FBL014 layout markers document the compiler-native record representation;
they do not establish a portable serialized format. FBL015 reports one
file-level count and first location, while skipping tabs, labels, non-code,
preprocessor and assembly lines.

The CLI catalogue now places FBL014 with documentation checks, matching its
emitted `documentation` category. VS Code uses the candidate catalogue and
explanations through the existing rule browser, hover and Explain Inspection
interfaces; stable IDs and JSONL remain available to editor and AI clients.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_329` has SHA-256
`834099fe66bfeaf4b55f34e465a21af495b65bb0aab9d3d0f9b97024bdef2217` and reports ruleset `2026.12.329` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. Both explanations match runtime,
generator and index; `--list-rules` places FBL014 in documentation and FBL015
in formatting. The VS Code-style `--engine all --list-rules` and
`--engine all --explain` calls work; JSONL and check listing are available.
PowerShell is unavailable, so the generator `-Check` mode was not run. No
behavior fixture, whole-tree suite or release promotion is claimed. The Linux
default remains `.292`, packaged Windows remains `.280`, and upstream inventory
dispositions are unchanged.
