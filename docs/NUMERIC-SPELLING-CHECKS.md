<!-- Project: fb-linter; File: NUMERIC-SPELLING-CHECKS.md -->

# Numeric literal spelling

FBL-STYLE-003 checks mixed uppercase/lowercase hexadecimal digits.
FBL-STYLE-005 checks padded nonzero decimal integers. `0000` is not a finding.
Both are advisory style/explicit-selection checks and offer no automatic edit.

The compiler-backed reader selects integer E/C expressions and verifies their
complete token ranges against current FILE/SRC/LOC bytes. It checks every owned
literal, not just the first match on a line. Active `#If` and `#Assert` operands,
continued statements, physical `#Line` mappings and included files participate.
Named-constant uses and folded composite values are not literal spelling.
Prefix/suffix case does not contribute to hexadecimal digit case. Floating,
binary/octal/hexadecimal values do not establish decimal padding.

Decoded byte/UTF-8 and BOM-declared UTF-16/32 source use physical UTF-16 columns.
Fresh file hashes, bounds, work limits and atomic publication protect findings.
The existing limited physical-line checks remain when semantics are disabled or
unavailable. Their padding check now also excludes all-zero digits. Default strict
review remains quiet for these two rules.

## Remaining native evidence gap

The [upstream dispatch](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/misc_early/mod.rs)
excludes external macros, not all local macros. The
[hex check](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/misc_early/mixed_case_hex_literals.rs)
and [padding check](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/misc_early/zero_prefixed_literal.rs)
therefore remain **partial** FreeBASIC mappings.

The pinned producer emits no E identities for the unsuffixed object replacement,
argument wrapper, token paste or multiline macro controls in
`numeric_spelling_probe_104.bas`. MI/ME/MS retain expansion spelling but do not
identify consumed numeric expressions. A replacement can instead become a
quoted value, raw DATA or instruction text. Scanning it is not equivalent to
compiler-owned expression parsing. Existing parsed-numeric-suffix receipts only
cover suffixed tokens, and cannot close this unsuffixed-literal gap.

The required producer extension is an observation for each actually consumed
numeric token: original spelling, actual integer/float type and value, invocation
identity plus replacement-unit interval, physical origin when available and
an explicit coverage capability. It must observe the existing lexer/parser, not
rerun macros or callbacks. QB raw DATA has no numeric E identities either and is
not claimed as expression coverage. FBC is unchanged in this batch because
another task owns it.

Windows and Linux coverage is frontend-only. No shared installation, complete
macro coverage or native Linux execution is claimed.

Full style review of the macro/ASM regression fixture triggers the existing
Boolean-replay refusal: `compiler Boolean expansion changed the parsed program`.
The unchanged installed .086 binary reproduces it with the same pinned compiler.
The numeric suite tests full-profile defaults on a separate simple accepted
source and tests the macro-heavy cases with focused numeric selection. This
batch does not repair or claim successful full-profile review of that fixture.

<!-- end of NUMERIC-SPELLING-CHECKS.md -->
