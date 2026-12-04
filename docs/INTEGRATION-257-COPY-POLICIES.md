<!--
Project: fb-linter native copy integration
File: INTEGRATION-257-COPY-POLICIES.md
Purpose: Record native copy policies, qualification and remaining scope.
Responsibilities: Shared facts, explicit product ownership and honest coverage.
This file intentionally does NOT claim full upstream coverage or Clang speed parity.
-->

# Native copy policies, 2026.10.257

Ruleset 2026.10.257 is installed as all three public entry points. The optimized
core passed guarded promotion and automatic compiler/product-discovery controls.
The compiler executable and its 43 qualified canonical source files are unchanged.

Three opt-in lint rules review nontrivial value copies:

| Rule | Accepted native scope | Remaining native scope |
| --- | --- | --- |
| FBL-PERF-001 | Read-only local String, UString and UDT copies from local sources; exact source initialization and constructor selection | Formal sources and broader const-call use |
| FBL-PERF-002 | Explicit private ByVal String, UString and UDT parameters in closed interfaces; native length queries and unrelated local writes | Ordinary calls and broader interface/body effects |
| FBL-PERF-003 | Exact fixed-array traversal with a read-only local element copy; storage and mutation exclusions | Dynamic-array traversal and broader alias/call use |

All three upstream concerns remain partial. A current native fixture proves
one missing case for each. Relevant FreeBASIC syntax is not classified
inapplicable. The original ledger remains 88 complete and 498 open.

The prepared policies used a 32-byte threshold and excluded types with copy
constructors or destructors. That excluded small nontrivial values while
accepting large plain data. Clang's corresponding checks use nontrivial copy
and lifetime properties. The shared classifier now follows that distinction,
without treating byte size or a default constructor alone as copy-cost proof.
See the primary [copy-initialization](https://clang.llvm.org/extra/clang-tidy/checks/performance/unnecessary-copy-initialization.html),
[value-parameter](https://clang.llvm.org/extra/clang-tidy/checks/performance/unnecessary-value-param.html)
and [range-copy](https://clang.llvm.org/extra/clang-tidy/checks/performance/for-range-copy.html)
policies. Native interface and lifetime differences still require review.

The implementation reuses the type/lifetime reader already required by
FBL-DATA-011. Each accepted root uses a bounded, memoized value-type walk.
Pointers do not enter that walk. Three duplicate aggregate walkers, including
117 lines of recursive classification, were removed from the prepared rules.
This is a structural reduction, not a measured Clang performance comparison.

The compiler already publishes selected constructors and formal-to-argument
identities. A shared input reader validates counted construction coverage
against legacy selections, then pairs the exact destination and original
expression. Const receiver casts are accepted only with native proof that
they perform no value conversion. No source-text initializer guessing or new
compiler format is needed. Global-initialization policies also use the shared
reader; legacy matching now searches within one destination and budgets every
visited record rather than scanning the complete construction list each time.

Qualification on the exact optimized image has passed:

- 13 independently marked sites across Win32, Win64 and Linux exports, plus
  Win64 binary transport: 12 controls, identical expected findings.
- Four damaged-model controls reach the semantic consumer and refuse atomically.
- 37 retained global-initialization and cycle contract controls.
- Twelve declaration regression cases, including both nontrivial-lifetime rules.
- 58 maintained flow controls, including six assembler/C target combinations.
- Strict source lint: 15 changed BASIC inputs and two additional fixture paths,
  with zero findings. Diagnostic subjects are not executed.

Large plain values, default-constructor-only types, pointers, mutated parameters
and caller-storage writes remain quiet. These fixtures check policy boundaries;
they do not prove that an arbitrary proposed alias preserves all program effects.
The rules offer review advice and no automatic source or signature rewrite.

Evidence is under `build/backlog-20261021/stage12-copy-semantics`. The maintained
`copy_policies` suite retains the original expected markers in
`fixtures/copy_policies/copy_cost_boundaries.bas`; it is registered in the normal
runner, which now has 228 registrations. Four affected maintained suites passed;
this is a bounded qualification, not an all-suite run. Seven release validations seal
718 inputs. Public commands reproduce all 13 expected findings with automatic
compiler discovery and correct lint/analyzer ownership.

The three commands share SHA256
`4CE26183CBA5CDF718A8D462090450322B35634FEC91AF11E4F47ADDB93E4EC6`.
They contain 769 IDs: 681 lint and 88 analyzer, with 322 providers
(271 lint, 47 analyzer and four shared). All 576 source inputs are pinned.
The rollback is `stage12-copy-semantics/installed-2026.10.256-fb_linter.exe`,
SHA256 `64BD51C9E2AD0ECB063AC21DA2A5538B817F552008F7392EFCAEB547F21C9B60`.
The 3102-entry inventory contains 472 mapped, 256 partial, 242 deferred and
2132 not applicable entries. All 97 persisted dispositions pass fresh, stale
and current reducer scenarios. There are no new closures or inapplicable entries.

<!-- end of INTEGRATION-257-COPY-POLICIES.md -->
