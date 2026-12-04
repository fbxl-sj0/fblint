<!-- Project: fb-linter; File: NON-ASCII-LITERAL-CHECKS.md -->

# Literal source spelling

`FBL-STR-019` is an opt-in ASCII spelling policy. It is off in every default
profile. Select it explicitly with `--select FBL-STR-019` or the `str` category.
Unicode literals are valid FreeBASIC, so this is review advice, not a language
error. It implements a conservative subset of
[Clippy non_ascii_literal](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/unicode.rs).

The check reports the opening of each actual quoted token containing a
non-ASCII source character. An ASCII escape such as `!"\u20AC"` does not warn.
Neither do comment text, inactive conditional branches, discarded continuation
tails, named-constant uses or an unused macro definition. FreeBASIC apostrophes
start comments; they are not character-literal delimiters.

The compiler selects the expression and its owning statement. The linter uses
native physical byte ranges, statement escape settings and current source
digests to inspect its spelling. It does not infer literal ownership from pool
names, decoded values, fixture names or identifiers. Adjacent quoted tokens
have separate sites, including mixed byte/wide lowering on Linux. Source sites
are physical, one-based UTF-16 columns, including after supplementary characters
and under `#line`. Byte, UTF-8 BOM, UTF-16 and UTF-32 source views are supported.

Line and next-line suppressions use the shared decoded source cache. Fix and
dry-run modes do not change literal bytes. No general escape rewrite is safe:
byte strings, wide strings, explicit raw prefixes and target encodings differ.

## Incomplete coverage

Consumed macro expansions can hide source literal tokens. QB `DATA` reads raw
values without ordinary expression ranges. The current producer cannot prove
complete literal coverage for either mode. Explicitly selected roots containing
them fail analysis with exit two and no findings from this rule, even if another
literal was already staged. This is deliberately broader than an individual
unsupported literal; it does not claim that all macro invocations contain one.

Unavailable, stale, malformed or incomplete native evidence also fails an
explicitly requested analysis. `--no-semantic` disables the check without a
lexical substitute. These gaps keep the upstream entry `partial`, not `mapped`.
Work, source-range and finding bounds prevent unbounded scans or publication.

`test_non_ascii_literals.ps1` checks independently specified sites, suppression
consumption, unchanged bytes, supported dialects/encodings/targets, native
acceptance and damaged receipts. Qualification results belong in
`UPSTREAM-AUDIT-101-QUALIFICATION.json`; source implementation alone is not a
passed gate. All fixture output bodies are compile-only. No FBC rebuild or
shared installation is part of this isolated audit batch.

<!-- end of NON-ASCII-LITERAL-CHECKS.md -->
