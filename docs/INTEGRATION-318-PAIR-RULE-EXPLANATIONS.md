# Ruleset .318: resource pairing rule explanations

Ruleset `.318` gives specific runtime and catalog summaries to the existing
`FBL-PAIR-001` through `FBL-PAIR-007` policies. These checks review lock and
resource lifetimes using compiler-selected calls and control flow; no rule ID,
finding eligibility or upstream disposition changed.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-PAIR-001` | A mutex Lock/Unlock operation is unmatched on a reachable path. Unknown aliases and opaque effects do not prove balance; an explicit ownership handoff may be intentional. |
| `FBL-PAIR-002` | A selected blocking operation or unknown callback can be reached while a compiler-tracked mutex remains held. |
| `FBL-PAIR-003` | A thread-entry path accesses mutable Shared storage without a tracked mutex held. |
| `FBL-PAIR-004` | A screen lock is unmatched on a reachable path, or graphics mode changes while the lock is held. |
| `FBL-PAIR-005` | A selected `GfxImageCreate` result is discarded, losing the image handle needed for ownership and cleanup. |
| `FBL-PAIR-006` | A selected `Shell` call discards its process result. |
| `FBL-PAIR-007` | A loop uses compiler-selected `Sleep` while polling a compiler-bound Shared value; review synchronization rather than timing-based coordination. |

The summaries state the supported native effects and do not infer arbitrary
aliases, external call effects, races, or deadlines. VS Code shows the details
through Explain Inspection and Browse Inspection Rules; stable diagnostic IDs
and JSONL remain available to editor agents.

The `.318` candidate remains separate from the Linux `.292` default and
packaged Windows `.280` commands. No behavior fixture, whole-tree suite or
release promotion is claimed for this explanation update.
