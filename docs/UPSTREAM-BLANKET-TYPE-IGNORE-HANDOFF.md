# PGH003 native blanket suppression handoff

Project: fb-linter upstream audit

File: UPSTREAM-BLANKET-TYPE-IGNORE-HANDOFF.md

Purpose: Complete the useful native blanket type-warning suppression policy
and fix premature diagnostic publication. This packet does not change the
compiler, installed tools, inventory or combined release.

## Status and ownership

Easy-worker packet, 2026-10-16, `throughput-handoff-20261010`.
Proposed mapping: Ruff PGH003 to existing explicit-only `FBL-DOC-SUP-008`.
Dedicated integration owns narrow canonical adoption, combined qualification,
promotion and inventory/generator credit. Official remaining count: 590.
This private handoff closes zero inventory rows.

Candidate: `069EE5BF45EAFC51C217A17785BEEA6229A7EFAAFA14851519A988F8B4A08138`.
Private checker: `1E4F64B7EEB2A6F295E8CECF9B35DBA191B1352836B7E8B2493B00777B5F2D05`.
The installed .242 linter and B73 semantic producer are unchanged. No FBC,
reader, RTL, catalogue, selector or version change is needed.

## Original proposition and native boundary

Ruff's [PGH003](https://docs.astral.sh/ruff/rules/blanket-type-ignore/) requests
specific warning codes instead of blanket type-warning suppression. The pinned
checker handles actual `type` and `pyright` comment annotations and validates
their optional code-list syntax. Its two original fixtures and license are
retained; `original-references.json` pins their exact Git blobs and SHA-256.

The native analogue reviews accepted fblint suppression directives, including
the linter's semantic/type diagnostics. It is not an implementation of Python
comments, mypy, pyright or unrelated compiler warning flags. Those differences
do not require leaving useful native behavior partial. Existing PGH004 uses
the same meaningful native blanket-suppression policy; no duplicate rule ID
or competing parser is added.

Only accepted line/next-line scopes can suppress findings. Empty lists, `ALL`
and `*` are blanket selectors. Specific or unknown codes are not wildcards.
Unsupported file scopes, unknown commands and malformed lists do not become
accepted suppressions. Reasons and other hash-delimited comment sections
cannot donate selectors. Native `NOLINT`, `FBLINT:` and `FB-LINTER:` ownership
continues to come from the existing parser, not new string matching.

Native compiler error 24 remains present with and without a blanket fblint
comment. Such a comment does not disable compiler type checking. This policy
does not claim to analyze a separate compiler-warning suppression interface.

## Actual defect and implementation

The installed checker publishes SUP-008 during suppression collection. With
only this rule selected, a later unterminated literal still leaves an earlier
warning and a successful exit. `BLANKET-PROBE01.json` records that source-only
measurement; it is not native acceptance of malformed source.

The private main removes the old `ReportBlanketSuppression` routine and its
two early calls. Its existing rule explanation is updated. No application,
reason, selector-use or suppression-consumption logic is changed.

The private `fb_linter_suppression_checks.bi` adds SUP-008 to the already
existing decoded source pass. After the parser establishes a valid command
and complete list, accepted line/next-line scopes stage their blanket warning
alongside syntax/selector diagnostics. Publication occurs only after the
whole source has passed boundary and budget checks. The diagnostic message,
physical line/column, severity and explicit-only selection remain unchanged.

The shared lexer excludes literal text, nested block comments, typed `REM$`
identifiers and discarded continuation tails. Compiler-confirmed modern
language state permits included-source lexical proof. Unknown indirect state,
ambiguous quoting, NULs, unfinished blocks and parser budgets refuse atomically
instead of publishing an earlier partial warning. No suppression intent or
source text is rewritten.

## Qualification

`BLANKET-QA02.json`: 53 focused real CLI controls. All 14 existing native
fixture sites are preserved. All seven accepted command aliases are exercised
with six independent empty/wildcard/list forms. Tests cover six source
encodings, physical remaps, Unicode prose, CRLF/no-final-newline, jobs 1/4,
Linux/Windows source policy, literals, nested blocks, REM and continuation
boundaries, narrow/foreign/malformed directives, selection/defaults and no
automatic fix. Seven uncertain-source/parser/indirect-state controls refuse
with zero findings. Actual trailing-space diagnostics prove that blanket and
specific suppressions still apply while SUP-008 cannot silence itself.

Live compiler-backed source and include-state controls pass. Direct `.bi`
input retains physical coordinates. Three neighboring validation rules have
exactly unchanged positive diagnostic objects against the installed tool.

`BLANKET-NATIVE02.json`: seven native/context controls, including five real
compiler grammar cases, the unchanged compiler type-error identity and one
retained model accepted independently and replayed through the real candidate.
These are parser/sidecar proofs, not execution on a native Linux host.

The final source-lint scope is the private checker and authored fixture:
zero errors and one intentional SUP-002 warning on the unsupported file-scope
negative control at fixture line 27. The fixture is not weakened to hide it.
The original QA01 harness omitted optional operational counters; its already
correct refusal was therefore classified as a failed test. Native01 compared
full compiler source excerpts instead of error identities. Both failed
receipts remain unqualified; QA02 and Native02 are the accepted evidence.

One actual warning-enabled SDK build uses `-O 0 -exx -mt -w all`, with its
source-read/GCC boundary observed and no warnings. Shared inputs remain stable.
No unrelated broad suite, compiler rebuild, executable archive or installation
was performed. `BLANKET-TYPE-IGNORE-READY01.json` freezes the packet, build pins,
source lint, retained-model replay and cleanup record.

## Integration

Use `prepare-blanket-type-ignore.py` as the narrow seam reference. Do not copy
its complete generated main over concurrent canonical work. Adopt only the
SUP-008 enable/staging block in the existing suppression pass, remove the old
early routine/calls and update the explanation. Keep the other suppression
checks and existing PGH004 behavior unchanged.

Build and qualify the combined tool under the owner's normal source hold.
The focused controllers can be redirected to that image during owner adoption.
Only after combined/installed acceptance should the owner replace PGH003's
partial rationale in both the inventory and durable generator override.

<!-- end of UPSTREAM-BLANKET-TYPE-IGNORE-HANDOFF.md -->
