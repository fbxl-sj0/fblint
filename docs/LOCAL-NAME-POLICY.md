<!--
Project: fb-linter
File: LOCAL-NAME-POLICY.md
Purpose: Describe the explicitly selected lowercase-local-variable convention.
Responsibilities: Accepted spelling, native ownership, allowances and proof limits.
This file intentionally does NOT impose Python naming on FreeBASIC projects.
-->

# Procedure-local naming policy

`FBL-NAME-013` implements the useful FreeBASIC behavior of Ruff N806. Select it
explicitly; the strict, portable and style profiles preserve existing naming.

```powershell
.\fb_linter_easy_candidate.exe --select FBL-NAME-013 --require-semantic `
    --compiler C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-audit-global-names.exe src
```

The rule advises accepted local variable declarations containing any uppercase
ASCII letter. `PascalCase`, `mixedCase`, `UPPER_CASE`, `_hiddenCase` and
`__doubleCase` warn. Lowercase names, underscores and digits are permitted,
including `_` and `_123`. FreeBASIC identifiers are ASCII regardless of the
source file's encoding. BASIC type suffixes are not part of the accepted name.

Current compiler snapshots identify the variable's actual lexical owner.
Nested SCOPE and FOR owners are followed to the real procedure, not inferred
from indentation, line ranges or a routine's name. Ordinary methods, functions
and SUB bodies use the same native procedure class. The compiler's module
procedure flag distinguishes module-level scopes and counters from locals.
Parameters and their body variables, constants, fields, shared/module storage,
hidden array descriptors, temporary values and function-result storage are
different naming categories and are excluded.

DIM, STATIC, inferred VAR, new REDIM storage, declared FOR counters and legacy
implicit declarations retain the actual accepted case. Resizing existing
arrays and later references do not invent new declarations. In FreeBASIC this
is a declaration convention, not a ban on case-insensitive spelling variations
in later uses. Inactive source and strings containing declaration-like text
are not declarations. SHARED declarations inside procedures are invalid
FreeBASIC, not evidence of local or global storage.

The compiler's original spelling capability 102 already covers these inputs.
No compiler change is required for this policy. Macro literal, argument and
token-pasted declarations use verified invocation anchors. Ordinary names use
their verified physical identifiers. Included declarations and logical #Line
remapping preserve actual source identities and UTF-16 editor columns. The
128-character accepted identifier limit is honored, including truncation: an
uppercase tail discarded by the compiler does not make the accepted name bad.

Complete module occurrence counts, a spelling for every eligible local and
matching physical/generated declaration occurrences are required. Quiet names
are also checked against current source bytes. Missing or contradictory
receipts, stale files, unavailable capabilities and broken scope owners fail
operationally before any naming findings are published. Reduced models and
older producers without the spelling capability cannot claim a clean result.
Owner walks, receipt indexing, source verification and publication are bounded.

`--allowed-names` supplies the existing case-insensitive exact exemptions;
`--allowed-name-patterns` supplies case-insensitive, initial-match POSIX extended
patterns. Configuration can select the rule and provide both allowances.
Normal rule-specific suppression, ignore settings and warning exit policy
apply. No automatic rename is offered and `--fix` does not modify identifiers.

The primary upstream implementation is Ruff commit
[`874539b0b411239b07743a6bac2092e283227f02`](https://github.com/astral-sh/ruff/blob/874539b0b411239b07743a6bac2092e283227f02/crates/ruff_linter/src/rules/pep8_naming/rules/non_lowercase_variable_in_function.rs).
Its ASCII lowercase helper rejects uppercase letters but permits uncased
characters. The FreeBASIC adaptation uses actual accepted declarations and
the shared exact/POSIX allowances rather than Python ignore-name globs and
unittest default names. Python named-tuple, typed-dictionary, type-variable,
type-alias factory and Django import bindings have no local variable equivalent
here: actual FreeBASIC type/import identities are separate symbol categories.

The focused controller checks actual models, all four dialects, original case,
macro inputs, scopes, counters, implicit and suffixed declarations, includes,
six encodings, line endings, physical remapping, allowance/configuration,
suppression, non-writing fixes and ordered one/four-worker output. Damaged
models also remove quiet declarations while repairing the generic counts,
remove complete current snapshots, forge case and introduce a scope cycle.
The independent Python reader checks local ownership and physical spelling
separately. Win64/Linux frontend models cover GCC and gas64 and compare full
semantic emission with semantic-off emission. That is not native Linux runtime
execution or whole-tree release qualification. Exact image hashes and later
unowned source changes remain separate in the qualification receipt.

<!-- end of LOCAL-NAME-POLICY.md -->
