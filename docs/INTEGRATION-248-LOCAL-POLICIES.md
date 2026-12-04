# Installed local semantic policies, 2026.10.248

Project: fb-linter

File: `INTEGRATION-248-LOCAL-POLICIES.md`

Purpose: Record nine installed policies from the remaining upstream backlog.

Responsibilities: Product identities, semantic scope, qualification and rollback.

This file intentionally does not claim completion of the backlog, whole-tree
compiler qualification, or execution of the analyzed target programs.

## Installed identity

The three products share SHA-256
`1633E67D517384BCFB07A5B59998A311BC06DC7069092220A3218A74B2595D6B`.

| Command | Default engine | Diagnostic IDs |
| --- | --- | ---: |
| `fb_lint.exe` | lint | 644 |
| `fb_analyzer.exe` | analyze | 76 |
| `fb_linter.exe` | all | 720 |

There are 272 providers. All nine new policies belong to lint and require
explicit selection. Their compiler facts, reporting, budgets and product gates
use the existing common core.

The compiler and discovery pointer are unchanged. The semantic compiler is
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977`.

## Accepted policies

| Diagnostic | Upstream entry | Native predicate |
| --- | --- | --- |
| FBL-PTR-047 | clang-tidy readability-delete-null-pointer | Sole Delete under a matching null/non-null pointer guard |
| FBL-STR-029 | clang-tidy bugprone-string-literal-with-embedded-nul | Decoded literal NULs at terminated-string boundaries and suspicious escapes |
| FBL-DESIGN-019 | clang-tidy readability-static-accessed-through-instance | Selected static member accessed through an instance |
| FBL-API-031 | clang-tidy bugprone-posix-return | Negative comparisons against a nonnegative POSIX/pthread status contract |
| FBL-SEC-032 | Clang security.insecureAPI.rand | Exact weak C generator contracts on Apple/BSD targets |
| FBL-SEC-033 | Clang security.insecureAPI.UncheckedReturn | Discarded status from selected privilege-changing C calls |
| FBL-STR-028 | Clippy string_add_assign | Dynamic String self-update, including outside loops |
| FBL-LOOP-024 | Pylint R3501 | Constant-true loop with a leading conditional exit of that same loop |
| FBL-BOOL-038 | Clippy match_bool | Original Boolean SELECT selector with two complete clauses |

These use compiler-selected types, bindings, native operations and physical
origins. They provide no automatic rewrites. Receiver effects, CASE evaluation,
loop transfers, alternate arms and cleanup remain explicit in the advice.
FBL-STR-008 retains its existing loop-performance policy; the new String rule
adds the separate, explicitly selected readability preference.

The prepared handoffs retain primary upstream sources and exact revisions.
`stage3-policies/inventory-spec.json` records each reviewed predicate and its
limits. Unresolved callable identities, mutable-string propagation and unknown
storage are not inferred from spelling. This release uses the existing bounded
model; it does not add a general symbolic-execution engine.

The inventory is now 409 mapped, 276 partial, 286 deferred and 2131 not applicable:
**562 open of 3102**. The complete goal ledger retains all 586 starting identities,
with 24 complete. Nine entries closed in this batch; none was dismissed as
inapplicable. The constructor aggregate/inheritance/completeness gaps remain open.

## Qualification

Evidence is under `build/backlog-20261021/stage3-policies/`:

- `rule-qualification.json` seals the optimized products and all 507 build inputs.
- `qualification.json` passes all nine original controller groups, including
  their refusal assertions. The original expected sites are unchanged.
- `edge-qualification.json` passes seven further groups covering real POSIX/CRT
  bindings, random API ABI/statement forms, privilege contracts and String,
  loop-guard and Boolean-SELECT boundaries.
- `standard-controls.json` passes CLI, context-cache, FFI and maintained policy
  suites. The new maintained suite has 45 controls and 123 exact positive sites;
  the existing FFI suite still passes 21 controls and 64 findings across twelve
  target/transport runs.
- `old-manifest-controls.json` passes eleven controls and twenty positive sites
  using the old adoption manifest after the runner was extended.
- `source-lint-review.json` records strict source-only lint of 24 BASIC inputs:
  zero errors, two reviewed warnings and zero informational findings. The
  warnings concern a weak-random header mentioning secret intent and an atomic
  single-literal macro in the NUL probe. Both were already reviewed in their
  prepared handoffs; their accurate source and raw diagnostics are preserved.
- `promotion-controls.json` proves actual replacement and forced sharing-failure
  restoration in an owned miniature tree, with public products unchanged.
- `installation.json` and `installed-controls.json` record real promotion and
  seven installed controls. Default commands produce 57 expected warning/info
  findings through automatic compiler discovery.
- `inventory-acceptance.json` credits exactly nine closures. The actual inventory
  reducer passes fresh/stale/current scenarios for all 25 persisted dispositions.
  The CSV, dashboard and full goal ledger agree.

`test_policy_adoption.ps1` is registered in the normal runner (218 suites). It
reuses `test_upstream_adoption.py` with an optional manifest, per-case severity
and exact column oracles. Fixture positions come from independent source markers,
not linter output or model rows. The existing manifest retains its defaults.

Legacy Python controls preload the matching 27-primitive reference reader.
Three embedded-NUL reference pins follow the runtime move from `src/rtlib/` to
`src/rtlib/strings/`; original packets and diagnostic assertions are preserved.
Concurrent compiler work and its newer datatype table remain separate from this
pinned compiler/linter qualification. No target probe program was executed.

## Rollback and accounting

The guarded promoter retains the previous shared image at
`build/backlog-20261021/stage3-policies/installed-2026.10.247-fb_linter.exe`, SHA-256
`38F32CD9825567CC94830A220CC3F3011013A237E4519E4EC2D1DB770967ECBE`.
It identifies .247. Installation records `InstalledControlsPending: false`.

`audit-tools/accept_installed_coverage.py` now owns repeated acceptance
bookkeeping. It consumes reviewed dispositions, verifies installed proof and
current inventory identity, preserves all starting entries, updates generator
input and progress together, and keeps bounded preimages for restoration. It
does not decide coverage or install programs. The real inventory reducer checks
the resulting data. The [previous release](INTEGRATION-247-FFI-COVERAGE.md) and
[architecture investigation](ANALYSIS-ARCHITECTURE-20261021.md) retain their own
identities, measurements and limits.

<!-- end of INTEGRATION-248-LOCAL-POLICIES.md -->
