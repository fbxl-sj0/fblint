# Ruleset .326: test policy rule explanations

Ruleset `.326` gives `FBL-TEST-002` through `FBL-TEST-005` specific summaries
of their selected assertion, public-boundary and source-marker checks. It also
corrects the `FBL-TEST-004` and `FBL-TEST-005` finding text, which previously
claimed test discovery that their implementation does not perform. Rule
selection and eligibility are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-TEST-002` | A compiler-selected builtin assertion includes a recognized resource-creation call or a bound name containing USERPATH, PASSWORD, TOKEN, MUTEX or SOCKET. Assertion evaluation can be disabled; keep required validation outside the assertion. This check follows selected expressions and bindings, not arbitrary data flow. |
| `FBL-TEST-003` | A compiler-resolved public function returns an opaque pointer, its source name contains FALLIBLE, or a ByRef formal name contains OUTPUT. Review failure and output-error tests; this policy requests coverage and does not inspect test files. |
| `FBL-TEST-004` | A block-comment-stripped source line contains LINT:DISABLE but neither TESTED nor TEST: on that same line. This marker check does not locate nearby tests or decide whether the suppressed rule is high risk. |
| `FBL-TEST-005` | A block-comment-stripped source line contains EXAMPLE: and a code-fence, @EXAMPLE or double-backslash EXAMPLE marker without TESTED or COVERED on that line. FOR EXAMPLE: prose is exempt; the rule does not inspect test files. |

`FBL-TEST-004` checks for a `LINT:DISABLE` marker without a `TESTED` or
`TEST:` marker on that source line. `FBL-TEST-005` checks for marked `EXAMPLE:`
text without a same-line `TESTED` or `COVERED` marker, while exempting `FOR
EXAMPLE:` prose. Neither rule searches test files or establishes whether tests
exist. The finding messages now state the local marker condition directly.

`FBL-TEST-002` requests that validation remain outside an assertion when its
selected expression contains a recognized resource or input-policy binding.
`FBL-TEST-003` requests failure/output-error tests for selected public function
boundaries, but does not scan for test coverage. VS Code displays these
explanations through Explain Inspection, hovers and Browse Inspection Rules;
stable IDs and JSONL remain available to editor and AI clients.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_326` has SHA-256
`68beee8600a9a2f15916311ef582ae7cc47c451a3490152f5467e0c539467cc3` and reports ruleset `2026.12.326` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All four explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.
