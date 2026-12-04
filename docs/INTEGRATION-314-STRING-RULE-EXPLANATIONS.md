# Ruleset .314: string safety rule explanations

Ruleset `.314` replaces the generic summaries for `FBL-STR-001`, `002`, `003`,
`006`, and `010` through `012` with descriptions of their existing compiler-
backed scope. No finding behavior, rule ID, severity or upstream disposition
changed.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-STR-001` | A compiler-valued initializer for a fixed narrow ZString reaches or exceeds its character capacity, leaving no byte for the terminator. |
| `FBL-STR-002` | A selected one-byte `CALLOCATE` for `ZString Ptr` uses a supported `LEN`-derived count without reserving the terminator byte. Grouping and exact zero arithmetic are followed; names are not used as evidence. |
| `FBL-STR-003` | The compiler rejects a `Line Input` character buffer because its maximum length is unknown. The rule uses the structured diagnostic point. |
| `FBL-STR-006` | A compiler-selected raw `GET`/`PUT` transfers native wide-character storage, whose external width and encoding need review. |
| `FBL-STR-010` | Built-in arithmetic uses the first byte of a dereferenced `ZString Ptr` as a number; use an explicit character-code conversion if intended. |
| `FBL-STR-011` | Compiler-confirmed literal-backed storage reaches a selected memory/string writer or a source callee with an observed direct pointee write. Zero-length writes are quiet; opaque effects and pointer changes do not prove a write. |
| `FBL-STR-012` | A wide `STRPTR` buffer is reinterpreted as a narrow `ZString Ptr`. Native wide storage has a different width and encoding. |

The explanations are available in VS Code through Explain Inspection and Browse
Inspection Rules. Diagnostics retain stable rule IDs, and JSONL remains
available to editor agents.

The `.314` candidate remains separate from the Linux `.292` default and
packaged Windows `.280` commands. No behavior fixture, whole-tree suite or
release promotion is claimed for this explanation update.
