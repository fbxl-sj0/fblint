<!--
Project: fb-linter test maintenance
File: TESTING.md
Purpose: Explain product contracts and reproducible test routing.
Responsibilities: Tool selection, discovery, receipts and coverage boundaries.
This file intentionally does NOT equate suite counts with implemented capabilities.
-->

# Running the tests

Use `test_all.ps1` with explicit linter, semantic compiler and link compiler
paths. `-ListSuites` prints the registered entry points without executing tests
or requiring installed tools. `-Suite` selects names from that list. Unknown
names are errors, so a misspelled selection cannot produce an empty pass.

```powershell
.\test_all.ps1 -ListSuites
.\test_all.ps1 -LinterPath .\build\products\fb_linter.exe `
    -CompilerPath C:\path\to\fbc-semantic.exe `
    -LinkCompilerPath C:\FreeBASIC\fbc64.exe `
    -Suite product_cli,analysis_architecture,context_rule_cache `
    -ReceiptPath .\build\selected-suites.json
```

The runner checks tool hashes before each suite and after the run. A receipt
records every completed suite's exit and elapsed time, together with selected
and completed status. `-ContinueOnFailure` finishes the selected list and
returns failure if any child failed. A missing final completion marker means
the run was interrupted or failed during setup; it does not qualify the rest.
Expected refusal cases within a suite still belong to that suite's assertions.

The architecture adapter checks the generated registries, profiling, bounded
native-call query reuse and product separation. It uses one selected image and
temporary command-name copies to test `fb_lint`, `fb_analyzer` and combined
`fb_linter`. It checks actual findings, positive controls, suppression handling,
provider gates, worker/context parity and cross-product cache isolation.
Compiler artifacts are shared; finding-cache identity includes the effective
engine. A name change alone must never replay findings from another engine.
Provider input requirements are explicit in the registry and `--list-checks`.
Compiler diagnostics remain usable after AST rejection. Their provider checks
the completed diagnostic transport and physical source points; it does not
accept rejected AST facts. The diagnostic-dispatch contract also checks mixed
accepted/rejected roots with four workers. The isolated diagnostic-rule suite
tests malformed points and names with runtime checks.
The optional unused-suppression audit has a global dependency: use the combined
command to audit analyzer-only selectors and `ALL`. The lint product audits its
explicit selectors without recommending deletion of another product's valid
suppression. Normal finding partition parity excludes that global audit policy.

`test_semantic_schema27.ps1` compiles the production reader with runtime checks.
Its adapters resolve named integer limits through the shared
`test_semantic_constants.ps1` helper. Literal and identifier aliases are
supported; source expressions and cycles are refused. The native driver checks
every retained field against the original decoder and rejects damaged graphs.

The compiler's `tests/semantic-sidecar/test_binary_transport.py` is a separate
producer/consumer integration gate. Supply the same selected linter and producer
to that runner. Source-only lint, native reader tests and end-to-end transport
tests prove different contracts and should be reported separately.

# Maintaining coverage

```powershell
python .\audit-tools\inventory_test_adapters.py --output .\build\test-adapters.json
python .\audit-tools\generate_check_registry.py
.\generate_rule_catalog.ps1 -Check
```

The adapter inventory queries the real runner and reports root PowerShell and
Python files separately from references and support libraries. Textual
references show where to review routing; they are not execution evidence.
Historical expression/flow drivers depend on retired scratch directories and
must be repaired before registration. Standalone adapters need explicit tool,
scratch, runtime and output review before adding them to the default run.

Check execution ownership is documented in `CHECK-ENGINES.csv` and the reviewed
`src/fb_linter_engine_policy.json`. The ordered dispatch is the source of pass
order. Regenerate with `generate_check_registry.py --write` after an intentional
ownership change. Its check mode refuses stale catalogues, moved providers or
new diagnostic references in reviewed analyzer files.

`upstream_adoption` runs twelve maintained native probes through both product
gates, their combined mode, default selection and explicit source-only refusal.
The current suite has 61 controls and 102 positive sites. The registry also owns
explicit selection for newly adopted IDs, including direct/worker publication.

`ffi_extensions` checks imported C allocator identities, pointer-valued MPI
requests and strict constructor array fields. It covers Linux, Win32 and Win64
text models, Linux binary models, both product gates and source-only refusal.
The suite has 21 controls and 64 expected findings across twelve native runs.
Balanced Waitall cases include cross-row ranges and object-owned arrays; two
different objects must not share request state. Its receipt directory is below
`ffi-extensions` so it can share a scratch root with the adoption suite.

`policy_adoption` reuses the adoption runner with a separate nine-case manifest.
Its 45 controls cover 123 exact sites, both product gates, explicit defaults and
source-only refusal. Cases can declare an informational severity and exact
columns; the old manifest retains warning severity and its original behavior.
The suite's receipts live below `policy-adoption` when scratch is shared.

`native_adoption` adds eleven maintained source cases for ten native API, flow
and layout providers. It checks 83 exact positive sites through 55 product,
default and source-only controls. Its companion `test_native_contracts.py`
exports a fresh text model and checks normal/jobs4 findings plus five atomic
refusals for missing call origins, body identities, lock types, macro sites and
accepted phases. It uses no historical models or external Python reader.
Both receipts live below `native-adoption`; `contracts.json` records the seven
additional controls. The normal runner now registers 227 suites.

Accepted inventory data lives in `INSTALLED-UPSTREAM-DISPOSITIONS.json`. The
catalog generator applies it after historical overrides. Run
`audit-tools/test_installed_inventory.ps1 -ReceiptPath build/inventory-reducer.json`
to exercise the actual registration block and final reducer against fresh, stale
and already accepted rows, without downloading catalogs or rewriting the CSV.
Keep `audit-progress.json` and the full remaining-goal ledger synchronized after
acceptance; historical dashboard repairs must not inflate a new batch's credit.
`audit-tools/accept_installed_coverage.py --spec build/<batch>/inventory-spec.json`
applies reviewed dispositions only after verified installation. It checks the
old CSV hash and installed IDs, keeps bounded preimages, preserves the full
starting ledger and updates the CSV, generator input and dashboard together.
It does not decide whether a rule is covered. Follow acceptance with the actual
reducer check above.

The upstream inventory tracks applicability and semantic coverage, rather than
test-file totals. A partial checker remains partial when its local positive and
negative cases pass but aliases, aggregates or interprocedural effects remain
unsupported. Promote an upstream entry only with evidence for the claimed
contract; adding a wrapper or dividing products does not close that gap.

`semantic_policy_adoption` adds eight maintained cases for six counterparts.
Its 40 controls check 68 exact positive sites, product exclusion, explicit-only
defaults and source-only refusal. Expected positions come from original probes,
including the two documented pointer-step markers. Its receipt namespace is
`semantic-policy-adoption`; it reuses the existing adoption runner.

The compiler's semantic-sidecar runner also includes requested observation
independence and datatype ABI bit-preservation tests. Stable-v1 preserves legacy
primitive slots; native numbering remains the ordinary compiler default. New
consumer capabilities must request optional source observations explicitly.
The current 64-bit arithmetic receipt contract refuses wide assignment inputs.

`source_observation_adoption` keeps eight declaration, hint, keyword and
dummy-name cases in the normal runner. Forty product/default/source-only
controls check 78 exact positive sites and two explicitly declared quiet cases.
Manifests can provide ordinary CLI arguments and retain an existing enabled
default; older manifests keep their prior defaults. Fixture hashes are mandatory.
The companion request test proves three distinct cold semantic captures and
their three cache replays, including the compiler's normal status-1 help output.

The compiler runner includes a function-pointer ownership regression. Generated
unnamed parameters without a source range or macro origin must not leave orphan
hint receipts. Default model bytes, binding rows and generated C remain equal
across the correction. Native-call cache tests supplying full-rule bundles request
hint closure when their producer supports it. The reader oracle runs in an owned
process with explicit exit status and stdout/stderr capture; model expectations
and refusal checks are unchanged.

`configured_source_policy_adoption` retains 13 configured/explicit source
cases, including deliberate quiet cases. Its 65 controls cover exact findings,
product ownership, configured defaults and source-only exclusion. Eleven positive
findings are specified independently of candidate output. The native include-name
case also runs all existing default checks on its Unicode dependency. A literal
argument case preserves the independently verified quote column.

The compiler runner checks every combination of eight optional source groups,
reduced modes, repeated/reset requests and invalid requests against unchanged
generated C. Native Windows source-path qualification checks compiler-produced
UTF-8 and ANSI byte spellings, unchanged wire rows and same-size stale edits.
The datatype-bit and identifier-owner tests remain separate. The .252 checkpoint
also passes the original literal damaged-evidence controls, 468 native reader
cases, 49 ABI controls, native path/stream/JSON controls and paired restoration.
Source review reports zero errors and accounts explicitly for three advisories.

The installed .253 literal checkpoint registers `literal_policy_adoption`. Ten
cases retain 50 ownership/default/source-only controls. A separate phase-trace
guard proves that four local policies avoid the call-contract projection while
the regex call policy still retains it. Missing-input and damaged-model tests
explicitly require semantics and accept either early reader or provider refusal.
This preserves optional-model behavior while checking exit 2 and no policy findings.
Nine current-image suites and 47 quote cases pass. The nine compiler capture
groups now use singleton, pair, all-but-one and all-enabled coverage (55
nonempty masks), with separate default/reset/invalid/reduced-mode checks and
unchanged generated C. The .252 exhaustive eight-group result above remains
a historical checkpoint. No full compiler/platform sweep is claimed.

The installed .254 declaration checkpoint registers `declaration_policy_adoption`.
Twelve independently annotated/configured cases retain 72 controls and 73 selected
findings. The phase traces require zero contract and constant projections for
native grouping, local items, parameter typing and property-result policies;
Const results and nontrivial locals require their real contract projection. The
full property fixture keeps END and ERROR getters quiet. It catches the legacy
phase helper's indirect ContractNodes dependency. Original packet controllers add
configuration, native execution, source encodings and destructive model controls.
All 24 controllers and eleven affected registered suites pass. This scope does
not assert that all 224 registered suites or a full compiler/platform sweep ran.

The installed .255 checkpoint registers `native_policy_review`. Nine retained
fixtures specify 87 baseline sites. Its 66 controls verify product ownership,
source-only exclusion, worker parity and actual contract/constant projection
counts. Twelve NFC controls include local allowance precedence, independent
ignore behavior, UTF-16/32, physical includes, both two-root orders and unused
suppression accounting. Similar-name fixtures exclude expansion-generated names.
The existing field suite retains 132 reviewed prefix-scope controls. All 24
selected controller replays and fourteen affected suites pass. The normal runner
has 225 registrations; this is a bounded qualification, not an all-suite run.


The installed .256 checkpoint adds `flow_policy_adoption` and
`dead_store_bindings`. The former retains 90 baseline sites, product ownership,
projection traces, jobs and source-only controls, none/full cognitive captures
and six assembler/C combinations. The latter recounts native wire footers before
damaging binding/access/allocation evidence, so rejection does not rely on stale
record totals. Both export fresh models and execute no diagnostic procedures.
There are 58 flow controls and nine binding controls. Seventeen affected suites
pass on the exact installed image; the runner has 227 registrations. The composed
suite receipt preserves the fourteen unchanged passes and the three completed
follow-ups instead of rewriting the failed parent run. See
`INTEGRATION-256-NATIVE-FLOW.md` for scope, exclusions and installed identities.

The installed .257 checkpoint adds `copy_policies`, retaining 13 independent
native sites and quiet cheap/effect controls. The normal runner has 228 registrations.
Four affected suites pass on the installed core: product CLI, declaration adoption,
flow adoption and copy policies. Additional qualification covers 12 native target/
transport controls, four atomic-refusal controls and 37 construction-contract controls.
All three upstream targets remain partial; see `INTEGRATION-257-COPY-POLICIES.md`.

The installed .258 checkpoint expands `copy_policies` to three fixtures and
38 independently marked sites. Four affected suites pass on the exact installed
core. Additional qualification covers 24 target/transport controls, twelve
missing-call-fact refusals, native 128/512-argument calls, and three current
remaining-scope counterexamples. The normal runner retains 228 registrations.
No upstream closure is claimed. See `INTEGRATION-258-COPY-ACCESS.md`.

The installed .259 pair expands `copy_policies` to four fixtures and 55 authored
sites. Five affected suites pass, including the configured macro dummy-use case.
Qualification also includes 12 fresh target/transport controls, 20 macro access
controls, strict review of 20 paths, three compiler emission backends and five
paired promotion/restoration controls. There are still 228 registered suites;
this is not an all-suite claim. See `INTEGRATION-259-COPY-SOURCES.md`.

The installed .260 pair adds `value_use_policies`: nine fixtures and 68 authored
sites, product ownership and quiet default/source-only controls. Six affected
maintained suites pass. Fourteen prepared native packets retain 158 controls;
strict review of 28 paths, the focused array-mutation test on three compiler
backends, lifetime/short-read/recursion runtime controls and five promotion
scenarios also pass. There are 229 registered suites; this is a focused
qualification. See `INTEGRATION-260-VALUE-USES.md`.

The installed .261 core adds `type_contract_policies`: 18 fixtures/140 authored
sites. Seven maintained suites pass, alongside 27 prepared packets/331 controls,
strict review of 37 paths, 18 option-cache cases and two promotion/restoration
scenarios. Separate parity controls preserve all 41 old numeric-policies shapes;
the original intended-site suite still fails and is not counted as qualified.
The cast refusal harness now explicitly requires facts and asserts structured
errors; its 50 cases pass. There are 230 registrations. See
`INTEGRATION-261-TYPE-CONTRACTS.md` for exact scope and limits.

The installed .262 checkpoint adds `procedure_storage_policies`: 20 policy/mode
cases, 18 fixture files, 130 finding instances at 114 distinct physical sites.
Eight selected suites, 25 prepared packets/310 controls, strict lint of 35 BASIC
paths, 24 policy-cache controls, 11 config-discovery cases and two promotion
controls pass. There are 231 suite registrations; this does not certify all of
them. Existing numeric intended-site expectation debt remains open. See
`INTEGRATION-262-PROCEDURE-STORAGE.md` for native boundaries and installed proof.

The installed .263 checkpoint adds `ffi_policies`: eight modes, six fixture
files, 49 finding instances and 38 distinct sites. Seven selected maintained
suites, fourteen packet gates, sixteen actual model controls, twelve installed
configuration cases and four source-preservation controls pass. Branch evidence
contains five native scheduling controls, the original 89-case matrix and a
separate final replay of all 24 CLI cases plus the native failure regression.
Strict lint is clean on sixteen changed paths and four byte-identical generated
subjects. There are 232 registrations; this checkpoint does not certify all of
them. See `INTEGRATION-263-FFI-POLICIES.md` for cache counters and proof boundaries.

## Object copy checkpoint, .264

`object_copy_policies` is registered in the ordinary runner. Eight modes on seven
BAS files and one included BI fragment preserve 30 finding instances at 24 distinct
positive sites plus a quiet include-order regression. Definition policies retain
line-level sites; other policies retain exact binding columns and product ownership.
The shared harness preserves all 20 previous procedure/storage oracles (130
instances at 114 distinct sites).

Eight affected suites pass on the optimized paired tools. A ninth attempted
suite, `assignment_rules`, still rejects the effectful-accessor assignment forest;
all four old/new reader and producer combinations reproduce the same baseline
failure. That failed suite is preserved and excluded from qualification. Twenty-five
actual CLI model controls, original live/path replays, six cache controls, three
source-preservation controls and five paired promotion/restoration scenarios pass.
Ten compiler contracts pass on GCC, Clang and LLVM output; strict lint is clean
on 22 changed BASIC inputs. Twenty-seven installed controls use automatic compiler
and engine discovery. There are 233 registrations, with no full-suite claim.
See `INTEGRATION-264-OBJECT-COPY.md` and its stage19 receipts.

## SELECT checkpoint, .265

`select_policies` adds seven maintained modes with 36 original finding sites,
including one existing assignment positive. Six frozen packet groups pass 87
controls. Seven selected product suites and the 468-case native schema27 reader
fragment pass; the earlier assignment baseline failure is now repaired. Fourteen
actual CLI model controls, two candidate-key scheduling controls, native lifetime
and accessor probes, strict review of 21 BASIC inputs, two restoration scenarios
and 27 installed automatic-discovery controls pass. The current fbc assignment
validator/tests are checked on three backends using the installed producer ABI.
There are 234 registrations; this is not whole-suite qualification. See
`INTEGRATION-265-SELECT-POLICIES.md` and its stage20 receipts.

## Branch checkpoint, .266

Ten affected product suites and the native 468-case schema27 fragment pass.
Fourteen original groups pass 176 controls; the new eight-mode maintained suite
preserves 62 authored sites and shared prefix/tail counts. Forty producer controls,
eight fingerprint controls, strict review of 25 BASIC inputs, three-backend
canonical observer tests, five paired restoration scenarios and 27 installed
discovery controls pass. There are 235 registrations, without whole-suite
qualification. Three comparison entries retain partial coverage. See
`INTEGRATION-266-BRANCH-POLICIES.md` and its stage21 receipts.

## Declaration checkpoint, .267

Twelve affected product suites, 131 original policy controls, twenty producer
controls and the native 468-case reader pass. Nine wide-type reader controls,
eight source fingerprints, strict review of 41 BASIC files, three-backend
canonical observations and five paired restoration scenarios pass. The
maintained twelve-case suite preserves 100 distinct locations and 108
findings across modes. All three installed commands pass 39 discovery
controls. There are 236 registrations; whole-suite qualification is not
claimed. See `INTEGRATION-267-DECLARATION-CONTRACTS.md`.

## Type observations, .268

The final pair passes 191 retained controls, fourteen maintained cases with
91 sites/97 findings, 48 width controls, 468 reader cases, three canonical
regressions and six source fingerprints. Forty-source strict review has one
intentional emoji warning and no unexpected findings. Sixteen broader suites
passed before the isolated two-file repair; twelve paired default executions
match afterward. All three installed products pass 45 discovery controls.
See `INTEGRATION-268-TYPE-OBSERVATIONS.md` for exact scope and limits.

<!-- end of TESTING.md -->
