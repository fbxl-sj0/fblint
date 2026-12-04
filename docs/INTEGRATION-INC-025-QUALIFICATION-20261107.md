# FBL-INC-025 current-pair qualification (2026-11-07)

Pylint W0407 (preferred-module) is mapped to the opt-in FreeBASIC configured preferred-include policy FBL-INC-025 after all eight focused gates passed on candidate 2026.11.281 and compiler fbc-semantic.exe (SHA-256 37D44B99...). The candidate was built from all 774 manifest inputs with zero source drift. Current-source lint covered 28 files with zero errors; its three warnings remain recorded in the JSON receipt.

The mapping checks configured replacements against exact compiler-accepted include requests, target/dialect, and physical source origin. It reports advice and does not rewrite source. This is a source mapping acceptance only. Installed ruleset 2026.10.280 is unchanged, and broad combined qualification for 2026.11.281 remains blocked.

The live upstream refresh changed the snapshot from 3,102 to 3,105 entries. The refreshed inventory has no unreviewed entries and 442 partial/deferred checks, compared with 440 in the prior snapshot. The refreshed count is recorded as-is; this batch does not claim a net reduction across snapshots.

Detailed gate receipts: E:\codex-build-temp\fblint-acceptance-20261106\preferred-include-current-pair-20261107\