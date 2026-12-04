# Punctuation spacing

Ruleset 2026.10.096 adds three independent, explicitly selected presentation
preferences. Strict/style defaults, the existing `FBL018` and `FBL019` rules,
and source bytes are unchanged. There is no automatic fix.

- `FBL-FMT-018`: omit spaces/tabs immediately before a comma, semicolon or colon.
- `FBL-FMT-019`: use no more than one ASCII space immediately after a comma.
- `FBL-FMT-020`: do not use tabs in that immediate comma gap.

The counterparts are Ruff [E203](https://docs.astral.sh/ruff/rules/whitespace-before-punctuation/),
[E241](https://docs.astral.sh/ruff/rules/multiple-spaces-after-comma/) and
[E242](https://docs.astral.sh/ruff/rules/tab-after-comma/). The actual
[punctuation check](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pycodestyle/rules/logical_lines/extraneous_whitespace.rs)
and [comma checks](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pycodestyle/rules/logical_lines/space_around_operator.rs)
establish separate preferences, not one generic compiler-command predicate.

The old E203 exclusion was incorrect. Native commas separate declarations,
arguments, array dimensions, initializers and built-in statement operands;
semicolons and colons also have real presentation gaps. Python slice and
f-string exceptions do not justify excluding the whole FreeBASIC counterpart.

## Boundaries and scope

Before-punctuation advice excludes line-leading alignment and gaps whose
preceding code token is a comma, preserving the upstream comma exception for
native omitted operands. Literal and comment contents do not become tokens.
The independent comma rules still apply to that preceding comma's own gap.

A comma gap containing any tab belongs only to `FBL-FMT-020`, even if it also
contains several spaces. `FBL-FMT-019` reports only space-only gaps of at least
two characters. Neither rule reports zero spaces or demands a missing space.
Both classify trailing physical-line comma gaps. Padding before a native
comment or discarded continuation tail is excluded, and indentation on the
next physical line is not part of the preceding comma's gap.

The [delimiter consumer](DELIMITER-SPACING-CHECKS.md) now also owns these
punctuation policies, with distinct retained site kinds and predicates. It
reuses the existing lexer and bounded decoded source cache. Supplied inactive
code, written multiline macro bodies and assembly punctuation remain physical
presentation subjects; directive headers and their continued arguments are
excluded. It neither expands macros nor manufactures replacement-text gaps.

Compiler facts establish modern-fb quote and keyword state when available.
Otherwise ordinary literal boundaries must agree in both legacy escape modes.
Explicit `!` and `$` literals retain their own mode. Removed keywords, uncertain
macro OPTION modes and indirect legacy state fail analysis before publication.
All six source encodings retain actual physical UTF-16 columns under `#LINE`.
Each diagnostic uses the first gap character and normal located suppressions.

## Qualification

QB's unquoted DATA is not expression syntax. An independent native control
stores `left ( middle ) right ; value` verbatim, demonstrating that the old
delimiter consumer and new before-punctuation check could warn inside a value.
They now refuse atomically when raw DATA boundaries are unproved. Positive Q
and every CTX/OPT language record establish expression DATA in fb, fblite and
deprecated modes. Typed DATA identifiers do not imply that parser mode.

QB/unknown-dialect macros can manufacture DATA's opening keyword, so these
three sensitive policies also refuse that indirect mode without native raw-value
ranges. This is an explicit coverage gap, not a runtime defect or a guessed
rewrite. E201/E202 are reopened as partial and E203 remains partial until raw
values and real separators can be distinguished, including generated and
inactive writing. The independent comma preferences do not classify parentheses
or semicolons as operators inside those values.

The dedicated suite, affected fixed-image gate and pinned qualification receipt
are required before counting E241/E242 complete. They remove two deferred
entries; reopening E201/E202 adds two, and correcting E203's false exclusion
adds one partial entry. The honest candidate backlog becomes 816. A fresh full aggregate,
native Linux execution, installation and compiler changes are separate claims.

<!-- end of PUNCTUATION-SPACING-CHECKS.md -->
