<!--
    Project: fb-linter conditional initialization integration
    File: INTEGRATION-299-CONDITIONAL-INITIALIZATION.md
    Purpose: Record the source integration of explicit conditional defaults.
    Responsibilities: Rule identity, shared flow, compiler contract and qualification boundary.
    This file intentionally does NOT claim a focused behavior or whole-tree pass.
-->

# Conditional initialization, ruleset `.299`

Ruleset `.299` connects the retained initialized-declaration analysis to the
existing late-initialization pass. `FBL-DECL-034` continues to review
uninitialized locals whose first use assigns them; the conditional-default
check uses the distinct `FBL-DECL-039` ID because `FBL-DECL-035` already belongs
to forward-declaration namespace advice.

`FBL-DECL-039` reviews a source-local explicit `DIM` or inferred `VAR` default
followed immediately by an `IF` whose nonempty arms assign that local.
Implicit and empty `ELSE` paths retain the original default. Only the last
declarator in a grouped declaration can qualify. The existing compiler-owned
checks retain branch ownership, destination identity, default evaluation,
type conversion, macro-hidden reads, cleanup and alias constraints. The rule
provides advice only; it does not rewrite the declaration as `IIF`.

The check requires the full compiler model, `inferred-initializer-targets`,
complete declaration/assignment/IF inputs and original macro reference facts.
Missing capabilities or inconsistent inferred targets refuse publication
atomically. The compiler already exports the inferred source assignment pair;
no new compiler patch or runtime dependency is required.

The rule is available through `--list-rules` and `--explain FBL-DECL-039`.
VS Code exposes it through the existing Diagnostics and explanation interfaces.
There is no Quick Fix or automatic source edit.

The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_299`, built with FBC
1.20.5-2 and GCC 15.2.0. Its SHA-256 is
`9F28D62A82712DE6D601D6E2CA4E59E830D50664F2525C0C95D32575CD7B0A96`.
`--version`, `--list-rules` (882 IDs), `--explain FBL-DECL-039` and the JSONL,
explanation and repair options used by the VS Code extension were checked. The
usual Linux `fb_linter` remains `.292`; packaged Windows executables remain
`.280`. No focused behavior fixture, whole-tree suite, Windows executable or
release promotion is claimed here, so the `useless_let_if_seq` row remains
partial.

The original private evidence is retained in
[`UPSTREAM-CONDITIONAL-INIT-HANDOFF.md`](UPSTREAM-CONDITIONAL-INIT-HANDOFF.md).

<!-- end of INTEGRATION-299-CONDITIONAL-INITIALIZATION.md -->
