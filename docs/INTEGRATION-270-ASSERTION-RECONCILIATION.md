<!--
Project: fb-linter upstream coverage
File: INTEGRATION-270-ASSERTION-RECONCILIATION.md
Purpose: Record native assertion coverage and the remaining mutable-input gap.
Responsibilities: Installed identities, counterpart evidence and bounded validation.
This file intentionally does NOT claim a complete backlog or Clang speed parity.
-->

# Assertion coverage reconciliation, 2026.10.270

The .270 shared core is installed and accepted: 126 complete / 460 open out
of the original 586 entries. This review closes one entry. All six public
entrypoint controls pass, and three fresh/stale/current reducer scenarios
preserve all 146 persisted dispositions and unrelated reviews.

`clang-tidy/bugprone-assert-side-effect` maps to existing `FBL-TEST-001`.
`Clippy/debug_assert_with_mut_call` advances from deferred to partial and stays
open. No diagnostic ID or provider is added. The current product boundary remains
715 lint IDs, 92 analyzer IDs and 807 combined IDs, with 359 providers.

The existing native assertion visitor follows compiler-selected condition trees
and actual builtin Assert/AssertWarn identities. It reviews calls without the
compiler's `CANBECLONED` contract. It does not infer purity from a routine's body.
Qualified cases include ByRef, transitive, overloaded, member, property, operator,
indirect, foreign and allocation calls, wrappers, continuations, physical includes
and all four dialects. Disabled assertions use the compiler's checked query path.
Redefined macros and user routines with similar names remain distinct.

This is conservative review advice: a warning does not prove that a routine
mutates state. A source call taking `ByRef As Const` still warns. Clippy's narrower
checker leaves immutable-input controls quiet. That precision difference is
retained as an open requirement, rather than hidden by a second rule with the
same broad predicate. The next implementation should add a mutable-input policy
to the shared visitor using selected formal and receiver qualifiers.

The comparison uses [Clang's documented check](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/assert-side-effect.html),
its pinned [implementation](https://github.com/llvm/llvm-project/blob/d9123f24a98a57362cd94ba7610920794fd47514/clang-tools-extra/clang-tidy/bugprone/AssertSideEffectCheck.cpp)
and Clippy's pinned [mutable assertion checker](https://github.com/rust-lang/rust-clippy/blob/3bab72760884584f001c58f05cfe63c27db5158b/clippy_lints/src/mutable_debug_assertion.rs).
Actual local clang-tidy 22.1.7 runs yield three C++ mutation warnings with function
calls disabled and nine with them enabled. Its enabled-call mode also reports a
descendant of `sizeof(call)`, recorded separately in the oracle. Native BASIC
unevaluated size queries stay quiet. C++ assignment, increment, delete and throw
expressions do not map directly to BASIC mutation syntax. Actual Clippy 0.1.96
runs yield the same five expected mutable-call sites with debug assertions both
enabled and disabled, leaving readonly controls quiet. These are behavior
comparisons, with no cross-language elapsed-time claim.

The new maintained suite is registered with the normal test runner. Seven cases
check 47 independently marked findings, quiet controls and narrow suppression.
It shares the existing selected-policy harness. The .270 results and summaries
match .269 exactly. Nine legacy assertion checks also pass after correcting stale
source-only assumptions and annotating compiler-confirmed folded, named and
typed-Boolean constant sites. QB fixtures now use explicit integer truth instead
of an implicit variable named True. The source-binding guard is preserved.

Other retained native proof covers ten assertion contracts, including jobs-four
parity, text/binary transport, suppression/ignore behavior, no automatic rewrite,
atomic refusal for an invalid disabled condition, and two checked runtime
executions. The runtime changes its effect count from zero to three when
assertions are enabled. Two healthy/stale source cases and four capability cases
prove refusal before partial findings. Those contracts ran on .269; .270 changes
only the version and two descriptions in main. The other 646 consumer inputs,
all providers, the reader and the semantic compiler are exact. The preceding
468-case reader/producer qualification is reused on those unchanged identities.

Strict source review covered 23 BASIC file paths, with zero source-policy
findings. Expected semantic findings belong to the diagnostic fixtures. The
metadata explanations and all three private product versions passed. Installed
controls separately check the versions and automatic compiler discovery through
the three public commands, with 19 / 19 / 0 assertion findings for combined,
lint and analyzer ownership. Five generic restoration scenarios are reused with
the unchanged, pinned promotion helper.

One actual optimized core compilation was needed to refresh compiled descriptions.
An earlier build invocation stopped at the stale-documentation check before
compilation. No compiler or runtime library was rebuilt. The first post-install
verifier stopped before controls because it omitted UTF-8 BOM handling; the
corrected verifier and its preserved preimage are recorded separately. Earlier
invalid QB probes, stale expectation failures and a semantic-driver full-link
attempt are uncredited. The checked runtime proof uses producer object generation
and SDK linking without copying a library tree.

Evidence is under `build/backlog-20261021/stage25-assertion-reconciliation/`.
`rule-qualification.json` pins the pre-promotion source graph and proof scope;
`installation270.json` and `installed-controls270.json` record actual .270
promotion and public checks. Earlier .269 review receipts are preserved.
Coverage acceptance lives separately under `acceptance/`, with four bounded
inventory preimages. Historical receipts retain their original image identities.

| Artifact | SHA-256 |
| --- | --- |
| Installed shared core, all three products | `74E637F1A256908CACC3621FA641F1797C911E4B56F8F6EA1B9EA516A78A7172` |
| Unchanged semantic compiler | `A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B` |
| Unchanged compiler discovery pointer | `6157D8441F18187A4D313FF3DEA25544D67853C7BF15630DFDF08105AFC917C3` |
| Preserved .269 rollback core | `B68DA0C341A6D491713446A52F7BC3B1BBFE7EBFB6446CAC468A173F5A29521A` |

The rollback core is `installed-2026.10.269-fb_linter.exe` in this stage. Preserve
the installed compiler when restoring the three core products. Stage22, stage23
and stage24 rollback pairs remain untouched. Staging uses bounded fixtures,
receipts, source preimages and product images, without full source-tree copies.

This is focused Windows qualification. It does not claim a whole-suite run,
native Linux execution, hosted CI, a general symbolic execution engine or a
performance improvement. The [architecture investigation](ANALYSIS-ARCHITECTURE-20261021.md)
and [.269 optional observations](INTEGRATION-269-DEMAND-OBSERVATIONS.md) retain
the measured performance work and its remaining limits. The full goal stays active.

<!-- end of INTEGRATION-270-ASSERTION-RECONCILIATION.md -->
