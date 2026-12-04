# Ruleset 2026.12.338: boundary rule explanations

Ruleset `.338` gives 21 existing rules source-specific summaries and moves
them from the generic family placeholder to families that describe their
actual diagnostic boundary.

- `FBL702` and `FBL705` describe TCP server exposure and native-order integer
  transfer through a selected connected client handle (`networking`).
- `FBL711`, `FBL712` and `FBL713` describe thread-entry documentation, mutex
  balance and shared-value polling (`thread safety`). `FBL732` describes
  compiler-observed screen-lock balance (`graphics compatibility`).
- `FBL751` documents endian-specific configuration advice (`portability`).
- `FBL760` through `FBL763` cover predictable temporary paths, discarded
  `RmDir` status, text input after binary `OPEN`, and native-width file offsets
  (`file I/O safety`).
- `FBL900` and `FBL950` describe public-header guard and active implementation
  include policies (`include structure`).
- `FBL930` through `FBL932`, `FBL970` and `FBL971` describe external library
  requests and compiler-resolved ABI declarations (`bindings and ABI`).
- `FBL951` and `FBL953` describe reserved macro names and evaluated target
  configuration (`preprocessor boundaries`). `FBL972` describes ungated
  compiler-confirmed inline assembly (`native code boundaries`).

The summaries retain important limits: a TCP server must have a recognized
wildcard host and valid port, TCP PUT findings require a selected client
handle, lock and ERR findings follow accepted control flow, and ABI findings
require exact compiler-owned declaration facts. Existing rule gates, findings,
messages, IDs and upstream dispositions are unchanged.

The VS Code extension receives summaries and family names through
`--engine all --list-rules` and `--engine all --explain <rule>`. JSONL and
stable rule IDs remain available to AI and other machine clients.

The cumulative Linux candidate is `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_338`.
Its build and interface evidence, including SHA-256, is recorded in the `.338`
static review checkpoint in `fblint_289_static_review.md`.
