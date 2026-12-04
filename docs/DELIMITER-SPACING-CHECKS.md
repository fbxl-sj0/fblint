# Delimiter spacing

Ruleset 2026.10.095 adds two independent, explicitly selected presentation
policies. Neither changes the strict/style defaults or offers an automatic fix.

- `FBL-FMT-016`: omit spaces or tabs immediately after an opening delimiter.
- `FBL-FMT-017`: omit spaces or tabs immediately before a closing delimiter.

The native delimiters are parentheses, square index brackets and initializer
braces. Calls, array subscripts, pointer/string indexing, overloaded indexing,
grouping, array descriptors and positional initializers use the same preference.
This is not a claim about runtime values or whether a call uses an array.

The counterparts are Ruff [E201](https://docs.astral.sh/ruff/rules/whitespace-after-open-bracket/)
and [E202](https://docs.astral.sh/ruff/rules/whitespace-before-close-bracket/).
Their [implementation](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pycodestyle/rules/logical_lines/extraneous_whitespace.rs)
checks delimiter tokens, not the meaning of a call. Its closing-delimiter comma
exception is retained for native trailing initializer commas. Python slices and
interpolated strings are not imported into FreeBASIC.

## Boundaries and scope

The existing source lexer owns literal and nested-comment boundaries. An
optional continuation mode follows the native lexer's lone underscore and
`_##` distinction; every discarded tail character is masked, including quotes,
extra underscores and apparent block openers. Existing consumers retain their
original default behavior. Opening whitespace before a continuation or comment
does not trigger the rule. Closing indentation on a continued line is alignment,
not an inline gap.

The policy checks physical code in supplied files, including inactive code,
written multiline macro bodies and assembly punctuation. Directive headers and
continued directive arguments have different preprocessor grammar and are not
ordinary code presentation. Includes are checked independently when supplied.
The rule does not expand macros or report manufactured replacement whitespace.

Compiler facts prove modern-fb quote/keyword state when available. Without that
proof, ordinary quote boundaries must agree in both legacy escape modes;
explicit `!` and `$` prefixes retain their own mode. Removed keywords, uncertain
macro-supplied OPTION modes, indirect legacy include state and CMDLINE changes
are refused, not guessed from replacement text. This lexical policy also works
without semantic analysis when its boundaries are unambiguous.

Byte/UTF-8 and BOM-declared UTF-16/32 in both byte orders retain physical UTF-16
columns under `#LINE`. Each gap reports its first whitespace character and uses
the normal located suppression consumer. Source, lexical work and retained-site
limits are checked before publishing any findings. A malformed late line cannot
leave an apparently successful early result. Fix and dry-run preserve bytes.

## Qualification

The .096 native QB DATA counterexample reopens both delimiter counterparts as
partial: unquoted DATA can store parentheses and semicolons as literal text.
The consumer now refuses unproved raw DATA mode before publishing any advice.
Native Q and every CTX/OPT language record prove expression DATA for fb, fblite
and deprecated modes; typed DATA identifiers stay ordinary identifiers. Exact
QB raw-value/separator ownership, including generated and inactive writing,
still needs implementation. See [punctuation spacing](PUNCTUATION-SPACING-CHECKS.md).

Implementation alone does not complete either inventory entry. The dedicated
suite and affected fixed-image gate must pass, and the qualification receipt
must pin the production inputs and evidence. Native Linux execution, a fresh
full aggregate run, installation and compiler changes are separate claims.

<!-- end of DELIMITER-SPACING-CHECKS.md -->
