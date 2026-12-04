# Ruleset .320: build rule explanations

Ruleset `.320` replaces generic summaries for `FBL-BUILD-001` through
`FBL-BUILD-006` with descriptions of their current command and source-line
checks. Finding eligibility, rule IDs, profiles and upstream dispositions are
unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-BUILD-001` | A compiler-valued Shell command invokes the compiler without a recognized output argument (-o or -x) that includes a directory component. Only the selected command text is examined; the compiler default and runtime filesystem effects are not inferred. |
| `FBL-BUILD-002` | Recognized package or archive creation in selected Shell text has no earlier cleanup command in that same command value. Cleanup in a separate routine or command is outside this check; review staging contents and order. |
| `FBL-BUILD-003` | Recognized package input is a broad wildcard, selected build-artifact glob (*.o, *.obj, *.pdb), or a basename matching the credential-name policy. This is an input-selection review and does not prove a secret is packaged. |
| `FBL-BUILD-004` | A selected compiler command has its Shell result discarded or is paired with recognized failure-masking or background syntax. Review whether later steps can proceed after failure; no command execution result is inferred. |
| `FBL-BUILD-005` | A compiler-valued Shell command supplies explicit compiler and linter source lists, with a compiler source missing from the linter list and no wildcard expansion. An actual compiler-resolved CI_LINT_TARGET String declaration also requests review against the release source set. The check does not confirm CI execution or sources outside the model. |
| `FBL-BUILD-006` | A source line with remaining code contains AUTO-GENERATED FILE, GENERATED FILE, or DO NOT EDIT in its block-comment-stripped raw text. Comment-only marker lines are skipped; the check does not consult file-level generation metadata. |

The command checks inspect compiler-valued Shell text and do not execute
commands or establish external CI behavior. Source-list coverage requires
explicit compiler and linter lists; wildcard expansion remains unknown.
FBL-BUILD-006 checks marker text on lines that also contain code and does not
use repository-level generator metadata.

The VS Code extension receives these explanations through the candidate
fblint CLI. Explain Inspection, hover summaries and Browse Inspection Rules
retain stable IDs, while JSONL remains available to editor and AI clients. No
extension source change is required for this summary update.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_320` has SHA-256
`093ec6e070a3e55120cefc63463766d62b2ee4254e8b896b2bc28cdc18946b89` and reports ruleset `2026.12.320` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All six `--explain` outputs match
the generated catalogue and rule index; JSONL, `--list-rules`, `--list-checks`
and `--explain` are available. PowerShell is unavailable, so the generator
`-Check` mode was not run. No behavior fixture, whole-tree suite or release
promotion is claimed. The Linux default remains `.292`, packaged Windows
commands remain `.280`, and upstream inventory dispositions are unchanged.

