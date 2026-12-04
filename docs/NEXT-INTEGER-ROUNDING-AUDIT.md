<!-- Project: fb-linter audit; File: NEXT-INTEGER-ROUNDING-AUDIT.md -->

# Integer-input rounding candidate

Preparation only. Ruff RUF057 remains deferred. Its
[primary implementation](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/ruff/rules/unnecessary_round.rs)
checks actual built-in `round` calls with integer-typed inputs and suitable
digit arguments, including inferred integer bindings. FBL-NUM-041 checks
direct floating literals instead, so it does not implement this proposition.

`probe_integer_rounding_106.ps1` accepted eight dialect/target controls using
the pinned compiler. Every model contains eighteen physical `floor`/`truncate`
EX operations. Direct integer literals, variables, integer-returning calls,
arithmetic, grouping, negation, named constants and integer conversions retain
actual operand identities and NT value types. These facts can support a
separate integer-input consumer without guessing from names or fixture text.

There is an important type restriction: a Long variable can become Integer
after `Int` or `Fix`, even when both occupy four bytes. Exact dtype and subtype,
not just width or membership in the integer domain, must establish that removing
the wrapper preserves type. An integer-returning call or computed operand must
remain evaluated. No automatic rewrite should discard its effects.

The E wire record uses field 13 for the referenced symbol and field 14 for the
subtype. The native variable and procedure records confirm this independently.
The projection script reindexes the accepted models with corrected labels
without compiling them again. Do not confuse a source symbol identity with a
numeric subtype or reject a runtime operand merely because it has a symbol.

Macro operands and whole macro-generated calls still lack complete EX child
ownership. Inspect their existing E/MR/MI facts before deciding what can be
proved, and keep any remaining gap explicit. Do not scan replacement strings
and call that native operation ownership.

The probe source passed the installed linter without semantic replay or
findings. It is not a product regression test or a qualified implementation.
This preparation does not change FBC, rebuild a linter, install tools or
complete an inventory entry. The separate task still owns FBC and shared paths.

<!-- end of NEXT-INTEGER-ROUNDING-AUDIT.md -->
