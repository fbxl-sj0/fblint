# Ruleset .319: security rule explanations

Ruleset `.319` replaces generic runtime and catalogue summaries for existing
security rules `FBL-SEC-001` through `FBL-SEC-007`. The descriptions follow the
current compiler-selected boundaries; finding eligibility, rule IDs, profiles
and upstream dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-SEC-001` | Selected compiler-bound Shell command is built with built-in string concatenation and contains a runtime string contribution, so the complete command text cannot be statically inspected. Review argument boundaries, quoting and input validation; no automatic rewrite. |
| `FBL-SEC-002` | Compiler-valued Shell command uses an executable name or path resolved relative to the working directory or a command search path. Review executable resolution and path trust; runtime search-path contents are not resolved. |
| `FBL-SEC-003` | Selected writable OPEN uses a fixed filename under a shared temporary directory or a selected temporary-environment query. The predictable leaf may be vulnerable to races; use exclusive creation and appropriate permissions. The check does not prove a race occurred. |
| `FBL-SEC-004` | A non-declaration source line contains PASSWORD, SECRET, API_TOKEN, AUTH_TOKEN, ACCESS_TOKEN or BEARER TOKEN text. This lexical pattern is a review signal; it does not prove that a credential value is present or exposed. No automatic rewrite. |
| `FBL-SEC-005` | A selected compiler output operation or a direct output wrapper receives a credential-policy binding whose source name matches the credential vocabulary. Redact or omit the value. The check follows selected string-preserving operations and one direct wrapper layer; it does not infer arbitrary call effects. |
| `FBL-SEC-006` | Compiler-selected native inet_addr parses the wildcard address 0.0.0.0 and initializes a socket-address field (sin_addr or IN_ADDR.s_addr). Review interface exposure before binding; this does not prove a bind occurs. |
| `FBL-SEC-007` | A compiler-valued Shell command sends a remote fetcher output through a pipe to a command interpreter. Verify the fetched content before execution and trust the source; only command text available to static shell policy is classified. |

The summaries distinguish runtime command construction from statically
available Shell text, state the lexical limits of the credential-text check,
and describe the selected output, OPEN and socket-address operations. They do
not claim command execution, credential disclosure, a filesystem race or a
network bind that the compiler model has not established.

VS Code displays the same details through Explain Inspection, hover summaries
and Browse Inspection Rules. Stable diagnostic IDs, rule selection and JSONL
remain available to editor and AI clients. No extension source change is
required for these CLI-provided explanations.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_319` has SHA-256
`e646ce8e7262ce47485c09e25449fe66f42b5f8e54bc5305831cd041a39e7f95`. It reports ruleset `2026.12.319` and 886 unique rule IDs.
FBC 1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0 completed the full-source build and link. All
seven `--explain` outputs match the generated catalogue and rule index; the
JSONL, `--list-rules`, `--list-checks` and `--explain` CLI surfaces are present.
VS Code uses the summaries through Explain Inspection, hovers and Browse
Inspection Rules. Stable diagnostic IDs and JSONL remain available to editor
and AI clients.

PowerShell was unavailable, so the generator `-Check` mode was not run. The
runtime, generator and rule-index summaries were compared directly. No behavior
fixture, whole-tree suite or release promotion is claimed for this explanation
update. The Linux default remains `.292`, packaged Windows commands remain
`.280`, and the inventory remains 3111 entries with 529 mapped, 261 partial,
170 deferred, 2151 not applicable and zero unreviewed.
