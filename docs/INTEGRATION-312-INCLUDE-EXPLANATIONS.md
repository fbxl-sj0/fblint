# Ruleset .312: include policy rule explanations

Ruleset `.312` gives specific runtime and catalog summaries to the existing
`FBL-INC-001`, `FBL-INC-002`, `FBL-INC-005`, and `FBL-INC-007` through
`FBL-INC-010` checks. `FBL-INC-006` already has a rule-specific summary. The
new summaries distinguish public-header guard advice, explicit `.bas`
implementation includes, include-scope execution, library dependencies,
private namespace declarations, API naming, and root-scope namespace imports.
Finding eligibility, IDs, profiles and messages are unchanged.

The explanations retain compiler/source boundaries: system and private
implementation includes are filtered as documented; whole-file guards are
derived from accepted preprocessor facts; library directives and namespace
imports use parser/ABI ownership; and public API prefixes are checked by
symbol kind against the header family. No source-text fallback or automatic
include relocation is offered.

VS Code's Explain Inspection and Browse Inspection Rules use the candidate
CLI summaries. Problems retains stable rule IDs, and JSONL remains available
to editor agents.

The `.312` candidate remains separate from the Linux `.292` default and
packaged Windows `.280` commands. No behavior fixture, whole-tree suite or
release promotion is claimed for this explanation update.
