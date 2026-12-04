<!--
Project: fb-linter qualification
File: INTEGRATION-259-COPY-SOURCES.md
Purpose: Record native copy-source coverage and the paired compiler contract.
Responsibilities: Exact identities, reproducible checks and explicit remaining limits.
This file intentionally does NOT claim full Clang parity or close unqualified concerns.
-->

# Copy sources, 2026.10.259

The optimized .259 core and its paired semantic compiler are installed. Guarded
paired promotion and automatic compiler/product-discovery checks passed. All three
public products reproduce their expected ownership and finding sets.

This batch implements the three native counterexamples retained by .258:

- Local expensive copies from a const reference-returning free function or const
  member getter, including argument-bearing getters and stable formal receivers.
- Expensive read-only ByVal parameters in generated definitions, retaining exact
  definition spelling and invocation sites across prototypes, nested wrappers and
  two parameters at one invocation.
- Rank-one String, UString and UDT array formals, using native descriptor/body
  variable identity and the existing traversal, mutation and lifetime guards.

Qualification exposed an unsafe recommendation when a macro mutated a parameter.
Ordinary B/ACC bindings do not represent generated variable/member occurrences.
The shared macro-access reader now validates their separate role stream, exact
MR membership and per-module closure. It serves both the copy checks and the
existing configured dummy-name policy, avoiding a second copy of that contract.

The compiler already retains parser occurrence tags internally. Requested
`macro-access` exports now preserve exact tags on surviving native nodes under
`macro-source-access-node-bindings`, with a separate namespace-owned association
count. These are not physical binding ordinals. Cloned nodes can share one source
occurrence; generated cleanup has no tag and stays unlinked. This avoids matching
macro fields by source coordinates or excluding unrelated instances of a UDT.
ByVal UDT lowering can replace the base VAR; the selected FIELD's exact source
role still qualifies that receiver path. Macro-only parameter mutation is carried
without requiring any physical binding for the parameter.

Only the existing `macro-access` request collects these optional observations.
Missing roles, capabilities, associations or closure refuse copy advice. No new
wire record, primitive type ABI, rule ID, provider or runtime library is added.
The compiler changes are confined to semantic access export and capability
publication. New semantic-sidecar tests compare unchanged GCC, Clang and LLVM
emission, full text/binary facts, and the family's omission in reduced, compact
and unrequested captures. Compact controls inspect this family's rows; they do
not certify unrelated compact assignment-location contracts.

The .259 shared core is SHA256
`DBB842A670AD55C2CF6B1858FE59913EA5990A9769D39D9936EB3BB1005B86CC`.
The paired semantic producer is SHA256
`AC388A5E1B5803462BFBA39D3B2C6DC4A0848466ECB731717D0E5191F6B702A2`.
The source count is 581. The core still has 769 IDs (681 lint / 88 analyzer) and
322 providers (271 lint / 47 analyzer / four shared). There are 228 registered
suites. The copy suite now has four maintained fixtures with 55 authored sites;
the configured-source suite also retains the shared macro dummy-use case.

All three upstream entries remain partial. Broader source/lifetime cases have not
been qualified; field/nonlocal array sources are outside the current loop policy.
At the `.259` qualification point, macro ByRef uses remained conservatively
excluded when the retained source role could not prove const/value access.
Every diagnostic requires review of snapshots,
reference lifetime, copy/cleanup effects and ABI. No automatic reference rewrite
is offered. The starting ledger remains 88 complete and 498 open. This batch
claims no new upstream closure, inapplicable classification, full-suite pass or
Clang execution-speed parity.

Evidence is in `build/backlog-20261021/stage14-copy-sources`. Superseded owned
O0 images were retired with hashes and receipts preserved; source trees and
unowned compiler intermediates were not removed.

Qualification on the exact optimized pair passed:

- Twelve Win32, Win64, Linux and binary transport controls retain all 17 new
  authored copy sites and quiet macro mutation/escape cases.
- Twenty macro-access controls cover full/none captures, missing generated-formal
  prerequisites, malformed roles/node links/closures, atomic refusal and the
  shared configured dummy-use consumer.
- Five affected maintained suites: product CLI, configured-source policies (14
  cases), declaration policies (12 cases), flow policies (58 controls, including
  six assembler/C targets) and copy policies (55 sites across four fixtures).
- Strict installed source review reports zero findings across 20 source/fixture
  paths. The focused compiler test covers GCC, Clang and LLVM, unchanged emission,
  text/binary equality and unavailable capture routes. This is a focused compiler
  qualification, not the entire semantic-sidecar suite.
- Five promotion controls include paired installation, sharing failures and
  restoration after replacement. Public checks use the unchanged compiler pointer
  and actual executable names, with no supplied compiler or engine argument.

Eight validations seal 4133 input pins. All 97 installed dispositions
survive fresh, stale and current reducer scenarios. The inventory remains 472
mapped, 256 partial, 242 deferred and 2132 not applicable. The original ledger
remains 88 complete and 498 open; the full goal is active.

The .258 rollback pair is retained in this evidence directory as
`installed-2026.10.258-fb_linter.exe` and
`installed-2026.10.258-fbc-semantic.exe`, with their original hashes pinned by
`installation.json`. Post-install failure restores the previous producer before
the previous consumers.

## Follow-up resolution checkpoint — 2026-12-03 (.297)

The `.297` source no longer excludes every macro ByRef access from
`FBL-PERF-002`. Aggregate macro writes, read-writes, addresses and callees stay
unsafe. A ByRef role can pass only when its exact surviving node association
reaches a selected call argument and the existing formal-mode/copyback checks
establish read-only use. A detached ByRef node does not qualify as a terminal
read.

The source and generated catalog help now describe this boundary. The Linux
candidate is `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_297`, built
with FBC 1.20.5-2 and GCC 15.2.0. Its SHA-256 is
`239749BA53D09EBB1B51D493CF63CA92A06A7BC4F48AA5466A17C8B69B9401F5`.
`--version`, `--list-rules` (881 IDs) and `--explain FBL-PERF-002` report the
expected ruleset and summary. The rule catalog check generated 881 entries and
the check registry matched 431 checks. No focused behavior fixture, whole-tree
suite, Windows executable, or release promotion is claimed. The upstream row
remains partial pending focused behavior qualification and broader
source/lifetime coverage.

<!-- end of INTEGRATION-259-COPY-SOURCES.md -->
