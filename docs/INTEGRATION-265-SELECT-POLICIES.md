<!--
Project: fb-linter upstream coverage
File: INTEGRATION-265-SELECT-POLICIES.md
Purpose: Record native SELECT policies, reader repairs and reviewed dispositions.
Responsibilities: Product ownership, exact validation and remaining proof limits.
This file intentionally does NOT claim a completed backlog or Clang speed parity.
-->

# Native SELECT policies, 2026.10.265

The optimized .265 core is installed as all three public products. Automatic
compiler discovery and product ownership pass 27 controls. Five original upstream
entries close: 118 of the original 586 are complete and 468 remain open. The full
goal remains active.

| Upstream entry | Native disposition |
| --- | --- |
| Clippy single_match | FBL-CASE-014, single ordinary comparison |
| Clippy single_match_else | FBL-CASE-014, eligible alternate body |
| Clippy match_same_arms | FBL-CASE-013, equivalent native CASE bodies |
| CERT exp42-c | Exact alias of existing FBL-MEM-005 |
| bugprone-unused-raii | Inapplicable direct temporary-construction syntax |

The two new checks belong to `fb_lint`, require accepted semantic inputs and
explicit selection, and offer no automatic rewrite. `fb_analyzer` publishes
neither policy. Native comparison domains, selector evaluation, comments, macros,
scopes, transfer targets and local lifetimes are preserved. AS CONST lookup
tables, multiple labels and ranges remain meaningful SELECT constructs. Equivalent
body advice retains intervening overlap barriers and original statement/call/local
identities. Rust destructuring and guards have no direct native CASE syntax.

The original upstream implementations are retained with the frozen qualification
packets. See [single-match policy](https://github.com/rust-lang/rust-clippy/blob/3bab72760884584f001c58f05cfe63c27db5158b/clippy_lints/src/matches/single_match.rs)
and [same-arm policy](https://github.com/rust-lang/rust-clippy/blob/e0c899d9997393d3e017f3e1737c4fa34fed2bde/clippy_lints/src/matches/match_same_arms.rs).

The [CERT alias](https://clang.llvm.org/extra/clang-tidy/checks/cert/exp42-c.html)
corrects an inventory rationale left over from the removed spelling-only rule.
The installed replacement uses compiler aggregate/object-representation facts;
five maintained positive sites and independent controls pass. Related CERT
object/float policies retain their separate scope. The
[unused-RAII predicate](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/unused-raii.html)
excludes objects returned by a function. Current native probes reject its direct
discarded constructor forms and verify named/scoped and returned temporary
lifetimes: 20 native compile/runtime cases at O0/O3 plus six semantic cases.
No warning is invented for the upstream negative.

## Reader correctness and avoided work

An overloaded BYREF index binds the selected operator on its original expression,
while the native storage forest puts it on an opaque CALL below DEREF. Both the
linter and fbc's Python assignment validator now validate that exact relationship,
including declared/native return types. Calls remain opaque. Native runtime probes
at O0/O3 observe both accessor invocations, and fix mode preserves the source.
The previous assignment-suite failure is repaired: all 28 cases now pass.

Same-arm analysis validates the SELECT inventory before constructing body keys.
When no SELECT has a partner arm, no comparison graph or body keys are built.
Actual CLI traces show zero keys for unrelated single-arm SELECTs and two keys
for one eligible pair in a mixed input. The comparison predicate and work bounds
are unchanged. Empty/unpaired paths still verify source fingerprints; stale
source produces an operational failure instead of a false quiet result. This is
a measured reduction in work, with no cross-tool elapsed-speed ranking.

## Qualification and ownership

- Six frozen native/edge/contract groups pass all 87 original controls.
- Seven maintained product suites pass: product_cli, assignment_rules, case_rules,
  analysis_architecture, context_rule_cache, object_copy_policies and select_policies.
- The native schema-27 reader fragment passes 468 cases.
- The new maintained suite has seven modes and 36 finding instances: 35 new-policy
  sites and one existing assignment-reader positive. Installed alias controls add
  five existing memory-policy sites, for 41 selected instances across public controls.
- Eight index-binding and six empty/unpaired fingerprint controls pass actual CLI
  acceptance/refusal. Two native accessor runs and source preservation also pass.
- Strict source review reports zero findings on 21 BASIC inputs.
- Two real miniature promotion/restoration scenarios pass; public postchecks use
  automatic compiler and engine discovery. One .264 core is retained for rollback.
- fbc's current assignment validator and current storage tests pass on GCC, Clang
  and gas64 using the sealed reader ABI matching the installed producer. Broader
  current Python-reader vocabulary work is outside this compatibility test.

There are 624 product source inputs, 798 IDs (707 lint and 91 analyzer), 350
providers (296 lint, 50 analyzer and four shared) and 234 registered suites.
The selected suites do not certify the whole registered suite.

Core SHA256: `6F71E5F14B396855E45683543A18FF30C846A1896F7B1C2F596E866C28B09EC5`.
The semantic producer remains `052B98FA1DC2E258E24C18781A43DAD96A373E3F307689A52F71A29105F06F4B`; compiler discovery, runtime libraries
and its executable are unchanged by this batch. fbc changes are confined to its
reference assignment validator and its storage regression tests.

Receipts are under `build/backlog-20261021/stage20-select-policies`: the optimized
build manifest, `rule-qualification.json`, `installation.json`,
`installed-controls.json`, `inventory-acceptance.json`,
`inventory-reducer-controls.json` and `final-audit.json` record the accepted state.
Detailed original controls and failed preliminary test-harness attempts remain
separate from the successful final qualification. Superseded development images
and the owned test cache are retired after verification, with exact inventories.

<!-- end of INTEGRATION-265-SELECT-POLICIES.md -->
