<!--
    Project: fb-linter
    File: UPSTREAM-RULE-AUDIT.md
    Purpose: Track per-rule review of external linter and inspection catalogs.
    Responsibilities: Record sources, dispositions, mappings, and audit gaps.
    This file intentionally does NOT claim that the upstream catalogs have
    been fully reviewed while any entry remains unreviewed.
-->

# Upstream rule audit

Latest verified checkpoint: **712 open**, comprising 415 deferred and 297
partial entries, with 263 mapped and 2,127 not applicable out of 3,102.
The .137 formal-name batch closes two independent reviews from 714: original
declaration consistency and inherited interface names. Strict matching, macro
exemptions and dummy-name patterns retain their separate policies. All 61
product cases and 16 affected suites pass on one fixed private image. The
initial gate retained one stale suppression-fixture failure; the previous
qualified image also failed it, and only its affected suite was rerun after
repair. Both 32-bit Windows and Linux source frontends pass. Cross-target
facts are not native target execution, and this is not a fresh complete
132-suite aggregate. The three random-generator seed reviews remain partial. Pylint I0021 and Ruff
RUF100 remain partial; earlier line-use improvements were not extra closures.
The two .128 Boolean macro-literal gaps remain partial.
This is private audit progress, not an installed release. See
[the .137 evidence](FORMAL-NAME-AUDIT-137.md) and the
[authoritative count](audit-progress.json). There is no reliable ETA.

This is the durable work log for reviewing Ruff, Clippy, Pylint, clang-tidy,
and Rubberduck's VBA code inspections for checks whose underlying idea has
meaningful FreeBASIC semantics. Every entry in the current snapshots has been
reviewed, but implementation is not complete. Review decisions and partial
coverage do not count as completed implementations.

The goal is to inspect each catalog entry, then record one of these outcomes:

- `mapped`: Fblint has a tested FreeBASIC rule covering the useful behavior.
- `partial`: a tested rule covers a conservative subset; the missing scope is
  stated explicitly.
- `not applicable`: the behavior depends on another language, runtime,
  framework, build system, or host-specific API not represented by FreeBASIC.
- `deferred`: the behavior could matter in FreeBASIC, but the current parser,
  semantic model, or test evidence is not enough to implement it safely.
- `unreviewed`: the individual entry has not yet been evaluated.

Do not silently treat a cross-language rule as applicable because its name
looks similar. Check its semantics, FreeBASIC syntax and runtime behavior, then
test both the intended finding and deliberate counterexamples. Ruff contains
Pylint-derived checks, so those are still tracked under both catalogs while
sharing one Fblint implementation where the semantics are the same.

## Historical checkpoint: 2026-10-08, ruleset 2026.10.120

At this checkpoint the [progress ledger](audit-progress.json) recorded **798
open**: 429 deferred and 369 partial, down thirteen from the initial 811. Report
each qualified batch as a before/after count and list whole-rule closures,
reopenings and inapplicability decisions separately. Infrastructure alone
does not reduce the backlog. There is no reliable ETA; entries are not
equal-sized tasks.

[The progress report](../tools/show_audit_progress.ps1) recounts the
hash-checked inventory, verifies every before/after history link and prints
the net reduction from the initial 811. Use `-ByCatalog` for catalog totals.

The native scalar operand bridge and two independent floating-comparison
policies pass 42 product cases, 32 dialect/target/backend models with 840
comparison observations, 320 API guards and 640 payload checks, and 29 Windows
runtime assertions. All ten selected regression suites pass against the same
fixed image. `Clippy:float_cmp`, `Clippy:float_cmp_const` and `Ruff:RUF069` are
three whole-rule closures: 801 to 798. The reusable bridge is not counted as
an additional closure. See [the policy contract](UPSTREAM-AUDIT-120-FLOATING-COMPARISONS.md)
and [qualification](UPSTREAM-AUDIT-120-QUALIFICATION.json).

Seven damaged models refuse atomically. Ordinary `FBL-NUM-013` and opt-in
broad `FBL-NUM-044` have different, tested exemptions; the legacy `FBL407`
consumer uses native evidence instead of decimal-looking text. Four progress
report refusal controls pass. Fourteen static FreeBASIC inputs have zero
source-advice errors and 54 reviewed warnings. The production build has zero
FreeBASIC warnings and the same 18 reviewed GCC advisories as .119. Two
intentional Single-overflow warnings belong to the runtime boundary fixture.

An earlier selected gate passed nine suites and failed one because three
fixture comments lacked the expected rule ID. Correcting those comments did
not change production code or rebuild the linter. The complete selected gate
then passed. The product suite is registered in the 114-suite aggregate; no
full aggregate rerun or native Linux/DOS execution is claimed. This task did
not change or rebuild FBC, overwrite shared installations, install or commit
the candidate. The separate Boolean-expansion round-trip limitation is
retained explicitly in the policy contract.

## Previous checkpoint: 2026-10-08, ruleset 2026.10.119

The then-qualified inventory recorded **801 open**: 429 deferred and 372
partial, down ten from the initial 811.

The native string-emptiness policy and reusable zero/nonzero length domains
pass 41 product cases, 16 dialect/target models with 772 independent
comparison checks and 176 API guards, and 72 Windows runtime assertions.
All nine selected regression suites pass against the same fixed image.
`Clippy:len_zero` is one qualified whole-rule closure: 802 to 801.
The shared DOS byte-size/alignment repair is not an additional rule closure.
See [the policy contract](UPSTREAM-AUDIT-119-STRING-EMPTINESS.md) and
[qualification](UPSTREAM-AUDIT-119-QUALIFICATION.json).

Seven damaged models refuse atomically. Four adjacent DOS numeric-domain
sites and four progress-report refusal controls pass. Nineteen static
FreeBASIC inputs have zero source-advice errors and 55 reviewed warnings.
The build has zero FreeBASIC warnings and 18 reviewed GCC advisories,
including 16 inherited identities. The product suite is registered in the
113-suite aggregate; no full aggregate rerun or native Linux/DOS execution
is claimed. FBC and the shared installations are unchanged. The candidate
has not been installed or committed.

## Previous checkpoint: 2026-10-07, ruleset 2026.10.118

The then-qualified inventory recorded **802 open**: 429 deferred and 373
partial, down nine from the initial 811. This batch closes two whole Clippy
entries, `fn_to_numeric_cast` and
`fn_to_numeric_cast_any`. These are real rule closures, not infrastructure
credits. There is no reliable ETA; entries are not equal-sized tasks.

The two independent policies use original callback operand and destination
types instead of the old line scanner. Stored/returned values, aliases,
members, indices, dereferences, nested expressions, continuations, type
queries and verified physical/macro/include/remapped origins are covered.
Pointer-to-callback slots, erased data pointers and numeric call results
remain quiet. No automatic repair is offered.

The native gate passes 72 dialect/target/encoding cases, 2,322 independent
cast checks and 864 API guards. Eighteen additional boundary cases pass,
including 15 actual compiler type rejections. The fixed image passes 53
product cases with eight damaged-model refusals, 50 adjacent cast cases and
all six selected regression suites. Ten final source inputs have zero lint
errors and 54 reviewed warnings. The build has zero FreeBASIC warnings,
15 inherited GCC advisories and one reviewed publisher advisory.
See [the policy contract](UPSTREAM-AUDIT-118-FUNCTION-POINTERS.md) and
[qualification](UPSTREAM-AUDIT-118-QUALIFICATION.json).

The product suite is registered in the 112-suite aggregate. No full aggregate
rerun, native Linux execution, fixture callback execution, shared installation,
commit or FBC change is claimed. Native access/flow work from .117 remains
available, but its incomplete initialization, scalar-membership and alias
providers do not gain completeness from these two cast policies.

## Previous checkpoint: 2026-10-07, ruleset 2026.10.117

The authoritative [progress ledger](audit-progress.json) remains at **804
open**: 429 deferred and 375 partial, down seven from the initial 811. Batch
.117 adds native value/location projections, guarded call effects, copyback
source identities and explicit unknown read-timing boundaries. It repairs a
reader assumption that rejected valid reverse-order string-copyback records.
No whole upstream entry closes: 804 to 804. There is no reliable ETA.

The native gate passes 76 cases, including a 72-case dialect/target/encoding
matrix, 25,386 independent projection checks, 1,240 API/stale/budget guards
and six damaged models. Six changed FreeBASIC inputs have zero source-advice
errors and 32 reviewed warnings. The fixed image builds with zero FreeBASIC
warnings, the prior 13 GCC warning identities/categories and two reviewed
array-capacity advisories. All nine selected product suites pass. The full
flow oracle passes 81 cases and 3,556,594 independent comparisons. The
[bounded qualification](UPSTREAM-INFRASTRUCTURE-117-QUALIFICATION.json)
binds these results to the then-qualified source and fixed candidate image.

`VALUE_USE` is a dependency, not a physical memory-read timestamp. Actual
emitted C shows why EV order alone cannot supply initialization or reaching
definitions. Whole-object scalar membership and alias/escape proofs remain
unfinished. See [the native access contract](SEMANTIC-NATIVE-ACCESS.md).
No FBC rebuild, shared installation, full aggregate rerun, native Linux
execution or complete rule-specific def/use provider is claimed.

## Previous checkpoint: 2026-10-07, ruleset 2026.10.116

The authoritative [progress ledger](audit-progress.json) still records **804
open**: 429 deferred and 375 partial. Batch .116 adds checked native child
actions, exact primitive value-view store receipts and conservative effect
boundaries. It repairs a signed-minimum flow-budget overflow and aggregate
verification discovery. No whole upstream proposition closes: 804 to 804.
There is no reliable ETA; infrastructure and rule closures are counted separately.

The native layer passes 12 dialect/target cases, 144 API guards and five damaged
evaluation models. Thirty signed/bulk budget boundaries pass. The full flow
oracle passes 81 cases and 3,556,594 independent comparisons. The new production
module and changed flow modules have no source-lint findings. Eight source
inputs have zero errors, 29 reviewed warnings and two advice notes after a
test-only suffix repair. The build has zero FreeBASIC warnings and the same
13 GCC warning identities/categories as .115. Selected product verification
is recorded separately in the qualification receipt.

`WholeView` is a spatial store receipt, not a whole-variable initialization or
scalar/nonaliasing classification. Calls remain barriers, and IIF alternatives
must not become unconditional actions. The complete def/use provider remains
unfinished. See [the native contracts](SEMANTIC-NATIVE-ACTIONS.md) and
[the .116 qualification](UPSTREAM-INFRASTRUCTURE-116-QUALIFICATION.json).
No FBC rebuild, shared installation, full aggregate rerun or native Linux
execution is claimed.

## Previous checkpoint: 2026-10-07, ruleset 2026.10.115

The authoritative [progress ledger](audit-progress.json) records 804 open
entries: 429 deferred and 375 partial. There are 174 mapped and 2,124 not
applicable entries in the fixed 3,102-entry catalog. The read-only
`tools/show_audit_progress.ps1` command verifies the inventory hash, recounts
all dispositions and catalog totals, and reports the latest batch change.
There is no reliable ETA: entries are not equal-sized tasks.

Batch .115 closes Clippy:invalid_upcast_comparisons and
Clippy:absurd_extreme_comparisons through FBL-NUM-043 and FBL-NUM-020. The
count goes 806 to 804, with two complete clients, no reopening and no new
exclusion. Shared inclusive interval unions preserve full-width integer
endpoints and disconnected signed-to-unsigned ranges. Native original casts,
selected operands and checked constant payloads supply the actual comparison
proof. Fresh decoded operators or macro invocation anchors publish atomically.
Several macro comparisons sharing an anchor do not acquire a fabricated truth
value for the whole macro. Evaluation and conversions are retained; there is
no source rewrite or claim of a complete control-flow access provider.

The fixed image passes 33,948,700 mathematical checks, 64 independent type
projections, 12 dialect/target combinations, 17 API guards, 55 product cases
including 11 damaged models, and 12 actual Windows runtime checks with four
operand calls. Nine modern and six compatibility suites pass. Source advice
checks 17 inputs with zero errors and 55 reviewed warnings. The production
build has no FreeBASIC warnings and the same 13 normalized GCC warnings as
.114. FBC and shared installations are untouched; a full aggregate rerun and
native Linux execution are not claimed. See [the .115 qualification](UPSTREAM-AUDIT-115-QUALIFICATION.json),
[integer domains](UPSTREAM-AUDIT-115-INTEGRAL-DOMAINS.md) and
[the adoption queue](integral-domain-adoption-queue-115.csv).

## Previous checkpoint: 2026-10-07, ruleset 2026.10.114

Batch .114 closes Ruff:RUF046 through original native cast type/value/storage
proof, taking the count from 807 to 806: 430 deferred, 376 partial and
172 mapped, with the same 2,124 exclusions and catalog membership. Typed-literal
replacement, alias-intent and general reinterpretation propositions remain
open; the expression-use membership index is infrastructure, not dead-code
proof. Twenty-one native policy cases, 50 product cases, 28 API guards,
27 Windows runtime controls, seven modern suites and six compatibility suites
pass. See [the historical .114 qualification](UPSTREAM-AUDIT-114-QUALIFICATION.json)
and [native casts](UPSTREAM-AUDIT-114-NATIVE-CASTS.md). That image was not
installed, and .115 supersedes its working-source snapshot.

## Previous checkpoint: 2026-10-07, ruleset 2026.10.113

The authoritative [progress ledger](audit-progress.json) records 807 open
entries: 431 deferred and 376 partial. There are 171 mapped and 2,124 not
applicable entries in the same 3,102-entry catalog.

Batch .113 closes Clippy:modulo_one through native FBL-NUM-033. The count went
808 to 807, with one new closure, no reopening and no new exclusion. Original
and selected primitive operands cover converted unit divisors, positive and
negative compound updates, native signed endpoints and Win32 helper lowering.
Macro anchors keep the strongest signed-boundary qualification. Evaluation,
conversions, storage and ByRef copies are retained; there is no source fix.
Shared nominal-coverage guards repair valid-source refusals in earlier numeric
passes without pretending that unsupported nominal conversions are primitive
numeric facts. This infrastructure work is not counted as another closure.

Twenty-one native matrix cases, 62 product cases including 12 damaged models,
19 API guards, 85 Windows runtime checks, 45 independent arithmetic cases,
53 identity regressions, 58 erasing regressions, 47 rounding regressions and
six compatibility suites pass. Eighteen FreeBASIC files lint with zero errors
and 54 reviewed warnings. The 13 GCC warnings are inherited complete messages;
the previous native reporting counter warning is absent in this build.
No FBC change, shared installation, full aggregate rerun or native Linux
execution is claimed. See [the .113 qualification](UPSTREAM-AUDIT-113-QUALIFICATION.json),
[unit remainder](UPSTREAM-AUDIT-113-MODULO-ONE.md) and
[shared numeric values](SEMANTIC-NUMERIC-VALUES.md). The next adoption is
[unnecessary numeric casts](NEXT-UNNECESSARY-NUMERIC-CAST-AUDIT.md).

## Previous checkpoint: 2026-10-07, ruleset 2026.10.112

The authoritative [progress ledger](audit-progress.json) records 808 open
entries: 431 deferred and 377 partial. There are 170 mapped and 2,124 not
applicable entries in the same 3,102-entry catalog.

Batch .112 closes Clippy:erasing_op through native FBL-NUM-031. The count went
809 to 808, with one new closure, no reopening and no new exclusion. Shared
scalar-value queries and atomic decoded-origin staging replace the simple
variable/literal-zero approximation. Numeric CONST snapshots now require
complete C payloads before a model can be accepted. Value erasure remains
separate from permission to discard evaluation or division faults.

Twenty-one native matrix cases, 58 product cases, 16 API guards, 76 Windows
runtime checks, 53 identity regressions, 47 rounding regressions and six
compatibility suites pass. Eighteen FreeBASIC files lint with zero errors and
56 reviewed warnings. One new GCC warning is reviewed through the emitted
counter initialization; the other 13 match the previous complete messages.
No FBC change, shared installation, full aggregate rerun or native Linux
execution is claimed. See [the .112 qualification](UPSTREAM-AUDIT-112-QUALIFICATION.json),
[erasing operations](UPSTREAM-AUDIT-112-INTEGER-ERASING.md) and
[shared numeric values](SEMANTIC-NUMERIC-VALUES.md). Modulo-one and casts remain
open; the next preparation is [modulo-one](NEXT-MODULO-ONE-AUDIT.md).

## Previous checkpoint: 2026-10-07, ruleset 2026.10.111

The authoritative [progress ledger](audit-progress.json) records 809 open
entries: 431 deferred and 378 partial. There are 169 mapped and 2,124 not
applicable entries, covering the same 3,102-entry catalog. No new exclusion
is used to lower the count. Later qualification receipts supersede historical
checkpoint descriptions below; the candidate is not a shared installation.

Batch .111 closes Clippy:identity_op through the native FBL-NUM-028 policy.
The count went 810 to 809, with one new closure, no reopenings and no new
inapplicability judgments. Constant-only evaluation and shared storage guards
replace the source-range approximation. Twenty-one native matrix cases,
53 product cases, 32 API guards, 117 actual Windows runtime checks, 47 rounding
regressions and six compatibility suites pass. Seventeen changed FreeBASIC
files lint with zero errors and 67 reviewed warnings. FBC was not changed or
rebuilt, and shared installations were not overwritten. See
[the .111 qualification](UPSTREAM-AUDIT-111-QUALIFICATION.json) and
[integer identities](UPSTREAM-AUDIT-111-INTEGER-IDENTITIES.md). Erasing operations
and casts remain open; infrastructure alone is not a completed rule.

## Previous checkpoint: 2026-10-07, ruleset 2026.10.110

Batch .110 reopened Ruff:RUF057 after an unsafe nested-cast ByRef finding,
then repaired and requalified it. The count went 810 to 811 to 810, with no
net new upstream closure. Shared native value-context guards now preserve
grouped and cast-hidden storage copies. Twenty-three native policy cases,
47 product cases, ten API guards, eleven actual runtime controls and six
affected compatibility suites pass. Eight changed FreeBASIC files lint with
zero errors and 32 reviewed warnings. FBC was not edited or rebuilt. See
[the .110 qualification](UPSTREAM-AUDIT-110-QUALIFICATION.json) and
[shared value context](SEMANTIC-VALUE-CONTEXT.md). Integer identities are next.

## Historical checkpoint: 2026-10-06, ruleset 2026.10.085

The .085 linter has 565 built-in rules. That is not the number of fully
covered upstream entries: several catalogs share one implementation, and an
upstream check can require more scope than the supported FreeBASIC subset.

| Upstream disposition | Entries | Meaning for completion |
| --- | ---: | --- |
| Not applicable | 2,130 | Reviewed, with a recorded language or API reason. |
| Mapped | 150 | Tested coverage of the useful FreeBASIC behavior. |
| Partial | 375 | Existing subset; unsupported scope still needs accounting. |
| Deferred | 447 | Potentially useful behavior, not implemented safely yet. |
| Unreviewed | 0 | Every entry in the current snapshot has an individual decision. |
| Total | 3,102 | Inventory size, not an implementation count. |

All five current source snapshots have no unreviewed entries. Their partial
and deferred entries do not thereby become complete. There are 822 entries in
the deferred and partial groups combined. Not all require a
separate new rule, but the full implementation goal remains open.

The first October 1 implementation checkpoint below had 804 unreviewed
entries in a 3,093-entry catalog. The current count is zero after catalog
refreshes raised the inventory to 3,102. This is review progress, not 804
new linter checks. The 2026.10.015 batch classified 64 previously unreviewed
entries and added one diagnostic. The 2026.10.016 batch adds five
diagnostics and moves six previously deferred entries to partial implemented
coverage. It does not classify any additional unreviewed entry. The
2026.10.017 batch adds two diagnostics and improves the existing exact-receiver
check. Three unreviewed and two deferred entries move to partial implemented
coverage; three existing partial receiver mappings receive updated scope.
The 2026.10.018 batch adds three enum diagnostics and replaces the
schema-20 literal-only cast implementation with exact compiler values. One
unreviewed Ruff entry and two deferred clang-tidy entries move to partial
implemented coverage. The combined unfinished count remains 1,255 because
partial coverage is not completion.
The 2026.10.019 batch adds an independent semantic-availability CI gate,
not a new source diagnostic. It individually reviews the remaining 105 Pylint
entries: 62 are not applicable, 36 are deferred and seven have partial existing
coverage. Thus unreviewed falls by 105 and the combined unfinished count falls
by 62. No deferred or partial rule is promoted to complete in this batch.
The 2026.10.020 batch implements ancestor-depth policy and reviews the final
140 clang-tidy entries. Checkpoint 38 reviews all 209 remaining Ruff entries:
146 not applicable, 53 deferred and ten related partial mappings. It also
corrects two prior Pylint decisions. No new source diagnostic is added by
that review. Ruleset .021 replaces the two fake include-path predicates with
tested compiler-opened-path consumers and is installed. One deferred include
entry moves to partial coverage, not full coverage. The detailed entries
distinguish implementation, review decisions and remaining gaps.

Ruleset .022 adds two compiler-backed modern LET checks: repeated destination
storage and unused automatic scalar destinations. Three deferred Ruff/Pylint
entries move to tested partial coverage; no additional catalog review is
counted and no partial entry is claimed complete.

Ruleset .023 adds two compiler-backed C format checks: invalid printf grammar
and promoted argument types. Existing count checks now consume compiler
constants and more physical call forms. Four deferred grammar/type entries
move to partial coverage; a fifth stale deferred count mapping is corrected
to existing partial coverage. The unfinished count remains 971. This is an
implementation batch, not another review of all upstream rule names.

Ruleset .024 adds compiler-valued comparisons in ordinary expressions and
expands constant-test checks to complete physical If/ElseIf/IIf test slots.
Assignments, returns, headers and continuations no longer depend on the old
whole-single-line-If approximation. Four existing partial mappings receive
updated tested scope, with no disposition change or whole-catalog re-review.

Ruleset .025 strengthens seven arithmetic and For-step checks with exact
compiler operator, type, value and binding facts. It adds an independent
integer-division/remainder policy and retires a name-specific unchecked-divisor
claim. Nine existing partial mappings receive updated tested scope. All
eighteen suites pass on the installed bytes; this does not close those nine
upstream mappings or reduce the unfinished count.

Ruleset .026 replaces the guessed Select Case checks with compiler-valued
comparison coverage and adds an independent non-enum fallback policy. One
deferred overlap entry moves to tested partial coverage. Sixty focused cases
and all nineteen regression suites pass on the tested bytes. The same binary
is installed with .025 retained for rollback. No partial upstream entry is
promoted to complete.

Ruleset .027 completes the raw-source control checks across declared wide
encodings and adds three missing upstream characters. Thirteen partial
Pylint/Ruff/Clippy entries move to mapped coverage through one shared existing
diagnostic, not thirteen new rules. The distinct clang-tidy decoded-string and
context-balancing check remains partial. All twenty suites pass on the tested
bytes, including 139 focused Unicode cases. The unfinished count falls from
971 to 958; the full implementation goal is still open.

The rejected 2026.10.029 candidate broadens compiler-bound self-assignment
detection. The .030 replacement repairs effectful-accessor handling and
replaces reciprocal-copy name matching with compiler-bound places. Its first
candidate also lost the pointee type on folded addresses; the installed
replacement retains datatype and subtype. All 23 regression suites and 47
installed focused cases pass. Both mappings remain partial. A separate
evidence review corrects two old claims:
Clippy's `almost_swapped` moves from mapped to partial because general places
and declaration-initializer pairs are not yet handled; clang-tidy's
`bugprone-unhandled-self-assignment` moves from partial to deferred because
built-in copy-site detection does not inspect a user assignment operator's
body. These corrections explain the current 959 unfinished entries. They do
not remove implemented features. That .030 verification and installation
completed before the subsequent checkpoints.

For subsequent passes, implement recorded partial/deferred gaps in related
catalog families, keep implementation separate from classifications, and build/test a
coherent implementation batch before installation. Previously fixed compiler-
family and string-name issues stay in the regression suite instead of being
re-audited as new work. Each checkpoint must report the inventory delta, actual
implemented checks, tests, and unresolved scope separately.

## Source catalogs

The full catalogs were initially checked on 2026-09-28. Their contents change
over time; the inventory records the version and extraction date per row. A
targeted review of an official rule page does not refresh the other source
catalogs or justify a whole-catalog coverage claim.

| Catalog | Reviewed source | Snapshot notes |
| --- | --- | --- |
| Ruff | [Rules](https://docs.astral.sh/ruff/rules/) | The current 2026-10-02 snapshot contains 970 IDs, including Pylint-derived `PL` checks and removed-rule entries. The parser verifies that every rule-code table cell was captured. |
| Clippy | [Stable lint index](https://rust-lang.github.io/rust-clippy/stable/index.html) | The 2026-10-02 snapshot contains 830 active lint cards and 17 cards in the deprecated group. The inventory preserves all 847 cards; its generator checks the active-card count against the page badge. |
| Pylint | [Messages overview](https://pylint.pycqa.org/en/latest/user_guide/messages/messages_overview.html) | The inventory's 2026-10-02 Pylint 4.2.0-dev0 snapshot contains 573 distinct message/code pairs, including renamed and deleted entries. |
| clang-tidy | [Checks list](https://clang.llvm.org/extra/clang-tidy/checks/list.html) | The 24.0.0git in-progress snapshot contains 591 check pages. |
| Rubberduck | [Code Inspections](https://github.com/rubberduck-vba/Rubberduck/wiki/Code-Inspections) and its linked [inspection catalog](https://rubberduckvba.com/inspections) | The archived `next` branch at `fae50adab188` contains 121 concrete inspection classes; the inventory pins each class to that commit. |

The full 3,102-entry source snapshot is in
[UPSTREAM-RULE-INVENTORY.csv](UPSTREAM-RULE-INVENTORY.csv), generated by
`generate_upstream_rule_inventory.ps1`. Entries with the same behavior in
different catalogs remain separate rows; review status is preserved by
catalog, ID, and name when refreshing. Current disposition totals appear in
the latest dated entry. The list is an inventory, not evidence that the audit
is complete.

## 2026-09-29 clang-tidy pass

Reviewed 20 related clang-tidy entries, including aliases for the same primary
checks: 9 deferred, 1 mapped, 5 not applicable, and 5 partial after the follow-up
below. This moves the inventory from 1,334 to 1,354 assessed entries out of
3,093, leaving 1,739 unreviewed. Added `FBL-STYLE-002` for the FreeBASIC analogue of lowercase
`L`/`LL` integer suffixes. Its fixtures cover decimal and based literals,
uppercase and unsigned suffix boundaries, and comment/string text. Both
fixtures compile with FBC, and the proposed-rule, recurring-rule, repair, and
product-CLI regression suites pass.

The pass also verified that FBC's `Print` and `LPrint` runtime paths format
`Byte`/`UByte` numerically, so clang-tidy's C++ character-stream warning has no
direct FreeBASIC counterpart. The initial review deferred array
allocation/deallocation mismatch because `FBL-PTR-022` tracks only `New` versus
`Allocate` families and the semantic sidecar does not preserve scalar-versus-
array operator provenance. The follow-up below adds a narrow tested analogue
using source shape plus compiler-confirmed binding identity.

Follow-up implemented `FBL-PTR-032` without extending FBC: schema-12 `B`
records bind a direct local declaration and its sole direct deallocation
reference to one compiler symbol, while exact physical source syntax supplies
the scalar/array operator shape that FBC lowering removes from the exported AST.
The rule also requires a schema-12 `I` destructor-call fact for the pointed-to
UDT. This keeps trivial-type mismatches quiet because FreeBASIC does not need
an array cookie for those types. The sidecar currently exports destructor
evidence at emitted cleanup sites, not as a declaration capability, so a UDT
with no observed destructor-call fact is intentionally left unreported. Fixtures
cover both mismatch directions, both matching forms, reassignment, a trivial
type control, compiler-less silence, and a default-profile run. Broader alias
and control-flow analysis remains excluded; the upstream row is therefore
partial, not mapped.

CERT aliases share their primary check's disposition. `cert-dcl03-c` and
`misc-static-assert` map partially to `FBL-TEST-006`; FreeBASIC has `#assert`,
but FBL-TEST-006 only recognizes direct literal conditions. Variadic-function
policy remains deferred because a safe rule must distinguish local definitions
from required C ABI imports.

Clippy's assign_op_pattern is covered only where the compiler confirms
built-in numeric operands and the source form is a simple self-addition or
subtraction. The tests also keep UDT overloads, strings, nested expressions,
and compiler-less analysis outside the finding set. The deprecated assign_ops
entry is recorded as not applicable because it is a no-op.

The related misrefactored_assign_op entry maps to FBL-ASSIGN-004 for simple
numeric += and -= statements whose built-in right-hand operation includes the
same target. It remains a warning without an automatic fix because the pattern
can be intentional; overloaded and nested expressions are excluded.

Clippy's bad_bit_mask maps partially to FBL-NUM-019. FreeBASIC requires the
integer And/Or expression to be parenthesized before its comparison; the rule
uses exact compiler AST spans to check the actual operators and result type.
It handles nonnegative decimal, hexadecimal, octal, and binary literals through
unsigned 32-bit max. Equality and inequality report incompatible forced bits;
ordered And cases are limited to masks that keep signed results nonnegative,
and ordered Or cases require an unsigned result. Negative or named constants,
larger literals, overloaded operators, multiline/nonphysical spans, and
compiler-less analysis remain excluded.

Clippy's `absurd_extreme_comparisons` maps partially to FBL-NUM-020. Fblint
requires an exact, same-line compiler AST comparison between a simple resolved
integer or Boolean variable and an integer literal. It checks type boundaries,
including FreeBASIC's Boolean range of -1 through 0, and handles FBC's
canonicalized constant-left comparisons. Compiler `N`/`S` datatype IDs are
decoded only for the inspected 1.20.4 compiler version. Calls, fields, arrays, named
constants, overloads, unknown target-sized types, and compiler-less analysis
remain outside the checked subset.

Clippy's `eq_op` covers equal operands across comparisons, logical and bitwise
operators, subtraction, and division. FBL-NUM-021 ports the comparison subset:
an exact same-line compiler AST comparison must use the same simple identifier
on both sides, and the compiler must resolve it to a built-in integer type.
Floating-point comparisons are excluded because NaN is not reflexive; calls,
compound expressions, overloads, and compiler-less analysis are excluded as
well. The other operator families need separate side-effect and type checks.

Clippy's `double_comparisons` maps partially to FBL-BOOL-016. The rule checks
exact same-line schema-4/schema-8/schema-9 logical AST nodes joining two comparisons of the same
pair of simple built-in integer variables. It covers the six equality/order
combinations through `And`, `Or`, `AndAlso`, and `OrElse`, including reversed
operand order. Calls, compound operands, non-integer values, overloaded
operators, multiline/nonphysical spans, and compiler-less analysis are
excluded. It reports a hint only and does not rewrite source.

Clippy's `float_equality_without_abs` is not applicable as documented. The
check recognizes Rust's associated floating-point `EPSILON` constants in
one-sided subtraction comparisons. FreeBASIC has no corresponding standard
constant; user-defined tolerances can have project-specific meaning, and a
one-sided comparison may be intentional.

Clippy's `float_arithmetic` is a restriction lint allowed by default. FBL-NUM-
022 preserves that default and only runs when explicitly selected. It checks
compiler-confirmed same-line schema-4/schema-8/schema-9 addition, subtraction, multiplication,
and division nodes whose result type is `Single` or `Double`. Constant-folded,
power, and unary operations, nonphysical or multiline spans, and compiler-less
analysis are outside the supported subset.

Clippy's `lossy_float_literal` is also a restriction lint allowed by default.
FBL-NUM-023 preserves that default and only runs when selected. It checks direct
whole-number decimal floating literals assigned to simple, compiler-resolved
local `Single` or `Double` variables, including declaration initializers, later
assignments, and explicit `F`, `!`, or `#` suffixes. Module-level variables are
not yet represented by the linter's scoped type lookup. Exactness uses the 24-
or 53-bit significand width
and the value's required low zero bits, not a host floating-point conversion.
Exponent notation, nonzero fractional parts, arithmetic, bare integer
literals, values outside `ULongInt`, ambiguous targets, compiler-less runs,
and unsuffixed QB-mode literals assigned to `Double` remain outside the tested
subset.

Clippy's `cast_possible_truncation`, `cast_possible_wrap`,
`cast_precision_loss`, and `cast_sign_loss` are pedantic lints allowed by
default. FBL-NUM-024 preserves that default and only runs when selected. It
checks same-line direct `C*` and `CAST` conversions of one simple variable,
using compiler-confirmed source and destination types to detect fixed-width
integer range/sign changes, floating-to-integer conversion, and insufficient
floating significand precision. The check skips target-sized `Integer` and
`UInteger`, literals, compound expressions, calls, fields, arrays, ambiguous
or nonphysical/multiline ranges, comments, strings, non-ASCII source, and
compiler-less analysis. Clippy's `cast_lossless` has no FreeBASIC equivalent:
its recommendation depends on Rust's checked `From` conversion API, while
FreeBASIC's explicit `C*`/`CAST` forms do not provide the same guarantee.

Clippy's `cast_abs_to_unsigned` warns because a signed absolute value cannot
represent the magnitude of that type's minimum value. FreeBASIC's `Abs()` has
the same boundary case. FBL-NUM-025 is opt-in and recognizes an unsigned
`C*`/`CAST` conversion around the built-in `Abs()` of one simple signed integer
variable. It requires exact schema-4/schema-8/schema-9 AST spans and compiler-confirmed widths,
and warns only when `Abs()` is not promoted to a wider integer type. Thus
`Byte`/`Short` inputs promoted to a wider operation are quiet. Unknown
target-sized widths, UDT overloads, floating/unsigned inputs, expressions,
calls, comments/strings, multiline or nonphysical spans, and compiler-less
analysis remain outside this subset. No automatic rewrite is suggested,
because FreeBASIC has no universal unsigned-absolute-value intrinsic.

Clippy's `cast_nan_to_int` flags a known NaN converted to an integer. FreeBASIC
documents out-of-range floating-to-integer conversions as undefined, and its
compiler reports warning 25 for constant-conversion overflow, including NaN
and infinity cases. FBL-NUM-026 surfaces that compiler finding on the root
source line when a complete 1.20.4 semantic model and successful compile are
available. This is broader than NaN-to-integer and therefore a partial mapping;
included-file diagnostics, unsupported compiler versions, incomplete output,
and compiler-less runs are excluded. There is no automatic fix because a
replacement value or error path must be chosen by the program.

Clippy's `integer_division` is a restriction lint allowed by default. FreeBASIC
uses `\` for integer division while `/` performs floating-point division, so
FBL-NUM-027 is an opt-in review reminder for the fractional part discarded by
the built-in `\` and `\=` operators. It relies on FBC 1.20.4 AST facts,
physical source spans, and a quote/comment-aware source check when compound
assignment leaves no exact operator span. Constant-folded operations are
checked only when the compiler preserves their exact source span. Mixed-type
expressions for which FBC emits no integer-division operator node, overloaded
operators, `Mod`, `/`, compiler-less analysis, and nonphysical or multiline
code are excluded. The rule does not propose a rewrite because integer
division may be intentional.

Clippy's `float_cmp` and `float_cmp_const` map partially to FBL-NUM-013. With
an authoritative schema-v4 compiler model, it checks exact same-line `=` and
`<>` expressions whose operands are simple built-in numeric variables or
recognized numeric literals. A compiler-confirmed `Single`/`Double` operand or
a floating literal is required, and comparisons with numeric zero are exempt.
The supported literal forms include decimal points, `E`/`D` exponents, and
`F`/`!`/`#` suffixes. Procedures whose names contain `EQ` are excluded. Calls,
compound expressions, fields, indexes, overloaded operators, unresolved named
constants, nonphysical or multiline spans, non-ASCII source lines, and
compiler-less type checks remain outside this subset. Compiler-less mode keeps
the older decimal-literal heuristic, so it is intentionally less precise.
FBC can constant-fold literal-only comparisons and omit their binary operator
from the sidecar; Fblint checks those only when the compiler recorded the exact
physical range as a constant expression, then independently verifies that the
source contains two direct nonzero floating literals.

## Reviewed mappings

| Upstream catalog | Entry | Disposition | Fblint coverage and limits |
| --- | --- | --- | --- |
| clang-tidy | bugprone-branch-clone | partial | FBL-BOOL-009 covers exact one-statement inline If/Else duplicates. It does not compare block branches, ElseIf or Select Case chains, conditional expressions, or normalized bodies. |
| Clippy | `allow_attributes` | partial | `FBL-DOC-SUP-004` reports when an honored line-level suppression hides no enabled finding, like Clippy's expected-suppression behavior. It requires `--honor-suppressions` and `--report-unused-suppressions`; global suppression settings and source rewrites are not covered. |
| Clippy | `allow_attributes_without_reason` | partial | Opt-in `FBL-DOC-SUP-005` requires a non-empty `REASON: explanation` on accepted line- and next-line `FB-LINTER`/`FBLINT` directives and line-level `NOLINT` suppressions. It checks presence, not accuracy, and does not inspect project configuration or unsupported file-level suppressions. |
| Clippy | `if_same_then_else` | partial | `FBL-BOOL-009` reports a single-line `If` when each arm contains one statement and their source text is identical after trimming. It skips block forms, multi-statement colon forms, continued lines, nested `If` in the `Then` arm, and textually different bodies. |
| Clippy | `needless_bitwise_bool` | partial | `FBL-NUM-007` requires FBC 1.20.4 schema-12 expression, binding, and symbol facts. It checks same-line built-in Boolean `And`/`Or` only when both operands are compiler-bound Boolean identifiers, each an automatic local, `ByVal` parameter, or constant. Calls, comparisons, fields, arrays, module variables, `Static`/`ByRef` aliases, overloads, other bitwise operators, multiline/non-ASCII source, and compiler-less runs are excluded. |
| Clippy | `needless_else` | partial | `FBL-CF-009` reports empty multiline `Else` bodies in visible physical source, including comment-only bodies. Inline forms, continued structures, and compiler or macro expansions are outside its tracked branch model. |
| Clippy | `needless_bool` | partial | `FBL-BOOL-015` reports exact adjacent multiline `If`/`Else` branches returning opposite Boolean literals only when the condition has a compiler-confirmed Boolean type. Numeric/truthy conditions, assignments, extra statements, mixed branches, ambiguous spans, and nonphysical source are excluded. |
| Clippy | `needless_bool_assign` | partial | `FBL-BOOL-015` reports exact adjacent multiline branches assigning opposite Boolean literals to the same compiler-confirmed Boolean variable, and requires a compiler-confirmed Boolean condition. Numeric targets, returns, extra statements, mixed forms, and uncertain spans are excluded. |
| Clippy | `needless_late_init` | deferred | A typed `Dim` followed by an initializer may be simplifiable, but FBLint does not yet prove first assignment, declaration scope, or complete branch coverage for this rewrite. |
| Clippy | `needless_pass_by_value` | deferred | ByVal can copy large FreeBASIC UDTs, but recommending ByRef Const needs type, visibility, overload, and full-use analysis and must account for API compatibility. |
| Clippy | `needless_range_loop` | deferred | FreeBASIC `For Each` is a possible counterpart when an index is used only for array access, but semantic array-index and index-use analysis is not implemented. |
| Clippy | `needless_type_cast` | deferred | A safe whole-binding cast simplification needs all-use analysis and must preserve conversion width, signedness, overload resolution, and public API behavior. |
| Clippy | `approx_constant` | not applicable | This lint compares literals with named constants in Rust's standard library. FreeBASIC has no standard mathematical-constant catalog; applications define their own constants and may intentionally choose different precision. |
| Clippy | `bool_to_int_with_if` | partial | Opt-in `FBL-BOOL-017` checks exact adjacent multiline branches returning opposite bare `1`/`0` literals only for compiler-confirmed Boolean conditions. Since FreeBASIC `TRUE` is `-1`, it recommends `Abs(CInt(condition))` (or the negated condition for reversed branches), not a direct cast. Numeric conditions, comparison expressions the sidecar types as `Integer`, assignments, extra statements, other literals, ambiguous spans, and compiler-less analysis are excluded. |
| Clippy | `manual_clamp` | not applicable | FreeBASIC has no standard clamp function or method. Project-specific `Min`/`Max` helpers may differ in NaN handling, bound order, overload behavior, and repeated argument evaluation, so there is no portable replacement. |
| Clippy | `manual_range_contains` | not applicable | FreeBASIC has no standard range value with a `Contains` method; direct `AndAlso` comparisons are the language-level range test. A project-specific wrapper is not a portable simplification. |
| Clippy | `identity_op` | partial | `FBL-NUM-028` is opt-in and checks built-in integer `x + 0`, `0 + x`, `x - 0`, `x * 1`, `1 * x`, and FreeBASIC integer-division `x \ 1` when the variable and expression retain the same known width and signedness. Schema-v4 physical BOP spans are matched to the source operator because FBC can normalize subtraction by zero to an addition node. Only a simple compiler-resolved variable and a literal decimal `0`/`1` are accepted; target-sized types need known width. Named constants, calls, overloads, promoted/mixed types, floats, `/`, `Mod`, bitwise identities, multiline/nonphysical or non-ASCII source, and compiler-less analysis are excluded. |
| Clippy | `double_comparisons` | partial | `FBL-BOOL-016` checks exact same-line schema-4/schema-8/schema-9 logical AST nodes containing two comparisons of the same pair of simple built-in integer variables. It covers six equality/order combinations through `And`/`Or`/`AndAlso`/`OrElse`, including reversed operand order. Calls, compound operands, non-integers, overloads, multiline/nonphysical spans, and compiler-less analysis are excluded. |
| Clippy | `float_arithmetic` | partial | `FBL-NUM-022` is disabled unless explicitly selected, preserving the upstream restriction lint's allow default. It checks compiler-confirmed same-line addition, subtraction, multiplication, and division nodes whose result is `Single` or `Double`; constant-folded, power, unary, nonphysical/multiline, and compiler-less cases are excluded. |
| Clippy | `lossy_float_literal` | partial | `FBL-NUM-023` is opt-in and checks direct decimal whole-number floating literals assigned to compiler-resolved local `Single`/`Double` variables, including declaration initializers, later assignments, and explicit `F`/`!`/`#` suffixes. It tests representability with 24-/53-bit significand precision. Module-level variables, exponent forms, fractional values, arithmetic, bare integer literals, ambiguous targets, compiler-less runs, values above `ULongInt`, and unsuffixed QB-mode literals assigned to `Double` are excluded. |
| Clippy | `cast_possible_truncation` | partial | `FBL-NUM-024` is opt-in and compares fixed-width source/destination types for same-line direct `C*` or `CAST` conversions of one simple variable. It checks integer range/sign changes, floating-to-integer conversion, and precision loss; literals, compound expressions, calls, fields, arrays, target-sized `Integer`/`UInteger`, ambiguous/nonphysical or multiline spans, comments/strings, non-ASCII lines, and compiler-less analysis are excluded. |
| Clippy | `cast_abs_to_unsigned` | partial | `FBL-NUM-025` is opt-in and recognizes an unsigned `C*`/`CAST` conversion around the built-in `Abs()` of one simple signed integer variable. Exact compiler AST spans and resolved widths are required; a warning is emitted only when `Abs()` is no wider than its input. Promoted narrow inputs, unknown target-sized widths, overloads, floats, unsigned inputs, expressions, calls, nonphysical/multiline spans, and compiler-less analysis are excluded. |
| Clippy | `cast_nan_to_int` | partial | `FBL-NUM-026` surfaces FBC 1.20.4 warning 25 for constant-conversion overflow on the analyzed root source line, including known NaN/infinity-to-integer cases. It is broader than the upstream NaN-only check and excludes included files, compiler errors, unsupported compiler versions, truncated or malformed output, and compiler-less runs. |
| Clippy | `cast_possible_wrap` | partial | Shared `FBL-NUM-024` coverage includes unsigned-to-signed direct casts of equal or smaller fixed width; target-sized types and non-simple operands are excluded. |
| Clippy | `cast_precision_loss` | partial | Shared `FBL-NUM-024` coverage compares fixed-width integer value bits against compiler-confirmed `Single`/`Double` precision (24/53 bits); target-sized types and non-simple operands are excluded. |
| Clippy | `cast_sign_loss` | partial | Shared `FBL-NUM-024` coverage includes direct signed-to-unsigned casts of fixed-width types; target-sized types and non-simple operands are excluded. |
| Clippy | `cast_lossless` | not applicable | Rust's check recommends a `From` conversion that remains guaranteed lossless as source types change. FreeBASIC's explicit `C*`/`CAST` forms have no equivalent checked conversion API, so there is no behavior-preserving style rewrite. |
| Clippy | `float_equality_without_abs` | not applicable | The lint recognizes Rust's associated floating-point `EPSILON` constants in one-sided subtraction comparisons. FreeBASIC has no corresponding standard constant, and guessing the semantics of user-defined tolerances would not be reliable. |
| Clippy | assign_op_pattern | partial | FBL-ASSIGN-003 reports compiler-confirmed built-in numeric name = name + operand and subtraction forms as informational hints when the right operand is a numeric variable or decimal integer literal. It excludes commuted forms, other operators, type-suffixed names, nested expressions, overloaded operations, and compiler-less fallback. |
| Clippy | assign_ops | not applicable | The current Clippy entry is deprecated and explicitly has no behavior to reproduce. |
| Clippy | `bad_bit_mask` | `partial` | `FBL-NUM-019` checks exact same-line physical schema-4/schema-8/schema-9 AST spans for parenthesized built-in integer `And`/`Or` masks compared with nonnegative decimal, hexadecimal, octal, or binary literals through unsigned 32-bit max. Equality/inequality report incompatible forced bits; ordered `And` cases require masks below the signed sign bit, and ordered `Or` cases require unsigned results. Named/negative/larger constants, overloaded operators, multiline/nonphysical spans, and compiler-less analysis are skipped. |
| Clippy | `absurd_extreme_comparisons` | partial | `FBL-NUM-020` checks exact same-line schema-4/schema-8/schema-9 comparison spans for a simple resolved integer/Boolean variable against an integer literal, including reversed operands. `N`/`S` datatype decoding is pinned to 1.20.4; functions, fields, arrays, named constants, overloads, unknown target-sized widths, and compiler-less analysis are skipped. |
| Clippy | `eq_op` | partial | `FBL-NUM-021` checks exact same-line schema-4/schema-8/schema-9 comparisons where both operands are the same simple identifier and the compiler resolves it as a built-in integer. Parenthesized identifiers, case-insensitive names, and all six comparison operators are tested. Floats, Booleans, strings, calls, compound operands, fields, indexes, overloads, nonphysical/multiline/non-ASCII spans, compiler-less analysis, and Clippy's logical/bitwise/arithmetic operator cases are excluded. |
| Clippy | `float_cmp` | partial | `FBL-NUM-013` checks exact same-line schema-4/schema-8/schema-9 `=`/`<>` expressions with simple built-in numeric operands, requiring a compiler-confirmed `Single`/`Double` variable or recognized floating literal. Numeric zero is exempt and procedures with `EQ` in their name are skipped. Calls, compound expressions, fields, indexes, overloaded operators, unresolved named constants, nonphysical/multiline/non-ASCII spans, and compiler-less type checks are excluded; compiler-less mode retains the older decimal-literal heuristic. |
| Clippy | `float_cmp_const` | partial | `FBL-NUM-013` includes direct comparisons between recognized nonzero floating literals, including decimal, `E`/`D` exponent, and `F`/`!`/`#` suffix forms. For constant-folded comparisons it requires the compiler's exact physical constant-expression span before checking the original source tokens. Arithmetic expressions, unresolved named constants, nonphysical/multiline/non-ASCII spans, and compiler-less type checks are not covered. |
| Clippy | `integer_division` | partial | `FBL-NUM-027` is opt-in to preserve Clippy's allow-by-default behavior. It uses FBC 1.20.4 AST facts for built-in `\` and `\=` integer operations, exact physical spans for normal and folded expressions, and root-source checks for compound assignment. Mixed-type expressions without a retained integer-division operator node, overloads, `/`, `Mod`, included files, nonphysical/multiline or non-ASCII source, and compiler-less analysis are excluded. |
| Clippy | misrefactored_assign_op | partial | FBL-ASSIGN-004 warns on compiler-confirmed numeric += or -= expressions with exactly two simple numeric operands where one is the target again. Only same-operator addition/subtraction and numeric variables or decimal integer literals are covered; nested expressions, overloaded operations, type-suffixed names, and compiler-less fallback are excluded. |
| Clippy | `almost_swapped` | `mapped` | `FBL-ASSIGN-001` warns on adjacent reciprocal copies of bare identifiers. It excludes expressions, declarations, branch boundaries, and function-result identifiers. ByRef aliasing remains a reason to review the warning. |
| Clippy | `manual_swap` | `mapped` | `FBL-ASSIGN-002` gives an informational hint for a three-assignment numeric swap only when the compiler confirms identical numeric type identities. It does not offer an automatic rewrite because ByRef aliasing may affect behavior. |
| clang-tidy | `misc-unused-parameters` | `partial` | `FBL-DATA-001` is opt-in and reports unread and unwritten parameters only in explicitly `Private`, unqualified module-level `Sub` and `Function` definitions using the default calling convention. Public/default-visible routines, qualified methods, C calling conventions, aliases, underscore-prefixed parameters, and parameters read or written in the body are excluded. Routines containing preprocessor directives, macro calls, or inline assembly are skipped; private callback registration is not traced. |
| Pylint | `W0613` (`unused-argument`) | `partial` | Shared coverage is `FBL-DATA-001`; it is restricted to explicitly private module-level procedures and skips methods, external bindings, macro/preprocessor/inline-assembly bodies, and underscore-prefixed names. Project-wide callback registration is not modeled. |
| Rubberduck | `VariableNotUsed` | `partial` | `FBL311` covers assigned unread locals and compiler-confirmed never-read scalar-like locals. The pinned inspection targets `DeclarationType.Variable`, so it does not cover procedure parameters; unassigned aggregates, semantic fallback, globals, and Rubberduck's full reference/exposed-class analysis remain outside the mapping. |
| Rubberduck | [`ProcedureNotUsed`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ProcedureNotUsedInspection.cs) | `partial` | `FBL-DATA-003` checks explicitly private module-level procedures in a root `.bas` file using compiler binding IDs and procedure spans. Calls, procedure addresses, included-source references, overload identity, and self-recursion are handled semantically. Public/member APIs, host callbacks, inactive build configurations, and project-wide uses are outside the supported subset. |
| Rubberduck | [`FunctionReturnValueAlwaysDiscarded`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/FunctionReturnValueAlwaysDiscardedInspection.cs) | `partial` | `FBL-DATA-005` checks explicit private module-level functions in the root `.bas` file. FBC 1.20.4 schema-12 AST call parents distinguish bare statement calls from calls nested in value expressions; exact binding IDs and symbol-level reference counts require every root-source reference to be a direct discarded call. Address-taking, includes, nonphysical references, other compiler versions, incomplete models, and public/member functions are excluded. |
| Rubberduck | [`AssignedByValParameter`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/AssignedByValParameterInspection.cs) | `partial` | With complete FBC 1.20.4 schema-12 symbol and binding facts, `FBL-DATA-004` recognizes effective `ByVal` mode, including type- or `OPTION BYVAL`-selected defaults; compiler-less mode retains the explicit-`ByVal` fallback. It reports direct and compound assignments and `For` control writes. Pointer/member/index writes, macro/assembly writes, and writes in conditional-preprocessor branches remain outside the subset. |
| Rubberduck | [`ParameterCanBeByVal`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ParameterCanBeByValInspection.cs) | `deferred` | A sound recommendation needs parameter-mode resolution at every call plus array/UDT, callback, event, and interface context. FBLint cannot currently prove whether each ByRef value is forwarded to another ByRef formal, and changing mode can alter aliasing and copying. |
| Rubberduck | [`MisleadingByRefParameter`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/MisleadingByRefParameterInspection.cs) | `not applicable` | Its warning depends on VBA property setters implicitly treating the value parameter as ByVal despite a ByRef spelling. FreeBASIC property parameters follow ordinary FreeBASIC mode rules; the setter has no matching implicit override. |
| Rubberduck | [`RedundantByRefModifier`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/RedundantByRefModifierInspection.cs) | `not applicable` | VBA has a uniform implicit ByRef default. FreeBASIC's default depends on dialect, `OPTION BYVAL`, and parameter type, so removing an explicit ByRef can change program behavior. |
| Ruff | `ARG001` (`unused-function-argument`) | `partial` | `FBL-DATA-001` reports only parameters in explicitly private, unqualified module-level `Sub` and `Function` definitions with the default calling convention. It ignores underscore-prefixed names and parameters written by the routine, skips macro/preprocessor/inline-assembly bodies, and does not trace private callback registration. Ruff's method-argument checks remain deferred. |
| Ruff | `PLR1716` (`boolean-chained-comparison`) | `partial` | `FBL-BOOL-013` checks exact token ranges from compiler semantic-model v3/v4 physical expression spans in the analyzed source file. Coverage includes declaration initializers, assignment RHSs, PRINT and call arguments, inline IF tails, CASE selectors, RETURN expressions, and conditions. Semantic span checks currently require one ASCII-only physical source line; included-file spans, macro-expanded/nonphysical ranges, multiline expressions, and non-ASCII lines are excluded. The tokenizer remains a fallback for conditions. |
| Pylint | `R1716` (`chained-comparison`) | `partial` | Same FreeBASIC behavior and expression-span coverage as Ruff `PLR1716`; the same physical-line, source-file, and ASCII boundaries apply. |
| Pylint | `R1738` (`chained-comparison-all-equal`) | `partial` | Equality-only chains are included in the same expression-span coverage as Ruff `PLR1716`; the same boundaries apply. |
| clang-tidy | `bugprone-chained-comparison` | `partial` | The documented behavior is directly relevant: FreeBASIC evaluates `1 < 0 < 1` left-to-right, so the first result (false/zero) is compared with `1`. A compiler-executed probe confirms this behavior. `FBL-BOOL-013` now checks physical single-line expression spans as well as conditions, with the limitations recorded for Ruff `PLR1716`. |
| clang-tidy | `bugprone-suspicious-realloc-usage` | `partial` | `FBL802` checks direct same-line assignment where the exact first argument to `ReAllocate` is the assignment target and the size is not literal zero. `FBL-PTR-006` delegates to the same helper. FreeBASIC's zero-size call explicitly deallocates and returns null, so that case is safe. Qualified/member calls and assignments through a temporary are excluded. Aliases, path-sensitive flow, and multiline calls are not modeled; no automatic rewrite is offered. |
| clang-tidy | `bugprone-unused-return-value` | `partial` | `FBL-ERR-009` and `FBL-RET-008` flag direct standalone same-line calls to `GetMouse`, `GetJoystick`, their QB aliases, and explicitly named `FALLIBLE_` routines. Captured/tested results, nested/output expressions, qualified calls, and continued calls are excluded. Clang-Tidy allows configurable broad function and return-type lists; FBLint does not infer must-use semantics for arbitrary functions. |
| Rubberduck | `FunctionReturnValueDiscarded` | `partial` | `FBL-RET-008` covers same-line discarded calls only for known gfxlib status functions and user-defined functions explicitly named with the `FALLIBLE_` prefix. It does not resolve every user `Function` call as Rubberduck does; FreeBASIC has no standard must-use attribute for arbitrary return values. |
| Clippy | `bool_comparison` | `partial` | `FBL-BOOL-014` warns on direct `=`/`<>` comparisons between a compiler-confirmed Boolean variable and `TRUE`/`FALSE`, with either operand order and simple parentheses. Direct expressions use schema-4/schema-8/schema-9 typed variable-reference nodes joined to procedure-scoped or module-level variable facts. Built-in `Assert`/`AssertWarn` first arguments are tokenized on one physical line and checked using compiler declaration type identities even though macro expansion removes their AST spans. In QB mode only `__ASSERT`/`__ASSERTWARN` are considered built-ins, so a user-defined `Assert` function is not misclassified. Included files, multiline assertions/spans, numeric variables, calls, compound operands, ordered comparisons, and compiler-less analysis are excluded. |
| Clippy | `bool_assert_comparison` | `partial` | Shared `FBL-BOOL-014` coverage checks direct same-line Boolean `=`/`<>` comparisons in built-in `Assert` and `AssertWarn` calls. It uses source tokens to recover the first argument and schema-8/9 declaration type identities because disabled macros do not retain runtime expression spans. QB mode recognizes only the `__ASSERT`/`__ASSERTWARN` aliases and skips custom `Assert` calls; the QB regression uses an Integer because that dialect rejects Boolean declarations. Multiline calls, compound/nonliteral operands, custom macro expansions, and compiler-less analysis remain excluded. |
| Ruff | `E712` (`true-false-comparison`) | `partial` | Shared coverage is `FBL-BOOL-014` for direct expressions and supported assertion calls; no automatic fix is offered. Compiler type facts are required, and assertion-only declarations are tested with schema 8 or 9. |
| Pylint | `C0121` (`singleton-comparison`) | `partial` | `FBL-BOOL-014` covers Boolean `TRUE`/`FALSE` comparisons only. The broader Python `None` singleton behavior has no corresponding FreeBASIC case here. |
| clang-tidy | `readability-simplify-boolean-expr` | `partial` | Shared coverage is the direct Boolean-literal comparison subset in `FBL-BOOL-014`; other expression, assignment, and control-flow simplifications are not modeled. |
| Rubberduck | `BooleanAssignedInIfElse` | `partial` | `FBL-BOOL-015` requires one adjacent assignment per branch, opposite Boolean literals, the same compiler-confirmed Boolean target, and an exact Boolean-typed condition span. Schema-v4 AST variable references are joined to procedure-scoped or module-level variable facts; declaration nodes, reused local IDs from other procedures, `ElseIf`, extra statements, and ambiguous or nonphysical spans are excluded. |
| Rubberduck | `IIfSideEffect` | `not applicable` | The VBA warning depends on `IIf` eagerly evaluating both value arguments. FreeBASIC parses `IIf` into a conditional AST and evaluates the true/false expressions only conditionally; the side-effect hazard described by the VBA check is absent. |
| Clippy | `unreachable` | `not applicable` | This is a lint about Rust's `unreachable!()` panic macro, not unreachable source control flow; FreeBASIC has no direct language construct to inspect. |
| Ruff | `F821` (`undefined-name`) | `partial` | `FBL310` uses compiler name resolution for FreeBASIC identifiers. Standalone `.bi` inputs and fallback analysis are narrower. |
| Pylint | `E0602` (`undefined-variable`) | `partial` | Shared behavior is `FBL310`; compiler and dialect boundaries are recorded in the inventory rationale. |
| Rubberduck | `UndeclaredVariable` | `partial` | `FBL310` catches unresolved names in compiled FreeBASIC modules; VBA implicit-local semantics are not identical across FreeBASIC dialects. |
| Ruff | `F823` (`undefined-local`) | `partial` | `FBL312` reports definite local reads before parser-confirmed assignment; full path-sensitive possible-use analysis is not covered. |
| Pylint | `E0601` (`used-before-assignment`) | `partial` | Shared coverage is `FBL312`, with FreeBASIC declaration and data-flow rules rather than Python binding rules. |
| Pylint | `E0606` (`possibly-used-before-assignment`) | `partial` | `FBL312` covers definite local reads only; possible branch-path states remain outside its model. |
| Rubberduck | `UnassignedVariableUsage` | `partial` | `FBL312` covers reads before a parser-confirmed write; ByRef effects and branch joins limit the analysis. |
| Pylint | `W0101` (`unreachable`) | `partial` | `FBL-CF-001` reports statements after explicit unconditional terminators. It does not model all constant or symbolic control-flow paths. |
| Rubberduck | `UnreachableCase` | `partial` | `FBL-CASE-003` and `FBL-CASE-006` cover duplicate simple values and narrower values after literal broad ranges; arbitrary case-expression coverage remains open. |
| clang-tidy | `bugprone-unused-local-non-trivial-variable` | `deferred` | `FBL311` now uses compiler type kinds for never-read scalar-like declarations but deliberately excludes unassigned aggregates. Matching this check needs constructor/destructor lifetime facts, not only the broad `aggregate` kind. |
| clang-tidy | `bugprone-unused-raii` | `deferred` | The check detects a scoped resource temporary destroyed before the following statement. FBLint does not yet classify FreeBASIC UDT temporary construction or destructor lifetime, and an equivalent safe subset has not been established. |
| clang-tidy | `altera-id-dependent-backward-branch` | `not applicable` | Depends on OpenCL work-item ID functions and FPGA kernel scheduling; FreeBASIC has no equivalent execution-ID intrinsic or OpenCL kernel control flow. |
| clang-tidy | `altera-kernel-name-restriction` | `not applicable` | Protects Intel FPGA OpenCL offline-compiler intermediates from reserved `.cl` kernel filenames; FreeBASIC compilation does not use those kernel files or generated names. |
| clang-tidy | `altera-single-work-item-barrier` | `not applicable` | Relies on OpenCL barrier and work-item ID semantics plus an Intel FPGA compiler-version distinction, none of which is part of FreeBASIC execution. |
| clang-tidy | `altera-struct-pack-align` | `deferred` | A conservative UDT padding/layout check could be useful, but safe findings need compiler-derived field sizes, offsets, target alignment, and ABI visibility. The current semantic model lacks layout facts, and reordering or packing can break binary interfaces. |
| clang-tidy | `altera-unroll-loops` | `not applicable` | Targets OpenCL loop-unroll pragmas and FPGA kernel performance; FreeBASIC has no matching pragma contract, and CPU unrolling advice needs a different target cost model. |
| clang-tidy | `android-cloexec-accept` | `partial` | `FBL-SEC-008` warns on direct `accept` calls, which cannot set close-on-exec atomically, and recommends `accept4` with `SOCK_CLOEXEC`. It does not analyze follow-up `fcntl`, wrappers, aliases, or multiline calls. |
| clang-tidy | `android-cloexec-accept4` | `partial` | `FBL-SEC-008` checks direct one-line `accept4` flags when composed from recognized flag names or literal zero; opaque expressions, custom aliases, and multiline calls are skipped. |
| clang-tidy | `android-cloexec-creat` | `partial` | `FBL-SEC-008` warns on direct `creat` calls and recommends `open` with `O_CLOEXEC`. Wrapper and later descriptor operations are not modeled. |
| clang-tidy | `android-cloexec-dup` | `partial` | `FBL-SEC-008` warns on direct `dup` calls and recommends `fcntl` with `F_DUPFD_CLOEXEC`; wrappers and later descriptor operations are not modeled. |
| clang-tidy | `android-cloexec-epoll-create` | `partial` | `FBL-SEC-008` warns on direct `epoll_create` calls and recommends `epoll_create1` with `EPOLL_CLOEXEC`; wrappers and later `fcntl` calls are not modeled. |
| clang-tidy | `android-cloexec-epoll-create1` | `partial` | `FBL-SEC-008` checks direct one-line `epoll_create1` flags when statically inspectable; opaque expressions, custom aliases, and multiline calls are skipped. |
| clang-tidy | `android-cloexec-fopen` | `partial` | `FBL-SEC-008` checks direct `fopen` calls only when the mode is a literal one-line string and warns if lowercase `e` is absent. Dynamic modes and aliases are skipped. |
| clang-tidy | `android-cloexec-inotify-init` | `partial` | `FBL-SEC-008` warns on direct `inotify_init` calls and recommends `inotify_init1` with `IN_CLOEXEC`; wrappers and later `fcntl` calls are not modeled. |
| clang-tidy | `android-cloexec-inotify-init1` | `partial` | `FBL-SEC-008` checks direct one-line `inotify_init1` flags when statically inspectable; opaque expressions, custom aliases, and multiline calls are skipped. |
| clang-tidy | `android-cloexec-memfd-create` | `partial` | `FBL-SEC-008` checks direct one-line `memfd_create` flags when statically inspectable; opaque expressions, custom aliases, and multiline calls are skipped. |
| clang-tidy | `android-cloexec-open` | `partial` | `FBL-SEC-008` checks direct `open`, `open64`, `openat`, and `openat64` calls for visible `O_CLOEXEC` in statically inspectable flags. Computed flags, aliases, and multiline calls are skipped. |
| clang-tidy | `android-cloexec-pipe` | `partial` | `FBL-SEC-008` warns on direct `pipe` calls and recommends `pipe2` with `O_CLOEXEC`; wrappers and later `fcntl` calls are not modeled. |
| clang-tidy | `android-cloexec-pipe2` | `partial` | `FBL-SEC-008` checks direct one-line `pipe2` flags when statically inspectable; opaque expressions, custom aliases, and multiline calls are skipped. |
| clang-tidy | `android-cloexec-socket` | `partial` | `FBL-SEC-008` checks direct `socket` calls for `SOCK_CLOEXEC` in the type argument using a statically inspectable expression; opaque expressions, aliases, and multiline calls are skipped. |
| Clippy | `case_sensitive_file_extension_comparisons` | deferred | A FreeBASIC warning could matter when code compares a filename suffix on a case-insensitive filesystem, but safe detection needs to know that a string is a path or extension and which filesystem semantics apply. Fblint has no standard path type or tested path-provenance model, so matching suffixes would also flag non-file formats and protocols. |
| Clippy | `cast_enum_constructor` | not applicable | The lint catches casting a Rust tuple-variant constructor, which is a function-like value, to an integer. FreeBASIC Enum members are named constants and its Enum declaration has no tuple variants or constructor value. |
| Clippy | `cast_enum_truncation` | partial | FBC warning 25, surfaced by `FBL-NUM-026`, catches constant enum values that overflow an explicit narrowing conversion. It does not track the finite value set of a runtime enum variable, so Clippy cases that depend on that broader enum analysis are not covered. |
| Clippy | `cast_ptr_alignment` | deferred | Misaligned typed-pointer dereferences can be unsafe or target-dependent in FreeBASIC, but a source cast alone does not prove the address alignment. Fblint lacks compiler-derived UDT alignment and pointer-origin/provenance facts needed to distinguish aligned offsets, checked addresses, and unaligned-access APIs. |
| Clippy | `cast_slice_different_sizes` | not applicable | This checks Rust raw slice pointers whose fat-pointer metadata carries an element count across a cast between different element sizes. FreeBASIC typed pointers do not carry Rust slice metadata; array counts and byte lengths are separate values, so the exact invalid metadata conversion is absent. |
| Clippy | `cast_slice_from_raw_parts` | not applicable | The lint relies on Rust raw-slice pointer construction and the validity and aliasing requirements of slice references. FreeBASIC has no equivalent raw-slice reference type or standard from-raw-parts API. |
| Clippy | `cfg_not_test` | not applicable | This checks Rust cfg attributes that deliberately remove code from test builds. FreeBASIC conditional compilation has no standard test-build cfg or equivalent attribute to inspect. |
| Clippy | `char_indices_as_byte_indices` | not applicable | The check detects a Rust Unicode-scalar position from `chars().enumerate()` used as a UTF-8 byte offset. FreeBASIC `String` is an 8-bit character string and has no matching character iterator or index-producing chain; `WString` uses different indexing semantics. |
| Clippy | `char_lit_as_u8` | not applicable | Rust character literals can be cast to `u8` where a byte literal is clearer. FreeBASIC has no Rust-style character literal or byte-character literal syntax; apostrophe starts a comment and string literals have different types and encoding behavior. |
| Clippy | `chars_last_cmp` | not applicable | The lint replaces Rust string character-iterator comparisons with `str::ends_with`. FreeBASIC has no standard character iterator or equivalent starts/ends-with method, and byte-oriented `Left`/`Right` comparisons are not interchangeable for every `String`/`WString` encoding. |
| Clippy | `chars_next_cmp` | not applicable | The lint replaces Rust string character-iterator comparisons with `str::starts_with`. FreeBASIC has no standard character iterator or equivalent starts/ends-with method, and byte-oriented `Left`/`Right` comparisons are not interchangeable for every `String`/`WString` encoding. |
| Clippy | `checked_conversions` | not applicable | The Rust lint replaces explicit range-check-then-cast code with `TryFrom` and a checked conversion result. FreeBASIC has no corresponding standard conversion API; `FBL-NUM-024` warns about some potentially narrowing casts but does not establish that a caller's explicit range check is redundant. |
| Clippy | `chunks_exact_to_as_chunks` | not applicable | This replaces Rust slice chunk iterators with the const-generic `as_chunks` API and its fixed-array result. FreeBASIC has no equivalent slice iterator or const-generic array view. |
| Clippy | `clear_with_drain` | not applicable | The lint recognizes Rust standard-container `drain(..)` iterators discarded only to empty a container. FreeBASIC has no standard drain/clear container contract; user-defined methods with those names can have unrelated behavior. |
| Clippy | `clone_on_copy` | not applicable | Rust `Copy` types have a trait-guaranteed bitwise copy contract, making `clone()` redundant. FreeBASIC user-defined copy constructors and similarly named methods can allocate or have side effects; there is no equivalent universal `Copy` trait fact. |
| Clippy | `clone_on_ref_ptr` | not applicable | This prefers explicit `Clone` calls for Rust `Rc`, `Arc`, and `Weak` reference-counted pointer types. FreeBASIC has no standard reference-counted pointer family with those ownership and thread-safety guarantees. |
| Clippy | `cloned_instead_of_copied` | not applicable | The lint selects `copied()` instead of `cloned()` for Rust `Iterator` or `Option` values whose item type implements `Copy`. FreeBASIC has no standard iterator/option adapters or `Copy` trait to support that type-directed rewrite. |
| Clippy | `cloned_ref_to_slice_refs` | not applicable | This replaces a cloned Rust reference in a one-element slice with standard reference-to-slice helpers. FreeBASIC has no reference slices with Rust borrowing semantics or corresponding standard helpers. |
| Clippy | `cmp_null` | not applicable | The style lint replaces Rust `ptr::null()`/`null_mut()` comparisons with the pointer `is_null()` method. FreeBASIC pointer null checks use ordinary comparison and have no built-in method or distinct semantic contract to prefer. |
| Clippy | `cmp_owned` | not applicable | The lint detects Rust ownership conversions performed only for equality comparisons, where borrowed comparison avoids allocation. FreeBASIC has no standard ownership/borrow model; user-defined conversions and overloaded comparisons may have side effects. |
| Clippy | `coerce_container_to_any` | not applicable | This catches Rust deref coercion of a container reference to `dyn Any` when the intended object is the inner value. FreeBASIC has no `dyn Any`, deref coercion, or equivalent runtime type-erasure contract. |
| Clippy | `cognitive_complexity` | not applicable | Clippy itself says this metric cannot calculate true cognitive complexity and may mislead users; it points to separate `excessive_nesting` and `too_many_lines` checks instead. The exact metric is not a sound FreeBASIC property to reproduce, and those distinct checks are reviewed independently. |
| Clippy | `collapsible_else_if` | deferred | FreeBASIC `ElseIf` can express a shallower branch chain, but identifying a nested `If` that can be merged safely requires parsing the complete `Else` body and preserving declarations, labels, comments, terminators, and nested control flow. Fblint has no tested full-body equivalence check yet. |
| Clippy | `collapsible_if` | deferred | Combining nested FreeBASIC `If` conditions with `AndAlso` may improve readability, but a safe finding must preserve short-circuit behavior, local declaration scope, labels, exits, comments, and the exact branch body. Fblint has no tested structural and scope analysis for this transformation. |
| Clippy | `collapsible_match` | not applicable | This merges nested Rust `match` or `if let` patterns while preserving exhaustiveness and pattern-binding semantics. FreeBASIC `Select Case` has no Rust pattern matching or `if let` construct, so the inspected transformation is absent. |
| clang-tidy | `android-comparison-in-temp-failure-retry` | `not applicable` | The check diagnoses comparisons passed inside glibc/Bionic's `TEMP_FAILURE_RETRY` macro. FreeBASIC has no standard declaration or macro contract for it, and arbitrary user-defined retry macros would require project-specific macro expansion analysis. |
| clang-tidy | `abseil-cleanup-ctad` | `not applicable` | The check recommends C++17 class template argument deduction for `absl::Cleanup`; FreeBASIC has no such C++ construction syntax. |
| clang-tidy | `abseil-duration-addition` | `not applicable` | The rewrite depends on typed `absl::Time` and `absl::Duration` operands. FreeBASIC numeric values do not carry standard time units, so inferring them would be project-specific. |
| clang-tidy | `abseil-duration-comparison` | `not applicable` | This moves comparisons from converted scalars into the `absl::Duration` domain; FreeBASIC has no corresponding built-in typed duration domain. |
| clang-tidy | `abseil-duration-conversion-cast` | `not applicable` | The check recognizes Abseil duration conversion functions and C++ casts, none of which are part of FreeBASIC. |
| clang-tidy | `abseil-duration-division` | `not applicable` | The warning is about Abseil's `Duration` division and truncation semantics, not FreeBASIC's numeric division operators. |
| clang-tidy | `abseil-duration-factory-float` | `not applicable` | It selects more efficient integer overloads of Abseil duration factories; FreeBASIC has no corresponding factory overloads. |
| clang-tidy | `abseil-duration-factory-scale` | `not applicable` | It rewrites Abseil duration factory units such as seconds and minutes; FreeBASIC has no standard duration type or unit factory. |
| clang-tidy | `abseil-duration-subtraction` | `not applicable` | It infers time-domain operands from Abseil conversion calls; FreeBASIC scalar subtraction carries no standard time-unit evidence. |
| clang-tidy | `abseil-duration-unnecessary-conversion` | `not applicable` | It detects round trips through Abseil's typed duration conversions, which FreeBASIC built-in values do not represent. |
| clang-tidy | `abseil-faster-strsplit-delimiter` | `not applicable` | It selects the character overload of `absl::StrSplit` and `absl::MaxSplits`; FreeBASIC has no such overload set, and splitting APIs are library-specific. |
| clang-tidy | `abseil-no-internal-dependencies` | `not applicable` | It protects Abseil's private namespace and compatibility boundary, which has no counterpart in FreeBASIC's standard language or runtime. |
| clang-tidy | `abseil-no-namespace` | `not applicable` | It prevents reopening the C++ namespace `absl`; FreeBASIC's namespace declarations do not reopen that C++ namespace. |
| clang-tidy | `abseil-redundant-strcat-calls` | `not applicable` | It flattens nested `absl::StrCat` and `StrAppend` calls. FreeBASIC uses different string APIs, and the FBC compiler already flattens multi-part concatenation during assignment optimization. |
| clang-tidy | `abseil-str-cat-append` | `not applicable` | It replaces `absl::StrCat` appends with `absl::StrAppend`. FreeBASIC has no such API, and FBC lowers dynamic-string self-concatenation through its concat-assign runtime path. |
| clang-tidy | `abseil-string-find-startswith` | `not applicable` | It matches C++ string `find` and `rfind` methods and recommends `absl::StartsWith`; FreeBASIC exposes different string intrinsics and no equivalent method contract. |
| clang-tidy | `abseil-string-find-str-contains` | `not applicable` | It matches C++ `find` and `npos` comparisons and recommends `absl::StrContains`; FreeBASIC uses different string intrinsics and has no shared string-like method contract. |
| clang-tidy | `abseil-time-comparison` | `not applicable` | It requires `absl::Time` values and Unix-time conversions; FreeBASIC has no standard time value type carrying units for a safe comparison rewrite. |
| clang-tidy | `abseil-time-subtraction` | `not applicable` | It infers typed operands from Abseil time conversions; FreeBASIC has no equivalent typed time-domain API. |
| clang-tidy | `abseil-unchecked-statusor-access` | `not applicable` | It tracks `ok()` checks for `absl::StatusOr` value access. FreeBASIC has no standard result wrapper with these semantics, and project-specific UDTs cannot safely be assumed equivalent. |
| clang-tidy | `abseil-upgrade-duration-conversions` | `not applicable` | This is a migration check for planned Abseil `Duration` API changes and C++ implicit conversions, with no FreeBASIC API compatibility target. |
| clang-tidy | `misc-unused-parameters` | `deferred` | FBL311 excludes parameters. Useful findings need declaration visibility and override, interface, callback, and external-signature context. |
| Clippy | `indexing_slicing` | `deferred` | Clippy recommends Rust slice `get`/`get_mut` for accesses that may panic. FreeBASIC has no standard non-panicking array accessor, and runtime bounds checks depend on [`-earray`](https://www.freebasic.net/wiki/CompilerOptearray)/[`-exx`](https://www.freebasic.net/wiki/CompilerOptexx). A useful broader analogue needs guard, alias, dynamic-bound, and build-setting analysis; `FBL317` only proves direct constant out-of-bounds access. |
| Clippy | `iter_out_of_bounds` | `not applicable` | This compares Rust iterator cardinality with `take`/`skip` limits. FreeBASIC has no general iterator-combinator API with those semantics; `For`/`Next` bounds are explicit loop controls. |
| Clippy | `missing_asserts_for_indexing` | `not applicable` | This is an optimizer-oriented Rust slice check for repeated indexing where an earlier assertion can enable bounds-check elision. FBC has no matching assertion-based slice optimization pattern; runtime checks are selected with `-earray`/`-exx`. |
| Clippy | `out_of_bounds_indexing` | `partial` | `FBL317` checks direct decimal-integer indexes against same-scope fixed-array bounds from source declarations, including module arrays and bounds implied by a known `OPTION BASE`. It handles up to eight dimensions and requires full index arity. Dynamic, redimensioned or erased dynamic, external/common, conditional-preprocessor, included, or macro-expanded arrays; constant expressions/named constants; and member/qualified accesses are excluded. Fixed-array [`ERASE`](https://www.freebasic.net/wiki/KeyPgErase) is safe to retain because it resets elements without changing bounds. |
| Clippy | `unused_enumerate_index` | `not applicable` | This specifically diagnoses Rust's `Iterator::enumerate()` index binding; FreeBASIC has no direct API equivalent. General unused `FOR` controls are reviewed under Ruff B007. |
| Clippy | `unused_self` | `deferred` | FBLint has no separate analysis of an unused implicit method receiver, and removing or changing a member signature needs override/API context. |
| Pylint | `W0612` (`unused-variable`) | `partial` | Shared coverage is `FBL311`: assigned unread locals plus compiler-confirmed never-read numeric, pointer, string, and procedure locals. Parameters/globals, unassigned aggregates, semantic fallback, and path-sensitive states remain outside the check. |
| Pylint | `W0613` (`unused-argument`) | `deferred` | Like the Ruff argument checks, this needs procedure visibility and override, interface, callback, and external-signature context; FBL311 excludes all parameters. |
| Pylint | `W0641` (`possibly-unused-variable`) | `not applicable` | This concerns Python `locals()` dynamically exposing names that ordinary references do not show. FreeBASIC has no equivalent local-name mapping. |
| Rubberduck | `ParameterNotUsed` | `deferred` | The pinned inspection consults project-wide references and excludes library procedures, event handlers, and interface implementations. FBLint lacks that complete parameter/call context. |
| Rubberduck | `VariableNotAssigned` | `partial` | `FBL312` reports definite local reads before a parser-confirmed write, but does not report a never-assigned, never-read declaration; ByRef and UDT handling also differs. |
| Rubberduck | `VariableNotUsed` | `partial` | Shared coverage is `FBL311` for assigned unread locals plus compiler-confirmed never-read scalar-like declarations. It does not match Rubberduck's complete reference filtering, and excludes parameters/globals, unassigned aggregates, and semantic fallback. |
| Ruff | `ARG002` (`unused-method-argument`) | `deferred` | An otherwise unused formal may be required by an override contract. FBLint lacks sufficient member and override context. |
| Ruff | `ARG003` (`unused-class-method-argument`) | `deferred` | FBLint lacks class-method signature and override analysis; current parameter tracking is deliberately excluded from FBL311. |
| Ruff | `ARG004` (`unused-static-method-argument`) | `deferred` | FBLint lacks declaration visibility and project call context for safe method-signature findings. |
| clang-tidy | `bugprone-fold-init-type` | `not applicable` | The check is specific to `std::accumulate`, `std::reduce`, and `std::inner_product` accumulator type rules. FreeBASIC has no equivalent standard range-fold API. |
| clang-tidy | `bugprone-forward-declaration-namespace` | `deferred` | FreeBASIC Type aliases can support forward type references inside namespaces, but the sidecar consumer does not track unused alias-to-target namespace relationships well enough to distinguish a wrong-namespace reference from an intentional alias. |
| clang-tidy | `bugprone-forwarding-reference-overload` | `not applicable` | Requires C++ templates and `T&&` forwarding references that can outrank copy/move constructors; FreeBASIC has neither feature. |
| clang-tidy | `bugprone-implicit-widening-of-multiplication-result` | `partial` | `FBL-NUM-002` compares recognized built-in multiplication AST nodes with destination types for same-line simple assignments and declaration initializers. It checks fixed-width products and target-sized `Integer` on the explicit Win32 Windows target. Overloaded operators, pointer offsets, returns, fields/arrays, multiline expressions, and unknown target widths are skipped; compiler-less mode retains a heuristic that can warn on already-wide or overloaded products. |
| clang-tidy | `bugprone-inaccurate-erase` | `not applicable` | The check is specific to the C++ erase-remove idiom and container `erase()` overloads. FreeBASIC has no standard iterator-container API with this `remove`/`erase` contract; application-defined collections would need API-specific analysis. |
| clang-tidy | `bugprone-inc-dec-in-conditions` | `not applicable` | The check targets C++ prefix/postfix `++` and `--` side effects inside compound conditions. FreeBASIC has no `++`/`--` operators; `+=` and `-=` are compound assignment statements, not expression operators. |
| clang-tidy | `bugprone-incorrect-enable-if` | `not applicable` | Detects malformed `std::enable_if` use in C++ templates where omitting the nested `type` disables SFINAE. FreeBASIC has no function templates or `std::enable_if`/SFINAE mechanism. |
| clang-tidy | `bugprone-incorrect-enable-shared-from-this` | `not applicable` | Requires public inheritance from `std::enable_shared_from_this` so `std::shared_ptr` can initialize `shared_from_this` correctly. FreeBASIC has no matching standard shared-pointer control-block contract. |
| clang-tidy | `bugprone-incorrect-roundings` | `partial` | `FBL-NUM-018` warns on same-line direct `CInt` calls whose argument adds the exact decimal literal `0.5` or `.5` (including trailing zeroes and common numeric suffixes). `CInt` already uses round-to-even, so this offset biases results. Other casts, multiline expressions, and intentional offsets are not analyzed. |
| clang-tidy | `bugprone-infinite-loop` | `deferred` | The semantic sidecar has no statement-level read/write roles or CFG for loop-body mutation and exit analysis. `FBL-LOOP-017` covers only a narrow bare-Boolean-variable subset and does not establish that a loop is infinite. |
| clang-tidy | `bugprone-integer-division` | `partial` | FreeBASIC `/` is floating-point division, unlike C++ integer `/`. `FBL-NUM-017` checks visible decimal operands to explicit integer division `\` on one physical line; variable-only operands and broader floating contexts remain outside its source heuristic. |
| clang-tidy | `bugprone-narrowing-conversions` | `partial` | `FBL-NUM-003` uses schema-v4 type spellings for same-line simple scalar assignments and declaration initializers with variable-reference expressions. It checks fixed-width integer range/sign changes, integer-to-floating precision, floating-to-integer, and `Double`-to-`Single`; literal-only expressions, target-sized `Integer`/`UInteger`, compound assignments, fields/arrays, multiline/non-ASCII spans, and unknown types are excluded. Compiler-less mode retains only the older large `Byte`/`Short` literal heuristics. |
| clang-tidy | `cppcoreguidelines-narrowing-conversions` | `partial` | Clang documents this as an alias of `bugprone-narrowing-conversions`; it shares the conservative `FBL-NUM-003` coverage and the same excluded cases. |
| clang-tidy | `bugprone-invalid-enum-default-initialization` | `deferred` | The same risk can occur because FreeBASIC initializes variables to zero by default and an `Enum` may explicitly start at a nonzero value. The sidecar does not currently provide enumerator values or enough initialization facts for direct variables, arrays, and containing UDTs. |
| clang-tidy | `bugprone-lambda-function-name` | `not applicable` | The check requires C++ lambda expressions, whose `__func__` name becomes `operator()`. FreeBASIC has no lambda expression or closure body to inspect; `PROCPTR` references named procedures instead. |
| clang-tidy | `bugprone-macro-parentheses` | `partial` | `FBL-PP-001` checks single-line `#define` replacement expressions and ungrouped parameter uses in operator contexts. It skips statement-like replacements, multiline `#macro` bodies, variadics, continued definitions, macros from includes, and ambiguous conditional branches. |
| clang-tidy | `bugprone-macro-repeated-side-effects` | `partial` | `FBL-PP-002` tracks same-file `#define`/`#macro` declarations and same-line parenthesized calls where a repeated parameter receives a possible function call. It excludes variadic and optional-paren calls, included or nested macro expansion, multiline invocations, and preprocessor-only `__FB_QUOTE__`/`__FB_EVAL__` uses; unknown user calls may be conservatively treated as effectful. |
| clang-tidy | `bugprone-misleading-setter-of-reference` | `not applicable` | The check needs a C++ reference data member that can only be assigned through its referent. FreeBASIC supports `ByRef` parameters, returns, and local aliases, but not `ByRef` UDT fields; the compiler's `member-var-bad-byref` tests confirm those declarations are rejected. |
| clang-tidy | `bugprone-multi-level-implicit-pointer-conversion` | `partial` | Opt-in `FBL-PTR-026` uses FBC 1.20.4 schema-v12 type and binding facts for same-line assignments between simple identifiers. It warns only when pointer depth changes and exactly one side has the `Any` base type; same-depth implicit conversions, explicit `CPtr`/`Cast`, calls, parameters, fields, arrays, initializers, ambiguous types, and compiler-less runs are excluded. |
| Ruff | `B007` (`unused-loop-control-variable`) | `partial` | `FBL311` no longer treats the internal `FOR` update or the matching `NEXT` name as a source read. Exact-location cases cover unused simple and nested counters, a body read, and a post-loop read. Only parser-tracked local controls are covered. |
| Ruff | `F841` (`unused-variable`) | `partial` | Shared coverage is `FBL311` for assigned unread locals plus compiler-confirmed never-read numeric, pointer, string, and procedure locals. Parameters/globals, unassigned aggregates, semantic fallback, and path-sensitive states remain outside its scope. |
| clang-tidy | `boost-use-ranges` | `not applicable` | Rewrites C++ standard iterator-algorithm calls to Boost.Range adapters; FreeBASIC has no corresponding standard-library call form. |
| clang-tidy | `boost-use-to-string` | `not applicable` | Targets integer `boost::lexical_cast<std::string/wstring>` calls and their `std::to_string` replacements; neither API exists in FreeBASIC, and `Str` formatting is not behavior-identical. |
| clang-tidy | `bugprone-argument-comment` | `not applicable` | Depends on C-style `/*parameter=*/` comments and C++ parameter-name matching; FreeBASIC has no corresponding argument-comment convention. |
| clang-tidy | `bugprone-assert-side-effect` | `partial` | `FBL-TEST-001` examines `Assert` and `AssertWarn` arguments and recognizes a conservative set of direct mutating calls. FreeBASIC evaluates these expressions only when assertions are enabled; arbitrary user-function effects and multiline or macro-expanded calls remain unchecked. |
| clang-tidy | `bugprone-assignment-in-if-condition` | `not applicable` | The warning relies on C++ assignment being an expression. FBC parses `IF` conditions as expressions and assignments as separate statements, so the mistaken assignment condition has no equivalent syntax. |
| clang-tidy | `bugprone-assignment-in-selection-statement` | `not applicable` | The check finds assignments inside C/C++ selection expressions; FreeBASIC assignment is a statement parsed separately from `IF`, loop, and `SELECT` expressions. |
| clang-tidy | `bugprone-bad-signal-to-kill-thread` | `mapped` | `FBL-THREAD-001` checks compiler-bound native C calls and the selected converted SIGTERM value, including aliases, constants, defaults, macros, continuations and included sites. Intentional handlers require review; no handler absence is inferred. See [qualification](NATIVE-THREAD-AUDIT-134.md). |
| clang-tidy | `cert-pos44-c` | `mapped` | CERT alias of `bugprone-bad-signal-to-kill-thread`; the same qualified `FBL-THREAD-001` native ABI, signal-value and physical-site evidence applies. |
| clang-tidy | `concurrency-thread-canceltype-asynchronous` | `mapped` | Independent `FBL-THREAD-002` requires a compiler-bound native cancellation API and its target's asynchronous constant after conversion. Runtime unknowns, deferred values and Android's absent native cancellation API remain quiet. No automatic cleanup rewrite is offered. |
| clang-tidy | `cert-pos47-c` | `mapped` | CERT alias of `concurrency-thread-canceltype-asynchronous`; the same qualified `FBL-THREAD-002` native API and converted cancellation-mode evidence applies. |
| clang-tidy | `bugprone-bitwise-pointer-cast` | `deferred` | The C++ check identifies `std::bit_cast` or `memcpy` of pointer values. FreeBASIC pointer reinterpretation can raise related concerns, but a safe rule needs compiler-derived source and destination pointee types and aliasing context not currently tracked. |
| clang-tidy | `bugprone-bool-pointer-implicit-conversion` | `deferred` | The intent may transfer to `BOOLEAN PTR` conditions, but a finding needs reliable pointee-type facts plus a distinction between testing pointer presence and the pointed value; current semantic variable checks do not make that judgment. |
| clang-tidy | `bugprone-branch-clone` | `partial` | FBL-BOOL-009 checks exact one-statement inline If/Else duplicates only. Repeated block branches, ElseIf or Select Case chains, conditional expressions, and normalized body comparisons remain unsupported. |
| clang-tidy | `bugprone-capturing-this-in-member-variable` | `not applicable` | Requires C++ lambda captures stored as class members and copied or moved with their captured `this` pointer; FreeBASIC has no equivalent closure-capture construct. |
| clang-tidy | `bugprone-casting-through-void` | `deferred` | `Any Ptr` can erase pointer type information similarly, but identifying redundant or unsafe two-step conversions needs cast-path and pointee-type facts not yet represented in FBLint's semantic checks. |
| clang-tidy | `bugprone-command-processor` | `partial` | `FBL-SEC-009` catches direct `system_` (the FreeBASIC CRT alias), `popen`, and `_popen` calls and exempts literal `NULL`/zero availability probes. It does not resolve user aliases or wrappers; FreeBASIC's built-in `SYSTEM` statement is intentionally excluded. |
| clang-tidy | `bugprone-compare-pointer-to-member-virtual-function` | `not applicable` | Depends on C++ pointer-to-member-function types and virtual member-function comparison rules, which FreeBASIC does not have. |
| clang-tidy | `bugprone-copy-constructor-init` | `partial` | `FBL-CTOR-001` checks a uniquely named local derived UDT's same-type `ByRef` copy constructor for a missing `Base(source)` initializer or explicit empty `Base()`. Explicit non-copy `Base(arguments)` calls are treated as intentional. Qualified and macro-generated definitions, duplicate simple type names, and private/deleted base-copy semantics are not resolved. |
| clang-tidy | `bugprone-copy-constructor-mutates-argument` | `partial` | `FBL-CTOR-002` catches direct line-leading assignment to a recognized same-type `ByRef` copy source or one of its members, excluding `ByRef As Const`. It does not follow aliases, mutating calls, `Swap`, inline conditional statements, or multi-line expressions. |
| clang-tidy | `bugprone-crtp-constructor-accessibility` | `not applicable` | The check requires a C++ template parameter to identify the derived CRTP type and enforce constructor/friend access. FreeBASIC has UDT inheritance and macros but no equivalent generic type-parameter relationship. |
| clang-tidy | `bugprone-dangling-handle` | `partial` | FreeBASIC has no standard `string_view` or `span` handle type. Existing `FBL-PTR-018` catches recognized `StrPtr` temporary expressions and `FBL-PTR-012` catches pointers returned to locals, but stored borrowed pointers and container-held views are not tracked. |
| Clippy | `absolute_paths` | `deferred` | `Using Namespace` can shorten qualified names, but no qualification depth is universally preferable and qualification can disambiguate symbols. Defer a configurable style check until Fblint has a project-specific namespace policy and resolution data. |
| Clippy | `alloc_instead_of_core` | `not applicable` | FreeBASIC has no Rust crates, `no_std` mode, or `core`/`alloc` import hierarchy; include and library selection have different semantics. |
| Clippy | `almost_complete_range` | `not applicable` | FreeBASIC has no half-open range value syntax. Its `For`/`To` and `Select Case To` bounds are inclusive, so the omitted-endpoint mistake does not transfer directly. |
| Clippy | `arbitrary_source_item_ordering` | `deferred` | This is a configurable Rust style policy. FreeBASIC declaration order can affect visibility and UDT ABI layout, and Fblint has no project ordering configuration or safe item-category model yet. |
| Clippy | `arc_with_non_send_sync` | `not applicable` | FreeBASIC has no standard `Arc` or Rust-like automatic `Send`/`Sync` traits; user-defined shared pointers cannot be classified by the same type-level rule. |
| Clippy | `arithmetic_side_effects` | `partial` | Existing coverage is limited to selected constant overflow, narrow multiplication, shift-count, unchecked-division, and compiler-confirmed constant-conversion cases (`FBL-NUM-001`, `-002`, `-006`, `-016`, `-026`, and `FBL430`). `FBL-NUM-016` currently recognizes only a textual `/ DENOM` form with a few adjacent guard spellings; `FBL430` is heuristic. FBC arithmetic differs from Rust's debug-panic/release-wrap model; its HLC backend requests GCC `-fwrapv`. General dynamic overflow, division/modulo, overloaded operators, and arbitrary side effects are not covered. |
| Clippy | `as_conversions` | `partial` | `FBL-NUM-024` checks compiler-confirmed direct numeric `C*`/`CAST` conversions of simple variables when fixed-width types may lose range, sign, or precision. It does not lint every cast or offer a Rust `TryFrom`-style checked conversion. |
| Clippy | `as_pointer_underscore` | `not applicable` | Rust's `as *const _`/`as *mut _` infers the pointee type. FreeBASIC `CAST` requires an explicit target type, including `Any Ptr` for intentional type erasure. |
| Clippy | `as_ptr_cast_mut` | `partial` | `FBL426` reports FBC warning 40 when compiler analysis confirms a pointer conversion discards pointee `Const` qualification. This is broader than explicit `CAST` syntax, but it does not model Rust's shared-borrow provenance, project-specific pointer contracts, non-root included-file diagnostics, or compiler-less analysis. |
| Clippy | `as_underscore` | `not applicable` | Rust `as _` uses an inferred destination type. FreeBASIC `CAST` and its `C*` conversions specify a destination type. |
| Clippy | `assertions_on_result_states` | `not applicable` | FreeBASIC has no standard `Result` type or `is_ok`/`is_err` methods; project-defined status APIs can have different logging and error-preservation behavior. |
| Clippy | `assigning_clones` | `not applicable` | FreeBASIC has no standard `Clone`/`clone_from` contract. Assignment and methods named `Clone` are user-defined, so a rewrite cannot be assumed to preserve behavior or allocation characteristics. |
| Clippy | `async_yields_async` | `not applicable` | FreeBASIC has no async-block or `await` expression syntax for the compiler to analyze. |
| Clippy | `await_holding_invalid_type` | `not applicable` | FreeBASIC has no `await` suspension point or corresponding compiler-modeled lifetime; application event loops do not provide the same analysis boundary. |
| Clippy | `await_holding_lock` | `not applicable` | The warning requires holding a non-async-aware mutex guard across Rust `await`. FreeBASIC has no async function or `await` suspension point, so a lock cannot be held across the same kind of suspension. |
| Clippy | `await_holding_refcell_ref` | `not applicable` | The check relies on Rust `RefCell` runtime borrow guards surviving across `await`; FreeBASIC has neither `RefCell` nor async suspension syntax. |
| Clippy | `big_endian_bytes` | `not applicable` | The check targets Rust's `to_be_bytes`/`from_be_bytes` APIs and recommends little-endian or target-endian forms. FreeBASIC has no standard equivalent, and big-endian representation is often required by file formats and network protocols. |
| Clippy | `bind_instead_of_map` | `not applicable` | The rule simplifies Rust `Option`/`Result` monadic `and_then`/`or_else` calls. FreeBASIC has no standard `Option`/`Result` combinator contract; similarly named user methods can have different behavior. |
| Clippy | `blanket_clippy_restriction_lints` | `not applicable` | The lint detects Rust attributes that enable the entire `clippy::restriction` group. FreeBASIC source has no corresponding compiler lint-attribute group, and Fblint's project configuration and suppressions have different scope and policy. |
| Clippy | `blocks_in_conditions` | `not applicable` | This warns on Rust block expressions embedded in `if`/`match` conditions. FreeBASIC has no general block-expression or `match` expression syntax, so the diagnosed construct is absent. |
| Clippy | `borrow_as_ptr` | `not applicable` | Rust creates a reference and then casts it to a raw pointer; FreeBASIC's `@` operator directly forms a pointer to an addressable value, without the intermediate borrow whose validity this rule protects. |
| Clippy | `borrow_deref_ref` | `deferred` | A narrow redundant pointer address/dereference expression could be useful to flag, but Fblint has no tested semantic check proving the expression is an identity for all pointer types and contexts. It needs compiler-resolved pointer nodes and focused aliasing/side-effect boundaries. |
| Clippy | `borrow_interior_mutable_const` | `not applicable` | The rule depends on Rust `const` value copying plus standard interior-mutability types such as `Cell` and `AtomicUsize`. FreeBASIC has no equivalent type/trait contract, and its `Const` and pointer semantics differ. |
| Clippy | `borrowed_box` | `not applicable` | FreeBASIC raw pointers do not encode the owned `Box<T>` abstraction or its deref/borrow contract. A pointer parameter may intentionally require a pointer-shaped ABI or nullability. |
| Clippy | `box_collection` | `not applicable` | FreeBASIC has no standard `Box<T>` or collection ownership type to distinguish a redundant outer heap allocation from a collection's own storage. User-defined container layouts and ABI requirements vary. |
| Clippy | `box_default` | `not applicable` | FreeBASIC has no `Box::new(Default::default())` form or standard `Default` trait whose allocation behavior can be simplified equivalently. |
| Clippy | `boxed_local` | `deferred` | An explicit `New` allocation used only locally may be unnecessary, but a safe warning must prove that the pointer does not escape through returns, globals, fields, callbacks, or aliases. The current sidecar does not provide that escape/lifetime analysis. |
| Clippy | `branches_sharing_code` | `deferred` | Moving common statements out of `If`/`Else` branches can improve FreeBASIC code, but the current checks do not normalize multi-line branch bodies or prove that moving statements preserves scope, exits, and evaluation order. `FBL-BOOL-009` is not equivalent coverage. |
| Clippy | `builtin_type_shadow` | `not applicable` | The lint checks generic type parameters that shadow built-in types. FreeBASIC has no generic type-parameter declaration syntax to which the rule applies. |
| Clippy | `by_ref_peekable_peek` | `not applicable` | This diagnoses a Rust `Iterator::by_ref().peekable().peek()` state transition. FreeBASIC has no standard iterator trait/adaptor chain with those semantics. |
| Clippy | `byte_char_slices` | `not applicable` | The check rewrites Rust byte-character slices to byte-string literals. FreeBASIC has no matching byte-string literal syntax, and replacing an integer array with a string can change encoding, mutability, and termination behavior. |
| Clippy | `bytes_count_to_len` | `not applicable` | The rule replaces Rust `str::bytes().count()` with `str::len()`. FreeBASIC has no standard byte-iterator/count chain; `Len` returns character length, and wide-string character counts do not directly mean UTF-8 byte counts. |
| Clippy | `bytes_nth` | `not applicable` | Rust's `.bytes().nth()` iterator walk has no direct FreeBASIC equivalent; string indexing and slicing use different indexing and encoding semantics. |
| Clippy | `cargo_common_metadata` | `not applicable` | The lint validates Cargo package metadata in `Cargo.toml`. FreeBASIC has no Cargo manifest or crate metadata contract to inspect. |
| Clippy | `empty_loop` | `partial` | `FBL-LOOP-012` and `FBL-LOOP-013` report syntactically empty `DO`/`WHILE` and scalar `FOR` bodies, including inline loops. They cannot prove runtime nontermination or distinguish intentional hardware waits; macro expansions and semantic intent remain outside scope. |
| Clippy | `missing_spin_loop` | `partial` | `FBL-LOOP-012` catches wholly empty `DO`/`WHILE` bodies, but cannot infer when non-empty polling needs a target-specific pause/yield or distinguish synchronization and volatile-memory semantics. |
| Rubberduck | `EmptyDoWhileBlock` | `partial` | `FBL-LOOP-012` covers syntactically empty `DO`/`WHILE` bodies, but cannot infer whether an empty wait is intentional or reason about macro expansion. |
| Rubberduck | `EmptyForEachBlock` | `not applicable` | The current FreeBASIC parser supports scalar `FOR counter = ... TO ...` loops and has no `For Each` statement or collection-iteration syntax. |
| Rubberduck | `EmptyForLoopBlock` | `partial` | `FBL-LOOP-013` reports syntactically empty scalar `FOR...NEXT` bodies. It does not recommend removal because bound/step evaluation and the final counter value can be observable. |
| Rubberduck | `EmptyIfBlock` | `partial` | [`FBL-CF-008`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/EmptyIfBlockInspection.cs) checks empty multiline `IF` and `ELSEIF` bodies. Single-line empty-THEN forms and continued/ambiguous headers are skipped. |
| Rubberduck | `EmptyElseBlock` | `partial` | [`FBL-CF-009`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/EmptyElseBlockInspection.cs) checks empty multiline `ELSE` bodies; inline and continued constructs are outside the scanner. |
| Rubberduck | `EmptyCaseBlock` | `partial` | [`FBL-CASE-010`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/EmptyCaseBlockInspection.cs) checks empty multiline `CASE` bodies; findings are advisory and do not reason about compiler AST block spans or macro expansion. |
| Rubberduck | `EmptyWhileWendBlock` | `partial` | `FBL-LOOP-012` covers syntactically empty `WHILE...WEND` and `WHILE...END WHILE` bodies, but cannot infer intent or macro expansion. |

The linter candidate was built with `fbc64.exe`; semantic models were generated
with the existing `fbc.exe` 1.20.4-2, and fixture linking used `fbc64.exe`.
FBC source and binaries were not rebuilt or changed. The recurring,
proposed-rule, repair, and product CLI suites passed. A global
Boolean regression covers the compiler's ordering where its AST reference
precedes the matching module-level `V` record; the reader retains that type
evidence until the global fact arrives. Strict self-lint of the four changed
FreeBASIC files reported zero errors and 100 advisory warnings, primarily from
the deliberately faulty test fixture and the implementation include's global
storage conventions. The semantic-model reader was refactored to keep within
FBLint's routine-size and branch-complexity guidance. This verifies the current
subset, not complete equivalence with the upstream tools.

The current crosswalk entries are backed by focused fixtures: the parser rules
cover use-before-assignment and duplicate/covered `CASE` alternatives, the
semantic CLI tests verify compiler-confirmed undeclared names, and the proposed
rule suite now asserts an unreachable statement after `Exit Sub`. The new
`CASE` fixtures compile successfully and check exact diagnostic locations.

The current clang-tidy batch reviewed the next 14 entries after the Android
close-on-exec checks. It added `FBL-SEC-009` for direct CRT command-processor
calls, tightened `FBL-TEST-001` to inspect only assertion arguments, and added
`FBL-THREAD-001` for `pthread_kill(..., SIGTERM)`. The command-processor and
thread checks are intentionally limited to visible direct calls; aliases,
wrappers, and multiline calls remain outside their coverage. FreeBASIC source
was compiled for the linter with `fbc64.exe` 1.20.4-1; `fbc.exe` 1.20.4-2 was
used only as the semantic front end. The proposed, recurring (81 exact
findings), repair, and product CLI suites passed. Focused cases report four
unsafe CRT calls, no safe/null-probe findings, one `SIGTERM` thread call, and
two recognized assertion side effects. Candidate self-lint had no errors; its
seven fixture warnings are expected negative cases, alongside three existing
implementation advisories. A false undeclared-name warning for FreeBASIC's
built-in `SYSTEM` statement was fixed in the local keyword table. No FBC source
or binary was changed. The tested linter was promoted to `fb_linter.exe`,
preserving the prior active build as `fb_linter.exe.pre-command-processor-20260924`.

Rubberduck's inspection catalog is not yet fully reviewed. The three entries
listed above have been checked against their pinned inspection sources; the
remaining entries stay unreviewed rather than being inferred from the wiki
overview.

For the unused-variable pass, the `fbc64.exe` candidate passed all four FBLint
regression suites. The recurring suite reported 81 exact findings with its
safe cases accepted. Strict compiler-backed self-lint of `src/fb_linter.bas` and
both unused-variable fixtures produced zero errors and eight expected
`FBL311` findings. Linting the parser and semantic includes by themselves
produced zero errors and 117 unresolved-host-context advisories. The loop
check surfaced the parent-path depth counter in `DiscoverConfigPath`; it is
intentionally retained to cap the walk and now has a line-scoped `FBL311`
suppression. The installed executable reports ruleset `2026.09.24`.

The follow-up extends `FBL311` to never-read local declarations only when the
compiler sidecar supplies a unique local type kind of numeric, pointer,
dynamic/fixed string, or procedure. This path excludes UDT aggregates, global
symbols, parameters, ambiguous facts, and compiler-less mode. A fixture checks
uninitialized and `= ANY` scalar locals, an unused string, a read scalar, an
unused formal, and a UDT whose constructor and destructor mutate shared state;
the exact six expected numeric, pointer, procedure, and string diagnostics
appear only with authoritative semantic analysis.

The next four clang-tidy `bugprone-*` entries were reviewed against their
official check pages and FreeBASIC's constructor and pointer semantics. This
batch added `FBL-CTOR-001` for a missing base copy initializer and
`FBL-CTOR-002` for direct writes through a copy constructor's source parameter.
Both have safe and unsafe fixtures and compile with FBC. The CRTP check is not
applicable without template type parameters; dangling-handle coverage remains
partial because FreeBASIC has no standard view/span type and the existing
pointer checks only recognize a subset of temporary and local-address cases.
The candidate was built with `fbc64.exe` 1.20.4-1; the recurring suite used
`fbc.exe` 1.20.4-2 for semantic analysis and `fbc64.exe` for fixture linking.
The proposed, recurring (81 exact findings), repair, and product CLI suites
passed. FBC source and binaries were not changed.

The next four clang-tidy `bugprone-*` checks were reviewed against their
official pages and FreeBASIC 1.20.4 semantics. The extended-alignment
allocation check is not applicable: FreeBASIC's `FIELD` attribute can reduce
field alignment but cannot create an over-aligned UDT. The derived-method
shadow check is deferred. FreeBASIC permits derived static methods to shadow
base methods, including virtual methods, but Fblint does not yet retain enough
compiler-owned inheritance and signature relationships to report this without
guessing. The dynamic-static-initializer check is not applicable to FreeBASIC
local `Static` objects: their storage and construction are established at
program startup, and static variables can only use constant initializers. The
module-constructor ordering hazard is a separate issue. `FBL-API-001` partially
covers easily-swappable parameters when a simple, single-line `Sub` or
`Function` definition has adjacent parameters with exactly equal compiler
type identities and matching passing-mode syntax. Multiline, nested, optional,
or convertible parameter declarations and parameter-use suppression are not
covered. Safe/unsafe fixtures confirm the exact-type behavior and that the
warning is omitted without semantic analysis. The `fbc64.exe` 1.20.4-1 build,
proposed, recurring (81 exact findings), repair, and product CLI suites passed;
semantic analysis used `fbc.exe` 1.20.4-2. FBC source and binaries were not
changed.

## Current next steps

1. Review all remaining 2,843 entries and record a FreeBASIC-specific rationale
   without marking unevaluated entries as not applicable.
2. For each meaningful candidate, inspect FreeBASIC compiler semantics and
   add positive, negative, and boundary regression cases before marking it
   mapped or partial.
3. Continue closing the direct-expression `FBL-BOOL-013` and `FBL-BOOL-014`
   source-span boundaries: multiline expressions, non-ASCII lines, and
   included files. Boolean comparisons in built-in assertion calls now have a
   separate same-line token path, but multiline calls and custom macro
   expansions still need distinct source-mapping evidence.

The clang-tidy explanation of chained comparisons describes the distinction
between `a < b < c` and `(a < b) && (b < c)` and notes explicit parentheses as
an alternative when comparison-result behavior is intentional. FreeBASIC also
permits overloaded operators, so the current warning is advisory rather than
an automatic fix. See [clang-tidy's check documentation](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/chained-comparison.html)
and the [FreeBASIC operator reference](https://www.freebasic.net/wiki/KeyPgOperator).

The 20 clang-tidy `abseil-*` checks were reviewed individually against their
official pages. They are not FreeBASIC checks because they require Abseil's C++
types, overloads, namespaces, compatibility boundaries, or API migration
rules. No generic lint was inferred from those library-specific rules. The
string-concatenation checks were also compared with FBC's optimizer: it flattens
multi-part concatenation during assignment and lowers dynamic-string self-
concatenation through the concat-assign runtime path, so a parallel style
warning would need evidence of a missed optimization before being useful.

The five clang-tidy `altera-*` checks were reviewed against their OpenCL and
Intel FPGA compiler requirements. Four depend on that execution model and do
not transfer to FreeBASIC. `altera-struct-pack-align` is deferred rather than
discarded because UDT padding could support a conservative FreeBASIC check;
compiler-derived layout and ABI context are required before reporting it.

The 14 clang-tidy `android-cloexec-*` checks were reviewed against their
individual API guidance. `FBL-SEC-008` now covers direct single-line calls on
Linux and Android, including the FreeBASIC CRT spellings `open_`, `pipe_`, and
`socket_`. It checks statically inspectable flag expressions and literal
`fopen` modes, but deliberately skips computed flags, dynamic modes, multiline
calls, custom aliases, FreeBASIC's language-level `OPEN`, and follow-up
descriptor handling. The separate `TEMP_FAILURE_RETRY` comparison check is
not applicable because it depends on a glibc/Bionic macro contract rather than
a FreeBASIC API. Focused unsafe, safe, and non-Android target fixtures exercise
these boundaries.

The next three clang-tidy exception checks do not transfer to FreeBASIC.
Although FreeBASIC supports copy constructors and has `ERR`/`ON ERROR` runtime
handling, its manual says `TRY`/`CATCH` is future work; it has no C++ exception
object, unwinding, or `noexcept` contract. Therefore an empty catch block, a
throwing exception-copy constructor, and exception escape from a destructor or
special member are not representable checks. See [Clang's empty-catch check](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/empty-catch.html),
[exception-copy-constructor check](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/exception-copy-constructor-throws.html),
[exception-escape check](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/exception-escape.html),
and [FreeBASIC error handling](https://www.freebasic.net/wiki/ProPgErrorHandling).

`bugprone-float-loop-counter` does transfer. `FBL-LOOP-010` warns for inline
`Single`/`Double` counters even with `--no-semantic`; predeclared counters use
schema-v4 compiler facts joined from a direct variable-reference `E` record to
the `V` record by symbol ID. Compiler-internal datatype IDs are not decoded.
Counters with no such direct reference, multiline `For` headers, and type
aliases are not reported. Tests cover inline and predeclared floating counters,
integer counters with decimal bounds, and semantic-disabled fallback. See
[Clang's float-loop-counter check](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/float-loop-counter.html).

`bugprone-too-small-loop-variable` partially transfers to `FBL-LOOP-011`.
The check requires compiler-confirmed fixed-width types for a `Byte`, `UByte`,
`Short`, or `UShort` counter and a direct variable used as the dynamic `To`
bound. It compares their representable ranges, including signedness, and warns
when the bound's full type range does not fit the counter. It also warns when
the bound has the same narrow type as the counter, because FreeBASIC advances
the counter before checking the endpoint and a dynamic extreme can wrap.
FreeBASIC converts the `To` value to the counter type before iteration; its
existing warning covers constant bounds, which FBLint leaves alone. Calls,
compound bounds, target-sized `Integer`/`UInteger`, and compiler-less analysis
are excluded. Tests cover wider and signedness-mismatched bound types,
same-type endpoints, fitting types, constant bounds, and missing semantic
analysis. See
[Clang's too-small-loop-variable check](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/too-small-loop-variable.html)
and FBC's local `C:\Nextcloud\games\FreeBASIC_packages\fbc\src\compiler\parser-compound-for.bas`
implementation and `C:\Nextcloud\games\FreeBASIC_packages\fbc\tests\warnings\for-limit-too-big.bas`
warning test.

The next four clang-tidy checks were reviewed individually. `bugprone-fold-init-type`
is limited to the C++ standard fold APIs `std::accumulate`, `std::reduce`, and
`std::inner_product`; FreeBASIC has no equivalent standard range-fold API.
`bugprone-forwarding-reference-overload` requires templates and rvalue-reference
overload resolution, which FreeBASIC does not support. `bugprone-forward-declaration-namespace`
is deferred: FreeBASIC `Type` aliases can express forward type references, but
Fblint does not retain enough semantic alias-target and namespace-use context to
identify unused wrong-namespace aliases. See Clang's [fold-init-type](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/fold-init-type.html),
[forward-declaration-namespace](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/forward-declaration-namespace.html),
[forwarding-reference-overload](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/forwarding-reference-overload.html),
and FreeBASIC's [Type alias](https://www.freebasic.net/wiki/KeyPgTypeAlias) and
[namespace](https://www.freebasic.net/wiki/KeyPgNamespace) documentation.

`bugprone-implicit-widening-of-multiplication-result` partially maps to
`FBL-NUM-002`. The semantic path compares compiler-confirmed built-in
multiplication AST nodes with the resolved type of a same-line simple
assignment target or declaration initializer. It reports only when a
recognized integer product is narrower than the destination. The operator
enum values are compiler-internal and are accepted only from the inspected
FreeBASIC 1.20.4 producer; unknown producer versions fail closed. Tests cover
modern `fb` `Long * Long` assigned to `LongInt` on the explicit Win32 target,
QuickBASIC `Integer * Integer` assigned to `Long`, same-width products,
already-wide `LongInt` operands, and an overloaded `*` returning `Long`. The
legacy compiler-less heuristic remains available and can still warn on
already-wide or overloaded products. Pointer offsets, returns, fields, arrays,
multiline expressions, and target-sized integers without a known width remain
outside the semantic implementation. See [Clang's check
documentation](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/implicit-widening-of-multiplication-result.html).

The next four clang-tidy checks do not transfer to FreeBASIC. `bugprone-inaccurate-erase`
depends on C++ containers' erase-remove idiom. `bugprone-inc-dec-in-conditions`
targets prefix/postfix `++` and `--`; FreeBASIC instead has compound assignment
statements such as `+=` and `-=`, which are not value-producing expression
operators. `bugprone-incorrect-enable-if` depends on C++ template SFINAE and
`std::enable_if`, while `bugprone-incorrect-enable-shared-from-this` depends on
the `std::shared_ptr` / `std::enable_shared_from_this` ownership protocol. These
are library- and syntax-specific checks, not general collection, condition, or
reference-counting rules. See Clang's [inaccurate-erase](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/inaccurate-erase.html),
[inc-dec-in-conditions](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/inc-dec-in-conditions.html),
[incorrect-enable-if](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/incorrect-enable-if.html),
[incorrect-enable-shared-from-this](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/incorrect-enable-shared-from-this.html),
and FreeBASIC's [operator reference](https://www.freebasic.net/wiki/KeyPgOperator),
[compound addition assignment](https://www.freebasic.net/wiki/KeyPgOpCombineAdd),
and [assignment guide](https://www.freebasic.net/wiki/ProPgAssignments).

The following four clang-tidy checks were reviewed against FreeBASIC 1.20.4.
`bugprone-incorrect-roundings` partially maps to `FBL-NUM-018`, which catches
same-line `CInt` arguments with an exact half offset; FreeBASIC's `CInt` already
uses round-to-even, and the heuristic intentionally excludes other casts and
multiline expressions. `bugprone-infinite-loop` is deferred because the linter
does not track condition-variable writes, aliases, and call effects across a
loop body. `bugprone-integer-division` partially maps to `FBL-NUM-017`: FreeBASIC
`/` is floating-point division, while the explicit `\` operator truncates and
can still be suspicious when a decimal operand is used for a floating result.
`bugprone-invalid-enum-default-initialization` is also deferred. FreeBASIC
zero-initializes variables, and enums can begin at nonzero values, but the
semantic sidecar does not report enumerator values or the complete initialization
context needed for a safe warning. See Clang's [incorrect-roundings](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/incorrect-roundings.html),
[infinite-loop](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/infinite-loop.html),
[integer-division](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/integer-division.html),
[invalid-enum-default-initialization](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/invalid-enum-default-initialization.html),
and FreeBASIC's [CInt](https://www.freebasic.net/wiki/KeyPgCint),
[division](https://www.freebasic.net/wiki/KeyPgOpDivide),
[integer division](https://www.freebasic.net/wiki/KeyPgOpIntegerDivide),
[enum](https://www.freebasic.net/wiki/KeyPgEnum), and
[variable initialization](https://www.freebasic.net/wiki/ProPgInitialization) documentation.

The next four clang-tidy checks were reviewed against FreeBASIC 1.20.4.
`bugprone-lambda-function-name` and
`bugprone-misleading-setter-of-reference` do not have matching FreeBASIC
constructs. FreeBASIC does support textual `#define` and multiline `#macro`
substitution, so `bugprone-macro-parentheses` partially maps to `FBL-PP-001`
and `bugprone-macro-repeated-side-effects` to `FBL-PP-002`. The first checks
conservative single-line expression macros; the second checks locally defined
macros whose repeated parameter receives a same-line call expression. The
second also excludes preprocessor-only quoting/evaluation contexts. Both
remain source heuristics and document excluded macro forms. See Clang's
[lambda-function-name](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/lambda-function-name.html),
[macro-parentheses](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/macro-parentheses.html),
[macro-repeated-side-effects](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/macro-repeated-side-effects.html),
and [misleading-setter-of-reference](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/misleading-setter-of-reference.html),
along with FreeBASIC's [macro guide](https://www.freebasic.net/wiki/ProPgMacros),
[`#define`](https://www.freebasic.net/wiki/KeyPgPpdefine), and
[`#macro`](https://www.freebasic.net/wiki/KeyPgPpmacro) documentation.

The narrowing-conversion entries were checked against Clang's current
[`bugprone-narrowing-conversions`](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/narrowing-conversions.html)
documentation; `cppcoreguidelines-narrowing-conversions` is documented as an
alias. `FBL-NUM-003` now uses schema-v4 compiler type spellings for a tested
subset of single-line variable assignments and declaration initializers. Its
unsafe fixture confirms integer width loss, signed/unsigned risk, integer-to-
float precision loss, floating-to-integer conversion, and `Double`-to-`Single`;
safe widening, explicit casts, and small literals stay clear. The compiler-less
path retains the two pre-existing large-literal checks. `fbc64.exe` built the
FBLint candidate; `fbc.exe` 1.20.4-2 supplied semantic models without being
rebuilt. Proposed, recurring, repair, and product CLI regression suites passed.
FBC source and binaries were not changed.

The unused-parameter pass adds opt-in `FBL-DATA-001` for explicitly private,
unqualified module-level `Sub` and `Function` definitions using the default
calling convention. Parameters read or written by the body and underscore-
prefixed names are ignored; public/default-visible procedures, methods, C
calling conventions, aliases, macro/preprocessor/inline-assembly bodies are
excluded. Private callback registration is not tracked, so the check remains
opt-in and does not offer a signature rewrite. This advances clang-tidy
`misc-unused-parameters`, Pylint `W0613`, and Ruff `ARG001` to the tested
partial status; Ruff method-argument checks remain deferred. Rubberduck's
`VariableNotUsed` remains mapped only to local variables: its pinned inspection
filters for `DeclarationType.Variable` rather than procedure parameters. The
proposed, recurring (81 exact
findings), repair, and product CLI suites passed, both fixtures compile with
FBC 1.20.4-2, and four real callback/helper examples produce no finding. The
FBLint candidate was built with `C:\FreeBASIC\fbc64.exe`; no FBC source or
binary was changed.

The `bugprone-too-small-loop-variable` pass adds `FBL-LOOP-011` for compiler-
confirmed `Byte`, `UByte`, `Short`, and `UShort` counters with a direct variable
as the dynamic `To` bound. It compares full numeric ranges, including
signedness, and also reports same-type narrow bounds because FBC advances the
counter before retesting, so a dynamic endpoint can wrap. Constant bounds are
left to FBC's warning. Calls, compound bounds, target-sized `Integer`/`UInteger`,
and compiler-less checks are excluded. Four unsafe type/range cases and fitting,
constant, target-sized-type, and compiler-less counterexamples are covered by
fixtures. The candidate was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1;
semantic analysis and fixture compilation used repository `bin\fbc.exe`
1.20.4-2. Proposed,
recurring (81 exact findings), repair, and product CLI suites passed. The
installed-linter strict review found no errors or findings in the new fixtures;
15 existing warnings remain in unrelated linter source lines. FBC source and
binaries were not changed.

The next Clippy review covered `needless_bool` and `needless_bool_assign`.
`FBL-BOOL-015` now also recognizes exact adjacent multiline `If`/`Else` blocks
whose branches return opposite Boolean literals, in addition to its existing
opposite assignments to one compiler-confirmed Boolean variable. Both shapes
require an FBC-confirmed Boolean condition; numeric truthy conditions, mixed
branch forms, extra statements, and uncertain source spans remain excluded.
The return checks add three exact findings, while tests keep numeric conditions,
same-value returns, extra branch statements, and mixed forms out. FBLint was
built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1; semantic analysis used the
existing repository `bin\fbc.exe` 1.20.4-2. The proposed, recurring (84 exact
findings), repair, and product CLI suites passed. Strict self-lint, include
lint, and fixture lint reported zero errors. FBC source and binaries were not
changed.

The Boolean-to-integer review adds opt-in `FBL-BOOL-017` for exact adjacent
multiline `If`/`Else` branches returning opposite bare integer `1`/`0` literals
under a compiler-confirmed Boolean condition. FreeBASIC Boolean true is `-1`,
so the useful conversion is `Abs(CInt(condition))`, or the same expression with
`Not` when branch values are reversed; a direct `CInt` would not preserve the
intended 1/0 mapping. Tests cover Boolean variables and Boolean-returning calls,
both branch orientations, and non-findings for numeric truthiness, same-value
returns, other constants, extra statements, integer comparison results not
typed Boolean by the sidecar, default-disabled use, and missing compiler
semantics. An executable probe confirms `Abs(CInt(TRUE/FALSE))` gives
1/0. Clippy's `approx_constant` and `manual_clamp` do not have standard
FreeBASIC constants or a canonical clamp API to recommend, and `manual_range_contains`
has no FreeBASIC range object; these three entries are recorded as not
applicable. FBLint was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1, using the
existing `C:\FreeBASIC\fbc.exe` 1.20.4-2 only for semantic analysis. The
proposed, recurring (84 exact findings), repair, and product CLI suites passed.
Strict self-lint, include lint, and Boolean fixture lint reported zero errors.
FBC source and binaries were not changed.

Clippy's `assertions_on_constants` maps partially to `FBL-TEST-006`. The rule
checks direct `Assert` and `AssertWarn` calls with Boolean or integer-literal
arguments, including parenthesized and radix-prefixed literals; it skips named
constants and folded expressions until their values can be confirmed from
compiler semantics. It also skips QB-compatibility mode, where `Assert` may be a
user-defined routine and built-in macros use separate aliases. The finding
notes that the condition has no runtime-dependent information when assertions
are enabled, and deliberately offers no automatic replacement. FreeBASIC's
`Assert` only generates checking code under `-g` or `-eassert`, while
`#assert` is a distinct compile-time directive. The Clippy inventory entry is
recorded as partial. FBLint was built with `C:\FreeBASIC\fbc64.exe`
1.20.4-1. The proposed-rule suite passed; the recurring suite passed with 84
exact findings using `fbc.exe` 1.20.4-2 for semantic analysis and `fbc64.exe`
for fixture linking. Repair and product CLI suites also passed. Strict linting
of the changed FreeBASIC source and fixtures had zero errors; the constant
fixture produced exactly nine intended findings and the QB fixture produced
none. The Boolean assertion fixture now produces ten intended `FBL-BOOL-014`
findings; its integer, function-call, compound-expression, and non-assertion
counterexamples remain quiet. The QB fixture compiles with an Integer flag and
produces no Boolean-comparison finding, including for a user-defined `Assert`.
Clippy's `bool_assert_comparison` is now partial: direct same-line built-in
`Assert`/`AssertWarn` calls use source tokens plus schema-8/9 declaration types
instead of unavailable macro-expansion spans. Multiline calls and custom macro
expansions remain excluded. The linter reader accepts schemas 8 and 9 while retaining
schemas 2, 3, and 4, and `FBL-NUM-027` requests debug line records only when
selected so schema-8/9 AST nodes can anchor `\=` findings. FBC source and
binaries were not changed.

Clang-tidy's [`bugprone-unchecked-string-to-number-conversion`](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/unchecked-string-to-number-conversion.html)
maps partially to opt-in `FBL-STR-013`. FreeBASIC's [`Val`](https://www.freebasic.net/wiki/KeyPgVal)
and string-targeted [`CInt`](https://www.freebasic.net/wiki/KeyPgCint)
conversions return a value without exposing whether parsing consumed a valid
number. `Val` accepts the longest numeric prefix and returns zero when parsing
cannot start. The rule reports unqualified calls to `Val`, `ValInt`, `ValLng`,
`ValUInt`, and `ValULng`. Its same-line `C*` and `Cast` subset recognizes direct
string literals and operands which schema-4/schema-8/schema-9 expression facts prove to
be `String` or `WString`. Numeric casts, qualified member calls, and uncertain
spans remain quiet. It does not attempt to prove a separate full-input or
range guard. It is opt-in because prefix parsing can be intentional. FreeBASIC
has no standard checked parser or mechanical fix. The upstream entry is
recorded as
partial. Macro-expanded calls and `Input` statements are outside scope.
Regression fixtures cover all five `Val*` functions, both string types,
string-to-numeric casts, numeric cast non-findings, member calls, comments,
literals, opt-in behavior, and compiler-less limits. The selected fixture has
13 findings with semantics and eight without; the safe fixture has none. The
proposed, recurring (84 exact findings), repair, and product CLI suites passed.
Strict lint of the six changed FreeBASIC files reports zero errors and 128
warnings. `C:\fblint\fb_linter.exe` is updated; its previous binary is kept at
`C:\fblint\fb_linter.exe.before-unchecked-string-conversion-20260924.bak`.
Fblint was built with `C:\FreeBASIC\fbc64.exe`; semantic checks used the
existing `C:\FreeBASIC\fbc.exe` 1.20.4-2. No FBC source or binaries were
changed.

Clippy's current stable page reports 822 active lints in its badge and includes
17 additional cards in the deprecated group. The inventory generator now
counts non-deprecated cards separately, fails if that count disagrees with the
badge, and retains deprecated cards for individual review. The clang-tidy
`bugprone-misplaced-operator-in-strlen-in-alloc` check maps partially to opt-in
`FBL-STR-014`. It checks direct same-line `Allocate`, `CAllocate`, and
`ReAllocate` size/count arguments for `StrLen`, `StrNLen`, `WcsLen`,
`WcsNLen`, and their `_s` forms when the first argument is a simple pointer
name advanced by exactly one. Parenthesized increments, qualified/member
calls, other pointer expressions, non-allocation length calls, and multiline
expressions are excluded. Advancing into a string can be intentional, so the
finding is advisory and has no automatic fix. Regression cases cover the
allocation APIs, default-disabled behavior, a parenthesized boundary, and a
length call outside allocation.

The Clippy snapshot count check and Ruff extraction discrepancy were reconciled
on 2026-09-25. The Ruff parser validates all 969 rule-code cells, including
removed-rule cards, and ten review dispositions were restored after a parser
refresh omitted them. The refreshed Pylint catalog now contains 573 message/code
pairs. The current inventory has 3,093 entries; 250 have a review disposition
and 2,843 remain unreviewed (verified 2026-09-25).

The next four Clippy indexing checks were reviewed against [Clippy's stable
catalog](https://rust-lang.github.io/rust-clippy/stable/index.html) and the
FreeBASIC [array documentation](https://www.freebasic.net/wiki/DevArrays).
`out_of_bounds_indexing` now maps
partially to `FBL317`, which checks direct decimal-literal accesses against
fixed dimensions in the active scope, including module-level arrays and
implicit bounds under a known `OPTION BASE`. It deliberately leaves dynamic,
redimensioned, erased dynamic, conditionally declared, included, and
macro-expanded arrays unknown, and it does not evaluate named constants or
expressions. Fixed-array [`ERASE`](https://www.freebasic.net/wiki/KeyPgErase)
keeps its bounds because it only resets the elements. The safe and
unsafe fixtures compile with `fbc64.exe`; the unsafe cases check module and
local type-first declarations, while safe cases cover scope shadowing, array
parameters, dynamic arrays, member fields, and `OPTION BASE 1`. The broader
`indexing_slicing` check remains deferred because
FBLint cannot yet prove guard coverage or build-time
[`-earray`](https://www.freebasic.net/wiki/CompilerOptearray)/[`-exx`](https://www.freebasic.net/wiki/CompilerOptexx) settings;
the iterator-cardinality and optimizer-specific assertion checks have no
direct FreeBASIC counterpart. All four Fblint regression suites pass with the
candidate built by `fbc64.exe`; FBC was not changed.

Clang-tidy's `bugprone-suspicious-realloc-usage` maps partially to `FBL802`.
The compiler docs confirm that `ReAllocate` returns null on failure and leaves
the original allocation unchanged, while a literal zero size behaves like
deallocation. Regression fixtures cover direct overwrite, a nested size
expression, a checked temporary, explicit zero-size deallocation, and a
user-defined member with the same name. The core warning and opt-in
`FBL-PTR-006` share the same parser to keep their boundaries consistent. The
proposed, recurring (84 exact findings), repair, and product CLI suites pass.
Fblint is built with `C:\FreeBASIC\fbc64.exe`; no FBC source or binaries were
changed.

Clang-tidy's [`bugprone-unused-return-value`](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/unused-return-value.html)
maps partially to `FBL-ERR-009` and `FBL-RET-008`. FreeBASIC documents that
[`GetMouse`](https://www.freebasic.net/wiki/KeyPgGetMouse) and
[`GetJoystick`](https://www.freebasic.net/wiki/KeyPgGetjoystick) return status
values, but it has no general must-use declaration for every function. The
rule checks only direct standalone same-line calls to these gfxlib routines
(including QB aliases) or user routines named with `FALLIBLE_`. It skips
captured/tested values, output and nested expressions, qualified calls, and
continued calls. `FunctionReturnValueDiscarded` in Rubberduck maps to the same
explicitly constrained user-function subset. The unsafe fixture exercises two
gfxlib calls and one `FALLIBLE_` routine; the safe fixture checks assignments,
conditions, continued calls, output expressions, and a qualified user method.
Both fixtures compile cleanly with `fbc64.exe` 1.20.4-1. The unsafe fixture
reports exactly three instances under each status rule; the safe fixture is
clean. The proposed, recurring (84 exact findings), repair, and product CLI
suites pass on the built candidate. Strict linting of changed FreeBASIC sources
had zero errors; the standalone `.bi` scan retains its existing unresolved
parent-module symbol warnings. Candidate SHA-256
`D6690A317614251B8A0C99BBD05C656D59AFAE926E8B2A74F1F51AA7A49B143E` matches
the installed `fb_linter.exe`; the previous installed binary is backed up as
`fb_linter.exe.before-unused-return-20260924.bak`. No FBC source or binaries
were changed.

Clippy's [`allow_attributes`](https://rust-lang.github.io/rust-clippy/stable/index.html#allow_attributes)
maps partially to `FBL-DOC-SUP-004`, which reports stale honored line
suppressions when both `--honor-suppressions` and
`--report-unused-suppressions` are enabled. Its companion
[`allow_attributes_without_reason`](https://rust-lang.github.io/rust-clippy/stable/index.html#allow_attributes_without_reason)
maps partially to opt-in `FBL-DOC-SUP-005`. The rule requires a non-empty
`REASON: explanation` after the rule list on line and next-line
`FB-LINTER`/`FBLINT` directives and line-level `NOLINT` suppressions. It does
not judge reason quality or inspect project-level configuration. Suppression scanning now
ignores strings and block-comment examples, validates `NOLINT` rule lists, and
keeps reason words such as `ALL` out of the rule selector. The focused fixture
checks missing and empty reasons, all three marker spellings, ordinary prose,
and marker-looking string content. The rule remains disabled by default and
reports exactly three missing/empty cases when explicitly selected.

The constness pass replaces FBL426's cast-token guess with FBC 1.20.4 warning
40, requested only when the rule is enabled and attributed only to the analyzed
root source. Unsafe and safe casts, cast-like comments/strings, included-file
warnings, and compiler-less analysis have focused coverage. Fblint was built
with `C:\FreeBASIC\fbc64.exe`; semantic checks use the existing
`C:\FreeBASIC\fbc.exe` 1.20.4-2. The recurring, proposed-rule, repair, and
product CLI suites passed. Strict self-lint reported no errors; its remaining
warnings include existing standalone-include unresolved names and global
storage conventions, plus the expected FBL426 unsafe fixture findings. The
installed `fb_linter.exe` matches the validated candidate at SHA-256
`0DA91B2B22715BD65327ACD7C0867FC2954FAB4C40E8543823641E7AEABD2BFF`; its
previous version is backed up as
`fb_linter.exe.before-const-warning-20260924`. FBC source and compiler binaries
were not rebuilt or changed.

Clippy's [`empty_loop`](https://rust-lang.github.io/rust-clippy/stable/index.html#empty_loop)
and [`missing_spin_loop`](https://rust-lang.github.io/rust-clippy/stable/index.html#missing_spin_loop)
map partially to `FBL-LOOP-012` and `FBL-LOOP-013`. `FBL-LOOP-012` checks
empty FreeBASIC `DO...LOOP` and `WHILE...WEND` / `END WHILE` bodies;
`FBL-LOOP-013` checks scalar `FOR...NEXT` bodies. Both track nested and
colon-separated statements, ignore comments and blank lines, and exclude code
in disabled `#if 0` sections, inline assembly, and macro definitions. The
headers are checked before a loop is tracked, so an incomplete `DO WHILE`,
`DO UNTIL`, or `FOR` header is not treated as a valid empty loop. The checks do
not infer polling intent, volatile access, target-specific spin hints, or
whether a `FOR` loop's bounds, step, overloaded operators, or final counter
value are needed. In particular, they do not offer automatic removal.
Regression fixtures cover empty multiline, nested, and inline forms,
parenthesized `FOR` bounds, string literals containing `TO`, work/yield bodies,
disabled code, and malformed incomplete source. The semantic sidecar reader
does not retain source-level loop-body ranges, so these two structural checks
remain syntax-based; compiler-confirmed expression and type facts are used by
other rules where the sidecar exposes them. Rubberduck's
[`EmptyForLoopBlock`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/EmptyForLoopBlockInspection.cs)
and [`EmptyForEachBlock`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/EmptyForEachBlockInspection.cs)
inspire this coverage. `For Each` is not part of FreeBASIC grammar, and the
upstream suggestion to remove empty `For...Next` blocks is not transferred:
loop-control evaluation can still have observable effects.

## 2026-09-26: Add empty scalar FOR body analysis

`FBL-LOOP-013` extends the existing empty-loop scanner to FreeBASIC scalar
`FOR...NEXT` loops. Header recognition requires a top-level assignment and a
top-level `TO` token followed by a non-empty bound; it skips quoted strings
and nested expressions so `TO` inside a string or a function argument does
not stand in for the loop delimiter. The tracker treats a nested loop as
content in its parent and handles `NEXT inner, outer` closing multiple nested
loops. The diagnostic is an advisory to verify intent, not a claim that the
loop is dead or safe to remove. Initial, end, and step expressions, the
counter's post-loop value, and overloaded UDT loop operations may all matter.

Rubberduck's `EmptyForLoopBlock` analyzes `For...Next`; its `EmptyForEachBlock`
is not applicable because current FreeBASIC grammar has no `For Each` form.
`EmptyDoWhileBlock` and `EmptyWhileWendBlock` partially map to
`FBL-LOOP-012`. These correspondences and their limits are recorded in the
inventory. No fbc source or compiler binary was changed.

The proposed-rule suite asserts exact `FBL-LOOP-013` locations for ordinary,
inline, parenthesized-bound, string-bound, and nested-loop cases; nonempty and
disabled `FOR` loops remain quiet. Both loop fixtures compile with the existing
`fbc64.exe`. The proposed-rule suite passed with semantic analysis, the product
CLI suite passed, the recurring suite passed with 84 exact findings and safe
cases accepted (including its existing compiler warning 25 probe), and the
repair suite passed. Strict local lint of the changed module, include, and
fixtures reported zero errors; the standalone include emitted context-related
undefined-name warnings, and the unsafe fixture emitted the expected loop and
unused-counter warnings. The installed `fb_linter.exe` reports exactly five
`FBL-LOOP-013` findings in the unsafe fixture and none in the safe fixture.
Its SHA-256 is
`90413DFDECE911BF08D7C3ABBDD615CCE1D6AC18872136B28B226479D94A6DB4`; the
previous executable is retained as
`fb_linter.exe.before-empty-for-loop-20260926.bak` with SHA-256
`7440E5A54452584531DF59037AEED683978C9278A42EE4AEF74FB9EC348EFCA8`. The
installed `fbc.exe` and `fbc64.exe` hashes are unchanged. The fbc checkout is
clean.

The next 25 Clippy cards were reviewed against the [official stable lint
catalog](https://rust-lang.github.io/rust-clippy/stable/index.html) and
FreeBASIC semantics. The batch records 20 not-applicable checks, four deferred
checks, and one partial mapping. `cast_enum_truncation` partly maps to
`FBL-NUM-026`: FBC warning 25 catches enum constants that overflow an explicit
narrowing conversion, but the semantic sidecar does not track the finite value
set of runtime enum variables. I added that compiler-confirmed case to
`test_constant_conversion_overflow_unsafe.bas` and raised its expected count
from four to five. The [FreeBASIC Enum reference](https://www.freebasic.net/wiki/KeyPgEnum)
documents enumerators as constants and states that an Enum instance has the
size of `Integer`; the regression exercises the constant conversion path.
Clippy itself describes `cognitive_complexity` as an unreliable measurement
and points to `excessive_nesting` and `too_many_lines`, which remain separate
catalog entries for review.

The proposed-rule suite passed. The recurring suite passed with 84 exact
findings, and its semantic probes passed. The repair and product CLI suites
also passed. The modified unsafe enum fixture compiled with the existing
`C:\FreeBASIC\fbc64.exe`. Strict linting of the enum conversion fixtures
produced exactly five expected `FBL-NUM-026` warnings in the unsafe fixture, no
findings in the safe fixture, and no errors. The installed `fb_linter.exe` has
SHA-256 `5F9FC16B9E11CFE6E30909AE2DAFFB233D1A75B98118EAA83C5AC90A2FAEFF60`;
it was built with the existing `fbc64.exe`. The installed compiler hashes
remain `fbc.exe`
`27FF0260FDD835A7139FFBBF2B7D9A05697C88851E30BD2858D7F0C25BD17921` and
`fbc64.exe` `9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.
The FBC checkout has no working tree changes.

A further 25 Clippy cards were reviewed against the [official stable lint
catalog](https://rust-lang.github.io/rust-clippy/stable/index.html) and
FreeBASIC semantics: 20 are not applicable, four are deferred, and one maps
partially. `decimal_bitwise_operands` maps partially to the new opt-in
`FBL-NUM-029`. With FBC's compiler-backed same-line expression spans, it checks
direct decimal integer operands of built-in `And`, `Or`, and `Xor` expressions.
Radix-prefixed literals, arithmetic expressions, `AndAlso`, overloaded or
non-integer operators, and compiler-less analysis are excluded. Constant-only
expressions are included only when both sides are direct decimal literals.
`decimal_literal_representation` remains not applicable as a broad style
heuristic; the narrower bit-mask case is tracked by `FBL-NUM-029`.

The four deferred cases need stronger semantic evidence: identifying mutated
but never queried collections; distinguishing value/pointer reinterpretations;
proving side effects inside `Assert` across build modes; and proving a safe
dereference/address-of identity. The [FreeBASIC Assert reference](https://freebasic.net/wiki/KeyPgAssert)
documents its debug/assert build-option behavior. Other N/A rationales are
recorded row-by-row in the CSV, including Rust-only traits and macro hygiene,
and the language-specific behavior of [`MkDir`](https://www.freebasic.net/wiki/KeyPgMkdir)
and [`UNION`](https://www.freebasic.net/wiki/KeyPgUnion).

The unsafe fixture reports exactly four selected `FBL-NUM-029` findings; the
safe fixture and compiler-less analysis remain clean. Both fixtures compile
with the existing `fbc64.exe`. The proposed-rule, recurring (84 exact
findings), source-repair, and product CLI suites pass. Strict lint reports no
errors and 131 warnings across the linter source/include set; both new
fixtures have zero warnings. The installed linter reports exactly four
findings for the unsafe fixture and none for the safe fixture. It was built
with existing `fbc64.exe` 1.20.4-1; semantic regression tests used existing
`fbc.exe` 1.20.4-2. The installed `fb_linter.exe` SHA-256 is
`E17472F187FF5C1092CDCF48F357DEA2B7315C05785F5A89DBE6C8A60E2D142A`; the
previous installed binary is backed up as
`fb_linter.exe.before-decimal-bitwise-20260925.bak` with SHA-256
`5F9FC16B9E11CFE6E30909AE2DAFFB233D1A75B98118EAA83C5AC90A2FAEFF60`. No FBC
source or compiler binaries were rebuilt or changed.

The newly installed `C:\FreeBASIC\fbc.exe` emits semantic model schema 9
(the `FBCSEM` header reports version `9` and compiler `1.20.4`); its schema
layout is documented in compiler checkout commit `26ec8bb53`. Schema 9 retains
the schema-8 record shapes, while its
expression operator fields preserve parser-resolved operations after AST
normalization or lowering. Fblint now accepts schema 9 alongside schemas 2, 3,
4, and 8, without removing the schema-8 reader path. Its version-pinned raw AST
mappings remain limited to the inspected 1.20.4 compiler family.

The proposed-rule, recurring (84 exact findings), repair, and product CLI
suites pass using the schema-9 compiler. The four expected `FBL-NUM-029`
findings are present through schema 9; semantic probes also pass. The linter
was built with `fbc64.exe` 1.20.4-1, which does not provide `-semantic-model`;
the 1.20.4-2 `fbc.exe` produced the semantic models. The FBC compiler checkout
remains clean. Strict lint of the edited semantic include and both new rule
fixtures returned zero errors; the fixtures remain warning-free. The installed
`fb_linter.exe` SHA-256 is
`C5909A62E98E5DAF10E7524524D8BC8F2FE0FFFB9826CCABDD6E50837EA671BB`. The
previous installed binary is backed up as
`fb_linter.exe.before-schema9-20260925.bak` with SHA-256
`E17472F187FF5C1092CDCF48F357DEA2B7315C05785F5A89DBE6C8A60E2D142A`.
Compiler SHA-256: `fbc.exe`
`43CE5E891D92FB3DF21EB4470B28A2308ABCD0948DA0813E5574577813538F40`,
`fbc64.exe`
`9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.

## 2026-09-25: Compiler-family and string-rule audit

The generic FBC-family predicate and fixture-name approximations are retired
in the standalone linter. `FBL-COMP-001`, `002`, `005`, and `006` are not
active rules. `FBL-COMP-003` requires a literal top-level source `#cmdline`
that requests `-w none`; `FBL-COMP-004` requires a source without `#lang` and
without discovered FreeBASIC project build configuration. These checks do not
infer build policy from an `fbc` mention. `FBL-STR-005` and `FBL-STR-007`
remain inactive because valid `Len`, `Asc`, `Chr`, and `WChr` behavior does not
make identifier spelling evidence of misuse. `FBL-STR-008` remains active only
for a simple same-variable append inside a loop when semantic facts resolve
the target as a dynamic `String`; mismatched names, fixed strings, ambiguous
scopes, and compiler-less analysis are quiet. The false-generality fixture
exercises numeric `Len`, wide/narrow character calls, two independently named
dynamic `String` self-appends, a fixed-length `String` self-append, and a
dynamic-string assignment whose right-hand side starts with a different
variable. The test runner also confirms that STR-008 is silent with
`--no-semantic`.

The currently installed `C:\FreeBASIC\fbc.exe` emits schema 12, not schema 9.
The reader now validates schema-12 `I` records for compiler-inserted
constructor/destructor calls and checks their footer count while preserving
schemas 2, 3, 4, 8, and 9. A new fixture proves the model contains and the
linter accepts both an implicit constructor and destructor fact
(`implicit-calls=2`). This keeps semantic regression tests on the actual
installed compiler instead of falling back because of an unsupported schema.

The proposed-rule and product CLI suites pass with `fbc.exe`; the recurring
suite passes with 84 exact findings and safe cases accepted, with its existing
compiler warning 25 probe; the source-repair suite passes with `fbc64.exe`.
The new semantic fixture has zero strict-lint warnings. Standalone strict lint
of `src/fb_linter_semantic.bi` has zero errors and 94 warnings, primarily
because the include is analyzed without its parent module's declarations; the
semantic-model validator also exceeds the routine length and branch limits.
The linter was built with `fbc64.exe` 1.20.4-1. No compiler source or binary
was changed. Installed hashes after the work are `fb_linter.exe`
`7E64295166A2D8F4E4C130A1B89739ECC29AFC97CA7004AE96CD89655DB53D40`,
`fbc.exe`
`4DF7593B64E6FDA79C916EF50C36C3692BB82DDD2E0BDF7A8315EE1B2CBA4CAB`, and
`fbc64.exe`
`9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.

## 2026-09-26: Tighten string and assertion diagnostics

The earlier compiler-family audit is reflected in the active implementation:
`FBL-COMP-001`, `002`, `005`, and `006` are absent; `FBL-COMP-003` requires an
exact top-level literal `#cmdline` request to disable warnings; and
`FBL-COMP-004` is based on the analyzed `.bas` file lacking `#lang` and the
bounded project scan finding no FreeBASIC build configuration. A shell string
or comment containing `fbc` does not establish any of the removed project
claims. The focused fixtures cover warning flags, ignored command strings,
undeclared dialect files, and arbitrary string variable names.

`FBL-STR-005` and `FBL-STR-007` remain inactive because source spelling cannot
establish misuse of `Len`, `Asc`, `Chr`, or `WChr`. `FBL-STR-008` is limited to
same-variable dynamic-String appends inside a loop and requires authoritative
compiler type facts. Its regression includes both `NameText` and `outputText`
as independent targets, plus mismatched names, fixed strings, and a quiet
compiler-less run.

The portable-profile legacy warnings `FBL501` and `FBL502` were also retired.
`FBL501` reported any `WString` token without evidence that its representation
crossed a target-dependent boundary. `FBL502` reported ordinary narrow and
wide `Asc`/`Chr` calls based on substring matches, without proving an encoding
contract or an incorrect conversion. The catalog no longer offers either
diagnostic. Regression coverage runs the Unicode-name fixture in portable
mode and requires neither finding. The narrower `FBL-STR-006` raw file/network
layout check remains active. This does not claim that all Unicode conversions
are safe; it leaves them unclassified until semantic and encoding evidence
support a precise rule.

`FBL-TEST-001` was also tightened during this pass. Its source index marks a
function as effectful only when one indexed definition writes routine-static
storage; a `ByRef` signature, local-only write, static read, or overloaded name
is not enough. The assertion check scans only the assertion argument, so a
following statement on the same line is not attributed to it. Exact fixture
expectations cover a persistent-state writer and the recognized `Rnd` mutator,
while pure functions, local-only writers, static readers, overloaded functions,
comments, and calls outside assertions stay quiet. This is source-indexed
evidence, not compiler-sidecar effect analysis. Clippy's
`debug_assert_with_mut_call` remains deferred because Fblint does not prove
ByRef argument mutation or the active assertion build mode.

The three previously unreviewed Rubberduck empty-branch inspections were
checked against their pinned implementations: [`EmptyIfBlock`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/EmptyIfBlockInspection.cs)
checks multiline `If` and `ElseIf` bodies plus a VBA-specific single-line
empty-THEN form; [`EmptyElseBlock`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/EmptyElseBlockInspection.cs)
checks `Else` bodies; and [`EmptyCaseBlock`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/EmptyCaseBlockInspection.cs)
checks each `Case` body. Fblint now reports these independent propositions
with `FBL-CF-008`, `FBL-CF-009`, and `FBL-CASE-010`. The compiler semantic
sidecar currently provides expression spans and symbol/type records, not
parent-child spans for compound `If`/`Select` blocks. These rules therefore
use a bounded source-structure stack, respect quoted colons and doubled quote
escapes, treat `Rem` lines as comments, ignore false preprocessor sections
and macro bodies, and fail quiet on continued or ambiguous inline headers.
The implementation intentionally does not suggest deleting an empty `Case`;
the finding only asks the maintainer to verify intent.

The unsafe fixture reports exactly four `FBL-CF-008`, one `FBL-CF-009`, and
two `FBL-CASE-010` findings at the marked branch headers. Populated and nested
safe branches, a colon-bearing string, a `Rem` comment containing the word
`Else`, and QB-dialect single-line `If` produce no selected findings. The
unsafe, safe, and QB fixtures compile with the existing `fbc64.exe`. Proposed,
recurring (84 exact findings), repair, and product CLI regression suites pass.
Strict self-lint of the changed sources has zero errors; standalone include
analysis still produces host-context and project-pattern advisories. The three
new rules self-lint with zero findings across the main module and comprehensive
include. FBC source and compiler binaries remain unchanged.

Verification: proposed-rule and product CLI regressions pass; recurring rules
pass with 84 exact findings and safe cases accepted; source-repair regressions
pass. The proposed-rule suite exercises the semantic compiler model and
confirms that the generic portable warnings are absent. Strict lint of the
edited main FreeBASIC module reports zero errors and 25 warnings; the existing
`FBL-IO-004` warning at the unrelated error-path close remains. The rebuilt
`fb_linter.exe` SHA-256 is
`7440E5A54452584531DF59037AEED683978C9278A42EE4AEF74FB9EC348EFCA8`.
The fbc checkout is clean, and the installed `fbc.exe` and `fbc64.exe` hashes
are unchanged.

The empty-branch rules are now installed in `C:\fblint\fb_linter.exe` under
ruleset `2026.09.26`, with SHA-256
`714662BB8839FEA07A8DCC297980A9DF8A6E05811EA5CD92BE01C0B531A181A6`.
The prior installed binary is preserved as
`fb_linter.exe.before-empty-branches-20260926.bak` with SHA-256
`90413DFDECE911BF08D7C3ABBDD615CCE1D6AC18872136B28B226479D94A6DB4`.
Installed compiler hashes remain `fbc.exe`
`4DF7593B64E6FDA79C916EF50C36C3692BB82DDD2E0BDF7A8315EE1B2CBA4CAB` and
`fbc64.exe` `9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.

## 2026-09-26: Empty-method inspections

Rubberduck's [`EmptyMethod`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/EmptyMethodInspection.cs)
flags procedure blocks with no executable statements, including comment-only
stubs. Fblint now has a partial analogue, `FBL-METH-001`. It requires a
successful compiler semantic model and a matching `P` procedure span, then
tracks source statements using the existing top-level colon scanner. It
reports only routines with no source statement at all. Comments, `Rem` lines,
and non-include preprocessor directives do not count; local declarations and
includes do count, so routines whose declarations might invoke constructors
are left alone. Compiler-generated and ambiguous procedures are not guessed
from source alone. The sidecar reader now keeps valid `P` spans for compiler
records with an empty display name, as happens for some constructors,
destructors, and operators. Name lookup remains ambiguous at those spans so
other type-aware checks do not mistake them for module-level code.

[`EmptyModule`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/EmptyModuleInspection.cs)
is not applicable as a file-local FreeBASIC rule. It evaluates VBA project
module and document components and recommends removing one. An empty
FreeBASIC translation unit or include can still be a deliberate project input
or interface placeholder; this linter cannot prove it is safe to remove.

[`EmptyStringLiteral`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/EmptyStringLiteralInspection.cs)
recommends `vbNullString`, whose VBA meaning is a null BSTR pointer. A FreeBASIC
empty `String` literal denotes a valid empty string value. Replacing it with
`NULL` would change type and pointer semantics, so this inspection is not
applicable.

The exact-location fixture covers empty Sub, Function, Constructor, Destructor,
Property, and Operator bodies, an inline empty Sub, and a body whose only
apparent statement is in `#if 0`. It keeps a declaration-only prototype,
declaration-bearing and executable methods, and a continued header quiet. The
same findings are absent in compiler-less mode. The semantic-model notes and
inventory record the check as partial and the two non-equivalent inspections
as not applicable.

The proposed-rule suite passes with the schema-12 semantic compiler, including
the previous compiler-family/string false-generality checks. Product CLI,
recurring (84 exact findings), and source-repair suites also pass. Strict
self-lint completed with zero errors; its warnings include the intentional
empty-function fixture and existing source-level advisories. The installed
`C:\fblint\fb_linter.exe` is ruleset `2026.09.27`, SHA-256
`37D0EAF9E4278C58174B9D4285CA22A8F13170AB16612A322F542792CFAF4CCE`. The
previous binary is preserved as
`fb_linter.exe.before-empty-method-20260926.bak`, SHA-256
`714662BB8839FEA07A8DCC297980A9DF8A6E05811EA5CD92BE01C0B531A181A6`. FBC
sources and compiler binaries were not changed; installed compiler hashes
remain `fbc.exe` `4DF7593B64E6FDA79C916EF50C36C3692BB82DDD2E0BDF7A8315EE1B2CBA4CAB`
and `fbc64.exe`
`9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.

## 2026-09-26: Unused private module constants

Rubberduck's [`ConstantNotUsed`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ConstantNotUsedInspection.cs)
uses declaration references to find constants that are never read, while
preserving public constants in exposed class modules. FreeBASIC has the same
useful dead-constant case, but source-name counting can confuse shadowed
identifiers and cannot see a reference in an included source file. Fblint now
uses FBC's schema-8/9/12 `B` binding IDs for `FBL-DATA-002` so a declaration
and every compiler-resolved reference are matched by symbol identity.

The initial rule is deliberately bounded to a physical, single-line,
module-scope `Private Const` declaration in the root `.bas` source. Its binding
index counts references from included source in that compiler invocation.
The rule does not infer safety for public or default-scope constants, constants
declared in `.bi` files or type bodies, continued or colon-separated
declarations, or use from a different translation unit. Local constants
remain covered by `FBL311`; the upstream mapping is recorded as partial until
the broader project/interface cases have reliable ownership evidence.

The regression fixture checks exact columns for three unused constants on two
lines; a routine reference, an include-file reference, public/default-scope
constants, and a disabled declaration stay quiet. The `--no-semantic` run is
also quiet. Proposed-rule, product CLI, and recurring-rule suites pass with
the candidate linter. The recurring suite uses the checkout-local
`bin\fbc.exe` 1.20.4-2 because the root-installed compiler resolves its linker
script outside its own `lib` directory. No FBC source or compiler binary was
changed.

## 2026-09-26: Compiler-resolved unused labels

Rubberduck's [`LineLabelNotUsed`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/LineLabelNotUsedInspection.cs)
has a FreeBASIC analogue in `FBL-CF-002`. The old implementation treated any
line ending in a colon whose text contained `UNUSED` as an unused label. It
could warn on a referenced label and missed every unreferenced label with an
ordinary name. The replacement asks FBC for binding declarations and references
and joins them by symbol ID and exact physical source span. A bounded source
scanner supplies only possible label declarations at statement boundaries;
compiler output confirms the label identity and whether a target exists.

Regression fixtures cover ordinary names, a name containing `unused` that is
actually targeted, labels with same-line bodies, QB numeric labels with and
without a colon, declarations followed by colons, quoted colons, block-comment
content, and compiler-less operation. Exact
locations are checked. `Rubberduck|LineLabelNotUsed` is recorded as partial:
the check is scoped to supported physical label forms in the root `.bas`
translation unit and does not infer project-external references. No FBC source
or binary was changed.

FBC 1.20.4's schema-12 sidecar was inspected directly: `B` records identify
label declarations and compiler-resolved references by symbol ID, including
numeric labels. Exact-span fixtures compile and run under `fbc64.exe -w all`.
The proposed-rule and CLI suites pass against the installed binary; recurring
rules pass with 84 exact findings and safe cases accepted; source-repair tests
pass. Strict Windows self-lint completed with zero errors and 71 warnings,
mostly existing implementation advisories plus the intentional Goto fixtures.
The installed linter is ruleset `2026.09.29`, SHA-256
`CBDF939DA34E69D65FFFE299D7A53C95010F50E3CCA9B007DFDA1B262FED5723`. The
previous executable remains recoverable as
`fb_linter.exe.before-unused-labels-20260926.bak`, SHA-256
`4F0C2FF9AF29B3792ACD4EC26B2B79AE9CFBC2CEC6F4AB4B0D7557AEDB926BBB`.

## 2026-09-26: Compiler-resolved unused private procedures

Rubberduck's [`ProcedureNotUsed`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ProcedureNotUsedInspection.cs)
was reviewed against its pinned implementation. It counts non-self references
and excludes event handlers, entry points, interface implementations, and
public members that may be invoked by a host. FBL-DATA-003 implements a smaller
FreeBASIC-specific subset: an opt-in check for explicit `Private` module-level
definitions in the root `.bas` file, using compiler binding IDs and procedure
spans rather than a name-text search. Self-recursion alone is not a use; direct
calls, procedure-address references, overloads, and included-source references
are distinguished by semantic identity.

The regression fixture covers an unreferenced procedure, self-recursion, a
direct call, a procedure address, an included-source reference, a `Declare`
plus definition pair, overloads, and a public procedure. The check requires a
complete semantic sidecar and remains quiet for public/member routines and
incomplete or compiler-less analysis. It cannot discover a host's string-based
callbacks, other translation units, or uses in inactive conditional builds,
so the inventory records this mapping as partial. Removing a reported routine
still requires checking project and callback conventions.

## 2026-09-26: ByVal parameter write and parameter-mode inspections

Rubberduck's `AssignedByValParameter` reports assignment to a ByVal formal;
its diagnostic treats this as a possible mismatch between local-copy mutation
and caller-visible mutation. FBL-DATA-004 is an opt-in FreeBASIC analogue that
reports direct assignments, compound assignments, and `For` control writes to
explicit `ByVal` parameters. The diagnostic states what the language does: the
callee changes its local parameter copy. It does not recommend changing the
parameter to `ByRef`, since that would change behavior. The parser does not
count writes through pointers, members, or indexed values, and does not infer
assignments hidden in macros or inline assembly. It skips source statements
inside conditional-compilation branches while continuing to check ordinary
statements outside them. Implicit type-dependent parameter modes are not
inferred.

Rubberduck's `ParameterCanBeByVal` remains deferred. Its implementation checks
assignment, arrays and UDTs, forwarding to ByRef parameters, and event/interface
contracts. FBLint does not have a complete binding from every actual argument
to the callee's formal parameter mode, so a suggestion could change aliasing
or copy behavior. `MisleadingByRefParameter` is not applicable because it
relies on VBA's special Property Let/Set value-parameter semantics; FreeBASIC
property parameters follow ordinary parameter-mode rules. `RedundantByRefModifier`
is also not applicable: FreeBASIC's omitted parameter mode depends on dialect,
`OPTION BYVAL`, and parameter type, so removing an explicit `ByRef` is not a
behavior-preserving spelling cleanup.

These four entries are recorded in the inventory as one partial mapping, one
deferred implementation, and two not-applicable language-specific checks. The
FBL-DATA-004 fixture includes direct and compound writes, a `For` counter,
read-only and ByRef parameters, a pointer-target write, and macro/conditional
writes followed by ordinary direct assignments. The installed linter is
ruleset `2026.09.31`, SHA-256
`616EE8D0B98E817806FEC6283CB3FF815ED0DF5E950A7440FA6B387086762E68`.
The proposed-rule, product CLI, recurring-rule, and source-repair regression
suites pass; strict lint reports zero errors. No FBC source was changed.

## 2026-09-26: Compiler-resolved discarded function results

Rubberduck's [`FunctionReturnValueAlwaysDiscarded`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/FunctionReturnValueAlwaysDiscardedInspection.cs)
was reviewed against its pinned implementation. `FBL-DATA-005` is an
opt-in subset for explicit `Private`, unqualified module-level `Function`
definitions in the root `.bas` file. The check uses FBC 1.20.4 schema-12
`CALL` nodes and their parent/edge relationships: a call is considered
discarded only when it is itself a procedure-body root, not when it is nested
under an assignment, condition, output, or another call. Compiler binding IDs
then tie those nodes to the exact overload declaration. Complete binding
reference and AST call counts must agree for each symbol, while included-source
or nonphysical references keep the declaration outside the report set.

The fixture includes two discarded calls on one line, assigned and nested
calls, a comparison, mixed consumed/discarded calls, and procedure-address
taking. Only the function whose every resolved root-source reference is a
bare call is reported. Calls from included source, nonphysical references,
other compiler versions, incomplete sidecars, compiler-less runs, public or
member functions, and inactive build configurations are left quiet. Dynamic
host callbacks and uses from another translation unit cannot be inferred, so
the inventory records the mapping as partial. The rule does not suggest
changing or deleting the function.

## 2026-09-26: Require direct dialect evidence

A follow-up review found that `FBL-COMP-004` treated any nearby build-file
mention of FBC, `FBFLAGS`, a `.bas` file, or a `.bi` file as evidence that the
project's dialect was declared. That repeated the original family-predicate
mistake: compiler use does not establish a language-mode setting. The rule now requires
either an active top-level source `#lang` directive or an explicit `-lang` or
`-forcelang` option in one of the bounded build files it scans. Comments do
not count, and an unreadable or over-limit build file leaves the result
unknown instead of supporting a missing-dialect finding. String literals and
comments containing `#lang` are not source declarations.

`FBL-COMP-001`, `002`, `005`, and `006`, plus `FBL-STR-005` and `007`, remain
retired because their former family/name-based evidence did not prove their
claims. `FBL-COMP-003` remains limited to a literal source `#cmdline` request
that ends with warnings disabled. `FBL-STR-008` uses the compiler's resolved
dynamic-String type and checks matching assignment targets, independent of
their spelling; its fixture covers both `NameText` and `outputText`, fixed
strings, mismatched names, and compiler-less analysis. Regression tests now
also distinguish an FBC mention from explicit dialect flags and ignore a
commented-out flag. The installed `fb_linter.exe` is ruleset `2026.09.32`,
SHA-256 `4C3853577D1AC673A1E83CBE733ED15DCC453A63C55ECAE8219B5FEFDF2F715F`;
the prior `2026.09.31` executable is preserved as
`fb_linter.exe.before_2026.09.32`. The proposed-rule, product CLI,
recurring-rule (84 exact findings), and source-repair suites pass. Strict lint
of six changed FreeBASIC files reports zero errors and 99 warnings. No FBC
source was changed.

The installed linter is now ruleset `2026.09.33`, SHA-256
`EAD8CA90EE52A9D97190DFC7CF561136F83475F4F0478D3F15828253D7F18CAA`. The
previous executable is preserved as `fb_linter.exe.before-data005-20260926`,
SHA-256 `4C3853577D1AC673A1E83CBE733ED15DCC453A63C55ECAE8219B5FEFDF2F715F`.
The proposed-rule, product CLI, source-repair, and recurring-rule suites pass;
the recurring suite has 84 exact findings and accepts its safe cases. Strict
self-lint of the three changed FreeBASIC implementation files reports zero
errors and 109 warnings with compiler-backed parsing disabled. The focused
semantic tests separately verify compiler-backed behavior and fail-closed
handling. The FBC checkout remains unchanged.

## 2026-09-26: Keep compiler and string diagnostics evidence-based

The current rule catalog does not contain `FBL-COMP-001`, `002`, `005`, or
`006`, and the generic `CompFamilyCompilerHit` predicate is absent. The
remaining `FBL-COMP-003` and `004` have independent source checks: the former
requires a top-level literal `#cmdline` request ending with warnings disabled;
the latter checks for an active source `#lang` or a direct `-lang` or
`-forcelang` option in the bounded build-file scan. Compiler mentions do not
establish any of those claims. The proposed-rule test checks the compiled rule
list so retired IDs cannot silently return.

`FBL-STR-005` and `007` also remain retired. Valid `Len`, `Asc`, `Chr`, and
`WChr` forms do not by themselves prove misuse, and the old `SizeText` and
`UnicodeText` name patterns do not exist in the active checks. `FBL-STR-008`
now requires FBC 1.20.4 schema-12 expression facts: a scoped compiler-resolved
dynamic `String` target, and exact source-range binding records that prove the
assignment target and right-hand leading variable resolve to that same symbol
ID. The complete right-hand expression must use a built-in `+` or `&` operation
with a String result. The operator-kind fact keeps an overloaded UDT `+`
outside the warning even when the source has the same simple shape. Fixed
strings, numeric self-addition, mismatched bindings, ambiguous scopes,
unsupported sidecars, and compiler-less runs remain quiet. Its fixtures cover
independently named variables, both string operators, and an overloaded
operator; no automatic fix is suggested.

## 2026-09-26: Consolidate missing-function-result diagnostics

Rubberduck's
[`NonReturningFunctionInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/NonReturningFunctionInspection.cs)
checks whether a function result is ever assigned, including assignments
through ByRef arguments and writes to UDT return members. FreeBASIC supports
both `Return expression` and assignment to `Function` or the function name, as
documented in the [FreeBASIC return-value manual](https://www.freebasic.net/wiki/ProPgReturnValue).
That behavior maps partially to `FBL-RET-001`, which recognizes direct result
assignments, explicit return expressions, and the documented inline-assembly
result slot. It skips `Naked` functions. It does not yet resolve indirect
ByRef result writes, UDT-member assignments, aliases, or all conditional exit
paths; `FBL-RET-002` separately reports a conditional-only result assignment.

The review also found three diagnostics for one missing result: `FBL303` and
`FBL315` duplicated `FBL-RET-001` using weaker parser/source heuristics. Their
duplicate checks and unused parser state were removed, and the legacy IDs are
no longer in the catalog. The regression test now requires exactly one
`FBL-RET-001` finding and confirms both old IDs are absent. The broader audit
remains open; this maps one of the Rubberduck inspections, not the remaining
unreviewed catalog entries.

The inventory now has 270 reviewed dispositions and 2,823 unreviewed entries.
The proposed-rule, product CLI, recurring-rule (84 exact findings), and source
repair suites pass. Strict no-semantic lint of the two changed implementation
files reports no errors and six existing warnings; candidate `FBL311` review
reports one unrelated existing unused local. The installed executable is
ruleset `2026.09.35`, SHA-256
`AE1BB2D79CA215C185F6BF3E273A25FEC3694EFE7AFF116C4289B05964D74FB7`. Its
previous version is preserved as
`fb_linter.exe.before-ruleset-2026.09.35`, SHA-256
`EAD8CA90EE52A9D97190DFC7CF561136F83475F4F0478D3F15828253D7F18CAA`. The FBC
checkout remains unchanged.

## 2026-09-26: Rubberduck object-assignment semantics

Rubberduck's
[`ObjectVariableNotSetInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ObjectVariableNotSetInspection.cs)
detects VBA assignments where omitting `Set` invokes Let-coercion through an
object's default member, potentially raising runtime error 91. This is not a
FreeBASIC object-pointer rule: FreeBASIC uses ordinary typed assignment, where
the right-hand value must be convertible to the left-hand type, and pointer
assignment stores an address. Its documented pointer and assignment semantics
are described in the [FreeBASIC pointer manual](https://www.freebasic.net/wiki/ProPgPointers)
and [assignment operator manual](https://www.freebasic.net/wiki/KeyPgOpAssignment).
The inspection is therefore recorded as `not applicable`; pointer
initialization and dereference safety remain separate FreeBASIC checks.

This review moves the inventory to 270 reviewed dispositions and 2,823
unreviewed entries. The FBL-COMP/FBL-STR fake-generality regression suite also
passes against the installed linter and FBC 1.20.4-2 semantic output: the
compiler-family and retired string IDs remain absent, while three arbitrary-
name built-in dynamic-String self-appends are found by `FBL-STR-008`.

## 2026-09-26: Match string append operands by compiler binding

The rule now compares the compiler's exact source-range binding IDs for the
assignment target and the leading right-hand variable. Matching spelling is
not enough: both ranges must resolve to the same scoped dynamic-String symbol,
and the enclosing expression must still be a built-in String `+` or `&` node.
This keeps arbitrary variable names supported while rejecting distinct
variables with identical types and avoiding the old `NameText` implementation
pattern. The index is collected only when binding-based checks need it; an
incomplete, ambiguous, unsupported, or compiler-less model produces no
`FBL-STR-008` finding.

The six compiler claims remain independent: `FBL-COMP-001`, `002`, `005`, and
`006` are retired, `FBL-COMP-003` only reports a literal top-level source
`#cmdline` request ending with warnings disabled, and `FBL-COMP-004` requires
direct dialect evidence. `FBL-STR-005` and `007` remain retired because token
names do not establish misuse. Proposed-rule, product CLI, recurring-rule
(84 exact findings), and source-repair suites pass. The proposed-rule suite and
recurring lint phase use FBC 1.20.4-2 semantic output. The recurring fixture-
link phase uses `fbc64.exe` 1.20.4-1 because the relocated root `fbc.exe`
resolves its linker script as `C:\FreeBASIC\..\lib\...` and cannot link.
Strict Windows self-lint reports zero errors and 96 warnings, all existing
findings outside the new binding-index logic. The installed executable is
ruleset `2026.09.36`,
SHA-256 `F2477BB18E428A7B47B9C09E55F178FB83BB45DC1C3A9D57357C6A6C7800D5F6`;
the prior executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.36`, SHA-256
`AE1BB2D79CA215C185F6BF3E273A25FEC3694EFE7AFF116C4289B05964D74FB7`.
The FBC source checkout was not changed.

## 2026-09-26: Map Rubberduck MultipleDeclarations conservatively

Rubberduck's [`MultipleDeclarationsInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/MultipleDeclarationsInspection.cs)
prefers one variable per declaration statement. FreeBASIC permits declaration
lists and gives each declarator its own type and initializer, so this is a
style preference rather than a compiler-safety warning. `FBL-DECL-016` remains
enabled only by the style profile or explicit rule selection.

The semantic check now accepts single-line `Dim`, `Static`, `Common`,
`Extern`, and `Const` statements, and requires two or more compiler-resolved
declaration bindings on that exact source line. It skips routine
prototypes, UDT bodies, colon-separated statements, and declarations continued
across physical lines. Array-bound and initializer commas do not create
findings. For initialized multi-symbol `Dim`, the established `FBL104` warning
owns the diagnostic while enabled; selecting only `FBL-DECL-016` enables that
style finding without also reporting `FBL104`. Mixed inferred/explicit `Dim`
remains owned by `FBL-DECL-001` when enabled.

The proposed-rule fixtures cover each accepted form and check exact finding
lines from `EXPECT` markers, plus arrays, string literals, colon-separated
declarations, and the `FBL104` overlap. A separate FBLite fixture verifies
that `FBL-DECL-001` owns mixed inferred/explicit declarations when enabled, but
explicit selection of `FBL-DECL-016` can report them independently. The
upstream inventory marks the inspection `partial`: continued declarations and
UDT fields remain outside this source-line binding index, and the current FBC
sidecar does not export `Var`/`AutoVarDecl` bindings, so those stay quiet.

Fblint was built with `C:\FreeBASIC\fbc64.exe`; semantic fixtures use
`C:\FreeBASIC\fbc.exe` 1.20.4-2. Proposed-rule, product CLI, recurring (84
exact findings), and source-repair suites pass. Strict Windows self-lint found
zero errors; the implementation sources have 93 existing warnings, and the
FBLite fixture has only its expected FBL104 and FBL-DECL-001 diagnostics. The
installed ruleset is `2026.09.37`, SHA-256
`D53893B3DEC509ED6C59A0AEA9162F3B7F0045267D25F4EEB4898C2A998E86D1`. The
prior executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.37`, SHA-256
`F2477BB18E428A7B47B9C09E55F178FB83BB45DC1C3A9D57357C6A6C7800D5F6`. The FBC
source checkout remains unchanged.

## 2026-09-26: Map Clang-Tidy misplaced pointer arithmetic in allocation

Clang-Tidy's [`bugprone-misplaced-pointer-arithmetic-in-alloc`](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/misplaced-pointer-arithmetic-in-alloc.html)
looks for an integer offset applied to an allocation function's return value
instead of included in the allocation size. FreeBASIC's [`Allocate`](https://www.freebasic.net/wiki/KeyPgAllocate)
returns the allocation start as `Any Ptr`, and its documented [pointer arithmetic](https://www.freebasic.net/wiki/ProPgPtrArithmetic)
also makes direct offsetting a valid way to select a byte within a buffer.
Therefore, FBL-PTR-025 is a review warning, not a claim that every match is a
bug, and it has no automatic fix.

FBL-PTR-025 requires complete schema-v12 semantic data from FBC 1.20.4 and a
compiler-confirmed built-in pointer addition or subtraction node. It then
recognizes only a same-line direct `Allocate`, `Callocate`, or `Reallocate`
operand, optionally wrapped in `CPtr` or `Cast`; addition may place that
operand on either side, while subtraction must have it on the left. Indirect allocator wrappers,
overloaded operations, multiline expressions, unsupported semantic versions,
and ambiguous source shapes stay quiet. The fixtures cover each accepted
allocator/cast form and distinguish pointer variables, allocation-size
expressions, custom wrappers, and ordinary integer addition.

The fixture produces exactly seven FBL-PTR-025 findings at its marked lines;
the `--no-semantic` run produces none. Proposed-rule, product CLI, recurring
(84 exact findings), and source-repair suites pass. Strict Windows linting of
the changed sources reported zero errors; focused FBL311/FBL514 checks found
no findings in the new helper code. Fblint was built with
`C:\FreeBASIC\fbc64.exe`, and semantic tests used `C:\FreeBASIC\fbc.exe`
1.20.4-2. The installed ruleset is `2026.09.38`, SHA-256
`A0C05B90162B9FA0A93667A583CF96311828234ADDDFE7171632E0A43AFBC0FA`; the
previous executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.38`, SHA-256
`D53893B3DEC509ED6C59A0AEA9162F3B7F0045267D25F4EEB4898C2A998E86D1`. No FBC
source changes were made.

## 2026-09-26: Map Clang-Tidy misplaced widening casts

Clang-Tidy's [bugprone-misplaced-widening-cast](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/misplaced-widening-cast.html)
warns when an explicit integer conversion is wider than a calculation it
wraps, since the operation has already produced its narrower result. FBL-NUM-030
implements the compiler-confirmed FreeBASIC subset as an opt-in review rule.
It requires complete schema-v12 expression spans from FBC 1.20.4, an explicit
integer C* or CAST conversion, an exact built-in integer binary-expression
argument, and a known result width smaller than the cast destination. It
covers arithmetic and bitwise/shift operators. Floating-point casts,
comparisons and short-circuit Boolean expressions, overloaded operators,
casts of variables or other non-operation expressions, unknown target widths,
continued or nonphysical spans, and compiler-less runs stay quiet. There is no
automatic rewrite because moving a cast can change behavior and may not match
the programmer's intent.

The fixture produces exactly five findings for addition, multiplication,
subtraction, integer division, and bitwise And. It confirms no warning for a
pre-widened operand, a same-width result, a floating-point cast, a direct
variable cast, or a user-defined overloaded operator. Default strict mode and
no-semantic produce no FBL-NUM-030 findings. The proposed-rule,
product-CLI, source-repair, and recurring-rule suites pass; recurring rules
match 84 expected findings. Strict Windows self-lint over six changed or
related .bas/.bi files reports zero errors and 96 warnings. The linter was
built with C:\FreeBASIC\fbc64.exe; semantic tests used FBC 1.20.4-2.
The installed ruleset is 2026.09.39, SHA-256
FBA476568593794387589DE9EB06F165031A8B2610A1D47512B771B476AE8AC3. The
previous executable is preserved as fb_linter.exe.before-ruleset-2026.09.39,
SHA-256 A0C05B90162B9FA0A93667A583CF96311828234ADDDFE7171632E0A43AFBC0FA.
The FBC source checkout remains clean.

## 2026-09-26: Review Clang-Tidy missing end comparison

Clang-Tidy's [bugprone-missing-end-comparison](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/missing-end-comparison.html)
targets results from C++ iterator and range algorithms used in a Boolean
context without comparison to their matching end iterator. FreeBASIC's
[InStr](https://www.freebasic.net/wiki/KeyPgInstr) returns an integer position
and zero when there is no match, so using it as a Boolean is valid. FreeBASIC
also supports user-defined For...Next iterators through
[iteration operators](https://www.freebasic.net/wiki/ProPgTypeIterators), but
their termination and search-result contracts are user-defined. There is no
standard algorithm-result/end-sentinel idiom to lint safely; a generic
diagnostic would misclassify valid code and unknown library APIs. The mapping
is therefore not applicable and has no FBLint rule.

## 2026-09-26: Review Clang-Tidy move on forwarding reference

Clang-Tidy's [bugprone-move-forwarding-reference](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/move-forwarding-reference.html)
warns when C++ `std::move` is applied to a forwarding reference, typically a
deduced function-template parameter of type `T&&`. An lvalue passed to that
template can then be moved from unexpectedly; the check recommends
`std::forward<T>` to preserve its value category. FreeBASIC procedure
parameters use `BYREF` and `BYVAL` passing modes, as described in the
[FreeBASIC BYREF reference](https://www.freebasic.net/wiki/KeyPgByRef), and do
not have C++ function-template deduction or reference collapsing. There is no
standard `std::move`/`std::forward` pair; a user procedure named `Move` has
ordinary, user-defined behavior. Token or name matching would therefore not
represent the C++ hazard, so the mapping is not applicable and has no FBLint
rule.

## 2026-09-26: Map implicit multi-level pointer conversions

Clang-Tidy's [bugprone-multi-level-implicit-pointer-conversion](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/multi-level-implicit-pointer-conversion.html)
warns when an implicit conversion changes pointer indirection, such as
passing an `int **` through `void *`. FreeBASIC's [`Any Ptr`](https://www.freebasic.net/wiki/KeyPgAny)
is its generic pointer form; the compiler checks pointer levels when converting
between it and typed pointers. Such conversions can intentionally erase or add
a level, so FBL-PTR-026 is an opt-in review warning rather than an automatic
rewrite.

FBL-PTR-026 requires authoritative schema-v12 facts from FBC 1.20.4, a
same-line assignment between two simple identifiers, unique compiler-resolved
symbols, and compiler-confirmed pointer types. It reports only differing
pointer depths when exactly one side has the `Any` base type. Same-depth
conversions, explicit `CPtr`/`Cast`, calls and parameters, fields, arrays,
declaration initializers, ambiguous or unsupported type facts, and
compiler-less analysis stay quiet. The eight-level fixture verifies the
compiler's full supported pointer-depth range.

While deriving pointer depth from FBC's private `FB_DATATYPE` layout, the
semantic reader's existing masks were found to be shifted: the old pointer
mask omitted level eight, and the reference/mangling masks did not match
`symb.bi`. The masks now match the 1.20.4 source layout; no FBC source was
changed. The fixture reports exactly six intended findings. Same-depth and
explicit-cast cases, the default run, and compiler-less mode report none for
FBL-PTR-026. Existing pointer-allocation and widening-cast fixtures retain
their expected seven and five findings respectively.
Strict Windows lint of the five changed FreeBASIC sources returned zero
errors and 74 warnings; none point into the new pointer-conversion helper.

## 2026-09-26: Map multi-statement macros in single-line If branches

Clang-Tidy's
[`bugprone-multiple-statement-macro`](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/multiple-statement-macro.html)
warns when a macro expands to multiple statements in a conditional context
that only controls one statement. FreeBASIC has a direct analogue: its parser's
single-line `If` path parses one branch statement, while a multi-line `#macro`
can expand into more than one. A compiled fixture confirmed that a later
expanded statement can execute when the condition is false, and also when an
unselected `Else` branch contains the macro.

`FBL-PP-003` maps this behavior partially. It reports only same-file macros
with at least two simple executable lines and a matched, correct-arity call
when the invocation is the first statement after `Then` or `Else` on that same
physical line. It skips macros
with control-flow bodies, continuations, conditional directives, colon forms,
block `If` invocations, and definitions or invocations whose context is not
available in the current source file. The semantic sidecar does not currently
export statement topology or macro-expansion provenance, so this check uses
the compiler-confirmed FreeBASIC grammar and deliberately narrow source
evidence rather than claiming a semantic AST match.

The regression fixture reports exactly two call sites and no findings for a
single-statement macro, a block `If`, comment text, or string text. It compiles
with `C:\FreeBASIC\fbc64.exe -w all` and prints `1, 2`, exposing the escaped
updates. The complete proposed-rule suite passes with semantic checks using
FBC 1.20.4-2, as does the product CLI regression suite. The new diagnostic is
partial, not a blanket warning for every multi-statement macro. The current
inventory has 3,093 entries: 277 reviewed and 2,816 unreviewed. No FBC sources
were changed.

## 2026-09-26: Use compiler lifetime facts for raw clearing

Clang-Tidy's
[`bugprone-raw-memory-call-on-non-trivial-type`](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/raw-memory-call-on-non-trivial-type.html)
checks C raw-memory and string APIs applied to non-trivial types. FreeBASIC's
[`Clear`](https://www.freebasic.net/wiki/KeyPgClear) directly writes a chosen
byte value into a variable's storage. Dynamic `String` values use runtime
descriptors, and a UDT can own dynamic string or array members and have
compiler-inserted lifetime operations ([UDT documentation](https://www.freebasic.net/wiki/KeyPgType),
[allocation requirements](https://www.freebasic.net/wiki/KeyPgAllocate)).
Clearing an initialized dynamic string or such a UDT can discard owned state
without running its normal assignment or destruction path.

`FBL-PTR-024` now consumes schema-12 `I` records from FBC 1.20.4 to identify
UDT type symbols for which the compiler emitted constructor or destructor
calls. It reports a direct `Clear` whose simple target has a compiler-resolved
dynamic `String` type or is an aggregate with one of those type IDs. It does
not infer non-triviality from variable spelling. The new fixture requires
three findings for a dynamic string, a UDT with a dynamic string field, and a
UDT with an explicit destructor. A trivial UDT deliberately named
`StringRecord`, a normal trivial UDT, and a fixed-length string remain quiet.
Compiler-less analysis also remains quiet.

This is a partial mapping. The current check does not diagnose `MemSet`,
`MemCopy`, `MemMove`, C runtime memory functions, pointer targets, indexed
elements, or member paths; those require reliable callee and target-type
evidence not currently used by this rule. The upstream inventory records that
scope. The compiler and FBC checkout were not changed.

The proposed-rule, product CLI, and recurring-rule regression suites pass;
the recurring suite retains all 84 exact findings and safe cases. The changed
FreeBASIC sources pass strict Windows self-lint without semantic analysis,
with zero errors and 75 warnings; the old installed build reported one
additional false positive on the trivial `StringRecord` fixture. The
inventory has 3,093 entries: 278 have a recorded disposition (including 31
deferred), and 2,815 remain unreviewed. Installed linter ruleset
`2026.09.43` has SHA-256
`9F24BAE93DBA3F010A4329334DDD6A3B1578E7C2F8A84BD9BCD03413DB5AA852`;
the previous executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.43`.

## 2026-09-26: Map suspicious memset arguments to Clear

Clang-Tidy's
[`bugprone-suspicious-memset-usage`](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/suspicious-memset-usage.html)
checks for a character `'0'` fill, a fill value truncated to an unsigned byte,
and a literal zero byte count. FreeBASIC's [`Clear`](https://freebasic.net/wiki/KeyPgClear)
uses the corresponding destination, fill-value, and byte-count argument order.
It writes each byte from the low byte of the fill value. FreeBASIC does not
have C-style character literals, so the `'0'` case does not transfer directly.

The mapping is split into two propositions. `FBL-PTR-027` reports only a
direct literal zero in the byte-count position, including when the optional
fill value is omitted. It supports the built-in statement and parenthesized
procedure-call syntax, but requires a single physical statement with exactly
three argument positions. Continued statements, colon-separated statements,
computed zeroes, named constants, and ambiguous syntax are skipped. This
literal-zero case is enabled in the strict profile because it often indicates
that the fill value and byte count were exchanged.

`FBL-PTR-028` reports a direct positive integer fill literal greater than 255,
which is narrowed to one byte. Such truncation can be intentional when building
a byte pattern, so this rule is opt-in. Negative fill values (commonly `-1`
for all-bits-set), named constants, and computed expressions are not reported.
Neither rule proposes an automatic fix. The focused fixture covers argument
ordering, omitted fill values, hexadecimal and decimal literals, the 255
boundary, safe `-1`, computed values, named constants, comments, and
colon-separated statements. The rules require no compiler semantic sidecar;
the tested source shapes are directly parsed against the documented built-in
`Clear` form.

The inventory now has 3,093 entries: 279 have a recorded disposition
(including 31 deferred), and 2,814 remain unreviewed. FBC sources remain
untouched.

The fixture compiles and runs with `C:\FreeBASIC\fbc64.exe` 1.20.4-1. GCC
also reports its `-Wmemset-transposed-args` warning for the literal-zero-count
case. The proposed-rule and product-CLI suites pass; the recurring suite passes
with 84 exact findings and its safe cases accepted. Strict Windows self-lint
of the four changed FreeBASIC files reports zero errors and 13 warnings; the
three findings on the fixture are the intended `FBL-PTR-027` examples, and no
new finding points into the implementation helper. The proposed-rule suite's
semantic tests use FBC 1.20.4-2.

Installed ruleset `2026.09.44` has SHA-256
`B83DA3D28C641E098E4AA2CC647D209FB0C0B07C9ED52C287439C1D571E20F83`. The
previous installed executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.44`, SHA-256
`9F24BAE93DBA3F010A4329334DDD6A3B1578E7C2F8A84BD9BCD03413DB5AA852`. The
validated candidate remains at
`C:\fblint\fb_linter.ruleset-2026.09.44-candidate.exe`.

## 2026-09-26: Map Clippy exit to FreeBASIC End

Clippy's [`exit` restriction lint](https://rust-lang.github.io/rust-clippy/stable/index.html#exit)
discourages process termination outside Rust's `main` function. The closest
FreeBASIC construct is its `End` statement: it terminates the program, and
local destructors are not called because FreeBASIC does not unwind the local
scope ([FreeBASIC `End` documentation](https://www.freebasic.net/wiki/KeyPgEnd)).
FreeBASIC's executable code runs at module scope, so a direct module-level
`End` remains allowed; the linter reports only a standalone `End` statement
inside a procedure.

`FBL-CF-005` already checked that procedure-scope boundary, but its diagnostic
incorrectly described the procedure as a "library routine". The message and
`--explain` summary now describe the process termination and skipped local
destructors. Regression checks require a finding inside a routine, reject one
at module scope, and verify both the diagnostic and explanation text. This is
a partial mapping: it does not resolve imported C `exit` calls or other
process-termination APIs, and it does not require a semantic sidecar because
the checked FreeBASIC statement has an unambiguous built-in meaning.

The upstream inventory contains 3,093 entries: 280 have a recorded disposition
(including 31 deferred), and 2,813 remain unreviewed. The `Clippy exit` entry
is marked partial and linked to `FBL-CF-005`. The FBC checkout remains
unchanged.

FBLint builds with `C:\FreeBASIC\fbc64.exe` 1.20.4-1. The proposed-rule,
product CLI, recurring-rule (84 exact findings), and repair regression suites
pass with semantic tests using `C:\FreeBASIC\fbc.exe` 1.20.4-2. Strict
Windows self-lint of the implementation and both boundary fixtures reports
zero errors and 11 warnings; the `FBL-CF-005` finding is the intended positive
fixture, and no finding points at the changed implementation lines.

Installed ruleset `2026.09.45` has SHA-256
`D8405A9141BDA3879BA75415B5F889F1B1B840317CA3A3BCFD3275146DB8BF3A`. The
previous executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.45`, SHA-256
`B83DA3D28C641E098E4AA2CC647D209FB0C0B07C9ED52C287439C1D571E20F83`. The
validated candidate remains at
`C:\fblint\fb_linter.ruleset-2026.09.45-candidate.exe`.

## 2026-09-26: Add compiler-confirmed erasing integer operations

Clippy's [erasing_op](https://rust-lang.github.io/rust-clippy/stable/index.html#erasing_op)
flags expressions such as a value multiplied or bitwise-ANDed with zero. The
FreeBASIC mapping is intentionally narrower. FBL-NUM-031 requires complete
FBC 1.20.4 semantic output, an exact built-in integer * or And AST node, a
direct zero integer literal, and a simple compiler-resolved integer variable
as the other operand. The compiler's operator-kind fact rejects overloaded
operators. Calls, member/index expressions, named or computed zero values,
floating-point operations, and incomplete or compiler-less models stay quiet.
FreeBASIC permits operator overloading, so spelling alone is insufficient
([multiply](https://freebasic.net/wiki/KeyPgOpMultiply),
[overloading](https://freebasic.net/wiki/ProPgOperatorOverloading)). The
integer-division form 0 \ value is excluded because FreeBASIC raises a
division-by-zero runtime error when the divisor is zero
([integer division](https://www.freebasic.net/wiki/KeyPgOpIntegerDivide)).

The rule is enabled by default and has no automatic fix. Its fixture requires
seven findings, including both operand orders, radix-prefixed zeros, and a
nested operation; it rejects computed/named zeros, effectful calls, overloaded
operators, floating point, and integer division. Compiler-backed runs report
exactly those seven, while --no-semantic reports none. The proposed-rule,
product CLI, recurring-rule (84 exact findings), and repair suites pass. Strict
Windows self-lint of the four changed FreeBASIC files reports zero errors and
83 warnings: the seven FBL-NUM-031 findings are deliberate positive fixture
cases, while the remaining diagnostics are existing findings or the fixture's
shared-state warning. Build/link uses C:\FreeBASIC\fbc64.exe 1.20.4-1 and
semantic tests use C:\FreeBASIC\fbc.exe 1.20.4-2. The FBC source checkout
remains unchanged.

The inventory still has 3,093 entries: 281 have a recorded disposition
(including 31 deferred), and 2,812 remain unreviewed. Clippy erasing_op is
marked partial and linked to FBL-NUM-031.

Installed ruleset 2026.09.46 has SHA-256
B3FE423F136152F9374B2900187AE49C88AE65855F85A91B9DE65E5871008426. The
previous executable is preserved as
fb_linter.exe.before-ruleset-2026.09.46, SHA-256
D8405A9141BDA3879BA75415B5F889F1B1B840317CA3A3BCFD3275146DB8BF3A. The
validated candidate remains at
C:\fblint\fb_linter.ruleset-2026.09.46-candidate.exe.

The same regression run rechecked the earlier compiler/string findings:
FBL-COMP-001, 002, 005, and 006 are absent, while FBL-COMP-003 and 004 retain
independent warning-option and dialect evidence checks. FBL-STR-005 and 007
remain retired; FBL-STR-008 reports the three compiler-bound dynamic-String
self-appends in its fixture, including both NameText and outputText, and stays
quiet without semantic data. The identifier output itself cannot be used for
that test because FBC reserves it as an rtlib command; the compiler rejects
its declaration.

## 2026-09-27: Add partial Clippy zero_divided_by_zero mapping

Clippy's `zero_divided_by_zero` rule flags `0.0 / 0.0` as less readable than
an explicit NaN constant. FreeBASIC supports floating division and intentional
NaN construction is useful, so the FreeBASIC mapping is deliberately opt-in
and has no automatic fix. The upstream rule is recorded as partial in
`UPSTREAM-RULE-INVENTORY.csv` and maps to `FBL-NUM-032`.

`FBL-NUM-032` requires complete FBC 1.20.4 schema-12 expression spans and
compiler-confirmed floating division. It reports only when both source
operands are direct numeric zero literals, including signed, suffixed, radix,
parenthesized, and compiler-folded forms. Named or computed zeros, variables,
calls, integer division, incomplete semantic models, and compiler-less runs
are excluded. The compiler-semantic model documentation describes this
boundary.

The focused fixture requires exactly seven findings. The default strict
profile and `--no-semantic --select FBL-NUM-032` remain quiet, avoiding a
surprise warning for intentionally constructed NaN values. The proposed-rule
suite, product CLI suite, recurring-rule suite (84 exact findings), and repair
suite pass. Strict Windows self-lint of the four changed FreeBASIC files
reports zero errors and 68 warnings; the dedicated new fixture has zero
errors and warnings under the installed prior ruleset. Build/link uses
`C:\FreeBASIC\fbc64.exe` 1.20.4-1, while semantic tests use
`C:\FreeBASIC\fbc.exe` 1.20.4-2. The FBC source checkout remains unchanged.

The inventory still has 3,093 entries: 282 have a recorded disposition,
including 31 deferred, and 2,811 remain unreviewed. Installed ruleset
2026.09.47 has SHA-256
16FDB65A196E2CB2D3CBDE0EE9375132444C9F6D49D59A765133A7A1ED7F9CCA. The
previous ruleset 2026.09.46 has SHA-256
B3FE423F136152F9374B2900187AE49C88AE65855F85A91B9DE65E5871008426 and is
preserved as `fb_linter.exe.before-ruleset-2026.09.47`.

## 2026-09-27: Add compiler-backed Mod checks

The audit of the remaining fake-generality helpers found that the old negative-
Mod warning treated operator-shaped text as enough evidence and did not
separate a correctness issue from cross-language portability. That helper is
removed. `FBL-NUM-033` replaces it with a default-on correctness warning for
compiler-confirmed built-in integer `Mod 1` and `Mod -1` with direct literal
divisors. The first is always zero; the second can overflow at the signed
minimum. It requires a complete schema-12 model and exact expression span.
Where FBC lowers `LongInt Mod` to a call on Win32, the rule accepts only a
compiler-resolved integer left operand and a direct integer literal divisor,
which cannot bind to the user-defined Mod overload tested by the fixture.
Unsupported or ambiguous forms stay quiet.

`FBL-NUM-015` is an independent opt-in portability warning for compiler-
confirmed built-in `Mod` operations. It is selected explicitly because
FreeBASIC's remainder behavior is defined and a portability concern is not a
default correctness error. Unlike the old heuristic, both checks require
semantic expression spans; the portability rule also fails closed when the
compiler lowers an operation without preserving built-in operator-kind
evidence.

The fixture covers signed and unsigned integer operands, direct and grouped
literals, a nested integer expression, comments inside an expression, a
function-call operand, overloaded Mod, floating-point operands, named or
computed divisors, comparison folding, and compiler-less mode. `FBL-NUM-033`
reports exactly eleven direct cases; selected `FBL-NUM-015` reports exactly
four supported built-in cases and is silent by default. The broader proposed-
rule suite also checks that Mod text in comments and strings, overloaded
operations, and unsupported semantic spans do not produce findings.

The compiler-backed review also confirms the prior retirement/narrowing work:
`FBL-COMP-001`, `002`, `005`, and `006` remain removed because an `fbc`
invocation cannot prove those independent build claims; `FBL-COMP-003` and
`004` use separate warning-option and dialect evidence. `FBL-STR-005` and
`007` remain retired because `Len`, `Asc`, and `Chr` spellings cannot establish
misuse. `FBL-STR-008` uses resolved symbol/type and built-in operation facts
instead of matching `NameText=NameText+`.

The upstream inventory has 3,093 entries: 284 now have a disposition
(including 31 deferred), and 2,809 remain unreviewed. Clippy's
`modulo_arithmetic` and `modulo_one` entries are partial mappings to
`FBL-NUM-015` and `FBL-NUM-033` respectively. The ruleset version is
`2026.09.48`. The proposed-rule, product CLI, recurring-rule (84 exact
findings), and repair regression suites pass. Strict Windows self-lint of the
three implementation files and the new fixture reports zero errors and 162
warnings; the eleven new `FBL-NUM-033` fixture findings are intentional, and
no new finding points to the changed implementation. Build/link uses
`C:\FreeBASIC\fbc64.exe` 1.20.4-1, and semantic tests use
`C:\FreeBASIC\fbc.exe` 1.20.4-2.

Installed `fb_linter.exe` ruleset `2026.09.48` has SHA-256
`FEAE05896C9C37ADC9167E9E28BB0712F6D66F3A44A3DE6D1571A7CDFB62B549`. The
previous executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.48`, SHA-256
`16FDB65A196E2CB2D3CBDE0EE9375132444C9F6D49D59A765133A7A1ED7F9CCA`. The
FBC source checkout remains unchanged (`master` matches `origin/master`).

## 2026-09-27: Keep the fake-generality fixes and add numeric self-assignment

The compiler-family and string checks were re-audited against the current
source. `FBL-COMP-001`, `002`, `005`, and `006` are absent; the remaining
`FBL-COMP-003` and `004` use separate literal `#cmdline` warning-option and
explicit dialect evidence. `FBL-STR-005` and `007` remain inactive because
`Len`, `Asc`, `Chr`, and `WChr` names do not prove misuse. `FBL-STR-008` checks
compiler-resolved variable types, exact binding ranges, and the built-in string
operation. With FBC 1.20.4-2, the fake-generality fixture reports exactly its
three marked dynamic-String self-appends and stays quiet without semantic data.

Added `FBL-ASSIGN-005` for a direct simple numeric self-assignment in a
procedure. It requires compiler-resolved numeric variable facts and complete
source-binding records that map the left and right identifiers to the same
symbol ID. Globals, aggregates, strings, member/index expressions, compound
assignments, inline conditionals, non-ASCII spans, and compiler-less runs stay
quiet. This is a partial mapping to [Clippy `self_assignment`](https://rust-lang.github.io/rust-clippy/stable/index.html#self_assignment),
[Pylint W0127](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/self-assigning-variable.html),
and [Ruff PLW0127](https://docs.astral.sh/ruff/rules/self-assigning-variable/);
the Clippy documentation explicitly cautions about possible side effects in
deref and indexed expressions, which this narrower implementation excludes.
The fixture verifies exact line and column reporting, colon-separated
statements, unrelated-symbol assignments, and compiler-less behavior.

The upstream inventory still contains 3,093 entries. It now has 287
dispositions (122 partial, 2 mapped, 132 not applicable, and 31 deferred),
with 2,806 entries unreviewed. The proposed-rule suite passes, including the
fake-generality and self-assignment cases. The recurring suite passes with 84
exact findings; source-repair and product CLI suites pass. The fixture also
compiles and runs with `fbc64.exe` 1.20.4-1. FBLint was built with
`fbc64.exe` 1.20.4-1, and semantic checks used the existing `fbc.exe`
1.20.4-2. Strict Windows self-lint of the three implementation files and new
fixture reports zero errors and 72 warnings; none points to the new helper or
fixture.

Installed `fb_linter.exe` ruleset `2026.09.49` has SHA-256
`16BD01AF6D3BE64BF42478CE61C4BCE3B93C53D748FADD9C70AE78096B2C6B45`. The
prior executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.49`, SHA-256
`FEAE05896C9C37ADC9167E9E28BB0712F6D66F3A44A3DE6D1571A7CDFB62B549`. The
FBC source checkout remains unchanged (`master` matches `origin/master`).

## 2026-09-27: Add semantic impossible-integer-range diagnostics

Added `FBL-BOOL-018` as a partial FreeBASIC mapping of Clippy's
[`impossible_comparisons`](https://rust-lang.github.io/rust-clippy/stable/index.html#impossible_comparisons).
The rule handles a single built-in `And` or `AndAlso` expression whose two
direct comparisons constrain the same compiler-bound local signed integer
against plain decimal bounds within signed `Long` range. Complete schema-12
expression spans identify the logical expression; source-binding records must
resolve both variable occurrences to the same symbol ID, and the compiler's
variable facts must identify a signed integer type. Strict inequalities are
converted to inclusive integer bounds, so adjacent integer values such as
`value > 4 AndAlso value < 5` are recognized as impossible.

This is not general path-sensitive analysis. Unsigned variables are excluded
because mixed signed/unsigned promotion can change the source-level order of
negative bounds. Globals, user-defined operator cases, calls, member/index
expressions, mixed variables, OR conditions, extra logical terms, comments,
continued or non-ASCII lines, incomplete models, and compiler-less runs remain
quiet. Ruff's `B015` is deliberately not treated as the same rule: that
diagnostic concerns a discarded comparison expression, not a contradictory
range.

The fixture reports exactly five findings: disjoint bounds, reversed operand
order, equal/not-equal conflict, an empty adjacent-integer interval, and a
negative-bound contradiction with reversed operands. Overlapping ranges, OR,
different symbols, floating and unsigned variables, calls, and compiler-less
analysis are quiet. The proposed-rule and product CLI suites pass. The
recurring suite passes with 84 exact findings, and source-repair tests pass.
The fixture compiles with `fbc64.exe` 1.20.4-1.
Strict Windows self-lint of the three implementation files and fixture reports
zero errors and 157 warnings; selecting only `FBL-BOOL-018` finds nothing in
the linter implementation itself and only the five intended fixture cases.

The upstream inventory remains at 3,093 entries. It now has 288 dispositions
(123 partial, 2 mapped, 132 not applicable, and 31 deferred), with 2,805
unreviewed. `Clippy impossible_comparisons` is recorded as a partial mapping
to `FBL-BOOL-018`; Ruff `B015` remains separate.

FBLint was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1, and semantic tests
used the existing `C:\FreeBASIC\fbc.exe` 1.20.4-2. Installed
`fb_linter.exe` ruleset `2026.09.50` has SHA-256
`22DB988AD0C3AE45B18DD4B65310D555E6A96F0075E44153216BD7B44E5AFCEE`. The
previous installed executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.50`, SHA-256
`16BD01AF6D3BE64BF42478CE61C4BCE3B93C53D748FADD9C70AE78096B2C6B45`. The
FBC source checkout remains unchanged (`master` matches `origin/master`).

## 2026-09-27: Add semantic redundant-integer-comparison diagnostics

Added `FBL-BOOL-019` as a partial mapping of Clippy's
[`redundant_comparisons`](https://rust-lang.github.io/rust-clippy/stable/index.html#redundant_comparisons),
which flags a comparison in a two-term logical expression when it has no
effect on the result. FBLint limits this to two direct decimal comparisons of
the same compiler-bound local signed integer joined by one built-in `And`,
`AndAlso`, `Or`, or `OrElse`. The semantic expression span and operator kind,
complete references to the same compiler symbol, and compiler-resolved
variable type are all required. Strict comparisons are converted to inclusive
integer intervals before one predicate is tested for implication by the
other. Forms whose bounds cannot be normalized safely are skipped.

The fixture covers all four logical operators, reversed operands, equality,
inequality, overlapping but nonredundant ranges, disjoint ranges, different
variables, floating-point and unsigned variables, calls, and compiler-less
analysis. It requires exactly seven findings. The checker deliberately does
not analyze multiple logical terms, globals, member/index access, macros,
comments, continued lines, non-ASCII expressions, or general control-flow
ranges.

The upstream inventory now has 289 dispositions (124 partial, 2 mapped, 132
not applicable, and 31 deferred), leaving 2,804 entries unreviewed.

The proposed-rule, recurring-rule, source-repair, and product CLI suites pass.
The recurring suite reports 84 exact findings; the new fixture compiles with
`fbc64.exe` 1.20.4-1. The built-in FBLint self-lint run over the three changed
FreeBASIC implementation files and the new fixture reports zero errors and
160 warnings. Selecting only `FBL-BOOL-019` produces exactly the seven
intended fixture findings and none in the implementation files. The installed
executable also reports seven findings on the fixture. `fbc64.exe` 1.20.4-1
built the linter; semantic checks used `fbc.exe` 1.20.4-2.

Installed `fb_linter.exe` ruleset `2026.09.51` has SHA-256
`C653C6E6E406339A71B5830525983D116EFCB05FE1B7795D4A91D21BDB871FCC`. The
previous executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.51`, SHA-256
`22DB988AD0C3AE45B18DD4B65310D555E6A96F0075E44153216BD7B44E5AFCEE`. The FBC
checkout was not modified; its existing workspace change to
`debian/freebasic-bindings.install` remains untouched.

## 2026-09-27: Audit compiler-family and string reflection remnants

The generic `CompFamilyCompilerHit` predicate is absent. Of FBL-COMP-001
through FBL-COMP-006, only FBL-COMP-003 remains compiled. It checks a literal,
top-level `#cmdline` request for `-w none`; the unrelated shell command
`Shell "fbc -w none"` in the fake-generality fixture must not trigger it.
FBL-COMP-001, 002, 004, 005, and 006 are not in the rule catalog. FBL-COMP-004
was retired because a nearby or ancestor build file does not prove which
options compiled the analyzed translation unit, and the current semantic
sidecar does not export that command-to-source association. A future dialect
check needs exact compilation-database or driver-argument evidence before it
can report a project-level claim.

FBL-STR-005 and FBL-STR-007 remain retired. The rule source has no `LEN(SIZETEXT)`,
`ASC(UNICODE...)`, or `CHR(UNICODE...)` spelling predicates. Valid calls using
`sizeText`, `unicodeText`, and `unicodeByte` remain quiet. FBL-STR-008 uses
FBC 1.20.4 schema-12 AST, type, and binding facts: the target and leading
right-hand variable must resolve to the same dynamic String symbol, and the
root operation must be a built-in string `+` or `&`. Its fixture covers both
`NameText` and `outputText` targets and keeps overloaded, fixed-string,
numeric, and non-self-appending operations as negative cases. FreeBASIC rejects
`output` itself as an identifier because it is an rtlib command, so
`outputText` is the closest compiler-valid form of the reported example.
Compiler-less runs remain quiet.

The proposed-rule suite verifies exactly three string-append findings in the
fixture. The compiled rule list contains only FBL-COMP-003 from that family,
and the fixture's plain `Shell "fbc -w none"` string does not trigger it.
Selecting the retired FBL-COMP-004 ID for the missing-dialect fixture emits no
finding. The semantic build uses `C:\FreeBASIC\fbc.exe` 1.20.4-2; the linter
build uses `C:\FreeBASIC\fbc64.exe` 1.20.4-1. Installed `fb_linter.exe`
ruleset `2026.09.52` has SHA-256
`2C133F2A0FB73465085715E69D4D385223C66665F993E48A07970321FAD73644`; the
previous executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.52`, SHA-256
`C653C6E6E406339A71B5830525983D116EFCB05FE1B7795D4A91D21BDB871FCC`. The
FBC checkout remains untouched apart from its pre-existing
`debian/freebasic-bindings.install` modification.

## 2026-09-27: Add compiler-confirmed redundant-Else check

Added opt-in `FBL-CF-010` as a partial mapping of clang-tidy's
[`llvm-else-after-return`](https://clang.llvm.org/extra/clang-tidy/checks/llvm/else-after-return.html)
and
[`readability-else-after-return`](https://clang.llvm.org/extra/clang-tidy/checks/readability/else-after-return.html),
Clippy's [`redundant_else`](https://rust-lang.github.io/rust-clippy/stable/index.html#redundant_else),
Pylint's [`R1705`](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/no-else-return.html),
and Ruff's [`RET505`](https://docs.astral.sh/ruff/rules/superfluous-else-return/).

The rule recognizes one deliberately narrow source form: a simple multiline
`If ... Then` line, one direct unconditional `Return`, `Exit Sub`,
`Exit Function`, `Exit For`, `Exit Do`, `Continue For`, or `Continue Do` on the
next physical line, and a standalone `Else` on the following line. FBC's
semantic sidecar must be authoritative and report the same positive procedure
symbol ID at the `If` and `Else` lines. `Return` is excluded when `Option
Gosub` is active because FreeBASIC then interprets it as a gosub return rather
than a procedure return. The rule is opt-in and has no automatic fix. It does
not parse a general `If`/`Else` AST and skips inline/continued headers,
compound or conditional terminators, and any intervening source lines.

The fixtures require exactly eight findings across routine returns and loop
exits/continues. The `Option Gosub` fixture reports an explicit `Exit Sub`,
keeps gosub `Return` quiet, then verifies procedure `Return` is recognized
again after `Option Nogosub`. Inline conditional returns, nested exits,
ordinary branches, `ElseIf`, blank-line separation, compiler-less analysis,
and the unselected default run remain quiet. The proposed-rule and product CLI
suites pass. The recurring-rule suite passes with 84 exact findings, and
source-repair tests pass. Strict Windows self-lint reports zero errors and 76
warnings, including the intentional option diagnostics in the transition
fixture.

The upstream inventory now has 294 dispositions (129 partial, 2 mapped, 132
not applicable, and 31 deferred), leaving 2,799 entries unreviewed.

FBLint was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1. Semantic tests used
`C:\FreeBASIC\fbc.exe` 1.20.4-2. Installed `fb_linter.exe` ruleset
`2026.09.54` has SHA-256
`A096B00D81C0D0DB5170B35926F8E9D7761EF40D99C2488B2539660A0CE0A532`. The
previous executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.54`, SHA-256
`A95E08398E5F45FB4C36C94376C806FC4DAD834CFBBAB26B6B63958F78E889E1`. A
zero-byte compiler-generated `.c` file that appeared beside an FBC test fixture
during testing was sent to the Recycle Bin. The pre-existing
`debian/freebasic-bindings.install` change remains untouched.

## 2026-09-27: Add compiler-confirmed terminal control-flow check

Added opt-in `FBL-CF-011` as a partial mapping of clang-tidy's
[`readability-redundant-control-flow`](https://clang.llvm.org/extra/clang-tidy/checks/readability/redundant-control-flow.html),
Clippy's [`needless_continue`](https://rust-lang.github.io/rust-clippy/stable/index.html#needless_continue)
and [`needless_return`](https://rust-lang.github.io/rust-clippy/stable/index.html#needless_return),
Pylint's [`R1711`](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/useless-return.html),
and Ruff's [`PLR1711`](https://docs.astral.sh/ruff/rules/useless-return/).

The rule reports only a direct `Exit Sub` or `Exit Function` immediately
before the matching procedure terminator, a valueless `Return` immediately
before `End Sub` while `Option Gosub` is inactive, or `Continue For` /
`Continue Do` immediately before `Next` / `Loop`. Both procedure lines must
have the same positive procedure symbol ID from an authoritative compiler
sidecar. The sidecar does not expose loop nesting, so loop cases rely on the
compiler-valid adjacent source form and remain deliberately opt-in. There is
no automatic fix. Value-returning functions and nonterminal statements are
not changed; FreeBASIC rejects a valueless `Return` in a Function, so no such
case is claimed or tested.

Also recorded existing partial coverage for Clippy's
[`needless_ifs`](https://rust-lang.github.io/rust-clippy/stable/index.html#needless_ifs)
under `FBL-CF-008`, Ruff's
[`RUF047`](https://docs.astral.sh/ruff/rules/needless-else/) under
`FBL-CF-010`, and Ruff's
[`SIM103`](https://docs.astral.sh/ruff/rules/needless-bool/) under
`FBL-BOOL-015`. clang-tidy's
[`bugprone-redundant-branch-condition`](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/redundant-branch-condition.html)
is deferred because the sidecar lacks branch-scoped reaching-definition and
alias facts needed to prove those conditions redundant.

The proposed-rule suite checks five terminal findings plus the separate
`Option Nogosub` case, rejects compiler-less/default runs, and checks the
`Option Gosub` negative case. It passes, as do the recurring-rule suite (84
exact findings), source-repair tests, and product CLI tests. Strict Windows
self-lint over the changed FreeBASIC source and fixtures reports zero errors
and 79 warnings. FBLint was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1;
semantic tests used `C:\FreeBASIC\fbc.exe` 1.20.4-2. Installed
`fb_linter.exe` ruleset `2026.09.55` has SHA-256
`D0DF8E79C7CFDE26A6EE7090E29B48BE6062FB0DF181A3C63CCDE87D41B0E39A`.
The previous executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.55`, SHA-256
`A096B00D81C0D0DB5170B35926F8E9D7761EF40D99C2488B2539660A0CE0A532`.
The inventory now has 303 dispositions (137 partial, 2 mapped, 132 not
applicable, and 32 deferred), leaving 2,790 entries unreviewed. The FBC
checkout remains untouched apart from its pre-existing
`debian/freebasic-bindings.install` modification.

## 2026-09-27: Replace the character-name heuristic with typed `Chr` evidence

The compiler-family review remains conservative: `FBL-COMP-001`, `002`,
`004`, `005`, and `006` are absent, and the generic compiler-family predicate
is not present. `FBL-COMP-003` checks only a literal top-level `#cmdline`
request that disables warnings. The semantic sidecar describes the parsed
translation unit; it does not identify project build commands, so it cannot
prove missing strict/debug flags, the effective build dialect, target
agreement, or warning-consumption policy. Those project claims remain retired
until FBLint accepts authoritative compilation-command data.

`FBL-STR-005` remains retired because `Len` can report string length, storage
size, or a user-defined operator result; a variable's identifier and type do
not prove which quantity the caller intends. `FBL-STR-007` now has a precise
replacement: it reports a direct nonnegative integer literal above 255 passed
to `Chr`. FBC 1.20.4 schema-12 expression facts must identify a resolved
built-in call, or the compiler-folded exact expression as `ZString`; variable
values and computed expressions are intentionally left unknown. The runtime
stores each `Chr` result as an unsigned byte, so these literals lose their
upper bits. `Asc(WString)`, `WChr`, values through 255, arbitrary names, and
compiler-less runs remain quiet. There is no automatic rewrite because intent
cannot be inferred for every out-of-range byte conversion.

The false-generality fixture verifies both a single literal and an out-of-range
value in a multi-character `Chr` call, plus the 255 boundary, computed and
variable arguments, valid `WChr`, and the retired `Len(sizeText)` case. Its
`FBL-STR-008` cases include `NameText`, `outputText`, and the plain
`accumulator` identifier, so the positive result no longer depends on the old
fixture-name pattern. The proposed-rule suite verifies exact finding lines and
compiler-less silence. Recurring tests pass with 84 exact findings;
source-repair and product CLI suites also pass. Strict self-lint reports zero
errors on the changed FreeBASIC sources and fixture; existing include-only
design and missing-context warnings remain expected.

The promoted executable reports ruleset `2026.09.56` and has SHA-256
`859AFD209A63A2AAD49362EF811D98178469B93BBC4729573367C5D452470CAD`. The
previous `fb_linter.exe` is preserved as
`fb_linter.exe.before-ruleset-2026.09.56`, SHA-256
`D0DF8E79C7CFDE26A6EE7090E29B48BE6062FB0DF181A3C63CCDE87D41B0E39A`.
Post-install proposed-rule and product CLI regression suites pass. A fresh
recurring-suite rerun reached its final fixture build but could not link: the
installed `C:\FreeBASIC\fbc.exe` points `ld.exe` at the absent
`C:\FreeBASIC\..\lib\freebasic\win64\fbextra.x`. Semantic-model generation
and the linter assertions before linking pass; this is a compiler package
layout issue, not a new lint diagnostic.

## 2026-09-27: Review Ruff built-in shadowing and Airflow rules

Reviewed Ruff `A001` through `A006` and all Airflow rules in this snapshot:
[`AIR001`](https://docs.astral.sh/ruff/rules/airflow-variable-name-task-id-mismatch/),
[`AIR002`](https://docs.astral.sh/ruff/rules/airflow-dag-no-schedule-argument/),
[`AIR003`](https://docs.astral.sh/ruff/rules/airflow-variable-get-outside-task/),
[`AIR004`](https://docs.astral.sh/ruff/rules/airflow-task-branch-as-short-circuit/),
[`AIR201`](https://docs.astral.sh/ruff/rules/airflow-xcom-pull-in-template-string/),
[`AIR202`](https://docs.astral.sh/ruff/rules/airflow-task-implicit-multiple-outputs/),
[`AIR301`](https://docs.astral.sh/ruff/rules/airflow3-removal/),
[`AIR302`](https://docs.astral.sh/ruff/rules/airflow3-moved-to-provider/),
[`AIR303`](https://docs.astral.sh/ruff/rules/airflow3-incompatible-function-signature/),
[`AIR304`](https://docs.astral.sh/ruff/rules/airflow3-dag-dynamic-value/),
[`AIR311`](https://docs.astral.sh/ruff/rules/airflow3-suggested-update/),
[`AIR312`](https://docs.astral.sh/ruff/rules/airflow3-suggested-to-move-to-provider/),
and [`AIR321`](https://docs.astral.sh/ruff/rules/airflow31-moved/).

The six built-in-shadow checks are not directly portable. Ruff checks Python
local/function assignments (`A001`), parameters (`A002`), class attributes
and methods (`A003`), imports (`A004`), source modules (`A005`), and lambda
parameters (`A006`) against Python's dynamically resolved builtin namespace.
FreeBASIC intrinsic commands use reserved quirk-keyword/rtlib spellings:
`src/compiler/symb-keyword.bas` assigns an illegal-redefinition diagnostic to
them, and `src/compiler/parser-decl-var.bas` applies that check to declarations.
Parser-only probes confirmed that local `Abs`, parameter `Len`, a method named
`Abs`, and a namespace procedure named `Abs` are rejected by FBC. Keyword
fields are restricted in method-bearing `TYPE`s. Namespaced ordinary user
procedures remain explicitly qualified and do not shadow these intrinsic
spellings. `A005` additionally assumes import-by-module-name resolution, which
FreeBASIC translation units do not have; `A006` assumes lambda syntax and a
lambda-local parameter scope, which FreeBASIC does not provide. These are
compiler/language boundaries, not a useful FBLint warning to duplicate.

The Airflow entries each require that framework's own runtime or API. `AIR001`
and `AIR002` connect Python variables and constructor arguments to task IDs and
DAG schedules. `AIR003` and `AIR004` reason about scheduler-time variable
lookups and branch-task execution. `AIR201` and `AIR202` depend on Jinja, XCom,
task-output objects, and Airflow's return-annotation inference. `AIR301` through
`AIR304` check Airflow 3.0 removals, provider moves, signature migrations, and
dynamic DAG values. `AIR311`, `AIR312`, and `AIR321` track APIs retained through
compatibility layers or moved in Airflow 3.0/3.1. Their individual rationales
are recorded in the inventory; none identifies FreeBASIC semantics or a
FreeBASIC runtime contract.

All 19 entries are recorded as `not applicable`; no FBLint rule or FBC change
was made. The inventory now has 322 dispositions (137 partial, 2 mapped, 151
not applicable, and 32 deferred), leaving 2,771 entries unreviewed.

## 2026-09-27: Clippy large_stack_arrays

Reviewed Clippy's [large_stack_arrays documentation](https://rust-lang.github.io/rust-clippy/stable/index.html#large_stack_arrays)
and [implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/large_stack_arrays.rs).
The upstream pedantic/allow lint checks compiler-resolved local arrays against
the configurable array-size threshold, whose default is 16,384 bytes.

FBL524 now implements a conservative subset. It requires the authoritative
FBC 1.20.4 schema-12 model, a physical local declaration binding that agrees
with the variable's procedure scope, compiler-reported element size, and one
direct Dim with explicit integer-literal bounds. It reports only when the
computed element storage is strictly greater than 16,384 bytes.

The rule skips module-level arrays, explicit Static declarations, Option
Dynamic arrays, include or conditional-compilation uncertainty, macros,
continued/compound declarations, implicit lower bounds, nonliteral bounds,
and unsupported or incomplete semantic output. Focused tests cover one local
oversize case, the exact threshold, large module-level and Static arrays,
Option Dynamic, and the compiler-less path. This remains partial because it
does not analyze every FreeBASIC declaration form or total stack-frame usage.
The inventory now records 323 reviewed entries: 138 partial, 2 mapped, 151
not applicable, and 32 deferred; 2,770 remain unreviewed.

The proposed-rule, product CLI, recurring-rule, and source-repair suites all
pass with the new implementation. The installed executable reports ruleset
2026.09.57 and has SHA-256
69D18B1D6E4AA442163081E882A8C32692256020C608D4796ED540762775BDC3. The prior
root executable, SHA-256
C492A50568DD0BE9CEDE59AB71B51BB56CE70B6041BE8CF3BEF6039512E063F6, is
preserved as fb_linter.exe.before-ruleset-2026.09.57. The FBC checkout was not
modified. Windows strict self-lint of the six changed FreeBASIC source and
fixture files returned zero errors and 85 warnings; two are the expected
FBL524 positive cases in the boundary fixture.

## 2026-09-27: Confirm compiler-family and string-rule boundaries

Rechecked the six compiler diagnostics as separate claims. Project/build claims
FBL-COMP-001, 002, 004, 005, and 006 remain retired: a compiler invocation or
source semantic sidecar cannot prove project flags, target agreement, or
warning-consumption policy. FBL-COMP-003 is limited to a literal top-level
source `#cmdline` requesting `-w none`; a shell string invoking `fbc` is not
evidence. The proposed-rule suite covers both cases.

FBL-STR-005 remains retired because `Len(sizeText)` is not inherently
incorrect. FBL-STR-007 uses compiler-resolved expression facts to distinguish
the built-in byte-oriented `Chr` from unrelated calls, while FBL-STR-008 uses
resolved variable bindings and built-in string-operation facts instead of
variable-name patterns. Added `test_user_chr_shadow_safe.bas` and a proposed-
rule assertion that compares qualified user-defined `Custom.Chr()` with the
unqualified built-in using the same out-of-range argument; only the built-in
is reported. Existing fake-generality cases also verify valid `Len`, `Asc`,
`Chr`, `WChr`, and arbitrary-name string appends.

The proposed-rule suite passes with FBC 1.20.4-2; strict self-lint of the new
fixture reports zero errors and only the expected built-in `Chr` warning. No
rule implementation or FBC source changed in this follow-up, so the installed
FBLint ruleset was not rebuilt.

## 2026-09-27: Review Rubberduck OptionBase and StopKeyword

Reviewed Rubberduck's
[`OptionBaseInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/OptionBaseInspection.cs)
and
[`StopKeywordInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/StopKeywordInspection.cs).
The Rubberduck option inspection flags only `Option Base 1`, because zero is
the default and per-array explicit bounds make the assumption visible. The
FreeBASIC manual likewise documents a default lower bound of zero, explicit
bounds, and `Option Base` as a compatibility-dialect feature; FreeBASIC also
allows nonzero literal bases beyond one. See the FreeBASIC [`Option
Base`](https://freebasic.net/wiki/KeyPgOptionbase) and
[`Dim`](https://freebasic.net/wiki/KeyPgDim) references.

Improved `FBL-OPT-004` to parse the base literal and report only nonzero values.
It accepts ordinary whitespace and numeric literals such as `5`, keeps
`Option Base 0` quiet, and recommends explicit bounds. This is a partial mapping:
it warns at the module directive without proving which arrays depend on that
default or whether the choice is intentional. The `OPT` family is now labeled
`compiler options`, which matches the existing rule set.

Rubberduck reports executable `Stop` syntax. FBL-CF-012 already maps this
behavior, but requires authoritative FBC 1.20.4 schema-12 output to identify the
built-in `Stop`; it skips compiler-less analysis and macro-expanded text.
Comment and string examples stay quiet. The warning remains advisory because a
debug stop may be intentional.

Added fblite tests for `Option Base 1`, a whitespace-varied `Option Base 5`,
and quiet `Option Base 0`, plus a semantic test for `Stop`. The proposed-rule,
product CLI, recurring-rule (84 exact findings), and source-repair suites pass.
Strict Windows lint of the four new/updated fixtures reports zero errors and
the three expected findings. The inventory now records 325 dispositions (140
partial, 2 mapped, 151 not applicable, and 32 deferred), leaving 2,768 entries
unreviewed. No FBC source was changed.

## 2026-09-27: Install and verify ruleset 2026.09.58

Installed the ruleset-2026.09.58 candidate as `fb_linter.exe`; preserved the
previous installed executable as `fb_linter.exe.before-ruleset-2026.09.58`.
The installed SHA-256 is
`682D1EECB6C7F0FA6CF6BF2EA908CACC50DBC15E7F77449B4AF10D9D408611A4`.

The proposed-rule, product CLI, recurring-rule (84 exact findings), and source
repair suites pass against the installed executable using FBC 1.20.4-2. The
compiler/string boundary fixtures produce only their eight expected findings:
three resolved built-in `Chr` byte-truncation cases, four compiler-confirmed
dynamic-String self-appends, and the explicit `#cmdline -w none` case. A shell
string that merely invokes `fbc -w none` is not reported. Strict Windows lint
of the affected linter source and fixtures completed with zero errors; its 104
warnings are existing advisory findings across that larger scan. The FBC
checkout remains unchanged by this work.

## 2026-09-27: Add a conservative AssignmentNotUsed mapping

Reviewed Rubberduck's
[`AssignmentNotUsedInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/AssignmentNotUsedInspection.cs).
Added opt-in `FBL-DATA-006` as a partial mapping: it reports an earlier
assignment to an explicitly declared scalar local when that value is replaced
before being read, and the local is read elsewhere in the same procedure.
Authoritative FBC schema-12 binding and type facts are required. Procedures
with branches, loops, jumps, conditional preprocessing, macro calls, inline
assembly, continued statements, or multiple statements on a line are skipped;
initialized, inferred, static, array, pointer, and aggregate locals are also
outside this rule's scope. Never-read locals remain the responsibility of
FBL311, avoiding a duplicate diagnostic. This intentionally does not claim
equivalence with Rubberduck's broader analysis.

Added `test_overwritten_assignments.bas` and proposed-rule coverage for two
reported overwrites, later reads, self-reads, ByRef calls, never-read locals,
initialized locals, and unsafe/control-flow exclusions. The rule is opt-in and
requires the compiler semantic sidecar. The proposed-rule, recurring-rule
(84 exact findings), product CLI, and source-repair suites all pass with FBC
1.20.4-2. Strict self-lint of the changed linter source and fixture reports
zero errors; its 76 warnings are existing advisory findings, including the
intentional FBL311 fixture case.

Built and installed ruleset 2026.09.59. The previous installed executable is
preserved as `fb_linter.exe.before-ruleset-2026.09.59`; the installed SHA-256
is `7EECCA8993914AF4CFB2828D0318F7FAAD37F5D4743818ED14B9432E1783AE7A`.
No FBC source was changed.

## 2026-09-27: Verify compiler and string-rule evidence boundaries

Rechecked the FBL-COMP and FBL-STR findings against their fixtures. The
generic compiler-family predicate is absent. Only `FBL-COMP-003` remains in
the compiled catalog; it parses a literal top-level source `#cmdline` request
whose effective warning level is `-w none`. It does not infer project flags
from a shell command, comment, or compiler mention. `FBL-COMP-001`, `002`,
`004`, `005`, and `006` remain retired because source facts do not establish
the separate build-configuration claims those rules made.

`FBL-STR-005` remains retired because the compiler cannot determine whether
`Len()` is intended to return string characters, storage bytes, or a
user-defined result. `FBL-STR-007` requires compiler resolution to the built-in
`Chr` and only flags direct integer literals above 255; identifier spelling,
`Asc`, `WChr`, variable values, and user-defined `Chr` calls are not evidence.
`FBL-STR-008` requires compiler type facts and exact matching binding IDs for
the dynamic String assignment target and right-hand leading operand, followed
by a built-in String operation. The fixture reports four differently named
self-appends while leaving numeric and fixed strings, unrelated variables,
overloaded operators, and compiler-less runs quiet.

Also added partial style mapping `FBL-LOOP-014` for Rubberduck's
`StepOneIsRedundant`: it checks only direct `Step 1` on a one-line loop whose
counter is compiler-confirmed numeric. The check is available in the style
profile or by explicit selection and excludes overloaded UDT iterators, where
explicit and implicit `For`/`Step` overloads may behave differently. Syntax
parsing and semantic validation are separate helpers so the checker stays
within the project's branch-complexity threshold. Its regression exercises
inline-typed and predeclared numeric counters as well as overloaded iterator,
negative-step, computed-step, parenthesized-step, omitted-step, and incomplete
semantic cases.

The candidate builds as ruleset `2026.09.60` and is now installed at
`fb_linter.exe`; the previous executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.60`. Proposed-rule, recurring-rule (84
exact findings), source-repair, and product-CLI suites pass. Strict Windows
self-lint of the affected source and fixtures reports zero errors; remaining
warnings are advisory findings elsewhere in the source and the intentional
positive fixture cases. The FBC checkout was not modified.

## 2026-09-27: Support the alternate explicit For-step convention

Reviewed Rubberduck's
[`StepIsNotSpecifiedInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/StepIsNotSpecifiedInspection.cs).
It describes explicit `Step` as a consistency preference and notes that the
opposite `Step 1` convention can also be considered redundant. FreeBASIC
defaults omitted numeric steps to one, but its
[`For...Next`](https://www.freebasic.net/wiki/KeyPgFornext) and
[`Operator Step`](https://www.freebasic.net/wiki/KeyPgOpStep) semantics make
explicit and implicit iterator operations distinct for overloaded UDTs.

Added partial mapping `FBL-LOOP-015` as the opt-in alternative to
`FBL-LOOP-014`. It reports an omitted `Step` only for compiler-confirmed
built-in numeric counters in a simple one-line header. The existing style
profile continues to prefer implicit default steps through `FBL-LOOP-014`;
`FBL-LOOP-015` is selected directly when a project prefers explicit steps.
When both IDs are selected, the explicit-step convention takes precedence so
the linter never issues contradictory advice for the same loop. Both rules
require authoritative FBC schema-12 binding/type facts and skip UDT iterators,
multiline or continued headers, compiler-less analysis, and unsupported sidecars.

Expanded the shared regression fixture with inline and predeclared numeric
counters that omit `Step`, plus omitted-step and explicit-step UDT iterators.
The proposed-rule suite verifies the style-profile default, direct selection
of either convention, precedence when both IDs are selected, exact finding
locations, rule explanation/listing, and compiler-less silence. The proposed,
recurring (84 exact findings), source-repair, and product-CLI suites pass.
Strict Windows self-lint of the changed FreeBASIC files reports zero errors
and 81 warnings; the new rule parser is below the routine-complexity limit.

Built and installed ruleset `2026.09.61`. The previous executable is preserved
as `fb_linter.exe.before-ruleset-2026.09.61`; the installed SHA-256 is
`D37CA28B53F21773954B9CE9A09BE604F868047F2D103D3FCD721EFE7FC5D4B2`.
The FBC checkout was not modified.

## 2026-09-27: Keep For-step source spans fail-closed

The shared `FBL-LOOP-014`/`015` header parser now rejects non-ASCII physical
lines before applying source-column bindings from the FBC semantic sidecar.
This matches the linter's other exact-source-range checks and avoids treating
byte offsets as character offsets. Added a non-ASCII-commented omitted-step
case to the numeric-loop fixture; it remains quiet while ordinary inline and
predeclared numeric counters still report at their expected lines. Overloaded
UDT counters also remain quiet.

Ruleset `2026.09.62` builds and is installed. The proposed-rule, recurring
(84 exact findings), source-repair, and product-CLI suites pass. Strict Windows
self-lint of the changed FreeBASIC sources and fixture reports zero errors and
82 warnings; the remaining design warning is in the separate semantic-model
validator, not the loop-step parser. The previous executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.62`; the installed SHA-256 is
`4FE1CF776E71A637FB0863162AB8311FD6F31FFFF5387459328F8DB48B2D5B34`.
The FBC checkout was not modified.

## 2026-09-27: Adapt suspicious assignment formatting to FreeBASIC

Reviewed Clippy's
[`suspicious_assignment_formatting`](https://rust-lang.github.io/rust-clippy/stable/index.html#suspicious_assignment_formatting).
Its `=-` and `=*` examples have a language-specific meaning in FreeBASIC:
assignment can be followed by unary negation or pointer dereference. The
upstream `=!` spelling has no corresponding FreeBASIC unary operator.

Added `FBL-ASSIGN-006` as an informational style-only mapping. It reports a
compact direct assignment to a bare identifier when the right side begins
immediately with `-` or `*`. The message explicitly notes that FreeBASIC
accepts the expression as written and recommends whitespace for readability;
it does not infer a typo, change the operation, or offer a fix. The check is
available in the style profile or by explicit selection and excludes
comparisons, declaration initializers, complex lvalues, continued and
non-ASCII lines, and `=!`.

The regression fixture covers both compact forms, colon-separated statements,
spaced equivalents, comparisons, declaration initializers, strings, and
compound assignments. Ruleset `2026.09.63` adds the rule to the catalog and
explanation output. FBC 1.20.4-2 compile-only validation accepted the fixture
and its semantic model resolved the compact minus forms as unary negation.
The proposed-rule, recurring (84 exact findings), source-repair, and product-
CLI suites pass. Strict Windows self-lint of the changed FreeBASIC sources
reports zero errors; remaining warnings are advisory findings elsewhere in
the scanned files. Installed ruleset `2026.09.63` at `fb_linter.exe`; the
previous executable is preserved as `fb_linter.exe.before-ruleset-2026.09.63`.
The installed SHA-256 is
`11B222C47EA55F464A88A744016C23BE430FB3F1473AECCB0E14BD2E0B0DC3FF`. The
FBC checkout remains untouched.

## 2026-09-27: Bound legacy `Option Explicit` guidance to source evidence

Reviewed Rubberduck's
[`OptionExplicitInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/OptionExplicitInspection.cs),
which recommends `Option Explicit` for modules that otherwise allow undeclared
names to become implicit variables. FreeBASIC modern `fb` mode already rejects
implicit declarations and does not accept this legacy option, so applying the
inspection to every `.bas` file would be incorrect.

FBL300 now requires the `qb-compat` profile and a nonempty `.bas` module whose
first effective dialect directive explicitly selects `deprecated`, `fblite`,
or `qb`. It recognizes a real `Option Explicit` statement rather than comment
or string text and honors selection and ignore filters. Unknown or
command-line-only dialects, later/duplicate/conditional dialect directives,
empty modules, included option state, and conditional `Option Explicit` are
left quiet. The include boundary is deliberately conservative because the
root source scan cannot prove what an included file contributes.

Regression cases cover all three legacy dialects, a comment-only mention,
modern `fb`, absent dialect evidence, an explicit option, an empty module,
conditional and included option state, rule selection/ignore behavior, and the
explanation text. The independently reviewed compiler and string rules remain
as previously recorded: FBL-COMP-001/002/004/005/006 and FBL-STR-005 are retired;
FBL-COMP-003, FBL-STR-007, and FBL-STR-008 use their own direct evidence.
No FBC files were changed.

## 2026-09-27: Review Rubberduck ObsoleteLetStatement

Reviewed Rubberduck's
[`ObsoleteLetStatementInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ObsoleteLetStatementInspection.cs),
which identifies the legacy `Let` keyword before an assignment as redundant.
FreeBASIC supports that statement form only in the `deprecated`, `fblite`,
and `qb` dialects; it is not valid in modern `fb`. The separate modern UDT
`Operator Let` syntax must not be confused with the legacy statement.

Added informational rule `FBL-COMP-007` for `.bas` files whose source itself
selects one of those legacy dialects. It recognizes `LET` only at a statement
boundary and only when the remainder contains a nonempty assignment target and
right-hand side. Supported boundaries include ordinary statements, colon
separators, inline `THEN`/`ELSE` branches, and numeric line labels. It ignores
comments, strings, identifier substrings, continued assignments, conditional
source, includes, modern `Operator Let`/`LET()` forms, and command-line-only
dialect selection. The rule is informational and deliberately has no fix.

Compiler-validated fixtures cover all three compatible dialects, inline and
colon-separated forms, numeric labels, continuation, comments and strings,
and the modern operator boundary. This diagnostic needs source syntax and
explicit dialect evidence, not compiler-resolved symbol/type data, so it does
not depend on the semantic sidecar. The linter still uses FBC to validate the
fixtures and its normal semantic test path.

## 2026-09-27: Review Rubberduck ObsoleteCallStatement

Reviewed Rubberduck's
[`ObsoleteCallStatementInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ObsoleteCallStatementInspection.cs),
which treats `Call` as a removable legacy prefix. FreeBASIC's
[`CALL` reference](https://freebasic.net/wiki/KeyPgCall) documents the form in
`deprecated`, `fblite`, and `qb` dialects, but also notes that QB `CALL` copies
arguments. Recommending the same edit for all three modes could therefore
change behavior.

Added informational rule `FBL-COMP-008` for root `.bas` files that explicitly
begin with `#lang "deprecated"` or `#lang "fblite"`. QB mode is excluded. The
scanner recognizes `CALL` at a supported statement boundary, then requires an
exact compiler-resolved binding reference for its target. It can report
multiple calls on one line, including inline `THEN`/`ELSE` and colon-separated
statements. It stays quiet for modern or command-line-only dialect selection,
conditional code, continued lines, includes, inline assembly, non-ASCII source,
unresolved targets, and runs without complete semantic binding data. The
informational finding has no automatic fix.

Compiler-checked regression cases cover `deprecated` and `fblite`, ordinary
calls, inline branches, same-line occurrences, the QB argument-copy boundary,
command-line-only dialect selection, comments and strings, rule selection and
suppression, and the no-semantic-data boundary. Ruleset `2026.09.66` adds the
rule to the generated catalog and rule index. The proposed-rule, source-repair,
product-CLI, and recurring-rule suites pass; recurring tests report 84 exact
findings. FBC 1.20.4-2 supplies semantic output and compiles the new fixtures.
Strict lint of the changed sources reports zero errors, and the new helper and
fixtures introduce no lint findings. Installed ruleset `2026.09.66` as
`fb_linter.exe`; the previous executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.66`. The installed SHA-256 is
`512D3D965484298AB0A18C4D03E94C60909AA9DB15123C94D5E01C507E59700D`.
Post-install semantic, no-semantic, QB exclusion, and explanation checks pass.
No FBC source was changed.

## 2026-09-27: Review Rubberduck ObsoleteWhileWendStatement

Reviewed Rubberduck's
[`ObsoleteWhileWendStatementInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ObsoleteWhileWendStatementInspection.cs).
Its stated reason is that VBA `While...Wend` cannot exit early without a
`GoTo`, whereas `Do...Loop` supports `Exit Do`. That premise does not hold for
FreeBASIC: the compiler supports `Exit While` and `Continue While` with either
`Wend` or `End While`, and the official
[`WHILE...WEND` reference](https://www.freebasic.net/wiki/KeyPgWhilewend)
documents both terminators. `End While` is an equivalent spelling added in
FBC 1.20.0, not a replacement needed for loop control. `Do While...Loop` adds
no corresponding safety benefit here, so a style-only recommendation would be
subjective and could change compatibility expectations. Marked this mapping
not applicable rather than porting VBA-specific advice. FBC source and tests
were inspected read-only; no compiler files were changed.

## 2026-09-27: Recheck compiler-family and string reflection rules

The command-family audit remains deliberately split: FBL-COMP-001, 002, 004,
005, and 006 are retired, while FBL-COMP-003 checks only a literal top-level
`#cmdline` request for `-w none`. A mention of `fbc` is not evidence for any
project build policy. The current source has no `CompFamilyCompilerHit`
predicate. The `Shell "fbc -w none"` counterexample stays quiet in the
`test_fake_generality.bas` fixture.

The string-rule boundaries are likewise direct. FBL-STR-005 is retired because
`Len(sizeText)` alone cannot reveal whether the caller intended data size or
string length. FBL-STR-007 uses compiler expression and symbol facts to require
the built-in `Chr` call and direct integer literals above 255; identifier
spellings such as `UnicodeText` and `UnicodeByte` do not participate. FBL-STR-008
requires exact binding identity for a dynamic String target and its right-hand
leading reference, plus a compiler-confirmed built-in String `+` or `&` root
operation inside a loop. Its fixture covers `NameText`, `outputText`, and
`accumulator`, along with overloaded, fixed-length, numeric, and non-self-
appending negative cases. FreeBASIC reserves `output`, so the fixture uses
legal ordinary identifiers instead of that literal spelling.

The proposed-rule suite now runs FBL-COMP-008's positive cases with semantic
analysis enabled, matching the rule's requirement for compiler-resolved target
bindings. The prior test invocation omitted the semantic compiler while still
expecting findings; it was corrected, and the separate `--no-semantic` test
continues to require no diagnostic. The full proposed-rule suite passes against
a fresh build of the current source. The partially implemented FBL-DECL-002
type-suffix check was also made operational by enabling declaration-binding
capture, adding exact-span positive and false-positive tests, and documenting
its limited DIM-only coverage. The FBC checkout was not changed.

Ruleset `2026.09.67` also renames the STR-007 and STR-008 helpers to state their
actual compiler-confirmed behavior, and renames an unrelated fixed-string
bound fragment so it cannot be mistaken for the retired `Len(sizeText)` rule
pattern. Built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1; semantic tests use
`C:\FreeBASIC\fbc.exe` 1.20.4-2. Proposed-rule, source-repair, product CLI,
and recurring-rule suites pass, with 84 exact recurring findings. Strict
Windows-target lint of the six changed FreeBASIC sources and fixture, with
semantic analysis disabled for this self-lint pass, reports zero errors and
83 warnings; no finding falls in the modified code regions. The compiler-backed
positive, false-positive, and no-semantic-data cases are covered by the
proposed-rule suite. Installed `C:\fblint\fb_linter.exe` has SHA-256
`C3441AB30ED81B449EBB7648B7EDE8F6F978A80B0D528F63CDF1C36B7449069A`; the
previous ruleset `.66` is preserved as
`fb_linter.exe.before-ruleset-2026.09.67` with SHA-256
`512D3D965484298AB0A18C4D03E94C60909AA9DB15123C94D5E01C507E59700D`. No FBC
files were edited; pre-existing changes in the FBC checkout remain untouched.

## 2026-09-27: Use the compiler's explicit-parameter-mode warning

Reviewed Rubberduck's [`ImplicitByRefModifierInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitByRefModifierInspection.cs).
Its VBA-specific premise does not transfer directly: FreeBASIC's `fb`
dialect has type-dependent defaults, while legacy dialects and `Option ByVal`
change the default. The compiler manual documents those differences and its
`-w param` warning for parameters without an explicit mode
([warning option](https://www.freebasic.net/wiki/CompilerOptw),
[`BYREF`](https://www.freebasic.net/wiki/KeyPgByRef)).

Added `FBL-API-002` as an opt-in rule. When explicitly selected (or selected
through the `api` category), the semantic launcher requests only `-w param`
and indexes compiler warning 15's exact source line, gated to the validated
FBC 1.20.4 semantic model. It does not infer parameter modes from source text,
does not report without a valid semantic model, and does not run by default.
The finding recommends spelling the mode where the type permits it; it offers
no automatic rewrite. Tests cover omitted scalar, String, and UDT modes,
explicit `BYVAL`/`BYREF`, descriptor arrays, default selection, and
compilerless operation. This is a partial mapping, not a literal port of
Rubberduck's ByRef-only/VBA exception logic.

Ruleset `2026.09.68` was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1 and
tested with `C:\FreeBASIC\fbc.exe` 1.20.4-2. The proposed-rule, recurring
(84 exact findings), repair, and product-CLI suites pass. Strict Windows-target
self-lint of the five changed FreeBASIC files reports zero errors and 81
warnings; none is on the new rule implementation or its fixtures. The
installed executable SHA-256 is
`2E2976F614D0164FE72F398E06B3AA7ECA80C28701B067BFFEBD9B1A333E0837`; the
previous `.67` executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.68` with SHA-256
`C3441AB30ED81B449EBB7648B7EDE8F6F978A80B0D528F63CDF1C36B7449069A`. The
3,093-entry inventory now has 335 dispositions and 2,758 unreviewed entries:
485 clang-tidy, 698 Clippy, 560 Pylint, 80 Rubberduck, and 935 Ruff. No FBC
sources were edited.

## 2026-09-27: Add a compiler-confirmed legacy default-type check

Reviewed Rubberduck's pinned
[`DefTypeStatementInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/DefTypeStatementInspection.cs),
which warns that `DEF` type statements make an identifier's initial letter
control its implicit type. FreeBASIC has a related feature in compatibility
dialects; its [dialect reference](https://www.freebasic.net/wiki/CompilerDialects)
and [`DEFINT` reference](https://www.freebasic.net/wiki/KeyPgDefint) document
the dialect-dependent syntax. This is not a literal VBA port: FBC supports a
different set of `DEFxxx` statements by dialect, and the semantic sidecar does
not expose which declarations inherit the default-type table.

Added opt-in `FBL-DECL-017`. It recognizes an exact `DEFxxx` token only on a
standalone physical source line, and reports only when successful authoritative
compiler output confirms the same root source file and active dialect. Inactive
preprocessor branches, macro bodies, colon-separated statements,
compiler-less runs, and non-root includes stay quiet. The suggestion is to use
explicit `AS` declarations where compatibility permits; there is no automatic
rewrite and no default-profile warning.

Regression fixtures cover all 13 compiler-supported `DEFxxx` keywords in
`fblite`, valid `DEFINT`/`DEFSTR` in `qb`, and traditional numeric/String
defaults in `deprecated`. Comment and string lookalikes, inactive conditional
code, modern-`fb` identifier fragments, default rule selection, and the
no-semantic path remain quiet. The inventory marks the Rubberduck mapping
partial, bringing it to 336 dispositions and 2,757 unreviewed rows, including
79 unreviewed Rubberduck entries.

Ruleset `2026.09.69` builds with `fbc64.exe` 1.20.4-1. The proposed-rule,
product CLI, recurring-rule (84 exact findings), and source-repair suites pass.
Strict Windows-target self-lint of the seven changed FreeBASIC sources and
fixtures reports zero errors and 72 warnings; none is on the new
implementation. The installed `fb_linter.exe` has SHA-256
`3E3CC0B052AD8311B1A6AB84366F0A1DF3F39B63D62F6076B646C47694EA8B85`.
Ruleset `.68` is preserved as `fb_linter.exe.before-ruleset-2026.09.69` with
SHA-256 `2E2976F614D0164FE72F398E06B3AA7ECA80C28701B067BFFEBD9B1A333E0837`.
The installed semantic smoke test reports all 13 `fblite` directives and
remains quiet with semantic analysis disabled. No FBC source files were
changed.

## 2026-09-27: Add an opt-in inferred-Const-type inspection

Reviewed Rubberduck's pinned
[`ImplicitlyTypedConstInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitlyTypedConstInspection.cs).
Its VBA inspection warns when a constant declaration omits its type. FreeBASIC
also permits inference from the initializer, but this is a common and valid
idiom, so a direct default-profile port would be too noisy. The
[FreeBASIC `Const` reference](https://www.freebasic.net/wiki/KeyPgConst) and
[dialect reference](https://www.freebasic.net/wiki/CompilerDialects) also
document the dialect-dependent type-suffix behavior.

Added opt-in `FBL-DECL-018`. It requires successful authoritative compiler
output for the same root source and exactly one declaration binding on the
physical line. It then checks only the declaration text before the initializer
for an `AS` clause or an active type suffix. It skips multi-symbol,
continued, colon-separated, nested-type, and incomplete-binding cases. QB is
excluded because explicit `AS` types are not available there. Suffixes count
as explicit only in `fblite` and `deprecated`; in modern `fb`, FBC ignores
them, so those declarations remain eligible for the opt-in warning. Both
`#lang` and parsed `#cmdline -lang` directives are covered. There is no
automatic fix and no default-profile warning.

Regression fixtures cover inferred numeric and String constants, an
initializer containing an `AS` lookalike, explicit `AS` syntax in both
positions, every legacy suffix in modern `fb`, suffix-typed constants in
`fblite` selected by both `#lang` and whitespace-varied `#cmdline`, `deprecated`
mode, QB mode, multi-symbol/colon-separated/continued declarations,
no-semantic operation, and default selection. All five dialect fixtures
compile with FBC 1.20.4-2.
The proposed-rule, product CLI, and repair suites pass. Strict Windows-target
self-lint of all 16 linter source and fixture files reports zero errors, 197
warnings, and no `FBL-DECL-018` findings in the linter source or fixtures. The
recurring suite's lint assertions completed without mismatches,
but its later executable-link stage could not open the installation's
`C:\FreeBASIC\..\lib\freebasic\win64\fbextra.x`; no FBC source or toolchain
files were changed.

Ruleset `2026.09.70` was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1 and
tested semantically with `C:\FreeBASIC\fbc.exe` 1.20.4-2. The installed
`fb_linter.exe` SHA-256 is
`1B7DC1039623906FD8E0A609293ABFFD91C32D5E4B24D808FAAD97FCF20689F6`.
Ruleset `.69` is preserved as
`fb_linter.exe.before-ruleset-2026.09.70` with SHA-256
`3E3CC0B052AD8311B1A6AB84366F0A1DF3F39B63D62F6076B646C47694EA8B85`.
The upstream inventory now has 337 dispositions and 2,756 unreviewed entries,
including 78 unreviewed Rubberduck inspections. No FBC source files were
changed.

## 2026-09-27: Add an opt-in explicit-procedure-visibility inspection

Reviewed Rubberduck's pinned
[`ImplicitPublicMemberInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitPublicMemberInspection.cs),
which reports members whose accessibility is implicit. FreeBASIC procedures
are public by default, but `Option Private` and `#pragma private` can change
that default. The corresponding linter diagnostic therefore recommends
stating the intended scope rather than claiming every unqualified procedure is
public. The official [procedure-scope reference](https://freebasic.net/wiki/ProPgProcedureScopes)
documents those defaults and the distinct `Public`, `Private`, and `Export`
forms.

Added opt-in `FBL-DECL-019` for simple module- and namespace-level `Sub` and
`Function` definitions. It requires an authoritative same-root FBC procedure
span, then checks the physical header for an explicit `Public`, `Private`, or
`Export` modifier. It excludes QB mode, type members, qualified out-of-type
method definitions, declarations without bodies, continued or colon-separated
headers, conditional-preprocessor branches, macro bodies, and incomplete or
compiler-less analysis. `Option Private` and `#pragma private` do not suppress
the advice because the diagnostic asks for the intended visibility, not a
specific one. The function-return assignment form `Function = value` is
explicitly excluded from header recognition. Properties, operators,
constructors, destructors, enums, and UDT declarations remain outside this
partial mapping. There is no automatic fix and no default-profile warning.

Regression tests cover ordinary and namespace-level implicit procedures,
explicit public/private declarations, `Export`, type methods, a `Function =`
return assignment, inline and disabled declarations, `Option Private` in
`fblite`, QB compatibility, compiler-less operation, and default rule
selection. The proposed-rule, product CLI, recurring-rule (84 exact findings),
and source-repair suites pass. Strict Windows-target semantic self-lint of the
two changed implementation files and three fixtures reports zero errors and
13 warnings, all on existing linter-source lines; the new fixtures are quiet
after narrow suppressions for deliberately empty test procedures. A final
macro-boundary review also added an explicit multiline-macro guard and fixture.

Ruleset `2026.09.72` was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1 and
tested semantically with `C:\FreeBASIC\fbc.exe` 1.20.4-2. The installed
`C:\fblint\fb_linter.exe` SHA-256 is
`79A02EA2CA74554185FB5C44F5535CCEB79C3130369D8E9F5D3D495ED74BD3A3`.
Ruleset `.71` remains available as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.72`, SHA-256
`817D3FF0F1EF58A64426B76D2D74D97073E620EEA84461C6B6E3D4CB46D8205F`.
The upstream inventory now has 338 dispositions and 2,755 unreviewed entries,
including 77 unreviewed Rubberduck inspections. No FBC source files or
compiler binaries were changed.

## 2026-09-27: Add a partial implicit function-result type inspection

Reviewed Rubberduck's pinned
[`ImplicitVariantReturnTypeInspection`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitVariantReturnTypeInspection.cs)
and its [`ImplicitTypeInspectionBase`](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Abstract/ImplicitTypeInspectionBase.cs).
The VBA inspection flags functions and Property Get members without a type,
which return Variant by default. FreeBASIC is different: legacy procedure
results use the dialect's default type rules, normally Integer unless a
`DEFxxx` directive changes them. QB syntax does not support an `AS` result
clause, so a direct port with the same recommendation would be wrong. See the
[FreeBASIC function reference](https://www.freebasic.net/wiki/KeyPgFunction)
and [dialect reference](https://www.freebasic.net/wiki/CompilerDialects).

Added opt-in `FBL-DECL-020` as a partial analogue, not a Variant-return
diagnostic. FBC must successfully compile the root `.bas` module and provide a
procedure span for the same physical line. The source check then handles a
simple `Function`, `Public Function`, or `Private Function` signature in a
dialect where legacy suffixes are enabled. A function-name type suffix or an
`AS` clause after the complete parameter list makes the result explicit;
`AS` clauses on parameters do not. In `fblite` and `deprecated`, the advice is
to use `AS` or a supported name suffix. In QB mode, it recommends a suffix
only. Modern `fb`, `Sub`s, type methods, qualified names, declarations without
bodies, continued or colon-separated lines, macro and inactive conditional
text, compiler-less operation, and incomplete semantic output remain quiet.
There is no automatic fix and no default-profile warning.

Regression fixtures cover `fblite` selected through whitespace-varied
`#cmdline`, typed parameters with an omitted function result, explicit `AS`
results, explicit suffix results, `deprecated`, QB suffix-only guidance, and
modern `fb`. The selected rule is also checked for default-profile silence and
compiler-less silence. The proposed-rule, product CLI, recurring-rule (84
exact findings), and source-repair suites pass. The recurring suite used
`C:\FreeBASIC\fbc.exe` for semantic probes and `C:\FreeBASIC\fbc64.exe` for
its link stage; using the former for both stages encounters the installation's
existing invalid `fbextra.x` linker-script path. Strict Windows-target
semantic self-lint of the two changed FreeBASIC implementation files and four
fixtures reports zero errors and 13 warnings, all on existing linter source
lines; all four fixtures are warning-free with narrow suppressions.

Ruleset `2026.09.73` was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1 and
tested semantically with `C:\FreeBASIC\fbc.exe` 1.20.4-2. The installed
`C:\fblint\fb_linter.exe` SHA-256 is
`495E09D36230240BB6380121C4CCED427517F8191E2E9FAE50CF19C5D0DD3E6C`.
Ruleset `.72` is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.73`, SHA-256
`79A02EA2CA74554185FB5C44F5535CCEB79C3130369D8E9F5D3D495ED74BD3A3`.
The upstream inventory now has 339 dispositions and 2,754 unreviewed entries,
including 76 unreviewed Rubberduck inspections. No FBC source files or
compiler binaries were changed.

## 2026-09-27: Dispose of VBA host, default-member, and array-base rules

Reviewed Rubberduck's pinned [implicit ActiveSheet](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitActiveSheetReferenceInspection.cs),
[ActiveWorkbook](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitActiveWorkbookReferenceInspection.cs),
[containing-workbook](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitContainingWorkbookReferenceInspection.cs),
and [containing-worksheet](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitContainingWorksheetReferenceInspection.cs)
checks; its [implicit](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitDefaultMemberAccessInspection.cs),
[recursive](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitRecursiveDefaultMemberAccessInspection.cs),
[unbound](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitUnboundDefaultMemberAccessInspection.cs),
[indexed](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/IndexedDefaultMemberAccessInspection.cs),
[recursive indexed](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/IndexedRecursiveDefaultMemberAccessInspection.cs),
and [unbound indexed](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/IndexedUnboundDefaultMemberAccessInspection.cs)
checks; and [inconsistent array](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/InconsistentArrayBaseInspection.cs)
and [ParamArray bases](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/InconsistentParamArrayBaseInspection.cs).
Their findings depend on Excel document modules and ActiveSheet/ActiveWorkbook
globals, VBA's hidden COM default-property binding, or `VBA.Array` and
`ParamArray` SAFEARRAY rules. They do not establish general FreeBASIC defects.

Marked 12 inspections not applicable: the four Excel host-reference checks
(`ImplicitActiveSheetReference`, `ImplicitActiveWorkbookReference`,
`ImplicitContainingWorkbookReference`, and
`ImplicitContainingWorksheetReference`); the six implicit/indexed,
recursive/unbound default-member checks; and `InconsistentArrayBase` plus
`InconsistentParamArrayBase`. FreeBASIC has no Excel document-module context
or VBA `VB_UserMemId=0` default-member semantics. Its `Operator()` is an
explicitly declared overload, not a hidden COM property access. Its
[`Option Base` directive](https://www.freebasic.net/wiki/KeyPgoptionbase)
sets the lower bound for subsequent array declarations only in `fblite` and
`qb`; the [array documentation](https://www.freebasic.net/wiki/KeyPgDim)
describes explicit typed arrays, and the compiler has no corresponding
`ParamArray` declaration form. There is no safe source-name heuristic for a
user-defined or imported routine named `Array`.

No diagnostic or executable was added for this group. The upstream inventory
now has 351 dispositions and 2,742 unreviewed entries, including 64
unreviewed Rubberduck inspections. The installed FBLint remains ruleset
`2026.09.73`; the FBC checkout was read only.

## 2026-09-27: Add a compiler-backed ByRef parameter lifetime check

Reviewed clang-tidy's [return-const-ref-from-parameter](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/return-const-ref-from-parameter.html)
check against FreeBASIC's [`ByRef` function results](https://www.freebasic.net/wiki/KeyPgByrefFunction)
and [`ByRef` parameters](https://www.freebasic.net/wiki/KeyPgByref). A
`ByRef As Const` parameter can bind to a compiler-created temporary, so a
function returning that parameter by reference can expose a reference whose
referent has expired when the caller uses it.

Added opt-in `FBL-RET-009`. With FBC 1.20.4 schema 12, it reads compiler symbol
class, parameter attributes, procedure return attributes, and type IDs. The
exact token in a direct, single-line `Return identifier` must resolve to the
same Const ByRef parameter and have the same type and subtype as the ByRef
result. Private compiler attribute values are accepted only for that producer
version. Expressions, continued and colon-separated statements, unknown or
incomplete models, and compiler-less runs are intentionally skipped. The rule
does not assume that every call passes a temporary.

Ruleset `2026.09.74` was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1; all
semantic suites used the existing `C:\FreeBASIC\fbc.exe` 1.20.4-2. The
proposed-rule, recurring (84 exact findings), product CLI, and source-repair
suites pass. Strict Windows self-lint of the changed FreeBASIC sources and
fixture with ruleset `2026.09.73` reports zero errors and 84 warnings; the
regression fixture is warning-free. The installed FBLint SHA-256 is
`6A291D84E96D0B5B59C45562449DB1AFD01B6386C8658D3B507BBA04EC944E6A`; the
previous ruleset is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.74` with SHA-256
`495E09D36230240BB6380121C4CCED427517F8191E2E9FAE50CF19C5D0DD3E6C`.
The upstream inventory now has 352 dispositions and 2,741 unreviewed entries.
No FBC source or compiler binaries were changed.

## 2026-09-27: Require semantic evidence for string append findings

Rechecked the compiler-family and character/string diagnostics. The retired
`FBL-COMP-001`, `002`, `004`, `005`, and `006` remain absent; `FBL-COMP-003`
still checks only a literal top-level `#cmdline` request that disables
warnings. `FBL-STR-005` remains retired, while `FBL-STR-007` and `FBL-STR-008`
continue to require compiler-resolved call, type, and binding facts.

Removed the last source-only fallback from `FBL503`. Compound `+=` and `&=`
append findings now require a complete binding for a simple target whose
compiler-resolved type is dynamic `String`. Numeric variables, fixed buffers,
ambiguous or complex targets, and runs without semantic output are quiet;
quoted strings and identifier names are no longer treated as type evidence.
Updated the product and loop-tracking tests to require the semantic compiler
for positive findings and verify compilerless silence.

Built and installed ruleset `2026.09.75` with `C:\FreeBASIC\fbc64.exe`
1.20.4-1. The proposed-rule, product CLI, recurring-rule (84 exact findings),
and source-repair suites pass; semantic tests used `C:\FreeBASIC\fbc.exe`
1.20.4-2. Strict Windows self-lint of the changed FreeBASIC sources reports
zero errors and 76 warnings, none on the new `FBL503` analysis. The installed
binary SHA-256 is
`72B28235183DE610C36253CB157D2BFE919A12F889D8E14800FABA2F7110B697`; the
previous ruleset is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.75` with SHA-256
`6A291D84E96D0B5B59C45562449DB1AFD01B6386C8658D3B507BBA04EC944E6A`.
No FBC source or compiler binaries were changed.

## 2026-09-27: Add compiler-backed read-only ByRef parameter advice

Added opt-in `FBL-API-003`, using FBC 1.20.4 semantic schema 12. The rule
checks compiler-resolved parameters and a bounded AST path, and reports only
private, non-exported, non-overloaded, non-method procedures with numeric
scalar `ByRef` parameters that are not already `As Const`. Every occurrence
must reconcile with compiler binding data and appear as a value read through
built-in operators or conversions on the right side of a built-in assignment.
FBC represents these scalar aliases as pointers in the AST, so the analysis
also verifies the dereference path instead of treating any identifier match
as a read.

Writes, forwarding to calls, address-taking, public or overloaded signatures,
methods, other parameter types, macro-expanded references, incomplete semantic
models, and compiler-less runs do not produce findings. The check is opt-in,
has no automatic fix, and does not alter the public API or ABI. The Clippy
`needless_pass_by_ref_mut` inventory row is now marked partial with this rule;
the Rust lint and FreeBASIC advice are not exact equivalents.

The new fixture has two positive cases and negative coverage for writes,
forwarded calls, address-taking, public and overloaded procedures, and existing
`As Const` parameters. The proposed-rule, product CLI, recurring-rule (84
exact findings), and source-repair suites pass. The recurring suite uses
`C:\FreeBASIC\fbc.exe` 1.20.4-2 for semantic probes and
`C:\FreeBASIC\fbc64.exe` 1.20.4-1 for linking; using `fbc.exe` for both stages
hits the installation's invalid `fbextra.x` linker-script path. Strict
Windows-target self-lint reports zero errors and 87 warnings; the new fixture
has no findings.

Ruleset `2026.09.76` was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1 and
installed as `C:\fblint\fb_linter.exe`. Its SHA-256 is
`21B8C1018BBB569CAD53D19D82D954F8D45D76F9C5AE1690C0A9CEE450F355B3`. The
previous executable is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.76`, SHA-256
`72B28235183DE610C36253CB157D2BFE919A12F889D8E14800FABA2F7110B697`. The
upstream inventory now has 353 dispositions and 2,740 unreviewed entries.
No FBC source or compiler binaries were changed.

## 2026-09-27: Recheck compiler-family and string-name heuristics

Rechecked the reported `FBL-COMP` and `FBL-STR` examples against the active
source and installed rule list. `CompFamilyCompilerHit` is absent. Of
`FBL-COMP-001` through `006`, only `FBL-COMP-003` is active; it checks a
literal source `#cmdline` request that disables warnings, not an `fbc`
invocation. The other five claims remain retired because the analyzed source
and semantic sidecar do not prove those independent project-build properties.

`FBL-STR-005` remains retired because `Len(sizeText)` is not evidence of a
mistake. `FBL-STR-007` resolves the exact call to FBC's built-in `Chr` and only
reports direct integer literals above 255; identifiers that resemble Unicode
names and valid `Asc`/`WChr` calls do not supply evidence. `FBL-STR-008` parses
simple candidate names but requires compiler-resolved dynamic-String type,
matching target and right-hand symbol IDs, and a built-in concatenation
operation inside a loop. The check is not tied to `NameText`: the regression
fixture expects findings for both `NameText` and `outputText`, and rejects
overloaded, numeric, fixed-string, and unrelated-variable cases.

The installed proposed-rule regression suite passes these exact cases,
including compiler-less silence for the semantic rules. No further change to
these diagnostics was needed in this audit.

## 2026-09-27: Narrow duplicate-branch condition advice

Mapped Clippy's `ifs_same_cond` to a deliberately narrower `FBL-BOOL-008`.
The rule now requires compiler-confirmed, built-in numeric comparison ASTs and
complete binding references showing that every variable is a local numeric
scalar in the current procedure. It only compares repeated condition text in
single-line `If`/`ElseIf` branches. Calls, globals, overloaded operators,
continued or incomplete expressions, unrecognized AST forms, and runs without
semantic output are skipped. This guards against conflating repeated spelling
with equivalent or side-effect-free program behavior. The diagnostic and rule
summary explicitly say that the duplicate may repeat either the initial `If`
or an earlier `ElseIf` condition.

The fixture verifies one local numeric comparison finding and no finding for
repeated function calls, a module global, or overloaded equality. The focused
semantic self-check passes with exactly that one finding; the full proposed-
rule, product CLI, recurring-rule (84 exact findings), and source-repair suites
also pass. The Clippy inventory entry is marked partial because structural AST
equivalence and broader safe condition forms are intentionally not inferred.

Ruleset `2026.09.78` was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1;
semantic probes used `C:\FreeBASIC\fbc.exe` 1.20.4-2. Strict Windows
self-lint reports zero errors and 86 warnings, including the expected single
finding in the new regression fixture. The proposed-rule, product CLI,
recurring-rule (84 exact findings), and source-repair suites pass. The
installed binary SHA-256 is
`9F8ABD5E3B65E9826FB03D7A7B8119D64CE4FDE5E42DFB046DBFBFB2AB6D104E`; the
previous ruleset is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.78` with SHA-256
`60D0CDB265E65DA3099CB79DC1CD87B053243F83B30AEDCDB14D72E884577A16`. The
inventory now has 354 dispositions and 2,739 unreviewed entries. No FBC source
or compiler binaries were changed.

## 2026-09-27: Compiler-backed procedure parameter count

Added opt-in `FBL-API-004`. The rule uses FBC 1.20.4 semantic schema 12 to
count compiler-bound formal parameter declarations in concrete procedure
bodies. It supports multiline signatures, optional defaults, and descriptor
arrays. It does not count compiler-generated method `THIS`, prototype-only
declarations, local variables, or variadic tails. Missing or incomplete
compiler facts produce no finding. The configurable default is 7, matching
Clippy; Ruff and Pylint default to 5, so their inventory mappings remain
partial and can use `--max-procedure-parameters` to set a project-specific
threshold.

The fixture covers seven versus eight parameters, methods, optional and array
parameters, a nine-parameter threshold override, and a prototype without a
body. The proposed-rule suite also requires silence without semantic output.
The product CLI suite checks the default, configuration loading, command-line
override, help, and rule explanation. The fixture also compiles and links.
Proposed-rule, product CLI, recurring-rule (84 exact findings), and source-
repair suites pass. Strict Windows self-lint reports zero errors and 85
warnings, primarily existing length, complexity, and include-state advice;
none are findings from the new `FBL-API-004` implementation.

Ruleset `2026.09.79` was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1;
semantic analysis used `C:\FreeBASIC\fbc.exe` 1.20.4-2. The installed binary
SHA-256 is
`03DEB777B8DB73E92D16F482B46ED747409F9EE7C88FB9005FA3031FC908A6C3`. The
previous executable is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.79` with SHA-256
`9F8ABD5E3B65E9826FB03D7A7B8119D64CE4FDE5E42DFB046DBFBFB2AB6D104E`. The
inventory now has 357 dispositions and 2,736 unreviewed entries. No FBC source
or compiler binaries were changed.

## 2026-09-27: Close the compiler and string fake-generality review

Rechecked the active source rather than relying on earlier audit notes. The
generic `CompFamilyCompilerHit` implementation and the unsupported compiler
diagnostics are absent. `FBL-COMP-001`, `002`, `004`, `005`, and `006` are not
registered rules. `FBL-COMP-003` remains only as a direct source check for a
top-level `#cmdline` that requests `-w none`; it does not infer project build
policy from an `fbc` mention. No compiler-side build claims were added because
the semantic model does not identify the effective command used for the
analyzed translation unit.

The name-based string helpers are likewise not active. `FBL-STR-005` is
retired, so `Len(sizeText)` does not imply a defect. `FBL-STR-007` requires the
compiler-resolved built-in `Chr` and a direct integer literal above 255;
`Asc`, `WChr`, and Unicode-like identifier names do not establish truncation.
`FBL-STR-008` extracts only a simple assignment shape, then requires complete
schema-12 compiler facts: a dynamic String target, matching symbol IDs for the
target and right-hand leading operand, a built-in String concatenation
operation, and a loop. Its finding is not keyed to `NameText` or any other
fixture spelling.

Expanded `test_fake_generality.bas` with a legal, unrelated identifier named
`result` and raised the expected `FBL-STR-008` count to five. The fixture now
proves that several ordinary identifiers are handled alike while overloaded
operators, numeric and fixed strings, a non-self append, and the retired
`Len`/Unicode-name cases remain quiet. Bare `output` cannot be used for this
FreeBASIC fixture because FBC treats `OUTPUT` as a quirk keyword; the compiler
rejects it as a local variable, so `result` provides the same generality test
without an invalid sample.

Validation: the fixture compiles with FBC 1.20.4-2 using `-r`; the focused
compiler/string check reports exactly two `FBL-STR-007` and five
`FBL-STR-008` findings; the full proposed-rule regression suite passes,
including the compiler-less semantic-rule checks. Strict lint of the fixture
has zero errors, 20 warnings, and one informational finding from intentionally
unused test values and the embedded build-policy example. The active linter
already contained the semantic rule implementation, so no linter binary or
FBC source was changed; only the regression fixture and its expected count
were updated.

## 2026-09-27: Add compiler-backed too-many-locals mapping

Added opt-in `FBL-DESIGN-001` for Pylint `R0914` and Ruff `PLR0914`. Both
upstream rules use a default local-name limit of 15; the current upstream
descriptions are [Pylint R0914](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/too-many-locals.html)
and [Ruff PLR0914](https://docs.astral.sh/ruff/rules/too-many-locals/). The
FreeBASIC check uses FBC 1.20.4 schema-12 symbol classes and lexical scopes,
procedure spans, and complete physical root-file declarations/references. It
counts each local variable or `Const` symbol once, including arrays, `Static`
locals, inline `For` counters, and unused declarations. Parameters and their
compiler-created local aliases, UDT fields, module/shared symbols, function
results, and compiler temporaries are excluded. It never uses local names as a
proxy for symbol identity. The option is `--max-procedure-locals` (also
`max-procedure-locals` in TOML), defaults to 15, and does not enable the rule
unless the rule is explicitly selected. Unsupported compiler versions,
compiler-less runs, and incomplete semantic facts remain quiet; these
FreeBASIC-specific boundaries make both inventory mappings partial.

The regression fixture checks 15, 16, and 17 locals; parameters and method
fields do not inflate the count, module `Shared` state is ignored, and a
function-result assignment is not treated as another local. It also covers
local arrays, constants, static variables, and nested-scope loop counters.
The compiler-confirmed proposed-rule suite, CLI/config/help/explanation suite,
recurring-rule suite (84 exact findings), and source-repair suite all pass.
Strict self-lint of the touched source and fixture reports zero errors and 158
warnings, including the fixture's intentional unused-constant advisories.

Ruleset `2026.09.80` was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1;
semantic fixtures used `C:\FreeBASIC\fbc.exe` 1.20.4-2. The installed
`C:\fblint\fb_linter.exe` SHA-256 is
`4DD92C5773EADD0B419A4BA060FA8D7D5D39F2355125D5EA8F19F21A3B77C4AC`. The
previous executable is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.80` with SHA-256
`03DEB777B8DB73E92D16F482B46ED747409F9EE7C88FB9005FA3031FC908A6C3`. The
inventory now has 359 dispositions and 2,734 unreviewed entries. No FBC
source or compiler binaries were changed.

## 2026-09-27: Add compiler-backed Boolean-expression mapping

Implemented opt-in `FBL-DESIGN-002` as a partial mapping for Pylint `R0916`
and Ruff `PLR0916`. Both upstream rules use a default threshold of five
Boolean expressions ([Pylint documentation](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/too-many-boolean-expressions.html),
[Ruff documentation](https://docs.astral.sh/ruff/rules/too-many-boolean-expressions/)).
The FreeBASIC option `--max-boolean-expressions` (also
`max-boolean-expressions` in TOML) configures the default of five without
enabling the rule implicitly.

The rule covers simple, single-physical-line `If` and `ElseIf` conditions.
FBC 1.20.4 schema-12 expression records must confirm the complete Boolean
condition. Each flat operand must itself have compiler-confirmed Boolean type,
or be a bare identifier whose complete source binding and symbol type resolve
to Boolean. Those operand types ensure that `And` and `Or` separators in this
subset cannot dispatch to user-defined operators. The count is the number of
top-level logical separators plus one. Grouped or nested Boolean chains,
continued conditions, macro/preprocessor regions, non-ASCII source, and
missing or ambiguous semantic records are deliberately skipped. This remains
a partial mapping because Pylint and Ruff count nested expression trees that
the current FreeBASIC source subset does not analyze.

Added `test_too_many_boolean_expressions.bas` for flat `And`, `Or`, mixed,
`AndAlso`, `OrElse`, and `ElseIf` chains; five-term and configurable-threshold
boundaries; a bitwise integer mask; and a nested chain that is intentionally
outside the supported subset. The compiler-backed suite reports exactly six
default findings and eight with a configured threshold of three. Compiler-less
and unselected runs remain quiet. CLI tests cover help, explanation, listing,
defaults, TOML, and command-line overrides.

Validation passed: proposed-rule regressions; product CLI/config regressions;
84 exact recurring findings; source-repair regressions; strict self-lint of
the changed FreeBASIC files and fixture (zero errors, 94 existing warnings).
The inventory now records 361 dispositions and 2,732 unreviewed rows, with
both upstream IDs marked partial. Ruleset `2026.09.81` was built with
`C:\FreeBASIC\fbc64.exe` 1.20.4-1; semantic fixtures used
`C:\FreeBASIC\fbc.exe` 1.20.4-2. No FBC source or compiler binaries were
changed. The verified candidate is installed as `C:\fblint\fb_linter.exe`
with SHA-256 `7E9279551EC1EA4906C3DCC5C8BE10DC593E816AFA0CAEE197F0BCAEF604BCD9`.
The previous executable is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.81` with SHA-256
`4DD92C5773EADD0B419A4BA060FA8D7D5D39F2355125D5EA8F19F21A3B77C4AC`.

## 2026-09-27: Defer statement and branch counts pending source-bound facts

Audited Pylint `R0912` and `R0915` and Ruff `PLR0912` and `PLR0915`. These
rules describe source-level branch and statement counts within a procedure.
The current FBC schema-12 `P` records identify procedure spans, but `N` records
are a recursive export of lowered AST nodes with compiler-private node classes
and only a source-line marker. They do not identify source statement
boundaries or structured source branch blocks. Counting lowered nodes, source
lines, or lexical control-flow keywords would recreate the heuristic
approximations this audit is meant to remove. The two branch rules also differ:
Pylint counts `try` blocks as branches, while Ruff does not, as documented in
the [Ruff FAQ](https://docs.astral.sh/ruff/faq/).

All four upstream entries are marked deferred, not unsupported: FreeBASIC
programs can have large procedures and complex control flow, but these checks
need source-bound statement and branch facts before they can be implemented
reliably. The next enabling work would be an explicit semantic-model extension
that preserves source statement identity and structured branch spans; until
then, no numeric threshold is applied to lowered AST node counts.

The inventory now has 365 dispositions and 2,728 unreviewed entries (36
deferred). No linter implementation or FBC source was changed in this audit
pass.

## 2026-09-28: Count scalar Boolean parameters from compiler bindings

Added opt-in `FBL-API-005` for Clippy's `fn_params_excessive_bools`. Clippy
classifies the source lint as pedantic and allows it by default; its configurable
threshold defaults to three. FBLint keeps the rule opt-in and exposes the
`max-boolean-parameters` setting with the same default. See the [Clippy lint
documentation](https://rust-lang.github.io/rust-clippy/stable/index.html#fn_params_excessive_bools)
and [lint configuration](https://doc.rust-lang.org/clippy/lint_configuration.html).

The implementation uses FBC 1.20.4 schema-12 procedure spans, parameter symbol
types, and physical declaration bindings. Compiler-resolved Boolean aliases
and `ByRef` scalars count. Pointer types and user-defined subtypes do not. FBC
reports the element datatype for a Boolean array parameter, so the exact
compiler-bound source name is also checked for an array declarator. Parameter
bindings inside nested callback parentheses remain owned by the nested type,
not by the surrounding procedure. Prototype-only declarations, incomplete or
ambiguous facts, unsupported compiler versions, headers containing
preprocessor directive lines,
and compiler-less analysis stay quiet. The rule does not attempt to model
macro-generated signatures without matching physical declaration bindings.

The shared signature scanner also fixes a false positive in `FBL-API-004`:
compiler parameter facts are paired with their source offsets and only names at
the outer signature depth count. `ThreeParametersWithNestedCallback` has four
outer parameters, not twelve; its eight nested callback formals no longer
inflate the enclosing procedure's count.

Added `test_too_many_boolean_parameters.bas` for Boolean aliases, `ByRef`,
nested callbacks, pointers, array descriptors, methods, and prototype-only
declarations. The default limit reports exactly three findings; limits two
and zero report five each. Compiler-less and unselected runs remain quiet.
`test_too_many_arguments.bas` confirms the nested callback no longer adds a
false finding to `FBL-API-004`.

Validation passed: the new fixture compiles with FBC 1.20.4-2; the isolated
`FBL-API-004` regression reports four expected findings; `FBL-API-005` reports
three at the default and five at limits two and zero; compiler-less and
unselected `FBL-API-005` runs report none. The inventory now has 366
dispositions and 2,727 unreviewed entries (36 deferred). Strict self-lint of
the six changed FreeBASIC source and regression files reports zero errors and
161 warnings; the new Boolean fixture alone reports zero warnings. Ruleset
`2026.09.82` was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1 and installed as
`C:\fblint\fb_linter.exe`, SHA-256
`7AFEDE268882BF6D87D974BBE38353225DA6D297BD317C4AF7BE7025A5CF1AE5`. The
previous executable is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.82`, SHA-256
`7E9279551EC1EA4906C3DCC5C8BE10DC593E816AFA0CAEE197F0BCAEF604BCD9`. No FBC
source or compiler binary was changed.

## 2026-09-28: Close Python-only async, generator, and comprehension rules

Audited 37 Ruff and 14 Pylint entries for Python async/await, generator,
comprehension, and pytest-async-fixture constructs. They require Python AST
nodes, runtime protocols, or pytest fixture metadata that do not exist in
FreeBASIC source. The FBC compiler parser source has no async/await or Python
generator/comprehension constructs. These entries are therefore not applicable,
rather than partial FBLint rules. Similar operational concerns in
FreeBASIC loops or callbacks may justify distinct diagnostics, but would not be
coverage of these Python-specific checks.

This batch changes inventory dispositions only; it adds no new FBLint rule.
The inventory now has 417 dispositions and 2,676 unreviewed entries (36
deferred). The full inventory remains far from reviewed, so the upstream audit
continues.

## 2026-09-28: Audit procedure-pointer integer casts

Reviewed Clippy's `fn_to_numeric_cast`, `fn_to_numeric_cast_any`, and
`fn_to_numeric_cast_with_truncation` against FBC 1.20.4. Added `FBL-PTR-030`
for direct, compiler-confirmed procedure-pointer conversions to integer types
other than pointer-sized unsigned `UInteger`. `FBL-PTR-029` is an opt-in audit
of all such direct integer conversions, including `UInteger`. Both require
complete schema-12 expression spans and are limited to supported single-line
casts. Stored procedure-pointer values, data pointers, function results,
nested casts, continued expressions, and compiler-less analysis are excluded.

The truncation-specific upstream rule is not separately applicable: FBC
rejects direct procedure-pointer casts when integer and pointer widths differ,
so the source cannot compile with a truncated address. Regression fixtures
exercise 32-bit and 64-bit targets, direct `Cast`/`C*` forms, and non-matches.
The proposed-rule suite checks default versus opt-in behavior, expected source
locations, selected-rule filtering, and compiler-less silence. The inventory
now has 420 dispositions and 2,673 unreviewed entries (36 deferred). The audit
remains an ongoing review; this is a three-entry disposition increase, not a
completion of the upstream inventory.

## 2026-09-28: Close the Rubberduck source audit

Reviewed the remaining 62 Rubberduck inspection classes at the inventory's
pinned source revision. Fifty are not applicable to FreeBASIC because they
depend on VBA annotations, Excel/MSForms hosts, implicit COM default members,
VBA error/type semantics, or project metadata. Twelve are deferred as
configurable style or project-design recommendations, or because the current
FBC sidecar does not provide the required parameter source spans. All 121
Rubberduck entries now have a disposition: 70 not applicable, 37 partial
mappings, and 14 deferred.

This audit exposed `FBL612` as an invalid cross-language heuristic. It tried
to analyze `ON ERROR RESUME NEXT` as a FreeBASIC error-handling pattern, but
the recurring regression suite confirms that FBC rejects that Visual Basic
statement. The rule and catalog entry were removed rather than assigning a
compiler-semantic claim to syntax for which no FreeBASIC procedure model
exists. `FBL613` no longer treats the rejected statement as an active handler.
The proposed-rule suite now checks that the diagnostic stays absent.

The inventory now has 484 dispositions and 2,609 unreviewed entries (48
deferred). This closes the Rubberduck subsection only; the larger upstream
inventory remains mostly unreviewed.

The 2026.09.85 candidate passed the proposed-rule, product CLI, recurring-rule
(84 exact findings), and repair regression suites. Compiler-backed strict
self-lint of the three changed FreeBASIC source files reported zero errors and
25 warnings. It was built with `C:\FreeBASIC\fbc64.exe` and installed as
`C:\fblint\fb_linter.exe`, SHA-256
`18D51B72A1019F36C8F6C5834674337901886BBA268F537E16BB3F523722C65D`.
The previous binary is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.85`, SHA-256
`1B3C26C80F2B6B36ADBE715339BEAC7C225177464741B68B3C470A2D32CBAF9F`.
No FBC compiler source or binary was changed.

## 2026-09-28: Audit Unicode source-control errors

Reviewed Pylint `E2502` and `E2510` through `E2515`, plus the matching Ruff
`PLE2502` and `PLE2510`, `PLE2512` through `PLE2515` checks. Added
`FBL-SEC-010` for UTF-8 bidirectional controls, zero-width space, raw
backspace, SUB, escape, and NUL bytes. It scans raw source lines so controls
in comments and string literals are not missed, but skips files with a
UTF-16/32 byte-order mark because the source cache does not decode those
encodings. The regression covers the full bidi-control set, each supported
invisible/control character, ordinary right-to-left text, U+200E, and a
UTF-16 file to guard against byte-padding false positives.

Carriage return (`E2511`) is not applicable: FreeBASIC source reading treats
it as a physical line ending. The remaining Unicode entries are partial
mappings because wide-encoded source is deliberately skipped and diagnostics
are line-level. The inventory now has 497 dispositions and 2,596 unreviewed
entries (48 deferred).

Ruleset `2026.09.86` passed the proposed-rule regression suite, including the
new Unicode tests, product CLI checks, recurring-rule tests (84 exact
findings), and repair tests. Compiler-backed strict self-lint of the three
changed FreeBASIC source files reported zero errors and 17 warnings. It was
built with `C:\FreeBASIC\fbc64.exe` and installed as
`C:\fblint\fb_linter.exe`, SHA-256
`76D0C6C40BC0DB7CA1B301352D5ADBE01A7248C7B3B5E71492280414A5D86C82`. The
previous binary is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.86`, SHA-256
`18D51B72A1019F36C8F6C5834674337901886BBA268F537E16BB3F523722C65D`.
No FBC compiler source or binary was changed.

## 2026-09-28: Audit array-index and exception errors

Mapped Pylint `E0643` and Ruff `PLE0643` partially to `FBL317`. FBL317 checks
fixed FreeBASIC arrays with literal bounds and indexes. It now reports a known
out-of-range dimension even when another index is a variable, while requiring
the number of subscripts to match the declared rank. Named constants,
constant expressions, compiler-resolved aliases, and array fields remain
outside this conservative source analysis. Regression fixtures cover both
mixed-index outcomes and ensure wrong-rank access does not add a second
finding.

Reviewed Pylint `E0701` through `E0705` and `E0710` through `E0712`, plus Ruff
`PLE0704`. These exception-object and handler-order checks are not applicable:
FBC provides legacy `ON ERROR GOTO` and `RESUME`, not Python `try`/`except`,
exception classes, or exception chaining. They cannot be translated into
meaningful FreeBASIC source rules.

The inventory now has 508 dispositions and 2,585 unreviewed entries (48
deferred). Ruleset `2026.09.87` passed the proposed-rule suite, product CLI,
recurring-rule tests (84 exact findings), and repair tests. Strict self-lint
of the changed FreeBASIC source and fixtures reported zero errors and 14
warnings. It was built with `C:\FreeBASIC\fbc64.exe` and installed as
`C:\fblint\fb_linter.exe`, SHA-256
`148584246583E39D7CABAB05E805E49E089749581A829F40FB1B9B79731A5FD4`. The
previous binary is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.87`, SHA-256
`76D0C6C40BC0DB7CA1B301352D5ADBE01A7248C7B3B5E71492280414A5D86C82`.
No FBC compiler source or binary was changed.

## 2026-09-28: Audit suppression-directive diagnostics

Added opt-in `FBL-DOC-SUP-006` and `FBL-DOC-SUP-007`. SUP-006 catches likely
misspellings or unsupported command-like `FB-LINTER`/`FBLINT` directives, but
ignores ordinary prose that happens to mention the marker. SUP-007 validates
FBL-prefixed selectors against the compiled rule catalog, including `NOLINT`
selectors. Legacy explanation text after a valid rule ID remains ignored.

Selector normalization also now keeps malformed non-empty rule lists
non-matching. Previously, if every selector token was discarded, the empty
result became `ALL`, which could make a typo suppress every rule. An actually
empty selector list still means `ALL`, preserving the established shorthand.

The mappings are deliberately partial: Pylint `E0011` and `I0010` and Ruff
`RUF103` map to SUP-006; Pylint `W0012` and Ruff `RUF102` map to SUP-007;
Pylint `I0021` and Ruff `RUF100` map to existing SUP-004. SUP-006/007 detect
only the FBLint directive subset, not Python or Ruff pragma syntax. Pylint
`E0012` is recorded as not applicable because Pylint renamed that message to
`W0012` in 2.14. Pylint `I0011` and `I0020` are informational notices about
the effects of suppression, not source-quality checks. Ruff `RUF028` concerns
formatter directives, `RUF104` concerns range suppressions, and `RUF106`
prefers names to Ruff rule codes; none has a corresponding FBLint feature or
meaningful FreeBASIC diagnostic.

Focused tests report one command typo and two unknown FBL IDs, preserve the
TODO finding after an invalid non-FBL selector, ignore prose after a valid
legacy rule ID, and produce no SUP-006/007 findings unless selected. The
proposed-rule, product CLI, recurring-rule (84 exact findings), and repair
suites pass. Strict self-lint of the changed FreeBASIC source, generated
catalog, and fixture reports zero errors and seven warnings: six in the
linter source and the fixture's intentional TODO.

The inventory now has 521 dispositions and 2,572 unreviewed entries (48
deferred). Ruleset `2026.09.88` was built with `C:\FreeBASIC\fbc64.exe` and
installed as `C:\fblint\fb_linter.exe`, SHA-256
`4A4FACD644BD643AE323727DE8B77CB04826BEB23E9A547806BEEA00C168E91B`. The
previous installed binary is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.88`, SHA-256
`148584246583E39D7CABAB05E805E49E089749581A829F40FB1B9B79731A5FD4`. No FBC
compiler source or binary was changed.

## 2026-09-28: Audit constant conditions and constant comparisons

Reviewed Pylint W0125 (`using-constant-test`), R1727
(`condition-evals-to-constant`), R0133 (`comparison-of-constants`), and Ruff
PLR0133 (`comparison-of-constant`). Extended FBL-BOOL-007 from three
line-prefix patterns to cover the complete If/ElseIf predicate. Without
compiler semantics it recognizes only the direct literals `-1`, `0`, `1`,
`FALSE`, and `TRUE`. With a complete schema-12 model from the matching 1.20.4
compiler, it also reports when a CONST AST span exactly matches the whole
single-line predicate. The source range must match the physical ASCII code;
continued conditions, partial constant subexpressions, and mismatched or
incomplete semantic models remain quiet.

Fixtures verify true and false literal forms, folded comparisons, a named
constant comparison, and negative cases for variables, calls, and a constant
subexpression inside an otherwise dynamic condition. The broader compiler-
backed self-lint and proposed-rule, product CLI, recurring-rule (84 exact
findings), and source-repair suites pass. Strict self-lint of the changed
FreeBASIC sources and fixtures reports zero errors and 73 warnings, including
the eight intentional positive fixture findings.

All four upstream mappings are recorded as partial. Ruff and Pylint constant-
comparison checks can also inspect comparisons outside branch predicates;
FBL-BOOL-007 does not. The condition checks are limited to physical single-
line If/ElseIf predicates, and compiler-less coverage is only the stated
literal subset. The inventory now has 525 dispositions and 2,568 unreviewed
entries (48 deferred). Ruleset `2026.09.89` was built with
`C:\FreeBASIC\fbc64.exe` 1.20.4-1 and installed as
`C:\fblint\fb_linter.exe`. The previous `.88` binary is preserved as
`fb_linter.exe.before-ruleset-2026.09.89`; no FBC source or binary was changed.

## 2026-09-28: Continue the Boolean-condition audit

Reviewed Pylint R0124 (`comparison-with-itself`), R1739
(`impossible-comparison`), R1709 (`simplify-boolean-expression`), and C1805
(`use-implicit-booleaness-not-comparison-to-zero`), plus Ruff PLR0124.
R0124 and PLR0124 map partially to FBL-NUM-021, which reports only a repeated
built-in integer variable proven by the complete compiler model; it avoids
claims about overloaded or non-integer comparisons. R1739 maps partially to
FBL-BOOL-018 for contradictory same-variable signed-integer comparisons in
supported conjunctions. Existing semantic tests cover both rules and their
compiler-less exclusions.

R1709 is not applicable: Pylint describes a redundant conditional-expression
idiom from before Python 2.5, which has no FreeBASIC syntax equivalent. C1805
is deferred as an opt-in style preference. Although FreeBASIC integer values
can be tested directly, the project has not chosen that form over an explicit
zero comparison as a convention.

The inventory now has 530 dispositions and 2,563 unreviewed entries (49
deferred). The implementation and test results remain those of ruleset
`2026.09.89`; no compiler source or binary was changed.

## 2026-09-28: Close Ruff's framework- and stub-specific groups

Reviewed the remaining 7 Ruff `DJ` rules and 54 `PYI` rules against Ruff's
current rule descriptions. `DJ` checks Django ORM/model, form, signal, and
framework conventions. `PYI` checks Python stub files, typing constructs, and
type-checker-specific behavior. These are not FreeBASIC source checks: `.bi`
declaration files have different compiler semantics, so the upstream rules as
written do not transfer. Any language-general analogue would need its own
FreeBASIC evidence and is not ruled out by this disposition. The Ruff docs
identify these groups as `flake8-django` and `flake8-pyi`; for example, [DJ001]
analyzes Django model fields and [PYI053] is scoped to default values in `.pyi`
stubs.

All 61 previously unreviewed rows are now `not applicable`; the inventory has
591 dispositions and 2,502 unreviewed entries (49 deferred). This was an audit
only: no FBLint rule or binary, and no FBC source or binary, changed.

## 2026-09-28: Backport conservative Boolean identity simplification

Implemented opt-in `FBL-BOOL-020` as a tested partial mapping for Clippy's
`nonminimal_bool` and Pylint `R1726`. It reports a single neutral `TRUE` or
`FALSE` operand in built-in Boolean `And`, `AndAlso`, `Or`, or `OrElse`
expressions. The other operand is accepted only when FBC proves it Boolean
through an exact expression span or a binding and symbol type. `TRUE` and
`FALSE` must bind to FBC's global literal constants, so a shadowing local named
`True` is not mistaken for the language constant. Direct Boolean function
calls are covered and the retained operand is evaluated exactly once.

FBC can lower a leading neutral short-circuit literal to a built-in `<>` AST
node. The rule accepts that form only for the verified `True AndAlso x` and
`False OrElse x` shapes. Parenthesized nested identities are covered when FBC
exports their exact inner span; mixed logical chains are not analyzed when the
sidecar exports only the full expression. Annihilator expressions, De Morgan
rewrites, non-Boolean values, overloads, ambiguous or multiline spans, and
compiler-less runs remain excluded. This rule stays opt-in, consistent with
Clippy's allow-by-default pedantic level.

The proposed-rule suite passes with 24 expected findings and its safe fixture
reports none. The proposed-rule, product CLI, recurring-rule (84 exact
findings), and repair regression suites all pass. The existing installed
compiler's link-prefix prevented the first recurring suite attempt from
linking; rerunning with the already-built FBC 1.20.4-2 executable under `bin/`
passed. Strict self-lint of the parent module reports six existing warnings,
none on changed source lines; both new fixtures lint with zero warnings.

The inventory now has 593 dispositions and 2,500 unreviewed entries (49
deferred). Ruleset `2026.09.90` was built as a separate candidate with the
installed `fbc64.exe` 1.20.4-1. It passed the proposed-rule, product CLI,
recurring-rule (84 exact findings), and repair regression suites, then was
installed as `C:\fblint\fb_linter.exe`, SHA-256
`96A4F5DDD964A4F33F1B851D614F4611D99488A9166DCE48E3B836794E38855D`. The
previous `.89` executable is preserved as
`C:\fblint\fb_linter.exe.before-ruleset-2026.09.90`, SHA-256
`4464628902CEBD2DD6CEAED00C4B05E29BEFD906E76B35285BAB84CD147D1D6F`. FBC
source and binaries were not modified.

## 2026-09-28: Audit string append and concatenation checks

Reviewed clang-tidy `performance-inefficient-string-concatenation`, Clippy
`string_add`, `string_add_assign`, `format_push_string`, and
`string_extend_chars`, and Ruff `FURB113` against their current upstream
descriptions and FreeBASIC semantics.

Clang-tidy's performance check and Clippy's `string_add_assign` both include
the `x = x + y` string self-update shape, so they map partially to
`FBL-STR-008`. The FreeBASIC rule has a different scope and intent: it reports
only same-line updates to a compiler-bound dynamic String inside a loop, and
requires FBC semantic evidence for matching symbols and a built-in string
operator. It does not enforce Clippy's readability preference, inspect
updates outside loops, or offer an automatic rewrite. The semantic fixture
reported the five expected variable-name-independent `+` and `&` cases; the
same fixture produced no `FBL-STR-008` finding with semantic analysis disabled.

Clippy `string_add` is an allow-by-default Rust style restriction recommending
`push_str`, so it is not equivalent to FBLint's loop-performance rule.
`format_push_string` depends on Rust's `format!` and `std::fmt::Write`, while
`string_extend_chars` depends on the Rust String iterator and Extend APIs;
FreeBASIC has no direct counterparts to those operations. Ruff `FURB113`
specifically batches consecutive Python list `append` calls into `extend`, not
string appends. These four upstream rules are recorded as not applicable as
written; any broader FreeBASIC analogue needs its own source and semantic
evidence.

The inventory now has 599 dispositions and 2,494 unreviewed entries (49
deferred). This batch changed the audit records only. Ruleset `2026.09.90`
and the FBC source and binaries were not modified.

## 2026-09-28: Continue Clippy string and Unicode audit

Reviewed Clippy `invisible_characters`, `len_zero`, `manual_str_repeat`,
`non_ascii_literal`, and `unicode_not_nfc` against the stable lint index and
the current compiler source. `invisible_characters` maps partially to
`FBL-SEC-010`: the current rule catches raw NUL, backspace, SUB, and ESC,
selected bidi controls, and U+200B in UTF-8 source, but it does not cover all
invisible Unicode characters and skips UTF-16/32 source. The existing proposed
rule regression constructs 15 UTF-8 control cases and confirms the current
UTF-16 limitation.

Three relevant candidates are deferred rather than excluded. `len_zero` may
have a narrow dynamic-String analogue, but FreeBASIC `Len` also covers fixed
strings, arrays, and compiler-supported UDT conversions, and an `IsEmpty`
replacement cannot be assumed. `manual_str_repeat` is worth implementing:
FBC parses `String(count, character)` and `WString` equivalents as fill
operations. A safe loop rule still needs to prove the fill target, loop count,
initial contents, and lack of side effects or early exits. `unicode_not_nfc`
describes a real string-comparison risk, but FBLint has no normalization
engine and must define source encoding and String/WString behavior first.

`non_ascii_literal` is deferred as a project-policy choice. It is an opt-in
portability restriction, while FreeBASIC supports Unicode source and wide
strings; this repository has not adopted an ASCII-only literal policy.

The inventory now has 604 dispositions and 2,489 unreviewed entries (53
deferred). This pass changed the audit records only. The installed linter,
FBC source, and FBC binaries were not modified.

## 2026-09-28: Audit Rust-specific string API checks

Reviewed ten Clippy string checks against the stable lint index. Eight are
not applicable as written because they depend on Rust-specific CStr/c-string
literal APIs, UTF-8-valid `str` references, byte-slice conversions, UTF-8
boundary-checked slicing, character iterators/closures, or retained C-string
length metadata. FreeBASIC has different `String`, `WString`, and `ZString`
representations, so these distinctions do not transfer directly. This does
not rule out separate FreeBASIC checks for null termination, encoding, or
string indexing.

`str_to_string` has no borrowed `&str` to owned `String` method equivalent in
FreeBASIC. `string_to_string` is itself deprecated upstream and performs no
check. Neither is evidence for a FreeBASIC allocation or copy diagnostic.

This batch adds ten dispositions. The inventory now has 614 dispositions and
2,479 unreviewed entries (53 deferred). The installed linter, FBC source, and
FBC binaries were not modified.

## 2026-09-28: Implement FreeBASIC repeated-character string fill

Implemented the applicable subset of Clippy manual_str_repeat as FBL-STR-015.
It requires a complete FBC 1.20.4 schema-12 semantic model, an explicit
fixed-width 32- or 64-bit loop counter, a literal 1-to-N range from 2 through
32767, and exactly one unconditional append of a printable ASCII character to
a compiler-resolved dynamic String. It accepts both direct built-in
concatenation and string compound append. The matching NEXT must close the
single loop. No rewrite is offered; the diagnostic recommends appending one
String$ fill result so a pre-existing target value is preserved.

Other body statements, branches, nested loops, dynamic bounds, non-unit steps,
wide/fixed strings, and non-ASCII or escaped character literals are outside
this rule. When the pattern is not proven, the existing FBL-STR-008 behavior
remains available for its broader compiler-confirmed self-append subset. The
exact cases replace the generic FBL503 warning at the same source line; they
do not replace the distinct FBL-STR-008 self-append check.

The proposed-rule regression fixture confirms two FBL-STR-015 findings and
five separate FBL-STR-008 findings for conditional, effectful, multi-character,
stepped, and non-one-start cases. It also compiles the recommended
String$(count, Asc(character)) form and verifies that compiler-less analysis
does not report FBL-STR-015. A multi-character compound append retains one
FBL503 fallback, while the exact `&=` match no longer gets a duplicate FBL503.
All four regression suites pass against the candidate build. Since the
existing Clippy row moved from deferred to partial, this implementation did
not change the number of dispositioned rows: the inventory remains at 614
dispositions and 2,479 unreviewed entries (52 deferred). No FBC source or
binary was changed.

## 2026-09-28: Audit Objective-C-only clang-tidy checks

Reviewed all 13 clang-tidy checks in the `objc-*` and `google-objc-*` groups:
`google-objc-avoid-nsobject-new`, `google-objc-avoid-throwing-exception`,
`google-objc-function-naming`, `google-objc-global-variable-declaration`,
`objc-assert-equals`, `objc-avoid-nserror-init`, `objc-dealloc-in-category`,
`objc-forbidden-subclassing`, `objc-missing-hash`, `objc-nsdate-formatter`,
`objc-nsinvocation-argument-lifetime`, `objc-property-declaration`, and
`objc-super-self`. The [official clang-tidy check list](https://clang.llvm.org/extra/clang-tidy/checks/list.html)
places these under Objective-C-specific modules. Their inputs require Objective-C
message sends, categories, `@property`, XCTest or Foundation APIs, ARC, or
Apple-specific class metadata. FreeBASIC has no Objective-C front end, so these
are not direct rules to port. Similar broad concerns, such as naming or hash
consistency, would need independent FreeBASIC definitions and evidence rather
than inheriting Objective-C-specific policy.

All 13 rows are now `not applicable`, with per-check rationale in the
inventory. This batch raises the inventory to 627 dispositioned rows and
2,466 unreviewed rows (52 deferred). It changes no FBLint behavior and no FBC
source or binary.

## 2026-09-28: Analyze Cocoa analyzer checks and report unused private fields

The `clang-analyzer-osx.cocoa.UnusedIvars` checker warns about private
Objective-C ivars with no uses. Added the opt-in `FBL-DATA-007` subset for
FreeBASIC `TYPE` fields. It requires a complete FBC 1.20.4 schema-12 semantic
model: `S` facts must identify a private `FB_SYMBCLASS_FIELD`, and root-source
`B` bindings must show no references. The parser normally skips TYPE bodies;
the rule now checks their physical lines before that general parser skip, and
only when explicitly selected.

The regression fixture flags only `unusedField`. It remains quiet for the
public field, a field that is both written and read, and a write-only field
(the sidecar does not distinguish reads from writes). The check excludes
included-file fields and incomplete/compiler-less models. Serialization,
layout/ABI dependencies, inline assembly, and external consumers remain outside
its evidence and require manual review. See the
[compiler semantic-model boundary](compiler-semantic-model.md) and
[upstream UnusedIvars description](https://clang.llvm.org/extra/clang-tidy/checks/clang-analyzer/osx.cocoa.UnusedIvars.html).

Reviewed the 18 `clang-analyzer-osx.cocoa.*` entries against the
[official Clang Static Analyzer checker reference](https://clang.llvm.org/docs/analyzer/checkers.html)
and their linked clang-tidy descriptions. Sixteen are not applicable as these
specific checkers require Objective-C constructs or Cocoa runtime contracts:
`AtSync`, `AutoreleaseWrite`, `ClassRelease`, `Dealloc`,
`IncompatibleMethodTypes`, `Loops`, `MissingSuperCall`, `NilArg`,
`NonNilReturnValue`, `NSAutoreleasePool`, `NSError`, `ObjCGenerics`,
`RunLoopAutoreleaseLeak`, `SelfInit`, `SuperDealloc`, and
`VariadicMethodTypes`. This does not rule out independent FreeBASIC API or FFI
checks for similar concerns. `RetainCount` remains deferred, not N/A: its
upstream examples include Core Foundation create/retain/release functions that
FreeBASIC can call through C interop, and safe coverage needs external ownership
contracts and call-flow facts.

The batch records 18 dispositions: 16 `not applicable`, one `partial`
(`UnusedIvars`), and one `deferred` (`RetainCount`). The inventory now has 645
dispositions and 2,448 unreviewed entries (53 deferred).

The `.93` candidate was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1; semantic
models came from `fbc.exe` 1.20.4-2. Proposed-rule, recurring (84 exact
findings), source-repair, and product CLI suites all pass. Strict Windows
self-lint of the five changed `.bas`/`.bi` files reported zero errors and 85
warnings. The installed `C:\fblint\fb_linter.exe` is ruleset `2026.09.93`,
SHA-256 `0B2560361419224B2583D44D57E0C6424CF509F65DD9A77319F59AC74805B58D`;
the previous `.92` executable is preserved as
`fb_linter.exe.before-ruleset-2026.09.93`, SHA-256
`D2FACA842F994D79611703EA9EBD48A42F24AFD2CC998A02ED7242278AB457F`. No FBC
source or compiler binary was changed.

## 2026-09-28: Defer Core Foundation checker ports pending FFI semantics

Reviewed the five `clang-analyzer-osx.coreFoundation.*` checks in the
[official analyzer reference](https://clang.llvm.org/docs/analyzer/checkers.html).
These are C checkers, and FreeBASIC programs can call their APIs through C
interop, so they are not marked `not applicable`. Each needs evidence that the
current sidecar/API model does not yet provide: `CFError` needs imported
`CFErrorRef*` contracts, nullable out-pointer flow, and status-return
conventions; `CFNumber` needs pointee-width and `CFNumberType` facts;
`CFRetainRelease` needs resolved external calls plus path-sensitive nullness;
`containers.OutOfBounds` needs CFArray count/index range tracking; and
`containers.PointerSizedValues` needs collection callback and target-width ABI
facts.

All five are explicitly `deferred`, with separate implementation requirements
in the inventory. This batch brings the inventory to 650 dispositions and
2,443 unreviewed entries (58 deferred). No linter implementation or FBC source
was changed for this batch.

## 2026-09-28: Audit clang-tidy bugprone semantic and API checks

Reviewed 20 `bugprone-*` entries against the [clang-tidy checker
reference](https://clang.llvm.org/extra/clang-tidy/checks/list.html) and their
individual descriptions. Nine are language- or framework-specific and marked
`not applicable`; nine could transfer to FreeBASIC but need compiler-backed
type, inheritance, FFI, or data-flow facts that FBLint does not yet have, so
they are `deferred`. Two have partial existing coverage: random-generator
seeding and suspicious `SizeOf` usage.

FBL-NUM-034 is the implemented part of the random-seed mapping. It warns only
for compiler-resolved direct calls to the built-in `Randomize` with a numeric
literal and the default algorithm. The focused fixture confirms three such
warnings, suppresses the same-named user procedure and non-literal/explicit
algorithm cases, and emits no warning without semantic data. This is not a
security-randomness analysis and does not trace seed values through the
program. The FreeBASIC [`Randomize`](https://www.freebasic.net/wiki/KeyPgRandomize)
and [`Rnd`](https://www.freebasic.net/wiki/KeyPgrnd) documentation describe
the deterministic seeded sequence and default algorithm behavior.

The `SizeOf` mapping remains partial: existing FBL-MEM-003 and opt-in FBL428
cover some pointer-size transfer mistakes, but not the checker's wider cases
such as integer constants, arithmetic, arrays, type-code enums, or loop bounds.
The official FreeBASIC [`SizeOf`](https://www.freebasic.net/wiki/KeyPgSizeof)
documentation confirms that it accepts either a variable or a type and that
array-name behavior differs from C `sizeof`.

One important correction from this audit: `bugprone-parent-virtual-call` is
not `not applicable`. FreeBASIC supports repeated `Base` qualification in
multi-level inheritance, so an ancestor implementation can be called while
bypassing an intermediate override. The official [`Base` member
access](https://www.freebasic.net/wiki/KeyPgBase) documentation confirms this
language feature. The check is deferred until semantic output can establish
the resolved method owner and inheritance chain; counting `Base` tokens would
be an unsafe approximation.

The inventory now records 670 dispositions and 2,423 unreviewed entries:
396 `not applicable`, 67 `deferred`, 205 `partial`, and 2 already `mapped`.
Only FBLint files were changed in this batch; the FBC source and compiler were
left untouched.

## 2026-09-28: Add a bounded compiler-backed shadowing check

Reviewed Pylint's [`W0621 redefined-outer-name`](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/redefined-outer-name.html)
and [`W0622 redefined-builtin`](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/redefined-builtin.html)
alongside Rubberduck's `ShadowedDeclaration`. W0621 now maps partially to
existing `FBL313` plus opt-in `FBL-DECL-022`. W0622 was initially left partial
because `FBL-DECL-004` and `FBL302` used fixed name lists and recognized
declaration forms. Follow-up analysis retired those checks: in normal
FreeBASIC code, intrinsic commands and type names are parser-reserved, while
optional runtime-library procedures can be reused only when their library
symbols are disabled. FBC's semantic sidecar does not export the intrinsic
registration state needed to distinguish those situations, so no sound
compiler-backed replacement is available. The inventory now marks W0622 as
not applicable. Rubberduck remains partial through the genuine shadow checks.

`FBL-DECL-022` consumes FBC 1.20.4 schema-12 symbol, binding, and procedure
records. It reports a nested `SCOPE` local or constant only when compiler facts
show that an earlier parameter or procedure-scope local of the same name exists
in that procedure. It deliberately does not compare arbitrary nested scopes:
the sidecar provides scope depth but not unique scope-block ancestry, so doing
so would turn sibling scopes into false positives. The fixture checks three
positive declarations, sibling-scope names, and a nested declaration that
precedes a later procedure-scope local. Compiler-less and default runs remain
quiet.

The proposed-rule, recurring-rule (84 exact findings), repair, and product CLI
regression suites pass. The semantic tests used `C:\FreeBASIC\fbc.exe`
1.20.4-2; the candidate linter was built outside the installed path with
`C:\FreeBASIC\fbc64.exe` 1.20.4-1. Installed-linter strict checks reported no
errors; the focused trailing-whitespace and shared-include checks found no new
diagnostics in the changed declarations. The broader warnings are dominated by
the existing include-context analysis and deliberate fixture state. The
installed executable and FBC source were not changed.

The inventory now records 672 dispositions and 2,421 unreviewed entries:
396 `not applicable`, 67 `deferred`, 207 `partial`, and 2 already `mapped`.
This closes one small shadowing gap; it does not complete the larger upstream
catalog audit.

## 2026-09-28: Retire permanently deleted Pylint diagnostics from the audit

Reviewed all 39 Pylint warning entries from W1601 through W1639 in the
inventory. The current Pylint 4.1.0-dev0
[message overview](https://pylint.readthedocs.io/en/latest/user_guide/messages/messages_overview.html)
lists every one under “permanently deleted messages” in the warning category.
These are legacy Python-version migration checks, not active upstream rules to
recreate in FBLint. Their inventory source links now point to that current
overview, and each row records the deleted status and why no FreeBASIC
diagnostic follows from it. No FBLint or FBC code was changed.

The same current overview lists another 50 inventory entries across warning,
error, convention, and refactor categories as permanently deleted. Those rows
now record that there is no active Pylint behavior to port. This does not
dismiss general style or correctness ideas that may appear in active rules
from other tools; those remain subject to their own review.

The inventory now has 761 dispositions and 2,332 unreviewed entries: 486 not
applicable, 67 deferred, 206 partial, and 2 mapped. This removes 89 stale
Pylint message entries from the unreviewed count; the broader rule audit
remains substantially incomplete.

## 2026-09-28: Retire fixed-list builtin shadow diagnostics

Removed FBL302 and FBL-DECL-004, which inferred builtin shadowing from local
name lists and declaration-text shapes. FBC's keyword table and declaration
checks reserve ordinary intrinsic/type spellings; optional library procedure
names have special opt-out rules instead of a general user-shadowable builtin
namespace. The schema-12 semantic sidecar exports symbol class, attributes,
bindings, and procedure spans, but not the compiler's internal intrinsic
registration state. It therefore cannot make these fixed-list checks sound
for disabled-library or dialect-specific declarations.

This leaves FBL-DECL-022 as a bounded compiler-backed local-shadow check and
FBL313 as the existing parser-indexed global-shadow check. The upstream
inventory now treats Pylint W0622 as not applicable and maps Rubberduck's
ShadowedDeclaration only to those real checks. FBC source and binaries were
not changed.

## 2026-09-28: Audit Pylint convention rules

Reviewed 18 Pylint convention entries. Fifteen are not applicable as listed:
five legacy identifiers are aliases for current messages, and the rest depend
on Python `TypeVar`, runtime type-check idioms, or Python docstring syntax.
Those results do not rule out separate FreeBASIC API-documentation policies.
The two naming checks remain deferred until FBLint has explicit project-level
identifier-style and denied-name settings. Pylint's `unnecessary-negation` was
initially deferred because FreeBASIC `Not` is also bitwise and negating
floating comparisons can change behavior for unordered values. A follow-up
implementation of a narrow compiler-backed subset is recorded below.

This batch brings the inventory to 779 assessed entries and 2,314 still
unreviewed, out of 3,093. The Pylint documentation records the renamed
messages ([C0102 to C0104](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/blacklisted-name.html),
[C0111 to C0114-C0116](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/missing-docstring.html),
[C0113 to C0117](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/unnecessary-negation.html),
and [C0122 to C2201](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/old-misplaced-comparison-constant.html)).

## 2026-09-28: Add a compiler-backed unnecessary-negation subset

Added opt-in `FBL-BOOL-021` as a partial mapping for Pylint `C0117`. It reports
a direct `Not` of a built-in comparison between distinct simple integer
variables, including signed and unsigned types. The check requires complete
FBC 1.20.4 schema-12 expression spans, semantic integer operand types, and a
compiler-confirmed inverse comparison at the full expression root. Some
normalized expressions omit the exact inner comparison span; in that case the
source operator is used only when the typed operands and compiler root still
agree. Floating-point comparisons, overloaded operators, calls or compound
operands, double `Not`, absent/incomplete/unsupported semantic data, and
compiler-less runs are excluded. The rule has no automatic fix.

The proposed-rule regression suite passed with seven exact positive findings,
safe negative cases, and a compiler-less rejection. Both fixtures compile with
`fbc64.exe -w all`; the product CLI suite and all 84 recurring-rule location
checks also pass. Strict self-lint of the main source reported no errors and no
finding at the new implementation. The candidate was built with
`C:\FreeBASIC\fbc64.exe` 1.20.4-1; semantic tests used FBC 1.20.4-2. The
installed `C:\fblint\fb_linter.exe` was left unchanged. FBC source and binaries
were not changed.

## 2026-09-28: Add a compiler-backed nested Boolean branch check

Implemented opt-in `FBL-BOOL-022` as a partial mapping for Clang-Tidy's
[`bugprone-redundant-branch-condition`](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/redundant-branch-condition.html).
Clang-Tidy also handles compound conditions and non-direct descendants; this
subset only reports a bare built-in Boolean local repeated by the first
executable statement in a directly nested true-branch `If`. FBC 1.20.4
schema-12 expression spans, root binding identities, symbol attributes, and
complete root-reference facts must all agree. Parameters, static/shared
variables, aliases, calls, other uses, intervening statements, `Else` branches,
ambiguous contexts, and compiler-less runs are excluded. The rule has no
automatic rewrite.

The proposed-rule regression suite passed with three exact positive locations,
including comments and blank lines between the nested conditions. Its safe
fixture rejects ByRef/ByVal parameters, static/shared variables, a ByRef
mutation call, intervening executable statements, and `Else`; compiler-less
analysis also stays quiet. Both fixtures compile with `fbc64.exe -w all`. The
product CLI suite and all 84 recurring-rule location checks pass. Strict
self-lint over the six changed FreeBASIC source/fixture files reported zero
errors and 100 warnings, including existing whole-file/isolated-include and
intentional safe-fixture findings; none were at the new helpers. The changed
positive fixture itself reports zero warnings. The candidate is built with
`C:\FreeBASIC\fbc64.exe` 1.20.4-1
and uses FBC 1.20.4-2 for semantic evidence; the installed
`C:\fblint\fb_linter.exe` remains unchanged. The inventory then had 779
assessed entries and 2,314 still unreviewed (501 not applicable, 68 deferred,
208 partial, and 2 mapped). No FBC source or binaries were changed.

## 2026-09-28: Close Pylint's structural-pattern error family

Reviewed Pylint E1901 through E1904 against the upstream message references:
[`bare-name-capture-pattern`](https://pylint.pycqa.org/en/latest/user_guide/messages/error/bare-name-capture-pattern.html),
[`invalid-match-args-definition`](https://pylint.pycqa.org/en/latest/user_guide/messages/error/invalid-match-args-definition.html),
[`too-many-positional-sub-patterns`](https://pylint.pycqa.org/en/latest/user_guide/messages/error/too-many-positional-sub-patterns.html),
and [`multiple-class-sub-patterns`](https://pylint.pycqa.org/en/latest/user_guide/messages/error/multiple-class-sub-patterns.html).
They diagnose Python structural `match` syntax: a bare capture that shadows
later cases, invalid `__match_args__`, too many positional class sub-patterns,
and duplicate attribute sub-patterns. FreeBASIC `SELECT CASE` does not bind
names or destructure UDTs by class attributes, so none has a language-equivalent
construct worth linting. All four rows are now `not applicable` with
rule-specific rationales.

This batch reduces unreviewed inventory entries from 2,314 to 2,310. The
inventory now has 783 assessed entries (505 not applicable, 68 deferred, 208
partial, and 2 mapped). No FBC source or binaries were changed.

## 2026-09-28: Audit Pylint's early syntax and basic-error entries

Reviewed 20 Pylint error entries from E0001 through E0119. The four Pylint
configuration diagnostics (E0013-E0015) do not analyze FreeBASIC source.
Python-only cases include generator yields, starred unpacking, Python's
global/nonlocal declarations, the reversed-sequence special-method protocol,
and str.format() method placement. The remaining syntax or declaration errors
are rejected by FBC or have different FreeBASIC overload/constructor
semantics, so duplicating them in FBLint would not add an independent quality
check.

One apparent cross-language match needs an explicit note: FreeBASIC does have
abstract member procedures, but FBC enforces that a type with unimplemented
abstract members cannot be instantiated. Pylint E0110 specifically diagnoses
Python ABC metaclass behavior, so it does not justify a duplicate FBLint rule.
The [FreeBASIC ABSTRACT reference](https://www.freebasic.net/wiki/KeyPgAbstract)
documents that compiler-enforced constraint.

All 20 entries are now classified as not applicable, with individual reasons
in the inventory. Upstream definitions were checked against Pylint's current
[message overview](https://pylint.pycqa.org/en/latest/user_guide/messages/messages_overview.html)
and the linked per-message documentation. At that audit checkpoint the
inventory had 803 assessed entries and 2,290 unreviewed: 525 not applicable,
68 deferred, 208 partial, and 2 mapped. That pass changed no FBLint code, FBC
source, or FBC binaries.

## 2026-09-28: Make FBL-NUM-009 compiler-backed

The previous `FBL-NUM-009` scanned decimal digit sequences only when nearby
identifier text contained words such as `THRESHOLD`, `LIMIT`, or `OFFSET`. It
also had name-specific exemptions for drawing helpers. Those clues did not
establish that a literal was a comparison value, and common threshold names
could determine the result.

That path is removed. The opt-in rule now requires complete FBC 1.20.4 schema-12
expression facts, an exact built-in comparison node, one direct integer literal
with magnitude above four, and a compiler-confirmed simple integer operand on
the other side. Either operand order is supported, including decimal, signed,
hexadecimal, binary, and octal literals. Names such as `THRESHOLD` no longer
affect whether a result is reported; the compiler-resolved types and operator
do. Named constants, values zero through four, non-comparison literals,
floating and string values, overloaded comparisons, complex opposite
operands, continued lines, and compiler-less runs remain quiet.

This is a deliberate partial mapping, not a claim to reproduce the upstream
rules in full. Pylint's optional R2004 checker and Ruff's PLR2004 both identify
unnamed values in comparisons; Ruff also exposes configurable allowed value
types. Clang-Tidy's `readability-magic-numbers` covers literals beyond
comparisons and supports configurable ignored values. FBL-NUM-009 therefore
does not yet match their complete value/type/configuration behavior. The four
inventory rows for Pylint R2004, Ruff PLR2004, Clang-Tidy's readability rule,
and its cppcoreguidelines alias now record this limited relationship as
partial. Sources: [Pylint R2004](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/magic-value-comparison.html),
[Ruff PLR2004](https://docs.astral.sh/ruff/rules/magic-value-comparison/),
[Clang-Tidy readability-magic-numbers](https://clang.llvm.org/extra/clang-tidy/checks/readability/magic-numbers.html).

Regression coverage now checks direct and reversed comparisons, signed and
hexadecimal/binary/octal spellings, named constants, the small-value allowance,
exact diagnostic columns, and quiet compiler-less execution. A comparison
nested under `OrElse` is intentionally not reported because FBC supplies the
outer logical span without separate source spans for its comparison children.
The inventory now has 808 assessed entries and 2,285 unreviewed: 525 not
applicable, 68 deferred, 213 partial, and 2 mapped.

## 2026-09-28: Implement the same inline If/Else body check

The registered `FBL-BOOL-009` check was a dead stub: it only recognized the
literal marker `SAME_BRANCH_BODY`. It now parses the `Then` and `Else` keywords
outside strings and comments, balances nested delimiters, rejects colon-chained
multi-statement bodies, and reports only when both one-statement source slices
are exactly equal after trimming. This deliberately conservative subset avoids
mistaking different string literals for equal code and stays quiet when nested
control flow obscures which `Else` belongs to the outer condition. Multi-line
block comparison and equivalence that requires case/whitespace normalization
remain unimplemented. Clang-Tidy's bugprone-branch-clone has the same inline
If/Else subset, but its documented scope also includes repeated ElseIf/switch
branches and conditional expressions, which this implementation does not
cover.

Regression tests cover identical assignments and calls, `Else` and `:` inside
string literals, different string values, colon-separated statements, and a
trailing comment. The Clippy `if_same_then_else` and clang-tidy
`bugprone-branch-clone` entries are partial mappings, not full implementations.

Clippy's `needless_else` also has an existing partial match: `FBL-CF-009`
reports empty multiline `Else` bodies, including bodies containing only
comments. Its branch tracker does not cover inline or continued structures or
compiler and macro expansions. The regression suite already checks the empty
comment-only branch and verifies that non-empty, disabled-preprocessor, and
legacy QB cases stay quiet. Sources: [Clippy if_same_then_else](https://rust-lang.github.io/rust-clippy/stable/index.html#if_same_then_else),
[Clippy needless_else](https://rust-lang.github.io/rust-clippy/stable/index.html#needless_else),
[clang-tidy bugprone-branch-clone](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/branch-clone.html).

The candidate passed the proposed-rule regression suite and the product CLI
suite. The new FreeBASIC fixture compiled with `fbc.exe -w all`. Strict
no-semantic self-lint reported zero errors and 18 warnings in the existing
source; none were on the changed rule or fixture lines.

The inventory now has 809 assessed entries and 2,284 unreviewed: 525 not
applicable, 67 deferred, 215 partial, and 2 mapped. No FBC source or binaries
were changed.

## 2026-09-28: Review Clippy's remaining needless checks

Reviewed all 34 `needless_*` entries in Clippy's stable catalog. Seven already
had dispositions and were retained. Of the 27 remaining entries, 22 are now
not applicable because they require Rust-only syntax or standard APIs such as
borrow patterns, iterator adapters, lifetime annotations, `Option`/`Result`,
postfix `?`, raw string hashes, or Rustdoc's doctest wrapper.

At the time of this review, five entries remained deferred because they had
plausible FreeBASIC analogues but needed semantic evidence FBLint did not yet
establish: `needless_bitwise_bool`,
`needless_late_init`, `needless_pass_by_value`, `needless_range_loop`, and
`needless_type_cast`. The review also confirmed that the then-current
`FBL-NUM-007` `BOOL`/operator-text heuristic was not sufficient to count as
coverage for `needless_bitwise_bool`: a replacement must prove Boolean operands and ensure
that switching from eager to short-circuit evaluation cannot skip required
right-side effects. The full list and individual FreeBASIC rationales are in
the inventory. Sources: [Clippy stable lint index](https://rust-lang.github.io/rust-clippy/stable/index.html),
[needless_bitwise_bool](https://rust-lang.github.io/rust-clippy/stable/index.html#needless_bitwise_bool),
[needless_late_init](https://rust-lang.github.io/rust-clippy/stable/index.html#needless_late_init),
[needless_range_loop](https://rust-lang.github.io/rust-clippy/stable/index.html#needless_range_loop),
[needless_type_cast](https://rust-lang.github.io/rust-clippy/stable/index.html#needless_type_cast).

The Clippy `needless_*` family now has no unreviewed entries. The inventory
has 836 assessed entries and 2,257 unreviewed: 547 not applicable, 71
deferred, 216 partial, and 2 mapped. No FBC source or binaries were changed.

## 2026-09-28: Implement a semantic subset of Clippy needless_bitwise_bool

Replaced the `BOOL`/operator-text guess in `FBL-NUM-007` with evidence from
FBC 1.20.4 schema-12 expression, binding, and symbol records. A report now
requires an exact physical built-in Boolean `And` or `Or` AST span, a
compiler-confirmed Boolean result, and two simple source identifiers whose
compiler-bound symbols are Boolean automatic locals, `ByVal` parameter
aliases, or constants. The right-operand restriction means switching to
`AndAlso`/`OrElse` cannot skip a call, comparison, member/array access, or
ByRef/global/Static read with uncertain behavior. The left operand is also
restricted to a direct safe identifier because FBC's expression records do
not expose child expression nodes for this source span. `Xor`, `Eqv`, and
`Imp` have no short-circuit counterpart and are not checked. Continued,
non-ASCII, macro/preprocessor, assembly, ambiguous, or compiler-less cases
stay quiet. This is partial coverage, not a general purity analysis or an
automatic rewrite.

Regression coverage checks positive assignment and condition cases for
`And`/`Or` using locals, `ByVal` parameters, and constants, plus quiet
short-circuit forms, function calls, comparisons, module-level variables,
`ByRef` parameters, integer bitwise operations, and compiler-less execution.
The focused test reports exactly six expected findings. The candidate passed
the proposed-rule and product CLI suites; the fixture compiled with FBC
1.20.4-2 and `-w all`. The candidate was built with
`C:\FreeBASIC\fbc64.exe` 1.20.4-1. No FBC source or binary was changed.

Clippy's `needless_bitwise_bool` row is now `partial`. The inventory remains
at 836 assessed entries and 2,257 unreviewed: 547 not applicable, 71 deferred,
216 partial, and 2 mapped.

## 2026-09-28: Review Ruff's annotation rules

Reviewed all 11 Ruff `ANN` entries. `ANN201`, `ANN202`, `ANN204`, `ANN205`,
and `ANN206` are partial mappings to the existing opt-in `FBL-DECL-020`, which
checks a narrow legacy-dialect subset of implicit FreeBASIC function result
types. It does not infer public/private API policy and does not cover modern
`fb` procedures or methods. `ANN001` remains deferred: legacy FreeBASIC can
resolve omitted parameter types from dialect defaults, but current compiler
facts do not say whether a resolved parameter type was written explicitly.
`ANN401` is also deferred because `ANY PTR` weakens pointee-type checking but
is valid for C ABI and generic-memory interfaces; a useful FreeBASIC rule
needs narrow semantic scope and deliberate low-level exceptions.

`ANN002` and `ANN003` do not transfer to FreeBASIC's unnamed variadic
ellipsis, which is not Python's separately typed `*args` and `**kwargs`.
`ANN101` and `ANN102` are not active upstream checks: Ruff removed them in
0.8, noting that receiver types can be inferred. FreeBASIC methods likewise
do not declare Python-style `self` or `cls` parameters. The review used Ruff's
[argument annotation rules](https://docs.astral.sh/ruff/rules/missing-type-function-argument/),
[return annotation rules](https://docs.astral.sh/ruff/rules/missing-return-type-undocumented-public-function/),
[historically removed receiver rules](https://docs.astral.sh/ruff/rules/missing-type-self/),
and [Any-type rule](https://docs.astral.sh/ruff/rules/any-type/), plus the
FreeBASIC 1.20.4 manual and parser for variadic syntax.

The Ruff `ANN` family is now fully dispositioned. The inventory has 847
assessed entries and 2,246 unreviewed: 551 not applicable, 73 deferred, 221
partial, and 2 mapped. No linter executable or FBC source or binary was
changed in this review.

## 2026-09-28: Implement the semantic portion of Ruff ANN401

The deferred `ANN401` disposition now has a conservative FreeBASIC analogue,
`FBL-API-006`. With FBC 1.20.4 schema-12 semantic facts, it reports direct
scalar `ANY PTR` parameters and function results on implementation-owned
procedures, including typedef aliases. It excludes array descriptors, nested
callback formals, declaration-only signatures, `Extern`/`Export` ABI
boundaries, incomplete compiler facts, and compiler-less runs. It is opt-in
and advisory; generic pointers are not presumed to be defects.

Regression coverage verifies exactly five positive procedure findings,
including a procedure with two pointer parameters and a pointer result whose
single finding reports a total of three untyped pointers. Typed pointers,
local variables, arrays, nested callbacks, prototype-only declarations,
externals, exports, the default profile, and compiler-less runs remain quiet.
The fixture compiles with FBC 1.20.4-2 and `-w all`. The candidate was built
with `C:\FreeBASIC\fbc64.exe` 1.20.4-1. Proposed-rule, product CLI, recurring
rule, and safe-fix regression suites pass. The installed FBLint executable
was not replaced, and no FBC source or binary was changed.

The Ruff `ANN` family remains fully dispositioned. The inventory now has 847
assessed entries and 2,246 unreviewed: 551 not applicable, 72 deferred, 222
partial, and 2 mapped.

## 2026-09-28: Review and map Ruff's ambiguous-name rules

Reviewed Ruff `E741`, `E742`, and `E743` independently against their live
rule descriptions. They check variable, class, and function names respectively,
so the FreeBASIC analogues are separate opt-in rules: `FBL-NAME-001` for
compiler-bound variables, constants, and parameters; `FBL-NAME-002` for UDT
and class declarations; and `FBL-NAME-003` for Sub and Function declarations.
FBC 1.20.4 schema-12 binding spans and symbol classes decide what was declared;
the implementation does not scan identifier spellings heuristically.

The rules report only exact one-character `I`, `L`, or `O` declarations.
FreeBASIC names are case-insensitive, so Ruff's capitalization alternatives
do not transfer; the diagnostic recommends a descriptive identifier. Fields,
namespaces, enum members, and type aliases are excluded rather than folded into
the nearest-looking upstream category. Each rule is opt-in via the style
profile or explicit selection, and incomplete or compiler-less semantic runs
stay quiet.

Regression coverage checks lower- and upper-case ambiguous variables,
constants, parameters, a Sub, a Function, a UDT, and an `Extends` class. It
keeps a namespace, field, type alias, comments, and string contents quiet. The
strict default and `--no-semantic` paths emit none of these diagnostics. The
focused fixture compiles with FBC 1.20.4-2 and `-w all`; proposed-rule,
product-CLI, recurring-rule, and safe-fix suites pass. The candidate was built
with `C:\FreeBASIC\fbc64.exe` 1.20.4-1. The installed FBLint executable and
FBC source/binary were not changed.

At this point, the Ruff `ANN` and ambiguous-name entries were dispositioned.
The inventory had 850 assessed entries and 2,243 unreviewed: 551 not
applicable, 72 deferred, 225 partial, and 2 mapped.

## 2026-09-28: Review the remaining Ruff E rules

Reviewed the 56 still-unreviewed entries in Ruff's 60-rule `E` family. The
three ambiguous-name checks are recorded above; `E712` already partially maps
to `FBL-BOOL-014`. Six more partial mappings use existing FreeBASIC style
checks: `E101` to `FBL009` for mixed indentation, `E111` to configurable
`FBL015` indentation width, `E113` and `E117` to the narrower nested-block
indentation check `FBL016`, `E231` to `FBL019` for missing whitespace after a
comma in parentheses, and `E501` to configurable `FBL002` line length. These
are partial mappings, not claims of identical Python and FreeBASIC grammar.

Twenty-four rules are deferred as potentially useful FreeBASIC style checks:
whitespace around calls/operators/keywords, exact comma spacing, inline
comment spacing, blank-line conventions, and statement density after FreeBASIC
colon separators. They need a compiler-aware token pass that distinguishes
overloaded operators, continuations, identifiers, strings, and comment forms.
In particular, `FBL019` accepts a tab or multiple spaces after a comma, so it
does not implement Ruff's one-space or no-tab conventions.

The other 26 rules are not applicable as written. They depend on Python's
indentation-defined suites, decorators, import statements, bracket syntax,
keyword-argument punctuation, `None` and identity tests, membership operators,
exception handling, lambdas, or semicolon/backslash syntax. Ruff's input-file
errors belong to FBLint's input layer, and FBC remains the source of truth for
FreeBASIC syntax errors. The review checked Ruff's [indentation rules](https://docs.astral.sh/ruff/rules/indentation-with-invalid-multiple/),
[whitespace rules](https://docs.astral.sh/ruff/rules/missing-whitespace/),
[line-length rule](https://docs.astral.sh/ruff/rules/line-too-long/), and
[syntax-error rule](https://docs.astral.sh/ruff/rules/syntax-error/), alongside
the existing FBLint style implementations.

All 60 Ruff `E` entries are now dispositioned: 10 partial, 24 deferred, and
26 not applicable. The full inventory has 906 assessed entries and 2,187
unreviewed: 577 not applicable, 96 deferred, 231 partial, and 2 mapped. Ruff
has 744 unreviewed entries remaining; the other upstream catalogs still need
their broader reviews.

## 2026-09-28: Review the remaining Ruff F rules

Reviewed the 40 unreviewed entries in Ruff's `F` family against the current
rule descriptions. With the three existing partial mappings (`F821`, `F823`,
and `F841`), all 43 entries are now dispositioned: 8 deferred and 32 not
applicable among this batch.

The deferred entries identify two concrete FreeBASIC areas for follow-up.
`F401` checks unused imports, but FreeBASIC includes are textual and can
provide declarations, macros, or initialization code; `Using Namespace` is a
closer name-lookup analogue but removing one can change lookup or ambiguity.
Fblint has no tested compiler-backed analysis of those directives and their
resolved references. The format-string checks (`F501`, `F505`, `F507`,
`F509`, `F521`, `F523`, and `F524`) have a more direct possible counterpart:
FreeBASIC `Print Using` and vbcompat `Format` consume FreeBASIC-specific masks
and expressions. Their mask markers, escaping, expression consumption, and
possible repeated-mask behavior differ from Python's `%` and `str.format`
grammars. A future FBL-FMT implementation should begin with compiler-confirmed
format uses and static masks, then test the exact runtime behavior before
reporting malformed markers or argument-count mismatches. No new format rule
is claimed or implemented in this audit batch.

The other entries are not applicable as written: import-star and future-import
forms, Python mapping/tuple formatting operands, f-strings, dictionary and
destructuring literals, tuple truthiness, Python identity comparisons, Python
2 print syntax, generators, typed-except ordering, string annotations,
`__all__`, and `NotImplemented` exceptions do not have corresponding
FreeBASIC constructs. Ruff's loop-context and return-context checks also
duplicate conditions that FBC diagnoses as invalid FreeBASIC syntax. In
particular, FreeBASIC `Is` performs RTTI compatibility checks for
`Object`-derived types, not Python object identity; duplicate variable
declarations are compiler errors while overloads are legal.

This review checked Ruff's [Pyflakes rules](https://docs.astral.sh/ruff/rules/),
including [unused imports](https://docs.astral.sh/ruff/rules/unused-import/),
[printf-style format strings](https://docs.astral.sh/ruff/rules/percent-format-invalid-format/),
[str.format masks](https://docs.astral.sh/ruff/rules/string-dot-format-invalid-format/),
[loop context](https://docs.astral.sh/ruff/rules/break-outside-loop/), and
[identity comparisons](https://docs.astral.sh/ruff/rules/is-literal/), alongside
the [FreeBASIC Print Using](https://freebasic.net/wiki/KeyPgPrintusing),
[Format](https://freebasic.net/wiki/KeyPgFormat), and
[Is operator](https://freebasic.net/wiki/KeyPgOpIs) documentation.

The refreshed 2026-09-28 inventory has 946 assessed entries and 2,147
unreviewed: 609 not applicable, 103 deferred, 232 partial, and 2 mapped.
Ruff has 704 unreviewed entries remaining. The other upstream catalogs still
need their broader reviews.

## 2026-09-28: Implement a narrow `deref_addrof` analogue

Clippy's [`deref_addrof`](https://rust-lang.github.io/rust-clippy/stable/index.html#deref_addrof)
identifies a dereference immediately cancelling an address-of operation. Added
`FBL-PTR-031` for FreeBASIC's exact `*(@identifier)` form, including horizontal
whitespace between its tokens. A finding requires FBC 1.20.4 schema-12 semantic
output to be authoritative and complete, an exact expression span, a unique
binding for the inner identifier, compiler symbol attributes confirming a
variable, and matching built-in numeric types on both sides. String/comment
lookalikes, pointer variables, array elements, fields, constants, and other
types do not match. Ambiguous or missing semantic facts, conditional or macro
source, continuations, colon-separated lines, inline assembly, and
compiler-less runs are skipped. The current implementation also skips a
`ByRef` parameter form when FBC retains a dereference node rather than lowering
the full span to the same variable node.

The fixture covers local assignment and `Print` expressions with compact and
spaced syntax, plus quiet pointer, array, field, string, and comment cases. It
compiles and runs with FBC 1.20.4-2. The proposed-rule suite requires exactly
three findings with semantic analysis and none with `--no-semantic`. This is a
partial mapping: it does not reproduce Rust's broader `Deref`/borrow cases, and
does not claim the equivalent applies to every FreeBASIC type. FBLint was built
as a temporary candidate with the existing `fbc64.exe`; neither the installed
linter nor FBC was replaced or modified.

[performance-inefficient-string-concatenation]: https://clang.llvm.org/extra/clang-tidy/checks/performance/inefficient-string-concatenation.html
[string_add]: https://rust-lang.github.io/rust-clippy/stable/index.html#string_add
[string_add_assign]: https://rust-lang.github.io/rust-clippy/stable/index.html#string_add_assign
[format_push_string]: https://rust-lang.github.io/rust-clippy/stable/index.html#format_push_string
[string_extend_chars]: https://rust-lang.github.io/rust-clippy/stable/index.html#string_extend_chars
[FURB113]: https://docs.astral.sh/ruff/rules/repeated-append/
[invisible_characters]: https://rust-lang.github.io/rust-clippy/stable/index.html#invisible_characters
[len_zero]: https://rust-lang.github.io/rust-clippy/stable/index.html#len_zero
[manual_str_repeat]: https://rust-lang.github.io/rust-clippy/stable/index.html#manual_str_repeat
[non_ascii_literal]: https://rust-lang.github.io/rust-clippy/stable/index.html#non_ascii_literal
[unicode_not_nfc]: https://rust-lang.github.io/rust-clippy/stable/index.html#unicode_not_nfc
[manual_c_str_literals]: https://rust-lang.github.io/rust-clippy/stable/index.html#manual_c_str_literals
[string_from_utf8_as_bytes]: https://rust-lang.github.io/rust-clippy/stable/index.html#string_from_utf8_as_bytes
[string_lit_as_bytes]: https://rust-lang.github.io/rust-clippy/stable/index.html#string_lit_as_bytes
[string_lit_chars_any]: https://rust-lang.github.io/rust-clippy/stable/index.html#string_lit_chars_any
[string_slice]: https://rust-lang.github.io/rust-clippy/stable/index.html#string_slice
[sliced_string_as_bytes]: https://rust-lang.github.io/rust-clippy/stable/index.html#sliced_string_as_bytes
[strlen_on_c_strings]: https://rust-lang.github.io/rust-clippy/stable/index.html#strlen_on_c_strings
[transmute_bytes_to_str]: https://rust-lang.github.io/rust-clippy/stable/index.html#transmute_bytes_to_str
[str_to_string]: https://rust-lang.github.io/rust-clippy/stable/index.html#str_to_string
[string_to_string]: https://rust-lang.github.io/rust-clippy/stable/index.html#string_to_string

[DJ001]: https://docs.astral.sh/ruff/rules/django-nullable-model-string-field/
[PYI053]: https://docs.astral.sh/ruff/rules/string-or-bytes-too-long/
[nonminimal_bool]: https://rust-lang.github.io/rust-clippy/stable/index.html#nonminimal_bool
[R1726]: https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/simplifiable-condition.html

## 2026-09-28: Implement a narrow Clippy `ineffective_bit_mask` analogue

Added `FBL-NUM-035` alongside the existing constant-result `FBL-NUM-019`.
This reports a distinct case: for a built-in integer comparison against a
positive power-of-two boundary, a nonzero `Or`/`Xor` mask strictly below that
boundary cannot change which side of it the value occupies. Unsigned types are
safe across their full range; signed types are accepted only when the compiler
confirms their width and the boundary does not exceed the sign bit. This
covers Clippy's `x | 2 > 3` and `x ^ 1 < 4` forms and their complementary
`<=`/`>=` relations.

The implementation requires authoritative compiler AST spans for both the
comparison and bitwise operator. It accepts only direct nonnegative literals
and skips zero masks, `And`, named or computed values, negative or out-of-range
literals, overloaded operators, reversed comparisons, non-power-of-two
boundaries, continuations, and compiler-less analysis. Regression coverage
requires exactly six findings across unsigned and signed forms, rejects the
nearby false-positive cases, and requires no finding without semantic analysis.
The fixture compiles with `fbc64.exe -w all`; the proposed-rule suite passed on
a temporary candidate built with the existing `fbc64.exe`. Neither the
installed FBLint executable nor FBC was replaced or modified.

This mapping is partial. It does not model all Rust integer widths, operand
orders, const expressions, or every case Clippy recognizes.

## 2026-09-28: Review adjacent Clippy numeric and output entries

`excessive_precision` now maps partially to the existing `FBL-NUM-023`, which
proves lost integer precision for direct whole-number floating literals
assigned to compiler-resolved `Single`/`Double` variables. Clippy also handles
fractional and exponent-form literals by comparing the literal's digit count
with the compiler-selected float's formatted value, and exempts some long
constants. Extending FBL-NUM-023 to those cases needs reliable target-float
round-trip evidence; a digit-count-only heuristic would misclassify literals.
The current implementation therefore keeps its narrower whole-number scope.
See Clippy's [`excessive_precision` source](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/float_literal.rs)
and [`excessive_precision` rule](https://rust-lang.github.io/rust-clippy/stable/index.html#excessive_precision).

`duration_suboptimal_units` is not applicable because it operates on typed
`std::time::Duration` constructors and named units. FreeBASIC time APIs accept
raw numbers instead; [`Sleep`](https://www.freebasic.net/wiki/KeypgSleep)
uses milliseconds in fb/fblite and seconds in qb mode, so the API call and
dialect determine the unit rather than a duration value's type.
`print_literal` is also not applicable: Rust's rule removes literal arguments
from format macros, whereas FreeBASIC [`Print`](https://www.freebasic.net/wiki/KeyPgPrint)
directly accepts expression-list values and [`Print Using`](https://www.freebasic.net/wiki/KeyPgPrintusing)
uses a separate format-mask grammar.

These dispositions bring the inventory to 950 assessed entries and 2,143
unreviewed: 611 not applicable, 103 deferred, 234 partial, and 2 mapped.
Clippy has 638 unreviewed entries left.

## 2026-09-28: Review Clippy duration and print checks

Added `FBL-IO-019` for a direct, standalone `Print ""` or `? ""` statement.
An empty String adds no text, and `Print` by itself emits the same newline.
The exact source form is enough to prove that statement; file/printer output,
`Print Using`, suppressed newlines, added expressions, inline conditions,
colon-separated statements, continuations, and non-ASCII lines are excluded.
The regression fixture exercises those boundaries with and without semantic
analysis. It compiled with `fbc64.exe -w all`; the proposed-rule suite and
product CLI suite passed on the temporary candidate. The default strict
profile also reports exactly the two intended findings. Self-linting the four
changed FreeBASIC files reported zero errors and 66 warnings, including the
pre-existing large-dispatcher complexity warnings. The installed linter was
not replaced.

`print_in_format_impl` is deferred. FreeBASIC `Operator Cast() As String` can
serve a formatting role, but an implementation must resolve that exact
compiler method and identify its console-output statements without confusing
unrelated `Print` calls. The `print_stdout` and `print_stderr` entries are also
deferred because they are opt-in policies; a useful FreeBASIC version needs an
explicit configuration contract and reliable output-stream evidence rather
than a text match.

`duration_subsec` is not applicable because FreeBASIC has no standard
`Duration` value with subsecond member methods. `print_with_newline` is not
applicable because FreeBASIC `Print` already appends a dialect/platform
newline by default; there is no Rust `print!`/`println!` pair to substitute.
These entries were checked against the official Clippy [`print`](https://rust-lang.github.io/rust-clippy/stable/index.html#print_stdout),
[`println_empty_string`](https://rust-lang.github.io/rust-clippy/stable/index.html#println_empty_string),
[`print_with_newline`](https://rust-lang.github.io/rust-clippy/stable/index.html#print_with_newline),
and [`duration_subsec`](https://rust-lang.github.io/rust-clippy/stable/index.html#duration_subsec)
descriptions. FreeBASIC's [`Print`](https://www.freebasic.net/wiki/KeyPgPrint)
documentation confirms the expression-list and newline behavior.

The inventory now has 956 assessed entries and 2,137 unreviewed: 613 not
applicable, 106 deferred, 235 partial, and 2 mapped. Clippy has 632 unreviewed
entries remaining.

## 2026-09-28: Close Clippy's deprecated no-op subgroup

Reviewed all 15 still-unreviewed Clippy entries whose catalog metadata marks
them `deprecated`, gives them lint level `none`, and states that they do
nothing: `extend_from_slice`, `from_iter_instead_of_collect`,
`match_on_vec_items`, `misaligned_transmute`, `option_map_or_err_ok`,
`pub_enum_variant_names`, `range_step_by_zero`, `regex_macro`,
`replace_consts`, `should_assert_eq`, `unsafe_vector_initialization`,
`unstable_as_mut_slice`, `unstable_as_slice`, `unused_collect`, and
`wrong_pub_self_convention`. These are `not applicable` because there is no
active diagnostic behavior to reproduce. They remain in the inventory, and
the generator only applies this classification when the upstream group,
level, and description all still match the no-op metadata. See the [official
Clippy catalog](https://rust-lang.github.io/rust-clippy/stable/index.html).

This adds 15 assessed entries without changing Fblint's rules. The inventory
now has 971 assessed entries and 2,122 unreviewed: 628 not applicable, 106
deferred, 235 partial, and 2 mapped. Clippy has 617 unreviewed entries left.

## 2026-09-28: Add a semantic subset of Clippy `while_float`

Clippy's nursery-level `while_float` checks `while` conditions that compare
floating-point values; its documented concern is accumulated rounding error
when those values are incremented. Added opt-in `FBL-LOOP-016` for compiler-
confirmed floating comparisons in simple FreeBASIC `While`, `Do While`/`Until`,
and `Loop While`/`Until` headers. It requires complete FBC schema-12 expression
spans, an exact built-in comparison operator, and a `Single`/`Double` operand
confirmed by an exact typed span or a direct floating literal. The FreeBASIC
sidecar does not provide loop control flow, so the rule does not claim to
identify progress, increments, or nontermination. Continued, colon-separated,
non-ASCII, incomplete, ambiguous, and compiler-less inputs are skipped. The
upstream entry is therefore recorded as partial, and the rule remains opt-in.
See the [official Clippy description](https://rust-lang.github.io/rust-clippy/stable/index.html#while_float).

The first full proposed-rule run exposed that `FBL-NUM-013` was requiring its
comparison span's result type to be Boolean. FreeBASIC comparison expressions
can instead produce integer truth values. The check now relies on the exact
compiler-bound equality/inequality operator, restoring the existing nine
variable and literal cases without weakening operand-type checks.

The unsafe loop fixture reports the five intended comparisons; the safe
fixture, default strict profile, and compiler-less mode remain quiet. The full
proposed-rule regression suite passes using an FBLint candidate built with
`fbc64.exe` 1.20.4-1 and semantic analysis from `fbc.exe` 1.20.4-2. The inventory
now has 972 assessed entries and 2,121 unreviewed: 628 not applicable, 106
deferred, 236 partial, and 2 mapped. Clippy has 616 unreviewed entries left.
The verified candidate is installed as `C:\fblint\fb_linter.exe` with ruleset
`2026.09.99` (SHA-256
`CC0795534DF287C7B0D6116D4E6A30F9B02C58AD87063D3166F212425C0B4C39`); the
previous executable was preserved as a local rollback copy.

## 2026-09-28: Audit Clippy's unreviewed performance subgroup

Reviewed all 30 previously unreviewed Clippy `perf` entries against the
[official Clippy catalog](https://rust-lang.github.io/rust-clippy/stable/index.html).
Twenty-five are not applicable because they depend on Rust-only standard
library abstractions absent from FreeBASIC: `double_ended_iterator_last`,
`drain_collect`, `expect_fun_call`, `extend_with_drain`,
`format_in_format_args`, `iter_overeager_cloned`, `large_enum_variant`,
`manual_clear`, `manual_contains`, `manual_ignore_case_cmp`, `manual_retain`,
`manual_try_fold`, `map_entry`, `missing_const_for_thread_local`,
`readonly_write_lock`, `redundant_iter_cloned`, `regex_creation_in_loops`,
`result_large_err`, `to_string_in_format_args`, `unbuffered_bytes`,
`unnecessary_to_owned`, `useless_borrows_in_formatting`, `useless_vec`,
`vec_init_then_push`, and `waker_clone_wake`. The judgment is about the exact
upstream operation, not superficial name resemblance: for example, Rust
`Enum` variants carry payloads unlike FreeBASIC `Enum`, and FreeBASIC `UCase`
returns a converted copy rather than providing Clippy's allocation-free
ASCII comparison. FreeBASIC's [`UCase`](https://www.freebasic.net/wiki/wikka.php?wakka=KeyPgUcase)
documentation distinguishes locale conversion from ASCII-only mode.

Five potentially useful checks remain deferred rather than being dismissed:
`large_const_arrays` needs target/compiler code-generation evidence about
FreeBASIC `Const` array storage; `manual_memcpy` needs proof of element layout,
range, byte count, and non-overlap before recommending
[`fb_MemCopy`](https://www.freebasic.net/wiki/KeyPgFBMemcopy); and
`redundant_allocation` / `replace_box` need lifetime, escape, and alias facts
not currently exported by the semantic model. FreeBASIC
[`ReDim`](https://www.freebasic.net/wiki/KeyPgRedim) zero-initializes built-in
numeric arrays, so `slow_vector_initialization` is a plausible adjacent check,
but a safe finding still needs whole-loop and visibility evidence absent from
the current sidecar. No weak text-pattern versions were added.

The inventory generator records these 30 decisions. It also refreshed the
existing `println_empty_string` rationale without changing that rule's partial
mapping. The inventory now has 1,002 assessed entries and 2,091 unreviewed:
653 not applicable, 111 deferred, 236 partial, and 2 mapped. Clippy has 586
unreviewed entries left; Rubberduck remains fully dispositioned at 121 of 121.

## 2026-09-28: Replace the literal loop sentinel with a semantic subset

Retired `FBL-LOOP-006`. Its implementation recognized only the exact headers
`DO WHILE STATIC_CONDITION`, `DO WHILE TRUE`, and `WHILE TRUE`, then claimed
that the loop had no progress. It did not inspect the body, condition-variable
writes, aliases, calls, or exit paths, and no regression fixture asserted its
behavior. The literal sentinel was not a defensible general diagnostic.

Added opt-in `FBL-LOOP-017` as a narrow compiler-backed partial analogue of
Clippy `while_immutable_condition`. It accepts a single bare local Boolean in
a single-line `While`, `Do While`/`Until`, or `Loop While`/`Until` condition
only when FBC 1.20.4 schema-12 symbol facts identify a mutable local and the
complete binding-reference index proves that the condition occurrence is its
only source-bound reference in the analyzed unit. This rules out direct writes,
address-taking, and ByRef argument use of that symbol. Parameters, shared or
static state, ByRef aliases, constants, comparisons, compound expressions,
extra references, non-root references, incomplete sidecars, and compiler-less
runs stay quiet. The message reports the verified lack of other source
references; it does not claim that the loop is infinite or lacks exits.

Reviewed Clippy loop rules that depend on Rust-only iteration/control syntax:
`explicit_iter_loop`, `explicit_into_iter_loop`, `for_unbounded_range`,
`infinite_iter`, `infinite_loop`, `iter_next_loop`,
`manual_while_let_some`, `maybe_infinite_iter`, `while_let_loop`, and
`while_let_on_iterator` are not applicable. Their exact contracts require
Rust's standard `Iterator`/`IntoIterator` or `Option`/`Vec` APIs, open-ended
range syntax, the Rust never type, or pattern-binding `while let`; FreeBASIC
does not provide those corresponding language/library contracts. This does
not dismiss separate FreeBASIC loop checks.

`bugprone-infinite-loop` remains deferred. FBC's sidecar exports symbol,
expression, and source-binding facts but no statement-level read/write roles
or control-flow graph. The new Boolean subset cannot establish arbitrary loop
termination, alias/call effects, or exit-path behavior. These dispositions
are recorded by the inventory generator.

The linter candidate builds with `fbc64.exe -w all`. The focused fixture emits
exactly five `FBL-LOOP-017` findings, while the full proposed-rule regression
suite passes, including its compiler-less quiet check and safe cases. The
fixture also compiles with `fbc64.exe -w all`. Strict self-linting with the
installed FBLint binary of the two large `.bi` modules and fixture returned
no errors. Its 457 warnings are mostly due to analyzing included modules as
standalone files, along with design and policy diagnostics and the fixture's
intentional shared-state case.

The audit now has 1,013 assessed entries and 2,080 unreviewed: 663 not
applicable, 111 deferred, 237 partial, and 2 mapped. Clippy has 575
unreviewed entries; Rubberduck remains complete. The verified candidate is
installed as ruleset `2026.09.100` at `C:\fblint\fb_linter.exe` (SHA-256
`E7F54026E9457609704E0FA3EBB113A4DF7406810ED63E152CC7B24FCBB85230`). The
prior executable is preserved at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.99-rollback-20260928.exe`.

## 2026-09-28: Audit Ruff's remaining bugbear group

Reviewed all 39 unreviewed Ruff bugbear (`B`) entries. Added opt-in
`FBL-STR-016` for Ruff [B005](https://docs.astral.sh/ruff/rules/strip-with-multi-characters/).
It warns only when FBC 1.20.4 schema-12 expression spans resolve a same-line
built-in `Trim`, `LTrim`, or `RTrim` call, including its WString overload, to
the compiler intrinsic and the `Any` set is an ordinary printable-ASCII
literal containing duplicate characters. The check does not infer intent,
which is why it asks for review. Dynamic patterns, escaped or non-ASCII
literals, continued or colon-separated statements, user-defined routines,
incomplete semantic data, and compiler-less runs remain quiet. The positive
fixture covers all three String forms and the WString overload; safe coverage
includes unique sets, exact trimming without `Any`, variable sets, and
comment/string text. Both fixtures compile with FBC 1.20.4.

Mapped Ruff [B011](https://docs.astral.sh/ruff/rules/assert-false/) partially
to existing `FBL-TEST-006` and updated its explanation: a literal assertion
condition has no runtime-dependent value, and FBC omits assertion macros unless
assertions are enabled. The existing rule remains limited to direct supported
`Assert`/`AssertWarn` forms.

Deferred B002 rather than dismissing it. The FBC parser accepts `++value` and
`--value` as nested unary plus/minus operators, not increment/decrement. A
counterpart is plausible, but it must use compiler operator facts and exclude
overloaded UDT operators before matching the spelling.

The remaining 36 entries are not applicable because their exact diagnostics
depend on Python-only environment mappings, callable reflection, mutable
definition-time defaults, dynamic attributes, exception and `finally`
semantics, arbitrary expression statements, decorators, closures, context
managers, set literals, regex APIs, or strict iterable helpers. Each inventory
row records the specific language/API boundary; this does not rule out
separate FreeBASIC-specific rules for similar-looking constructs.

The focused check reports exactly four findings and stays quiet on its safe
fixture and with semantic analysis disabled. The full proposed-rule regression
suite passes. The inventory now has 1,052 assessed entries and 2,041
unreviewed: 699 not applicable, 112 deferred, 239 partial, and 2 mapped.
Clippy has 575 unreviewed entries; Rubberduck remains complete.

The tested candidate is ruleset `2026.09.101` (SHA-256
`B219096AB0AD7375373E4DBF9A666D700A94ADFD4A297F08BB57DDC9F45BA5B9`). The
installed `fb_linter.exe` remains at `2026.09.100` (SHA-256
`E7F54026E9457609704E0FA3EBB113A4DF7406810ED63E152CC7B24FCBB85230`) because
a Linux-target strict lint of `stunts_viewer.bas` was already running against
it. That process was left undisturbed, so promotion is still pending.
The verified `.100` rollback copy is preserved at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.100-rollback-20260928.exe`;
the live executable hash remains unchanged after Windows refused replacement
while the lint process held it open.

## 2026-09-28: Audit Ruff's security rules

Reviewed all 73 Ruff Bandit (`S`) rules. The batch has no remaining unreviewed
rows: 37 are not applicable to FreeBASIC's language/runtime, 31 are deferred
with the missing API or semantic evidence recorded per rule in the inventory,
and five have a partial analogue. The partial mappings are S101 to
FBL-TEST-006, S104 to FBL-SEC-006, S108 to FBL-SEC-003, and S602/S605 to
FBL-SEC-009. They do not claim full Ruff parity.

This pass found that FBL-SEC-006 could not match its intended address literal:
the runner passed `CodeUpper`, which removes string literals before the helper
searched for `0.0.0.0`. It now inspects source call arguments and warns only
for a direct `inet_addr("0.0.0.0")` literal on a line assigning a `sin_addr`
field. Comments, unrelated strings, loopback addresses, and staged variable
values do not match. The latter is a known limitation: it needs cross-statement
data-flow evidence, as shown by the usual FreeBASIC socket pattern of resolving
an address into a variable before assigning the socket field. The positive
and safe fixtures cover these boundaries.

The broad credential-name classifier FBL-SEC-004 was not treated as a hardcoded
password detector: it cannot prove a literal secret or distinguish an
assignment, call argument, or parameter default. Similarly, shell and process
checks were not mapped to unrelated claims merely because their names look
similar. FBL-SEC-002 no longer searches string-stripped code. It inspects only
a direct literal passed to `SHELL`, identifies the first executable token,
and checks absolute-path spelling for Windows and common POSIX targets. Known
shell builtins are excluded. Dynamic commands, shell expansions, ambiguous
escaped backslash paths, and targets without a supported path model are left
unreported. This source-level subset is tested for relative, absolute,
builtin, comment, and dynamic-command boundaries. S607 remains deferred
because Ruff analyzes a process API's executable argument, while FreeBASIC
`SHELL` sends an entire command string to the platform command interpreter;
the two contracts are not equivalent.

The Clippy batch assessed ten previously unreviewed entries. The four
`derivable_impls`/equality/ordering/hash checks concern Rust derive macros and
traits that FreeBASIC does not have, so those exact rules are not applicable.
`disallowed_script_idents` is not applicable because FreeBASIC identifiers
are ASCII-only. `disallowed_fields`, `disallowed_macros`,
`disallowed_methods`, `disallowed_names`, and `disallowed_types` are deferred:
they are configurable project policies, and Fblint currently has no matching
deny-list configuration. These dispositions follow the rules' descriptions
in the [official Clippy catalog](https://rust-lang.github.io/rust-clippy/stable/index.html)
without hardcoding Clippy's project defaults into FreeBASIC lint behavior.

The inventory generator refreshed the upstream catalogs on 2026-09-28. It now
records 1,135 of 3,093 entries assessed and 1,958 still unreviewed: 741 not
applicable, 148 deferred, 244 partial, and 2 mapped. Clippy now has 565
unreviewed entries, down from 575 in the preceding catalog snapshot. The full
audit remains far from complete.

Candidate ruleset `2026.09.107` was built with FBC 1.20.4-1 (Win64), SHA-256
`51758C37CBB55E4F1504B577AE85688335A1B8A9654F75F9FA0367BDFA60BCB3`.
The four new Shell-path and REM-comment fixtures compile with `-w all`.
Focused Windows/Linux runs report exactly two relative literal commands,
covering both `SHELL "..."` and `SHELL("...")`, and ignore target-appropriate
absolute paths, builtins, dynamic expressions, strings, apostrophe comments,
and `REM` comments. The standalone REM fixture also confirms that
FBL-PAIR-006 ignores the comment. The full proposed-rule
suite passes with semantic compiler FBC 1.20.4-2. Strict self-lint returned
zero errors and 15 warnings over the modules and Windows fixtures: the 13
module-level warnings were already present before this change, and the other
two are the expected FBL-SEC-002 findings for the positive statement and
function-call fixtures. The Linux absolute-path fixture linted with zero
warnings under the Linux target.

The verified `2026.09.107` candidate is now installed at
`C:\fblint\fb_linter.exe`; its installed SHA-256 matches the tested candidate.
The previous `2026.09.100` executable was preserved at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.100-before-2026.09.107.exe`
for rollback. Post-install smoke tests confirmed the two relative-command
findings in both target modes, clean absolute-path fixtures, and no Shell
diagnostic on the `REM` comment fixture.

## 2026-09-28: Audit Clippy documentation rules

Reviewed Clippy's eleven documentation-focused entries against the
[official Clippy catalog](https://rust-lang.github.io/rust-clippy/stable/index.html).
Three are not applicable: `doc_include_without_cfg` depends on Rust's
`cfg(doc)` and `include_str!` attributes, while `doc_link_code` and
`doc_link_with_quotes` depend on Rustdoc's symbol-resolved intra-document
links. FreeBASIC comments do not have those compiler or renderer contracts.

The other eight are deferred rather than approximated with line-local pattern
matches. They concern broken Markdown links, hard-line-break style, CommonMark
continuations, code-span conventions, nested link-reference definitions,
list indentation, paragraph punctuation, and GFM footnotes. Fblint currently
does not define which FreeBASIC comment blocks are rendered documentation or
parse a Markdown dialect. The paragraph-punctuation rule is also an opt-in
project style policy, not a generally safe compiler diagnostic. This pass adds
no source rule because the necessary documentation model does not yet exist.

`excessive_nesting` was also reviewed. It is deferred: Clippy counts
compiler-recognized nested scopes and blocks, but Fblint's current semantic
sidecar records expression AST paths rather than statement/block nodes.
FBL111 counts branch complexity, not nesting, so it is not a valid mapping.
Indentation or line-prefix matching would not safely cover the language's
block forms.

The inventory now records 1,147 of 3,093 entries as assessed and 1,946 as
unreviewed: 744 not applicable, 157 deferred, 244 partial, and 2 mapped.
Clippy has 553 unreviewed entries, down from 565. This is measurable progress,
but the upstream audit remains incomplete.

## 2026-09-29: Implement partial Clippy excessive_nesting analogue

FBL114 now provides an opt-in, source-structural analogue for
`excessive_nesting`, independently of FBL111's branch-complexity score.
`--max-nesting` defaults to zero (disabled) and counts supported structured
blocks in routine bodies, including `If`, `For`, `Do`, `While`, `Select Case`,
`With`, `Scope`, and nested single-line `If` bodies. It joins continued headers
and splits colon-separated statements, but does not claim compiler block-AST
equivalence. To avoid judging syntax whose active structure depends on expansion
or alternate branches, it skips routines containing conditional-compilation
directives, known macro invocations, inline assembly, malformed or unclosed
block structure, or nesting beyond its fixed parser bound. Regression tests
cover findings and location, disabled default, within-limit behavior, continued
headers, keyword text in literals, and nested single-line `If` statements.

This changes the Clippy inventory entry to partial under FBL114. The audit
remains at 1,147 of 3,093 assessed, with 1,946 unreviewed: 744 not applicable,
156 deferred, 245 partial, and 2 mapped. The overall upstream audit is still
incomplete.

## 2026-09-29: Add compiler-backed redundant-parentheses check

FBL-STYLE-001 implements a limited FreeBASIC analogue of Clippy's
[`double_parens`](https://rust-lang.github.io/rust-clippy/stable/index.html#double_parens).
FBC's parser returns the enclosed expression from `cParentExpression` rather
than retaining a grouping node, so FBLINT uses complete schema-12 semantic
expression spans and verifies the exact surrounding source punctuation. It
reports same-line expressions enclosed by two parenthesis pairs, including
single-argument calls, while preserving call delimiters in its diagnostic and
offering no automatic rewrite. Compiler-less, incomplete, nonphysical,
multiline, preprocessor, macro, comment-start, and assembly cases are skipped.
Regression tests include a BYREF argument, multiple expressions on one line,
a string literal containing parenthesis text, a single-parenthesis expression,
and a multi-argument call.

The Clippy entry is now partial under FBL-STYLE-001. The audit advances to
1,148 of 3,093 assessed, with 1,945 unreviewed: 744 not applicable,
156 deferred, 246 partial, and 2 mapped. Most upstream entries remain
unreviewed, so this is one bounded addition rather than completion of the
broader audit.

## 2026-09-29: Audit Ruff Boolean simplification rules

Reviewed Ruff `SIM201`, `SIM202`, `SIM208`, `SIM210`, `SIM211`, `SIM220`,
`SIM221`, `SIM222`, `SIM223`, and `SIM300` against the
[official rule pages](https://docs.astral.sh/ruff/rules/). The inventory now
records all ten rather than leaving the related cluster unreviewed.

`SIM201` and `SIM202` are partial under FBL-BOOL-021, which recognizes
compiler-confirmed built-in integer comparisons under `Not` and their inverse
operators. It deliberately excludes overloaded comparisons and unsupported
operand forms.

FBL-BOOL-023 now reports a constant result for built-in `And`/`Or` expressions
when the compiler proves a Boolean result and the expression uses either a
compiler-resolved global Boolean literal with one simple local Boolean
variable, or the same such variable and its `Not` in either order. It excludes
function calls, shared/static/reference/extern variables, numeric operands,
overloaded operators, and `AndAlso`/`OrElse`. Those limits preserve side
effects, aliasing, and short-circuit behavior. The rule is opt-in, uses schema-12
compiler expression and symbol facts, and offers no rewrite. It partially maps
`SIM220` through `SIM223`.

`SIM208` is deferred because FreeBASIC `Not` is bitwise and a safe subset needs
verified nested unary AST structure and operand types. `SIM210` and `SIM211`
were initially deferred because FBL-BOOL-015 is not an expression equivalent;
they were later moved to partial under FBL-BOOL-024 after adding compiler-backed
IIf condition and branch-type checks. `SIM300` is deferred because swapping operands may
change overloaded comparison behavior and no built-in-only style subset is
implemented.

The positive fixture reports nine intended cases. Safe fixtures reject
numeric values, calls, shared/static variables, short-circuit operators, and
compiler-less analysis. The full proposed-rule regression suite passed using
FreeBASIC 1.20.4-2 for semantic analysis. The candidate FBLint executable was
built with the installed `fbc64.exe` 1.20.4-1 because the 1.20.4-2 linker on
this host currently fails on `__iob_func`; no FBC source was changed.

The inventory now records 1,158 of 3,093 entries as assessed and 1,935 as
unreviewed: 744 not applicable, 160 deferred, 252 partial, and 2 mapped. Ruff
has 582 unreviewed entries. This is a ten-entry audit batch, not completion of
the wider review.

## 2026-09-29: Review return and loop-exit rules

Reviewed the Ruff RET family against the
[official rule documentation](https://docs.astral.sh/ruff/rules/) and the
related Clippy entries against the
[official Clippy catalog](https://rust-lang.github.io/rust-clippy/stable/index.html).
Ruff `RET501`, `RET502`, and `RET506` are not applicable: Python's None-valued
returns and `raise` control transfer have no behavior-preserving FreeBASIC
counterpart. `RET503` is partial under FBL-RET-001 because that rule does not
model every branch path. `RET504` is partial under FBL-RET-010. `RET507` and
`RET508` are partial under FBL-CF-010, which now recognizes standalone
`Continue` and `Exit` forms for `For`, `Do`, and `While` before `Else`, subject
to its existing compiler-procedure and source-shape checks. `RET505` remains a
partial FBL-CF-010 mapping with its expanded terminator coverage recorded in
the inventory.

FBL-RET-010 reports only a simple same-typed built-in scalar local whose sole
two compiler-resolved references are the immediately preceding assignment and
the following `Return` of that name in one function. It excludes shared,
static, external, parameter, pointer, UDT, and string storage, other uses,
inline assembly, nonphysical or comment-ambiguous spans, and compiler-less
analysis; it offers no rewrite. The FBC 1.20.4 schema-12 procedure record
provides the result type, while the binding and symbol records prove local
identity and use count. Because the P record omits the ByRef-result attribute,
any `ByRef` token in the procedure header suppresses the check conservatively.
The rule is a narrow analogue, not a general assignment-removal analysis.

Clippy `let_and_return` is partial under FBL-RET-010. The other reviewed Clippy
return entries depend on Rust tail-expression returns, `Option`/`Result`,
`Self`/`must_use`, unit-expression semicolons, closure traits, or `Box<T>` and
are not applicable to FreeBASIC. Pylint `R1710` is likewise not applicable:
FreeBASIC Functions have fixed result types, and a bare `Return` in a Function
is rejected.

The full proposed-rule regression suite passed with semantic compiler FBC
1.20.4-2; the FBLint candidate was built with `fbc64.exe` 1.20.4-1. No FBC
source was changed. The candidate passed the product CLI regression suite and
strict Windows lint returned zero errors over the seven source/fixture inputs;
the three changed FreeBASIC test fixtures had zero warnings. Ruleset
`2026.09.111` is installed at `C:\fblint\fb_linter.exe` (SHA-256
`66C112BFBFD49983EADDBC40F2C9D26C83A153CD3BF1F72F4584E0E52E30B654`). The
previous `2026.09.110` executable is preserved at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.110-before-2026.09.111.exe`
(SHA-256 `CB715788192283B958293F2F41E7E37941C071416416BC62F4189758197B4F2E`).

The inventory now records 1,173 of 3,093 entries as assessed and 1,920 as
unreviewed: 754 not applicable, 160 deferred, 257 partial, and 2 mapped. Ruff
has 575 unreviewed entries. The return cluster is now dispositioned, but the
wider upstream audit remains incomplete.

## 2026-09-29: Review remaining Ruff SIM simplification rules

Reviewed the remaining unreviewed Ruff `SIM` entries against the
[official Ruff rule documentation](https://docs.astral.sh/ruff/rules/). All
19 entries in this batch now have explicit dispositions. `SIM114` is partial
under FBL-BOOL-009 for identical single-line If/Else bodies only. `SIM102`,
`SIM108`, `SIM109`, `SIM112`, and `SIM212` are deferred because a useful
FreeBASIC analogue needs compiler-backed control-flow, expression-type, or
platform evidence that the linter does not currently establish. The other 13
rules depend on Python-only constructs or library APIs such as tuple-based
`isinstance`, exception context managers, `enumerate`, dictionary methods,
or Python list literals and have no direct FreeBASIC counterpart.

The inventory now records 1,192 of 3,093 upstream entries as assessed and
1,901 as unreviewed: 767 not applicable, 165 deferred, 258 partial, and 2
mapped. Ruff has 556 unreviewed entries. This batch dispositions one related
rule family; the overall audit remains substantially incomplete.

## 2026-09-29: Add compiler-backed Boolean IIf simplification

Added opt-in rule FBL-BOOL-024 for a narrow FreeBASIC analogue of Ruff
`SIM210` and `SIM211`. Ruff describes these as conditional expressions with
opposite Boolean-literal arms that can be replaced by the condition or its
negation. FBL-BOOL-024 recognizes only an authoritative schema-12 IIf AST node
whose result and condition are both compiler-confirmed Boolean values and
whose arms are the compiler-bound `TRUE` and `FALSE` literals in either order.
The literal arms have no side effects, and the condition is evaluated once in
both forms. The linter offers no automatic rewrite. Numeric truth tests,
nonliteral or same-value branches, IIf calls embedded in larger expressions,
unsupported semantic models, continued lines, non-ASCII source, and compiler-less
analysis are excluded. This changes
`SIM210` and `SIM211` from deferred to partial; it does not claim coverage of
the broader Python truthiness cases or Ruff `SIM212`.

Positive and negative fixtures cover both literal orders, compound and
side-effecting Boolean conditions, nested calls and commas inside strings,
numeric conditions/results, equal arms, and nonliteral arms. The proposed-rule
runner also checks opt-in behavior and rejects compiler-less findings.

The inventory remains at 1,192 of 3,093 entries assessed and 1,901 unreviewed:
767 not applicable, 163 deferred, 260 partial, and 2 mapped. Ruff has 556
unreviewed entries. This adds one compiler-backed rule, but leaves the wider
upstream audit substantially incomplete.

## 2026-09-29: Replace the reversed-loop example check with semantic bounds

Replaced FBL-LOOP-003's two hard-coded source snippets with a parser for simple
single-line `For` headers and a compiler-backed integer-range check. The rule
now requires FBC 1.20.4 schema-12 semantic output, complete exact expression
spans, a compiler-bound scalar counter, and direct integer-literal initial,
final, and (when present) step expressions. Each value must fit both its
compiler-confirmed source type and the counter type before its direction is
compared. An omitted step is treated as +1; `Step 0` remains FBL-LOOP-002's
responsibility. FreeBASIC's inclusive `To` endpoint means equal bounds execute
once and are deliberately not reported.

This is a partial mapping of Clippy `reversed_empty_ranges`, whose Rust range
syntax is half-open and treats equal endpoints in a `for` range as empty.
FBL-LOOP-003 instead catches only the corresponding unreachable-bound cases
for simple built-in integer `For` loops. Computed or named constants,
floating-point and user-defined counters, bounds that do not fit the counter,
unsupported target-sized integer widths, multiline or colon-separated
headers, and compiler-less or incomplete semantic analysis are excluded.

The new fixture checks both step directions, omitted `Step`, negative and
hexadecimal literals, equal endpoints, valid loop directions, computed and
dynamic bounds, dynamic steps, and a floating-point counter. It confirms five
findings at their exact source lines and no findings without semantic data.
The recurring (84 exact findings), proposed-rule, source-repair, and product
CLI suites all passed. FBLint was built with `fbc64.exe` 1.20.4-1; semantic
tests used `fbc.exe` 1.20.4-2. No FBC source or binaries were changed.

Installed ruleset `2026.09.113` at `C:\fblint\fb_linter.exe`, SHA-256
`EE7EF7BAC9D6D01007E283219B589065A0E2C59EBC101C5BFC0D9C5269AC1ECE`. The
previous ruleset `.112` is preserved outside the project directory at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.112-before-2026.09.113.exe`,
SHA-256 `3FAF1F3B14DCD74A8B6DA7381E9501E8C96B9A75A02CF0DF8B03AA8B813B944F`.

The inventory now records 1,193 of 3,093 entries as assessed and 1,900 as
unreviewed: 767 not applicable, 163 deferred, 261 partial, and 2 mapped. Ruff
has 556 unreviewed entries and Clippy has 544. The broader audit remains
incomplete.

## 2026-09-29: Tighten zero-step evidence and review adjacent loop lints

Replaced FBL-LOOP-002's `STEP 0` substring check with the same conservative
single-line header parser and FBC 1.20.4 schema-12 evidence model used by
FBL-LOOP-003. It now reports only a direct integer literal of zero when the
compiler binds the counter to a built-in integer type. This avoids false
findings for `Step 01`, `Step 0 + 1`, computed values, floating-point steps,
and user-defined loop operators; unsupported or absent semantic data stays
quiet, as do target-sized integer counters when their width is unknown. This
is a partial analogue of Clippy
[`iterator_step_by_zero`](https://rust-lang.github.io/rust-clippy/stable/index.html#iterator_step_by_zero):
Rust documents a panic, while a FreeBASIC integer counter with a zero step
cannot advance, so the runtime behavior is not claimed to be identical.

Reviewed four adjacent Clippy loop entries against the
[official stable catalog](https://rust-lang.github.io/rust-clippy/stable/index.html).
`explicit_counter_loop` is not applicable because it specifically recommends
Rust's slice `Iterator::enumerate`, for which FreeBASIC has no equivalent
index-bearing iterator API. `never_loop` is deferred because FBLint cannot
prove all loop-body paths terminate without statement-level control-flow and
Goto-target analysis; the existing first-statement FBL-LOOP-007 heuristic is
not equivalent evidence. `single_element_loop` is deferred because removing a
one-element iteration requires proof of trip count and preservation of loop
variable scope/value, control transfers, and bound side effects.

The regression fixture covers direct decimal, signed, and octal integer zero,
while rejecting leading-zero nonzero, computed, and dynamic steps. The full
recurring, proposed-rule, source-repair, and product CLI regression suites
passed with the candidate; the recurring suite retained its 84 exact findings
and safe cases. FBLint was built with `fbc64.exe` 1.20.4-1 and semantic tests
used `fbc.exe` 1.20.4-2. No FBC source or binaries were changed.

Installed ruleset `2026.09.114` at `C:\fblint\fb_linter.exe`, SHA-256
`97382AD44CA44E7D9D38D587FEB212A29319E2096937E538B164AC4C2B45CF97`. The
previous ruleset `.113` is preserved outside the project directory at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.113-before-2026.09.114.exe`,
SHA-256 `EE7EF7BAC9D6D01007E283219B589065A0E2C59EBC101C5BFC0D9C5269AC1ECE`.

The inventory now records 1,197 of 3,093 entries as assessed and 1,896 as
unreviewed: 768 not applicable, 165 deferred, 262 partial, and 2 mapped.
Clippy has 540 unreviewed entries. The wider audit remains incomplete.

## 2026-09-29: Review Ruff pytest-style rules

Reviewed the 30 previously unreviewed `PT` entries in Ruff's flake8-pytest-style
group against the [official Ruff rule catalog](https://docs.astral.sh/ruff/rules/)
and the linked per-rule explanations. Twenty-eight are not applicable because
they require Python decorators, pytest fixtures and markers, pytest's
parameterized-test declarations, or pytest/unittest exception and warning
capture APIs that FreeBASIC does not provide. PT004 and PT005 remain historical
inventory entries for rules removed upstream; their old pytest fixture naming
checks have no FreeBASIC fixture analogue. PT015 is a partial match for
FBL-TEST-006: FBLint reports literal-constant `Assert` conditions, including
always-failing constants, but does not prove every falsy expression or restrict
the finding to test functions. PT018 is deferred: whether splitting a compound
FreeBASIC `Assert` improves failure diagnostics depends on runtime reporting and
side-effect behavior, which should be established before designing a separate
language-specific rule. Ruff PT024 was already assessed as not applicable and
was not counted again.

This batch changed no FreeBASIC source. The inventory now records 1,227 of
3,093 entries as assessed and 1,866 as unreviewed: 796 not applicable, 166
deferred, 263 partial, and 2 mapped. The wider audit remains incomplete.

## 2026-09-29: Review Ruff pathlib and Python modernization rules

Reviewed the 35 previously unreviewed PTH checks and 48 UP checks against
the [official Ruff rules catalog](https://docs.astral.sh/ruff/rules/) and
representative linked explanations. All PTH checks require Python's
pathlib.Path API, os.path functions, or py.path; FreeBASIC filesystem
intrinsics use string paths and have no corresponding path-object model, so
these migration preferences do not transfer directly. The UP group consists
of Python grammar, PEP, Python standard-library, or Python-version migrations.
UP034 is the exception in underlying idea: FBL-STYLE-001 conservatively removes
compiler-confirmed redundant nested grouping, but does not cover every Python
parentheses case, so it is a partial match. UP038 is retained as an inventory
entry although Ruff removed it in 0.13.0; it also has no FreeBASIC type-union
analogue.

This batch changed no FreeBASIC source. The inventory now records 1,310 of
3,093 entries as assessed and 1,783 as unreviewed: 878 not applicable, 166
deferred, 264 partial, and 2 mapped. The wider audit remains incomplete.

## 2026-09-29: Extend compiler-backed redundant-parentheses coverage

FBL-STYLE-001 now also reports one unnecessary outer pair around a complete
right-hand value in a simple identifier assignment, such as
`resultValue = (leftValue + rightValue)`. The check requires authoritative
schema-12 expression spans, a single assignment target, and a matching pair
that encloses the complete value. It excludes member or indexed targets,
conditions, call arguments, colon-separated statements, continued lines,
non-ASCII source, nested outer pairs, and any grouping that is only part of a
larger expression. The existing nested-parentheses check remains unchanged.
There is no automatic rewrite because syntactic context can affect FreeBASIC
evaluation and argument-passing behavior.

The new fixture checks positive assignment cases and guards required grouping,
condition, output, and multiple-statement contexts. It compiled and ran with
FBC 1.20.4-1. Proposed-rule, recurring-rule, repair, and product CLI regression
suites all passed; the recurring suite matched 84 exact findings. FBLINT
self-lint completed with zero errors and 62 existing warnings in the large
implementation modules. No FBC source or binary was changed.

This extends the tested subset for Clippy `double_parens` and Ruff `UP034`;
both inventory entries remain partial, and no additional upstream catalog
entries were assessed in this implementation pass. The audit therefore stays
at 1,310 of 3,093 assessed and 1,783 unreviewed: 878 not applicable, 166
deferred, 264 partial, and 2 mapped. The wider audit remains incomplete.

## 2026-09-29: Close clang-tidy string, enum, and representation batch

Reviewed 12 adjacent clang-tidy `bugprone` checks. Eight are not applicable to
FreeBASIC's language semantics, three are deferred until there is sufficient
compiler-backed evidence, and the include check is a partial match through
FBL950. In particular, FreeBASIC `StrComp` returns normalized -1/0/1 results;
the C `strcmp` return-value warning does not describe that builtin.

This review also corrected two over-broad FBLint diagnostics. FBL-STR-004
treated any assignment of an escaped literal containing an embedded NUL as a
C-string truncation risk, although dynamic `String` assignment is
length-aware. The rule and its assignment heuristic were removed; identifying
a later NUL-terminated API boundary remains deferred. FBL-MEM-005 reported
every `MemCmp` call without establishing operand type or object layout. That
rule was removed pending compiler-backed aggregate evidence. The regression
suite now rejects both claims for a dynamic String assignment and a valid
byte-buffer `memcmp` call.

FBL950 remains partial for suspicious includes: it flags textual `#Include` of
`.bas` modules, not the C++ implementation-file inclusion diagnosed upstream.
Enum flag-versus-ordinal intent also remains deferred because declarations do
not encode that distinction. The remaining reviewed rules concern C++-specific
namespace, constructor-overload, string-view, adjacent-literal, semicolon, and
`strcmp` behaviors.

The candidate was built with FBC `fbc64.exe` 1.20.4-1 as FBLint ruleset
2026.09.116 and installed at `C:\fblint\fb_linter.exe`; the prior executable
was retained as `fb_linter.pre-2026.09.116.exe`. The byte-buffer and
embedded-NUL fixtures compile. Proposed-rule, recurring-rule (84 exact
findings), repair, and product CLI suites all pass. Strict self-lint completed
with zero errors; one trailing-space issue in the new fixture was removed, and
a follow-up strict check of all three fixtures is clean. No FBC source or
compiler binary changed.

The inventory now records 1,322 of 3,093 entries assessed and 1,771
unreviewed: 886 not applicable, 169 deferred, 265 partial, and 2 mapped. The
upstream audit remains incomplete.

## 2026-09-29: Audit clang-tidy memory and control-flow checks

Reviewed the next 12 clang-tidy `bugprone` entries. Five are not applicable
because they depend on C++ exception or standard-library contracts; three are
deferred because the semantic sidecar does not yet prove call argument
compatibility, tagged-union relationships, or the relevant loop control flow.
Four remain partial matches: enum-like missing `Case Else`, function result
paths, direct scalar self-assignment, and raw operations on managed objects.

Extended FBL-PTR-024 to report direct `memset(@identifier, ...)` only when the
compiler resolves the procedure binding and resolves the target as a dynamic
String or UDT with compiler-emitted lifetime operations. A same-named
declaration in the analyzed source is excluded. The sidecar reader does not
retain enough include-declaration provenance to distinguish every include-only
override, so the mapping remains partial. The check is silent for trivial UDTs,
fixed strings, indirect/member/cast targets, and compiler-less runs. MemCopy
and MemMove remain uncovered because current analysis does not prove both
object operands' types and ownership semantics.

The focused fixture compiles with FBC 1.20.4-1 and semantic analysis uses FBC
1.20.4-2. It requires six exact FBL-PTR-024 findings across Clear and MemSet,
rejects the trivial/fixed-string cases, and remains silent without semantic
facts. Proposed-rule, recurring-rule (84 exact findings), repair, and product
CLI suites pass. Strict self-linting of the three implementation modules and
fixture reported zero errors and 166 warnings across those full files.

The candidate was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1 as FBLint
ruleset `2026.09.117` and installed at `C:\fblint\fb_linter.exe`. The prior
binary was retained as `C:\fblint\fb_linter.pre-2026.09.117.exe`. No FBC
source or compiler binary was changed.

The inventory now records 1,334 of 3,093 entries assessed and 1,759
unreviewed: 891 not applicable, 172 deferred, 269 partial, and 2 mapped. The
upstream audit remains incomplete.

## 2026-09-29: Review clang-tidy CERT declarations, errors, and API checks

Reviewed the 31 remaining entries in this clang-tidy CERT subgroup and the nine
corresponding primary checks that were also still unreviewed. The 40 rows add
16 not-applicable, 9 partial, and 15 deferred dispositions. CERT aliases now
share the same status as their primary checks where the catalog defines an
alias; the inventory records the narrower FBLint scope for each partial match.

The declaration checks distinguish FreeBASIC semantics rather than assuming
every C++ allocation rule is inapplicable. FreeBASIC supports UDT Operator
New/Delete overloads, including array forms, so the allocation/deallocation
pair check is deferred: FBL-PTR-032 checks allocation use sites but not whether
overload declarations are paired. See the
[clang-tidy check](https://clang.llvm.org/extra/clang-tidy/checks/misc/new-delete-overloads.html)
and FreeBASIC's
[Operator New overload](https://freebasic.net/wiki/KeyPgOpNewOverload)
documentation.

INT09-C also transfers in principle. FreeBASIC permits explicit enumerator
expressions alongside implicitly incremented values, but FBLint has no tested
enum-declaration analysis to enforce a consistent initialization style. The
rule is deferred rather than marked inapplicable; the
[clang-tidy description](https://clang.llvm.org/extra/clang-tidy/checks/readability/enum-initial-value.html)
and [FreeBASIC Enum syntax](https://freebasic.net/wiki/KeyPgEnum) establish
the shared behavior. Predictable-random checks are also deferred: FreeBASIC's
Rnd is not a cryptographic generator, but its algorithm varies by dialect and
ordinary game randomness should not be reported as a security defect. The
existing literal-seed diagnostic is not generator-quality analysis.

The remaining partials reuse tested checks for command processors, discarded
fallible results, unchecked string conversion, floating loop counters, PRNG
seeding, self-assignment, copy-constructor source mutation, and direct
pthread_kill(..., SIGTERM). Raw object-representation comparisons and
signal/cancellation API checks remain deferred because the sidecar does not
provide the needed layout, callback, or control-flow evidence. No FBLint or FBC
code changed in this inventory-only batch.

The inventory now records 1,394 of 3,093 entries assessed: 912 not applicable,
196 deferred, 283 partial, and 3 mapped; 1,699 remain unreviewed. Clang-tidy
has 341 unreviewed entries. The overall upstream audit remains incomplete.

## 2026-09-29: Implement allocation-pair and enum-initializer checks

Implemented two deferred clang-tidy checks as partial FreeBASIC analogues.
FBL-PTR-033 tracks ordinary scalar and array `Operator New`/`Operator Delete`
declarations within nested `Type` blocks and reports an unmatched public form
at its declaration. It handles either declaration order, `Static` members,
and explicit access sections while respecting `Type`'s default-public member
access; repeated, continued, macro-generated, conditional, or otherwise
ambiguous declarations are skipped. FBL-ENUM-001 checks multiline and
comma-separated enumerators and accepts consistent styles with no explicit
values, only the first value, or all values. It skips conditional,
macro-generated, continued, colon-separated, and ambiguous enum bodies. The two CERT entries remain
partial aliases of their primary checks: neither implementation evaluates all
upstream options or proves every declaration's semantic identity.

The compiler semantic model currently records typed expressions, bindings,
and symbol facts, but not the declaration-level operator signatures or enum
initializer-presence metadata these checks need. The new checks therefore use
the existing conservative source parser; compiler-accepted unsafe and safe
fixtures verify the supported grammar. They do not claim semantic-sidecar
coverage. The official clang-tidy descriptions are available for
[new/delete overload pairing](https://clang.llvm.org/extra/clang-tidy/checks/misc/new-delete-overloads.html)
and [enum initializer style](https://clang.llvm.org/extra/clang-tidy/checks/readability/enum-initial-value.html).

FBC 1.20.4-2 compiled all four new fixtures. The proposed-rule, recurring-rule
(84 exact findings), fix, and product CLI suites passed with candidate ruleset
2026.09.121 when given the compiler at the checkout's `bin\fbc.exe`. Strict
self-lint completed with zero errors and 62 warnings; the new checks did not
report on their own implementation. The root-installed
`C:\FreeBASIC\fbc.exe` reports a library path of
`C:\FreeBASIC\..\lib\freebasic\win64`, so it cannot link the recurring suite's
compile probes. The older `fbc64.exe` 1.20.4-1 also lacks semantic Boolean
findings expected by that suite. No FBC source or binary was changed.

The inventory remains at 1,394 of 3,093 entries assessed and 1,699 unreviewed:
912 not applicable, 192 deferred, 287 partial, and 3 mapped. The overall
upstream audit remains incomplete.

## 2026-09-29: Review the Clippy correctness group

Closed the 40 previously unreviewed entries in Clippy's correctness group:
29 are not applicable to FreeBASIC's language/runtime model, nine are deferred
for concrete semantic/API evidence, and two are partial analogues. The
inventory generator refreshed all four live upstream catalogs on this date;
Clippy reported 822 active lints and 839 catalog cards including 17 deprecated
entries. The complete group now has no unreviewed entries.

Added FBL-IO-020 for ordinary, same-line long-form `OPEN` statements where
explicit `ACCESS` conflicts with `FOR INPUT`, `OUTPUT`, or `APPEND`. FBC's
parser accepts the independent clauses, while the runtime chooses one-way
text streams from the mode; notably, `OUTPUT` still opens with truncation when
paired with `ACCESS READ`. The check skips device, short, and function forms,
continued or colon-compound statements, and `BINARY`/`RANDOM`, where access
selection is meaningful. Its regression fixture covers all three conflicts,
the incompatible `READ WRITE` forms, compatible forms, binary/random modes,
and conservative skips.

The upstream definition is [Clippy's `nonsensical_open_options`](https://rust-lang.github.io/rust-clippy/stable/index.html#nonsensical_open_options); the FreeBASIC language behavior is documented in the [OPEN](https://freebasic.net/wiki/KeyPgOpen) and [ACCESS](https://freebasic.net/wiki/KeyPgAccess) manual entries.

The two partial mappings are `nonsensical_open_options` to FBL-IO-020 and
`mut_from_ref` to FBL426's narrower Const-dropping pointer check. The deferred
entries are `enum_clike_unportable_variant`, `invalid_regex`,
`inverted_saturating_sub`, `match_str_case_mismatch`,
`non_octal_unix_permissions`, `size_of_in_element_count`,
`uninit_assumed_init`, `unused_io_amount`, and `wrong_transmute`; each needs
compiler declaration/flow evidence or a resolved external API model that is
not currently available. Rust-only constructs such as `MaybeUninit`,
`Option::unwrap`, `Vec::set_len`, lint attributes, and Cargo lint priorities
were recorded as not applicable rather than matched by name.

FBC 1.20.4-2 compiled the fixture. Candidate ruleset 2026.09.122 compiled, the
focused check reported exactly five intended cases, and the full proposed-rule
regression suite passed with the semantic compiler at the FBC checkout. The
recurring suite passed with 84 exact findings, and the source-repair and
product-CLI suites passed. Strict self-lint of the two implementation modules
completed with zero errors and 14 warnings elsewhere; the new helper had no
finding. The installed executable is byte-identical to the tested candidate
(SHA-256 `B7DE1CA862B2F77FFD65C3B7F9D40AD0079445AC06EEBCD10A294B552C92561F`);
the prior executable is preserved as `C:\fblint\fb_linter.pre-2026.09.122.exe`.
No FBC source or binary was changed.

The inventory now records 1,434 of 3,093 entries assessed and 1,659
unreviewed: 941 not applicable, 201 deferred, 289 partial, and 3 mapped. Other
upstream families remain unaudited.

## 2026-09-29: Finish Clippy suspicious and check mutable FOR bounds

Reviewed the 54 previously unreviewed entries in Clippy's suspicious group:
42 are not applicable, 11 are deferred for identified evidence or API gaps,
and one is a partial FreeBASIC analogue. The complete 83-entry group now has
61 not applicable, 15 deferred, and 7 partial entries, with none unreviewed.
The deferred set includes duplicate include/module analysis, minimum compiler
version policy, getter-to-field flow, no-effect Replace calls, escaped numeric
literal values, process/API flow, and unconditional recursion. These remain
specific follow-up candidates, not silent exclusions.

Added FBL-LOOP-018 for direct writes to a simple variable used as the active
multiline FOR loop's end bound. FreeBASIC stores the end and step values when
the FOR statement executes, so changing the source variable in the body does
not change that loop's active endpoint; see the [FreeBASIC FOR...NEXT manual](https://www.freebasic.net/wiki/KeyPgFornext).
This is the supported FreeBASIC case for Clippy's [`mut_range_bound`](https://rust-lang.github.io/rust-clippy/stable/index.html#mut_range_bound).

The rule requires a complete FBC schema-12 semantic model with the 1.20.4 AST
code version. It matches the end-bound reference and direct simple or compound
assignment targets by compiler symbol identity, so nested bounds and same-name
shadowing do not rely on text equality. It skips expressions/indirect writes,
continued and colon-compound assignment lines, and preprocessor, macro, or ASM
regions; incomplete compiler output stays silent. The multiline-loop stack
also treats compact `:Next` syntax as a same-line close rather than carrying a
stale loop bound past its scope.

The proposed-rule suite passed, including the outer/nested positive cases,
shadowed/unrelated/out-of-loop negative cases, and the no-semantic boundary.
The recurring suite retained 84 exact findings; fix-rule and product CLI
regressions passed. Candidate ruleset 2026.09.123 built with
`C:\FreeBASIC\fbc64.exe` 1.20.4-1 and used the checkout's FBC 1.20.4-2 for
semantic analysis. Strict lint of the four implementation modules and two
fixtures completed with zero errors. The candidate reported the two intended
findings on the unsafe fixture and no stale-stack finding on the compact-loop
safe fixture; all other warnings are existing source warnings. No FBC source
or binary was changed. The installed executable is byte-identical to the
tested candidate (SHA-256
`15D27CC90951B0F04B00216ADF57F38D830497168161F177490B747C6D166968`); the
previous ruleset is preserved as
`C:\fblint\fb_linter.pre-2026.09.123.exe`.

The inventory now records 1,488 of 3,093 entries assessed and 1,605
unreviewed: 983 not applicable, 212 deferred, 290 partial, and 3 mapped. The
overall upstream audit remains incomplete.

## 2026-09-29: Add compiler-bound underscore/digit name check

Reviewed Clippy's [`just_underscores_and_digits`](https://rust-lang.github.io/rust-clippy/stable/index.html#just_underscores_and_digits)
style lint and mapped its useful FreeBASIC behavior to `FBL-NAME-004`. The FBC
lexer accepts identifiers beginning with underscores and continuing with
underscores or digits; a lone `_` remains line-continuation syntax rather than
a declaration. The regression fixture compiles with FBC 1.20.4-2 and exercises
`_1`, `___1`, `__1___2`, and `__`.

The check consumes complete schema-12 compiler binding declarations and
compiler symbol classes. It reports variable and parameter symbols whose
identifier contains only underscores and decimal digits; constants, fields,
procedure names, and names containing letters are excluded. It remains silent
without complete semantic output. The selected-rule test also proves that
enabling `FBL-NAME-004` does not leak disabled `FBL-NAME-001` findings.

The proposed-rule suite passed on the final fixture, as did the recurring
suite (84 exact findings), repair suite, and product CLI suite. Strict
self-linting reported zero errors, and the final fixture passes strict lint
with zero warnings. An explicit `FBL-NAME-004` self-check on `fb_linter.bas`
reported no findings. FBLint was built with `C:\FreeBASIC\fbc64.exe`
1.20.4-1 and used the checkout's FBC 1.20.4-2 for semantic analysis. No FBC
source or binary was changed. Installed ruleset `2026.09.124` is byte-identical
to the tested candidate (SHA-256
`0610B80E0E86E3A0D143821414B716C26AE91E6AA287C0158B907C6C0A6178B3`); the
previous executable is preserved as
`C:\fblint\fb_linter.pre-2026.09.124.exe` (SHA-256
`15D27CC90951B0F04B00216ADF57F38D830497168161F177490B747C6D166968`).

This advances the inventory to 1,489 of 3,093 entries assessed and 1,604
unreviewed: 983 not applicable, 212 deferred, 290 partial, and 4 mapped. The
Clippy style group and overall upstream audit remain incomplete.

## 2026-09-29: Add semantic duplicate-underscore argument check

Reviewed Clippy's [`duplicate_underscore_argument`](https://rust-lang.github.io/rust-clippy/stable/index.html#duplicate_underscore_argument)
lint, which identifies procedure parameters whose names differ only by a
leading underscore. Added `FBL-NAME-005` using FBLint's schema-12 compiler
bindings and the procedure-header parser, rather than matching source text.
The rule compares direct parameters in the same procedure, case-insensitively,
after accounting for FreeBASIC type suffixes. Nested callback parameters are
excluded. It intentionally checks only definitions whose semantic header is
complete and unambiguous; prototypes and incomplete headers remain quiet, so
the inventory disposition is partial rather than claiming full parity.

The regression fixture covers both parameter orders, case-insensitive matches,
multiline definitions, one-vs-two leading underscores, unrelated procedures,
internal underscores, prototype-only declarations, and nested callbacks. The
proposed-rule suite passed; the recurring-rule suite passed with 84 exact
findings; repair and product CLI suites passed. Strict self-linting of the
changed FreeBASIC modules reported zero errors (existing warnings remain).
FBLint was built with `C:\FreeBASIC\fbc64.exe` 1.20.4-1 and used FBC 1.20.4-2
for semantic analysis. No FBC source or binary was changed. The tested
ruleset-2026.09.125 candidate has SHA-256
`5BAAE7B12650B0317D62030E0DA1FBC07A6D70CC580907535E351AADF3FF2CE9`.
That tested binary is now installed as `C:\fblint\fb_linter.exe` with the
same hash; the previous executable is preserved as
`C:\fblint\fb_linter.pre-2026.09.125.exe` (ruleset 2026.09.124).
Post-install verification reported the fixture's six intended findings with
FBC semantic analysis enabled and zero when semantic analysis was disabled.

This advances the inventory to 1,490 of 3,093 entries assessed and 1,603
unreviewed: 983 not applicable, 212 deferred, 291 partial, and 4 mapped. The
overall upstream audit remains incomplete.

## 2026-09-29: Audit Clippy numeric-literal style checks

Reviewed Clippy's `inconsistent_digit_grouping`, `mixed_case_hex_literals`,
and `unusual_byte_groupings`. FBC's lexer grammar in
`src/compiler/lex.bas` accepts contiguous numeric digits; underscores are not
digit separators, so the two grouping rules cannot match valid FreeBASIC
numeric literals and are recorded as not applicable. The FreeBASIC literal
reference confirms hexadecimal digits are case-insensitive, so mixed case is
valid syntax; Clippy documents the consistency check as a style warning, not a
correctness requirement. [Clippy's stable lint index](https://rust-lang.github.io/rust-clippy/stable/index.html#mixed_case_hex_literals)
and the [FreeBASIC literal reference](https://www.freebasic.net/wiki/ProPgLiterals)
ground these boundaries.

Added opt-in `FBL-STYLE-003` to report a valid `&H` literal only when its A-F
digits mix cases. The scanner uses the style pass's same-length lexical mask,
so strings and nested comments keep source columns and cannot trigger it;
preprocessor/macro and inline-assembly bodies are skipped, identifier suffix
boundaries are checked, and lines containing `REM` are conservatively skipped.
It is enabled by the style profile or exact selection, not ordinary strict
profile, and has no automatic case rewrite.

The new fixture compiles and runs under FBC, covering both numeral case forms,
prefix-only casing, lowercase and uppercase digits, valid integer suffixes,
adjacent expressions, strings, escaped strings, apostrophe and block comments,
and `REM`. The proposed-rule suite passed; recurring-rule tests retained 84
exact findings; repair and product CLI suites passed. Strict self-lint of the
changed FreeBASIC sources and fixture reported zero errors and 11 warnings,
identical to the prior installed linter's self-lint on the same files. No FBC
source or binary was changed. FBLint was built with
`C:\FreeBASIC\fbc64.exe` 1.20.4-1; semantic regression tests used
`C:\FreeBASIC\fbc.exe` 1.20.4-2. Installed ruleset 2026.09.126 is byte-
identical to the tested candidate (SHA-256
`6B68F4EFC6B2AB214B614EFA669D1A84A1DE404C2B2A069D81C2C6F8AAD5FE32`); the
previous ruleset is preserved as `C:\fblint\fb_linter.pre-2026.09.126.exe`
(SHA-256
`5BAAE7B12650B0317D62030E0DA1FBC07A6D70CC580907535E351AADF3FF2CE9`).

This advances the inventory to 1,493 of 3,093 entries assessed and 1,600
unreviewed: 985 not applicable, 212 deferred, 292 partial, and 4 mapped. The
overall upstream audit remains incomplete.

## 2026-09-29: Disposition Clang core analyzer batch

Reviewed all 15 remaining `clang-analyzer-core` checks against Clang's
[checker reference](https://clang.llvm.org/docs/analyzer/checkers.html) and
FreeBASIC's operator, array, initialization, reference, and allocation
semantics. This moves the inventory to 1,508 of 3,093 entries assessed and
1,585 unreviewed: 986 not applicable, 226 deferred, 292 partial, and 4 mapped.

Fourteen checks are deferred because their useful FreeBASIC behavior requires
compiler-backed value-flow or lifetime facts that FBLint does not currently
provide. The existing text-pattern rules are not counted as coverage when
they do not prove the analyzer's property. In particular, `FBL-NUM-006`
matches literal `40` and negative shift counts rather than resolving the
operand type and width; FreeBASIC defines high-bit loss from `Shl`, so only
the out-of-range count behavior is transferable. FBLint needs compiler-bound
built-in operator and type-width evidence before a shift diagnostic can be
counted. [FreeBASIC's `Shl` reference](https://www.freebasic.net/wiki/wikka.php?wakka=KeyPgOpShiftLeft)
documents these semantics.

The batch also confirms FreeBASIC's important uninitialized-value boundary:
variables are initialized by default, while `Any` explicitly skips that
initialization. The Clang checks for uninitialized operands, subscripts,
branches, array counts, and function results can therefore have real FreeBASIC
cases, but need definite-initialization analysis. [FreeBASIC initialization
documentation](https://www.freebasic.net/wiki/ProPgInitialization) describes
the `Any` behavior. `VLASize` is deferred separately because FreeBASIC
variable-length arrays have lower and upper bounds and support empty arrays,
unlike the C VLA zero-size condition. [FreeBASIC array documentation](https://www.freebasic.net/wiki/wikka.php?wakka=ProPgArrays)
records that distinction. The captured-block-variable checker is not
applicable because FreeBASIC has no Clang Blocks-style captured runtime
closure.

This was a documentation and inventory pass only. No linter or FBC source,
binary, or ruleset was changed.

## 2026-09-29: Repair FBL-NUM-006 using the compiler's shift warning

The earlier deferral records the pre-repair state. FBL-NUM-006 no longer uses
the literal-`40` source heuristic. It now indexes FBC 1.20.4 warning 33, which
is emitted for a compiler-confirmed built-in shift with a constant count
outside the operand width after target and dialect resolution. This is safer
than inferring the operand width from the exported BOP expression type; a
focused test showed that field does not necessarily describe the left operand.

The new fixture requires warnings for target-resolved 32-bit and 64-bit
out-of-range counts and a negative count, while valid wider counts, dynamic
counts, and compound count expressions remain quiet. The check also stays quiet
without semantic compilation. Clang BitwiseShift is now partial coverage only:
dynamic count analysis and signed left-shift overflow checks remain outside
FBL-NUM-006.

## 2026-09-29: Review 20 Clippy entries

Reviewed the next 20 entries in the official
[Clippy lint index](https://rust-lang.github.io/rust-clippy/stable/index.html).
Eighteen are not applicable because they depend on Rust-only syntax, traits,
attributes, iterator or collection APIs, or evaluation rules. `empty_drop` is
partial: FBL-METH-001 catches empty routines, but does not establish the
Drop-specific lifecycle behavior. `enum_variant_names` is deferred until the
semantic model can group enum members and the rule can respect naming
thresholds, public API policy, and project prefix/suffix conventions.

This batch changed the inventory only; it did not add or alter diagnostics.
At that point the inventory had 1,528 reviewed entries and 1,565 still
unreviewed out of 3,093 total: 1,004 not applicable, 226 deferred, 294
partial, and 4 mapped. The audit remains substantially incomplete.

## 2026-09-29: Add compiler-backed legacy parameter typing check

Ruff ANN001 asks that function arguments have type annotations, as a way to
document APIs and support type checking. FreeBASIC has no annotation syntax,
but its legacy dialects permit parameter types to be inferred from the active
dialect. FBL-DECL-023 applies the useful analogue: an opt-in warning for
simple named parameters without `AS` or a supported active type suffix.

The rule runs only with the compiler sidecar's procedure and parameter binding
facts, and only when the simple source parameter count agrees with the
compiler's count. It currently excludes modern `fb`, prototypes, arrays,
callback types, optional defaults, varargs, and continued headers. Ruff
ANN001 is now marked partial rather than deferred; the limits are recorded in
the inventory and semantic-model documentation. No FBC source was changed.
The inventory remains at 1,528 reviewed and 1,565 unreviewed entries: 1,004
not applicable, 225 deferred, 295 partial, and 4 mapped.

FBC64 built the linter with `-w all`. The proposed-rule regression suite
passed on ruleset 2026.09.128, including the expected three FBL-DECL-023
findings, typed/suffixed counterexamples, and the no-semantic quiet case. The
installed .128 binary also passed the recurring suite (84 exact findings),
repair tests, and product CLI tests. Strict self-lint of the main source and
fixture had zero errors and nine existing warnings. Standalone lint of the
two `.bi` includes had zero errors but 448 context-sensitive warnings because
they were analyzed without the main program's declarations. Ruleset .127 is
preserved as `fb_linter.pre-2026.09.128.exe` for recovery.

## 2026-09-29: Add compiler-backed aggregate local-array stack check

Reviewed Clippy's large_stack_frames check:
[official rule documentation](https://rust-lang.github.io/rust-clippy/stable/index.html#large_stack_frames).
Clippy sums optimized MIR local layouts, including explicit locals, parameters,
return storage, and compiler temporaries, then compares that estimate against
its configurable 512,000-byte default. FreeBASIC fixed-length automatic arrays
contribute their element storage to the procedure stack; fixed arrays with
static storage do not. See the compiler-backed
[FreeBASIC fixed-length array reference](https://www.freebasic.net/wiki/ProPgFixLenArrays)
and [Clippy implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/large_stack_frames.rs).

Added FBL525 to sum direct, single-line local Dim fixed arrays whose bounds are
integer literals and whose element stride is supplied by FBC. The linter
requires the exact FBC 1.20.4 schema-12 sidecar, an exact source binding,
automatic local-storage attributes, and a unique compiler procedure identity.
It emits at the declaration where the lower-bound total crosses 512,000 bytes.
The checked fixtures cover below/above-threshold totals, namespace-qualified
procedures that share a name, routine-static arrays, the individual-array
threshold, and compiler-less silence. FBL524 was also tightened to reject
compiler-confirmed static, shared, external, by-reference, and temporary
symbols before reporting stack allocation.

This is partial coverage of Clippy's rule, not a complete frame estimator:
scalar and non-array locals, parameters, return storage, compiler-generated
temporaries, and nonphysical or unsupported declarations are not counted.
FBL525 is recorded as partial in the inventory; large_stack_arrays remains
partial under FBL524's narrower per-array check.

FBC64 1.20.4-1 built ruleset 2026.09.129 with -w all; semantic analysis used
FBC 1.20.4-2. The proposed-rule, repair, product CLI, and recurring-rule
regression suites passed, with 84 exact recurring findings. The recurring suite
used FBC64 for fixture linking because the 1.20.4-2 linker configuration points
at the missing C:\lib\freebasic\win64\fbextra.x; this is an existing
toolchain-layout issue, not a linter failure. No FBC source or binary changed.

The inventory now has 1,529 assessed entries out of 3,093 and 1,564
unreviewed: 1,004 not applicable, 225 deferred, 296 partial, and 4 mapped.
The overall upstream audit remains incomplete.

## 2026-09-29: Review 20 Clippy entries

Reviewed the next 20 entries after `large_stack_frames` in the official
[Clippy lint index](https://rust-lang.github.io/rust-clippy/stable/index.html).
Eighteen are not applicable: they depend on Rust-only binding syntax, attributes,
unit values, async/Future syntax, standard-library collection or formatting
APIs, Rust entrypoint behavior, or methods/constants with no FreeBASIC
equivalent. In particular, `manual_abs_diff`, `manual_checked_ops`,
`manual_dangling_ptr`, and `manual_div_ceil` cannot be replaced with the
suggested Rust APIs in FreeBASIC without changing integer overflow, pointer,
or error-handling behavior.

`manual_assert` is also not a safe mapping. Clippy replaces an `if` followed by
`panic!` with a runtime `assert!`; FreeBASIC `ASSERT` is a debugging macro that
generates no code unless `-g` or `-eassert` is enabled. It cannot replace a
release-path error check. See the [FreeBASIC ASSERT reference](https://freebasic.net/wiki/KeyPgAssert)
and Clippy's [manual_assert documentation](https://rust-lang.github.io/rust-clippy/stable/index.html#manual_assert).
`manual_assert_eq` has no direct counterpart because FreeBASIC `ASSERT` has no
separate comparison helper that prints both values.

Two entries remain deferred. `large_types_passed_by_value` has a meaningful
FreeBASIC analogue for large UDT copies, but recommending `BYREF AS CONST`
can change aliasing and temporary-binding behavior, while changing an
exported declaration can break its ABI. A useful check needs compiler-backed
type size, parameter mode, visibility, mutation, and call-site evidence.
FreeBASIC documents both the copy made by `BYVAL` and its distinction from
`BYREF` in the [procedure argument reference](https://www.freebasic.net/wiki/ProPgPassingArguments).
`len_without_is_empty` is deferred because a `Len` member does not prove that a
type is a collection or that zero length is a meaningful empty state; a
name-only heuristic would be unreliable.

All 20 inventory rows now have individual dispositions and rationales. No new
diagnostic was added from this block because none has a sufficiently sound,
distinct analogue with the current semantic facts. The inventory now has 1,549
assessed entries out of 3,093 and 1,544 unreviewed: 1,022 not applicable, 227
deferred, 296 partial, and 4 mapped. The audit remains incomplete.

## 2026-09-29: Correct `manual_ignore_case_cmp` disposition

A check against both the FBC source tree and the installed FBC distribution
found the previous “not applicable” rationale was too broad. The source tree's
`inc/string.bi` declares `StrComp(..., fbTextCompare)`, and
`src/rtlib/str_comp_vb.c` implements length-aware ASCII text comparison without
creating lowercase or uppercase copies. But the installed FBC 1.20.4-2 package
used for FBLint testing has no such declaration in `C:\FreeBASIC\inc\string.bi`;
the compiler rejects the suggested call. The candidate rule is therefore
deferred until that API is present in the supported compiler package. No lint
rule or fixture was kept for an unavailable replacement.

This corrects one inventory disposition; it does not increase the assessed
count. The inventory remains at 1,549 assessed entries out of 3,093 and 1,544
unreviewed (1,021 not applicable, 228 deferred, 296 partial, and 4 mapped).
The upstream audit remains incomplete.

## 2026-09-29: Extend FBL525 beyond arrays

The initial FBL525 implementation only summed automatic fixed arrays. FBC's
schema-12 symbol records also carry the laid-out size for scalar and aggregate
locals, along with exact declaration bindings and storage attributes. Extended
FBL525 to include simple, single-name, uninitialized `Dim name As type`
and `Dim As type name` declarations, so large local UDT values now contribute
to the same per-procedure 512,000-byte lower-bound estimate. The rule continues
to exclude static, shared, external, and nonlocal symbols, and still does not
claim a complete frame size.
The human-facing rule family is now `stack usage`; the existing `arrays`
selector remains supported.

Expanded `test_large_stack_frame_arrays.bas` with a below-threshold aggregate
procedure and a nine-value aggregate procedure that crosses the threshold.
FBC 1.20.4-2's sidecar reports the UDT size as 64,000 bytes and each local as
an automatic variable. The .131 candidate emitted the array finding and the
one-name aggregate finding, each on the declaration that crosses the
threshold. The 18-value multi-declarator fixture remained quiet because that
version did not parse compound declarations. FBC64 1.20.4-1 built ruleset
2026.09.131 with `-w all`; FBC 1.20.4-2 supplied semantic records. The
proposed-rule, recurring-rule (84 exact findings), repair, and product CLI
suites passed. Strict compiler-backed self-lint reported zero errors and nine
existing warnings. The FBC source and binaries were not changed.

## 2026-09-29: Count compound FBL525 declarators

Extended FBL525 to inspect simple comma-separated local declarators on one
physical `Dim` line, including both `Dim name As type` and `Dim As type name`
forms. Each identifier still requires an exact FBC binding, symbol size, and
automatic-storage confirmation. The parser rejects initialized declarations,
arrays, continuations, and compound statements, and processes at most 128
declarators per line. This keeps the result a compiler-backed lower bound,
not a full stack-frame estimate.

The .132 fixture now expects three findings: one from fixed arrays, one from
single-name UDT declarations, and one from a multi-declarator UDT line. The
compound case points at the declarator that crosses the threshold. Proposed
rules, recurring rules (84 exact findings), repairs, and product CLI suites
passed. Strict compiler-backed self-lint reported zero errors and nine
existing warnings. Ruleset 2026.09.132 was built with FBC64 1.20.4-1 and
`-w all`; FBC 1.20.4-2 supplied semantic records. The FBC source and binaries
were not changed.

## 2026-09-29: Review 30 Clippy manual-operation rules

Reviewed the next 30 unreviewed Clippy records, from manual_filter through
manual_range_patterns. Twenty-seven are not applicable because they rely on
Rust iterator, Option, Result, Future, hashing, timing, or collection APIs,
Rust-only binding and visibility rules, or standard-library intrinsics that
FreeBASIC does not provide portably. The inventory records a separate reason
for each rule. The identifier span contains 33 rows because
`manual_ignore_case_cmp`, `manual_memcpy`, and `manual_range_contains` were
already assessed; this entry records 30 new decisions.

manual_midpoint remains deferred because a sound recommendation must account
for integer rounding, signedness, overflow, and floating-point edge behavior.
manual_pattern_char_comparison remains deferred: Trim with Any accepts a
character set, but recognizing an equivalent hand-written loop needs
string-boundary, mutation, and control-flow evidence. Existing FBL-STR-016
covers duplicate characters in a Trim set, which is a different proposition.

Clippy manual_range_patterns identifies integer alternatives that exactly
cover an inclusive range. Its FreeBASIC analogue is only sound under
Select Case As Const: ordinary Select Case also accepts floating-point and
string values, and a To range could match values absent from a sparse list.
Added FBL-CASE-011 for compiler-confirmed integer selectors and at least three
distinct contiguous decimal integer literals. The check requires an
authoritative FBC schema-12 sidecar for the exact file and uses nested Select
tracking plus bounded literal parsing. It skips ordinary Select blocks,
named Case constants, expressions, ambiguous source contexts, and files
without authoritative semantic data. The relevant
references are the [Clippy manual_range_patterns documentation](https://rust-lang.github.io/rust-clippy/stable/index.html#manual_range_patterns)
and the [FreeBASIC Select Case reference](https://www.freebasic.net/wiki/KeyPgSelectcase).

Validation: FBLint ruleset 2026.09.133 built cleanly with FBC64 1.20.4-1 and
`-w all`. The proposed-rule, recurring-rule (84 exact findings), repair, and
product CLI regression suites passed. FBC 1.20.4-2 semantic analysis produced
exactly the two intended fixture findings; the same rule stayed silent with
`--no-semantic`. Strict lint of the changed `.bas` files and standalone lint
of the changed `.bi` files both reported zero errors. The includes were linted
without their including module's scope, so their 1,050 warnings are not treated
as a clean-context baseline.

The inventory now has 1,579 assessed entries out of 3,093 and 1,514
unreviewed: 1,048 not applicable, 230 deferred, 297 partial, and 4 mapped.
The upstream audit remains incomplete.

## 2026-09-29: Review 30 Clippy lifetime, field, iterator, and conversion rules

Reviewed the next 30 unreviewed Clippy records, from `extra_unused_lifetimes`
through `implicit_saturating_sub`. Twenty-seven are not applicable because
they depend on Rust lifetime/type parameters, traits, futures, `Option`,
standard iterator or map APIs, or formatting/clone operations that FreeBASIC
does not provide. Each inventory row has its own rationale.

`field_reassign_with_default` is deferred, not rejected. FreeBASIC's
[`Type` temporary syntax](https://www.freebasic.net/wiki/KeyPgTypeTemp) can
initialize some primitive-field UDTs positionally, but that is not Rust's
`Default` plus struct-update operation. Before a rule can report safely, the
semantic path must prove the complete field sequence and relevant constructor
and default-initializer facts. The current FBLint semantic API has not yet
established that evidence boundary. `host_endian_bytes` is also deferred:
native-endian binary I/O can be intentional for internal data, so a finding
needs context that distinguishes it from a portable file or protocol format.
`if_not_else` is deferred as a possible readability preference, not a
correctness issue; FreeBASIC has no universal branch-order convention to
justify the recommendation.

The [`Clippy stable lint index`](https://rust-lang.github.io/rust-clippy/stable/index.html)
defines this block around Rust-specific language and library APIs. FreeBASIC's
[`VALINT` reference](https://www.freebasic.net/wiki/KeyPgValint) also confirms
why `from_str_radix_10` is not a direct conversion: `VALINT` accepts numeric
prefixes and stops at the first unsuitable character instead of reporting the
strict parse result Clippy describes. No FBLint rule was added from this slice.

The inventory now has 1,609 assessed entries out of 3,093 and 1,484
unreviewed: 1,075 not applicable, 233 deferred, 297 partial, and 4 mapped.
The upstream audit remains incomplete.

## 2026-09-29: Implement a narrow UDT initialization analogue and review the next 30 Clippy rules

Revisited the deferred Clippy `field_reassign_with_default` case. Added
`FBL-DECL-024` as a partial analogue: for an explicitly selected run or the
style profile, it reports only when compiler-confirmed local UDT layout and
root-source bindings prove that every plain integer field is assigned a direct
integer literal in consecutive statements and declaration order. The UDT must
be defined in the analyzed file with a plain `Type` body; arrays, constructors,
field defaults, methods, partial or reordered assignment, nonliteral values,
and intervening statements are excluded. The rule recommends a positional
`Type<UDT>(...)` value initializer. It does not claim that FreeBASIC `Dim`
implements Rust's `Default` trait or model general field reassignment.

The new regression fixture expects one finding on the local declaration and
keeps aggregate-initialized, partial, interrupted, reversed, initialized-field,
constructor, array-field, strict-default, and compiler-less cases quiet. It
compiled and ran under the existing FBC64 compiler. The compiler semantic
reader now accepts signed symbol offsets so this rule's layout capture does
not invalidate other symbol facts for targets that use negative local offsets.
The FBC source and installed compiler binaries were not changed.

Reviewed the next 30 Clippy entries, from `implied_bounds_in_impls` through
`iter_next_slice`. Twenty-five are not applicable because they require Rust
traits, pattern matching, tuple structs, module/attribute syntax, or standard
iterator APIs absent from FreeBASIC; each inventory row records its own
reason. `integer_division_remainder_used` is a partial match for
`FBL-NUM-027`, which covers only compiler-confirmed integer division and not
the full division/remainder restriction. `inconsistent_struct_constructor`
and `items_after_statements` remain deferred as style analyses without current
control-flow or project-style evidence. `int_plus_one` remains deferred until
the analyzer can prove the rewrite preserves behavior at integer overflow
boundaries. `invalid_upcast_comparisons` also remains deferred: `FBL-NUM-020`
does not resolve explicit cast source and destination widths. The upstream
definitions are in the [Clippy stable lint index](https://rust-lang.github.io/rust-clippy/stable/index.html),
including its [`int_plus_one`](https://rust-lang.github.io/rust-clippy/stable/index.html#int_plus_one)
and [`invalid_upcast_comparisons`](https://rust-lang.github.io/rust-clippy/stable/index.html#invalid_upcast_comparisons) entries.

Validation: ruleset 2026.09.134 built with existing FBC64 1.20.4-1 using
`-w all`. The focused fixture produced exactly one `FBL-DECL-024` finding in
selected strict mode and in the style profile; strict default and
`--no-semantic` remained quiet. Proposed-rule, recurring-rule (84 exact
findings), source-repair, and product CLI suites passed. Strict self-lint of the
changed source and fixture files reported zero errors and 98 warnings, with no
new warnings in the added rule code; standalone include/global-state warnings
remain contextual. The recurring suite used FBC64 for fixture linking because
the installed FBC 1.20.4-2 linker has
the previously recorded invalid `fbextra.x` path; that compiler still
generated semantic sidecars. The upstream audit remains incomplete.

The inventory now has 1,639 assessed entries out of 3,093 and 1,454
unreviewed: 1,100 not applicable, 236 deferred, 299 partial, and 4 mapped.

## 2026-09-29: Review 30 Clippy iterator, numeric-style, and manual-helper rules

Reviewed the next 30 Clippy entries, from `iter_not_returning_iterator`
through `map_identity`. Twenty-eight are not applicable because they depend
on Rust iterator/collection traits, `Future`/`Result`/`Option`, slice APIs,
string conversion traits, or literal separators FreeBASIC does not support.
Each row has its own rationale. The official [Clippy stable lint index](https://rust-lang.github.io/rust-clippy/stable/index.html)
describes [`large_digit_groups`](https://rust-lang.github.io/rust-clippy/stable/index.html#large_digit_groups)
and [`manual_rem_euclid`](https://rust-lang.github.io/rust-clippy/stable/index.html#manual_rem_euclid);
FreeBASIC has no underscore-grouped numeric tokens or `rem_euclid` operation.

`many_single_char_names` is a partial match for `FBL-NAME-001`, which checks
only compiler-bound I, L, and O declarations rather than counting arbitrary
one-character names. `manual_strip` remains deferred: FreeBASIC has no
`strip_prefix`/`strip_suffix` routine, but an `Instr`/`Left`/`Mid` sequence can
express related intent, and a compiler-backed transformation would need to
prove that the checked prefix and removed prefix are the same under string,
encoding, and control-flow semantics.

The inventory now has 1,669 assessed entries out of 3,093 and 1,424
unreviewed: 1,128 not applicable, 237 deferred, 300 partial, and 4 mapped.
The upstream audit remains incomplete.

## 2026-09-29: Review 34 Clippy match, memory, documentation, and module rules

Reviewed the next 34 Clippy entries, from `map_or_identity` through
`module_name_repetitions`. Twenty-six are not applicable because they depend
on Rust-only `Option`/`Result`/iterator APIs, enum pattern matching, ownership
and `Drop`, traits, or Rust documentation attributes. The official [Clippy
stable index](https://rust-lang.github.io/rust-clippy/stable/index.html)
confirms the upstream semantics for [`match_bool`](https://rust-lang.github.io/rust-clippy/stable/index.html#match_bool),
[`match_overlapping_arm`](https://rust-lang.github.io/rust-clippy/stable/index.html#match_overlapping_arm),
and [`mixed_read_write_in_expression`](https://rust-lang.github.io/rust-clippy/stable/index.html#mixed_read_write_in_expression).

Seven candidates remain deferred rather than being dismissed: Boolean and
overlapping/repeated `Select Case` forms, private declaration documentation,
read/write side effects in one expression, and repeated namespace names. In
particular, the evaluation-order check needs verification against FBC's actual
language and lowering guarantees before FBLint can diagnose it. A follow-up
read of `ast-node-bop.bas` shows the current binary-operator loader evaluates
the left operand before the right, and its source warns that reordering
side-effecting logical operands can change results. The manual explicitly
documents order for `AndAlso`/`OrElse`, but no ordinary-operator guarantee was
found. This supports investigating a narrow clarity warning, not claiming that
current FBC operand order is nondeterministic. One entry,
`min_ident_chars`, is partial coverage by `FBL-NAME-001`, which only checks
compiler-bound I, L, and O names and does not implement Clippy's configurable
threshold or exemptions. Local FreeBASIC documentation also confirms that the
language has no user-declared generic type parameters or inline procedures;
those Rust-specific checks are not carried across by name alone.

The inventory now has 1,703 assessed entries out of 3,093 and 1,390
unreviewed: 1,154 not applicable, 244 deferred, 301 partial, and 4 mapped.
The upstream audit remains incomplete.

## 2026-09-29: Review 34 Clippy mutex, numeric, and Option rules

Reviewed the next 34 Clippy entries, from `multiple_bound_locations` through
`option_map_unit_fn`. Twenty-nine are not applicable because they rely on
Rust generic bounds, Cargo metadata, `unsafe`/ownership traits, mutex/atomic
types, or `Option`/iterator method chains absent from FreeBASIC. Four
FreeBASIC-relevant cases remain deferred: deciding when public function results
must be consumed, simplifying multiplication by negative one, identifying
statements with no effect, and proving that a procedure parameter is used only
to form recursive calls. The official [Clippy stable index](https://rust-lang.github.io/rust-clippy/stable/index.html)
documents the semantics and known limitations of [`neg_cmp_op_on_partial_ord`](https://rust-lang.github.io/rust-clippy/stable/index.html#neg_cmp_op_on_partial_ord),
[`no_effect`](https://rust-lang.github.io/rust-clippy/stable/index.html#no_effect),
and [`only_used_in_recursion`](https://rust-lang.github.io/rust-clippy/stable/index.html#only_used_in_recursion).

`neg_cmp_op_on_partial_ord` is partial coverage by `FBL-BOOL-021`: that rule
only recommends inversion for compiler-confirmed integer comparisons, where
the inverse is equivalent. It deliberately excludes floating-point values,
for which NaN makes a negated relation differ from its apparent inverse.

The inventory now has 1,737 assessed entries out of 3,093 and 1,356
unreviewed: 1,183 not applicable, 248 deferred, 302 partial, and 4 mapped.
The upstream audit remains incomplete.

## 2026-09-29: Review 34 Clippy pointer, precedence, and range rules

Reviewed the next 34 Clippy entries, from `option_option` through
`read_zero_byte_vec`. Thirty depend on Rust-specific `Option`/`Result` and
iterator APIs, ownership and pattern matching, pointer helper methods, or
`Vec` capacity semantics absent from FreeBASIC. Three are deferred rather
than rejected: general operator-precedence readability, shift/mask precedence,
and pointer casts that alter pointee constness. The last is a possible safety
check because FreeBASIC supports `Const`-qualified pointers, but it needs
compiler-bound qualifier facts and cast tests. The official [Clippy stable
index](https://rust-lang.github.io/rust-clippy/stable/index.html) documents
[`overly_complex_bool_expr`](https://rust-lang.github.io/rust-clippy/stable/index.html#overly_complex_bool_expr),
[`precedence_bits`](https://rust-lang.github.io/rust-clippy/stable/index.html#precedence_bits),
and [`ptr_cast_constness`](https://rust-lang.github.io/rust-clippy/stable/index.html#ptr_cast_constness).

`overly_complex_bool_expr` is partial coverage by `FBL-BOOL-020`, which only
removes redundant Boolean identity operands. Broader absorption, contradiction,
and tautology checks remain outside that rule.

The inventory now has 1,771 assessed entries out of 3,093 and 1,322
unreviewed: 1,213 not applicable, 251 deferred, 303 partial, and 4 mapped.
The upstream audit remains incomplete.

## 2026-09-29: Implement compiler-backed Clippy neg_multiply subset

Implemented opt-in FBL-NUM-036 for Clippy's neg_multiply. The rule uses
complete FBC expression spans and resolved AST operator/type facts, then accepts
only an exact source literal -1 multiplied by a simple signed integer
variable of the same known width. It handles both operand orders and grouping
parentheses. Unsigned, floating, promoted or mixed-width operands, calls,
casts, computed negative values, overloaded UDT operators, unknown target-sized
Integer widths, incomplete spans, and compiler-less analysis remain excluded.
The inventory now marks this upstream entry partial with those boundaries.

Validation covered both positive operand orders, parenthesized forms and
LongInt and target-sized Integer when its width is known, plus negative
fixtures for unsigned, floating, promoted-width, computed/cast, call,
overloaded-operator, and unknown-target-width cases. The overload fixture
compiled with FBC 1.20.4-2. Ruleset 2026.09.135 built with FBC64 1.20.4-1
using -w all. The complete proposed-rule and product-CLI regression suites
passed. Compiler-backed strict lint of all four new fixtures produced zero
warnings and errors. Strict self-lint of the two changed implementation files
without semantic analysis produced 14 existing warnings outside the new
helper code; the separate no-semantic fixture pass also showed why the new
rule requires FBC type facts.

The inventory remains at 1,771 assessed entries out of 3,093 with 1,322
unreviewed: 1,213 not applicable, 250 deferred, 304 partial, and 4 mapped.
The upstream audit remains incomplete.

## 2026-09-30: Implement compiler-backed Clippy len_zero subset

Implemented opt-in FBL-STR-017 for compiler-confirmed dynamic String length
checks against zero. It requires a built-in equality or inequality node, the
exact literal `0`, a direct source variable binding, and an authoritative
dynamic-String type fact from complete FBC 1.20.4 schema-12 semantic output.
It accepts either operand order, grouping parentheses, and the legacy `$`
String type suffix. Fixed-width strings,
WString/ZString values, arrays, pointers, call results, computed lengths or
values, non-zero comparisons, overloaded comparisons, multiline or
colon-separated source, block-comment lines, non-ASCII source, and
compiler-less analysis remain excluded. The diagnostic suggests comparing the
String directly with `""` for clarity and does not offer an automatic fix.

Validation covered five positive equality/inequality forms across a parameter,
a module-level variable and a legacy `$`-suffixed local, including reversed
operands and grouping parentheses. Safe controls covered fixed-width, wide,
zero-terminated and array values, a String-returning call, non-zero and
computed comparisons, and a direct empty-string comparison. The positive,
safe, compiler-less, default-selection, and explanation checks passed in the
proposed-rule suite. The full proposed-rule regression suite and product CLI
suite passed. FBC64 1.20.4-1 built ruleset 2026.09.136 with `-w all`; strict
self-lint completed with 171 warnings across three large implementation files,
none in the new helper ranges. Moving the existing deferred `len_zero` entry to
partial coverage does not increase the reviewed-entry count: the ledger remains
at 1,771 assessed of 3,093, with 1,322 unreviewed, 1,213 not applicable, 249
deferred, 305 partial, and 4 mapped. The upstream audit remains incomplete.

## 2026-09-30: Review first 38 remaining Clang Static Analyzer checks

Reviewed 38 consecutive unreviewed clang-analyzer entries, from
`clang-analyzer-cplusplus.ArrayDelete` through
`clang-analyzer-security.ArrayBound`. Seventeen are not applicable because
they require C++ moved-from state, Clang nullability annotations, Fuchsia
handles, Objective-C/Cocoa, Apple kernel, or macOS API models that FreeBASIC
does not provide. Nineteen remain deferred because FreeBASIC has meaningful
counterparts that need real semantic or data-flow analysis: `New`/`Delete` and
placement allocation, dynamic-String pointer invalidation, abstract/virtual
dispatch, enum casts, C variadic arguments, object initialization, MPI and
Unix APIs, layout padding, fixed-address pointers, or taint propagation.
FreeBASIC's support for these constructs is documented in its manuals for
[abstract methods](https://www.freebasic.net/wiki/KeyPgAbstract),
[variadic procedures](https://www.freebasic.net/wiki/ProPgVariadicArguments),
and [New/Delete, including placement allocation](https://www.freebasic.net/wiki/ProPgNewDelete).

Two checks have partial FBLint coverage. Clang `deadcode.DeadStores` maps to
`FBL-DATA-006`, which uses exact compiler symbol bindings for straight-line
overwritten writes to local scalar variables but deliberately skips control
flow and aliases. Clang `security.ArrayBound` maps to `FBL317`, which checks
direct literal indexes against parsed fixed-array declarations, but does not
analyze pointer arithmetic, heap regions, symbolic indexes, taint, or paths.
The official [Clang Static Analyzer checker reference](https://clang.llvm.org/docs/analyzer/checkers.html)
confirms these broader behaviors.

A probe using FBC 1.20.4-2 on a fixed-array fixture confirmed that the current
schema-12 sidecar records compiler symbols, bindings, and expression spans,
but exports no array-dimension bounds. `FBL317` therefore remains partial;
compiler bindings help resolve names, but the present sidecar cannot supply
the missing bounds or path-sensitive range facts without a compiler-side
schema change.

The inventory now has 1,809 assessed entries out of 3,093 and 1,284
unreviewed: 1,230 not applicable, 268 deferred, 307 partial, and 4 mapped.
The upstream audit remains incomplete.

## 2026-09-30: Implement partial Clang enum-cast range checking

Added opt-in FBL-ENUM-002 as a deliberately narrow counterpart to Clang's
`clang-analyzer-optin.core.EnumCastOutOfRange`. It requires authoritative FBC
1.20.4 schema-12 symbol bindings and exact compiler expression spans. Since
the sidecar does not export enumerator constant values, the linter reconstructs
values only for simple enum declarations with direct signed-decimal initializers
and implicit increments. It reports only a direct, single-line
`Cast(EnumName, signedDecimalLiteral)` whose compiler-confirmed enum type has no
matching enumerator. Probable flag enums whose values are all zero or positive
powers of two are skipped.

Computed enumerators, macros, qualified targets, conditional or included source,
unsupported preprocessor directives or declaration syntax, incomplete semantic
models, computed cast inputs, and compiler-less runs remain excluded. This is
partial diagnostic coverage, not general enum constant evaluation or range
analysis. The checker is selected explicitly; it is not part of default linting.

Regression coverage checks below-range, gap, and above-range casts against a
sparse enum, while accepting declared values, sequential and negative implicit
members, probable flag combinations, computed members and inputs, and casts to
non-enum types. It also checks opt-in selection, compiler-less silence, and the
rule explanation. The proposed-rule and product CLI suites passed. FBC64
1.20.4-1 built ruleset 2026.09.137 with `-w all`. Strict self-lint of the three
changed implementation files and two fixtures exited successfully with no
errors; its 98 warnings are in pre-existing routines outside the new helpers.

The inventory remains at 1,809 assessed entries out of 3,093 and 1,284
unreviewed: 1,230 not applicable, 267 deferred, 308 partial, and 4 mapped.
The upstream audit remains incomplete.

## 2026-09-30: Extend compiler-backed floating loop-counter coverage

Reviewed Clang's `security.FloatLoopCounter`, which warns on floating-point
loop counters, and its related `bugprone-float-loop-counter` and CERT FLP30-C
checks. The existing FBL-LOOP-010 is a partial counterpart: it warns on
compiler-confirmed `Single` or `Double` induction variables rather than trying
to prove that a particular increment sequence stalls. This matches the
upstream checker's type-based policy ([Clang Static Analyzer reference](https://clang.llvm.org/docs/analyzer/checkers.html),
[clang-tidy reference](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/float-loop-counter.html)).

Extended the source check to handle explicitly continued `For` headers where
`To` appears on the next physical line. Predeclared counters whose `TYPE` alias
resolves to a built-in floating type are covered through the compiler's
variable and symbol-type facts. Direct inline `As Single` and `As Double`
counters remain detectable without the semantic sidecar. The rule still skips
unsupported or incomplete declarations and does not claim to prove a specific
loop will fail to advance.

Regression cases cover six findings: inline, local, shared, and aliased
floating counters, plus continued predeclared and inline headers. Safe cases
include ordinary integer counters and a floating `Step` with an integer
counter. The compiler-backed fixture reports exactly six diagnostics, the
compiler-less run reports only the two directly declared built-in floating
counters, and the safe fixture reports none. The full proposed-rule and
product CLI suites passed. FBC64 1.20.4-1 built ruleset 2026.09.138 with
`-w all`. Strict lint of the four changed FreeBASIC files exited successfully
with no findings in the modified loop helpers; its 16 total warnings include
the two expected compiler-less findings in the unsafe fixture.

The inventory now has 1,810 assessed entries out of 3,093 and 1,283
unreviewed: 1,230 not applicable, 267 deferred, 309 partial, and 4 mapped.
The upstream audit remains incomplete.

## 2026-09-30: Review remaining Clang security and Unix checkers

Reviewed the next 34 previously unreviewed Clang Static Analyzer checks,
covering `security.cert.env.InvalidPtr`, the remaining insecure-API and
security checks, the Unix API, memory, string, errno, and stream checks, and
`webkit.NoUncountedMemberChecker`. `security.FloatLoopCounter` was already
assessed in the preceding entry and was not counted again. The official
[Clang checker reference](https://clang.llvm.org/docs/analyzer/checkers.html)
describes these rules as a mix of API-use checks and stateful analyses of
pointer lifetimes, C varargs, allocation ownership, stream state, call
ordering, and argument constraints.

Thirty checks remain deferred rather than being dismissed as irrelevant.
FreeBASIC programs can use C and POSIX APIs, and FBC implements `va_list`,
`va_start`, `va_end`, and `va_arg`; those are meaningful potential checks.
However, these cases need compiler-confirmed external API identity and, for
many rules, lifetime, allocation-provenance, constant-flag, or control-flow
facts that current FBLint checks do not establish. The two `vfork` checks
remain separate: one warns on use of the API, while the other checks the
restricted operations allowed in the child process.

Two checks have deliberately narrow partial counterparts. `unix.BlockInCriticalSection`
partially overlaps `FBL-PAIR-001` and `FBL-PAIR-002`: FBLint tracks mutex lock
balance and warns on calls documented as blocking or callback-capable, but it
does not model Clang's built-in blocking API set or its lock-state analysis.
`unix.MismatchedDeallocator` partially overlaps `FBL-PTR-032`, which catches
a direct local `New`/`Delete[]` mismatch for destructor-bearing UDTs; it does
not check C `malloc`/`free` or general cross-family ownership. The
Objective-C decoding check and WebKit reference-counting check are not
applicable to FreeBASIC's language and runtime model.

The inventory now has 1,844 assessed entries out of 3,093 and 1,249
unreviewed: 1,232 not applicable, 297 deferred, 311 partial, and 4 mapped.
The upstream audit remains incomplete.

## 2026-09-30: Add a compiler-backed gets review warning

Added `FBL-SEC-011` as a conservative partial counterpart to Clang's
[`security.insecureAPI.gets` checker](https://clang.llvm.org/clang-analyzer/checkers.html#security-insecureapi-gets). It requires FBC 1.20.4's complete schema-12 model, an exact binding for the direct call token, and a procedure symbol. It excludes a resolved procedure when any module in the model supplies a body, so a local function named `gets` is not treated as the C API.

The semantic sidecar does not export a declaration's external `Alias` linker
name. The warning therefore asks users to verify that the procedure spelled
`gets` is actually mapped to the unsafe C API; it does not claim that identity
is proven. Calls without complete semantic evidence are skipped. Regression
tests cover a C-aliased prototype, local implementations in the root and an
included file, comments, strings, a longer identifier, and the quiet behavior
when semantic analysis is disabled.

The assessed and unreviewed totals remain unchanged. Dispositions now include
1,232 not applicable, 296 deferred, 312 partial, and 4 mapped. The upstream
audit remains incomplete.

## 2026-09-30: Resolve effective ByVal mode for parameter-write checks

The already-assessed Rubberduck `AssignedByValParameter` row exposed a real
coverage gap: the old parser recognized only a source-written `ByVal` token,
even though FBC determines omitted parameter modes from the active language
settings and the parameter type. FBL-DATA-004 now joins exact schema-12
binding references to compiler symbol attributes. FBC's parameter-variable
flags distinguish effective ByVal from ByRef, so the rule recognizes omitted
ByVal modes without hardcoding type or dialect defaults. Compiler-less and
incomplete-model runs preserve the former explicit-ByVal-only behavior.

The fixture now checks direct and compound assignments and `For` counters on
implicit integer parameters, which FBC resolves as ByVal in the active
configuration, while an omitted String parameter resolved ByRef remains
quiet. The compiler-backed run reports eight parameters; `--no-semantic`
continues to report only the five explicitly spelled ByVal cases. The
inventory row remains `partial`: pointer/member/index writes and assignments
hidden in macros, assembly, or inactive conditional-preprocessor branches are
still outside the implemented subset. Because this improves an existing row,
the count of unreviewed upstream entries is unchanged at 1,249; the full audit
remains active.

## 2026-09-30: Review the next 25 clang-tidy entries

Reviewed the next 25 unreviewed clang-tidy entries, from
`clang-analyzer-webkit.RefCntblBaseVirtualDtor` through
`cppcoreguidelines-no-suspend-with-lock`, against their individual check
definitions and the FreeBASIC language model. Twelve are not applicable:
WebKit reference-count annotations, C++ lambda captures and coroutines,
C-array-to-standard-container modernization, C++ const/reference field
assignment semantics, C++ forwarding references, and C++ exception
specifications have no direct FreeBASIC construct.

Three entries have partial counterparts already in FBLint. `FBL312` reports
parser-confirmed local reads before assignment; FreeBASIC normally initializes
local storage, while the explicit `= Any` initializer opts out, so the rule
does not warn on every declaration without an initializer. `FBL-INC-006`
warns about mutable `DIM SHARED` and `COMMON SHARED` storage in public
include files, but not all mutable globals. `FBL-PP-001` through
`FBL-PP-003` cover macro precedence, repeated side-effecting arguments, and
multi-statement macro hazards, not the wider recommendation to replace macros
with language constructs. The [FreeBASIC initialization](https://www.freebasic.net/wiki/ProPgInitialization),
[`Any` initializer](https://www.freebasic.net/wiki/KeyPgAny), and
[preprocessor rule definitions](RULES.md) document these boundaries.

Ten useful checks remain deferred for implementation or deeper semantic
review: unsafe imported C/POSIX calls, post-tested loops, GOTO control flow,
assignment-operator contracts, implicit conversion constructors, virtual
overrides, cross-module global initialization, constant-macro-to-enum
conversion, C allocation APIs, and public class fields. In particular,
FreeBASIC has both pre- and post-tested `DO...LOOP` forms, recommends against
overusing `GOTO`, permits implicit conversion constructors, and supports
module constructors; those semantics need targeted rules rather than blanket
C++ spellings. See the upstream [`avoid-do-while`](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/avoid-do-while.html),
[`avoid-goto`](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/avoid-goto.html),
[`interfaces-global-init`](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/interfaces-global-init.html),
and [macro guidance](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/macro-usage.html).

The inventory now has 1,869 assessed entries out of 3,093, with 1,224
unreviewed: 1,244 not applicable, 306 deferred, 315 partial, and 4 mapped.
This is audit progress only; no linter implementation changed in this batch.

## 2026-09-30 follow-up: Implement a compiler-backed GOTO subset

The clang-tidy `cppcoreguidelines-avoid-goto` entry is now `partial`, not
deferred. `FBL101` no longer warns on every line-leading `GOTO`. It requires an
authoritative schema-12 FBC model, an exact compiler-resolved label-reference
span, and a unique root label declaration earlier in source order. It covers
named labels, numeric QB labels, statement-leading jumps, inline `THEN`/`ELSE`
jumps, and colon-separated statements. Forward cleanup jumps and `On Error
Goto` stay quiet. Ambiguous or unresolved bindings, compiler-less runs, and
lines whose block comments shift source columns are also excluded. This is a
tested back-edge subset; it does not assess all GOTO uses or prove that a
structured replacement preserves behavior.

Regression fixtures cover three named back-edges, a numeric QB back-edge,
forward jumps, `On Error Goto`, string contents, exact diagnostic lines, and
quiet compiler-less runs. Both fixtures compile with `fbc64.exe -w all`; the
semantic tests use the installed `fbc.exe` 1.20.4-2. No FBC source or binary
changed. The proposed-rule, recurring-rule (84 exact findings), repair, and
product-CLI suites pass. Strict lint over the changed FreeBASIC files reports
zero errors; warnings are existing linter/include findings plus expected
diagnostics from the intentionally unsafe fixtures. The new helper is below
FBLint's 32-branch complexity limit.

The inventory remains at 1,869 assessed entries out of 3,093, with 1,224
unreviewed. Dispositions are now 1,244 not applicable, 305 deferred, 316
partial, and 4 mapped. The upstream audit remains incomplete.

## 2026-09-30: Review clang-tidy ownership, bounds, and object entries

Reviewed the next 25 entries, from `cppcoreguidelines-owning-memory` through
`fuchsia-multiple-inheritance`. Six are not applicable: C++ constructor
member-initializer lists, implicit array-to-pointer decay, rvalue-reference
parameters, scoped `enum class`, anonymous namespaces in headers, and multiple
inheritance do not have corresponding FreeBASIC constructs. FreeBASIC array
parameters pass descriptors, and calls explicitly use array syntax
([array parameter rules](https://www.freebasic.net/wiki/ProPgPassingArrays)).

Seven are partial. Existing FBLint checks cover erased-pointer API and selected
lifetime cases (`FBL-API-006`, `FBL-PTR-006`, `FBL-PTR-011`, `FBL-PTR-012`,
`FBL-PTR-032`); proven out-of-range and selected raw-pointer indexing
(`FBL317`, `FBL-PTR-019`); invalid constant array indices (`FBL317`); `Any Ptr`
and direct-allocation pointer arithmetic (`FBL-PTR-013`, `FBL-PTR-025`);
compiler-confirmed Const-discarding pointer conversions (`FBL426`); and
selected lossy or pointer/integer casts (`FBL-NUM-024`, `FBL-PTR-014`,
`FBL-PTR-026`, `FBL-PTR-029`, `FBL-PTR-030`). These do not ban every
construct in the same broad style profiles as the upstream checks. The source
definitions are the clang-tidy [owning-memory](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/owning-memory.html),
[bounds](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/pro-bounds-avoid-unchecked-container-access.html),
[constant-index](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/pro-bounds-constant-array-index.html),
[pointer-arithmetic](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/pro-bounds-pointer-arithmetic.html),
and [cast](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/pro-type-reinterpret-cast.html)
checks.

Twelve remain deferred because they have FreeBASIC meaning but no complete,
tested analogue yet: fields explicitly left uninitialized with `= Any`;
unchecked hierarchy downcasts; stale union-member
reads; C-style variadic calls and extraction; derived-to-base value slicing;
language-specific special-member consistency; repeated constructor values
that could become field initializers; virtual-destructor accessibility;
Darwin `OSSpinlock` and `dispatch_once_t` API rules; and Fuchsia's default-
argument declaration and call policies. FreeBASIC initializes data by
default unless `Any` opts out ([initializers](https://www.freebasic.net/wiki/ProPgInitialization));
supports explicit hierarchy casts and virtual destructors
([`Extends`](https://www.freebasic.net/wiki/KeyPgExtends),
[`Virtual`](https://www.freebasic.net/wiki/KeyPgVirtual)); supports unchecked
C-style variadics ([variadic arguments](https://www.freebasic.net/wiki/ProPgVariadicArguments));
and explicitly overlays union storage ([`Union`](https://www.freebasic.net/wiki/KeyPgUnion)).
The Darwin checks are target-specific imported APIs. FreeBASIC also supports
optional arguments, while clang-tidy's Fuchsia checks are style policy rather
than a language safety restriction ([function parameters](https://www.freebasic.net/wiki/KeyPgFunction)).

The inventory now has 1,894 assessed entries out of 3,093, with 1,199
unreviewed: 1,250 not applicable, 317 deferred, 323 partial, and 4 mapped.
This batch changed audit dispositions only; no new FreeBASIC rule or FBC
source was changed. The deferred items are recorded as implementation work,
not treated as completed coverage.

## 2026-09-30: Implement a compiler-bound C variadic-call subset

The clang-tidy `cppcoreguidelines-pro-type-vararg` entry now maps partially to
opt-in `FBL-API-007`. The compiler sidecar does not serialize the procedure's
variadic parameter mode, so the rule parses only a single-line root-source
`DECLARE SUB` or `DECLARE FUNCTION` with an explicit `CDECL` convention and a
terminal `...`. FBC 1.20.4 schema-12 binding and symbol-class facts must bind
that declaration to a procedure symbol and resolve the direct call identifier
to the same symbol. This avoids reporting calls based on procedure names alone.

The supported subset reports direct `identifier(...)` calls, including `Sub`
calls and nested calls. It does not inspect `va_arg`, `CVA_ARG`, indirect
function-pointer calls, declarations in included headers, or continued
declarations and calls. Unsupported, ambiguous, incomplete, or compiler-less
analysis stays quiet. The new regressions cover exact positive call locations,
nested calls, `Sub` calls, fixed-arity CDECL calls, comment/string lookalikes,
default opt-in behavior, and compiler-less operation.

The earlier compiler/string regression was also rerun: the fake compiler
claims remain absent; only the literal `#cmdline "-w none"` triggers
`FBL-COMP-003`; the two legitimate oversized built-in `Chr` literals trigger
`FBL-STR-007`; and five compiler-resolved dynamic-String self-appends trigger
`FBL-STR-008`. Compiler-less analysis stays quiet for those semantic checks.
The missing-dialect fixture's stale header was corrected to match the retired
`FBL-COMP-004` diagnostic. Targeted checks passed. The full proposed-rule suite
was stopped after several minutes without a result, so it is not counted as a
passing run. No FBC source was changed.

The inventory remains at 1,894 assessed entries out of 3,093, with 1,199
unreviewed. Dispositions are now 1,250 not applicable, 316 deferred, 324
partial, and 4 mapped. The upstream audit remains incomplete.

## 2026-09-30: Bind FBL428 pointer-size findings to compiler facts

FBL428 no longer treats pointer-like identifier spelling as evidence. It now
requires FBC 1.20.4 schema-12 binding records and compiler symbol facts, and
reports only a direct `SizeOf(identifier)` whose exact source binding resolves
to a variable or parameter with pointer depth. The regression fixture verifies
positive findings for an ordinarily named local pointer and a pointer
parameter, while a scalar named `ptr`, `SizeOf(*pointer)`, a pointer type
expression, and a string lookalike stay quiet. Compiler-less analysis also
stays quiet. The finding remains advisory because the compiler cannot tell
whether measuring the pointer itself is intentional.

This improves precision for the existing partial `bugprone-sizeof-expression`
and `cert-arr39-c` mappings; it does not add a new upstream disposition.
FBL-MEM-003 remains source-text based, and broader byte-versus-element-count,
pointer-arithmetic, constant, array, and loop-bound cases remain uncovered.
The inventory is therefore still at 1,894 assessed entries out of 3,093, with
1,199 unreviewed. FBC source was not changed.

## 2026-09-30: Audit the remaining clang-tidy modernize checks

Reviewed all 49 previously unreviewed entries in the clang-tidy modernize
family. Forty-two are not applicable because they depend on C++ syntax,
standard-library facilities, or ownership/exception models that FreeBASIC
does not expose. Three are partial matches: C-style cast safety is covered
only for discarded pointer constness by FBL426; Boolean-literal cleanup
covers only the compiler-confirmed IIf subset in FBL-BOOL-024; and ignored
status results are covered only for known APIs by FBL-RET-008.

Three checks remain deferred as concrete FreeBASIC candidates: converting
safe groups of preprocessor constants to enums, consolidating repeated UDT
field initializers, and requiring Override on compiler-confirmed virtual
overrides. These need semantic evidence rather than spelling-only checks. In
particular, the clang-tidy override check exists to have the compiler reject
an override whose base signature later changes; FreeBASIC has the optional
Override attribute for the same compile-time guarantee
([clang-tidy use-override](https://clang.llvm.org/extra/clang-tidy/checks/modernize/use-override.html),
[FreeBASIC Override](https://www.freebasic.net/wiki/KeyPgOverride)).

The inventory now has 1,943 assessed entries out of 3,093, with 1,150
unreviewed: 1,292 not applicable, 319 deferred, 328 partial, and 4 mapped.

## 2026-09-30: Implement the compiler-backed mixed-sign comparison subset

FBL-NUM-004 no longer searches source text for `UINTEGER -` or a declaration
combined with `-1`. It now walks FBC 1.20.4 schema-12 built-in comparison
spans, checks exact compiler-bound references and symbol classes, and uses
the compiler's type identities. The supported subset is direct variable or
parameter comparisons between Integer/UInteger and LongInt/ULongInt; Long and
ULong are included only when the known 32-bit Windows target makes their
widths explicit. Constants, compound/member/array/cast operands, Byte/UByte
and Short/UShort comparisons promoted to signed Integer, QB mode, overloaded
operators, incomplete semantic data, and compiler-less analysis stay quiet.

The fixture verifies three positive pairs, promoted/safe and same-sign cases,
a constant operand, and the compiler-less boundary. The Windows target reports
all three supported pairs; Linux reports the two fixed-width/native-type pairs
and stays quiet for Long/ULong where native width is unknown. The default
strict-profile run reports exactly the three Windows findings, and the
compiler-less run remains quiet. The full proposed-rule, product-CLI, and
repair regression suites pass. Strict lint covered all four changed FreeBASIC
files: zero errors and 101 broader-source warnings, with no findings in the
new detector or fixture. A focused FBL-NUM-004-only scan over all 11 linter
source files found no mixed-sign comparisons. The recurring-rule suite could
not be counted as a pass: FBC 1.20.4-2's linker rejects its
`C:\FreeBASIC\..\lib\freebasic\win64\fbextra.x` script path. With FBC64
1.20.4-1, the suite reaches its first fixture but sees additional
FBL-BOOL-013/014/015 findings; the preserved `.142` executable produces the
same findings, so this is not a `.143` regression. The installed executable
is ruleset `2026.09.143`, built
with FBC64 1.20.4-1 and verified using FBC 1.20.4-2; its SHA-256 is
`1967D487361164DF45B628AE2DE11462E7AB42C0B64C4078B524BC6C637CA5AA`. The
previous `.142` executable is preserved at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.142-before-2026.09.143.exe`.

The clang-tidy `modernize-use-integer-sign-comparison` inventory entry is now
partial and maps to FBL-NUM-004. FBC source remains unchanged.

## 2026-09-30: Extend FBL-NUM-004 through FBC integer promotions

The upstream check recommends safe replacements for comparisons between
signed and unsigned integers ([clang-tidy documentation](https://clang.llvm.org/extra/clang-tidy/checks/modernize/use-integer-sign-comparison.html)).
FBL-NUM-004 now follows FBC 1.20.4's integer ranks, small-integer promotions,
and common-type selection for direct compiler-confirmed variable/parameter
comparisons. It reports only when the common comparison type is unsigned,
including cross-width cases such as a signed `Byte` compared with `UInteger`.
It leaves comparisons quiet when FBC resolves both operands to a signed common
type.

When the native integer width is known, the rule models that width exactly.
When it is unknown, the rule evaluates both supported FBC widths and reports
only pairs that convert the signed operand to unsigned on both. This preserves
the target-dependent `Long`/`ULong` boundary instead of assuming a host width.
The analyzer still requires schema-12 expression spans, exact binding and
symbol facts, simple direct operands, and a built-in comparison; constants,
compound/member/array operands, casts, overloads, QB dialect, and incomplete or
compiler-less analysis remain out of scope.

The semantic fixture now expects eight findings for the known 32-bit Windows
target and six for unknown-width Linux; compiler-less analysis remains quiet.
The full proposed-rule, product-CLI, and repair regression suites pass. Strict
lint of the changed FreeBASIC source and fixture reports zero errors; the
source retains 15 broader warnings and the fixture's eight expected findings,
with no warning in the new promotion helpers. The recurring-rule suite still
stops on the previously recorded unrelated FBL-BOOL-013/014/015 fixture
findings, with no new FBL-NUM-004 report. The candidate was built with FBC64
1.20.4-1 and verified with FBC 1.20.4-2. Installed
`C:\fblint\fb_linter.exe` is ruleset `2026.09.144`, SHA-256
`72223BBEE2A8482839846E492C59D8D36284D3DA984B5B29668918985641E28C`.
The previous `.143` executable is preserved at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.143-before-2026.09.144.exe`
with SHA-256
`1967D487361164DF45B628AE2DE11462E7AB42C0B64C4078B524BC6C637CA5AA`.
FBC source remains unchanged.

## 2026-09-30: Resolve external aliases for unsafe C string APIs

Clang's `insecureAPI.gets` warns on uses of [`gets`](https://clang.llvm.org/extra/clang-tidy/checks/clang-analyzer/security.insecureAPI.gets.html), and `insecureAPI.strcpy` warns on uses of [`strcpy` and `strcat`](https://clang.llvm.org/extra/clang-tidy/checks/clang-analyzer/security.insecureAPI.strcpy.html). FBL-SEC-011 no longer warns from the source procedure name alone. It now requires a direct compiler-bound procedure call, complete schema-12 body facts proving no implementation is present, one unambiguous root-source declaration, and a plain `ALIAS` string exactly equal to `gets`. This also catches a differently named FreeBASIC declaration that aliases `gets`.

Added FBL-SEC-012 for the same compiler-bound declaration subset when the explicit external alias is exactly `strcpy` or `strcat`. Both checks skip local implementations, nonmatching aliases, incomplete semantics, and compiler-less runs. The tests cover direct and renamed unsafe imports, local lookalikes, a nonmatching external alias, and disabled semantic analysis. The parser intentionally skips declarations supplied only by included headers, indirect calls, call names split from their opening parenthesis across lines, escaped/computed alias values, and alias literals split onto a separate continuation line; those remain outside the proven subset.

The audit inventory now maps `insecureAPI.strcpy` to FBL-SEC-012 as partial rather than deferred. There are still 3,093 entries and 1,150 unreviewed; this change moves one entry from deferred to partial and does not materially change the overall audit completion percentage. FBC source remains unchanged.

## 2026-09-30: Cover external aliases in included headers and legacy C memory APIs

The schema-12 binding records include the source path and span for each declaration. Fblint now retains those locations, only when one of the external-API rules is selected and only for compiler-confirmed procedure symbols. The new table is separate from root-source binding facts, so existing analyses that intentionally inspect only the root file keep their prior behavior. An included declaration is accepted only when its source location is unique; ambiguous declarations, root/include duplicates, invalid semantic output, and procedures with bodies remain quiet.

FBL-SEC-011 and FBL-SEC-012 now recognize the same exact literal `ALIAS` declarations when they live in an included `.bi` file. Added FBL-SEC-013 for direct compiler-bound calls whose exact aliases are `bcmp`, `bcopy`, or `bzero`, matching Clang's [`insecureAPI.bcmp`](https://clang.llvm.org/extra/clang-tidy/checks/clang-analyzer/security.insecureAPI.bcmp.html), [`insecureAPI.bcopy`](https://clang.llvm.org/extra/clang-tidy/checks/clang-analyzer/security.insecureAPI.bcopy.html), and [`insecureAPI.bzero`](https://clang.llvm.org/extra/clang-tidy/checks/clang-analyzer/security.insecureAPI.bzero.html) checks. These Clang checks warn on use; fblint preserves that narrow behavior rather than trying to infer memory safety from argument values.

The regression fixtures cover included `gets`, `strcpy`, `bcmp`, `bcopy`, and `bzero` imports, local same-named procedure lookalikes, and compiler-less mode. Proposed-rule, product-CLI, and repair regressions pass. Strict lint of the six changed FreeBASIC files reports zero errors; the include test deliberately carries its five expected SEC warnings. The three new Clang entries are now partial mappings to FBL-SEC-013: inventory totals remain 3,093, with 315 deferred, 332 partial, and 1,150 unreviewed. The work does not materially change overall audit completion. FBC source remains unchanged.

The candidate was built with FBC64 1.20.4-1 and its semantic regression suite used FBC 1.20.4-2. Installed `C:\fblint\fb_linter.exe` is ruleset `2026.09.146`, SHA-256 `6A1218E4AD47E44D7CA344A8AF3E2F289F8F1152A3CB3480E1244EC726B907FA`. The previous `.145` executable is preserved at `C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.145-before-2026.09.146.exe`, SHA-256 `086F2CDCF743E6CF287F21C3563D56C8654E65EBDF17DD4F40A25AC683DB2426`.

## 2026-09-30: Close Python-only Pylint rules and add physical EOF checks

This audit pass classifies Pylint C0200 through C0209 as not applicable to
FreeBASIC. These checks depend on Python-specific constructs and contracts,
including `enumerate`, dictionaries, classmethod/metaclass receivers,
`__slots__`, `str.split(maxsplit=...)`, Python set iteration, and f-strings.
Each inventory row records its individual rationale and official upstream
source.

Added FBL-FMT-001 for nonempty source files not marked as UTF-16/UTF-32 by a
recognized BOM whose final physical byte is not CR or LF. Added FBL-FMT-002
for one or more blank lines after the final source line, recognizing CR, LF,
and CRLF as physical line endings and allowing spaces or tabs on the trailing
blank line. The checks use raw source bytes because normalized source lines
cannot distinguish these cases. Empty files and files with recognized
UTF-16/UTF-32 BOMs are excluded. Pylint C0304 maps partially to FBL-FMT-001,
and C0305 maps partially to FBL-FMT-002. Pylint C0303
maps partially to existing FBL001, which detects trailing spaces and tabs but
does not claim all Unicode whitespace forms. See the upstream documentation
for [C0303](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/trailing-whitespace.html),
[C0304](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/missing-final-newline.html),
and [C0305](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/trailing-newlines.html).

The inventory remains at 3,093 entries. This pass moved 10 entries from
unreviewed to not applicable and 3 from unreviewed to partial, reducing the
unreviewed count from 1,150 to 1,137. Current totals are 315 deferred, 4
mapped, 1,302 not applicable, 335 partial, and 1,137 unreviewed.

Regression coverage verifies missing final newline, one valid final newline,
trailing blank lines with whitespace, empty input, and UTF-16 exclusion. The
proposed-rule, product-CLI, and repair regression suites pass. Strict lint of
`fb_linter.bas` and the generated rule catalog reports zero errors and 22
broader-source warnings. FBC source remains unchanged.

The candidate was built with FBC64 1.20.4-1. Its semantic regression suite
used FBC 1.20.4-2. Installed `C:\fblint\fb_linter.exe` is ruleset
`2026.09.147`, SHA-256
`F22A13E9B288107EAF705BF5C9811C26DB53F3C42F1EF77256B60193E1D75676`. The
previous `.146` executable is preserved at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.146-before-2026.09.147.exe`,
SHA-256 `6A1218E4AD47E44D7CA344A8AF3E2F289F8F1152A3CB3480E1244EC726B907FA`.

## 2026-09-30: Detect mixed source line endings and close Python import rules

Added FBL-FMT-003 to report the first source line whose physical terminator
differs from the first terminator in the file. It recognizes CR, LF, and CRLF
from the physical-line records already retained by the source cache, ignores
unterminated final lines, and skips BOM-marked UTF-16/UTF-32 input. It reports
only mixed endings; it does not impose a project-wide preferred style on
uniform files. Pylint C0327 maps partially to FBL-FMT-003. C0328 remains
unreviewed because Fblint has no configured expected line-ending policy.
Pylint's [C0327 documentation](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/mixed-line-endings.html)
describes the corresponding mixed-ending condition.

Classified Pylint C0410-C0415 as not applicable. They concern Python module
imports, import-group ordering, repeated import aliases, or runtime imports
inside functions. FreeBASIC `#include` is compile-time textual insertion, and
its location and order can affect declarations and macros; those Python import
rules do not transfer as style-equivalent checks. Each inventory row records
the rule-specific rationale and upstream source.

The inventory remains at 3,093 entries. This batch moved one rule to partial
and six to not applicable, reducing unreviewed entries from 1,137 to 1,130.
Current totals are 315 deferred, 4 mapped, 1,308 not applicable, 336 partial,
and 1,130 unreviewed.

Regression coverage verifies mixed CRLF/LF at the first differing source
line, a uniform line ending, and the existing EOF, empty-file, and BOM-marked
UTF-16 exclusion boundaries. The proposed-rule, product-CLI, and repair
regression suites pass.
Strict lint of `fb_linter.bas` and the generated rule catalog reports zero
errors and 22 broader-source warnings. FBC source remains unchanged.

The candidate was built with FBC64 1.20.4-1 and its semantic regression suite
used FBC 1.20.4-2. Installed `C:\fblint\fb_linter.exe` is ruleset
`2026.09.148`, SHA-256
`A5599F23B489851B41DFE62BE8EA9A758A58023B3B4AB0812C9841F6F1607C1A`. The
previous `.147` executable is preserved at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.147-before-2026.09.148.exe`,
SHA-256 `F22A13E9B288107EAF705BF5C9811C26DB53F3C42F1EF77256B60193E1D75676`.

## 2026-09-30: Recognize complete If and ElseIf condition parentheses

Extended compiler-backed FBL-STYLE-001 to report one redundant pair around a
complete `If` or `ElseIf` condition when the compiler supplies a complete
schema-12 expression span and the surrounding source punctuation confirms the
pair. A parenthesized subexpression inside a larger condition is left alone.
The check skips non-ASCII lines, multi-statement lines, and continued lines;
it also remains disabled without authoritative compiler semantics. Pylint
[C0325](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/superfluous-parens.html)
and clang-tidy
[`readability-redundant-parentheses`](https://clang.llvm.org/extra/clang-tidy/checks/readability/redundant-parentheses.html)
now map partially to FBL-STYLE-001. These are explicitly partial mappings;
other keyword, loop-header, and expression contexts are not claimed.

The inventory still contains 3,093 entries. This pass moved two entries from
unreviewed to partial: current totals are 315 deferred, 4 mapped, 1,308 not
applicable, 338 partial, and 1,128 unreviewed. The remaining 1,128 have not
been reviewed by this pass.

The semantic fixture verifies `If` and `ElseIf` findings and confirms that a
parenthesized component of a larger condition remains quiet. The proposed-rule,
product-CLI, and repair regression suites pass. Compiler-backed strict
self-lint of the linter source, comprehensive rules include, generated rule
catalog, and regression fixture reports zero errors and 72 warnings; the
fixture's six FBL-STYLE-001 warnings are intentional. FBC source remains
unchanged.

The candidate was built with FBC64 1.20.4-1 and tested using FBC 1.20.4-2.
Installed `C:\fblint\fb_linter.exe` is ruleset `2026.09.149`, SHA-256
`0DC6D932CE8AC77F3177E0BF5C84EDC0CBB50B65CB6665763227A6DF7A75E169`. The
previous `.148` executable is preserved at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.148-before-2026.09.149.exe`,
SHA-256 `A5599F23B489851B41DFE62BE8EA9A758A58023B3B4AB0812C9841F6F1607C1A`.

## 2026-09-30: Review Rust-specific Clippy redundancy lints

Reviewed the next 18 unreviewed Clippy entries, from `redundant_as_str`
through `ref_as_ptr`. All 18 are now not applicable to FreeBASIC. They depend
on Rust-only contracts such as async blocks and futures, closure and pattern
syntax, `Clone` ownership and drop behavior, Cargo feature tables, Rust struct
field shorthand, crate visibility, slice values, or explicit lifetime syntax.
The exact per-rule rationales and upstream links are recorded in
`UPSTREAM-RULE-INVENTORY.csv`.

`redundant_type_annotations` was checked separately rather than treated as a
generic type-style rule. Rust's lint targets a `let` type ascription that Rust
can infer. FreeBASIC's [`Var`](https://www.freebasic.net/wiki/KeyPgVar)
infers its type and does not accept an `As` annotation, while an explicit
[`Const`](https://www.freebasic.net/wiki/KeyPgDim) type can change conversion
and range behavior. That is not the same construct as Rust's redundant `let`
annotation. See Clippy's descriptions of
[`redundant_clone`](https://rust-lang.github.io/rust-clippy/stable/index.html#redundant_clone),
[`redundant_feature_names`](https://rust-lang.github.io/rust-clippy/stable/index.html#redundant_feature_names),
and
[`redundant_type_annotations`](https://rust-lang.github.io/rust-clippy/stable/index.html#redundant_type_annotations).

The inventory remains at 3,093 entries. This batch moved 18 from unreviewed
to not applicable, reducing unreviewed entries from 1,128 to 1,110. Current
totals are 315 deferred, 4 mapped, 1,326 not applicable, 338 partial, and
1,110 unreviewed. By catalog, unreviewed counts are clang-tidy 153, Clippy
160, Pylint 354, Ruff 443, and Rubberduck 0. No linter implementation or FBC
source changed in this audit-only batch; the installed linter remains
`2026.09.149`.

## 2026-09-30: Separate repeated function-call conditions

Clippy treats identical conditions and repeated function calls as separate
findings. Its `ifs_same_cond` check avoids calls because they may have side
effects, while [`same_functions_in_if_condition`](https://rust-lang.github.io/rust-clippy/stable/index.html#same_functions_in_if_condition)
describes repeated calls as a possible copy/paste smell even when stateful
calls are intentional. FBL-BOOL-008 remains limited to compiler-confirmed pure
local numeric comparisons. Added FBL-BOOL-025 for the separate call-smell; its
message asks for review and does not claim the call is redundant or incorrect.

FBC 1.20.4 schema 12 gives procedure-reference bindings and compiler symbol
classes, but does not attach source columns to its `CALL` AST nodes. The new
check therefore accepts only adjacent `If`/`ElseIf` conditions whose complete
single-line source text matches exactly, each with one direct parenthesized
call. The exact `B` binding and `S` procedure class must prove both calls
resolve to the same symbol. This is deliberately narrower than Clippy: calls
without parentheses, multiple or nested calls, changed arguments or other
condition text, non-ASCII/continued source, incomplete semantic output, and
compiler-less runs remain quiet. The fixture verifies that an identical call
is reported as FBL-BOOL-025, a changed comparison result is not, and the pure
numeric case continues to report FBL-BOOL-008.

Reviewed the next 25 Clippy entries, from `ref_binding_to_reference` through
`separated_literal_suffix`: 22 are not applicable to FreeBASIC syntax or
standard-library contracts, `same_item_push` and `self_only_used_in_recursion`
are deferred because meaningful FreeBASIC analogues exist but current facts do
not prove their transformations safely, and `same_functions_in_if_condition`
maps partially to FBL-BOOL-025. Individual rationales are recorded in the CSV.
For example, FreeBASIC's [`Seek` function](https://www.freebasic.net/wiki/wikka.php?wakka=KeyPgSeekreturn)
directly queries the next read/write position; it is not the mutating
`SeekFrom::Current(0)` pattern checked by Clippy.

The inventory still contains 3,093 entries. Current totals are 317 deferred,
4 mapped, 1,348 not applicable, 339 partial, and 1,085 unreviewed. By catalog,
unreviewed counts are clang-tidy 153, Clippy 135, Pylint 354, Ruff 443, and
Rubberduck 0.

The proposed-rule, product-CLI, and source-repair regression suites pass.
Strict semantic self-lint of the main source, semantic reader, comprehensive
rules, and fixture exited successfully with zero errors and 181 warnings; this
count is recorded without claiming it is a baseline delta. The FBLint
candidate was built with FBC64 1.20.4-1 and semantic tests used FBC 1.20.4-2.
Installed `C:\fblint\fb_linter.exe` is ruleset `2026.09.150`, SHA-256
`442AE031048EF6FA9C335662CAA2F4C4231BCDB67D17BAACBD116FBBBEF55BCC`. The
previous `.149` executable is preserved at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.149-before-2026.09.150.exe`,
SHA-256 `0DC6D932CE8AC77F3177E0BF5C84EDC0CBB50B65CB6665763227A6DF7A75E169`.
No FBC source or binary changed.

## 2026-09-30: Review Clippy type, transmute, and documentation slice

Reviewed the next 25 Clippy entries, from `set_contains_or_insert` through
`struct_excessive_bools`: 15 are not applicable to FreeBASIC syntax or
standard-library contracts, six are deferred, and four are partial mappings.
Three shadowing rules map only to the narrow nested-`Scope` cases already
covered by FBL-DECL-022. Exact per-rule rationales and links are in
`UPSTREAM-RULE-INVENTORY.csv`.

Added opt-in FBL-DECL-025 as a deliberately bounded partial mapping for
Clippy's [`struct_excessive_bools`](https://rust-lang.github.io/rust-clippy/stable/index.html#struct_excessive_bools).
It counts more than three scalar Boolean fields only in a plain top-level
FreeBASIC `Type`, using schema-12 declaration bindings and compiler symbol and
layout facts to verify the fields. Arrays, pointers, complex or continued
declarations, nested or included types, and incomplete/compiler-less semantic
runs are excluded. The diagnostic is a design-review prompt, not a claim that
the type should be redesigned. It is selectable explicitly and is not added
to the default profiles. The fixture expects exactly one finding and checks
the three-field, array, and pointer exclusions.

The inventory remains at 3,093 entries. Current totals are 323 deferred,
4 mapped, 1,363 not applicable, 343 partial, and 1,060 unreviewed. By catalog,
unreviewed counts are clang-tidy 153, Clippy 110, Pylint 354, Ruff 443, and
Rubberduck 0. This remains a partial audit; 1,060 entries have not been
reviewed.

The proposed-rule, product-CLI, and source-repair regression suites pass.
Compiler-backed strict self-lint of the main source, semantic source,
comprehensive rules, and fixture exited successfully with zero errors and
177 warnings; this is not presented as a baseline comparison. The candidate
was built with FBC64 1.20.4-1 and semantic tests used FBC 1.20.4-2. Installed
`C:\fblint\fb_linter.exe` is ruleset `2026.09.151`, SHA-256
`3F23180EC99D67FDC18CC30A75959E324868EE2D8BB089C08784DCEF75A4C86B`. The
previous `.150` executable is preserved at
`C:\Users\admin\AppData\Local\Temp\fb_linter-2026.09.150-before-2026.09.151.exe`,
SHA-256 `442AE031048EF6FA9C335662CAA2F4C4231BCDB67D17BAACBD116FBBBEF55BCC`.
FBC source and binaries were not changed.

## 2026-09-30: Review Clippy UDT naming and representation slice

Reviewed the next 25 Clippy entries, from `struct_field_names` through
`trivially_copy_pass_by_ref`: 17 are not applicable to FreeBASIC, six are
deferred, and two are partial mappings. Clippy's [`struct_field_names`](https://rust-lang.github.io/rust-clippy/stable/index.html#struct_field_names)
now maps partially to opt-in FBL-DECL-026. Clippy's [`too_many_lines`](https://rust-lang.github.io/rust-clippy/stable/index.html#too_many_lines)
maps partially to existing configurable FBL110; its 100-line default and line
count contract differ from FBLint's. The exact disposition and rationale for
every entry are in `UPSTREAM-RULE-INVENTORY.csv`.

FBL-DECL-026 uses complete FBC 1.20.4 schema-12 declaration bindings and
compiler symbol/layout facts. It checks simple direct fields in plain,
top-level root-source Types with at least three fields, reporting compiler-
confirmed type-name repetition or a shared underscore-delimited field prefix
or suffix. Common affixes are suppressed when every field is Boolean. Complex,
continued, array, included, nested, non-ASCII, incomplete, and compiler-less
cases remain quiet. This is an opt-in naming review, not a field-renaming fix.
The Clippy caret/XOR warning is not applicable: FreeBASIC uses `^` for
exponentiation and `Xor` for bitwise XOR. Its Rust `std::mem::transmute` rules
have no direct FreeBASIC primitive.

The inventory remains at 3,093 entries. Current totals are 329 deferred,
4 mapped, 1,380 not applicable, 345 partial, and 1,035 unreviewed. By catalog,
unreviewed counts are clang-tidy 153, Clippy 85, Pylint 354, Ruff 443, and
Rubberduck 0. The upstream audit is still incomplete.

The proposed-rule, product-CLI, and source-repair regression suites pass. The
fixture reports the four intended cases (shared prefix, shared suffix, exact
type-name repetition, and a multiword type name) and stays quiet for unrelated
fields, all-Boolean fields, two-field Types, and unsupported array fields.
Strict self-lint of the main source, semantic reader, comprehensive rules,
and fixture exited successfully with zero errors and 106 warnings; the final
fixture also passes strict lint with zero warnings. The candidate was built
with FBC64 1.20.4-1 and semantic tests used FBC 1.20.4-2. Installed
`C:\fblint\fb_linter.exe` is ruleset `2026.09.152`, SHA-256
`1CB3A1CF97B8D84CE633052F6AA35ADF2E59769FF835CB1FA14AB3DEAC8A2E1E`. The
previous `.151` executable is preserved at
`C:\fblint\fb_linter.exe.before-2026.09.152-20260930.bak`, SHA-256
`3F23180EC99D67FDC18CC30A75959E324868EE2D8BB089C08784DCEF75A4C86B`.
No FBC source or binary changed.

## 2026-09-30: Review Clippy conversion, type, and combinator slice

Reviewed the next 25 Clippy entries, from `try_err` through
`unnecessary_min_or_max`: 22 are not applicable to FreeBASIC, two are
deferred, and one maps partially to FBL-NUM-037. The deferred rules are
`type_complexity`, which lacks a FreeBASIC declarator-complexity model and
threshold policy, and `unnecessary_min_or_max`, which first needs reliable
proof of intrinsic call identity and argument observability. Rule-specific
rationales and upstream links are in `UPSTREAM-RULE-INVENTORY.csv`.

FBL-NUM-037 reports direct built-in numeric C*/CAST conversions of simple
variables only when FBC 1.20.4 schema-12 confirms the exact expression and
operand resolve to the same numeric type and variable. FBC removes these
identity conversions from its AST, so the check requires the exact source
span to resolve back to the identical compiler variable binding. Type-changing
casts, literals, pointer conversions, compound expressions, ambiguous
bindings, and compiler-less runs remain quiet. The rule is enabled in the
normal profiles; the fixture verifies eight positive conversions and excludes
type-changing, literal, and compound cases.

The inventory remains at 3,093 entries. Current totals are 331 deferred,
4 mapped, 1,402 not applicable, 346 partial, and 1,010 unreviewed. By catalog,
unreviewed counts are clang-tidy 153, Clippy 60, Pylint 354, Ruff 443, and
Rubberduck 0. The upstream audit is still incomplete.

The proposed-rule, product-CLI, and source-repair regression suites pass.
Strict semantic self-lint of the main source, comprehensive rules, generated
catalog, and fixture reports zero errors and 24 warnings; eight fixture
warnings are the expected FBL-NUM-037 findings. The candidate was built with
FBC64 1.20.4-1, and semantic tests used FBC 1.20.4-2. Installed
`C:\fblint\fb_linter.exe` is ruleset `2026.09.153`, SHA-256
`8C3E30473EBB93495DD04E1D83AECE46F27BB3CD6D5041964580DDE9399EC5C7`.
The previous `.152` executable is preserved at
`C:\fblint\fb_linter.exe.before-2026.09.153-20260930.bak`, SHA-256
`1CB3A1CF97B8D84CE633052F6AA35ADF2E59769FF835CB1FA14AB3DEAC8A2E1E`.
No FBC source or binary changed.

## 2026-09-30: Review Clippy mutability, formatting, and syntax slice

Reviewed the next 25 Clippy entries, from `unnecessary_mut_passed` through
`unused_peekable`. All 25 are not applicable to FreeBASIC. This group depends
on Rust borrow mutability, `String`/`&str` ownership, `Option`/`Result`, trait
imports, destructuring and rest patterns, `async`, Cargo manifests, or Rust
formatting macros. FreeBASIC's `ByRef` modes, statement grammar, numeric
literal grammar, and `PRINT USING`/`FORMAT$` are materially different; they do
not justify pretending these checks transfer directly. The row-by-row
rationales are recorded in `UPSTREAM-RULE-INVENTORY.csv`.

Inspection of FBC's `parser-statement.bas` confirmed that FreeBASIC does not
accept arbitrary expression statements; `lex.bas` confirms underscore digit
grouping is not a valid numeric-literal spelling. Ignored-result analysis
remains the separate, existing partial FBL-RET-008 concern; it is not evidence
for Clippy's `unnecessary_operation` rule.

The inventory remains at 3,093 entries. Current totals are 331 deferred,
4 mapped, 1,427 not applicable, 346 partial, and 985 unreviewed. By catalog,
unreviewed counts are clang-tidy 153, Clippy 35, Pylint 354, Ruff 443, and
Rubberduck 0. No FBLint source, executable, or FBC source or binary changed in
this audit-only batch.

## 2026-09-30: Restore semantic analysis for FBC schema 17

The installed FBC 1.20.4-2 emits `FBCSEM` schema 17, while FBLint previously
accepted only schemas through 12. As a result, compiler-backed rules silently
fell back to quiet behavior on the current compiler. The regression suite
exposed this: expected semantic findings disappeared. No FBC source or binary
was changed.

FBLint now reads the append-only schema-14 and schema-17 record layouts used
by FBC 1.20.4, applies the existing schema-12 symbol, binding, expression,
and AST facts to those models, and validates the new implicit-call kinds by
schema. Added `test_semantic_schema17.bas` to exercise an actual
`delete-destructor` record together with an authoritative `FBL-NUM-037`
finding. The semantic-model design note documents which schema changes were
audited and keeps unknown future schema versions unsupported.

Validation passed against the installed `2026.09.154` build: the focused
schema-17 fixture reports its expected single `FBL-NUM-037`; the proposed-rule,
product CLI, repair-rule, and recurring-rule suites pass (84 exact recurring
findings); and strict self-lint of `src` reports zero errors and 115 warnings.
The installed executable SHA-256 is
`50C6473D8F035D6B3DC42EEAB40E717E3AC68848B1522F9E01772F66034C4A2F`.
The prior `.153` executable is preserved at
`C:\\fblint\\fb_linter.exe.before-2026.09.154-20260930.bak`, SHA-256
`8C3E30473EBB93495DD04E1D83AECE46F27BB3CD6D5041964580DDE9399EC5C7`.
The FBLint candidate was built with FBC64 1.20.4-1 and semantic facts were
produced by FBC 1.20.4-2. No FBC source or binary was changed.

The upstream inventory remains at 3,093 entries: 331 deferred, 4 mapped,
1,427 not applicable, 346 partial, and 985 unreviewed. This implementation
fixes semantic-rule availability; it does not reduce the remaining upstream
audit queue.

## 2026-09-30: Add a conservative same-line statement style check

Reviewed Pylint's [C0321 `multiple-statements`](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/multiple-statements.html)
and Ruff's [E701 `multiple-statements-on-one-line-colon`](https://docs.astral.sh/ruff/rules/multiple-statements-on-one-line-colon/).
Pylint flags multiple statements on one line; Ruff flags compound statements
with an inline body. FreeBASIC has both colon-separated statement lists and
single-line `If ... Then` bodies, so the related readability concerns transfer
without borrowing Python's colon-suite grammar. FBC's `parser-statement.bas`
confirms that each colon is a statement separator, including repeated empty
separators. `parser-label.bas` also documents the leading-identifier ambiguity:
a bare identifier followed by a colon can be a label or a no-argument call.

Added opt-in `FBL-STYLE-004` for explicit selection and the `style` profile;
the `strict` profile does not enable this readability warning by default. It
reports a same-line inline `If` body or two or more non-empty colon-separated
statements. It masks string content while preserving source columns, honors
`Option Escape` and raw/escaped string forms, ignores apostrophe/`REM` and block
comments, and counts repeated colons according to FreeBASIC's separator
grammar. Continued lines, non-ASCII lines, macros, preprocessor regions, and
assembly are skipped. The initial source-only pass conservatively treated a
leading bare identifier before a colon as a label, which missed no-argument
procedure calls followed by another statement. The follow-up below uses exact
compiler binding and symbol-class facts when available; incomplete or disabled
semantic data still takes the conservative label path. No automatic rewrite is
offered.

The fixture compiles with FBC and checks ordinary and repeated colon
separators, inline `If`/`Else`, labels, plain and escaped strings, line and
block comments, empty trailing separators, continuations, and block `If`
forms. The proposed-rule, product-CLI, source-repair, and recurring-rule suites
pass; recurring coverage reports 84 exact findings. Strict self-lint of the
source tree and fixture reports zero errors and 115 warnings; the fixture is
warning-free with suppressions honored. The candidate was built using FBC64
1.20.4-1. Installed `C:\\fblint\\fb_linter.exe` is ruleset `2026.09.155`,
SHA-256 `4A8D9E7E6CFA5EFFCAE3601D5C34BD55A04CF5B48FDC02D31E9CFAB313E69AD4`.
The previous `.154` executable is preserved at
`C:\\fblint\\fb_linter.exe.before-2026.09.155-20260930.bak`, SHA-256
`50C6473D8F035D6B3DC42EEAB40E717E3AC68848B1522F9E01772F66034C4A2F`. No
FBC source or binary was changed.

The inventory remains 3,093 entries: 330 deferred, 4 mapped, 1,427 not
applicable, 348 partial, and 984 unreviewed. The remaining unreviewed counts
are clang-tidy 153, Clippy 35, Pylint 353, Ruff 443, and Rubberduck 0. Both
catalog entries are recorded as partial mappings; the upstream queue remains
large and this follow-up does not change its status totals.

## 2026-09-30: Resolve same-line label and no-argument-call ambiguity

FBC 1.20.4-2 exports an exact binding reference for the bare procedure name in
`ProcedureName: statement` when the name resolves to a procedure. The linter
now requests binding-reference and compiler-symbol facts only when
`FBL-STYLE-004` is selected or the `style` profile is active. A procedure-class
binding proves that the prefix is a call; absent or incomplete semantic data
continues to treat it as a label. This preserves compiler-less conservatism and
does not change FBC.

The fixture now covers both a true label and a bound no-argument call followed
by a statement. FBC 1.20.4-2's emitted schema-17 model was inspected directly:
the procedure line has an exact `B` reference and the label line has a `B`
declaration. The semantic selected-rule and style-profile runs report all seven
expected cases; `--no-semantic` reports six, and strict profile still excludes
the opt-in warning. The fixture compiles and runs cleanly. Proposed-rule,
product CLI, repair, and recurring-rule suites pass (84 exact recurring
findings). Strict self-lint of `src` and the fixture reports zero errors and
116 warnings, all existing style/semantic implementation or standalone-include
findings; no diagnostic was emitted for the new fixture lines.

The candidate was built with FBC64 1.20.4-1. Installed ruleset `2026.09.156`
has SHA-256 `CF0BE535F745EE656A6CA235E67D28A7508F6B5D38616586AB33A0A6201EB670`.
The previous `.155` executable is preserved at
`C:\\fblint\\fb_linter.exe.before-2026.09.156-20260930.bak`, SHA-256
`4A8D9E7E6CFA5EFFCAE3601D5C34BD55A04CF5B48FDC02D31E9CFAB313E69AD4`. No FBC
source or binary was changed.

## 2026-09-30: Add leading-zero style rule and finish the Clippy review tail

Clippy's [`zero_prefixed_literal`](https://rust-lang.github.io/rust-clippy/stable/index.html#zero_prefixed_literal)
warns on integral constants that begin with zero because Rust treats them as
decimal while C-family languages commonly use octal. FBC's lexer also reads
FreeBASIC leading-zero integer literals as decimal, so the useful transfer is
the readability warning, not an octal-semantics correction.

Added opt-in `FBL-STYLE-005` for padded decimal integer literals. It excludes
floating literals and their fractional digits, based literals with explicit
radix prefixes, numeric labels, identifiers, strings, apostrophe/block
comments, and `REM` comments. The rule is limited to explicit selection or
the `style` profile; `strict` does not enable it by default. Its fixture
compiles and runs, and explicit selection reports the three intended integer
literals without flagging the float, radix, comment, or string controls. The
strict semantic lint of that fixture reports zero findings.

The same Clippy review batch assessed all 35 remaining entries: 27 are not
applicable to FreeBASIC's language/runtime model, five are deferred because a
safe FreeBASIC rule needs more semantic or project-policy support, and three
are partial mappings. The partial rows are `zero_prefixed_literal` to
`FBL-STYLE-005`, and the narrowly covered same-type numeric subsets of
`useless_conversion` and `useless_transmute` to `FBL-NUM-037`. The inventory
records per-rule reasons. At that point `zero_ptr` remained deferred because
`FBL-PTR-014` was still a hard-coded `CPTR(1234)` pattern and did not prove a
zero-to-pointer conversion.

The candidate was built with FBC64 1.20.4-1; semantic checks used FBC 1.20.4-2.
The full proposed-rule regression suite passed after the scanner cleanup, the
new fixture compiled and ran, and installed `2026.09.157` reports the expected
three opt-in findings while strict reports none. Its SHA-256 is
`6E1B9C6887B6FADC97D739820DE39422F341965B89CB0DA0170BDC3A7ECAC7BA`. The
previous `.156` executable is preserved at
`C:\\fblint\\fb_linter.exe.before-2026.09.157-20260930.bak`, SHA-256
`CF0BE535F745EE656A6CA235E67D28A7508F6B5D38616586AB33A0A6201EB670`. No FBC
source or binary changed.

The 3,093-entry audit then had 335 deferred, 4 mapped, 1,454 not applicable,
351 partial, and 949 unreviewed. Unreviewed counts were clang-tidy 153, Clippy
0, Pylint 353, Ruff 443, and Rubberduck 0. This closes only the Clippy tail;
the Ruff, Pylint, and clang-tidy reviews remain substantial.

## 2026-09-30: Replace the FBL-PTR-014 fixture-name heuristic

Replaced the hard-coded `CPTR(1234)` detector with a semantic check for a
direct integer literal inside `CAST`/`CPTR`. FBLint now requires a unique exact
expression span from the compiler semantic model and verifies that the result
datatype has a pointer level. This catches the `zero_ptr` subset and literal
absolute addresses while excluding integer variables, computed expressions,
address expressions, non-pointer casts, ambiguous/incomplete spans, inactive
preprocessor branches, multiline constructs, and compiler-less runs. Findings
point to each cast expression; no FBC source or binary changed.

Added a fixture with five expected findings across decimal, octal, hexadecimal,
binary, and pointer-alias forms, plus variable, computed, address-of,
non-pointer, string, and comment controls. The proposed-rule suite checks
Windows and Linux semantic targets, exact source columns, no-semantic silence,
and the updated explanation. The fixture compiled and ran under FBC64; both
semantic targets reported exactly five findings, the no-semantic run reported
none, and the complete proposed-rule regression suite passed.

The FBLint candidate was built with FBC64 1.20.4-1; semantic checks used the
existing FBC 1.20.4-2. Installed ruleset `2026.09.158` has SHA-256
`314790CDBB805F7CAF54CFAB9A4B38DD0565A042EFE9EF5C31715BD068A8E6BE`.
The 3,093-entry inventory now has 334 deferred, 4 mapped, 1,454 not
applicable, 352 partial, and 949 unreviewed. Only the Clippy `zero_ptr` row
changed disposition; the Ruff, Pylint, and clang-tidy queues remain open.

## 2026-09-30: Review the next Pylint formatting and class-model slice

Reviewed the next 39 unreviewed Pylint entries, C0301 through E0301 in the
inventory order. Pylint's C0302 is a configurable source-size proxy with a
1,000-line default; it counts module lines for readability rather than
measuring executable statements or complexity
([C0302 documentation](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/too-many-lines.html),
[configuration defaults](https://pylint.pycqa.org/en/latest/user_guide/configuration/all-options.html)).

Added opt-in `FBL-DESIGN-003` for `.bas` and `.bi` physical source-line counts.
The default threshold is 1,000; `--max-module-lines` and the matching TOML key
configure it, zero disables it, and the `style` profile enables it. External
include bindings are excluded. Blank lines and comments count, so the inventory
records C0302 as a partial mapping. C0301 maps partially to the existing
file-level FBL002 count; C0328 maps partially to FBL-FMT-003, which detects
mixed endings but does not enforce a preferred LF/CRLF policy; and C2503 maps
partially to FBL004's source-encoding guidance.

The other 35 entries are recorded individually. Thirty-two are not applicable:
Python docstring syntax and lambda/generator idioms, implicit string/sequence
truthiness, dynamically added instance attributes, `__slots__`, Python's
multiple-inheritance MRO and special-method protocols, or duplicate aliases.
Three remain deferred: comment spellchecking needs a configurable dictionary
and project vocabulary (C0401); moving a constant across an overloaded
comparison is not generally safe (C2201); and member read-before-initialization
needs constructor-aware dataflow rather than textual ordering (E0203). C1801,
C1901, C2001, and E0235 are recorded as renamed aliases, not separate rules.

The eight-line fixture compiles and runs with FBC64 1.20.4-1. The new rule
warns at a threshold of seven, is quiet at eight and zero, and is enabled by the
style profile. The complete proposed-rule regression suite passes using
semantic FBC 1.20.4-2. Strict no-semantic self-lint of the changed source and
fixture exits successfully with zero errors and 16 warnings; the displayed
FBL110 finding is in the pre-existing `ParseCommandLine` routine, outside the
changed code.

Installed ruleset `2026.09.159` was built with FBC64 1.20.4-1 and has SHA-256
`F8BED9CC2EA45F68B3AD1FB6BDAB072FA0034CEF556A8C2D3A869784AB14319B`. The
previous `.158` executable is preserved at
`C:\\fblint\\fb_linter.exe.before-2026.09.159-20260930.bak`, SHA-256
`314790CDBB805F7CAF54CFAB9A4B38DD0565A042EFE9EF5C31715BD068A8E6BE`. No FBC
source or binary changed.

The 3,093-entry inventory now has 337 deferred, 4 mapped, 1,486 not
applicable, 356 partial, and 910 unreviewed. Remaining unreviewed entries are
clang-tidy 153, Pylint 314, and Ruff 443; Clippy and Rubberduck remain at zero.

## 2026-09-30: Add compiler-backed no-instance-use method analysis

Reviewed the next 45 unreviewed Pylint checks, from E0302 through E1140 in
inventory order. Each is recorded individually as not applicable: this slice
concerns Python special-method contracts, imports and module exports, Python
attribute and argument behavior, or type/runtime errors that FreeBASIC's
compiler already rejects. The inventory now has specific language-based
rationales for all 45 rows.

Pylint's [`R6301 no-self-use`](https://pylint.pycqa.org/en/stable/user_guide/messages/refactor/no-self-use.html)
and Ruff's [`PLR6301`](https://docs.astral.sh/ruff/rules/no-self-use/) suggest
that a method which does not use its bound object may instead be a function or
static method. FreeBASIC has a related `STATIC` UDT member procedure, which
does not receive the implicit `This` argument ([FreeBASIC STATIC member
reference](https://freebasic.net/wiki/KeyPgStaticMember)). Added opt-in
`FBL-METH-002` for the conservative subset where complete FBC 1.20.4
schema-17 compiler-symbol and binding-reference facts prove that an ordinary
root `.bas` instance method has no bound `This`, UDT-field, or instance-method
references.
The rule excludes constructors, destructors, operators, properties,
virtual/abstract methods, incomplete/ambiguous models, non-root member
references, and bodies with ByRef references. It offers no automatic `STATIC`
rewrite because changing a member's calling convention or API may affect code
outside the analyzed source.

The fixture covers methods using only value parameters, locals, and a module
constant, plus field access, explicit `This`, an instance-method call, and a
pre-existing `STATIC` method. Windows and Linux semantic runs report exactly
the three intended method implementations; strict default and no-semantic
runs do not report `FBL-METH-002`. The fixture compiles and runs. The complete
proposed-rule regression suite passes with FBC 1.20.4-2, and the strict
no-semantic source self-lint completed with zero errors. The new helper adds
no FBL111 complexity finding. No FBC source or binary changed.

Built FBLint ruleset `2026.09.160` with FBC64 1.20.4-1. Installed
`C:\\fblint\\fb_linter.exe` has SHA-256
`8226A04D2B7D6B07A40A3093839646655F6A0CFB4A9E57CA64AFF200DF2FF9F6`.
The prior `.159` executable is preserved at
`C:\\fblint\\fb_linter.exe.before-2026.09.160-20260930.bak`, SHA-256
`F8BED9CC2EA45F68B3AD1FB6BDAB072FA0034CEF556A8C2D3A869784AB14319B`.

The 3,093-entry inventory now has 337 deferred, 4 mapped, 1,531 not
applicable, 359 partial, and 862 unreviewed. The partial count includes the
renamed Pylint alias R0201, Pylint R6301, and Ruff PLR6301, all mapped to
`FBL-METH-002`. Remaining unreviewed entries are clang-tidy 153, Pylint 267,
and Ruff 442; Clippy and Rubberduck remain at zero.

## 2026-09-30: Add semantic direct-instance-field analysis

Implemented `FBL-DESIGN-004` as a partial analogue for Pylint
[`R0902 too-many-instance-attributes`](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/too-many-instance-attributes.html).
It counts direct, source-bound FreeBASIC `FIELD` symbols from the compiler's
class, parent, layout, and declaration-binding facts. The default limit is
seven, matching Pylint; `--max-instance-fields` and the same TOML key configure
it, zero disables the check, and explicit selection or the `style` profile
enables it. Each array field is one member. Static members and methods do not
count; inherited/base storage is excluded.

The schema-17 sidecar does not export FBC's `UNIONFIELD` status bit. Therefore,
types with multiple direct instance fields at offset zero are skipped. FBC also
exports anonymous aggregate temporaries without a parent link to their owning
type, so over-limit candidates receive a bounded source-structure pass that
tracks nested `TYPE` and `UNION` blocks. Nested aggregates, incomplete block
structure, unbound/synthetic fields, and incomplete or ambiguous compiler facts
are skipped rather than counted approximately. This is intentionally not an
exact Pylint clone: it counts declared storage, not attributes assigned by a
Python constructor.

The fixture covers eight direct instance fields, a seven-field type with a
static member and a method, an anonymous nested union, and a top-level union.
At the default threshold only the eight-field type is reported. The custom
threshold, zero-disable, style-profile, strict-default, and no-semantic cases
also pass. Full proposed-rule tests pass on the final build. The recurring
suite passes with 84 exact findings, and the fix and product-CLI suites pass.
The Windows strict no-semantic source lint exits with zero errors and 107
warnings; none points to the new helper or fixture.

The first `2026.09.161` build passed the feature suites, but a final review
found that its new binding prerequisite had also been applied to two existing
semantic helpers. That could suppress unrelated diagnostics when declaration
bindings were not requested. The prerequisite was removed from those existing
helpers and kept only in `FBL-DESIGN-004`; the corrected `2026.09.162` build
passes all four regression suites. Built with FBC64 1.20.4-1. The installed
`C:\\fblint\\fb_linter.exe` SHA-256 is
`2D40A612A8E57BACA4AF77B5AAC98F907FCBB8FCFBF8D3D3B2C8EB82851F8ED0`. The
previous `.161` executable is preserved at
`C:\\fblint\\fb_linter.exe.before-2026.09.162-20260930.bak`, SHA-256
`5199E9E24E9588E29C45B83DA4E65EDF3E14D8F38ADAFB354498A137E1C3D740`; the
earlier `.160` backup remains at
`C:\\fblint\\fb_linter.exe.before-2026.09.161-20260930.bak`. The temporary
candidate executable was removed after installation. No FBC source or binary
changed.

The 3,093-entry inventory now has 337 deferred, 4 mapped, 1,531 not
applicable, 360 partial, and 861 unreviewed. Pylint R0902 is now partial under
`FBL-DESIGN-004`. Remaining unreviewed entries are clang-tidy 153, Pylint 266,
and Ruff 442; Clippy and Rubberduck remain at zero. The wider upstream audit is
still open.

## 2026-09-30: Resolve the public-method-count candidate

Reviewed Pylint `R0903` and `R0904` plus Ruff `PLR0904`. `R0903` is not
applicable: FreeBASIC UDTs commonly model data records, and the compiler does
not distinguish those from behavior-focused classes in a way that makes a
minimum method count safe. `R0904` and `PLR0904` are deferred. FBC 1.20.4
schema 17 emits exact procedure method and private/protected attributes and
root declaration bindings, but its `S` symbol record does not identify the
owning UDT for a procedure (the procedure's exported parent ID is zero). A
source-only association would be a separate structure parser, not a compiler
semantic fact, so no method-count rule was added.

An exploratory `FBL-DESIGN-005` implementation was built as an uninstalled
candidate. Its regression fixture produced no finding; inspection of the
compiler model showed that the required procedure-to-UDT relation is absent.
The candidate code, option, fixture, and documentation were removed, and the
installed ruleset remains `2026.09.162`. This is recorded as a capability
boundary, not a successful rule implementation. The adjacent upstream rows
are now dispositioned individually.

The 3,093-entry inventory now has 339 deferred, 4 mapped, 1,532 not
applicable, 362 partial, and 856 unreviewed. Remaining unreviewed entries are
clang-tidy 153, Pylint 263, and Ruff 440; Clippy and Rubberduck remain at zero.
Compared with the 1,137-unreviewed checkpoint recorded earlier in this audit,
281 entries have since received a disposition. The upstream audit is still
open.

## 2026-09-30: Map repeated trim-set characters

Reviewed Pylint `E1310` and Ruff `PLE1310`, both of which flag repeated
characters in Python string-strip character arguments. FreeBASIC's default
`Trim` behavior is different: it matches the supplied substring. The analogous
character-set case is the explicit `Any` argument, where FBLint's existing
`FBL-STR-016` checks a repeated printable-ASCII literal only after FBC resolves
the call to a built-in trim overload. The rule is a partial mapping because it
does not cover escaped or non-ASCII text, continued or compound statements,
custom routines, or compiler-less analysis, and repeated set members can be
intentional. The existing positive and safe fixtures exercise this boundary.

Both upstream entries now map to `FBL-STR-016`; the feature itself predates
this audit disposition. Its rule and semantic-model documentation now state
the FreeBASIC distinction and the compiler-evidence boundary. The upstream
audit remains open.

## 2026-09-30: Add truncated C-format analysis and resume Pylint review

Added `FBL-FMT-005` for truncated directives in direct ordinary string
literals passed to compiler-resolved CRT `printf`, `fprintf`, `sprintf`, or
`snprintf` calls. It diagnoses a directive that ends after `%`, flags, width,
precision, `*`, or a length modifier without a conversion. Positional formats,
dynamic format expressions, unsupported conversion characters, custom
procedures, and compiler-less analysis remain outside this rule. The existing
`FBL-FMT-004` arity check is unchanged. Pylint E1301 is therefore a partial
mapping, not a claim to validate Python formatting or all C format syntax.
Pylint E1300 and Ruff PLE1300 stay deferred because CRT extensions differ by
target; Pylint E1307 and Ruff PLE1307 stay deferred because the required
promoted C argument type depends on the conversion, length modifier, and
target ABI.

The new fixture has eight intended truncated-directive findings on both the
Windows and Linux semantic targets. Valid `%%`, complete directives,
unsupported conversion characters, dynamic formats, positional syntax, and a
user-defined `printf` method remain quiet. The focused tests, full proposed-
rule suite, recurring suite (84 exact findings), fix suite, and product CLI
suite pass. Strict source self-lint completed with zero errors; its eight
`FBL-FMT-005` findings are confined to the expected fixture, with none in the
linter source. No FBC source or binary changed.

The upstream review also dispositioned Pylint W1300-W1310 individually as
not applicable: Python percent-mapping, brace-field, and f-string rules do not
transfer to FreeBASIC's `Format` or C `printf` grammars. Then 23 more Pylint
entries were reviewed individually: 20 not applicable, two deferred, and one
partial. The fatal and informational messages mostly describe Pylint/Astroid
execution, configuration, Python pragmas, or runtime introspection rather
than source defects. Pylint I0023 partially maps to `FBL-DOC-SUP-007`, since
FBLint rejects unknown/numeric suppression IDs outright. The dict/set mutation
checks E4702 and E4703 remain deferred: their Python-specific runtime failure
does not transfer directly, but compiler-proven mutation and alias analysis
for custom FreeBASIC iterators could support a separate useful rule. See the
[Pylint E4702 documentation](https://pylint.readthedocs.io/en/latest/user_guide/messages/error/modified-iterating-dict.html)
and [E4703 documentation](https://pylint.pycqa.org/en/latest/user_guide/messages/error/modified-iterating-set.html).

Installed FBLint remains ruleset `2026.09.164`, SHA-256
`BC411E359209A8E905133AE780F6BF802EF38EBE33737B9B0C8F4DBA1A8FDE9B`.
The previous executable remains recoverable at
`C:\\fblint\\fb_linter.exe.before-2026.09.164-20260930.bak`.

The 3,093-entry inventory now has 346 deferred, 4 mapped, 1,573 not
applicable, 364 partial, and 806 unreviewed. Remaining unreviewed entries are
clang-tidy 153, Pylint 217, and Ruff 436; Clippy and Rubberduck remain at
zero. Despite this batch, the audit is still substantially incomplete.

## 2026-10-01: Add compiler-backed NaN comparison checking

Reviewed Pylint W0177 and Ruff PLW0177, both named `nan-comparison`. Their
documentation warns against ordinary comparisons with NaN and recommends a
NaN-aware classification check
([Pylint](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/nan-comparison.html),
[Ruff](https://docs.astral.sh/ruff/rules/nan-comparison/)).

Added `FBL-NUM-038`. It reports a direct `nan`, `nanf`, or `nanl` call as a
comparison operand only when the semantic binding resolves to the selected
FBC compiler's `inc/crt/math.bi` declaration and the comparison is a
compiler-confirmed built-in operator. It requires complete physical
expression spans, the audited FBC 1.20.4 AST version, and schema-12 semantic
facts. Stored or computed NaN values, other NaN-producing routines, custom
declarations, overloaded comparisons, multiline or non-ASCII expressions,
and compiler-less analysis are excluded. There is no automatic fix.

Removed the old `FBL433` token-text check. It reported on a user-defined
function named `nan` and on an overloaded UDT comparison; `FBL-NUM-038` now
provides the narrow compiler-proven coverage instead. The regression fixture
checks all six comparison operators, both operand orders, and parentheses,
with seven exact findings. Compound expressions, a user-defined `nan`, an
overloaded comparison, and compiler-less analysis remain quiet. Windows and
Linux semantic runs both report the seven intended findings.

The proposed-rule, recurring-rule (84 exact findings), source-repair, and
product-CLI suites pass. Installed-binary strict self-lint reports zero
errors; its seven `FBL-NUM-038` findings occur only in the unsafe fixture, and
the safe fixtures produce no NaN-comparison finding. FBC64 compiles all three
fixtures successfully, although its generated-C backend emits a prototype
warning for the existing `nanl` declaration in `math.bi`; neither FBC source
nor binary was changed.

Pylint W0177 and Ruff PLW0177 now map partially to `FBL-NUM-038`. The
3,093-entry inventory has 346 deferred, 4 mapped, 1,573 not applicable, 366
partial, and 804 unreviewed. Remaining unreviewed entries are clang-tidy 153,
Pylint 216, and Ruff 435; Clippy and Rubberduck remain at zero. This advances
the count by two entries, and leaves most of the upstream audit open.

Installed FBLint ruleset `2026.10.001` has SHA-256
`3D73A09A21CD0181351115221A40484440165FB0CF1451469CDEE01984DB5182`. The
previous executable is preserved at
`C:\\fblint\\fb_linter.exe.before-2026.10.001-20261001.bak`, SHA-256
`BC411E359209A8E905133AE780F6BF802EF38EBE33737B9B0C8F4DBA1A8FDE9B`.

## 2026-10-01: Review Python-specific Pylint refactor rules

Reviewed 27 additional Pylint entries individually and recorded them as not
applicable. They cover Python-version-specific typing failures and aliases,
decorator wrappers, Python's implicit `object` base, tuple/list/dict literals
and lookup APIs, generator delegation, and structural class patterns. Those
forms do not transfer directly to FreeBASIC's UDTs, arrays, declarations,
resource lifetime, or `Select Case` semantics. The entry-level inventory
records the specific language distinction for every ID. Pylint's official
catalog describes these as Python typing and syntax transformations
([typing extensions](https://pylint.pycqa.org/en/latest/user_guide/checkers/extensions.html),
[refactoring checks](https://pylint.pycqa.org/en/latest/user_guide/checkers/features.html)).

This batch changed inventory dispositions only; it did not change FBLint
code. Potentially transferable checks such as too many nested blocks,
conditional simplification, redefined variable types, and resource/control-
flow cleanup remain open for separate semantic review rather than being
dismissed with the Python-only syntax rules.

The 3,093-entry inventory now has 346 deferred, 4 mapped, 1,600 not
applicable, 366 partial, and 777 unreviewed. Remaining unreviewed entries are
clang-tidy 153, Pylint 189, and Ruff 435; Clippy and Rubberduck remain at
zero. The audit remains open.

## 2026-10-01: Bound manual-swap advice to compiler-proven liveness

FBL-ASSIGN-002 now requires compiler-confirmed, same-type numeric variables
and a complete root-binding reference set for the temporary. It reports only
when the temporary's initialization and final read are its only references;
later reads, address escapes, incomplete reference data, or non-root bindings
keep the pattern quiet. The suggested `SWAP` remains informational and warns
that the exchanged variables must not alias. Regression fixtures cover both
reported swaps and the previously unsafe later-use and escaped-address cases.

Build and regression results for ruleset 2026.10.002:

- `test_proposed_rules.ps1` passed, including exact finding-line assertions.
- `test_recurring_rules.ps1` passed with 84 exact findings and safe cases
  accepted; the semantic compiler and link compiler were specified separately
  because the installed 1.20.4-2 compiler's linker-script path was rejected by
  MinGW `ld` in this fixture setup.
- `test_fix_rules.ps1` and `test_product_cli.ps1` passed.
- Strict lint of the three changed FreeBASIC source files and two swap
  fixtures reported zero errors, 103 warnings, and only the two expected
  informational findings in the unsafe fixture. The safe fixture produced no
  FBL-ASSIGN-002 finding.

The upstream inventory also records 18 newly reviewed Pylint and Ruff entries,
and downgrades Clippy `manual_swap` from a full mapping to a partial one. The
relevant existing rules are only partial matches: FBL114 nesting checks are
opt-in; FBL-BOOL-015 covers a narrow Boolean branch form; FBL-CF-010 handles
direct terminal statements before `ELSE`; and the assignment rules cover only
compiler-proven numeric subsets. Python ternary/join/membership constructs are
deferred where FreeBASIC lacks a safe general equivalent, while Python
exception-raise and loop-Else diagnostics have no corresponding construct.

The 3,093-entry inventory now has 350 deferred, 3 mapped, 1,603 not
applicable, 378 partial, and 759 unreviewed. Remaining unreviewed entries are
clang-tidy 153, Pylint 176, and Ruff 430; Clippy and Rubberduck remain at zero.
The audit remains open. FBC source and binaries were not changed. FBLint
ruleset 2026.10.002 is installed at `C:\\fblint\\fb_linter.exe`; the previous
binary is preserved at
`C:\\fblint\\fb_linter.exe.before-2026.10.002-20261001.bak`.

## 2026-10-01: Make maintenance-marker checks comment-aware

FBL006/FBL011 now inspect actual apostrophe and `REM` comments rather than
matching marker-looking text anywhere on a source line. Strings and block
comments are excluded, marker names use word boundaries, and continuation
comments are considered only when they supply an actionable description.
The checks cover TODO, FIXME, XXX, and HACK; they do not mistake code,
string literals, block-comment examples, ordinary prose, or compounds such as
`TODO-format` for maintenance markers. The regression assertions now count
diagnostic records rather than repeated rule IDs in fixture `EXPECT` text.

The implementation was checked against the 13 nearest upstream rules:
clang-tidy `google-readability-todo`, Pylint `W0511`, Ruff `FIX001`-`FIX004`,
and Ruff `TD001`-`TD007`. The inventory records nine partial matches and four
deferred conventions. The upstream tools distinguish these behaviors in
their own rule descriptions ([clang-tidy](https://clang.llvm.org/extra/clang-tidy/checks/google/readability-todo.html),
[Pylint](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/fixme.html),
[Ruff FIX001](https://docs.astral.sh/ruff/rules/line-contains-fixme/),
[FIX002](https://docs.astral.sh/ruff/rules/line-contains-todo/),
[FIX003](https://docs.astral.sh/ruff/rules/line-contains-xxx/),
[FIX004](https://docs.astral.sh/ruff/rules/line-contains-hack/),
[TD001](https://docs.astral.sh/ruff/rules/invalid-todo-tag/),
[TD002](https://docs.astral.sh/ruff/rules/missing-todo-author/),
[TD003](https://docs.astral.sh/ruff/rules/missing-todo-link/),
[TD004](https://docs.astral.sh/ruff/rules/missing-todo-colon/),
[TD005](https://docs.astral.sh/ruff/rules/missing-todo-description/),
[TD006](https://docs.astral.sh/ruff/rules/invalid-todo-capitalization/),
[TD007](https://docs.astral.sh/ruff/rules/missing-space-after-todo-colon/)).

Validation against candidate ruleset 2026.10.003:

- Focused marker fixtures passed with seven FBL006 and two FBL011 diagnostics
  at the expected comments; code, string, block-comment, prose, and compound
  marker examples stayed quiet.
- The proposed-rule PowerShell file parsed successfully, and its diagnostic
  counter returned exact FBL006/FBL011 fixture counts.
- `test_recurring_rules.ps1` passed with 84 exact findings; `test_fix_rules.ps1`
  and `test_product_cli.ps1` passed.
- Strict Windows lint of the changed FreeBASIC source and marker fixtures
  reported zero errors and 32 warnings, including the expected fixture
  findings and existing source warnings.
- The initial full `test_proposed_rules.ps1` run exposed an assertion that
  counted both a finding and the fixture's `EXPECT` text. The assertion was
  corrected, and the full suite subsequently completed successfully.

Candidate `2026.10.003` SHA-256 is
`490C14DAAA243B9D4CF547A27D6852FF7139307E40312449B6099A121B399B86`. The
first installation attempt was deferred because `C:\\fblint\\fb_linter.exe`
was being used by an `omaGui` smoke-test process. After the process exited and
the full proposed-rule suite passed, candidate 2026.10.003 was installed at
`C:\\fblint\\fb_linter.exe`; the binary was hash-verified. The prior
2026.10.002 executable is preserved at
`C:\\fblint\\fb_linter.exe.before-2026.10.003-20261001.bak` with SHA-256
`2C82D4C446A9FE2A3809298ECDBF7DB740164764B619F2178EDD03A4C10DF852`. No FBC
source or binaries were changed.

The 3,093-entry inventory now has 354 deferred, 3 mapped, 1,603 not
applicable, 387 partial, and 746 unreviewed. Remaining unreviewed entries are
clang-tidy 152, Pylint 175, and Ruff 419; Clippy and Rubberduck remain at zero.
The audit remains open.

## 2026-10-01: Make TCP timeout checks handle-specific

Replaced FBL704's file-wide timeout-token exemption with per-handle evidence.
An unrelated `TimeoutMilliseconds` variable or a timeout configured on a
different socket no longer makes a TCP read appear safe. `OPEN TCP` clients
are tracked by handle; reopening or closing a handle clears its prior timeout
state, and `OPEN TCP SERVER` listener handles are not treated as client data
connections. The rule checks `GET` and `INPUT` and requires a provable positive
timeout in that same client's options. It recognizes direct decimal strings
and simple positive root-module string constants in one physical options
expression, limited to FreeBASIC's 32-bit unsigned timeout range. Computed
values, escaped strings, namespaced constants, multi-line expressions, and
other network APIs remain unproven. The diagnostic no longer claims to analyze
a separate scan-safe path.

Updated FBL703 to inspect literal `OPEN TCP` option strings for exact `port=`
values as well as the older `host:port` form. It ignores comments, does not
confuse port 80 with 8080, and does not infer ports from computed fragments.
The file-handle lifecycle pass now recognizes `OPEN TCP` expressions nested in
`If` statements, so their matching `CLOSE` statements are not reported as
unmatched.

The new timeout fixture covers missing, zero, out-of-range, reopened, and
computed timeout values; independent concurrent handles; direct literal and
module-constant timeouts; namespaced constant isolation; `GET` and `INPUT`; and
server-handle exclusion. Compiler 1.20.4-2 compiled the fixture. The test also
requires zero FBL318 lifecycle findings and exact FBL703/FBL704 locations.

Validation of candidate ruleset 2026.10.004:

- The candidate built with FBC64 1.20.4-1 using `-w all`.
- `test_proposed_rules.ps1` passed with compiler-backed checks.
- `test_recurring_rules.ps1` passed with 84 exact findings and safe cases
  accepted; `test_fix_rules.ps1` and `test_product_cli.ps1` passed.
- Strict Windows lint of the six changed FreeBASIC files reported zero errors
  and 90 warnings, including expected diagnostics in the positive fixtures.
- The installed 2026.10.003 binary still reports the old FBL318 and FBL704
  results; the candidate clears those lifecycle false positives and retains
  only the expected positive findings.

The Pylint inventory now marks W3101 as a partial match to FBL704: the upstream
rule covers more APIs and timeout forms. Sixteen exception-specific Pylint
warnings (W0133, W0150, W0702, W0703, W0705-W0707, W0711, W0714-W0719, W2603,
and W9006) are not applicable because FreeBASIC's numeric `Error` and legacy `ON ERROR` /
`RESUME` mechanism has no Python exception-object hierarchy or TRY/EXCEPT/
FINALLY syntax. The inventory includes per-rule rationale and official Pylint
references, including [missing-timeout](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/missing-timeout.html),
[bare-except](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/bare-except.html),
[try-except-raise](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/try-except-raise.html),
and [missing-raises-doc](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/missing-raises-doc.html).

The 3,093-entry inventory now has 354 deferred, 3 mapped, 1,619 not
applicable, 388 partial, and 729 unreviewed. Unreviewed counts are clang-tidy
152, Pylint 158, and Ruff 419; Clippy and Rubberduck remain at zero. The audit
remains open. No FBC source or binary was changed. Candidate SHA-256:
`29558385B00A34C352D2FAA9670E1DAB7D881CE889B79A68ED331E078104858F`.

Ruleset 2026.10.004 is installed at `C:\fblint\fb_linter.exe` with that same
hash. The previous executable is preserved at
`C:\fblint\fb_linter.exe.before-2026.10.004-20261001.bak`, SHA-256
`490C14DAAA243B9D4CF547A27D6852FF7139307E40312449B6099A121B399B86`.

## 2026-10-01 Unicode rule audit

Reviewed eight previously unreviewed Unicode-related entries: four partial
matches and four not-applicable rules. Ruff RUF001, RUF002, and RUF003 now map
partially to `FBL-SEC-014`. The rule detects a bounded, documented set of common
Latin/Greek/Cyrillic mixed-script homoglyphs and fullwidth or common spacing,
dash, quote, and punctuation lookalikes in UTF-8 source text. It leaves
all-ASCII and all-Greek words alone. It does not claim Ruff's full confusables
mapping, Unicode-to-Unicode preview behavior, or `allowed-confusables` option.
FreeBASIC has no triple-quoted docstring construct, so FBLint does not separate
documentation comments from other comments.

Clang-tidy `misc-confusable-identifiers` is not applicable: FBC's
`hReadIdentifier` consumes ASCII letters and underscore initially, then ASCII
letters, digits, and underscore. This was checked directly in
`src/compiler/lex.bas`; non-ASCII homoglyphs cannot be compiler-valid
identifiers. Clang-tidy `misc-misleading-bidirectional` is a partial match to
`FBL-SEC-010`, whose fixed control set is checked as UTF-8 byte sequences;
UTF-16/32 BOM sources are skipped because the source cache does not decode them.

Pylint `W1402` is not applicable because it diagnoses Python byte-string
prefixes, where `\\u` does not decode. FreeBASIC has no Python byte-string or
Unicode-string prefix; its `!` operator and `Option Escape` control escape
processing, with an optional compiler warning for possible unprocessed escape
sequences. Pylint `W1514` and Ruff `PLW1514` are also not applicable: FreeBASIC
text `OPEN` has a documented fixed ASCII default rather than a platform-varying
default encoding. The relevant source behavior is documented in the FreeBASIC
[OPEN](https://www.freebasic.net/wiki/KeyPgOpen),
[ENCODING](https://www.freebasic.net/wiki/KeyPgEncoding), and
[escaped-string](https://www.freebasic.net/wiki/KeyPgOpPpEscape) references.

The UTF-8 regression fixture requires three exact `FBL-SEC-014` locations for
a mixed Cyrillic/Latin comment, a mixed-script string, and fullwidth
punctuation; all-Greek and ASCII controls must remain clean. The full
`test_proposed_rules.ps1` suite passed on the final 2026.10.005 build. The
candidate was built by `C:\FreeBASIC\fbc64.exe` 1.20.4-1 with `-w all`.
Post-install, `test_product_cli.ps1`, `test_recurring_rules.ps1` (84 exact
findings), and `test_fix_rules.ps1` passed. Strict Windows lint of the two
modified FreeBASIC source files reported zero errors and 19 warnings. The
installed binary reports ruleset 2026.10.005 and lists `FBL-SEC-014`.

At that point, the inventory had 354 deferred, 3 mapped, 1,623 not applicable,
392 partial, and 721 unreviewed rows; the remaining unreviewed counts were
clang-tidy 150, Pylint 156, and Ruff 415. The audit remained open. No FBC source
or binary was changed. Installed `C:\fblint\fb_linter.exe` SHA-256:
`DD2282B12688E3CBA68E03F41920E853944235BC157F6F563A75377257840DEC`. The prior
2026.10.004 binary is preserved at
`C:\fblint\fb_linter.exe.before-2026.10.005-20261001.bak`, SHA-256
`29558385B00A34C352D2FAA9670E1DAB7D881CE889B79A68ED331E078104858F`.

## 2026-10-01: Audit Ruff pydocstyle documentation checks

Reviewed all 48 previously unreviewed Ruff `D` rules: D100-D107, D200-D215,
D300-D301, and D400-D421. Their individual inventory rows now explain why they
are not applicable. They check Python docstring presence on public modules,
packages, classes, methods, functions, magic methods, and properties; docstring
quoting and escapes; or PEP 257, NumPy, and Google docstring layout, sections,
parameters, and prose. Ruff identifies these checks as pydocstyle-derived; see
the official [D100](https://docs.astral.sh/ruff/rules/undocumented-public-module/),
[D208](https://docs.astral.sh/ruff/rules/over-indentation/),
[D406](https://docs.astral.sh/ruff/rules/missing-new-line-after-section-name/),
and [D418](https://docs.astral.sh/ruff/rules/overload-with-docstring/) pages.

FreeBASIC has strings, comments, modules, types, procedures, properties, and
overloads, but no Python-style docstring syntax or compiler association from a
comment to one of those declarations. The compiler tokenizes string literals
as expression values and parses comments separately; the [FreeBASIC literals
manual](https://www.freebasic.net/wiki/ProPgLiterals), [comments
manual](https://www.freebasic.net/wiki/ProPgComments), `src/compiler/lex.bas`,
`src/compiler/parser-expr-constant.bas`, and `src/compiler/parser-comment.bas`
confirm those boundaries. Therefore nearby comments or arbitrary strings are
not treated as docstrings, and the Python-specific formatting and prose checks
are not recreated as heuristic comment rules. This does not mean FreeBASIC API
documentation is unimportant; a future FreeBASIC-native documentation rule
would need an explicit comment-to-declaration convention or metadata contract.

This batch changes no FBLint executable source and no FBC source or binary. The
3,093-row inventory now has 354 deferred, 3 mapped, 1,671 not applicable, 392
partial, and 673 unreviewed entries. Remaining unreviewed entries are
clang-tidy 150, Pylint 156, and Ruff 367; no Ruff `D` entry remains unreviewed.
The audit remains open.

## 2026-10-01: Match Ruff numeric and Boolean rules to existing checks

Reviewed four previously unreviewed Ruff rules. `RUF069` maps partially to
`FBL-NUM-013`, which reports compiler-confirmed exact floating equality and
inequality for a narrower expression set. It exempts comparisons with zero
and `EQ`-named procedures, unlike Ruff's broader preview rule. The installed
binary produced the expected nine findings on the unsafe fixture and none on
the safe fixture. `RUF046` maps partially to `FBL-NUM-037`: the tested rule
detects compiler-confirmed same-type numeric `C*`/`CAST` wrappers around simple
variables, not every expression conversion Ruff can recognize. The installed
binary produced the expected eight fixture findings. The source scopes and
counterexamples are recorded in the corresponding inventory rows.

Inventory validation also found eight previously partial Pylint/Ruff TODO
rows with their explanation mistakenly occupying the `FblintRule` column and
an empty `Rationale` column. Corrected those rows to restore the `FBL006` or
`FBL011` rule ID and place the explanation in `Rationale`; their dispositions
did not change.

`RUF038` is not applicable because it targets Python `Literal[True, False]`
type annotations, which FreeBASIC does not have. Implemented the useful narrow
part of `RUF021` as opt-in `FBL-BOOL-026`. It requires schema-12 compiler
expression spans and exactly one source-level `And` and `Or` at the same
unparenthesized level. It accepts either a built-in Boolean `Or` root or three
direct operands that have exact compiler spans confirming built-in comparisons,
since FreeBASIC comparisons return `Integer`. Today those comparison terms need
separate child spans, normally emitted when the comparisons are parenthesized;
bare comparison terms without child spans stay quiet. Integer bitwise roots, an
overloaded root `Or`, explicit grouping of the mixed operators,
`AndAlso`/`OrElse`, longer chains, block-commented/continued/non-ASCII code,
and incomplete or compiler-less analysis stay quiet. FBC's sidecar does not
expose every child operator span, so a UDT-overloaded `And` that itself returns
Boolean can still receive the grouping hint; this limitation is explicit in
the inventory rationale. The advisory asks for parentheses only and never
substitutes short-circuit operators, which could change evaluation behavior.
Regression coverage checks both source orders, Boolean and comparison
expressions, strings containing operator names, explicit grouping, integer
masks, short-circuit logic, longer chains, default opt-in behavior, and
compiler-less silence. This makes `RUF021` a partial mapping, not a full port.
The official Ruff pages for
[RUF021](https://docs.astral.sh/ruff/rules/parenthesize-chained-operators/),
[RUF038](https://docs.astral.sh/ruff/rules/redundant-bool-literal/),
[RUF046](https://docs.astral.sh/ruff/rules/unnecessary-cast-to-int/), and
[RUF069](https://docs.astral.sh/ruff/rules/float-equality-comparison/) were
reviewed.

`RUF064` was checked against the bundled FBC CRT declarations. There is no
portable language-level FreeBASIC mode API to analyze: POSIX `mode_t` calls
are declared by the Darwin stat header, while Windows exposes its own CRT
`_chmod` and `_umask` interfaces. FBLint does not currently support a Darwin
analysis target, so a target-specific diagnostic cannot be tested reliably.
Marked it not applicable for the current target set; revisit if Darwin
semantic analysis is added. See the [FreeBASIC C runtime reference](https://www.freebasic.net/wiki/wikka.php?wakka=ProPgCruntime)
and FBC's `inc/crt/sys/darwin/stat.bi` and `inc/crt/io.bi` declarations.

The inventory now has 354 deferred, 3 mapped, 1,673 not applicable, 395
partial, and 668 unreviewed entries. Remaining unreviewed entries are
clang-tidy 150, Pylint 156, and Ruff 362. The audit remains open. This batch
changes FBLint only; the FBC checkout and compiler binaries were not changed.

## 2026-10-01: Add compiler-backed mixed-operator precedence guidance

Reviewed the deferred Clippy `precedence` and `precedence_bits` checks against
their current documentation. `precedence` covers mixed arithmetic with shifts
or bitwise operators, plus method calls on closures. `precedence_bits` covers
shifts combined with bit masking/combining. The closure-call part has no direct
analogue in the supported FreeBASIC syntax. See the [Clippy precedence](https://rust-lang.github.io/rust-clippy/stable/index.html#precedence)
and [precedence_bits](https://rust-lang.github.io/rust-clippy/stable/index.html#precedence_bits)
documentation.

Implemented opt-in `FBL-STYLE-006` for unparenthesized same-level arithmetic,
shift, and bitwise operators in built-in integer expressions. The normal full
semantic model contains the expression root but not every child precedence
node, so FBLint now requests FBC's separate typed-expression-range model only
when the rule is enabled. It validates that schema-17 model independently and
stores its bounded operator spans separately, preserving the existing symbol
and binding facts. Each reported operator must have an exact built-in integer
operator span. Explicit grouping, floating and Boolean expressions, overloaded
operators, incomplete/multiline/non-ASCII syntax, and unsupported compiler
versions stay quiet. The rule never rewrites expressions. Tests cover both
arithmetic/shift orders, shift/mask and arithmetic/bitwise mixtures, grouping,
same-family chains, strings, overloaded operators, compiler-less silence,
strict-profile opt-in behavior, and style-profile behavior. The full
`test_proposed_rules.ps1` suite passed with FBC 1.20.4-2.

The two upstream entries are now partial mappings. The inventory has 352
deferred, 3 mapped, 1,673 not applicable, 397 partial, and 668 unreviewed
entries. Remaining unreviewed entries are clang-tidy 150, Pylint 156, and
Ruff 362. The audit remains open. This batch changes FBLint only; the FBC
checkout and compiler binaries were not changed.

## 2026-10-01: Review Python-only Ruff transformations and docstrings

Reviewed 19 Ruff entries against the live documentation and FreeBASIC's
implemented syntax and checks. `ARG005` is not applicable because FreeBASIC
has no lambda-expression syntax. `C405`, `C406`, `C408`-`C411`, `C413`,
`C415`, `C417`, and `C418` are Python collection-literal, comprehension,
slice, and built-in collection-call transformations. FreeBASIC has no matching
built-in construct family; a user-defined procedure with a similar name does
not establish Python collection semantics. See Ruff's documentation for
[unnecessary set construction](https://docs.astral.sh/ruff/rules/unnecessary-literal-set/),
[collection calls](https://docs.astral.sh/ruff/rules/unnecessary-collection-call/),
[subscript reversal](https://docs.astral.sh/ruff/rules/unnecessary-subscript-reversal/),
and [map with lambdas](https://docs.astral.sh/ruff/rules/unnecessary-map/).

`DOC102`, `DOC201`, `DOC202`, `DOC402`, `DOC403`, `DOC501`, and `DOC502` are
not applicable because they require Python function docstrings and their
structured parameter, return, yield, or exception sections. FreeBASIC comments
have no standard structural attachment to a procedure signature, so matching
those conventions would be speculative. The upstream checks are documented in
Ruff's [docstring parameter](https://docs.astral.sh/ruff/rules/docstring-extraneous-parameter/),
[return](https://docs.astral.sh/ruff/rules/docstring-missing-returns/),
[yield](https://docs.astral.sh/ruff/rules/docstring-missing-yields/), and
[exception](https://docs.astral.sh/ruff/rules/docstring-missing-exception/)
rules.

`C901` is now a partial mapping to `FBL111`. FBLint has a configurable routine
branch-complexity threshold, but it counts selected source-level `IF`, `FOR`,
`DO`, `WHILE`, and `SELECT CASE` statements rather than constructing a McCabe
control-flow graph. It excludes `ElseIf` and Boolean-expression paths, so the
two checks are related, not equivalent. `C414`, `BLE001`, the comma and
copyright checks, and the date/time checks remain unreviewed for separate
analysis rather than being swept into this batch.

The inventory now has 352 deferred, 3 mapped, 1,691 not applicable, 398
partial, and 649 unreviewed entries. Remaining unreviewed entries are
clang-tidy 150, Pylint 156, and Ruff 343. The audit remains open. This batch
changes FBLint only; the FBC checkout and compiler binaries were not changed.

## 2026-10-01: Review Ruff annotations, framework rules, and script metadata

Reviewed another 11 Ruff entries against the current rule documentation and
FBLint's actual input scope. `FA100` and `FA102` depend on Python future imports
and Python-specific type-annotation syntax. `FAST001` through `FAST003` depend
on FastAPI decorators, route parameters, and dependency metadata. These have no
FreeBASIC language or standard-library equivalent. See the upstream
[future-annotation rules](https://docs.astral.sh/ruff/rules/future-rewritable-type-annotation/)
and [FastAPI rules](https://docs.astral.sh/ruff/rules/fast-api-redundant-response-model/).

`EXE001` through `EXE005` check Python script shebangs and Unix executable-file
metadata. FBLint's source collector accepts `.bas` and `.bi` files; FreeBASIC
programs are compiled, and their native executable permissions or packaging
entrypoints are not properties of the source file. Keep such checks in the
build/package layer. See Ruff's [shebang and executable-file rules](https://docs.astral.sh/ruff/rules/shebang-not-executable/).

`FURB105` is a partial mapping to the existing `FBL-IO-019`. That rule reports
standalone `Print ""` and `? ""` statements, where the empty String adds no
text and `Print` by itself emits the same newline. The existing fixture checks
both occurrences, and the installed linter confirmed both findings. This does
not cover Ruff's redundant `sep` keyword cases or non-console output
destinations. See Ruff's [print-empty-string rule](https://docs.astral.sh/ruff/rules/print-empty-string/)
and the `FBL-IO-019` regression coverage in `test_proposed_rules.ps1`.

The inventory now has 352 deferred, 3 mapped, 1,701 not applicable, 399
partial, and 638 unreviewed entries. Remaining unreviewed entries are
clang-tidy 150, Pylint 156, and Ruff 332. The audit remains open. This batch
changes FBLint only; the FBC checkout and compiler binaries were not changed.

## 2026-10-01: Add compiler-backed Boolean call-site API check

Ruff's [boolean positional value rule](https://docs.astral.sh/ruff/rules/boolean-positional-value-in-call/)
reports direct `True` and `False` values passed to Boolean parameters. Since
FreeBASIC has no named-argument call syntax, a literal at the call site cannot
be repaired by adding a parameter name. FBLint now has opt-in `FBL-API-008`,
which recommends an enum or separate operation when the Boolean choice needs
more context.

The rule uses compiler binding references to identify the selected procedure
and compiler-confirmed parameter types to identify scalar Boolean slots. It
only analyzes direct, same-file procedure bodies and single-line,
parenthesized calls whose argument boundaries can be parsed unambiguously.
Computed Boolean expressions, Boolean variables, external or prototype-only
procedures, calls without parentheses, continued lines, and unsupported
semantic facts remain quiet. This is a partial mapping, not a claim of full
equivalence to Ruff's Python AST check.

The regression fixture covers `Sub` and `Function` calls, a Boolean in a
non-leading argument slot, multiple Boolean slots, an omitted optional
argument, commas and doubled quotes inside a string, computed and variable
arguments, a non-Boolean parameter, and unparenthesized `Sub` syntax. The
fixture compiles with FBC 1.20.4-2, and `test_proposed_rules.ps1` passed with
the candidate linter and semantic compiler. The candidate was built with the
installed `fbc64.exe`; no FBC source or compiler binary was changed.

The inventory now has 352 deferred, 3 mapped, 1,701 not applicable, 400
partial, and 637 unreviewed entries. Remaining unreviewed entries are
clang-tidy 150, Pylint 156, and Ruff 331. The audit remains open.

## 2026-10-01: Review Python logging API rules in Ruff and Pylint

Reviewed Ruff `G001`-`G004`, `G010`, `G101`, `G201`, `G202`, `LOG001`,
`LOG002`, `LOG004`, `LOG007`, `LOG009`, `LOG014`, and `LOG015`, along with
Pylint `W1201`-`W1203`. The Ruff formatting rules depend on Python logging's
deferred message interpolation, `LogRecord` attributes, `exc_info` behavior,
logger registry, or root-logger hierarchy. The Pylint rules likewise inspect
Python logging calls for eager `.format`, percent, or f-string construction.
These contracts do not exist in FreeBASIC's language or standard runtime.
FBLint has no project logger-object configuration, and a user-defined
procedure called `Log`, `Logger`, or similar is not evidence that it follows
Python logging semantics. The upstream checks are therefore not applicable
as written; a future configurable analysis for a project's explicitly
declared logging API would be a separate FreeBASIC rule, not a name heuristic.
See Ruff's [deferred logging-format rule](https://docs.astral.sh/ruff/rules/logging-string-format/),
[LogRecord collision rule](https://docs.astral.sh/ruff/rules/logging-extra-attr-clash/),
[exception-context rule](https://docs.astral.sh/ruff/rules/log-exception-outside-except-handler/),
and [root-logger rule](https://docs.astral.sh/ruff/rules/root-logger-call/),
and Pylint's [lazy logging rule](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/logging-not-lazy.html).

The Pylint pages currently identify themselves as `4.1.0-dev0`, while the
inventory rows carry catalog version `4.2.0-dev0`. The rule semantics were
reviewed from those live pages, but the inventory's Pylint catalog-version
metadata needs a separate source reconciliation.

The inventory now has 352 deferred, 3 mapped, 1,719 not applicable, 400
partial, and 619 unreviewed entries. Remaining unreviewed entries are
clang-tidy 150, Pylint 153, and Ruff 316. The audit remains open.

## 2026-10-01: Add compiler-backed Boolean-parameter API guidance

Ruff [FBT001](https://docs.astral.sh/ruff/rules/boolean-type-hint-positional-argument/)
checks Boolean-typed positional parameters because callers cannot tell what a
bare Boolean means. FBLint now has opt-in `FBL-API-009`. It reports each
compiler-confirmed scalar Boolean formal at the parameter identifier,
including aliases and parameters on continued declarations. It requires the
FBC 1.20.4 schema-12 procedure, symbol, and binding facts, and limits findings
to implementation-owned `.bas` `Sub`/`Function` bodies. External/exported,
operator, property, virtual/abstract, pointer, array-descriptor, prototype-only,
and incomplete semantic cases are skipped. The advice is to consider an enum
or separate operation; there is no automatic fix, and FreeBASIC has no named
argument syntax.

At this audit point, Ruff
[FBT002](https://docs.astral.sh/ruff/rules/boolean-default-value-positional-argument/)
was still unreviewed. A Boolean default can be assigned to a non-Boolean
formal, so FBL-API-009's compiler-confirmed Boolean-type test did not prove or
replace the default-value proposition.

The inventory now has 352 deferred, 3 mapped, 1,719 not applicable, 401
partial, and 618 unreviewed entries. Remaining unreviewed entries are
clang-tidy 150, Pylint 153, and Ruff 315. The audit remains open. This batch
changes FBLint only; the FBC checkout and compiler binaries were not changed.

## 2026-10-01: Complete the Ruff Boolean-trap argument family

Reviewed Ruff's complete FBT001-FBT003 family from the current rule pages.
They describe three separate propositions: a Boolean-typed formal (FBT001),
a Boolean default on a formal regardless of its declared type (FBT002), and a
Boolean positional value at a call site (FBT003). FBLint records these as
partial mappings to FBL-API-009, FBL-API-010, and FBL-API-008 respectively;
none is inferred from another.

FBL-API-010 requires FBC 1.20.4 extended semantic facts and compiler-bound
procedure parameters. It reports a direct Boolean `TRUE`/`FALSE` constant
(or QB-mode `__TRUE`/`__FALSE`) used as a default, including optional
surrounding parentheses and comments, at the formal's source name. The formal itself can be Integer or another
scalar type, which is the case FBL-API-009 cannot establish. The sidecar
binding must resolve the exact token to a Boolean literal constant, so a
shadowing `TRUE` with a different type is not reported. Compound expressions,
named-constant aliases, prototype-only, extern/export, operator, property,
virtual/abstract, and incomplete or unsupported signatures are excluded.
The check is opt-in and proposes design alternatives without rewriting the
signature.

Regression fixtures cover Boolean, alias, and Integer formals; `TRUE` and
`FALSE` in modern and QB dialects; parenthesized and commented defaults;
continued declarations; two defaults on one line; a Boolean expression; a
named Boolean constant; a shadowed `TRUE`; and a prototype. The proposed-rule
suite and product CLI suite passed against the candidate with the existing FBC
1.20.4 semantic compiler. FBC source and binaries were not changed.

The inventory now has 352 deferred, 3 mapped, 1,719 not applicable, 402
partial, and 617 unreviewed entries. Remaining unreviewed entries are
clang-tidy 150, Pylint 153, and Ruff 314. The audit remains open.

## 2026-10-01: Review Ruff's timezone-aware datetime family

Reviewed Ruff [DTZ001](https://docs.astral.sh/ruff/rules/call-datetime-without-tzinfo/),
[DTZ002](https://docs.astral.sh/ruff/rules/call-datetime-today/),
[DTZ003](https://docs.astral.sh/ruff/rules/call-datetime-utcnow/),
[DTZ004](https://docs.astral.sh/ruff/rules/call-datetime-utcfromtimestamp/),
[DTZ005](https://docs.astral.sh/ruff/rules/call-datetime-now-without-tzinfo/),
[DTZ006](https://docs.astral.sh/ruff/rules/call-datetime-fromtimestamp/),
[DTZ007](https://docs.astral.sh/ruff/rules/call-datetime-strptime-without-zone/),
[DTZ011](https://docs.astral.sh/ruff/rules/call-date-today/),
[DTZ012](https://docs.astral.sh/ruff/rules/call-date-fromtimestamp/), and
[DTZ901](https://docs.astral.sh/ruff/rules/datetime-min-max/). DTZ001-007 and
DTZ011-012 diagnose Python `datetime`/`date` operations that create or preserve
naive, timezone-unaware values. DTZ901 flags `datetime.min` and `datetime.max`
for the same lack of `tzinfo`.

FreeBASIC 1.20.4 does not provide an equivalent common timezone-aware datetime
type. Its [DATE](https://www.freebasic.net/wiki/KeyPgDate) and
[TIME](https://www.freebasic.net/wiki/KeyPgTime) functions return system date
and time strings, while [date serials](https://www.freebasic.net/wiki/ProPgDates)
are `Double` values. The `datetime.bi` declarations likewise carry serial
values without a timezone field. CRT/OS `tm` structures and UTC/local conversion
vary by target and are not a portable counterpart to Python's `tzinfo` model.
Inferring timezone intent from arbitrary `Double` values, custom UDTs, or
platform-specific calls would be unsound. These ten rules are therefore marked
not applicable rather than approximated by token matching; a separate,
explicitly configured FreeBASIC local-time policy could be considered later.

The inventory now has 352 deferred, 3 mapped, 1,729 not applicable, 402
partial, and 607 unreviewed entries. Remaining unreviewed entries are
clang-tidy 150, Pylint 153, and Ruff 304. The audit remains open.

## 2026-10-01: Review Ruff exception, copyright, and commented-code checks

Reviewed Ruff [BLE001](https://docs.astral.sh/ruff/rules/blind-except/),
[EM101](https://docs.astral.sh/ruff/rules/raw-string-in-exception/),
[EM102](https://docs.astral.sh/ruff/rules/f-string-in-exception/),
[EM103](https://docs.astral.sh/ruff/rules/dot-format-in-exception/),
[CPY001](https://docs.astral.sh/ruff/rules/missing-copyright-notice/), and
[ERA001](https://docs.astral.sh/ruff/rules/commented-out-code/).

BLE001 diagnoses Python `except` clauses that catch the full `Exception` or
`BaseException` hierarchy. FreeBASIC has no `try`/`except` hierarchy; its
[ON ERROR](https://www.freebasic.net/wiki/KeyPgOnerror) handler redirects
runtime errors identified by numeric [Err](https://www.freebasic.net/wiki/KeyPgErr)
codes. `FBL-ERR-004` checks how long that handler stays active, which is a
separate claim, so BLE001 is not mapped to it. EM101-103 concern exception
constructor messages repeated in Python's traceback. FreeBASIC's
[ERROR](https://www.freebasic.net/wiki/KeyPgError) takes a numeric code and invokes an
`On Error` handler; there is no corresponding exception constructor or
raise-expression traceback to inspect. These four rules are marked not
applicable.

CPY001 is a language-independent repository policy and applies in principle.
FBLint has project configuration, but no copyright notice/author pattern or
minimum-file-size settings. Choosing a default notice would hard-code policy;
the entry is deferred until a portable, documented configuration mechanism
and regression suite are added. ERA001 also applies conceptually, but Ruff
documents false positives for source-like prose. FBLint's compiler semantic
sidecar does not preserve comments, and the linter has no compiler-verified
comment-block check. It is deferred until inactive FreeBASIC code can be
distinguished from examples and prose without relying on token or fixture-name
heuristics.

The inventory now has 354 deferred, 3 mapped, 1,733 not applicable, 402
partial, and 601 unreviewed entries. Remaining unreviewed entries are
clang-tidy 150, Pylint 153, and Ruff 298. The audit remains open.

## 2026-10-01: FreeBASIC blanket-suppression safety

Ruff [PGH004](https://docs.astral.sh/ruff/rules/blanket-noqa/) warns when a
`noqa` annotation suppresses every diagnostic instead of naming the intended
rules. FBLint's accepted line and next-line suppression directives already
normalize both an empty selector and `*` to the explicit internal `ALL`
selector. Added opt-in `FBL-DOC-SUP-008` to report those accepted blanket
directives. Specific rule lists remain valid. The diagnostic does not suggest
a repair because the linter cannot infer which rule IDs the author intended;
regression tests cover wildcard and empty selectors, line locations, and the
safe targeted-selector boundary.

PGH004 is now mapped to `FBL-DOC-SUP-008`. The inventory has 354 deferred, 4
mapped, 1,733 not applicable, 402 partial, and 600 unreviewed entries. The
remaining unreviewed counts are clang-tidy 150, Pylint 153, and Ruff 297. The
audit remains open.

## 2026-10-01: Add configurable copyright-notice coverage

Ruff [CPY001](https://docs.astral.sh/ruff/rules/missing-copyright-notice/)
checks for a configurable copyright notice in the first 4096 file bytes. Its
[settings](https://docs.astral.sh/ruff/settings/#lint_flake8-copyright_notice-rgx)
also allow a minimum file size and a required author following the notice.
Added opt-in `FBL-DOC-COPY-001` with corresponding `fblint.toml` settings. It
checks the same byte window, notice pattern, minimum size, and author position;
malformed patterns fail configuration loading. Regression tests cover missing
and present notices, `(C)` and © forms, custom expressions, author mismatch,
the size threshold, notices beyond byte 4096, and invalid patterns.

This is a partial mapping: FBLint uses TRE POSIX extended regular expressions
rather than Ruff's Rust regex syntax, has its own configuration discovery, and
skips wide-encoded source files. The candidate compiled with FreeBASIC
1.20.4-1 and `test_product_cli.ps1` passed using the installed FBC semantic
compiler. The installed linter was not replaced.

Refreshing the upstream catalogs added eight entries since the previous
snapshot. The inventory now has 353 deferred, 4 mapped, 1,733 not applicable,
403 partial, and 608 unreviewed entries. Remaining unreviewed entries are
clang-tidy 150, Clippy 8, Pylint 153, and Ruff 297. The upstream audit remains
incomplete.

## 2026-10-01: Review newly added Clippy entries

Reviewed the eight Clippy entries added by the refreshed stable catalog:
`assert_is_empty`, `block_scrutinee`, `definition_in_module_root`,
`manual_bit_width`, `mismatched_bit_width_type`,
`nonnull_unchecked_on_box_ptr`, `rest_pattern_accessible_field`, and
`unnecessary_rest_pattern`. All eight are not applicable to FreeBASIC. Their
behavior depends on Rust assertion macros and container types, edition-specific
temporary-drop rules, `mod.rs` layout, Rust integer APIs, `Box`/`NonNull`
ownership APIs, or struct-rest patterns. These are language/runtime constructs
with no equivalent FreeBASIC expression to lint; adding token-level lookalikes
would not preserve the upstream checks' meaning.

The refreshed catalog had raised the unreviewed count from 600 to 608. Marking
these eight entries resolved returns the inventory to 600 unreviewed, not below
the prior checkpoint. Current totals are 353 deferred, 4 mapped, 1,741 not
applicable, 403 partial, and 600 unreviewed. Remaining unreviewed entries are
clang-tidy 150, Pylint 153, and Ruff 297. No new FBLint rule was added in this
pass; the upstream audit remains incomplete.

## 2026-10-01: Implement explicit procedure-exit counting

Pylint `R0911` and Ruff `PLR0911` flag procedures with more than six explicit
returns by default. Added opt-in `FBL-DESIGN-005`, using FBC 1.20.4 semantic
procedure spans plus a conservative FreeBASIC statement scan. It counts
`Return` and procedure-level `Exit Function/Sub/Property/Operator/Constructor/
Destructor`; loop exits, strings, comments, known macros, conditional
compilation, continuations, inline assembly, invalid binding facts, and
overlapping spans do not produce findings. `max-returns` configures the
threshold; zero reports any explicit procedure exit. This is partial rather
than a direct port because it does not model `Goto` or exits introduced by
macros.

The earlier 2026-09-30 entry records a discarded experiment that temporarily
used the same ID for method counts; that candidate was never installed. The ID
is now assigned to this tested return-count rule.

The full proposed-rule and product-CLI regression suites pass with the
compiler-backed build. The fixture verifies eight exits are reported at the
default limit, six remain quiet, inline `If` exits count, and comments, strings,
and `Exit For` do not affect the count. Procedures containing a known macro or
inactive conditional compilation are conservatively skipped. The tested
ruleset `2026.10.013` is installed as `fb_linter.exe`; the prior binary is
preserved outside the project directory. During test isolation, FBC
1.20.4-2's semantic-model invocation crashed on a temporary procedure fixture
containing an initialized dynamic `String` local; ordinary compilation and the
final sidecar fixture succeed. No FBC source was changed.

Both upstream entries now map partially to `FBL-DESIGN-005`. This resolves two
of the remaining entries: current totals are 353 deferred, 4 mapped, 1,741 not
applicable, 405 partial, and 598 unreviewed. Remaining unreviewed entries are
clang-tidy 150, Pylint 152, and Ruff 296. The upstream audit remains open.

## 2026-10-01: Audit Ruff NumPy, pandas, import, and typing-import rules

Reviewed 37 Ruff rules against the [official rule catalog](https://docs.astral.sh/ruff/rules/)
and the linked rule documentation. The 17 `NPY`/`PD` entries are checks for
NumPy and pandas APIs, version migrations, or DataFrame/Series behavior. Those
Python library contracts are not present in FreeBASIC; matching identifiers
such as `np`, `pd`, or `df` would not establish the required semantics. All 17
are recorded as not applicable. The upstream documentation also marks
`PD901` as removed for being overly opinionated.

The other 20 entries cover Python imports, Python package layout, PEP 613 type
aliases, runtime annotations, `typing.cast`, `TYPE_CHECKING`, and Python 3.15
lazy imports. Eighteen are not applicable because FreeBASIC declarations are
statically compiled and `#include` is textual source insertion rather than a
runtime/package import. `I002` is deferred: a required-include project policy
could be useful, but needs explicit semantics for transitive, conditional, and
textually ordered includes. `TID251` is deferred as a potentially useful
semantic banned-symbol policy; Fblint does not yet have project configuration
or qualified-symbol matching for it. These two should not be approximated by
name-only matches.

Each disposition and its rule-specific rationale is stored in
`generate_upstream_rule_inventory.ps1` and the regenerated CSV. Regeneration
against the current upstream sources completed successfully. Current totals
are 355 deferred, 4 mapped, 1,776 not applicable, 405 partial, and 562
unreviewed. Remaining unreviewed entries are clang-tidy 150, Pylint 152, and
Ruff 260. The catalog refresh now contains 3,102 entries; the audit remains
open, and no FreeBASIC compiler source was changed.

## 2026-10-01: Audit Pylint import, type-check, and type-documentation rules

Reviewed 19 Pylint entries against the [official messages and checker
documentation](https://pylint.pycqa.org/en/latest/user_guide/messages/index.html).
Eight import/type-check messages are not applicable because they depend on
Python runtime module imports, `isinstance`, or Python 3.12 PEP 695 syntax.
`W0154` is a renamed alias for `C0123`; `W0402` and `W9004` are likewise old
message IDs, with the latter renamed to `W9016`. The current Pylint docs
confirm these renames.

Five entries are deferred: `R0401` could motivate a resolved FreeBASIC include
cycle analysis, but the textual include graph must distinguish conditional and
guarded edges; `W0401`/`W0614` concern Python wildcard imports and are not
identical to `Using Namespace`; `W0611` needs compiler-backed namespace-use
analysis; and `W0407` needs an explicit project-configured API migration map.
These require more than matching import-like tokens.

Of the six optional `docparams` checks, five are not applicable because
FreeBASIC parameter and return types are already compiler-visible and Python
generator yield types have no corresponding contract. `W9018` is deferred:
comparing documented parameter types with declarations could be valuable, but
Fblint has no selected structured API-comment grammar. The individual
decisions are persisted in the inventory generator and CSV.

The regenerated inventory has 3,102 rows: 361 deferred, 4 mapped, 1,789 not
applicable, 405 partial, and 543 unreviewed. Remaining unreviewed entries are
clang-tidy 150, Pylint 133, and Ruff 260. The upstream audit remains open.

## 2026-10-01: Add conservative FreeBASIC include-cycle analysis

Added `FBL-INC-011` to the project index. It detects a back-edge through
resolved, direct-literal includes between user `.bas` and `.bi` files when
every edge in that cycle is outside a conditional-compilation block. Include
cycles using `#include once` still count as structural cycles. Conditional,
macro-generated, unresolved, C-header, and system-header edges are excluded.
The traversal tracks active paths separately from the already-scanned set and
caps nested include analysis at 64 levels.

This gives a conservative partial analogue to Clang-Tidy
[`misc-header-include-cycle`](https://clang.llvm.org/extra/clang-tidy/checks/misc/header-include-cycle.html)
and Pylint [`R0401 cyclic-import`](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/cyclic-import.html).
The inventory now links both entries to `FBL-INC-011`; Pylint's prior deferred
disposition was replaced because the implemented subset is now testable.

Regression tests cover an unconditional cycle, a cycle using `#include once`,
a conditional cycle that must not warn, and an acyclic graph. The `fbc64.exe`
warning-enabled build passed, as did the proposed-rule suite, all 84 exact
recurring-rule findings, repair tests, and product CLI tests. The installed
linter's standalone strict scan of `fb_linter_project_index.bi` reported 25
warnings: two routine-size/complexity warnings and 23 names supplied by the
including translation unit. It reported no errors. The linter's empty-array
warning on the new stack growth was removed by tracking the initialized
capacity explicitly. An `FBL-INC-011`-only scan of FBLint's own main-source
include tree found no cycle. No FBC source was changed. The tested build is
active at `C:\fblint\fb_linter.exe`; the prior binary is preserved as
`fb_linter.exe.pre-include-cycle-20261001`.

The regenerated inventory has 3,102 rows: 360 deferred, 4 mapped, 1,789 not
applicable, 407 partial, and 542 unreviewed. Remaining unreviewed entries are
clang-tidy 149, Pylint 133, and Ruff 260. Two upstream entries are now partial
mappings, but only one previously unreviewed entry was consumed because the
Pylint entry had been deferred. The broader upstream audit remains open.

## 2026-10-01: Review positional-argument and Python-version rules

Reviewed the pending Pylint `R0917` and Ruff `PLR0917` entries against their
official documentation. Both check for an excessive number of positional
arguments; FreeBASIC procedure calls do not have named-argument syntax, so
ordinary formal parameters are positional. These are partial mappings to
`FBL-API-004`: it counts compiler-confirmed explicit parameters for analyzed
source procedures, excludes compiler-generated method parameters and
prototype-only declarations, is opt-in, and defaults to seven parameters.
Pylint's positional limit defaults to three, while Ruff's defaults to five,
so these remain partial mappings. The inventory generator now also records the existing
partial mappings for Pylint `R0913` and Ruff `PLR0913`, rather than relying on
preserved CSV state alone. See the [Pylint positional-argument rules](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/too-many-positional-arguments.html)
and the [Ruff positional-argument rule](https://docs.astral.sh/ruff/rules/too-many-positional-arguments/).

Reviewed Ruff `YTT101`, `YTT102`, `YTT103`, `YTT201`, `YTT202`, `YTT203`,
`YTT204`, `YTT301`, `YTT302`, and `YTT303`. These checks depend on Python's
runtime `sys.version`/`sys.version_info` values or the third-party `six.PY3`
compatibility flag. FreeBASIC compiler-version conditionals are a different
mechanism and do not establish Python runtime-version compatibility, so the
entries are not applicable rather than candidates for name-based rules. The
official [YTT101](https://docs.astral.sh/ruff/rules/sys-version-slice3/),
[YTT202](https://docs.astral.sh/ruff/rules/six-py3/), and
[YTT303](https://docs.astral.sh/ruff/rules/sys-version-slice1/) descriptions
represent the version-string, compatibility-flag, and version-prefix groups.

Regenerated the complete upstream inventory from the current official
catalogues: 3,102 entries, with 360 deferred, 4 mapped, 1,799 not applicable,
409 partial, and 530 unreviewed. The remaining unreviewed entries are
clang-tidy 149, Pylint 132, and Ruff 249. This batch resolved 12 pending rows
(10 not applicable and 2 partial); no FreeBASIC compiler or linter rules were
changed.

## 2026-10-01: Bind loop counters and literal joins to compiler evidence

Replaced `FBL-LOOP-004`'s counter-name match with compiler binding identity.
The supported check now recognizes direct and compound writes to any active
FOR counter, including an outer counter inside a nested loop. `FBL-LOOP-008`
uses the same binding stack to distinguish genuine counter reuse from a
same-named but separately declared local. Comma-separated NEXT closures are
handled; continued or compound loop controls, conditional compilation,
generated controls, macros, includes inside an active loop, and stack overflow
disable tracking conservatively. Procedure boundaries reset the state.
Compiler-less runs do not emit these two findings. Pylint
[`W2901 redefined-loop-name`](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/redefined-loop-name.html)
is now a partial mapping to these checks, not a name-based approximation.

Added four compiler-backed literal rules in
`src/fb_linter_string_literal_rules.bi`:

- `FBL-STR-018`: an ungrouped adjacent-literal join in a brace initializer
  may represent an omitted element separator. Grouped intentional joins stay
  quiet. This partially maps Ruff
  [`ISC004`](https://docs.astral.sh/ruff/rules/implicit-string-concatenation-in-collection-literal/).
- `FBL-STYLE-007`: opt-in same-line implicit joins, corresponding partially
  to Ruff [`ISC001`](https://docs.astral.sh/ruff/rules/single-line-implicit-string-concatenation/).
- `FBL-STYLE-008`: opt-in joins across physical continuations, corresponding
  partially to Ruff [`ISC002`](https://docs.astral.sh/ruff/rules/multi-line-implicit-string-concatenation/).
- `FBL-STYLE-009`: explicitly selected opposite style for literal-only
  concatenation operators, corresponding partially to Ruff
  [`ISC003`](https://docs.astral.sh/ruff/rules/explicit-string-concatenation/).
  It takes precedence over STYLE-007/008 when both conventions are selected.

The semantic reader retains exact physical start/end positions for compiler-
folded string literals in a separate bounded index. The source scanner must
match that compiler range before reporting. It handles explicit escaped and
unescaped prefixes, doubled quotes, literal runs, intervening comments,
physical continuations, and source-established OPTION ESCAPE. Conditional
regions, macro bodies/invocations, assembly, non-ASCII source, ambiguous escape
mode, unsupported facts, and incomplete or compiler-less models stay outside
the supported subset. Existing same-line expression APIs are unchanged. See
[compiler-semantic-model.md](compiler-semantic-model.md) for the evidence and
scope contracts.

Ruff COM812/COM818/COM819 are recorded as not applicable after reviewing the
Python trailing-comma and bare-tuple contracts against FreeBASIC's initializer
and optional-argument grammar. Together with W2901 and ISC001-004, this resolves
eight pending rows: five partial mappings and three not-applicable decisions.
The regenerated inventory has 3,102 entries: 360 deferred, 4 mapped, 1,802 not
applicable, 414 partial, and 522 unreviewed. Remaining unreviewed counts are
clang-tidy 149, Pylint 131, and Ruff 242.

Also fixed an inherited `FBL514` false positive: a MID read beginning a physical
continuation of a multi-line IF expression is no longer treated as a MID
assignment. First-line MID writes retain their checks. The contextual-safety
fixture exercises a three-line comparison that the old scan misclassified.

The warning-enabled `fbc64.exe` build succeeds. All five regression suites
pass: proposed rules, recurring rules (102 exact findings), literal rules,
source repairs, and product CLI. Literal tests compare exact file/line/column/
rule output across six profile/selection/compiler cases and two source
dialects, and compile both fixtures independently. Loop tests cover shadowing,
outer-counter writes/reuse, source-boundary ambiguities, and compiler-less
silence. The fixtures are compile-only; unsafe example code is not executed.

The installed-binary strict scan of all 11 changed/generated FreeBASIC files
reports zero errors and 249 warnings. The new literal-rule module and MID
context fixture have no findings. Deliberate counter/initializer defects and
OPTION ESCAPE strings account for fixture findings. Remaining implementation
findings include pre-existing size/complexity warnings, implementation-only
shared storage in an include, and standalone include/name-analysis limits;
the FOR close index's implicit loop-control use is also misclassified as
unread. These were reviewed without adding broad suppressions or changing
correct code to satisfy heuristics. The full report is preserved in
[lint-semantic-ruleset-2026.10.014-20261001.csv](lint-semantic-ruleset-2026.10.014-20261001.csv).

Installed `C:\fblint\fb_linter.exe` reports version 1.0.0, ruleset
`2026.10.014`, with 497 built-in rules. Its SHA-256 is
`4D0328DF56D67720F13863DF82097F3B880CA08A5F0BD59C6E88F18C21673088`.
The previous executable is retained as
`fb_linter.exe.pre-2026.10.014-20261001`. No FreeBASIC compiler source or binary
was changed. The upstream audit and implementation goal remain incomplete.

## 2026-10-01: Positional argument order and schema-20 consumer migration

Reviewed 64 individual entries since 2026.10.014: six clang-tidy, 26 Pylint,
and 32 Ruff. The procedure/signature, method-protocol and string pass accounted
for 50; all 14 remaining Ruff naming entries accounted for the other 14.
The inventory generator records the decision and reason for each entry, with
its official source URL. Totals are now 1,843 not applicable, four mapped,
420 partial, 377 deferred and 458 unreviewed in the same 3,102-entry catalog.
This is classification progress, not 64 implemented checks.

Added strict-profile `FBL-API-011` for a complete, nontrivial permutation of
unique actual and formal argument names in a compiler-resolved call. It
matches BASIC names case-insensitively, handles root procedures, selected
overloads, methods, namespaces, named prototypes and physical continuations,
and requests review without rewriting arguments. Exact compiler binding and
source-signature agreement are required. Included signatures, fuzzy name
similarity, complex argument expressions, macros, ambiguous identities and
incomplete or compiler-less models are excluded. Pylint W1114 and clang-tidy
`readability-suspicious-call-argument` therefore remain partial mappings.

Four other entries received existing partial mappings: Pylint R1704 and Ruff
PLR1704 to assigned-ByVal-parameter loop reuse, Pylint W0238 to selected unused
private fields, and Pylint W1404 to the compiler-backed initializer literal
join check. These are not new diagnostics. Signature-name drift, optional
defaults across virtual slots, pointee constness, inherited field hiding,
redundant forwarding methods and configurable naming conventions remain
deferred. Python decorators, dunder/import naming and runtime-only object
protocols were not converted into misleading name-based FreeBASIC checks.

The installed semantic compiler was independently upgraded from schema 17 to
schema 20 during this pass. No FBC source or binary was changed or rebuilt by
this work. The FBLint reader now validates the complete schema-20 model before
publishing facts, using completed type snapshots, canonical identity links,
normalized global ownership and absent-operator sentinels. The adapter keeps
existing rule APIs and rejects malformed or incomplete metadata. Its native
runtime-checked tests exercise the actual production reader, not a duplicate
test parser. This was necessary compatibility work, not an additional
upstream-rule implementation. See [compiler-semantic-model.md](compiler-semantic-model.md)
for the record, ownership, bounds and exclusion contracts.

Also fixed a concurrent-job race by retaining the unique temporary basename's
reservation until cleanup completes. A boolean identity check now rejects an
ungrouped prefix or suffix of a longer logical chain. The modulo-one check
explicitly rejects overloaded operators in its lowered-call path; completed
schema-20 facts recover two valid existing-fixture findings, including a
known integer-returning call whose side effects must not be removed.
The magic-value comparison fixture also recovers two correct findings within
an OrElse condition because separate built-in comparison spans are now
available. Its exact expectations increase from five to seven without a
change to that rule's implementation or operand contract.

The warning-enabled build reports version 1.0.0 and ruleset
2026.10.015 with 498 built-in rules. Its SHA-256 is
`A0FDC51A43FD4BD4B6B1D76A445E3C514BB668DD44003B43668BDA0B437F98C1`.

Verification passed all eight regression suites: proposed rules,
recurring rules (102 exact findings), string literals, argument order, source
repairs, product CLI, concurrent semantic jobs and semantic metadata.
Argument-order cases require 18 exact findings on both Windows and Linux
semantic targets, 19 when the deliberate suppression is not honored, and
silence on safe, ignored and compiler-less controls. Concurrent jobs verify
64 live unique reservations and 24 processes with 13 exact findings each.
Metadata tests cover 35 cases against the production reader compiled with
runtime checks. Windows/Linux target facts are tested here; this is not a
claim of a native Linux executable build. Unsafe fixtures are compiled, not
executed.

The previous installed binary's strict scan of the 12 changed/generated
FreeBASIC files reported zero errors and 165 warnings; the schema-20 producer
was not supported by that older reader, so this is a baseline source scan,
not compiler-backed proof. Its report is preserved in
[lint-semantic-ruleset-2026.10.015-20261001.csv](lint-semantic-ruleset-2026.10.015-20261001.csv).
The new binary's focused strict scan of ten reader/rule/test files reports
zero errors and 105 warnings, including the expected 18 argument-order,
13 modulo-one and seven magic-value findings. Other warnings include
standalone include dependencies, bounded MID masking, intentionally one-based
wire identities, allocation guidance and deliberate erased-array probes.
The trailing-blank-line formatting warning was corrected. The metadata test's
ownership note was added after reviewing its documentation warning. No broad
suppression was added to hide these results. The current focused report is
[lint-semantic-ruleset-2026.10.015-focused-20261001.csv](lint-semantic-ruleset-2026.10.015-focused-20261001.csv).
The FreeBASIC/lint workflow required compile checks, exact positive locations
and quiet counterexamples before installation.

Installed `C:\fblint\fb_linter.exe` is byte-identical to the final tested
binary, SHA-256
`A0FDC51A43FD4BD4B6B1D76A445E3C514BB668DD44003B43668BDA0B437F98C1`.
The preceding 2026.10.014 executable is retained under
`backups\fb_linter.exe.pre-2026.10.015-20261001`, with SHA-256
`4D0328DF56D67720F13863DF82097F3B880CA08A5F0BD59C6E88F18C21673088`.
The compiler remains at externally installed 1.20.4-3, schema 20, SHA-256
`6778A0B19F6BA23074BB1F696AF633A94DBA8E8F7A220C0D9DCDEEE6FF0DAE4F`.
This pass removed its owned temporary probe directories and superseded stage
binaries while retaining source fixtures and final reports. The full audit
and implementation goal remain open: 458 unreviewed, 377 deferred and
420 partial entries still require work.

Final review reproduced an enum-membership validation hole: a malformed
binding role containing `declaration|reference` was accepted as though it were
one allowed value. The guard now rejects delimiters in an enum value, with
three new damaged-model cases for binding role, type visibility and storage.
The trailing blank line was also removed. All eight suites were rerun and
passed on the final guard build. The build hash above identifies the installed
final executable. A transient file lock delayed the copy once; installation
succeeded without terminating any other process.

## Ruleset 2026.10.016: compiler-bound declaration and inherited contracts

This implementation-first batch adds five diagnostics, bringing the installed
catalog from 498 to 503. It changes six upstream entries from deferred to
partial: clang-tidy `readability-inconsistent-declaration-parameter-name` and
`google-default-arguments`, Pylint `W0222`, `W0237`, `W0244`, and Ruff
`PLW0244`. These are six catalog mappings to five checks, not six new checks.
No additional unreviewed entry was classified.

| Diagnostic | Implemented FreeBASIC evidence and behavior |
| --- | --- |
| `FBL-API-012` | Compare physical names in the same canonical compiler-defined formal slot across prototypes and bodies. Included headers, methods, overloads, array descriptors and continuations are covered. BASIC case and a complete-name prefix/suffix are allowed; unnamed and compiler-keyword prototype names stay quiet. |
| `FBL-API-013` | Opt-in/style guidance for optional formals on actual virtual or abstract slots. Included and prototype-only declarations are supported. An unnamed formal is reported at its owning procedure. |
| `FBL-API-014` | Follow actual overridden procedure IDs, virtual-slot identity and formal ordinals. Report optional-status changes and unequal compiler-folded signed, unsigned or floating defaults. Equivalent folded expressions and unknown dynamic default values stay quiet. |
| `FBL-API-015` | Opt-in/style guidance for name drift in corresponding inherited formal slots. This does not claim a Python keyword-call failure: FreeBASIC positional calls remain valid. |
| `FBL-DECL-027` | Follow compiler-defined field ownership and direct/transitive base types. Report accessible inherited field hiding, excluding unrelated types and a private nearest base field. |

`fb_linter_semantic_contracts.bi` retains selected completed `F`, `G`, `U`,
`T`, `H`, `B`, `N` and `C` facts only after full schema-20 validation. It does
not invent signatures from declarations or match inheritance by method name.
Canonical relationships join prototype/body identities before bindings are
retained. This is necessary because FBC replaces retained prototype parameter
names with body names; the final name snapshot cannot prove earlier name drift.

`fb_linter_contract_rules.bi` projects physical declaration names through
bounded source-cache coordinates, preserves included-header reporting and
reads narrow suppressions from the declaration's own source. Block-comment
directive examples remain inactive. Identical included findings are not
duplicated across independently analyzed roots. Metadata and temporary
suppression caches have explicit reset/erase ownership between analyses.

Verification on the installed, tested build:

- `test_contract_rules.ps1`: 16 cases, 33 exact findings on Windows and Linux
  semantic targets, three suppressed controls, individual rule selection,
  profile defaults, ignored rules, compiler-less silence, reversed root order,
  included implementations and multiple-root deduplication. Safe controls cover
  case/prefix names, unnamed and keyword-shaped prototypes, macros/remaps,
  unrelated overloads, private fields, equivalent folded constants and unknown
  dynamic defaults. Unnamed abstract prototype defaults are covered too.
- The fixture is compiled and executed with observed output
  `base-default= 2010`, `derived-default= 2020`, `base-field= 7`, and
  `derived-field= 42`. These values establish static default selection and
  separate inherited-field storage, rather than assuming C++/Python behavior.
- `test_semantic_metadata.ps1`: 35 production-reader cases compiled with
  `-exx`, now including actual contract retention and complete owned-array
  reset. Rejected schema/metadata cases still remain rejected.
- All nine suites pass: proposed, recurring (102 exact findings), literal,
  argument-order (18 exact findings), contracts, repairs, product CLI,
  concurrency (64 unique reservations and 24 simultaneous processes), and
  metadata. Contract and metadata tests are also run after installation.
- The installed predecessor's strict scan of all 11 changed/generated
  FreeBASIC files reported zero errors and 160 warnings. Adding the missing
  once pragma to the remap-control header resolves its include-guard warning.
  The final build's scan reports zero errors and 175 warnings, including the
  16 intentional strict contract findings. The other 159 are reviewed advisory
  results: chiefly standalone include dependencies, descriptor-mode guidance,
  bounded/erased-array probes, wire-ID loops, amortized array growth, existing
  source debt and the deliberate included-implementation control. No blanket
  suppression was added. Reports are
  [baseline](lint-contracts-ruleset-2026.10.016-20261001.csv) and
  [final](lint-contracts-ruleset-2026.10.016-final-20261001.csv).

Known scope remains explicit. Nonphysical macro/remapped names and non-ASCII
prefixes requiring UTF-16 coordinate conversion are not compared. String,
reference and composite default values are not claimed unequal. Promoted
anonymous-aggregate fields are not covered. The missing-Override spelling
policy remains deferred until written-header evidence handles macros and
custom spellings. The stale inventory statement that FreeBASIC lacks Override
was corrected against its actual parser; the keyword does exist. No automatic
API, default or field rewrite is offered.

`C:\fblint\fb_linter.exe` is byte-identical to the tested build, SHA-256
`6BE02963535AD79DC76C2058F45D0342EFE1765766278378DCAF70C6F03FB7C9`.
The preceding installed executable is retained as
`backups\fb_linter.exe.pre-2026.10.016-20261001`, SHA-256
`A0FDC51A43FD4BD4B6B1D76A445E3C514BB668DD44003B43668BDA0B437F98C1`.
FBC source and compiler binaries were not changed or rebuilt. The semantic
producer remains schema 20/1.20.4-3, SHA-256
`6778A0B19F6BA23074BB1F696AF633A94DBA8E8F7A220C0D9DCDEEE6FF0DAE4F`.
The build/link compiler remains SHA-256
`9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.
Windows/Linux target facts are verified; a native Linux linter build is not
claimed by these Windows-hosted semantic tests.

The refreshed catalog still has 3,102 entries: 1,843 not applicable, four
mapped, 426 partial, 371 deferred and 458 unreviewed. The full per-rule audit
and implementation objective remains open.
The six owned probe/staging artifacts, including generated C and duplicate
executables, were removed after verification. Source fixtures, final reports,
the installed executable and its predecessor rollback remain in their
documented locations.

## Ruleset 2026.10.017: member policies and exact receiver identity

This implementation batch adds two diagnostics and substantially improves one
existing check. The installed catalog rises from 503 to 505. Three previously
unreviewed clang-tidy entries become partial: override visibility, exposed
member state, and conversion of unused-receiver methods to static methods.
The deferred field-policy alias and Clippy `unused_self` also gain partial
implementations. Existing Pylint R0201/R6301 and Ruff PLR6301 mappings now
describe the stronger receiver evidence. Eight inventory rows share three
checks; these are not eight new diagnostics.

- `FBL-API-016` compares visibility across actual canonical override IDs and
  equal virtual slots. All six public/protected/private change directions,
  unchanged access, abstract prototypes and included headers are tested.
  Same-named unrelated overloads remain quiet. It is opt-in/style API guidance,
  not a claim that virtual dispatch fails or a suggestion to rewrite access.
- `FBL-DECL-028` combines compiler-defined field ownership with source-origin,
  non-static member-method attributes. Mutable public/protected instance
  fields in a type with user-declared behavior receive opt-in/style guidance.
  Explicit constructors count as user behavior. Plain records, compiler-
  generated methods, static-only utilities, static/private fields and
  top-level-const fields stay quiet. The tests distinguish a mutable pointer
  to const data from an immutable pointer field.
- Schema-20 `FBL-METH-002` retains exact canonical receiver formal and body-
  variable identities. It no longer treats another object's fields/methods,
  a ByRef alias of another object, or static-only access as use of this
  receiver. Compiler bindings preserve unevaluated `TypeOf`/`SizeOf` uses;
  typed AST VAR nodes preserve implicit receiver use through fields, aliases,
  addresses, macros and With. Generated result initialization and final loads
  no longer make an empty Function look like a user body. Virtual/inherited
  slots, special methods, empty bodies and opaque assembly remain quiet.
  Included bodies, namespaces, overloads, const methods and continued headers
  are tested. Style or explicit selection enables this advisory; no signature
  or ABI is automatically changed. Earlier schemas keep the binding-only path.

The selective consumer retains completed T attributes, hidden G instance
slots, P body identity, B references and AST ownership only after whole-model
validation. P starts at the last parsed header line. A unique physical B
declaration and verified source continuations supply the report location,
not an assumed P edit range. Included bodies use their own narrow
suppressions; identical reports are deduplicated across roots.

The upstream behavior was checked against the actual primary matchers for
[visibility changes](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/misc/OverrideWithDifferentVisibilityCheck.cpp),
[non-private fields](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/misc/NonPrivateMemberVariablesInClassesCheck.cpp),
[static-method conversion](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/readability/ConvertMemberFunctionsToStatic.cpp),
and [unused self](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/unused_self.rs).
The field check's implementation targets non-private fields despite a
contradictory phrase in the documentation page. FreeBASIC semantics were
checked against its compiler metadata contract, current AST classes and native
fixtures, not assumed from C++ or Rust.

Verification on the final candidate:

- Member contracts: 14 cases with 18 exact Windows/Linux semantic-target
  findings and three deliberately suppressed controls. Selection, defaults,
  ignores, compiler-less silence, included implementations, reversed roots
  and multiple-root deduplication are covered. The safe empty Function keeps
  the compiler's expected unset-result warning, but receives no unused-receiver
  finding. Its separate empty-body/result diagnostics remain intact.
- Native observed output is `base-view= 20`, `child-view= 22`,
  `private-slot= 23`, `other-instance= 6`, and `static-only= 11`. The public
  base call reaches the private override; other-object/static-only methods
  behave without reading their own receiver.
- Metadata: 36 cases against the actual reader and retainer compiled with
  runtime checks, including the member model, canonical receiver ownership
  and complete owned-array reset. Malformed metadata remains rejected.
- All ten suites passed on SHA-256
  `A49F70F0A4168734744AB98C987E357B3167EB99A558543CFA0B046B26124777`:
  proposed, recurring (102 exact findings), literal, argument-order (18 exact
  findings), prior contracts (33 exact findings), member contracts, repairs,
  product CLI, concurrency (64 unique reservations and 24 jobs with 13 exact
  findings each), and metadata. PowerShell runners throw on failure; README
  commands no longer mistake a stale native LASTEXITCODE for script status.
- Installed predecessor and final-candidate strict scans of all ten
  changed/generated FreeBASIC files each report zero errors and 61 reviewed
  warnings. These include source-parser regex import limitations, existing
  complexity/unreachable-code advice, bounded/erased-array probes, intentional
  one-based wire identities, geometric array growth, documented shared model
  state and deliberate assembly/empty/include fixture controls. The retention
  dispatcher has complexity advice; its explicit per-record routing remains
  within this file's documented boundary. No blanket suppression was added.
  Reports are [baseline](lint-member-contracts-ruleset-2026.10.017-baseline-20261001.csv)
  and [final](lint-member-contracts-ruleset-2026.10.017-final-20261001.csv).

Coverage remains partial. Unsupported macro/remapped or non-ASCII-prefix
physical names are not projected. The field policy excludes unions, promoted
anonymous fields and immutable fields. Upstream per-class/visibility/exported-
API policy options are not copied literally. Opaque assembly can depend on
unnamed ABI registers, and generated-only bodies are not static-conversion
candidates. No automatic access, layout or method rewrite is offered. These
Windows-hosted Linux-target tests do not claim a native Linux linter build.

The installed binary is byte-identical to that tested candidate. The preceding
2026.10.016 executable is retained as
`backups/fb_linter.exe.pre-2026.10.017-20261001`, SHA-256
`6BE02963535AD79DC76C2058F45D0342EFE1765766278378DCAF70C6F03FB7C9`.
FBC source and compiler binaries were not changed or rebuilt. The semantic
producer remains SHA-256
`6778A0B19F6BA23074BB1F696AF633A94DBA8E8F7A220C0D9DCDEEE6FF0DAE4F`,
and the build/link compiler remains SHA-256
`9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.

After installation, the member and metadata suites passed again against the
installed executable/production reader. Eight owned probe/staging files,
including generated C and duplicate executables, were removed after those
checks. Source fixtures, final reports, installed binary and predecessor
rollback remain. Two unrelated older artifacts found during the read-only
directory check were left untouched.

The refreshed catalog still has 3,102 entries: 1,843 not applicable, four
mapped, 431 partial, 369 deferred and 455 unreviewed. The combined unfinished
count remains 1,255 because partial coverage is not completion. The full audit
and implementation objective remains active.

## 2026-10-02 checkpoint 35: compiler-valued enum checks, ruleset 2026.10.018

Installed a coherent four-check enum pass: three new diagnostics and a wider
implementation of the existing cast check. The catalog grows from 505 to 508.
This is implementation progress, not completion of the upstream audit.

- `FBL-ENUM-002` remains opt-in. Schema 20 now supplies complete member sets,
  exact compiler-folded cast values and target enum width. Computed, named and
  hex operands, aliases, qualified/nested/included/anonymous/EXTERN enums and
  continuations are supported. Runtime-unknown results and probable bit flags
  stay quiet. Earlier schemas keep the conservative literal-only path.
- `FBL-ENUM-003` is opt-in/style guidance for duplicate compiler-defined member
  values, including implicit successors and computed aliases. Ordinary typed
  Const aliases outside an enum body are excluded. Deliberate public aliases
  can be suppressed; the linter never renumbers an API.
- `FBL-ENUM-004` is strict/opt-in guidance for unnamed zero states created by
  default scalar/static/global storage, fixed arrays, omitted array elements
  and compiler-generated record defaults. Actual N/K initialization, H links,
  declaration-root ownership and source-verified initializer absence supply
  the evidence. ANY, runtime array descriptors, explicit member initializers
  and user constructors are distinguished from default storage.
- `FBL-ENUM-005` is strict/opt-in guidance for nonzero declared states used as
  Boolean. Typed expressions, conversion/initialization AST, bound Boolean
  assignments and exact condition spans cover CBool, Cast(Boolean), local
  initializers, scalar/array assignments and IF/ELSEIF/WHILE/DO/LOOP conditions.
  Explicit comparisons, folded constants and non-enum bitwise results stay
  quiet. Continued expressions retain their actual source positions.

FreeBASIC permits unnamed values, including zero. These checks do not claim
closed runtime ranges, universal truth or C++ undefined behavior. Values come
from T/U/C/Y facts after complete model validation, not names from fixtures or
a second constant evaluator. A member set must agree with the completed U
count. EXTERN non-EXPLICIT members retain enum subtype identity despite being
owned by their surrounding namespace. Anonymous names are stable across roots.
Sorted per-root indexes join values and physical expressions without repeatedly
scanning the entire model; every owned array is reset between roots.

Reviewed primary behavior in
[Ruff non-unique-enums](https://docs.astral.sh/ruff/rules/non-unique-enums/),
[clang-tidy enum defaults](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/bugprone/InvalidEnumDefaultInitializationCheck.cpp),
[clang-tidy enum Boolean conversions](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/bugprone/NonZeroEnumToBoolConversionCheck.cpp),
and [Clang's enum cast analyzer](https://github.com/llvm/llvm-project/blob/main/clang/lib/StaticAnalyzer/Checkers/EnumCastOutOfRangeChecker.cpp).
FreeBASIC behavior was checked against the actual enum parser, symbols,
initialization AST and native fixtures. The semantic contract and generated
rule index document the supported scope.

Verification on final SHA-256
`99C34FDDE90BEA0137DFB1B3499C98EED31288709106F562A790AF321FBA8496`:

- All eleven suites passed: proposed, recurring, literals, argument order,
  declaration contracts, member contracts, enums, repairs, product CLI,
  concurrency and metadata. Existing compiler-family/string-name regressions
  remain in the broad proposed suite rather than being counted as new fixes.
- Enums: 17 cases, 37 exact Windows/Linux target findings, four deliberately
  suppressed controls and four legacy-dialect findings. Profile defaults,
  selection, ignores, compiler-less silence, included implementations, reversed
  roots and multiple-root deduplication are tested. Safe/nonphysical controls
  remain quiet; native fixtures compile and run.
- Native output verifies default scalar/array/omitted elements as zero,
  compiler-default fields as zero, user-constructor fields as four, nonzero
  state truth as -1 and native enum storage as eight bytes. Target tests and
  metadata assertions separately verify win32 four-byte representation.
- Metadata: 38 cases against the actual validator/retainer compiled with
  runtime checks, including exact member constants, EXTERN owner/subtype
  relationships, typed expressions/assignments/Boolean bindings and complete
  array reset. Invalid metadata remains rejected.
- Existing exact expectations still pass: recurring 102, arguments 18,
  declaration contracts 33 and member contracts 18. Concurrency reserves 64
  live unique names and runs 24 processes with 13 exact findings each.
- Both installed-predecessor and final-candidate strict scans of all 13
  changed/generated FreeBASIC files report zero errors. Baseline has 105
  reviewed warnings; final has 126. The entire delta is exactly 21 deliberate
  enum default/truth fixture findings, with no removed or unrelated finding.
  Reports are [baseline](lint-enums-ruleset-2026.10.018-baseline-20261002.csv)
  and [final](lint-enums-ruleset-2026.10.018-final-20261002.csv).

The unchanged warnings include parser-only TRE import limitations, existing
unused/flow/complexity advice, intentional fixture includes and bounded loops,
empty-array probes, one-based compiler identities and documented run-local
shared storage. The retention dispatcher's length/complexity advice remains;
its per-record routing keeps metadata ownership explicit. Geometric growth is
bounded; coordinate accumulation is capped by logical-header/byte limits. No
blanket suppression was added to implementation source.

The first broad regression run encountered intermittent compiler model-export
failures while C: fell to about 15 MB free, then zero. The installed predecessor
failed the same controls; this was not a candidate-only regression. Redirecting
this run's TEMP/TMP to an owned directory on E: restored expected findings.
Affected suites and both full-scope scans were rerun successfully there without
changing source or compiler binaries. C: subsequently recovered over 1 GB.
No obsolete/user files were deleted to resolve this, and no global environment
setting was changed. A missing semantic model is not proof of a safe program;
semantic-availability reporting remains a quality-gate follow-up.

Coverage is still partial. Macro/remapped and unsupported non-ASCII physical
coordinates are withheld. Default analysis excludes unions, opaque/custom
construction and some composite initialization. Boolean call/return/formal
conversions, IIF and Boolean pointer lvalues are not implemented; upstream
IgnoreList options are not copied. Cast analysis does not solve path-sensitive
runtime constraints. These target tests do not constitute a native Linux build.

Atomic installation preserved the preceding ruleset as
`backups/fb_linter.exe.pre-2026.10.018-20261002`, SHA-256
`A49F70F0A4168734744AB98C987E357B3167EB99A558543CFA0B046B26124777`.
The installed bytes match the fully tested candidate. FBC source and compiler
binaries were not changed or rebuilt. The semantic compiler remains SHA-256
`6778A0B19F6BA23074BB1F696AF633A94DBA8E8F7A220C0D9DCDEEE6FF0DAE4F`;
the build/link compiler remains SHA-256
`9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.

After installation, all 17 enum cases passed again against the installed
executable. Seven owned probe/compiler artifacts, including generated C and
the duplicate native fixture executable, were removed after exact-path
verification. Their empty staging and E: temporary directories were removed.
These artifacts can be regenerated from retained fixtures. Installed source,
final reports and predecessor rollback remain; older unrelated files were not
moved or deleted.

The refreshed inventory remains 3,102 entries: 1,843 not applicable, four
mapped, 434 partial, 367 deferred and 454 unreviewed. Ruff PIE796 and the two
clang-tidy enum default/truth checks move to partial implemented coverage.
Existing cast/CERT mappings receive corrected scope, and the deferred Clippy
ABI-portability rationale now acknowledges available enum metadata without
claiming an unimplemented portability diagnostic. The combined unfinished
count remains 1,255. The full implementation objective remains active.

## 2026-10-02: Checkpoint 36, semantic availability and remaining Pylint review

Ruleset 2026.10.019 adds `--require-semantic` and `--show-semantic`, with matching
Boolean configuration keys. The required gate prevents a missing compiler
model from silently changing CI into a weaker local-parser scan. It requires
an accepted current schema-20/producer-1.20.4 model for every `.bas` root and
at least one root. Missing/damaged/legacy models, compiler failures, owned
temporary-path allocation failures and failed requested precedence exports
become operational exit code 2, not fabricated source findings.

Each root retains its own status, reason, schema and producer. Header inputs
are explicitly `include-only`; stdin and disabled semantic analysis cannot
pass the required gate. Source suppressions, ignored/selected rules and quiet
mode cannot hide a required failure. Text, JSONL and GitHub formats expose
status with redirected primary output support. Summary operational/availability
counts are independent of source-error counts. Default fallback and default
output remain unchanged, and rule discovery/settings retain their early exits.
Known selected-retention overflow/invalid signals also fail the gate. Accepted
transport does not claim full proof coverage for every rule, compiler-warning
consumer, macro coordinate or inactive build configuration.

The analyzer-health distinction follows the official Pylint
[fatal](https://pylint.pycqa.org/en/latest/user_guide/messages/fatal/fatal.html),
[Astroid failure](https://pylint.pycqa.org/en/latest/user_guide/messages/fatal/astroid-error.html)
and [parse exception](https://pylint.pycqa.org/en/latest/user_guide/messages/fatal/parse-error.html)
descriptions, which concern analysis failures rather than program defects.
Their inventory rationales now mention this independent tooling behavior;
they are not counted as mapped source rules. FBC was not modified or rebuilt.

All 105 previously unreviewed Pylint official message pages were read,
including examples, configuration, notes and renamed-message destinations.
The generator now contains explicit ID-by-ID decisions and retains each
official page URL in the generated inventory. No ID-range classifier was
added. The review outcomes are:

- 62 not applicable: Python object identity/rebinding, tuple/dictionary/set
  syntax, lambda closures, finally exits, runtime decorators/caches, Python
  version-specific features and other distinct contracts. FreeBASIC implicit
  zero-argument calls and Print semicolons explicitly prevent incorrect
  parentheses/removal advice. FBC's actual optional-initializer and For-counter
  code were checked before default/loop-scope decisions.
- 36 deferred: meaningful FreeBASIC gaps, including cross-file duplication,
  ancestor depth, IIf/branch simplification, array alias/iteration effects,
  configured API restrictions/deprecations, shared-state policy, CRT mode
  strings, release debug policy, process status, fork/thread safety, mutex
  publication, file-name portability and structured API documentation.
  Available schema-20 identities are acknowledged instead of claiming the
  metadata is absent. Missing implementation/policy remains explicit.
- Seven partial mappings to existing tested behavior: removed/unknown
  suppression IDs, branch complexity, literal assertion quality, indentation,
  conditional comparison chains and Dir enumeration-state replacement.
  Python-specific framework/operator behavior and missing FreeBASIC scope
  are not claimed. These mappings add no diagnostic and are not new fixes.

Primary examples of deferred behavior include
[ancestor count](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/too-many-ancestors.html),
[code duplication](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/duplicate-code.html),
[fork/pre-exec safety](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/subprocess-popen-preexec-fn.html)
and [parameter documentation](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/missing-param-doc.html).
The complete ID-level reasons are in
[the inventory](UPSTREAM-RULE-INVENTORY.csv), not hidden in a family-level label.

The refreshed catalogs still contain 3,102 entries with the same source versions
and pinned archived Rubberduck commit. Counts are 1,905 not applicable, four
mapped, 441 partial, 403 deferred and 349 unreviewed. Pylint now has no
unreviewed entries; clang-tidy has 140 and Ruff 209. The combined unfinished
count is 1,193. This is review progress and a tooling fix, not completion of
those 36 newly identified implementation gaps or the full objective.

The availability check also exposed four target-width mistakes in existing
large-stack scalar parsing, raw-Clear symbol lookup and modulo comparison
lookup. Their local column, symbol-ID and AST-class variables were `Integer`
although the called helpers require `LongInt ByRef`. Win64 gave both the same
width and hid the mismatch. Those locals now match their actual contracts.
The new runner's `-CheckLinterTargets` option compiles all production source
through both win32 and Linux 32-bit front ends without requiring cross linkers.
Both pass. This fixes linter source portability; it does not build a native
Linux executable or supply the missing non-Windows semantic launcher.

Verification on the final installed build:

- All twelve suites passed on final SHA-256
  `65268BADA4AB59839185F6BB55FCAA125A71D813F314966B5BCD913136CE9EEA`:
  proposed, recurring, literals, arguments, declaration contracts, member
  contracts, enums, repairs, product CLI, concurrency, metadata and availability.
- The new semantic-availability runner passed 35 cases. Full-production-source
  32-bit Windows/Linux compile checks, real Windows/Linux
  target models, missing/unsupported/unlaunchable compilers, nonexistent/
  empty/malformed/nonzero-exit exports, valid legacy models, unsupported
  producers, failed/invalid precedence exports, visible/default fallback,
  mixed/reversed roots, cached unsupported compilers, quiet/selection/ignore
  independence, formats/redirection, config, early exits and failed temp-path
  allocation are tested. The controlled compiler copies genuine exports;
  it does not implement a second FreeBASIC parser.
- Generated catalog remains 508 rules and byte-identical to the tested build
  input, SHA-256
  `9972726389EB3633869ED47FA70AB706DAC344F8B388ED19DED23A4DE89D4BC9`.
  Status outcomes are not inserted into source-rule discovery or CSV findings.
- Installed-predecessor and final-candidate strict scans cover all eight
  changed FreeBASIC source files. Both report zero errors and 133 reviewed
  warnings, with byte-identical CSV finding rows. Reports are
  [baseline](lint-semantic-status-ruleset-2026.10.018-baseline-20261002.csv) and
  [final](lint-semantic-status-ruleset-2026.10.019-final-20261002.csv).
  Warnings include existing include/complexity/flow advice and documented
  run-local shared state, bounded-loop counters and intentional mock empty
  cases. No implementation warning was blanket-suppressed.
  These source scans are not claimed to have complete compiler coverage:
  the deliberate invalid fixture fails compilation, and the large main module
  still fails compiler model export even after successful source compile
  checks. Both predecessor and candidate show the same source findings. An
  explicit required gate on the main module returns operational exit 2,
  zero source errors and one unavailable model rather than silent success.
  An independent direct export confirms FBC exits 1 with
  `error: could not write semantic model`, even though source-only compile
  checks pass. That producer failure was not hidden or fixed by changing FBC.
- FBC binaries remain unchanged: semantic compiler SHA-256
  `6778A0B19F6BA23074BB1F696AF633A94DBA8E8F7A220C0D9DCDEEE6FF0DAE4F`,
  build/link compiler SHA-256
  `9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.
  Tests use a run-owned E: TEMP/TMP directory, not global environment changes.
  Linux-target semantic tests are not a native Linux linter build.

Atomic installation preserved ruleset .018 as
`backups/fb_linter.exe.pre-2026.10.019-20261002`, SHA-256
`99C34FDDE90BEA0137DFB1B3499C98EED31288709106F562A790AF321FBA8496`.
Installed bytes match the final tested candidate. The inventory was validated
against all 508 compiled IDs, with non-empty rationales for every reviewed row.
The installed executable passed all 33 availability cases again. Five owned
probe assembly/model files, about 23 MB total, were removed after exact-path
checks, followed by their empty E: temporary and C: staging directories.
These artifacts can be regenerated; fixtures, reports, source and rollback
remain. The initial forced batch deletion was rejected before execution;
separate verified single-file removals succeeded without forcing deletion.
Meaningful deferred and partial entries remain unfinished; the overall goal
remains active.

## 2026-10-02: Checkpoint 37, ancestor implementation and remaining clang review

Ruleset 2026.10.020 implements `FBL-DESIGN-006`, the FreeBASIC single-inheritance
analogue of Pylint
[R0901](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/too-many-ancestors.html).
It counts source-defined ancestors from compiler-canonical schema-20 `U`
base-type identities. `T` origin excludes compiler/runtime-provided roots,
including intrinsic Object, without excluding a source type named Object.
Aliases, namespace qualification and string-compatible extension syntax do
not manufacture extra base edges. Style or explicit selection enables it;
`--max-ancestors` and the configuration key default to 7, with zero disabling
the check. No API-changing repair is offered.

The contract reader now retains physical type declarations. Findings use
source-verified names and the existing included-header suppression and
deduplication path. An iterative memoized walk visits each base edge once;
there is no recursive traversal or repeated whole-chain scan per type.
Cycles, missing retained bases and non-UDT parents invalidate dependent counts.
An invalid chain also marks selected retention incomplete so the required
semantic gate fails instead of silently reporting complete coverage. Arrays
belong to one root check and release storage on return. Old/missing models,
nonphysical macro/remapped names and unsupported non-ASCII coordinate prefixes
do not produce approximate findings.

`test_ancestor_depth_rules.ps1` passed 31 cases on the tested candidate. It
checks exact counts and positions on Windows/Linux models, two configured
threshold boundaries, zero disable, settings, invalid arguments, configuration
and CLI precedence, profiles/selection/ignore, included suppression and its
explicit bypass, repeated/reversed/included roots, compiler-less silence and
older/damaged exports. Canonical self-cycle injection fails the required gate
while the independent valid virtual hierarchy still reports its exact count.
Fixtures cover aliases, nested and continued types, narrow/wide compatible
bases, intrinsic and user-defined Object, inactive/macro controls, unrelated
same-named types and native observed inherited storage/virtual dispatch.
The controlled compiler only transports genuine exports or deliberately
damaged versions; it does not parse FreeBASIC.

All 140 previously unreviewed clang-tidy official check pages were examined,
with examples, options relevant to FreeBASIC and renamed/alias destinations.
Explicit ID-level generator entries now record 78 not-applicable decisions,
52 deferred implementations and ten partial mappings to existing behavior.
The latter are not ten newly implemented checks. Each row retains its official
page URL. No family-name or ID-range applicability classifier was added.

The exclusions distinguish native language/API contracts: C++ virtual/multiple
inheritance, template deduction, explicit/noexcept/defaulted/inline declarations,
move references, STL/LLVM/MLIR/smart-pointer/Google Test APIs, OpenMP syntax,
commutative C subscripts and brace blocks do not transfer by matching names.
FreeBASIC native fixed-width Short/Long/LongInt and supported pragma-once rules
are not treated as C++ ABI/compiler-vendor problems. Var does not accept the
pointer/const decorations proposed for C++ auto. And/AndAlso and Or/OrElse
are different operators, not alternative spellings. FreeBASIC has no standard
Min/Max intrinsic to substitute for an arbitrary user function.

Meaningful missing consumers remain explicit: constructor/temporary and
operator restrictions, namespace imports/comments, guard/order policies,
regex validation, precise include ownership and duplicates, pointer-alias
constness, recursion/initialization graphs, linkage visibility, MPI buffers,
copy/lifetime analysis, cast/provenance and math precision, assembler/SIMD
portability, Boolean conversions, IIf grouping, naming, const methods,
access sections, redundant casts/declarations/defaults, preprocessing mutation,
string storage and Select Case simplification. Available compiler facts are
acknowledged; missing consumers are not relabeled as absent metadata.

The review also corrects an old false statement that FreeBASIC has no anonymous
namespaces. It does; the upstream check's C++ header ODR/linkage model remains
a different contract. Source inspection exposed `FBL-INC-004` as merely a
parent-relative path classifier: it cannot prove that the same file was
included twice. Consequently
[readability-duplicate-include](https://clang.llvm.org/extra/clang-tidy/checks/readability/duplicate-include.html)
is deferred, not mapped. That implementation defect remains to be fixed.
No nonexistent assembler diagnostic or unmatched-routine rule is used to
inflate portability/function-size coverage. Existing code-line, nesting,
formals/locals, numeric ByRef const, Boolean and indentation mappings retain
their actual limited scope, not the full clang metrics.

Verification on candidate SHA-256
`21DAE7D5B2E9AC7C1E10CB9A362EF9D22B2AC98896D948F9B7E3685D69F93EF5`:

- All thirteen suites passed: proposed, recurring, literals, arguments,
  declaration contracts, member contracts, enums, repairs, product CLI,
  concurrency, metadata, availability and ancestors. The metadata runner
  obtains the newly needed type/class constants from production source.
- The availability runner passed 35 cases including full-production-source
  32-bit Windows/Linux frontend compilation. Concurrency retained 64 live
  unique reservations and 24-process/13-exact-findings verification. These
  Windows-hosted target checks are not a native Linux executable build.
- The regenerated compiled catalog has 509 rules, SHA-256
  `BB2298BAD1240CF7E58B9659485249CF1233AF2B70DCB33000EC88CBDFD3FB18`.
  Every inventory mapping resolves to a compiled ID and every reviewed row has
  a rationale. Regeneration preserves unrelated prior decisions.
- Installed-predecessor and final-candidate strict scans cover all nine changed
  FreeBASIC files, including the generated catalog and metadata harness.
  Both report zero errors and the same 61 warnings, with identical finding
  fields. Reports are
  [baseline](lint-ancestors-ruleset-2026.10.019-baseline-20261002.csv) and
  [final](lint-ancestors-ruleset-2026.10.020-final-20261002.csv).
  Advice concerns retained run-local shared caches, bounded/canonical-ID loops,
  geometric allocation, existing parser complexity and deliberately included
  fixture implementation. No broad implementation suppression was added.
  These scans still do not prove complete compiler coverage of the main
  module: the producer export failure recorded in checkpoint 36 remains.
- FBC source and binaries were not changed or rebuilt. Semantic compiler hash
  remains `6778A0B19F6BA23074BB1F696AF633A94DBA8E8F7A220C0D9DCDEEE6FF0DAE4F`;
  build/link compiler hash remains
  `9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.
  Builds/scans/tests use process-local owned E: temporary paths, not global
  environment changes or unrelated file removal.

Atomic installation preserved the .019 predecessor as
`backups/fb_linter.exe.pre-2026.10.020-20261002`, SHA-256
`65268BADA4AB59839185F6BB55FCAA125A71D813F314966B5BCD913136CE9EEA`.
Installed bytes match the candidate that passed the suites.

The installed executable subsequently passed all 31 ancestor cases again.

Four run-owned compiler/model artifacts, about 18 MB total, were removed after
exact-path checks, followed by their verified empty E: temporary and C: staging
directories. These artifacts can be regenerated. Source, fixtures, reports,
the installed executable and the rollback remain; unrelated archives were
not removed.

The refreshed inventory still has 3,102 entries: 1,983 not applicable, four
mapped, 452 partial, 454 deferred and 209 unreviewed. All unreviewed entries
are Ruff. R0901 moves from deferred to partial implemented coverage, not full
coverage: configurable ignored-parent policy and unsupported physical ranges
remain, while FreeBASIC has no Python multiple-inheritance/MRO contract.
The combined unfinished count is 1,115. One new source rule is implemented;
140 reviewed entries are not 140 completed implementations. The full goal
remains active.

## 2026-10-02: Checkpoint 38, finish the current per-entry catalog review

Read all 209 remaining Ruff official rule pages, including examples, safety
notes, configuration and renamed/removed destinations. Explicit ID-level
generator entries record 146 not-applicable decisions, 53 deferred consumers
and ten partial mappings to existing behavior. No name-prefix/range heuristic
or automatic cross-language applicability classifier was added. The pages
remain linked individually in the inventory. This review adds no diagnostic.

The partial mappings are blanket-suppression policy, literal assertions,
structural self-includes, canonical For counter writes/reuse, explicit tab
policy, trailing/blank-line whitespace, final terminators and the existing
physical comment-line length limit. Their missing native scope is explicit:
tab policy counts all tab-containing physical lines rather than indentation
only; doc-line length has no separate threshold/URL/task exceptions; wide
source encodings and some Unicode whitespace remain outside byte-level
checks. A suppressed or Once-protected include graph cycle is structural
advice, not a claim of Python ImportError or repeated source insertion.

Meaningful new backlog includes typed array copying/reversal and iteration
mutation, buffered file writes/streaming, real min/max/math helpers and
constants, configured translation APIs, precision-preserving constructors,
index conversions, identical/empty If arms, real regex APIs and escapes,
semantic/package version parsing, property result paths, dummy/destructured
bindings, project-private/debug/output/header policy, path containment and
human-readable selectors. CRT math.bi actually supplies M_PI/M_E/log2/log10;
those facts are acknowledged rather than claiming all useful math APIs are
absent. Naming a function or fixture cannot establish any of these analyses.

The exclusions distinguish actual native language contracts: Python container
displays/iterators, dataclasses, generic annotation unions, metaclasses,
decorators, runtime import objects, dunder protocols, f-strings and native
Raise/try/finally are not FreeBASIC syntax. FreeBASIC Or/OrElse do not select
arbitrary operands like Python or. String-compatible UDTs do exist, but they
do not have a Python instance attribute dictionary or UserString dispatch
contract. UDT field order is layout, not a sortable __slots__ name list.
FreeBASIC unknown character escapes are accepted intentionally, so Python
escape deprecation is not invented as a native compiler error.

Two earlier Pylint decisions were corrected. W0128 is deferred because modern
LET can destructure a UDT and repeat a destination; absence of Python tuples
does not eliminate that meaningful native case. W0406 now records partial
FBL-INC-011 structural self-dependency coverage with the runtime difference
stated. These reopen one implementation gap and recognize one existing subset;
they do not add two rules or promote either to full coverage.

Regeneration verifies all source counts: Ruff 970, Clippy 847 (830 active and
17 deprecated), Pylint 573, clang-tidy 591 and pinned Rubberduck 121. Every
reviewed row has a rationale and every mapped ID resolves to one of the 509
compiled IDs. The installed .020 executable and compiled catalog are unchanged
by this review. Updated totals are 2,127 not applicable, four mapped, 463
partial, 508 deferred and zero unreviewed. There are still 971 unfinished
partial/deferred entries. The implementation objective remains active.

The independently built .021 include candidate has passed all fourteen suites,
including 40 focused include cases and eight observed native fixtures. It is
not counted as installed here. Its changed-source scans and handoff remain
separate from the per-entry review milestone; FBC was not changed or rebuilt.

## 2026-10-02: Checkpoint 39, install compiler-backed include checks

Ruleset `2026.10.021` replaces the fake relative-path predicates behind
`FBL-INC-003` and `FBL-INC-004`. A single include spelling does not establish
an inconsistency or a duplicate. The new consumers retain validated schema-20
compiler-opened dependency paths and macro names, then match source-verified
direct literal include sites within each physical file. Spelling aliases and
repeated identities are distinct findings, with the first physical line in
the message. Host filesystem rules, not the selected code-generation target,
determine path identity.

Source comments and strings share the existing call-site lexical handling;
the extracted helper preserves physical token coordinates. Continued lines,
nested comments, escaped-literal source spelling, dialect state, user include
files, suppressions and multi-root deduplication have focused counterexamples.
History resets at observed configuration/macro barriers. Unknown conditional
branches, macro includes, non-ASCII coordinate prefixes and `#line`-remapped
regions are not used to invent findings. Dependency retention is bounded and
an incomplete selected-rule dependency set fails the required semantic gate.

Intentional repeatable headers are allowed through the `repeatable-includes`
configuration array or repeatable `--repeatable-include` CLI option. An explicit
CLI list replaces the configured list. Neither rule automatically removes an
include. The export does not provide a full preprocessing-event stream, and
link identities or arbitrary additional include-search paths are not proved.
The corresponding clang-tidy inventory entry therefore moves from deferred
to partial, not mapped. Its upstream written-filename comparison and removal
fix are not claimed as FreeBASIC equivalents.

Verification on final binary SHA-256
`7605A73151DAEF41905391FB3DBE17D90147FBF12DFD3D9E04120D5287708866`:

- All fourteen regression suites passed: proposed, recurring, string literals,
  call arguments, declaration contracts, member contracts, enums, ancestors,
  include identities, semantic availability, metadata, concurrency, product
  CLI and repairs. Availability includes full-production-source Windows/Linux
  32-bit frontend checks; these are not native Linux executable tests.
- The include runner passed 40 cases with exact first-site coordinates and
  eight native fixtures. Real compiler exports cover Windows and Linux targets;
  native execution is Windows-hosted. Repeatable-header behavior is preserved.
  The installed binary subsequently passed the same 40 cases again.
- Installed-predecessor and final-candidate strict scans cover all 26 changed
  FreeBASIC files: nine production files and seventeen fixtures. Both have
  zero errors. The predecessor reports 180 warnings and the candidate 205;
  every field of all 176 non-include findings is identical. Four fake include
  findings are replaced by 29 source-backed fixture findings. All 169
  production-source warnings are unchanged, including intentional module-local
  shared caches, guarded empty-array queries, geometric capacity growth,
  fixed-length source masking and pre-existing lexical findings. No broad
  implementation suppression was added. Reports are
  [baseline](lint-include-identity-ruleset-2026.10.020-baseline-20261002.csv) and
  [final](lint-include-identity-ruleset-2026.10.021-final-20261002.csv).
  The main module's producer-export limitation from checkpoint 36 remains;
  a clean fallback scan is not proof of complete semantic coverage.
- The compiled catalog retains 509 IDs and SHA-256
  `BB2298BAD1240CF7E58B9659485249CF1233AF2B70DCB33000EC88CBDFD3FB18`.
  Documentation-only catalog regeneration now avoids rewriting an identical
  compiler input; both hash and modification time were checked. Every inventory
  mapping resolves to a compiled ID, all reviewed entries have rationales and
  no duplicate catalog/ID keys remain.
- FBC source status is clean. FBC was not changed or rebuilt; the semantic
  compiler retains SHA-256
  `6778A0B19F6BA23074BB1F696AF633A94DBA8E8F7A220C0D9DCDEEE6FF0DAE4F`
  and the build/link compiler retains
  `9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.

Atomic installation preserved the .020 predecessor at
`backups/fb_linter.exe.pre-2026.10.021-20261002`, SHA-256
`21DAE7D5B2E9AC7C1E10CB9A362EF9D22B2AC98896D948F9B7E3685D69F93EF5`.
Installed bytes match the candidate tested by all fourteen suites; version
output confirms `.021`. Installation checked for compiler-input changes after
the candidate build rather than installing a stale executable.

The cleanup command was rejected before execution. Ten run-owned generated
artifacts remain in the verified E: include-test temporary directory and C:
include staging directory; no source, report, rollback or unrelated archive
was deleted. These temporary artifacts can be regenerated or removed later.

Current inventory: 3,102 entries, comprising 2,127 not applicable, four mapped,
464 partial, 507 deferred and zero unreviewed. There are still 971 unfinished
partial/deferred entries. The per-entry review milestone is complete for these
snapshots; the full implementation objective remains active.

## 2026-10-02: Checkpoint 40, compiler-backed modern LET checks

Ruleset `2026.10.022` adds `FBL-ASSIGN-007` and `FBL-DATA-008`, the native LET
subsets of Ruff PLW0128/RUF059 and Pylint W0128. It does not re-review the
3,102 catalog entries or count these related mappings as three new checks.

The repeated-destination consumer uses compiler variable identities followed
by fixed member identities, not variable spelling. Namespace qualifications
resolve to the same storage, while fields on different objects stay distinct.
Omitted slots preserve field numbering. Continued lines, colon-separated LET
statements, nested comments, inactive code and exact physical locations have
independent expectations. Arrays, dereferences and evaluated ByRef getters
remain unsupported because equal spelling does not prove equal storage.

The unused-destination consumer requires both physical binding accounting and
expanded AST use evidence. The first development run exposed a macro read
missing a physical binding range; it was a false positive and was not shipped.
Only built-in assignment-left VARs and exact compiler MEMFILL destination
shapes are write-only. Native direct-VAR and C-backend ADDROF/VAR clears have
separate real-model coverage. Other AST roles remain uses. Macro/assembly
reads, ordinary address-taking, aliases and other physical references veto
unused findings. Parameters, static/shared variables, managed strings, UDTs,
function results and compiler temporaries are excluded. Private node/operator
codes are gated to the supported producer; damaged paths fail required fact
retention instead of manufacturing a clean scan.

The current compiler evaluates LET's source once and assigns selected fields
in declaration order, without snapshotting every field. Earlier writes may
change later source values; overloaded assignment can have observable effects
at each slot. Native fixtures observe both changing storage and two executed
overloaded assignments. Neither new diagnostic removes or reorders source.
The optional suggestion to omit an unused scalar field remains manual.

Verification on candidate and installed SHA-256
`8FED619920B14632A178DDAA504776FDEBF7F52297AE9798217088B61DB6843A`:

- All fifteen regression suites passed: proposed, recurring, string literals,
  call arguments, declaration contracts, member contracts, enums, ancestors,
  include identities, semantic availability, metadata, concurrency, product
  CLI, repairs and LET destinations. The proposed suite was restarted with
  its required explicit semantic compiler after an initial invocation omitted
  that argument; the failed invocation was not counted as a passed suite.
- The final LET runner passed 36 cases, covering 14 exact unsuppressed fixture
  findings, seven compiled-and-run native outputs, Windows/Linux target
  exports, both clear backends, rule/profile selection, root reset, independent
  suppressions, legacy ordinary LET, unsupported storage expressions and
  controlled missing/legacy/unsupported/malformed/nonzero model failures.
  A self-parent AST mutation preserves genuine record totals and is rejected.
  Native execution is Windows-hosted, not a native Linux executable build.
- The installed predecessor and final candidate scanned all thirteen changed
  FreeBASIC inputs: six production files and seven fixtures. Both report zero
  errors. Warnings increase from 176 to 190 solely by the fourteen expected LET
  findings. Every field of all 176 older findings is identical, including all
  172 production findings. The new LET module has no lint finding. Existing
  broad include/API visibility, branch/size, shared-state, guarded empty-array,
  geometric growth and fallback lexical findings were reviewed without blanket
  suppressions. The main module's producer-export limitation from checkpoint
  36 remains; fallback warnings are not proof of complete semantic coverage.
  Reports are [baseline](lint-let-ruleset-2026.10.021-baseline-20261002.csv)
  and [final](lint-let-ruleset-2026.10.022-final-20261002.csv).
- The compiled catalog has 511 IDs and SHA-256
  `736265744C8F77FBC327C2400DCFDC44F630709B2F492E9F71E0D1E874076778`.
  All inventory mappings resolve to compiled IDs, all reviewed rows have
  rationales and no catalog/ID duplicates remain. Three targeted inventory
  rows and their refresh overrides were updated without downloading or
  reclassifying the whole catalog. Changed PowerShell files pass syntax checks.
- FBC source status is clean, and no FBC build was run. The semantic compiler
  retains SHA-256
  `6778A0B19F6BA23074BB1F696AF633A94DBA8E8F7A220C0D9DCDEEE6FF0DAE4F`
  and the build/link compiler retains
  `9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.

Atomic installation preserves the .021 predecessor at
`backups/fb_linter.exe.pre-2026.10.022-20261002`, SHA-256
`7605A73151DAEF41905391FB3DBE17D90147FBF12DFD3D9E04120D5287708866`.
Candidate, staged, installed and rollback hashes were checked, and no compiler
input was newer than the tested build. The installed executable reports .022.
The installed executable subsequently passed all 36 focused cases again,
including seven native outputs. Documentation-only catalog regeneration
preserved both the compiler input hash and modification time.

The generated-artifact cleanup command was rejected before execution. The
new E: LET-only temporary directory and empty C: staging directory remain;
no source, report, rollback or unrelated archive was deleted. The installed
focused runner cleaned its own private test directory successfully. Retained
development artifacts can be regenerated and are not under the source tree.

The two unused/repeated-target upstream checks are partial, not complete:
included LET bodies, general alias/evaluation identity, unsupported physical
coordinates and path-sensitive liveness remain outside the initial scope.
String/UDT write effects and optional discard-name policy are not implemented.
Updated inventory totals are 2,127 not applicable, four mapped, 467 partial,
504 deferred and zero unreviewed. There are still 971 unfinished partial/
deferred entries. Two tested implementations are delivered by this batch;
the full implementation objective remains active.

## 2026-10-02: Checkpoint 41, compiler-backed C printf contracts

Ruleset `2026.10.023` adds `FBL-FMT-006` and `FBL-FMT-007`, partial FreeBASIC
analogues of Pylint E1300/E1307 and Ruff PLE1300/PLE1307. Existing
`FBL-FMT-004` and `FBL-FMT-005` now share the schema-20 consumer for compiler
constants and included, continued, colon-separated or bare calls. The older
supported transport retains conservative direct ordinary-literal checks.

The compiler supplies decoded constant bytes, exact whole-expression types,
physical procedure bindings and target widths. Named/folded constants,
escaped/raw literals and embedded NULs are not interpreted by a second local
escape parser. Recognizing the name printf is insufficient: same-spelled user
procedures, local prototypes and procedure bodies are counterexamples.
Requirements model the compiler's actual vararg promotions and C int/long/
pointer ABI, not FreeBASIC INTEGER spelling or a shorter expression leaf.

The bounded grammar handles conversions, modifiers, width/precision stars,
GNU positional arguments and recognized GNU/C23/MS extensions. It preserves
FreeBSD/Bionic errno and long-width aliases; Bionic's prohibited `%n` is an
invalid conversion there. Tests found and fixed architecture-qualified target
normalization and lowercase external snprintf names before installation.
Per-root retention is cleared even when a subsequent compiler launch fails;
damaged selected retention fails `--require-semantic` rather than passing
without evidence. Rule selection, line suppressions and header coordinates
are retained. No source rewrite or blanket implementation suppression is added.

Verification on candidate and installed SHA-256
`7571E29DC0D3F9DAEF67C56C003AF3038F7F7F0A04E50C16751D54661CE813DC`:

- All sixteen regression suites passed against these exact candidate bytes.
  The umbrella runner verifies the binary hash before every suite and after
  the complete run, checks child exit codes and routes explicit compiler paths.
  An initial PowerShell argument-array construction error was corrected;
  that failed invocation is not counted as a passed run.
- The focused format runner passed 41 cases with independent exact locations,
  profile/selection/suppression controls, compiler-constant and include cases,
  controlled missing/legacy/unknown/empty/malformed/nonzero exports, root reset
  and one safe native output. Real target exports cover Win32, Win64, Linux64,
  FreeBSD and Android. Availability tests additionally compile the full linter
  through Win32/Linux32 frontends. Native execution is Windows-hosted, not a
  native Linux executable test. Mismatched varargs fixtures are never executed.
- Strict predecessor/candidate scans cover the same nineteen FreeBASIC inputs:
  seven production files, eleven fixtures and one run-owned ABI probe. Both
  report zero errors. Warnings increase from 159 to 214; every field of all
  150 non-format findings is identical. Nine older count findings become 64
  format-family findings on fixtures/probe, a net increase of 55. Reports are
  [baseline](lint-c-formats-ruleset-2026.10.022-baseline-20261002.csv) and
  [final](lint-c-formats-ruleset-2026.10.023-final-20261002.csv).
  New-module advice about managed strings and binary layouts applies to
  internal owned tables, not serialized packets. Empty-array guards and
  fixed-array Erase are intentional. A narrowing recommendation points at a
  declaration, not a conversion. The grammar's branch count was reviewed;
  section banners and shared-cache ownership documentation address navigation
  and lifetime. No broad suppression was added. The main module's producer-
  export limitation from checkpoint 36 remains; fallback scans are not proof
  of complete semantic coverage.
- The compiled catalog has 513 IDs and SHA-256
  `2DA119C1DC02CD9B5BF44FB394713E6EA933A62339AC84A6C49B7E1686A9E328`.
  Documentation regeneration preserves both its bytes and modification time.
  Every inventory mapping resolves to a compiled ID, every row has a rationale
  and no catalog/ID duplicates remain. Six targeted inventory rows and their
  refresh overrides were updated without refreshing or re-reviewing the whole
  catalog. Changed PowerShell scripts pass syntax checks.
- FBC source status is clean. FBC was not changed or rebuilt; the semantic
  compiler retains SHA-256
  `6778A0B19F6BA23074BB1F696AF633A94DBA8E8F7A220C0D9DCDEEE6FF0DAE4F`
  and the build/link compiler retains
  `9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.

Atomic installation preserves .022 at
`backups/fb_linter.exe.pre-2026.10.023-20261002`, SHA-256
`8FED619920B14632A178DDAA504776FDEBF7F52297AE9798217088B61DB6843A`.
Candidate, staged, installed and rollback hashes were checked; no FreeBASIC
compiler input was newer than the tested build. The installed version is .023.
The installed executable subsequently passed all 41 focused format cases again.
Successful runners cleaned their private test directories. Cleanup of fourteen
run-owned generated C/model files and two failed-test temporary directories
was rejected before execution. They remain in the E: format development
directory, outside the source tree; no source, report or rollback was deleted.

Dynamic formats, wide formatter APIs, va_list or indirect calls, registered
custom conversions, unsupported physical coordinates and expressions without
an exact whole physical range remain unsupported. Opaque ANY PTR pointees,
unknown libc int_fast widths and unsupported long-double ABIs are not guessed.
Recognized grammar is not proof of support in every deployed libc version.
These are partial checks, not complete implementations of the upstream family.

Five deferred rows move to partial: four new grammar/type mappings and the
stale Pylint E1301 count mapping already implemented by `FBL-FMT-005`. The
Pylint E1306 partial rationale is expanded. The correction is not counted as
another new diagnostic. Totals are 2,127 not applicable, four mapped, 472
partial, 499 deferred and zero unreviewed. All 3,102 snapshot entries remain
reviewed, but 971 partial/deferred entries remain unfinished. The full
implementation goal remains active.

## 2026-10-02: Checkpoint 42, compiler-valued expression roles

Ruleset `2026.10.024` adds `FBL-BOOL-027`, the native constant-comparison
analogue of [Pylint R0133](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/comparison-of-constants.html)
and [Ruff PLR0133](https://docs.astral.sh/ruff/rules/comparison-of-constant/).
It requires compiler values for both complete operands and a compiler-constant
complete comparison. It checks assignments, returns, arguments and nested
expressions, not just whole If predicates. Initialized variables, calls and
overloaded operators are deliberate counterexamples, not inferred constants.

`FBL-BOOL-007` independently expands to complete If/ElseIf and built-in IIf
tests, the related [Pylint W0125](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/using-constant-test.html)
and [R1727](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/condition-evals-to-constant.html)
subsets. QB __IIf is distinguished from an ordinary user IIf procedure. The
compiler owns folding, coercions, string values and truth representation;
there is no second expression evaluator or assumption that TRUE means 1.

The bounded schema-20 index retains complete physical E shapes and their
identity-linked C values across roots and headers. It resolves C identities
without assuming adjacency. Conflicting ranges and shorter constant children
cannot prove the complete expression constant. Source traversal identifies
only comparison/test roles and keeps exact coordinates through comments,
parentheses, continuations and colon-separated statements. Tests exposed and
fixed duplicate parenthesized findings and missing included-line suppression
handling before installation. The same header compiled through several roots
produces one claim per source site. Compile-time directives are excluded.

Verification on candidate and installed SHA-256
`1C7745F28ED57731E8C45057BD3C605B753258B2A8086392CBFA94D386C1CEC5`:

- All seventeen regression suites passed on these exact candidate bytes.
  The umbrella runner checks byte identity and child exit codes throughout.
  Full-production Win32/Linux32 frontend checks also pass. Real models cover
  Windows/Linux targets; native execution is Windows-hosted, not a native
  Linux executable test.
- The focused runner passed 35 cases: independent exact sites, scalar/string
  and nested comparisons, headers, root reset/deduplication, dialect identity,
  selected/default profiles, independent rule suppression and controlled
  missing/legacy/unknown/empty/malformed/nonzero exports. Required failures
  return operational exit 2 rather than a clean result for the new rule.
  Native stdout is `-1,-1,8,0` followed by `9,1`, observing actual folded
  values and exactly one selected IIf branch call. Initial fixture/PowerShell
  invocation mistakes were corrected and are not counted as passed cases.
- Installed-predecessor and final-candidate strict scans cover the same
  eighteen FreeBASIC inputs: seven production files, eight new fixtures, two
  existing fixtures and one run-owned probe. Both report zero errors. Warnings
  increase from 163 to 210; every field of all 149 non-family findings is
  identical. Fourteen older constant-test findings become 25 complete-test
  findings and 36 comparison findings, a net increase of 47 on fixtures/probe.
  Reports are [baseline](lint-constants-ruleset-2026.10.023-baseline-20261002.csv)
  and [final](lint-constants-ruleset-2026.10.024-final-20261002.csv).
  The new modules' only advice is two broad-shared-state findings. Their
  single-threaded per-root ownership, reset and bounded lifetime are documented;
  no blanket suppression was added. The main module's producer-export
  limitation from checkpoint 36 remains; fallback is not complete semantic
  coverage.
- The compiled catalog contains 514 IDs, SHA-256
  `41CAF47FFAA03851B145C35271F6D7E8C39430003DB8ADA6EFEEF749EDC041B6`.
  Documentation regeneration preserves both compiler-input bytes and timestamp.
  All 3,102 catalog/ID identities are unique, every reviewed row has a rationale
  and every mapping resolves to a compiled ID. Four targeted rows and their
  generator overrides receive updated scope; there is no catalog refresh or
  reclassification. Changed PowerShell scripts pass syntax checks.
- FBC source status is clean. FBC was not changed or rebuilt. The semantic
  compiler retains SHA-256
  `6778A0B19F6BA23074BB1F696AF633A94DBA8E8F7A220C0D9DCDEEE6FF0DAE4F`,
  and the build/link compiler retains
  `9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.

Atomic installation preserves .023 at
`backups/fb_linter.exe.pre-2026.10.024-20261002`, SHA-256
`7571E29DC0D3F9DAEF67C56C003AF3038F7F7F0A04E50C16751D54661CE813DC`.
Candidate, staged, installed and rollback hashes match their expected bytes.
No FreeBASIC input is newer than the tested candidate; installed version is .024.
The installed executable subsequently passed all 35 focused cases again.
Successful runners clean their private directories. Development probes,
generated artifacts and failed-run directories remain outside the source tree;
previously rejected cleanup commands were not retried.

Nonphysical macros, wide/non-ASCII coordinates, ambiguous physical ranges and
overlong logical statements remain unsupported. General Boolean algebra,
path-sensitive reachability and automatic branch/expression rewriting are not
claimed. Older/fallback direct If/ElseIf behavior remains covered by regressions.
The new rule and expanded rule are partial upstream implementations, not four
completed upstream checks. Totals remain 2,127 not applicable, four mapped,
472 partial, 499 deferred and zero unreviewed. There are still 971 unfinished
partial/deferred entries; the full implementation objective remains active.

## 2026-10-02: Checkpoint 43, compiler-valued arithmetic and For steps

Installed ruleset `2026.10.025`, SHA-256
`94407BCC6190E41D2D227100FD75E9A702EA4E77CA24024645541BD1354A5328`,
adds one independent policy and expands seven existing checks. This is
implementation progress across the nine targeted upstream mappings below,
not another whole-catalog review or nine completed upstream implementations.

- `FBL-NUM-017` now requires compiler-typed floating operands to built-in
  integer division. It no longer guesses from unrelated decimals or the
  identifier RealDivisionInteger. Operand conversion precedes division in
  FreeBASIC; broader floating destination/context analysis remains partial.
- `FBL-NUM-027` expands integer-division restriction to physical headers,
  continuations, folds and exact typed compound assignments. New
  `FBL-NUM-039` independently includes integer remainder, matching the useful
  policy behind [Clippy's division/remainder restriction](https://rust-lang.github.io/rust-clippy/master/index.html#integer_division_remainder_used).
  It proves neither a timing leak nor constant-time safety. Both are opt-in.
- `FBL-NUM-033` now supports named/computed integer unit divisors, folds,
  included/continued expressions and positive-unit compound assignment. Actual
  compiler-selected widths distinguish signed-minimum risk from narrower or
  known nonminimum operands. Unsigned common types are not negative-unit
  identities. Operand side effects are preserved; no rewrite is offered.
- `FBL-NUM-032` expands zero-over-zero recognition to complete compiler-valued
  operands, including named/computed constants and signed zero. Variables
  initialized to zero and calls are not inferred constants. It stays opt-in
  because deliberate NaN construction is legal FreeBASIC.
- `FBL-LOOP-002` accepts compiler-valued zero on actual integer, enum, Single
  and Double counters. `FBL-LOOP-014` recognizes named/computed unit steps;
  `FBL-LOOP-015` supports omitted-step headers and continuations. Both complete
  physical bounds are required so a macro-injected Step does not falsely look
  omitted. Opposing step conventions remain independent, with explicit-step
  selection taking precedence. UDT/pointer iterators are not approximated.
- The old name-specific unchecked-divisor claim is retired. `/ DENOM` and an
  adjacent guard cannot prove either protection or its absence. Path-sensitive
  divisor safety remains unfinished rather than being advertised as a check.

The existing bounded schema-20 cache now retains arithmetic O sites, numeric
B bindings and Y widths alongside complete E/C facts. Each fact table is
bounded to 250,000 entries and grows geometrically. Source/value limits and
per-root reset are retained; incomplete selected retention fails the required
semantic gate. Win32 LongInt division/remainder helpers can have empty E
operator concepts, so exact built-in O sites establish their source identity.
Ordinary and overloaded calls are not mistaken for arithmetic. FBC is not
modified or rebuilt.

Verification:

- All eighteen regression suites pass on the exact candidate bytes. The
  umbrella runner verifies byte identity and child exit codes throughout.
  Complete production-source frontend checks pass for Win32 and Linux32.
  Target exports are not native Linux executable tests; native execution
  remains Windows-hosted.
- All 45 new focused cases pass on both the candidate and installed binary:
  independent physical
  locations, Windows/Linux/QB exports, actual Win32/Win64 metadata, suppression
  and selection, root/header deduplication, controlled missing/legacy/unknown/
  empty/malformed/nonzero exports, and safe native stdout `3,-1,1`, `0,1`, `3`.
  Unsafe division, signed-minimum overflow and zero-step loops are not run.
- Installed .024 and candidate .025 strict scans use the same 23 inputs: six
  production files, ten new fixtures, six existing fixtures and one owned
  probe. Both report zero errors. Warnings rise from 119 to 152, entirely in
  the changed family; all 98 non-family findings are identical in every field.
  Old family counts are four floating-division-intent, one false unchecked-
  divisor, thirteen Mod-unit and three zero-step findings. New counts are
  eight floating-operand, 35 Mod-unit and eleven zero-step findings. The added
  policy and other opt-in checks stay absent in the default strict scan.
  Reports are [baseline](lint-arithmetic-ruleset-2026.10.024-baseline-20261002.csv)
  and [final](lint-arithmetic-ruleset-2026.10.025-final-20261002.csv).
  The generated catalog was separately linted with zero findings.
- All 3,102 identities/rationales and every mapped ID are verified. The
  compiled catalog still has 514 IDs, SHA-256
  `A4BA993278A64A1E59430DB93EFA80C27F3C5F5FF36BAE618D3912882DFAA17B`:
  one unsupported diagnostic is retired and one independent policy is added.
  Nine targeted partial rows and their durable generator overrides are updated;
  no source-catalog refresh or disposition change is claimed.
- The first complete-suite attempt reached an old compiler-less expectation
  for the retired numeric heuristic. It was corrected to require compiler
  evidence and a separate no-semantic silence control. Focused verification of
  that existing fixture gives exactly one finding with compiler evidence and
  none without. The unchanged candidate subsequently passed the complete
  eighteen-suite rerun; the failed initial attempt is not counted as a pass.
- FBC source remains clean and neither compiler was changed or rebuilt.
  The semantic compiler retains SHA-256
  `6778A0B19F6BA23074BB1F696AF633A94DBA8E8F7A220C0D9DCDEEE6FF0DAE4F`,
  and the build/link compiler retains
  `9FB5C9634C77D7AEE60F1DDF580B1791BC448F62A220B25E9071D8266780699B`.

Atomic installation preserves .024 at
`backups/fb_linter.exe.pre-2026.10.025-20261002`, SHA-256
`1C7745F28ED57731E8C45057BD3C605B753258B2A8086392CBFA94D386C1CEC5`.
Candidate, staged, installed and rollback hashes match their expected bytes.
No FreeBASIC source input is newer than the tested build. The installed version
is .025 and subsequently passed the 45 focused cases again. Documentation
regeneration preserves the compiled catalog's bytes and timestamp. Changed
PowerShell scripts pass syntax checks. Successful runners clean their private
directories; development probes and failed-run artifacts remain outside the
source tree.

Reviewed source advice remains visible, without blanket suppression. Shared
state is bounded, single-threaded and reset per root. Return/default-parameter
continuations trigger existing narrowing heuristics, and empty whitelist Case
arms are deliberate. The arithmetic header walker is one branch above the
configured complexity threshold. The legacy duplicate-Case scanner also
misreports the distinct quoted slash/backslash labels after stripping strings;
that independent false-positive defect is recorded for the next implementation
batch. The main module's producer-export/fallback limitation from checkpoint 36
remains and is not complete semantic coverage.

Complex lvalues without complete type evidence, negative-unit compound
operations without an exported result type, floating-to-integer step rounding,
nonphysical macros, ambiguous ranges and unsupported source coordinates remain
partial. General division guards and dynamic overflow remain unfinished.
Totals remain 2,127 not applicable, four mapped, 472 partial, 499 deferred and
zero unreviewed. There are still 971 partial/deferred entries; the full goal
remains active.

## 2026-10-02: Checkpoint 44, compiler-valued Select Case comparisons

Installed ruleset `2026.10.026`, SHA-256
`1095CD4E03B8B69C1E191902ECACA7FAE90CAD374C5A3F6EE84158BE304429A3`,
replaces eight guessed Case checks with consumers of actual schema-20 values,
types, expression identity and enum members. The tested candidate and installed
executable have identical bytes.

- `FBL-CASE-001` requires an actual enum selector, not a variable name.
  `FBL-CASE-002` reports uncovered named enum members and aliases only when
  the exported members and physical clauses are complete. Legal unnamed enum
  values mean this is not proof of a closed runtime domain.
- `FBL-CASE-003` compares actual equality matching sets. Range overlap,
  impossible ranges, covered alternatives and unreachable Else use independent
  checks `FBL-CASE-004` through `FBL-CASE-006`. Exact integer widths preserve
  adjacent values beyond 2^53, signed minima and unsigned comparison wrapping.
  A finding on one comma item does not claim that the whole clause is dead.
- Floating comparison coverage follows FBC's actual direct-success and
  inverse-failure branches. NaN is tracked separately from ordered intervals.
  A descending final floating range can match NaN; it is not called empty.
  String comparisons preserve compiler bytes, case, escapes and argument NUL
  termination. Locale-dependent mixed encodings are not guessed. UTF-16 host
  exports with ambiguous surrogate meaning are declined for UTF-32 targets.
- `FBL-CASE-008` is opt-in advice about actual compiler-resolved calls, not an
  impurity claim from a routine name. Dynamic alternatives discard prior
  coverage because a failed call can change an ordinary variable selector.
  Macros and directives discard ambiguous selection structure.
- `FBL-CASE-012` is the independent opt-in non-enum fallback policy. It covers
  typed Boolean and pointer selectors without pretending interval coverage is
  known. This corrects the old mapping of
  [clang-tidy's non-enum missing-default check](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/switch-missing-default-case.html)
  to the enum-only rule. The unsupported identifier-based jump-span claim
  `FBL-CASE-007` is retired. The catalog still contains 514 IDs.

The consumer owns bounded, single-threaded per-root tables and per-file scopes.
It reuses compiler-defined macro names rather than launching another compiler.
Physical headers, nesting, comma clauses, colon statements, continuations and
accepted QB numeric labels are tested. Missing or incomplete selected facts
fail the required semantic gate; unsupported source coordinates do not become
comparison evidence. Nonphysical macro-expanded structure, dynamic-expression
relationships, altered runtime floating rounding and locale-dependent
transcoding remain unsupported. FBC is neither changed nor rebuilt.

Verification:

- All 60 focused cases pass on the current candidate, with independently
  marked physical sites, Windows/Linux/QB target exports, actual Win32 metadata,
  header suppression and root deduplication, selection and compiler-less silence,
  six controlled damaged/missing transport modes and native execution. Target
  exports do not constitute native Linux executable tests.
- Safe native stdout is `10,1,5,1,2,3,1`. A second independent native probe
  produces `3,7,3,70`, observing bitwise constant values and first-match ordering.
- The first umbrella attempt passed proposed rules and stopped when the new
  consumer found two additional real duplicates in `test_recurring_logic.bas`.
  `2 Or 3` is 3, `4 Or 5 Or 6` is 7, and the named flags also yield 3.
  The native probe establishes those values independently. The old expectation
  markers are corrected; the recurring suite now passes 104 exact findings.
  The failed umbrella attempt is not counted as a pass. The new complete
  nineteen-suite run passes on the current candidate bytes. The umbrella runner
  checks byte identity and child exit codes throughout. Production frontend
  checks pass for Win32 and Linux32; these are not native Linux runtime tests.
- Two unused locals are removed and initialized declarations are separated
  after reviewing source advice. Installed .025 and candidate .026 strict
  scans cover the same thirty FreeBASIC inputs: ten production files,
  seventeen Case fixtures, the existing recurring-logic fixture and two
  run-owned probes. Both report zero errors. Warnings rise from 454 to 484,
  entirely in the Case family; every field of all 263 non-Case findings is
  identical. Unchanged Case policies retain 137 empty-arm and four bitwise-Or
  findings. The new module's only remaining advice is broad shared state; its
  ownership, reset and bounded lifetime are documented, without suppression.
  The generated catalog has no findings. Reports are
  [baseline](lint-cases-ruleset-2026.10.025-baseline-20261002.csv) and
  [final](lint-cases-ruleset-2026.10.026-final-20261002.csv).
- All 3,102 inventory identities and rationales are verified; every mapped ID
  resolves to one of the 514 catalog IDs. Catalog SHA-256 is
  `CB134D5BB7539FA80080B96A6013520D5E49846C1B4CC63DDAEC5395093A4156`.
  All five changed PowerShell scripts pass syntax checks. Compiler executable
  hashes remain those recorded at checkpoint 43.
- Three targeted inventory rows and their durable generator overrides receive
  tested scope. Clippy `match_overlapping_arm` moves from deferred to partial;
  Rubberduck `UnreachableCase` remains partial, and the clang-tidy mapping is
  corrected to the independent non-enum policy. This is not a catalog refresh.

Atomic installation preserves .025 at
`backups/fb_linter.exe.pre-2026.10.026-20261002`, SHA-256
`94407BCC6190E41D2D227100FD75E9A702EA4E77CA24024645541BD1354A5328`.
Candidate, staged, installed and rollback hashes match their expected bytes.
No production FreeBASIC input is newer than the tested build. The installed
version command reports ruleset .026. The installed executable subsequently
passes all 60 focused cases again. Retained development probes and old
failed-run artifacts are left alone. Successful focused runs clean only their
own guarded temporary directories.

Totals are 2,127 not applicable, four mapped, 473 partial, 498 deferred and
zero unreviewed. There are still 971 unfinished partial/deferred entries.
This batch improves real diagnostics but does not complete an upstream mapping
or achieve the full implementation goal.

## 45. Raw Unicode source controls: completed FreeBASIC adaptations

On 2026-10-02, ruleset 2026.10.027 completes the missing source-encoding scope
of `FBL-SEC-010`, replaces its first-kind-only report with all present kinds,
and corrects its upstream character sets. This is implementation and verified
closure, not another whole-catalog classification pass. The catalog still has
514 rule IDs because the related upstream entries share one implementation.

The exact primary implementations were compared:

- [Pylint's Unicode checker](https://github.com/pylint-dev/pylint/blob/main/pylint/checkers/unicode.py)
  checks five raw controls and ten bidi controls in source, including comments.
- [Ruff's bidi check](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pylint/rules/bidirectional_unicode.rs)
  includes U+061C, which the previous FreeBASIC check missed.
- [Ruff's invalid-string-character checks](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pylint/rules/invalid_string_characters.rs)
  examine raw token text, not evaluated string values. The FreeBASIC policy
  deliberately also checks comments, macro bodies and inactive source text.
- [Clippy's implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/unicode.rs)
  checks exactly U+200B, U+00AD and U+2060 in literals. The prior rationale
  incorrectly treated its scope as every invisible Unicode point. U+00AD and
  U+2060 were missing; both are implemented, not excluded by reclassification.
- [clang-tidy's implementation](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/misc/MisleadingBidirectionalCheck.cpp)
  balances contexts in comments and decoded string values. The raw-source
  check does not implement that separate algorithm or warn on visible escapes
  solely because their runtime values contain bidi characters.

Thirteen existing partial entries now have completed FreeBASIC adaptations:
Pylint `E2502`, `E2510`, `E2512` through `E2515`; Ruff `PLE2502`, `PLE2510`,
`PLE2512` through `PLE2515`; and Clippy `invisible_characters`.
`misc-misleading-bidirectional` remains partial with a corrected, specific
rationale. Every row has a matching durable generator override, and the
reviewed-disposition helper now accepts `mapped`. No other catalog snapshot,
ID, version or disposition is refreshed by this batch.

Implementation:

- `src/fb_linter_source_unicode.bi` has fixed-width endian decoding, guarded
  UTF-8 scalar writes, surrogate validation and visible ASCII control labels.
- Wide input has a separate decoded physical-line view of the same cached raw
  snapshot. Existing byte-oriented readers and compiler coordinate consumers
  are not silently replaced. Actual encoded zero bytes are not source NULs.
- All eighteen distinct kinds are checked in submitted `.bas`/`.bi` inputs.
  Every kind on a line appears once in its line-level message. Escapes and
  `Chr` constructions are not evaluated. Ordinary RTL letters and U+200E
  remain allowed. No automatic rewrite changes raw-string or dialect behavior.
- Decoded comment suppressions reuse the existing string/block-comment lexer.
  Examples inside strings or blocks cannot disable findings. Malformed or
  oversized wide input returns operational exit 2, not a clean empty report.
- Per-view limits are 64 MiB of raw/decoded bytes and 250,000 physical lines;
  retained views have 128 MiB/1,048,576 line-slot bounds. Accounting guards
  reject invalid counters before subtraction. Terminal CRLF at the exact line
  limit is correctly accepted. Invalidation frees owned decoded strings and
  byte accounting; line slots remain append-only.
- An additional real failure found by the tests is fixed: repeated file and
  overlapping directory inputs no longer duplicate analysis, findings or
  repairs. Normalized host keys retain the first supplied path spelling.
  Growth and distinct-path hash collisions are tested. Filesystem aliases
  through symlinks, junctions or hard links are not resolved by this set.

Verification:

- Native `fbc64.exe -w all` build succeeds. Candidate SHA-256 is
  `4A145B49DC138939FBC53ACBEB6752E6275E90407203D0FA3918AED00CCE8C51`.
- `test_source_unicode_rules.ps1 -CheckLinterTargets` passes 139 cases on those
  bytes. It tests six encodings, every kind in ordinary/explicit-escaped/raw
  literal spellings, mixed and repeated kinds, exact physical sites, byte
  values resembling line terminators, supplementary characters, suppressions,
  stdin, optional/required compiler analysis, malformed units/surrogates/scalars,
  byte/line/cache bounds and repeated/colliding/growing input collections.
- Its `-exx` driver includes the production decoder rather than a reimplemented
  oracle. Exact decoded bytes are independently generated by .NET encoders.
  Four real wide-source native programs each print `27: 1`, and Win32/Linux
  compiler frontend builds pass. Linux execution is not claimed.
- All twenty `test_all.ps1` suites pass with terminal exit 0 on that same hash.
  Existing semantic, include, concurrency, CLI, repair, arithmetic and Case
  checks are not bypassed or weakened. The old UTF-16 bypass expectation is
  changed to the independently known finding at physical line 2.
- Strict compiler-backed lint covers the four changed/new FreeBASIC files:
  main, comprehensive rules, Unicode helper and runtime-check driver.
  `docs/lint-unicode-ruleset-2026.10.026-baseline-20261002.csv` has 36 warnings;
  `docs/lint-unicode-ruleset-2026.10.027-final-20261002.csv` has 35, both with
  zero errors. Inputs changed during development, so these are review reports,
  not a claim of byte-identical baseline inputs. The new geometric-growth
  warning has a narrow amortized-cost justification. Existing source-cache
  complexity is still reported. Endian advice is left on the actual explicit
  conversion helper, and the driver's close is real despite the rule not
  seeing a close wrapped in its assertion call. No dummy work is introduced.
- The catalog still contains 514 IDs, SHA-256
  `CB134D5BB7539FA80080B96A6013520D5E49846C1B4CC63DDAEC5395093A4156`.
  All changed PowerShell scripts pass parsing. FBC's checkout stays clean and
  both compiler executable hashes remain those recorded at checkpoint 44.

The verified bytes are atomically installed at `C:\fblint\fb_linter.exe`.
Ruleset .026 is retained at
`backups/fb_linter.exe.pre-2026.10.027-20261002`, SHA-256
`1095CD4E03B8B69C1E191902ECACA7FAE90CAD374C5A3F6EE84158BE304429A3`.
Staged, installed and rollback hashes are checked. No production source input
is newer than the tested build. The installed executable subsequently passes
all 139 focused cases again, including Win32/Linux frontend checks. Its runner
cleans only its guarded private temporary directory after success. Broad-suite
proof applies to these identical installed bytes.

Cleanup of two earlier successful development-run directories was rejected by
the execution policy before any deletion. They remain under the Windows temp
directory as `fblint-source-unicode-b3fd2366ddd04985af8e143cec555fa5` and
`fblint-source-unicode-37aacc45f0344b1a9c0bd04b34837b11`. Their fixtures can be
regenerated by the runner. Failed development-run artifacts and the external
candidate build directory are also left alone; no repository source or FBC
artifact is removed. This does not affect the completed implementation/tests.

Totals are 2,127 not applicable, 17 mapped, 460 partial, 498 deferred and zero
unreviewed, for 3,102 entries. The unfinished count is 958, down by thirteen.
This completes one shared raw-source family, not the full implementation
objective. Include-graph discovery for this raw rule, Unicode normalization,
full confusables and the distinct decoded bidi-context behavior are not claimed
by these mappings. Remaining recorded implementation gaps still require work.

## Checkpoint 46: decoded bidi contexts, installed 2026.10.028

The candidate adds `FBL-SEC-015`, separate from the raw-character policy. Its
production context helper consumes compiler-exported bytes/wide units and real
outer comment boundaries from the shared source lexer. It does not evaluate
escapes, parse macro expansion or perform runtime string conversion. Root and
user-header sites, comments-only headers, final-newline facts, suppressions and
cross-root deduplication are included. The compiler binding directory is excluded
by its actual path. Existing byte-coordinate consumers are not switched to a
decoded Unicode cache.

The semantic consumer has its own completeness state. An unvalued literal or
unsupported legacy keyword state does not erase other consumers' exact constants,
but it fails the required-semantic gate. Tests exposed a specific Linux-target
gap: a Win64-hosted frontend lowers a mixed wide/narrow adjacent literal to
`FB_WSTRCONCATWA`, exporting no C expression value. The optional run still checks
other exact values; the required run exits 2. Macro expansion has a different
limit: the current producer supplies no physical literal E value at those uses.
The macro regression records that transport acceptance does not certify their
coverage. These gaps are not reclassified as completed work.

LLVM's [actual algorithm](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/misc/MisleadingBidirectionalCheck.cpp)
was checked again. PDF/PDI closing behavior, extra closers, nesting and final
context state are tested. ASCII paragraph/segment resets and U+2029 are followed;
NUL is not a terminator. The upstream ASCII-branch U+0085 condition is unreachable,
so U+0085 deliberately does not reset these contexts. This is not a general
Unicode rendering simulator. The linter also refuses an unterminated source
literal rather than interpreting its tail as a real comment.

Focused verification passes 157 cases against candidate SHA256
`80B2775BEFF107103B53F07B02569DBD7CA244A251826FF7EC882AC835995731`.
It covers six source encodings, exact findings, every opener, nested/separate
comments, paragraph resets, suppressions, user headers, missing/corrupt models,
independent raw/decoded policies, Win32/Linux compiler facts and `-exx` native
execution of the production context helper. Native runtime execution is Windows
hosted; frontend checks are not Linux runtime execution. All 33 production source
inputs are frozen for the broader verification batch.

The strict source review covers eleven existing/new source inputs and reports
zero errors and 245 warnings. Ten warnings are deliberately expected bidi sites
in the value/macro fixtures. Other fixture advice includes two literal-macro
parenthesization reminders and adjacent string parameters in the unit driver.
The new pure context helper has no findings. The new rule wrapper has one
intentional empty CASE-label reminder: line-level suppression commands retain
the previously set target line, while next-line commands increment it. Existing
large modules contribute the remaining reviewed advice. The baseline used four
inputs without semantic analysis and reported 32 warnings, so these reports are
not claimed as a same-input or same-configuration warning comparison.

The durable generator and inventory update only the clang-tidy row's rule links
and rationale. It remains partial. Catalog size is 515 diagnostics; disposition
totals remain 2,127 not applicable, 17 mapped, 460 partial, 498 deferred and zero
unreviewed, for 3,102 entries. The unfinished count remains 958. This batch adds
tested behavior, but closes no upstream entry and does not complete the goal.

All 21 regression suites finish with exit 0 against those same frozen bytes.
That includes the 139 raw-source cases and all 157 bidi-context cases. The
compiled catalog has 515 rules with SHA256
`29CB6FDF2F5BF1C478F95D95FF23479DD3E02D0F9668486CD4A33E30AB48CA6A`.
PowerShell scripts parse successfully, the inventory totals are unchanged, and
all 33 production source hashes still match the frozen inputs.

The unchanged semantic compiler cannot export a full model of the complete
linter source: both native assembly and Win32/GCC requests with explicit SDK
headers fail with `could not write semantic model`. The Win32/GCC frontend
without a model successfully emits 9,658,560 bytes of C, and the native build
also succeeds. This is an exporter failure, not evidence of a source syntax
error. The exporter has bounded storage/record counts, but the particular cause
has not been established; no claim is made that it is merely a limit or that it
predates this batch. The required-semantic linter run correctly exits 2 with
`compiler-failed`. The eleven-file review is therefore not presented as fully
compiler-backed analysis of the monolithic linter source. The consumer's small
real-model, checked-helper and cross-target regressions are independently green.

The tested executable is installed atomically, with installed and staged hashes
matching the candidate. Rollback preserves ruleset 2026.10.027 at
`backups/fb_linter.exe.pre-2026.10.028-20261002`, SHA256
`4A145B49DC138939FBC53ACBEB6752E6275E90407203D0FA3918AED00CCE8C51`.
The installed executable passes all 157 focused cases again. FBC
source/executable hashes are unchanged; the FBC worktree is clean. No FBC
rebuild is performed. The full upstream implementation goal remains active.

## Checkpoint 47: compiler-bound assignment places, rejected 2026.10.029 candidate

`FBL-ASSIGN-005` no longer restricts self-copies to numeric locals. The dedicated
assignment consumer uses exact physical bindings, built-in assignment facts,
typed expressions and folded values for strings, globals, namespaces, trivial
UDTs, fields, arrays and dereferences. Pure indices retain receiver identity,
normalize supported integer commutative expressions and distinguish narrowing
casts using the actual target widths. Calls, property access and overloaded
LET/index operations are not treated as built-in copies. No deletion is offered:
a repeated hardware/shared-storage write can still be intentional.

The focused runner passes 22 cases with manually specified exact sites. It
covers six source encodings, Windows/Linux frontend facts, folded and typed
indices, continuations, inline branches, legacy suffixes/LET, included headers,
suppression and deduplication, plus required-semantic failure paths. Its Linux
checks are frontend analysis, not Linux runtime execution. Existing self-copy
fixtures now expect seven supported sites instead of three. Source review of
ten inputs reports zero errors, 198 warnings and one informational finding;
42 warnings are intentional self-copy sites. The new helper has two branch-
complexity advisories: bounded postfix and expression parsing stay together
with their shared work/depth guards rather than splitting precedence handling
only to satisfy a threshold. Other existing-module and fixture advice is not
presented as newly introduced defects or a clean whole-program semantic pass.

The candidate SHA256 is
`BD8FAC9274A08A64CAB9BDF194415539C97A0A88CBC78B8B793CF63E309498B0`.
All 34 production source hashes were frozen for the full 22-suite regression
run, which passed against those bytes. Additional accessor counterexamples
then exposed two false positives: state-changing BYREF OPERATOR [] and
OPERATOR -> implementations. Both can expose writable AST roots despite
hidden calls. The candidate is therefore not installed. The installed binary
is still ruleset .028, SHA256
`80B2775BEFF107103B53F07B02569DBD7CA244A251826FF7EC882AC835995731`.
No FBC rebuild is performed; both compiler executable hashes and the clean FBC
worktree are unchanged.

The upstream evidence is Clippy's actual
[self-assignment implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/operators/self_assignment.rs)
and [positive/counterexample tests](https://github.com/rust-lang/rust-clippy/blob/master/tests/ui/self_assignment.rs),
plus its [swap implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/swap.rs).
The self-assignment mapping stays partial: physical macro coverage, non-ASCII
expression coordinates and additional pure forms still need work. The two
corrected mappings are distinct propositions, not extra uses of one predicate.
Totals are 2,127 not applicable, 16 mapped, 460 partial, 499 deferred and zero
unreviewed, for 3,102 entries. This batch closes zero upstream entries; it
improves implemented coverage without claiming the whole goal complete.

## Checkpoint 48: reciprocal copies and accessor purity, 2026.10.030 candidate

The authoritative source now replaces `FBL-ASSIGN-001`'s bare-name matcher with
compiler-bound storage paths and built-in copy evidence. Fields, arrays,
folded indices, strings, pointer dereferences, simple scalar/string initializer
pairs, continuations, colon statements and inline branches are supported.
Comments preserve adjacency; executed unknown statements, scope/preprocessing
barriers and control boundaries reset it. BYREF aliases and UDT initialization
with possible constructors are not inferred to be ordinary scalar copies.
The old matcher wrongly reported a custom LET that changed the copied value;
the replacement is quiet for that case and distinct branch/scope bindings.

Both assignment checks share receiver-type guards. Overloaded UDT arrow and
BYREF indexing are calls even when their results lower to writable fields or
dereferences. Real pointer and narrow/wide string access, including grouped
receivers, remains supported. Added accessor counterexamples fail the previous
candidate, instead of merely checking its already passing cases.

The release candidate passes 26 focused self-copy cases and 17 reciprocal-copy
cases. A checked native build also passes the original 22 self-copy cases and
17 reciprocal-copy cases, and runs the accessor counterexamples without false
findings. Source-encoding matrices and Linux checks are Windows-hosted frontend
verification, not native Linux runtime tests. The installed .028 linter reviews
all fourteen changed source/fixture inputs with semantic analysis disabled:
zero errors and 161 advisories. The new sequence helper has one empty CASE-label
advisory accepting supported storage-node classes. The shared helper has two
parser-complexity and one intrinsic-type whitelist CASE-label advisories. Those
bounded parsing/type responsibilities stay intact; unrelated code is not
changed to force a zero warning count.

Release SHA256 is
`A613686241C21603982388AFE93BB4B206B3AFF5CD735B9C82121EBA5DEAD98F`.
All 35 production inputs are frozen for the full 23-suite regression run.
All 23 suites passed, but an additional typed-pointer counterexample exposed a
false positive: equal folded addresses were treated as equal storage even when
one dereference read a Byte and the other a Long. Those bytes are not installed.
The installed binary remains .028 with the hash recorded above. No FBC source
or executable is changed or rebuilt.

The inventory and durable generator retain partial dispositions for
`self_assignment` and `almost_swapped`. Remaining gaps include nonphysical
macros, non-ASCII expression coordinates, additional pure forms, UDT initializer
analysis and adjacency across file boundaries. No new upstream closure is
claimed: totals remain 2,127 not applicable, 16 mapped, 460 partial, 499 deferred
and zero unreviewed. The full implementation goal stays active.

## Checkpoint 49: typed pointer identities and real negative fixtures

The .030 replacement retains datatype and subtype on folded pointer constants.
Widths, signedness and pointer depth remain distinct even when the addresses
match. The dedicated fixture also checks that a width-changing pair is not
mistaken for two reciprocal copies. Its ordinary same-type self-copies and
reciprocal pair still report exact independently specified locations.

The checked native build passes all 28 self-copy and 19 reciprocal-copy cases.
Each runner includes the new fixture on Windows and Linux frontend models.
The release replacement has SHA256
`4D797122F92A411B5FDBA434F5C27DB4CBFB00CD2A9CB6444B28C46CF89B3567`.
All 35 production inputs are frozen again; no extra FBC build is needed.

The broad runner exposed two test-quality defects rather than a new source
defect. Two old reciprocal-copy tests ignored the supplied compiler path and
discovered schema 4 from the working directory. They now explicitly use the
semantic helper and require compiler acceptance. That requirement then exposed
two invalid bare function-result reads in the negative fixture. The fixture
now uses a valid procedure call and return value. Required-model positive and
negative checks pass on both Windows and Linux frontends. A rejected compile
can no longer masquerade as a passing negative check for those cases.

The installed .028 linter reviews the two additional pointer-fix inputs with
semantic analysis disabled: zero errors and 43 advisories. Forty are local
undeclared-name advice in a standalone include without its owner context;
the other three are the shared parser's two complexity and one whitelist
CASE-label advisories. This is not a complete compiler-backed review of the
monolithic linter. The repaired negative fixture is independently accepted
under required semantic analysis and has one advisory from the installed
linter.

All 23 suites pass on the replacement bytes, including all 28 self-copy and
19 reciprocal-copy cases. The frozen 35-source set matches before installation.
The exact tested binary is installed at `C:\fblint\fb_linter.exe`; its version
reports ruleset .030 and its catalog still contains 515 diagnostics. Both
focused runners pass again from that installed path. Rollback preserves .028
at `backups/fb_linter.exe.pre-2026.10.030-20261002`, SHA256
`80B2775BEFF107103B53F07B02569DBD7CA244A251826FF7EC882AC835995731`.
The installed and candidate hashes match. Both FBC executables are unchanged.
The FBC worktree was clean during the earlier verification checks. A final
read-only check then observed seven externally changed FBC files, including
semantic tooling/docs/tests, errno.bi and the Amiga newlib source. This linter
work does not edit or rebuild FBC and leaves those external changes untouched;
the final working tree is not claimed clean.

An installed-compiler probe also checks expanded copies with and without `-g`.
Debug mode supplies statement-line records, but both self-copy ASTs are
optimized away; physical E/B/O facts exist only for the ordinary spelled copy.
The probe does not justify pretending that macro coverage is now complete.

Disposition totals remain 16 mapped, 460 partial and 499 deferred, with 959
unfinished entries. These repairs close no upstream entry. The separate
confusable-character work is staged only and is not counted as installed or
complete coverage.

The separate .031 staging tree replaces the bounded handwritten lookalike
table and approximate word classes with 1,585 pinned mappings and 839 merged
Unicode 16.0 Alphabetic/numeric ranges. It reports every candidate site, checks
wide source views, supports explicit code-point allowances and optional
Unicode-to-Unicode targets, and fails analysis at its per-file finding bound.
The old parser-specific character guesses are removed in staging. These are
actual implementation changes, not catalog review or installed coverage.

The checked staging binary passes 29 cases. All 1,582 default ASCII mappings
are exercised in six encodings, and the three optional Unicode targets are
also checked. Controls cover pure ambiguous words, ordinary Unicode words,
non-Latin/combining word characters, exact locations, duplicate inputs,
configuration/CLI precedence, suppressions, malformed wide input, bounded
allowances and the 100,001st finding causing operational exit 2. Required
Windows/Linux models also pass. A native checked driver separately verifies
all 1,585 lookups and word membership across all 1,114,112 Unicode code points.
The installed linter's four-input staging review reports zero errors and 23
advisories, including two compiler-header include-cycle notices and two
empty-array reminders on statically initialized nonempty lookup tables. The
new rule wrapper itself has no findings. The native test driver has two
reviewed advisories. This is not full monolithic semantic linting.

The staging manifest records pinned sources, hashes and notices. A reproducible
generator, canonical integration, corrected former fullwidth-digit test
expectations, inventory updates and release verification are still required.
Two comment-only lines were added after the checked staging build; no claim is
made that those bytes prove a later source freeze. The three Ruff confusable
mappings remain partial. The unfinished count remains 959.

## Checkpoint 50: completed Unicode lookalike family

Ruleset 2026.10.031 is installed at C:\fblint\fb_linter.exe. Its SHA256 is
3D323673513055E51666E528C12810419115B2136473DE557C3F613063A7B394, exactly
the release candidate that passed all 24 regression suites. The 44-case
lookalike runner passed again from the installed path. The compiled catalog
still contains 515 unique IDs. All 38 production source files were hash-checked
against the build freeze before installation; neither FBC executable changed.

FBL-SEC-014 now uses all 1,585 pinned Ruff mappings and Unicode 17.0.0
Alphabetic/Nd/Nl/No word categories in 844 merged ranges. Word classification
follows the reviewed Ruff policy, including wholly ambiguous words and
unambiguous natural-language controls. Every candidate gets an exact decoded
UTF-8 byte column in all six source encodings. Scalar allowances and optional
Unicode targets have CLI/config controls; suppression and output bounds are
tested. The scanner makes no automatic source rewrite. FreeBASIC documentation
comments provide the useful docstring analogue.

Two runtime-checked native drivers verify all 1,585 mapping lookups, word
membership at all 1,114,112 Unicode code points and 40 direct/aliased allowlist
cases. The integrated runner covers all 1,582 default ASCII targets in six
encodings, three optional Unicode targets, literal modes, documentation,
macros, inactive source, malformed input, settings, suppression and fail-closed
limits. Required Windows/Linux models pass; this is Windows-hosted execution,
not a claim of native Linux runtime testing.

The new direct parser tests rejected the first release candidate: HEX(value, 4)
truncates supplementary values instead of giving a minimum width. U+10FFFF
became U+FFFF, and U+10415 allowances could hide unrelated U+0415 findings.
The formatter now preserves all digits and pads only short labels. Every
default mapping has its original and suggested labels checked independently;
explicit supplementary/BMP collision controls pass. The rejected candidate
passed the first 23 suites and failed the strengthened Unicode suite, as
expected. A separate test expectation was corrected because disabling Unicode
targets must retain the configured scalar allowances. No FBC repair was used.

Pinned generation is reproducible, with SHA256 checks before parsing or
writing. The source manifest, permission notices, policy documentation,
configuration example, rule index and upstream refresh overrides are updated.
See [UNICODE-SOURCE-CHECKS.md](UNICODE-SOURCE-CHECKS.md) for policy and commands.
The exact build/test/install state is retained in
E:\fblint-confusables-db443f8f6def4634926b66da62bfbde7\verification-state.json.
The previous installed .030 binary remains recoverable at
C:\fblint\backups\fb_linter.exe.pre-2026.10.031-20261003.

The installed-linter source review covered all seven changed FreeBASIC inputs:
zero errors and 40 advisories. The incremental scalar-fix review covered three
inputs with zero errors and six advisories. Owner-context names in isolated
includes, statically nonempty lookup tables, the documented single-threaded
test counter and existing large-module/flow advice are not reasons to distort
working code. One long rule-explanation line remains style debt for the next
source batch. These reports do not prove full monolithic semantic linting.

This closes Ruff RUF001, RUF002 and RUF003 as tested FreeBASIC analogues.
Totals are 19 mapped, 457 partial, 499 deferred and 2,127 not applicable, with
956 unfinished implementation entries. No other upstream entry is claimed
closed. The full cross-catalog implementation objective remains active.

The final read-only FBC check observed external package-workflow/build-script
changes and lib/freebasic-ci. Earlier externally changed compiler/rtlib files
were no longer listed. This work neither edits nor rebuilds FBC and leaves
external work untouched; it does not claim a clean FBC working tree.

## Checkpoint 51: compiler-typed numeric expressions

Ruleset 2026.10.032 is installed at C:\fblint\fb_linter.exe. Its SHA256 is
115EFC9ED9F03E1D36D1B7E332845C78B2A76D03D303B3D44B2B77B9CB522D0C
and exactly matches the candidate that passed all 25 regression suites. The
60-case focused runner passed again from the installed path, including the
runtime-checked 179-case numeric policy driver. All 53 frozen inputs and both
compiler hashes are checked before replacement. The previous installed .031
binary is recoverable at
C:\fblint\backups\fb_linter.exe.pre-2026.10.032-20261003.

The first broad run rejected an outdated safe-fixture expectation:
CByte(narrowByte + 1) can lose the value 128 when narrowByte is 127. That
calculation is now an explicit unsafe case. The safe fixture instead keeps
an exactly representable computed constant, CByte(1 + 2). Existing numeric
checks pass with seven lossy sites, zero safe loss sites, eight identity
sites and the one schema-17 identity site. Only fixtures and their expectation
changed; the candidate bytes were not rebuilt. The full run is restarted
after this genuine test-input change, not after an observation timeout.

FBL-NUM-024 and FBL-NUM-037 now own a schema-20 E/C/Y/O consumer rather than
the deleted simple-variable cast helpers. Exact whole-cast and operand ranges
prevent an enclosing expression from supplying the wrong type. C* forms need
the physical built-in conversion site; CAST uses its exact E range. All actual
target numeric widths, signedness and subtype identities are retained. Known
compiler values avoid warnings when they are represented exactly, including
large powers of two and signed/unsigned boundary values. Boolean conversion
normalizes truth; Boolean-to-unsigned conversion respects zero/minus one.

The tests cover calculations, user calls, fields, properties, arrays,
dereferences, nested and sized casts, logical continuations, same-line sites,
parenthesized operands and conditional expressions. Both target matrices
independently compare 144 numeric type pairs. QB Integer width, prefixed
intrinsics, enum identities, user-defined conversions, cast-like user
functions, inactive source and unevaluated queries have deliberate controls.
Len results and user integer functions no longer need name-based exceptions.
Sgn lowering is checked against actual compiler facts: the default Win32
backend exports Double, while the Linux frontend exports Long. Fix/Int
floating results are not mistaken for already-integral result types.

All six source encodings preserve exact compiler columns. Host WSTRING units
matter: Windows-hosted FBC counts a supplementary character as two units even
for a Linux target. Header suppressions use the decoded source view, and
shared header sites are deduplicated. Source traversal uses the common lexer.

A strengthened counterexample proved that compiler-accepted source exceeding
the logical statement bound returned a clean result after silently skipping
the check. The consumer now reports operational exit 2 for source/work bounds
and unavailable source coordinates rather than declaring clean coverage.
The Boolean fixture also rejected the first release candidate: the producer
spells its built-in concept convert-to-boolean, not convert-to-bool. Both the
retained operation and consumer now use the actual contract. Test expectations
for Sgn were corrected from independent default-backend compiler models, not
by changing working production semantics.

A fresh comparison with the same current provider finds 3 lossy-cast sites
in installed .031 and 17 in the candidate on the same accepted source probe.
Identity findings increase from 1 to 3. This is actual diagnostic coverage,
not a count of newly reviewed upstream entries. The installed catalog retains
515 unique IDs.
Nine upstream mapping rationales and their refresh overrides describe the
expanded coverage; all nine remain partial. No mapping is claimed closed.
Counts remain 19 mapped, 457 partial, 499 deferred and 956 unfinished.

The installed .031 source review covers all 15 changed FreeBASIC inputs:
zero errors and 72 advisories. Empty validation CASE alternatives, the counted
loop, centralized operational output and single-threaded native test counter
are intentional. Deliberate conversion fixtures produce expected advisories.
Existing owner-context and large-module advice remains. The legacy
FBL-BOOL-013 checker also misreads sized CInt angle syntax as chained relations;
that separate defect is recorded, not claimed fixed by numeric conversion work.
This review does not prove full monolithic semantic linting.

The three revised legacy fixtures also pass installed-linter review with zero
errors and 17 expected identity/self-copy advisories. Total reviewed scope is
18 FreeBASIC inputs, zero errors and 89 advisories. All 40 production sources
and 13 relevant fixture/runner inputs are hash-frozen for release verification.

The semantic provider was updated externally during this batch to 1.20.4-3,
SHA256 84E66418E27299F90F550536852C233301C76CFA7FCFB8BD1EEFBC1B394936A6.
It still exports schema 20 with producer 1.20.4. The native link compiler's
hash is unchanged. This work does not modify or rebuild FBC; external compiler
and package work is preserved. The exact release state is retained at
E:\fblint-conversions-971989c99b384136b7940068e184a37c\verification-state.json.
Policy, commands and remaining range/macro limitations are documented in
[NUMERIC-CONVERSION-CHECKS.md](NUMERIC-CONVERSION-CHECKS.md).

## Checkpoint 52: compiler-confirmed chains and shared logical flow

The installed .033 release fixes three demonstrated shared parsing defects:
sized CInt/CUInt angle punctuation was treated as comparison operators;
continued Return expressions lost literal-only tails; and identifiers ending
in an underscore were treated as line continuations, joining Return to an
End Property boundary. Both continuation helpers now preserve complete names.

FBL-BOOL-013 requires complete physical E ranges and actual built-in O sites.
It covers the six relational operators, folded constants, grouped-expression
controls, ordinary expression contexts, physical headers and continuations.
The logical reader and producer-column map are shared with numeric conversions.
FBL610 and FBL-CF-001 use one local-flow tracker, retaining existing IDs.
The new source and flow readers handle six encodings. Unknown header quote
boundaries discard flow claims instead of failing otherwise valid header lint.
Independent source/work bounds still report operational errors.

The new runner passes 36 checks against both the tested candidate and the
installed executable, SHA256
D43F30080AADD1967194DDF61C0CAA6702976C37DD384A11DBB516D5C422CD66.
These include two 36-pair operator matrices with explicit-grouping controls,
Windows/Linux frontend semantics, six encodings, included suppression,
no-semantic runs, identifier-underscore/property boundaries and two accepted
source-limit cases. Four fixtures compile with runtime checks. All 26 regression
suites pass against those exact bytes. Review of all 14 changed FreeBASIC inputs
by both the candidate and the installed executable reports zero errors and 80
advisories; the finding files have identical bytes. The ten false FBL610/CF-001
findings previously reported in the main linter source are gone. The deliberate
unreachable-code fixtures still report the expected sites. Retained advice
includes existing style/API policies, intentional validation branches, bounded
internal array use, a deliberate Mid buffer overwrite and diagnostic fixtures.
No broad suppressions or dummy work were added.

The installed executable is 1.0.0, ruleset 2026.10.033. The previous .032 binary
is retained at C:\fblint\backups\fb_linter.exe.pre-2026.10.033-20261003. All 53
frozen inputs and both compiler executable hashes remain unchanged after
verification. No generated binaries or backend artifacts remain in src.

Primary-source review also corrects four old comparison mappings. Ruff
[PLR1716](https://docs.astral.sh/ruff/rules/boolean-chained-comparison/) and
Pylint [R1716](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/chained-comparison.html)
suggest Python chaining, which changes FreeBASIC behavior. They are not
applicable, not partial implementations of our opposite hazard warning.
Pylint [W3601](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/bad-chained-comparison.html)
depends on Python chaining and membership/identity groups absent here; its
old FBL-BOOL-013 mapping is also removed. This moves three partial entries to
not applicable, not to newly implemented coverage.

Pylint [R1738](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/chained-comparison-all-equal.html)
is a weak-inequality cycle simplification. Its useful two-operand integer
subset belongs to existing FBL-BOOL-016, not FBL-BOOL-013. Longer cycles and
other operand/context forms remain partial. The refreshed clang-tidy
[chained-comparison](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/chained-comparison.html)
and Pylint [W0101](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/unreachable.html)
mappings record expanded scope without claiming macro/overload or full-CFG
coverage. Reviewed dispositions survive catalog refreshes.

A separate primary-source review identifies a concrete next implementation:
clang-tidy's [derived-method-shadowing-base-method](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/derived-method-shadowing-base-method.html)
checks public matching signatures hiding nonvirtual base methods, not virtual
overrides. Its old rationale incorrectly claimed missing inheritance facts.
The existing contract cache retains ancestry, method owners, visibility,
virtual slots and canonical parameter types. Complete signature matching and
native overload/static/instance controls still need implementation and tests.
This entry remains deferred; correcting its rationale does not add coverage.

There are still 19 mapped, 454 partial and 499 deferred entries. The 953
unfinished entries are the remaining implementation objective, not the 36
focused test count. FBC is not modified or rebuilt. Source hashes and exact
verification state are retained at
E:\fblint-logical-f9a953f6d63f4c2d90425c268a8ba272\verification-state.json.

## Checkpoint 53: compiler-backed method hiding

FBL-METH-003 implements the useful FreeBASIC analogue of clang-tidy's
[derived-method-shadowing-base-method](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/derived-method-shadowing-base-method.html).
The compiler's own overload criteria supply the language-specific parameter
policy. Actual canonical ownership, ancestry, parameter types and virtual
override identity replace name-only inference. The complete scope and source
reporting policy are documented in compiler-semantic-model.md.

Thirty-nine checks pass against the .034 candidate, SHA256
5EE523B218113D0F52BA9A30417C8DC8D6909C9A01EA1528FC908C5283D2B8D4.
They verify 22 intended findings, distinct overload/constness/type controls,
properties, operators, static ancestors, new virtual slots, implicit overrides,
grandparents, aliases, procedure-pointer signatures, variadics and macros.
Windows/Linux frontend models and all six encodings as roots and headers are
tested. Suppressed controls stay quiet. A large accepted overload set reaches
the independent work bound with exit 2, retaining an earlier proved finding.
Native execution observes base/derived static reset values 1/2, virtual
dispatch 20, a new virtual slot selecting 30/40 through base/derived views,
and self-operator results 3/6.

The encoding matrix exposed a shared header-suppression defect. The contract
suppression reader now uses decoded physical lines for wide headers. A separate
runner mistake used --quiet while checking GitHub output; only that test
invocation changed. There are no fake name predicates, broad suppressions or
automatic interface changes.

The rule moves one entry from deferred to mapped: 20 mapped, 454 partial and
498 deferred. The 952 unfinished entries remain part of the original objective;
39 test cases are not 39 completed upstream rules. All 27 regression suites pass
against the frozen .034 bytes. Those exact bytes are now installed at
C:\fblint\fb_linter.exe. Four installed-path checks produce byte-identical CSV
to the saved Windows/Linux results, with 16 method and six shape findings per
target. Version, explanation and rollback hashes are verified. The previous
.033 executable is retained at
C:\fblint\backups\fb_linter.exe.pre-2026.10.034-20261003.

Review of all nine changed FreeBASIC inputs with the then-installed .033 linter
reports zero errors
and 76 advisories. The new module's retained advice concerns declaration style,
an intentional accepted-case branch, one-based symbol IDs with a null sentinel,
and a false assignment warning on two Boolean comparisons. Existing advice
includes complexity, internal globals, bounded array access and geometric
capacity growth. No broad suppression or dummy work was added. FBC is untouched.
The 49 frozen inputs and verification state are retained at
E:\fblint-shadowing-5031a9048b404014ba3a625cf0b06b58\verification-state.json.

## Checkpoint 54: compiler-backed declaration policy

Ruleset .035 adds three style/explicit-selection checks:

- FBL-DECL-029: repeated access sections in compiler-owned Type bodies.
- FBL-DECL-030: accepted physical redeclarations with the same canonical
  identity and normalized signature, distinct from definitions.
- FBL-DECL-031: explicitly typed scalar dynamic String defaults whose exact
  compiler-constant initializer is empty.

These implement tested FreeBASIC subsets of clang-tidy's
[redundant access specifiers](https://clang.llvm.org/extra/clang-tidy/checks/readability/redundant-access-specifiers.html),
[redundant declarations](https://clang.llvm.org/extra/clang-tidy/checks/readability/redundant-declaration.html),
and [redundant string initialization](https://clang.llvm.org/extra/clang-tidy/checks/readability/redundant-string-init.html).
Canonical B/T ownership and complete E/C values provide the semantic evidence.
Source text supplies punctuation, not inferred ABI equivalence. Full scope,
bounds and exclusions are recorded in compiler-semantic-model.md.

The tests distinguish 22 declaration findings and one suppressed control from
definitions, required Const/Var initialization, ByRef references, parameters,
fixed buffers, arrays, pointers, nonempty values and later assignments. They
cover include history, multiple declarators, aliases, folded constants,
continuations, inline If Dim, renamed identifiers, nested/anonymous aggregates
and visibility barriers. UTF-8/BOM, UTF-16LE/BE and UTF-32LE/BE are checked as
roots and headers for Windows/Linux frontend models. Three additional spacing
findings verify that nested END TYPE/UNION does not depend on one exact spelling.

Forty-two focused cases pass in the declarations/boundaries sections against
the final binary, SHA256
42B68F8D9E81F6A9102229E3FDC760FD76B1BBC8344D778641BAA66F3F570AD7.
Native execution observes empty defaults and initialized strings both at
length zero, fixed String length four, and a valid grouped comparison taking
its expected branch. Static/shared managed-string initializers are compiler
errors, not accepted redundant-default examples. A work-bound case stops with
exit 2 and retains a prior finding. The legacy prototype case keeps incomplete
compiler identity metadata visible as unavailable analysis rather than weakening
the reader. That producer gap is not repaired by changing FBC.

The encoding matrix caught an empty wide-units literal missed by the first
candidate; both empty representations now work. A Boolean runner assertion
initially counted an equals sign in its output literal, and an anonymous Type
control initially used an invalid placement outside Union. Only those fixtures
and assertions changed. FBL-BOOL-005 and its equals-counting helper are retired:
FreeBASIC has no such assignment expression. The actual ungrouped comparison
warning FBL-BOOL-013 remains tested. Historical CSV snapshots are retained.

The production metadata reader passes 38 cases. Seven related suites passed
on the earlier candidate: contracts, member contracts, enums, constants,
methods, recurring rules and product CLI. The only later production changes
were local to the new declaration policy: empty wide values and whitespace in
aggregate END statements. Final focused verification covers both. This batch
does not repeat the full 27-suite .034 run or claim a new full 28-suite run;
test_all.ps1 now includes the new suite for future complete runs.

The exact final bytes are installed at C:\fblint\fb_linter.exe. Four installed
checks have byte-identical candidate CSV: 22 findings for each Windows/Linux
main fixture, three spacing findings and three wide-header findings. Version,
all three explanations, 518 catalog IDs and absence of the retired ID are
verified. The previous .034 executable is recoverable at
C:\fblint\backups\fb_linter.exe.pre-2026.10.035-20261003.

Canonical .034 source review of 11 changed/created FreeBASIC inputs reported
zero errors and 90 advisories. Subsequent final-module/spacing review also
reported zero errors. Standalone include advice includes missing caller-scope
declarations, complexity and allocated-array bounds; full native compilation
with -w all -exx succeeds without warnings. No broad suppression or dummy work
was added. No generated C/object/executable files remain in src or the new
fixture directory. FBC and both installed compiler hashes are unchanged.

The inventory moves three deferred entries to partial: 20 mapped, 457 partial,
495 deferred, 2,130 not applicable and zero unreviewed. There are still 952
unfinished entries. This adds three checks, not three completed upstream
entries. Configurable first visibility policy, preprocessing/nonphysical ranges
and the incomplete accepted legacy export remain explicit gaps. Frozen inputs,
regression hashes and installation proof are retained at
E:\fblint-declarations-35c4397d77654ac0a5fa49f6a337c1a7\verification-state.json.

## Checkpoint 55: compiler-owned copy-operation family

Ruleset .036 replaces both copy-constructor name/text approximations and adds
FBL-CTOR-003 copy LET interface policy. H copy roles, canonical G body variables,
typed N/K storage and selected member bodies provide the evidence. Qualified
and duplicate-name types, actual LET copies, inline statements, ByRef aliases,
strings, Swap, const-source pointees, variable indices, continued headers and
macro-generated constructors no longer depend on fixture-like source spelling.

The family completes five clang-tidy entries:

- [copy-constructor-init](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/copy-constructor-init.html)
  checks real default initialization of a stateful base, including inherited
  state through an empty immediate base. Deliberate nondefault initialization,
  delegation, empty ancestry and user-private base copy contracts stay quiet.
- [copy-constructor-mutates-argument](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/copy-constructor-mutates-argument.html)
  and [cert-oop58-cpp](https://clang.llvm.org/extra/clang-tidy/checks/cert/oop58-cpp.html)
  share proved source writes and direct/virtual receiver-body effects. Pure
  recursive calls and unknown external/free-function effects are not guessed.
- [unconventional-assign-operator](https://clang.llvm.org/extra/clang-tidy/checks/misc/unconventional-assign-operator.html)
  and its [copy-assignment-signature alias](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/c-copy-assignment-signature.html)
  share style/explicit guidance for Const ByRef input, non-Const receivers and
  nonvirtual copy LET. Accepted signatures and declaration-only interfaces are
  tested. Only the C++ return-value branches are inapplicable to LET's Sub
  semantics; the earlier whole-rule exclusion was incorrect. No interface or
  base-initializer rewrite is offered.

All 67 focused cases pass against the final .036 binary, SHA256
FF797FE7E4B3CDF825A5E78B28C251477F333EE462F2980C9D47E08FC79C77BA.
They check exact findings and quiet controls on Windows/Linux frontend models,
six source encodings as roots/includes, suppressions, repeated roots, profiles,
compiler-less operation and fail-closed path limits. Native execution observes
copy-source mutation (23) and grandparent default-state loss (42 to 10), while
ordinary copying through the compiler's synthesized members preserves 42.

Focused tests found two real retention mistakes before release: virtual calls
need H static-target plus the lowered pointer prototype's receiver slot, and
FBC's INTERNAL/PRIVATE synthesized copies must not be confused with user-private
copy APIs. The compiler source and native tests establish the distinction.
No compiler change or weakened semantic-model validation was needed.

The production metadata reader passes 38 cases after static-target retention.
Contracts, member contracts, methods, product CLI and footer identity passed
against the preceding candidate. Final changes were confined to virtual receiver
selection and the source-owned private-base exclusion, both covered by the final
focused matrix. This is affected-family verification, not a new full 30-suite
run. The complete runner includes the copy suite for future milestone runs.

Canonical installed-linter source review reports no errors. Its standalone
include advisories concern caller-scope declarations, deliberate sentinel IDs,
allocated-array bounds, one bounded loop counter and routine complexity. The
previous text-based copy checks also warned on intentional fixtures without
compiler facts; the new compiler-less controls require zero such findings.
Full native compilation with -w all -exx succeeds without warnings. No broad
suppression, dummy work or automatic source repair was added.

The exact tested bytes are installed at C:\fblint\fb_linter.exe. The previous
.035 executable is recoverable at
C:\fblint\backups\fb_linter.exe.pre-2026.10.036-20261003. Both installed compiler
hashes remain unchanged and the FBC checkout remains clean.

Three partial and one deferred entry move to mapped; one previously excluded
entry is corrected and implemented. Totals are 25 mapped, 454 partial, 494
deferred and 2,129 not applicable. The unfinished count drops by four, from 952
to 948, not by the number of tests. The complete upstream objective remains
active. Verification artifacts and frozen inputs are retained at
E:\fblint-copy-operations-4711b244b50449ada44e36aeaee88229\verification-state.json.

## Checkpoint 56: compiler-owned virtual dispatch family

Ruleset .037 adds three checks and completes three deferred clang-tidy entries:

- [parent-virtual-call](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/parent-virtual-call.html)
  maps to FBL-METH-004. Actual direct callee, body receiver, ancestry and override
  identities prove a skipped intermediate implementation. Immediate-parent,
  nonvirtual, virtual/indirect and other-object calls stay quiet. Continued and
  macro bodies use the compiler's header, not a fabricated call location.
- [virtual-class-destructor](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/virtual-class-destructor.html)
  maps to FBL-DTOR-001. Source-defined polymorphic types are reviewed for public
  virtual or protected nonvirtual destruction. Inherited user slots count;
  Object's RTTI housekeeping slots do not. Compiler-private synthesized members
  are not confused with user-private ownership.
- [virtual-near-miss](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/virtual-near-miss.html)
  maps to FBL-METH-005. Nearby canonical names require actual virtual ancestry
  and compatible declared signatures. Parameters, modes/ranks, receiver const,
  results, aliases, overloads and calling conventions are checked. One-level
  UDT pointer/ByRef return covariance includes removable pointee/referent const.
  Actual overrides, already-covered candidates, static/special members and
  nonvirtual name barriers stay quiet. Configurable edit distance defaults to
  one, zero disables it, and values outside 0..128 fail operationally.

All 76 focused cases pass against the final .037 executable, SHA256
86274DF881E7389875824057AFB92BFFDA743EE45E23CB5E0FEA879877B9C864.
The final runner's core section passes 53 cases and its boundaries section
passes 23. They cover Windows/Linux frontend models, six encodings as roots
and headers, exact coordinates and quiet controls, include suppression and
repeated ownership, continued/expanded declarations, configuration precedence,
warning and model gates, and independent bounded analysis. These are compiler
models for Linux, not native Linux execution.

Native Windows execution observes skipped return 10 instead of parent 20,
derived cleanup 0 with nonvirtual base destruction versus 1 with virtual base
destruction, and base/near-miss results 1/2. Correctly renamed covariant methods
compile with actual OVERRIDE declarations, including const base result types.
Testing caught an incorrect const level for pointer results before release.
The fix now distinguishes pointee const from outer pointer const. The compiler
source also confirms STDCALL/STDCALL_MS compatibility and that a reused slot
does not implicitly make a FreeBASIC override VIRTUAL for further overriding.

Shared storage/receiver/header helpers move from the copy module into
fb_linter_contract_paths.bi without moving copy-specific mutation policy.
The 67-case copy suite passes against preceding candidate
CC9E12FA52328E874FEA6B4882AF10CC82230E640C5586FE008E243349BFFA9F.
Later production changes are confined to dispatch return qualification/calling
conventions and the DTOR catalog label; the shared paths and copy analysis are
unchanged. The production metadata reader passes 38 cases. Five related suites
pass on the final .037 bytes: methods (39), contracts (16), member contracts
(14), product CLI and footer identity (6). This is affected-family verification,
not a new full 31-suite run. test_all.ps1 includes the new dispatch runner.

Canonical installed .036 source review covers 11 modules/fixtures/probes with
zero errors and 205 advisories. Most are caller-scope undeclared-use advice for
standalone include files, fixture methods that do not use This, and array-bound
advice on producer-validated root-local arrays. Main-module formatting review
has zero errors or warnings. Full native compilation with -w all -exx has no
warnings. No broad suppression, dummy work or automatic ABI repair was added.
The FBC checkout and both compiler executable hashes are unchanged.

The exact tested bytes are installed at C:\fblint\fb_linter.exe. The previous
.036 binary is recoverable at
C:\fblint\backups\fb_linter.exe.pre-2026.10.037-20261003. Installed Windows/Linux
checks have byte-identical CSV to the tested candidate; version, all three
explanations, 522 catalog IDs and the default distance are checked at handoff.

Totals are 28 mapped, 454 partial, 491 deferred, 2,129 not applicable and zero
unreviewed. The unfinished count falls from 948 to 945. The full upstream goal
remains active; these three completed entries are not a claim that the backlog
is almost finished. This batch uses related rule families and affected tests
rather than repeating the full regression runner for every source change.
Frozen inputs, test scopes and installation evidence are retained at
E:\fblint-dispatch-af5649fbeb4444c9a6e6bba9f2607caa\verification-state.json.

## Checkpoint 57: lifecycle call paths and completed override access policy

Ruleset 2026.10.038 is installed at C:\fblint\fb_linter.exe, SHA256
FE901BACE00654C6241E90C23C53FD7032877FD340228839E1C35698AA40763A.
Its 524 registered diagnostic IDs are not 524 completed upstream entries.

FBL-API-016 now completes the useful FreeBASIC adaptation of clang-tidy's
misc-override-with-different-visibility. The check uses actual canonical
override IDs and matching slots, including nonvirtual declarations reusing a
slot. It covers all six access changes, abstract declarations, getter/setter
properties, optional destructors/operators, any/widening/narrowing policy and
qualified base-name regex exclusions. Patterns use case-insensitive POSIX ERE,
with independent size/count/work bounds and explicit ownership. Invalid
configuration fails with exit 2. Macro/nonphysical members have an honest
owning-type or unlocated root anchor, not a fabricated source location.
FreeBASIC has no C++ private/multiple inheritance to reproduce.

The new FBL-LIFE-001/002 family follows the active constructor/destructor type
through compiler-selected helpers and stable object aliases. It selects the
active slot before checking for an Abstract/null implementation. ByRef UDTs,
stable local pointers, inherited helpers and recursion are covered; independent
fields, ByVal copies, neighboring offsets, rebound/escaped pointers and direct
Base calls do not establish that object. Reused nonvirtual slots are not
further-overridable lifecycle advice. Source spelling is not call evidence.

The installed compiler does not emit the newer CFG phase records present in
the checkout. The linter therefore consumes the available ordered N roots,
canonical H branch labels, K branch/offset facts and F/G/U contracts instead.
Unconditional transfers, stable scalar arguments and IIF arms constrain
reachability. Unknown conditions retain both paths. These are bounded may-call
paths, not proof that every branch executes.

Both lifecycle upstream entries remain partial. General mutable points-to
flow, correlated constraints, outer-object arguments through nested lifecycle
callees, indirect call targets and full initializer-phase timing remain open.
Unresolved pre-vptr calls, missing jump-table/indirect control targets and
context/path/work exhaustion report analysis failure, not a clean result.
Neither diagnostic rewrites lifecycle order or the API.

The final bytes passed 32 core and 50 boundary checks: 82 distinct focused
cases. This includes Windows/Linux frontend models, all six encodings as roots
and headers, macro/continued declarations, suppression, profiles, CLI/config
precedence and the 4100-call context-bound fixture. Native Windows execution
observes base/derived values 10/20 in both construction and destruction.
An isolated -exx control terminates with runtime error 7 (null pointer access).
These results do not claim native Linux execution.

Related final-byte suites passed: member contracts 14, contracts 16, dispatch
core 53, copy operations 67 and product CLI. The production metadata reader
passed 42 cases with runtime checks and direct retention assertions for new
node parents, branches, offsets, argument modes and virtual-table IDs.
The full 32-suite runner was not run in this batch.

Canonical .037 source review covered 12 changed FreeBASIC inputs with zero
errors and 127 advisories. Most advice is standalone-include scope, validated
array indexing, source complexity and intentional diagnostic controls. Main
formatting review is bounded and clean; the complete -w all -exx native build
is warning-free. No broad suppressions or dummy work were added.

The previous .037 executable is recoverable at
C:\fblint\backups\fb_linter.exe.pre-2026.10.038-20261003. Both compiler hashes
and the FBC worktree remain unchanged. Frozen inputs, test scopes, unsupported
cases and installation evidence are retained at
E:\fblint-lifecycle-dbab7a8fad7e452a8a65a2da6e077289\verification-state.json.

Totals: 29 mapped, 455 partial, 489 deferred, 2129 not applicable, zero
unreviewed. One partial entry is completed; two deferred entries acquire tested
partial implementations. Unfinished entries fall from 945 to 944, not by the
number of tests. The full upstream implementation goal remains active.

## Checkpoint 58: Boolean policy completion and independent naming checks

Ruleset 2026.10.039 is installed at C:\fblint\fb_linter.exe, SHA256
FFE94A322A84B90E06D2162BDD861EE735AECBECC48C122A0AA95FB3FF347B16.
There are 526 registered diagnostic IDs, not 526 completed upstream entries.

Clippy fn_params_excessive_bools now maps to FBL-API-005. Canonical schema-20
F/G formals cover aliases, Const/ByRef, prototype-only and abstract interfaces,
ordinary methods and constructors. Hidden receivers, descriptors, pointers,
nested callback signatures, actual overrides and foreign/exported interfaces
are excluded. Special-member prototypes without a physical name binding use
an honest owning-type anchor, with overload signatures kept distinct. The
default limit remains three; zero means any Boolean formal. The existing
explicit opt-in is preserved, including under the style profile.

Clippy struct_excessive_bools now maps to FBL-DECL-025. Canonical direct field
ownership replaces the plain top-level/simple-line restriction. Aliases,
initializers, multiple names, methods, nested and included aggregates are
covered. Arrays, pointers, static/inherited fields, unions and explicit packing
are excluded from compiler facts, not guessed syntax. max-boolean-fields
defaults to three; zero means any Boolean field. This remains opt-in design
guidance, not proof that independent flags require a state machine.

The two naming entries remain partial, with separate implementations:

- min_ident_chars uses FBL-NAME-006, not ambiguous I/L/O-name advice. Every
  retained physical declaration is checked against an inclusive 0..128 limit.
  Zero disables it. Case-insensitive semicolon allowances, underscore prefixes,
  foreign interfaces and unchanged inherited names are handled independently.
  Prototype and definition spellings remain separate physical declarations.
- many_single_char_names uses FBL-NAME-007. Actual body formals and direct
  variables contribute distinct case-insensitive letters to canonical lexical
  scopes. Visible ancestors count, while sibling scopes, later declarations,
  constants, temporaries and pure shadowing do not combine. The default limit
  is four. Missing order/closure and bounded-work exhaustion fail analysis.

The naming gaps are real: a QB probe produces five accepted implicit local
symbols with no physical declaration bindings, and neither new rule reports
them. Preprocessor/nonphysical names also remain outside coverage. Those
entries are not marked complete merely because the declared-name fixtures pass.
No compiler source, schema, API, field layout or written identifier is changed.

The final executable passes 87 focused cases: 63 core and 24 boundaries. They
cover Windows/Linux frontend models, six source encodings as roots and included
headers, aliases, defaults, receivers, arrays/pointers, union/packing controls,
abstract/prototype/constructor interfaces, overload anchoring, inherited names,
loop/body scope differences, exact coordinates, config precedence, allowances,
source-local suppression and invalid configuration. Native Windows object
compilation is warning-free; Linux coverage is model coverage, not native Linux
execution. The new runner has core/boundaries sections so a boundary-only
change does not require repeating the encoding matrix.

Related final-byte suites pass: contracts 16, member contracts 14, declaration
policy 35 (declarations section) and product CLI. The production metadata reader
passes 45 cases with runtime checks, including direct alias/union/packing
retention assertions and independent snapshot/retired-identity capacity.
The full 33-suite runner was not executed in this batch. Test-case counts are
not upstream completion counts.

The large proposed-rule runner reached an obsolete explanation assertion
requiring a fixed three-field, top-level-only policy. That test is updated to
require opt-in behavior, the configurable field limit and layout exclusions.
The refreshed full proposed-rule run has now passed against the exact .039
candidate bytes. The prior failing assertion was test metadata, not a product
finding; the successful terminal result is recorded in the evidence file.

Canonical .038 source review covers nine changed FreeBASIC inputs with zero
errors. The eight-input strict include/fixture review records 1303 advisories,
1229 in the existing large comprehensive module. Changed code was reviewed for
caller-scope symbols, compiler-validated indexing, bitmask precedence and scope
complexity. Main formatting review is clean. A separate QB coverage probe has
seven expected legacy/implicit-symbol advisories. No broad suppression or dummy
work is added to production code; the -w all -exx native build is warning-free.

The previous .038 executable remains recoverable at
C:\fblint\backups\fb_linter.exe.pre-2026.10.039-20261003. Audit CSV and generator
dispositions agree for all four entries. Frozen compile inputs, exact test
scopes, installed smoke checks and coverage limits are retained at
E:\fblint-symbol-policy-b519caaa48da4a35bb0cfc8a85c3c331\verification-state.json.

Totals: 31 mapped, 453 partial, 489 deferred, 2129 not applicable and zero
unreviewed. Two existing partial entries are completed, so unfinished entries
fall from 944 to 942. This is measurable progress, but it is still far from
completion. The full upstream implementation goal remains active.

## Checkpoint 59: Implicit/generated naming and configurable binding policy

Ruleset 2026.10.040 is installed at C:\fblint\fb_linter.exe, SHA256
32800C1215C94793281A26950A996B19B9E7C20052F6117C3F818A63B14C4B40.
It has 527 diagnostic IDs. Two upstream entries, not 527, are completed by this
batch. The previous status-only goal turn made no implementation progress.

Clippy many_single_char_names now maps to FBL-NAME-007. Compiler-owned ordered
DECL roots cover implicit QB and expanded variables without physical declaration
bindings. G body-storage identities cover unused macro-generated formal names.
The existing scope, visibility, shadowing and work-bound policies are retained.
Generated bindings use real physical uses or compiler-owned header anchors;
missing source spans are not treated as absent variables. BASIC case folds and
compiler-confirmed macro expansions participate deliberately in this adaptation.

Clippy disallowed_names now maps to the independent FBL-NAME-008. An actual
compiler-confirmed variable or body formal is compared against the configured
exact list. foo;baz;quux is the replaceable default; CLI/config, empty-list
clearing, bounded identifiers, BASIC suffixes, dotted legacy names and case are
tested. Arrays, globals, locals, nested scopes and expanded bindings participate.
Fields, constants, foreign APIs and names in prototypes without body storage
are not variable bindings. This is style/selection advice, not strict-profile
noise or an automatic rename. FreeBASIC has no Rust test attributes; project
selection and narrow source suppression control the policy explicitly.

FBL-NAME-004's existing completed mapping also gains implicit/generated names.
FBL-NAME-005 now groups each physical prototype's canonical formal bindings by
its own procedure header, including prototype-only and abstract declarations,
constructors, descriptor arrays, continuations and different body spellings.
Nested callback parameters and unrelated headers cannot form a pair. Actual
expanded G body names are checked independently. FBL-NAME-006 now includes
canonical implicit/generated items and active macro names; abstract inherited
formal spelling can be recovered from real compiler B declarations.

NAME-005 and NAME-006 remain partial. Macro-only prototype formal names can be
discarded from final T names, have no physical B declaration, and have no G body
storage. The current export cannot recover those spellings. Empty-module
predefined identities are obtained from the same compiler and target/dialect,
not a guessed list of builtins. Eight empty high-threshold controls keep
predefined constants, macros, namespaces and aliases out of source diagnostics.
No compiler source, schema, ABI, API or written identifier is changed.

There are 238 distinct focused cases: 189 core and 49 boundaries. Core passes
on the behavioral candidate SHA256
6A4663BF327AD12E38C19B2BA78017E2F25840DB475E889596AB72E19C981DF9,
covering nine fixtures, two target models, six encodings as roots/headers and
native Windows object compilation. The final build differs only in section
comments and generated empty-probe header comments. Its 27 root/native and 49
boundary checks are repeated successfully. These repeats are not additional
distinct cases. Linux coverage is Windows-hosted frontend-model coverage,
not native Linux execution.

Final-byte related checks pass: method rules 39, contracts 16, naming section
of proposed rules, and product CLI. The production metadata reader passes 51
cases with runtime checks and direct G/Q/physical-reference retention/reset
assertions. A valid implicit-only model need not contain physical declarations.
The full proposed runner stopped at an obsolete explanation assertion; that
assertion is corrected and the shared naming-only section passes. Neither a
fresh full proposed-suite pass nor a full 33-suite pass is claimed here.

The runners now expose focused roots/boundaries and naming sections, preserving
the existing all-suite defaults while avoiding unrelated reruns for local
assertion or documentation changes. This addresses verification churn without
changing what the all-suite runner checks.

Canonical .039 source review covers all changed/new FreeBASIC inputs and owned
probes with zero errors. The initial fourteen-input review has 324 advisories;
rechecks after comments/fixture corrections and metadata-driver changes remain
error-free. Advice concerns standalone caller-scope includes, explicitly
one-based compiler IDs, documented shared cache state, bitmask precedence and
intentional fixtures. Main trailing-whitespace/final-terminator review is
bounded and clean, not a claim of comprehensive semantic self-analysis. The
complete native -w all -exx build is warning-free. No broad suppressions or
dummy work are added to production code.

The previous .039 executable is recoverable at
C:\fblint\backups\fb_linter.exe.pre-2026.10.040-20261003. Both compiler hashes
and the FBC worktree remain unchanged. Frozen 52 compiler inputs, test scopes,
candidate/final byte identities, unsupported coverage and installation evidence
are retained at
E:\fblint-naming-completion-03a6819a375a478894e741cc1013a2fe\verification-state.json.

Totals: 33 mapped, 452 partial, 488 deferred, 2129 not applicable and zero
unreviewed. One partial and one deferred entry are completed. Unfinished
entries fall from 942 to 940. This is still far from the full implementation
goal, which remains active without narrowing its scope.

## Implementation checkpoint 60: independent declaration budgets, 2026-10-03

Ruleset .041 completes three upstream entries, rather than treating three new
diagnostic IDs as three completions. Clippy `too_many_arguments` now maps to
FBL-API-004, Ruff PLR0914 to FBL-DESIGN-001, and Pylint R0914 to the independent
FBL-DESIGN-007. Four argument mappings gain tested coverage but remain partial:
Pylint/Ruff R0913/PLR0913 use new FBL-API-018; R0917/PLR0917 use FBL-API-017.

The implementation follows canonical F/G slots and T declaration ownership,
not physical signature or fixture-name patterns. Fixed parameters count once,
including optional parameters and descriptor arrays. Receivers, ellipses,
nested callback signatures and constrained foreign/override APIs do not count
against interface policies. Prototype-only and abstract APIs, constructors,
included declarations and expansions are included. Overloads sharing an
owning-type anchor or one physical body line retain distinct findings through
their qualified compiler names and caller-ordered signatures.

The existing fixed-parameter policy keeps default 7 and ignores no dummy names.
API-018 independently defaults to 5 filtered arguments; API-017 has its own
positional threshold, also 5. FreeBASIC has no keyword-only formals. The two
counts therefore share slot evidence but not configuration or diagnostics.
`ignored-argument-names` is a bounded case-insensitive POSIX extended pattern,
defaulting to `^(_.*|ignored_|unused_)`; an empty config string or
`--no-ignored-argument-names` removes filtering. It never changes API-004.
The previous audit's claim that Pylint's positional default was 3 is corrected
to 5 from the current [Pylint implementation](https://github.com/pylint-dev/pylint/blob/main/pylint/checkers/design_analysis.py).
Ruff's argument policies are checked against its
[argument](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pylint/rules/too_many_arguments.rs)
and [positional](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pylint/rules/too_many_positional_arguments.rs)
implementations. Clippy's separate policy follows its
[function and trait declaration check](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/functions/too_many_arguments.rs).

DESIGN-001 keeps its independent default 15, counting actual body-local variables
and constants, not formals or locally declared type names. DESIGN-007 defaults
to 15 namespace bindings, including non-ignored actual formals and local
type/enum/typedef names. Unused, implicit, macro-generated, scoped, static,
array and loop declarations are included by canonical identity. Field storage,
module scaffolding, array descriptors and function-result storage are excluded.
Underscore-prefixed locals are not ignored merely because formal parameters
can match the ignored-name policy. The distinction comes from the different
[Ruff local-binding check](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pylint/rules/too_many_locals.rs)
and Pylint procedure namespace count. FreeBASIC lexical binding identities
replace Python namespace entries; this is a language-specific analogue, not
a claim that both languages have identical scope rules.

Macro-only prototype formal names can still be absent from T, B and body G
storage. Filtered policies retain known lower and upper counts. They report
only proven violations, remain quiet only when the upper count is within the
limit, and fail analysis when omitted names prevent a safe decision. These
four upstream argument entries remain partial. No FBC reflection, compiler
source, ABI or producer binary is modified. Model 20 provides the new coverage;
legacy fixed/local consumers remain available for older supported models.

Release SHA256:
`D3C9F09796B14108DCBBFF0B2FF79ADA1D12996BF04ECE5A99D298CB5FA973D0`.
Verification scopes and installation status are recorded in
`E:\fblint-declaration-budgets-25758b32c87f42e39cc05eadde58be1e\verification-state.json`.
The declaration runner contains 104 distinct focused cases: 44 core and 60
boundaries, including native fixture object builds, Windows/Linux frontend
models, six encodings as roots/includes, individual selections, independent
thresholds, ignored names, config/CLI precedence, invalid inputs, implicit
bindings, expansions, missing-reflection failure and same-line overloads.
Linux models on this Windows host are not native Linux execution. Earlier
candidate repeats are not additional distinct cases. Final-byte completion
of these runs, product CLI, the shared legacy argument/local assertions,
method and contract checks is recorded explicitly in the verification ledger.
The production metadata reader passes 51 runtime-checked cases; its retention
logic is unchanged by the later reporting-label revisions.

Canonical source review covers every changed/new FreeBASIC file and the owned
probe, with zero errors. Standalone include-scope unresolved names and explicitly
one-based compiler IDs are contextual advice, not reasons to add dummy globals.
A genuine complexity advisory led to separating ownership counting and display
formatting from the runner; the resulting module has no complexity finding.
Main, legacy consumer and generated catalog layout checks are bounded checks,
not comprehensive semantic self-analysis. The full native -w all -exx build is
warning-free. The all-suite runner now includes this family as its 34th suite;
a complete 34-suite regression pass is not claimed.

Seven inventory rows match their generator overrides without refreshing
unrelated network snapshots. Totals: 36 mapped, 449 partial, 488 deferred,
2129 not applicable and zero unreviewed. Three partial entries are completed;
unfinished entries fall from 940 to 937. The full implementation goal remains
active with all five upstream catalogs in scope.

Installation is held, not completed. During final regression verification,
the installed fbc.exe and fbc64.exe were independently replaced at 20:47:41
local time with 1.20.4-3, semantic schema 27, both SHA256
`6D3BF22EB566801F9F96DFF3E94822C1F69B411CCBEAAF9F31C5472B05A6BF5C`.
This task did not perform that replacement. The declaration 104-case pass,
product CLI, shared legacy budget assertions and 39-case method pass above
are final-byte model-20 proofs completed before that dependency change.
The final-byte contract run subsequently fails its multiple-root case; an
explicit required-semantic rerun proves that all three schema-27 exports are
rejected as model-invalid. The installed linter remains .040, SHA256
`32800C1215C94793281A26950A996B19B9E7C20052F6117C3F818A63B14C4B40`.
The new compiler is not rolled back. The next required step is schema-27
consumer validation and compatibility before installing the .041 work.
Mapped totals describe tested model-20 implementation coverage, not current
schema-27 readiness or an installed release. No final-byte contract-suite
success against the new compiler is claimed.

## Checkpoint 61: schema-27 consumer and declaration-name completion

The installed compiler now emits schema 27. Fblint validates that model with
a native bounded record index and separate source, macro, AST and flow checks,
then uses the shared completed-symbol identity kernel. Existing rule consumers
recognize the audited metadata capability in schemas 20 and 27. New records are
retained and checked, not stripped or relabeled. Python is only an optional
independent regression oracle. No FBC source or compiler binary is changed.

Inspection and real exports show that completed T snapshots preserve macro-only
prototype formal names. K declaration-name also proves an intentionally empty
formal spelling. The consumer now retains that observation separately from its
string value, uses a valid empty-string address for POSIX matching, and preserves
the distinction between unnamed slots and missing reflections. Definition body
variables still take precedence when a prototype spells a formal differently.

Pylint R0913/R0917 and Ruff PLR0913/PLR0917 move from partial to mapped. Their
independent argument and positional policies cover macro prototypes, configured
ignored names and explicit unnamed formals. A controlled genuine model with its
name observations removed still fails analysis at an undecidable threshold.
Older supported models retain that conservative failure behavior. No physical
macro declaration range is invented. The four CSV rows exactly match their
generator overrides; no unrelated catalog refresh is performed.

This moves unfinished entries from 937 to 933: 40 mapped, 445 partial, 488
deferred, 2129 not applicable and zero unreviewed. There are still 530 diagnostic
IDs. Completing four catalog entries does not mean four new linter rules, and
the full five-catalog implementation objective remains active.

The final binary is `6D7684EDCA128A86B4C63CA8B604C935E356928C77B26DA2976538CA0A0A5527`.
All 58 compiled source inputs are frozen in
`E:\fblint-schema27-19f3e3d4a41b449596a9676d3c9dcfad\compile-inputs-final.csv`.
The compiler and linker remain pinned to
`6D3BF22EB566801F9F96DFF3E94822C1F69B411CCBEAAF9F31C5472B05A6BF5C`.

The native reader passes 107 acceptance/rejection cases, with the independent
compiler reader agreeing on every case. The production metadata reader passes
51 runtime-checked cases. The final binary passes 113 declaration-budget cases,
16 contract cases and product CLI tests, plus 35 semantic availability cases
including production-source win32 and Linux front-end builds. Linux models on
Windows are not native Linux execution. A preceding protocol-equivalent binary
passes the 39-case method suite; the final binary's full 35-suite run is underway,
not claimed complete. Verification stages and exact byte scopes are recorded in
the task's verification-state.json.

Canonical source review covers all changed/new FreeBASIC files and owned probes,
with zero errors. Standalone include-scope unresolved names and one-based identity
indexes are contextual advice. Shared state is owned by one root analysis and
released on reset/rejection. Protocol-switch complexity advisories were reviewed;
they are not grounds to omit record families or suppress unknown-data failures.
Native compilation with -w all -exx is warning-free.

The verified .041 binary replaces the old .040 installation at
`C:\fblint\fb_linter.exe`. Recovery bytes are retained outside the linter tree in
`E:\fblint-schema27-19f3e3d4a41b449596a9676d3c9dcfad\fb_linter.previous.exe`.
The installed path accepts the current schema-27 compiler with required semantics.
The previous checkpoint's installation hold is resolved, not silently erased.

## Checkpoint 62: compiler-owned routine nesting and precedence repair

The previous .041 full 35-suite run failed in its first suite: the precedence
fixture expected five FBL-STYLE-006 findings and received none. Required semantic
analysis reproduced rejection of the secondary expression export because it did
not accept schema-27 provenance records. The earlier focused successes remain
valid, but they were not a complete regression pass. The previous verification
ledger now records that failure instead of an indefinitely running suite.

Schema 27 supplies the same expression ranges and completed operator values in
the full model as in the expression-only export. A direct comparison of all 62
fixture expressions confirms that projection. The precedence consumer now
indexes those facts from the already validated full model. It neither strips
unknown records nor starts a redundant compiler process. Older supported
transports retain the independent export and its checked failure behavior.

FBL114 now measures routine-relative structured depth using accepted schema-27
BLK parent links, rather than another source parser. If, For, Do, While, Select,
With and Scope add a level. ElseIf and Case siblings do not. Namespace, type,
procedure and assembly wrappers do not inflate the depth. Selected preprocessing,
expanded bodies and entire expanded routines, constructors, methods, included
routines, colon statements, continuations and multi-counter Next are covered.
Zero retains the existing disabled-by-default policy. This is not a CFG,
reachability, McCabe or cognitive-complexity metric.

One finding per routine reports the actual maximum at its first threshold
crossing. Nonphysical blocks follow validated macro-origin links to the nearest
physical invocation. When those links are absent, proven depth is retained with
an explicit unlocated report instead of invented source coordinates. A bounded
single pass uses root-owned BLK scratch fields, resets them before use, and
rejects block-budget exhaustion as an analysis failure. Raw records and symbol
identities remain unchanged. Older transports keep conservative source tracking.

[Pylint R1702](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/too-many-nested-blocks.html),
its [legacy R0101 alias](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/old-too-many-nested-blocks.html)
and [Ruff PLR1702](https://docs.astral.sh/ruff/rules/too-many-nested-blocks/)
move from partial to mapped for the useful FreeBASIC routine-nesting policy.
Threshold defaults are a project policy, not a promise to reproduce foreign
language configuration. [Clippy excessive_nesting](https://rust-lang.github.io/rust-clippy/stable/index.html#excessive_nesting)
stays partial because its item/module nesting scope extends beyond routine
control blocks. These are three completed inventory entries, not three new
diagnostic IDs. Four CSV rows match their final generator overrides without a
network refresh. Totals are 43 mapped, 442 partial, 488 deferred, 2129 not
applicable and zero unreviewed; unfinished entries fall from 933 to 930.

The final installed binary is ruleset 2026.10.042, SHA256
`CAF6B3CBBEF0A79A908C68425070975D9F6B357EBA8893FE2EA62DEFE26B7D88`.
All 59 production source inputs and the changed fixture/runner inputs are frozen
under `E:\fblint-precedence-7024184e9fe1419c91d0c58cc7f370d4`.
The native -w all -exx build is warning-free. The final bytes pass 33 construct
and precedence cases, including six root/include encodings, Windows/Linux
models, thresholds and boundary negatives, configuration/CLI precedence,
suppression, multiple-root isolation, missing macro sites and native fixture
compilation/execution. They also pass all 37 semantic-availability cases,
including production-source win32 and Linux front-end builds and a one-request
assertion for schema-27 precedence. Linux coverage here is not native execution.
The earlier candidate's 30-case pass is not an additional 30 distinct cases.

Installed-linter review covers all seven changed/new FreeBASIC source files,
with zero errors. The three production files receive bounded source checks,
not comprehensive semantic self-analysis. Include-only unresolved names are
parent-scope advice; no dummy globals are added. New multiple-initializer
readability findings were fixed. The long rule-description string follows the
existing catalog layout; deliberate fixture constants and an empty damaged
transport branch remain necessary counterexamples. The full 36-suite run is
underway against the frozen candidate and is not claimed complete.

An independently running Haiku corpus lint process initially locked
C:\fblint\fb_linter.exe. Once it finished normally, the verified .042 bytes
replaced that executable without terminating the other process. The verified
.041 recovery copy is retained in this pass's fb_linter.previous.exe. Installed
byte identity matches the tested final binary. The installed
FBC compiler/linker hash remains
`6D3BF22EB566801F9F96DFF3E94822C1F69B411CCBEAAF9F31C5472B05A6BF5C`.
No FBC source or compiler binary is changed by this pass, and concurrent Haiku
working-tree edits are left untouched. The full five-catalog goal remains active.

## Checkpoint 63: routine statements, explicit returns and scoped compiler queries

The .042 full 36-suite run is no longer pending. Its first 33 suites passed;
symbol_policy then failed because the predefined-name query still used the
schema-20 validator against schema 27. The remaining two suites did not run in
that invocation. The successful prefix is evidence for those .042 bytes, not a
claim that all current suites passed. The isolated .043 statement batch is
integrated and installed as .044 with the required naming repairs.

FBL-DESIGN-005 now counts accepted compiler RETURN dispatches using the effective
GOSUB option, and classifies EXIT by its resolved branch target. Routine returns
and procedure exits count once. Loop exits, GOSUB returns, END and implicit
fallthrough do not. Written unreachable transfers still count. This replaces
physical-line tracking for the current model, including expanded and selected
source, included routines and special method bodies. Six remains the default;
zero means any explicit return. Older supported transports retain limited source
tracking, not an equivalent compiler-owned metric.

New FBL-DESIGN-008 counts accepted routine-body statements using ST/STE dispatches
and BLK/BEND ownership. Declarations, operations, control headers, Case/ElseIf
clauses and written transfers count once. Closers, labels, Else separators,
aggregate members and assembly instructions do not. Assembly blocks count once.
These are documented FreeBASIC weights, not copies of the foreign Python formula.
The default limit is 50; zero disables the rule. Style or explicit selection
enables it. The CLI, configuration, settings, help, rule index and example
configuration all expose max-statements.

The shared pass is bounded and root-owned. Missing required keyword identities,
effective options or procedure-exit targets fail analysis. Statement-only
selection does not depend on return-only reflections. Expanded routine findings
use actual macro invocation provenance where present; otherwise proven counts
remain explicitly unlocated. Neither diagnostic claims control-flow,
reachability or cognitive-complexity analysis. See ROUTINE-METRICS.md.

[Pylint R0911](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/too-many-return-statements.html)
and [Ruff PLR0911](https://docs.astral.sh/ruff/rules/too-many-return-statements/)
move from partial to mapped. [Pylint R0915](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/too-many-statements.html)
and [Ruff PLR0915](https://docs.astral.sh/ruff/rules/too-many-statements/) move from
deferred to mapped. Four catalog entries share two diagnostics, one of which
already existed. The four CSV rows exactly match their evaluated generator
overrides, without a network refresh. Totals are 47 mapped, 440 partial, 486
deferred, 2129 not applicable and zero unreviewed. Unfinished entries fall from
930 to 926; the full five-catalog objective remains active.

The secondary predefined-name query now uses full validation for its actual
schema. A scoped snapshot transfers managed strings and preserves every root
record, hash/tag/alias chain, derived counter and source-stack field. The root is
restored after acceptance and rejection, without reloading away derived facts.
Producer, target, dialect and query-path checks remain mandatory. Completed
parameter-name observations also provide a conservative canonical-name fallback.
No compiler parsing is copied into this consumer.

Naming verification exposed an additional existing omission: underscore/digit
names in includes and UTF-16 roots were not consistently checked. Compiler
bindings now own those physical reports when contracts are available. The old
root style path remains a fallback, avoiding duplicate reports. The test runner
can select individual fixtures for a focused reproduction without weakening its
default complete run. These repairs do not promote any additional inventory row.

The installed release is ruleset 2026.10.044, SHA256
`C67E29C4BF679DED077D5C6B49B53E61B4CE51E974367833202488AC90B94DAF`.
Its warning-free native build uses -w all -exx. All 60 production source inputs
are frozen in compile-inputs-release.csv under
`E:\fblint-completed-names-8cc06048213b44a59969af1a5eb4722f`.
Recovery .042 bytes are retained there as fb_linter.previous.exe.

The .044 candidate passes 59 statement/return cases, all 113 declaration-budget
cases and all 33 nesting/precedence cases. The final naming-only repair leaves
those metric implementations unchanged. Exact release bytes repeat the eleven
return/statement integration cases and pass 42 implicit/expanded-name root/include
encoding cases, 49 naming-policy boundary cases, the product CLI suite and two
runtime-checked scoped-query target cases. The scoped-query harness compares every
retained field after repeated accepted and rejected queries and budget exhaustion.
The installed path is checked with mixed naming and metric selection, exercising
the secondary query before metric analysis.

Fifteen changed/new FreeBASIC files receive installed-linter source-only review
with zero errors. This is bounded source review, not comprehensive semantic
self-analysis of the linter. Existing rule-table pattern warnings, parent-include
context and deliberate fixture findings remain reviewed advice. Native modern and
QB fixtures execute; Linux and Naked transfers are compiler front-end coverage
only. test_all.ps1 now includes 38 suites, but a new complete 38-suite success is
not claimed. Exact verification scopes and prior failures are retained in this
pass's verification-state.json.

The installed FBC and linker remain pinned to
`6D3BF22EB566801F9F96DFF3E94822C1F69B411CCBEAAF9F31C5472B05A6BF5C`.
This pass changes neither FBC source nor compiler binaries, and leaves concurrent
Haiku working-tree changes untouched.

## Checkpoint 64: compiler-owned routine branch arms

New FBL-DESIGN-009 implements the FreeBASIC routine branch-size policy from
accepted schema-27 constructs, statement dispatches, language keyword identities
and source-owned root nodes. Each If, ElseIf and Else arm, each Case clause and
each For, Do and While loop counts once. Select is a container, not another
branch; several alternatives or a range in one Case still form one clause.
Short-circuit expressions, labels, Goto, assembly instructions and lowered
compiler helper/destructor loops do not add branches. Written unreachable arms
still count. This is not CFG or cognitive complexity.

Inline ELSE has no separate ST dispatch. Its evidence is the accepted IF
boundary and the ordered THEN scope-end followed by the parser's skip-ELSE
transfer. Cleanup runs before that scope marker and cannot imitate ELSE. IF
GOTO and QB/fblite numeric THEN/ELSE forms preserve their different ownership.
The collector uses no physical-source approximation. It requires actual
procedure phases and necessary scope/transfer ownership; missing facts and
bounded work exhaustion fail analysis. Missing macro provenance preserves the
proven count with an explicitly unlocated report.

The default branch limit is 12; zero reports any branch. Style or explicit
selection enables the rule. CLI, configuration, settings, help, example
configuration and the 532-ID rule catalog expose max-branches. FreeBASIC Else
plus nested If counts two written arms, unlike Python's elif normalization;
Python exception and loop-else syntax is not imported. ROUTINE-METRICS.md records
the exact FreeBASIC weights and supported-model requirements.

[Pylint R0912](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/too-many-branches.html)
and [Ruff PLR0912](https://docs.astral.sh/ruff/rules/too-many-branches/) move from
deferred to mapped. Two upstream entries share one new diagnostic. The two CSV
rows match their final generator overrides without a network/catalog refresh.
Totals are 49 mapped, 440 partial, 484 deferred, 2129 not applicable and zero
unreviewed. Unfinished entries fall from 926 to 924; the full goal remains active.

Exact installed release bytes are ruleset 2026.10.045, SHA256
`EE6CD040BEC624CA4C765766E402BB791F4E2B9A59E5FCA51451E09FC69A2B51`.
The warning-free native build uses -w all -exx. All 62 production source inputs
are frozen in compile-inputs-release.csv and the src archive under
`E:\fblint-branches-61c640978228444ea1ad72796ac40114`.
The verified .044 recovery executable is retained there as fb_linter.previous.exe.

The final release passes all 64 focused branch cases: exact routine-header
counts, six root/include encodings, Windows/Linux selected preprocessing,
thresholds and default boundaries, methods and special bodies, expansions,
continued/empty/nested arms, folded conditions, destructor cleanup, numeric-label
dialects, independent roots, configuration/CLI precedence, suppression and
missing keyword/ownership/site controls. A runtime-checked production-reader
harness proves repeat counts, existing-alias preservation and rejection before
traversal when statement or node budgets are exceeded. Modern and QB fixtures
compile and execute natively. High-level Naked transfers and Linux target cases
are front-end coverage, not native Linux execution.

Corruption tests caught two consumer omissions before installation. Deleting one
inline GOTO owner could make an ELSE scope look like THEN; deleting only IF
GOTO's skip-ELSE owner could leave an observed THEN jump but lose the ELSE count.
Both now fail analysis, including individual-owner controls rather than relying
on a different damaged IF to trigger failure. Earlier candidates and their
reproductions remain archived, not represented as final-release passes. An early
runner failure was a test configuration-section mistake and is also retained.

Exact release bytes additionally pass eleven return/statement integration cases
and the product CLI suite. Mixed selection with the actual NAM-006 secondary
compiler query preserves all four return, 32 statement and 32 branch reports.
The installed executable repeats that mixed-query check. Production linter
front-end builds succeed for win32 and Linux. test_all.ps1 now lists 39 suites;
a new complete 39-suite success is not claimed.

Ten changed/new FreeBASIC files receive installed-.044 bounded source-only review
with zero errors and 79 reviewed advisories. Include-only unresolved parent
bindings are not repaired with dummy globals. Deliberate empty, constant,
unreachable and numeric-label fixtures remain necessary counterexamples; prior
main-file size and rule-pattern advice is outside this change. This review is
not comprehensive compiler-grade semantic self-analysis. The verification ledger
and source-review summary record those limits explicitly.

Installed FBC and linker hashes remain
`6D3BF22EB566801F9F96DFF3E94822C1F69B411CCBEAAF9F31C5472B05A6BF5C`.
No FBC source or compiler binary is changed. The pre-existing Haiku working-tree
changes are untouched. This checkpoint closes two inventory entries, not the
remaining five-catalog implementation goal.

## Checkpoint 65: compiler-owned empty control bodies

Ruleset .046 upgrades five existing diagnostics: FBL-CF-008/009, FBL-CASE-010
and FBL-LOOP-012/013. A bounded native collector uses accepted ST/STE and
BLK/BEND ownership, actual language keyword identities, ordered inline scopes
and resolved transfers. It replaces the physical-line empty-body trackers for
authoritative schema-27 models. Older supported transports retain their limited
source checks. EMPTY-BODY-CHECKS.md records the precise content policy.

Inline, continued, expanded and included IF/ELSEIF/ELSE, normal and As Const
CASE, DO/WHILE and scalar/pointer/overloaded FOR bodies are covered. QB/fblite
numeric transfers remain content. Labels and compile-only declarations do not
fill bodies; accepted storage declarations, assignments, calls and assembly
instructions do. Nested executable headers count in their parent body. Header
effects and generated cleanup/helper loops do not fill their own source body.
The warnings do not recommend deletion or claim runtime nontermination.

Ten partial entries move to mapped: Clippy needless_else, needless_ifs and
empty_loop; Ruff RUF047; and Rubberduck's six empty control-block inspections.
RUF047's old FBL-CF-010 mapping was incorrect and is replaced by FBL-CF-009.
The ten CSV rows match the generator's tested overrides; all other snapshot
fields are unchanged and no catalog refresh is performed. Totals are 59 mapped,
430 partial, 484 deferred, 2129 not applicable and zero unreviewed. Unfinished
entries fall from 924 to 914. No new diagnostic ID is added; the goal stays open.

Release bytes are SHA256
`CF2FC99773691846C478EA08669C4F284C4AAB19BD7567F196BEE60F11CF3D39`.
The warning-free native build uses -w all -exx. All 64 production inputs and
the .045 recovery binary are frozen under
`E:\fblint-empty-bodies-289effee9e8f4de9bd4b214aebf9c238`.

Exact release bytes pass all 40 focused cases in the source (28) and ownership
(12) sections. They cover six root/include encodings, Windows/Linux selected
preprocessing, modern/QB/fblite grammar, exact sites, independent roots, rule
selection, ignore, suppression and missing keyword/owner/target/site controls.
The native production-reader harness proves repeatability, alias preservation
and pre-traversal rejection of statement, block, node and relation budgets.
Modern, QB and iterator fixtures compile and execute natively. Linux tests are
front-end coverage, not native Linux execution.

Product CLI and eleven return/statement integration cases pass. Four mixed
checks preserve all four return, 32 statement and 32 branch reports on Windows
and Linux with the actual predefined-name secondary query and new body checks
enabled. Production front-end builds succeed for win32 and Linux. test_all.ps1
now lists 40 suites; a complete 40-suite pass is not claimed.

Ten changed/new FreeBASIC files receive bounded installed-.045 source-only
review with seven selected general source checks and zero findings. The final
reader and iterator fixture changes repeat that review. This is not full strict
or compiler-grade semantic self-analysis. Earlier consumer and test-runner
failures remain recorded in the verification ledger rather than counted as
passing release tests. A native fixture exposed an installed-FBC inline-array
cleanup defect, reproduced without the linter; that parsing counterexample is
retained separately from the passing runtime assertions.

Installed compiler/linker hashes remain
`6D3BF22EB566801F9F96DFF3E94822C1F69B411CCBEAAF9F31C5472B05A6BF5C`.
No FBC source or binary changes, and no mutation of the concurrent Haiku work,
are part of this pass.

## Checkpoint 66: compiler-owned control transfers, 2026.10.047

FBL-CF-010/011 now use accepted statement/scope ownership and resolved
procedure flow rather than adjacent physical lines. Nested and inline tails,
ELSEIF prefixes, loop targets, CASE dispatch, expanded/continued statements,
program END and cleanup are covered. GAS constant-case sequences use their
actual typed bounds/jump/table identities; unknown transfers stay unknown.
CONTROL-TRANSFER-CHECKS.md describes the boundaries and reanalysis requirement.

Thirteen partial entries move to mapped: the nine alternative-after-transfer
entries and clang-tidy readability-redundant-control-flow, Clippy needless_return,
Pylint R1711 and Ruff PLR1711. Clippy needless_continue remains partial because
its separate ELSE-inversion restructuring is not implemented. Totals are
72 mapped, 417 partial, 484 deferred, 2129 not applicable and zero unreviewed.
Unfinished entries fall from 914 to 901. The broad implementation goal remains
open; completing the catalog is not claimed.

Installed release SHA256 is
`355F460EA5C3216BDEBCDDC9CC6CF4E3758DA53CFB481C605E0513A7DD4B25D9`.
The native -w all -exx build is warning-free. Source, recovery binary, exact
test artifacts and verification state are retained under
`E:\fblint-controls-06f8e0c195954728962c0a9fc563b484`.
The source section passes 22 cases and the receipt section passes 22 cases
on these exact bytes, including Windows/Linux, six encodings,
win32/win64/Linux graph replay, malformed receipts, repeatability, bounds and
native cleanup equivalence. Product CLI passes; Linux and win32 production
front ends pass. The installed smoke checks require 45 findings across two
accepted roots for each target. test_all.ps1 contains 41 suites; a complete
41-suite pass is not claimed. The receipt section also drops an interior CASE's
J and CE records together, renumbers surviving pairs, and requires source CASE
closure to reject that false no-fallthrough graph.

Nine changed/new FreeBASIC files pass the installed-.046 source-only review
with seven selected general checks; the final capacity guards repeat that
review. Full strict source-only review of the three new fixture/reader files
has no errors and two intentional fixture warnings: shared destruction-counter
instrumentation and an opaque ASM control. This is not semantic self-analysis.
The inventory generator also receives escaped apostrophes in twelve preexisting
PowerShell string-literal lines so the reviewed overrides can be parsed; no
upstream catalog refresh or unrelated CSV metadata change is part of this pass.
FBC sources and installed compiler binaries are unchanged by this work.

## Checkpoint 67: compiler-owned reachability, 2026.10.048

FBL610/FBL-CF-001 now use independent observed procedure entries and the
compiler's source-owned runtime roots instead of adjacent logical statements
when schema 27 is available. Nested IF/CASE termination, resolved GOTO/labels,
loop transfers, END, expansions, includes and selected preprocessing are
covered. FBL-LOOP-007 now proves re-entry of the actual iteration-body scope,
including pointer/overloaded counters, multi-counter NEXT and multi-level
transfers. Its source-only first-statement heuristic is removed.

Observed direct local no-return procedures propagate to a fixed point through
guaranteed EV evaluation edges, including nested arguments, call targets and
destruction. Conditional calls, virtual dispatch, unknown external/callback
targets and recursion alone do not invent contracts. Every routine is an
independent entry; unused routines and compile-only declarations are not dead
execution. Unknown flow stays unknown. The Linux-selected QB test exposed
GCC's setjmp/longjmp GOSUB lowering; source-owned GOSUB/ON/RESUME now invalidate
dead-code, loop and local no-return proofs on both backends. Missing required
receipts or exhausted budgets fail before publishing findings.

Pylint W0101 and Clippy never_loop move to mapped. These are two completed
upstream entries, not 51 new diagnostics. No diagnostic ID is added. Totals
are 74 mapped, 416 partial, 483 deferred, 2129 not applicable and zero
unreviewed. The two CSV rows match the generator overrides; all unrelated
snapshot metadata is preserved. Unfinished entries fall from 901 to 899.
The broad implementation goal remains active.

Installed .048 release SHA256 is
`59325A2399E1F049A088DF0347E9FB5F96C63005189BB093F39F4EEB7A9E68DD`.
The warning-free native -w all -exx build, all 68 frozen production inputs,
the .047 recovery binary and verification evidence are retained under
`E:\fblint-reachability-8b11cc78014848b899cdad6521463765`.
REACHABILITY-CHECKS.md describes the evidence and conservative boundaries.

Exact release bytes pass 51 focused cases: source 25, receipt 20, evaluation
3 and loop 3. These include six encodings, Windows/Linux exact sites,
win32/win64/Linux model replay, repeated production-reader queries, four
budget controls, missing edges/owners/keyword identities, selection, ignore,
suppression, independent roots, includes and native runtime-checked fixtures.
The main and evaluation fixtures intentionally leave results unset in bodies
that terminate with END; the recursion negative also elicits GCC's recursion
warning. These fixtures are not rewritten to hide the conditions under test.

The exact release also passes all 36 logical-statement integration cases and
the product CLI suite. Installed smoke checks accept four roots per target
with 51 Windows and 49 Linux-selected findings and no analysis errors.
Linux and Win32 production front ends pass. Earlier
pre-fix bytes pass all 44 control-transfer cases; that is separate evidence,
not an exact-release 42-suite claim. test_all.ps1 now contains 42 suites;
a complete 42-suite pass and native Linux execution are not claimed.

Nine changed/new FreeBASIC files pass the installed-.047 source-only review
with seven general checks and zero findings. The final two core includes,
reader and additional loop fixture receive full strict source-only review:
zero errors, 19 contextual warnings. The core warnings are sentinel-array
bounds and standalone-include references supplied by the production parent;
the fixture warnings concern intentionally unused counters and the retired
.047 first-statement loop heuristic. An earlier strict review corrected mixed
initialized declarations. This is not semantic self-analysis.

The installed .048 repeats strict source-only review of those final four
files with zero errors and 18 contextual warnings. Its removed source-only
loop guess no longer emits the nineteenth .047 warning.

The first optional-semantic test expected status output without requesting it;
the test now uses --show-semantic without --require-semantic. The actual
Linux GOSUB failure, pre-fix results and preinstallation smoke against .047
are retained as failures, not relabeled passing release checks. Installation
uses a recoverable same-volume replacement and does not stop other analyses.
Installed FBC/fbc64 hashes remain
`6D3BF22EB566801F9F96DFF3E94822C1F69B411CCBEAAF9F31C5472B05A6BF5C`.
No FBC source/binary mutation or concurrent Haiku change is part of this pass.

## Checkpoint 68: shared compiler-owned Boolean family, 2026.10.049

FBL-DESIGN-002 now counts recursive owned IF/ELSEIF clauses instead of flat
physical-line chains. Groups, continuations, headers, selected preprocessing,
normalized eager Boolean chains and integer truth-tested short-circuit chains
are covered. Calls, NOT, casts, comparisons, integer masks and overloads are
atoms. The opt-in policy, configurable default five and older transport
fallback are retained.

FBL-BOOL-027 now follows EX operands and compiler C values, including folded
operators whose E record no longer carries an operator kind. Numeric,
byte-string, wide-string, assignment, return, argument and nested comparison
roles share this query. FBL-BOOL-007 uses complete owned IF/ELSEIF tests, while
its physical IIf role consumer remains partial. FBL-NUM-007 now follows typed
groups, NOT, integral comparisons and safe logical compounds. Calls on the
right, dereferences, indices, runtime floating-point/string operations and
trapping arithmetic remain unknown; a left call remains evaluated. No purity
contract or automatic rewrite is invented.

Missing macro operand graphs are recovered with the same installed compiler's
preprocessed input. The requested input/producer, parsed statement sequence
and complete typed pre-load frame must match before the secondary operands are
used. Original sites and aliases are retained. FBC -pp must be exclusive of
-r, and a Unicode root's BOM mode must be restored before replay. Mixed include
encodings or non-ASCII data that the producer cannot reproduce still cause
explicit proof failure, not a clean run or changed semantics. Budgets and
missing required types, owners, keywords or operands reject this family before
publication. BOOLEAN-CHECKS.md records the architecture and remaining limits.

Pylint R0916/R0133 and Ruff PLR0916/PLR0133 move to mapped. These are four
catalog entries sharing two existing checks, not four new diagnostic IDs.
Clippy needless_bitwise_bool and Pylint R1727/W0125 receive updated partial
scope; their Rust operand-shape and remaining IIf/simplification behavior are
not relabeled complete. Only seven CSV rows change, and the generator overrides
match them. All snapshot/source metadata is preserved; no catalog refresh is
part of this pass. Totals are 78 mapped, 412 partial, 483 deferred, 2129 not
applicable and zero unreviewed. Unfinished entries fall from 899 to 895. The
broad implementation goal remains active.

Release SHA256 is
`9AFD4C70839C2F67D80A47D1F7E70629FD1FDCA24AC9A011FC0A788E2CCF9D6A`.
The warning-free -w all -exx native build, 71 frozen production inputs, .048
recovery binary and test evidence are retained under
`E:\fblint-conditions-ec8e6f8921094e0b90a57e9e7fa227d0`.
Linux and Win32 production front ends pass; native Linux execution is not
claimed. The product CLI suite passes after updating its old flat-chain help
expectation. Exact release bytes pass 41 focused Boolean cases (12 encoding,
11 selection/threshold/native, 13 receipt and five suppression/legacy cases),
35 constant-expression cases and all 36 logical integration cases. The twelve
encoding assertions completed before a later source-runner selection assertion
failed: that test accidentally prepended the additive family --select. The
fixed selection section passes separately. No whole source-runner pass is
claimed for that failed invocation. test_all.ps1 now contains 43 suites; a
complete 43-suite pass is not claimed.

The .049 binary is installed with a verified recoverable same-volume
replacement. The retained .048 in-use image is
`C:\Users\admin\AppData\Local\Temp\fblint-install-3e59f6b266da4c20a9e55af1c3d4fd94\fb_linter.048.in-use.exe`.
Installation does not terminate another analysis. Installed Windows/Linux
smokes accept two roots each, with 40/39 expected findings and zero analysis
errors. The exact artifact and scope ledger is verification-state.json.

The installed .048 source-only review covers all 14 changed FreeBASIC files
with seven general checks: zero errors/findings. Final review of the eight new
core/fixture/reader files repeats that result. Full strict review of those
eight files has zero errors and 23 contextual warnings. The review corrected
six mixed initialized declarations, added a header guard and protected macro
parameters. Remaining warnings are production-parent declarations unavailable
to standalone includes, the shared policy orchestrator's branch count, a
constant 16 MiB multiplication that fits 32 bits, and an intentionally constant
test fixture. No semantic self-analysis is claimed.

Failed attempts remain recorded: a macro-only condition with no E records;
the mixed -pp/-r output experiment; folded comparison identity initially
mistaken for missing built-in identity; BOM-dependent wide literal types;
missing leaf OWN accepted before the ordering check; and an uninitialized
header-suppression array used before the old physical pass. Legacy expectations
now include two genuine macro findings, nested Boolean groups, and the safe
LHS-call/global-load cases. The continuation suppression fixture also needs
its directive at the reported first line, not the second physical line.

Installed FBC/fbc64 hashes remain
`6D3BF22EB566801F9F96DFF3E94822C1F69B411CCBEAAF9F31C5472B05A6BF5C`.
FBC was neither changed nor rebuilt. Concurrent Haiku work and other active
analyses are untouched.

## Checkpoint 69: independent compiler-owned comparisons, 2026.10.050

Two new opt-in checks share the existing schema-27 operand graph:
FBL-BOOL-028 implements constant-right comparison style, and FBL-BOOL-029
implements explicit integer-truth conversion style. Pylint C2201 and Ruff
SIM300 map to the first; Pylint C1805 maps to the second. These three entries
move from deferred to mapped. The counts are now 81 mapped, 412 partial,
480 deferred and 2,129 not applicable: 892 entries remain unfinished.
This is three catalog mappings backed by two diagnostics, not three new rules.

FBL-BOOL-014 now uses actual parser operands and exact Boolean C values for
compound values, calls, casts, continuations, included bodies and proved
expansions. Its four related catalog entries remain partial because disabled
multiline/custom assertions and broader transformations are not implemented.
The C2001 renamed-alias note is corrected. Only eight inventory rows change;
other source snapshots, IDs and review decisions are preserved. The generator
has matching refresh overrides, but no wholesale catalog download is performed.

EX keeps original operand order when FBC moves constants and reverses an
operator in the final AST. Numeric zero is an exact compiler value, not an
initializer guess. Runtime calls and indexed integer values keep one
evaluation; Boolean, floating, pointer, string and overloaded zero comparisons
stay quiet. Numeric names such as True are not Boolean type evidence.
The policies, primary upstream references and limits are documented in
[COMPARISON-CHECKS.md](COMPARISON-CHECKS.md).

Value and type preservation are separate requirements. CBool returns Boolean,
while ordinary integer comparisons return Integer. The new zero advice casts
back to the original Integer result; QB needs __CBool and an exact TYPEOF-based
cast because QB CInt returns Short. The Boolean comparison consumer checks the
operand and complete-result types independently; normalized Integer results
are not automatically converted to Boolean. Native FB overload/arithmetic and
FB/QB value, width and evaluation-count fixtures exercise these distinctions.

Physical built-in comparison O records now require exact EX operator receipts.
This avoids demanding a nonexistent second receipt for valid call argument
wrappers and catches missing operands even after folding clears the opcode.
Needed numeric/Boolean C receipts and the actual model Q dialect are checked.
The older constant pass's dialect cache is not evidence when that pass was
disabled by rule selection. Missing needed EX/NT/C/OWN/Q receipts fail before
this family publishes staged findings. Operator count, receipt text and hash
lookup work have separate bounded failure paths.

The release evidence is retained under
`E:\fblint-comparisons-164c36fd04f54fb5b899eecc3b887df4`.
The exact production input set is 72 frozen files in src-release with hashes
in compile-inputs-release.csv. The final executable, test outcomes, install
recovery copy and verification-input hashes are recorded in
verification-state.json. Earlier candidates and failed test outcomes remain
separate; their passing checks are not substituted for release verification.
test_all.ps1 now contains 44 suites. No full 44-suite pass or native Linux
execution is claimed.

The warning-free -w all -exx native build and the Linux/Win32 production
front ends pass. The exact .050 release bytes pass all 32 comparison cases,
42 Boolean cases, 35 constant-expression cases and 36 logical cases: 145
focused/integration cases. The recurring-rule suite also passes with 105
exact findings and safe cases accepted; the product CLI suite passes.
The release SHA256 is
`4F685C618BF16ADE1ED7FF4F469AF9CBAD2493F21FADB8EF0EF56C43293FAF8F`.

The release is installed in C:\fblint\fb_linter.exe by a verified same-volume
replacement. The .049 image is retained both as fb_linter.previous.exe in
the evidence directory and as
`C:\Users\admin\AppData\Local\Temp\fblint-install-dd7f67ca8f9e4c05b9665ca1b051df35\fb_linter.049.in-use.exe`.
No other analysis process is stopped.

Installed Windows and Linux semantic smokes each accept one root and report
37 expected findings, zero errors and zero operational errors. The source
and verification manifests retain 72 production and 722 verification inputs.

Source review uses the installed .049 executable. All 16 changed FreeBASIC
files, including three investigation probes, pass seven general checks with
zero errors/findings. Strict review records contextual warnings rather than
rewriting intentional regression fixtures or unrelated existing functions.
Those include deliberate negative fixtures, SDK include cycles, existing long
routines, the inherited Boolean orchestrator's complexity, bounded 16 MiB
constants, test counters, and old QB TYPEOF/source-declaration approximations.
The final standalone comparison-header review has one parent-supplied symbol
warning; the production build resolves it normally. No semantic self-analysis
is claimed.

FBC is neither edited nor rebuilt by this batch. Installed compiler identity
is checked before and after verification, and unrelated concurrent compiler
and Haiku changes are left intact. The previous .049 image is retained,
and installation does not terminate another running analysis. The broad
implementation goal remains active with 892 unfinished upstream entries.

## Checkpoint 70: independent compiler-owned Boolean algebra, 2026.10.051

FBL-BOOL-020, FBL-BOOL-021 and FBL-BOOL-023 now consume schema-27 parser
operands instead of matching a small set of physical-line shapes. Three
independent opt-in diagnostics are added: double built-in Not (030), paired
Boolean negations (031), and negated ordered floating comparisons (032).
The last policy corrects the previous Clippy partial-order mapping: warning
about NaN ordering is not the same proposition as suggesting an integer
comparison inverse. All six checks require explicit selection.

Pylint C0117, Ruff SIM201/SIM202/SIM208/SIM222/SIM223 and Clippy
neg_cmp_op_on_partial_ord move to mapped. Exactly 15 related inventory rows
receive reviewed coverage updates; source snapshot fields and unrelated
decisions are preserved. Matching generator refresh overrides are retained
without downloading or reclassifying the whole catalog. Totals are 88 mapped,
406 partial, 479 deferred and 2,129 not applicable, with zero unreviewed.
Unfinished coverage falls from 892 to 885. These are seven catalog mappings
backed by three new diagnostics and three improved policies, not seven new
diagnostics. General minimization, absorption and arbitrary expression
equivalence/purity/alias proofs remain partial.

Actual EX operands preserve written operator order after compiler folding.
Constants use exact C values; NT controls numeric conversion and complete
result types; OWN/ST and the accepted Q dialect control ownership and advice.
Modern Byte/Short promotion must be retained, while QB can suppress it.
Floating Not requires its integer conversion. Scalar short-circuit truth
cannot simply return an unnormalized integer or floating value. Pointer truth
uses a full-width null comparison because CBool(pointer) is not accepted.
Constant outcomes retain necessary calls and result types, and both-constant
folded operations are checked. Eager and short-circuit operators stay distinct.
Overloaded operators and ordered floating inverses are not guessed.

Physical Not and logical O records now require exact EX operator receipts,
in addition to comparison receipts. Needed EX/NT/C/OWN/Q omissions fail
analysis before this family publishes its staged findings. Operator/statement
counts, receipt text, receipt lookups and grouping/atom traversals each retain
explicit bounded failure paths. Continuations, included bodies and proved
typed preprocessing replay use actual operator or original invocation sites.
Older supported transports retain their limited recovery for the existing
rules, not invented support for new diagnostics. The policies, primary
upstream definitions and limits are in
[BOOLEAN-ALGEBRA-CHECKS.md](BOOLEAN-ALGEBRA-CHECKS.md).

The frozen release and evidence are retained under
`E:\fblint-negations-b9d32b012bc446e2bb2f3b4cf774b1f9`.
Its exact production set is 73 files in src-release with hashes in
compile-inputs-release.csv. Release SHA256 is
`21CF513584DE8FD50BD71E49F3C10264525357DF0940EE23AD6EA2880BEA52D5`.
The warning-free -w all -exx native build and Linux/Win32 production front
ends pass. Windows-hosted Linux models are not native Linux execution.
test_all.ps1 now contains 45 suites; a complete 45-suite pass is not claimed.

The exact release bytes pass all 38 Boolean algebra cases: twelve
encoding/target cases, seventeen policy/dialect/native cases and nine
real-model/damaged-receipt cases. Exact reviewed locations, independent
selection/ignore, source-only/default silence, suppressions, renamed variables
and multiple roots are checked. The FB/QB native oracles verify values,
result widths, overload selection and evaluation counts, including fractional
floats, NaN ordering and a nonzero pointer whose low byte is zero. The native
truth-table fixture has one intentional generated GCC self-comparison warning;
the parser fixture retains one intentional mixed-type constant-conversion
warning. Both native programs build and run successfully.

The existing 42-case Boolean suite passes. Six legacy Boolean fixtures pass
with 25/1/9/8/7/0 exact expected findings and locations. A stale safe fixture
attempted to redeclare built-in True, which the installed compiler rejects.
Both .050 and the candidate rejected it; the valid replacement uses a mutable
Boolean variable and remains a deliberate negative case. The corrected QB
test distinguishes unpromoted Byte from a genuinely converting floating Not
instead of demanding a needless cast.

The release also passes all 32 comparison, 35 constant-expression and 36
logical cases: 183 focused/integration cases in total, separate from the six
legacy fixtures. The recurring-rule suite passes with 105 exact findings and
accepted safe cases, and the product CLI suite passes. These outcomes belong
to the exact release hash above, not an earlier candidate.

The same bytes are installed in C:\fblint\fb_linter.exe by a verified
same-volume replacement. The .050 image is retained as fb_linter.previous.exe
in the evidence directory and as
`C:\Users\admin\AppData\Local\Temp\fblint-install-fa89958e490c4d89bee8fd9e66b7621e\fb_linter.050.in-use.exe`.
No other analysis is terminated. Installed Windows/Linux semantic smokes each
accept one root, report 117 expected findings and have no analysis errors.
The final verification manifest retains 740 relevant inputs, excluding
generated C/object files and historical report backups. The ledger records
the measured cases, input hashes, recovery path and incomplete overall scope.

Installed .050 source-only strict review covers all 15 changed FreeBASIC
files, including the investigation probe: zero errors and 28 warnings. Three
new mixed-initialized-declaration findings are corrected. Remaining warnings
are existing long/complex routines, inherited source-check debt, SDK include
cycles, bounded 16 MiB constants, deliberate NaN equality oracles and old QB
TYPEOF/declaration approximations. No semantic self-analysis is claimed.

FBC is neither changed nor rebuilt by this batch. The installed compiler and
link-compiler hashes remain
`6D3BF22EB566801F9F96DFF3E94822C1F69B411CCBEAAF9F31C5472B05A6BF5C`.
Concurrent compiler/Haiku changes and other analyses are left intact. The
final verification/install state is recorded separately in
verification-state.json in the retained evidence directory. The broad
implementation goal remains active with 885 unfinished upstream entries.

## Checkpoint 71: compiler-owned conditional results, 2026.10.052

This batch strengthens FBL-BOOL-024, FBL-BOOL-015 and FBL-BOOL-017 without
adding diagnostic IDs. FBL-BOOL-007 shares the new IIf argument-role evidence.
On schema 27, the old physical-line shapes are replaced by compiler-owned
expression and branch analysis. Older accepted transports keep their limited
existing consumers. The policies and primary upstream definitions are in
[CONDITIONAL-RESULT-CHECKS.md](CONDITIONAL-RESULT-CHECKS.md).

Ruff SIM210/SIM211 and Pylint R1719 move to mapped. Exactly 13 inventory rows
receive reviewed coverage updates; that is three completed catalog mappings,
not thirteen new diagnostics. Totals are 91 mapped, 403 partial, 479 deferred
and 2,129 not applicable, with zero unreviewed. Unfinished coverage falls
from 885 to 882. The incorrect clang-tidy modernize-use-bool-literals mapping
is corrected from partial to deferred: replacing integer literals converted
to Boolean is not the same check as simplifying already-Boolean IIf arms.
The stronger branch mappings remain partial. Source snapshot fields and all
unrelated decisions are preserved. Matching generator overrides run after
older refresh overrides; no whole-catalog download or re-review is claimed.

Accepted E/LOC observations recover the three complete IIf argument roles,
including folded-away arms. Exact C/NT facts establish their values and types.
The compiler-mapped keyword is checked against FILE's SHA-256 revision using
BOM-aware raw byte offsets. A binding at the same offset excludes an ordinary
callable named IIf after Option NoKeyword. This is not a replacement expression
parser. Included bodies, continuations, mapped #Line sites, nested expressions,
named/computed constants and proved typed preprocessing replay are covered.
Macros in result arms propagate the replay need to their enclosing condition.

ST/STE and BLK/BEND establish branch ownership and actual inline arm order.
The result must be one source assignment or return in each alternative.
Destination keys compare complete bound nodes, types, payloads and all child
edges, including call arguments. Different Destination(1)/Destination(2)
targets do not become a match. Extra actions, labels and compile-time
declarations prevent the simplification claim. Direct returning guards and
their enclosing-block fallthrough returns are covered.

Advice retains the actual condition conversion, original result type and
evaluation/lifetime order. FreeBASIC True is -1, so integral 1/0 needs explicit
normalization rather than a direct Boolean-to-Integer conversion. Pointer
truth requires a full-width null comparison. UDT conditions retain the
compiler-selected scalar or pointer cast, not a different Boolean overload.
Statement conditions destroy temporaries before destination evaluation;
IIf expression lifetimes differ. No automatic source rewrite is offered.
Setters/LET, construction/copyback, checked or opaque destinations,
constructor-wrapped return equivalence, same-valued branch removal and
general equivalence/minimization remain separate unfinished work.

Required NT/C/OWN/Q/LOC omissions and stale FILE digests fail the staged family
before findings publish. Expression/binding counts, raw source bytes,
containment work, branch indexing and destination-key traversal have explicit
bounds. The portable source-digest helper has independent native known-vector
tests and 130 binary-padding cases; it does not change FBC's producer.

The frozen release and evidence are retained under
`E:\fblint-conditionals-c19a5aa319984c649ce8eb80b094e771`.
Its production input set is 77 .bas/.bi files in src-release, with hashes in
compile-inputs-release.csv. A copied historical .bak is excluded from that
manifest. The final verification manifest retains 861 inputs and their
frozen copies. Release SHA256 is
`E0F288EDFAA754D0F799D3BA46A1D55B7E5B67E07AC852B005BAC6C20D0CFE4B`.
The -w all -exx native production build is warning-free. Linux and Win32
production front ends pass; Windows-hosted Linux compilation is not native
Linux execution. test_all.ps1 now contains 46 suites; a complete 46-suite
pass is not claimed.

The exact release bytes pass all 32 conditional-result cases: twelve
encoding/target cases, twelve policy/dialect/native cases and eight accepted
or damaged-receipt cases. The existing 35-case constant-expression suite and
eleven Boolean selection cases also pass: 78 focused cases in total.
Three updated legacy fixtures separately pass with 7/0/5 exact findings and
reviewed locations. The recurring-rule suite passes with 108 exact findings
and accepted safe cases; its three newly expected numeric-condition findings
are independently reviewed. The product CLI suite passes. The recurring
native probe retains its intentional overflow warning. The new native
oracles verify values, widths, evaluation counts, destination order, selected
UDT casts and temporary lifetimes. Earlier prototype results are not counted
as verification of this release.

The same bytes are installed in C:\fblint\fb_linter.exe by verified
same-volume replacement. The .051 image is retained as fb_linter.previous.exe
in the evidence directory and as
`C:\Users\admin\AppData\Local\Temp\fblint-install-63737b1952e743018091406eee2aa695\fb_linter.051.replaced.exe`.
Installed Windows and Linux semantic smokes each accept one root, report 34
expected findings, and have zero errors and zero operational errors.

Installed .051 source-only strict review covers 17 changed FreeBASIC roots:
zero errors and 84 contextual warnings. Installed .052 separately reviews
four updated legacy roots: zero errors and 30 contextual warnings. Existing
long/complex routines, inherited source-check debt, SDK include cycles,
deliberate fixture values, bounded limits and source-only QB approximations
are not rewritten solely to silence these warnings. No semantic self-analysis
is claimed.

FBC is neither changed nor rebuilt. The installed compiler and link-compiler
hashes remain
`6D3BF22EB566801F9F96DFF3E94822C1F69B411CCBEAAF9F31C5472B05A6BF5C`.
Concurrent compiler/Haiku changes and other processes are left intact.
verification-state.json records release tests, frozen inputs, recovery paths
and incomplete scope. The broad implementation goal remains active with
882 unfinished upstream entries.

## Checkpoint 72: branch wrappers and regression repair, in progress

The installed release is still 2026.10.052. This batch implements opt-in
FBL-BOOL-033 for sole nested scalar If tests and FBL-BOOL-034 for an Else
containing only a nested If. Accepted statement/body ownership, original
reporting sites, typed macro replay and compiler-selected cleanup guard the
claims. Numeric and pointer tests retain individual truth normalization and
evaluation order. A native destructor counterexample proves why an outer
temporary cleanup boundary must stay nested. UDT condition conversions are
not yet covered by 033. See [BRANCH-STRUCTURE-CHECKS.md](BRANCH-STRUCTURE-CHECKS.md).

Evidence is retained under
`E:\fblint-control-flow-5d16bf3d67f24d05a8e15d85457288ab`.
Candidate structure4 passes 26 focused cases: twelve encoding/target cases,
eight policy/native cases and six accepted/damaged-receipt cases. These
results do not verify later candidate bytes or an installed next release.
The earlier encoding attempt failed because a fixture changed during its
pinned verification; that attempt is not counted as a pass. Subsequent tests
use a frozen six-file input set and independently reviewed source markers.

The installed .052 full 46-suite regression gate fails in proposed_rules:
FBL-NAME-004 reports nine findings where its established variable/parameter
contract requires six. The extra constant, field and procedure declarations
are a production scope bug, not a reason to relax the fixture. The candidate
now filters the shared declaration table by actual compiler symbol class.
Its naming-only run gets past that assertion, then exposes an independent
conditional-index bug: ST includes unmatched parser dispatch attempts inside
valid procedure-pointer calls, but the Boolean replay frame contains only
STE/parsed statements. The shared branch index now uses that same accepted
statement sequence; a callback-wrapper fixture guards reporting alignment.
The combined structure6 candidate passes the naming-only regression suite,
including the six-finding NAME-004 contract and valid callback code. Its
expanded wrapper fixture now checks callbacks inside both wrapper forms.
The aggregate runner includes branch_structure as its 47th suite; a complete
47-suite pass is still pending, not inferred from the focused results.
The complete structure6 wrapper suite separately passes all 26 cases, but a
new plain-ElseIf/macro-child probe then reproduces a missing-expression error.
Replay had marked only the opening If, not the other accepted arms sharing
its block. The repair propagates the proved query to those arms. Structure7
passes all twelve expanded policy cases; its native oracle also verifies
identical UDT Integer-cast selection and trace despite a disagreeing Boolean
cast. These are intermediate candidate results, not release verification.

The release candidate is 2026.10.053 with 539 IDs. Regenerating the catalog
corrects the stale 537-count declaration after adding the two IDs. The CLI
test now checks that the listed IDs are unique and match the reported count.
The warning-free native release build uses 78 frozen production files, and
888 frozen verification inputs have matching hashes. Its SHA256 is
`D37B41D7E78D33C1741FBA62AA10F6DADE79A3453B9C4E224328B4F7F8BB2E0A`.
The full gate runs the same 47 aggregate suites in a bounded four-worker
pool, with separate commands, logs and native exit receipts. The prior
structure6 serial run is deliberately superseded, not recorded as a pass.
The pool's two-suite smoke passes after correcting a PowerShell argument-
array construction error. That run ultimately completes with 45 passing
suites and the two failures described below.
The exact .053 bytes pass the expanded 42-case branch suite, the existing
32-case conditional-result and 38-case Boolean-algebra suites, and product
CLI checks. A separate QB native truth-table program passes and its Windows
and Linux semantic models report the two independently marked wrapper sites.
These Linux models do not constitute native Linux execution.

The aggregate pool has two failures. semantic_concurrency exceeds its
existing 30-second process deadline while three other suites are active.
The same release then passes a stand-alone recheck from the live source root:
64 unique reservations and 24 processes with 13 exact findings each. That is
not a retroactive pass for the failed frozen-root pool run or proof of its
precise cause. The concurrency runner now retains failure artifacts and
completed traces without widening its timeout. The final frozen-root recheck
also times out without the original suite pool. proposed_rules also
rejects the existing semicolon after FBL-DESIGN-005 in an EXPECT marker that
shares its comment with EXPECT-METRICS. The marker parser now accepts that
delimiter; the three reported locations and return metrics are unchanged.
Its focused assertion passes and still rejects a deliberately wrong site.
This is a delimiter repair, not a marker rename or a relaxed finding count.

A second immutable 888-file verification root differs from the original only
in test_proposed_rules.ps1 and test_semantic_concurrency.ps1. Its manifest
has zero hash mismatches. The two failed suites finish their serial recheck
against that root and the same .053 release bytes. The complete proposed_rules
suite passes, while semantic_concurrency still fails its 30-second deadline.
Five retained traces finish the first root and stop while reading the second;
this is not proof of a deadlock. A byte-identical short-path copy on the same
E: drive passes all 24 processes with 13 exact findings each. It supports a
path-sensitive reader-cost investigation, not a replacement for the failed
long-path test. The initial full gate remains 47 suites, 45 passes and two
failures, native exit 1. These outcomes do not qualify that binary for install.

A separate reader-index study initially leaves those release bytes and
production source untouched. It finds severely clustered numeric-identity hash buckets
and per-call one-character allocation in tag lookup. An isolated fixed-width
byte hash and immutable tag-ordinal cache pass 107 native reader cases and
independent hash/distribution/reset contracts. Paired validation of two
unchanged models is approximately 35 and 22 percent faster under load. This
is not an end-to-end benchmark or an installed improvement. Subsequent indexed
byte scans remove per-byte Mid allocations from field counts, canonical
decimal/hex validation, integer parsing and raw field validation. Native
differential tests compare 197,403 inputs against the frozen original code,
including all paired byte values, embedded NULs, partial failure outputs and
131,072-byte paths. Every result agrees. The combined native reader also
passes all 107 producer/malformed-model cases.

These reader changes are now integrated in the live linter source. Permanent
all-byte/integer-boundary and hash/distribution/tag-reset contracts compile
warning-free with -w all -exx and run successfully; the schema-27 suite invokes
both. Installed .052 source-only strict review covers all five changed/new
FreeBASIC roots with zero errors and 21 contextual warnings. The advice
includes inherited globals and complexity, bounded conversions and the
control-only loop counter. No semantic self-analysis is claimed.

The new .053 candidate SHA256 is
`E342C6A7177D4F0BF9C0E9BE5E29CFFCC0DC37B9071165D53A24A2A1CB5AC5D4`.
Its 78 production source files match the live tree, and its native build is
warning-free. The old 47-suite receipts cannot qualify these changed bytes;
a new full gate is required. The exact previously failing long-path root now
passes against the new bytes: 64 unique reservations, 24 processes and 13
exact findings each, with the same 30-second deadline and zero changed pins.
The new 47-suite gate runs against 890 frozen inputs. Its six-process stress
suite runs separately from the harness's own other jobs, matching the serial
aggregate's isolation. Receipt directory
suite-run-77f6f75726994128a9d1a933870679c4 records the independent full run.
The installed executable is still .052 and no upstream row is promoted yet.

Two other full-gate expectations were demonstrably stale: existing .052
fixtures already require seven FBL-BOOL-024 and five FBL-BOOL-017 findings,
not five and three. Those assertions are aligned with their independently
reviewed markers and previously passing focused tests. The NAME-004
expectation remains six.

No upstream dispositions are promoted on candidate evidence alone. Published
totals remain 91 mapped, 403 partial, 479 deferred and 2,129 not applicable:
882 meaningful entries are unfinished. This checkpoint records work in
progress, not a completed broad audit. FBC is not changed or rebuilt.

## Checkpoint 73: semantic unused arguments staged, reader recheck pending

The reader-integrated .053 run finishes all 47 suites: 43 pass and four
fail with compiler-failed semantic status. The failures are case_rules,
bidi_rules, assignment_rules and assignment_sequences, all at approximately
01:08:48 UTC. The unchanged case fixture immediately passes a focused recheck
with the same reader candidate and compiler. This does not establish the
cause of all four failures or qualify the binary. A fresh complete run uses
two workers against the same 890 frozen inputs, without changing a fixture,
compiler, stress deadline or required-semantic assertion. Its receipt directory
is suite-run-4aa3d8312d3a45659c336eec50f63b7b. The failed full receipt remains
available; no earlier binary's results are reused.

Separate work under the argument-contracts staging directory replaces
FBL-DATA-001's private-procedure text approximation with schema-27 formal
and body-variable IDs. Source bindings and AST references both count.
Renamed prototypes, module and namespace procedures, instance/static methods,
properties, constructors, parameter modes and optional arguments are checked
without guessing from matching source text. Receiver slots, virtual/abstract
and overriding members, address-escaping callbacks, extern/export/aliased
interfaces, empty stubs, synthetic routines and opaque assembly remain exempt.
The configured ignored-argument pattern applies to the actual body name.
Nothing automatically removes a parameter or rewrites a call.

Tests expose and fix two mistakes in that new consumer: macro-only parameters
may have no DCL record, and the consumer must initialize included-source
suppression scratch storage before reporting. Missing DCL is not missing G
identity; the message explicitly uses a compiler-owned body anchor instead.
For #Line mappings, LOC declaration IDs join SRC/FILE to real physical sites,
not the virtual DCL filename. Candidate findings are queued until ownership,
name consistency and bounded analysis have all completed. Damaged formal/body
links and inconsistent definition names produce a non-clean result.

The first standalone probe yields exactly four ordinary unused arguments and
no override/callback claim. A larger probe yields nine exact sites across
modes, namespaces, defaults, overloads and managed strings; unevaluated SizeOf
uses are correctly retained. The extended staged study passes 53 cases,
including Windows/Linux models, six encodings, macros, includes, suppressions,
physical #Line sites, native execution, and required/optional transport faults.
Added QB, Cdecl, Stdcall and vararg cases are now being checked in a fresh
run that pins its script and every fixture as well as all three executables.
These are model checks for Linux, not native Linux execution.

Staged ruleset .054 SHA256 is
`C0D286A9AC4E619BB9567AC4BFD3D4F21DC1BE5EC0E9B0FBCAECDA3B6004F4DD`.
Its 79-source native -w all -exx build has zero warnings. It is not installed
or integrated into the live production source. Both C:\FreeBASIC compiler
executables still match the original
`6D3BF22EB566801F9F96DFF3E94822C1F69B411CCBEAAF9F31C5472B05A6BF5C`.
Published coverage remains 91 mapped, 403 partial, 479 deferred, and 2,129
not applicable, with 882 unfinished. No .053 or .054 row is promoted yet.
The broad upstream goal is still active, not complete.

## Checkpoint 74: final argument identity study passes

The final staged .054 candidate is
`9477568A90EF84AA5F77A94AACBE7F4E1842038E1FC6661052AC76BE57A5FBF5`.
All 57 unused-argument cases pass on those bytes, with zero changed test or
binary pins and all 79 compiled source hashes unchanged. Coverage includes
the added QB, Cdecl, Stdcall and vararg cases. Linux checks remain compiler
models, not native Linux execution. Native schema-27 reader verification
also passes all 107 cases with the strengthened shared reader.

A separate damaged-model probe on the earlier v5 candidate exposes a real
identity validation gap: replacing a used argument's body-variable ID with
its formal-parameter ID can make the consumer report that argument unused.
V7 requires PARAM class for the formal and VAR class for the body link,
with matching canonical ownership. The shared schema-20/27 reader retains
and validates the body-variable ID too. The permanent wrong-class fault
now produces a non-clean result with no unused-argument findings.

Installed .052 source-only strict review covers five changed production
roots and seven fixtures: zero errors and 92 contextual warnings. Six are
on the new consumer, four involving imported regex names in isolated header
analysis and two on intentional ID loops which reserve zero. No suppressions
are introduced. The final native linter build remains warning-free.

These results are targeted evidence, not a full release qualification.
The installed executable remains .052; neither the staged .053 nor .054
inventory changes are published. Published totals still leave 882 entries
unfinished. FBC has not been changed or rebuilt.

## Checkpoint 75: one combined release gate

Qualification now targets .054 directly. It includes the reader fixes from
.053, so a separate .053 installation and second complete release cycle
would duplicate the work. The two-worker .053 recheck is deliberately stopped
after ten completed passes. Its cancellation.json preserves that partial
run and explicitly rejects a complete-pass interpretation; the prior four
failures remain recorded separately. No result from either .053 run qualifies
the changed .054 bytes.

All four focused .054 integration suites pass: contract_rules,
member_contract_rules, semantic_metadata and declaration_budgets. The last
contains 113 cases and records the exact final candidate hash. The complete
48-suite run uses 898 frozen inputs under verification-arguments, with receipt
directory suite-run-b235566d8a3a4175a62166162b4759af. Stress remains isolated
from the harness's other jobs. Assertions and deadlines are unchanged.

The combined qualifier requires all 48 suites, matching compiled/frozen
sources, original compiler hashes, the final 57-case argument study and a
fresh original long-path stress pass. Installation additionally requires live
inputs to match the qualified snapshot and retains the installed .052 image
as a recovery file. Both scripts currently refuse installation with exit 2
because the complete gate is unfinished. No upstream disposition is promoted.

## Checkpoint 76: disk interruption, same-byte resumption

The final .054 run records 19 completed suites: 18 pass, including proposed
rules, reader contracts and the unchanged 30-second concurrency test. Product
CLI fails because its explanation assertion still expects the old unused-
parameter description. It now checks both compiler-bound source/AST evidence
and retention of required interfaces. No compiled source or executable changes.

E: reaches zero free space, a new study-script write leaves an empty file, and
the aggregate process exits 5 without a completion receipt. This is an
interrupted gate, not a complete pass. Its logs and original input manifest
remain available. Active staging is copied to local D: with all 5,970 files
(210,058,192 bytes) hash-verified. A junction preserves the original E: paths;
the original directory remains as a recovery copy. No file is deleted and no
unrelated E: project is changed. New test scratch files use local D: too.

The resume verifier checks all 898 current dependencies against their source
and frozen hashes, both original compiler hashes and the unchanged final image.
Only test_product_cli.ps1 differs from the initial manifest. Each of the 18
retained passes must have its unchanged script pin and unchanged dependencies;
no pass from a different candidate is reused. The other 30 suites, including
product CLI, are run anew. Complete qualification still requires exactly 48
distinct passing suites, the same final bytes and fresh original long-path
stress. The installed .052 executable and published 882-entry backlog remain
unchanged while this verification is unfinished.

## Checkpoint 77: stop testing and reclaim obsolete artifacts

The user interrupts verification to address disk exhaustion and mechanical
disk use. The resumed test process tree is stopped. Its CSV records 13
completed passes; with the 18 same-candidate retained passes, the final gate
has evidence for 31 of 48 suites, not a complete release qualification.
The installed .052 image, .054 candidate and both compiler hashes are unchanged.

Cleanup receipts record removal of 348 obsolete GUID-named linter test
directories (2.03 GiB) and three completed CI download caches (10.73 GiB).
Source, live projects, installed compilers and qualification records are not
deleted by this cleanup. Generated test outputs can be recreated. The CI
artifact IDs remain recorded, but their local ZIP caches are permanently
removed. No upstream inventory disposition is promoted.

Other inventoried E: study directories and some old semantic temporary files
disappear during the cleanup. The deletion pass refuses the changed targets;
their space is not credited to this cleanup. The current candidate and staged
work remain on D:. The restore plan keeps 5,909 source, receipt and current
candidate files (77.59 MiB), excludes 123.97 MiB of superseded compiler outputs,
and verifies each retained file on E: before removing the stopped D: workspace.
Restoration completes with all 5,909 retained files hash-verified. The two
task-owned D: directories are removed, including 149.92 MiB of stopped test
scratch. The original E: path is now a normal directory, not a junction.
No tests are restarted.

The resume and original long-path helpers now require 10 GiB free on C: and
5 GiB free on E:. Their scratch paths are on C:, not D:. A successful resumed
gate removes its raw scratch after the runner exits, preserving suite logs
and dependency pins. The original long-path check no longer forces retained
compiler outputs. Existing failed resume scratch blocks another run until it
is inspected and cleaned. Both changed helpers pass PowerShell syntax checks;
the tests are not run. The 79 compile sources and 887 surviving source/frozen
verification files retain their hashes. The old 898-file inventory also pins
11 unreferenced generated sidecars/assembly files, which cleanup removes.
The inventory must be reconciled before qualification; removed compiler output
must not be treated as missing source or recreated just to retain garbage.

## Checkpoint 78: resume implementation with the easiest semantic budgets

The user resumes the full audit and authorizes compiler/sidecar changes when
missing facts prevent a correct implementation. That permission supersedes
the earlier no-FBC-change restriction. This batch does not need a compiler
change: installed FBC 1.20.4 schema 27 already supplies the required facts.

One reusable working tree, `E:\fblint-audit-active`, contains 81 compiler
inputs and one candidate executable. It reuses the .054 sources, including
the pending reader and unused-argument work. The checked regression inputs
are copied once, without replacing the active sources: 757 files, 2,758,764
bytes. The 11 obsolete sidecars/assembly files are not recreated. No tests
or new compiler artifacts are placed on D:.

Ruleset .055 adds `FBL-DESIGN-010`, a real direct-public-method budget for
Pylint R0904 and Ruff PLR0904. Canonical procedure/type identities and
compiler visibility determine the count. Ordinary static/instance methods,
overloads and property accessors count separately; inherited methods,
private/protected members, special routines, generated routines and
procedure-pointer fields do not. The default is 20, zero disables it, and
style/selection enables it. CLI, TOML and effective settings are supported.
Expanded types without a physical declaration are reported at an explicitly
unlocated site rather than a guessed source name.

`FBL-DESIGN-004` now consumes canonical field ownership instead of a second
source-structure parser. Included/nested types, anonymous promoted fields,
union alternatives and expanded types participate. Arrays and bitfields
count once. Static members, methods, constants, inherited storage and
compiler-generated storage do not count. This is a declared-member budget,
not a byte-layout estimate or an instruction to change an ABI. The old
transport retains its conservative recovery separately.

The focused suites pass 23 public-method and 15 instance-field cases on
candidate SHA-256
`DB7C1F68AC46B9D49A4629537E1F16840ED0E2E1A2D72F740592ED8C1B2326E3`.
They check thresholds, visibility, inheritance, includes, expansions,
suppressions, six encodings, Windows native execution and Linux front-end
models. They do not claim native Linux execution. The tests expose and fix
a shared reporting bug: semantic root suppressions need a retained decoded
source view for UTF-16/32, just as included suppressions do. Suppression
caches are initialized before the new consumers run.

Installed .052 source lint checks 13 changed FreeBASIC files: zero errors,
67 advisory warnings. The seven notes on new helpers/fixtures concern four
intentional canonical-ID loops starting after the invalid ID-zero sentinel,
one intentional empty whitelist CASE, and two declaration-producing macro
invocations mistaken for header execution. No dummy operations or broad
suppressions are added to silence these notes.

Eight existing suites pass on the same .055 bytes: recurring rules,
contracts, member contracts, schema 27, product CLI, source Unicode,
declaration policy and unused arguments. The other 40 suites still require
completion. This is not a complete release qualification. The installed
.052 executable and published inventory remain unchanged. Successful test
scratch is removed, while compact logs, command lines and hashes remain.
The new harness never forces `KeepArtifacts` and requires 10 GiB free on
C: and 5 GiB on E: before starting another worker.

## Checkpoint 79: compatibility failure found before installation

The proposed-rules suite fails before its design-budget assertions. The new
public-method consumer incorrectly treats optional style lint with explicit
`--no-semantic` as a failed requested semantic analysis. The fix is prepared:
honor deliberately disabled semantics, keep optional style fallback usable,
and reject unavailable ownership only when the budget is explicitly requested.
The same change uses normalized receiver identity rather than a raw compiler
procedure-attribute bit. Five availability regressions are added but have not
yet run. Compiled sources and the candidate remain frozen until the active
existing-suite run finishes. No failed test is recorded as a pass.

The working inventory generator now stages all 15 reviewed .053-.055 updates,
not only the three new budget entries. Its changes are syntax-checked. This
prevents a future catalog refresh from restoring the old approximations.
The published inventory and installed binary are still unchanged.

C: free space drops to about 10.35 GiB during verification. The task-owned
raw scratch is about 28.3 MiB, not the missing gigabytes. A read-only system
check reports a 28,515 MiB allocated pagefile and little free physical memory.
There is no earlier pagefile baseline proving growth or its cause. Unrelated
applications and the system pagefile are not killed or reconfigured. Test
workers remain bounded, with the existing free-space guards enforced.

## Checkpoint 80: install the reader, argument and member-budget batch

Ruleset 2026.10.055 is installed at `C:\fblint\fb_linter.exe`, SHA-256
`1E1BFBD96A85A89B7DB975CE845CD486BA0D2209547927A91327B70C9501CECC`.
All 81 live compiler inputs match the tested working sources. The previous
pending .053 branch and .054 reader/unused-argument work is included, rather
than remaining an uninstalled study. FBC is not rebuilt or changed.

The earlier 46 existing suites pass on baseline image
`DB7C1F68AC46B9D49A4629537E1F16840ED0E2E1A2D72F740592ED8C1B2326E3`.
The final image changes exactly two compiled modules after those passes:
public-method availability and shared suppression-use reporting. Six affected
suites then pass on the final image: proposed rules, public-method budgets,
instance-field budgets, contracts, member contracts and semantic concurrency.
This gives coverage of all 50 suites across the reviewed baseline and delta;
it does not claim that all 50 ran again on the final bytes. Qualification
records identify both image hashes and every changed compiled input.

The public-method suite now passes 30 cases and the field suite 16. A disabled
semantic pass and optional style fallback work without invented counts.
Explicit enabled public-budget requests still reject unavailable ownership.
An effective root suppression is marked used; a genuinely unused suppression
remains visible. Root/header suppressions and the six encoding cases continue
to pass. The concurrency test observes 64 live unique reservations and 24
processes, each with 13 exact findings.

The installed-path check loads the real example TOML configuration and current
settings, then analyzes both new fixtures under mandatory semantics. It sees
six public-method and seven instance-field findings with no errors. Its single
temporary rollback image is removed after success; no executable archive is
retained. Successful gate scratch is also removed. Compact logs, commands,
source hashes and public installation/qualification receipts remain.

Source lint has no errors. The original 13-file check has 67 advisory warnings.
The two final fragment rechecks have 24 and 66 warnings, respectively: 21 and
56 unresolved-global notes reflect standalone include analysis; the remaining
notes cover existing contract code, intentional ID-zero exclusions and an
intentional empty whitelist CASE. Full-context compilation succeeds with
`-w all -exx` and no compiler warnings. No dummy code or broad suppressions
are introduced to satisfy fragment-only advice.

The published same-snapshot inventory is now 3,102 entries: 101 mapped,
403 partial, 468 deferred and 2,130 not applicable. The unfinished backlog
drops from 882 to 871. Fifteen reviewed entries change; this is not fifteen
new independent diagnostics. All fifteen persistent generator overrides are
syntax-checked and compared with the published review values without running
another network catalog refresh. The full audit remains active.

Next easy-first items remain qualified ignored-parent policy, write-only
property contracts, and written override-marker evidence. Missing compiler
facts may be added with the user's authorization, but this batch needs none.

## Checkpoint 81: complete the qualified ancestor policy

Ruleset 2026.10.056 is installed at `C:\fblint\fb_linter.exe`, SHA-256
`7DEEEF6809682E5E5EDD0863C32EA4403071A2D8DD4FDB673511A795B3827846`.
The 82 live compiler inputs match the tested sources. Two existing compiled
files change, and the ancestry implementation moves into a focused new
module. FBC is neither changed nor rebuilt.

`FBL-DESIGN-006` now accepts CLI/TOML `ignored-parents`: exact case-insensitive
qualified names derived from canonical namespace/type/procedure ownership.
A matching parent and all ancestors above it stop contributing to descendants;
the matching type's own count is unchanged. Aliases resolve to real parent
identities. Unqualified names, unrelated same-spelled types and alias spellings
do not accidentally exempt a hierarchy. Ignored parents do not bypass cycle
or damage validation. Ownership/list work is bounded.

Validated compiler declaration bindings replace ASCII source-name extraction.
Wide encodings and non-ASCII prefixes keep their real coordinates. A wholly
expanded type without a physical binding produces an honest root line/column
zero finding rather than disappearing. Decoded suppressions and independent
valid chains continue to work.

Three affected suites pass on the installed image: ancestry depth (32 cases),
qualified parent policy (30 cases), and product CLI. The first combined run
also contains one failed PowerShell test-helper case before that suite reaches
the linter. The helper is corrected and the complete focused suite then passes;
the failed run is retained, not relabeled successful. There is no claim that
all 51 aggregate suites ran on this image. The prior .055 qualification remains
the baseline, with this scoped ancestry/option delta checked separately.

Native Windows compilation succeeds with `-w all -exx` and no compiler warnings.
Full-source Linux x86-64 and Windows i686 frontend compilation also succeeds;
these are not claims of linking or executing on those targets. Changed ancestry
source/fixture lint has no findings or errors. Installed-path smoke loads the
real example configuration and observes the expected count of two on the
unlocated expanded descendant after ignoring `Framework.Root`.

Pylint R0901 advances from partial to mapped as a FreeBASIC single-inheritance
adaptation. The same-snapshot inventory is 3,102 entries: 102 mapped, 402 partial,
468 deferred and 2,130 not applicable. The unfinished backlog drops from 871
to 870. Its persistent generator override is syntax-checked and evaluated in
isolation against the published review, without refreshing network catalogs.
`docs/SEMANTIC-ANCESTRY.md` describes the policy and limitations.

Successful model/frontend scratch and the sole temporary rollback image are
removed. Compact commands, hashes and test/installation receipts remain.
No mechanical disk is used. The full audit remains active; write-only property
contracts are the next easy-first implementation.

## Checkpoint 82: install the public property read-interface policy

Ruleset 2026.10.057 is installed, SHA-256
`F27B779C9F17C17000E61CA60EC1C10F90E34EE5EEC63542D5AF22F97AED11C4`.
All 83 live compiled inputs match the tested sources. The catalog has 541
diagnostics. FBC remains unchanged and is not rebuilt.

New opt-in/style `FBL-API-019` checks public setters against actual property
getter owners, visibility and caller-supplied index contracts. Prototype/body
observations and value-type overloads do not multiply the same warning.
Private/protected getters, another property name and a different scalar/indexed
form do not establish a public read interface. Known incompatible builtin
index categories are checked without requiring getter result and setter value
types to agree. Numeric index conversion, BYVAL/BYREF forms, BYREF returns,
inactive declarations and unmodified inherited interfaces are safe controls.

Actual compiler probing corrects the earlier queue assumption about inherited
accessors: declaring a setter in a child hides its base property's getter.
Direct reading fails with error 194 while an explicit base-view read succeeds.
A numeric client read cannot select the unrelated string-index getter either;
the compiler rejects it with error 99. No ancestry/name-only getter predicate
is used. Damaged property ownership or impossible accessor counts fail closed
before any healthy setter is misdiagnosed as lacking a getter.

Validated original declaration bindings keep encoded and non-ASCII prototype
sites. Expanded setters use an explicitly noted owning-type anchor or an
honest unlocated root. Decoded suppressions and required-fact failures work.
`docs/PROPERTY-API-CHECKS.md` records the policy and limitations. No accessor,
conversion, layout or public API is rewritten.

The final image passes four affected suites: property API, contracts, member
contracts and product CLI. The property suite passes 35 cases, including six
encoded roots/headers on Windows/Linux models, observed native behavior,
missing/legacy/unknown/malformed/nonzero transports and a missing-owner control.
Earlier 27/34-case runs used the preceding candidate image and are not relabeled
as final-image passes. The aggregate now contains 52 suites; a full same-image
aggregate rerun is not claimed. Native Windows compilation has no warnings with
`-w all -exx`; Linux x86-64 and Windows i686 frontend compilation also succeeds,
without implying linking or execution on those targets. Changed source/fixture
lint and the final guarded module recheck have no findings. Installed-path
smoke observes exactly ten intended property warnings and no errors.

Rubberduck WriteOnlyProperty advances from deferred to partial. Non-identical
UDT/pointer/callback conversions, overload ambiguity and full descriptor-index
callability still need compiler-owned lookup receipts. Accepted declarations
alone do not prove those hypothetical calls usable, so uncertain cases stay
quiet. This is a real installed diagnostic, not a completed universal resolver.

The same-snapshot inventory remains 3,102 entries: 102 mapped, 403 partial,
467 deferred and 2,130 not applicable. The unfinished count remains 870; the
earlier R0901 completion closed one entry in this turn, while this new partial
implementation is not counted as another closure. Its persistent generator
override is syntax-checked and evaluated against the published values without
refreshing network catalogs.

Successful model/frontend probes and the one temporary rollback image are
removed. Only the active candidate slot, live binary and compact evidence are
retained, with no mechanical disk use. The full goal remains active. The next
small prerequisite is written OVERRIDE parser evidence; property callability
gaps remain explicitly queued rather than being hidden by a mapped label.

## Checkpoint 83: parser-owned explicit override advice

Ruleset 2026.10.058 is installed, SHA-256
`683338EBE369D1189086AEAB734933BADCC941981A004C51264E878E764466C6`.
All 84 compiled source inputs are byte-identical to the tested candidate.
New opt-in/style FBL-METH-006 joins canonical base-method identity to a
separate declaration-parser written-override receipt after macro expansion.
It checks implicit overrides, abstract declarations, accessors, operators and
destructors. The destructor exclusion defaults false. Constructors, static/new
methods, unrelated overloads and generated procedures are not marker findings.
Names and locations come from prototype declarations, not implementation bodies.
Expanded names use an explained owning-type anchor or an unlocated root.
Missing older receipts mean unknown; selected incomplete coverage fails closed.
No automatic edit or removal of FreeBASIC VIRTUAL is offered.

FBC changes are explicitly authorized. Both installed C:\FreeBASIC executables
are the same standalone compiler image, SHA-256
`114377BD0D5BC042B3718B76B8AEFE77A1FD389FF6B408E7111FA089C90FA13C`.
The schema-27 exporter adds the optional written-override K receipt and fixes
procedure phases so declaration initializers are not falsely owned by the body.
The reference reader validates receipts, expression types, phase ownership and
flow closure. Native tests can use the existing SDK through --toolchain-prefix;
no duplicate compiler distribution is installed in the source tree. The Windows
structure checker normalizes make's mixed path separators before graph checks.
Generated code, language acceptance, ABI and runtime dispatch are unchanged.

The final compiler passes 105 contract test methods across GCC, GAS64 and LLVM,
with four recorded skips, and 248 documented files across 21 host graphs.
The new linter suite passes 32 cases, including native dispatch, macros, actual
prototype sites, six root/header encodings on Windows/Linux, decoded suppression,
configuration and missing/corrupt evidence. Eight affected suites pass on fixed
compiler/linter hashes. Six suites completed before the first aggregate stopped
at the C: reserve; the interrupted suite is not a pass. Remaining suites are
being checked with scratch on E:, including rechecks of the two changed guards.
A complete same-image aggregate pass is not yet claimed.

Native linter compilation has no warnings with -w all -exx. Full-source Linux
x86-64 and Windows i686 frontend checks pass; this does not claim native execution
or linking there. Local strict lint of ten changed source/fixture files has zero
errors and 69 reviewed warnings, mostly existing. New-module multiple-declaration
warnings misread argument commas; positive symbol-ID loops deliberately exclude
the zero sentinel. Fixture output and its non-ASCII coordinate comment are test
oracles. The expensive semantic self-scan was stopped and is not a passed check.

Installed-path smoke checks the actual C: fixture and new diagnostic. Atomic
replacement lets unrelated old-image lint jobs finish without terminating them.
The same 3,102-entry snapshot now has 104 mapped, 403 partial, 465 deferred and
2,130 not applicable. The two clang-tidy override aliases advance to mapped;
the unfinished backlog falls from 870 to 868. Persistent overrides match this
review without downloading or silently refreshing catalogs. The full audit
remains open; nested conditional expressions are the next small candidate.

Test scratch is isolated on E: with a 5 GiB reserve. C: scratch still requires
10 GiB; its guard is not lowered. No mechanical disk is used. One temporary
rollback per changed executable is retained during final qualification, not
an archive per build. Interrupted C: scratch is only 16.4 MiB, not the cause of
the unrelated free-space drop. A missing-GCC bindings-mode crash reproduces on
both the previous and new compiler; it is a separate unresolved issue, not a
new regression or a claimed fix.

## Checkpoint 84: direct nested conditionals and shared suppression decoding

Ruleset 2026.10.059 is installed, SHA-256
`1B23D127F61DAC67987648AA93483B487B20A69E769C2A01FE483CA803AF0E66`.
All 85 compiled source inputs match the final qualified candidate. The installed
standalone compiler remains unchanged at the checkpoint-83 hash; this batch did
not rebuild FBC. Native -w all -exx compilation has zero warnings. Linux x86-64
and Windows i686 frontend compilation passes, without claiming native execution
or linking on those targets.

New style/opt-in FBL-STYLE-010 requires an accepted IIf directly in another
IIf's condition, true arm or false arm. The existing conditional model supplies
compiler-accepted postorder and fresh source intervals, not an invented IIf EX
tree. Actual group/cast EX child identities and builtin conversion receipts
prove wrappers. Binary expressions, ordinary calls, sibling conditionals and
bound keyword-like names stay quiet. Proved expansions use an explained owning
statement when no physical inner site exists. Advice preserves one condition
evaluation, lazy arms, conversions and temporary lifetimes; no autofix is offered.
The final policy passes 49 cases, including native evaluation, all six source
encodings, QB, default/folded expressions, suppressions and corrupted ownership.
See [the policy](NESTED-CONDITIONAL-CHECKS.md).

The first .059 trial genuinely failed on a UTF-16LE included-file suppression.
The shared cache only decoded wide source when an unrelated rule family was
enabled. Honoring suppressions now independently enables that bounded decoded
view. This is a shared fix, not another rule whitelist or a relaxed assertion.
The independent FBL-BOOL-007-only suite passes 24 root/header encoding cases.
The earlier trial's ten passes and one failure remain separate evidence and are
not relabeled as final-image passes. See [the cache note](DECODED-SUPPRESSION-CHECKS.md).

Two concurrent live edits were inspected and preserved: removal of unsupported
FBL423 and exact ENVIRON token recognition. The redundant ENVIRON$( substring
fallback is also removed, so an ordinary ReadEnviron$ function stays quiet.
The old FBL423 predicate claimed native Long varied with pointer size and matched
unrelated type names. It is retired from the catalog as well as implementation.
Nine regression cases prove native widths and four target assertions; five
environment cases retain actual API calls without treating containing names as
calls. Foreign C ABI/layout checks remain separate. Fifty false FBL423 warnings
disappear from the previously changed compiler sources.

The final image passes 14 affected suites in two pinned runs. Installed-path
smoke finds exactly 19 intended FBL-STYLE-010 warnings and no errors. Local strict
lint of 15 changed source/fixture files has zero errors and 42 reviewed warnings;
the new policy module has no findings. Three previously changed compiler files
have zero errors and eight remaining reviewed warnings. These are not claims of
a successful full semantic self-scan or a fresh 57-suite aggregate pass.

Checkpoint 83's original .058 image separately qualifies all 53 baseline suites
through three actual pinned runs. Its qualification receipt explicitly records
the later live binary/source drift. That later live image is not silently treated
as the original qualified image. The .059 receipt records final bytes, all source
pins, affected tests, preserved live edits, failed trial and installed smoke.

The same 3,102-entry inventory now has 105 mapped, 405 partial, 462 deferred and
2,130 not applicable. Clang-tidy's nested-conditional entry advances to mapped,
closing one item. Pylint C0104 and clang-tidy identifier-length are corrected to
partial because existing NAME-008/006 implementations already cover a real
subset; their remaining regex/kind-specific gaps are explicit. Those two metadata
corrections are not new completions. The unfinished count falls from 868 to 867.
Persistent generator overrides preserve these decisions without network refresh.

One active source tree, one candidate and one reused rollback slot per changed
executable remain. Successful suite scratch is removed by its validated runners;
no executable archive is added and no mechanical disk is used. The full audit is
still active. Complete parser-owned formal parameter spans are the next small
prerequisite for Rubberduck MultilineParameter, which concerns one multiline
formal rather than a multiline list.

## Checkpoint 85: complete formal spans and individual-parameter advice

Ruleset 2026.10.060 is installed, SHA-256
`F7AAA4F102DC70B2F39586D35D3F29C8663C4CE3F55916C6038C228A89B5AE53`.
All 86 production inputs match the qualified candidate. Both installed compiler
names now contain the standalone 1.20.4-3 image, SHA-256
`E1538549FDC5062C4C25E01E89EF8E585EEECD7BAD4861F80A7B1A5E8E10BAAB`.
Only changed compiler dependencies were rebuilt in the existing object cache;
no runtime, library, package or duplicated SDK build was needed.

The compiler parameter parser brackets each successful formal parse and emits
optional schema-27 capability, physical/generated kind and complete physical
location receipts. Existing declaration-name ranges stay unchanged. Unnamed
and variadic prototypes have explicit nameless occurrences. Descriptors,
defaults with nested commas and callback signatures use real compiler grammar.
Callback interning does not replace the written occurrence's original identity.
Generated formals and implicit method receivers do not acquire invented editable
spans. The changed producer files, source hashes and contract tests are recorded
in the installation receipt; the compiler changelog and sidecar README explain
the extension for downstream synchronization.

New style/opt-in FBL-STYLE-011 reports one formal spanning physical lines, not a
multiline parameter list. Current file digests, original declaration/source
ownership and mapped UTF-16 positions are required. Files, bytes, model work and
publication comparisons are bounded. Missing required facts or exhausted work
cannot publish a partially analysed set as a successful result. No signature
rewrite or automatic edit is offered. See
[the policy](FORMAL-PARAMETER-CHECKS.md).

The new policy passes 56 cases: exact root/header sites, six encodings,
Windows/Linux models, all four dialects, renamed declarations, physical #Line
mapping, suppression, compiler-less/default exclusions, native behavior and
damaged transports. Installed-path smoke gives exactly 12 findings with
suppressions and 13 without. The .059 client still accepts the extended sidecar
and produces its same 19 nested-IIf findings.

The final compiler passes 107 contract methods with four expected Windows skips
(POSIX FIFO/device checks and unavailable native file symlink privileges),
explicitly selecting GCC, GAS64 and LLVM. The existing written-override test
incorrectly paired GAS64 with Win32; both the old and new compilers reject that
unsupported combination. Its matrix now uses GAS for the 32-bit assembly case.
This is a test configuration repair, not a compiler regression hidden by a skip.
The export-disabled compatibility fixture emits byte-identical C when the old
and new compiler use the same output path, SHA-256
`3B105C4E901CE270BDF627BFE830B72EDA653E00A8E045D625FF46F4FB7ACBDB`.
Native execution retains the fixture's seven expected outputs.

Eighteen affected suites are qualified across two pinned runs. The first gate
passed 17 suites and failed the isolated schema-reader compilation because its
test drivers did not supply the newly used production parameter-class constant.
The drivers now obtain that value from the production reader rather than
duplicating a literal. The repaired gate passes 110 cases, including formal
fixtures on Win64, Linux x64 and Linux i686. The original failure remains an
explicit failed trial in the receipt. Existing nested-IIf, suppression,
contract, property, override, copy, dispatch, metadata and CLI gates pass.
The broader declaration-budget matrix passes 113 cases, naming 238, and
construct metrics 33. No fresh full 58-suite aggregate pass is claimed.

Native linter compilation with -w all -exx has no diagnostics. Linux x64 and
Win32 frontend compilation pass without claiming native linking or execution.
Local strict lint has zero errors: six linter/fixture files have 39 reviewed
warnings, four compiler/fixture files nine, and two isolated reader drivers
three. Existing local-scope approximations, sentinel loops and deliberate
fixture contracts are reviewed rather than changed solely to silence advice.

The same 3,102-entry inventory now has 106 mapped, 405 partial, 461 deferred and
2,130 not applicable. Rubberduck MultilineParameter advances to mapped, closing
one genuine implementation item; unfinished coverage falls from 867 to 866.
The persistent generator override changes no catalog identities or snapshots.
One candidate and one reused rollback slot per changed image remain; successful
scratch was removed by bounded runners, and no mechanical disk was used.
The full audit remains active. The new explicit unnamed-formal observations
make a prototype naming policy a smaller next candidate than property-callability
conversion analysis; feasibility alone will not count as completion.

## Checkpoint 86: written prototype names, with independent evidence

Ruleset 2026.10.061 is installed, SHA-256
`17B98C16DD96386BAE450F6A199E2CE8667A7E744D38AE1A35180CBBEB4C1746`.
All 87 production inputs match the qualified candidate. Both installed compiler
names retain the .060 image, SHA-256
`E1538549FDC5062C4C25E01E89EF8E585EEECD7BAD4861F80A7B1A5E8E10BAAB`.
There is no compiler source change or rebuild in this batch.

New FBL-API-020 uses an original empty DCL name and a parser-owned physical
formal span, not the name eventually assigned to a canonical body parameter.
An actual P definition or resolved override is required. Declaration-only
foreign APIs, anonymous callbacks, generated formals, vararg sentinels and
intentional block-comment slots stay quiet. A qualified scalar tag allowlist
is configurable; pointers and descriptor arrays do not inherit its exemptions.
Fresh byte digests and nameless first-token checks reject stale or forged
observations. Bounded work and atomic publication prevent partial success.
It is style/explicit-selection advice with no automatic signature edit. See
[the policy](PARAMETER-NAME-CHECKS.md).

The rule passes 66 cases: exact root/header sites, renamed routines and local
parameters, ordinary and abstract overrides, actual jump tables, string defaults,
descriptors, comment/tag exclusions, suppression, configuration precedence and
bounds, six encodings, four dialects, Windows/Linux models, old producer
compatibility, native execution and deliberately damaged models. Installed-path
smoke gives 15 findings with suppression and 16 without. Native output remains
7 and 24. Linux coverage is frontend only, not native execution.

Eight affected suites qualify the final image through two pinned runs. The
initial run passed seven suites and failed the naming runner's line-remapping
case: it restored an original declaration while retaining a renamed call. That
runner is repaired; its complete gate passes. The initial failure remains in
the receipt. The formal-span suite passes 56 cases, suppression 24, metadata 51
and the production schema reader 110. CLI, contract and semantic-status suites
also pass. A fresh full 59-suite aggregate rerun is not claimed.

Before qualification, prototype tests exposed two real draft consumer errors:
P records are indexed by occurrence rather than procedure ID, and J describes
jump tables rather than canonical replacement. The final consumer uses the
actual P procedure fields and H canonical-symbol relations. Real jump-table and
retired-identity fixtures ensure those distinctions are exercised. The drafts
were never installed. Native -w all -exx compilation has no diagnostics; Linux
x64 and Win32 frontend checks also pass. The first Win32 invocation used the
unsupported architecture spelling i686; its command error is kept separately,
and the successful check uses the target's default 32-bit architecture.

Strict local lint of five changed source/fixture files has zero errors and
50 reviewed warnings, including existing command/contract complexity, bounded
array patterns, intentional empty bodies and Unicode/suppression controls.
Two incidental SDK include-cycle warnings arise through the existing header
junction. This is not a successful full semantic self-scan claim.

The unchanged 3,102-entry snapshot now has 107 mapped, 405 partial, 460 deferred
and 2,130 not applicable. Only clang-tidy readability-named-parameter advances
to mapped. The unfinished count falls from 866 to 865; the full goal remains
active. The persistent override preserves source identities and snapshot dates.
One candidate and one reused rollback slot per changed image remain. No compiler,
runtime, package or SDK archive was created, and no mechanical disk was used.

## Checkpoint 87: actual immediate-parent namespace repetition

Ruleset 2026.10.062 is installed, SHA-256
`E50C1CC53171AFD5233082727F6AD0A6ECBC7DFDACC0BD905D2C8DAF47078B2E`.
All 88 production inputs match the qualified image; the catalog has 545 rules.
Neither installed compiler was changed or rebuilt. Both retain the .060
schema-27 producer, SHA-256
`E1538549FDC5062C4C25E01E89EF8E585EEECD7BAD4861F80A7B1A5E8E10BAAB`.

New FBL-NAME-009 uses canonical namespace classes, immediate owners and actual
B declaration occurrences. It reports a repeated inner name once per actual
namespace, not once per reopening. Independent physical LOC mapping and fresh
FILE digests establish reporting sites. MR expansion receipts exclude generated
names. Prefixes, grandparent matches, different symbol classes, anonymous
parents and inactive branches stay quiet. Missing or cyclic evidence fails
atomically rather than yielding a successful partial result. It is style or
explicit-selection advice, with no ABI-changing rename or scope flattening.
See [the namespace policy](NAMESPACE-CHECKS.md).

The first unpublished image failed the #line case. This was a consumer bug,
not a fixture mismatch: the legacy B flag rejects remapped coordinates even
when LOC separately proves the physical spelling. The corrected consumer uses
explicit expansion evidence and verified LOC mapping. Both the original failed
gate and the complete passing final gate remain in the installation receipt.

The focused suite passes 51 cases, including exact root/header sites, aliases,
macros, reopening, renaming, six encodings, all dialects, suppression, Windows
and Linux models, native namespace access and damaged evidence. Installed smoke
has seven/eight findings with/without suppression; native output remains 17.
Five affected suites pass, including all 66 prototype-name cases, ancestry,
decoded suppression and CLI behavior. No fresh full 60-suite run is claimed.
Native -w all -exx compilation and Linux x64/Win32 frontend checks have no
diagnostics. Linux coverage is frontend only.

Strict local lint of seven changed source, fixture and diagnostic-probe files
has zero errors and 49 reviewed warnings. Advice includes existing main-program
complexity, combined initializers, intentionally positive compiler identities,
Unicode and suppression controls, and deliberately unguarded include fixtures.
Two SDK include-cycle warnings come from the existing header junction.

Only Clippy module_inception moves from deferred to mapped. The same 3,102-entry
snapshot now has 108 mapped, 405 partial, 459 deferred and 2,130 not applicable.
The unfinished count falls from 865 to 864. Persistent generator overrides keep
the same source identities and snapshot dates. The full audit remains active.
One candidate and one reused rollback slot per image are retained; no compiler,
SDK, package or executable archive was created, and no mechanical disk was used.

## Checkpoint 88: real declaration-name scope and configured patterns

Ruleset 2026.10.063 is installed, SHA-256
`B3849E9B45D0D58714D20A6BB8026335980F623DF812C7242A30030576125BBA`.
All 89 production inputs match the qualified image; the catalog remains 545.
Neither compiler was changed or rebuilt. Both retain the .060 schema-27 producer,
SHA-256 `E1538549FDC5062C4C25E01E89EF8E585EEECD7BAD4861F80A7B1A5E8E10BAAB`.

FBL-NAME-008 now checks actual named types, aliases, enums/constants, namespaces,
fields, ordinary procedures/properties and macros as well as variables and body
formals. Original DCL definition names and G body-variable identities exclude
prototype-only formal names. Canonical H links, actual owners and source foreign
contracts distinguish inherited names, hidden storage and compiler initializer
aliases. The first unpublished consumer wrongly treated the latter as a foreign
contract on module locals; it was corrected before final qualification.

Exact and initial-match POSIX extended regex allowances precede denied names and
patterns. Lists replace configured values; the existing exact default is unchanged.
Physical LOC spans are checked against fresh decoded FILE bytes, with honest
fallback anchors for actual implicit/generated bindings. Missing spans, stale
files, cyclic owners and unavailable models fail atomically. No rename or ABI
change is made. See [the naming policy](DENIED-NAME-CHECKS.md).

The final pinned gate passes seven suites: 75 focused naming, all 238 existing
symbol-policy, 66 prototype-name, 51 namespace, 24 suppression cases, CLI and
semantic status. Native fixture output remains 31; installed smoke gives 19/20
sites with/without suppression. Pre-gate runner errors in config precedence,
dry-run spelling and the targeted damaged binding were repaired. Their failed
logs remain separate evidence, not successful gate claims.

Native -w all -exx compilation and Linux x64/Win32 frontend checks have no
diagnostics. Linux coverage is frontend only. Strict local lint of six changed
source/fixture files has zero errors and 41 reviewed warnings: existing complexity,
bounded array/identity advice, deliberate global/suppression/Unicode fixtures and
two existing SDK include-cycle warnings. A full semantic self-scan or fresh full
61-suite aggregate rerun is not claimed.

Only Pylint C0104 moves from partial to mapped. Clippy disallowed_names keeps its
existing mapped status with updated tested scope, so it is not another completed
entry. The unchanged snapshot has 109 mapped, 404 partial, 459 deferred and 2,130
not applicable, with 863 unfinished entries. Persistent overrides retain the same
source identities and dates. The complete implementation goal remains active.
One candidate and one reused rollback slot per image remain; no compiler, SDK,
package or executable archive was created and no mechanical disk was used.

## Checkpoint 89: typed positive-test If/Else advice and native reader repairs

Ruleset 2026.10.064 is installed, SHA-256
`C40098BE2A90C7EAD20697DB4A1E7908D18BDFD02AC1F2EFEA817AD8855E4B30`.
All 90 production inputs match the qualified image; the catalog has 546 rules.
Neither compiler changed or was rebuilt. Both remain the .060 schema-27 producer,
SHA-256 `E1538549FDC5062C4C25E01E89EF8E585EEECD7BAD4861F80A7B1A5E8E10BAAB`.

FBL-BOOL-035 uses original EX/NT operands and accepted ST/STE plus BLK/BEND
ownership for actual two-arm If/Else advice. It accepts Boolean/canonical Not
and primitive built-in inequality, excludes integer bitwise Not and overloaded
operations, and preserves the right-hand integer-zero convention. Physical
LOC/SRC/FILE proofs exclude generated conditions while allowing macros in bodies.
Fresh source digests, operand types and bounded ownership are required before
staged publication. Strict/portable defaults stay quiet; no automatic rewrite
or purity claim is made. See [the inversion policy](BRANCH-INVERSION-CHECKS.md).

The focused runner passes 40 cases, split into 23 core and 17 boundaries. Native
truth checks cover evaluation count, primitive comparison/string equivalence,
unordered Double values and the integer-Not counterexample. Installed smoke
gives 19/20 sites with/without suppression. Linux x64 and Win32 frontend checks
and the native -w all -exx linter build have no diagnostics; Linux is not native
execution. The first uninstalled direct smoke and selector-control runner errors
were repaired before final qualification and are recorded separately.

The initial 11-suite gate passed nine and failed two standalone reader builds:
the existing optional formal-span validator needs the parameter-class constant.
Six native readers now share that test-only declaration, and the verification
harness pins native fixture sources. Their repair gate passes all six suites,
including 42 Boolean, 64 branch-metric, 40 empty-body, 44 control-transfer and
51 reachability cases plus both secondary-query target cases. Thus 15 affected
suites have passing evidence across two runs. The initial two failures remain
failed evidence, not a passing full gate. No fresh full 62-suite run is claimed.

Changed-file local lint is recorded in two logs: ten implementation/fixture files
have zero errors and 139 reviewed warnings; eight reader/feasibility fixtures
have zero errors and eight reviewed warnings. Advice covers existing main/reader
complexity and mutable state, bounded allocation/identity checks, deliberate
negative, Unicode and suppression fixtures, and existing SDK include cycles.
The rounding feasibility probe is not an implemented rule or another closure.

Only Clippy if_not_else moves from deferred to mapped. Persistent overrides and
the unchanged 3,102-entry snapshot now give 110 mapped, 404 partial, 458 deferred
and 2,130 not applicable. The unfinished count falls from 863 to 862. The full
audit remains active. One candidate and one reused rollback slot per image remain;
no compiler, SDK, package or executable archive was created. All new scratch
uses E: with its unchanged 5 GiB reserve; no mechanical disk was used.

## Checkpoint 90: selected field/procedure policies and optional source-use facts

Ruleset 2026.10.065 is installed, SHA-256
`6B48808779A49F395031718FB404E38A316895FAE4B5B04F01F87F2B5C5B4A5D`.
All 91 production inputs match the qualified image; the catalog has 548 rules.
Both standalone compiler names now contain SHA-256
`FC2E0EA193C17B2A3068EE25E206E3C8A447E705E5966E5E387E38CB6B9E22D3`.
Only changed compiler units were rebuilt using the existing object cache.

FBL-API-021 checks configured qualified fields; FBL-API-022 checks selected
procedure families, addresses, accessors and source-requested constructors.
Canonical T ownership and H identities distinguish unrelated names and aliases.
Declarations and indirect procedure-pointer calls do not establish API use.
Configuration supplies optional reasons, review-only replacements and explicit
allow-invalid behavior. It is validated per accepted translation unit, not an
invented whole-project namespace. No call or field is rewritten automatically.
See [the configured API policies](DENIED-API-CHECKS.md).

The producer adds optional schema-27 macro-reference-origins and
implicit-call-coordinates capabilities. Generated selected references retain MR
symbol receipts; I calls retain their original columns and gain physical/origin
K receipts. Macro-generated constructs use genuine invocation anchors, not
fabricated callee spans. The shared coordinate helper preserves LOC bytes.
Existing .064 clients accept full exports containing the new facts, and ordinary
C emissions match the previous compiler byte-for-byte at the same output path.

The complete compiler contract gate passes 110 methods with four Windows
platform skips, explicitly using GCC, GAS64 and LLVM. The source-structure check
passes 248 documented files and 21 host source graphs. The focused policy suite
passes 55 cases: 28 core and 27 boundaries. It covers independent root/header
sites, renaming, overloads, aliases, inheritance, addresses, constructors, nested
macros, six encodings, Windows/Linux targets, suppression, configuration bounds
and precedence, unavailable transport and damaged real exports. Installed smoke
gives 32/35 findings with/without suppression.

The initial affected gate passes 14 suites and fails only a standalone metadata
reader whose option stub lacks the two new fields. That test declaration is
repaired without rebuilding either product; its one-suite gate passes all 51
metadata cases. Thus 15 distinct affected suites have passing evidence across
two runs. The original failure remains separately recorded. A fresh full
63-suite aggregate run or native Linux execution is not claimed.

Strict local lint has zero errors: nine implementation/fixture inputs have 196
reviewed warnings, five compiler/fixture inputs have 16, and the metadata reader
has 12. They cover existing complexity and shared state, guarded SDK include
cycles, bootstrap type scopes, allocated/bounded identity arrays and deliberate
Unicode/API-layout fixtures. The suspected stack use after deallocation is on
a branch that immediately returns, not a reachable dangling use.

Only Clippy disallowed_fields and disallowed_methods move from deferred to
mapped. Persistent overrides and the unchanged 3,102-entry snapshot give 112
mapped, 404 partial, 456 deferred and 2,130 not applicable. The unfinished count
falls from 862 to 860. The full implementation goal remains active. The next
small item is configured macro policy from actual MD/MI expansion identities.
One candidate and one reused rollback slot per image remain; all new scratch
uses E: with its unchanged 5 GiB reserve. No SDK/package/executable archive or
mechanical-disk workload was created.

## Checkpoint 91: selected macro expansions, not textual name matches

Ruleset 2026.10.066 is installed, SHA-256
`5D95DBB284DDC7231A1329DB2FBFD6CA933D8B3B9C1348A17F3D5791FF751F1F`.
All 92 production inputs match the qualified image; the catalog has 549 rules.
Both compiler executables retain the qualified .065 image. Neither was changed
or rebuilt for this batch.

FBL-PP-004 checks configured canonical macro identities through actual MD
definitions, selected MI attempts and expanded ME outcomes. T symbols validate
definition identities, including unused builtins. FreeBASIC macros are global,
even inside namespaces; source suffixes are not part of the canonical identity.
Declarations, inactive uses, strings, comments and bare function-like names
that were not invoked do not prove expansion. Empty expansions still count.
Nested replacements and callbacks use genuine physical invocation anchors;
source argument uses retain their own sites. Repeated policy hits at one anchor
are deduplicated. Fresh FILE digests, mapped coordinates and bounded ownership
are required before atomic publication. No macro replay or automatic rewrite
is added. See [the macro policy](DENIED-MACRO-CHECKS.md).

The focused suite passes 55 cases: 28 core and 27 boundaries. Independent sites,
renaming, redefinition, nested and empty expansions, callback and condition uses,
argument expansion before stringification, four dialects, six encodings,
Windows/Linux targets, suppression, configuration bounds and precedence, missing
transport and damaged real exports are covered. The consumer accepts evaluation
phase receipts, but the current fixtures do not produce one; that specific
phase is not claimed tested. Earlier unpublished fixture corrections are recorded
in the installation receipt. Installed smoke gives 18/20 sites with/without
suppression.

All eight pinned affected suites pass, including 55 existing API cases, 51
metadata cases, schema-27 transport, status, CLI, 24 decoded suppression cases
and both secondary-query targets. Native -w all -exx compilation and Linux
x64/Win32 frontend checks have no diagnostics. Changed-file strict lint of ten
inputs has zero errors and 185 reviewed warnings: existing main/reader complexity,
shared internal state, guarded SDK include cycles, bounded identity arrays and
deliberate Unicode/token-paste fixtures. The new routine's three evidence passes
retain a 33-branch metric rather than splitting only to hide the count. A fresh
full 64-suite aggregate run or native Linux execution is not claimed.

Only Clippy disallowed_macros moves from deferred to mapped. Persistent overrides
and the unchanged 3,102-entry snapshot now give 113 mapped, 404 partial, 455
deferred and 2,130 not applicable. The unfinished count falls from 860 to 859;
the full implementation goal remains active. The next small item is defined
variadic policy, with compiler language linkage distinct from calling convention.
One candidate and one reusable rollback slot per image remain. New scratch stays
on E: with its 5 GiB reserve; no SDK/package/executable archive or mechanical-disk
workload was created.

## Checkpoint 92: actual defined variadic interfaces and accepted linkage

Ruleset 2026.10.067 is installed, SHA-256
`998C56F0DCF659900FE3F5E2EE61364627E8A1351869FB7B4E604CD2ADC2CEAC`.
All 93 production inputs match the qualified image; the catalog has 550 rules.
Both compiler executables now use SHA-256
`DD094BE99FF03B6C804ADE74BD819F5B90AD5BE165AA376EBF78FF87F0A3C375`.
Only semantic-model and semantic-symbols were changed and incrementally built.

FBL-API-023 reviews actual source-owned Sub/Function bodies whose final compiler
slot is the untyped variadic marker. CDECL and ALIAS do not prove an Extern C
interface. The optional schema-27 procedure-linkage capability and K property
retain the accepted declaration's actual language linkage, including a prototype
whose later body is outside Extern. Foreign C, Windows, Windows-ms and rtlib
interfaces are exempt. Ordinary BASIC, C++ and Pascal remain eligible. Imports,
callback types, fixed typed overloads, arrays, inactive source and text controls
remain quiet. The advice is style/explicit only, without a signature autofix.
Mapped physical headers and genuine macro declaration origins provide honest
anchors. Fresh source receipts, canonical ownership and complete slots precede
atomic, bounded publication. See [the policy](VARIADIC-DEFINITION-CHECKS.md).

All 56 focused cases pass: 37 core and 19 boundaries. Independent physical sites,
renaming, Unicode/colon and logical-line controls, generated headers, four
dialects, six encodings, both targets, suppression and damaged real exports are
covered. Optional automatic style advice skips unavailable producers/linkage;
explicit selection and required semantics fail clearly. The first affected gate
caught that real fallback regression. A later added test needed ignore filters
because its transport mock cannot service unrelated Boolean preprocessing.
Both failed runs remain recorded; neither qualifies the repaired cases.

Eleven affected suites pass across the corrected and isolated repair runs, with
unchanged product/source pins. The complete compiler gate passes 111 methods
using GCC, GAS64 and LLVM, with four Windows platform skips. Existing .066 clients
accept the new optional facts. The old producer is refused by the new rule without
partial findings, and ordinary C remains byte-identical at the same output path.
Installed smoke gives 11/13 sites with/without suppression. Native compilation,
fixture execution and Linux x64/Win32 frontend checks have no diagnostics. Full
changed-file strict lint passes ten inputs with zero errors and 175 reviewed
warnings, including existing complexity/shared-state advice, bounded source and
symbol storage, SDK cycles and deliberate empty/Unicode fixtures. The new routine
retains its 39-branch metric. A fresh full 65-suite aggregate or native Linux run
is not claimed.

Only clang-tidy modernize-avoid-variadic-functions and its cert-dcl50-cpp alias
move from deferred to mapped. Persistent overrides and the same 3,102-entry
snapshot give 115 mapped, 404 partial, 453 deferred and 2,130 not applicable.
The unfinished count falls from 859 to 857; the full audit remains active.
Next are compiler-grouped namespace, enum and field naming policies. One reused
candidate and one rollback per image remain. New scratch uses E: with its
unchanged 5 GiB reserve. No executable/SDK archive or mechanical-disk work was
created. The completed full semantic self-lint was expensive; future batches
should avoid repeating unchanged large inputs.

## Checkpoint 93: public namespace-item names and original word boundaries

Ruleset 2026.10.068 is installed, SHA-256
`74943990BD3BDA841589E008C7954E25894D0049D6E8DEF4C3F0D2120A9B9D6C`.
All 94 production inputs match the qualified image; the catalog has 551 rules.
FBC is unchanged from .067 and was not rebuilt. One candidate and one reused
rollback slot per image remain; no SDK or executable archive was created.

FBL-NAME-010 uses canonical compiler ownership and actual public direct
declarations, not one predicate to infer several naming claims. Fresh FILE
receipts, physical B/LOC ranges and original decoded spelling establish the
word comparison and diagnostic site. Routines, variables, arrays, constants,
types, unions, aliases, enums and nested namespaces are covered. Private items,
locals, type members, enum elements, foreign imports and generated declarations
or owners remain quiet. Reopened namespaces and prototype/body pairs do not
duplicate sites. Exact repeats are allowed by default, and conversion-style
suffix prefixes are independently configurable. Advice is style or explicit
selection only, with no automatic API rename. See
[the namespace-item policy](NAME-REPETITION-CHECKS.md).

All 53 focused cases pass: 40 core and 13 boundary cases. Independent physical
markers cover includes, reopening, logical-line remapping, Unicode columns,
renamed identities, six encodings, three namespace-capable dialects, both
targets, suppression use, configuration precedence and limits, missing models
and damaged genuine compiler exports. Publication is bounded and atomic.
Installed smoke gives 17/19 sites with/without suppression.

All eleven pinned affected suites pass in one run, including 75 denied-name,
51 namespace, 55 API, 55 macro, 56 variadic, 51 metadata, 110 native reader and
24 decoded-suppression cases, plus contracts and product CLI. Native -w all
-exx compilation and Windows fixture execution pass. Linux x64 and Win32
frontend checks have no diagnostics; native Linux execution is not claimed.
The aggregate has 66 suites, without a fresh full-rerun claim.

Bounded strict lint covers all eight changed FreeBASIC inputs with zero errors
and 169 reviewed warnings. Semantic self-lint was disabled for this pass to
avoid repeating the unchanged large-source compilation. Native builds and the
compiler-backed suites separately verify semantics. The new policy's staged
pass retains a 42-branch metric; canonical IDs are deliberately one-based above
an allocated zero sentinel. Existing complexity, internal shared state, guarded
SDK include advice and deliberate Unicode/shared-variable fixtures remain
reviewed advice, not findings claimed absent.

Only Clippy module_name_repetitions moves from deferred to mapped. Its persistent
override is before inventory publication, so regeneration retains the result.
The same 3,102-entry snapshot now has 116 mapped, 404 partial, 452 deferred and
2,130 not applicable. The unfinished count falls from 857 to 856. Enum and field
group policies remain unfinished. Their next probe confirms that enum subtype
alone does not prove membership: actual members have the enum owner, whereas
ordinary Const aliases do not. No new compiler fact is needed for that proof.

## Checkpoint 94: complete enum-name groups and genuine configuration tests

Ruleset 2026.10.069 is installed, SHA-256
`4BE90DF80948B5E27E4FEFD3FF3ADAF3B9ADE7250AEA236B550A1E6BE1883693`.
All 95 production inputs match the qualified image; the catalog has 552 rules.
FBC remains unchanged from .067. No compiler rebuild or SDK archive was needed.

FBL-ENUM-006 checks two independent claims: a member repeats its enum name,
and a complete enum group shares a whole-word affix. T subtype and actual enum
ownership must agree, and U supplies the declared element count. Ordinary Const
aliases cannot establish membership. Missing U information, incomplete groups,
stale FILE digests, damaged B/LOC ranges and cyclic ancestry fail the bounded
family before any finding is published. Original physical spelling establishes
word boundaries; uppercase canonical names alone cannot do so.

Private, nested and procedure-local groups participate. Exported interfaces are
preserved by default, with explicit public-review configuration. Anonymous,
foreign and generated groups remain quiet. Digits stay attached to words, so
Payload1/Payload2 do not invent a common Payload prefix. Member prefix and suffix
claims at one declaration are combined into one diagnostic. The threshold is
configurable from zero through 1,000,000. Zero and one are tested on a real
one-member enum. There is no renaming, renumbering or automatic repair. See
[the enum-name policy](ENUM-NAME-CHECKS.md).

All 62 focused enum cases pass: 46 core and 16 boundaries, with independent
physical markers and independently annotated affix messages. Coverage includes
both targets, all four dialects, six encodings, includes, actual local ownership,
logical-line remapping, aliases, sibling groups, suppression use, settings,
CLI/config precedence and damaged genuine exports. Installed smoke gives 43/45
sites with/without suppression. Native -w all -exx compilation and Windows
fixture execution pass without diagnostics. Linux x64 and Win32 frontend checks
also pass; native Linux execution is not claimed.

The first affected gate passed nine suites, but two naming suites failed at
config-only expectations because their runners also supplied --no-config.
That switch intentionally disables even an explicitly named config file. The
earlier namespace exact-repeat test had also supplied the CLI setting it meant
to verify through configuration. Both drivers now omit --no-config for explicit
config cases and test config-only values without masking CLI settings. A pinned
repair run passes all 54 namespace cases and all 62 enum cases against the same
unchanged production image. The installation receipt retains the two original
harness failures, nine original successful suites and two corrected suites.
Eleven affected suites are qualified. The aggregate has 67 suites, without a
fresh full-rerun claim.

Bounded strict lint with the installed .068 linter covers eight changed inputs:
zero errors and 161 reviewed warnings, without semantic self-lint. After adding
the one-member control, both enum fixtures were checked again: zero errors and
two deliberate encoding/unused-local warnings. The new staged policy retains
its 52-branch metric. Existing complexity, internal state, guarded SDK includes
and one-based canonical-ID traversal remain reviewed advice.

Only Clippy enum_variant_names moves from deferred to mapped. Its persistent
override and the same 3,102-entry snapshot yield 117 mapped, 404 partial, 451
deferred and 2,130 not applicable. The unfinished count falls from 856 to 855.
The full audit remains active. Next is the partial field-name rule, whose current
simple top-level source scan does not prove complete compiler-owned groups.
One candidate and one reused rollback per image remain. Generated outputs use
E:; the mechanical disk is not involved.

## Checkpoint 95: complete TYPE field-name groups, ruleset 2026.10.070

Installed C:\fblint\fb_linter.exe now reviews actual source FIELD owners rather
than plain top-level declaration spelling. Finalized source-field counts and
explicit scalar/array-rank receipts distinguish complete groups from missing
facts and hidden storage. Nested/local/included types, promoted anonymous
members, arrays, callbacks, fixed strings and bitfields are supported. Fresh
source revisions preserve original words and physical UTF-16 positions.

Individual type-name repetition is independent of group affixes. All-scalar-
Boolean, generated and exported-member exemptions apply to the appropriate
group advice without hiding eligible private individual names. Thresholds and
actual public/protected ancestor chains are configurable. Named unions and
foreign ABI groups remain outside this TYPE policy. See
[the field-name policy](FIELD-NAME-CHECKS.md). No names or layouts are changed.

All 69 focused cases pass: 47 core and 22 boundaries. Installed smoke gives
74/76 sites with/without suppression. Fourteen other complete affected suites
pass, including all 238 symbol-policy cases and 110 native-reader cases. The
broad proposed suite stopped at its obsolete top-level TYPE help assertion;
its corrected shared field section passes five checks. The original failure
remains recorded, and the whole broad suite is not claimed successful. The
aggregate has 68 suites, without a fresh full-rerun claim.

FBC was incrementally rebuilt only for semantic-symbols. Two optional K
properties extend schema 27 without changing its layout or ordinary output.
The full compiler gate passes 114 tests on GCC, GAS64 and LLVM with four
platform skips; the installed compiler's ordinary C output is byte-identical
to the previous image. An old linter accepts the new facts. A new linter
refuses an explicitly requested field check from an old producer without
inventing findings. Windows fixture execution and Linux/Win32 frontend checks
pass without diagnostics; native Linux execution is not claimed.

Nine changed linter/fixture inputs have zero bounded strict-lint errors and
242 reviewed warnings. Two compiler inputs have zero errors and eight reviewed
warnings. Existing complexity, internal state, guarded SDK includes, zero-
sentinel identity arrays and deliberate fixture encoding/layout advice remain
documented engineering advice. The new staged field routine has 68 branches.

Only Clippy struct_field_names moves from partial to mapped. The same 3,102
snapshot entries now contain 118 mapped, 403 partial, 451 deferred and 2,130
not applicable entries. The unfinished count falls from 855 to 854. The full
audit remains active. The next small reproduced defect is STOP recognition:
an unrelated namespaced Stop currently suppresses a real runtime call, and
macro calls are missed. Existing compiler call/ownership facts suffice.

## Checkpoint 96: compiler-selected runtime STOP calls, ruleset 2026.10.071

The installed rule follows actual N/K runtime calls, not a global symbol-name
guess and a line substring. T origin and alias select the built-in STOP bound
to fb_End. OWN/ST/STE establish parsed ownership; B/LOC callee bindings or MR
expansion origins retain physical sites. Unrelated namespaced Stop procedures
no longer mask runtime calls, and macro-generated calls are no longer missed.
Source-owned foreign aliases and address-only references are not calls.
An address argument does not add a second site; repeated expansion calls
collapse at their physical invocation. Included, inline, continued, remapped
and decoded Unicode sites retain normal suppression behavior.

This adapts release-time review, not VBA's debugger semantics. FreeBASIC STOP
terminates the process. No points-to or reachability claim, automatic rewrite
or exit behavior change is made. Fresh source verification and bounded atomic
staging reject incomplete wanted evidence without publishing partial findings.
See [runtime STOP checks](RUNTIME-STOP-CHECKS.md).

All 39 focused cases pass: 26 core and 13 boundaries. Three shared legacy
proposed-rule checks pass. Eight complete affected suites are qualified:
seven original successes plus the full corrected product CLI suite on the
same binary. The original CLI failure expected the obsolete built-in Stop
statement help text; it remains recorded. The whole broad proposed suite and
a fresh 69-suite aggregate run are not claimed passed. The aggregate now
includes the focused STOP runner.

Installed smoke finds 10/11 sites with/without suppression. Native fixture
control exits zero and executes no termination call. Linux and Win32 product
frontends pass without diagnostics, without a native Linux execution claim.
FBC source and installed compiler bytes are unchanged; no compiler rebuild
or SDK copy was needed. The preceding .070 compiler gate remains 114 tests
with four platform skips, rather than being described as a fresh .071 run.

Nine changed inputs have zero bounded strict-lint errors and 204 reviewed
warnings; the continuation/Unicode fixture adds zero errors and two deliberate
encoding/unused-local warnings. The new module's only advice is FBL104 on a
bounded work-counter declaration. Existing complexity, guarded SDK includes,
internal state and fixture controls remain reviewed. Local FBL310 include
approximations were excluded; native compilation verifies actual scope.

Only Rubberduck StopKeyword moves from partial to mapped. Persistent generator
and the same 3,102-entry snapshot now contain 119 mapped, 402 partial, 451
deferred and 2,130 not applicable entries. The unfinished count falls from
854 to 853. Installation, source/image pins and original/repaired evidence are
recorded in UPSTREAM-AUDIT-071-INSTALL.json. The full audit remains active.

The next least-complex reproduced family is legacy LET/CALL advice: current
line scans omit included, continued and expanded statements and report a LET
inside a macro definition. Typed statement keywords and their actual dialect
contexts already supply the required evidence; no compiler rebuild is planned.
One candidate and one reused rollback remain on the SSD, without an executable
archive or mechanical-disk scratch.

## Checkpoint 97: compiler-owned legacy keywords, ruleset 2026.10.072

FBL-COMP-007/008 and FBL-DECL-017 now use canonical ST/T/K keyword identities,
actual per-statement OPT languages and accepted STE endings. Fresh LOC source
prefixes or MR macro origins retain physical included, inline, numeric-label,
continued and active conditional sites. Macro definitions are not executable
statements. The original eleven-site probe had only three real baseline
findings plus one macro-definition false positive; all eleven are now found.

Modern destructuring LET and Operator Let remain quiet. CALL advice excludes
QB for compatibility, including undeclared forward calls. The old QB copy
claim was wrong: both declared forms update a ByRef argument in the native
control. A negative control proves that a bare identifier does not create an
undeclared forward call. DEF advice covers all thirteen FreeBASIC spellings;
it reviews directives, not every implicitly typed variable. No automatic
rewrite or unsupported VBA-only type directive is added. See
[legacy keyword checks](LEGACY-KEYWORD-CHECKS.md).

Missing keyword identities now fail atomically rather than silently dropping
a wanted statement. Missing dialects, endings, origins and source sites,
stale revisions and damaged transports reject partial family publication.
Compiler-less analysis has no local fallback. Normal suppression accounting
and the shared work/source limits remain in force.

All 47 focused cases pass: 33 core and 14 boundaries. Six native compatibility
controls, six encodings, all dialects and Windows/Linux frontend targets are
covered. The same 21 legacy assertions used by the full proposed runner pass
in its scoped section. Eight other complete affected suites pass, including
37 semantic-status, 51 metadata and 110 native-reader cases. The status gate
also compiles the linter source with Linux and Win32 frontends. The broad
proposed suite and a fresh full 70-suite aggregate run are not claimed passed.

Installed smoke gives 12/13 sites with/without suppression. Eighteen changed
inputs have zero bounded strict-lint errors and 205 reviewed warnings. The
new module's sole advice, FBL-NUM-002, incorrectly treats its pre-multiplication
CLngInt as late widening; the keyword length is already widened and bounded.
Guarded SDK includes, existing complexity/internal state, fixture macros and
the native forward-call counter remain reviewed engineering advice. FBL310
local include approximations are excluded; native compilation proves scope.

Original failed trials remain recorded. The native QB assertion and the
unknown-keyword guard were corrected before the final linter rebuild. An old
DEF lookalike fixture used NOTE, now an sfxlib command; its variable was
renamed. A stale help assertion was updated on unchanged product bytes.
The first bounded lint report used --quiet and retained only a summary;
the final report contains every finding. No FBC source change or rebuild was
needed. The prior .070 compiler gate remains historical 114-test/four-skip
evidence, not a fresh .072 run.

Only Rubberduck ObsoleteLetStatement, ObsoleteCallStatement and DefTypeStatement
move from partial to mapped. Persistent overrides and the unchanged 3,102-
entry snapshot now have 122 mapped, 399 partial, 451 deferred and 2,130 not
applicable entries. The unfinished count falls from 853 to 850. Installation,
image/source pins, smoke and test evidence are recorded in
UPSTREAM-AUDIT-072-INSTALL.json. The full audit remains active. The next small
directive candidate is OptionBase; upstream inspects the directive itself,
so it does not require proving that an array relies on the default bound.

## Checkpoint 98: committed OPTION values, ruleset 2026.10.073

FBL-OPT-004 now consumes the actual accepted OPTION BASE value for each
original statement, rather than its preceding option context or a local
numeric approximation. Zero stays quiet; actual FreeBASIC values above one
are preserved. Other OPTION forms have independent membership receipts.
Includes, repeated inline directives, continuation, macro invocations,
conditional activity, source encodings and logical-line remapping retain
physical sites. This is advice about a nonzero default, not an indexing-bug
claim or an automatic edit. See [OPTION BASE checks](OPTION-BASE-CHECKS.md).

Additive schema-27 capabilities export committed OPTION occurrences and
physical statement-opening tokens. Opening tokens follow STE for existing
streaming readers. Generated keywords use their macro invocation instead of
invented locations. This also repairs legacy LET advice with macro operands.
Older optional producers remain quiet; missing selected facts, damaged
ownership, duplicates and stale sources fail the family atomically.

All 51 OPTION cases, 50 legacy-keyword cases and five shared OPTION assertions
pass. Ten complete affected suites qualify across two runs: the original
run passed nine, then the complete CLI suite passed after its stale help
assertion was repaired on unchanged product bytes. The compiler qualifies
117 methods across its full run and isolated unchanged-byte recheck, with
four Windows platform skips. The full run's 120-second dependency stress
timeout remains recorded; the same test passes alone in 74.779 seconds.
Neither original full run is described as a single-run pass.

Ordinary C is byte-identical and the old .072 client accepts the new facts.
Three Windows native controls and Linux/Win32 product frontends pass; there
is no native Linux execution claim. Eighteen distinct changed inputs have
zero bounded strict-lint errors and 212 reviewed warnings across two reports.
The aggregate has 71 suites without a fresh full run. The entire broad
proposed suite is not claimed passed.

The unrelated VBDOS job holding the installed tools finished naturally.
Installation resumed without killing it; the initial failed replacement
and successful resume logs remain. Installed smoke gives nine directive
sites, seven/eight policy sites with/without suppression, and two operand-
macro LET sites. Both SDK compiler names and the installed linter match
the qualified images. Only Rubberduck OptionBase moves from partial to
mapped, reducing the unfinished count from 850 to 849. Persistent overrides,
images, sources and evidence are recorded in UPSTREAM-AUDIT-073-INSTALL.json.
The next least-complex family is original formal passing-mode evidence.
The full audit remains active.

## Checkpoint 99: original formal modes, ruleset 2026.10.074

FBL-API-002 no longer consumes warning-15 line bitsets. Original parser
parameter identities retain accepted mode, independently written modifier,
declaration occurrence and prototype/definition role. Canonical G/H modes
and actual P bodies cross-check those observations after prototype merging.
The consumer reports omitted modes on definition parameters only; descriptor
arrays, ellipses, callbacks, prototypes and hidden receivers stay quiet.
See [parameter-mode checks](PARAMETER-MODE-CHECKS.md).

Independent physical names, include sites, continuations, six encodings and
logical-line remapping are covered. Generated names use real MR invocation
anchors, including names with no physical DCL. Generated first mode words
retain formal-start origins without invented extents. FreeBASIC's modern
type-dependent defaults and legacy OPTION BYVAL behavior are unchanged.
This is an explicit-mode policy, not an automatic ABI rewrite or an import
of VBA's property/event/interface exceptions.

The final build passes six complete affected suites, 51 parameter-mode cases,
four shared checks and four native controls. Current-producer parameter
names pass 64 cases; two historical older-producer cases are skipped unless
an actual older compiler is supplied. The initial affected run passed nine
suites and failed two. It exposed duplicate original-mode receipts and a
rollback-slot assumption in the naming harness; both were repaired before
the final six-suite run. Its nine passes are not attributed to final bytes.

Twelve affected compiler methods pass across GCC, GAS64 and LLVM. The compiler
now has 120 method definitions, but no fresh full-compiler run is claimed.
The .073 combined 117-method/four-skip evidence remains historical. Ordinary
C is byte-identical and the old .073 client accepts the added facts. Native
Windows controls and Linux/Win32 product frontends pass; native Linux
execution is not claimed. Thirteen distinct changed inputs have zero bounded
lint errors and 142 reviewed warnings across two reports. The 72-suite
aggregate and entire broad proposed suite are not claimed freshly passed.

Installed smoke gives 11/12 definition sites with/without suppression, zero
control sites, four legacy sites and six member sites. Both installed compiler
names and the linter match their qualified hashes. Only Rubberduck
ImplicitByRefModifier moves from partial to mapped. Persistent overrides,
sources, images and evidence are pinned in UPSTREAM-AUDIT-074-INSTALL.json;
the unfinished count falls from 849 to 848. Compiler-owned OPTION EXPLICIT
module policy is next. The full audit remains active.

## Checkpoint 100: compiler-owned OPTION EXPLICIT, ruleset 2026.10.075

FBL300 now reads accepted module language and explicit-variable state from
the compiler. It no longer guesses those states from source directives.
Committed OPTION receipts, accepted source constructs and fresh FILE digests
establish the complete observation before findings are published. Modern fb,
inactive options, macro definitions and empty/configuration-only modules stay
quiet. Includes and actual macro invocations follow the compiler. A late
accepted OPTION EXPLICIT satisfies the final-state policy without claiming
that earlier implicit declarations were checked retroactively. Native
declarations and labels count as module content; this adaptation from VBA is
documented in [OPTION EXPLICIT checks](OPTION-EXPLICIT-CHECKS.md).

The final build passes eight complete affected suites, 71 focused cases,
five shared checks and four native controls. An undeclared variable under
OPTION EXPLICIT is rejected by the compiler. Twelve distinct changed inputs
have zero bounded-lint errors and 21 reviewed warnings. Linux/Win32 product
frontends pass, not native Linux execution. Neither the 73-suite aggregate
nor the entire broad proposed suite is claimed freshly passed. FBC was not
rebuilt or replaced for this linter-only change.

Installed smoke gives 1/0/0/0/1 sites for probe, controls, late option and
suppression with/without honoring it. Sources, image hashes and evidence are
pinned in UPSTREAM-AUDIT-075-INSTALL.json. Only Rubberduck OptionExplicit moves
from partial to mapped, reducing unfinished entries from 848 to 847. The next
item is compiler-owned assigned-BYVAL parameter writes. Its FOR initialization
probe exposed a real read-only access-role gap, not a reason to retain a
source-parser approximation. The full audit remains active.

## Checkpoint 101: compiler-owned parameter writes, ruleset 2026.10.076

FBL-DATA-004 now follows original accepted formal modes and canonical G/H
body-variable identities. Optional schema-27 direct-source-write=0/1 receipts
retain actual assignments before runtime lowering, including FOR, SWAP,
READ, INPUT, LINE INPUT, GET, MID and LSET/RSET. Generated identifiers retain
write identity without gaining fabricated physical binding ranges. FOR
initialization is a source write, not a read of the incoming counter value.

The previous local-header, spelling and FOR-counter approximation is removed.
Public, private, member, foreign and generated definitions use one policy.
BYREF, descriptor, pointer-target, field/index and unknown callee effects are
not BYVAL input-copy replacement. Reporting requires current captured FILE
digests, complete original/canonical/body proof and actual declaration-name
or macro-invocation sites. Missing selected evidence fails atomically; no
compiler-less fallback or automatic calling-convention edit remains.
See [parameter-write checks](PARAMETER-WRITE-CHECKS.md).

The final bytes pass 63 dedicated cases, six shared checks and twelve complete
affected suites. Two native controls preserve caller values; old and new
compilers both reject BYREF FOR counters. Eleven focused compiler methods
pass across GCC, GAS64 and LLVM. There are 125 compiler test definitions, not
a new full-run claim. Ordinary emitted C is byte-identical and the old .075
client accepts the additive facts. Twenty distinct bounded-lint inputs have
zero errors and 177 reviewed warnings, chiefly existing internal include
state and unchanged compiler/linter maintenance advice.

Installed linter and both SDK compiler names are independently checked against
UPSTREAM-AUDIT-076-INSTALL.json: 102 source pins, 17 support pins and 13 compiler
pins match. Installed smoke gives 21/0/3/0/1 parameter-write sites. Only
Rubberduck AssignedByValParameter becomes mapped. Pylint R1704 and Ruff PLR1704
receive corrected scope notes and remain partial. The backlog falls from 847
to 846; the entire audit remains active. Native Linux execution, the entire
broad proposed suite and a fresh 74-suite aggregate run are not claimed.
Scratch remained on E: and the existing candidate/rollback slots were reused.

The next policy distinguishes actual parameter-counter reuse from a fresh
scoped FOR AS variable hiding an argument. Ordinary assignment alone is not
evidence for that narrower proposition.

## Checkpoint 102: loop-parameter identities, ruleset 2026.10.077

New opt-in FBL-DATA-009 distinguishes an actual parameter reused as a FOR
counter from a new scoped FOR AS variable hiding a formal. Compiler-owned
per-statement counter identities, canonical body variables and original
formal names establish those separate propositions. Ordinary assignment,
unrelated globals, other procedures and uninvoked macros are quiet. Actual
macro invocation sites and current FILE digests are required before atomic
publication; unavailable selected evidence fails rather than guessing.
See [parameter-loop checks](PARAMETER-LOOP-CHECKS.md).

The final bytes pass 55 focused cases and eight complete affected suites
across two runs. The original run passed seven suites; a parameter-mode
harness hard-coded the old catalog size. Its assertion now derives unique
catalog identities, and the one-suite repair passed without rebuilding.
Ten compiler methods pass across GCC, GAS64 and LLVM. The 127 definitions
are not a fresh full compiler run. Ordinary emitted C is byte-identical and
the old .076 client accepts the additive schema-27 observations. Native
caller values are preserved; old/new BYREF counters and explicit array
modifiers retain their original grammar rejection. Thirteen bounded-lint
inputs have zero errors and 64 reviewed warnings.

Installed linter and both SDK names match UPSTREAM-AUDIT-077-INSTALL.json.
All 103 source, 17 support and eight compiler pins match independently.
Installed smoke gives 5/0/5/0/1 sites. Pylint R1704 and Ruff PLR1704 move
from partial to mapped, reducing the backlog from 846 to 844. Native Linux,
the entire proposed suite and a fresh 75-suite aggregate are not claimed.
One candidate and one rollback slot per product are reused on E:.

## Checkpoint 103: independent TODO conventions, ruleset 2026.10.078

Six opt-in FBL-DOC-TODO rules separately check attribution, immediate colon,
capitalization, colon spacing, canonical TODO tag and nonempty description.
They consume actual apostrophe, REM and nested block comments, not similarly
spelled literals or arbitrary prose. Decoded UTF-8/16/32 views preserve UTF-16
diagnostic columns. Selected malformed source boundaries fail atomically.
Existing suppression accounting is honored; default profiles remain quiet.
See [TODO comment checks](TODO-COMMENT-CHECKS.md).

Native compiler controls exposed and confirmed a shared lexer correction:
REM followed by punctuation or an unmatched quote still consumes a comment.
The final image passes 41 focused cases and fourteen complete affected suites,
including strings, encodings, suppressions, case and assignment analysis.
Seven bounded-lint inputs have zero errors and 51 reviewed warnings. The build
has no FreeBASIC warnings and twelve reviewed GCC initialization warnings.

The installed .077 GAS64 linter and the trial .078 image both crashed on the
ordinary recurring-logic fixture. A minimal native managed-array descriptor
test reproduces error 19 with both .076 and .077 GAS64 compiler images; GCC
passes. The .078 linter is therefore built using GCC with runtime checks.
The SDK compiler bytes are unchanged; no compiler defect fix is claimed.
The final GCC regression run and installed recurring-logic smoke both pass.

Installed sources and images match UPSTREAM-AUDIT-078-INSTALL.json; all 104
source, fourteen support and eight compiler pins match independently. TODO
smoke gives 21/0/1/4 sites. Only Ruff TD001/002/004/005/006/007 move to mapped;
TD003 issue links remain partial. Unfinished entries fall from 844 to 838.
Native Linux, a fresh full 76-suite aggregate and the whole broad proposed
suite are not claimed. Candidate and rollback slots remain bounded on E:.
The audit remains active; next is the remaining small issue-link policy.

## Checkpoint 104: forward TODO issue links, ruleset 2026.10.079

Opt-in FBL-DOC-TODO-007 independently proves issue-reference syntax on a task
or in following whitespace-adjacent native comments. Another directive,
including HACK, or intervening code, strings, preprocessing or punctuation
ends the association. Preceding links and links owned by a later task cannot
satisfy the earlier task. Unicode decimal digits differ from other numeric
characters. A single pending source site gives linear work; deferred findings
consume suppression on the original task line. No HTTP request, sidecar or
automatic comment rewrite is involved. See [comment policies](TODO-COMMENT-CHECKS.md).

The installed bytes pass 47 dedicated cases and eight complete affected
suites. All 41 other TODO cases also pass with unused-suppression reporting
actually enabled. Two native fixture frontends pass. Six bounded-lint inputs
have zero errors and 59 reviewed warnings; the checked GCC build retains the
twelve reviewed existing initialization warnings and no FreeBASIC warnings.
No compiler was rebuilt or replaced. Publication now shares one reusable
evidence-gated installer rather than separate qualification/install scripts
for every small batch.

UPSTREAM-AUDIT-079-INSTALL.json records the installed images and smoke sites
19/0/1/4. All 104 source, fourteen support and eight compiler pins match
independently. Ruff TD003 moves from partial to mapped, reducing unfinished
entries from 838 to 837. A fresh full 77-suite aggregate, native Linux and the
whole proposed suite are not claimed. The existing GAS64 compiler descriptor
defect remains open; checked GCC is the linter build workaround. The next
small batch is the existing EOF newline policy's wide-source coverage.

## Checkpoint 105: physical wide-source endings, ruleset 2026.10.080

FBL-FMT-001/002/003 now cover byte/UTF-8 and BOM-declared UTF-16/32 in both
byte orders. The cache preserves wide CR/LF/CRLF facts before retaining text;
encoded zero bytes are not terminators. Missing termination, superfluous
Unicode-whitespace blank tails and mixed endings are distinct propositions.
Actual last-line UTF-16 columns, first differing ending sites and original
suppression consumption replace byte-only presentation approximations.
Empty/BOM-only source is quiet. Unterminated blank tails are explicit native
presentation advice. No encoding normalization or sidecar is required.
See [physical source checks](SOURCE-ENDING-CHECKS.md).

The installed image passes 125 cases, six native encoding frontends and
fourteen complete affected suites. The 47 issue-link and 41 comment cases
remain green. Three changed-source lint inputs have zero errors and 23
reviewed warnings. The checked GCC build retains twelve reviewed existing
initialization warnings and no FreeBASIC warnings. FBC is not rebuilt or
replaced. Existing byte views and semantic source coordinates are preserved.

UPSTREAM-AUDIT-080-INSTALL.json records installed smoke 1/1/1/0/0 with exact
wide-file coordinates. All 105 source, eleven support and eight compiler
pins match independently. Pylint C0304/C0305/C0327 and Ruff W292/W391 move to
mapped; unfinished entries fall from 837 to 832. C0328 is a separate required
uniform-ending policy and remains partial, not a mixed-ending defect.
The previous GAS64 compiler descriptor bug remains open; checked GCC is the
linter workaround. Native Linux, a fresh full 78-suite aggregate and the
whole proposed suite are not claimed. Generated smoke sources and successful
scratch were removed; candidate and rollback slots remain bounded on E:.
The audit remains active, taking the next least complex useful policies.

## Checkpoint 106: independent ending preferences, ruleset 2026.10.081

FBL-FMT-008 implements validated CLI/TOML expected-line-ending preferences:
any, lf, crlf or native cr. Default any preserves existing behavior. Each
actual mismatching terminator has its own physical line and suppression;
otherwise uniform files are checked without inventing mixed endings or a
synthetic missing terminator. Compact cache codes preserve byte/UTF-8 and
decoded UTF-16/32 facts without replacing source or semantic coordinates.
CLI precedence, configuration discovery and effective settings are tested.

The installed image passes 166 dedicated cases and fifteen complete affected
suites, including all 125 other ending cases and six native encoding frontends.
The original focused trial incorrectly expected wide-source repair success;
corrected tests preserve the existing exit-2 refusal and unchanged bytes.
No rebuild was needed for that expectation correction. Three changed-source
lint inputs have zero errors and thirteen reviewed warnings. The checked GCC
build has eleven reviewed existing initialization warnings and no FreeBASIC
warnings. FBC is not rebuilt or replaced.

UPSTREAM-AUDIT-081-INSTALL.json records installed smoke 1/0/1/1/0 and exact
wide-file sites. All 105 source, ten support and eight compiler pins match
independently. Pylint C0328 moves to mapped, reducing unfinished entries from
832 to 831. The persistent generator retains the rationale. Native Linux,
the entire proposed suite and a fresh full 79-suite aggregate are not claimed.
The previous GAS64 descriptor bug remains open; checked GCC remains the
linter workaround. Owned successful scratch is removed and executable slots
remain bounded on E:. Next is decoded trailing-whitespace coverage.

## Checkpoint 107: decoded whitespace and value-safe repair, ruleset 2026.10.082

FBL001 now uses a bounded physical source pass for byte/UTF-8 and decoded
UTF-16/32. Each first trailing Unicode White_Space character reports its
actual UTF-16 column. A column array validates the complete declared encoding
before publication; malformed late UTF-8 cannot leave early successful sites.
Legacy bytes, empty/BOM-only inputs, source NUL and actual suppression
consumption retain their meaning. The byte cache and semantic coordinates are
not replaced. Current Pylint C0303 strips tab/vertical-tab/ASCII-space around
CR/LF, not every Unicode whitespace scalar. The shared native policy is a
documented superset, not an invented upstream character-class requirement.

A real native repair regression was found and fixed. FBC accepts incomplete
literals with a warning; trimming their final spaces changed a string value
from length 4 to 1. The old .081 image reproduces length 1, while the guarded
.082 image preserves its exact input bytes and length 4. Shared lexer
boundaries now distinguish typed REM identifiers from comment keywords.
ASCII repair declines unknown literal/keyword boundaries; Unicode-only tails
are advisory and wide-source repair retains the existing exit-2 refusal.
See [physical whitespace checks](SOURCE-WHITESPACE-CHECKS.md).

The installed image passes 108 dedicated cases and seventeen complete
affected suites, including all 166 preference and 125 other ending cases.
All 23 non-terminating White_Space scalars are tested on content/blank lines
in six encodings. Five native value executions cover ordinary, escaped, raw
and QB typed-REM incomplete literals plus a safe outside-literal repair.
The separately pinned old/new repair proof adds two native executions and
retains one reusable executable slot. The original focused trial used NOLINT
inside ordinary comment prose; its corrected fixture uses the supported
directive position without another product build.

Six modified source inputs lint with zero errors and 22 reviewed warnings.
The checked GCC build retains eleven reviewed existing initialization warnings
and no FreeBASIC warnings. Neither FBC nor its schema/code generation changes.
UPSTREAM-AUDIT-082-INSTALL.json records installed smoke 1/1/0/0/0 with exact
wide-file sites. All 106 source, twelve support and eight compiler pins match
independently. Pylint C0303 and Ruff W291/W293 move to mapped; unfinished entries
fall from 831 to 828. Both batches this turn complete four entries from 832.
Native Linux, the entire proposed suite and a fresh full 80-suite aggregate
are not claimed. The old GAS64 descriptor defect remains open. Generated
scratch is removed and the audit remains active, with decoded module size
and per-line length policies next.

## Checkpoint 108: physical module budgets, ruleset 2026.10.083

FBL-DESIGN-003 now counts the actual byte/UTF-8 or decoded UTF-16/32 source
unit rather than a raw wide-byte approximation. Blank, comment and inactive
lines count; a final terminator adds no synthetic line. Included headers do
not inflate their root file. Explicit selection audits each supplied native
unit, including external-looking paths, while default style retains the
external-binding exclusion. Findings use physical line one and consume its
suppression. Counts and ranges are bounded, without AST expansion or repair.
See [source budgets](SOURCE-BUDGET-CHECKS.md).

The previous C0302 rationale was incorrect: Pylint also counts physical
source lines, including comments and blanks. Native .bas/.bi units are the
language adaptation, not automatically an incomplete proxy. The persistent
generator now records the verified scope. This closes one actual remaining
entry, not an additional review of every upstream rule name.

The installed image passes 123 dedicated cases, six native encoding
frontends and sixteen complete affected suites. All 108 whitespace, 166
preference and 125 other ending cases remain green. Four modified source
inputs lint with zero errors and nineteen reviewed warnings. The checked
GCC build retains eleven reviewed existing initialization warnings and no
FreeBASIC warning. FBC is not rebuilt or replaced.

UPSTREAM-AUDIT-083-INSTALL.json records installed smoke 1/0/1/0/0 with exact
wide-file sites. All 107 source, ten support and eight compiler pins match
independently. Pylint C0302 moves from partial to mapped; unfinished entries
fall from 828 to 827. Native Linux, the whole proposed suite and a fresh
full 81-suite aggregate are not claimed. The old GAS64 descriptor defect
remains open. Successful scratch is removed and executable slots stay
bounded on E:. The next least complex pair is independent physical
indentation policies; character/display-width line lengths follow.

## Checkpoint 109: independent indentation prefixes, ruleset 2026.10.084

Explicitly selected FBL-FMT-009 tests actual mixed space/tab prefixes;
FBL-FMT-010 independently tests actual leading tabs. Neither proposition
comes from finding a tab anywhere in a file. Byte/UTF-8 and decoded UTF-16/32
share bounded physical source views and real suppression sites. ASCII space,
tab and neutral form feed define the prefix. Non-ASCII whitespace is not
invented as native indentation. Blank/comment/inactive and continuation
prefixes retain their physical meaning, including unterminated blank EOF.
Declared source is validated before any candidate site is published.

The existing broad strict-tabs FBL003 policy remains distinct; FBL009 keeps
its statement-indentation scope and continuation exemption. Default project
behavior is unchanged. Five pinned .083/.084 comparisons verify identical
findings and exits for both old conventions and strict/style defaults. New
prefix policies do not leak into those scopes. Source bytes stay unchanged.
No block-depth inference, sidecar update or automatic conversion is claimed.
See [indentation checks](SOURCE-INDENTATION-CHECKS.md).

The installed image passes 114 dedicated cases, six native encoding
frontends and seventeen complete affected suites. All 123 module, 108
whitespace, 166 preference and 125 other ending cases remain green. The
schema-27 suite passes 110 cases and parameter modes pass all 51. Three
modified source inputs lint with zero errors and thirteen reviewed warnings.
Two new advice warnings concern paired initialized state and the deliberate
neutral form-feed case; neither is hidden or replaced by a meaningless
statement. The checked GCC build retains eleven reviewed existing warnings
and no FreeBASIC warning. FBC is not rebuilt or replaced.

UPSTREAM-AUDIT-084-INSTALL.json records installed smoke 1/1/0/0/1 with exact
wide-file sites. All 108 source, twelve support and eight compiler pins match
independently. Ruff E101/W191 move to mapped through the two real prefix
checks. Unfinished entries fall from 827 to 825; together with .083, this
turn completes three entries from 828. Persistent generator overrides retain
the tested distinctions. Native Linux, the entire proposed suite and a fresh
full 82-suite aggregate are not claimed. The old GAS64 descriptor defect
remains open; checked GCC is still the build workaround. Successful scratch
is removed and one candidate/rollback slot is retained on E:. The audit is
active, with separate character/display-width line policies next.

## Checkpoint 110: independent line-length policies, ruleset 2026.10.085

FBL002 now reports individual physical lines using Unicode character counts,
not a synthetic file-zero aggregate. Its 400-character default remains.
Trailing whitespace, native pragma boundaries and configurable whole-line and
removed-part POSIX regex exemptions have independent evidence. Explicit
FBL-FMT-011 measures display width; FBL-FMT-012 independently applies a separate
budget to actual comment-only lines, including nested blocks. Display width and
UTF-16 source coordinates are not confused. A zero documentation budget disables
that policy. URL, single-word, line-comment SPDX/pragma and optional task-tag
exemptions have positive and negative controls. No wrapping is offered.

Ruff's pinned unicode-width 0.2.2 supplies the exact scalar widths. A native
independent Rust reference agrees with the extracted production lookup for all
1,112,064 valid Unicode scalars, including zero-width marks, supplementary
characters and width-three Khmer. The compact table is reproducible from a
checksum-pinned source archive; its MIT license and provenance are retained.
64-bit width arithmetic also supports 32-bit targets. Regex matching is bounded,
source-NUL-safe and rejects scalar-splitting removals rather than corrupting text.
Candidates are held until declared source and required evidence are valid.

The tests exposed Windows ANSI Command() losing a Unicode pattern as a question
mark. The new text-policy options now use checked native UTF-16 argv conversion,
with LocalFree ownership and surrogate bounds. BMP/supplementary regex arguments
and Unicode task tags pass. General filename encoding is deliberately unchanged.
Short, ordinary character measurements no longer fail merely because a legacy
quote boundary is uncertain; comment-dependent exemptions are never guessed.

The installed image is SHA-256
`7B5D47613452AC13BC50F769AD3981E0A4DC9DC59B5C4AA2EA2D966892920ADB`.
All 18 affected suites pass against those bytes, including 192 focused cases and
six native source-encoding frontends. Earlier fixture-only and lossy-argument
failures remain recorded; the final gate is a fresh complete affected run,
`suite-run-7c40ef69111047cc93122b5128a63ac4`, with no failures. Six installed smokes
produce sites 1/1/1/0/0/0. Independent verification checks 134 installed source,
support and compiler pins with zero mismatches. Bounded self-lint passes four
inputs with zero errors and 35 reviewed, unsuppressed advice warnings. The O2 GCC
build retains 11 reviewed existing warnings and zero FreeBASIC warnings.

The same product source passes Linux and Win32 frontend compilation. Native
Linux/Win32 execution, the entire 83-suite aggregate, the whole proposed suite
and a fresh full compiler contract are not claimed. FBC and its installed SDK
were not rebuilt or replaced. Existing compiler and Haiku work remains untouched.

Pylint C0301 and Ruff E501/W505 move from partial to mapped with persistent
generator rationales. The published inventory is 150 mapped, 375 partial,
447 deferred and 2,130 not applicable, totaling 3,102. The full audit remains
active with 822 unfinished entries. A rescan puts native uppercase numeric
suffix coverage ahead of the larger property-callability work. Successful gate,
fixture and native-probe scratch is removed; one candidate and one linter rollback
remain on E:. Execution policy rejected even the isolated, verified generated-C
deletion. The exact cleanup targets tools/line-length-check.c and
tools/unicode-width-085 remain recorded in the working state, not claimed removed.

## .086 candidate qualification, not publication

The E: .086 candidate completes native whole-suffix presentation and adds two
independent selected inline-comment spacing policies. It passes 143 suffix
cases, two configured legacy controls, 71 comment cases and six native encoding
frontends for each family. The shared native reader accepts expression-owned
schema-27 properties while rejecting dangling and invented owners; all 113
native reader cases and 51 metadata cases pass. All 26 affected suites pass
against fixed linter/compiler hashes, with 567 unchanged gate pins. This is
not a fresh run of the entire 85-suite aggregate. Source lint reports zero
errors across 19 changed sources/controls; its 145 advisory warnings are reviewed.
The checked GCC build retains eleven native warnings and no FBC warnings.

The candidate inventory would be 153 mapped, 374 partial, 445 deferred and
2,130 not applicable, totaling 3,102 with 819 unfinished entries. None of
those three completions has been published. Installed .085 remains unchanged
with 822 unfinished entries. Publication awaits coordination with the other
compiler task and installation of complete parsed-numeric-suffixes receipts.
The current compiler source snapshot is not qualified: its fixed-image full
131-method run passed, but parallel source/test edits broke the enclosing pin
guard. No compiler installation or further rebuild is performed here.

Five controls prove conservative physical coverage and missing-capability
refusal with the currently installed producer. Native suffix type/value checks
pass, with old/new ordinary C bytes identical. Old-client acceptance is scoped
to a pure-literal model; assignment-target expression K records are rejected
by installed .085. COMPILER-HANDOFF-086.md records that compatibility issue and
a newly reproduced existing -pp defect: numeric suffix types are lost in
preprocessed text. Both old/new linters correctly refuse changed-program replay.
Neither defect is claimed fixed by this candidate.

The final installed-tree check finds eleven source/support changes outside the
E: batch under C:\fblint. Its main also uses .086, while the executable remains
the unchanged .085 image. This source-branch overlap must be merged and the
release label resolved before installation. Existing .085 receipt hashes are
not rewritten to disguise the source drift; no C: changes are overwritten.

## .087 native layout qualification, still partial

The isolated .087 candidate replaces FBL-STYLE-004's ASCII colon/inline-If
approximation with native statement ownership, written opening tokens and
consumed-ending boundaries. It removes the old classification/detection
helpers and uses pass-local indexes rather than the semantic reader's shared
single-alias slots. Source revisions, scalar boundaries, parent endings,
macro grouping, physical include contexts, suppression sites and publication
budgets are validated before findings are emitted.

All 26 affected suites pass against unchanged fixed images and 568 unchanged
gate pins. The new layout suite passes 66 cases and six native encoding
frontends with each of the pinned E: and installed SDK producers. The previous
143 suffix cases, 71 comment cases, 113 native reader cases and 51 metadata
cases remain passing in this gate. Nine changed-source/control roots lint with
zero errors and 261 advisory warnings, including existing SDK include-cycle
advice; the new sweep's complexity and its intentional two-ended whitespace
trim are reviewed. Semantic self-lint is not claimed. The checked GCC build
has no FBC warnings and retains eleven known native warnings. This is not a
fresh full rerun of the now 86-suite aggregate.

Four separate native-accepted probes still miss header/body co-location,
mixed macro/physical assignment endings, macro-opened declaration closings
and closing-parenthesis-only invocation lines. Those probes are gap evidence,
not successful diagnostic cases. C0321 and E701 remain partial; this batch
adds no completed upstream entry. The E: pending inventory remains 819
unfinished, carrying the three qualified but unpublished .086 completions.
The published inventory remains 822 unfinished. STATEMENT-LAYOUT-CHECKS.md and
COMPILER-HANDOFF-087.md record exact source sites and additive native facts
needed to close the remaining transport gaps.

No shared compiler or installed linter file is replaced. Six production source
inputs change on E:, and all 114 compiled inputs remain pinned. A single owned
19,107,516-byte frontend C artefact could not be removed because execution
policy rejected the explicit deletion. It is recorded in working-state.json;
no retry, alternate removal mechanism or executable backup chain is used.

The next easy-first candidate is Ruff B002 repeated unary prefix signs, with
native operator ownership and explicit overloaded-operator controls. The full
audit remains active; source merge and installation are still pending.

## .088 native repeated-sign qualification, still partial

FBL-NUM-040 is an explicitly selected native counterpart of Ruff B002. It
checks repeated built-in unary plus/minus through grouping, spaces,
continuations and constant folding. Native E classification excludes
overloaded calls, including overloads returning a numeric type. EX operand
edges retain ownership after unary-plus elimination. When a macro operand
prevents an inner edge, the actual retained E operation or O dispatch receipt
can still identify it. Logical O receipts after #line classify dispatch;
separate mapped LOC and verified token bytes supply the physical site. MR
operator origins project a mixed generated/physical pair to its validated
normal invocation. No text parser, macro expander or automatic rewrite is
introduced. Default and strict profiles remain unchanged.

The checked GCC/O2 candidate passes all 20 affected suites with 563 unchanged
dependency pins and all 115 production inputs unchanged across compilation
and verification. Its new suite passes 133 cases and nine native controls:
six encoding frontends, Win32/Linux frontends and an executed overload
side-effect control. The gate retains 143 suffix, 71 comment, 66 layout,
113 native-reader and 51 metadata cases. This is not a fresh full rerun of
the now 87-suite aggregate, nor native Linux execution.

Eight changed-source/control roots lint with zero errors and 73 advisory
warnings. The new module's two multiple-initialization readability findings
are reviewed against the existing declaration style. Semantic self-lint is
not claimed. Compilation reports no FBC warning and twelve GCC flow-analysis
warnings, including one on the initialized unary operand cursor; the existing
eleven native warnings are retained. Runtime checks remain enabled.

The four-case macro probe compiles and loads an accepted model. Sites on
lines 11 through 13 are detected; the wholly generated pair on line 10 has
no native unary graph and remains a real gap. B002 moves from deferred to
partial, not mapped. This batch adds no completed upstream entry. Candidate
unfinished remains 819, carrying the three unpublished .086 completions;
published unfinished remains 822. UNARY-SIGN-CHECKS.md,
COMPILER-HANDOFF-088.md and unary-gap-proof-088.json preserve the exact scope.

No compiler source, compiler image or shared installed linter is replaced.
All builds reuse the one candidate slot on E:, generated build intermediates
are removed by the compiler, and test scratch is removed by guarded harness
cleanup. No executable backup chain or new retained whole-linter C dump is
created. The existing policy-rejected cleanup targets remain untouched.
Final free space is C: 11.54 GiB and E: 38.14 GiB. Qualification is recorded
in UPSTREAM-AUDIT-088-QUALIFICATION.json; installation still requires the
separate source merge and compiler-task coordination.

Next, inspect the least complex policy candidates, initially Clippy's
non_ascii_literal and clang-tidy's fuchsia-overloaded-operator, against actual
native coverage before choosing the next implementation. Neither has been
implemented or counted by this batch. The complete audit remains active.

## .089 native operator policy qualification

FBL-DESIGN-011 is an explicitly selected counterpart of
[clang-tidy's fuchsia-overloaded-operator check](https://clang.llvm.org/extra/clang-tidy/checks/fuchsia/overloaded-operator.html).
Canonical F/T contracts identify actual operators independently of spelling,
visibility and include ownership. A prototype and its body count once;
distinct overloads remain distinct. Same-type scalar UDT Let copies are exempt,
including const formals and resolved aliases. BYDESC arrays and pointers are
not scalar copies. Ordinary overloaded routines and built-in uses are not
operators declared by this policy. Default, strict and style profiles do not
gain the restriction, and no API is automatically rewritten.

Native DCL keywords anchor ordinary declarations. BLK/MR ownership recovers
actual invocation sites for generated bodies without declaration extents.
Generated prototypes with contracts but no exported source anchor receive
explicitly unlocated findings, not guessed coordinates or a successful empty
result. The compiler's current `compiler` origin can mean that a collapsed
macro declaration was not marked as declared. It is not proof of synthesis.
The pinned compiler's synthesized copy operators are excluded by resolved
signature; runtime-owned operators are excluded separately. Pass-local indexes,
fresh byte/digest checks, encoding-aware spelling checks and bounded atomic
publication retain the existing semantic reader's architectural boundaries.

The initial affected run was stopped after discovering an optional-compiler
style regression and a separate native BYDESC copy counterexample. The style
layout check now skips unavailable native facts for implicit optional review,
while explicit selection or require-semantic still reports an analysis failure.
The copy exception now requires byref/byval scalar passing. Both repairs are
in production before the final build and fresh gate; the interrupted run is
not used to qualify this candidate.

The final checked GCC/O2 image passes all 16 affected suites with 560 unchanged
dependency pins and 116 unchanged production inputs. The dedicated operator
suite passes 99 cases and eight native frontends: six source encodings and
Windows/Linux target frontends. Three retained native probes independently
compile, load accepted models and produce six, one and one policy findings.
They cover two honest unlocated prototype sites, a nested macro carrying the
misleading origin label and the repaired descriptor-array exception. The gate
also retains 69 layout, 133 repeated-sign, 113 native-reader and 51 metadata
cases. This is not a fresh full rerun of the now 88-suite aggregate, nor native
Linux execution.

Nine changed-source/control roots lint with zero errors and 73 advisory
warnings. Semantic self-lint is not claimed because the existing compiler
preprocessing suffix defect remains open. The new module's six advisories are
reviewed: two initialized-declaration style findings, one complexity finding,
one accepted-contract array-bound assumption and two intentional native-ID
lower-bound findings. Compilation has no FBC warning and retains twelve known
GCC flow-analysis warnings. Runtime checks remain enabled.

The operator entry moves from deferred to mapped. This batch closes one new
upstream entry. The candidate inventory is 154 mapped, 375 partial, 443 deferred
and 2,130 not applicable, covering 3,102 entries. Candidate unfinished falls
from 819 to 818, carrying the three qualified but unpublished .086 completions.
Published unfinished remains 822. Existing layout, wholly generated unary and
preprocessing-suffix gaps are not recounted as successes.

OPERATOR-POLICY-CHECKS.md documents policy scope and location limitations.
COMPILER-HANDOFF-089.md requests additive declaration/origin-quality facts for
the separate compiler task; those improvements are not fabricated here.
UPSTREAM-AUDIT-089-QUALIFICATION.json records the fixed-image evidence.

No compiler source, compiler image or installed linter is changed. The build
reuses one E: candidate slot, and normal build/test cleanup removes current
intermediates and scratch. Execution policy rejected removal of 3,555,596 bytes
of inspected scratch from the interrupted gate; that directory and the older
rejected cleanup targets remain recorded and untouched. No removal retry,
alternate mechanism, executable archive chain or whole-linter C dump is added.
Final free space is C: 10.56 GiB and E: 38.12 GiB. Installation still requires
merging the concurrent C: source changes and coordinating with the compiler
task.

Next, probe fuchsia-default-arguments-declarations using native optional slots
and original declaration ownership. A callee having optional formals does not
prove that a particular call omitted arguments, so the related calls policy
must have separate evidence. Neither next entry is implemented or counted.
The complete upstream audit remains active with 818 unfinished candidate entries.

## .090 original default-declaration policy qualification

FBL-DESIGN-012 is an explicitly selected counterpart of
[clang-tidy's fuchsia-default-arguments-declarations check](https://clang.llvm.org/extra/clang-tidy/checks/fuchsia/default-arguments-declarations.html).
It reports each written parameter default using original native initializer
ownership and parser-owned formal-declaration receipts. Optional parameters
are valid FreeBASIC. This is a project restriction, not a correctness claim,
and default, strict and style profiles do not acquire it. No API is rewritten.
The separate policy for calls that omit arguments is not implemented or counted.

The original identity is important. A required prototype followed by a body
that writes a default can compile successfully while the merged signature
discards that default. Its original H initializer relationship survives and
the new rule detects the writing. A body that only inherits a prototype default
does not count again; two explicitly written defaults do. BYDESC `= Any` is not
an optional initializer. Runtime and synthesized signatures without a written
formal receipt remain excluded. The pass keeps its indexes local and publishes
only after bounded ownership, source-digest and spelling checks succeed.

The dedicated suite passes 118 cases and eight native frontends, including
six source encodings and Windows/Linux targets. Cases cover ordinary and unnamed
formals, prototypes, bodies, included and foreign declarations, callbacks,
constructors, private methods, merged defaults, generated declarations and
multiple generated formals sharing a source anchor. A missing exported anchor
produces an explicitly unlocated finding instead of a guessed site. Suppression,
independent consumers, source-error atomicity and unchanged fix bytes are tested.

The retained native probe independently compiles and loads an accepted model.
It confirms ten written-default sites, including the discarded body-only case.
Nine native default-argument nodes also distinguish actual omission from an
explicit argument whose value equals its default. Those nodes do not supply
ordinary Sub calls with a directly owned physical site. Call policy remains
unfinished rather than pairing references and AST calls by order.

The final checked GCC/O2 candidate passes all eleven affected suites with 556
unchanged dependency pins and 117 unchanged production inputs. The gate also
retains 99 operator-policy cases, 113 native-reader cases, parameter contracts,
member contracts, target frontends, suppressions, CLI and fix regressions. This
is not a fresh full rerun of the now 89-suite aggregate or native Linux execution.
UPSTREAM-AUDIT-090-QUALIFICATION.json records the fixed-image evidence.

Five source/control roots lint with zero errors and 58 reviewed advisories.
The new module's five advisories are two existing-style initialized declaration
findings, one complexity finding, an accepted-contract array-bound assumption
and intentional native-ID lower bounds. Semantic self-lint is not claimed
because the fixed producer's preprocessing suffix defect remains unresolved.
Compilation reports no FBC warning and twelve existing GCC flow-analysis
warnings. Runtime checks remain enabled.

The initial trial exposed a wrong native S-field index and was not qualified.
A premature smoke used the preceding image before the corrected build finished;
it is not evidence for the corrected candidate. A later trial exposed an
unsupported harness option. The harness now uses supported dialect/target
inputs and the actual CSV path field. The final repaired gate is fresh and
complete; none of those preliminary runs is counted as qualification.

The declaration entry moves from deferred to mapped. This batch closes one
new upstream entry. Candidate inventory is 155 mapped, 375 partial, 442 deferred
and 2,130 not applicable across 3,102 entries. Candidate unfinished falls from
818 to 817, carrying four earlier qualified but unpublished completions.
Published unfinished remains 822. The complete audit is still active.

DEFAULT-DECLARATION-CHECKS.md documents policy and location limits.
COMPILER-HANDOFF-090.md records original versus merged defaults and the missing
direct call-origin ownership for the separate compiler task. No FBC source,
compiler image or installed linter is changed. The current compiler source
snapshot is not qualified by these fixed-image tests. Installation still needs
a merge of concurrent C: linter source changes and coordination with that task.

One E: candidate slot is reused. Current generated build files and owned gate
scratch are cleaned normally; no executable archive chain or new whole-linter
C dump is retained. Previously rejected cleanup targets remain untouched.
Final free space is C: 11.62 GiB and E: 38.11 GiB.

Read-only review identified two next audit corrections, neither counted here.
The Google TODO entry still points only to FBL006, despite the separate installed
author/description checks. Its
[current implementation](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/google/TodoCommentCheck.cpp)
also accepts hyphen attribution and has different parenthesis boundaries, so
the existing checks alone do not close it. The fuchsia-header-anon-namespaces
entry incorrectly says FreeBASIC has no anonymous Namespace. It is an
[alias of misc-anonymous-namespace-in-header](https://clang.llvm.org/extra/clang-tidy/checks/fuchsia/header-anon-namespaces.html),
and the FreeBASIC parser accepts an unnamed Namespace. Its native header and
linkage behavior needs verification before correcting that disposition.

## .091 TODO attribution and corrected namespace exclusions

FBL-DOC-TODO-008 adds an explicitly selected native counterpart of
[clang-tidy's Google TODO check](https://clang.llvm.org/extra/clang-tidy/checks/google/readability-todo.html).
It verifies a closed, balanced, nonblank parenthesized owner or colon/hyphen
attribution. An owner is written syntax, not proof that an account or bug exists.
FBL-DOC-TODO-006 independently checks actionable details after the hyphen, so
owner text alone cannot satisfy the description requirement. The original
Ruff-style FBL-DOC-TODO-001 contract is unchanged. Default profiles gain neither
the new restriction nor an automatic author/bug rewrite.

The native convention uses the first whitespace-separated dash, keeps later
dashes in the description and recognizes Unicode whitespace. Lowercase TODO
still has independent capitalization policy; FIXME/XXX/HACK do not gain this
TODO-only attribution restriction. Empty and unfinished owners are not accepted
as complete attribution. Details are required for parenthesized tasks too,
instead of copying an upstream early-return exemption. These differences are
documented native adaptations, not claims to reproduce the C++ regex exactly.

The dedicated suite passes 71 cases and six accepted native source encodings.
It covers independent owner/details selections, balanced/blank/unfinished
owners, hyphenated names and descriptions, original author controls, Unicode
columns, actual comment boundaries, supported suppressions and consumption,
profile isolation, unchanged fix bytes and semantic Windows/Linux controls.
The initial harness incorrectly split inline nested prose into a task fragment;
the next trial placed NOLINT outside its supported directive position. Those
expectations were repaired before the fresh final gate. Neither failed trial
qualifies the product, and neither required a production change or rebuild.

All eight affected suites pass with 553 unchanged dependency pins and 117
unchanged production inputs. Legacy TODO, tracking-link and inline-comment
checks retain 41, 47 and 71 cases. Semantic availability passes 37 cases, with
whole-linter Win32/Linux frontends, CLI, suppression and fix regressions also
passing. This is not a fresh rerun of the now 90-suite aggregate or native
Linux execution. UPSTREAM-AUDIT-091-QUALIFICATION.json records the evidence.

Three production roots lint with zero errors and 23 advisories; the new helper
has none. Seven namespace-probe roots add zero errors and four advisories for
deliberate shared storage and consumer-side include-once protection. Compilation
has no FBC warnings and twelve existing GCC flow-analysis warnings. Runtime
checks remain enabled. Semantic self-lint is not claimed while the fixed
producer's preprocessing suffix defect remains open.

The namespace review changes the audit itself. The old inventory excluded
misc-anonymous-namespace-in-header and its CERT, Fuchsia and Google aliases.
Two rationales falsely denied FreeBASIC anonymous namespaces; the other two
excluded useful native policy because C++ linkage differs. Actual fixed-image
programs accept anonymous headers. One public-header module links and runs;
two independent modules fail with a duplicate LABEL$2::HEADERREAD symbol.
Explicitly private controls link and execute their header initialization twice.
This proves a meaningful header restriction without importing C++ ODR rules
or claiming every anonymous header is defective.

The four false exclusions are reopened as deferred. No header-policy consumer
is counted as implemented. ANONYMOUS-HEADER-EVIDENCE-091.md and
namespace-native-proof-091.json retain source/log pins, actual native exits and
observed output. A further small frontend exports an ST/BLK namespace keyword
site at the real header line; it is produced native evidence, not a completed
linter consumer. The implementation must prove declaration and header ownership
instead of recognizing the compiler's generated namespace-name prefix.

This batch closes the Google TODO entry and reopens four related entries.
Inventory is 156 mapped, 374 partial, 446 deferred and 2,126 not applicable,
still covering 3,102 entries. Corrected candidate unfinished is 820: 817 minus
one completed entry plus four false exclusions. Published inventory remains
unchanged at 822 unfinished. The complete audit remains active. The four
reopened entries share one anonymous-header analysis.

No compiler source, compiler image or installed linter changes. One E: linter
candidate slot is reused, with one build for the actual production change and
normal generated-file/gate cleanup. Guarded removal of four small current
namespace objects and two probe executables was rejected. Their 217,650 bytes
remain recorded and untouched, with no retry or alternate removal mechanism.
No binary backup chain or new whole-linter C dump is retained. Free space at
qualification is C: 11.43 GiB and E: 38.06 GiB.

Next, implement and verify the anonymous-header policy against those real
counterexamples and parser-owned keyword sites. Current source snapshots and
shared installation still require coordination with the separate compiler
task. The independently unfinished default-call policy is not recounted as a
success, and FBC remains outside this goal's edit/build scope.

## 2026-10-08: Qualify native floating FOR counters

Ruleset 2026.10.122 replaces the earlier FBL-LOOP-010 header approximation with
accepted FOR/counter identities and native symbol-value types. The September
entries above describe historical implementations; their no-semantic fallback
and header limitations no longer describe this rule. Aliases, implicit and DEF
typing, qualified and continued headers, inline statements and macro origins
are covered without a second parser. An optional older producer can leave the
rule unavailable; explicit requests and damaged capable evidence still fail.

The private image passed 42 product cases and all ten selected regression
suites. These qualify the common floating-counter proposition for
bugprone-float-loop-counter, cert-flp30-c and
clang-analyzer-security.FloatLoopCounter. No particular stall is proved, and
there is no automatic loop rewrite. See
[the implementation and verification notes](FLOATING-FOR-AUDIT-122.md).

The verified open count changes from 797 to 794: 429 deferred and 365 partial,
with 184 mapped and 2,124 not applicable out of 3,102 entries. Infrastructure
changes, a fixed-stack bounds repair and test-harness corrections are not extra
closures. The full 117-suite aggregate and native Linux/DOS execution are not
claimed. FBC and shared installations were not rebuilt or replaced. The audit
remains active.

## 2026-10-08: Qualify native duplicate trimming patterns

The concurrent credential-family qualification closed Ruff S105, S106 and S107
before this batch, taking the authoritative ledger from 794 to 791. This batch
retains those dispositions and implements the shared duplicate-character-set
proposition for original compiler-resolved Trim/LTrim/RTrim Any calls. It
replaces the earlier printable-ASCII source scan with bounded native byte and
wide-unit values, including constant constructors and target layouts.

The final private image passed 46 trim cases, 79 full rounding cases and all
fourteen selected suites. Pylint E1310 and Ruff B005/PLE1310 close together:
791 to 788 open, comprising 426 deferred and 362 partial entries. There are
190 mapped and 2,124 not applicable entries out of 3,102. Inherited malformed
range/type repairs and test setup corrections are not additional closures.
See [the implementation and verification notes](TRIM-PATTERN-AUDIT-123.md).

Macro calls after #line expose a documented producer export failure. The
linter explicitly refuses unavailable analysis rather than publishing partial
findings. No FBC changes, shared installation, native Linux/DOS execution or
fresh full aggregate are claimed. One private candidate slot is reused. The
audit remains active; the latest count is the hash-checked ledger, not older
working-state or installed-release checkpoints.

## 2026-10-08: Qualify native close-on-exec calls

Fourteen clang-tidy descriptor checks close through one shared native C ABI
policy, taking 788 to 774 open. It replaces the one-line flag-name scan with
decoded aliases, selected callees, formal identities, native bit proofs and
C-terminated modes. The old private recognizers are removed.

The fixed image passes 33 product cases and ten selected surrounding suites
after a C-format test setup repair. Native model checks cover Linux i686,
x86-64, ARMv7-A and AArch64, Android ARMv7-A and four source dialects. No FBC
change, installation, complete aggregate or native platform run is claimed.
The separate newer producer rejects the full fixture as model-invalid and
remains unqualified; no partial findings are published.
See [the policy and evidence](CLOSE-ON-EXEC-AUDIT-124.md).

## 2026-10-08: Native security APIs and the hidden receiver repair

A real instance method aliased open exposed a shared C ABI eligibility
defect. The fourteen .124 descriptor mappings were reopened, raising the
checkpoint from 774 to 788. The common query now excludes hidden receivers
and validates Win32/Win64 calling conventions independently of source names.

FBL-SEC-009 and FBL-SEC-013 now use native aliases, formals, selected
arguments and physical source receipts. Their shared policy closes seven
command-processor and BSD API catalog entries. Fourteen close-on-exec
mappings are requalified, not counted as new implementations. The resulting
767 open is a net seven fewer than this batch's original 774.

The same final image passes 38 new-policy cases, 33 close-on-exec cases and
all twelve selected suites. Tests include native Linux and Win64 frontend
models, CDECL/ByRef/size_t controls, null defaults, method lookalikes,
macro argument locations, repeated callees and atomic missing-receipt
refusals. Test-only declaration repairs did not trigger extra linter builds.
FBC and shared installed executables remain unchanged. No fresh full
aggregate or native Linux execution is claimed.
See [the implementation and qualification](NATIVE-SECURITY-CALLS-AUDIT-125.md).

## Qualify original procedure result types

The .129 fixed private image replaces FBL-DECL-020's signature approximation
with original compiler-parsed Function header receipts. It covers accepted
legacy definitions and prototypes, merging, actual visibility, namespaces,
includes, continuations and macro headers. Explicit AS and supported suffixes
are controls; no result type or ABI is rewritten.

Rubberduck ImplicitVariantReturnType and Ruff ANN201/ANN202 close as useful
omission counterparts. Ruff ANN204/ANN205/ANN206 receive separate native
grammar dispositions, not three additional implementations. The resulting
745 open is six fewer than 751: three mapped and three not applicable.
The net reduction from 811 is 66 completed reviews, not 66 new diagnostics.

All 62 focused cases and fifteen selected suites pass on the same image.
Both producer reader checks pass 113 cases. Default ownership survives
canonical merging, generated unnamed formals keep honest provenance and
original IIf operand roles survive folding. Numeric-only assignment receipts
are not imposed on pointer/string defaults. Shared repairs add no closures.

The source-only snapshot contains 176 production inputs and 4,963,451 bytes.
Thirty-five owned regenerable probes are removed, retaining source and proof.
No compiler change, installation, fresh full aggregate or native Linux
execution is claimed. See [the policy and qualification](PROCEDURE-RESULT-AUDIT-129.md)
and the [hash-checked count](audit-progress.json).

## Qualify original declaration names

The .130 private image replaces merged-signature and physical-header name
approximations with original compiler receipts. Raw procedure ownership and
prototype/definition roles keep unrelated headers separate, even when several
come from one expansion or merge into the same canonical symbol. Generated
names report at verified introducing invocations; ordinary missing receipts
still fail selected analysis.

Ruff E741/E742/E743 and Clippy duplicate_underscore_argument/min_ident_chars
are five complete FreeBASIC counterparts: 745 to 740. The net reduction from
811 is 71 reviews. clang-tidy identifier-length remains partial. All 69
focused cases and fourteen affected suites pass on one image. This is private
qualification, not installation, a fresh full aggregate or native Linux
execution. FBC is unchanged.

See [the scope and evidence](ORIGINAL-NAMES-AUDIT-130.md) and the
[hash-checked count](audit-progress.json). Rejected cleanup targets remain
explicitly recorded rather than being reported as removed.

<!-- end of UPSTREAM-RULE-AUDIT.md -->
