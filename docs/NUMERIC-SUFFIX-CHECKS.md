<!--
    Project: fb-linter
    File: NUMERIC-SUFFIX-CHECKS.md
    Purpose: Document native whole-suffix spelling and compiler ownership.
    Responsibilities: Settings, physical sites, macro origins and safe boundaries.
    This file intentionally does NOT claim C++ syntax or offer numeric rewrites.
-->
# Numeric suffix spelling

FBL-STYLE-002 is a compiler-backed spelling check. The strict/default profile
retains its previous L/LL scope. Selecting the rule or the style profile checks
every complete native suffix: U, UL, ULL, L, LL, F and nondecimal D.
The default preferred spelling is uppercase. A case-only change preserves the
compiler's type selection; this check never recommends replacing one suffix
with a different type.

`--numeric-suffixes 'L;uL'` selects only those complete suffix families and uses
exact preferred spelling. Thus `ul`, `Ul` and `UL` prefer `uL`, whereas `ull`
is outside that configuration. An empty list restores uppercase preference
for the selected/default scope. Invalid native forms, duplicate case-insensitive entries,
embedded NUL and lists longer than 128 bytes are refused.

The corresponding configuration keys are:

```toml
numeric-suffixes = "L;uL"
numeric-suffix-ignore-macros = true
```

`--no-numeric-suffix-ignore-macros` includes parsed compiler macro literals;
`--numeric-suffix-ignore-macros` restores the default exclusion. Configured
macro output is not expanded or evaluated a second time. Diagnostics identify
the physical invocation and a distinct parser receipt for each literal.
They do not claim that generated text is present at the invocation column.

The meaningful native counterpart of the clang-tidy CERT alias's restricted
long-suffix default is `--numeric-suffixes 'L;LL'`. C-only suffix orderings
such as LU and LLU are not FreeBASIC forms and are not invented here.

## Ownership and exclusions

The accepted schema-27 model supplies parser-owned K suffix receipts, physical
LOC ranges and MR/MI/ME macro provenance. The lexer retains the exact suffix
separately from its canonical numeric value. The parser records it only when
constructing a numeric literal. Expanding an argument before stringifying or
discarding it does not establish literal meaning. Source files are checked against the exact
FILE byte counts and SHA-256 revisions before findings are published. LOC
coordinates remain physical under #LINE remapping and use UTF-16 columns.
Whole-token checks confirm each physical receipt against its opened revision.
Original literals survive constant folding without treating composite values
or constant-name uses as literal spellings.

Decimal `1d-2`, `1d` and `1.5e2` use exponent markers, not type suffixes.
`&H8d` and `&H8f` contain hexadecimal digits. In contrast, `&B1d` and `&O7f`
have actual type suffixes. Punctuation type suffixes have no letter-case policy.
Comments, strings, inactive statements and numeric-looking assembler tokens do
not acquire BASIC suffix diagnostics. Mixed BASIC/assembly macro bodies and
conditional branches inside macros are handled by the native parser.

The optional parsed-numeric-suffixes capability advertises complete receipts.
Existing schema-27 readers can accept the added properties without a format
version change. Older producers remain usable for mapped physical E literals;
enabling macro checks without complete parser receipts fails analysis.

Each physical literal is reported independently, including several literals
on one line. Root and included-source suppressions are consumed at the actual
reported site. Compiler bindings outside a supplied root retain the existing
external-header exclusion. Selecting the check without usable compiler evidence
fails analysis instead of restoring the old textual lowercase-l approximation.
Explicit `--no-semantic` disables the consumer.

This is review-only. No source bytes are changed by fix/dry-run, and the existing
wide-encoding fix refusal remains in force. Native frontends verify byte/UTF-8
and both UTF-16/32 byte orders. Linux and win32 coverage refers to compiler
frontends, not execution on those operating systems.

Input revisions share the existing 64 MiB/4096-file bound. Receipt matching and publication work is limited to
16,000,000 units; deferred findings to 250,000. A failure publishes no partial
suffix finding set. These are consumer resource bounds, not language limits.

Upstream semantics and configuration were checked against the primary
[clang-tidy documentation](https://clang.llvm.org/extra/clang-tidy/checks/readability/uppercase-literal-suffix.html)
and [LLVM implementation](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/readability/UppercaseLiteralSuffixCheck.cpp).
Native token boundaries follow src/compiler/lexer/lex.bas in the current FBC
tree. The parser receipt capability requires an updated compiler; the sidecar
format version, literal types and ordinary code emission remain unchanged.

<!-- end of NUMERIC-SUFFIX-CHECKS.md -->
