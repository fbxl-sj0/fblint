<!--
    Project: fb-linter upstream audit
    File: UPSTREAM-EASY-THROUGHPUT-HANDOFF.md
    Purpose: Hand qualified easy-worker work to the sole integration owner.
    Responsibilities: Exact inputs, retained proof, parked work and one diagnosis.
    This file intentionally does NOT qualify or authorize a combined promotion.
-->

# Easy-worker throughput handoff

Coordination: `throughput-handoff-20261010`, 2026-10-10.
Worker: `01a0bc48-9b9c-71a0-9738-620bf268bba2`.
Owner: `01a11122-c112-7b00-9ebe-3a57f9e92562`.
The role is accepted. Shared compiler/linter build inputs are read-only for
this worker. No new target, private build or broad-suite run is planned.
The live inventory still has 628 open targets; this handoff closes none.

## Qualified release inputs

`.198`, clang-tidy `readability-math-missing-parentheses`, FBL-STYLE-012:

- Implementation: `src/fb_linter_math_grouping_rules.bi`; reuse
  `src/fb_linter_precedence_rules.bi` for bounded source and compound staging.
- Main hooks: include the module, retain facts through
  `SemanticMathGroupingRulesEnabled`, dispatch `RunMathGroupingRuleChecks`
  between precedence and spacing, and retain the STYLE-012 explanation and
  style-category entry. The contract selector enables explicit selection or
  style only. The catalog already contains STYLE-012.
- Inputs: original typed EX operands, groups/casts, physical or macro origins,
  and accepted assignment inputs. Required module coverage is
  `parsed-expression-origins`, `parsed-macro-expressions` and
  `source-assignment-inputs`; incomplete contracts refuse before publication.
- Fixture/controller: `fixtures/test_math_grouping.bas`,
  `audit-tools/qualify-math-grouping.py` and its PowerShell entry point.
- Receipts: `UPSTREAM-AUDIT-MATH-GROUPING-198-BUILD02.json`, `-FOCUSED.json`,
  `-SUPPORT.json`, `-EDGES.json`, `-INVENTORY.json` and `-QUALIFICATION.json`
  under `docs`. Scope and limits: `docs/UPSTREAM-MATH-GROUPING.md`.
- Pinned image: `fb_linter_math_grouping_candidate.exe`,
  SHA256 `3731E7D670C216ECBBE129E87FE7270F2C19EAB4C6439B22BE5D304EBCDA04D2`.
- The grouping module still matches its source-read-qualified build:
  `AB577B942539B0D0E0D0E416A9A5AD508511B744EF76EF8F61578671372BEC00`.
  The reused precedence module also matches that build. The four independently
  read frontend models and 242 sites each are existing proof, not a request
  to rerun all matrices before the combined build.

`.200`, clang-tidy `google-runtime-operator`, FBL-DESIGN-013:

- Implementation: `src/fb_linter_address_operator_rules.bi` calls
  `RunSelectedOperatorPolicyChecks` in `src/fb_linter_operator_policy.bi`
  with resolved kind `address-of`. DESIGN-011's broader wrapper is preserved.
- Main hooks: module include, explicit-selection contract activation,
  `RunAddressOperatorChecks`, explanation, and DESIGN-013 catalog entry.
  Default, strict and style profiles do not implicitly enable it.
- Inputs: complete construct/procedure contracts, actual operator kind,
  canonical-symbol aliases, prototype/body ownership and verified locations.
  Generated prototypes without a physical site report honestly as unlocated.
- Reader-only repair in the fbc tree: `tests/semantic-sidecar/sidecar.py`,
  `semantic_procedures.py`, `semantic_declarations.py`. Validate procedure
  headers first; exclude only those validated headers from the CONST-variable
  typing requirement. This does not change exporter code or compiler images.
- Fixture/controller: `fixtures/test_address_operator.bas`,
  `test_address_operator.ps1`, `audit-tools/qualify-address-operator.py` and
  `.ps1`. Product discovery in `test_all.ps1` is already qualified.
  `audit-tools/check-reviewed-inventory.ps1` supplies reusable reducer controls.
- Receipts: `UPSTREAM-AUDIT-ADDRESS-OPERATOR-200-BUILD01.json`, `-FOCUSED.json`,
  `-INVENTORY.json`, `-QUALIFICATION.json` and `-LINT.csv` under `docs`.
  Scope and limits: `docs/UPSTREAM-ADDRESS-OPERATOR.md`.
- Pinned image: `fb_linter_address_operator_candidate.exe`,
  SHA256 `F6F9C128AA09F50CA3D75436EF464215A73FB54E4D66894809109657F79CAA79`.
  All seven recorded owned source/controller pins still match. All three
  reader files match the focused receipt. The older .198 reader pin differs
  because of this separately qualified repair, not unexplained reader drift.

Both images and fixtures were rechecked without compiling or running suites.
Historical shared main/contract/catalog hashes are snapshot-specific; later
shared integration changed those files. They are not proof of the current
combined image. The owner must freeze and qualify that image once, retaining
these hooks and the already qualified .199 float-input work.

## Compiler pair and compatibility

The .198 producer remains `bin/fbc-audit-operator-spacing.exe` in the fbc tree,
SHA256 `ED33D57CF7380B3E2C3FB924A2373C17CC520E5559FFE8599DC77E9257991A16`.
The newer producer already used for the complete .200 neighboring suite is
`bin/fbc-audit-float-literals.exe`,
SHA256 `43AE205EB95F7421AB8364BEF818C12EAF60A5930B45578A7C28AB3705731304`.
Both hashes still match. Prefer the latter for the combined pair because .199
needs capability 110, `original-float-literal-inputs`. Do not rebuild FBC merely
to repeat these proofs. No compiler change was made for .198 or .200.

These are non-writing review rules. Linux evidence is frontend/emission only,
not native Linux execution. Neither private image qualifies all-default dense
loading, the current combined release, or installation. Existing installed
images and the compact migration recovery archive must remain protected until
the integration owner's guarded promotion. The retired E tree is absent.

## Parked .203

Clippy `unused_rounding` remains partial/open. Only
`fixtures/test_unused_rounding_complete.bas` and the three generated measurement
files in `build/unused-rounding-203-measure` were added. No new calls module,
selector, dispatcher, catalog, explanation, override, compiler change or rebuild
was implemented. Existing `src/fb_linter_unused_rounding.bi` is unchanged.
All proposed shared reservations are released; exclude .203 from the release.

The fixture parsed with the newer producer, exit zero, with two callback ABI
warnings. Its procedure pointer needs an explicit Cdecl convention before any
resumption. No lint-rule or independent-reader qualification is claimed.
The three generated files total 985,170 bytes. Their SHA256 values are:

- `facts.fbcsem`: `16309A155ADBEEDDA802798B2C9AB1A5A0EACF8A9F6A180EA71307B9F427EC88`
- `facts.fbcdia`: `4A48DD2224DB293B364948D7C3F18D486A9811F948443601B67E1545561FB3CD`
- `probe.c`: `B95D2C884E8F1BFB52F5D71A15783802DD8EBC33F8EFE5890658EFA0B5433494`

The fixture hash is
`11591E26FDB384172017BD252DA965399D78F0FE61197C9049442BF159E933D2`.
Preserve this small checkpoint, not another tree or compiler archive.
The separate 895,489-byte .200 measurement cleanup remains policy-blocked;
do not bypass the previously rejected deletion.

## One bounded loading diagnosis

Reuse `docs/UPSTREAM-AUDIT-MATH-GROUPING-198-DEFAULT-DIAGNOSTIC.json` and its
two saved logs. Their image and log hashes still match. Both the .196 and .198
images timed out after 30 seconds with the last progress marker at
`semantic-model/start`. Selected grouping coverage passed on that dense input.
The first whole controller's 120-second timeout adds no finer localization.
This is a pre-dispatch loading/validation problem, not proof that grouping
checks are slow. A precise root cause has not yet been measured.

Discriminating diagnostic: one cold all-default replay of that exact dense
case, using the owner's frozen combined pair if available, with the existing
`FBLINTER_TRACE=1`, `--progress` and `--timings` controls. Do not modify shared
inputs to add instrumentation. Capture the last schema-27 trace boundary:
index/token freeze, graph references/source/macros/AST/flow, shared identity,
or core import/post-index work. `FblintValidateSchema27Metadata` already emits
the index and graph boundaries; `FblintValidateSemanticModel` wraps the wider
import. Trace markers narrow the bottleneck without disabling default rules.
One 30-second ceiling is sufficient; do not repeat the timeout per target.

The deleted scratch can be reconstructed from the unchanged .198 fixture and
`matrix_source()` in its existing controller, without invoking the whole
controller. The recorded source SHA256 is
`F717774233EA1E4BA676DA26EC8088120B8E38CB67FD5F3BDC49666AFBEBD510`.
Reconstruct one bounded model only if needed; do not retain duplicate models.

Acceptance test for the combined tool: the same pinned dense full model reaches
`semantic-model/complete` and finishes an unweakened all-default required-semantic
run within the diagnostic ceiling, with no analysis failure. Keep the existing
242-site selected-rule result as the coverage control. Preserve refusal of
damaged/stale models; do not trade validation or rule coverage for loading speed.
If still blocked, report the final trace boundary, source/model/tool hashes and
the smallest required owner change. Broad reruns belong to the owner only when
the measured contract or the final combined release requires them.

### Completed single diagnostic

The diagnostic is complete, not a successful all-default qualification. See
`THROUGHPUT-DENSE-LOADING-20261010-DIAGNOSTIC.json` and its two small saved logs.
Only one cold all-default replay ran, against the preserved .198 image and .196
producer because no combined pair was frozen yet. No controller, shared source
or compiler image was changed. The reconstructed source matches the earlier
timeout case byte-for-byte. The fresh full model has 165,021 rows and is
independently accepted, including physical locations.

At the 30.10-second cutoff, the last trace was `schema 27 metadata status=-1`:
the schema-27 index, graph and shared identity checks had succeeded. The outer
`semantic-model/complete` marker and final fact-index trace were absent.
The remaining interval is `FblintValidateSemanticModel`'s legacy core import
or post-index fact capture. This discriminates the broad loading phase, but
does not prove which subphase dominates elapsed time. Do not infer an exact
hotspot or remove validators from a last-progress marker.

The relevant wrapper source still matches the private .198 build:
`src/fb_linter_semantic.bi`,
SHA256 `D27DFFD68AE1578C7392BA401F1A562F796EE6BCC8B64175D12C36C658EEEFBC`.
The smallest owner prerequisite is centralized start/end timing around core
import and post-index capture in the combined build; split constant/contract
capture only if that interval is responsible. Existing timing counters already
cover the wider phases. No broad loader refactor, rule disabling or another
private .198 run is needed. Apply the acceptance test above to the coherent
combined pair, and retain the existing selected-rule coverage proof.

The owned diagnostic process is terminal and absent. Its four generated files
total 7,969,259 bytes in `build/dense-loading-20261010-diagnostic`. Guarded native
PowerShell cleanup was rejected before execution by tool policy. They remain;
no different deletion mechanism or policy bypass was attempted. The receipt
and 1,207 bytes of runtime logs are retained. Installed tool hashes are unchanged.
The worker's handoff and one bounded diagnostic are complete; the integration
owner now owns the combined qualification and any necessary loader change.

### Read-only combined-build observation

At 2026-10-10T19:23:04Z, the owner-controlled `.204` BUILD01 has exit zero,
source-read qualification and no input drift during or after compilation.
Its image is `fb_linter_middle_candidate.exe`,
SHA256 `6E291C681F33E67CA4CCCEE904008E6A4C42D114BED998BE9A61FFAB7248D05B`.
The read-only `--version` check returns zero and ruleset `2026.10.204`.
The BUILD01 receipt SHA256 is
`6818A13DA2E7E721BBD144415111DF01103EB35F3A5F5D8FE135832351182C36`.
The generated 41,546,083-byte linter C file is absent. The paired .199 producer
and installed linter hashes still match their protected identities. The four
owned/reused rule modules and reader entry point match the owner's FREEZE01
inputs. No source, catalog, inventory, compiler or private build was changed.

The owner reused the diagnostic source for the combined pair's dense acceptance
run. This worker did not repeat that run or the owner's family tests. The saved
`INTEGRATION-RELEASE-204-DENSE.err.log` reaches `semantic-model/complete` at
28,760 ms after a start at 57 ms. Its stdout measures core import at
1.3577975 seconds and post-index capture at 4.1045231 seconds. Of the 28.703-second
model-loading interval, approximately 23.2406794 seconds lies outside those
two named intervals. This supersedes any inference that core import alone is
the dominant cost. Measure the existing schema-load, token-freeze, graph and
shared-identity timing counters before choosing an optimization. Their individual
costs are not yet proved, and no exact hotspot is claimed.

No final default summary or `INTEGRATION-RELEASE-204-DENSE.json` was present at
that observation. The driver and original dense process were absent; the owner
was running the focused family controllers. Do not treat the default product
run, selected grouping control or combined release as passed from these logs.
The owner owns that result and any further necessary acceptance work.

Observed log SHA256 values:

- Dense stdout: `1B432D760ACC6DB1498D27937B8E9C3E068E23E39315A47F88DF714CD8644F36`
- Dense stderr: `53BC4FBB1FA9E44F4AA456EE8A5ECDD438EA9C989226259579F23B760B548E81`

The diagnostic directory is now also in use by the integration owner. Its
additional `facts204` model and emitted source are not this worker's cleanup
targets. The earlier four-file cleanup receipt describes only the original
private diagnostic. Keep the frozen build inputs stable during qualification.

### Verified family receipts and bounded wait

Read-only observation of the owner's existing controllers confirms these
`.204` receipts against the unchanged combined image and paired producer:

| Receipt under docs | Cases | Exact sites | Recorded input pins |
| --- | ---: | ---: | ---: |
| `INTEGRATION-RELEASE-204-C-LIBRARY.json` | 35 | 41 | 12, all matching |
| `INTEGRATION-RELEASE-204-C-STREAM.json` | 45 | 19 | 9, all matching |
| `INTEGRATION-RELEASE-204-C-ERRNO.json` | 37 | 25 | 15, all matching |

All three report passed, no installed replacement and no native execution.
That is 117 completed family controls and 85 exact sites, not qualification
of the whole combined product. Their receipt SHA256 values respectively are
`2510E6083E49173D989AC5E4DBA009FB40C819BD6553A7C7D30955ECA92689F9`,
`FB069F4E439B8C3BB6592C0B1D37E7595E6AAECCB7D563BCD517835F9276671C`,
and `74D3CE3B96B6B6520EB53ABA791EFD257AC5B593CC289A1B0F6B95795C3D41B9`.
The owner was subsequently running the C-string controller. This worker only
polled verified live driver PIDs and inspected saved results; no controller
or compiler was launched to repeat them.

The owner's dense receipt is now present. It explicitly records a timed-out
30-second default run and `DefaultQualified=false`. The first selected grouping
attempt also used an inappropriate 30-second limit; the owner will use that
control's pre-existing 120-second bound without repeating the default probe.
Neither timeout reopens the existing privately qualified grouping target or
proves a rule defect. Do not claim the current combined grouping control passed
until its own completed result exists. The catalog receipt passes 670 entries,
including the named hard-family explanations and exclusion of parked IDs.

All remaining combined tests, performance disposition and guarded promotion
remain with the integration owner. Keep source and generated inputs frozen.
This checkpoint does not change the shared open count or close an audit row.

### Remaining peer results and contract blocker

Three additional completed `.204` family receipts were checked read-only:

| Receipt under docs | Cases | Coverage | Recorded input pins |
| --- | ---: | --- | ---: |
| `INTEGRATION-RELEASE-204-C-STRING.json` | 44 | 54 focused and 11 portable exact sites | 24, all matching |
| `INTEGRATION-RELEASE-204-ENVIRONMENT.json` | 28 | 19 exact sites | 9, all matching |
| `INTEGRATION-RELEASE-204-POINTER-SUBTRACTION.json` | 29 | 16 exact sites | 10, all matching |

Together with the earlier three receipts, 218 family controls have passed on
the same combined image. No new controller or compiler was launched by this
worker. No native execution, installation or whole-release pass is claimed.
These receipt SHA256 values respectively are
`BB0CF927E5B74AE1D9AB5A3DC5B967097351E75FEA5B28CADCFA39268865A56D`,
`98DB8B28E5FF4745650EF5718570334E7258DE773AD62C47ED9F2CF64F55B01E`,
and `62CF7E9DABE54F74A056FB9AD40083EA422A5D6F7B1C0DDD148B1FDD88C7D0F3`.

The indirect-call family encountered a common-contract rejection recorded in
`INTEGRATION-RELEASE-204-IF-ARM-BLOCKER.json`,
SHA256 `E24C266FF1FD8122469A4ADCE6DA0AFD19178EAAFF6AE2959E94E57E1C1FCA80`.
The physical point is `fixtures/test_indirect_call_semantics.bas:68`.
Its statement 1662 has owner 43 and construct identity 1613; the recorded STE
ending is unmatched. The reader reports `IF statement has no accepted direct
arm ownership`. This evidence identifies a validation boundary, not whether
the reader, producer or input caused it. Do not relax ownership checks, change
expected findings or downgrade advertised coverage to turn it into a pass.

The integration owner owns the common compiler/reader contract and any necessary
controlled thaw. Prerequisite: compare the valid input and its exported arm
relationships, identify the mismatched ownership, and preserve atomic refusal
of damaged facts while repairing that mismatch. Acceptance: the existing
indirect-call and call/message controls plus independent reader validation must
complete on the corrected coherent snapshot; retain relevant IF-arm refusal
controls and generated-code equality if the producer changes. Reuse unaffected
passing receipts only where their inputs still match. No broad per-rule rerun
or private alternate tree is needed.

The dense full-default performance gate also remains unmet. These two release
issues belong to the owner; this worker's handoff and bounded diagnosis remain
complete. Source and installed images were not changed, and the open count
remains 628. Parked .203 must not resume during the frozen release phase.

### Saved-control timing breakdown and timer coverage

The owner's completed selected grouping log supplies the missing timing
breakdown without another process, compiler run or dense replay:
`docs/migration-test-logs/INTEGRATION-RELEASE-204-GROUPING-selected.out.log`,
SHA256 `2045766FBAA2D94D363685EED5425D7680A59344FE2C861FED0E89F3865CAB36`.
Its 165,028-row model and combined image still match the `.204` dense pins.
The owner records 242 expected sites and a passing selected control. These
are selected-control timings, not a new cold all-default acceptance result.

| Existing timing field | Milliseconds |
| --- | ---: |
| `semantic_full_model` | 16,846 |
| `semantic_schema_load` | 3,453 |
| `semantic_tokenize` | 299 |
| `semantic_schema_graph` | 9,152 |
| `semantic_identity` | 1,036 |
| `semantic_core_import` | 691 |
| `semantic_post_index` | 2,208 |

Graph validation is 54.33% of this selected model load. Its reference, node
and flow subcounters total 3,727 ms, leaving 5,425 ms in other graph validators
and overhead. `Schema27ValidateGraphs()` in
`src/fb_linter_semantic_schema27_graphs.bi:573` includes source closure,
macro validation and declaration/storage/origin receipt validators outside
those three subcounters. No individual untimed validator is proved dominant.
The graph file still matches FREEZE01, SHA256
`D76213284D1E0EE7080B772C77B9062E6E8B81017902719CF7E6B425E61B398C`.

There is also a timer-coverage mismatch: `fb_linter_semantic.bi:9745` announces
core import before `Schema27BuildCoreRows()` and replay-cache setup, but
`CoreImportStartedAt` is assigned at line 9772, after that work. The core-import
counter excludes those operations. The six named model phases sum to 16,839 ms
in this selected control, only 7 ms below the full-model counter, so the saved
control does not justify treating the excluded setup as its main bottleneck.

For the next owner-controlled snapshot, expose the existing schema-load,
tokenize, graph and identity counters at metadata completion, not only final
summary. Cover projection/cache setup with an explicit boundary. If the cold
default graph interval is also dominant, localize its untimed validators
before changing algorithms. Preserve every validation and capture requirement;
the complete default pipeline must still pass the original 30-second gate.
Do not repeat a default timeout or unrelated rule matrices to obtain these facts.

The main source no longer matches FREEZE01 during this read-only observation;
the loader/schema/graph sources inspected above still do. The previous freeze
is historical qualification evidence, not a current-source qualification claim.
The integration owner controls the next snapshot. This addendum changes only
coordination documentation; it closes no target and leaves 628 open.

### Owner-controlled .205 build observation

Both owner builds have finished. `INTEGRATION-RELEASE-205-COMPILER01.json`
records exit 0 with no source drift. Its SHA256 is
`1E1AFAC0B365678CEB91AD0E4AE031F3061D794D857FF71903ADA78D66228C78`;
the new private producer image is
`AEC42A023210767C42172939305653F7978C2E80D0BCCB35AA80CE6343C6C175`.
All 258 source pins were checked against both the live files and FREEZE01.
The SDK compiler, protected `.199` producer and installed linter still match.

`INTEGRATION-RELEASE-205-BUILD01.json` records linter exit 0, qualified source
reading, no timeout and no changes during or after source reading. Receipt
SHA256 is `5EF4417984D6632A294B67DD9290040700996381FCE7DCDF6356D6215A69EF70`;
the candidate image matches
`79F1C511E9CCE33BF359AF8A4F16489BCC54F0A25334CECDEC0060622257C8A3`.
The four retained grouping/precedence/address/operator-policy modules match
their build and freeze pins. The emitted 41,550,652-byte C file is absent.
These are build and identity checks, not combined semantic qualification.

The owner's new void-pointer-call regression did not pass. Its saved log is
`docs/migration-test-logs/INTEGRATION-RELEASE-205-IF-ARMS.log`, SHA256
`D7541C66A3B11B2BC9E24B737FA1DE0B73B4E150A5AFD6EAE6EAEE9808169E31`.
Five tests ran in 56.467 seconds: the four existing IF-arm controls pass, but
the new void-pointer-call case errors on both GCC and gas64. Both errors arise
at `semantic_array_storage.py:68` during `Model.read()` with
`Array storage expression lacks accepted ownership`. No new model probe or
test was launched by this worker, and no cause beyond that boundary is claimed.

The owner must reconcile that ownership contradiction before qualifying the
new producer. Keep both readers strict and retain the recorded void-call,
emission-parity and damaged-ownership acceptance checks. The dense all-default
gate also remains separate and unmet. No installed image, shared build input,
catalog or inventory was changed by this observation. The open count is 628.

### .206 functional progress and measured serial replay cost

The owner corrected both modern void-call routes and established the
producer-pinned `INTEGRATION-RELEASE-206-FREEZE02.json`, SHA256
`AD33C2F89EC8F10DD88C1E018CDAD960C3E5A844574EC7DA62DCC3BD7D072391`.
The producer image matches
`FF2C925BE2939EDBF17604B3A775A10DC3D74603E1823569CEB584A95B7EA43A`;
all 258 compiler source pins matched at the read-only observation. The `.206`
linter build records exit 0, qualified source reading and zero source drift.
Its image matches `C4C6909BE67B11CC3CD9D1C1718C9BA3BDE05EFC61FF806F348EAC930638F009`.

The first `.206` void-call attempt reached the test's count assertion, rather
than failing model validation. Its seven expected IF-arm callback statements
share the `call-or-assignment` route with PRINT, so the filtered set has eight
members. The owner corrected that expectation; the saved
`INTEGRATION-RELEASE-206-VOID-CALLS.log` reports the test passing. Log SHA256 is
`6A49977F6CA3DA69F85CABF8672C17A05B07CC4108915F8F09C87CE672B54BEB`.
The CallAndMessage controller also reports all 54 cases passing, with 65 focused
and five portable exact sites. Its log SHA256 is
`960D97D7D87569BD077A45F58D4F5731DF0EDB6F0BB81FB395341FB80D268B9E`.
These owner runs were observed, not repeated by this worker.

The saved `.205` default probe still timed out at the 30-second gate even though
its initial model load completed in 15.108 seconds. Receipt SHA256 is
`6E67373A487CB7FD7F95E536562E29F5B6B12307646D846198CF7E2547A51ADE`.
Its Boolean-worker start/complete markers span 8.609 seconds, but that can
overlap parent work and is not a measure of the worker's CPU cost.

The owner's bounded `.206` dispatch diagnosis also times out, at its diagnostic
60-second ceiling. It does not relax the 30-second acceptance gate. Receipt
`INTEGRATION-RELEASE-206-DISPATCH-DIAGNOSTIC.json` was amended by the owner
with summary fields during review. Its observed SHA256 is
`6C0F73FA1D3CD44D21551776764D5851B48893C5AE88930FBAA43119A48A72C2`;
the underlying completed stdout log SHA256 is
`9EDF048976F6E9FD2D58550AB589C5C7C7F663E570CCCBBAFC636D4EE9DF13CE`.
Its 121 completed context-check intervals total 38,653 ms. The largest,
`RunCompilerBooleanChecks`, takes 18,829 ms; the other 120 total 19,824 ms.
Within that Boolean interval, the expanded model's load, token freeze, graph
and identity counters total 14,847.998 ms, including 9,003.140 ms in its graph
validation. Do not add the nested reference/node/flow timers to that graph sum.

The frozen source confirms the route: `fb_linter_boolean_rules.bi:311` calls
`CollectExpandedBooleanFindings()`. Even after claiming the asynchronous
compiler result, `fb_linter_boolean_replay.bi:413` validates the secondary model,
checks producer/source identity and frame equivalence, and collects findings
synchronously. Prefetching compilation alone therefore does not remove this
measured serial analysis cost. Preserve the existing model-digest result cache;
do not reuse validation across different artifacts merely because frames match.

The next owner-controlled infrastructure prerequisite is to remove the measured
serial replay bottleneck while preserving its proof. Original parsed macro facts
can replace replay only if they satisfy the complete replay contract; otherwise
qualified expanded-model analysis can overlap parent work. Keep strict model
validation, frame equivalence, query identity,
source freshness, deterministic findings and failure cleanup. Compare the
existing serial and worker outputs and relevant macro/include/refusal controls
on the corrected snapshot, then require the complete default pipeline to finish
within 30 seconds. No unrelated rule matrices or another unchanged timeout
are needed. The three inspected file families also enter common flow/provenance
indexing, but their setup cost is not separately proved; do not refactor it
before resolving the measured dominant Boolean interval.

No compiler/linter source, frozen input or installed image was changed by this
worker. This handoff adds no completed target. The inventory remains 628 open.

### .206 qualification checkpoint

`INTEGRATION-RELEASE-206-QUALIFICATION.json`, SHA256
`27313A092F8A33988364B0DCC7F5AAFD876F5B8AC581FD6C59387102962E9B80`,
ends the owner's qualification phase with throughput as its sole recorded
release blocker. All seven family receipt hashes match: 272 focused cases.
The image and producer pins match the qualification and FREEZE02 records.
The retained receipt verifies 34 float and seven address-operator cases plus
product CLI and included-source core-cache A/B behavior.

Grouping controls independently accept the model and physical locations,
retain all 242 expected sites, and refuse missing-footer/stale-source inputs
with zero findings. Their receipt SHA256 is
`94E636DCA1EF88AC37D4BF4E80B41A1C9F029EABB5CFCB3E05C7E74C57CE8933`.
No native Linux execution, whole-audit completion or promotion is inferred.
The remaining prerequisite is the owner-controlled measured throughput
correction followed by the unchanged 30-second complete-pipeline gate.
No test was rerun by this worker. This completes the easy handoff/diagnosis
checkpoint, not the audit; 628 targets remain open.

### .221 recorded throughput gate

The earlier .206 throughput blocker is historical. The owner's .221 dense
receipt records native exit zero, 24.855 seconds against the unchanged
30-second ceiling, a complete zero-error/zero-operational-error summary and
247 findings in exact baseline order. Its SHA256 is
`A20CD7AB85481212DDCB4F8933C3E010423BCD4291DCDE86E6DE74255C38D1C7`.
This worker verified both raw log hashes and the actual summary without
rerunning the pipeline. Ordered parity is the owner's recorded assertion.

The current candidate SHA256 is
`2577B8C01D9B652F0AA0D743D2C9DEB31E3BC4C1D86A77067AC04183D88F10C2`;
the producer SHA256 is
`75F28ED3E7AEAE9F8FDD9F2B72E0F7EBE4BDFC7F22DDFBDD488EBEB38B276BD4`.
Both current binaries, the diagnostic source and both model artifacts match
the dense receipt. The four retained .198/.200 rule/dispatcher modules match
the .221 freeze and their earlier handoff hashes. BUILD01 records a qualified
source read with no drift during or after that read.

The selected grouping receipt retains 242 findings and exact ordered parity;
both raw logs match their recorded hashes and the actual summary is complete.
Its SHA256 is
`044C2E30CB9FC85775E8D4851F67CDFD843B6906DB54F14A84D4A7648C1D0451`.
The separate three-case grouping-control receipt passes without waiving
default acceptance; its SHA256 is
`2F6C8CE0926F4D346E27F79D39F725E5319DD213721A0EAA1404645063C07EB5`.

The owner still owns remaining qualification, guarded promotion and installed
smokes. The easy worker preserves .198/.200, keeps .203 parked and makes no
shared-input write, catalog regeneration, private build or repeat broad test.
This read-only evidence refresh changes only this unfrozen coordination note.
No installation, additional target closure or whole-audit completion is
claimed. The latest owner pending receipt records 628 open targets.

### .221 pre-promotion qualification observation

The owner's final qualification receipt, qualified at
`2026-10-11T03:35:46.034773+00:00`, now records `CombinedQualified=true`.
Its SHA256 is
`93182222CC53BEB4E66DBEFAFF8CE28ED2217A253BD25F24323421CE2F56D3AD`.
This worker checked all 17 qualification pins and 33 log pins: 50 matching
files, 1,429,560 bytes hashed, with the qualification receipt unchanged across
the review. No test, build or broad matrix was repeated.

Recorded coverage is 459 schema cases, eight consumer controllers/306 cases,
23 parsed-expression controls, 86 callback cases, 25 ABI cases and 70
declaration-name cases. This is the owner's combined qualification, not native
Linux execution or closure of another upstream target. The receipt explicitly
records zero inventory closures and 628 open targets.

At this observation, promotion was unexecuted. The installed linter hashed to
`B43A6BAFE74F9B7A0FB3DD6980EDA152E6561E1AF61D36317DD49309DFE49F13`;
the planned `bin/fbc-semantic.exe` and `linter.rollback.exe` were absent.
The pending receipt listed only guarded promotion and installed smokes.
The promotion plan recorded that automatic command review rejected preparation
of an installation script without a detailed reason. This worker does not
infer missing user authority, a compiler defect or permission to bypass that
rejection. No live compiler/linter qualification process was found during
the read-only observation; a documentation observer is not a qualification job.

The remaining prerequisite belonged to the integration owner: a policy-accepted
guarded promotion using the existing pin, idle/exclusive-open, staged-replace
and single-rollback procedure. Acceptance remains installed ruleset/version,
compiler-pointer discovery without an explicit compiler option, semantic
callback and strict-profile branch smokes. Shared inputs stay frozen; .203
stays parked until the owner releases the integration boundary or reassigns
work. This was the specific release blocker, not completion of the audit.

### .221 promoted pair and handoff phase closure

The owner completed promotion at `2026-10-11T03:38:01.598502+00:00`.
The earlier preparation rejection is historical: the recorded resolution used
the existing guarded staging procedure without generating an installation
script. The current qualification receipt has `PhaseComplete=true`,
`Promoted=true` and `SharedInputsFrozen=false`; its current SHA256 is
`9D8F4052DB99E4551598E1B55212A09D38036DC353063EFCC7C523EE082C4064`.
The installation receipt SHA256 is
`B97395E6AA3B5F63B8C95D6E5852FE3DF2A8E70C9377D4782E68A8F6C6578372`.

This worker independently matched the installed linter and paired compiler
to the qualified image hashes above, and the linter rollback to the previous
installed image. The adjacent compiler pointer names `bin/fbc-semantic.exe`;
both pointer and pointer rollback match the installation receipt. All four
protected-image preimages remain available: the old linter through its single
rollback, and the ordinary compiler, installed fbc64 and .199 producer in place.

The owner's installed version smoke reports ruleset `2026.10.221`. Both
callback and strict-branch smoke log pairs match their recorded hashes; their
actual summaries have accepted semantics and zero errors/operational errors.
The receipt records automatic compiler discovery with no explicit compiler
argument or provider override. No installed smoke or broad test was repeated.

The assigned handoff/one-diagnosis phase is complete. The wider upstream audit
is not: 628 targets remain open, and this integration closes none of them.
The shared-input freeze is released; any resumed work must publish its target
reservation and respect the integration owner's shared-contract ownership.

### .203 focused qualification and stable owner handoff

The parked rounding checkpoint now implements selected direct C
floor/ceil/round/trunc and their Single variants under existing FBL-NUM-041.
The isolated adapter checks actual link aliases, external C ABI, scalar
prototype/formal identity, original operands before ABI conversion, literal
ownership, whole finite value, source freshness and reporting coordinates.
It appends to the existing pending list; it does not publish early or rewrite
expressions. Complete original float receipts support direct long spellings.

BUILD04 finished with native exit zero, SourceReadQualified=true, no changes
during source read and no later drift through the build boundary. Its receipt:
`UNUSED-ROUNDING-203-BUILD04.json`, SHA256
`B9C05909C0904D824DCCD8FA06946552931F9FE22ED95FAE7A0D1CFB3A117FF4`.
The single retained private image is
`fb_linter_unused_rounding_complete_candidate.exe`, SHA256
`6BDB54E96B804407ACCB90B6B4ABDE2E277BBDA603EB96FEDC37687A223A4196`.
Earlier build images were overwritten in that same private slot; no additional
tree, binary archive or compiler build was created.

`UNUSED-ROUNDING-203-QUALIFICATION01.json` passes nine focused cases; SHA256
`9590BC45206E59E4ADCDB4ED1769168B649C29D85E72A4E7121C95CCAFE45624`.
The 19 exact sites match with jobs 1 and 4, including identical ordered finding
objects. An independently read accepted bundle and Linux compiler-fact replay
retain those sites. Generated-prefix, missing-footer, bad C formal ordinal,
missing original argument and incomplete original spelling controls all refuse
with exit 2 and zero published findings, including pending intrinsic sites.
The independent reader accepts 23,871 rows and physical source identities.
All 41 qualification pins were rechecked after the run and match. The fixture
has exactly four intentional compiler warning 8 literal-limit controls; this
is not a warning-free fixture or native Linux execution.

Stable reserved input hashes:

| Input | SHA256 |
| --- | --- |
| src/fb_linter_unused_rounding.bi | FD2729A7656E9CD4823D5BCCE7CBD2A0385C3DE315A239DC32B6569A13EF9169 |
| src/fb_linter_unused_rounding_calls.bi | 8A7C9FABBA1052868C432DC96625D04B3EF48CB10B63DBA4ACC38EB6CDB9DF34 |
| fixtures/test_unused_rounding_complete.bas | FD973916A9DA5BDB223D0A46F93C28368C5A9D93F6BAAD4182D7225F7198A9C3 |
| fixtures/test_unused_rounding_macro_payloads.bas | 5A218A74642E459ED1BC289CFA6429A597FAE1F07C7A5B03A7EACB17A5FD3C60 |
| audit-tools/qualify-unused-rounding-complete.py | C9AE409C9AA72D42FD139D898E3DD64742A517192C31B0C6DE2DFFB8BAFFE469 |

Installed static lint on both changed headers finishes with files=2, errors=0,
warnings=0, info=0 and native exit zero. The installed .221 image and paired
producer still match their promoted hashes above. No installed image, shared
compiler contract, catalog, dispatcher, ruleset or inventory was modified by
this worker. All four generated C paths recorded by the builds are already
absent, so no additional cleanup or archival copy was performed.

This handoff qualifies safe partial implementation, not the whole target.
The macro reproducer shows original definition text clipped before expansion,
then advertised complete. Generated canonical prefixes at that uncertainty
boundary now refuse atomically. Required semantic payload provenance and the
already reproduced independent-root/core-cache ownership failure belong to
the common-contract owner. Exact repro and acceptance are recorded in
`UPSTREAM-UNUSED-ROUNDING-203-FACT-REQUEST.md`; do not repeat the unchanged
legacy failure. Do not silently replace whole macro support with permanent
refusal or close the target on these nine tests.

The owner's subsequent independent-root diagnosis narrows the earlier
ownership symptom to original-float reader grammar. Both cache-off probes
still fail, and native compilation succeeds; both readers reject accepted
`1E` because they demand at least one exponent digit. The existing fixture
also has `1D+`. The rule already normalizes these accepted spellings to zero.
This requires the owner to align the two shared readers, not a cache rewrite
or compiler behavior change. Receipt hashes and focused acceptance are now
recorded in the fact-request note above. No unchanged failure was rerun here.

Rule inputs are stable for owner read-only acceptance and the next combined
snapshot. No further private rebuild or unrelated broad test is queued here.
The latest owner .222 inventory records 627 open targets. This batch closes
none; .203 remains partial until those compiler/common ownership prerequisites
are implemented and the complete target is qualified on the coherent pair.

### Owner reader correction: retained model now accepted

After the owner changed the shared native and independent reader grammar, this
worker validated the retained original failing model once without regeneration.
The corrected independent reader accepts 23,935 rows and all physical source
identities; expression 50 retains `1E`. The model hash is unchanged:
`A45955B35A04DC3E6869DB643CF36602622AA6FE90339F7E4A2F28D33DE4B974`.
Exact corrected reader hashes are in the fact-request note. This is reader
proof only, not compiled linter, installed smoke or native Linux execution.

A current hash comparison of all 446 BUILD04 source pins covers 8,268,393
bytes and finds two subsequent changes: `src/fb_linter.bas` and
`src/fb_linter_semantic_numeric_receipts.bi`. The private executable still
matches BUILD04. Treat its prior qualification as evidence for that older
compiled snapshot, not the current combined source. The previously matching
41-pin observation predates the owner's independent-reader update. Owner
combined qualification must refresh affected acceptance after the coherent
build; unchanged consumer evidence need not be repeated.

Reserved rounding inputs remain unchanged. No private rebuild, source edit,
installed replacement, model regeneration or unchanged failed test was done.

### .223 compiled grammar and retained-rule selected checks

The owner's combined BUILD01 completed with native exit zero, a qualified
source read and zero source drift. The actual candidate matches SHA256
`23EE4CDEA50C352BD74A3FE405AB9480C0F963ACF0011D5A4DEEBBFFBF27510A`.
The selected-check receipt SHA256 is
`9BED62C73411583C1B473988E4B166BC755D89CBA139841D27B94C1B9CDB7121`.
This worker matched all nine saved raw logs to recorded ordered sites and
operational-error summaries without running a test: Putenv 18, grouping 29,
omitted exponents 6; all six malformed float models retain zero findings and
two operational errors. The selected receipt stays unchanged across review.

This provides compiled-reader grammar proof. It does not replace the owner's
remaining root-boundary, rounding, ordered-default or installed qualification.
Shared input freeze is still active, and this note is outside its pinned inputs.
No frozen input or installed tool was modified. The macro payload target stays
partial; the latest recorded inventory remains 627 open.

### .223 complete affected rounding qualification

The owner refreshed the rounding controller against the coherent combined
candidate: all nine cases and 19 sites pass, with exact ordered worker parity,
Linux compiler facts and five atomic-refusal controls. All 41 current receipt
pins match. The legacy boundary controller finishes with native exit zero,
30 cases and nine accepted native frontends; independent-root deduplication
now explicitly passes. All four controller log pins match, with no input drift.
Exact receipt hashes are recorded in the fact-request note.

The reader-grammar/root-boundary prerequisites are now resolved on .223.
Only original macro numeric payload provenance remains a rule-completeness
prerequisite; do not close Clippy unused_rounding on conservative refusal.
Owner release steps still include the ordered default gate and installed
promotion. No test was repeated by this worker, no frozen input was written,
and this evidence does not claim native Linux execution. Latest count: 627 open.

<!-- end of UPSTREAM-EASY-THROUGHPUT-HANDOFF.md -->
