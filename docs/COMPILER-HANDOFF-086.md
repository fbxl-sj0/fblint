<!--
    Project: fb-linter / FreeBASIC semantic tooling
    File: COMPILER-HANDOFF-086.md
    Purpose: Coordinate the suffix consumer with the parallel compiler task.
    Responsibilities: Identify owned patches, tested image bytes and remaining gates.
    This file intentionally does NOT authorize replacing a shared compiler build.
-->
# Compiler handoff for the .086 linter candidate

The user confirmed that another task is editing FBC. This audit has stopped
further FBC edits, rebuilds and compiler installation. Do not overwrite that
task's compiler outputs to reproduce the E: test image.

## Preserve the parser-owned suffix additions

The audit's additions are in these six files within the FBC tree:

- `src/compiler/lexer/lex.bi`: FBTOKEN.numeric_suffix, bounded to three letters.
- `src/compiler/lexer/lex.bas`: exact alphabetic suffix spelling, reset per token.
- `src/compiler/parser/expressions/parser-expr-constant.bas`: receipt call before
  consuming a numeric literal.
- `src/compiler/tooling/semantic-hooks.bi`: fbSemanticModelNumericLiteral declaration.
- `src/compiler/tooling/semantic-model.bas`: optional parsed-numeric-suffixes CAP.
- `src/compiler/tooling/semantic-expressions.bas`: parser-owned suffix receipts.

These are patch spans, not exclusive ownership of the complete files. Keep the
other task's assignment-target exporter and other additions in the same files.
Suffix grammar, native dtype, hassuffix and ordinary token consumption are not
changed. Full exports advertise complete receipts; compact exports do not.

Each unique `parsed-numeric-suffix-ID` property is a K on the real global
namespace symbol. Its escaped five-field payload is source context,
configuration context, macro invocation or zero, native dtype and exact suffix.
Physical LOC uses the existing source-context domain; macro MR uses the existing
symbol domain. The consumer must not promote numeric-looking ME text into a
parsed literal. Discarded/stringified arguments, inactive macro branches and
assembly are deliberate counterexamples.

## Fixed-image evidence, not a stable-source installation proof

The pinned E: compiler is `E:\fblint-audit-active\fbc.semantic.candidate.exe`:
`83166DEAB34BAB87AE9538ADA337FAE61B1C652BED53ECD355675EF5C6D30160`.
Four focused compiler methods pass across GCC/GAS64/LLVM. The full 131-method
run passes with four native Windows symlink skips, but the enclosing source
pin guard fails because the parallel task changed compiler/test inputs.
The image therefore does not qualify the current source snapshot for installation.

The native suffix type/value control passes. Ordinary generated C is byte-identical
to the installed SDK compiler for that control. The older installed linter accepts
the new pure-literal model with require-semantic. Those are scoped compatibility
checks, not evidence that every old client accepts the combined compiler changes.

In particular, the combined image emits K records on expression identities for
assignment-target metadata. Installed linter .085 rejects a procedure-default
model containing those records. The .086 candidate now accepts and validates
that domain for schema 27 only, including dangling/invented-owner rejection tests.
Older schemas remain strict. The compiler task must account for other older
sidecar clients or choose an explicitly versioned contract; this audit does not
claim that this producer change is universally compatible.

## Release coordination

Keep `C:\FreeBASIC\fbc.exe` and `fbc64.exe` under the compiler task's ownership.
Before final linter publication, identify the installed compiler image and freeze
its bytes for the affected gate. If it includes these suffix receipts, rerun their
four native compiler methods against that image and stable source/test inputs.
Do not substitute the passing fixed-image run for a current-source proof.
The published .085 upstream backlog remains 822 until the qualified linter and
its required compiler capability are actually installed.

The final C: installed-tree check also finds eleven source/support changes
outside this E: batch: main, comprehensive/proposed rules, semantic contracts,
schema20/schema27/graphs, README, catalog generator, test_all and RULES.md.
The C: main source now uses ruleset .086 as well, while its executable still
has the unchanged installed .085 hash. This is a second source branch, not
evidence that this E: candidate was installed. Merge both tasks' source changes
and resolve the release label before replacing the executable. Do not copy
the E: source tree over C: or rewrite .085 receipt hashes to hide the drift.

## Additional existing compiler defect: -pp loses suffix types

`tools/suffix_fallback_control.bas` contains `Print 1ll, 2ul, .5f` followed by
a macro-produced `3ll`. The installed SDK's -pp output is `Print 1, 2, .5`
and `Print 3`. Suffix removal can change native integer width/signedness and
floating precision when the output is compiled again.

Both installed .085 and candidate .086 linters refuse the macro Boolean replay
with the same parsed-program-change error on this source. This is an existing
compiler preprocessing defect caught by the linter's equivalence guard, not a
new suffix-consumer regression. Do not weaken that guard to accept changed types.
The retained numeric_suffix spelling in the shared lexer gives the compiler
task a direct way to preserve alphabetic suffixes in preprocessed output.
Punctuation suffixes and all dialect/target forms also need native round-trip
tests before declaring the full preprocessing problem fixed. No fix is claimed here.

<!-- end of COMPILER-HANDOFF-086.md -->
