<!--
Project: fb-linter remaining upstream coverage
File: INTEGRATION-254-DECLARATION-POLICIES.md
Purpose: Record native declaration policies and their exact qualification scope.
Responsibilities: Product ownership, source contracts, evidence and installed acceptance.
This file intentionally does NOT claim full-path analysis or Clang speed parity.
-->

Ruleset .254 is installed as all three product entry points. Public discovery,
selected policies, defaults and automatic compiler discovery pass. Nine more
starting entries close: eight policy mappings and one language-specific
inapplicable inspection. Seventy of the original 586 are complete; 516 remain
open. The full goal remains active.

| Upstream entry | fblint counterpart | Native policy |
| --- | --- | --- |
| Ruff RUF021 | FBL-BOOL-026 | Original mixed logical operator and operand boundaries. |
| clang-tidy readability-const-return-type | FBL-RET-011 | Top-level Const value results on definitions and standalone prototypes. |
| Ruff CPY001 | FBL-DOC-COPY-001 | Decoded source window, author, size and native regex options. |
| Ruff PIE796 | FBL-ENUM-003 | Existing compiler-owned enum member/value policy, requalified. |
| Clippy items_after_statements | FBL-DECL-033 | Selected local items after ordinary statements. |
| Ruff ANN001 | FBL-DECL-023 | Original named formal types and independent configured exemptions. |
| Ruff RUF066 | FBL-RET-012 | Getter bodies lacking result-producing syntax. |
| clang-tidy bugprone-unused-local-non-trivial-variable | FBL-DATA-011 | Unused nontrivial native locals with include/exclude type patterns. |
| Rubberduck UnderscoreInPublicClassModuleMember | Not applicable | VBA Implements naming restriction; native override dispatch accepts underscores. |

Four new IDs extend existing dispatch and publication boundaries. Boolean grouping,
parameter typing and copyright extend existing policies; enum duplicate values need
qualification rather than another implementation. All adopted policies belong to
the lint product and are explicit selections. The analyzer retains 85 IDs. The
shared catalog has 753 IDs: 668 lint and 85 analyzer. There are 306 registered
providers: 258 lint, 44 analyzer and four shared. The normal runner registers 224
suites; this release qualifies the affected selection rather than all 224.

The property counterpart follows the upstream absence-of-return policy. It does
not prove all execution paths produce a result. Empty stubs, assembly, native
naked bodies and explicit END/ERROR operations remain quiet. Conditional results
are not reported merely because another path might omit a value. Result assignment
and ByRef property forms are accepted by the native runtime controls.

Const value results can restrict member calls on returned native temporaries.
The rule offers review rather than a safe signature change or a claim about C++
move performance. Pointee Const, ByRef and overriding contracts remain distinct.
Standalone prototypes participate; declaration/definition pairs report once.
Expanded definition boundaries remain excluded by default and are configurable.
The consumer compares completed T types with its retained procedure contracts;
early S rows can legitimately carry unresolved types.

Local item advice never moves declarations. FreeBASIC declarations have sequential
binding and scope rules, unlike Rust item visibility. DIM and VAR remain ordinary
storage statements. The nontrivial-local checker excludes trivial, constructor-only,
pointer, reference, static, global and formal controls. Generated cleanup is not a
written use. Type patterns can preserve intentional lifetime guards. There is no
automatic object removal.

The copyright policy uses the first 4096 decoded UTF-8 bytes and decoded file size.
UTF-8/16/32 and scalar/window boundaries are covered. Native TRE regex syntax and
the pinned Unicode property revision are documented adaptations. Explicitly empty
patterns remain configured values. Disabled and unowned policies do not prepare
the copyright source window.

Unused projections are removed from native-index-only policies. Boolean grouping,
local items, parameter typing and property results use the accepted native index
without contract or constant retention. Const results and nontrivial locals retain
the contract tables they use. The maintained tests check actual phase traces and
exact findings, without timing thresholds.

The first projection-removal candidate exposed an indirect helper dependency:
MemorySemanticPhase bounds its phase cache using ContractNodes. The getter policy
now follows the native NP-to-PH edge directly and checks phase and statement owner
agreement. The full fixture rejects the earlier candidate's false warnings on END
and ERROR getters. The superseded candidate remains unqualified and was never
installed; two unused aliases were removed after pinning, reclaiming 17496490 bytes.

The exact optimized image is
`CC7D33211FFDDAEA3B000DE9DB7164E36B75AEA15BEDC52C036D4E7EB8FE7B69`.
All 24 prepared controllers pass: 357 policy scenarios plus eight underscore
review controls, including six native dispatch assertions. Eleven affected
registered suites pass. The new maintained suite has 12 cases, 72 product,
source/default and trace controls, and 73 selected findings. The full getter
fixture checks both missing results and quiet END/ERROR exemptions with no
contract projection. Actual product-directory and atomic replacement/restoration
controls pass. Strict source lint reports zero errors, warnings and informational
findings across 25 BASIC files.

Installed commands reproduce all 73 selected findings through automatic compiler
discovery and product defaults. All 73 durable dispositions, including three preserved partial entries, survive the actual
reducer's fresh, stale and current input scenarios. The authoritative inventory
contains 454 mapped, 258 partial, 258 deferred and 2132 not applicable entries.
`build/backlog-20261021/stage9-coverage-sweep/rule-qualification.json` seals
16 validations and 936 exact input pins. `installation.json`,
`installed-controls.json`, `inventory-acceptance.json`, `inventory-reducer-controls.json`
and `final-audit.json` keep installation, ledger and final identity evidence in
that same owned directory. Source and build snapshots include all 550 compiled
source/catalog inputs.

The semantic compiler remains
`84ABE34C9D7444732319B03E14E2A5A6555425F4B28449B8511A1106F5E7AE8C`.
All 43 previously qualified canonical compiler/test/docs files retain their exact
identities in the main and owned compiler trees. This batch adds no fbc source
change, compiler rebuild or new platform qualification claim. Earlier reader and
ABI qualification is reused only because the producer and contracts are unchanged.

The installation retains one previous consumer image at
`C:\fblint\build\backlog-20261021\stage9-coverage-sweep\installed-2026.10.253-fb_linter.exe`, SHA-256
`2368CC06C2C5747F7A8DAEDC2102B61C82F6880734925243E201DA5BA14AF9DB`.
Restore those same bytes over all three public commands together. The compiler
and discovery pointer did not change. Product-only promotion and forced sharing
failure restoration were exercised in a small isolated tree before installation.
No source tree or SDK backup was duplicated.

The earlier literal call-argument and mixed/non-newline output gaps remain open.
Semantic model import remains the larger measured performance cost. This batch
adds native policy coverage and trace-checked dependency reductions; it establishes
no general throughput improvement or performance parity with Clang tools.

Primary policy references:

- [Ruff logical grouping](https://docs.astral.sh/ruff/rules/parenthesize-chained-operators/)
- [clang-tidy Const results](https://clang.llvm.org/extra/clang-tidy/checks/readability/const-return-type.html)
- [Ruff copyright notices](https://docs.astral.sh/ruff/rules/missing-copyright-notice/)
- [Ruff enum values](https://docs.astral.sh/ruff/rules/non-unique-enums/)
- [Clippy local items](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/items_after_statements.rs)
- [Ruff formal types](https://docs.astral.sh/ruff/rules/missing-type-function-argument/)
- [Ruff getter result syntax](https://docs.astral.sh/ruff/rules/property-without-return/)
- [clang-tidy nontrivial locals](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/unused-local-non-trivial-variable.html)
- [Pinned Rubberduck inspection](https://raw.githubusercontent.com/rubberduck-vba/Rubberduck/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/UnderscoreInPublicClassModuleMemberInspection.cs)

<!-- end of INTEGRATION-254-DECLARATION-POLICIES.md -->
