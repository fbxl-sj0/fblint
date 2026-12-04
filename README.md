# fb-linter

FreeBASIC lint and bounded static-analysis tools. Source is in `src/`, supporting
material is in `docs/`, and source integration notes stay alongside that
material. The local `build/` directory is scratch space; product builds and
runtime behavior do not depend on its contents. The FreeBASIC lint skill uses
the compatibility `fb_linter.exe` command.

The development source declares ruleset `2026.12.342`. The packaged Windows
executables in this folder still report `2026.10.280`; `.342` has not completed
whole-tree qualification or release promotion. Do not infer the binary version
from the source version.

The development source adds explicit conditional-readability checks
`FBL-BOOL-046` and `FBL-BOOL-047`. Their compiler-model boundaries are described
in [conditional readability checks](docs/CONDITIONAL-READABILITY-CHECKS.md).
Ruleset `.294` added explicit `FBL-ARR-017` advice for bounded local dynamic
arrays. `.298` accepts multiple unconditional constant-bound resizes when the
final shape is known. Focused behavior qualification remains pending; see
[dynamic bulk-copy coverage](docs/BULK-COPY-DYNAMIC-COVERAGE.md).
Ruleset `.299` adds explicit-only `FBL-DECL-039` for a local default followed
by an IF whose nonempty arms assign that local. Implicit or empty ELSE paths
retain the default. The check uses compiler-owned inferred-initializer targets
and offers review advice only; focused behavior qualification remains pending.
See [conditional initialization](docs/INTEGRATION-299-CONDITIONAL-INITIALIZATION.md).
Ruleset `.300` integrates `FBL-DECL-036` through `FBL-DECL-038` for source
locals that shadow the nearest earlier binding in an enclosing procedure scope.
The checks classify same-storage rebinding, initializer reuse, and unrelated or
missing initializers from compiler-owned binding and initializer ranges. The
existing `FBL-DECL-022` now follows intermediate `SCOPE` and `FOR` owners.
The new rules remain explicit-only and partial pending focused behavior
qualification; see [shadow value rules](docs/INTEGRATION-300-SHADOW-VALUES.md).

Ruleset `.301` extends `FBL-BOOL-009` through compiler-owned nested `WITH`
receivers. It requires the original receiver expression, selected base, scope
and promoted-local receipts. See
[WITH receiver coverage](docs/INTEGRATION-301-BRANCH-CLONE-WITH.md). Focused
behavior qualification and release promotion remain open.
Ruleset `.302` gives `FBL-INC-006` a specific explanation for mutable storage
definitions in guarded public includes, in the CLI and generated rule index.
This updates guidance only; the rule scope and diagnostic behavior did not
change. See
[the FBL-INC-006 explanation update](docs/INTEGRATION-302-INC-006-EXPLANATION.md).
Ruleset `.303` adds explicit-only `FBL-DESIGN-027` for compiler-owned mutable
module globals declared in `.bas` files. It complements the guarded-public-
include subset in `FBL-INC-006`; aliases and generated storage remain outside
this partial policy. See
[global mutable storage coverage](docs/INTEGRATION-303-GLOBAL-MUTABLE-STORAGE.md).
Ruleset `.304` replaces generic runtime and catalog explanations for seven
existing checks, including compiler diagnostics, unused locals, explicit-Any
reads before writes, and local/global shadowing. It changes guidance only; see
[rule explanation updates](docs/INTEGRATION-304-RULE-EXPLANATIONS.md).
Ruleset `.305` extends `FBL-NUM-009` from built-in comparisons to compiler-
counted integer/floating literals in source expressions, initializers, call
inputs, loop clauses and array bounds. Constants, enum members, unevaluated
contexts and scalar macro values remain quiet; the four upstream mappings stay
partial. See [magic number coverage](docs/INTEGRATION-305-MAGIC-NUMBERS.md).
Ruleset `.306` extends `FBL-DESIGN-027` to direct non-`SHARED` global, static
and thread-local definitions in `.bi` and `.inc` files. Guarded public-header
`SHARED` storage remains in `FBL-INC-006`; unguarded shared headers remain
outside this partial policy. See
[global header storage coverage](docs/INTEGRATION-306-GLOBAL-HEADER-STORAGE.md).
The normal Linux `fb_linter` remains `.292`; `.342` is a separate development
candidate at `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_342`.
Ruleset `.307` gives `FBL-DOC-021` through `FBL-DOC-030` rule-specific
explanations for parameter labels and coverage, private declarations, return
docs, constructor duplicates, and ignored-parameter docs. The checks retain
their explicit-selection behavior. See
[structured documentation rules](docs/INTEGRATION-307-DOC-RULE-EXPLANATIONS.md).
Ruleset `.308` also adds specific explanations for the three binary-transfer
documentation checks, including their compiler-selected size and format limits.
See [binary documentation rules](docs/INTEGRATION-308-BINARY-DOC-EXPLANATIONS.md).
Ruleset `.309` extends `FBL-DESIGN-027` to direct shared storage in `.bi` and
`.inc` files, including unguarded shared headers. `FBL-INC-006` remains the
separate guarded-public-header policy. See
[shared header storage coverage](docs/INTEGRATION-309-SHARED-HEADER-STORAGE.md).
Ruleset `.310` documents all eight `FBL-DOC-FILE` checks, including their
strict-header switches, first-80-line searches, compiler-selected operations
and include-protection evidence. The `FBL-DOC-FILE-007` message now matches its
actual trigger. See
[file documentation rules](docs/INTEGRATION-310-FILE-DOC-EXPLANATIONS.md).
Ruleset `.311` replaces the generic summaries for `FBL-ARR-002` through
`FBL-ARR-013` with their compiler-selected array and loop boundaries. See
[array safety rule explanations](docs/INTEGRATION-311-ARRAY-RULE-EXPLANATIONS.md).
Ruleset `.312` replaces generic summaries for `FBL-INC-001`, `002`, and
`005`, `007` through `010` with their public-header and native include
boundaries. `FBL-INC-006` already has a specific summary.
See [include policy rule explanations](docs/INTEGRATION-312-INCLUDE-EXPLANATIONS.md).
Ruleset `.313` adds specific summaries for `FBL-ERR-003` through `008`,
`010`, and `011`, covering handler ERR snapshots, installation scope and
runtime options, handler fallthrough, RESUME NEXT, manual ERR assignments,
cleanup, and compiler-rejected syntax. See
[error-handling rule explanations](docs/INTEGRATION-313-ERROR-RULE-EXPLANATIONS.md).
Ruleset `.314` adds precise summaries for seven fixed-string, allocation,
binary-transfer and character-pointer rules. See
[string-safety rule explanations](docs/INTEGRATION-314-STRING-RULE-EXPLANATIONS.md).
Ruleset `.315` removes duplicate runtime-summary cases and aligns
`FBL-PTR-033` with its generator and rule-index description. No finding
behavior changed. See [runtime summary cleanup](docs/INTEGRATION-315-SUMMARY-CLEANUP.md).
Ruleset `.316` replaces generic summaries for seven OPTION policies, covering
placement, repeats, implicit array bounds, OPTION ESCAPE, OPTION GOSUB and QB
visibility defaults. See
[compiler option rule explanations](docs/INTEGRATION-316-OPTION-RULE-EXPLANATIONS.md).
Ruleset `.317` gives rule-specific explanations to the remaining generic
Boolean guards, predicate checks and covered `ELSEIF` rules. See
[Boolean rule explanations](docs/INTEGRATION-317-BOOLEAN-RULE-EXPLANATIONS.md).
Ruleset `.336` gives `FBL520` through `FBL523` source-specific array summaries
and groups them under array safety. These explain implicit module bounds,
module-level bound-query advice, access after `ERASE`, and preserved resizing
without recognized geometric growth. See
[array rule explanations](docs/INTEGRATION-336-ARRAY-RULE-EXPLANATIONS.md).
Ruleset `.337` explains 18 target-aware rules for runtime API availability,
graphics state, embedded memory and filesystem conventions, and mobile or
retro lifecycle/input constraints. Their families now identify target,
embedded, retro, or graphics policy in the CLI and rule browser. See
[target compatibility rule explanations](docs/INTEGRATION-337-TARGET-RULE-EXPLANATIONS.md).
Ruleset `.338` gives 21 network, thread/graphics lock, file, include, ABI and
preprocessor policies source-specific summaries and useful browser families.
It preserves their compiler-selected identities, control-flow requirements,
target gates and policy fallbacks. See
[boundary rule explanations](docs/INTEGRATION-338-BOUNDARY-RULE-EXPLANATIONS.md).
Ruleset `.339` gives the final seven legacy rows source-specific summaries and
families for shared-state ownership, pointer safety, ABI, error handling,
loops and Boolean logic. It also corrects `FBL610`'s control-flow family in the
runtime, generator and index. The generated rule index has no generic
family-placeholder summaries. See
[final rule explanations](docs/INTEGRATION-339-FINAL-RULE-EXPLANATIONS.md).
Ruleset `.340` extends `FBL-BOOL-020` with one-level Boolean absorption when
all operands are stable compiler-bound local Boolean values and the operator
families match. Calls, fields, aliases and mixed eager/short-circuit forms
remain quiet. The advice preserves result type and offers no automatic rewrite.
See [Boolean absorption](docs/INTEGRATION-340-BOOLEAN-ABSORPTION.md).
Ruleset `.341` extends that proof across bounded nested trees that use the same
complementary built-in operator. Every leaf must remain a stable local Boolean
atom with the same binding and Not parity for the absorbed value. Other trees
and alias/purity forms stay outside; upstream mappings remain partial. See
[nested Boolean absorption](docs/INTEGRATION-341-BOOLEAN-ABSORPTION.md).
Ruleset `.342` lets `FBL317` use an original compiler-valued index when its
conversion to the selected built-in integer type is proved value-preserving.
It also fixes `FBL317`'s runtime family and explanation so VS Code and the
generated rule index agree. See
[constant array index coverage](docs/INTEGRATION-342-ARRAY-CONSTANT-INDEX.md).
Ruleset `.335` gives `FBL318` and `FBL319` specific resource-pairing
summaries for disk-unit ownership and ScreenLock balance. See
[resource-pairing explanations](docs/INTEGRATION-335-RESOURCE-PAIRING-EXPLANATIONS.md).
Ruleset `.334` gives `FBL500`, `FBL510`, `FBL513`, `FBL514`, `FBL516` and
`FBL517` source-specific descriptions for fixed-character capacity, slicing,
trimming and file formatting. See
[string and file-I/O explanations](docs/INTEGRATION-334-STRING-IO-EXPLANATIONS.md).
Ruleset `.333` gives `FBL314` and `FBL321` compiler-specific explanations
and correct family labels. See
[compiler diagnostic rule explanations](docs/INTEGRATION-333-COMPILER-DIAGNOSTICS.md).
Ruleset `.332` gives `FBL100`, `FBL102`, `FBL103`, `FBL104`, `FBL110`,
`FBL111`, `FBL112` and `FBL113` rule-specific explanations and correct family
labels. See [core rule explanations](docs/INTEGRATION-332-CORE-RULE-EXPLANATIONS.md).
Ruleset `.331` documents the legacy file-header, footer and section rules
`FBL020` through `FBL026`, plus `FBL030` through `FBL032`. Their rule-list
family now reflects documentation. See
[source documentation rule explanations](docs/INTEGRATION-331-SOURCE-DOCUMENTATION-EXPLANATIONS.md).
Ruleset `.330` gives `FBL004`, `FBL005`, `FBL007`, `FBL008` and `FBL012`
specific source-policy summaries and corrects their rule-list family labels.
See [legacy source-rule explanations](docs/INTEGRATION-330-LEGACY-SOURCE-RULES.md).
Ruleset `.329` gives `FBL014` and `FBL015` specific descriptions and places
`FBL014` in the documentation family to match its actual raw-transfer check.
See [legacy rule explanations](docs/INTEGRATION-329-LEGACY-RULE-EXPLANATIONS.md).
Ruleset `.328` gives `FBL-DOC-SUP-002`, `FBL-NUM-008` and `FBL-PTR-023`
specific summaries for unsupported file-level suppression, ungrouped comparison
precedence and managed placement construction. See
[mixed rule explanations](docs/INTEGRATION-328-MIXED-RULE-EXPLANATIONS.md).
Ruleset `.327` clarifies `FBL-ABI-002` and `FBL-ABI-004` using the original
compiler-recorded LIBRARY prototype facts. Their messages now request review
of dynamic String and calling-convention boundaries without claiming an
imported library contract. See
[external ABI rule explanations](docs/INTEGRATION-327-ABI-EXPLANATIONS.md).
Ruleset `.326` documents `FBL-TEST-002` through `005`, including the
compiler-selected assertion and public-function boundaries. It also corrects
the `FBL-TEST-004/005` messages so they describe same-line markers instead of
claiming test discovery. See
[test policy rule explanations](docs/INTEGRATION-326-TEST-RULE-EXPLANATIONS.md).
Ruleset `.325` gives `FBL-RET-002`, `005`, `006` and `007` specific
summaries for missing result writes, mixed return styles, direct recursion and
cleanup-named labels. See
[function result rule explanations](docs/INTEGRATION-325-RETURN-EXPLANATIONS.md).
Ruleset `.324` gives `FBL-LOOP-001`, `FBL-LOOP-005` and `FBL-LOOP-009`
specific summaries for compiler-reported FOR bounds, rejected NEXT bindings
and linear ReDim Preserve growth. See
[loop rule explanations](docs/INTEGRATION-324-LOOP-EXPLANATIONS.md).
Ruleset `.323` gives `FBL-IO-003`, `FBL-IO-004` and `FBL-IO-017`
rule-specific explanations for local OPEN ownership, early exits and consecutive
FreeFile results. See
[file ownership and session explanations](docs/INTEGRATION-323-FILE-OWNERSHIP-EXPLANATIONS.md).
Ruleset `.322` gives `FBL-DECL-001`, `003`, `005`, `012`, `014` and `015`
rule-specific descriptions for mixed DIM typing, compiler diagnostics, scoped
name collisions, external callbacks, procedure signatures and @returns claims.
See [declaration rule explanations](docs/INTEGRATION-322-DECLARATION-EXPLANATIONS.md).
Ruleset `.321` gives `FBL-CASE-009`, `FBL-CF-003`, `FBL-CF-004` and
`FBL-CF-006` rule-specific explanations for CASE literal masks, GOTO resource
ownership, ON ERROR targets and GOSUB fallthrough. See
[CASE and control-flow explanations](docs/INTEGRATION-321-CASE-CONTROL-EXPLANATIONS.md).
Ruleset `.320` gives `FBL-BUILD-001` through `FBL-BUILD-006` rule-specific
summaries for compiler output paths, packaging cleanup and inputs, discarded
build status, lint-source coverage, and generated-file markers. See
[build rule explanations](docs/INTEGRATION-320-BUILD-RULE-EXPLANATIONS.md).
Ruleset `.319` replaces generic security summaries for `FBL-SEC-001` through
`FBL-SEC-007` with the existing Shell, temporary-file, credential-text, output
and socket-address boundaries. This changes guidance only. See
[security rule explanations](docs/INTEGRATION-319-SECURITY-RULE-EXPLANATIONS.md).
Ruleset `.318` replaces generic summaries for `FBL-PAIR-001` through
`FBL-PAIR-007` with their lock, thread, resource and status-result boundaries.
See [resource pairing rule explanations](docs/INTEGRATION-318-PAIR-RULE-EXPLANATIONS.md).

The packaged executables use ruleset `2026.10.280`:

- `fb_lint.exe`: source policies and local semantic checks, 722 diagnostic IDs.
- `fb_analyzer.exe`: stateful analysis, 98 IDs; accepted compiler facts required.
- `fb_linter.exe`: combined behavior for existing callers, 820 IDs.

These commands share one compiled core. `--engine lint|analyze|all` overrides the
default; `--list-checks` lists provider ownership and input requirements.
[Installation, qualification and rollback](docs/INTEGRATION-280-CURRENT-CONTRIBUTIONS.md)
record the exact identities and scope.

The [.280 combined update](docs/INTEGRATION-280-CURRENT-CONTRIBUTIONS.md) integrates fourteen contributions
over the intervening .279 fixes. Native LEN contracts, McCabe decision
complexity, namespace aliases, constructor policies and repeated header
definitions have scoped acceptance evidence. Pointer-conversion snapshots
and directive-only literal comparisons retain their validated source
relationships. Omitted ByRef defaults preserve both declaration and call
ownership; compiler-created integer defaults retain their selected runtime
formal and typed constant. Counted assertion scopes separate preprocessing
inputs from runtime literal policies. Macro references use a bounded allocation domain. The release records focused/cache checks, the 189 Make-selected
compiler roots at the captured v38 source cut plus three assertion observer
source fixes and one lexer endpoint repair, twenty-five installed checks
and the verified .279 rollback. Later canonical compiler development is
outside that source qualification; exact root paths and source hashes are
recorded in the release receipt. All 189 native inputs are current;
168 full strict analyses are fresh and 21 retain exact-input unchanged-core
evidence with no secondary source-compiler requests. Maintained focused
controls keep their actual earlier producer identity.
Nine original rows close; nine affected rows retain explicit partial scope.

The [.279 native policy update](docs/INTEGRATION-279-REGEX-RANGES.md) closes six
original backlog entries after 21 private qualification phases, three public
product-discovery checks and eight installed rule controls. The string-repetition
entry remains partial: byte fill is broader, but whole-string repetition still
has an executed counterexample. The native regex adapter is statically linked
and imports no regex DLLs.

The [.273 numeric destination update](docs/INTEGRATION-273-NUMERIC-DESTINATIONS.md)
shares native conversion inputs across assignments, calls, operators, defaults,
loops, indexes and character intrinsics. Immediate-product traversal also handles
a deep expression that exhausted .272's work budget. The registered 32 cases
verify 149 findings; 27 legacy cases, 12 input-contract controls and eight actual
installed product controls pass. Two upstream entries close without adding IDs.
General narrowing remains partial for 128-bit type/value coverage. The compiler
and reader are unchanged.

Assertion side-effect coverage maps to the existing native check. Optional
`assertion-mutable-inputs-only=true` selects declared mutable references,
arrays, pointers and receivers, preserving general call-safety advice as the
default. Seventeen maintained cases cover 109 findings across four dialects.
The Clippy precision gap is closed; Python unittest-specific W1503 is
inapplicable. No rule ID or provider was added. Optional type-hint receipts
also no longer cause false indirect-call ownership failures.

Since .269, written type trees and native byte conversion observations are requested only
by their selected lint policies. Unrelated checks omit those families;
older .268 producers remain supported. This capture change adds no
inventory closures and makes no elapsed-speed comparison.

The original remaining-rule goal started with 586 open entries. The upstream
inventory now records 529 mapped, 261 partial and 170 deferred entries (431
partial or deferred). The Cva_List rules are marked partial because the
development source integration is newer than their private qualification. A
current focused fixture run matches all 22 marked findings; the full PowerShell
suite was not run because its scratch guard requires a C: or E: volume. No
whole-tree or release qualification is claimed. Native byte-order and
written-type complexity policies are mapped. Physical type parents retain
generated children in their scores; wholly generated roots stay excluded. Late
initialization and persistent mutable defaults remain partial. The `.299`
conditional-default check is integrated as partial coverage. Nested branch
bodies, broader dynamic-array bulk-copy coverage and the remaining copy-policy
work stay open. `.298` adds multiple constant-bound local dynamic-array resizes
to `FBL-ARR-017`; focused behavior qualification remains pending. Three copy policies now
provide installed partial coverage with shared native mutation and call analysis.
Const reference-returning initializers, macro-generated formals and rank-one array
formals are qualified with shared, counted macro access inputs. The `.298`
candidate also checks macro ByRef uses when an exact surviving source node and
selected call/formal are available; mutable or unknown modes remain unsafe.
Focused behavior qualification is pending, and broader source/lifetime coverage
remains open.
The new opt-in rules cover unqueried local arrays, parameters and THIS used only
in self-recursion, and ignored transfer amounts. The two recursion policies share
one graph; transfer-count def-use belongs to the analyzer.
Eight new opt-in lint policies cover parameter passing, pointer alignment and
element units, descriptor sizes, midpoint overflow, special-member consistency
and whole-binding casts. The last has installed partial coverage; demonstrated
constant/static cases remain open. Those eight policies left the compiler and runtime libraries unchanged.
Seven additional explicit lint policies cover storage visibility, Const pointees,
parent delegation, output parameters, enum usage, temporary aggregate writes and
hierarchy downcasts. A configured facade-header policy uses declared file roles.
Value-taking CLI options now preserve discovery of the input project's config.
Four explicit native lint policies cover pointer representations, missing string
terminators, swapped arguments and unsafe signal-handler work. Pointer-copy and
terminator coverage remain partial. Shared source freshness checks reject stale
inputs, and equivalent-branch scheduling avoids keys with no possible partner.
The [full backlog ledger](docs/REMAINING-COVERAGE-20261021.csv) retains its
October 21 snapshot; its historical total was 450 open entries. The [previous architecture checkpoint](docs/INTEGRATION-245-ARCHITECTURE.md)
records the original product split and profiling changes.

The [analysis architecture investigation](docs/ANALYSIS-ARCHITECTURE-20261021.md)
records measured costs, query reuse, direct binary-field import and product
boundaries. Completed compiler diagnostics have a separate input contract from
accepted AST facts. See [test routing and coverage accounting](docs/TESTING.md).

<!-- integration-244-installed -->
The previous checkpoint was ruleset `2026.10.244`, with 696 catalogue IDs.
[Release evidence and rollback identities](docs/INTEGRATION-244-RELEASE.md)
record the complete 186-root compiler qualification and eleven installed controls.
The four accepted upstream mappings add these policies:

- `FBL-API-030`: configured warnings for compiler-bound named and primitive
  type references; an unconfigured policy stays quiet.
- `FBL-DESIGN-017` and `FBL-DESIGN-018`: explicit informational checks for
  proved native layout padding and possible padding savings.
- `FBL-STR-026`: explicit warnings for impossible constant equality CASE
  alternatives under a proved case-folded selector.

These policies preserve malformed-model refusal and physical source identity.
The installed constructor check uses declared source-field order, excluding
compiler array descriptors while preserving conservative receiver handling.
Layout advice requires ABI review and offers no automatic reordering. Compiler
qualification does not qualify TurboTrek or Midisoft application scans.


The semantic reader accepts FBC's self-describing `FBCSEMB1` binary transport
and the diagnostic schema-27 TSV transport. Binary records and shared strings
remain compact in memory. `src/fbc-semantic-elements.bi` and
`src/fbc-semantic-binary.bi` must match the compiler's public includes. The
compiler's `build_scripts/update-semantic-binary-contract.py --linter-root C:/fblint`
checks those copies against the documented record table.
Binary headers require the complete transport metadata, a known export mode and
well-formed capability versions. Unsupported required facts are refused before
analysis. Tests which mutate TSV rows explicitly request `-semantic-model-text`
from the current producer; bundle and transport gates retain binary coverage.

Persistent semantic caching is enabled by default. Compiler artifacts live in
`.semantic-cache/fblint-v2` beside the selected compiler; `--semantic-cache <dir>`
selects another parent directory. Reuse checks source SHA-256, compiler identity,
arguments, environment and include resolution, including newly shadowed includes.
Changed roots and dependents rebuild. Accepted independent roots also retain
ordered lint findings, keyed by the linter, configuration, project index and
preceding publication state. Compiler headers are reused with their verified
compilation context. Date/time/command-line-dependent models, partial analysis,
source fixes and linking bypass finding reuse.

`--no-semantic-cache` disables persistent reuse. `--no-semantic-result-cache`
reruns rules while retaining compiler artifact reuse. `--timings` separates
compiler launches, artifact hits and analysis-result hits. Owned cache storage
is bounded to 512 MiB for compiler artifacts and 64 MiB for findings; damaged or
incomplete entries become misses. Shared-root and external-bundle scans retain
the existing validated in-process replay path.
Cache workers own private C stdio streams and streaming SHA-256 state, so their
reads and hashes can run beside the main thread's FreeBASIC file I/O. Cache
publication uses a nonblocking CRT/POSIX byte-range lease and a short thread
gate; closing a stream or exiting releases its lease. Failed leases bypass the
cache. Eviction keeps an entry's enumeration anchor until its other files have
been removed. DOS uses 8.3 names under `semcache/fblint2`, with the complete hash
still checked inside each manifest.

The compiler's `tests/semantic-sidecar/test_binary_transport.py` is the matching
producer/consumer integration gate. It covers binary/text fact parity, malformed
models, preserved-timestamp edits, include shadowing, configuration context,
project-index changes and exact finding replay.

## Files

- `fb_linter.exe`: installed linter. Keep it at `C:\fblint\fb_linter.exe`; the
  local lint skill uses that exact path.
- `src/fb_linter.bas` and `src/fb_linter_*.bi`: main program and implementation
  modules.
- `src/fb_linter_rule_catalog.bi` and `docs/RULES.md`: generated compiled rule
  catalog and readable rule index. Run `generate_rule_catalog.ps1` after rule
  changes.
- `docs/UPSTREAM-RULE-AUDIT.md`: the persistent rule-by-rule audit of Ruff, Clippy,
  Pylint, clang-tidy, and Rubberduck inspections.
- `docs/SOURCE-MODULE-BOUNDARIES.md`: the compiled product boundary and retained
  private or retired source modules.
- `generate_upstream_rule_inventory.ps1` and
  `docs/UPSTREAM-RULE-INVENTORY.csv`: refreshable source-catalog inventory with
  per-entry review status. The generator preserves reviewed dispositions.
- `docs/candidate_recurring_logic_20260924.csv` and
  `docs/old_recurring_logic_20260924.csv`: supporting rule-review snapshots.
- `docs/compiler-semantic-model.md`: semantic-sidecar contract and limitations.
- `docs/UNICODE-SOURCE-CHECKS.md`: complete pinned lookalike mappings, word
  policy, settings, bounds and source coordinates.
- `docs/NUMERIC-CONVERSION-CHECKS.md`: compiler-typed explicit casts, exact
  constant values, identity conversions, source coordinates and limitations.
- `docs/VA-LIST-CHECKS.md`: supported Cva_List lifecycle and Cva_Arg flow checks,
  compiler requirements and conservative boundaries.
- `docs/NUMERIC-SEMANTIC-MIGRATION.md`: original numeric heuristic replacements,
  assignment destination receipts, target promotions and coverage limits.
- `docs/FLOAT-LITERAL-CHECKS.md`: exact native floating-literal loss, shortest
  precision, accepted initializer exemptions and pinned qualification scope.
- `docs/MEMORY-SEMANTIC-MIGRATION.md`: local allocation ownership, released-value
  reuse, unknown escapes and conservative control-flow coverage.
- `docs/ROUTINE-METRICS.md`: compiler-owned return and statement counting,
  configuration, selected-build ownership and transport limitations.
- `docs/SEMANTIC-DESIGN-BUDGETS.md`: direct public-method and instance-field
  budgets using canonical ownership, visibility and source bindings.
- `docs/SEMANTIC-ANCESTRY.md`: canonical ancestor budgets, qualified framework
  exclusions, graph validation and encoded/expanded declaration sites.
- `docs/PROPERTY-API-CHECKS.md`: public setter read-interface policy, actual
  property-group ownership, safe conversion controls and callability limits.
- `docs/OVERRIDE-MARKER-CHECKS.md`: parser-owned explicit OVERRIDE advice,
  macro-aware receipts, declaration sites and destructor policy.
- `docs/NESTED-CONDITIONAL-CHECKS.md`: direct nested IIf operands, compiler-owned
  grouping/conversions and preservation of lazy evaluation.
- `docs/FORMAL-PARAMETER-CHECKS.md`: individual continued formals, complete
  parser receipts, source ownership and generated-declaration exclusions.
- `docs/PARAMETER-NAME-CHECKS.md`: original unnamed prototypes with definitions
  or resolved overrides, comment/tag exclusions and exact physical sites.
- `docs/NAMESPACE-CHECKS.md`: immediate-parent namespace repetition using actual
  ownership, independently mapped source sites and explicit macro exclusions.
- `docs/DENIED-NAME-CHECKS.md`: real declaration/body-name policies, exact and
  initial-match regex configuration, exemptions and verified physical sites.
- `docs/FIXED-WIDTH-LONG-CHECKS.md`: fixed-width integer guarantees and retirement
  of the unsupported FBL423 portability claim.
- `docs/DECODED-SUPPRESSION-CHECKS.md`: shared decoded suppression comments for
  root and included sources, independent of the selected semantic rule family.
- `docs/EMPTY-BODY-CHECKS.md`: accepted IF/ELSE/CASE and loop bodies, declaration
  weights, inline ownership and side-effect-preserving review policy.
- `docs/CONTROL-TRANSFER-CHECKS.md`: compiler graph proofs for unnecessary
  alternatives and terminal transfers, including cleanup and unknown flow.
- `docs/COMPARISON-CHECKS.md`: independent constant-placement, integer-truth
  and Boolean-constant policies using compiler-owned operands and exact values.
- `docs/SELF-COMPARISON-CHECKS.md`: stable typed self comparisons, NaN-sensitive
  advice and selected pure runtime equivalents with actual argument identities.
- `docs/REPEATED-OPERATIONS.md`: typed repeated arithmetic, logical and bitwise
  operands, original aggregate storage, named constants and effect boundaries.
- `docs/BOOLEAN-ALGEBRA-CHECKS.md`: compiler-owned negation, neutral operands
  and constant logical results, with exact type/evaluation constraints.
- `docs/BRANCH-STRUCTURE-CHECKS.md`: compiler-owned sole-child If/Else wrappers,
  independent scalar truth normalization and condition-temporary boundaries.
- `docs/BRANCH-INVERSION-CHECKS.md`: typed positive-test If/Else advice, original
  operand order, bitwise/overload controls and source-owned reporting sites.
- `docs/DENIED-MACRO-CHECKS.md`: configured canonical macro expansions from
  compiler-selected identities, not textual name matches.
- `docs/DENIED-API-CHECKS.md`: configured fields and selected procedure families,
  constructors, macro origins, source revisions and review-only replacements.
- `docs/VARIADIC-DEFINITION-CHECKS.md`: actual variadic bodies, accepted language
  linkage, physical/generated header sites and foreign-interface exclusions.
- `docs/PARAMETER-BYVAL-POLICY.md`: compiler-bound scalar input advice, actual
  forwarding modes, address escapes and caller-review limits.
- `docs/CRT-OPEN-MODE-CHECKS.md`: selected C stream APIs, decoded constant modes,
  target extensions, literal pointer origins and non-writing review advice.
- `docs/MEMSET-ARGUMENT-CHECKS.md`: compiler-valued raw fills, byte boundaries,
  compatible C interfaces and physical call or macro sites.
- `docs/MANUAL-SWAP-CHECKS.md`: built-in copy and XOR exchanges, typed storage
  paths, temporary observations, address stability and review-only SWAP advice.
- `docs/ASSIGNMENT-OPERATOR-CHECKS.md`: built-in reassignment and repeated-target
  policies, original operand storage, promotions and short-circuit evaluation.
- `docs/POINTER-IDENTITY-CHECKS.md`: cancelling built-in address/dereference pairs,
  exact qualifiers, repeated steps, native contexts and temporary type limits.
- `docs/NUMERIC-PAIRS-CHECKS.md`: original signed ABS conversions and repeated
  typed comparison operands, including IEEE unordered behavior.
- `docs/BIT-MASK-CHECKS.md`: compiler-valued masks, aligned comparison boundaries,
  selected conversions, independent native algebra and reader bounds.
- `docs/COMPARISON-RANGE-CHECKS.md`: selected integer, IEEE and string bounds,
  managed STRING inputs, conjunction cycles and atomic graph refusal.
- `docs/EMPTY-FOR-RANGES.md`: compiler-selected initial comparisons after bound
  and step conversion, inclusive equality and physical report sites.
- `docs/NAME-REPETITION-CHECKS.md`: public direct namespace items, original word
  boundaries, exact-repeat policy and configurable conversion-prefix allowances.
- `docs/ENUM-NAME-CHECKS.md`: complete enum groups, member/type repetitions,
  whole-word affixes, thresholds and exported-interface controls.
- `docs/FIELD-NAME-CHECKS.md`: complete source FIELD groups, independent names,
  whole-word affixes, scalar Boolean exemptions and actual interface exposure.
- `docs/LEGACY-KEYWORD-CHECKS.md`: accepted LET/CALL/DEF statements, actual
  dialect contexts, macro/physical sites and QB forward-call compatibility.
- `docs/OPTION-BASE-CHECKS.md`: complete accepted directives, committed default
  values, physical opening tokens and macro-invocation sites.
- `generate_confusable_data.ps1`: reproducible Unicode table verification;
  regeneration requires explicit `-Write`.
- `test_confusable_rules.ps1`: all mappings and six encodings, word/policy
  counterexamples, and checked native table/allowlist drivers.
- `docs/recurring_problem_research.md`: supporting research, rule coverage, and
  known analysis limits.
- `fblint.example.toml`: complete project-configuration example.
- `src/fb_linter_boolean_worker.bi`: bounded in-process worker which overlaps a
  compiler replay query with main-thread rule analysis without sharing the
  semantic graph.
- `src/fb_linter_semantic_worker.bi`: one-file-ahead compiler prefetch for
  independent `.bas` inputs, with main-thread validation and publication.
- `test_internal_parallelism.ps1`: serial/parallel finding parity, semantic
  prefetch, worker timing, progress ordering and job-bound regression coverage.
- `test_proposed_rules.ps1`, `test_recurring_rules.ps1`, and
  `test_fix_rules.ps1`: rule and repair regression runners.
- `test_declaration_budgets.ps1`: independent fixed/filtered/positional argument
  and body-local/namespace budgets, including prototypes, encodings and compiler
  omissions. `-Section core` and `-Section boundaries` provide focused runs.
- `test_statement_metrics.ps1`: compiler-owned routine statements and explicit
  returns, including GOSUB policy, loop exits, expanded routines and missing
  reflections. Source, reflection and integration sections can run separately.
- `test_branch_metrics.ps1`: exact written branch-arm counts, inline ELSE,
  numeric-label dialects, selected targets, macro sites and missing ownership.
- `test_branch_structure.ps1`: reviewed nested If/ElseIf sites, selected cleanup,
  macro replay arm ownership, native conversion/lifetime oracles and encodings.
- `test_branch_inversion.ps1`: actual two-arm Boolean/inequality conditions,
  bitwise and overload counterexamples, source ownership and native truth checks.
- `test_denied_macros.ps1`: 55 selected-expansion cases, including redefinitions,
  empty/nested output, inactive controls, encodings and damaged exports.
- `test_denied_api.ps1`: 55 configured-use cases with independent sites, overloads,
  macro/constructor evidence, six encodings and damaged genuine exports.
- `test_nested_conditionals.ps1`: direct IIf argument roles, groups and casts,
  lazy native evaluation, encoded sources and missing/corrupt semantic facts.
- `test_formal_parameter_spans.ps1`: complete individual-formal locations,
  unnamed/variadic declarations, callbacks, encodings and corrupted ownership.
- `test_parameter_names.ps1`: defined prototype names, tag configuration,
  jump-table/link identity controls and missing or corrupt evidence.
- `test_namespace_inception.ps1`: immediate-parent identities, reopenings,
  physical #line mapping, encoded sources and damaged declaration evidence.
- `test_name_repetitions.ps1`: 54 direct-item cases covering public kinds, word
  boundaries, includes, encodings, dialects, settings and damaged real exports.
- `test_enum_names.ps1`: 62 complete-group cases covering individual names,
  common affixes, actual owners, public APIs, thresholds and damaged exports.
- `test_field_names.ps1`: 69 complete-field cases covering complex declarations,
  private/protected/public ownership, thresholds, words and damaged receipts.
- `test_denied_names.ps1`: actual declaration kinds, definition-formal identities,
  regex/exemption precedence, six encodings and missing or corrupt model evidence.
- `test_fixed_width_long.ps1` and `test_portability_tokens.ps1`: compiler-proved
  integer widths and exact environment API tokens, with deliberate name controls.
- `test_decoded_suppressions.ps1`: independent root/header suppression checks
  across six encodings without enabling an unrelated rule family.
- `test_empty_body_rules.ps1`: empty control bodies across encodings, target
  selections, expansions and includes, with overloaded iterator controls.
- `test_control_transfer_rules.ps1`: exact alternative/tail sites, observed
  graph receipts, cleanup equivalence and Windows/Linux target checks.
- `test_secondary_semantic_query.ps1`: runtime-checked root-index preservation
  when a secondary compiler query succeeds, fails or exhausts its work budget.
- `test_semantic_schema27.ps1`: native production-reader checks for source,
  macro, statement, normalized-type and flow graphs, with malformed-model
  controls. `-ReferenceReader` optionally compares cases with FBC's independent
  reader. Python is a test oracle only, not a linter runtime dependency.
- `test_footer_rules.ps1`: strict footer identity across basename and path forms,
  with stale-name and trailing-text counterexamples.
- `test_string_literal_rules.ps1`: exact literal-join, dialect, and style
  preference checks against compiler-folded source ranges.
- `test_call_argument_rules.ps1`: compiler-bound argument-order checks,
  including overloads, methods, continuations and deliberate counterexamples.
- `test_variadic_policy.ps1`: compiler-owned body/linkage/slot proofs, four
  dialects, six encodings and unavailable/damaged evidence controls.
- `test_contract_rules.ps1`: declaration/body names, virtual defaults,
  inherited parameter names and field hiding, with exact target locations,
  included-header suppressions and observed runtime counterexamples.
- `test_member_contract_rules.ps1`: override visibility, exposed mutable
  instance state and exact receiver use, including other-object aliases,
  included bodies, continued headers and observed dispatch behavior.
- `test_public_method_budget.ps1` and `test_instance_field_budget.ps1`: member
  counts, threshold/configuration boundaries, six encodings, unavailable facts,
  suppression use, native Windows execution and Linux front-end checks.
- `test_enum_rules.ps1`: exact compiler-resolved member values, aliases,
  default initialization and Boolean use, including EXTERN/anonymous enums,
  target width, continuations, suppressions and observed native behavior.
- `test_semantic_concurrency.ps1`: deterministic temporary-name reservations
  and simultaneous compiler-backed literal checks.
- `test_product_cli.ps1`: product command-line and automation-contract tests.
- `test_semantic_status.ps1`: required compiler-fact availability, controlled
  export failures, mixed roots and independent operational exit status.
- `test_include_identity_rules.ps1`: compiler-opened include identity, exact
  first-site locations, preprocessing barriers and repeatable-header policy.
- `test_let_rules.ps1`: modern LET destination identity, expanded macro/assembly
  uses, exact coordinates, model availability and observed assignment order.
- `test_c_format_rules.ps1`: `FBL-FMT-006` format grammar and `FBL-FMT-007`
  promoted argument types, including compiler-decoded constants, continued/
  included calls, target ABI exports and safe native output. It also tests the
  expanded `FBL-FMT-004` arity and `FBL-FMT-005` truncation checks.
- `test_constant_rules.ps1`: compiler-valued comparisons in ordinary expressions
  and complete If/IIf tests, including headers, continuations, dialects,
  independent suppressions, failed exports and observed native execution.
- `test_arithmetic_rules.ps1`: compiler-valued division, remainder and numeric
  For steps, including separate opt-in policies, headers, continuations,
  actual target widths, suppression controls and safe native execution.
- `test_case_rules.ps1`: typed nested Select Case coverage, enum members,
  strings, exact integer widths, floating branch semantics, macro boundaries
  and independent non-enum fallback policy, with native execution controls.
- `test_source_unicode_rules.ps1`: actual raw controls across UTF-8 and both
  byte orders of UTF-16/32, decoded physical lines, literal modes, suppression,
  stdin, malformed inputs, production bounds and duplicate input paths.
- `test_bidi_rules.ps1`: decoded string values, real nested comment boundaries,
  balancing, source encodings, user headers and explicit semantic coverage gaps.
- `test_assignment_rules.ps1`: compiler-bound self-copies, storage paths,
  array parameters, typed pointer constants, casts, source encodings, headers,
  and failure gates.
- `test_assignment_sequences.ps1`: compiler-bound reciprocal copies, real
  statement adjacency, effectful-copy exclusions and initializer pairs.
- `test_conversion_rules.ps1`: scalar type matrices, exact values and sites,
  compound operands, encodings, enum/Boolean/overload controls, QB width and
  independent conversion-analysis bounds.
- `test_logical_rules.ps1`: original compiler comparison operands, logical Return
  boundaries, six encodings, both target matrices and long-chain controls.
- `test_comparison_chains.py` and `test_logical_reader.bas`: three compiler
  backends, grouping and overload boundaries, unchanged shared rows, source
  revision checks, malformed receipts and atomic publication failures.
- `test_method_rules.ps1`: compiler-defined method hiding, aliases, descriptor
  ranks, virtual controls, macros, six encodings and observed native dispatch.
- `test_declaration_policy.ps1`: compiler-owned access sections, accepted
  redeclarations and exact empty String defaults, with explicit coverage limits.
- `test_copy_rules.ps1`: compiler-owned copy constructors and LET, proved
  source writes, base initialization and opt-in interface policy. Core and
  boundaries sections cover target models, encodings and native behavior.
- `test_dispatch_rules.ps1`: compiler-selected ancestor calls, destruction
  interfaces and virtual near misses. Core and boundaries sections cover exact
  sites, quiet controls, six source encodings, configuration and native proof.
- `test_lifecycle_rules.ps1`: compiler-selected lifecycle slots, reachable
  call paths and configurable override visibility, with native runtime proof.
- `test_symbol_policy.ps1`: canonical Boolean fields/formals, configurable
  short/disallowed names, independent prototype groups and lexical single-letter
  counts, including implicit/expanded bindings, exact coordinates, encodings
  and configuration boundaries.
- `test_context_rule_cache.ps1`, `test_semantic_core_cache.ps1`, and
  `test_semantic_bundle.ps1`: cached whole-context rule parity, source-scoped
  semantic replay, saved-model reuse, structured warning parity, stale-input
  rejection, and caller-owned artifact protection.
- `test_all.ps1`: all listed regression suites against one selected binary; routes
  the semantic/build compilers explicitly and checks all three binary hashes.
- `test_*.bas`, `test_*.bi`, `long_file.bas`, `fixtures/`, and
  `test_project_root/`: automated and manual diagnostic fixtures. Some contain
  deliberate errors; do not treat the whole tree as production source.

The existing fixture paths are preserved because the test runners depend on
them. Not every manual fixture is included in the automated suites.

## Analysis model

The linter combines project indexing, parser-backed symbol tracking, focused
state machines, and conservative text checks. Stateful rules retain facts only
while the source proves they remain valid. Unknown calls and unresolved branch
boundaries discard affected facts rather than treating uncertainty as safety.

Strict file documentation checks (`FBL020` through `FBL030`) accept the source
basename or a relative/absolute path whose final component is that basename in
the closing footer. A different file name or extra text after the name remains
a diagnostic; C-style and FreeBASIC block-comment footer forms are supported.

Current stateful checks include file access direction, EOF loop direction,
`FreeFile` reuse, directory enumeration replacement (`FBL-IO-018`), dynamic
string borrow invalidation (`FBL-PTR-017`), selected `ReDim Preserve` shape
changes (`FBL-ARR-002` and `FBL-ARR-003`), direct constant out-of-bounds
array indexes (`FBL317` and `FBL-ARR-011`), selected Rnd index ranges
(`FBL-ARR-012`), and stable scalar FOR index ranges (`FBL-ARR-013`). The array
range checks require a current compiler model. They use resolved fixed bounds,
original inputs and FBC-selected integer conversions, including fields, macros
and qualified accesses. Unknown dynamic bounds and unevaluated queries remain
quiet. Local random temporaries require native assignment dominance; guarded,
reassigned or escaped values do not establish the same range proof.
Comprehensive findings are retained at each distinct source location; console
presentation does not remove later instances of the same rule.

The style pass checks indentation width and block structure (`FBL015` through
`FBL017`) plus comma spacing (`FBL018` and `FBL019`). It masks strings and
comments, joins continued statements, skips translated bindings, and abandons
block state across conditional preprocessing rather than guessing. Both common
`Select Case` layouts are accepted when they are consistent within a block.
Use `--indent-width <n>` to select the number of spaces per level; the default
is four. `--indent-width auto` infers the smallest stable space indentation in
each source file. It keeps the configured width when tabs, one-space indents,
or conflicting indentation prevent a reliable inference. The style profile
also reports hexadecimal literals whose A-F digits mix uppercase and
lowercase (`FBL-STYLE-003`); literal-looking text in strings and comments is
ignored, and no case convention is forced on projects using another style.

`--fix` applies only deterministic, safe repairs and then lints the rewritten source.
It currently removes trailing spaces and tabs (`FBL001`) in owned source. With
the style profile it also repairs exact block indentation mismatches (`FBL016`
and `FBL017`) and comma spacing (`FBL018` and `FBL019`). Ambiguous indentation,
tabs, line wrapping, documentation, and semantic findings remain diagnostics.

Repair mode requires an explicit file or directory path. It honors active
line suppressions, skips translated include bindings, refuses read-only or
NUL-containing files, preserves original byte-order markers and line endings,
and verifies that the source has not changed before replacement. A same-folder
recovery backup protects the replacement step and is removed after success.

`--fix-dry-run` performs the same collection and validation without writing.
It implies `--show-fixes`, and every reported edit includes its path, line,
column, removed byte count, exact replacement, rule ID, safe applicability,
layout type, and planned status. `--unsafe-fixes` reserves the opt-in contract
for future rules; version 1.0.0 has no unsafe fixes.

## Product interfaces

The default text output remains suitable for people and existing scripts.
Automation can select newline-delimited JSON with `--format jsonl` or GitHub
workflow annotations with `--format github`. `--output-file` redirects the
selected primary format, while `--csv` remains available as a separate legacy
report. JSONL emits typed `finding`, `fix`, `summary`, optional `semantic`, and `timings`
records.

The separate [VS Code linter module](../fb-vscode-linter/README.md) consumes
these reports and publishes standard editor diagnostics and safe code actions.
Its local development executable reports its ruleset with `--version`; it is
distinct from the packaged Windows executables described above.

Rule policy can be narrowed with repeatable `--select` and `--ignore` values.
Each value may be an exact rule ID, an ID prefix, or a category; ignore always
wins. `--max-warnings 0` is useful for ratcheting warning-free projects without
changing every warning into an error. `--report-unused-suppressions`, together
with `--honor-suppressions`, reports stale line suppressions as
`FBL-DOC-SUP-004`.
`FBL-DOC-SUP-005` is an opt-in policy check enabled with
`--select FBL-DOC-SUP-005`. It requires accepted line and next-line
`FB-LINTER`/`FBLINT` directives, plus line-level `NOLINT` suppressions, to end
their rule list with a non-empty `REASON: explanation`; this makes the reason
part of the directive without changing the default handling of existing
comments.

`FBL-DOC-SUP-006` and `FBL-DOC-SUP-007` are also opt-in: they flag likely
misspellings of suppression commands and unknown FBL rule IDs. Unknown
selectors remain non-matching, rather than widening to an all-rules suppression.
`FBL-DOC-SUP-008` is opt-in with `--select FBL-DOC-SUP-008`; it warns when an
accepted line-level suppression has no rule selector or uses `*`, since either
form hides every rule. Targeted suppressions remain valid, and no automatic
replacement is offered because the linter cannot infer the intended rule IDs.

`FBL-DOC-COPY-001` is opt-in with `--select FBL-DOC-COPY-001`. It checks the
first 4096 source bytes for the default copyright-and-year pattern, or a
project-configured `copyright-notice-rgx`; optional `copyright-author` requires
that exact text immediately after the notice, and `copyright-min-file-size`
skips smaller files. The regex engine uses TRE's POSIX extended syntax, with a
leading `(?i)` accepted for case-insensitive custom patterns. Wide-encoded
source is skipped because the byte-oriented scan cannot safely interpret it.

`FBL-DATA-001` is opt-in with `--select FBL-DATA-001`. It uses accepted FBC
1.20.4 schema-27 facts to check caller-supplied parameters in ordinary module
procedures, instance/static methods, properties and constructors. Each formal
parameter is linked to its exact body variable, including renamed prototypes;
compiler source bindings and AST uses both count, including unevaluated type
queries and macro-expanded uses. Reads and writes are uses. Visibility and
calling convention alone do not decide whether an argument is unused.

Virtual/abstract/overriding members, procedure-address escapes, extern/export
or aliased interfaces, empty stubs, compiler-generated special routines and
opaque assembly bodies are excluded. The `--ignored-argument-names` pattern
is shared with the declaration-budget policy; its default ignores underscore,
`ignored_` and `unused_` prefixes. Findings use physical definition-parameter
ranges when present, otherwise the compiler-owned body header, with that
limitation stated explicitly. Missing/legacy compiler facts yield no guesses.
The rule cannot discover string-based registration or uses in separately
compiled modules. Review any external signature obligation; no automatic
parameter removal is offered.

`FBL-DATA-003` is opt-in with `--select FBL-DATA-003`. It reports an explicitly
`Private` module-level procedure in the root `.bas` file when the compiler's
binding IDs show no use outside the procedure itself. Direct calls, procedure
address references, included-source references, and overloads are distinguished
by compiler symbol identity; self-recursion alone does not count as external
use. The check stays quiet without complete semantic output and does not infer
whether another translation unit or a host's string-based callback may invoke
the procedure. Public routines and class members are excluded. No automatic
deletion or signature change is offered.

`FBL-DATA-004` is opt-in with `--select FBL-DATA-004`. With a complete FBC
1.20.4 schema-12 semantic model, it reports direct assignments, compound
assignments, and `For` control writes when the compiler confirms that the
parameter is effectively `ByVal`, including modes selected by dialect, type,
or `OPTION BYVAL`. If semantic analysis is unavailable, explicitly written
`ByVal` parameters retain the source-only check; omitted modes are not guessed.
The change affects the procedure's local copy, not the caller's variable. It
does not count writes through pointers, fields, or indexes, or infer
assignments hidden inside macros or inline assembly. Statements inside
conditional-preprocessor branches are skipped, but ordinary statements
outside them are still checked. No automatic change to `ByRef` is offered
because that would change parameter semantics.

`FBL-DATA-005` is opt-in with `--select FBL-DATA-005`. It reports an explicit
`Private` module-level `Function` in the root `.bas` file only when FBC 1.20.4
semantic data proves that every root-source reference is a bare call statement
and its result is discarded. Calls nested in assignments, conditions, or
arguments are treated as uses; procedure-address references, included-source
uses, incomplete analysis, and unsupported compiler versions stay quiet. It
does not infer callbacks from other translation units or inactive build
configurations.

`FBL-DATA-006` is opt-in with `--select FBL-DATA-006`. It reports an earlier
direct assignment to a local scalar when a later direct assignment overwrites
it before the value is read. It uses FBC 1.20.4 schema-12 binding IDs and type
facts, and deliberately handles only single-variable `Dim name As type`
declarations and simple physical-line assignments. Arrays, pointers, aggregate
and static locals, declaration initializers, continued or colon-separated
statements, macros, inline assembly, and routines containing branches, loops,
jumps, or conditional-preprocessor directives are excluded. If a local is
never read at all, the existing `FBL311` diagnostic owns that case instead.
No finding is emitted without complete semantic output.

`FBL-DATA-007` is opt-in with `--select FBL-DATA-007`. It reports a private
`TYPE` field in the analyzed root `.bas` file only when FBC 1.20.4 schema-12
symbol attributes confirm a field with private visibility and complete binding
facts show no compiler-resolved references to it. Public and protected fields,
fields declared in included files, compiler-less runs, incomplete models, and
unsupported compiler versions are left alone. Any reference, including a write,
suppresses the finding because the sidecar does not distinguish field reads
from writes; this intentionally misses write-only fields. Check serialization,
ABI/layout, assembly, and other external uses before removing a reported field.
No automatic deletion is offered.

`--list-rules` lists all compiled rule IDs, families, and safe-fix status.
`--explain <rule>` gives a short explanation and the exact selection and
suppression spelling. The generated [RULES.md](docs/RULES.md) provides the checked-in
index.

`FBL-DECL-019` is opt-in with `--select FBL-DECL-019`. It checks simple
module- and namespace-level `Sub` and `Function` definitions only when FBC's
semantic output confirms a body in the analyzed source. The advice is to state
`Public` or `Private` explicitly, not to assume an omitted modifier means
public; `Option Private` and `#pragma private` can alter the default. QB,
type methods, other member kinds, continued/conditional/macro source, and
compiler-less runs are excluded. No automatic edit is offered.

`FBL-DECL-020` is opt-in with `--select FBL-DECL-020`. It checks simple,
compiler-confirmed `Function` definitions in legacy dialects when the return
type is omitted. FreeBASIC's legacy defaults are not VBA's implicit `Variant`;
the rule advises `AS` or a supported type suffix in `fblite` and `deprecated`,
and a suffix in QB. Modern `fb`, type methods, compiler-less runs, and
incomplete semantic output are excluded. No automatic edit is offered.

`--stdin --stdin-filename <logical.bas>` lints one source stream without
exposing its private staging path in diagnostics. Rewriting stdin is refused;
`--fix-dry-run` is supported. `--timings` reports phase durations, including
`semantic_full_model` and `semantic_source_replay`, plus immutable source-cache
hit and miss counts. The cache is process-local and is invalidated after a
successful repair, so it does not introduce persistent stale results.

## Compiler-backed semantic analysis

Runtime STOP advice follows the selected runtime callee, not the spelling of
an unrelated declaration. Included and expanded calls retain physical review
sites; addresses and source-owned aliases stay quiet. See
[runtime STOP checks](docs/RUNTIME-STOP-CHECKS.md).

On native Windows, Linux, Haiku and DOS builds, `.bas` files use the FreeBASIC
compiler as the semantic front end by default. Fblint asks it to parse and resolve the source, then validates a
versioned sidecar containing the compiler's symbols, procedure metadata, and
typed AST. Compiler name-resolution errors inform `FBL310`, while the existing
policy still exempts identifiers supplied by system headers that a fixture or
project intentionally does not include. If a complete model is available, the
local undeclared-name approximation is not used; if compilation stops on an
error, other local checks remain active and compiler-confirmed names are not
reported twice. Ordinary temporary artifacts are removed after analysis.

Large compilation units should name one root with `--semantic-root`. The root is
compiled once, and every listed root or included source is then checked against
that validated model. Schema-27 `FILE` records bind the model to the bytes FBC
actually opened. Fblint verifies all regular sources while accepting the model,
checks the current input plus a bounded share of the remaining source set during
the scan, then hashes the full model and every source once more before reporting
success. This keeps change detection linear in the project size instead of
rehashing a large model before every input.

FBC can publish a reusable model and structured-diagnostic pair in one compiler
run. The following example keeps the generated backend file and both sidecars in
one build directory:

```powershell
bin\fbc.exe -prefix . -gen gcc -semantic-bundle build\lint\project `
    -r -o build\lint\project.c src\project.bas
C:\fblint\fb_linter.exe --semantic-root src\project.bas `
    --semantic-bundle build\lint\project --require-semantic src\project.bas src
```

The final `src` argument recursively collects `.bas` and `.bi` inputs. The
explicit root is deduplicated if that directory walk encounters it again.

A semantic bundle must follow one real, successful compiler invocation rather
than an arbitrary directory boundary. For a project with a production program
and independent test executables, generate one bundle from the production
build's actual root, source list, include paths, defines, target and backend,
then lint that recorded source closure with the root first. Keep test programs
in separate lint invocations or give each compilable test group its own bundle;
combining unrelated `main` programs merely to obtain one model can change name
resolution or make the compiler invocation invalid. Regenerate a bundle after
any recorded `FILE` digest changes.

`--semantic-bundle <prefix>` reads `<prefix>.fbcsem` and `<prefix>.fbcdia`
without launching the primary compiler again. It requires `--semantic-root` and
cannot be combined with stdin or `--no-semantic`. Both files must be complete and
valid, every recorded source digest must match, and the bundle remains owned by
the caller even when validation fails. The linter never repairs or deletes it.
Compiler options used to produce a bundle must match the project configuration
used for the lint run.

For a multi-input semantic-root run, the whole-context rule cache is enabled by
default. Rules which traverse the complete compiler graph run once, store exact
findings within fixed count and text limits, and replay those findings through
each file's normal suppression policy. The cache is built only when the declared
semantic root is scanned. Inputs listed before that root use the normal rule path,
which prevents an include from publishing an incomplete context. For the fastest
run, list the semantic root first. `--no-context-rule-cache` provides an A/B
control. If a bound is reached, caching is disabled and normal rule execution
continues without dropping the current diagnostic. `--timings` reports
`context_rules`, `context_replay`, `context_cache_builds`, `context_cache_hits`,
`context_cache_findings`, and `context_cache_overflows` in JSONL output.

The schema-27 semantic core cache is also enabled by default. The first input
validates the complete compiler model and retains its source-independent symbol
facts. A compact index records a source owner for each binding, procedure,
variable, AST and expression row; it does not duplicate model text. Later
inputs rebuild only that file's source-owned facts. The index belongs to the
exact validated model identity and is discarded when that identity changes. If
an index cannot be completed within its fixed source and text bounds, the
linter falls back to a full replay without accepting partial data.
`--no-semantic-core-cache` is the A/B control.
`--timings` reports `semantic_core_cache_builds`,
`semantic_core_cache_hits`, and `semantic_core_cache_bytes`.

Schema-27 records are loaded into one immutable byte pool. Before graph or rule
validation starts, the reader tokenizes every affordable row and freezes the
field-boundary arena. Graph consumers then decode fields from retained
boundaries instead of scanning the same tab-separated strings again. The shared
identity validator now reads those indexed rows too; it no longer reopens and
splits the semantic export. The arena is capped at 128 MiB, belongs to the exact
model nonce, and is discarded when that model changes. If the cap is reached,
affected rows use the immutable original decoder; partial token data is never
accepted. `--timings` reports `semantic_model_bytes`,
`semantic_model_max_bytes`, `semantic_token_rows`,
`semantic_token_fallback_rows`, `semantic_token_peak_bytes`,
`semantic_token_models`, `semantic_frozen_rows`, and `semantic_tokenize`,
together with the schema load, graph, identity, core import, post-index and
graph subphases.

Compiler-backed batch rules use an exact finding hash for duplicate checks.
High-volume API batches preflight the occupied chain for each exact finding,
including earlier findings in the same batch. Large valid reports therefore do
not fail merely because unrelated findings were already published. Hash
collisions remain inside the same explicit publication budgets.

`--progress` writes project-index, semantic-model, named graph-rule, per-file,
report and completion records to standard error and flushes every record
immediately. Primary text, JSONL, GitHub and CSV output remains unchanged,
including when `--output-file` is in use. This is useful for semantic project
scans whose findings are intentionally published only after every selected
file has completed. A source or bundle revision change during the run remains
a fail-closed operational error rather than replaying stale findings.

`--jobs 4` is the default in a multithreaded build; values from one through four
are accepted. The main thread retains exclusive ownership of mutable semantic
state, findings, suppressions and report streams. For independent
`.bas` inputs without `--semantic-root` or `--semantic-bundle`, one FreeBASIC
worker compiles the next root while the main thread validates and checks the
current file. The main thread joins before it reads that model. Source digests
are still validated after the join, so a file changed during prefetch is rejected
rather than analyzed from stale facts. After a validated model larger than 64
MiB, the next root stays on the serial compiler path. This prevents two very
large compiler/model working sets from competing for memory while leaving the
small-model overlap available.

When no next root occupies the background lane, Boolean rules may use it for
their expensive macro-expanded replay. That worker owns only compiler subprocess
waits and uniquely reserved temporary files. The main thread joins before model
validation and diagnostic publication. No 349 MB model copy is made and no
semantic array is accessed concurrently.

After a source file has been loaded, up to three additional lanes may read its
frozen cache for physical ending, whitespace, module-budget, indentation and
line-length checks. Each task writes to a fixed private finding slice. The main
thread joins all lanes and replays those slices in the original pass order, so
suppression consumption and report order remain identical to `--jobs 1`. A
thread failure, analysis error or capture bound discards the unpublished batch
and repeats all five passes serially. An active semantic-prefetch or Boolean
compiler worker reserves one job slot, preventing process-wide oversubscription.

`--jobs 1` is the serial A/B control. `--timings` reports `source_rules` and the
`source_worker_*` batch, task, finding, fallback, overflow, worker, overlap and
wait fields. It also reports the `semantic_prefetch_*` task, hit, fallback,
discard, worker, overlap and wait fields, including
`semantic_prefetch_large_skips`, plus the equivalent `boolean_worker_*` fields.
Progress contains `source-rule-workers` and matching `semantic-prefetch-worker`
or `boolean-replay-worker` start and complete records. If thread creation fails,
the affected work follows the unchanged serial path instead of losing analysis.

The compiler is selected in this order: `--compiler <path>`, the
`FBC_FBLINT_COMPILER` environment variable, `bin/fbc.exe` or `bin/fbc` found
while walking upward from the input path, the one-line `fb_linter.compiler`
pointer beside the linter executable, `fbc-semantic.exe` on `PATH`, then
`fbc.exe` on `PATH`. Relative pointer paths are resolved from the linter
directory. An invalid present pointer fails closed instead of silently choosing
another compiler. The pointer and separately named executable options permit a
current semantic producer to coexist with a stable standalone build compiler.
A missing compiler or one without `-semantic-model` support falls back to the
existing local checks. `--no-semantic` disables compiler invocation. `.bi`
files retain the local source checks; included `.bi` files are parsed by the
compiler when they are part of a `.bas` input.

CI can use `--require-semantic` to reject silent fallback. It requires a
validated schema-27 model from FBC 1.20.4 for every `.bas` input, at least one
`.bas` root, and successful export of the additional precedence model when that
check is requested. Missing, damaged, older or unsupported models fail with
operational exit code 2. Required-model failures are independent of `--select`,
`--ignore`, source suppressions and `--quiet`. The option cannot be combined
with `--no-semantic` or stdin. It does not compile standalone `.bi` files or
claim to check every header or inactive build configuration.

`--show-semantic` reports one status per input while retaining ordinary
fallback. Requiring semantics implies that reporting. Text and GitHub output
show status and reason; JSONL adds `semantic` records with `path`, `status`,
`reason`, `schema`, `producer`, `accepted` and `required`. The summary adds
`semantic_accepted`, `semantic_unavailable`, `semantic_skipped` and
`operational_errors` only when reporting is requested. Source-error counts do
not include operational failures. The default output and fallback remain
unchanged. An accepted model establishes front-end availability, not complete
coverage of every rule; individual rule limitations still apply.

The compiler model is a semantic foundation, not a replacement for all rules:
  compiler-backed diagnostics cover undeclared names and FBL503 requires a
  compiler-resolved dynamic String target and exact source binding. It stays
  quiet when semantic facts are unavailable instead of guessing from names or
  string literals. Other data-flow, safety, compatibility, and style checks
  remain in Fblint's source analysis. See [the semantic model
format](docs/compiler-semantic-model.md) for the sidecar contract and limitations.
Fblint reads semantic-model schemas 2, 3, 4, 8, 9, 12, 14, 17, 20, and 27; the
current FreeBASIC 1.20.4-3 build emits schema 27. Schemas 14 and 17 preserve
the schema-12 expression, symbol, binding, and AST record layouts while
extending the validated implicit-call kinds. Schema 20 supplies completed
metadata and canonical identities, validated before any authoritative facts
are published. The member-contract checks require that completed model.

## Project configuration

Unless `--no-config` is present, the linter searches from the first input path
up through its parent directories for `fblint.toml`. `--config <path>` selects
one explicitly. Command-line values are applied after configuration and win.
`--show-settings` prints the final effective policy and exits.

The supported `[tool.fblint]` keys are:

- `profile`, `target`, `format`, `output-file`, `fix-type`, `compiler`, and
  `semantic-bundle` strings
- `select`, `ignore`, `exclude`, and `repeatable-includes` arrays
- `semantic-analysis`, `context-rule-cache`, `semantic-core-cache`, `progress`,
  `require-semantic`, `show-semantic`, `honor-suppressions`,
  `report-unused-suppressions`, `strict-headers`,
  `strict-tabs`, `fail-on-warning`, and `timings` Booleans
- `jobs`, `max-warnings`, `indent-width`, `max-line-length`, `max-routine-lines`,
  `max-module-lines`, `max-instance-fields`, `max-ancestors`, `virtual-near-miss-distance`,
  `max-complexity`, `max-returns`, `max-statements`, `max-branches`,
  `max-nesting`,
  `max-case-fanout`,
  `max-procedure-parameters`, `max-procedure-locals`, and
  `max-boolean-expressions` integers
- `override-visibility-change` (`any`, `widening`, `narrowing`),
  `override-check-destructors`, `override-check-operators` Booleans and
  `override-ignored-functions` (semicolon-separated POSIX ERE patterns)

Unknown keys and invalid values fail with exit code 2 instead of being silently
ignored. See [fblint.example.toml](fblint.example.toml) for a complete example.

## Recent maintenance

- `FBL-DESIGN-009` is a style or explicit-selection routine branch budget.
  Compiler-owned If/ElseIf/Else arms, Case clauses and For/Do/While loops
  count once each, including inline and expanded forms. The default limit
  is 12; `--max-branches 0` reports any branch. Short-circuit tests, lowered
  helper jumps and destructor loops do not count. Missing required ownership
  fails analysis. This is not CFG or cognitive complexity, and there is no
  source-only approximation. See [routine metrics](docs/ROUTINE-METRICS.md).
- `FBL-LIFE-002` follows actual calls on the object being constructed or
  destroyed and checks the active type's selected slot for an Abstract/null
  implementation. It runs in strict or explicit selection. `FBL-LIFE-001`
  provides style/explicit-selection review of still-overridable active-type
  dispatch. A reused nonvirtual override slot is not further overridable.
  Helpers preserve object identity through ByRef parameters, stable pointer
  aliases and receiver arguments. Copies, independent fields, nonzero offsets,
  reassigned pointers and direct Base calls do not establish the same object.
  Compiler-owned roots, labels, stable scalar arguments and IIF arms constrain
  the may-call paths. Unknown conditions retain both branches. General mutable
  pointer flow, correlated path constraints and initializer timing remain
  incomplete. Unresolved pre-vptr calls, unavailable jump-table targets and
  work/context exhaustion report analysis failure, not a clean result.
  Findings use lifecycle headers or honest macro/unlocated root anchors;
  no lifecycle-order or interface rewrite is offered.
- `FBL-METH-004` checks a direct ancestor virtual call on the actual `This`
  receiver that skips an intermediate override. It uses compiler callee,
  receiver and override identities, not the written number of `Base` tokens.
- `FBL-DTOR-001` reviews polymorphic destruction interfaces: public virtual or
  protected nonvirtual. Inherited virtual methods count; RTTI housekeeping
  slots do not. Compiler-generated private members are not private source APIs.
- `FBL-METH-005` checks nearby method names only with compatible virtual
  signatures. Actual overrides, static/special members, already-covered base
  methods and nonvirtual shadow barriers stay quiet. It respects parameter
  modes, array ranks, receiver constness, calling conventions and canonical
  types, including one-level UDT pointer and ByRef return covariance.
  `--virtual-near-miss-distance` and its configuration key default to 1; zero
  disables the check, and values outside 0..128 are rejected.
  All three checks require accepted schema-20 contracts and strict or explicit
  selection. No ABI, access or method-name rewrite is offered. Missing physical
  ranges use an owning-type anchor or an explicitly unlocated root finding.

- `FBL-ASSIGN-007` checks repeated compiler-bound variable or fixed member
  destinations within a modern `LET(...) = value` statement. Same-named fields
  of different objects stay distinct. Pointer dereferences, array subscripts
  and ByRef-returning calls are not assumed to designate the same storage.
  Fields are assigned in declaration order, without a full source snapshot;
  overloaded assignment can have effects, so no assignment is removed.
- `FBL-DATA-008` checks automatic scalar/pointer LET destinations with no
  other physical binding use or expanded AST read/unknown use. Macro and
  assembly reads, address-taking and aliases prevent an unused claim.
  Parameters, static/shared variables, strings and UDTs are excluded. It is
  translation-unit evidence, not path-sensitive or whole-project liveness.
  Both LET checks require the supported compiler model and strict or explicit
  selection. Omitted LET slots are suggested for review, not rewritten.
- `FBL-INC-003` and `FBL-INC-004` now require compiler-opened file identity,
  not merely a parent-relative path. They report differing spellings of the
  same include and repeated directives in one physical file, respectively.
  Strict or explicit selection enables them. Unknown conditional branches,
  macro includes/calls, preprocessing changes and remapped or unsupported
  non-ASCII coordinates stop or reset tracking. Included user headers use
  their own suppressions; repeated root scans do not duplicate findings.
  Unguarded headers may intentionally execute repeatedly, so no include is
  automatically removed. Repeatable `--repeatable-include <glob>` options or
  `repeatable-includes` exempt such headers by written include spelling.
  CLI patterns replace the configured list, and exempt headers reset history.
  The checks require a complete schema-20 dependency list, use the host file
  system rather than the code-generation target, and do not guess symlink or
  hard-link identity. `test_include_identity_rules.ps1` verifies 40 cases and
  the observed output of eight native fixtures.

- `FBL-DESIGN-006` checks inheritance depth from schema-20 canonical base
  identities. Style or explicit selection enables it; `--max-ancestors`
  defaults to 7 and zero disables it. Compiler/runtime-provided roots do not
  count, but a source type named `Object` does. Aliases, qualified and nested
  types, continued headers, string-compatible bases and included declarations
  use actual compiler facts. `--ignored-parents` accepts exact case-insensitive
  qualified names and excludes a matching parent plus its ancestors, without
  bypassing graph validation. Encoded declarations use validated bindings;
  an expanded type without a physical site is reported at root line/column
  zero, not silently skipped. The check offers no API-changing repair.
  `test_ancestor_depth_rules.ps1` and `test_ancestor_policy.ps1` verify exact
  counts/locations, configuration, suppressions, root isolation and runtime
  virtual dispatch, six encodings and qualified policy for Windows/Linux
  target models.

- `FBL-API-019` checks public setter read interfaces from canonical property
  owners, visibility and index slots. Private/protected or unrelated getters
  do not satisfy the public API; a new derived setter does not inherit a base
  getter automatically. Value-type conversion properties and builtin numeric
  index conversions are safe controls. Complex index conversions and full
  hypothetical callability remain conservative/partial, not guessed. It is
  style/explicit-selection advice with no automatic API rewrite. See
  `docs/PROPERTY-API-CHECKS.md` and `test_property_api.ps1`.

- `FBL-API-016` is an opt-in/style check for a visibility change in an actual
  override. Compiler-defined override and slot identities distinguish
  it from an unrelated overload. All public/protected/private change
  directions are covered, including abstract and included declarations.
  `override-visibility-change` defaults to `any`; `widening` and `narrowing`
  restrict the direction. Destructors and operators are disabled by default
  and have paired enable/disable CLI switches. Getter/setter properties keep
  independent compiler slots. Ignored-function patterns match the canonical
  qualified base name, case-insensitively, not the derived declaration.
  Destructors use `Namespace.Type.Destructor`; operators use
  `Namespace.Type.Operator.op`. Empty list elements are ignored, so `;` clears
  a configured list on a Windows command line. Bounds are 128 patterns and
  16384 total characters; invalid patterns are rejected with exit code 2.
  Macro-generated and special members use compiler-bound owning-type or
  explicitly unlocated root anchors instead of disappearing from the check.
- `FBL-DECL-028` is opt-in/style API guidance for mutable public/protected
  fields in a type with user-declared instance methods. Plain records,
  static-only utilities, generated methods, static/private fields and
  top-level-const fields are excluded. Pointee const does not make a pointer
  field immutable. This policy never changes layout or access automatically.
- Schema-20 `FBL-METH-002` identifies the exact receiver formal and body
  variable. Other-object field/method access, ByRef aliases of other objects
  and static-only access no longer suppress a finding. Compiler bindings
  preserve compile-time receiver uses, and typed AST distinguishes user
  operations from generated result storage in empty bodies. Namespaces,
  overloads, const methods, included bodies and continued headers are tested.
  Virtual/inherited slots, special methods, opaque assembly/backend text,
  missing body storage and unsupported physical coordinates stay quiet.
  The check is enabled by explicit selection or the style profile and offers
  no ABI-changing repair. Earlier schemas retain the conservative opt-in
  binding-only implementation.

- `FBL703` checks literal `OPEN TCP` option strings and legacy host/port
  strings for ports 80, 443, and 502. Computed option fragments and comments
  are not treated as configured ports.

- `FBL704` checks the timeout evidence attached to the same `OPEN TCP` handle
  read by `GET` or `INPUT`. It recognizes direct positive decimal values and
  simple root-module positive string constants in a single-line options
  expression; unrelated names, other
  sockets, zero, out-of-range values, server handles, and unproven expressions
  do not count as timeout evidence.

- `FBL006` and `FBL011` inspect only apostrophe and `REM` source comments for
  TODO, FIXME, XXX, and HACK markers. Executable tokens, string values, and
  block-comment examples are ignored. FBL006 asks that actionable work be
  resolved or tracked; FBL011 reports a marker with no description. Tracker
  URLs and bracketed issue IDs are recognized, and a following comment line
  can supply the description for a marker-only heading.

- `FBL-NAME-005` compares compiler-owned formal slots within each prototype
  and definition, including constructors, continued signatures and actual
  macro-generated body parameters. A name differing only by one leading
  underscore is checked independently of order and BASIC case. Nested callback
  signatures and foreign interfaces do not form pairs. The compiler model can
  discard macro-only prototype spellings; that coverage gap remains explicit.

- `FBL-NAME-006` is an explicitly selected minimum-name policy, independent of
  ambiguous I/L/O advice. `--min-ident-chars` is inclusive, defaults to one and
  accepts 0..128; zero disables it. `--allowed-short-identifiers` configures
  case-insensitive exemptions. Physical prototype and body names are checked
  separately; implicit/expanded bindings and active macro names also participate.
  Predefined identities come from an empty-module export by the selected compiler
  in the actual target/dialect, not a hardcoded name list. Foreign APIs and
  unchanged inherited names are exempt unless the override option is enabled.
  Macro-only prototype names absent from the model remain unsupported.

- `FBL-NAME-007` counts distinct letter bindings in compiler-defined lexical
  scopes, including implicit BASIC variables and expanded/unused body parameters.
  Visible ancestor bindings count; sibling scopes, later parent declarations,
  constants, compiler temporaries and pure shadowing do not combine.
  `--max-single-char-names` defaults to four; zero reports any letter binding.

- `FBL-NAME-008` checks actual compiler-owned variable, body-formal and named
  declaration identities against `--disallowed-names` and
  `--disallowed-name-patterns`. The exact default remains `foo;baz;quux`;
  patterns default to empty. `--allowed-names` and `--allowed-name-patterns`
  take precedence. Matching is case-insensitive with normalized BASIC suffixes;
  regexes use initial-match POSIX extended syntax, not Python syntax.
  Lists replace configured values; `;` clears a list. Constants, fields, types,
  namespaces, procedures and macros are included. Prototype-only formals,
  unchanged inherited names and foreign interfaces are excluded. This and
  NAME-005/007 are style/selection policies, not new strict-profile warnings.
  No naming rule automatically renames an API. Generated names use a real
  compiler-bound use or owning-header anchor, or an explicitly unlocated root
  finding when the model supplies no physical range.

- `FBL-DESIGN-001` is an opt-in, compiler-backed local-count check. It counts
  distinct local variables and constants, including local arrays, `Static`,
  and inline loop counters, while excluding parameters, UDT fields, shared
  symbols, function results, and compiler temporaries. It requires complete
  FBC 1.20.4 semantic data; `--max-procedure-locals` configures its default
  limit of 15.

- `FBL-DESIGN-002` is an opt-in, compiler-backed condition-complexity check
  mapped to Pylint `R0916` and Ruff `PLR0916`. Schema 27 counts recursive
  Boolean clauses of owned `If`/`ElseIf` expressions, including groups,
  continuations, headers and proved macro expansions. Calls, NOT, casts,
  comparisons, masks and overloads are atoms. The configurable default is 5.
  Missing required evidence fails analysis instead of silently skipping an
  ambiguous condition. See [BOOLEAN-CHECKS.md](docs/BOOLEAN-CHECKS.md) for
  compiler replay, encoding and budget boundaries.

- `FBL-BOOL-027` follows compiler-valued comparison operands and complete
  folded results, including nested, string/wide-string and macro expressions.
  `FBL-BOOL-007` shares owned IF/ELSEIF tests while retaining its older physical
  IIf-role consumer. Runtime values, overloads and shorter constant children
  do not prove a constant test. No branch or expression is rewritten.

- `FBL-DESIGN-003` reports oversized `.bas` modules and `.bi` includes by
  physical source-line count. It is enabled by explicit rule selection or the
  `style` profile, defaults to 1,000 lines, and can be disabled with
  `--max-module-lines 0`. Blank/comment/inactive lines count, including an
  unterminated final line; a final terminator adds no synthetic extra line.
  Byte/UTF-8 and BOM-declared UTF-16/32 sources share the physical budget.
  Findings use line one and consume its suppression. Default style review
  excludes external include bindings, while explicit selection checks every
  supplied native unit. Included text is not counted in its root file.
  This completes the useful native Pylint `C0302` policy, not a measure of
  executable statements or complexity. See [source budgets](docs/SOURCE-BUDGET-CHECKS.md).

- Explicitly selected `FBL-FMT-009` and `FBL-FMT-010` independently check
  physical indentation prefixes for mixed spaces/tabs and for tabs. They
  report actual lines in byte/UTF-8 and BOM-declared UTF-16/32 source,
  including continued and blank prefixes, without treating interior
  string/comment tabs as indentation. Existing `FBL003 --strict-tabs`
  remains the separate all-tabs policy; `FBL009` retains its style-profile
  statement-indentation scope and continuation exemption. No indentation
  is automatically rewritten. See [indentation checks](docs/SOURCE-INDENTATION-CHECKS.md).

- `FBL-DESIGN-004` counts compiler-confirmed direct instance fields in a UDT
  or class-like `TYPE`. It is available by explicit rule selection or the
  `style` profile, defaults to 7 fields, and is disabled with
  `--max-instance-fields 0`. Arrays count as one field; methods and static
  members do not count. Union layouts, nested aggregates, inherited/base
  subobjects, ambiguous zero-offset layouts, and incomplete or non-root
  declarations are excluded. This is a partial analogue of Pylint `R0902`:
  FBLint counts declared storage fields rather than names assigned in a Python
  constructor.

- `FBL-DESIGN-005` counts explicit `Return` statements and procedure-level
  `Exit Function/Sub/Property/Operator/Constructor/Destructor` statements in
  compiler-confirmed procedure spans. `Exit For/Do/While/Select` is not a
  procedure exit. It is an opt-in partial mapping of Pylint `R0911` and Ruff
  `PLR0911`, with a configurable default of 6. Procedures containing
  conditional-compilation directives, known macros, line continuations,
  inline assembly, or ambiguous source spans are skipped. It counts explicit
  exits, not implicit fall-through or `Goto` control flow.


- `FBL114` is an opt-in structured nesting check for routine bodies. Set
  `--max-nesting` or `max-nesting` to a positive limit; zero disables it. It
  counts block `If`, `For`, `Do`, `While`, `Select Case`, `With`, and `Scope`
  constructs plus nested single-line `If` bodies. Continued statements and
  colon-separated statement lists are handled. Procedures containing
  preprocessor directives, known macro invocations, inline assembly, malformed
  block endings, or nesting beyond the parser bound are skipped rather than
  inferred from indentation.

- `FBL-DATA-001` checks compiler-linked caller-supplied arguments with no source
  binding or AST use, including methods, properties and constructors. Overrides,
  callback address escapes, external interfaces, empty stubs and opaque assembly
  are excluded. Preprocessor/macro use is resolved by the compiler rather than
  guessed from matching text. It remains opt-in and never rewrites signatures.
- `FBL-DATA-003` checks for explicitly private module-level procedures with no
  compiler-resolved use outside their own body. It matches calls and procedure
  addresses by semantic symbol ID, counts references from included source, and
  ignores self-recursion. Host callbacks, project-wide uses, public APIs, and
  class members are not inferred; select the rule explicitly and review
  callback conventions before removing a reported procedure.
- `FBL-DATA-004` is opt-in. With FBC 1.20.4 schema-12 symbols and bindings it
  checks direct assignments, compound assignments, and `For` control writes
  to compiler-confirmed effective `ByVal` parameters, including omitted modes
  selected by dialect, type, or `OPTION BYVAL`. Without semantic data it keeps
  the explicit-`ByVal` source fallback. Pointer/member/index writes and writes
  hidden inside macros, inline assembly, or conditional-preprocessor branches
  remain outside its coverage.
- `FBL-API-007` is opt-in. It checks direct calls bound by FBC 1.20.4
  schema-12 facts to a `CDECL` procedure whose single-line root-source
  declaration ends in `...`. Calls without complete compiler binding and
  symbol-class facts stay quiet. It does not inspect `va_arg`/`CVA_ARG`
  extraction, function-pointer calls, declarations in included headers, or
  continued declarations and calls.
- `FBL-ENUM-002` is explicitly opt-in and requires FBC 1.20.4 schema-12
  compiler symbol, binding, and expression facts. It reports only direct,
  single-line `Cast(EnumName, signedDecimalLiteral)` expressions whose value
  is absent from a simple enum with direct decimal and implicit members.
  Computed declarations, unsupported directives or syntax, incomplete facts,
  and enums whose members are all zero or positive powers of two are skipped.
  This older checker reconstructs members from the checked source declaration
  instead of consuming schema-20 exported constant values; it is not general
  enum range analysis.
- `FBL-BOOL-014` reports direct `=` and `<>` comparisons between a
  compiler-confirmed Boolean variable and `TRUE` or `FALSE`, including either
  operand order and simple parentheses. It checks only Boolean-typed expression
  spans and excludes numeric variables, calls, compound operands, ordered
  comparisons, included-file spans, and non-ASCII lines. A separate check also
  handles direct same-line comparisons inside built-in `Assert` and `AssertWarn`
  calls using schema-8/9/12 declaration types, since disabled macros have no runtime
  expression spans. Multiline assertions and compiler-less analysis are skipped.
  Use the Boolean value directly or `Not` it as appropriate; no automatic fix
  is offered. The limits and upstream mappings are tracked in
  [UPSTREAM-RULE-AUDIT.md](docs/UPSTREAM-RULE-AUDIT.md).
- `FBL-BOOL-015` reports narrow multiline `If`/`Else` patterns whose branches
  either assign opposite Boolean literals to the same compiler-confirmed
  Boolean variable or return opposite Boolean literals, with a Boolean-typed
  condition. Assignment checks use schema-v4/schema-v8/schema-v9 variable-reference types joined
  by procedure-scoped symbol ID; declaration nodes and reused IDs from other
  procedures cannot supply type evidence. The source lines must be adjacent
  and physical; `ElseIf`, extra statements, mixed branch forms, non-Boolean
  conditions or targets, and uncertain semantic spans are excluded. Use the
  condition or its negation directly; the rule does not rewrite source.
- `FBL-BOOL-017` is opt-in with `--select FBL-BOOL-017`. It reports exact
  multiline Boolean-conditioned `If`/`Else` blocks returning opposite bare
  integer `1`/`0` literals. FreeBASIC `TRUE` is `-1`, so `CInt(condition)` by
  itself is not the equivalent conversion; use `Abs(CInt(condition))` or the
  negated condition when the branch values are reversed. Numeric conditions,
  comparisons whose compiler result is `Integer` rather than `Boolean`,
  assignments, extra statements, other literals, and compiler-less analysis
  are excluded.
- `FBL-BOOL-018` reports a contradictory pair of direct decimal comparisons
  joined by one built-in `And` or `AndAlso`. Schema-12 expression spans and
  complete binding references must identify the same local signed integer
  variable on both sides; bounds must fit signed Long range. Unsigned values,
  globals, calls, member/index expressions, extra logical terms, comments,
  continued lines, and compiler-less analysis remain quiet. Integer bounds
  account for adjacent values, so `value > 4 AndAlso value < 5` is recognized
  as impossible too.
- `FBL-BOOL-019` reports a redundant comparison in one `And`, `AndAlso`, `Or`,
  or `OrElse` pair of direct decimal comparisons against the same
  compiler-resolved local signed integer. It requires schema-12 expression
  spans and complete symbol bindings; unsigned values, globals, calls,
  members/indexes, extra terms, and compiler-less runs remain quiet.
- `FBL-BOOL-026` is opt-in with `--select FBL-BOOL-026` and partially adapts
  Ruff's `RUF021`. It reports a same-line Boolean expression with exactly one
  unparenthesized `And` and one `Or` at the same level. Schema-12 AST facts
  must confirm either a built-in Boolean `Or` root or three direct operands
  with exact spans confirming built-in comparisons; FreeBASIC comparisons
  return `Integer`, and their child spans are currently available when each
  comparison is parenthesized.
  Explicit grouping, integer bitwise roots, overloaded root operators,
  `AndAlso`/`OrElse`, longer chains, continued/non-ASCII source, and incomplete
  or compiler-less analysis are excluded. The sidecar does not expose every
  child operator span, so a UDT-overloaded `And` that returns Boolean may also
  receive the grouping hint. It asks only for parentheses and never recommends
  replacing eager operators with short-circuit ones.
- `FBL-BOOL-013` reports chained comparisons at the same expression
  level using compiler semantic spans in conditions, declaration initializers,
  assignments, PRINT and call arguments, inline IF tails, CASE selectors, and
  RETURN expressions. Semantic spans are limited to exact, physical,
  single-line ranges in the analyzed ASCII source file; the tokenizer remains
  a condition fallback. Use `AndAlso` for a range test; explicit grouping
  keeps intentionally nested comparisons distinct. The remaining boundaries
  and upstream mappings are tracked in [UPSTREAM-RULE-AUDIT.md](docs/UPSTREAM-RULE-AUDIT.md).
- `FBL-ASSIGN-001` adapts Clippy's `almost_swapped` correctness check to
  FreeBASIC: it reports consecutive reciprocal copies of bare identifiers,
  including colon-separated statements. Declarations, branch boundaries,
  expressions, and function-result identifiers are excluded. It remains a
  warning because `ByRef` aliases can make an apparent swap intentional or
  harmless. See [Clippy's lint](https://rust-lang.github.io/rust-clippy/stable/index.html#almost_swapped).
- `FBL-ASSIGN-002` adapts Clippy's `manual_swap` as an informational hint.
  It requires compiler-confirmed, identical numeric type identities for the
  temporary and both exchanged variables. Complete binding references must
  show exactly two uses of the temporary, with its source use in the final
  assignment; any additional use or address escape suppresses the hint. This
  avoids recommending `Swap` when the temporary's value remains observable.
  Strings, aggregates, mixed numeric types, and incomplete semantic models are
  excluded. The message calls out `ByRef` aliasing, so it does not offer an
  automatic rewrite.
  See [Clippy's lint](https://rust-lang.github.io/rust-clippy/stable/index.html#manual_swap).
- `FBL-ASSIGN-006` is an informational style check for compact `=-` and `=*`
  spellings after a simple identifier assignment. FreeBASIC accepts these as
  assignment followed by unary negation or pointer dereference, so the rule
  does not infer a typo or recommend changing the operation. It runs only in
  the style profile or when explicitly selected, and skips comparisons,
  declarations, continued or non-ASCII lines, and compound assignments.
  See [Clippy's original lint](https://rust-lang.github.io/rust-clippy/stable/index.html#suspicious_assignment_formatting).
- `FBL-LOOP-010` warns on inline `Single`/`Double` `For` counters and on
  predeclared floating counters whose direct compiler-resolved variable type
  appears in the schema-v4/schema-v8/schema-v9 sidecar. Without semantic analysis, only explicit
  floating types on the `For` line are checked. Multiline headers, type aliases,
  and existing variables without a direct semantic type reference are omitted.
  Integer counters remain clear even when their bounds or step use decimal
  values.
- `FBL-LOOP-011` compares compiler-resolved fixed-width types for a narrow
  `For` counter and a direct variable used as its dynamic `To` bound. It warns
  when the bound variable's full numeric range cannot fit the counter, or when
  a same-type bound can reach an endpoint that `Next` may step past and wrap.
  FreeBASIC converts the bound to the counter type before iteration and
  advances the counter before retesting. Constant bounds are left to the
  compiler's existing warning. Calls, compound bounds, target-sized
  `Integer`/`UInteger`, and compiler-less analysis are omitted.
  See [Clang's too-small-loop-variable check](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/too-small-loop-variable.html).
- `FBL-LOOP-014` is a style-only reminder for an explicit `Step 1`, since
  numeric `For` counters already default to that step. It requires authoritative
  FBC 1.20.4 schema-12 binding and type facts and checks only a simple one-line
  loop with a compiler-confirmed numeric counter. User-defined iterators are
  excluded because their implicit and explicit `For`/`Step` overloads can
  differ. The rule runs in the style profile or when explicitly selected.
- `FBL-LOOP-015` supports the opposite explicit-step style convention. Select
  it directly with `--select FBL-LOOP-015`; it reports only compiler-confirmed
  numeric counters whose one-line `For` header omits `Step`. It skips non-ASCII
  lines and requires the same authoritative semantic evidence as `FBL-LOOP-014`.
  It is intentionally not part of the style profile, which defaults to the
  `FBL-LOOP-014` implicit-step convention. If both step rules are selected,
  `FBL-LOOP-015` takes precedence so one loop is not given contradictory advice.
- `FBL-NUM-002` uses schema-v4/schema-v8/schema-v9 compiler expression and variable types to warn
  when a built-in integer multiplication inside a same-line expression has a
  narrower type than a simple scalar assignment destination. The AST operator
  IDs are accepted only from the inspected FreeBASIC 1.20.4 producer. It checks
  fixed-width types and target-sized integers only when the selected Windows
  semantic target establishes a 32-bit width. Overloaded operators, pointer
  offsets, returns, fields, arrays, multiline expressions, and unknown target
  widths are skipped. Without semantic analysis, its older text heuristic is
  retained and can report an overloaded or already-wide product.
- `FBL-NUM-003` uses schema-v4/schema-v8/schema-v9 type spellings to warn on same-line scalar
  assignments and declaration initializers whose compiler-confirmed fixed-width
  integer or floating-point types may lose range, sign, or precision. It skips
  literal-only expressions, target-sized `Integer`/`UInteger`, fields, arrays,
  compound assignments, multiline/non-ASCII spans, and unknown types. Without
  semantic analysis, only the existing large `Byte`/`Short` literal heuristics
  remain.
- `FBL-NUM-007` is a partial, compiler-backed match for Clippy's
  `needless_bitwise_bool`. Schema 27 follows typed built-in Boolean `And`/`Or`
  and requires safe right-side evaluation evidence, including groups, NOT,
  integral comparisons and logical compounds. A left-side call stays evaluated;
  right-side calls, indices, dereferences, unknown casts, trapping arithmetic,
  and runtime floating-point/string operations remain unknown. Headers,
  continuations and proved macros share the query. Rust operand-shape policy
  differs, and no purity contract or automatic fix is invented.
- `FBL-NUM-017` warns when a visible decimal operand is used with FreeBASIC's
  integer-division operator `\`; it does not infer floating intent from
  variable types. `/` already performs floating-point division.
- `FBL-NUM-018` warns on same-line `CInt(value + 0.5)` patterns, including
  equivalent trailing-zero and suffixed half literals. `CInt` already rounds
  to even, so the added offset changes the result. Other cast forms and
  multiline expressions are not analyzed.
- `FBL-NUM-026` surfaces FBC's warning for overflow in a constant conversion.
  It requires a successful, complete semantic compile from FBC 1.20.4 and only
  reports warnings belonging to the analyzed source file. Unsupported compiler
  versions, malformed or truncated diagnostics, included-file warnings, and
  compiler-less runs are skipped. Known NaN and infinity conversions are
  included, but the rule covers a broader set of constant overflows and has no
  automatic fix.
- `FBL426` reports FBC's constness warning when a pointer conversion discards
  pointee `Const` qualification. It uses compiler diagnostics instead of
  guessing from cast text, ignores warnings originating in included files, and
  stays quiet without a complete semantic compile.
- `FBL-NUM-027` is an opt-in reminder for built-in integer division. It uses
  FBC's semantic model to distinguish `\` and `\=` from `/`, `Mod`, strings,
  comments, and overloaded operators. Compiler-less runs are skipped.
- `FBL-NUM-028` is an opt-in Clippy `identity_op` subset. It checks compiler-
  confirmed built-in integer `+ 0`, `0 +`, `- 0`, `* 1`, `1 *`, and `\ 1`
  when the other operand is one simple variable and the expression preserves
  its width and signedness. Only exact decimal `0`/`1` literals on physical
  single-line spans are accepted; target-sized integer aliases require a
  known target width. Named constants, calls, overloads, promoted expressions,
  floating-point operators, `/`, `Mod`, other bitwise identities, and
  compiler-less analysis are excluded. It offers no automatic fix.
- `FBL-NUM-029` is an opt-in reminder to write direct decimal masks in a
  non-decimal form. It uses compiler-confirmed built-in integer `And`, `Or`,
  or `Xor` spans and ignores overloads, radix-prefixed literals, arithmetic
  expressions, logical operators, and compiler-less analysis. It offers no
  automatic fix.
- `FBL-STR-013` is an opt-in unchecked string-to-number review warning.
  Unqualified calls to `Val`, `ValInt`, `ValLng`, `ValUInt`, and `ValULng`
  are reported because they do not establish that the full string is valid.
  Same-line numeric `C*` and `Cast` conversions are reported for direct string
  literal operands or when the semantic sidecar confirms a `String` or
  `WString` operand. Member calls, multiline expressions, calls introduced
  only by macros, and `Input`
  statements are outside the current check. FreeBASIC has no standard checked
  numeric parser, so the diagnostic asks callers to validate the entire input
  and its range; it offers no automatic fix. Select `FBL-STR-013` explicitly
  to enable it.
- `FBL-STR-014` is an opt-in allocation-size review warning. It checks direct
  `Allocate`, `CAllocate`, and `ReAllocate` size/count arguments when a
  `StrLen`/`StrNLen`/`WcsLen`-family call receives a simple pointer advanced by
  exactly one. Advancing the pointer may intentionally select a substring, so
  the diagnostic is advisory and has no automatic fix. Other pointer
  expressions, qualified calls, explicit parentheses around the increment,
  multiline expressions, and length calls outside allocation arguments are
  skipped.
- `FBL802` and `FBL-PTR-006` identify a direct assignment of `ReAllocate`'s
  result over the same pointer passed as its first argument. FreeBASIC returns
  null on failure while leaving the original allocation valid, so keep the
  result in a temporary until it has been checked. A literal zero size is an
  explicit deallocation and is not reported; qualified member calls and
  assignments through a temporary are also excluded. These checks do not
  trace aliases or control flow and do not offer an automatic fix.
- `FBL-PP-001` checks object-like and function-like, single-line `#define`
  expressions for unprotected operator precedence. Statement-like bodies,
  multiline `#macro` bodies, variadic macros, and macro continuations are
  outside the current source heuristic.
- `FBL-PP-002` reports local `#define`/`#macro` invocations when a parameter is
  substituted more than once and its same-line argument contains a function
  call that may have side effects. Included macros, variadic or optional-paren
  macros, multiline invocations, and nested macro expansion are not resolved.
- `FBL-PP-003` reports a simple multi-line `#macro` with a matched, correct-
  arity invocation when it is the first statement after `Then` or `Else` on
  the same physical line. FBC parses a
  single-line `If` branch as one statement, so later statements from the macro
  expansion may run unconditionally. Control-flow macro bodies, continued
  lines, conditional directives, colon forms, block `If` bodies, and macros
  whose definitions come from includes are outside this conservative check.
- `FBL001` trailing whitespace and `FBL004` non-ASCII text are warnings rather
  than build-blocking errors. They identify review and encoding portability
  concerns, not source that is necessarily invalid.
- `FBL015` through `FBL019` provide structural indentation and comma-whitespace
  guidance with regression coverage for comments, strings, continuations,
  preprocessor regions, inline `Case` statements, and two-space projects.
- `--fix` provides an idempotent repair pass for `FBL001`, `FBL016`, `FBL017`,
  `FBL018`, and `FBL019`, with byte-preservation, suppression, read-only,
  binary-input, external-binding, idempotence, and compile-after-repair
  coverage.
- Declaration checks understand mutually exclusive preprocessor branches, and
  linkage checks match `EXTERN` as a token rather than matching identifiers such
  as `ExternalHandle`.
- `FBL-INC-008` does not mistake underscore-prefixed C ABI names for private
  FreeBASIC declarations.
- Pointer Boolean checks distinguish unary dereference from arithmetic
  multiplication, and recognize a matching right-side `AndAlso` null guard.
- Include-scope policy recognises local macros that expand into routine
  declarations, and tracks visibility-qualified constructors and operators as
  routine bodies rather than executable include statements.
- `FBL-NUM-012` applies `Randomize Timer` guidance only to recognised test
  sources, and `FBL-CF-005` applies `End` guidance only inside routine bodies.
- `FBL733` requires status handling for `ScreenRes`, whose call result can be
  checked, without incorrectly requiring it for the legacy `Screen` statement.
- `FBL-ERR-009` and `FBL-RET-008` flag direct standalone calls to `GetMouse`,
  `GetJoystick`, and user routines named with the `FALLIBLE_` prefix when their
  status result is discarded. Calls must be on one physical line; qualified
  members, nested expressions, assignments, conditions, output expressions,
  and continued calls are left alone. Capture or test the result when failure
  matters; suppress an intentional omission at the call site.
- `FBL-ARR-004` and `FBL-ARR-007` require an actual element access to a local
  dynamic descriptor known to be unallocated or erased. Safe `LBound` and
  `UBound` queries, fixed-array erasure, and guarded accesses remain quiet.
  Native resize and call barriers bound the storage proof.
- `FBL-ARR-005` and `FBL-ARR-006` compare a stable counter origin with the
  resolved lower bound of the dimension actually accessed. The loop limit must
  retain an upper-bound query for that array and dimension. Correct zero-based
  and one-based traversal, adjusted indices and unknown dynamic bounds stay quiet.
- `FBL-DECL-012` distinguishes anonymous `As Function` and `As Sub` callback
  parameters from named UDT pointers, and applies calling-convention guidance
  only when a declaration explicitly crosses an external ABI boundary.
- `FBL-IO-002` examines literal file units only in FreeBASIC `Open` statements
  and `Open()` calls. Later operations on that unit and preprocessor
  token-pasting expressions cannot be mistaken for additional opens.
- `FBL-IO-001` is the sole unchecked-`Open` diagnostic. It accepts an active
  `On Error` handler as an alternative error path and avoids duplicating the
  same issue as a generic `Err` warning.
- `FBL-IO-020` catches an explicit `Access` clause that contradicts a direct
  `Open For Input`, `Output`, or `Append` file mode. Device opens, binary/random
  modes, short/function forms, continuations, and compound statements are
  deliberately outside this partial check.
- `FBL-DOC-BIN-003` reports the first raw `Put #` or `Get #` transfer through
  an ordinary binary-file handle when its format contract is undocumented.
  Lock-only opens and live `OPEN COM` or `OPEN PIPE` streams do not establish
  serialized file formats. The former duplicate `FBL-IO-009` report was removed
  so one binary-format omission has one actionable finding.
- `FBL-IO-004` reports exits after a successfully acquired file handle. An
  `Open` failure that transfers directly to an error handler cannot leak a
  handle and is not reported as a missing `Close` path.
- `FBL-IO-003` treats the standalone `Reset` statement as closing every BASIC
  file handle. `Reset(0)` and `Reset(1)` reset standard streams only, so they
  do not clear ordinary file ownership.
- `FBL971` keeps constness guidance for application-owned external prototypes,
  but does not infer a translated public header's ABI from parameter names.
- `FBL002` and `FBL032` keep line-length and section guidance for owned source,
  while translated public headers retain their external declaration layout.
- `FBL004` retains source-encoding guidance for application code and examples,
  while translated public headers retain upstream non-ASCII labels and comments.
- `FBL911`, `FBL912`, and `FBL014` apply raw-record and layout guidance to
  application-owned UDTs. Declarations below an `inc` path describe an API
  boundary and are not assumed to be serialized by the FreeBASIC program.
- The project index uses hash-based visited-path membership and caches repeated
  include resolution, avoiding repeated full path searches in large include
  trees.
- All analysis passes share one immutable in-process source-line cache. Repair
  writes invalidate their entry before the post-fix lint pass.
- Stable product interfaces include version and ruleset identity, project
  configuration, rule selection and explanation, warning budgets, unused
  suppression audits, JSONL and GitHub output, stdin, exact dry-run fixes, and
  phase timings.
- Regression fixtures cover the severity and false-positive boundaries above.

- FBL-STR-015 recognizes only a compiler-confirmed, unconditional repeated-
  character append loop with a local For counter, constant trip count, and
  dynamic String target. It points to a single String$ fill call as an
  alternative, but does not automate the rewrite. Conditional, nested, or
  otherwise effectful loops retain the general string-growth check.

## Compiler-backed enum checks

The schema-20 enum pass uses the compiler's exact member and folded expression
values, enum subtype identities and target storage width. `FBL-ENUM-002`
checks explicitly selected constant casts against the member set, including
computed, qualified, aliased and continued forms. `FBL-ENUM-003` is style/opt-in
advice for duplicate member values. Strict/opt-in `FBL-ENUM-004` checks default
zero storage and omitted fixed-array elements; `FBL-ENUM-005` checks nonzero
declared states used as Boolean, including bound assignments and truth tests.

Unnamed values and zero remain legal in FreeBASIC. These are review checks,
not closed-runtime-range or undefined-behavior claims. Intentional aliases can
be narrowly suppressed. ANY, runtime array descriptors, explicit member
initializers and user constructors are distinguished from default storage;
comparisons, folded Boolean operands and non-enum bitwise results stay quiet.
Included declarations use their own suppressions and are deduplicated across
roots. No automatic enum or ABI rewrite is offered. Unsupported coordinates,
some composite initialization and Boolean call/return/formal conversions remain
outside the current scope; see [the semantic contract](docs/compiler-semantic-model.md).

## Compiler-backed Select Case checks

`FBL-CASE-001` requires an actual enum selector, not a variable name that looks
like a mode or state. `FBL-CASE-002` checks the compiler's named enum member
values against known alternatives when no Case Else exists. Unnamed values
remain legal, so named-member coverage is not a closed enum exhaustiveness
claim. Dynamic clauses suppress member-completeness claims.

`FBL-CASE-003` through `FBL-CASE-006` use compiler-folded values and types to
check repeated equalities, overlapping ranges, ranges that cannot match, and
alternatives already covered by earlier alternatives. Nested selects, comma
items, continuations and included headers have separate physical coordinates.
Strings retain their actual case, escapes and runtime literal termination;
64-bit integers are not compared through approximate Double conversions.

Floating alternatives follow FBC's actual branch construction. The last item
in a clause branches on an inverse test; earlier comma items use direct tests.
NaN can therefore match a final relational or even descending range Case.
A coverage warning includes this behavior instead of assuming NaN always
reaches Case Else. A warning on one alternative does not mark its whole comma
clause unreachable, and no automatic rewrite is offered.

`FBL-CASE-008` is opt-in advice for actual compiler-resolved calls in Case
expressions. It does not guess purity from a routine's name or mistake array
indexing for a call. New opt-in `FBL-CASE-012` independently requires Case Else
on compiler-typed non-enum selectors. It is a fallback policy, not a claim that
an unmatched value is a compiler error or that Else must be reachable.

The name-based jump-table-span claim `FBL-CASE-007` is retired. Unknown dynamic
alternatives discard prior coverage because a failed call can change an
ordinary variable selector. Macro names come from the compiler; macro use,
directives and unsupported physical coordinates discard ambiguous scope.
Mixed non-ASCII narrow/wide comparisons require runtime locale evidence, and
surrogate-bearing host UTF-16 values cannot prove UTF-32 target comparisons.
Those cases stay quiet. Compiler-less or unsupported exports do not establish
these diagnostics; `--require-semantic` makes lost selected analysis visible.
These implementation limits remain recorded in the upstream audit.

## Build and test

The declaration-policy checks FBL-DECL-029 through FBL-DECL-031 are enabled
by the style profile or explicit selection. They review repeated Type access
sections, accepted duplicate declarations and redundant empty dynamic String
initializers using compiler identities and constant values. They do not edit
source automatically. See docs/compiler-semantic-model.md for tested scope
and remaining export/preprocessing gaps. The false assignment-in-condition
rule FBL-BOOL-005 is retired; real comparison-chain advice remains.

Run from this directory in PowerShell. Set `FBC_COMPILER` to override the
build/link compiler, or `FBC_SEMANTIC_COMPILER` to override the compiler used
for semantic-model analysis:

```powershell
$compilerPath = if ($env:FBC_COMPILER) { $env:FBC_COMPILER } else { 'C:\FreeBASIC\fbc64.exe' }
$semanticCompilerPath = if ($env:FBC_SEMANTIC_COMPILER) { $env:FBC_SEMANTIC_COMPILER } else { 'C:\FreeBASIC\fbc.exe' }
# Select an existing UCRT toolchain with matching PCRE, PCRE2, TRE,
# gettext and iconv static libraries. This builds only our small adapter.
if (-not $env:FBLINT_REGEX_TOOLCHAIN) { throw 'Set FBLINT_REGEX_TOOLCHAIN to the UCRT toolchain prefix' }
$regexBackendPath = Join-Path (Get-Location).Path 'build\regex-backend'
& python.exe 'audit-tools\build_regex_backend.py' --toolchain $env:FBLINT_REGEX_TOOLCHAIN --output-dir $regexBackendPath
if ($LASTEXITCODE -ne 0) { throw 'Native backend build failed' }
& $compilerPath -w all -mt -p $regexBackendPath -l intl -l iconv 'src\fb_linter.bas' -x 'fb_linter.exe'
if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
& '.\test_recurring_rules.ps1' -CompilerPath $semanticCompilerPath `
    -LinkCompilerPath $compilerPath
& '.\test_string_literal_rules.ps1' -CompilerPath $semanticCompilerPath `
    -LinkCompilerPath $compilerPath
& '.\test_call_argument_rules.ps1' -CompilerPath $semanticCompilerPath `
    -LinkCompilerPath $compilerPath
& '.\test_contract_rules.ps1' -CompilerPath $semanticCompilerPath `
    -LinkCompilerPath $compilerPath
& '.\test_member_contract_rules.ps1' -CompilerPath $semanticCompilerPath `
    -LinkCompilerPath $compilerPath
& '.\test_enum_rules.ps1' -CompilerPath $semanticCompilerPath `
    -LinkCompilerPath $compilerPath
& '.\test_declaration_policy.ps1' -CompilerPath $semanticCompilerPath `
    -LinkCompilerPath $compilerPath
& '.\test_semantic_concurrency.ps1' -CompilerPath $semanticCompilerPath `
    -LinkCompilerPath $compilerPath
& '.\test_internal_parallelism.ps1' -CompilerPath $semanticCompilerPath
& '.\test_semantic_metadata.ps1' -CompilerPath $semanticCompilerPath `
    -LinkCompilerPath $compilerPath
& '.\test_symbol_policy.ps1' -CompilerPath $semanticCompilerPath `
    -LinkCompilerPath $compilerPath
& '.\test_semantic_status.ps1' -CompilerPath $semanticCompilerPath `
    -LinkCompilerPath $compilerPath -CheckLinterTargets
& '.\test_proposed_rules.ps1' -SemanticCompilerPath $semanticCompilerPath
& '.\test_fix_rules.ps1' -CompilerPath $compilerPath
& '.\test_product_cli.ps1' -SemanticCompilerPath $semanticCompilerPath
```

The PowerShell runners throw on failure; a stale native `$LASTEXITCODE` must
not be used to decide whether a script passed.

To exercise the compiler-backed path as well, pass a compiler built with
`-semantic-model` support:

```powershell
& '.\test_product_cli.ps1' -LinterPath '.\fb_linter_candidate_semantic.exe' `
    -SemanticCompilerPath 'C:\path\to\fbc.exe'
```

The recurring-rule runner also accepts `-CompilerPath` for another compiler
location. Both runners accept `-LinterPath` for a candidate executable.
The argument-order runner verifies 18 exact findings with suppressions honored,
19 with suppressions disabled, and silence for safe, ignored, unselected and
compiler-less cases. Its Windows and Linux cases exercise compiler target
semantics; they do not claim to run a native Linux linter executable.
The semantic concurrency runner compiles and executes the real temporary-name
helper, then requires exact findings from 24 linter processes in four
six-process rounds. The internal-parallelism runner proves ordered diagnostic
parity for `--jobs 1`, the two-job compiler workers, and four-job source-cache
passes. It also checks frozen token-arena accounting. The schema-27 runner
compares every cached field with the original decoder across genuine compiler
models.
The metadata runner requires schema 20 and tests the production reader with
runtime checks, including damaged models and retired identity table boundaries.
Run builds of the same source sequentially: the compiler shares an intermediate
object path even when the output executable names differ.
The declaration runner accepts -Section declarations or -Section boundaries
for focused verification; its default runs all 42 cases. The copy runner accepts
-Section core (59 cases) or -Section boundaries (8 cases); its default runs both.
The symbol-policy runner accepts -Section core (189 cases) or -Section boundaries
(49 cases); its default runs all 238. Use the relevant section for a boundary-only
change without repeating the complete encoding matrix.
FBL-CTOR-001/002 require actual compiler copy roles and storage/call evidence;
the old source-name approximation is removed. FBL-CTOR-003 is style or explicit
selection advice for accepted public/protected copy LET interfaces, not a
compatibility-breaking repair. test_all.ps1 now contains 80 suites. These are
test-case counts, not upstream completion counts.

The denied-name runner passes 75 cases in the .063 qualification: 38 core and
37 boundaries. Its -Section damage runs nine transport/integrity checks without
repeating the encoding matrix. All seven affected suites pass, including all
238 symbol-policy, 51 namespace and 66 prototype-name cases. This is not a fresh
full aggregate run. FBC was not rebuilt.

The prototype-name runner passes 66 cases in the .061 qualification. Its
optional -OldCompilerPath parameter supplies an older producer for two
capability-compatibility controls; those cases are explicitly skipped when
that executable is absent. Naming advice is style/explicit-selection only.
Configured exact qualified scalar tag types can remain anonymous through
ignored-unnamed-parameter-types; pointers and descriptor arrays are not tags.

The explicitly selected TODO family contains eight independent conventions.
FBL-DOC-TODO-007 uses real comment adjacency for tracking links; a later task
or intervening code cannot donate its link to an earlier task. FBL-DOC-TODO-008
checks the TODO owner syntax separately from author presence. Existing FBL006/FBL011
policies are unchanged. See [TODO comment checks](docs/TODO-COMMENT-CHECKS.md).
EOF and mixed-ending checks now cover decoded UTF-16/32 as well as byte/UTF-8
sources, preserving actual physical endings and UTF-16 columns. See
[physical source endings](docs/SOURCE-ENDING-CHECKS.md). No byte rewrite or
compiler rebuild is needed.

`--expected-line-ending any|lf|crlf|cr` (or the TOML string
`expected-line-ending`) independently configures FBL-FMT-008. The default `any`
keeps existing behavior. Each actual terminator contrary to the preference is
reported, including otherwise uniform files; missing termination remains a
separate policy. CLI overrides configuration and no newline bytes are rewritten.

FBL001 now checks trailing Unicode White_Space in decoded UTF-16/32 as well
as byte/UTF-8 sources, reporting the first trailing UTF-16 column. Safe ASCII
repair declines incomplete or ambiguous literal/keyword boundaries instead
of changing an accepted string value. Unicode-only tails remain advisory and
wide-source repair retains its existing refusal. See
[physical whitespace](docs/SOURCE-WHITESPACE-CHECKS.md).

FBL002 now reports each oversized physical line using a Unicode character
budget, with real suppression consumption. The default remains 400. Explicit
FBL-FMT-011 and FBL-FMT-012 provide separate display-width and documentation-only
budgets, including configurable tab stops, pinned Unicode widths and appropriate
native URL, pragma, SPDX and optional task-comment exemptions. See
[physical line-length policies](docs/SOURCE-LINE-LENGTH-CHECKS.md).

## Usage

```powershell
& '.\fb_linter.exe' --help
& '.\fb_linter.exe' --target windows --profile strict --honor-suppressions 'program.bas'
& '.\fb_linter.exe' --profile style --indent-width 2 'program.bas'
& '.\fb_linter.exe' --profile style --fix 'program.bas'
& '.\fb_linter.exe' --profile style --fix-dry-run --format jsonl 'program.bas'
Get-Content 'program.bas' -Raw | & '.\fb_linter.exe' --stdin --stdin-filename 'program.bas'
& '.\fb_linter.exe' --list-rules
& '.\fb_linter.exe' --explain FBL016
```

Conditional policies require the compiler's `original-iif-inputs` capability.
The compiler records the original condition and both result arms before
lowering or constant folding. The linter uses these identities for Boolean
result advice and direct nested-IIf roles, including discarded constant arms.
Parentheses and casts follow native operand links. File bytes verify source
revisions; they do not establish intrinsic identity or argument roles. Run
`test_conditional_results.ps1` and `test_nested_conditionals.ps1` with matching
`-LinterPath` and `-CompilerPath` candidates to verify the affected policies.

## Audit-tree consolidation

`C:\fblint` is the maintained linter tree. The audit-tree consolidation record
is [AUDIT-TREE-MIGRATION.md](docs/AUDIT-TREE-MIGRATION.md). It distinguishes
restored audit decisions from new closures and records source reconciliation,
regression results and removal of the retired E: tree. Historical source and
maintenance alternatives are preserved in one compressed preimage archive,
not in another executable working tree.

`test_all.ps1` includes the migrated policy suites. `fblint.example.toml`
documents their configuration keys. Tests accept explicit compiler and linter
paths; the installed root binary is not replaced merely by building a candidate.

<!-- end of README.md -->
