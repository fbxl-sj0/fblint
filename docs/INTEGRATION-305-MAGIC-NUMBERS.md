<!--
    Project: fb-linter source integration
    File: INTEGRATION-305-MAGIC-NUMBERS.md
    Purpose: Record the broader compiler-owned literal scope of FBL-NUM-009.
    Responsibilities: Describe inputs, preserved comparison behavior and gaps.
    This file intentionally does NOT contain: Behavior qualification or release promotion.
-->

# Magic number literals in source expressions, ruleset `.305`

Ruleset `.305` extends `FBL-NUM-009` beyond direct built-in comparisons. The
same explicit rule now reviews compiler-counted integer and floating literals
in source expressions, variable initializers, call inputs, loop clauses and
array bounds. Exact compiler values, original token ownership and configured
value/type exemptions remain the basis for advice.

The existing comparison path remains active, including its two-direct-literal
exemption and byte/wide string comparison policy. Ordinary `Const` declarations,
enum members, static-required initializers and compiler-marked unevaluated
inputs are excluded. Scalar macro values remain named values; macro-body
expression literals require a matching source operator or statement origin.
Pasted, generated or otherwise unlocated tokens are quiet. No automatic rewrite
is offered.

The rule requires a complete current compiler model, counted numeric literal
closure, literal token origin receipts, expression provenance and complete
statement contexts. Source files are verified before findings publish. Bounded
scratch indexes and pending findings refuse selected analysis rather than
publish partial advice.

VS Code receives the expanded findings through its existing Diagnostics API
with `FBL-NUM-009` as `Diagnostic.code`. Explain Inspection and Browse Inspection
Rules retain the rule guidance; CLI JSONL and `--list-rules` remain available to
editor agents. No extension code or VSIX changes are needed.

The two Clang-Tidy mappings, Pylint `R2004` and Ruff `PLR2004` remain partial.
The native settings/defaults and language differ, scalar macro definitions and
some generated-token paths remain outside the check, and no behavior fixture or
whole-tree qualification is claimed. The upstream comparison target is
[readability-magic-numbers](https://clang.llvm.org/extra/clang-tidy/checks/readability/magic-numbers.html);
`cppcoreguidelines-avoid-magic-numbers` is its Clang-Tidy alias. Both
dispositions remain partial.

The `.305` Linux candidate is separate from the `.292` default; packaged
Windows commands remain `.280`. Candidate
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_305` has SHA-256
`df29d6a1265badedb8a66ea71d9ed12ece002483f0349520e0a113b035dd3fe0`; it reports
ruleset `2026.12.305` and 886 rule IDs. FBC 1.20.6-1 is at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`.

<!-- end of INTEGRATION-305-MAGIC-NUMBERS.md -->
