# Ruleset .310: file documentation rule explanations

Ruleset `.310` gives all eight existing `FBL-DOC-FILE` rules specific runtime
and catalog summaries. It also corrects the `FBL-DOC-FILE-007` message so it
matches the strict-header condition used by the implementation. No rule
eligibility, ID or severity changed.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-DOC-FILE-001` | With `strict-headers`, `.bas` and `.bi` files need the literal `TARGETS:` marker in the first 80 source lines. The marker requests dialect, target or profile assumptions; its contents are not validated. |
| `FBL-DOC-FILE-002` | Compiler-selected memory allocation/reallocation and file open/close/kill operations require `OWNERSHIP` in decoded comment text in the first 80 lines. Wrapper effects are not inferred. |
| `FBL-DOC-FILE-003` | Compiler-selected `fb_Thread` and `fb_Mutex` calls require `THREAD` or `THREADING` in decoded comment text in the first 80 lines. |
| `FBL-DOC-FILE-004` | A compiler-selected `fb_FileOpen` call conflicts with `PURE` in first-80-line comment text. The check is scoped to that operation. |
| `FBL-DOC-FILE-005` | With `strict-headers`, `.bas` and `.bi` files need their current file name in the first 80 source lines. This is a case-insensitive lexical search. |
| `FBL-DOC-FILE-006` | The literal phrases `PURPOSE: UTILITIES` and `PURPOSE: HELPERS` are treated as generic purpose labels in the first 80 header lines. |
| `FBL-DOC-FILE-007` | With `strict-headers`, every `.bas` and `.bi` file needs `MODULE API` in its first 80 source lines; the current implementation does not condition this check on public symbols. |
| `FBL-DOC-FILE-008` | A `.bi` header with `DEPENDENCIES:` in its first 80 comment lines must be protected at every compiler-observed include occurrence by a once policy or recognized whole-file guard. |

The summaries and `FBL-DOC-FILE-007` message avoid implying semantic checks
where the implementation uses a textual marker. VS Code's Explain Inspection
and Browse Inspection Rules show these details through the candidate CLI.
Problems keeps the existing rule IDs as diagnostic codes, and JSONL remains
available to editor agents.

The `.310` candidate is separate from the Linux `.292` default and packaged
Windows `.280` commands. No behavior fixture, whole-tree suite or release
promotion is claimed for this explanation update.
