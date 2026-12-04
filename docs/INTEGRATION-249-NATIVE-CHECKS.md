<!--
Project: fb-linter installation evidence
File: INTEGRATION-249-NATIVE-CHECKS.md
Purpose: Record native check adoption, acceptance and its coverage boundaries.
Responsibilities: Product identities, actual controls, language differences and rollback.
This file intentionally does NOT claim full backlog or platform qualification.
-->

# Native check adoption, ruleset 2026.10.249

Status: installed and accepted. Ten upstream entries close in this batch;
34 of the 586 starting entries are complete and 552 remain open.

The three products share one optimized core with SHA-256
`D8663EC9D838706B85FB1D53E33808B4980B8494EE735B06C2E5F80E190CCBD5`.
`fb_lint.exe` defaults to lint with 647 diagnostic IDs; `fb_analyzer.exe` defaults
to analyze with 85; `fb_linter.exe` preserves the combined 732-ID interface.
The registry has 282 providers: 234 lint, 44 analyze and four shared providers.

| Native counterpart | Diagnostic IDs | Product |
| --- | --- | --- |
| Clang `unix.Vfork` child state | `FBL-SEC-031` | analyzer |
| Darwin deprecated spinlock calls | `FBL-THREAD-003` | lint |
| Clang `security.MmapWriteExec` | `FBL-SEC-028` | analyzer |
| Clippy unreaped child processes | `FBL-PROC-001` | analyzer |
| Clang zero-sized allocation portability | `FBL-API-041` | analyzer |
| Clang `unix.API` argument/storage contracts | `FBL-IO-024`, `FBL-API-042`, `FBL-THREAD-004` | analyzer |
| Placement New capacity and alignment | `FBL-PTR-044` | lint |
| ReDim bounds and allocation overflow | `FBL-ARR-014` | analyzer |
| Stable local infinite-loop conditions | `FBL-LOOP-025` | lint |
| Proved null arguments to ByRef formals | `FBL-API-035` | analyzer |

All twelve diagnostics require explicit selection. Rule and category selectors,
explanations and product ownership remain discoverable through the normal CLI.
For example:

```powershell
C:\fblint\fb_lint.exe --select FBL-PTR-044 --honor-suppressions project.bas
C:\fblint\fb_analyzer.exe --select FBL-SEC-031 --honor-suppressions project.bas
```

The native integral arithmetic/value-flow helpers and reaching-definition
helper are shared query code. They have no independent diagnostic ownership.
Prepared private aliases were removed rather than added to the public catalogue.
Nonnull uses `FBL-API-035` because `FBL-API-034` already belongs to CF null checking.
Darwin owns `FBL-THREAD-003`; Unix API storage owns `FBL-THREAD-004`.

The semantic compiler and discovery pointer are unchanged. Compiler SHA-256 is
`4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977`.
Its matching 27-primitive Python reader snapshot is pinned independently of
concurrent compiler-source work. This batch changes no compiler or runtime source.

## Language and integration corrections

FreeBASIC ReDim uses inclusive bounds. Negative bounds and `0 To 0` are valid;
reversed bounds and target-width allocation overflow are the relevant defects.
The former inventory's unqualified zero-size-array rationale was inaccurate.
FreeBASIC `ReAllocate(pointer, 0)` retains its documented release contract.
The Unix portability checker concerns zero-byte allocation; it is not a blanket
warning about POSIX APIs on non-Unix platforms.

ByRef enforcement uses the address actually passed to the selected formal.
Passing a null pointer variable by reference passes valid variable storage;
passing its dereferenced null value to an ordinary ByRef formal can be invalid.
Clang nonnull declaration attributes and block-based dispatch_once have no
corresponding native FreeBASIC construct to invent.

Darwin qualification exposed and repaired three defects in the older prepared
consumer: Byte/UByte C bool returns were missed, differently named project C
definitions were mistaken for library symbols, and a surviving call binding
hid a removed macro-expression origin. The final consumer checks all three.
Failed receipts remain under their actual superseded image hashes.

The final placement-New controller derives its oracle from source markers.
An older controller still used coordinates from before a six-line header
expansion. Its failed receipt is retained; the final oracle was not derived
from analyzer output. Historical semantic models remain unchanged. Where
producer facts drifted, adapters exported fresh current-producer models and
preserved original source sites, mutations and expected behavior.

## Evidence and limits

Evidence lives under `build/backlog-20261021/stage4-native/`:

- `corrected-products/build-manifest.json` pins the build compiler, all 520
  source inputs and the three identical products.
- `qualification.json` covers seven original native controller groups.
- `additional-qualification.json` covers ten platform, ABI, transport,
  malformed-contract and runtime controller groups. Darwin contributes 38 API
  controls and seven normal-C/ABI contract controls.
- `standard-controls.json` records seven selected maintained suites: product
  CLI, context cache, semantic-core cache, analysis architecture, prior FFI
  extensions, prior local policies and the new native suite.
- The native suite preserves 11 source cases, 55 product/default/source-only
  controls and 83 independently specified positive sites. Its companion
  `contracts.json` preserves seven text-model controls, including five atomic
  refusals, without historical model files or external Python readers.
- Prior policy and FFI fixtures retain 45/123 and 21/64 control/finding counts.
- `source-lint-review.json` records strict source-only checks of 31 changed
  BASIC inputs and fixtures: zero errors, warnings and informational findings.
- `promotion-controls.json` proves both successful three-product replacement
  and restoration after a forced second-target failure, in an isolated tree.
- `rule-qualification.json`, `installation.json` and `installed-controls.json`
  bind qualification, replacement and automatic compiler-discovery controls
  to the actual installed bytes.
- `inventory-spec.json`, `inventory-acceptance.json` and `inventory-reducer.json`
  record the reviewed ten-row accounting and actual generator/reducer checks.

The API subjects are exported and analyzed, not executed on Darwin, Android,
FreeBSD or Linux. The finite infinite-loop edge fixture is also compiled and
run on Windows. No native lock, privilege, mmap or process API is executed by
the acceptance suite. General interprocedural analysis and unknown pointer
extent remain outside these bounded counterparts.

The .248 rollback image is retained as
`stage4-native/installed-2026.10.248-fb_linter.exe`, SHA-256
`1633E67D517384BCFB07A5B59998A311BC06DC7069092220A3218A74B2595D6B`.
The installer stages exact bytes and restores changed targets on failure.
Installed acceptance checks product defaults and all 83 native fixture sites
without supplying a compiler or engine override.

The full goal ledger retains all 586 starting identities. This ten-entry batch
is an increment toward that objective, not completion of the full goal.

<!-- end of INTEGRATION-249-NATIVE-CHECKS.md -->
