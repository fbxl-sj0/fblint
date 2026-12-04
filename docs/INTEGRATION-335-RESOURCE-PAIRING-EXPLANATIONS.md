# Ruleset .335: file and screen resource pairing

Ruleset `.335` gives `FBL318` and `FBL319` specific summaries and groups both
under resource pairing in the catalogue. They describe compiler-tracked local
disk-unit ownership and ScreenLock/ScreenUnlock balance. Finding eligibility,
IDs and upstream dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL318` | Compiler-tracked local disk-unit ownership may reach routine exit without a known close or transfer, be reused by a new OPEN while still live, or be closed when its known predecessor path proves it unopened or already closed. Opaque aliases, escaped units and unknown effects remain outside the proof. |
| `FBL319` | Compiler-tracked ScreenLock and ScreenUnlock operations are unbalanced on a reachable control-flow path within a routine. The check uses selected lock identities and path/nesting facts; changing graphics mode while locked is a separate FBL-PAIR-004 policy. |

The disk rule distinguishes ownership reaching exit, unit reuse before release,
and CLOSE on a path known to have no open unit; unknown aliases and escaped
ownership are not treated as proved. The ScreenLock rule follows reachable
paths and lock identity within a routine. Graphics-mode changes while locked
remain covered separately by FBL-PAIR-004.

VS Code surfaces these explanations and the resource-pairing family through
Browse Inspection Rules, hover and Explain Inspection. Stable IDs and JSONL
remain available to editor and AI clients.
