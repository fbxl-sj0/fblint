<!--
Project: fb-linter native policy integration
File: INTEGRATION-255-NATIVE-POLICIES.md
Purpose: Record installed native policy scope, validation and remaining work.
Responsibilities: Exact identities, product boundaries, full ledger and rollback.
This file intentionally does NOT claim full goal completion or Clang speed parity.
-->

# Installed native policies, 2026.10.255

All three public commands use the same optimized image. The compatibility command
offers 759 IDs, the lint command 675 and the analyzer command 84. There are 312
providers: 265 lint, 43 analyzer and four shared. Field initialization is an
immediate source policy and now belongs to lint. The compiler is unchanged.

Seven entries close in the full original 586-entry ledger: 77 complete, 509 open.
The bulk-copy implementation remains partial. There are no new inapplicable
dispositions in this batch. The 3102-entry inventory contains 461 mapped,
257 partial, 252 deferred and 2132 not applicable entries. All 81 persisted
dispositions survive the real inventory reducer's fresh, stale and current
inputs. The full goal remains active.

| Upstream policy | Native rule | Installed scope |
| --- | --- | --- |
| Ruff PGH003 | FBL-DOC-SUP-008 | Accepted native blanket suppressions; decoded atomic publication |
| Clippy manual_memcpy | FBL-ARR-017 | Partial: proved contiguous fixed-array copy regions |
| Clippy case_sensitive_file_extension_comparisons | FBL-STR-031 | Compiler-bound suffix comparisons and Unicode case properties |
| Clippy field_reassign_with_default | FBL-DECL-024 | Immediate initial field-assignment prefixes after default aggregates |
| clang-tidy performance-type-promotion-in-math-fn | FBL-NUM-052 | Original Single inputs promoted to selected Double C math parameters |
| Clippy similar_names | FBL-NAME-019 | Visible body formals and local bindings with original comparison exemptions |
| clang-tidy readability-trivial-switch | FBL-CF-015 | Native one-label/default SELECT classification; configurable macro policy |
| Clippy unicode_not_nfc | FBL-STR-032 | Original literal source spelling, physical ownership and local precedence |

These policies offer review advice, without automatic code or precision changes.
Native grammar and ABI behavior remain authoritative. The inventory rationale
for each mapping records language adaptations, including positional aggregate
initialization, case-insensitive identifier identities and rejected zero-label
SELECT syntax. Supporting Unicode and original comparison notices are retained
in `src/UNICODE-LICENSE.txt` and `src/CLIPPY-LICENSE-MIT.txt`.

## Scope and complexity fixes

The blanket-suppression rule previously published duplicate findings in fix dry
runs. Its decoded atomic check is now the sole publisher. NFC advice observes
non-ASCII policy precedence per physical site, so a local non-ASCII allowance
does not hide an independent normalization problem. The suppression query has an
optional completion result to distinguish a real allowance from unavailable
evidence without adding global failure state.

Generated bindings are excluded from similar-name reporting and remembered name
history, matching the original visitor. A broader independent fixture exposed
the old extra macro diagnostic. Native parameter receipts also confirmed that
explicit method parameters were already correct; their traversal was preserved.

Suffix, math-promotion, trivial SELECT and NFC checks use validated native rows
without legacy contract or constant projections. Bulk copying, field prefixes
and binding visibility retain their actual contract inputs. The maintained
phase traces enforce these boundaries. This is dependency and coverage evidence,
not a new timing speedup or comparison with Clang. Semantic import remains the
larger measured cost documented in the architecture investigation.

The independently authored dynamic-array copy compiles with checks, executes
eight value assertions and remains undiagnosed. Dynamic storage and bound
ownership must still be implemented for manual_memcpy. Its relevant FreeBASIC
syntax is not classified inapplicable. See `dynamic-bulk-copy-scope.json`.

## Qualification

The exact optimized pair passes 24 retained controller groups with 353
policy scenarios. This includes target and text/binary models, physical source
encodings, include/macro ownership, suppression behavior, real runtime checks,
and destructive/reduced/stale model refusals. Two failed replays were repaired
only for a preserved-export guard and physical fixture-path isolation. Original
failed evidence remains alongside the successful isolated retries.

Fourteen affected registered suites pass. The normal runner registers 225 suites;
this batch does not claim that every suite or a full compiler/platform sweep ran.
The new maintained suite keeps nine independent native fixtures, 87 baseline
findings and 66 controls, including per-site NFC precedence, UTF-16/32, included
source, two-root isolation and unused-suppression accounting. The existing field
suite passes all 132 controls with the reviewed native prefix scope.

The original Rust comparison helper agrees on 122975 pairs, including 62878
similar pairs. The Unicode normalizer passes 20034 conformance rows, 100170
identities, all 1112064 valid scalar identities, 1120 non-NFC singletons and
2054 invalid/boundary assertions. Implementation strict lint is clean. Four
warnings among the 31 reviewed BASIC files belong to deliberately unsupported
suppression and raw Unicode fixtures; their exact sites and reasons are retained.

The build seals all 561 compiled source/catalog inputs. The compiler and all 43
previously qualified canonical source files remain identical. Actual public
commands reproduce all 87 selected baseline findings through automatic compiler
discovery. Six additional installed controls cover default policy selection,
NFC precedence and single publication during blanket fix dry runs.

## Identities and rollback

Shared installed image SHA-256: `70153FA19B6F93A211E9E1B4C68B3A9BDE1124879BB4EAF682EA29A3850E9FAA`.

Unchanged semantic compiler SHA-256: `84ABE34C9D7444732319B03E14E2A5A6555425F4B28449B8511A1106F5E7AE8C`.

One rollback image is retained at `C:\fblint\build\backlog-20261021\stage10-native-policy-review\installed-2026.10.254-fb_linter.exe`, SHA-256 `CC7D33211FFDDAEA3B000DE9DB7164E36B75AEA15BEDC52C036D4E7EB8FE7B69`.
Restore those same bytes over all three public commands together. The compiler
and discovery pointer did not change. Actual isolated promotion and forced
sharing-failure restoration both passed. SDK and source trees were not copied.

Evidence is retained below `build/backlog-20261021/stage10-native-policy-review`:
`rule-qualification.json` seals 14 validations and 1129 exact pins;
`release-packet-controls.json`, `standard-regressions.json`, `installation.json`,
`installed-controls.json`, `inventory-acceptance.json`,
`inventory-reducer-controls.json` and `final-audit.json` retain the corresponding
receipts. `source-lint-reviewed.json` accounts for every source warning.

<!-- end of INTEGRATION-255-NATIVE-POLICIES.md -->
