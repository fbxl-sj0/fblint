<!--
Project: fb-linter engineering
File: ANALYSIS-ARCHITECTURE-20261021.md
Purpose: Explain measured analysis costs and the lint/analyzer boundary.
Responsibilities: Evidence, implemented changes, qualification and remaining work.
This file intentionally does NOT claim Clang speed parity or a completed release.
-->

# Analysis architecture investigation, 2026-10-21

The measured fixes and product/input boundaries are installed as ruleset
2026.10.245. [Installed identities, validation and rollback](INTEGRATION-245-ARCHITECTURE.md)
record the focused qualification. The semantic compiler is unchanged. Existing
FBC edits are preserved; this work changes the shared codec, its tests and
documentation without rebuilding the producer or pruning its exported facts.

## Findings

The expensive boundary is the compiler model and its consumers, rather than
simply the number of diagnostic IDs. The starting source contains 480 BASIC
source/include files, 178,277 lines and 251 centrally dispatched context passes.
The three largest files contain 15,478, 12,116 and 10,733 lines. A conventional
check can therefore depend on the driver, model reader, several derived indexes,
source verification, reporting and copied test scaffolding.

A program containing `Print 1`, including its explanatory header, occupies 245
bytes. Its current producer exports a 348,631-byte binary model with 15,395
records. Those include 2,678 type snapshots, 691 procedure snapshots and 1,578
parameter snapshots. Type origins are 1,992 compiler and 686 runtime snapshots.
The symbol-table export walks the live compiler tables, including declarations
unrelated to that one output statement. This is a substantial fixed cost before
the consumer can run any application check.

The initial installed-linter probe on the existing 2 KB array fixture took
0.15 seconds without semantics, 4.11 seconds when compiler facts were required
for one formatting rule, and 10.34 seconds with all checks. These are exploratory
single samples, not a controlled comparison with another language's tools.

The later candidate measurements use three repetitions, one analysis lane and
disabled persistent semantic caches. The full array fixture has median times of
7.72 seconds with the new call cache disabled and 7.87 seconds enabled. Median
context-check time is 3,388 versus 3,319 milliseconds. A separate alternating
128-statement call workload has median total times of 5.94 versus 5.22 seconds,
but median check times of 2,591 versus 2,534 milliseconds. Model validation varies
substantially between samples. These results establish repeated-work removal;
they do not establish a reliable general end-to-end speedup.

On both fixtures, native-call projection construction changes from seventeen
independent builds to one build and sixteen reuses. A small whole-file timing
gain cannot justify declaring the larger performance problem solved.

## Comparison with Clang

[clang-tidy](https://clang.llvm.org/extra/clang-tidy/) uses compiler-backed
tooling and can also run Static Analyzer checks. It supports individual check
selection and profiling. [LibTooling](https://clang.llvm.org/docs/LibTooling.html)
provides shared frontend actions and compilation-context handling.

[Clang Static Analyzer](https://clang.llvm.org/docs/ClangStaticAnalyzer.html)
adds path-sensitive, interprocedural symbolic execution. Its
[performance guidance](https://clang.llvm.org/docs/analyzer/developer-docs/PerformanceInvestigation.html)
separates entry points and analysis steps when profiling. fblint has native
control-flow and bounded flow analyses, but these are not a general equivalent
of that symbolic execution engine.

The appropriate product boundary is:

| Owner | Responsibility |
| --- | --- |
| Compiler/frontend | Authoritative parsing, types, bindings, source ownership, selected calls and native control flow |
| Shared analysis core | Validated model views, indexed queries, graph topology, source revisions, reporting and budgets |
| Linter | Source policies, local semantic patterns and configuration advice |
| Static analyzer | Value propagation, lifetime, ownership, aliases, taint and path explanations |
| Build adapter | Actual compilation roots, target, backend, defines and include paths |

Separate lint and analyzer commands should use the same frontend and query
core. The compatibility command can retain their combined behavior. Copying the
reader and helpers into two projects would duplicate the main maintenance cost.
The first two batches do not implement those command/product boundaries. The
third source batch implements them as described below.

## Implemented changes

`src/fb_linter_check_profile.bi` adds `--enable-check-profile`. JSONL output
contains one `check-profile` record per executed context pass, with its name,
call count and elapsed milliseconds. A pass may own several diagnostic IDs.
Shared setup belongs to the pass which actually performs it. Replayed passes
do not receive invented execution timings. Profiling bypasses persistent finding
replay while retaining verified compiler-artifact reuse. Single-file context
execution is now included in the existing `context_rules` timing total.

`src/fb_linter_semantic_call_cache.bi` retains one native-call projection with
a 32 MiB bound. Every consumer receives independent arrays. Reuse requires the
same accepted model nonce, epoch, row count and node count. A cache hit charges
the original build's work budget; insufficient budgets use the original failure
path. Oversized projections remain supported through uncached construction.
`--no-semantic-call-cache` provides the comparison/control path, and `--timings`
reports builds, hits and retained bytes. This is derived query reuse, not a new
proof engine or a source-freshness shortcut.

The identity validator now reconstructs encoded text only for type rows, which
retain that representation. Other rows already provide decoded fields. Record
shape, identity, footer and graph checks remain in place.

The new Python contracts are reachable through `test_analysis_architecture.ps1`,
which is registered in `test_all.ps1`. The metadata runner now resolves bounded
integer aliases and its test adapter follows the current options surface. Its
boundary assertions no longer assume symbols must have a smaller identity
domain than nodes, or that retained expression spans equal the entire identity
domain. Positive controls use small allocations; above-limit controls remain.

## Coverage accounting

The starting upstream inventory contains 385 mapped, 276 partial, 310 deferred
and 2,131 inapplicable entries. The 586 partial/deferred entries are not 586
missing tests, and the inapplicable entries are not a FreeBASIC feature backlog.

Several explanations lag behind production code. Two are refreshed in the CSV
and its generator without changing any disposition or mapping:

- Infinite-loop analysis still needs a general condition-stability proof, but
  the statement/access/CFG inputs now exist.
- Reallocation checking uses selected calls and storage identities. Its former
  same-line description is obsolete. Preserved aliases and failure-recovery
  paths remain a real limitation. Clang's
  [checker implementation](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/bugprone/SuspiciousReallocUsageCheck.cpp)
  contains an explicit earlier-alias exemption, so this row remains partial.

The starting runner names 208 of 254 root PowerShell test files and does not
directly enumerate the 74 Python test files. This needs an adapter audit, rather
than blind execution of every discovered file. Some files are support libraries
or require historical scratch drivers. The metadata suite itself could not run
before its stale assumptions were repaired. Discovery, runnable suites and
qualified capabilities need separate counts.

## Qualification and artifacts

The owned directory is `build/analysis-architecture-20261021`.

| Check | Result |
| --- | --- |
| Optimized candidate build, `-w all -mt -gen gcc -O 2` | Passed, empty build log |
| Cache ownership, nonce/epoch invalidation, rejected models, budgets and storage cap, with runtime checks | Passed |
| Ordered findings, binary/text transport, jobs 1/4 and sequential model replacement | Passed |
| Profiling findings/exit parity, output routing, result-cache bypass and artifact reuse | Passed |
| Existing metadata reader suite with runtime checks | Passed, 51 cases |
| Existing whole-context rule-cache suite | Passed |
| Installed linter, strict source-only review of nine changed BASIC files | 0 errors, 0 warnings, 0 informational findings |

`qualification/<candidate-hash-prefix>/` holds detailed native-cache and profile
receipts. `paired-call-workload.json` and `final-*-benchmark.json` retain actual
commands, tool identities, findings fingerprints and timing records.
`model-shape.json` records the minimal export composition.

`source-before/` contains only the five changed existing production files.
Every restored byte sequence matches the source SHA-256 recorded before work
started. The two new production modules have no preimages. No existing compiler
or installed rollback image was overwritten. This is focused qualification,
not the earlier 186-root release qualification or an application-wide sweep.

## Direct field-reader batch

The shared FBC/linter binary codec now provides `FbcSemNextFields`. Its framing,
dictionary and bounds checks share the existing reader implementation. The
linter validates encoded fields through the same ASCII, arity and percent-escape
rules as its text reader before indexing them. It no longer constructs and
splits a TSV line for each binary record. No fact, record kind, capability or
producer behavior was removed or changed.

The candidate is `build/analysis-architecture-20261021/stage2-wire/fb_linter.exe`,
SHA-256 `1028583a5c862c0d40695bf78764b8d276790eb3f7e1b653c5ae91c34a5926f6`.
That batch left the installed executable and semantic compiler unchanged; the
later focused installation is documented below.

The complete 19-test producer/consumer transport suite passes, including exact
facts in every export mode, constructor/virtual-call cases, malformed transport,
native field-index comparisons, persistent cache identity/invalidation,
concurrency and finding replay. The 51 metadata cases, 256-byte/65,536-escape
wire contracts, extended native codec value/ownership cases and architecture
contracts also pass. Installed strict source-only lint reports zero findings
across the six changed BASIC files in this batch.

Two alternating before/after series provide ten observations per variant and
selection against the same saved binary compiler bundle. Every accepted model
size, indexed row count, ordered finding fingerprint and summary matches.
Pooled median milliseconds are:

| Measurement | Previous candidate | Direct field reader |
| --- | ---: | ---: |
| Semantic setup with one selected formatting rule | 1,347 | 1,223.5 |
| Record loading for that selection | 346 | 264 |
| Complete all-check analysis | 3,227.5 | 3,132.5 |
| Record loading with all checks | 340.5 | 284 |

Record loading improves by about 17-24 percent in these samples. Complete
all-check analysis improves by about 3 percent, with substantial sample
variation. The first three-pair series alone had a slower all-check median for
the candidate; its receipt remains preserved beside the seven-pair confirmation
and pooled results. Background work and clock/allocator variation limit these
measurements. This is evidence of reduced reader work on one fixture, not a
general project speed guarantee or a comparison with Clang timings.

The batch's `qualification.json`, `build-inputs.json`, `source-before.json` and
raw test/benchmark receipts are in `stage2-wire/`. The shared API is documented
in the canonical and vendored compiler semantic-model documents. Existing dirty
FBC build-system and runtime edits remain preserved.

## Product boundary batch

The source now supports `fb_lint` (lint), `fb_analyzer` (analyze) and the legacy
`fb_linter` (all). These entry names share one image and common frontend,
validation, query, reporting and cache implementations. `--engine` overrides the
default. The analyzer requires accepted compiler facts and refuses source-fix
mode. `--list-checks` exposes execution providers separately from diagnostic IDs.

The reviewed registry assigns 69 diagnostic IDs and 31 stateful providers to
analysis. The other 627 IDs belong to lint. Of 251 ordered providers, 216 are
exclusive to lint, 31 to analysis and four conservatively shared. An exclusive
provider is skipped before its graph setup; shared providers retain central
diagnostic filtering. The registry checks actual quoted diagnostic references
in reviewed implementation files. It does not pretend to infer a semantic call
graph. New references in those files require an ownership review.

Rule selection and final publication both enforce immutable engine ownership.
The result-cache key includes the effective engine, since all three executable
images have identical bytes. The source-worker and context-cache boundaries
remain shared. The final optimized private contract proves exact combined/partitioned
findings, positive leak and uninitialized-read controls, suppression handling,
provider profiling and compiler-artifact reuse without cross-product finding
replay. Existing heap, array-range, file-session, taint and null fixtures also
pass, including four-worker and disabled-context-cache parity. Configuration
engine selection and explicit command-line override pass.

The optional unused-suppression audit is a global policy dependency. The lint
product audits its explicit selectors, but leaves analyzer-only selectors and
`ALL` to the combined command. This prevents suggesting removal of another
product's valid suppression. Normal diagnostic partition parity is checked
separately from this deliberate global-audit policy.

The first broader pass also exposed defects outside the engine split. Installed
ruleset .244 and the earlier private candidate reject the genuine taint fixture:
the reader accepts narrow `fb_StrMid` but refuses FBC's typed `fb_WstrMid`
selection. The source now validates the selected alias against the result type,
and adds native acceptance plus swapped-alias/result rejection controls. This
repair passes the 468-case native reader suite, including genuine narrow/wide
selections on three compiler targets and six swapped-alias/result rejections.
The duplicate MID assumption in the original-expression validator now uses the
same typed helper. A stale literal-only test limit lookup is replaced by the
shared, bounded literal/alias helper.

The engine-boundary checkpoint images are in `stage3-engines/products/`, SHA-256
`07e2b1d343d5eb8ed0c75aede1cd73bf97ffda2152f3f495e46153ff2ad02bc9`.
One `-O 2` build supplies all three identical images. `build-manifest.json`
pins its source and compiler; `product-engines-final.json` records the product
contract. Strict installed-linter source-only review of the newly changed BASIC
files is clean. These results do not substitute for broader integration or the
earlier .244 compiler-root release qualification.

`test_all.ps1` now exposes suite discovery, selected execution, completion/exit
receipts and optional failure collection. Initialization, zero division, null
flow, object initialization and taint suites are newly registered. The current
adapter inventory has 215 registered suites out of 335 discovered root scripts;
references, support libraries, standalone adapters and historical drivers remain
separate. Registration is not a passing-test claim.

The five alternating heap-fixture trials retain 48 combined findings, split into
14 lint and 34 analyzer findings. Median linter CPU seconds are 7.06 combined,
6.39 lint and 4.14 analyze, compared with 6.97 for the preceding combined
candidate. Median elapsed analysis is 7.28, 6.45 and 4.22 seconds respectively.
The saved compiler bundle is shared and compiler export time is excluded.
This demonstrates cheaper selected workloads, not a general combined-mode
speedup. The separate array trials are noisier and have a slower combined
median; both raw series remain preserved. Running both commands separately
repeats shared frontend work; combined mode reuses it.

## Provider input-contract repair

The broader CLI gate found a real execution-boundary defect: the completed
compiler-diagnostic provider was behind the accepted-AST gate. A compiler-rejected
program could therefore retain valid diagnostics yet publish no FBL310 finding.
The source now declares that provider's input separately. A shared wrapper owns
cache/profiling; model providers retain their authoritative-facts gate, while
the diagnostic provider validates its independent transport and source points.
`--list-checks` exposes this input requirement. No failed AST is accepted.

The debug repair passes the full product CLI suite and diagnostic execution
controls for all three products, including actual (3,1) lookup points,
suppression, refused-AST status and mixed accepted/rejected roots with four
workers. The eight-case isolated diagnostic-rule contract also passes and is
newly registered. The final optimized image passes nine integration suites and
all 19 transport tests. Installed defaults, shared compiler discovery, real
findings and rollback identities pass direct controls. See `stage4-inputs/`
and the installation evidence linked above.

Other adapter repairs preserve their original intent: the CLI failure fixture
now selects the legacy dialect where OPTION EXPLICIT defines a failed lookup;
trace assertions bypass finding replay. Array suppression tests now retain a
positive finding for a discarded continuation tail and separately prove a real
preceding suppression works. The suite runner also avoids a PowerShell
case-insensitive parameter/loop-name collision in its receipt fields.

The final three alternating trials preserve the same 48 findings. Median CPU
seconds are 13.92 combined, 10.34 lint and 7.69 analyze; the preceding checkpoint
is 13.44. Absolute costs differ substantially from the earlier series as host
conditions change. Selected workloads are cheaper, while combined-mode speed
has not improved reliably. All raw observations remain available.

The upstream inventory also had a stale Clippy initialization rationale. It now
acknowledges existing local-scalar analysis and explains the remaining distinction
between Rust value validity and FreeBASIC Any declarations. Its deferred status
is preserved; no new mapping is claimed from that documentation correction.

## Follow-up capability work

1. Measure and reduce the fixed producer/reader cost. Unused runtime declaration
   snapshots are a concrete candidate. Any compact export needs an explicit
   capability/closure contract and producer/consumer tests. Do not silently drop
   facts from the existing complete-model contract.
2. Expand adapter and application qualification beyond this focused installed
   checkpoint. Keep source/model identities explicit and continue preserving
   combined findings when the execution schedule changes.
3. Consolidate reusable flow/value queries before adding further individual
   checker frameworks. Existing control-flow infrastructure should own topology;
   individual checks should own diagnostic policy.
4. Audit the 586 open inventory entries against current capabilities, recording
   genuine gaps separately from stale descriptions. Promote mappings only with
   direct positive, negative and boundary evidence.
5. Continue routing standalone and historical adapters through validated tools
   and bounded scratch directories. Registered suites, executed controls and
   qualified semantic capabilities remain separate counts.

## Qualified producer checkpoint .250

The paired compiler adds explicit observation groups for identifier hints,
declaration lists, consumed keywords and macro access. These groups default off.
Policies request the groups they need through the existing compiler launcher;
the complete request remains part of the semantic artifact cache key. This keeps
source capture in the compiler and diagnostic policy in the linter.

Three trials on one 4096-declaration source produced identical generated C for
plain, binary-model and text-model exports. Baseline and qualified-pair binary
export medians were 8.56 and 7.91 seconds, with model sizes 10,163,035 and
10,163,270 bytes. Text-export medians were 4.91 and 4.82 seconds. Ordinary export
remained about 0.06 seconds. The expensive full-model boundary remains visible;
these results do not establish a general speedup or performance parity with
Clang. Receipts are in `build/backlog-20261021/stage5-producer`, especially
`paired-export-comparison.json` and its two original measurement files.

The checkpoint has installed acceptance for 40 of the original 586 entries;
546 remain open. Splitting product entry points did not count as rule coverage.
`INTEGRATION-250-SEMANTIC-POLICIES.md` records the exact compiler/consumer ABI,
source synchronization, focused validation and remaining arithmetic limits.

The installed .251 checkpoint requests source groups through the same
launcher and artifact cache. The existing default type-hint check requests hint
facts; compiler exports without an explicit request retain their default model.
The compiler correction removes unowned synthetic hints without changing default
model bytes, binding rows or generated C. It closes eight more reviewed entries,
bringing installed acceptance to 48 of 586 with 538 open. This is capability and
contract progress; no new project-wide speedup or Clang performance claim is made.

The installed .252 checkpoint extends the same request and artifact-cache
boundary with include request/scope closure, accepted builtin uses, original
literal adjacency and preprocessor event counts. Unrequested groups remain off;
configured and explicitly selected lint providers own their capture requirements.
Stateful analyzer ownership is unchanged. The current core has 748 IDs and 296
providers, split into 663 lint IDs and 85 analyzer IDs. Fifty-six starting entries
now have installed acceptance, with 530 open. This is measured contract/coverage
progress; it introduces no new project-wide speedup or Clang performance claim.

The installed .253 checkpoint removes an unused call-contract projection from
local literal policies. A same-model candidate comparison found 435 ms of
additional retention work; the maintained phase-trace guard now prevents that
dependency. Four local policies use validated native rows directly, while the
regex policy retains actual call/formal contracts. The six-sample corrected
comparison reports 2217 ms median main-scan time for .252 and 2273 ms for
.253, with identical finding sites. Most time remains in semantic import;
these small samples establish no general speedup or Clang parity. The current
core has 749 IDs and 300 providers (664 lint, 85 analyzer). Five more entries
close, bringing acceptance to 61 of 586 with 525 open. Call-argument and mixed
empty-output counterparts remain partial. See the exact .253 receipt.

The installed .254 checkpoint removes legacy binding/symbol capture from the
adopted parameter-type consumer and keeps four native policies independent of
contract/constant projection. The new regression fixture exposed a hidden helper
precondition: MemorySemanticPhase sizes its cache from ContractNodes. The property
consumer now resolves the accepted NP-to-PH edge directly and validates its owner.
END/ERROR exemptions remain correct with zero contract projections. Const result
and nontrivial-local consumers keep the contract tables they use. This is measured
phase ownership, not a timing improvement claim. The producer and all 43 qualified
canonical compiler files are unchanged. The shared core has 753 IDs and 306
providers (668 lint, 85 analyzer); 70 starting entries are accepted and 516 remain
open. The existing semantic import cost still needs separate work.

The installed .255 checkpoint keeps four additional native policies independent
of legacy contract and constant projections. Bulk copying, field prefixes and
similar-name visibility retain the contracts they use. Field-prefix advice moves
to lint because it classifies immediate statement structure, without path
feasibility. Blanket suppression advice has one atomic decoded publisher;
normalization precedence uses per-site allowance queries with an explicit query
completion result. The native hint/declarator request union preserves prior
capture requests rather than overwriting them. No general speedup is claimed.
The producer and its 43 qualified files are unchanged. The shared core has 759
IDs and 312 providers (675 lint IDs, 84 analyzer IDs). Seven more ledger entries
close, bringing acceptance to 77 of 586, with 509 open. Dynamic-array bulk-copy
coverage remains an explicit partial implementation.

## Native flow checkpoint, 2026.10.256

The shared core now has 766 IDs and 319 providers: 678 lint IDs and 88 analyzer
IDs, with 268 lint, 47 analyzer and four shared providers. Local cognitive,
receiver/interface and array traversal policies belong to lint. Stateful
liveness, held-mutex, wait-predicate and initialization dependency policies
belong to the analyzer. Existing publishers are extended in place; the new
wait policy preserves the Darwin spinlock ID. Ten selected consumers retain
one contract projection and no constant projection; unowned/source-only runs
retain neither. The current batch closes eleven entries, reaching 88 of 586
with 498 open. Both branch-clone entries remain partial. Snapshot IIf aliases
and assembler in-place write identity are now explicit consumer contracts.
Three superseded descriptions were removed. No new timing speedup is claimed;
the earlier measurements above remain their recorded architecture checkpoint.
See `INTEGRATION-256-NATIVE-FLOW.md` and its exact sealed source graph.


## Native copy checkpoint, 2026.10.257

Three opt-in lint consumers share the existing native lifetime classifier and
counted constructor-input reader. Copy cost follows nontrivial native behavior,
not a byte threshold. The selected source argument and destination are already
available from the compiler; no producer-format expansion was needed. Matching
legacy construction records is indexed by destination and budgets every visit.
This removes duplicated policy machinery without a new speed-parity claim.
The shared core now has 769 IDs (681 lint, 88 analyzer), 322 providers and 576
pinned source inputs. The installed copy targets remain partial with current native
gap fixtures. The full ledger remains 88 complete, 498 open. See
`INTEGRATION-257-COPY-POLICIES.md` for exact qualification and product identities.


## Copy access checkpoint, 2026.10.258

Copy policies now use candidate-specific mutation paths instead of whole-body
purity and private-only restrictions. Original formal modes distinguish written
ByRef from lowered pointer-by-value ARG nodes. Pointer-field logical constness
and virtual receiver contracts are checked separately from object mutation.
Argument ownership is shared with member-const analysis and cached per accepted
root, including every visited list prefix. Native 128/512-argument controls pass;
their end-to-end timings are not a Clang speed-parity result.
The core retains 769 IDs and 322 providers, with 578 pinned source inputs.
Three current native gaps keep the copy entries partial; the full ledger remains
88 complete and 498 open. See `INTEGRATION-258-COPY-ACCESS.md`.


## Copy source checkpoint, 2026.10.259

The generic macro-access input reader now owns counted roles and exact surviving
node links for copy policies and configured dummy naming. Policy modules do not
reconstruct expanded syntax or match fields by source coordinates. Generated
cleanup has no access tag. Macro-only mutation reaches a ByVal formal without a
physical B binding; selected FIELD roles retain receiver mutation after ByVal UDT
lowering replaces a base VAR. Missing input refuses advice.
Const reference-returning initializers, generated formals and rank-one array
formals cover the three .258 native counterexamples. Broader source/lifetime
boundaries and conservative macro ByRef uses keep the entries partial. The core
has 581 sealed inputs, unchanged 769 IDs and 322 providers. See
`INTEGRATION-259-COPY-SOURCES.md`; no Clang speed-parity claim is made.


## Value-use checkpoint, 2026.10.260

Two recursion policies share one bounded dependency graph and one provider.
Local collection policy consumes compiler-owned accesses and exact array
mutations. Transfer-count tracking belongs to the analyzer and uses the shared
CFG/call indexes. The compiler exports direct ERASE/REDIM target identities
before lowering; no linter policy or runtime-library logic moves into fbc.
The optimized core has 589 source inputs, 773 IDs and 325 providers, split
273 lint / 48 analyzer / four shared. Product rule ownership is 684 lint / 89
analyzer. Six affected suites and 158 native packet controls pass. Four mappings
close; 494 entries remain open. See `INTEGRATION-260-VALUE-USES.md` for exact
native predicates and exclusions. No new Clang speed comparison is claimed.

## Native type-contract checkpoint, 2026.10.261

Eight opt-in lint providers reuse compiler original-expression/declaration
identities, target layout and shared use/call indexes. The small-reference graph
retains reference-result dependencies; this is an advisory interface policy,
not a symbolic execution engine. Midpoint bounds use guarded static arithmetic.
No new compiler export, reader schema or runtime-library change is needed.
The core has 601 inputs, 781 IDs (692 lint / 89 analyzer), and 333 providers
(281 lint / 48 analyzer / four shared). New configuration participates in the
existing command/config-content finding key. Eighteen controls prove cold/warm
behavior and config/CLI invalidation: three compiler launches, nine finding hits
and six artifact hits. Seven mappings close; whole-binding casts remain partial
with executed constant/static counterexamples. The ledger is 99 complete and
487 open. See `INTEGRATION-261-TYPE-CONTRACTS.md`; no Clang speed claim is made.

## Native procedure/storage checkpoint, 2026.10.262

Eight lint providers reuse compiler procedure, declaration, original-expression,
source-include and type-hierarchy facts. Seven are explicit policies; the facade
provider requires configured canonical file roles. These advisory predicates
do not establish lifetime safety or runtime object type. No new compiler schema,
runtime library or analyzer engine is introduced. The core has 611 source inputs,
789 IDs (700 lint / 89 analyzer), and 341 providers (289 lint / 48 analyzer /
four shared). Value-taking options now preserve project config discovery.
Twenty-four controls prove policy invalidation and reuse with three compiler
launches, 12 finding hits and nine artifact hits. Eight mappings close; the ledger
is 107 complete and 479 open. See `INTEGRATION-262-PROCEDURE-STORAGE.md`.

## Native FFI checkpoint, 2026.10.263

Four explicit lint providers reuse original-call, type, source and selected
runtime facts. Signal call-graph traversal enforces an API contract; it does not
add path-state analysis to the lint engine. One source-input bridge performs
fresh byte/hash verification before these providers. The core has 616 inputs,
793 IDs (704 lint /89 analyzer) and 345 providers (293 lint /48 analyzer /four
shared). Two existing defects were repaired: variadic definition binding and
equivalent-branch serialization without possible comparison partners. Branch
candidate selection preserves the existing resource limits and predicate.
Safe-set cache controls observe one compiler run, three finding hits and two
artifact hits; retained original-call projection reuse is separately measured.
Four mappings close and two remain partial. The ledger is 111 complete and
475 open. See `INTEGRATION-263-FFI-POLICIES.md` for exact acceptance scope.

## Object copy checkpoint, .264

Copy implementation advice belongs to the lint engine (ASSIGN-008). Pointer-field
lifetime and derived-array destruction require analyzer state (ASSIGN-009 and
PTR-046). All commands still share one compiled core. Direct declared field
membership and fresh source verification reuse shared compiler-input helpers.
The two analyzer counterparts remain partial, with explicit provenance and
lifetime gaps. Unavailable input families refuse before path construction.

The copy policy retains parser statement order rather than sorting physical
line numbers with an unbudgeted quadratic loop. An included copy/swap fragment
reproduced the old false warning and is independently quiet in the new suite.
The dedicated producer excludes compiler NEW temporaries from declaration-only
initializer commits while retaining operand capture and native output.

The core has 619 inputs, 796 IDs (705 lint /91 analyzer), 348 providers
(294 lint /50 analyzer /four shared), and 233 suite registrations. Eight affected
suites pass; the broader assignment suite retains a baseline invalid accessor
forest on both producer/reader generations. The ledger is 113 complete and
473 open. See `INTEGRATION-264-OBJECT-COPY.md` for exact scope and identities.

## SELECT scheduling checkpoint, .265

Two explicit semantic lint providers add native single-comparison and equivalent
CASE-body policies. Inventory validation precedes graph/key construction: actual
CLI traces build zero keys for unpaired SELECTs and two keys for an eligible pair
in a mixed file. The original comparison and overlap predicates are unchanged.
Empty/unpaired inputs still verify source fingerprints. No timing comparison to
Clang is claimed. The shared core now has 350 providers, with 296 lint, 50 analyzer
and four shared owners; its 798 IDs partition into 707 lint and 91 analyzer IDs.
See `INTEGRATION-265-SELECT-POLICIES.md` for current validation and remaining limits.

## Branch observation checkpoint, .266

Two explicit lint providers consume shared compiler facts for repeated comparisons
and common branch statements. Actual variable-cleanup flags replace type-category
guesses; grouped power retains only its own earlier operation. Empty branch paths
reuse source verification, and existing Boolean/trivial SELECT quiet paths now
verify fingerprints. Native output remains unchanged in the qualified probes.
There are 352 providers (298 lint, 50 analyzer, four shared) and 800 IDs (709 lint,
91 analyzer). Broad expression coverage remains open; no Clang timing claim is
made. See `INTEGRATION-266-BRANCH-POLICIES.md`.

## Declaration observation checkpoint, .267

Three explicit lint providers consume selected typedefs, original Byte/index
operands and actual receivers. A fourth provider follows persistent default
aliases through selected direct calls and belongs to the analyzer. Shared
readers accept guarded wide integer type facts without extending the 64-bit
value carrier. Unknown wide domains remain unknown. There are 356 providers
(301 lint, 51 analyzer, four shared) and 804 IDs (712 lint, 92 analyzer).
Broader alias effects remain open; no Clang timing claim is made. See
`INTEGRATION-267-DECLARATION-CONTRACTS.md`.

## Type root observations, .268

Three explicit lint providers share compiler observations and the existing reader.
A generated-tree flag includes descendants; root ownership comes from its
own macro record. Physical roots keep diagnostic anchors across generated
children. Complexity policy stays outside the compiler. The graph has
647 inputs, 807 IDs and 359 providers. Request gating for the new fact
families remains follow-up work; no general speedup is claimed.

<!-- end of ANALYSIS-ARCHITECTURE-20261021.md -->
