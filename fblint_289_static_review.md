# Fblint source snapshot `2026.12.289` — static comparison with verified `.280`

## Provenance and inspection

- Source archive: `/mnt/data/fblint(3).zip`, 218,413,983 bytes.
- SHA-256: `510580f813447f9e9daac2547bed7899f22326558f268060a6892e1ea7daa431`.
- ZIP structure read successfully: 9,094 entries; complete ZIP CRC verification passed (`ZipFile.testzip()` returned no error).
- Baseline: `/mnt/data/fblint(4).zip`, verified ruleset `2026.10.280`.
- This is a **static source/ZIP and receipt inspection**, not a FreeBASIC compilation, test execution, or independent release qualification.

## Source metrics

| Measure | `.280` | New source |
| --- | ---: | ---: |
| Source ruleset declared in `src/fb_linter.bas` | `2026.10.280` | `2026.12.289` |
| Generated catalogue IDs | 820 | 880 |
| FreeBASIC `.bas/.bi` implementation files | 671 | 784 |
| Physical lines | 242,571 | 282,607 |
| Include-reachable implementation files | 669 | 779 |
| Registered regression suites in `test_all.ps1` | 239 | 240 |
| Registered analysis providers | 372 | 429 |
| Analyser IDs | 98 | 135 |
| Explicit model-required IDs in provider registry | 38 | 98 |
| Generic catalogue summaries | 359 | 403 |

The source adds 113 modules. Among common modules, 83 changed; 588 retained identical CRC and length. Five modules are unreachable from the main quoted include graph: old arithmetic, experimental `va_list`, conditional initialization, conditional readability checks, and shadow values.

All 240 aggregate suite paths exist. The one additional registered suite is `semantic_network_graphics`; it is not evidence the new 60 catalogue IDs received a fresh same-image aggregate run.

## Frozen upstream inventory comparison

| Disposition | `.280` | Current inventory |
| --- | ---: | ---: |
| Mapped | 527 | 529 |
| Partial | 258 | 258 |
| Deferred | 183 | 172 |
| Not applicable | 2,134 | 2,146 |
| Total | 3,102 | 3,105 |
| Partial + deferred | 441 | 430 |

Three new pinned entries appeared; no old identities were dropped. Recorded disposition changes include some reclassifications in both directions, not just completed implementation. The current inventory was last updated around November 7, while several source files were modified December 2.

## New implementation areas observed in source

- Compiler-grounded taint propagation through direct record fields, fixed arrays, aliases and bounded direct-callee transfer (`fb_linter_taint_storage_rules.bi`); arbitrary aliases, dynamic-array elements and opaque effects excluded.
- Analogous storage-place extensions for nullable pointers, definite initialization and divide-by-zero (`fb_linter_null_storage_flow_rules.bi`, `fb_linter_uninitialized_storage_rules.bi`, `fb_linter_divide_zero_storage_rules.bi`).
- Borrowed-pointer histories through supported aggregate copies (`fb_linter_dangling_handle_rules.bi`).
- Duplicate-code detection using selected statement fingerprints across files rather than textual duplication (`fb_linter_duplicate_code.bi`, `FBL-DESIGN-022`).
- Runtime lock operations and unmatched exits over compiler flow (`fb_linter_lock_balance_rules.bi`), plus direct thread-entry shared-variable access review (`fb_linter_thread_access_rules.bi`). Both document conservative boundaries.
- Original expression/recursive branch structure checks (`fb_linter_branch_clone_bodies.bi`) and source-based macro precedence using compiler-owned replacement tokens (`fb_linter_macro_parentheses.bi`).
- New policy families include documentation/parameter contracts (`FBL-DOC-021`–`030`), include restrictions, string, numeric, thread, API and array policies. Several descriptions are still generic in the generated catalogue.

These are real source modules, but the supplied executables do not contain these later source changes.

## Critical qualification boundary

- All three packaged public executables have the same SHA-256 as verified `.280`: `5C5C1AF1FCC4A7A0384142C8C25CA5ECC90EF335E806B81A2C49F0CF5F2400FA`.
- `README.md` correctly says the **installed** ruleset is `.280`, despite new source identifying as `.289`.
- The supplied `docs/INTEGRATION-281-QUALIFICATION-BLOCKED-20261106.md` explicitly records `.281` combined qualification as blocked with seven failed suites in a batch of thirteen. A later focused rerun cleared one `hardcoded_credentials` issue but does not qualify the full candidate.
- No `.289` installed executable or fresh complete matching qualification is established in this archive. Source modifications dated December 2 postdate the last available November qualification reports.
- `FBL-NAME-0` remains a generator artifact; `FBL-RET-003` and `FBL-RET-004` remain catalogue placeholders; the experimental `va_list` module is unreachable.

## Assessment

A substantial expansion of the **development source tree** over `.280`: +60 catalogue IDs, +113 modules, +40,036 physical lines, and stronger bounded storage/alias/flow analyses. However, only 11 net outstanding upstream mappings were removed, and generated explanations became less complete. The user-facing binaries and published release evidence remain at `.280`; the `.289` source cannot be called installed or qualified based on this upload. The archive-access failure that affected preceding uploads is not present: its entire ZIP CRC checks out.
## Resolution checkpoint — 2026-12-03

This dated update records the current source and build state without changing
the `.289` snapshot, its original metrics, or its provenance.

- The generated catalog no longer contains `FBL-NAME-0`,
  `FBL-RET-003`, or `FBL-RET-004`. Ruleset `.293`
  contains 881 unique IDs, with 678 specific summaries
  and 203 family-level fallbacks. The generator escapes table separators
  so every rule remains a valid row.
- `FBL-VA-001/002` are integrated into `.292` and remain
  partial. The existing focused Linux/FBC 1.20.5 fixture matched 22 marked
  findings and messages, and `va_list_semantics` is registered in
  `test_all.ps1`.
- `.293` integrates explicit `FBL-BOOL-046/047` checks from
  the retained conditional-readability implementation. They have distinct IDs
  that preserve the historical BOOL-043 reservation and current BOOL-045
  ownership. The full source object compile and Linux candidate link passed;
  `--list-rules` and `--explain` expose both IDs. No focused
  behavior fixture or upstream inventory credit exists for these new checks.
- The candidate Linux executable is
  `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_293`; the VS Code
  default remains ruleset `.292`. All three packaged Windows
  executables still have the `.280` SHA-256 recorded above. No Windows
  `.293` executable or whole-tree qualification has been produced.
- The full PowerShell aggregate suite remains unrun because its storage guard
  permits only C: or E: scratch volumes, which this host does not expose.
- The upstream ledger currently records 529 mapped, 260 partial, and 170
  deferred entries. Old arithmetic is retired. Conditional initialization
  remains private because its handoff depends on a private compiler observation
  and reuses `DECL-035`; shadow-value checks remain private because
  `declaration-initializer-ranges` is absent from the active compiler
  contract. These candidates remain outside the product graph.

The VS Code module exposes the new candidate through the existing executable
selection setting/command and the CLI's diagnostics, rule catalog, and
explanation interfaces. Release qualification and the remaining rule backlog
are still open.

## Follow-up resolution checkpoint — 2026-12-03 (.294)

Development ruleset `.294` extends existing explicit `FBL-ARR-017`
from fixed arrays to a bounded dynamic-array case. The candidate accepts a
source-local rank-one runtime array only when one compiler-selected `ReDim`
or `ReDim Preserve` has constant bounds, is unconditional and precedes the
loop, and no other resize, erase, earlier call or unstructured transfer
invalidates that shape. Existing representation, exposure, element-region and
counter checks remain required. Variable bounds, repeated or conditional
resizes, escapes, multidimensional arrays and nontrivial element types remain
unsupported. See `docs/BULK-COPY-DYNAMIC-COVERAGE.md`.

The full FBC 1.20.5 source object compile and Linux candidate link pass. The
`.294` candidate reports its version and exposes `FBL-ARR-017` through
`--explain` and `--list-rules`; the focused runtime behavior fixture was not
run. The upstream `manual_memcpy` row remains partial, with no new coverage
credit. The catalog still has 881 unique IDs and no `FBL-NAME-0` or
`FBL-RET-003/004` placeholders.

The Linux candidate is available at
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_294` for manual VS Code
selection. The normal Linux `fb_linter` remains `.292`; the packaged Windows
commands remain `.280`. The full PowerShell aggregate and whole-tree release
qualification remain open. The C: or E: scratch-volume guard is still absent
from this host.

## Follow-up resolution checkpoint — 2026-12-03 (.295)

The FBL-PERF-003 CLI and generated catalog summaries now match the qualified
.259 implementation scope: rank-one String/UString/UDT array formals and local
fixed/dynamic arrays. Nonlocal and field sources remain outside coverage. This
corrects stale help text and changes no rule behavior; the upstream row remains
partial.

A separate Linux candidate is available at
/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_295. Its version and
FBL-PERF-003 explanation expose the corrected scope. The normal Linux default
remains .292; packaged Windows executables remain .280. No focused behavior
fixture, whole-tree suite, or release promotion was done for this help-text
correction.

## Follow-up resolution checkpoint — 2026-12-03 (.296)

The FBL-PERF-001 CLI and generated catalog summaries now mention the const
reference-returning free-function and const member-getter copy sources already
covered by the qualified .259 implementation. Broader source and lifetime
coverage remains partial; this is a help-text correction, not new rule behavior.

The Linux .296 candidate is available at
/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_296. Its version and
FBL-PERF-001 explanation were checked. The normal Linux default remains .292;
packaged Windows executables remain .280. No full test suite or new behavior
fixture was run for this summary correction.

## Follow-up resolution checkpoint — 2026-12-03 (.297)

`FBL-PERF-002` now allows a macro ByRef role to reach its existing native
argument/formal analysis only through an exact surviving compiler node
association. Aggregate macro writes, read-writes, addresses and callees remain
unsafe; detached ByRef nodes are rejected. CLI and generated help describe the
scope, and the upstream row remains partial until focused behavior qualification
and wider source/lifetime coverage are complete.

The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_297`, SHA-256
`239749BA53D09EBB1B51D493CF63CA92A06A7BC4F48AA5466A17C8B69B9401F5`.
FBC 1.20.5-2 and GCC 15.2.0 completed the full-source build/link. The version,
881-rule catalog and `FBL-PERF-002` explanation were checked. The packaged
Windows executables remain `.280`; no behavior fixture, whole-tree suite or
release promotion is claimed.

## Follow-up resolution checkpoint — 2026-12-03 (.298)

`FBL-ARR-017` now accepts multiple compiler-selected rank-one dynamic-array
resizes when each has unconditional constant bounds and the last resize by
source order supplies the current shape before the copy loop. Unknown resize
shapes, `ERASE`, calls or unstructured transfers before the final resize remain
excluded. The `manual_memcpy` inventory row remains partial pending focused
behavior and whole-tree qualification.

The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_298`, SHA-256
`C67DAB715F6AD049F6A77950460825D294512399D962D80A018D90218564B18C`.
FBC 1.20.5-2 and GCC 15.2.0 completed the full-source build/link. Its version,
881 rule IDs, `FBL-ARR-017` explanation, and VS Code CLI options were checked.
The packaged Windows executables remain `.280`; no behavior fixture,
whole-tree suite or release promotion is claimed.

## Follow-up resolution checkpoint — 2026-12-03 (.299)

The previously private conditional-initialization module now shares the
existing late-initialization indexes and publishes `FBL-DECL-039` separately
from the installed `FBL-DECL-035` forward-declaration rule. The capability
`inferred-initializer-targets` is required when the new rule is selected. Its
scope retains explicit defaults, nonempty IF-arm assignments, implicit and
empty ELSE fallback, last grouped declarators, type conversions and cleanup
guards. The `useless_let_if_seq` upstream row is now partial, with focused
behavior qualification still pending.

The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_299`, SHA-256
`9F28D62A82712DE6D601D6E2CA4E59E830D50664F2525C0C95D32575CD7B0A96`.
FBC 1.20.5-2 and GCC 15.2.0 completed the full-source build/link. Its version,
882 rule IDs, `FBL-DECL-039` explanation and VS Code CLI options were checked.
The upstream ledger now records 529 mapped, 261 partial and 169 deferred
entries. Packaged Windows executables remain `.280`; no behavior fixture,
whole-tree suite or release promotion is claimed.

## Follow-up resolution checkpoint — 2026-12-03 (.300)

The shadow-values handoff is now integrated. FBC parser-owned initializer
ranges cover explicit local `DIM` and `VAR` initializers, retain original
ByRef roots before lowering, and emit inferred-initializer targets for copied
`VAR` values. `fb_linter_shadow_values.bi` is connected to the shared
binding-scope provider as explicit-only `FBL-DECL-036` through `FBL-DECL-038`.
The existing `FBL-DECL-022` lookup follows compiler-owned nested `SCOPE` and
`FOR` parents and treats parameter bindings without statement IDs as procedure
entry bindings. Shadow findings require complete initializer coverage and have
no automatic rename.

The isolated FBC 1.20.6-1 build is
`/home/jkfirth/fbc/build/fblint-shadow-candidate/bin/fbc`, SHA-256
`005C37A933FB55CAB7DC5BBF789D89343250689AD447215B0295A4E00472869B`. The
Linux linter candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_300`, SHA-256
`13AA2EB5A8B085A1FF22146C681858A66E41188463E326D3C3C82B4D85C9067E`. FBC
1.20.6-1 and GCC 15.2.0 completed the full-source build/link. Its version,
885-rule catalog, four declaration-rule explanations, and VS Code CLI options
were checked. The upstream inventory contains 3111 entries: 529 mapped, 261
partial, 170 deferred, 2151 not applicable, and zero unreviewed.

## Coverage-boundary review — 2026-12-03 (`FBL-DECL-034`)

The open SELECT CASE/diverging-arm question for `needless_late_init` is now
documented as an intentional native boundary. FreeBASIC `SELECT CASE` is a
statement without a value result for a declaration initializer, and a control
transfer cannot supply an `IIf` value. `FBL-DECL-034` therefore continues to
report only direct first assignments and complete IF assignment arms; the
upstream mapping remains partial. The inventory generator now preserves this
rationale after catalog refresh. No linter behavior or candidate binary changed
for this scope review; focused behavior and whole-tree qualification remain
open.

Focused behavior qualification, whole-tree qualification, and release
promotion remain open. The three Clippy shadow mappings remain partial, the
usual Linux `fb_linter` remains `.292`, and packaged Windows commands remain
`.280`.

## Follow-up resolution checkpoint — 2026-12-03 (.301)

The branch-clone body comparer now consumes parser-owned `WITH` receiver facts
through `FBL-BOOL-009`. FBC records the original expression, selected base,
pointer form, lexical scope, promoted locals, cleanup facts and module closure.
The consumer validates these receipts and includes the receiver setup and
nested body in its structural key. `with-receiver-inputs` is required only for
modules containing a `WITH` block, so older full models can retain the existing
branch checks when that syntax is absent. The three upstream mappings stay
partial pending focused behavior qualification.

FBC 1.20.6-1 was rebuilt from the active source in
`/home/jkfirth/fbc/build/fblint-branch-clone-with`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`. The
Linux linter candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_301`, SHA-256
`4a59278df27d93ba822897fb258dc80a71f1a6f9f078de974f36c6d33ca247d3`. Its
version, 885 rule IDs, `FBL-BOOL-009` explanation and JSONL/rule-list/explain
CLI options were checked.
The VS Code extension continues to receive the same diagnostic ID through
standard Diagnostics and requires the paired FBC candidate for modules with
`WITH`. The `.301` candidate is not the Linux default; packaged Windows
commands remain `.280`. No behavior fixture, whole-tree suite, independent
reader qualification or release promotion is claimed. The upstream inventory
remains at 3111 entries: 529 mapped, 261 partial, 170 deferred, 2151 not
applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-03 (.302)

Ruleset `.302` replaces the generic `FBL-INC-006` text in the runtime
`--explain` output and generated `docs/RULES.md`. Both summaries now describe the
existing guarded public-include policy for source-owned mutable `DIM SHARED` and
`COMMON SHARED` storage, including exclusions for ordinary module globals,
`EXTERN` declarations and aliases. No diagnostic behavior, rule ID or upstream
disposition changed. The generated rule index contains 885 IDs and passes the
catalog generator's `-Check` verification.

The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_302`, SHA-256
`f22ee46bec009c21040c3691d3588f37f3b626ff003c1db87eb8bbb70d82ab89`. Its
version, `FBL-INC-006` explanation, retained `FBL-BOOL-009` WITH explanation
and JSONL/rule-list/explain options were checked. The upstream mapping remains
partial; no behavior fixture, whole-tree suite or release promotion is claimed.

## Follow-up resolution checkpoint — 2026-12-03 (.303)

Ruleset `.303` adds explicit-only `FBL-DESIGN-027` for compiler-owned mutable
global, shared, static and thread-local variables declared in source `.bas`
files. The check requires a complete current model, source-header policy
inputs, a variable symbol with a namespace owner and non-Const type, matching
module ownership, a binding site, and a fresh source revision before
publication. Procedure-local statics, `EXTERN` declarations, constants,
guarded include storage and indirect aliases are excluded. The rule gives
review advice without a rewrite. `FBL-INC-006` remains the guarded public
include subset; the shared upstream mapping names both rules and remains
partial.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build/link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_303`, SHA-256
`25557c240d8b671574b73572b0436d96271347e18bace09fb82acbba7126dcd5`. The
candidate reports ruleset `2026.12.303`; `--engine all --list-rules` reports
886 rule IDs. `FBL-DESIGN-027`, `FBL-INC-006` and `FBL-BOOL-009` explanations
and the JSONL, rule-list and explain CLI options were checked. The generated
rule index has 886 unique IDs and the check registry matches 432 providers.

VS Code consumes the finding through its existing Diagnostics API, exposing
the rule ID and message in Problems; Explain Inspection and Browse Inspection
Rules use the candidate's explanation and catalog interfaces. CLI JSONL remains
available to editor agents. The extension source and packaged VSIX are
unchanged. The `.303` candidate is separate from the Linux `.292` default;
packaged Windows commands remain `.280`. No behavior fixture, whole-tree suite
or release promotion is claimed. The upstream inventory remains at 3111
entries: 529 mapped, 261 partial, 170 deferred, 2151 not applicable and zero
unreviewed.

## Follow-up resolution checkpoint — 2026-12-03 (.304)

Ruleset `.304` replaces family-level placeholder explanations for seven
existing checks: `FBL-CF-001`, `FBL-DOC-TODO-008`, `FBL-IO-018`, and
`FBL310` through `FBL313`. Runtime `--explain`, `generate_rule_catalog.ps1`,
and `docs/RULES.md` now describe the compiler evidence and actual scope of each
rule. The catalog remains at 886 IDs; the generic family-placeholder rows in
the rule index decreased from 202 to 195. No diagnostic eligibility, severity,
message, rule ID, profile, safe fix or upstream disposition changed.

The TODO policy documentation now lists all eight explicitly selected
conventions and describes `FBL-DOC-TODO-008` as the Google-style owner syntax
check, separate from the Ruff-style author-presence and description rules.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build/link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_304`, SHA-256
`3d5f23dd83df53d476703492370fad58f825318475cf40d1190fa42289f96e60`. It reports
ruleset `2026.12.304` and 886 rule IDs. The seven updated explanations,
retained `FBL-DESIGN-027`, `FBL-INC-006`, nested-WITH `FBL-BOOL-009`, and the
JSONL, rule-list and explain CLI options were checked. The check registry
matches 432 providers.

VS Code continues to receive diagnostics with stable rule IDs; Explain
Inspection and Browse Inspection Rules use the candidate CLI. JSONL remains
available to agents. The extension source and VSIX are unchanged. The `.304`
candidate is separate from the Linux `.292` default; packaged Windows commands
remain `.280`. No behavior fixture, whole-tree suite or release promotion is
claimed. The inventory remains at 3111 entries: 529 mapped, 261 partial, 170
deferred, 2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-03 (.305)

`FBL-NUM-009` now checks compiler-counted integer and floating literals beyond
direct comparisons. The selected source rule handles binary expression
operands, grouped/unary values, direct variable initializers, call inputs, loop
clauses and array bounds while retaining exact configured values and token
origins. Const/static-required initializers, enum values and unevaluated inputs
are excluded. Macro definitions require a matching operator or statement
origin so scalar macro values remain named values. Strings retain the prior
comparison-only behavior. Literal closure, source freshness, a bounded
expression-policy context, deduplicated pending sites and atomic publication
protect the expanded scope.

The Clang-Tidy, Pylint and Ruff magic-number mappings remain partial. Clang's
native defaults and options differ, and some macro/generated-token contexts
remain outside coverage. No upstream disposition changed.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build/link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_305`, SHA-256
`df29d6a1265badedb8a66ea71d9ed12ece002483f0349520e0a113b035dd3fe0`. It reports
ruleset `2026.12.305` and 886 rule IDs. `FBL-NUM-009` runtime `--explain`
matches the generated rule index; `FBL-DESIGN-027`, `FBL-BOOL-009`, JSONL,
rule-list and explain interfaces remain present. The check registry matches
432 providers.

VS Code consumes the expanded rule through standard Diagnostics, Explain
Inspection and Browse Inspection Rules. JSONL remains available to agents; no
extension source or VSIX change was needed. The `.305` candidate is separate
from the Linux `.292` default; packaged Windows commands remain `.280`. No
behavior fixtures, whole-tree suite or release promotion are claimed. The
inventory remains at 3111 entries: 529 mapped, 261 partial, 170 deferred,
2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-03 (.306)

`FBL-DESIGN-027` now includes direct, source-owned non-`SHARED` global, static
and thread-local definitions in `.bi` and `.inc` files. Its existing `.bas`
coverage includes global, shared, static and thread-local storage. The rule
still requires a current complete compiler model, available source-header
policy inputs, a variable symbol owned by a namespace, a non-Const type,
matching module ownership, a source binding location and a fresh source
revision. Procedure-local statics, `EXTERN` declarations, constants, aliases,
indirect storage and generated or unsupported origins remain outside. Header
`SHARED` definitions stay out of this rule so guarded public-header storage
continues through `FBL-INC-006`; unguarded shared headers remain uncovered.
The upstream mapping stays partial and no diagnostic ID was added.

The implementation retains bounded scratch storage, source verification and
atomic finding publication. CLI explanations, the generated rule index, both
READMEs and the upstream mapping rationale use the same coverage boundary.
VS Code continues to receive ordinary diagnostics with stable rule IDs, while
its Explain Inspection and Browse Inspection Rules commands use the CLI
interfaces. JSONL remains available to editor agents. No extension or FBC
source change was required.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_306`, SHA-256
`8d423e0bbdfbbecc929c1f611c05268cbf6e4bc149bbd9f3de31ac011eafc91f`. It
reports ruleset `2026.12.306` and 886 unique rule IDs. The updated
`FBL-DESIGN-027` explanation matches the rule index; `FBL-NUM-009`,
`FBL-INC-006`, `FBL-BOOL-009`, the 432-provider registry, and JSONL, rule-list,
and explain interfaces were checked.

PowerShell is not installed in this environment, so the catalog generator's
`-Check` mode was unavailable. The changed rule-index row was updated directly
and compared with the runtime explanation. No behavior fixture, whole-tree
suite or release promotion is claimed. The Linux default remains `.292`,
packaged Windows commands remain `.280`, and the inventory remains 3111 entries
with 529 mapped, 261 partial, 170 deferred, 2151 not applicable and zero
unreviewed.

## Follow-up resolution checkpoint — 2026-12-04 (.342)

`FBL317` now checks an original compiler-valued index when its conversion to
the selected built-in integer type is proved value-preserving. This includes
constant expressions and named constants only when the compiler supplies the
value receipt and the conversion fit is exact; unknown or narrowing values
stay quiet. Its runtime family and explanation now match the generated index.
Six partial inventory rationales were updated without changing dispositions.

The existing VS Code rule browser, hover and Explain Inspection receive the
corrected family and summary. Build and CLI evidence is recorded below.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_342`
has SHA-256 `e4315843ed9aba4aeb4fd8cad43319387ea0e7169f644aab7664a29c9d9d0362`.
It reports ruleset `2026.12.342` and 886 unique rule IDs. FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The `FBL317` family and
summary match across runtime, generator and index; `--engine all --list-rules`
lists all 886 IDs and `--engine all --explain FBL317` serves the corrected
array-safety explanation. CLI help exposes engine selection, JSONL output,
rule listing and explanations.

Six partial inventory rationales now describe the value-preserving constant
index subset; all 261 partial dispositions remain unchanged. No behavior
fixture, test suite or whole-tree qualification was run. PowerShell is
unavailable, so the generator's `-Check` mode was not run. The Linux default
remains `.292` and packaged Windows commands remain `.280`.

The local VS Code VSIX had drifted behind its source README and still described
the `.297` candidate. It was rebuilt from the current extension tree with
`@vscode/vsce` 3.9.2 and now carries the `.342` candidate guidance and the
existing VS Code diagnostics, repair, rule-browser, JSONL and AI-client
instructions. The updated artifact is
`/home/jkfirth/fb-vscode-linter/dist/freebasic-linter-1.20.6.vsix`, SHA-256
`4b0a4e18008233e3e48845f6375968c0a7afec7fcc9066481a7153b836300029`.
Its VSIX archive structure is valid. Packaging reports that `package.json`
has no repository field and the extension folder has no license file; neither
value is established by this source export, so they remain open.

## Follow-up resolution checkpoint — 2026-12-04 (.341)

`FBL-BOOL-020` absorption now searches a bounded tree of the same opposite
operator, requiring stable compiler-bound local Boolean leaves and matching
binding/Not parity. A depth cap and shared lookup budget bound the traversal;
unsupported leaves and deeper trees stay quiet. Five partial inventory
rationales were updated, while all 261 partial dispositions remain unchanged.
No focused behavior suite or upstream coverage credit is claimed.

The existing VS Code browser, hover and Explain Inspection receive the updated
summary through the candidate CLI. Build evidence and behavior-qualification
limits are recorded below.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_341`
has SHA-256 `3b9299ce57b150661d089ba446f3fa4099c6a1e5b55c72403041a2403c03ec2e`.
It reports ruleset `2026.12.341` and 886 unique rule IDs. FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The `FBL-BOOL-020` summary
matches runtime, generator and index; `--engine all --list-rules` lists all 886
IDs and `--engine all --explain` serves the expanded summary. CLI help confirms
engine selection, JSONL format, rule listing and explanations.

Five partial inventory rationales now describe bounded same-family trees;
the inventory remains at 261 partial dispositions. No behavior fixture, test
suite or whole-tree qualification was run. PowerShell is unavailable, so the
generator's `-Check` mode was not run. The Linux default remains `.292` and
packaged Windows commands remain `.280`.

## Follow-up resolution checkpoint — 2026-12-04 (.340)

`FBL-BOOL-020` now recognizes one-level absorption when compiler facts prove
the repeated Boolean atom and all other operands are stable local Boolean
values. It accepts grouped or Not-wrapped atoms under matching eager or
short-circuit operator families. Calls, fields, aliases, mixed families and
deeper expressions stay outside. No rewrite or upstream disposition change is
claimed; the Boolean mappings remain partial.

The existing VS Code rule browser, hovers and Explain Inspection receive the
updated explanation through the candidate CLI.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_340`
has SHA-256 `be1bc594614d079e69d199f153a6212a88d15a82729b64a98c3bcfb6c8648e7d`.
It reports ruleset `2026.12.340` and 886 unique rule IDs. FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The `FBL-BOOL-020` family and
summary match across runtime, generator and index; CLI help exposes engine
selection, JSONL output, rule listing and explanations. The candidate lists
all 886 IDs and serves the updated explanation through `--engine all --explain`.

Five partial Boolean inventory rationales now record the new subset; all
dispositions remain partial. No focused behavior fixture, test suite or
whole-tree qualification was run for this extension. The Linux default remains
`.292` and packaged Windows commands remain `.280`.

## Follow-up resolution checkpoint — 2026-12-04 (.339)

The runtime, generator and rule index now give `FBL301`, `FBL316`, `FBL320`,
`FBL601`, `FBL602`, `FBL603` and `FBL613` source-specific summaries and useful
families. The runtime and generator also restore `FBL610`'s `control flow`
family and keep its existing specific explanation in the summary column. The
886-row index no longer contains generic family-placeholder summaries.
Finding eligibility, messages, IDs and upstream dispositions did not change.

The candidate exposes the explanations to VS Code Browse Inspection Rules,
hover and Explain Inspection, with stable IDs and JSONL for AI clients. Build
and interface evidence is recorded below.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_339`
has SHA-256 `eb8893a01e0644f884415118402f684535546fb0c11913934c36fdc1a49b2343`.
It reports ruleset `2026.12.339` and 886 unique rule IDs. FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The seven final explanations
and `FBL610` family match the runtime, generator and index; the installed
candidate lists all 886 IDs and serves all eight explanations through
`--engine all --explain`. CLI help exposes engine selection, JSONL output,
rule listing and explanations. The 886-row rule index has zero generic
family-placeholder summaries.

PowerShell is unavailable, so the generator's `-Check` mode was not run. No
behavior fixtures, test suite or whole-tree qualification were run. The Linux
default remains `.292` and packaged Windows commands remain `.280`.

## Follow-up resolution checkpoint — 2026-12-04 (.338)

The runtime, generator and index now explain 21 network, thread/graphics lock,
file, include, ABI and preprocessor rules. Their summaries retain selected
runtime identities, compiler-observed paths and values, platform gates and
policy fallbacks. Finding eligibility, IDs and upstream dispositions did not
change.

The candidate exposes the explanations to VS Code Browse Inspection Rules,
hover and Explain Inspection, with stable IDs and JSONL for AI clients. Build
and interface evidence is recorded below.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_338`
has SHA-256 `da02ba1b59856baf42dba3f7817ac7f798ade873a961e118c53f81542043497a`.
It reports ruleset `2026.12.338` and 886 unique rule IDs. FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The 21 explanations match the
runtime, generator and index; the installed candidate lists all 886 IDs and
serves each new explanation through `--engine all --explain`. CLI help exposes
engine selection, JSONL output, rule listing and explanations.

PowerShell is unavailable, so the generator's `-Check` mode was not run. No
behavior fixtures, test suite or whole-tree qualification were run. The Linux
default remains `.292`, packaged Windows commands remain `.280`, and seven
generic family-placeholder rows remain in the rule index.

## Follow-up resolution checkpoint — 2026-12-04 (.337)

The runtime, generator and index now give 18 target-policy rules specific
summaries and group them as target portability, embedded targets, retro target
compatibility or graphics compatibility. The explanations track the compiler-
selected runtime and source facts, plus each rule's target gate. Finding
eligibility, IDs and upstream dispositions did not change.

The candidate exposes the summaries to VS Code Browse Inspection Rules,
hover and Explain Inspection; stable IDs and JSONL remain available to editor
and AI clients.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_337`
has SHA-256 `cf3c88824e1664d385b2e9cf08f5cb022d687190e806747d182625b5e14b034f`.
It reports ruleset `2026.12.337` and 886 unique rule IDs. FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The 18 explanations match the
runtime, generator and index; the installed candidate lists all 886 IDs and
serves each new explanation through `--engine all --explain`. CLI help exposes
engine selection, JSONL output, rule listing and explanations.

PowerShell is unavailable, so the generator's `-Check` mode was not run. No
behavior fixtures, test suite or whole-tree qualification were run. The Linux
default remains `.292`, packaged Windows commands remain `.280`, and 28
generic family-placeholder rows remain in the rule index.

## Follow-up resolution checkpoint — 2026-12-04 (.336)

The runtime, generator and rule index now explain `FBL520` through `FBL523`
and group the legacy array rules under array safety. The summaries cover
implicit module bounds, module-wide bound queries, local dynamic-array access
after `ERASE`, and preserved resizing without recognized geometric growth.
The existing nested-loop `FBL-ARR-008` and unit-increment `FBL-LOOP-009`
policies remain separate. No finding eligibility, IDs or upstream dispositions
changed.

The candidate CLI exposes the details to VS Code Browse Inspection Rules,
hover and Explain Inspection. Stable IDs and JSONL remain available to editor
and AI clients.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_336`
has SHA-256 `f6d3817909af5b7bd89d2580d0bd5a518e842b9627e8428fc73f55fa26e125aa`.
It reports ruleset `2026.12.336` and 886 unique rule IDs. FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The four explanations and
array-safety families match across runtime, generator and index; the installed
candidate lists 886 rules and serves all four through `--engine all --explain`.
CLI help exposes engine selection, JSONL format, rule listing and explanations.

PowerShell is unavailable, so the catalog generator's `-Check` mode was not
run. No behavior fixtures, test suite or whole-tree qualification were run.
The Linux default remains `.292` and packaged Windows commands remain `.280`.
The rule index has 46 remaining generic family-placeholder rows.

## Follow-up resolution checkpoint — 2026-12-04 (.335)

The runtime, generator and index now explain `FBL318` and `FBL319` and group
them as resource pairing. The text covers compiler-tracked file-unit leaks,
reuses, unmatched closes and ScreenLock balance while preserving unknown-flow
limits. No finding eligibility, ID or upstream disposition changed.

VS Code receives these family labels and summaries through the CLI rule
browser, hovers and Explain Inspection, with stable IDs and JSONL available to
editor and AI clients.

## Follow-up resolution checkpoint — 2026-12-04 (.334)

The runtime, generator and index summaries for `FBL500`, `FBL510`, `FBL513`,
`FBL514`, `FBL516` and `FBL517` now describe their initializer, slice,
assignment-MID, trim and file-format checks. Family labels now group them with
string or file I/O rules. No finding eligibility, ID or upstream disposition
changed.

VS Code receives these explanations through the CLI rule browser, hovers and
Explain Inspection, with stable IDs and JSONL available to editor and AI
clients.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_334` has SHA-256
`b133cf51b507f48a6850d0d8d54d929907998ff71a83c19899457244463d3c27` and reports ruleset `2026.12.334` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All six explanations match the
runtime, generator and rule index; `--list-rules` shows the string/file-I/O
families. The VS Code-style `--engine all --list-rules` and `--engine all
--explain` calls work; JSONL and check listing are available. PowerShell is
unavailable, so the generator `-Check` mode was not run. No behavior fixture,
whole-tree suite or release promotion is claimed. The Linux default remains
`.292`, packaged Windows remains `.280`, and upstream inventory dispositions
are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.333)

The runtime, generator and index now explain `FBL314` and `FBL321` from their
structured compiler diagnostics and show their bindings/ABI and type-safety
families. FBL314 remains a narrow fallback to FBL-DECL-014; FBL321 covers a
compiler-rejected type suffix combined with an AS clause. No finding
eligibility, ID or upstream disposition changed.

VS Code displays these details in its rule browser, hover and Explain
Inspection interfaces with stable IDs and JSONL available to AI clients.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_333` has SHA-256
`10288ac4ef89833c8d7a0a0fed6c212ba60970119ce77342e96279f3d782c871` and reports ruleset `2026.12.333` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. Both explanations match runtime,
generator and index; `--list-rules` shows the bindings/ABI and type-safety
families. The VS Code-style `--engine all --list-rules` and
`--engine all --explain` calls work; JSONL and check listing are available.
PowerShell is unavailable, so the generator `-Check` mode was not run. No
behavior fixture, whole-tree suite or release promotion is claimed. The Linux
default remains `.292`, packaged Windows remains `.280`, and upstream inventory
dispositions are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.332)

The runtime, catalogue and index now explain `FBL100`, `FBL102`, `FBL103`,
`FBL104`, `FBL110`, `FBL111`, `FBL112` and `FBL113` from their emitters.
Legacy family labels now align with include structure, security, reliability,
readability, design complexity and correctness. No finding eligibility, ID or
upstream disposition changed.

VS Code receives these families and summaries through the CLI rule browser,
hovers and Explain Inspection, with stable IDs and JSONL for editor and AI
clients.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_332` has SHA-256
`f1827c5d4827105fc61af6f566d1da8c8a6bfbff0f06392c1a1dcaf114ed4d91` and reports ruleset `2026.12.332` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All eight explanations match the
runtime, generator and rule index; `--list-rules` shows the intended families.
The VS Code-style `--engine all --list-rules` and `--engine all --explain`
calls work; JSONL and check listing are available. PowerShell is unavailable,
so the generator `-Check` mode was not run. No behavior fixture, whole-tree
suite or release promotion is claimed. The Linux default remains `.292`,
packaged Windows remains `.280`, and upstream inventory dispositions are
unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.331)

The runtime, catalogue and index now explain `FBL020` through `FBL026`,
`FBL030`, `FBL031` and `FBL032`. Their family labels now identify the checks as
documentation rules. The summaries state the 60-line header scan, useful-header
exception, strict footer mode, 73-dash section format and large-file section
threshold. No finding eligibility, rule ID or upstream disposition changed.

VS Code receives the family labels and explanations through the existing rule
browser, hovers and Explain Inspection. Stable IDs and JSONL remain available
to editor and AI clients.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_331` has SHA-256
`a20a421cef87e7ea3266f20a7d4b872b1f8084d0d7bc0a570e78579ab7b67ded` and reports ruleset `2026.12.331` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All ten explanations match the
runtime, generator and rule index; `--list-rules` groups them under documentation.
The VS Code-style `--engine all --list-rules` and `--engine all --explain` calls
work; JSONL and check listing are available. PowerShell is unavailable, so the
generator `-Check` mode was not run. No behavior fixture, whole-tree suite or
release promotion is claimed. The Linux default remains `.292`, packaged
Windows remains `.280`, and upstream inventory dispositions are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.330)

The runtime, catalogue and index now describe `FBL004`, `FBL005`, `FBL007`,
`FBL008` and `FBL012` from their actual source checks. Legacy family labels
for portability, correctness, security and debug-output advice now match the
finding emitters and rule-list presentation. No finding eligibility, rule ID
or upstream disposition changed.

VS Code receives these summaries and family names through the CLI rule browser,
hovers and Explain Inspection; stable IDs and JSONL remain available to editor
and AI clients. No extension source change is required.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_330` has SHA-256
`0fd27c3b4910ddeec7f129c7dc23dc65d544ab515f8fe754f926fa721a7b6765` and reports ruleset `2026.12.330` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All five explanations match the
runtime, generator and rule index; `--list-rules` shows the corrected family
labels. The VS Code-style `--engine all --list-rules` and `--engine all
--explain` calls work; JSONL and check listing are available. PowerShell is
unavailable, so the generator `-Check` mode was not run. No behavior fixture,
whole-tree suite or release promotion is claimed. The Linux default remains
`.292`, packaged Windows remains `.280`, and upstream inventory dispositions
are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.329)

The runtime, generator and index summaries for `FBL014` and `FBL015` now
describe raw-transfer record layout and configured indentation width. The CLI
and rule index also place FBL014 in the documentation family, matching its
actual emitter. No finding eligibility, rule ID or upstream disposition
changed.

VS Code receives the corrected family and explanations through the existing
CLI rule browser, hover and Explain Inspection interfaces. Stable IDs and
JSONL remain available to editor and AI clients.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_329` has SHA-256
`834099fe66bfeaf4b55f34e465a21af495b65bb0aab9d3d0f9b97024bdef2217` and reports ruleset `2026.12.329` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. Both explanations match runtime,
generator and index; `--list-rules` places FBL014 in documentation and FBL015
in formatting. The VS Code-style `--engine all --list-rules` and
`--engine all --explain` calls work; JSONL and check listing are available.
PowerShell is unavailable, so the generator `-Check` mode was not run. No
behavior fixture, whole-tree suite or release promotion is claimed. The Linux
default remains `.292`, packaged Windows remains `.280`, and upstream inventory
dispositions are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.328)

The runtime, generated-catalogue and rule-index summaries for
`FBL-DOC-SUP-002`, `FBL-NUM-008` and `FBL-PTR-023` now describe their parsed
suppression, built-in precedence and placement-ownership boundaries. They do
not claim unsupported file-wide commands apply. The placement rule
recognizes compiler-observed automatic local cleanup and does not prove an
all-path leak. No finding behavior, rule ID, profile or upstream disposition
changed.

VS Code displays the summaries through Explain Inspection, hovers and Browse
Inspection Rules, with stable IDs and JSONL available to editor and AI clients.
No extension source change is required.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_328` has SHA-256
`69cafec7e7ace1522f23024193a0aceb0c5ec89bab48685529a1b8534e53e320` and reports ruleset `2026.12.328` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All three explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.327)

The runtime, generated-catalogue and rule-index summaries for `FBL-ABI-002`
and `FBL-ABI-004` now describe the original compiler-recorded `LIBRARY`
prototype inputs. Their finding messages no longer state unverified C string
or convention contracts; they request review of the imported API ABI. No rule
eligibility, ID, profile or upstream disposition changed.

VS Code displays the summaries through Explain Inspection, hovers and Browse
Inspection Rules, with stable IDs and JSONL available to editor and AI clients.
No extension source change is required.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_327` has SHA-256
`e91411c5835b687fb1dea62e657e6bcb8e6e6d905bd5ccc6515d64fb80a4744a` and reports ruleset `2026.12.327` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. Both explanations match the runtime,
generator and rule index. The VS Code-style `--engine all --list-rules` and
`--engine all --explain` calls work; JSONL and check listing are also available.
PowerShell is unavailable, so the generator `-Check` mode was not run. No
behavior fixture, whole-tree suite or release promotion is claimed. The Linux
default remains `.292`, packaged Windows remains `.280`, and upstream inventory
dispositions are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.326)

The runtime, generated-catalogue and rule-index summaries for `FBL-TEST-002`
through `005` now state their assertion, public-boundary and source-marker
triggers. The TEST-004/005 finding text was corrected to describe same-line
markers rather than claiming nearby-test or test-coverage discovery. No rule
eligibility, ID, profile or upstream disposition changed.

VS Code displays the summaries through Explain Inspection, hovers and Browse
Inspection Rules, with stable IDs and JSONL available to editor and AI clients.
No extension source change is required.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_326` has SHA-256
`68beee8600a9a2f15916311ef582ae7cc47c451a3490152f5467e0c539467cc3` and reports ruleset `2026.12.326` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All four explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.325)

The runtime, generated-catalogue and rule-index summaries for `FBL-RET-002`,
`FBL-RET-005`, `FBL-RET-006` and `FBL-RET-007` now state their compiler-flow
and source-structure boundaries. They distinguish missing result writes on
reachable exits, mixed return styles, direct self-calls and cleanup-label
review prompts. No finding behavior, rule ID, profile or upstream disposition
changed.

VS Code displays the summaries through Explain Inspection, hovers and Browse
Inspection Rules, with stable IDs and JSONL available to editor and AI clients.
No extension source change is required.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_325` has SHA-256
`44f0d97a01e258ea67729b30c7b370004439ffaab9e941a426b8cfa36c773ff8` and reports ruleset `2026.12.325` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All four explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.324)

The runtime, generated-catalogue and rule-index summaries for `FBL-LOOP-001`,
`FBL-LOOP-005` and `FBL-LOOP-009` now describe their compiler warning,
structured NEXT diagnostic and compiler-selected ReDim Preserve bounds.
They keep nested-loop resizing separate and state the growth proof limits.
No finding behavior, rule ID, profile or upstream disposition changed.

VS Code displays the summaries through Explain Inspection, hovers and Browse
Inspection Rules, with stable IDs and JSONL available to editor and AI clients.
No extension source change is required.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_324` has SHA-256
`6608e7928c112e129b2de55a3261965bbdf58d17dc46f94c03d7d304e3095b1f` and reports ruleset `2026.12.324` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All three explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.323)

The runtime, generated-catalogue and rule-index summaries for `FBL-IO-003`,
`FBL-IO-004` and `FBL-IO-017` now describe their existing file ownership and
session checks. They distinguish a possible successful OPEN path from an
explicit early exit and describe successive FreeFile results that may reuse
an unreserved unit. No finding behavior, rule ID, profile or upstream
disposition changed.

VS Code displays the summaries through Explain Inspection, hovers and Browse
Inspection Rules, with stable IDs and JSONL available to editor and AI clients.
No extension source change is required.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_323` has SHA-256
`f06093afb18f0dfeb98d6290d067983f13e4bceccb5706bf475ffdb2b553b942` and reports ruleset `2026.12.323` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All three explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.322)

The runtime, generated-catalogue and rule-index summaries for `FBL-DECL-001`,
`003`, `005`, `012`, `014` and `015` now describe their compiler-owned
boundaries. They cover mixed declaration typing, compiler-reported variable
case collisions, scoped type/name collisions, callback ABI declarations,
rejected procedure signatures and @returns claims checked against native
results. No finding behavior, rule ID, profile or upstream disposition changed.

VS Code displays the summaries through Explain Inspection, hovers and Browse
Inspection Rules, with stable IDs and JSONL available to editor and AI clients.
No extension source change is required.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_322` has SHA-256
`3013d5a84d428cefae80438e82062065aea1b6bd735930a310dc7cf98ab68ac3` and reports ruleset `2026.12.322` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All six explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.321)

The runtime, generated-catalogue and rule-index summaries for `FBL-CASE-009`,
`FBL-CF-003`, `FBL-CF-004` and `FBL-CF-006` now describe their existing
compiler-owned boundaries. They cover literal OR alternatives, manual resource
leaks on GOTO paths, ON ERROR targets and GOSUB target fallthrough. No finding
behavior, rule ID, profile or upstream disposition changed.

The VS Code CLI integration displays the summaries through Explain Inspection,
hovers and Browse Inspection Rules, while preserving stable IDs and JSONL for
editor and AI clients. No extension source change is required.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_321` has SHA-256
`55ab4c5f8f4551cdcaa747e83cc6a6c3cf4275609a9c9f53fa275473ad87fe32` and reports ruleset `2026.12.321` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All four explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.320)

The runtime, generated-catalogue and rule-index summaries for
`FBL-BUILD-001` through `FBL-BUILD-006` now describe their existing build
policies. The text states the recognized output-path, cleanup, package-input,
status-masking and source-list boundaries, along with FBL-BUILD-006 marker
text on code-bearing lines. No finding behavior, rule ID, profile or upstream
disposition changed.

VS Code surfaces the candidate summaries in Explain Inspection, hovers and
Browse Inspection Rules. Stable IDs and JSONL remain available to editor and
AI clients; no extension source change is needed.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_320` has SHA-256
`093ec6e070a3e55120cefc63463766d62b2ee4254e8b896b2bc28cdc18946b89` and reports ruleset `2026.12.320` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All six `--explain` outputs match
the generated catalogue and rule index; JSONL, `--list-rules`, `--list-checks`
and `--explain` are available. PowerShell is unavailable, so the generator
`-Check` mode was not run. No behavior fixture, whole-tree suite or release
promotion is claimed. The Linux default remains `.292`, packaged Windows
commands remain `.280`, and upstream inventory dispositions are unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.319)

The runtime explanations, generated-catalogue descriptions and rule-index
rows for `FBL-SEC-001` through `FBL-SEC-007` now describe their existing
compiler-selected security policies. They distinguish dynamic Shell text,
relative executable lookup, predictable temporary OPEN leaves, lexical
credential vocabulary, selected output bindings, wildcard inet_addr field
initialization and remote-fetch pipelines. No finding behavior, rule ID,
profile or upstream disposition changed.

VS Code Explain Inspection, hovers and Browse Inspection Rules display the
same candidate summaries. Stable IDs and JSONL remain available to editor and
AI clients; no extension source change was needed.

The Linux candidate is `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_319`, SHA-256
`e646ce8e7262ce47485c09e25449fe66f42b5f8e54bc5305831cd041a39e7f95`. It reports `2026.12.319` and 886 unique rule IDs. FBC
1.20.6-1, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0 completed the full-source
build and link. The seven `--explain` results match the generated catalogue
and index; JSONL, rule-list, check-list and explain options remain available.
PowerShell was unavailable, so generator `-Check` was not run. No behavior
fixture, whole-tree suite or release promotion is claimed. The Linux default
remains `.292`, packaged Windows `.280`, and upstream inventory dispositions
remain unchanged.

## Follow-up resolution checkpoint — 2026-12-04 (.318)

The runtime and catalog summaries for `FBL-PAIR-001` through `FBL-PAIR-007`
now describe compiler-selected resource-pairing checks. They cover mutex
imbalance, blocking calls while locked, shared-state thread access, graphics
lock/mode changes, discarded image and Shell results, and Sleep-based polling
of Shared values. The descriptions preserve the supported effect boundaries
and do not claim arbitrary alias effects, races or deadlines. No finding
eligibility, ID, profile or upstream disposition changed.

The VS Code README points to `.318`; Explain Inspection and Browse Inspection
Rules use its summaries, with stable diagnostic codes and JSONL available to
editor agents. No extension source or VSIX change was needed.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_318`, SHA-256
`1dbf877c908b07d24a0c6b2023343174ffd14edb60960a7d4c25aed0a5c861d1`. It
reports ruleset `2026.12.318` and 886 unique rule IDs. All seven updated
runtime explanations match the rule index; the 432-provider registry and
JSONL, rule-list and explain interfaces remain available.

PowerShell is not installed, so the catalog generator's `-Check` mode was
unavailable. The source, generator and index summaries were compared directly.
No behavior fixture, whole-tree suite or release promotion is claimed. The
Linux default remains `.292`, packaged Windows commands remain `.280`, and the
upstream inventory remains 3111 entries with 529 mapped, 261 partial, 170
deferred, 2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-04 (.317)

The runtime and rule-index summaries for `FBL-BOOL-001` through `004`, `006`,
and `010` through `012` now explain the compiler-selected Boolean checks.
They cover eager pointer/array guards, Boolean equality with integer one,
ungrouped NOT, covered ELSEIF integer ranges, eager OR with a nonzero constant,
and contradictory comparison alternatives on stable integer locals. The text
states the accepted type, binding, width and range boundaries. No finding
behavior, rule ID or upstream disposition changed.

The VS Code README points to `.317`. Explain Inspection and Browse Inspection
Rules use the candidate summaries; stable diagnostic codes and JSONL remain
available to editor agents. No extension source or VSIX change was needed.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_317`, SHA-256
`2c5c0bd54c92aa02aa470080dcc59e00da62d7da165ff4f2acc47feb1481474e`. It
reports ruleset `2026.12.317` and 886 unique rule IDs. All eight updated
runtime explanations match the rule index; the 432-provider registry and
JSONL, rule-list and explain interfaces remain available.

PowerShell is not installed, so the catalog generator's `-Check` mode was
unavailable. The source, generator and index summaries were compared directly.
No behavior fixture, whole-tree suite or release promotion is claimed. The
Linux default remains `.292`, packaged Windows commands remain `.280`, and the
upstream inventory remains 3111 entries with 529 mapped, 261 partial, 170
deferred, 2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-04 (.316)

The runtime and catalog summaries for `FBL-OPT-001` through `FBL-OPT-003` and
`FBL-OPT-005` through `FBL-OPT-008` now describe compiler-accepted OPTION
placement/repetition, implicit array lower bounds, OPTION ESCAPE string values,
OPTION GOSUB, and QB visibility defaults. The existing `OPTION BASE`
explanations for `FBL-OPT-004/009` are unchanged. No diagnostic behavior, rule
ID or upstream disposition changed.

The VS Code README points to `.316`; Explain Inspection and Browse Inspection
Rules use the candidate summaries. Stable diagnostic codes and JSONL remain
available to editor agents; no extension source or VSIX change was needed.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_316`, SHA-256
`e8cd3ac181cd95d6ca311f5712cbdcb454ec47763bf936be8886ba5da51f4c7e`. It
reports ruleset `2026.12.316` and 886 unique rule IDs. All seven updated
runtime explanations match the rule index; the 432-provider registry and
JSONL, rule-list and explain interfaces remain available.

PowerShell is not installed, so the catalog generator's `-Check` mode was
unavailable. The source, generator and index summaries were compared directly.
No behavior fixture, whole-tree suite or release promotion is claimed. The
Linux default remains `.292`, packaged Windows commands remain `.280`, and the
upstream inventory remains 3111 entries with 529 mapped, 261 partial, 170
deferred, 2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-04 (.315)

`RuleSummaryText` now has one runtime case for each of the seven string rules
summarized in `.314`. It also has one `FBL-PTR-033` case matching the catalog
and generator, including the exclusion for placement allocation/deallocation
operators. The source summary switch no longer contains duplicate rule-case
labels. This cleanup changes no diagnostics, IDs, profiles or upstream
dispositions.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_315`, SHA-256
`c60d221b542532356da705935e3abbd769fc7b4f5e8cf28c51f74b89d451550c`. It
reports ruleset `2026.12.315` and 886 unique rule IDs. Its source summary switch
has no duplicate rule cases; `FBL-PTR-033` and all seven string summaries match
the rule index. The 432-provider registry and JSONL, rule-list and explain
interfaces remain available.

PowerShell is not installed, so the catalog generator's `-Check` mode was
unavailable. The runtime, generator and index summaries were compared
directly. No behavior fixture, whole-tree suite or release promotion is
claimed. The Linux default remains `.292`, packaged Windows commands remain
`.280`, and the upstream inventory remains 3111 entries with 529 mapped, 261
partial, 170 deferred, 2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-04 (.314)

The runtime and rule-index summaries for `FBL-STR-001`, `002`, `003`, `006`,
and `010` through `012` now describe the existing compiler-backed policies.
They cover fixed ZString initializer capacity, LEN-sized ZString allocation,
compiler-rejected Line Input capacity, raw wide-character transfer, arithmetic
on dereferenced ZString pointers, writes to literal-backed storage, and wide
STRPTR casts. The summaries state the relevant type and original-input limits.
No finding behavior, rule ID or upstream disposition changed.

The VS Code README points to `.314`; Explain Inspection and Browse Inspection
Rules consume its summaries, with stable diagnostic codes and JSONL still
available to editor agents. No extension source or VSIX change was needed.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_314`, SHA-256
`e2159f857d31314e7eb77df7545e051398814860b051176f2aaebcb5ff6f0f76`. It
reports ruleset `2026.12.314` and 886 unique rule IDs. All seven updated
runtime explanations match the rule index; the 432-provider registry and
JSONL, rule-list and explain interfaces remain available.

PowerShell is not installed, so the catalog generator's `-Check` mode was
unavailable. The source, generator and index summaries were compared directly.
No behavior fixture, whole-tree suite or release promotion is claimed. The
Linux default remains `.292`, packaged Windows commands remain `.280`, and the
upstream inventory remains 3111 entries with 529 mapped, 261 partial, 170
deferred, 2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-04 (.313)

The runtime and rule-index summaries for `FBL-ERR-003` through `008`, `010`,
and `011` now explain the compiler-backed error policies. The summaries cover
ERR snapshots before output/cleanup, accepted `ON ERROR` installations and
compile options, handler-label fallthrough, `RESUME NEXT`, manual ERR
assignment, and rejected syntax. They distinguish saved ERR from later use
and make clear that a project-specific error-number range is not inferred.
No finding eligibility, rule ID, or upstream disposition changed.

The VS Code README points to `.313`. Explain Inspection and Browse Inspection
Rules use the candidate summaries, while Problems keeps stable diagnostic
codes and JSONL remains available to editor agents. No extension source or
VSIX change was needed.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_313`, SHA-256
`77f0f8ac07a14c1f18502ebffc6c8cb72ba63e0d295707566ee759492ee16835`. It
reports ruleset `2026.12.313` and 886 unique rule IDs. All eight updated
runtime explanations match the rule index; the 432-provider registry and
JSONL, rule-list and explain interfaces remain available.

PowerShell is not installed, so the catalog generator's `-Check` mode was
unavailable. The source, generator and index summaries were compared directly.
No behavior fixture, whole-tree suite or release promotion is claimed. The
Linux default remains `.292`, packaged Windows commands remain `.280`, and the
upstream inventory remains 3111 entries with 529 mapped, 261 partial, 170
deferred, 2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-04 (.312)

`FBL-INC-001`, `FBL-INC-002`, `FBL-INC-005`, and `FBL-INC-007` through
`FBL-INC-010` now have rule-specific runtime and catalog summaries.
`FBL-INC-006` already had a specific summary. The descriptions cover whole-file
guard evidence, active includes of implementation `.bas` sources, executable
work at include scope, unguarded library dependencies, private namespace
declarations, public API prefixes and root-scope namespace imports. Existing
compiler/preprocessor ownership and system/private-header exclusions are
documented. No diagnostic behavior, rule ID or upstream disposition changed.

The VS Code README points to the `.312` candidate. Explain Inspection and
Browse Inspection Rules use its summaries; stable diagnostic codes and JSONL
remain available to editor agents. No extension source or VSIX change was
needed.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_312`, SHA-256
`dd9dee3993cd40671bb456e85bbb4fe74c324b287d66e3b264c55b69deded72c`. It
reports ruleset `2026.12.312` and 886 unique rule IDs. All seven updated
runtime explanations match the rule index; the 432-provider registry and
JSONL, rule-list and explain interfaces remain available.

PowerShell is not installed, so the catalog generator's `-Check` mode was
unavailable. The source, generator and index summaries were compared directly.
No behavior fixture, whole-tree suite or release promotion is claimed. The
Linux default remains `.292`, packaged Windows commands remain `.280`, and the
upstream inventory remains 3111 entries with 529 mapped, 261 partial, 170
deferred, 2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-04 (.311)

The runtime and rule-index summaries for `FBL-ARR-002` through `FBL-ARR-013`
now describe the compiler-selected array checks rather than generic family
diagnostics. The descriptions cover `ReDim Preserve` lower/inner shape
changes, unallocated or erased dynamic storage, array lower-bound versus FOR
origin mismatches, nested-loop resize cost, write loss without `Preserve`,
fixed-array `BYDESC` resizing, constant out-of-range indexes, and Rnd/FOR
range overruns. They state the main unknown-flow and unsupported-bound
exclusions. No diagnostic eligibility or upstream disposition changed.

The VS Code README points to `.311`; Explain Inspection and Browse Inspection
Rules use its rule summaries, with stable rule IDs and JSONL still available
to editor agents. No extension source or VSIX change was needed.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_311`, SHA-256
`cea638d5c8bbe499c58caf9d866b23eeb8a8a59cdf5bb3832e2a4646c037c33c`. It
reports ruleset `2026.12.311` and 886 unique rule IDs. All twelve updated
runtime explanations match the rule index; the 432-provider registry and
JSONL, rule-list and explain interfaces remain available.

PowerShell is not installed, so the catalog generator's `-Check` mode was
unavailable. The source, generator and index summaries were compared directly.
No behavior fixture, whole-tree suite or release promotion is claimed. The
Linux default remains `.292`, packaged Windows commands remain `.280`, and the
upstream inventory remains 3111 entries with 529 mapped, 261 partial, 170
deferred, 2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-04 (.310)

The runtime explanations and generated rule-index summaries for
`FBL-DOC-FILE-001` through `FBL-DOC-FILE-008` now describe the actual checks.
They distinguish the opt-in first-80-line strict-header text searches from
comment-only checks for compiler-selected memory, threading and file-open
operations, and describe the include-occurrence protection requirement for
dependency-documented `.bi` files. `FBL-DOC-FILE-007` now reports that a module
API boundary is required without claiming public-symbol detection; the check
message was corrected to match its actual `.bas`/`.bi` eligibility. No other
finding behavior, rule ID, profile or upstream disposition changed.

The VS Code README points to the `.310` candidate. Explain Inspection and
Browse Inspection Rules use its summaries; Problems retains stable diagnostic
codes and JSONL remains available to editor agents. No extension source or
VSIX change was needed.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_310`, SHA-256
`d106f79048faf71b4397278b29f24d7d2f362d38a5dfaf8cd3d8730bff0fad5f`. It
reports ruleset `2026.12.310` and 886 unique rule IDs. All eight updated
runtime explanations match the rule index; the 432-provider registry and
JSONL, rule-list and explain interfaces remain available. The corrected
`FBL-DOC-FILE-007` message is present in the candidate.

PowerShell is not installed, so the catalog generator's `-Check` mode was
unavailable. The source, generator and index summaries were compared directly.
No behavior fixture, whole-tree suite or release promotion is claimed. The
Linux default remains `.292`, packaged Windows commands remain `.280`, and the
upstream inventory remains 3111 entries with 529 mapped, 261 partial, 170
deferred, 2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-04 (.309)

`FBL-DESIGN-027` now covers direct source-owned shared definitions in `.bi` and
`.inc` files, including unguarded headers and private implementation
includes. Its existing `.bas` global/shared/static/thread-local scope and
non-shared direct header scope remain. The compiler-owned class, storage,
namespace owner, Const qualifier, source binding location, module identity and
fresh-source requirements remain in force. `FBL-INC-006` remains the separate
guarded-public-header rule. When both rules are selected, both can report a
guarded shared declaration with distinct rule IDs because they express
different design concerns. The upstream mapping remains partial; no rule ID
or inventory disposition changed.

The VS Code README points to the `.309` candidate. Stable diagnostic codes,
Explain Inspection, Browse Inspection Rules and JSONL remain available; no
extension source or VSIX change was needed.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_309`, SHA-256
`58c1ec758f10cd291527abdd08559ea2a93cefdcaf522438b234573c02e0329c`. It
reports ruleset `2026.12.309` and 886 unique rule IDs. Its updated
`FBL-DESIGN-027` explanation matches the rule index; the `FBL-INC-006`
explanation, 432-provider registry, and JSONL, rule-list and explain interfaces
remain available.

PowerShell is not installed, so the catalog generator's `-Check` mode was
unavailable. The source, generator and rule-index summaries were compared
directly. No behavior fixture, whole-tree suite or release promotion is
claimed. The Linux default remains `.292`, packaged Windows commands remain
`.280`, and the upstream inventory remains 3111 entries with 529 mapped, 261
partial, 170 deferred, 2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-03 (.308)

The runtime and generated rule-index summaries for `FBL-DOC-BIN-001` through
`FBL-DOC-BIN-003` now describe their existing compiler-backed scope. They
cover live raw record transfers, accepted layout-comment markers, unsigned
decimal `RECORD SIZE` comparison with compiler-selected target storage, and
file-format notes for a preceding binary disk `OPEN`. The summaries state the
limits: no inferred layout from names, no certification of an external
serialized format, and no claim that a documented file format guarantees I/O
success. No diagnostic behavior or inventory disposition changed.

The VS Code README points to the `.308` candidate. Explain Inspection and
Browse Inspection Rules consume the updated summaries; stable rule IDs remain
diagnostic codes, and JSONL remains available to editor agents. No extension
source or VSIX change is required.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_308`, SHA-256
`27af15b62300b52720ccbe28dfd9ba197ad0c5d32f8287cd5e41bd682f59f9c8`. It
reports ruleset `2026.12.308` and 886 unique rule IDs. All three updated
runtime explanations match the rule index; the 432-provider registry and
JSONL, rule-list and explain interfaces remain available.

PowerShell is not installed, so the catalog generator's `-Check` mode was
unavailable. The generator summaries, runtime summaries and changed rule-index
rows were compared directly. No behavior fixture, whole-tree suite or release
promotion is claimed. The Linux default remains `.292`, packaged Windows
commands remain `.280`, and the upstream inventory remains 3111 entries with
529 mapped, 261 partial, 170 deferred, 2151 not applicable and zero unreviewed.

## Follow-up resolution checkpoint — 2026-12-03 (.307)

`FBL-DOC-021` through `FBL-DOC-030` now have fuller rule-specific summaries in
the runtime `--explain` output and generated rule index. They explain
case-insensitive parameter/type label matching, missing parameter coverage,
compiler-selected private declarations, native return descriptions,
constructor/type duplicate entries and the configured ignored-argument naming
policy. Anonymous-formal headers, explicit documentation references, generated
and procedure-local declarations, and no-result procedures are described where
they affect each rule. This is guidance-only; finding behavior, IDs, profiles
and upstream dispositions remain unchanged.

The VS Code README points to the `.307` candidate. Explain Inspection and
Browse Inspection Rules consume its summaries; Problems and the Inspections
view retain stable rule IDs, and JSONL remains available to editor agents.
No extension source or VSIX change was needed.

FBC 1.20.6-1 at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC
15.2.0 completed the full-source build and link. The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_307`, SHA-256
`d3591ffa0818d703dd908cbbcd35685780ee5fc9e63b167fa448ee285fe0a82e`. It
reports ruleset `2026.12.307` and 886 unique rule IDs. All ten updated runtime
explanations match the rule index, and the 432-provider registry plus JSONL,
rule-list and explain interfaces remain available.

PowerShell is not installed, so the catalog generator's `-Check` mode was
unavailable. The generator summaries, runtime summaries and ten changed rule
index rows were compared directly. No behavior fixture, whole-tree suite or
release promotion is claimed. The Linux default remains `.292`, packaged
Windows commands remain `.280`, and the upstream inventory remains 3111 entries
with 529 mapped, 261 partial, 170 deferred, 2151 not applicable and zero
unreviewed.

