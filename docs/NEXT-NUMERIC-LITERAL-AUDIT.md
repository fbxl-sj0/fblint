<!-- Project: fb-linter audit; File: NEXT-NUMERIC-LITERAL-AUDIT.md -->

# Next small numeric literal candidates

Historical preparation for .104. Clippy `mixed_case_hex_literals` and
`zero_prefixed_literal` remain partial mappings to FBL-STYLE-003 and
FBL-STYLE-005. The physical spelling implementation and the specific remaining
producer gap are recorded in [numeric spelling checks](NUMERIC-SPELLING-CHECKS.md).
No upstream completion is claimed by that implementation.

Read the primary [dispatch](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/misc_early/mod.rs),
[hex check](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/misc_early/mixed_case_hex_literals.rs)
and [zero-prefix check](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/misc_early/zero_prefixed_literal.rs)
before changing either reader. Integer literal expressions are selected, external
macro expansions are excluded, and local macro spelling can still participate.
The zero-prefix dispatch excludes actual zero values and nondecimal radix forms.
The hex check excludes suffix text from digit-case decisions.

The existing hex reader is `StyleCheckMixedCaseHexLiterals()` in
src/fb_linter_style_rules.bi. The existing leading-zero call is in
src/fb_linter_comprehensive_rules.bi and skips all preprocessing, macros and ASM.
Its regression controls include explicit compiler-less analysis. Inspect the
current reader and native numeric-suffix macro support before choosing a change;
do not silently equate a source mask or compiler-folded value with a literal.

Start with native original literal E/LOC ownership, unowned preprocessing
expressions, suffix boundaries, actual zero values, named-constant uses and
local macro origins. Cover root/header ownership, continued syntax, all dialects,
six encodings and physical #line. FreeBASIC uses &H/&O/&B and has no Rust digit
separator syntax. Numeric labels, quoted text and instruction operands are not
automatically language literal expressions.

Reuse proven decoding and macro provenance helpers where their contracts fit.
If macro spelling cannot be reconstructed reliably, keep the mapping partial
and record the precise missing fact instead of declaring a blanket macro skip
complete. Preserve documented default/explicit/compiler-less behavior deliberately.
The .103 preprocessor policy is qualified separately. Continue with the pinned
E: compiler while the other task owns FBC; no compiler edit is authorized here.

<!-- end of NEXT-NUMERIC-LITERAL-AUDIT.md -->
