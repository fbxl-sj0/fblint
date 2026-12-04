<!--
Project: fb-linter installation evidence
File: INTEGRATION-245-ARCHITECTURE.md
Purpose: Identify the installed product boundary and its qualification scope.
Responsibilities: Reproducible commands, identities, runtime evidence and rollback.
This file intentionally does NOT claim Clang equivalence or full project qualification.
-->

# Installed architecture checkpoint, 2026.10.245

`C:\fblint\fb_lint.exe`, `fb_analyzer.exe` and `fb_linter.exe` are installed from
one optimized, multithreaded core. Each has SHA-256:

`1fdf5200e9ea6fc47e487f280c11fa6222216c505dfb7177ed4684971eb7f5ed`

| Command | Default | Contract |
| --- | --- | --- |
| `fb_lint.exe` | lint | 627 source/local semantic diagnostic IDs |
| `fb_analyzer.exe` | analyze | 69 stateful IDs; accepted compiler models required |
| `fb_linter.exe` | all | Existing combined behavior, 696 IDs |

Use `--engine` to override the default and `--list-checks` to inspect the ordered
provider registry. The analyzer refuses source-fix mode. The combined command
also owns global unused-suppression auditing across both products.

```powershell
C:\fblint\fb_lint.exe --profile strict --honor-suppressions project.bas
C:\fblint\fb_analyzer.exe --honor-suppressions project.bas
C:\fblint\fb_linter.exe --engine all --enable-check-profile --format jsonl project.bas
```

The existing `fb_linter.compiler` discovery pointer and semantic compiler are
unchanged. The compiler SHA-256 remains
`4b11c8545b2fd1ab4156f265d7fec28fdf33d30a45fc72231790556a1377d977`.
Installed controls deliberately omit `--compiler` and prove accepted models,
actual tab/uninitialized-read/leak findings, product defaults and exact normal
finding partition. They pass with the installed images.
Installed strict source-only lint of all 22 changed BASIC source/test files
reports zero errors, warnings and informational findings. Canonical and vendored
binary contracts match.

The final image passes nine selected integration suites: product CLI, compiler
diagnostics, context caching, semantic-core caching, architecture contracts,
diagnostic-record contracts, external bundles, internal parallelism and pointer
semantics. The pointer suite covers 97 cases. The architecture contracts include
profiling, native-call cache ownership/budgets, binary/text and jobs 1/4 parity,
product discovery/cache isolation, flow fixtures, and diagnostic providers after
AST rejection. All 19 producer/consumer transport tests pass on the final image.

The standalone native reader's 468-case qualification is carried forward with
unchanged reader sources. The six later source changes are restricted to the
driver, engine metadata, dispatch and cache/profiling wrapper. Earlier domain
receipts remain recorded against their own image identities. This focused
Windows-host checkpoint does not repeat the prior .244 full 186-root compiler
qualification or qualify every registered/standalone test adapter.

Evidence is in `build/analysis-architecture-20261021/stage4-inputs/`:

- `qualification.json`: final source/image pins, exact suite results and scope.
- `products/build-manifest.json`: all 486 build inputs and the build compiler.
- `installation.json` and `installed-controls.json`: actual installed identities
  and executed controls.
- `production-changes.patch`: production-source changes relative to verified
  original preimages. Shared FBC codec changes remain in the FBC working tree.
- `product-benchmark.json`: preserved findings and alternating CPU/elapsed trials.

The .244 rollback image is retained as
`stage4-inputs/installed-244-fb_linter.exe`, SHA-256
`30b217d31a7be91a6c486b772c6f9630cad2e6e44fa180c845b85e45b4fff867`.
Its executable version check passes. Previous compiler/linter rollback files
remain intact. The installer stages exact bytes and restores replaced targets
on failure; it never replaces the semantic compiler.

The [architecture investigation](ANALYSIS-ARCHITECTURE-20261021.md) explains the
remaining fixed frontend cost and measured limits. The analyzer provides bounded
local analyses; general interprocedural summaries, memory regions, constraints
and path explanations remain future capability work.

<!-- end of INTEGRATION-245-ARCHITECTURE.md -->
