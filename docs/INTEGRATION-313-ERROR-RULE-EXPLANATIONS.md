# Ruleset .313: error-handling rule explanations

Ruleset `.313` gives rule-specific CLI and catalog summaries to the existing
`FBL-ERR-003` through `FBL-ERR-008`, `FBL-ERR-010` and `FBL-ERR-011` checks.
The summaries clarify these existing policies without changing their finding
eligibility, IDs, messages, profiles or safe fixes.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-ERR-003` | Compiler-selected output in an error handler needs the original `ERR` value saved through `fb_ErrorGetNum` on every reported path. Saving a value does not prove the handler later uses it. |
| `FBL-ERR-004` | Explicit review of accepted `ON ERROR` installations and their active handler scope. Handler roles come from compiler control-operation facts, not label names. |
| `FBL-ERR-005` | An accepted `ON ERROR` installation in a compiler context with runtime error checking disabled by `-e`, `-ex` or `-exx`. |
| `FBL-ERR-006` | A compiler-confirmed error-handler label has a normal control-flow path from procedure entry. |
| `FBL-ERR-007` | Compiler-selected `RESUME NEXT` continues after failure; review whether the handler restored state needed by following code. |
| `FBL-ERR-008` | A compiler-selected `fb_ErrorSetNum` writes through an actual `ERR` argument. The rule does not infer an approved project error-number range. |
| `FBL-ERR-010` | Compiler-selected `CLOSE`/`CLOSEALL` in a handler can replace the original `ERR` unless it was saved first. |
| `FBL-ERR-011` | The compiler rejects `ON ERROR RESUME NEXT`; FreeBASIC uses `ON ERROR GOTO` with `RESUME NEXT` inside the handler. |

VS Code obtains these descriptions through Explain Inspection and Browse
Inspection Rules. Diagnostics retain stable rule IDs, and JSONL plus the
`--explain` and `--list-rules` commands remain available to editor agents.

The `.313` candidate remains separate from the Linux `.292` default and
packaged Windows `.280` commands. No behavior fixture, whole-tree suite or
release promotion is claimed for this explanation update.
