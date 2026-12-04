# Ruleset .308: binary documentation rule explanations

Ruleset `.308` adds rule-specific runtime and catalog summaries for the
existing `FBL-DOC-BIN-001` through `FBL-DOC-BIN-003` checks. The change does
not alter finding eligibility, messages, IDs, profiles or safe fixes.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-DOC-BIN-001` | A compiler-resolved record type used in a live raw file transfer needs a nearby layout note at the type declaration or transfer site. Recognized markers are `LAYOUT:`, `BINARY LAYOUT:`, `LAYOUT DOCUMENTED` and `RECORD SIZE:`. |
| `FBL-DOC-BIN-002` | An unsigned decimal `RECORD SIZE:` comment is compared with the compiler-selected target storage size. Invalid, ambiguous and overflowing values are ignored; matching `LEN` does not prove an external wire format. |
| `FBL-DOC-BIN-003` | A live raw transfer through a compiler-resolved preceding binary disk `OPEN` needs a nearby file-format note at the `OPEN` or transfer site. The tracked unit cannot escape; the rule does not validate file contents or I/O success. |

The comment scan is bounded to the declaration or operation plus the preceding
32 physical lines. The summaries are available to VS Code through Explain
Inspection and Browse Inspection Rules. Diagnostics keep stable rule IDs, and
JSONL, `--explain` and `--list-rules` remain available to editor agents.

The `.308` candidate remains separate from the Linux `.292` default and
packaged Windows `.280` commands. No focused behavior fixture, whole-tree
suite or release promotion is claimed for this explanation update.
