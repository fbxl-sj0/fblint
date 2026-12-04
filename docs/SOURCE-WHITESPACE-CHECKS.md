<!--
    Project: fb-linter physical source checks
    File: SOURCE-WHITESPACE-CHECKS.md
    Purpose: Define decoded trailing-whitespace and safe repair behavior.
    Responsibilities: Physical units, Unicode classes, source values and evidence.
    This file intentionally does NOT redefine native lexer token separators.
-->
# Physical trailing whitespace

FBL001 reports the first character of the actual trailing whitespace suffix
at a physical line's UTF-16 column, not its last byte. Byte sources, UTF-8
with/without BOM and BOM-declared UTF-16/32 in both byte orders share this
presentation policy. Blank lines are checked by the same proposition.
CR/LF/CRLF belong to physical line splitting, not the whitespace suffix.
Missing final termination remains the separate FBL-FMT-001 policy.

The character class is Unicode White_Space. Zero-width space, word joiner,
Mongolian vowel separator and an interior BOM are not in that class.
Unmarked undecodable legacy bytes occupy one column and are not reinterpreted
as Unicode scalars. Source NUL is not whitespace; its separate security
policy remains independent. Empty/BOM-only files are quiet.

The pass validates source range, declared encoding and the existing 64 MiB
and 250,000-line bounds before publication. A bounded array holds candidate
columns until the complete source unit passes validation, so malformed late
UTF-8 cannot leave successful early findings. Decoded cache text remains
separate from older byte consumers and semantic coordinates. Actual sites
consume their own normal suppressions, including post-scanner publication.
Only supplied physical files are checked; runtime AST values are not needed.

## Repair safety

Complete quoted literal contents before their closing quote are not physical
trailing whitespace. FBC can also accept an unterminated literal with a warning.
In that case apparent trailing spaces can be string data. The old ASCII
repair silently changed a tested string length from 4 to 1. Ruleset .082
preserves its original bytes and length 4.

ASCII space/tab repair therefore first requires unambiguous shared lexer
boundaries for the entire source unit. Unterminated or ambiguous literals,
unfinished block comments and unknown OPTION NOKEYWORD state decline this
repair. This is conservative advice, not a forced rewrite or invented compiler
error. REM with an identifier type suffix is not a comment keyword; the shared
lexer now preserves that native distinction, including REM$ in QB mode.
Other safe layout repairs retain their existing independent contracts.

Unicode-only tails are reported without expanding the byte repair pipeline.
Wide-source repair still refuses encoded NUL bytes with exit 2. Both fix and
dry-run tests require exact preserved bytes for these cases. Ordinary ASCII
whitespace outside a complete literal is still safely repaired without changing
the program's native string value.

## Upstream contracts

Ruff W291 and W293 use Unicode whitespace. Current Pylint C0303 deliberately
strips tab, vertical tab and ASCII space around CR/LF, excluding form feed;
the earlier rationale that Pylint requires every Unicode whitespace character
was incorrect. The shared native FBL001 is a documented presentation superset,
not a claim that all three upstream checks have identical character classes.
Python triple-quoted multiline strings and notebook units are not emulated.
FreeBASIC's accepted incomplete literal is protected by the native repair guard.

Primary sources are the [Ruff implementation](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pycodestyle/rules/trailing_whitespace.rs)
and [Pylint format checker](https://github.com/pylint-dev/pylint/blob/main/pylint/checkers/format.py).
The compiler's lexer/lex.bas hReadString and identifier suffix handling provide
the native source contract; native execution verifies the value, not a guess
from matching text.

## Evidence

test_source_whitespace.ps1 passes 108 cases: all 23 non-terminating White_Space
scalars on content and blank lines in six encodings, supplementary columns,
non-whitespace controls, suppression consumption, dense inputs, malformed late
declared UTF-8 atomic failure and source limits. Five native value executions
cover ordinary, escaped, raw and QB typed-REM incomplete literals, plus a
positive safe-repair control. prove_prior_whitespace_repair_082.ps1 separately
pins the old/current images and reproduces old value 1 versus guarded value 4.
One native executable slot is reused; owned scratch is removed after execution.
Broader regression and installed image evidence are recorded separately. There
is no claim of native Linux execution or a fresh full aggregate run.

<!-- end of SOURCE-WHITESPACE-CHECKS.md -->
