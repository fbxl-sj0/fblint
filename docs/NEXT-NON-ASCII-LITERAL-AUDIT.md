<!-- Project: fb-linter upstream audit; File: NEXT-NON-ASCII-LITERAL-AUDIT.md -->

# Next literal policy candidate

Historical preparation for .101. The implementation now lives in
`src/fb_linter_non_ascii_literals.bi`, with its supported scope and remaining
macro/raw-DATA gaps in `NON-ASCII-LITERAL-CHECKS.md`. The staged upstream mapping
is partial, not completed. Qualification is tracked separately; the original
design evidence below is retained as preparation, not a passed test receipt.

The [current upstream implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/unicode.rs)
is an allow-by-default restriction on actual string/character literal source
spelling. It reads the source snippet, not just the decoded literal value.
An ASCII escape for a non-ASCII value does not trigger it. Raw literal advice
does not pretend that changing the raw prefix is a safe automatic edit.

The existing inventory reason is too broad: the absence of an ASCII-only
repository policy does not make an explicitly selected restriction useless.
FreeBASIC supports Unicode source and wide/dynamic text. Keep the default
unchanged and provide a real opt-in portability policy if native source
ownership can be established accurately. FreeBASIC has no Rust character
literal syntax; apostrophes are comments, not character delimiters.

Do not reuse the older string-concatenation consumer as a complete solution.
`fb_linter_string_literal_rules.bi` explicitly excludes non-ASCII lines, wide
source encodings, macro/conditional bodies and assembly. Its retained literal
spans are useful evidence to inspect, not permission to remove those guards
without native proof. Source spelling, compiler-decoded values and immutable
pool lengths answer different questions.

Next checks: inspect actual E/LOC/source-token receipts for quoted literals,
named constants, folded joins, active/inactive macros, includes, #line, DATA
and assembly. Prove physical decoded boundaries across all six encodings,
escape/raw prefixes, doubled quotes and supplementary characters. Warn only
on actual non-ASCII literal source characters; do not infer character literals
from comments, normalize text implicitly or replace literal bytes by guesswork.
Preserve the default, suppression/configuration conventions and atomic refusal
when explicitly requested native evidence is unavailable.

Before implementing a shared native mask/type consumer, obtain compile-only
controls for every supported dialect and both Windows/Linux target widths.
The empty-output audit found real QB-specific mask and intrinsic differences;
those are cheaper to establish before the first linter rebuild.

FBC is owned by the concurrent task. Continue with the pinned E: compiler,
the single candidate slot and bounded E: scratch. No shared installation or
compiler change is part of this preparation.

<!-- end of NEXT-NON-ASCII-LITERAL-AUDIT.md -->
