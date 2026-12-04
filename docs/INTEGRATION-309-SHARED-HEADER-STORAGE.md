# Ruleset .309: shared storage in include files

`FBL-DESIGN-027` now reviews direct source-owned shared storage in `.bi` and
`.inc` files, including unguarded public headers and private implementation
includes. Its `.bas` global/shared/static/thread-local coverage and its
non-shared direct header coverage remain in place. The check still requires a
complete current compiler model, namespace ownership, a non-Const variable,
matching module ownership, a source binding location and a fresh source.

`FBL-INC-006` continues to review mutable shared storage exposed by guarded
public headers. The rules address separate concerns: persistent module state
and shared storage in a public header. If both rules are selected, both may
report the guarded declaration with distinct rule IDs and messages. Unguarded
shared headers are covered by `FBL-DESIGN-027` alone.

The upstream `cppcoreguidelines-avoid-non-const-global-variables` mapping still
names both rules and remains partial. Procedure-local statics, `EXTERN`
declarations, constants, aliases, indirect storage, and generated or
unsupported origins remain outside this direct-definition policy.

The rule keeps its compiler-backed ownership, qualifier, source revision,
bounded scratch and atomic publication checks. VS Code uses the stable
`FBL-DESIGN-027` diagnostic code and the candidate CLI's explanation; JSONL,
`--explain`, and `--list-rules` remain available to editor agents. No extension
source or VSIX change was needed.

The `.309` Linux candidate remains separate from the `.292` default and
packaged Windows `.280` commands. No focused behavior fixture, whole-tree
suite or release promotion is claimed.
