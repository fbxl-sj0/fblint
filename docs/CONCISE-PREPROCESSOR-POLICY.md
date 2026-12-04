<!--
    Project: fb-linter upstream audit
    File: CONCISE-PREPROCESSOR-POLICY.md
    Purpose: Record the original single-query directive policy and its evidence.
    Responsibilities: FreeBASIC scope, native contracts and qualification limits.
    This file intentionally does NOT promise automatic rewrites or all-build reachability.
-->
# Concise preprocessing directives

`FBL-PP-007` is explicitly selected, for example:

```text
fb_linter_easy_candidate.exe --no-config --compiler <qualified-fbc> --select FBL-PP-007 source.bas
```

No default profile enables this style policy. Selecting the `preprocessor`
family also opts in. `--ignore` takes precedence; disabling semantic analysis
does not activate a source-only approximation.

The upstream reference is LLVM's
[readability-use-concise-preprocessor-directives](https://clang.llvm.org/extra/clang-tidy/checks/readability/use-concise-preprocessor-directives.html)
and its
[implementation](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/readability/UseConcisePreprocessorDirectivesCheck.cpp).
The useful behavior is a preference for concise directives when the complete
original condition only checks whether a name is defined. FreeBASIC already
supports both initial and successor forms, without C's language-version gate.

## FreeBASIC scope

The alternatives are `#IfDef`, `#IfNDef`, `#ElseIfDef` and `#ElseIfNDef`.
Balanced grouping and repeated `Not` prefixes retain their parity. FreeBASIC's
`Defined(name)` requires operand parentheses. The supported name is an ordinary
identifier, optionally suffixed or qualified, including global qualification.
This is the counterpart of upstream's identifier operand, not an operator-member
query or a general expression simplifier.

Native directive ownership covers evaluated conditions, unselected successor
arms and nested parent-inactive conditions. The inactive scanner does not
evaluate those expressions. Advice there describes only their complete original
token shape; it does not assert a truth value or invent symbol bindings.

Original spelling must be the entire single-query grammar. Compound Boolean or
numeric conditions, comparisons, wrappers, macro-produced conditions, generated
directive openings and already concise directives stay quiet. A defined macro's
replacement value is irrelevant: checking its existence is not evaluating it.
The compiler already suppresses expansion while reading the queried identifier.

Physical comments, nested multi-line comments and discarded continuation tails
use the shared source lexer. A trailing `REM` is a comment only according to the
compiler's committed keyword state and after the complete query. A field named
`REM` in a method-free record remains a query operand, including inactive source;
it must not be lost to the generic statement-comment convention. Findings belong to the physical directive
keyword, not a logical `#Line` filename or the final continued line. Repeated
includes and repeated roots deduplicate the same physical site. Source and
configured suppressions retain their normal precedence and consumption rules.

## Native evidence and refusal

The consumer requires an accepted complete schema-27 model. Native `PPB` selects
the directive, `PPD` supplies its evaluation status, and `LOC` supplies its physical
source occurrence. The committed `OPT` escape and REM snapshots own token masking.

For evaluated candidates, a single native `PPT` name probe and the final `E`
expression range are independent coverage receipts. Both ranges are decoded
from freshly verified source bytes, normalized with the shared comment and
continuation reader, and checked against the whole original condition. Range
bounds alone do not prove the spelling. Expanded conditions are excluded by the
actual `MI` interval; macro-produced openings and probes have their native `MR`
exclusions. An inactive condition must not contain evaluated inputs.

All source revisions are verified even for an empty finding set. Missing,
damaged, stale or ambiguous required evidence causes an operational error before
any findings from this rule are published. Rows, branches, source text and work
are bounded. Auxiliary inputs belong to one synchronous root analysis and are
released on return, not accumulated in a second source tree or cache archive.

No automatic fix is registered. Editing a continued condition can move comments,
discarded tails or source locations even when the new directive has the same
meaning. `--fix` and `--fix-dry-run` must leave these sources unchanged.

## Implementation and verification

The focused implementation is `src/fb_linter_concise_pp.bi`, with small selection,
retention, dispatcher, explanation and catalog hooks. The fixture and gate are
`fixtures/test_concise_pp.bas` and `test_concise_pp.ps1`. The independent native
gate is `audit-tools/test-concise-pp-native.ps1`.

`fixtures/test_concise_pp_names.bas` separately exercises permitted keyword
members. FreeBASIC disallows keyword-named fields in records with methods and
disallows an otherwise empty constructor-only record. Those invalid probe forms
were corrected to independent method-free and constructor-bearing records rather
than being treated as linter coverage.

The qualification receipt is `UPSTREAM-AUDIT-CONCISE-PP-153-QUALIFICATION.json`.
It records exact candidate and producer hashes, focused and adjacent suites,
source-read identity, later concurrent drift and prior failed attempts. All 86
focused cases and 50 independent native frontends pass, along with 24 default-call
cases, 53 temporary-construction cases and product CLI on the same candidate. The
native gate proves 384 independent original/concise decision assertions across
four dialects, two frontend targets and absent, zero-valued and nonzero-valued
macro definitions. It does not execute a native Linux program.

The current file-documentation conversion additionally requires the newer
`source-include-once-inputs` capability for FBL-DOC-FILE-008. The frozen `.152`
producer predates that separate fact. The unisolated default-profile failures are
preserved; scoped profile controls explicitly ignore only FBL-DOC-FILE-008. The
tests' default remains unchanged and this does not qualify the combined release.

This batch reuses the qualified compiler and installed build SDK. FBC source and
installed binaries are not changed. A scoped image gate is not whole-tree,
combined-release, cross-platform executable or CI qualification. The installed
`.099` linter remains separate from the audit candidate.

Six modified FreeBASIC inputs pass installed strict lexical review with zero
errors and 52 advice warnings, mostly in the pre-existing shared modules. The
policy implementation itself has no warnings. The suffix fixture intentionally
changes OPTION after earlier declarations to prove the later REM snapshot; its
late-OPTION advice is reviewed, not hidden or treated as a compiler error.

The exact generated `audit-tools/concise-names-probe.c` is 1,033 bytes. A guarded
file-only deletion was rejected before execution, so it remains pending. No
alternate deletion method was attempted. Successful fixture scratch was cleaned
by its guarded test controllers; generated product C was not archived.

<!-- end of CONCISE-PREPROCESSOR-POLICY.md -->
