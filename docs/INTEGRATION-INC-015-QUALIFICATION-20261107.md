# Clippy wildcard_imports current-pair qualification (2026-11-07)

The shared consumer now implements the opt-in FBL-INC-015 check for broad FreeBASIC Using Namespace imports, based on compiler-resolved namespace and import records. Exact full-namespace configuration exempts deliberate imports. The rule makes no text-only guesses and does not rewrite source.

The current consumer/compiler pair passed all eight focused gates. The consumer was built from 775 current source inputs with zero drift against compiler 37D44B99...; its SHA-256 is recorded in the JSON receipt. The sealed handoff has 936 current pins with zero mismatches. Parent parity passed for existing FBL-ORDER-001 and FBL-INC-025 behavior. Strict source lint covered 15 files with zero errors and two warnings, both retained in the receipt.

Clippy/wildcard_imports is mapped in the refreshed 3,105-entry inventory. Partial/deferred checks are now 440, down one from 441; there are no unreviewed rows. The candidate remains uninstalled, and broad release qualification remains separate. Installed ruleset 2026.10.280 is unchanged.