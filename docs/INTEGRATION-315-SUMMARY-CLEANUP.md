# Ruleset .315: runtime rule summary cleanup

The `.315` source cleanup removes duplicate `RuleSummaryText` cases for the
seven string-safety rules added in `.314`. It also leaves one
`FBL-PTR-033` summary whose wording matches the generator and rule index,
including the exclusion for placement allocation/deallocation operators.

This changes only rule explanations. Finding behavior, IDs, severities,
profiles and upstream dispositions are unchanged. VS Code's Explain Inspection
and Browse Inspection Rules display the same summary used by the CLI; JSONL
and stable diagnostic codes are unchanged.

The `.315` candidate remains separate from the Linux `.292` default and
packaged Windows `.280` commands. No behavior fixture, whole-tree suite or
release promotion is claimed for this source cleanup.
