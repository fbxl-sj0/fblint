<!--
    Project: fb-linter source integration
    File: INTEGRATION-302-INC-006-EXPLANATION.md
    Purpose: Record the precise explanation added for FBL-INC-006.
    Responsibilities: State the existing diagnostic scope and VS Code/agent interface.
    Does not contain: New findings, behavior qualification or release promotion.
-->

# FBL-INC-006 explanation, ruleset `.302`

Ruleset `.302` replaces the generic family text shown by `--explain FBL-INC-006`
and in generated `docs/RULES.md` with the actual policy boundary. The existing check reports source-owned,
mutable `DIM SHARED` or `COMMON SHARED` definitions in guarded public `.bi` and
`.inc` files. It excludes ordinary module globals, `EXTERN` declarations and
aliases to other global storage. It suggests keeping mutable storage in one
implementation module and offers no automatic rewrite.

The diagnostic ID, provider, eligibility, findings and inventory disposition
are unchanged. This improves the rule details returned through VS Code's
Explain Inspection and Browse Inspection Rules views and the CLI used by
agents with `--explain`. Standard Diagnostics, JSONL output, the 885-ID
catalog and the compiler context contract remain unchanged.

The Linux development candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_302`, SHA-256
`f22ee46bec009c21040c3691d3588f37f3b626ff003c1db87eb8bbb70d82ab89`.
Its version, 885 rule IDs, `--explain FBL-INC-006`, the retained
`FBL-BOOL-009` WITH explanation and CLI options were checked. The generator
recreated `docs/RULES.md`, and `generate_rule_catalog.ps1 -Check` passed. No
behavior fixture, whole-tree suite or release promotion is claimed.
`cppcoreguidelines-avoid-non-const-global-variables` remains partial because
ordinary module globals and aliases are outside the existing rule.

<!-- end of INTEGRATION-302-INC-006-EXPLANATION.md -->
