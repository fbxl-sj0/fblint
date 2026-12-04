<!--
    Project: fb-linter option-default advice
    File: OPTION-BASE-CHECKS.md
    Purpose: State the exact compiler-backed non-zero default policy.
    Responsibilities: Actual values, source sites, compatibility and limits.
    This file intentionally does NOT claim that non-zero indexing is a defect.
-->
# OPTION BASE advice

FBL-OPT-004 reviews each compiler-accepted non-zero OPTION BASE directive.
The useful analogue of Rubberduck's pinned
[OptionBase inspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/OptionBaseInspection.cs)
checks the directive itself. An array need not use that default before the
advice applies. This remains a warning about making default bounds explicit,
not proof of an indexing error. There is no automatic rewrite.

The check uses actual deprecated, fblite or qb grammar and dialect contexts.
FreeBASIC accepts values above one, unlike VBA. It also consumes a numeric
literal through its existing CLng text conversion: `1.5` commits Base 1 and
`0.5` commits Base 0. The linter reads the value the compiler consumed rather
than interpreting a numeric expression, rounding a floating constant, or
assuming that a hexadecimal token has the value suggested by its spelling.
Zero defaults, inactive directives and uninvoked macro definitions stay quiet.

## Evidence and locations

The schema-27 extension uses existing extensible OPT keys and LOC roles.
For each parsed OPTION, a committed context carries
`language-default / option-statement-<ST identity>`: 1 for the BASE parser
route, 0 for another OPTION route. A BASE occurrence also carries
`base-statement-<ST identity>` with the actual consumed value. Its regular
context Base must agree. ST's entry context describes the configuration
before the declaration, not the newly committed value. Repeated directives
must remain separate even when no setting changes.

The `option-base-occurrences` capability makes membership complete. Missing,
duplicate, misplaced or inconsistent receipts cannot erase wanted sites and
produce partial clean output. Actual parsed STE endings and canonical keyword
identities are checked independently of the scalar value.

Direct keywords use `LOC statement / opening-token`. A macro in an operand
can invalidate the whole statement range without invalidating the written
OPTION token. Macro-generated keywords instead use the actual MR ancestry
and fresh physical macro invocation, not an invented expanded token range.
Included and logically remapped source retain physical FILE/SRC coordinates.
The original source revisions are checked before any findings are published.

## Limits and compatibility

The consumer uses bounded work, a 250,000-statement limit, 4096 source files
and 64 MiB of verified source. Source prefix checks support UTF-8 and both
byte orders of UTF-16/UTF-32. The compiler retains ordinary parsing, option
defaults and generated code; the sidecar does not replace the parser.

An older compiler lacking the new optional capabilities remains usable for
other checks. Optional OPTION BASE analysis stays quiet; explicitly requested
or required analysis fails operationally instead of using a local fallback.
--no-semantic disables this policy. Existing schema-27 clients can ignore the
new OPT keys, CAP features and LOC role. No schema or AST-code bump is needed.

test_option_base.ps1 covers independent sites, no-array policy controls,
repeated defaults, operand/keyword/nested macros, suppression, encoding,
dialect changes, Windows/Linux frontends and mutated genuine exports.
The original three proposed tests share their assertions with its focused
option_base section. Native bounds execute on Windows; Linux model checks
do not imply native Linux execution.

<!-- end of OPTION-BASE-CHECKS.md -->
