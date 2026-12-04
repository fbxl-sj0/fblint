<!-- Project: fb-linter upstream audit; File: NEXT-EMPTY-OUTPUT-AUDIT.md -->

# Next related output audit

Historical .099 preparation. FBL-IO-019 was subsequently improved and
qualified in [.100](UPSTREAM-AUDIT-100-QUALIFICATION.json). The native check,
QB mask behavior and no-rewrite limits are documented in
[EMPTY-OUTPUT-CHECKS.md](EMPTY-OUTPUT-CHECKS.md). The notes below retain the
original evidence and questions; they are not the current completion status.

At preparation time, FBL-IO-019 had not been improved or newly qualified here.
The .098 inventory keeps Clippy `println_empty_string` partial: its existing
helper recognizes only a standalone ASCII-line empty literal.

The accepted, compile-only `empty_output_native_probe_099.bas` model contains
compiler-decoded empty byte values on actual expression owners, including
parenthesized and conditional forms. The literal expressions and lowered
PRINT values share a compiler-owned immutable string-pool symbol. A macro
invocation has native statement-origin receipts but no direct expression-value
receipt in this probe. Reuse through literal identity needs explicit proof
and counterexamples, not an assumption that every compiler variable is constant.
The mutable String initialized to empty and runtime String() result must stay
unknown without value-flow evidence. No output body was executed.

The [upstream consumer](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/write/empty_string.rs)
checks the resolved macro's literal-newline format template. The enclosing
[write pass](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/write/mod.rs)
distinguishes println/eprintln from writeln. FreeBASIC PRINT emits a newline
only when its runtime mask selects it; a trailing semicolon is an important
negative control. File output also needs native review before accepting the
current writeln_empty_string exclusion, which incorrectly assumes there can
be no meaningful empty-output analogue at all.

Next: prove actual value/argument identity, final newline flags, complete
statement output, pool immutability, file syntax, macro origins and no-op
fix behavior before replacing the old source-line approximation. Both upstream
entries remain unchanged in the .099 inventory. The native preparation source
passed installed-linter review with zero errors and three intentional advice
sites: two old empty-output findings and the compile-only constant condition.

<!-- end of NEXT-EMPTY-OUTPUT-AUDIT.md -->
