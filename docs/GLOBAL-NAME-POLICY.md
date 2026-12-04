<!--
Project: fb-linter
File: GLOBAL-NAME-POLICY.md
Purpose: Describe the optional module-variable naming convention.
Responsibilities: Accepted ownership, original spelling, allowances and limitations.
This file intentionally does NOT impose Python conventions on FreeBASIC projects.
-->

# Module-variable naming policy

`FBL-NAME-012` implements the useful FreeBASIC behavior of Ruff N816. It is
selection-only. Existing strict, portable and style profiles do not silently
change a project's naming convention.

```powershell
.\fb_linter_easy_candidate.exe --select FBL-NAME-012 --require-semantic `
    --compiler C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-audit-global-names.exe project.bas
```

The check uses accepted variable declaration spellings and the compiler's real
symbol owners. Namespace storage and the real module procedure's storage count
as global. Procedure locals, parameters, type fields, constants, explicit SCOPE
storage and scoped FOR counters do not. Scope is not inferred from indentation,
the spelling of a procedure, or whether a line contains DIM.

A name is mixed case when it starts with a lowercase letter and contains an
uppercase letter later. Exactly one leading underscore is ignored, matching
the upstream predicate. Thus `mixedCase` and `_privateCase` are advised;
`lower_case`, `PascalCase`, `UPPER_CASE` and `__privateCase` are not. A BASIC
type suffix is not part of the accepted name.
The compiler's 128-character accepted identifier limit is respected. A longer
token is checked using its verified accepted prefix; an uppercase character
discarded by the compiler cannot turn the accepted name into mixed case.

DIM, SHARED, STATIC, COMMON, EXTERN, inferred VAR, implicit legacy storage and
new REDIM declarations use the same accepted parser facts. Resizing existing
storage and later references do not invent additional declarations. Distinct
declaration/definition occurrences remain distinct. Inactive source is quiet.

The compiler retains original case before symbol canonicalization, including
macro literals, arguments and token-pasted names. Ordinary findings use the
physical identifier. Expanded declarations use their verified invocation
anchor, not an invented editable identifier. Includes and `#Line` retain
physical source identities and UTF-16 editor columns. Quiet ordinary spellings
are also checked against verified source bytes before findings are published.

`--allowed-names` supplies case-insensitive exact exemptions;
`--allowed-name-patterns` supplies the existing case-insensitive, initial-match
POSIX extended patterns. Both can be set in project configuration. The
FreeBASIC adaptation uses these shared settings instead of Ruff's Python
ignore-name globs and Python unittest default exemptions. FreeBASIC has no
runtime named-tuple class factory binding to exempt: type names are different
compiler symbol classes and already excluded. Normal source-local suppression
is supported. There is no automatic API rename.

The check requires full native models with capability 102,
`variable-declaration-spellings`, including macro provenance. Compact,
binding-only and expression-only models advertise it as unavailable.
Every available module has an exact accepted
occurrence count, even when zero. Readers also require spellings for accepted
globals and match every physical declaration binding and generated declaration
origin. Missing facts, stale sources and contradictory coordinates cause an
explicit analysis failure; they do not enable a textual fallback. Explicit
`--no-semantic` disables the semantic check. Older producers remain usable for
unrelated rules, but cannot claim this policy was checked.

The reference implementation is pinned to Ruff commit
[`874539b0b411239b07743a6bac2092e283227f02`](https://github.com/astral-sh/ruff/blob/874539b0b411239b07743a6bac2092e283227f02/crates/ruff_linter/src/rules/pep8_naming/rules/mixed_case_variable_in_global_scope.rs),
with the predicate in its
[`helpers.rs`](https://github.com/astral-sh/ruff/blob/874539b0b411239b07743a6bac2092e283227f02/crates/ruff_linter/src/rules/pep8_naming/helpers.rs).
Focused gates are `test_global_name_policy.ps1` and
`audit-tools/qualify-global-name-facts.ps1`. Native Linux frontend/backend
emission equality is not a claim that the resulting program ran on Linux.

<!-- end of GLOBAL-NAME-POLICY.md -->
