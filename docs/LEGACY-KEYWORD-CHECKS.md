<!--
    Project: fb-linter compatibility advice
    File: LEGACY-KEYWORD-CHECKS.md
    Purpose: Explain compiler-owned LET, CALL and initial-letter type advice.
    Responsibilities: Dialects, keyword identities, source sites and limits.
    This file intentionally does NOT prescribe dialect or signature changes.
-->
# Legacy keyword advice

Three independent checks now follow accepted compiler statements:

| Rule | Statement | Policy |
| --- | --- | --- |
| FBL-COMP-007 | Legacy LET assignment prefix | Informational, qb-compat or explicit selection. |
| FBL-COMP-008 | CALL prefix in deprecated/fblite | Informational, qb-compat or explicit selection. |
| FBL-DECL-017 | Initial-letter DEF type directive | Warning, explicit selection only. |

These are review diagnostics, not automatic repairs. Compatibility examples
can intentionally use legacy syntax. A source name or text substring is not
proof that the compiler accepted a statement.

## Compiler evidence

Schema-27 ST keyword tokens are resolved through canonical T/K identities.
Each eligible statement's OPT context supplies its actual compiler language,
including #Cmdline selection. STE confirms that the parser accepted the
statement. Fresh FILE/SRC and LOC evidence retains physical root and included
keyword sites. A macro-generated statement follows MR origins to its physical
invocation; the macro definition is not reported as executed source.

Inline branches, numeric labels, colon-separated statements, continuations,
active conditional source and macro expansions use the same proof. Each
independent rule can report at a shared macro anchor; repeated occurrences of
the same rule at one physical site are deduplicated. Strings, comments,
inactive branches and ordinary identifier lookalikes do not create findings.

Only the parser-owned opening keyword is compared with fresh source bytes.
Operands are not reparsed as a second assignment or call grammar. The bounded
decoder supports ASCII/UTF-8 and both byte orders of UTF-16 and UTF-32, with
ordinary included-source suppression and unused-suppression accounting.

## Dialect and upstream boundaries

Modern fb LET destructures an aggregate and must remain quiet. Operator Let
is not a legacy assignment-prefix statement. Legacy LET is eligible in
deprecated, fblite and qb.

CALL advice excludes qb to preserve compatibility, including undeclared
forward calls. Declared QB calls with and without CALL share the same argument
parser. The native control verifies that both update a ByRef argument; it does
not repeat the previous unverified argument-copy claim. A separate negative
control verifies that omitting CALL does not create an undeclared forward call.

DEF advice covers all thirteen FreeBASIC spellings: DefByte, DefUByte,
DefShort, DefUShort, DefInt, DefUInt, DefLng, DefULng, DefLongInt, DefULongInt,
DefSng, DefDbl and DefStr. The compiler decides which are legal in a dialect.
The check reviews each accepted directive, not every variable whose type it
affects. It does not invent unsupported VBA Currency, Date, Object or Variant
directives or change existing implicit types.

The pinned Rubberduck inspections inspect explicit parsed
[LET](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ObsoleteLetStatementInspection.cs),
[CALL](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ObsoleteCallStatementInspection.cs)
and [DEF](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/DefTypeStatementInspection.cs)
statements. The FreeBASIC adaptations retain actual grammar and dialect
boundaries rather than copying VBA syntax or runtime claims.

## Failure handling and tests

Findings are staged before publication. Unknown keyword/dialect identities,
missing accepted endings or wanted source sites, stale revisions, and damaged
models cannot produce partial clean results. Work uses the shared
8-million-operation, 4096-file and 64-MiB source limits, plus the 250,000-
statement limit. The longest supported keyword is eleven ASCII letters;
prefix decoding is separately bounded to sixteen.

Optional unavailable compiler data stays quiet. Explicit selection or
--require-semantic produces an operational failure when the model is needed.
--no-semantic disables these compiler-owned checks without a local fallback.

test_legacy_keywords.ps1 checks exact independent markers, six encodings,
all four dialects, Windows/Linux compiler targets, suppression, damaged real
exports and native compatibility controls. Native controls run on Windows;
Linux target checks are frontend-only. test_proposed_rules.ps1 has a shared
legacy_keywords section so focused qualification uses the same assertions as
the full proposed-rule runner. No FBC source change or rebuild was needed for
the original .072 implementation. The .073 optional opening-token receipt
also preserves direct and continued LET sites with macro-supplied operands.
Older producers retain the mapped whole-range path for other supported sites;
neither path fabricates a physical ending for an expanded operand.

<!-- end of LEGACY-KEYWORD-CHECKS.md -->
