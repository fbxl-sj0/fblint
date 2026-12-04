<!--
Project: fb-linter remaining upstream coverage
File: INTEGRATION-250-SEMANTIC-POLICIES.md
Purpose: Record the six-counterpart semantic policy integration boundary.
Responsibilities: Exact rule ownership, qualification and installation evidence.
This file intentionally does NOT claim whole-language or cross-tool parity.
-->

2026.10.250 is installed as all three product entry points with its matching
semantic compiler. The complete goal ledger has 40 of 586 entries accepted and
546 open. All six entries in this batch have installed acceptance.

This batch pairs six upstream counterparts with the compiler observations they
need:

| Upstream entry | fblint rules | Behavior |
| --- | --- | --- |
| Rubberduck StepOneIsRedundant | FBL-LOOP-014 | Review explicit unit steps through native numeric FOR facts. |
| Rubberduck StepIsNotSpecified | FBL-LOOP-015 | Review omitted steps separately from redundant unit steps. |
| Rubberduck ImplicitlyTypedConst | FBL-DECL-018 | Review actual inferred constants with dialect and macro provenance. |
| Rubberduck ImplicitPublicMember | FBL-DECL-019 | Review original default access on routines, properties and named aggregates. |
| Clippy print_stderr | FBL-IO-027 | Review direct selected native CRT standard-error interfaces. |
| clang-tidy bugprone-unhandled-code-paths | FBL-CASE-015, FBL-CF-016 | Review uncovered integral SELECT domains and optional missing final IF alternatives. |

The three new IDs require explicit selection and belong to `fb_lint`. No check
infers debugging intent, deletes output or rewrites visibility. FreeBASIC
SELECT ranges are evaluated in their selected comparison domain. Enum and
unknown domains do not inherit C switch assumptions.

The standard-error policy extends the existing cached native-call projection
with exact physical callee binding locations. This distinguishes two calls in
one statement and keeps an operand macro from becoming the callee's report
site. It does not add a second call graph or a separate cache.

`fixtures/semantic_policy_adoption/manifest.json` preserves six original probes
as eight cases with 68 positive sites. Their expected positions come from the original
controllers and source markers, independently of candidate diagnostics.
`test_semantic_policy_adoption.ps1` runs them through current native compiler
models, including engine exclusion, default-policy and source-only controls.
Original private controllers supply target, transport, suppression, stale
source and damaged-fact coverage. Their current replays are recorded under
`build/backlog-20261021/stage5-policies`.

The installed core is SHA-256
`813DB665CDCD7C6F45A132215625708A0E7F64487E1AB4FCAE151F4C479E33D9`,
with 735 IDs, 285 providers, 650 lint IDs and 85 analyzer IDs. Its 523 source
inputs are pinned in `stage5-policies/qualified-products/build-manifest.json`.
The paired semantic compiler is SHA-256
`352E6E2EB4CF409E165949DBDD2B9B9199EDA1C66BF2235D6C8327348B65E2F8`,
built from the owned current-source checkout based on `0cc10b672`.

The newer compiler inserted native 128-bit types before floating types. The
dedicated semantic build therefore selects the explicit `stable-v1` datatype
ABI, preserving the original 27 slots and appending the two wide types. The
linter also requests that ABI when a selected compiler advertises it. Ordinary
compiler builds retain native IDs by default. Old 27-slot models remain valid;
unadapted native 29-slot models are refused instead of misinterpreted.

The producer adds complete FOR-header explicitness, external-variable linkage,
distinct constant declarator macro origins and the actual aggregate token for
PUBLIC UNION. The linter registers CASE-015's constant-input requirement in the
shared gate used by semantic caches, rather than adding a separate capture path.
Optional hint, declaration-list, keyword and macro-access observations are
default-off and do not award coverage for the eight still-unintegrated entries.

The pair passes all five original controller groups. The native reader passes
468 schema controls with the independent stable reference reader; both identity
kernels pass 49 additional datatype controls. The actual converter passes
147,456 bit-field checks in native-default and stable-default builds. Optional
captures pass all 26 original request controls. Strict source review covers
56 changed BASIC files with zero errors, warnings or informational findings.
All eight selected product/cache/API suites and the separate existing FOR
semantic suite pass. Six additional original edge, family, transport and damaged
contract groups pass. The maintained manifest checks 40 product controls and
68 positive sites. The installed commands reproduce those 68 sites using
automatic compiler discovery and their default engines.

128-bit assignment arithmetic remains outside the linter's 64-bit receipt
contract and refuses analysis. The producer withholds those constant values;
the boundary probe verifies that no truncated value or finding is published.
This is not a claim of 128-bit range analysis.

Paired promotion controls pass five miniature-tree scenarios, including a
compiler sharing failure and a fault after compiler replacement. Consumers
upgrade before the producer, and restoration returns the producer before old
consumers. Installed checks and inventory acceptance pass; the actual reducer
passes fresh, stale and current input scenarios for all 41 persisted entries.

The two new compiler tests are part of the normal semantic-sidecar runner:
independent observation groups and exhaustive datatype bit preservation. Both
pass against the current compiler build. A Win64 native compile/link/run smoke
also passes with the existing SDK runtime selected explicitly; the pre-existing
default runtime archive is outside this focused qualification.

Canonical fbc source is synchronized across 29 bounded files, including its
changelog and documentation index. Four final header comment corrections leave
the qualified compiler payload identical; only four PE metadata bytes differ.
`header-equivalence.json` records the exact fields, source preimages and hashes.
The installed compiler uses the fully tested predecessor bytes.

Three-trial export measurements on 4096 declarations preserve identical C.
Binary export medians are 8.56 seconds for the baseline and 7.91 for the pair;
text export medians are 4.91 and 4.82 seconds. The binary model grows 235 bytes.
These are bounded regression measurements, not a cross-tool or project-wide
performance claim. Optional source observations remain default-off.

`stage5-policies/rule-qualification.json` seals 24 validation artifacts and the
exact source/tool pins. `installation.json`, `installed-controls.json` and
`inventory-acceptance.json` record promotion, installed behavior and coverage.
One previous core and one previous compiler are retained for rollback. No
whole-tree or full-platform qualification is claimed, and 546 entries remain.

<!-- end of INTEGRATION-250-SEMANTIC-POLICIES.md -->
