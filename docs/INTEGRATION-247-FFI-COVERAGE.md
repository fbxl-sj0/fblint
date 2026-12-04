# Installed FFI coverage, 2026.10.247

Project: fb-linter

File: `INTEGRATION-247-FFI-COVERAGE.md`

Purpose: Record the installed imported-allocation, MPI and array-field increment.

Responsibilities: Exact identities, native coverage, qualification and rollback.

This file intentionally does not claim whole-tree compiler qualification,
execution of the analyzed programs, or completion of the remaining-rule goal.

## Installed products

`fb_lint.exe`, `fb_analyzer.exe` and `fb_linter.exe` share SHA-256
`38F32CD9825567CC94830A220CC3F3011013A237E4519E4EC2D1DB770967ECBE`.
Their defaults remain lint, analyze and all. Discovery exposes 635 lint IDs,
76 analyzer IDs and 711 combined IDs across 263 providers.

The semantic compiler remains
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977`.
The shared `fb_linter.compiler` discovery pointer is unchanged.

## Coverage accepted

FBL-PTR-048 now recognizes directly imported C `malloc`, `calloc` and `realloc`
alongside the native allocation intrinsics. The binding must have a compatible
C calling convention, no source body, exact arity, a pointer result and unsigned
pointer-width size parameters. Type comparisons still use the compiler's SizeOf
operand identity. Assignments, fields, returns and casts are covered. Source
lookalikes and incompatible signatures remain quiet.

FBL-PAIR-008 now accepts pointer-valued MPI request handles as well as 32-bit
integral handles, covering the Open MPI and MPICH representation families.
Checked fixed-array coordinates support the compiler's eight-dimension limit,
negative/nonzero lower bounds and contiguous Waitall ranges across rows. Array
fields use the compiler-preserved receiver identity, keeping different owning
objects distinct. A real test exposed false missing-wait reports for an array
field completed by Waitall; the installed fix passes that balanced case.
Unknown aliases and heap extents remain outside the bounded local model.

FBL-INIT-004 now detects untouched fixed arrays declared `= Any` when their
elements are supported scalar or pointer types. Writes through another object
do not initialize This. An element write remains an unknown barrier rather
than proof that the entire array was initialized. Nested aggregate fields,
inheritance and element-completeness proofs remain open, so this upstream entry
stays partial. The existing FBL-INIT-002 model retains its previous array policy.

The [Clang checker inventory](https://clang.llvm.org/docs/analyzer/checkers.html)
describes the allocation and MPI predicates. This acceptance closes their two
previously demonstrated native representation gaps. The inventory now contains
400 mapped, 277 partial, 294 deferred and 2131 not applicable entries: **571 open
of 3102**. All 586 starting identities remain in
`REMAINING-COVERAGE-20261021.csv`, with 15 now complete. No entries were dismissed
as inapplicable in this batch.

## Verification

Evidence is under `build/backlog-20261021/stage2-ffi/`:

- `rule-qualification.json` seals the optimized image and all 498 build inputs.
- `standard-controls.json` passes seven suites: CLI, context/core caches,
  architecture, maintained adoption, FFI extensions and object initialization.
  Object initialization passes 32 cases and 12 exact diagnostic sites.
- The new `ffi_extensions` suite passes 21 controls, including Linux/Win32/Win64
  text models, Linux binary models, product gates and source-only refusal.
  Its twelve native runs produce 64 exact expected findings. The earlier twelve
  adoption probes still pass 61 controls and 102 expected sites.
- Five existing packet controllers pass constructor, MPI and allocator checks,
  including malformed-model and binary/text transport controls. Their expected
  sites are unchanged.
- `source-lint.jsonl` records strict source-only lint of eight changed BASIC
  files/probes with zero errors, warnings or informational findings, honoring
  existing justified suppressions.
- `promotion-controls.json` proves real promotion and forced sharing-failure
  restoration in a small owned tree. It changes no public products.
- `installation.json` and `installed-controls.json` record actual promotion and
  six installed controls. The three commands produce sixteen real findings
  using their default engines and automatic compiler discovery.
- `inventory-acceptance.json` credits exactly two closures. The actual inventory
  reducer passes fresh, stale and current input scenarios for all sixteen
  persisted dispositions; dashboard, CSV and full goal ledger agree.

`test_ffi_extensions.py/.ps1` is maintained and registered in `test_all.ps1`
(217 suites). Its receipts have a separate namespace when suites share a
scratch root. Cross-target model checks do not execute the target programs.
This release qualifies the pinned compiler pair, including its existing
27-primitive ABI; concurrent compiler work was preserved.

## Rollback

The guarded promoter retains one previous shared image at
`build/backlog-20261021/stage2-ffi/installed-2026.10.246-fb_linter.exe`, SHA-256
`83DB2C645CA727FD17BD9B04AF886195317E8E24EBC437756CF957A67C6DED66`.
Its executable identifies .246. Installation records
`InstalledControlsPending: false`. The compiler and discovery pointer are
unchanged. The [previous release receipt](INTEGRATION-246-RULE-COVERAGE.md)
retains its own identities and scope.

<!-- end of INTEGRATION-247-FFI-COVERAGE.md -->
