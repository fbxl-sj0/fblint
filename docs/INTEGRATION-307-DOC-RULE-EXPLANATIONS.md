# Ruleset .307: structured documentation rule explanations

Ruleset `.307` expands the runtime and catalog summaries for
`FBL-DOC-021` through `FBL-DOC-030`. These checks remain explicit-selection
policies; the update does not change eligibility, findings, messages, rule IDs
or safe fixes.

| Rules | What the explanation clarifies |
| --- | --- |
| `FBL-DOC-021`, `FBL-DOC-022` | Recognized parameter and parameter-type labels are compared case-insensitively with written formals in the compiler-selected header. Anonymous-formal headers and example code are excluded from stale-label findings. |
| `FBL-DOC-023`, `FBL-DOC-024` | Parameter coverage applies to documented native procedures. Configured ignored names and explicit cross-references affect the missing-entry policy; no automatic entries are inserted. |
| `FBL-DOC-025` | The missing-documentation policy follows compiler-owned visibility for source declarations. File-scope documentation and lint suppressions do not satisfy it; generated and procedure-local declarations are outside. |
| `FBL-DOC-026`, `FBL-DOC-027` | A native result type does not replace a return description, and return/result-type fields on procedures without a result should be reviewed. Constructor and destructor declarations have no result value. |
| `FBL-DOC-028` | Constructor entries are compared with parameter positions already documented for the containing `TYPE`; the rule offers no deletion. |
| `FBL-DOC-029`, `FBL-DOC-030` | Parameter description/type entries are checked against the configured case-insensitive POSIX ERE `ignored-argument-names` policy. This is not an unused-value check. |

VS Code's **Explain Inspection** and **Browse Inspection Rules** use the
candidate CLI summaries, while Problems and the Inspections view retain stable
rule IDs. JSONL findings, `--explain`, and `--list-rules` remain available to
editor agents. No extension source or VSIX change was needed.

The `.307` candidate remains separate from the normal Linux `.292` command and
packaged Windows `.280` commands. No focused behavior fixture, whole-tree
suite or release promotion is claimed for this documentation update.
