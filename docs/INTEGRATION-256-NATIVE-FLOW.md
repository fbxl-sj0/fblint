<!--
Project: fb-linter native flow integration
File: INTEGRATION-256-NATIVE-FLOW.md
Purpose: Record installed scope, qualification and remaining coverage.
Responsibilities: Product boundaries, exact identities, original ledger and rollback.
This file intentionally does NOT claim complete coverage or Clang speed parity.
-->

# Installed native flow policies, 2026.10.256

Eleven more entries close in the original 586-entry ledger: 88 complete and
498 open. Both branch-clone entries remain partial. No entry is newly classified
inapplicable. The 3102-entry inventory now contains 472 mapped, 253 partial,
245 deferred and 2132 not applicable entries. All 94 persisted dispositions
survive the real reducer's fresh, stale and current input scenarios.
The complete goal remains active.

All three commands share one optimized core. `fb_lint` offers 678 diagnostic
IDs, `fb_analyzer` 88, and the compatibility command `fb_linter` all 766.
There are 319 providers: 268 lint, 47 analyzer and four shared. The compiler
executable and its 43 qualified canonical source files are unchanged.

| Upstream concern | Native ID | Product and accepted scope |
| --- | --- | --- |
| Clippy if_same_then_else; clang-tidy bugprone-branch-clone | FBL-BOOL-009 | Lint, partial: ordered direct assignment/call sequences across IF arms |
| readability-function-cognitive-complexity | FBL-DESIGN-023 | Lint: original control/logical nesting, written transfers, thresholds and macro policy |
| bugprone-easily-swappable-parameters | FBL-API-001 | Lint: mixable parameter ranges, original names and related-use exclusions |
| readability-make-member-function-const | FBL-METH-009 | Lint: native receiver constness and interface exclusions |
| Pylint W4701 | FBL-ARR-015 | Lint: dynamic array resize/erase during traversal of its bounds |
| clang-analyzer-deadcode.DeadStores | FBL-DATA-006 | Analyzer: local scalar liveness, initialization, joins, loops and final stores |
| clang-analyzer-unix.BlockInCriticalSection | FBL-THREAD-005 | Analyzer: recognized blocking operations in reachable held-mutex state |
| bugprone-spuriously-wake-up-functions; cert-con36-c; cert-con54-cpp | FBL-THREAD-006 | Analyzer: recurring application predicates around native/imported waits |
| cppcoreguidelines-interfaces-global-init | FBL-INIT-005 | Analyzer: direct non-local initializer reads and definition order |
| misc-static-initialization-cycle | FBL-INIT-006 | Analyzer: initialization dependency cycles through complete direct callees |

Seven IDs are new. BOOL-009, API-001 and DATA-006 extend their existing providers.
API-001 replaces the old adjacent same-type block, retaining one publisher.
THREAD-006 preserves the existing Darwin spinlock policy's THREAD-003 identity.
The native consumers follow their shared contract/query helpers in the include
graph; copied forward declarations and private alias IDs are not required.

## Correctness repairs and explicit limits

Optional compiler snapshots exposed an IIf ancestry bug: the old consumer
scored the same nested expression differently with full captures. Alias links
now establish ancestry without adding another written conditional. Independent
scores remain unchanged across 56 selected combinations: empty/full captures,
each single group, every pair and every all-but-one group. Generated C is byte
identical for these combinations with a fixed module identity. This is not an
exhaustive test of all 512 possible combinations.

The assembler backend can delete an assignment and write an operator's left
operand directly. DATA-006 now recognizes the compiler's explicit allocation
flag, exact original destination and write binding, and an existing operand
read. The write occurs after the operand reads in forward execution. Missing
ordinary write links, read links, access roles or required storage contracts
still refuse atomically. Macro-written assignments retain the original
checker exclusion. The ten baseline fixtures contain 90 findings; an earlier
narrative total of 100 was an arithmetic error, not a changed fixture oracle.

The older branch fixture gains one independently reviewed block-IF ELSE site
at 50:5 while preserving all thirteen earlier sites. The older dead-store
fixture preserves its original two sites and now requires five more genuine
dead stores. The self-read remains quiet. Receiver tests separately exercise
optional semantic skipping, mandatory refusal and unavailable macro lexical
facts; damaged models may refuse at import before the receiver rule runs.

Identical nested-control bodies still receive no branch-clone advice. The real
native counterexample executes four cases and remains quiet after installation.
Neither branch entry is closed. Dynamic-array bulk copying also remains open.
Three prepared copy policies still need correction: their 32-byte plain-type
criterion excludes a real four-byte type that invokes its copy constructor
for local initialization, ByVal passing and loop copies. Clang's
[copy-initialization policy](https://clang.llvm.org/extra/clang-tidy/checks/performance/unnecessary-copy-initialization.html)
uses nontrivial copy/lifetime properties. These relevant native cases receive
no new credit and are not called inapplicable.

Native scalar Shared/Static initializers must be constant. Current compiler
probes reject the corresponding dynamic scalar forms. Constructor-selected UDT
initialization is the applicable native form; checked execution confirms local
Static construction at first entry. No automatic source, ABI, synchronization
or initialization-order rewrite is offered.

## Qualification and installation

The exact optimized image passes:

- 115 fresh native target/transport/capture controls and 72 contract controls;
- 17 affected maintained suites, including 53 receiver cases and 61 formal-name cases;
- 58 maintained flow controls, including six assembler/C combinations, plus nine maintained binding-refusal controls;
- 89 older branch checks, 27 older dead-store checks and four checked native language examples;
- strict source review of 29 current BASIC inputs with zero findings;
- public command ownership/discovery controls reproducing all 90 baseline findings;
- two guarded promotion/restoration scenarios and all three inventory reducer scenarios.

All 570 compiled source inputs are sealed by 11 validations and 771 pins.
The runner registers 227 suites; this is a focused qualification, not an
all-suite run. Passing suites were retained on the same exact image while
only corrected/pending suites were rerun; original failed receipts remain.
Model-import costs and the earlier architecture measurements remain distinct
from rule coverage. No new Clang throughput comparison is claimed.

Installed image SHA-256:
`64BD51C9E2AD0ECB063AC21DA2A5538B817F552008F7392EFCAEB547F21C9B60`

Unchanged semantic compiler SHA-256:
`84ABE34C9D7444732319B03E14E2A5A6555425F4B28449B8511A1106F5E7AE8C`

Rollback: `installed-2026.10.255-fb_linter.exe`, SHA-256
`70153FA19B6F93A211E9E1B4C68B3A9BDE1124879BB4EAF682EA29A3850E9FAA`. The promotion helper restores public images
on failure; compiler discovery is unchanged. Seven obsolete owned development/
unqualified images were retired after hash, live-reader and seal checks,
reclaiming 81,651,205 bytes. Sources, manifests, receipts,
the qualified products and the single .255 rollback image remain.

Evidence is under `build/backlog-20261021/stage11-flow-and-copy`: the release
manifest, `rule-qualification.json`, `standard-regressions-final.json`, native
matrix and contract receipts, `installation.json`, `installed-controls.json`,
`inventory-acceptance.json` and `inventory-reducer-controls.json`.

<!-- end of INTEGRATION-256-NATIVE-FLOW.md -->
