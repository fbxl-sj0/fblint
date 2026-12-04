<!--
Project: fb-linter remaining upstream coverage
File: INTEGRATION-253-ORIGINAL-LITERAL-POLICIES.md
Purpose: Record original literal counterparts and their exact qualification scope.
Responsibilities: Native input ownership, product defaults and installed acceptance.
This file intentionally does NOT claim complete call coverage or Clang speed parity.
-->

Ruleset .253 is installed as all three product entry points with its matching
semantic compiler. Installed discovery, default/explicit policies and inventory
acceptance pass. Five more entries close: 61 of the original 586 are complete,
with 525 open. Two refreshed entries remain partial and earn no completion.

| Upstream entry | fblint rule | Native contract |
| --- | --- | --- |
| Ruff ISC001 | FBL-STYLE-007 | Each same-line original implicit join boundary. |
| Ruff ISC002 | FBL-STYLE-008 | Original joins crossing physical source lines or files. |
| Ruff ISC003 | FBL-STYLE-009 | Literal-only explicit `+` and `&` operands before folding. |
| Ruff ISC004 | FBL-STR-018 | Ungrouped original array elements with counted closure. |
| Ruff RUF039 | FBL-STR-033 | Escape-enabled original literal parts in actual regex pattern arguments. |

All five counterparts belong to the lint product. STR-018 keeps its existing
default. STYLE-007/008 keep style-profile or explicit selection, while explicitly
selected STYLE-009 retains precedence over the opposite preferences. STR-033 is
explicit. These policies do not automatically rewrite source values, argument
counts or regex prefixes. The new catalog contains 749 IDs: 664 lint and 85
analyzer IDs, scheduled through 300 registered providers.

Original inputs replace the old 438-line concatenation scanner. Its remaining
30-line selector owns policy defaults and precedence. The shared source masker
owns the two quote-boundary helpers still used by other checks. Native literal
consumers share original token, adjacency, operand and publication helpers;
they do not reconstruct inactive branches or folded expression ranges from text.

The compiler adds an independent `initializers` capture group. Existing original
array-element facts remain unchanged. Requested full models also contain one
expression-to-array target edge per element and a module completion count,
including zero elements. Scalars and defaults do not become array elements.
Nested and inferred arrays, array fields, static storage, implicit constructors,
grouping, active conditional source and macros are covered. Every group remains
off by default in ordinary compiler exports.

Local literal policies do not load the separate symbol/call contract projection.
A same-model comparison caught an unnecessary 435 ms of contract-retention work
in the first candidate. The corrected boundary keeps all native ownership,
capability, closure, revision and atomic-publication checks. A maintained trace
test requires no contract projection for four local policies and one projection
for the regex call policy.

Six alternating samples on ten ASCII array initializers and ten ordinary joins
produce the same 30 finding sites on .252 and the corrected .253 core. Median
main-scan time is 2217 ms versus 2273 ms; semantic import is 2166 ms versus
2143 ms. The supplied model avoids compiler runs and disk-cache hits. These
small, variable samples establish no general speedup. They show why local input
requirements must stay separate from broader call projections. The detailed
[measurement](../build/backlog-20261021/stage8-literal-policies/literal-fastpath-measurement.json)
retains all samples and their exact tool/model identities.

An independent existing-mode profile explains a remaining input constraint. On
one conditional initializer fixture, a full model is 371,618 bytes, while the
expressions model is 14,815 bytes. The reduced model lacks the initializer and
literal-adjacency capabilities needed by these checks. It cannot replace the
full model without a deliberate compiler/reader contract change. This
[preflight](../build/backlog-20261021/stage9-input-projection/existing-mode-profile.json)
changes no implementation and earns no coverage credit.

The maintained request test covers all nine singleton requests, every pair,
each all-but-one combination and all groups together, plus default, repeated,
reset, invalid and reduced-mode requests. This uses 55 nonempty masks rather
than growing through all 512 combinations. Every successful request must retain
identical generated C. Datatype ABI, identifier-hint ownership and Windows source
paths retain their independent maintained controls.

Two inventory entries remain partial:

- [Pylint W1404](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/implicit-str-concat.html)
  also covers written call arguments. Array-element coverage alone cannot close
  it. An uninstalled argument-policy experiment exposes missing original `ASC`
  operands and incomplete constructor and indirect-call closure. FreeBASIC SUB
  optional parentheses also differ from Python call delimiters. The experiment
  is retained under the qualification directory; STR-034 is absent from the
  installed source, catalog and provider schedule.
- [Ruff FURB105](https://docs.astral.sh/ruff/rules/print-empty-string/)
  has an applicable empty-output counterpart, but the native IO-019 checker owns
  whole newline-only PRINT, file PRINT and LPRINT statements. Mixed output and
  non-newline forms remain outside it. Its old console-only rationale is stale;
  refreshing that rationale does not grant completion. Python `sep` keywords
  remain language-specific.

The optimized shared core is
`2368CC06C2C5747F7A8DAEDC2102B61C82F6880734925243E201DA5BA14AF9DB`.
Its matching semantic compiler is
`84ABE34C9D7444732319B03E14E2A5A6555425F4B28449B8511A1106F5E7AE8C`.
The .252 rollback pair is core
`C43F00CFE5441B302E7282D06A4F4E7DD59920F1E05B98C567C0C45B899CCB29`
and compiler
`EC94E3893D0E5FA368858A9CD69D22B17EC7BD23B3CEB12D0739B667C0856AC7`.

[Qualification artifacts](../build/backlog-20261021/stage8-literal-policies/)
retain the four unchanged original controllers, their release-pair replays,
ten maintained literal cases, broader regressions, native reader and ABI checks,
source review, promotion controls and installed-command receipts. Failed
development and test-setup receipts remain separate from passing qualification.
The three-token legacy fixture now expects both physical join boundaries,
independently confirmed by both .252 and .253 producers. Its initializer policy
continues to report once per original array element.

The normal cache test now requests the hint and original-literal closures needed
by the default ruleset. Older harness assumptions are also explicit: the
literal style case excludes the unrelated formatting refusal for ambiguous
OPTION ESCAPE source, and operational-refusal cases in the quote, non-ASCII and
empty-output tests require semantics. They accept either a reader refusal before
dispatch or a provider refusal, while still requiring exit 2 and no findings.
Missing optional semantics and the formatting refusal were reproduced with the
installed .252 core before changing the test setup. Product behavior was preserved.

This is a bounded Win64-host qualification with semantic subjects on win32,
win64 and Linux and a scoped native SDK link/run check. It does not qualify the
whole compiler tree or other native platforms. No new Clang performance
comparison was made; the earlier measured work remains in the
[architecture investigation](ANALYSIS-ARCHITECTURE-20261021.md).

The current pair passes four original packet replays (74 scenarios), nine
focused regression suites, ten maintained literal cases (50 controls), five
projection-boundary controls, 47 quote cases with 21 independent native frontends,
468 native reader cases, 49 ABI controls, four maintained compiler tests and
five paired promotion/restoration scenarios. Strict source lint is clean across
31 changed BASIC files. Thirteen canonical compiler/test/doc files are synchronized;
all 43 cumulatively owned canonical files match the qualified checkout. Public
commands reproduce eight selected findings and the initializer/style/regex
default boundaries through automatic compiler discovery. The actual inventory
reducer passes fresh, stale and current scenarios for all 64 persisted entries.

<!-- end of INTEGRATION-253-ORIGINAL-LITERAL-POLICIES.md -->
