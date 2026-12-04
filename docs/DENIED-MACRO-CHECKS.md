<!--
    Project: fb-linter configured macro policy
    File: DENIED-MACRO-CHECKS.md
    Purpose: Explain actual expansion checks and the compiler's macro identity rules.
    Responsibilities: Configuration, physical anchors, limits and tested controls.
    This file intentionally does NOT promise macro replacement or replay callbacks.
-->
# Configured macro policy

FBL-PP-004 is enabled by the style profile or explicit selection, and is inert
when `disallowed-macros` is empty. The CLI option is `--disallowed-macros`.
Configuration uses the same bounded entry syntax as the API policies:

```toml
[tool.fblint]
disallowed-macros = "OldMacro|Use a constant.|ReviewedValue;OptionalMacro|||allow-invalid"
```

Entries are separated by semicolons. The optional fields are reason,
replacement advice and `allow-invalid`. CLI values replace file settings;
an empty value or literal `;` clears the list. Each list permits 128 entries,
16,384 total characters and paths up to 1,024 characters. Invalid components,
controls, duplicates, empty entries and unknown fourth fields fail configuration.
No automatic replacement is offered.

FreeBASIC macros use the global hash even inside a Namespace block. Configure
the canonical name, not `Namespace.Macro`. Omit any source type suffix:
`Name$` has compiler identity `NAME`. Names are case-insensitive, while reasons
and replacement text retain their case. A configured name must be declared in
the accepted root unless `allow-invalid` explicitly permits its absence.
This is not a whole-workspace symbol lookup.

## Evidence and reporting

Complete T snapshots identify declarations, including builtins never expanded.
MD records preserve definitions and redefinition history, and must agree with
their actual compiler symbols. A declaration alone does not warn.

Only a selected MI attempt with a completed ME `expanded` outcome establishes
an active use. Inactive branches and function-like names that are not invoked
stay quiet. Empty output is still a completed expansion. The linter does not
evaluate arguments or execute stateful callbacks again.

Direct names use their mapped physical spans. Nested replacement/callback uses
report at the nearest physical invocation name, with the actual selected macro
identity in the message. Repeated same-policy uses at one anchor are deduplicated.
Macros in physical arguments keep their own sites. FreeBASIC expands arguments
before stringification; a quoted result does not erase the preceding expansion.
Logical `#Line` names do not replace the physical file used for reporting.

All FILE revisions are checked before the staged family is published. Missing
required capabilities or source anchors, changed files, inconsistent identities
and exhausted work limits produce analysis failure with no partial macro findings.
The consumer shares the API-policy limits: 4,096 source files, 64 MiB and an
8,000,000-unit work budget. Full schema-27 macro-expansion capability is required.
No further FBC change or rebuild was needed after the .065 producer qualification.

## Tests and remaining boundaries

The focused runner has 55 cases, split into 28 core and 27 boundaries. Independent
markers include both the physical token and selected policy identity, including
two different expansions on one stringification line. Tests cover nested/repeated
and empty expansions, token pasting, callbacks, conditionals, unused builtins,
redefinitions, suffixed source names, all four dialects, six encodings, Windows
and Linux models, suppression, renaming, configuration precedence/limits and
unavailable or damaged genuine exports.

The affected gate and installed smoke are recorded separately in the installation
receipt. Linux and Win32 builds are frontend-only checks. Rust-specific derive,
attribute and namespace forms are not invented for FreeBASIC.

The upstream policy is
[Clippy disallowed_macros](https://rust-lang.github.io/rust-clippy/stable/index.html#disallowed_macros).

<!-- end of DENIED-MACRO-CHECKS.md -->
