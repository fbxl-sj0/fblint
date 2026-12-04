# Integration progress, 2026-10-30

This is a working checkpoint, not release or installation acceptance.

The installed C:/fblint/fb_linter.exe remains SHA-256
5C5C1AF1FCC4A7A0384142C8C25CA5ECC90EF335E806B81A2C49F0CF5F2400FA.
The latest qualified private linter candidate is
C:/Users/admin/.codex/staging/fblint-bool-20261031/fb_linter-boolean-canary-v5.exe,
SHA-256 7CBAD5B443712565B407B5FBB358092F3C9AE34DC99B6077257824CB25A072AA.
Its 13 shared-source changes and rollback preimages are recorded in
C:/Users/admin/.codex/staging/fblint-bool-adoption-20261031. The source
equivalence proof is in the candidate directory's ADOPTION-SOURCE-EQUIVALENCE.json.

The preceding suspicious-comparison candidate is
E:/fblint-suspicious-handoff-20261030/fb_linter-suspicious-canary.exe,
SHA-256 95B5E5061ED6F858F8F8838B8056A7338A16FDF0820123928A73475EB0C9AA5F.
Its 11 shared-source preimages and journal are in
E:/fblint-suspicious-adoption-20261030.

The preceding string-comparison candidate is
E:/fblint-string-handoff-20261030/fb_linter-string-canary-v2.exe,
SHA-256 D4034B2D2E72EDCF2C349021E106C6364E2F28D1321682D65D064E2CBE565B81.
Its 12 source preimages and journal are in
E:/fblint-string-adoption-20261030.

The preceding index and math candidate is
E:/fblint-next-handoffs-20261030/fb_linter-next-canary.exe,
SHA-256 11ABB40C97B0D382E2DB278D2D7317C914AE2F57C9DC0D2143BB92CC25E76D54.
Its 13 adopted file preimages and journal are in
E:/fblint-index-math-adoption-20261030.

Canonical source also includes earlier reconciled recursion, documentation,
translation ordering, process, subscript and floating-point handoffs. Their
preimages and journal are in E:/fblint-combined-adoption-20261030. The
generated registry matches 388 checks; the diagnostic catalogue has 842 IDs.
Neither count establishes completion of an upstream audit mapping.

The index and math candidate passed both 103-case handoff matrices, 15 raw-memory,
14 recursion, 10 assertion replay, 15 subscript, 12 container and four
subscript-option controls. The index rule passed eight models with 120 sites,
23 refusal controls, three storage models and three CLI controls. The math
rule passed six models with 94 sites, 18 surface cases, precision witnesses,
older-model neighboring checks, and its full-model and explanation controls.
The floating rules passed 28 controls against the current private compiler
overlay. Receipts are under E:/fblint-next-handoffs-20261030.

The schema-27 reader passed 468 cases after the numeric-conversion repair.
The original unmodified assertion suite still has two cases expecting a
required-semantic error where optional --show-semantic reports unavailable.
A 38-case adapted private run passed on an earlier binary; it is not an
unmodified-suite pass on the latest binary.

A private Win64 runtime built from the current runtime inputs is at
E:/fblint-current-runtime-20261030. Its archive contains 521 members, defines
the required core string symbol and has SHA-256
64EDF2FD194DDD33BB571EE1A9DE0CCAC1CE32C398CCDAD3823ECD63515690D4.
All 222 Make-selected compiler units compiled into a private object set.
The first link against the stale Make-selected runtime failed. A later private
compiler overlay linked using the rebuilt runtime and a refreshed C-backend
object. Its source and runtime inputs passed post-link verification, and its
focused linter pair passed the floating, index and math cases. The executable
is E:/fblint-compiler-backend-refresh-20261030/fbc-current-overlay.exe,
SHA-256 6920FB2D93DA8CCC27542225F40451DCE7D7F12B273CE70ABF38772805ED6C0B.
It contains private semantic overlays and is not installed or fully qualified.

A neighboring C-backend chat is actively modifying the compiler checkout.
The 222-object build remains evidence for its recorded snapshot; source drift
and the incremental refresh are separately recorded. Recheck source and
ownership before release qualification or compiler source adoption.

An earlier guarded linter scan was stopped after its engine-registry defect
was discovered. A second was stopped during its first root when additional
unwired handoffs were identified. Its partial output and reason are in
E:/fblint-compiler-final-qualification-20261030/RUN.json. Neither run is
whole-tree qualification. Current Make selected 222 compiler roots. An
earlier TurboTrek diagnostic stopped at its memory guard and is not accepted.

The string-comparison linter handoff is adopted in shared source. Its tested private linter is
E:/fblint-string-handoff-20261030/fb_linter-string-canary-v2.exe,
SHA-256 D4034B2D2E72EDCF2C349021E106C6364E2F28D1321682D65D064E2CBE565B81.
A datatype-table repair and a bounded unknown-native-type fallback restored
the 12 original sites against the earlier compiler overlay. The complete
three-target string suite passed 111 sites, 12,800 runtime comparisons and
12 canaries, and the refusal and publication suite passed 22 cases.

The configured user-defined-type control exposed a missing producer hook.
The compiler's contract exporter was already present in the private overlay;
the historical parser hook was reconciled against the pinned current parser,
with an explicit include required by the current header layout. The unit
compiled and linted cleanly. The resulting private compiler is
E:/fblint-compiler-string-contract-v2-20261030/fbc-string-contract.exe,
SHA-256 193BA3E2BD99F3A9D4B42F689318A6E04CFAC1BB5BB29284F9759ACD2782D813.
It passed the four expected user-defined-type findings and three public
settings, explanation and configuration controls. The 222-object link retains
the previously recorded C-backend object because that actively owned source
has changed again; it is not a build of the latest complete checkout.
The new pair also passed the full three-target replay: 111 sites, 12,800
runtime comparisons, 12 canaries and 22 malformed-model controls. Both
103-case integration matrices and the raw-memory, recursion, assertion,
subscript and container replays passed. The 12 adopted source preimages and
journal are in E:/fblint-string-adoption-20261030; 747 tested-source pins
match, and strict local lint of all eight changed FreeBASIC files is clean.
The compiler parser hook remains private; its source and runtime pair are not
installed. The earlier failed CLI producer and harness receipts remain
in E:/fblint-string-handoff-20261030.

The suspicious-string-comparison handoff is adopted from
E:/fblint-suspicious-handoff-20261030. Its registry has 390 checks and its
guarded native build produced SHA-256
95B5E5061ED6F858F8F8838B8056A7338A16FDF0820123928A73475EB0C9AA5F.
The original probe passed 21 sites on each of Win64, Win32 and Linux;
six option checks, four CLI checks, 141 profile sites, runtime comparisons,
wide-character ABI controls, 20 malformed-model controls and the 111-site
parent string replay passed. The parent configured user-defined-type checks
passed on three targets, and the floating, index and math model replays passed.
Strict local lint of seven changed files and the provider is clean. Both
103-case prior-rule matrices passed. The executable is not installed.

The implicit-Boolean-conversion handoff, completed empty-output worker and
numeric datatype-reader repair are adopted from
C:/Users/admin/.codex/staging/fblint-bool-20261031. The Boolean rule passed
11 native and option cases, 17 CLI/protocol cases and 16 damaged-model cases.
The completed empty-output rule passed 17 annotated sites on each of Win64,
Win32 and Linux with both old and new compiler datatype layouts, plus five
damaged-model refusals and a no-rewrite control. The numeric review passed 54
cross-target, encoding, refusal and native checks; 17 further controls passed
with each compiler datatype layout. Both inherited 103-case matrices and
the parent string and numeric replays passed. Nine changed FreeBASIC files
passed strict local lint. The final native binary differs from the fully
qualified predecessor only in the corrected FBL-IO-019 explanation; its
eight final smoke checks passed. The executable is not installed.

The tested compiler overlays have also been gathered privately at
C:/Users/admin/.codex/staging/fbc-semantic-reconcile-20261031. The snapshot
contains 10 changed compiler files and 16 additional headers, all checked
against the original pinned shared inputs. All nine changed translation units
compiled against current headers, and the current C-backend unit compiled
separately. A guarded 222-object link against the rebuilt runtime produced
fbc-reconciled.exe, SHA-256
CA8B5B301F4B1CFB7405CEF497F3A7E258D8F462FED30A1B47B74637A79E7DE9,
with no source or input drift at link time. The active C-emitter chat has
since changed its backend source again, so this link is a tested snapshot and
must be refreshed after that batch. Its floating, index, math,
three-target string and configured user-defined-type pair controls passed,
including 28 floating refusal and macro controls. All 26 reconciled compiler
files passed strict local lint. A Win64 program built and ran using this
compiler and the newly built runtime, with the runtime path verified in the
build log. The overlay has not been adopted to the shared compiler tree,
and the executable is not installed.

The authoritative inventory still has 440 outstanding items (259 partial and
181 deferred). No item is closed by this checkpoint. Installation remains
pending the remaining handoffs, current compiler integration, and the
applicable real-source gates.

## IIf and unsigned subtraction integration, 2026-10-31

FBL-BOOL-045 and FBL-NUM-060 are adopted in shared source. The candidate
binary SHA-256 is 934BA0BFBF5F829A1E7B54ABB8A8D6F1A1CC319F71E9D88F6695F138EEA59B54.
The IIf checks passed six target/model-format controls and five malformed
model refusals. The subtraction checks passed 15 models with 90 expected
sites and 18 refusal controls. Both rules passed no-fix checks; the prior
parent smoke passed eight checks; the style profile had no operational
errors. Both earlier handoff matrices passed 103 of 103 cases, and nine
changed FreeBASIC source files passed strict local lint.

A promoted-byte return needed the compiler's synthetic numeric conversion
link before matching the written subtraction. The failed earlier matrix and
the complete repair evidence are preserved in
C:/Users/admin/.codex/staging/fblint-iif-20261031/.
The adoption journal there records 11 before-images and verifies 732 compiled
source inputs against the tested candidate. The policy's existing rule order
was preserved after proving its generated registry was byte-identical.

The candidate is not installed. Remaining handoffs, current compiler
reconciliation, and full real-source qualification still precede promotion.

## Compiler sidecar validation, 2026-10-31

The first full independent sidecar run was stopped after declaration-test
failures. One failure used an installed toolchain prefix without the Win64
linker script; the same native guard test passed with the privately rebuilt
runtime prefix. Another exposed a stale independent call-ABI validator: the
C backend emits the readonly-implementation kind, but the validator did not
accept it. A private validator now checks the producer's pointee qualifier,
formal mode, subtype and C backend constraints. The declaration fixture and
two ABI emission tests pass, and five deliberately corrupted readonly records
are rejected. These private validator changes are not yet adopted.

The collection-emptiness and decimal-floating-literal handoffs are staged in
C:/Users/admin/.codex/staging/fblint-collection-decimal-20261031/. Their
393-check registry and native candidate compile pass. Decimal passed eight
models and 56 sites, 24 refusal/option controls and four CLI controls.
Collection passes the old and current datatype layouts for overloaded Len,
and an exact 128-bit predecessor plus corrupted-model check. Its full matrix
is incomplete: a by-reference count accessor at reference-count.bas:33 has
no compiler-emitted expression-to-call link after the call is retained as a
standalone effect, so the current consumer cannot safely associate it. The
older worker producer retains that link and reports the case. Four private
compiler hook units and a native compile/run smoke pass, but the collection
rule and compiler overlay are not adopted or installed.

<!-- end of INTEGRATION-20261030-PROGRESS.md -->

The collection qualification also encountered a Win32 128-bit comparison fixture rejected with compiler error 181. The original reconciled snapshot and later collection overlay both reject it; the older worker compiler emits the model. The cause remains open. Evidence: C:/Users/admin/.codex/staging/fblint-collection-decimal-20261031/collection-controls-v7/WIN32-WIDE-BOUNDARY.json.

A separate collection run excluding reference-count and the original Win32 wide fixture passed 30 models, 52 analyses and 117 expected sites. An adjusted Win32 fixture that changes only the unrelated Empty method body compiled and found all five expected wide comparisons. A private compiler experiment emits a deduplicated byref-result-binding relationship before optimization; it has not yet been independently validated or adopted. Evidence: C:/Users/admin/.codex/staging/fblint-collection-decimal-20261031/collection-controls-v8/COLLECTION-EMPTY-RULE-EXCLUDING-REFERENCE-AND-WIN32-WIDE.json and C:/Users/admin/.codex/staging/fbc-semantic-reconcile-20261031/collection-overlay/pending/.

The combined private linter candidate now has 394 dispatched checks and includes the staged PP-001 migration; native build SHA-256 2DC6E2EA98CB213A62240B7522B30D17907BF7C2E60A009290C11C55BA520945. A private compiler snapshot refreshed the concurrent unary and C-backend sources, SHA-256 ECE55BBD2C90DCE9E2811E6F0BD613B424EA368837DEED8E8F23729E047ECE73, and passed a native runtime smoke test. The reference-returning accessor now reports its expected site with zero operational errors. Full collection and macro matrices are running; neither candidate has been installed. New byref-result-binding facts exclude negative macro reference sentinels; remapping those sentinels remains unqualified.

The shared linter source now contains the four staged rule handoffs, including ABI-aware grouping and guarded BYREF source-use handling. Twelve source files and RULES.md were adopted with exact preimages in C:/Users/admin/.codex/staging/fblint-collection-decimal-20261031/byref-consumer-v5/adoption-v5/ADOPTION.json. The shared 732-file source graph parses with no input drift. The independently staged linter candidate is SHA-256 75D9250719293177CEC84E92ABF1183E82C8A1DC9B32053C7AD35F5767C1F133; it is not installed. The independent sidecar suite ran 527 tests: 520 passed, 7 skipped. The current private compiler snapshot includes legacy-byte coordinate handling with preserved caching; the active C backend chat has since changed ir-hlc.bas, so the private compiler is no longer a current-tree build. No release or whole-tree acceptance is claimed.

One Make-selected compiler root, ast/ast-gosub.bas, completed an all-engine semantic smoke on the private pair in 403 seconds: one semantic acceptance, 113 warnings and zero operational errors. Evidence is in C:/Users/admin/.codex/staging/fblint-compiler-root-smoke-20261031/RUN.json. This does not qualify the other 221 roots or the current C backend.


## 2026-10-31: magic comparison integration

The FBL-NUM-009 semantic consumer is adopted in the shared linter source. It
handles configured numeric and string comparison literals and macro literal
origins. The source catalog now has 396 checks. Its eight source changes and
three documentation/catalog updates have exact preimages and postimage hashes
in C:/Users/admin/.codex/staging/fblint-collection-decimal-20261031/magic-consumer-v2/adoption/ADOPTION.json.
The 732-file shared source graph parsed with zero source drift.

The private v2 linter was built with SHA256
53FBBFB65E3F7E469F350E0737D0FE1BD1CA368C25284AC421FC876F0CAD9B92.
With private compiler v6, the 17 baseline cases, numeric domains, Unicode,
macro cases, 25 corruption/option controls, two compiler emission comparisons,
and scope controls passed. A scope test initially lacked its generated controls
model; the failed run is retained and the correctly ordered retry passed.
The older type-number assumption for Single was replaced with the producer's
primitive-type name, and strict lint on that change reported no findings.

An independent reader initially rejected an included macro definition because
its staged copy lacked the original literal-source ownership rule. The rule was
merged into the private reader: seven models and four malformed-origin controls
passed, as did the existing legacy-byte and BYREF-provenance regression tests.
Reader plan: C:/Users/admin/.codex/staging/fbc-semantic-reconcile-20261031/collection-overlay/pending/sidecar-byref-magic/READER-ADOPTION-PLAN.json.

The compiler integration plan now covers 33 staged files with zero detected
before-image drift, but the compiler v6 snapshot does not contain all later C
backend work. The separate compiler task is still rebuilding and changing the
shared compiler. No shared compiler files or installed executables were changed
in this batch. The installed .242 linter, the other 221 Make-selected roots, and
current TurboTrek semantic qualification remain outstanding.


## 2026-10-31: TurboTrek termination receipt

An all-engine smoke of tools/generate_open_data_maps.bas accepted its semantic
model but returned 39 operational errors at call node 3170. The retained model
showed that the producer correctly emitted root-flow-stop=runtime-end and a
procedure-exit edge for END, while the linter inferred a fallthrough solely
from the next source block. The first attempted fix build accidentally loaded
the shared include instead of the staged file; that result is not qualification.

The corrected private candidate verifies both the runtime-end marker and the
selected fb_End runtime symbol. A direct END fixture and two malformed-marker
controls passed. The same TurboTrek model then passed a selected flow rule and
an all-engine rerun with zero errors, 23 warnings, one semantic acceptance,
and zero operational errors. The one-file linter fix is adopted with its
preimage at C:/Users/admin/.codex/staging/fblint-collection-decimal-20261031/flow-stop-consumer-v2/adoption/ADOPTION.json.
Strict lint reported no findings.

A separate fixture with root-flow-stop=known-no-return still exposes the
same next-block assumption. It remains open and is not covered by the narrow
runtime-end fix. The TurboTrek result covers one tool source only, not the full
project. The installed binary and shared compiler remain unchanged.


## 2026-10-31: other terminating roots

The related known-no-return and return-value cases are now handled in the
shared linter source. The private candidate uses the producer's module-local
named no-return flag definition, validates the advertised transfer capability,
and checks the selected procedure or result-load fact before accepting a
procedure-exit edge. It does not assume a fixed compiler status-bit number.

Direct END, known-no-return and return-value fixtures passed. Corrupted
no-return flag, symbol and capability cases were refused, as was a corrupted
result-load. Strict lint reported no findings. The private candidate SHA256 is
63AE777100D49DD4736BC6C4806CAD3617FC254C810B26981015565FC31E9345.
The adoption receipt and preimage are in
C:/Users/admin/.codex/staging/fblint-collection-decimal-20261031/flow-stop-consumer-v3/adoption/ADOPTION.json.

The TurboTrek all-engine rerun in the prior section used the immediately
preceding candidate, so that exact result does not qualify this newer binary
for the full project. The focused tests do not qualify other compiler roots.
The other compiler chat continues modifying and building its backend; the
private semantic compiler remains older than those changes. No executable was
installed.


## 2026-11-01: ignored-parameter documentation reconciliation

The canonical upstream inventory currently contains 259 partial and 181
deferred entries, for 440 open entries. The installed linter identifies its
ruleset as 2026.10.280, SHA256
5C5C1AF1FCC4A7A0384142C8C25CA5ECC90EF335E806B81A2C49F0CF5F2400FA.
A previous note calling this binary .242 was incorrect.

The FBL-DOC-029/030 worker implementation was already present in shared
source, but the private v6 compiler advertised accepted block comment spans
without emitting their closure count. The worker compiler passed the original
14 configurations and 408 expected findings with the integrated linter. The
missing lexer block-comment hook and exporter were reconciled privately with
the later macro changes. A second issue caused live selected documentation rules
025/028/029/030 not to request identifier type hints. The linter fix is adopted
with a pinned preimage:
C:/Users/admin/.codex/staging/fblint-collection-decimal-20261031/doc-hints-consumer-v1/adoption/ADOPTION.json.

The private candidate linter SHA256 is
6FC380AE482F4FD7708CE733FBD5D8059469BD83E54C51E1918BF20989B483CF.
Live captures for rules 025/028/029/030 produced 19/13/17/13 findings with no
operational errors. Against the first reconciled compiler, all 36 malformed
model, option and freshness controls and all 15 scope checks passed. Against
the later reconciled compiler, the 14-configuration matrix again produced all
408 expected findings, and the magic macro regression passed 4 cases/51 sites.
Four changed BASIC files linted with zero errors, warnings and info.

Two planned compiler files had changed since the original source pin. Exact
historical bases were recovered from Git and both were reconciled privately,
preserving the new pragma capability and the symbol ABI change. The first
private link omitted the current pragma parser and failed its pragma regression.
The corrected candidate includes it and passed three targeted pragma tests,
including malformed-action refusal. Compiler candidate SHA256:
F84EAC3562D91FDE4F2BBE2E8FA21840EFA0BFE8D00A98D9B0798933DE1865F7.
The 35-file reconciled adoption plan currently has no before-image drift:
C:/Users/admin/.codex/staging/fbc-semantic-reconcile-20261031/collection-overlay/latest-snapshot/block-comments-v1/reconcile/COMPILER-ADOPTION-PLAN-RECONCILED.json.

These are private-pair qualification results. The other compiler task remains
active, and this candidate still contains an earlier snapshot of its C backend.
No shared compiler source or installed executable was changed. W9019 remains
deferred in the official inventory pending shared-pair qualification; W9020's
old not-applicable rationale also needs reconsideration when the change is
accepted. No upstream inventory closure or installed promotion is claimed.


## 2026-11-01: return and parameter documentation qualification

The return-documentation worker's FBL-DOC-026/027 implementation is already
composed into the shared linter source. Against private compiler
F84EAC3562D91FDE4F2BBE2E8FA21840EFA0BFE8D00A98D9B0798933DE1865F7
and private linter
6FC380AE482F4FD7708CE733FBD5D8059469BD83E54C51E1918BF20989B483CF,
its 14-configuration matrix produced 285 expected findings. A live automatic
capture accepted its model and produced 21 findings with zero operational
errors. Twenty-four malformed-model controls, 11 scope cases, three typing
cases, and the sealed 24-case parser probe passed. The parser probe initially
could not start because the isolated harness omitted its executable; the
failure log remains, and the copied probe's parser source matched the shared
source byte-for-byte before the successful retry. Evidence:
C:/Users/admin/.codex/staging/fblint-return-doc-integration-20261101.

The related FBL-DOC-022/023/024 matrix passed 13 configurations with 273
expected findings, and preserved 204 observations across the 13 configurations
of FBL-DOC-021. Live automatic capture of all four accepted the model and
produced 21 findings without operational errors. Forty-five malformed-input
controls and five scope cases passed. The first matrix run reached its parent
parity check but used a stale relative path in the copied harness; the
corrected rerun passed. Evidence:
C:/Users/admin/.codex/staging/fblint-parameter-doc-integration-20261101.

These receipts qualify the private pair and preserve the existing worker
packets. They do not establish current shared-compiler or installed-pair
acceptance. The active C emitter task continues changing compiler code, so the
35-file compiler integration remains staged. No upstream inventory disposition
or installed binary was changed in this batch.


## 2026-11-01: translation lookup ordering qualification

The worker's FBL-STR-040/041 rules were already composed into shared linter
source. Against the private compiler F84EAC3562D91FDE4F2BBE2E8FA21840EFA0BFE8D00A98D9B0798933DE1865F7
and private linter 6FC380AE482F4FD7708CE733FBD5D8059469BD83E54C51E1918BF20989B483CF,
the 13-configuration matrix produced 473 expected observations. Live automatic
capture produced 36 findings with one accepted model and zero operational errors.
Twenty-one malformed-model and policy controls and 12 source-scope cases passed.

The Linux/x86 raw BYVAL carrier check passed four calls and two findings.
Its first attempt lacked the model in the isolated test directory; the failure
log is retained, and the retry exported the required model first. Evidence:
C:/Users/admin/.codex/staging/fblint-translation-integration-20261101.

The current upstream inventory still marks Ruff INT001 and INT002 deferred.
Private-pair qualification alone does not establish shared-compiler or installed
acceptance; no inventory credit was awarded. The shared compiler task remains
active, and the source reconciliation plan is still staged.


## 2026-11-01: discarded process result qualification

The FBL-ERR-020 worker rule is already registered in shared linter source.
Against private compiler F84EAC3562D91FDE4F2BBE2E8FA21840EFA0BFE8D00A98D9B0798933DE1865F7
and private linter 6FC380AE482F4FD7708CE733FBD5D8059469BD83E54C51E1918BF20989B483CF,
the 13-configuration matrix passed with 642 expected observations. No process
fixture was executed. Live automatic capture accepted one model and produced
52 findings with zero operational errors.

Twenty malformed-model and policy controls, 12 scope cases, the native symbol
binding probe, and four missing-evidence guards passed. Evidence and exact tool
hashes are retained under:
C:/Users/admin/.codex/staging/fblint-process-integration-20261101.

These receipts qualify this private pair, not the current shared compiler or
installed pair. The upstream Ruff PLW1510 and Pylint W1510 inventory dispositions
remain unchanged until shared integration and release qualification.


## 2026-11-01: process-path source coordinate investigation

The FBL-SEC-002 process-path handoff failed its current-pair first fixture:
the sealed expectation and observed result both contain 67 sites on the same
lines, but many call columns are 1 rather than the original column 10. The
same linter candidate reports the sealed columns when fed the worker's original
compiler model. The reconciled producer instead exports the selected fb_Exec
node with a void dtype while its original expression and selected runtime
declaration retain the Long return type. The shared call index consequently
rejects that source-expression association and falls back to the statement start.

A private fix checks the selected fb_Exec runtime declaration and its matching
original return type before accepting the lowered void-node association.
The staged source parse and strict lint pass, but this fix has not been built
or qualified. It is under:
C:/Users/admin/.codex/staging/fblint-collection-decimal-20261031/exec-source-consumer-v1.
The guarded native build was launched as exec session 38736 and is waiting for
its original 7 GiB free-memory admission threshold. Poll that same session and
inspect NATIVE-BUILD.json before starting another build. Do not lower the guard.
The failure and worker-model comparison are under:
C:/Users/admin/.codex/staging/fblint-process-path-integration-20261101.
No shared source, compiler or installed executable was changed for this fix.


## 2026-11-01: lowered call coordinate scope

The process-path discrepancy is broader than fb_Exec. The retained Win64
model has 65 misplaced finding sites, including imported exec, spawn, and
Windows process-creation calls. Each site has an original call expression
linked to the selected call node; the node's lowered dtype is zero, while the
original expression and selected procedure independently agree on the nonzero
return dtype. Site-level evidence:
C:/Users/admin/.codex/staging/fblint-process-path-integration-20261101/LOWERED-RETURN-EVIDENCE.json.

The earlier waiting guard, session 38736, was stopped before it launched a
compiler. The private fix was broadened from an fb_Exec-only check to require
the original expression and selected procedure return types to match, while
retaining the existing source-expression and selected-symbol checks. The revised
source parse and strict lint passed. The new guarded build is session 42025,
and NATIVE-BUILD.json is its authoritative status. It is still waiting for the
unchanged 7 GiB memory admission threshold; no compiled result or rule
acceptance is claimed. No shared source or installed executable changed.


## 2026-11-01: lowered call isolated probe

The exact staged SemanticCallObservedReturn function was copied into a small
standalone FreeBASIC harness with stubbed schema access. Ten cases passed,
covering matching lowered numeric return types, missing or non-procedure
symbols, mismatched types, unchanged direct matches, and the existing WString
ABI path with rejection controls. The harness is not a real model or complete
linter test. Its strict lint result was zero errors and 12 warnings; the
diagnostics belong to this private fixture, not the staged production source.
Evidence:
C:/Users/admin/.codex/staging/fblint-process-path-integration-20261101/LOWERED-RETURN-PROBE-v2.json.

The full native build remains guarded in session 42025, waiting for 7 GiB of
available physical memory. The probe does not replace its build, negative-model
tests, exact process-path matrix, or shared-pair qualification.


## 2026-11-01: selected return subtype guard

Review identified that matching dtype alone was insufficient for calls that
return user-defined types. The private lowered-call source-link fix now also
requires the selected procedure's subtype identity to equal the original
expression's subtype. The 65 observed process-path sites all satisfy that
additional relation in the retained model:
C:/Users/admin/.codex/staging/fblint-process-path-integration-20261101/LOWERED-RETURN-EVIDENCE-v2.json.

The waiting build in session 42025 was stopped before compilation so the source
and pins could be changed. The revised source parse and production-file strict
lint passed. The exact copied function passed 12 isolated stub-schema cases,
including matching and mismatched subtype controls; its private fixture had
zero lint errors and 13 warnings. Receipt:
C:/Users/admin/.codex/staging/fblint-process-path-integration-20261101/LOWERED-RETURN-PROBE-v3.json.
Earlier probe receipts are marked superseded because their private fixture and
image paths were reused.

Guarded native build session 60328 now owns the revised source and still uses
the same 7 GiB free-memory admission requirement. Check this session and its
NATIVE-BUILD.json before doing any further build; the isolated probe does not
qualify the full candidate or authorize installation.


## 2026-11-01: source-link ownership check

The independent reader accepted the retained process model and verified all
65 affected source-call links, return types, subtypes and coordinates:
C:/Users/admin/.codex/staging/fblint-process-path-integration-20261101/INDEPENDENT-LINKS.json.
A redirected existing-expression link was not rejected by that reader; a
dangling node was rejected. With the older compiler model, the existing
linter fell back to the statement start for a cross-statement redirection
without reporting an operational error. This is a limitation, not a passed
atomic-refusal test.

The waiting build in session 60328 was stopped before compilation. The staged
lowered-return fix now additionally requires nonempty, equal statement owners
for the node and source expression before using that source location.
The revised parse and production strict lint passed. Fourteen isolated
stub-schema controls passed, including mismatched and missing ownership.
The private fixture linted with zero errors and 16 warnings:
C:/Users/admin/.codex/staging/fblint-process-path-integration-20261101/LOWERED-RETURN-PROBE-v4.json.
Earlier probe receipts are marked superseded because the fixture and image
paths were reused.

Build guard session 17547 owns the revised pinned inputs and retains the same
7 GiB admission threshold. Poll that session and NATIVE-BUILD.json; no full
candidate, corrupted-model qualification, shared-source adoption, inventory
credit or installation is claimed.


## 2026-11-01: retained-model call vectors

The exact staged SemanticCallObservedReturn function was compiled into a small
stub-schema probe using values extracted from the 65 affected retained-model
call relationships. All 65 positive type/subtype/owner checks and 195 altered
owner/type/subtype refusals passed. The test verifies the function with
model-derived values, not the full linter model loader or real candidate
execution. The generated fixture has zero lint errors and 16 warnings.
Source, model, fixture and executable hashes are in:
C:/Users/admin/.codex/staging/fblint-process-path-integration-20261101/MODEL-VECTOR-PROBE.json.

Full native build session 17547 was polled and remains live behind its original
7 GiB free-memory admission guard. No shared-source adoption, inventory credit,
or installation is claimed.


## 2026-11-01: W9020 inventory correction

Pylint W9020 was marked not applicable on the premise that no native
structured parameter-type comment policy exists. The FBL-DOC-030 source and
its ignored-parameter documentation handoff establish that such a policy is
implemented, and the private combined-pair matrix passed. The rule has not
yet passed shared-pair acceptance or installation.

The official W9020 disposition was corrected from not applicable to deferred
without awarding coverage credit. Validation confirms that this is the only
changed inventory row and all 3,102 entries remain. Current counts are 528
mapped, 259 partial, 182 deferred, and 2,133 not applicable; partial plus
deferred is 441. Exact preimage, postimage hashes and evidence are retained at:
C:/Users/admin/.codex/staging/fblint-inventory-reconciliation-20261101/W9020-RECONCILIATION.json.
The increase from 440 records previously omitted pending work; it is not a
newly implemented or closed rule.


## 2026-11-01: independent lowered-call ownership validation

A private independent reader change now rejects a lowered void CALL's
source-expression link when the selected procedure and original expression
agree on nonzero return type/subtype but the expression belongs to a different
statement. Four retained valid models passed. A cross-statement redirect and
a dangling-node link were both rejected. The exact regression script and
receipt are at:
C:/Users/admin/.codex/staging/fbc-semantic-reconcile-20261031/collection-overlay/pending/sidecar-byref-call-owner/reconcile/qualify_lowered_owner.py.

The shared sidecar.py and test_sidecar.py had changed since the prior adoption
plan. Both were merged privately from their exact historical Git bases with no
merge conflicts. The merged reader passed the four-model/two-refusal check plus
the prior legacy-byte, BYREF-provenance and three pragma-history tests. The
five-file reconciled reader plan has no current before-image drift:
C:/Users/admin/.codex/staging/fbc-semantic-reconcile-20261031/collection-overlay/pending/sidecar-byref-call-owner/reconcile/READER-ADOPTION-PLAN.json.
No shared test or compiler source has been changed by this reader work.

The separate full linter build guard remains live in session 17547. It has not
been restarted and retains the 7 GiB physical-memory admission threshold.


## 2026-11-01: tagged union and registry reconciliation

The tagged-union member-count worker packet FBL-UDT-003 was not present in
shared source. Its older patch overlaps newer files, so it was reconciled into
a private overlay rather than applied directly. The private composition includes
its explicit analyzer, configuration options, semantic retention, dispatch,
engine policy and generated rule/check catalogs. The current generators agree
on 397 checks and 850 rule IDs, and the selected 733-file source graph parses
without drift. The new provider passed strict lint with no findings.

During composition, the shared engine-policy JSON was found to lack the
already-adopted FBL-NUM-009 model requirement. The exact missing entry was
added with a preserved preimage; the shared check registry generator now
passes without writing generated files:
C:/Users/admin/.codex/staging/fblint-magic-policy-reconciliation-20261101/ADOPTION.json.

To avoid two full builds, the previous waiting process 17547 was stopped before
compilation and the tagged-union overlay was combined with the pending
call-location fix. Guarded native build session 52746 owns the combined pinned
source and retains the 7 GiB free-memory admission requirement. Poll that
session and NATIVE-BUILD.json; do not launch another build. Tagged-union
behavior, call-location repair, combined compiler acceptance and installation
remain unqualified. No tagged-union source has yet been adopted into shared
linter source and no upstream inventory credit was awarded.


## 2026-11-01 tagged-union shared source adoption

The previous build-wait and unadopted-source statements above are superseded.
The guarded combined build completed with unchanged source pins. Qualification
found that newer compiler models encode aggregate types as 22 while the older
worker model encodes them as 20. The rule now compares each value field against
its compiler-provided union symbol's base type and excludes pointer fields.

The rebuilt candidate SHA-256 is
DB457041F12D43266FD52B20120D37BDC44DA741E71F46CCF44B838ADC00242C.
Eight tagged-union cases pass: old and fresh Win64 models, fresh Linux model,
strict mode, disabled count-marker heuristic, custom prefix, nested syntax,
and a union-pointer negative control. The candidate also reports all 67
expected FBL-SEC-002 process-path coordinates on the focused Win64 fixture.
Evidence is in:
C:/Users/admin/.codex/staging/fblint-tagged-union-producer-20261101/TAGGED-UNION-V2-MATRIX.json
C:/Users/admin/.codex/staging/fblint-process-path-integration-20261101/COMBINED-CANDIDATE-PROCESS-COORDINATES.json

FBL-UDT-003 and its options, dispatch, semantic retention, engine policy and
generated catalogs were adopted into shared linter source. Preimages and hashes:
C:/Users/admin/.codex/staging/fblint-tagged-union-integration-20261101/shared-adoption/ADOPTION.json
The shared registry validates 397 checks and 113 analyzer rules, and the rule
catalog validates 850 rule IDs. The separate call-location fix and its
compiler-side reader changes remain staged. The tested binary contains that
staged fix, so it is not identical to the newly composed shared sources.

This is source integration and focused private qualification, not a qualified
shared compiler/linter release. The upstream inventory remains unchanged.


## 2026-11-01 unsafe-functions integration staging

The FBL-API-050 worker packet implements the unsafe-functions policy used by
clang-tidy and its two CERT aliases. Its older patch needed reconciliation with
the current linter. The private overlay is at
C:/Users/admin/.codex/staging/fblint-unsafe-functions-integration-20261101.

The three worker modules, options, configuration, dispatch and semantic retention
were reconciled privately. A 736-source graph parses with all three staged
providers and staged semantic/check catalogs selected; strict lint reports zero
errors and warnings for the modules. Generated checks validate 398 providers
and the rule catalog validates 851 rule IDs. The original sealed worker binary
still matches all 69 independently recorded Annex K fixture coordinates.
See STAGE-RECEIPT.json and SEALED-WORKER-CONTROL.json in the overlay.

No combined candidate has been built from this overlay, fresh compiler-model
compatibility has not yet been tested, and none of these files was adopted
into shared source. Run combined qualification before adoption or inventory
credit. The staged call-location fix remains a separate pending change.


## 2026-11-01 unsafe-functions shared source adoption

The preceding staging-only status is superseded. The guarded candidate build
completed without source drift. Candidate SHA-256:
44B34E86FF6CC2D05FEFBE3A508BB127504CCB8DADD408CE4F1077CAF988D6BA.

Eight focused FBL-API-050 cases pass against the sealed and fresh models:
all 69 original Annex K locations on Win64 and Linux, default and reduced
sets, disabled defaults, native references and custom name matching. The
existing FBL-UDT-003 seven-finding regression also passes on a fresh model.
Evidence is CANDIDATE-MATRIX.json and TAGGED-UNION-REGRESSION.json under
C:/Users/admin/.codex/staging/fblint-unsafe-functions-integration-20261101.

The worker modules, options, semantic retention, dispatch and generated
catalogs were adopted into shared linter source. LLVM policy attribution and
license text are under docs. The current 736-file shared BASIC source graph
matches the candidate's source manifest exactly. The shared check registry
validates 398 checks and the rule catalog validates 851 rule IDs.
Preimages and the exact adoption manifest are in shared-adoption/ADOPTION.json
in the staging directory.

This is focused source integration, not an installed or fully qualified
compiler/linter release. No upstream inventory credit has yet been awarded.


## 2026-11-01 required-header integration staging

Ruff I002's FBL-INC-017 worker packet has been reconciled privately at
C:/Users/admin/.codex/staging/fblint-required-header-integration-20261101.
This is a configured opened-dependency policy: transitive and command-line
includes count. The preexisting required-includes option separately checks
direct source spellings.

An empty new configuration must not require a compiler model, even when the
rule is explicitly selected. The staged registry generator therefore permits
a reviewed nonempty string option condition, validated against LintOptions.
Its output changes only by adding the conditional FBL-INC-017 requirement.
Six generator controls cover a valid option, missing option, non-string field,
non-option name, null and expression injection. The staged 737-source graph
parses, and the authored provider passes strict lint with zero findings.
STAGE-RECEIPT.json and GENERATOR-CONDITION-CONTROLS.json hold the evidence.

A combined native build, fresh-model behavior and configuration/refusal tests
remain necessary before shared adoption. The new generator and rule are private;
the upstream inventory is unchanged.


## 2026-11-01 required-header and mixed read/write adoption

The preceding required-header staging-only status is superseded. One guarded
combined build qualified FBL-INC-017 and the additional FBL-DATA-012 worker
handoff, without source drift. Candidate SHA-256:
35E3C55E8462117C15D7DACCBC6EEBBCF70BC620BC8FE67F70E78D2940F25DDA.

Fresh Win64 models passed required-header controls for direct, transitive,
missing, inactive and empty sources, clear/replacement behavior, configured
default selection, no configuration and missing-model refusal. The combined
candidate matched all eight independently marked mixed read/write locations on
both fresh Win64 and Linux models. An unavailable required fact was refused
without partial findings. The existing unsafe-functions 69-location regression
also passed. The six option-condition generator controls passed.

Both rules, the validated conditional input-requirement support, and generated
catalogs were adopted into shared linter source. The current 738-file BASIC
source graph matches the candidate build manifest. The shared registry validates
400 checks and the rule catalog validates 853 IDs. Rollback preimages and the
adoption manifest are under shared-adoption/ADOPTION.json at
C:/Users/admin/.codex/staging/fblint-required-header-integration-20261101;
the same folder contains BATCH-MATRIX.json, HEADER-STARTUP-CONTROLS.json,
MIXED-REFUSAL-CONTROL.json and UNSAFE-FUNCTIONS-REGRESSION.json.

This is source integration and focused private qualification. The original
broader worker controls and the current shared compiler/linter release remain
to be qualified. No installed executable or inventory row was changed.


## 2026-11-01 required-header inventory clarification and controls

The I002 deferral quoted in the older required-header worker handoff is stale.
The current upstream inventory already maps Ruff I002 to installed FBL-INC-021,
which checks direct active include requests. FBL-INC-017 adds a distinct
opened-dependency policy and must not be counted as another I002 closure.

The newly integrated candidate also passed eight extra FBL-INC-017 controls:
duplicate and multiple required paths, ignore, no-semantic mode, jobs 4, and
atomic refusal of models missing dependency, file or module records. Evidence:
C:/Users/admin/.codex/staging/fblint-required-header-integration-20261101/HEADER-EXTENDED-CONTROLS.json.

As of this check, tagged-union-member-count, unsafe-functions, cert-msc24-c,
cert-msc33-c and mixed_read_write_in_expression remain deferred. No inventory
status is changed by these private compiler/candidate controls.


## 2026-11-01 mixed read/write capability refusals

The current combined candidate was exercised with each of the eight required
mixed-read/write capabilities independently marked unavailable in a fresh
Win64 model. All eight runs produced an operational failure and zero partial
findings. The individual capability results are recorded in
C:/Users/admin/.codex/staging/fblint-required-header-integration-20261101/MIXED-CAPABILITY-REFUSALS.json.
Owned damaged-model scratch was removed after the receipts were written.
This expands focused qualification; it is not shared compiler/release acceptance.


## 2026-11-01 thread-safety packet batch

FBL-THREAD-007 (non-thread-safe C functions) and FBL-THREAD-008
(dispatch_once_t automatic storage) were composed privately at
C:/Users/admin/.codex/staging/fblint-thread-integration-20261101.
The first guarded candidate SHA-256 was
F05C593CBD6E9070E3E77416726D617AD6AB7944B45A4743E8DD68D4D6893ADF.
Its full POSIX/glibc function-list controls passed with 184, 82 and 156
exact locations, and dispatch_once matched all 11 worker locations on fresh
Win64 and Linux models.

The same candidate refused the fresh native-call fixture with
"native security call has no original expression or statement". Two linked
call nodes have lowered datatype zero, while their source-expression and
selected-procedure return types/subtypes match and their statement owners
agree. LOWERED-CALL-FACTS.json records those exact relations. This is the
previously identified native call-location mismatch, not evidence that the
thread rules are fully qualified.

The pending call-location repair has been added to a v2 private source graph,
with its staged include selected and parsing successfully. V2-STAGE.json pins
the current work. A new combined build, rerun of the failing fixture, broader
controls and compiler-side reader coordination are still required before
either thread rule or the call fix is adopted. No inventory row was changed.


## 2026-11-01 thread-safety and lowered-call source adoption

The preceding v2 staging-only status is superseded. The repaired combined
candidate built without source drift; SHA-256:
3B4165DAA2AA53275A1B424A708AEE3C5A2CAFE9F01AF3B069418208887F2AF8.

All eight thread-rule cases match the independently recorded worker locations:
the full any, POSIX and glibc lists; native calls under all three policies;
and dispatch_once declarations on Win64 and Linux. Missing dispatch type
capabilities and an invalid function-set option refuse. A modified
cross-statement source link refuses without partial findings, and the existing
67-location process-path regression passes.

FBL-THREAD-007, FBL-THREAD-008 and the guarded lowered-call identity repair
were adopted into shared linter source along with their generated catalogs and
LLVM attribution. All 741 shared BASIC sources match the candidate build
manifest. The shared check registry validates 402 checks and the rule catalog
validates 855 IDs. CANDIDATE-V2-MATRIX.json, THREAD-REFUSAL-CONTROLS.json,
CROSS-STATEMENT-REFUSAL.json, PROCESS-PATH-REGRESSION.json and rollback preimages
are under C:/Users/admin/.codex/staging/fblint-thread-integration-20261101.

The independent compiler-side reader test changes remain private because the
other compiler task is active. This remains focused qualification, not
installed compiler/linter release acceptance; inventory is unchanged.


## 2026-11-01 Core Foundation analyzer source adoption

FBL-API-047 (CFError outputs), FBL-API-048 (CFArray bounds), and FBL-API-049
(pointer-sized container values) were reconciled and built together. Candidate
SHA-256:
A9BB1E864F54ED014454F6B9D94AED4A8B7801888BC7E98CC6008DFE5E1494B5.

Fresh Darwin models matched the worker's independently marked 5, 10 and 5
finding lines respectively; corresponding Win64 models were quiet. Each rule
refused an unavailable required semantic capability without partial findings.
The existing 67-location process-path regression also passed. Evidence is in
CANDIDATE-MATRIX.json, CAPABILITY-REFUSALS.json and
PROCESS-PATH-REGRESSION.json under
C:/Users/admin/.codex/staging/fblint-cf-integration-20261101.

All three providers, dispatch, semantic retention, engine policy, generated
catalogs and LLVM attribution were adopted into shared linter source. The
744-file shared BASIC graph matches the tested candidate. The shared registry
validates 405 checks and the rule catalog validates 858 IDs. Rollback preimages
and the adoption manifest are in shared-adoption/ADOPTION.json in the same
staging directory. Damaged-model scratch was removed after recording results.

This is focused source qualification, not a claim of full worker-matrix,
Darwin runtime, installed release or shared compiler acceptance. Inventory
dispositions remain unchanged pending the relevant release qualification.


## 2026-11-01 flow-rule qualification and mutex source adoption

A guarded three-rule candidate built without drift; SHA-256:
883AB3867E2468E0E38134B0910742460C9E382ECDCEF8376A7C79C40334D4FD.
FBL-THREAD-009 matched the worker's four expected findings on fresh Win64 and
Linux models and refused unavailable call-binding facts without partial
findings. The mutex provider and its catalog/dispatch/retention hooks were
isolated and adopted into shared source. The isolated source parses and the
shared registry validates 406 checks and 859 rule IDs. Its tested candidate
also includes two other private rules, so the isolated shared graph is not an
exact match for that executable. Rollback preimages are under
C:/Users/admin/.codex/staging/fblint-useless-lock-adoption-20261101/shared-adoption.

FBL-SEC-029 and FBL-LIFE-005 were not adopted: both produced zero findings on
fresh models where their worker oracles expected seven and four. The lifetime
rule does produce four findings with its older model. That model encodes
ImportantGuard as datatype 20; the fresh producer encodes it as 22, while the
shared native-lifetime helper hard-codes 20. This affects more than the new
rule and needs a shared compatibility repair and regression checks. The cause
of the credential-order mismatch still needs investigation.

The batch's private overlay predates the isolated mutex adoption and must be
reconciled before another build. The executable remains uninstalled; no
inventory entry was changed. Evidence is CANDIDATE-MATRIX.json and
LOCK-REFUSAL.json in C:/Users/admin/.codex/staging/fblint-flow-integration-20261101.


## 2026-11-01 significant-drop source adoption and credential investigation

FBL-LIFE-005 now recognizes aggregate values by comparing a field's datatype
with its canonical compiler-owned struct symbol, rather than assuming numeric
datatype 20. The helper's eight focused controls cover old/new datatype codes,
canonical aliases, pointer exclusion, mismatched types and invalid identities.

The guarded combined candidate SHA-256 is
F0D283FAE37E405447E966FB68BAFCF1E48B4B8F4E4AD2005C701D2180038C85.
It reports the four worker-marked lifetime findings on both fresh Win64 and
Linux models and on the older worker model. With no configured type it emits
no findings on an accepted model; unavailable required facts fail without
partial findings. The lifetime provider and its conditional configuration,
dispatch and generated catalogs were isolated and adopted into shared source.
The isolated source parses and both shared catalog checks pass. Rollback
preimages are under C:/Users/admin/.codex/staging/
fblint-significant-drop-adoption-20261101/shared-adoption. The tested
candidate also includes the unadopted credential rule, so it does not exactly
match the isolated shared source graph.

For FBL-SEC-029, fresh models repeat formal G observations. Counting the
contract reader's normalized formal list instead of raw rows improved results
from zero to six of seven expected findings on both fresh models. The
independent worker oracle, adjusted only to deduplicate formal ordinals, still
expects seven; the missing overwritten-result case at line 90 needs further
analysis. The credential rule remains private and its overlay must be
reconciled with the newly adopted lifetime rule before the next build.

Other shared lifetime consumers still contain hard-coded datatype codes,
including string codes that differ in the newer producer. The local lifetime
rule fix does not qualify those consumers. No executable was installed and no
inventory status changed.


## 2026-11-01 credential overwritten-result root cause

The FBL-SEC-029 line-90 miss is caused by the worker rule calling
MemorySemanticVariable while looking for writes to the setuid result. That
helper intentionally accepts pointer-typed locals, whereas this result is an
ordinary numeric scalar. The write was therefore not indexed and the later
test was incorrectly treated as testing the old result.

A private repair uses a bounded direct local scalar identity check, rejecting
pointer, array, nonlocal and reference storage. The exact helper was extracted
into a small compiled control: local scalar, pointer, array, global, reference
and invalid-node cases passed. Evidence:
C:/Users/admin/.codex/staging/fblint-significant-drop-integration-20261101/SETGID-SCALAR-REPAIR.json.

The repaired credential rule has not yet been compiled into a full candidate
or rerun against the seven-site worker oracle. Its old overlay predates the
significant-drop shared adoption and must be reconciled before that build.
No compiler file, installed executable or inventory disposition was changed.


## 2026-11-01 credential-order source adoption

The private FBL-SEC-029 rule was reconciled with the current shared source.
Its arity check counts the normalized formal list rather than repeated wire
observations, and its result invalidation checks direct local scalars instead
of calling the pointer-only memory helper.

The guarded candidate SHA-256 is
AFB3B0376F02693AEF2DE122FBB13380A5F9260931F26E6091D07345424EB88F.
It matched all seven independently marked line/column sites on fresh Win64 and
Linux models at jobs 1 and 4, including the previously missed overwritten-result
case. Unavailable assignment facts caused an operational failure without partial
findings. The existing significant-lifetime four-finding regression passed.

The provider, semantic retention, analyzer dispatch, engine policy, generated
catalogs and LLVM attribution were adopted into shared linter source. The 747
BASIC files in the shared graph match the candidate build manifest. Shared
catalog validation reports 408 checks and 861 rule IDs. Qualification evidence
and rollback preimages are in
C:/Users/admin/.codex/staging/fblint-setgid-integration-20261101.

This is focused source qualification, not installed release acceptance. The
shared native-lifetime helper's older hard-coded datatype assumptions remain
a separate open issue. No inventory disposition was changed.


## 2026-11-01 inverted-subtraction worker comparison

The earlier FBL-NUM-054 packet and already-adopted FBL-NUM-060 target the same
Clippy inverted_saturating_sub rule, so adding the old implementation as a
second diagnostic would duplicate their shared behavior. On fresh Win64 and
Linux models, FBL-NUM-060 detected all six marked cases in the older worker's
primary fixture. It anchors diagnostics at condition starts rather than the
older worker's comparison operators.

The worker's boundary fixture shows meaningful differences: the current rule
misses marked cases at lines 31, 101 and 112, while it additionally diagnoses
a macro-generated guard at line 126. Line 31 has an unsigned subtraction
returned as signed; the current rule intentionally requires an unsigned
destination, so this is a policy difference requiring semantic review rather
than an automatic bug claim. Lines 101 and 112 use a nested Scope and a Function
result assignment. The extra macro case is not presumed wrong.

The two-target comparison receipts are COMPARISON.json and
BOUNDARY-COMPARISON.json under
C:/Users/admin/.codex/staging/fblint-inverted-worker-comparison-20261101.
The old worker is not yet fully subsumed; merge any independently justified
missing behavior into FBL-NUM-060 rather than adding a duplicate rule.
No source or inventory disposition changed.

## 2026-11-01 duplicate-code integration

Adopted the worker's explicit-only FBL-DESIGN-022 implementation for Pylint
R0801 duplicate-code into shared source. It compares bounded semantic statement
sequences between distinct physical files. The default minimum is four;
--min-duplicate-statements 0 disables it. The active project collector bypasses
both per-file scan-cache replay and per-context rule-cache replay, so cached
results cannot silently omit roots from its project index. The registry
generator now validates a positive integer option condition before requiring
the model. See UPSTREAM-DUPLICATE-CODE-HANDOFF.md for attribution, boundaries,
and the worker's original multi-target qualification.

The private Win64 candidate built from the pinned 748-source graph with SHA256
84737A9CF299E0263DEA552091C29D4C3201136456C41130B7304266DA840AD1.
With fresh schema-27 models, the alpha/beta fixtures reported the expected
three blocks at beta lines 9, 19 and 28. Minimums 6, 7 and 0 returned one,
zero and zero findings; jobs 1 and 4 agreed; suppression and atomic refusal
for unavailable lowered AST passed. Source-only analysis produced no findings.
The current catalog and registry checks pass with 862 rules and 409 checks.

Evidence, exact source graph, build guard record, generator controls, behavioral
receipts and rollback preimages are under
C:/Users/admin/.codex/staging/fblint-duplicate-integration-20261101.
This is source integration and private qualification only: the installed
linter and compiler pair has not been replaced, and the 441 open inventory
entries have not been credited as closed.

## 2026-11-01 boxed-local compatibility audit

FBL-PERF-004 remains unintegrated. Its worker candidate rejects a fresh model
from the private reconciled compiler, so its old qualification cannot establish
current-pair compatibility. A fresh model for boxed_local_probe.bas reports
schema-27 Y datatype codes single=17, double=18, string=19, type=22 and
ustring=28. The worker's frozen model reports single=15, double=16, string=17,
type=20 and ustring=26. The existing shared native lifetime helper still uses
the older string/type/ustring constants, and its users include FBL-PERF-001,
FBL-PERF-002 and FBL-PERF-003. Their behavior across this difference requires
a model-derived type classification and focused semantic qualification before
boxed-local can safely use that helper.

A separate fresh-model run of the current duplicate-integration candidate on
the unnecessary-copy probe accepted the model but failed with the operational
error 'copy access role is invalid'. Its model includes ACC callee records;
the native-copy access classifier recognizes read, write, read-write, address
and byref but not callee. The current FBL-PERF-002 and FBL-PERF-003 fixture
runs also ended with operational errors, but their causes have not yet been
individually established. A comparison with old bundles was inconclusive:
two bundles were rejected by the current diagnostics reader and one accepted
bundle still produced an operational error. Do not interpret those runs as
evidence of a numeric-type regression by themselves.

Fresh compiler model, diagnostics and COPY-DRIFT.json are in
C:/Users/admin/.codex/staging/fblint-boxed-audit-20261101. The current
candidate and compiler are private builds, and neither installed binary was
changed. No inventory entries were closed.

## 2026-11-01 copy-rule compatibility candidate

A private candidate was built from a 748-file pinned graph, SHA-256
B41FBF391E47C7509BEA075F4D65AE6D66A65B73669F466D2C86FF73245A61B6.
It stages model-derived native lifetime type names and recognizes the callee
access role. Strict source lint and parsing passed. Fresh-model runs of
FBL-PERF-001, -002 and -003 no longer produced the earlier operational errors.

The candidate is NOT accepted or integrated. The worker fixtures show that
the current shared copy-cost implementation does not preserve the original
large, trivial-record policy: the fresh candidate misses the marked large
plain-record positive and reports a managed-record exclusion. The for-range
fixture also reports a dynamic-array exclusion. Its fresh results are recorded
in CURRENT-FIXTURES.json under
C:/Users/admin/.codex/staging/fblint-copy-type-reconcile-20261101.
The staged type change exposes these behavioral differences; it does not
establish that each one was introduced by this candidate. Before adoption,
reconcile the current implementation with the workers' plain-aggregate,
size-threshold and fixed-array contracts, then rerun their positive and
negative fixtures with current compiler facts. Other users of legacy native
type constants also remain outstanding. The installed image is unchanged.

## 2026-11-01 copy-rule compatibility adoption and policy correction

The preceding statement that large plain records and managed/dynamic examples
represent current-policy regressions was incorrect. The original worker
fixtures predate INTEGRATION-257-COPY-POLICIES.md and
INTEGRATION-258-COPY-ACCESS.md. Those later adopted policies deliberately
recognize nontrivial copy/lifetime behavior rather than size alone, and extend
loop analysis to dynamic local arrays. The old worker markers remain useful
historical comparisons, not the current acceptance oracle.

Adopted five source files from the B41FBF391E47C7509BEA075F4D65AE6D66A65B73669F466D2C86FF73245A61B6
private candidate. Native copy lifetime classification now gets type names
from the symbol's producer module Y facts instead of assuming old ordinals;
the copy access index accepts the compiler's callee role without treating it
as an ordinary read. Exact preimages are in
C:/Users/admin/.codex/staging/fblint-copy-type-reconcile-20261101/rollback.

Fresh current-producer models for the maintained copy_access_boundaries and
copy_call_edges fixtures passed all 24 marked Windows sites across the three
rules, without extra findings or operational errors. The first maintained
fixture also passed all 19 marked sites under a Linux target model. Strict
source lint and the pinned build passed. Focused unused-object and raw-memory
helper comparisons matched the prior candidate on their respective samples;
these are spot checks, not complete suites. Registry and rule catalog checks
pass at 409 checks and 862 rules.

An older producer could not qualify the maintained fixture because its
macro-source-access-node-bindings capability is absent. Both baseline and
new candidate refuse it, so that run does not prove old-producer parity.
The older numeric constants remain in other legacy consumers, including raw
memory and unused-object checks; this adoption does not claim those are fixed.
The boxed-local packet is still unintegrated and requires its own producer-
aware type changes and qualification. The installed binaries and inventory
count remain unchanged.

## 2026-11-01 boxed-local source integration

Adopted the FBL-PERF-004 Clippy boxed_local worker packet into shared source.
The explicit-only rule detects a small, compiler-trivial scalar allocation with
one local owner, pointee-only use, exact scalar deletion and no escape. Advice
requires review of initialization, allocation failure, scope and release time;
no automatic edit is supplied. The producer-specific primitive ordinals in the
worker packet were replaced with the model's Y names and categories. A finalized
aggregate is also explicitly rejected when it is a union. See
UPSTREAM-BOXED-LOCAL-HANDOFF.md for original attribution and exclusions.

The final private candidate SHA-256 is
0F5D2AC284FF86ADF175479AA1F46C7D7305A2D79B985B8FF66D261C7DE063D7.
Its guarded build pinned 749 source inputs. The initial build was rejected by
the include-selection guard because the generated catalog was not selected;
the rejected temporary binary was removed, the parent include was staged and
the corrected guarded build passed without source drift.

Fresh current-compiler models found exactly the seven worker probe sites on
Win64 and Linux, and exactly the two expected physical root/include locations.
An added union control remains quiet for the union and finds its scalar
positive. Missing direct-source-write capability produced one operational
error and zero findings. Default and no-semantic controls are quiet. The
permanent fixtures are under fixtures/boxed_local, and the runnable
audit-tools/qualify_boxed_local_integration.py passed against those copies.
The registry and catalog checks pass with 410 checks and 863 rule IDs.
Exact preimages, build pins and detailed receipts are in
C:/Users/admin/.codex/staging/fblint-boxed-integration-20261101.

This is private-candidate and shared-source qualification. The installed
linter and compiler are unchanged. Do not mark the upstream inventory closed
until the combined installed-pair acceptance and release procedure pass.

## 2026-11-01 inverted-subtraction function results

Merged the older inverted-subtraction worker's Function-result assignment case
into the existing FBL-NUM-060, without adding a second diagnostic for the same
upstream concern. Both branch inputs must be compiler-validated value writes
to the same procedure result, and the existing unsigned type, operand and
branch checks still apply.

The guarded 749-source candidate SHA-256 is
9C0A7D2C29C09584F1887DE56346D35A53524832E5E7D73590C7E45313D62050.
The older boundary fixture now detects the Function-result site at line 112
on both Win64 and Linux while retaining its existing results. The older main
fixture retains its six findings. A new control fixture under
fixtures/arithmetic/function_result_controls.bas detects the reversed unsigned
case and stays quiet for correct ordering, a signed destination and a branch
with an additional Print. Strict source lint, registry and catalog checks pass.
The exact source preimage and receipts are under
C:/Users/admin/.codex/staging/fblint-inverted-merge-20261101.

The nested Scope boundary at line 101 remains unmatched: shared arm indexing
does not expose it as a direct single-statement branch. The signed-destination
case remains a separate policy boundary, and the macro-generated guard remains
reported as before. This source integration does not close an inventory item
or replace the installed linter.

## 2026-11-01 inverted-subtraction scoped arms

FBL-NUM-060 now accepts a chain of compiler-owned lexical Scope blocks around
a single selected branch statement. The proof compares the shared body count
against exactly one leaf and its scope openings; extra operations, labels and
declarations remain barriers. No source-text parsing or automatic rewrite is
used.

The guarded 749-source private candidate SHA-256 is
155ECDD3DB1460CBAE32F8E9ECD53FCA0A881ACC380C311F7BF00C8B1809ADC3.
The older boundary fixture now reports its nested Scope site at line 101 on
both Win64 and Linux, preserving the Function-result site and all previous
results. Its main fixture still reports the same six sites. A separate
fixtures/arithmetic/scope_controls.bas control detects nested scopes while
remaining quiet for extra calls, an initialized declaration, an extra call in
the other arm, and a label. Strict source lint, registry and catalog checks
pass. The source preimage, pinned graph and receipts are in
C:/Users/admin/.codex/staging/fblint-inverted-scopes-20261101.

The worker's signed-destination case at line 31 remains a policy distinction:
the existing rule requires an unsigned destination. The macro-generated
condition at line 126 remains reported as before. Installed binaries and the
upstream inventory count are unchanged.

## 2026-11-01 unsigned intermediate stored in a signed result

FBL-NUM-060 now also reviews a reversed subtraction stored in a signed result
when the compiler-selected subtraction itself is unsigned. Promoted signed
subtraction remains outside this rule. This integrates the last differing
marked case from the older inverted-subtraction worker without a duplicate ID.
The message now describes wrapping before result conversion rather than
claiming every destination is unsigned.

The executable runtime control in fixtures/arithmetic/signed_boundary.bas
passed with assertions: unsigned 64-bit 4 minus 9 converts to signed -5,
while zero minus the largest unsigned 64-bit value converts to signed 1.
The warning is review advice because small negative differences can be
intentional; no automatic rewrite is supplied.

The guarded 749-source private candidate SHA-256 is
854CD7D88F34B09A8E5498B370E063CAB0E9EF193B5F059613C8992D6442A44E.
The older boundary fixture now detects all eleven marked sites on both Win64
and Linux and retains the already-reported macro guard. The primary fixture
retains its six sites. fixtures/arithmetic/signed_controls.bas verifies signed
return, Function assignment and IIf cases, while signed byte promotions,
correct subtraction and native signed arithmetic stay quiet. Strict source
lint, catalog and registry checks passed. Source preimages and receipts are
under C:/Users/admin/.codex/staging/fblint-inverted-signed-20261101.

This is shared-source integration and private candidate qualification. It
does not establish full upstream completeness or installed-pair acceptance;
the installed linter and inventory count remain unchanged.

## 2026-11-01 combined product qualification

The private candidate
854CD7D88F34B09A8E5498B370E063CAB0E9EF193B5F059613C8992D6442A44E
passed test_product_cli.ps1 with the pinned reconciled compiler. It also passed
test_product_engines.py: product defaults and partition, provider gates,
suppression policy, cross-product caches, and heap-lifetime, array-range,
file-session, taint and null-pointer-flow fixtures. The bounded temporary
product images used by the suite were cleaned up by the suite.

A fresh hash comparison found all 749 compiled BASIC inputs equal to the
current shared source files. The candidate has not been installed. The
evidence and exact binary/compiler hashes are in
C:/Users/admin/.codex/staging/fblint-inverted-signed-20261101/
CURRENT-SOURCE-EQUIVALENCE.json and PRODUCT-ENGINES.json.

The peer compiler task was still actively editing the compiler backend when
this qualification ran. The private compiler is not a build of that moving
shared tree. These product suites do not qualify the Make-selected compiler
roots, replace the combined installed-pair gate, or close inventory entries.

## 2026-11-01 current combined candidate on a compiler root

The source-equivalent combined private candidate
854CD7D88F34B09A8E5498B370E063CAB0E9EF193B5F059613C8992D6442A44E
completed an all-engine semantic run on the Make-selected
src/compiler/ast/ast-gosub.bas root using the pinned private reconciled
compiler. The result was one semantic acceptance, 113 warnings, no errors,
no skipped/unavailable analysis and no operational errors. The linter
reported run completion at approximately 476 seconds. All pinned root,
compiler/header and executable inputs were unchanged after the run.

The guarded execution, exact command, input manifest, progress, diagnostics
and JSONL findings are under
C:/Users/admin/.codex/staging/fblint-current-root-20261101. This is one root
on the private compiler snapshot, not qualification of all Make-selected
roots or of the concurrently changing shared compiler tree. The installed
binary and inventory remain unchanged.

## 2026-11-01 combined candidate process and boxed controls

The current combined private candidate
854CD7D88F34B09A8E5498B370E063CAB0E9EF193B5F059613C8992D6442A44E
passed the FBL-SEC-002 process-path fixture against a freshly generated
current-private-compiler model: all 67 expected line and column pairs,
one semantic acceptance, and zero operational errors. The retained older model
was rejected as semantic-bundle-diagnostics-invalid, so it was not used as
passing evidence. No process fixture was executed. The fresh receipt is
C:/Users/admin/.codex/staging/fblint-process-path-integration-20261101/
CURRENT-CANDIDATE-FRESH-REGRESSION.json.

The same combined candidate also passed the permanent boxed-local integration
runner: seven expected sites on each of Win64 and Linux, two physical
root/include sites, the union exclusion and a source-only quiet control.
These focused checks do not establish installed-pair or whole-tree acceptance;
the installed linter and upstream inventory count remain unchanged.

## 2026-11-01 return-copy completion handoff staged

Discovered the existing-ID FBL-RET-010 completion packet in
UPSTREAM-RETURN-COPY-COMPLETION-HANDOFF.md. It targets two partial inventory
entries, Ruff RET504 and Clippy let_and_return. Its provider is staged against
the current combined linter source, with the old hard-coded record ordinal
replaced by the producer module's type-name fact.

Private consumer C2420C230E242EB4843F12199A4256B6655E72D0B8231864E5171E618451A22C
matched all 16 main and five shape sites with the worker's pinned compiler on
Win64 and Linux. The worker's healthy and 20 malformed, capability, reduced
model and stale-source controls all passed against this candidate. Strict
source lint passed. The native build exited zero with no source drift; its
guard mistakenly treated a one-element name tuple as a string and reported
failure. INCLUDE-VALIDATION.json independently verifies the actual staged
include, manifest and executable hashes; the guard script is corrected for
future builds. No extra build was run for this validation.

The current private reconciled compiler lacks value-initializer-copies. The
candidate correctly refuses the selected rule with one operational error and
zero findings rather than silently dropping cases. The worker compiler patch
passes git apply --check against the current shared compiler and has been
applied only to three private staged source copies; shared compiler files were
unchanged at the post-copy hash check. The active compiler owner has not
handed off those files. The staged compiler patch still needs a combined
compiler build and qualification after that handoff.

Do not adopt the consumer alone: it would replace a working existing rule with
one that refuses the current compiler. No shared source, installed image or
inventory disposition changed for this packet. Candidate, compiler overlay,
hashes and receipts are under
C:/Users/admin/.codex/staging/fblint-return-copy-integration-20261101.

## 2026-11-01 manual range completion handoff

Adopted the two-file manual-range worker packet into the existing FBL-CASE-011
rule. It analyzes compiler-selected integer CASE alternatives as bounded
intervals, including ordinary and AS CONST SELECT, constants, overlaps and
wide signed/unsigned boundaries. It does not parse source spellings or
automatically rewrite code. The upstream Clippy implementation and license
are pinned in the worker handoff UPSTREAM-MANUAL-RANGE-PATTERNS-HANDOFF.md.

The guarded 750-source private candidate SHA-256 is
08C2C55847A9F35330E0E3ECDD8AC1854B91E573812DC8894078D873C1920116.
With fresh current-private-compiler models, the worker's eight probe and
fourteen boundary sites matched exactly on each of Win64 and Linux. Neighbor
CASE fixtures matched all 26 expected findings. Seven damaged/stale model
controls refused without partial findings. Strict source lint and registry and
catalog checks passed. The permanent fixtures and runner under
fixtures/cases/manual_range and audit-tools/qualify_manual_range_integration.py
also passed on the candidate.

Exact preimages, build graph and receipts are under
C:/Users/admin/.codex/staging/fblint-manual-range-integration-20261101.
This is shared-source integration and private-candidate qualification. The
installed linter, shared compiler and official manual_range_patterns inventory
disposition remain unchanged pending combined installed-pair acceptance.

## 2026-11-01 SizeOf expression completion handoff

Adopted the FBL428 completion packet for clang-tidy bugprone-sizeof-expression
and its cert-arr39-c alias. The existing pointer advice is retained, with
compiler-owned size operands, constant/nested queries, suspicious ratios and
products, loop bounds and repeated pointer scaling. FreeBASIC's SizeOf(array)
element-size behavior remains explicit. No automatic rewrite is offered.
The upstream checker and license are pinned in
UPSTREAM-SIZEOF-EXPRESSION-HANDOFF.md.

The guarded 751-source candidate SHA-256 is
EE58551A1D0FA6DC2FC588A06199B86D471539EFCA77CEF8D8938DEE17DFB127.
Fresh models for five worker fixtures matched all 56 authored sites on both
Win64 and Linux. Four missing-capability variants refused without findings.
FBL-MEM-003 and FBL-STR-030 matched the previous candidate on the neighbor
fixture. Strict source lint, registry and catalog checks passed. The permanent
fixtures and audit-tools/qualify_sizeof_integration.py runner also passed.

Preimages, source graph and receipts are under
C:/Users/admin/.codex/staging/fblint-sizeof-integration-20261101. This is
shared-source and private-candidate qualification, not installed-pair
acceptance; the installed image and inventory remain unchanged.

## 2026-11-01 branch-clone completion compatibility staging

The existing-ID FBL-BOOL-009 branch-body worker packet was staged against the
current linter, rather than applying its old patch over later shared changes.
Its guarded 753-source candidate SHA-256 is
77232390C0B21E7AF3B8D670A8EB4D637B8BA5DFAF852C0D13CB3DAC39798DE0.
The worker's probe, boundary, more and dynamic fixtures matched their marked
sites with fresh current-private-compiler models. Its remaining fixture missed
the fixed-local-array case at 14:5 while finding the other two marked sites.
The same candidate and fixture find all three sites using the worker's pinned
return-copy producer, so the difference is producer/model dependent. It is
not yet established whether the producer facts, consumer assumptions or both
cause the miss.

A comparison on the older branch-clone boundary fixture retained all nine
current-baseline findings and added the four worker-reviewed sites. This does
not prove the worker replacement preserves every newer shared default-argument
or temporary-value safeguard. The subsequent WITH-receiver completion packet
also requires compiler observations absent from the current private producer.
The staged packet has not been adopted and does not close either upstream row.

Fresh models from both producers, exact commands' results, the guarded source
graph and comparison receipts are in
C:/Users/admin/.codex/staging/fblint-branch-clone-integration-20261101.
The shared compiler, shared linter source, installed image and inventory
remain unchanged.


### Branch clone no-op compatibility, 2026-11-01

The newer private semantic producer emits AST_NODECLASS_NOP leaf nodes in
place of descriptor-initialization work in a fixed local array fixture. The
staged branch clone comparer now accepts only a verified empty native nop,
including matching kind, zero children, zero symbol and zero datatype fields.

The guarded 753-source candidate compiled without source drift. Its SHA-256 is
486649CA697B7F45AB099EA3C4E01976800607D2FE49170FC1D6223F83D45DA0.
All five worker fixtures matched their exact expected findings with the current
private producer, including the previously missing fixed-array site. A focused
optional-argument fixture matched the earlier SizeOf candidate for both a
source procedure and InStr. Receipts and the bounded staged source are in
C:/Users/admin/.codex/staging/fblint-branch-clone-integration-20261101.

This remains a private candidate. The check does not establish all default
argument cases or the WITH receiver capability, and the final combined release
gates have not run. No shared linter source or installed executable changed.


### Branch clone body integration, 2026-11-01

Integrated the qualified nested-body comparer into the shared linter source
after verifying every compiled input hash and both shared before-images. The
existing optional-default provenance and temporary-storage checks were
carried forward: an omitted BYREF default first exposed a candidate operational
error, and the repaired candidate matches the existing quiet behavior.

Candidate SHA-256:
4EB868D1F3F0EFBBCECA7645C5BEDEF8FF824DCDB7816CCABF8B581DC6F551BA.
The five authored worker fixtures passed on Win64, Win32 and Linux semantic
targets (15 runs). Eleven missing-fact, unavailable-capability and stale-source
controls passed, as did the worker public-CLI and legacy regression controls.
The reusable audit-tools/qualify_branch_clone_integration.py also passed its
seven Win64 cases, including source defaults and the BYREF regression. Shared
branch source strict lint reported zero findings.

Receipts and the build manifest remain at
C:/Users/admin/.codex/staging/fblint-branch-clone-integration-20261101.
The compiler and installed executable were not changed. WITH-body support
still needs compiler facts, so both upstream rows remain partial. Combined
release gates and promotion of the installed executable remain outstanding.


### Bitwise shift control-flow integration, 2026-11-01

Integrated the sealed bitwise-shift worker module and its narrow dispatch
hook after checking the current source graph and shared before-image. This
extends FBL-NUM-006 with compiler-proven invalid dynamic shift counts.

The combined private candidate SHA-256 is
16509392CDD089E5A236454CD9D82058908D87D839858E4BA20766DBBD319EDA.
Its compiler exited zero and the source manifest did not drift. The inherited
guard incorrectly expected the previously staged branch files in the new
staging directory and marked its selection check failed. The independent
INCLUDE-VALIDATION.json verifies all 747 observed linter includes against the
754 pinned inputs, including the intended staged shift files and shared branch
files; the guard is corrected for subsequent builds.

The worker's 21 qualification cases and the existing 20 shift-input semantic
regressions passed. The preserved flow and include fixtures also passed the new
audit-tools/qualify_bitwise_shift_integration.py against the live private
compiler. Strict source-only lint reported no findings for both changed units.
Receipts and manifest are in
C:/Users/admin/.codex/staging/fblint-bitwise-integration-20261101.

This is source integration, not installed acceptance. The combined release and
installed-tool checks still precede official upstream inventory credit.


### Dangling-handle aggregate-copy integration, 2026-11-01

Integrated the sealed aggregate-copy module and its analyze-engine dispatch
after pinning the shared before-images. The candidate containing this module
and the still-private divide-zero module compiled with no source drift; its
SHA-256 was 51138618580E9281B09238D0CD6A7C8822F618E3AC17AB7A4D902DA5FE9218CD.
The dangling-handle worker's 20 cases passed, including target models,
transports, physical attribution, damaged inputs and its budget control.
Fixtures are retained under fixtures/dangling_handle_completion and the receipt
is under C:/Users/admin/.codex/staging/fblint-storage-integration-20261101.
Strict lint reported zero findings on the staged module and dispatcher.

Divide-zero remains private. Its worker's saved model produced all 13 sites,
but the current private compiler produced 12: the missing case returns an IIf
through two same-type expression predecessor links instead of one. A bounded
multi-link traversal is staged for qualification; it has not been accepted.
The installed executable and official inventory are unchanged.


### Divide-zero storage integration, 2026-11-01

Integrated the sealed storage-flow completion into FBL-NUM-046 and retained its
authored fixture. The newer producer can expose a returned IIf through multiple
same-type parsed-expression predecessor links. The consumer now follows that
chain with the existing work and depth limits. It does not treat unrelated
predecessors as value equality.

The guarded combined candidate compiled with no source drift, SHA-256
7B2F487689912F5C83383C41F1A91CC50B34FE4CB2F1EE6B290FD8CAC3685C9A.
All 19 worker qualification cases passed with the current private producer.
The reusable audit-tools/qualify_divide_zero_integration.py independently
matched all 13 authored Win64 sites on the preserved fixture, including the
previously missing IIf case. Strict source lint passed.

The receipts and pinned graph are in
C:/Users/admin/.codex/staging/fblint-storage-integration-20261101. The
candidate also contains the integrated dangling-handle module. Full combined
release and installed-tool qualification remain outstanding; no inventory
credit or installed executable change is claimed.


### Taint storage and redundant-condition integration, 2026-11-01

Integrated the sealed taint-storage and redundant nested-condition modules into
the shared source. The latter replaces FBL-BOOL-022's first-statement-only
comparison with bounded compiler-proven true-path, alias and mutation checks.
Its explain text was updated with the implementation.

The guarded combined candidate compiled with no drift, SHA-256
986C6499C0466484645E3BF1C510CBABD3986CBF536B17E0284C0806DBB11FA3.
Taint-storage worker qualification passed all 20 cases. Redundant-condition
authored sites matched on Win64, Win32 and Linux for both fixture sets; all
14 unavailable, malformed, stale and missing-fact controls passed, as did
the worker public CLI and neighbor tests. The installed .280 baseline could not
accept the current compiler model, so the preceding combined candidate was used
for the two neighboring-rule comparisons; both matched exactly. Strict lint
reported no findings on the four staged source units.

Fixtures are retained under fixtures/taint_storage_completion and
fixtures/redundant_condition_completion. Receipts and the pinned graph are in
C:/Users/admin/.codex/staging/fblint-taint-boolean-integration-20261101.
Taint catalog description and inventory rationale synchronization remain for
the final combined qualification. No installed-image or inventory credit is
claimed until those gates pass.


### Catalogue, registry and real-source combined check, 2026-11-01

Updated the taint, divide-zero, invalid-shift and redundant-condition rule
descriptions to match their qualified bounded behavior. Rule catalogue
generation and its check agree at 863 IDs.

The check-registry guard exposed that the two new analyze providers were not
yet declared in engine policy. Both are now declared, and generated registry
outputs agree at 412 checks. The branch-clone wrapper now states its existing
FBL-BOOL-009 gate explicitly so generation keeps its original lint ownership.
The dispatch after regeneration matches the pre-regeneration dispatch; strict
source lint on the affected BASIC units passed.

Pre-registry-correction candidate SHA-256:
2A7ABFD9AE241A49248C3DEF323B1A706FB8B569FAF0B6EF72C1364F8C68CAF6.
Its guarded all-engine run on the Make-selected ast/ast-gosub.bas root accepted
the semantic model, reported 113 warnings and no operational errors, and
retained the pinned root and binary hashes. Receipt is in
C:/Users/admin/.codex/staging/fblint-combined-20261101/RUN.json.
This is one root and a private compiler snapshot, not whole-tree acceptance.
A registry-corrected candidate requires a fresh build and qualification. The
official inventory currently records 259 partial and 182 deferred entries.


The registry-corrected combined candidate subsequently compiled with no source
drift. SHA-256:
8EB9F5518E63D377C733ACBD6B570140EA5E992F28A04300F5B5C054D262A6E8.
Its list-checks output places RunDanglingHandleChecks and
RunTaintStorageChecks in analyze and RunEquivalentBranchChecks in lint. All
seven preserved branch-clone fixtures passed against the current private
compiler; an analyze-only selection of FBL-BOOL-009 produced no warnings and
no operational error. This exact binary has not run the real-source all-engine
smoke or the full release and installation gates.


### Registry-corrected real-source and reusable checks, 2026-11-01

The registry-corrected candidate
8EB9F5518E63D377C733ACBD6B570140EA5E992F28A04300F5B5C054D262A6E8
completed the guarded all-engine scan of the Make-selected ast/ast-gosub.bas
root. The semantic model was accepted, with 113 warnings, zero operational
errors and no changes to the pinned root or binaries. The exact command and
receipt are in
C:/Users/admin/.codex/staging/fblint-registry-combined-20261101/RUN.json.

The preserved Win64 fixtures also passed on that exact pair through the new
audit-tools/qualify_redundant_condition_integration.py and
audit-tools/qualify_taint_storage_integration.py commands: 20 and 15 authored
sites respectively, with no operational errors. These focused checks and one
real root do not establish full Make-selected source coverage or installed
release acceptance. The installed linter and inventory remain unchanged.


### Current Make-selected root inventory, 2026-11-01

The current GNU Make database selects 224 compiler source roots. Their paths
and SHA-256 values were captured in
C:/Users/admin/.codex/staging/fblint-registry-combined-20261101/MAKE-ROOTS.json.
Make's question-mode exit was 1 because targets are out of date; the selected
source list was extracted from its database without executing a build.

The first root, ast-gosub.bas, has an accepted exact-candidate all-engine
receipt. The second, ast-helper.bas, is running as process 35128 under a
memory and disk guard; its model and body-effect stages completed. Live state
and progress are recorded in the adjacent root-002/RUN.json and stderr.log.
Do not restart an active run merely because it has not emitted a new phase.
No result is claimed for this root until the process finishes and its receipt
is checked. The Make graph and source hashes must be rechecked before treating
the captured list as final because the compiler checkout is changing.


### Second compiler root: observed SizeOf resource refusal

The live ast-helper.bas all-engine run emitted the operational error
"fb-linter: SizeOf scratch limit exceeded" while process 35128 continued.
This is a real-source qualification failure even if the remaining checks
finish. The FBL428 implementation sizes five side tables by the entire schema
row count and rejects its 192 MiB estimate before analysis. Its query and
message tables are addressed by global schema row rather than the much
smaller expression identity domain; the argument links similarly use node
rows. Investigate compact indexing and preserve bounded allocation, source
ordering, malformed-model refusal and exact diagnostics. Do not simply raise
the limit or treat this root as accepted.

The guarded process remains running; the live output and receipt are under
C:/Users/admin/.codex/staging/fblint-registry-combined-20261101/root-002.
A separate audit-tools/report_compiler_root_coverage.py now checks Make root,
linter and producer hashes plus command identity. Its first report shows one
accepted root, one incomplete receipt and 222 not run. It does not infer
whether a process is live.


### Compact SizeOf scratch tables, 2026-11-01

The all-engine ast-helper.bas run finished with 178 warnings, one information
finding and one operational error: FBL428's global-row-sized scratch refusal.
Its pinned root and binaries did not drift.

Integrated a bounded FBL428 repair that sizes expression and native-node
tables by their identity domains while keeping row-indexed provenance links and
the existing 192 MiB scratch budget. Expression-list traversal preserves
schema order. Shared source strict lint passed. The guarded combined candidate
compiled without drift, SHA-256
21FBF48E4547CF754ABC8C40502E8B0C217E8793EB7081CEE4B279D8CF1663EC.
Five authored SizeOf fixtures matched all 56 expected findings on both Win64
and Linux. Four unavailable-capability models refused with no findings.

The exact candidate completed a guarded FBL428-only run on ast-helper.bas with
an accepted model, zero warnings and zero operational errors. Receipt:
C:/Users/admin/.codex/staging/fblint-sizeof-compact-20261101/large-root/RUN.json.
The full all-engine retest is live under the adjacent all-engine-root folder;
do not count the root accepted until it finishes and its receipt is checked.
Registry and rule catalogue checks still match (412 checks, 863 rule IDs).


A saved-model comparison of the pre-repair and compact candidates also matched
the ordered FBL428 paths, sites, messages, rule IDs and summaries exactly.
Receipt:
C:/Users/admin/.codex/staging/fblint-sizeof-compact-20261101/ORDERED-PARITY.json.
The full all-engine ast-helper.bas retest remains active under the same guard;
its model and body-effect lock completed and the result remains pending.


### Compact candidate product qualification, 2026-11-01

Candidate 21FBF48E4547CF754ABC8C40502E8B0C217E8793EB7081CEE4B279D8CF1663EC
passed test_product_cli.ps1 with the private semantic compiler. It also passed
test_product_engines.py: executable defaults, rule and provider partition,
suppression, cross-engine caches, and heap, array, file, taint and null-pointer
fixtures. The three product executable names were hard links to the one
candidate image, avoiding duplicate binary storage. Receipts are
C:/Users/admin/.codex/staging/fblint-sizeof-compact-20261101/PRODUCT-CLI.json
and PRODUCT-ENGINES.json.

The ast-helper.bas all-engine retest is still running under its guard; no
root acceptance is claimed while its receipt is incomplete. These product
tests do not establish full compiler corpus or installed release acceptance.


### Boxed-local requalification on compact candidate

The preserved boxed-local qualification passed on the compact candidate and
current private compiler: seven probe findings each on Win64 and Linux, two
physical include findings on Win64, and the union negative control plus its
one scalar positive. The exact candidate and post-run hashes are recorded in
C:/Users/admin/.codex/staging/fblint-sizeof-compact-20261101/BOXED-LOCAL-REQUALIFICATION.json.
No installed-tool acceptance or inventory credit is inferred from this check.

The all-engine ast-helper.bas retest is still running. The compact candidate's
hash-specific COVERAGE.json currently reports one incomplete receipt and 223
not-run roots: the earlier ast-gosub.bas acceptance used a different binary
and is not silently carried forward.


### Compact candidate ast-helper acceptance and rule requalification

The compact candidate's guarded all-engine ast-helper.bas retest completed
with an accepted semantic model, 178 warnings, one informational finding,
zero operational errors and no pinned-input drift. This resolves the earlier
FBL428 scratch refusal for that root. Exact receipt:
C:/Users/admin/.codex/staging/fblint-sizeof-compact-20261101/all-engine-root/RUN.json.

On the same candidate, the preserved manual-range fixtures matched 22 sites
each for Win64 and Linux, and the redundant-condition Win64 fixtures matched
20 authored sites. Their receipts are MANUAL-RANGE-REQUALIFICATION.json and
REDUNDANT-CONDITION-REQUALIFICATION.json in the candidate staging directory.

The compact candidate's ast-gosub.bas all-engine run is now active as root-001
under the all-engine-root directory. Current candidate-specific coverage is one
accepted, one incomplete and 222 not run against the captured Make list. The
compiler's current Make graph must be refreshed before final qualification.


### Exact compact-candidate focused checks

The compact candidate 21FBF48E4547CF754ABC8C40502E8B0C217E8793EB7081CEE4B279D8CF1663EC
also passed the preserved Win64 divide-zero (13 sites), taint-storage
(15 sites), and invalid shift (10 flow and two physical-include sites)
fixtures. Receipts with post-run input hashes are STORAGE-REQUALIFICATION.json
and BITWISE-SHIFT-REQUALIFICATION.json in the compact candidate directory.
These checks supplement, but do not replace, full source and installed-tool
acceptance.


### Two accepted compiler roots on compact candidate

The compact candidate completed the guarded ast-gosub.bas all-engine run with
113 warnings, one accepted semantic model, zero operational errors and no
pinned-input drift. Together with the earlier ast-helper.bas receipt, the
hash- and command-checked coverage report now has two accepted roots.

The same candidate also passed the preserved Win64 divide-zero (13 sites),
taint-storage (15 sites), and invalid-shift (10 flow plus two physical include
sites) checks. Exact receipts are in the compact staging directory.

The third captured Make-selected root, ast-misc.bas, is now running as
all-engine-root/root-003. Current COVERAGE.json reports two accepted, one
incomplete and 221 not run. The compiler Make graph and hashes must be
refreshed before final full-tree acceptance.

## 2026-11-01: null and uninitialized storage integration

The shared source now includes the null-storage and uninitialized-storage
analyzers, including the definite-initialization alias correction. The guarded
combined candidate is
`C:\Users\admin\.codex\staging\fblint-null-init-integration-20261101\fb_linter-null-init-candidate.exe`
(SHA-256 `C68D45C57322061E1B836E7001D18C1172B40DC2D79668FFF6747970ECCF55E5`).
Its source pins and selected include paths were verified during compilation.
Registry verification reports 414 checks; the rule catalog reports 863 rules.

Against installed semantic compiler SHA-256
`94A955CB1EBE0023465258EC1D1902DF34E34821535417A141CDD96CAD688EEC`,
null-storage qualification passed five behavior cases and seven fail-closed
cases; uninitialized-storage passed eight behavior and four fail-closed cases.
The retained null boundary bundle required a private path-only rebase before
its fail-closed tests could exercise their intended mutations.

The separate private semantic compiler SHA-256
`F84EAC3562D91FDE4F2BBE2E8FA21840EFA0BFE8D00A98D9B0798933DE1865F7`
misses the expected IIf-selected pointer-return finding in the null-flow
fixture. The pair is not fully qualified. No executable was installed and no
upstream inventory completion was credited for these packets.

## 2026-11-01: cross-pointer and String handoffs

Integrated the private crosspointer-transmute and redundant-string-cstr
analyzers. The latter became `FBL-STR-042`, because its proposed
`FBL-STR-036` was already owned by the trivial-regex rule. The guarded combined
candidate is
`C:\Users\admin\.codex\staging\fblint-cross-cstr-20261101\fb_linter-cross-cstr-candidate.exe`
with SHA-256 `EF963B303A8E5C1DDD052AF69DD92D14933D05D5E7D2A7D72F9C916CB02246FC`.
The shared registry verifies 416 checks and 122 analyzer rules; the rule
catalog verifies 865 IDs. Existing engine assignments did not change.

The cross-pointer qualification passed the six text/binary target combinations,
parallel and engine checks, physical positive and negative cases, and atomic
missing-capability refusal. The String qualification passed 19 cases including
physical sites, macro and suppression controls, target models, discovery, and
missing-capability refusal. A focused FBL-STR-035/FBL-STR-036 comparison was
identical before and after integration. On both worker fixtures, an unrelated
process-path analyzer refuses the default full-analysis run because its
original address inputs cannot be closed. The previous candidate reproduces
the same refusal; the default checks therefore establish parity, not a clean
full-analysis pass. No installed binary or inventory status was changed.

The earlier compact candidate's third all-engine root, `ast-misc.bas`,
completed with 251 warnings and one operational error: `SizeOf query coverage
is incomplete`. Its source and tool pins did not drift. It is not an accepted
root and needs compiler-fact investigation before full-tree qualification.

## 2026-11-01: null-flow IIf provenance reconciliation

The null-flow analyzer now follows multiple compiler-linked IIf provenance
wrappers only when type, statement, and source range match, stopping at the
original intrinsic marker. The previous candidate missed an expected pointer
return when the reconciled producer added an extra wrapper. The guarded
candidate is
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101\fb_linter-null-iif-candidate.exe`
(SHA-256 `19C010741EEC888148A4270FE41AEBDF98E18A06D9EF4E3FC323757B77924B8B`).
The five-case null-storage suite passed with both installed and reconciled
semantic producers; seven retained-bundle fail-closed cases also passed. The
source fix is integrated and the 416-check registry remains consistent.

The reconciled producer also accepted both new worker fixtures in default
analyzer mode with zero operational errors, resolving their earlier
installed-producer closure-fact limitation for that producer. The failed
`ast-misc.bas` SizeOf coverage check remains separate and unresolved.

The `ast-misc.bas` SizeOf refusal has been reduced to the private fixture
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101\ast-misc-facts\sizeof-with-repro.bas`.
Both installed and reconciled semantic producers mark the containing statement's
`parsed-expression-inputs` unavailable. A direct-member variant does the same,
so `WITH` alone is not the cause. The retained full-root text model is 77 MB;
its single SizeOf query is expression 5653, owned by statement 32503. The
statement exported two original operands but did not certify their completeness.
The rule's fail-closed response remains in place; the exact producer-side
missing-input cause has not yet been established.

Further reduction found unavailable statement input coverage even for direct
record-field assignment without a call or SizeOf. The same SizeOf expression
in a local initializer has available statement coverage. A private compiler
instrumented only in its staged semantic-model object reported
`DEBUG_MISSING_PREFIX statement=49` for the direct-field case. The current
producer's prefix exporter marks statement inputs missing when its active source
start is absent; the expression layer also has an explicit assignment-target
fallback, which needs investigation against the pinned producer sources before
any change. Instrumented compiler SHA-256:
`9B575251EA9CDE0251F056F8C99F8808ACD08E55CC02372C622A68FF8EC1EDFD`.
The shared compiler checkout was not modified.

On candidate `19C010741EEC888148A4270FE41AEBDF98E18A06D9EF4E3FC323757B77924B8B`
and reconciled producer `F84EAC3562D91FDE4F2BBE2E8FA21840EFA0BFE8D00A98D9B0798933DE1865F7`,
FBL-PTR-054 reported exact fixture lines 18-21 and FBL-STR-042 reported exact
lines 19, 26, 27 and 28, each with an accepted model and no operational errors.

The latest `19C010...B8B` candidate passed `test_product_cli.ps1` and the
complete `test_product_engines.py` suite against the reconciled producer. The
latter covered product defaults and partitioning, provider gates, suppression,
cache isolation, worker parity, and five existing semantic fixtures; its
hash-pinned receipt is
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101\PRODUCT-ENGINES.json`.
The three product names used hard links to one candidate image.

## 2026-11-01: staged compiler coverage repair

Instrumented private producer `39F6850C919EE4E1910E846FEEF7893DDA5A64A404E353B31F135AF3AD196DDA`
confirmed that optional member-prefix bookkeeping calls the ordinary expression
exporter before checking for an active expression. This marks a field assignment
statement incomplete even when no expression range exists for that optional
observation. A private ordering fix checks the active range first; it preserves
the missing-input behavior of the ordinary exporter and does not change shared
compiler source. Candidate producer SHA-256:
`5EB12C9D32C32522DBFE71E4519CE5C5D1DF72AF44ACF2E951476A0EA4DF6FDC`.

Five reduced fixtures now have available statement coverage. Their EX and
size-query expression facts are identical before and after the fix. The full
`ast-misc.bas` text models differ only in two temporary output paths and 13
statement input flags changing from unavailable to available. On the existing
SizeOf probe, both producers yield the same 30 ordered findings; the null-flow
five-case qualification passes with the fixed producer. A guarded targeted
`FBL428` scan of `ast-misc.bas` passed with one accepted semantic model, no
findings, no operational errors and no input drift. This is targeted evidence,
not a full-engine or current-tree acceptance claim.

The prior return-copy completion worker's compiler additions are now being
composed with this private fix. Its existing-ID consumer has been rebased onto
the latest shared linter, parsed and strict-linted; neither piece is adopted
or installed. The guarded compiler build waits for its 5.5 GiB start headroom.

Additional coverage-fix qualification: the private compiler source passes
strict source-only lint. The reduced field-assignment fixture has available
statement coverage on Win32 and Linux as well as Win64. The product CLI
regression suite passes using the `19C010...B8B` linter candidate and the
`5EB12C...F6FDC` private compiler. These controls do not replace full-engine
compiler-root qualification or authorization to modify the shared compiler.

The seven retained coverage-repair controls now have a hash-pinned receipt at
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101\ast-misc-facts\COVERAGE-FIX-TESTS.json`.
A separate return-copy combined-pair controller was verified against the older
worker-qualified pair: exact 16 probe and five shape sites passed on both Win64
and Linux. Its baseline receipt is
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101\return-copy-consumer\CONTROLLER-BASELINE.json`.
The new combined compiler build remains live under its memory guard; this
baseline is not evidence for that pending compiler or consumer.

## 2026-11-01: pending inventory evidence and Boolean requalification

Corrected the descriptions of `crosspointer_transmute`,
`readability-redundant-string-cstr`, and the two
`readability-implicit-bool-conversion` aliases to identify their integrated
shared-source implementations and focused evidence. All four retain their
existing deferred dispositions and no inventory coverage count changed.
The exact row-only updates and before/after hashes are recorded in
`PENDING-INVENTORY-UPDATE.json` and `PENDING-BOOL-INVENTORY-UPDATE.json` under
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101`.

Against linter `19C010...B8B` and private coverage-fixed compiler
`5EB12C...F6FDC`, FBL-BOOL-042 reported the worker oracle's exact 23 sites on
Win64, Win32 and Linux, each with one accepted model and zero operational
errors. See `IMPLICIT-BOOL-REQUALIFICATION.json` in the same staging directory.
The combined return-copy compiler build remains under its headroom guard.

The unsafe-functions policy `FBL-API-050` was rechecked against the latest
`19C010...B8B` linter and private coverage-fixed `5EB12C...F6FDC` compiler.
All 69 source-oracle sites matched on both Win64 and Linux with accepted models
and zero operational errors. This policy addresses clang-tidy
`bugprone-unsafe-functions` and the `cert-msc24-c` / `cert-msc33-c` aliases;
no inventory disposition or installed coverage is claimed yet. The exact pins
and results are in `UNSAFE-FUNCTIONS-REQUALIFICATION.json` under
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101`.

A fresh manual-range integration run against linter `19C010...B8B` and private
compiler `5EB12C...F6FDC` passed the worker's exact sites: eight probe and 14
boundary findings on both Win64 and Linux. The existing controller did not pin
its inputs across this run, so this is a focused observation rather than a
hash-pinned release receipt.

The manual-range integration controller was rerun with before/after pins for
its two fixtures, controller, linter, and compiler. All four Win64/Linux probe
and boundary cases passed; the superseding hash-pinned receipt is
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101\MANUAL-RANGE-REQUALIFICATION.json`.

The guarded private compiler combining the coverage repair and return-copy
producer facts completed without reported input drift. Its SHA-256 is
`AAF8A85C961C0A69AE4CC8F251B27409DDF8F2E2AB2A8E75D5223D399C57916A`.
The corresponding current-source return-copy consumer build is underway. No
shared compiler source or installed binary has been changed.

## 2026-11-01: combined return-copy pair qualification

The private compiler combining return-copy facts and the member-prefix coverage
repair built as SHA-256
`AAF8A85C961C0A69AE4CC8F251B27409DDF8F2E2AB2A8E75D5223D399C57916A`.
The rebased private return-copy consumer built as SHA-256
`05720EF0C99783F91CEC4B7D5AB60ED915255E32436825EB337B180B5DF7557F`.
Both guarded builds recorded no input drift. The pair matched all 16 probe and
five shape sites on Win64 and Linux, passed the healthy-model and 20 damaged,
reduced-model and stale-source controls, passed the five-case null-storage
suite, and passed the product CLI suite. The staged metadata describes the
broader return-copy rule; its generated ID catalog is byte-identical to shared
source and the check registry remains at 416 checks. Exact pair and contracts
receipts are in
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101\return-copy-consumer`.

An all-engine `ast-misc.bas` root scan on that exact private pair is running
under `return-copy-consumer\ast-misc-full`; its accepted semantic model has
been read and analysis is in progress. It is not yet a completed root. The
shared compiler and installed linter have not been changed.

The combined return-copy pair also matched the same 16 probe and five shape
sites on Win32 and on Win64/GAS64. Its 12-case protocol suite passed explicit
selection and engine ownership, source-preserving fix mode, include attribution
and suppression, remapping, UTF-8 BOM, and one/four-worker parity. Receipts are
`WIN32-QUALIFICATION.json`, `GAS64-QUALIFICATION.json`, and
`contracts\RETURN-COPY-PROTOCOL01.json` under the staged return-copy consumer.
The combined pair also passed pinned rechecks of the Boolean conversion, unsafe
functions, and manual range packets. Their receipts are
`IMPLICIT-BOOL-COMBINED.json`, `UNSAFE-FUNCTIONS-COMBINED.json`, and
`MANUAL-RANGE-COMBINED.json` under `fblint-null-iif-20261101`.
The product-engine suite and all-engine ast-misc root remain active; neither
is yet credited as complete.

The combined `05720E...7557F` linter and `AAF8A8...7916A` compiler pair passed
`test_product_engines.py` in full: product partition and provider gates,
cross-product finding/artifact caches, suppression and audit policy, and all
five semantic fixtures. Its hash-pinned receipt is
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101\return-copy-consumer\PRODUCT-ENGINES.json`.
The ast-misc all-engine scan remains active and is not yet credited.

The full all-engine `ast-misc.bas` scan on the exact combined pair completed:
one accepted semantic model, 251 ordinary warnings, zero operational errors,
zero exit status, and no drift among its pinned root and binaries. This is the
first accepted captured Make-selected root for this exact pair, not a claim of
whole-tree acceptance. The hash-checked `COVERAGE.json` currently reports one
accepted root, one incomplete root, 219 not run, and three whose captured source
hash changed. The captured Make graph and source pins must be refreshed before
final whole-tree qualification. The next guarded all-engine scan,
`ast-gosub.bas`, is running under `ast-misc-full\root-001`.

On the exact combined return-copy pair, FBL-PTR-054 passed its full 17-case
matrix, including Win64/Win32/Linux text and binary models, exact findings,
clean default-off behavior, no-fix, negative controls, and atomic refusal.
FBL-STR-042 passed its 19-case focused replay, including physical sites,
suppression, macro exclusion, Win32/Linux models, clean default-off behavior,
text transport and atomic refusal. Receipts are under
`return-copy-consumer\cross-qualification` and
`return-copy-consumer\cstr-qualification` in the private staging directory.

The guarded all-engine `ast-gosub.bas` scan on the combined pair completed
with one accepted semantic model, 113 ordinary warnings, zero operational
errors and no root/binary pin drift. Hash-checked coverage of the captured
224-root Make graph is now two accepted, one incomplete, 218 not run and three
source-changed. The next scan, `ast-helper.bas`, is running under
`return-copy-consumer\ast-misc-full\root-002`; it is not yet credited. These
receipts are scoped to the private compiler snapshot and must be reconciled
with a fresh current Make graph before any whole-tree acceptance claim.

A fresh read-only `make -qp` capture still selects 224 compiler roots. No roots
were added or removed since the earlier capture; three root hashes changed.
`CURRENT-MAKE-ROOTS.json` and `return-copy-consumer\COVERAGE-CURRENT-MAKE.json`
under `fblint-null-iif-20261101` report two root/binary-pinned accepted scans,
one incomplete and 221 not run. These scans use a private compiler snapshot,
and their receipts do not pin every included compiler file; neither fact is
current-tree whole-compiler acceptance.

The completed ast-gosub timing receipt records about 128 seconds producing the
semantic model and 162 seconds in semantic graph processing. A guarded `-O 2`
consumer build is staged for a bounded performance and output-parity check
after the active root completes; no additional build has been started yet.

On the combined `05720E...7557F` / `AAF8A8...7916A` pair, the branch-clone
completion controller passed all seven fixtures and 19 expected sites on each
of Win64 and Linux. The controller, pair and fixture hashes were checked
before and after; see `return-copy-consumer\BRANCH-CLONE-COMBINED.json`.
A full-model comparison receipt, `AST-MISC-MODEL-COMPARISON.json`, now asserts
that the private coverage repair changed only two temporary output path rows
and 13 unavailable-to-available statement-coverage rows, including the formerly
blocked SizeOf statement. This does not establish whole-compiler acceptance.

On the combined private pair, the divide-by-zero storage completion controller
matched all 13 expected sites on Win64 and Linux, and the taint-storage
controller matched all 15 expected sites on both targets. Before/after hashes
for the pair, controllers and fixtures are in
`return-copy-consumer\DIVIDE-ZERO-COMBINED.json` and
`return-copy-consumer\TAINT-STORAGE-COMBINED.json` under
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101`. These are focused
packet checks, not release or whole-project acceptance.

The combined private pair passed boxed-local integration: seven exact probe
sites on each of Win64 and Linux, two physical-location sites and one union
control, plus the source-only negative. Pair, controller and fixture hashes
were checked before and after; see
`return-copy-consumer\BOXED-LOCAL-COMBINED.json`. The upstream Clippy row
remains deferred until release acceptance and installation.

The guarded all-engine `ast-helper.bas` scan completed on the combined private
pair with one accepted model, 178 warnings, one information finding and zero
operational errors. Its root and binary pins did not drift. The refreshed
Make-root report now shows three scoped accepted roots and 221 not run; the
private compiler and all includes still require final current-tree
reconciliation. The staged `-O 2` comparison build has been launched under the
same memory/disk guard and is currently waiting for start headroom.

The already-integrated FBL-DOC-025 private-item documentation handoff was
rechecked against the combined `05720E...7557F` / `AAF8A8...7916A` pair. Its
worker oracle's exact 19 native fixture sites passed on both Win64 and Linux,
with accepted models, zero operational errors, and stable tool/fixture hashes.
The receipt is `return-copy-consumer\PRIVATE-DOC-COMBINED.json` under
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101`. This is focused
qualification, not installation or inventory closure for Clippy
`missing_docs_in_private_items`.

FBL-DOC-025's additional worker control suite passed 39 damaged-model, policy,
source-preservation, and neighboring-documentation checks on the combined
private pair. The staging controller used the original neighbor fixture path;
the initial attempt with an invalid staging-relative path was not credited.
Its receipt is `return-copy-consumer\private-doc-qualification\PRIVATE-DOC-CONTROLS01.json`
under `C:\Users\admin\.codex\staging\fblint-null-iif-20261101`.

On the combined private pair, FBL-BOOL-045 matched the existing worker oracle
at lines 14, 16 and 20 on Win64 and Linux, with accepted models and zero
operational errors. The source and both binaries remained hash-stable; see
`return-copy-consumer\IIF-COMBINED.json` under
`C:\Users\admin\.codex\staging\fblint-null-iif-20261101`. This is a focused
recheck, not release acceptance for Ruff RUF034.

FBL-NUM-060's 15-model worker matrix was requalified on the combined pair.
The first replay found the old worker's `SignedDestination` quiet expectation;
the integrated rule intentionally broadened this case earlier in this log to
cover unsigned subtraction wrapping before a signed conversion. The isolated
fixture copy was updated to mark that one approved finding. All 15 models then
passed with 93 expected findings across Win64, Win32 and Linux; the original
worker fixture and oracle remain unchanged. The exact input pins and results
are in `return-copy-consumer\num060-qualification\INVERTED-SUBTRACTION-RULE01.json`.

The combined pair also passed all 18 FBL-NUM-060 option, binary-transport,
stale-input and damaged-model controls. This follows the 15-model,
93-finding replay using the isolated updated signed-destination oracle. The
hash-pinned control receipt is
`return-copy-consumer\num060-qualification\INVERTED-SUBTRACTION-CONTROLS01.json`
under `C:\Users\admin\.codex\staging\fblint-null-iif-20261101`.

The optional optimized-consumer build never started because physical memory
remained below its start threshold. Its own idle guard was stopped after
verifying it had no child process, so the existing qualified-pair corpus scan
could continue without competing builds; `optimized\NATIVE-BUILD.json` records
`cancelled-before-start`.

The next Make root, `ast.bas`, uses a stronger before/after snapshot of 4,148
configured compiler source, include, and Make files. Its first attempt stopped
before starting the linter because `ast-node-proc.bas` had changed since the
snapshot; the pre-run refusal is retained as `root-003\PRE-RUN-DRIFT.json`.
A refreshed input snapshot was captured, its Make root hash confirmed, and the
same root was then started under the resource guard. A fresh Make database
still selects 224 roots, with three root hashes changed from the original
capture. `COVERAGE-CURRENT-MAKE-02.json` reports three scoped accepted roots,
one incomplete and 220 not run. No current-tree compiler build or installed
release is implied.

The combined private pair passed the invalid shift-count completion controller:
two fixtures and 12 expected sites on each of Win64 and Linux, including the
physical include case. Pair, controller, BASIC fixture and BI include hashes
were checked before and after; see `return-copy-consumer\BITWISE-SHIFT-COMBINED.json`
under `C:\Users\admin\.codex\staging\fblint-null-iif-20261101`.

The combined private pair also found all eight expected mixed read/write sites
on each of Win64 and Linux, with accepted models and no operational errors.
The pinned receipt is `return-copy-consumer\MIXED-READ-WRITE-COMBINED.json`
under `C:\Users\admin\.codex\staging\fblint-null-iif-20261101`. The older
malformed-model controller initially could not parse newer module metadata;
a separate run uses a pinned copy of the current sidecar reader. Its controls
are not counted until that run finishes successfully.

The updated mixed read/write contract run completed: one healthy wire
round-trip and 14 malformed or unavailable-contract controls passed. The
isolated controller uses a pinned current sidecar reader and corrupts an
actually emitted direct-write fact. No pinned inputs changed. The receipt is
`return-copy-consumer\mixed-qualification\CONTROLS-CURRENT-READER-03.json`
under the staging directory above.

The combined return-copy pair passed a fresh live-compiler aggregate borrowed
pointer check: all 15 worker-marked findings matched by rule, line and column
on both Win64 and Linux. The fixture, qualification controller and both
executables were pinned before and after. The receipt is
`return-copy-consumer\DANGLING-HANDLE-COMBINED.json` under the staging directory
above. This focused check does not replace the worker's wider 20-case suite or
establish whole-tree acceptance.

The combined pair also passed the dangling-handle regression and physical
include fixtures on Win64 and Linux: seven and two marked findings respectively,
with rule, line, column and source-file attribution checked. Fixture, controller
and executable hashes remained stable. See
`return-copy-consumer\DANGLING-PATHS-COMBINED.json` in the staging directory.

The all-engine `ast.bas` run completed with one accepted semantic model, 121
warnings and one operational error. All 4,148 compiler inputs and the tested
executables matched their before-run hashes. `FBL428` refused because SizeOf
query coverage was incomplete; this is an unresolved producer/consumer boundary,
not a clean root or evidence that the SizeOf rule passed. The failed receipt and
output are in `return-copy-consumer\ast-misc-full\root-003`. To continue the
compiler campaign, subsequent explicitly marked runs may exclude FBL428; those
runs only cover the remaining enabled rules and cannot close this exception.

The combined pair also passed the saved dangling-handle replay: 19 cases including
live compilation, stored models, transport, jobs, refusal and source lint. The
source-writing `--fix` case was omitted. The budget-specific case used the
separate worker budget binary, whose hash is in
`return-copy-consumer\DANGLING-REPLAY-COMBINED.json`.

The next Make-selected root, `ast/nodes/ast-node-addr.bas`, started under the
same memory, disk and 4,148-file before/after guards with FBL428 explicitly
ignored. `return-copy-consumer\ast-misc-full\root-004\RUN.json` records the
command, exception and live status. Its result will represent the enabled
rules only; the prior `ast.bas` failure remains unresolved.

A separate native-argument investigation found that FBL-API-003 emits no
finding for a ByRef String used only as a ByVal String argument. A native runtime
control confirms the ByVal callee changes its own copy while the ByRef negative
control changes its caller. The candidate's missing advice is an observation,
not yet proof that the old datatype ordinals are the sole cause. A private
helper overlay now resolves the formal type through module-owned Y facts;
strict lint of the helper and runtime fixture returned zero findings, and a
pinned guarded build has been prepared under
`return-copy-consumer\native-argument-investigation`. The active root scan
retains the build slot. The repair is uncompiled and unqualified; shared source
and the installed executable have not changed for this investigation.

The argument probe's freshly exported model confirms that its selected ByVal
String formal has datatype 19 and its own Y table identifies 19 as `string`;
the old helper compares against the legacy string ordinal 17. This establishes
the ordinal mismatch in that model, although an end-to-end candidate replay is
still required to establish whether this is the only reason the advice is absent.
The small model is retained in `return-copy-consumer\native-argument-investigation`.

Correction to the native-argument investigation: the original probe used public
interfaces, which FBL-API-003 intentionally excludes. After changing the probe
to private routines, the existing combined candidate correctly reports the
copy-only String parameter and a scalar positive control, and does not report
the mutating ByRef control. The prior absence of advice is not a demonstrated
defect. The prepared type-name patch is unproven and will not be built or adopted
on this evidence. The datatype ordinal mismatch remains an observation for a
future qualifying case that actually exercises that branch.

The guarded `ast-node-addr.bas` scan completed with FBL428 explicitly excluded:
118 warnings, one accepted model, zero operational errors, exit zero, and no
changes to the 4,148 pinned compiler inputs or executables. Receipt and full
output are in `return-copy-consumer\ast-misc-full\root-004`. This is a scoped
pass for the remaining enabled rules, not a pass for FBL428 or the full tree.

The corrected private-interface probe also covers a record String field passed
by value and the corresponding mutable-reference control. The existing pair
reports the copy-only field and leaves the mutation unreported; the expanded
fixture compiled, ran, and passed strict lint without findings. No speculative
argument helper patch was promoted.

`COVERAGE-CURRENT-MAKE-03.json` now accounts for all 224 manifest roots: three
previously scoped accepted, one FBL428 operational failure, one pass excluding
FBL428, one running with that exclusion, and 218 not yet run. The running root
is `ast-node-arg.bas` under `ast-misc-full\root-005`; its receipt has the command,
input guard and scope.

The corrected ByVal String and record-field control was replayed against fresh
Win64 and Linux models with exact three-site matching, runtime success, strict
source lint and before/after hashes. Its receipt is
`return-copy-consumer\BYVAL-STRING-EXISTING-COMBINED.json`. This confirms the
existing behavior for these cases; it does not qualify the speculative helper
patch or account for all possible string argument shapes.

A serial Make-root campaign controller is prepared at
`return-copy-consumer\run_root_campaign.py`. It records the FBL428 exclusion,
checks each root against the pinned Make manifest, runs one existing guarded
root controller at a time, and stops on the first new failure or input drift.
It has passed syntax checking and refused to start while root-005 is active.
The controller has not yet been used for a full root.

Six stale upstream inventory rationales were reconciled with the actual shared
source and private-pair evidence: dangling handles, unsafe functions and both
CERT aliases, inverted saturating subtraction, and mixed read/write expressions.
No disposition or FblintRule field changed, so this is not a backlog reduction
or a claim of installation. The bounded before-images, inventory hashes and
field-preservation check are in
`return-copy-consumer\INVENTORY-RATIONALE-RECONCILIATION.json`.

The combined private pair requalified FBL-SEC-029 against the original
setgid/setuid seven-site oracle on Win64 and Linux with jobs 1 and 4. All four
models were accepted with no operational errors and exact line/column matches;
the fixture, worker oracle, controller and both binaries remained hash-stable.
The receipt is `return-copy-consumer\SETGID-ORDER-COMBINED.json`. This does not
claim full interprocedural credential-flow coverage or installed release status.

The deferred setgid/setuid and boxed-local inventory descriptions now record
their integrated shared-source providers and focused private-pair evidence.
Dispositions and rule mappings remain unchanged; the bounded before-images and
CSV preservation check are in
`return-copy-consumer\INVENTORY-RATIONALES-SETGID-BOXED.json`.

The combined private pair also requalified FBL-LIFE-005 on fresh Win64 and
Linux models with jobs 1 and 4. All four worker-marked significant-drop sites
matched in each run with accepted models, no operational errors and stable
fixture, controller and binary hashes. The bounded receipt is
`return-copy-consumer\SIGNIFICANT-DROP-COMBINED.json`.

The combined-pair FBL-LIFE-005 replay also passed its default-off and explicit
ignore boundaries on Win64 and Linux: all four accepted models had zero
findings and no operational errors. Pinned evidence is
`return-copy-consumer\SIGNIFICANT-DROP-CONTROLS-COMBINED.json`.

A fresh catalogue check exposed a shell-dependent sort: Windows PowerShell 5
and PowerShell 7 ordered the same 865 rule IDs differently. The generator now
uses ordinal ordering, which matches the existing catalogue and RULES.md byte
for byte. Both PowerShell versions pass the shared-source `-Check`; the check
registry also matches 416 checks and 122 analyzer rules. The small source preimage
and hashes are in `return-copy-consumer\catalog-investigation`; no compiled
source or installed executable changed for this repair.

`ast-node-arg.bas` finished with an accepted model, 292 warnings and zero
operational errors, but failed the before/after input guard: the concurrent
compiler owner changed `backend\c\c-abi-parameters.bi` and
`driver\fbc-compile.bas` during the run. It is recorded as drifted, not as a
clean root. A new 4,148-file input snapshot and Make database were captured;
the Make graph still has 224 roots. `ast-node-assign.bas` is now running under
`ast-misc-full\root-006` with FBL428 excluded and the refreshed snapshot. The
prepared serial controller remains stopped because its prior-root success
precondition was not met; it must not silently credit or retry the drifted root.

`COVERAGE-CURRENT-MAKE-04.json` reconciles the refreshed 224-root graph:
three earlier scoped accepted roots, one FBL428 failure, one pass with FBL428
excluded, one input-drifted root, one running root and 217 not run. The serial
controller now uses this snapshot and root-006 as its precondition, and refuses
to start while that root is active. The drifted root is retained as an exception
rather than treated as accepted or silently retried.

A current inventory count after the rationale-only corrections is 441 open
entries: 259 partial and 182 deferred. The earlier 440 count in this historical
log is superseded. No status was changed by the rationale corrections.

A process-aware handoff is active for root-006. It waits on the exact linter
process handle, then requires the existing controller to record a successful
terminal receipt before invoking the serial campaign. Drift, failure or a
missing terminal receipt stops the handoff for inspection; it does not restart
the root. The watcher is `return-copy-consumer\wait_and_run_campaign.py` and
its state is `ROOT-CAMPAIGN-WATCH.json` in that directory.

The combined private pair requalified the ignored-parameter documentation
handoff against fresh models: 30 exact FBL-DOC-029/030 sites on both Win64 and
Linux, plus five encodings, three legacy dialects and Win32. The latter nine
configurations matched 258 expected findings. All inputs remained pinned and
models were accepted without operational errors. Receipts are
`return-copy-consumer\IGNORED-DOC-COMBINED.json` and
`return-copy-consumer\IGNORED-DOC-MATRIX-COMBINED.json`. This complements, but
does not replace, the original worker's transport, cache and refusal controls.

The combined pair also matched all 30 ignored-documentation sites using a
fresh binary semantic model and fresh Clang and LLVM backend models. Each model
was accepted without operational errors, and its hash was verified before and
after consumption. Scratch models were removed after the checks; their hashes,
source pins and reproducible controller are in
`return-copy-consumer\IGNORED-DOC-TRANSPORT-COMBINED.json`.

The worker's ignored-documentation refusal and option suite was replayed on the
combined pair using copied fixtures and a fresh model. All 36 controls passed,
including damaged or missing evidence, stale source, rule selection and invalid
configuration, with before/after hashes unchanged. The original worker files
were not modified. The bounded receipt is
`return-copy-consumer\ignored-doc-controls\PINNED-CONTROLS.json`.

The combined pair passed 13 additional ignored-documentation scope controls,
including override ownership, anonymous formals, varargs, block comments,
physical include attribution, suppression, source encodings and jobs 1/4.
Neighboring DOC-025/028 controls were omitted from this replay and are tracked
separately. Generated fixture and input hashes are in
`return-copy-consumer\ignored-doc-scope\IGNORED-DOC-SCOPE01.json`. Source-only
strict lint of 14 private fixtures reported two intentional FBL004 encoding
warnings on the Unicode and legacy-encoding controls, and no errors. An initial
semantic directory lint was stopped to avoid competing with the guarded root.

`ast-node-assign.bas` completed with FBL428 excluded: 156 warnings, an accepted
model, zero operational errors and no input drift. The process-aware handoff
started the serial campaign on `ast-node-bop.bas`; the earlier drifted
`ast-node-arg.bas` remains unaccepted. Separately, an O2 build of the same
private linter source graph started under the memory and disk guard to test
whether the remaining long scans can be shortened. It has not completed and
will require its own qualification; existing receipts remain bound to the
unoptimized binary.

The private O2 linter build completed without source drift; its SHA-256 is
D7EE223496886A9388AEC97F1DB21885308123052008B19AF32E1DA041D38287. On the
combined compiler it matched 16 return-copy probe and five shape sites on both
Win64 and Linux. Its product-engine suite is still running; partition, provider,
cache and suppression controls and the first three semantic fixtures have passed.
The serial compiler campaign remains on the previously qualified binary; no
speed claim or installed promotion is made yet.

Separately, the existing combined pair matched all 13 constructor-documentation
sites on Win64 and Linux. The pinned receipt is
`return-copy-consumer\CONSTRUCTOR-DOC-COMBINED.json`.

The O2 private candidate passed the complete product-engine suite (416
registered checks and 16 recorded contract cases) and the product CLI suite.
The second CLI run pinned its test script, shell, compiler and executable before
and after; receipt `optimized-v2\PRODUCT-CLI.json`. The engine receipt is
`optimized-v2\PRODUCT-ENGINES.json`. These and the four return-copy oracle
cases do not establish whole-tree acceptance or a speed improvement. The
serial campaign continues with the original candidate.

The O2 private candidate additionally matched the setgid/setuid seven-site and
significant-drop four-site oracles on Win64 and Linux at jobs 1 and 4, and the
ignored-documentation 30-site oracle on both targets. Each receipt pins the
candidate, producer, controller and fixture under `optimized-v2`. These are
focused qualification results, not a real-root speed measurement or promotion.

The optimized private pair passed the return-copy contract replay: one healthy
round trip and 20 damaged, missing, reduced or stale-model cases. It also passed
12 protocol cases covering ownership, source preservation, physical locations,
includes, suppression, worker parity and UTF-8 BOM input. Input hashes did not
change. Receipts are under `optimized-v2\contracts`; the binary remains private
and has not yet been compared on a real compiler root.

An alternating four-run comparison of the unoptimized and O2 binaries on one
pinned saved documentation model produced identical 30 findings. Timings
were 4.343 and 5.041 seconds unoptimized, 4.480 and 4.830 seconds optimized;
this small sample overlaps and is not evidence of a real compiler-root speedup.
Inputs and timings are in `optimized-v2\DOC-BUNDLE-BENCHMARK.json`. The serial
compiler campaign remains on its existing binary.

A live coverage refresh now incorporates root-006 and the serial campaign
without crediting its active root. It verifies terminal receipts and opens the
active process handle before marking a root running. Current counts are three
earlier scoped accepted roots, two accepted with FBL428 excluded, one failure,
one input-drifted root, one running and 216 not run. The refresh controller and
result are `return-copy-consumer\refresh_live_coverage.py` and
`return-copy-consumer\COVERAGE-CURRENT-LIVE.json`.

The optimized private pair passed the return-copy Win32 and Win64 GAS backend
replays as well: the 16 probe and five shape sites matched in each case, with
accepted semantic models and stable pinned inputs. Receipts are
`optimized-v2\WIN32-QUALIFICATION.json` and
`optimized-v2\GAS64-QUALIFICATION.json`. These are target/backend checks, not
native runtime or installed-release acceptance.

The long-running `ast-node-bop.bas` analysis was sampled briefly with the local
Windows debugger and detached without stopping the scan. One stack showed the
assertion-policy query validating a second semantic model, specifically
binary-field decoding during declaration-type indexing. Later samples landed in
runtime string functions and did not expose a reliable caller. These snapshots
identify work being performed but do not prove an infinite loop or quantify a
hotspot. The observed model file was about 34 MB. Evidence is under
`ast-misc-full\campaign-008\STACK-INITIAL-OBSERVATION.txt` and the two raw
stack samples. No performance fix or speed claim has been made.

The sampled `ast-node-bop.bas` run subsequently completed: its accepted model
produced 279 warnings and 17 informational findings, with zero operational
errors, FBL428 excluded and no compiler-input drift. The serial controller
started `ast-node-branch.bas`. The live coverage ledger now records three
earlier scoped passes, three passes with FBL428 excluded, one failure, one
drifted root, one running and 215 not run. The previous stack sample therefore
identified an expensive in-progress assertion-model validation, not a proven
hang.

A temporary hard link to the running next root's 14,077,462-byte binary query
model allowed a bounded decoder experiment without duplicating its data. A
small probe using the shared binary reader decoded 463,015 records and verified
its END framing in each of four runs. O0 times were 1.701 and 1.721 seconds;
O2 times were 1.607 and 1.716 seconds. Strict source-only lint passed with no
findings. This measures sequential field decoding only, not graph validation or
full lint, and does not explain the long validator runtime by itself. The
captured link was removed after testing; pins and timing are in
`return-copy-consumer\decoder-probe\DECODER-BENCHMARK.json`.

The completed `ast-node-bop.bas` timing record reports four semantic token
models, about 711 seconds in accumulated schema-graph validation and 1,538
seconds total. These timings overlap other phases and are not additive. Source
inspection found that FBL-BOOL-014 disabled-assertion comparisons and the
FBL-TEST assertion policies can each call `QueryAssertionConditions` for the
same primary model. This is a candidate for eliminating duplicate replay, but
no cache was added: it must preserve model identity, selected configuration,
compiler identity and source-freshness refusal if inputs change between checks.
The sequential-decoder microbenchmark does not measure that validation path.

A native argument-preserving compiler proxy confirmed duplicate assertion
queries on a healthy minimal fixture. With FBL-BOOL-014 and FBL-TEST-001 both
selected, the combined candidate accepted the model, reported the expected
Boolean finding and made two separate `-eassert` compiler calls for the same
source and options. The fixture and proxy passed strict source lint and C
compiler warnings-as-errors respectively; source, tools and proxy hashes stayed
stable. See `return-copy-consumer\assertion-query-probe\simple\QUERY-OBSERVATION.json`.
The proxy changes compiler executable identity, so a future optimization still
needs full equivalence and freshness tests on the direct compiler path.

Two broader exploratory probes were not accepted: one folded expression lacked
a selected compiler tree, and the copied upstream assertion fixture failed
non-assertion replay equivalence with both proxy and direct compiler. Their
failed receipts are retained in `assertion-query-probe` and `worker`; no result
was credited and no cache or relaxation was applied.

`ast-node-branch.bas` completed with FBL428 excluded: an accepted model, 115
warnings, no operational errors and no input drift. The serial controller
started `ast-node-call.bas`; refreshed live coverage records four passes with
the exclusion, three earlier scoped passes, one failure, one drifted root,
one running and 214 not run.

A private assertion replay-cache candidate was built to test eliminating the
confirmed duplicate query. The first version checked source fingerprints and
compiler digest but did not account for a newly shadowing include; it is not
eligible for adoption. The second version also uses the existing dependency
manifest verifier, including include resolution, and built without source
drift (SHA-256 04DB742910B25BF216C77344096F72B30FBD88FDB5E2C25049AA21C538860C5A).
Its healthy probe reported the same Boolean finding while making one rather
than two `-eassert` calls. Debugger-seam comparisons verified that a new
higher-priority include, a source-byte change and a configured compiler-file
change each caused the second query to run and matched baseline outcomes.
The baseline accepted the comment-only source change, so that control does not
establish a stronger stale-source guarantee. Receipts are under
`return-copy-consumer\assertion-cache-v2`.

The maintained assertion-side-effects suite failed on its first fixture with
one operational error on both the existing pair and the cache candidate; both
receipts are incomplete with zero coverage credit. This pre-existing failure
remains a qualification blocker. The cache change remains private and has not
been adopted, installed, benchmarked on a full compiler root, or credited to
any upstream inventory row.

An isolated `assertion_enabled` maintained case produced all 19 expected
selected-rule findings on both candidates, but each subsequently failed its
default-rules check with one operational error. Both case receipts therefore
remain incomplete; the partial finding comparison is not a suite pass.
`ast-node-call.bas` completed with FBL428 excluded, 181 warnings and no
operational errors; the serial campaign proceeded to `ast-node-check.bas`.

The assertion-side-effects failure was reproduced directly with trace enabled.
The replay frame had 42 statements in both models but 211 versus 214 typed
nodes. A private binary reduction isolated `Assert(indirect() > 0)` at line
76 of the maintained fixture. With all other assertion sites removed, the
failure remains; the selected halves without this site passed the same count
check. Independently decoded producer models show the three additional nodes
under the function-pointer declaration on line 64, not under the assertion
statement. The disabled model has an empty initializer node; the enabled
model retains the assignment of `@ForwardTouch` to the pointer that the
assertion now uses. Thus removing nodes by assertion ownership alone cannot
justify acceptance. Replay needs an explicit proof for such compiler-elided
initializers, or an appropriate producer contract. No proof was implemented
and the refusal remains intact. Private reduction and model comparison scripts
and models are in `return-copy-consumer\assertion-cache-v2`.

FBL428's `ast.bas` refusal is now narrowed to the `sizeof(ASTASMTOK)`
argument in the standalone `listInit(...)` call at line 237. The private
producer emits the SizeOf receipt but marks its containing statement's
`parsed-expression-inputs` unavailable. An independently decoded model and
`inspect_sizeof.py` are under `return-copy-consumer\assertion-cache-v2`.
A reduced private fixture confirmed that SizeOf in a plain variable
initializer and in an assignment's function call has available input
coverage, while four standalone procedure calls using the same SizeOf have
unavailable coverage, including a one-argument call. Running FBL428 on the
reduction reproduces the operational refusal. This points toward the standalone
call expression capture boundary, but does not by itself establish which
producer path marks coverage unavailable. No compiler or consumer guard was
weakened and this is not a qualification pass.

A debugger breakpoint on `fbSemanticModelStatementExpressionMissing` in the
private producer is reached from `cStrIdxOrMemberDeref` for a minimal source
containing only a standalone `AcceptOne(SizeOf(Integer))` call and its empty
procedure declaration. Removing the call from the otherwise identical source
lets the producer exit without hitting the breakpoint. That parser function
calls the current-expression-prefix exporter; the exporter marks the statement
missing when no active expression start is available. This provides a
specific producer path to investigate, not permission to suppress the missing
marker. A correct repair must demonstrate that standalone-call inputs and
nested operations remain completely captured, including calls with member,
index, macro and effectful arguments.

A private producer candidate now carries the standalone procedure-call source
range through `cProcCall` and restores the previous expression range after the
call. The pinned baseline parser source matched the object linked into the
combined producer; no shared compiler file was changed. The private build
completed without input drift, SHA-256
8B32B4AFF24E7DBC9C3ACD55AB5A7D654040A62A3A3B3E533F253946B6440044.
The reduced SizeOf fixture now has available input coverage for all six
queries and FBL428 completes with zero operational errors. A separate pinned
fixture independently checked exact EX kinds/counts and IIf counts for macro,
nested, effectful, member and index call arguments; its generated C is byte
identical with semantic export on and off and against the original producer.
The private parser source also has zero strict lexical lint findings.
`STANDALONE-INPUTS.json` records this focused result. The maintained SizeOf
suite is running. This is not yet a full compiler-root or release pass, and
the new producer has not been integrated or installed.

The maintained `test_size_query_semantics.ps1` passed all 19 cases with the
private standalone-call producer and the combined private linter. A guarded
FBL428-only rerun of the original `ast.bas` trigger was started with the
current 4,148-file compiler snapshot (`COMPILER-INPUTS-03.json`) and candidate
binary pins. Its live receipt is `standalone-call-coverage\ast-sizeof-root\RUN.json`;
it does not replace the prior failed all-rule receipt or credit the full root.

Build-pin clarification: the standalone-call compiler build checked its patched
unit and linked objects for drift, but did not snapshot every included header
during that build. The all-input snapshot was verified subsequently before the
root run. The private build therefore still needs a fully input-pinned rebuild
before adoption. The focused input fixture now also covers a macro expanding
the entire call and passes with the exact expected records.

The first private producer passed FBL428 on `ast.bas` with zero findings and
zero operational errors; its guarded receipt confirms no drift of the 4,148
compiler inputs. This is FBL428-only, not an all-rule root pass. It also passed
the maintained parsed-expression coverage and malformed-receipt tests across
GCC, Clang and LLVM backends (two tests; receipt in
`standalone-call-coverage\EXPRESSION-COVERAGE.json`).

A second build checked all 4,148 compiler inputs before and after building, in
addition to unit and linked-object pins. Its executable hash differs from the
first build: 26A942DABDEF7C5DCB6F7FAF53661DD55D79567C2BBB6FC650A3C0FD29ABF9B4.
The focused standalone-input test passes on this exact executable, including
whole-call macro expansion and unchanged generated C. The 19-case size-query
suite, maintained compiler expression tests, and guarded FBL428-only ast.bas
run have been started for this second executable; no result is transferred
from the first binary. Receipts are under `standalone-call-coverage-pinned`.

A pinned positive-and-control FBL428 check now exercises
`Accept(SizeOf(pointerValue))` as a standalone call. On Win32, Win64 and Linux
targets it produced exactly one finding at line 9, column 8; the adjacent
`SizeOf(Integer)` call stayed quiet, with zero operational errors. The fixture
passed strict lexical lint and `POINTER-CALL.json` pins its inputs and results.

The fully input-pinned producer also passed its guarded FBL428-only `ast.bas`
run with no findings, no operational errors and no compiler-input drift. Its
maintained parsed-expression and invalid-receipt tests passed across GCC,
Clang and LLVM, and the existing 19-case SizeOf suite passed on this exact
binary. The standalone pointer-query regression is now added to the maintained
SizeOf suite for Windows and Linux targets. Its new fixture passed strict
lexical lint. The expanded suite is running; rollback material and hashes for
the small test-script edit are recorded in `standalone-call-coverage-pinned`.
The compiler implementation itself remains private while the existing root
campaign uses its pinned compiler inputs.

The expanded maintained SizeOf suite passed 21 cases on the fully pinned
producer and combined linter. A separate rerun of the SizeOf worker's original
native oracle exposed an integration regression on its first Win64 fixture:
29 of 30 expected findings, with `SizeOf(recordPointer + 1)` missing and no
extra findings or operational errors. The current producer's validated Y
table identifies records as primitive 22, while the consumer compared the
pointer dtype to hard-coded primitive 20. The failure receipt and exact
finding difference are under `standalone-call-coverage-pinned\sizeof-worker`.
Inventory remains partial.

A private consumer overlay now resolves the record primitive by the validated
module Y table via `Schema27PrimitiveName`, preserving the existing pointer and
subtype guards. It passes strict lexical lint. Its guarded native build is
waiting for at least 6 GiB available memory, with a 4 GiB run-time memory
floor, to avoid interfering with the root campaign. No shared consumer source
was changed and the oracle has not yet been rerun on the proposed fix.

The unmodified combined pair was checked against all 17 worker SizeOf native
oracle cases using a diagnostic matrix that continues after finding mismatches.
Nine passed and eight failed: the record-pointer arithmetic site is missing on
Win32, Win64, Linux, GAS64 and binary transport; the two nonzero record-pointer
index sites are missing on all three GCC targets. OffsetOf and loop cases
passed. The matrix preserved the exact worker-written expected sites and had
no pinned-input drift. Its receipt explicitly reports `Passed: false`; the
first diagnostic invocation exited zero despite that receipt, so its wrapper
has since been corrected to return failure for an unsuccessful matrix. The
staged record-type repair still needs to pass this oracle; the observed pattern
is consistent with the ABI mismatch but is not yet proof of the fix.

ABI clarification: the worker's explicit saved-model command uses the
producer's default ABI, where the record primitive is 22. The linter's live
compiler invocation requests `stable-v1`, where this producer identifies the
same record as primitive 20. A separate worker oracle matrix using stable-v1
is in progress; the first six probe and shape cases pass all expected sites.
The missing findings established above apply to the default-ABI saved-model
path and should not be generalized to every live compiler query.

The stable-v1 worker-oracle matrix passed all 17 cases on the existing
combined pair, with no input drift. The default-ABI matrix remains at nine of
17, confirming the affected compatibility path. During review of the staged
consumer change, a proposed broader match for multiple pointer levels was
corrected to retain the original single-level pointer boundary. The waiting
build had not begun compilation; it was stopped, its source manifest updated,
and a new guarded build started. A private depth-control fixture and six-case
Win32/Win64/Linux by default/stable ABI controller are ready for the rebuilt
consumer. The fixture has zero strict lexical lint findings; those six cases
have not yet run.

The prepared pointer-depth control was run on the existing combined linter:
stable-v1 passed on Win32, Win64 and Linux, reporting the one-level record
pointer and leaving the pointer-to-pointer expression quiet. The default ABI
reproduced the missing one-level finding on its first Win32 case, as expected.
The fixed candidate has not yet been built or credited. Stable baseline receipt:
`sizeof-record-type\worker-oracle\DEPTH-BASELINE-STABLE.json`.

The record-type consumer build's start threshold was adjusted to 5.75 GiB
using the earlier build's resource receipt, while retaining a 4 GiB stop
floor above the root scan's 3 GiB floor. The earlier receipt's 3.8 GiB was its
last recorded available-memory sample, not a proven minimum. The first build
attempt failed immediately because the private staging folder lacked the
existing return-copy `fb_linter.bas`; its receipt and error were preserved.
The exact pinned return-copy entry point and rule module were added to the
staged graph, the manifest was regenerated, and the guarded build is now
running. No failed or incomplete binary is accepted.

The corrected private consumer build reached its 4 GiB memory floor after
about 90 seconds and stopped without producing a binary. Its pinned inputs had
no reported drift; the terminal receipt and output were preserved under
`sizeof-record-type\NATIVE-BUILD-resource-limit.json` and
`BUILD-resource-limit.out`. Its uniquely named 50 MB generated C intermediate
was removed after the build exited. The root campaign stayed live and completed
`ast-node-conv.bas` with FBL428 excluded, 200 warnings and no operational
errors. No lower memory floor was applied; further candidate testing requires a
successful guarded build with additional headroom.

The original SizeOf worker's protocol checks were rerun on the existing
combined linter and fully pinned standalone-call producer, using stable-v1
saved models. All 12 checks passed with no input drift: explanation and
no-semantic behavior, lint/analyzer ownership, non-writing fix behavior,
included sites and suppressions, physical #LINE mapping, macro/continuation/
colon sites, jobs 1 versus 4 across two roots, and UTF-8 BOM handling. Receipt:
`standalone-call-coverage-pinned\sizeof-worker-protocol\SIZEOF-EXPRESSION-PROTOCOL01.json`.
This qualifies the tested protocol paths for this pair and ABI only; the
separate default-ABI finding gap remains open. The refreshed root ledger has
three earlier scoped accepts, eight accepts excluding FBL428, one failure, one
input-drifted, one running, and 210 not run.

The pinned integration pair passed the SizeOf handoff's dialect checks for FB,
QB, FBLite and deprecated modes; all four generated sources also passed strict
lexical lint. Five checks passed with pinned inputs and no drift in
`standalone-call-coverage-pinned\sizeof-worker-dialects\SIZEOF-EXPRESSION-DIALECTS01.json`.
The original neighboring-policy comparison could not use a single new-model
bundle for both binaries: installed .280 rejected its newer diagnostics packet.
An attempted live comparison using C:/FreeBASIC/fbc.exe also failed closed
because its 1.20.4 producer lacked complete container-size inputs. A separate
live comparison using the installed linter with fbc/bin/fbc-semantic.exe, and
the combined linter with the pinned candidate producer, passed exact finding
comparisons for FBL-MEM-003 and FBL-STR-030, with all inputs pinned. Receipt:
`standalone-call-coverage-pinned\sizeof-worker-neighbors\NEIGHBORS-LIVE.json`.
These focused checks do not establish default-ABI repair or release acceptance.

The pinned producer compiled and ran the worker's array-size behavior probe,
which returned 8, 8 and 4 as expected. Its first link attempt with the existing
C:/FreeBASIC prefix failed because the private producer looked for the Win64
library under lib/freebasic/win64. The successful run used a small staged
prefix with junctions to the existing headers, tools and Win64 libraries; no
library tree was copied. Compiler, fixture and controller hashes were stable.
The receipt is `standalone-call-coverage-pinned\sizeof-worker-runtime\SIZEOF-EXPRESSION-RUNTIME01.json`.

The combined linter and current compiler reference reader passed all 26 SizeOf
contract checks, including healthy models, missing and contradictory query
facts, duplicate facts, missing capabilities, stale source and reduced models.
The original worker's older reference reader rejected even the healthy new
model with `Invalid metadata identity domain`; that failed receipt is retained
as `CONTRACTS-OLD-REFERENCE.json`. The successful run used the current
compiler-side reader with its Python files pinned, and reported no input drift:
`standalone-call-coverage-pinned\sizeof-worker-contracts\SIZEOF-EXPRESSION-CONTRACTS01.json`.
The guarded root campaign completed `ast-node-data.bas` with 111 warnings and
no operational errors, then started `ast-node-decl.bas`. Refreshed coverage:
three earlier scoped accepts, nine accepts excluding FBL428, one failure, one
input-drifted, one running and 209 not run.

To investigate lower-memory compilation, the staged consumer was built once
with the GAS64 backend under the same 4 GiB stop floor while the root campaign
remained live. It too reached the memory guard and stopped without a binary;
`sizeof-record-type\GAS64-BUILD.json` records the failed attempt. Its unique
56 MB assembler intermediate and the earlier failed GCC attempt's unique
75 MB assembler intermediate, along with their empty object files, were
removed only after the processes exited. The GCC build is again queued with a
7 GiB admission threshold and the 4 GiB stop floor. No failed result was
promoted or used for rule credit.

The staged record-type consumer, its return-copy entry point, the existing
SizeOf wrapper, the five original worker fixtures, the array runtime fixture
and the pointer-depth control passed installed strict lexical lint: ten files,
zero errors, warnings or informational findings, with source/tool hashes
checked before and after. Receipt: `sizeof-record-type\SOURCE-LINT.json`.
This source check does not replace the queued native build or its ABI oracle.

The installed linter's adjacent `fb_linter.compiler` points to the shared
`bin\fbc-semantic.exe`. For the two neighboring SizeOf rules, default compiler
discovery and explicitly passing that compiler produced identical accepted
semantic records and exact findings, with linter, pointer, compiler, fixture
and controller pinned before and after. The focused receipt is
`standalone-call-coverage-pinned\sizeof-worker-neighbors\INSTALLED-DISCOVERY.json`.
This verifies the two observed default behaviors, not general compiler identity
or all-rule release acceptance.

A process-handle-based qualification handoff is now waiting on the exact
queued record-type build controller (PID 35928). It verifies a successful
terminal build receipt, candidate hash and pinned controller, model and fixture
inputs before running the six pointer-depth controls and the worker's 17-case
native oracle sequentially. Any failed build, input drift or failed check stops
for inspection. `sizeof-record-type\QUALIFICATION-WATCH.json` records its
state; this does not assert a build or test pass while it is waiting.

With C:/FreeBASIC/inc explicitly supplied, the combined private linter and
pinned standalone-call compiler completed full default analysis of both the
cross-pointer worker probe and redundant-String worker fixture on Win64 and
Linux, with accepted models and zero operational errors. The preceding
compiler failed the cross-pointer probe on both targets with `SizeOf query
coverage is incomplete`; the staged producer completed those scans with five
FBL428 warnings. Both compilers completed the String fixture with two
FBL-METH-001 warnings. These default runs do not exercise the opt-in worker
rules themselves and do not replace their selected-rule oracles. Controller,
fixtures and binaries were hash-stable; the command did not independently pin
all included headers. The first attempt omitted the CRT include directory and
failed at compilation; its receipt is retained separately. Corrected receipt:
`standalone-call-coverage-pinned\HANDOFF-DEFAULTS.json`.

The root campaign also completed `ast-node-decl.bas` with FBL428 excluded,
111 warnings and no operational errors, and moved to `ast-node-idx.bas`.

The actual selected-rule handoff suites were rerun against the combined
private linter and the fully input-pinned standalone-call compiler. The
cross-pointer `FBL-PTR-054` worker suite passed 17 cases, including four
expected sites, Win32/Win64/Linux, text and binary models, jobs 4, engine
ownership, negative storage controls and refusal checks. The String
`FBL-STR-042` suite passed all 19 cases, including its four exact positive
sites, target models, macro and suppression controls, parallel roots, engine
ownership and missing-capability refusal. Receipts are in
`standalone-call-coverage-pinned\handoff-cross` and `handoff-cstr`. The first
String setup lacked the copied `base-source-pins.json` and stopped before any
case; the pin file was then copied and the complete suite passed. These are
focused handoff qualifications on the private pair, not installation or
upstream inventory closure.

The combined private linter and pinned standalone-call compiler passed eight
selected tagged-union checks: the original seven expected structure findings
and the union-pointer negative control, each on Win64 and Linux with both
native and stable-v1 type ABIs. Compiler-input snapshot 03 and the source,
include, tools and controller pins were unchanged before and after. Model and
diagnostics hashes are in `standalone-call-coverage-pinned\TAGGED-UNION-CURRENT.json`;
the eight temporary models were removed after successful checks. The first
test command omitted `--honor-suppressions` and therefore reported the two
intentionally suppressed structures; rerunning with the worker's policy
produced the expected results. The root campaign completed `ast-node-idx.bas`
with 107 warnings, no operational errors and FBL428 excluded, then started
`ast-node-iif.bas`. Refreshed coverage: three earlier scoped accepts, eleven
accepts with FBL428 excluded, one failed, one drifted, one running and 207 not
run. These focused passes are not installation or inventory closure.

The combined private linter and pinned standalone-call producer matched the
process-path handoff's independent FBL-SEC-002 coordinate oracle on both
Win64 (67 sites) and Linux x86-64 (24 sites), with accepted models and zero
operational errors. Fixture, oracle, tools and controller were pinned; the full
4,148-file compiler-input snapshot matched before and after. The process
fixture was analyzed, not executed. Receipt:
`standalone-call-coverage-pinned\PROCESS-PATH-CURRENT.json`. This is focused
handoff qualification, not whole-tree or installation acceptance.

The permanent boxed-local FBL-PERF-004 integration controller passed on the
combined private linter and fully pinned standalone-call producer: seven
expected sites each on Win64 and Linux, two physical/include sites, one union
control and a quiet source-only control. Tool, fixture and controller pins and
the 4,148-file compiler snapshot remained unchanged. Receipt:
`standalone-call-coverage-pinned\BOXED-LOCAL-CURRENT.json`. This is focused
private-pair qualification; the upstream row remains deferred pending the
combined installation and acceptance gates.

The original failed `ast.bas` root has been launched again with the fully
input-pinned standalone-call producer and the combined private linter, using
all enabled rules and no `--ignore` or `--select` option. The 4,148-file
compiler-input snapshot matched before launch; the controller checks it again
after completion, pins the root and both executables, and retains the 3 GiB
physical-memory and 2 GiB disk floors. Its receipt is
`standalone-call-coverage-pinned\ast-all-rules-root\RUN.json`. The prior
FBL428-only pass is not a substitute for this run, and the original failed
receipt remains preserved. The serial compiler-root campaign continues
separately on its earlier pair.

The maintained null-pointer flow regression initially expected 15 sites, but
the combined private linter reported three additional FBL-PTR-035 sites. The
same 18 findings occurred with the preceding private compiler, while installed
.280 with its configured compiler reported the original 15. The three new
sites are a fixed pointer-array element, a source-proven ByRef null write and
a source-proven null return. These are documented scope additions in the
integrated `UPSTREAM-NULL-STORAGE-FLOW-HANDOFF.md`. A safe native runtime
probe confirmed the three stored values are null without executing the unsafe
arithmetic; its pinned receipt is `NULL-FLOW-RUNTIME.json`.

The maintained fixture now marks those three intended findings, and its test
expects 18 markers. Bounded preimages and hashes are in
`null-flow-test-adoption\ADOPTION.json`. This updates the regression for the
integrated source; the older installed .280 remains at the earlier 15-site
behavior until a qualified installation. One rerun was invalidated when the
test script was edited while its input pin was active; its guard stopped and
preserved the temporary artifacts. The final script was saved and a fresh
pin-checked rerun started. No pass is claimed while that run is active.

Superseding the previous fixture-marker update: the null-storage worker's own
qualification already adds the three expanded sites to the original 15-marker
fixture. Adding them to that fixture would double-count its expectations. The
in-progress rerun using that temporary fixture was stopped for this concrete
conflict; the fixture was restored byte-for-byte to its preimage. The
maintained null-pointer test now adds the three integrated sites separately,
matching the worker suite, and `ADOPTION-RECONCILED.json` records the verified
fixture restoration and test-script hashes. The original null-storage worker
qualification then passed all five cases with the current private pair. A new
maintained null-pointer rerun is active against the reconciled expectations.
The installed .280 pair still has the original 15-site behavior.

The original uninitialized-storage FBL-INIT-001 worker qualification passed
all eight cases with the combined private linter and pinned standalone-call
compiler. The worker checks tool and fixture hashes before each case; a
post-run hash record and terminal result are in
`standalone-call-coverage-pinned\UNINITIALIZED-STORAGE-CURRENT.json`. The
record explicitly distinguishes its post-run hashes from independently
captured before-and-after pins. The serial root campaign completed
`ast-node-iif.bas` with 113 warnings, no operational errors and FBL428 excluded,
then started `ast-node-macro.bas`. The maintained null-pointer suite continues
through its encoding cases.

The maintained null-pointer rerun passed all six Windows encoding cases, then
failed the included-file case because the first controller reconciliation
added the three storage sites only to the root expectations. The include
wrapper removes the `#Lang` line, shifting those sites by one line. The test
controller now derives the three sites from their named procedures and source
operators for both the original source and the transformed include; a direct
helper check confirmed 185:55, 198:46 and 221:46 in the original and 184:55,
197:46 and 220:46 in the include. The fixture remains byte-identical to its
preimage. `null-flow-test-adoption\ADOPTION-INCLUDE-SAFE.json` records hashes.
The failed run's artifacts are retained, and a fresh pinned rerun is active;
no complete maintained-suite pass is claimed yet.

The retained CSV from the failed Windows include case was rechecked against
the corrected marker helpers: all 18 coordinates match exactly. The retained
included source, CSV and current helper script were hash-pinned during this
offline recheck; `null-flow-test-adoption\RETAINED-INCLUDE-RECHECK.json`
records the scope and evidence. This confirms the test's included-line mapping
on the retained output, not a new analysis or a complete suite pass. The fresh
full null-pointer run remains the authority for completion.

The active staged-producer `ast.bas` all-rule run has a long phase after its
last `body-effect-worklist` marker at about 231 seconds. At about 886 seconds
it was still live, with no subsequent progress marker. A brief debugger sample
showed the linter in string deallocation; it does not identify the owning rule
or prove forward progress. The earlier `ast.bas` attempt also spent about 543
seconds between that marker and scan completion. The current run shares the
machine with another root scan, so it remains under observation and has not
been restarted or credited. The guarded receipt continues to record elapsed
time and resources.

The staged-producer all-rule `ast.bas` run reached terminal analysis after
about 901 seconds with one accepted semantic model, 121 warnings and zero
operational errors. Its guard marked the result `failed-or-drifted` because
the 4,148-file compiler snapshot changed during the run: the concurrent C
emitter work changed `backend\c\c-identifiers.bi` and `backend\c\ir-hlc.bas`.
The result is useful diagnostic evidence but is not a drift-free accepted
root and does not replace the earlier FBL428 failure. The exact terminal
receipt and outputs remain under `ast-all-rules-root`.

A separate `COMPILER-INPUTS-04.json` snapshot of the current 4,148 input files
was captured and immediately verified without drift. Snapshot 03 and all
existing receipts remain unchanged; the active serial campaign still owns its
03-based run and will apply its own drift guard. No root was silently credited
or restarted.

The serial campaign subsequently stopped on a compiler-input drift, so that
root remains uncredited. The maintained null-pointer suite exposed a separate
publication defect in the private combined linter: when pointer-arithmetic
facts were unavailable, the local-pointer provider refused the model but the
storage provider still emitted three FBL-PTR-035 findings. A reverse test
against the same candidate changed procedure-linkage evidence to unavailable;
the storage provider refused it while the local provider emitted 12 findings.
Both tests retained their outputs and left their source inputs unchanged.

An unadopted private overlay under `return-copy-consumer/atomic-pointer/src`
now prepares both providers before publishing either provider's findings. It
keeps the staged SizeOf correction and pins 762 source inputs. A small native
smoke test compiled the exact coordinator with stub providers and passed both
failure directions, successful publication, and inactive providers. This is
not yet a full linter build or a semantic qualification. The previous queued
build was superseded while still waiting, and the new guarded build is waiting
for at least 7 GiB of available physical memory. Its process-aware watcher
will check the reverse refusal and the storage-provider boundary suite after a
successful, unchanged build. The maintained forward-refusal suite and broader
integration qualifications still need to run against that candidate before
any shared-source adoption or installation.

Before the replacement build started, its include guard was corrected: the
old script accidentally replaced the staged SizeOf check with a shared-source
check under the same dictionary key. A small compiler probe also confirmed
that nested includes search the including file's directory. The unchanged
engine include was therefore copied into the private overlay and pinned, so
its nested check-catalog include selects the staged catalog. The guarded build
and its process-handle watcher were restarted while still waiting, with the
superseded receipts retained. No full build was interrupted or repeated.

A second process-handle watcher now waits for the focused pointer checks to
pass before running the record-pointer depth controls, the original 17-case
SizeOf worker oracle, and the maintained SizeOf and null-pointer suites in
sequence. It pins the executable, producer, fixtures, scripts and oracle
sources, and stops on drift, a failed check, or the configured memory and
disk floors. These checks are queued, not passed; the full compiler-root
campaign and release gates remain separate.

The sealed forward-declaration namespace worker packet is already wired in
the current combined source. Against the existing private combined executable
`05720EF0...`, eight pinned saved-bundle checks passed without a compiler
build: the Win64, Win32, Linux and three dialect models each accepted the
model and returned all six expected sites, while damaged capability and count
models returned an operational error with zero findings. The receipts and
exact input hashes are in `atomic-pointer/FORWARD-BUNDLES.json`; this does not
replace the worker's live compiler, encoding, suppression and jobs checks, nor
qualification of the newer pending executable. Re-run the saved bundles and
the applicable worker suite on that executable before release.

Five further saved-bundle checks passed on that same existing candidate for
UTF-8 BOM, UTF-16 LE/BE and UTF-32 LE/BE, each with the worker's exact
expected site. The live module's SHA-256 also matches the sealed packet's
`D631E7E9...` implementation. These encoding receipts are recorded separately
in `atomic-pointer/FORWARD-ENCODINGS.json`; they do not qualify the pending
replacement executable.

The existing combined linter and the private standalone-call producer also
passed seven live forward-declaration cases with pinned executable and source
hashes: alias-use, clean controls, suppression disabled and enabled, and two
roots in both orders with one job and in the original order with four jobs.
All expected sites matched and every model was accepted with zero operational
errors. The separate `FORWARD-LIVE.json` and `FORWARD-ROOTS.json` receipts
under `atomic-pointer` retain the precise scope. This is private-pair evidence,
not qualification of the queued replacement or an inventory promotion.
The same executable lists the rule once, explains it, lists its provider and
refuses an explicitly selected run without semantics with zero findings;
discovery and refusal receipts are `FORWARD-DISCOVERY.json` and
`FORWARD-NO-SEMANTIC.json` in that directory.

An additional pinned inspection of the reduced assertion replay models
confirmed that both label the indirect pointer with `direct-source-write=0`,
while its declaration has three typed nodes with assertions disabled and six
with assertions enabled. That write count therefore cannot establish that
the differing initializer trees are equivalent. The structured evidence is
`assertion-cache-v2/INITIALIZER-PROOF-INPUTS.json`. Replay still refuses this
case; a proof must account for the actual initializer rather than relying on
the write-count fact.

The two retained models do have identical typed source-expression records for
the pointer declaration, and both expressions are owned by that statement.
However, `source-operand-graph` is only partial and neither expression has
an `EX` operand link, so statement ownership alone does not establish the
initializer-to-variable edge. `assertion-cache-v2/INITIALIZER-SOURCE-FACTS.json`
records the facts and input hashes. This narrows the producer evidence needed
for a safe replay proof; it does not change the fail-closed behavior.

Subsequent inspection found stronger existing evidence outside the `EX` graph:
both retained models have identical closed `assignment-input`,
`assignment-storage`, `assignment-tree` and `assignment-count` records for
this declaration, with the source-assignment and storage-tree capabilities
available. The assignment input links destination expression 52 to initializer
expression 51. The pinned records are in
`assertion-cache-v2/INITIALIZER-ASSIGNMENT-FACTS.json`. These facts make a
consumer-side proof worth investigating; matching raw model IDs in this one
fixture is not a general proof, and side effects and uses still need checking.
No replay acceptance rule has been changed.

An alternative-target control was compiled with assertions disabled and
enabled using the pinned private producer. Both models identify the changed
`AlternativeTouch` initializer target; the original retained models identify
`ForwardTouch`. The small control and hashes are recorded in
`assertion-cache-v2/INITIALIZER-TARGET-CONTROL.json`. A general replay proof
must compare the compiler-owned target binding, not merely accept any matching
declaration shape. This control does not by itself prove the replay change.

A second control initializes the pointer by calling a function that updates a
global counter. The pinned producer successfully exported models with assertions
both disabled and enabled; generated C retains the function call in both,
although only the enabled case stores its result. Thus a proof must preserve
the call and its effects when comparing frames, rather than discard an entire
initializer statement. The source, generated outputs and hash-pinned receipt
are under `assertion-cache-v2/INITIALIZER-EFFECT-CONTROL.json`. An initial
fixture used a misspelled counter name and was corrected before these exports.

Running that effectful fixture through the existing private linter and pinned
producer also reproduces the replay refusal: one semantic model was accepted,
then the non-assertion frames differed (47 statements in each, 233 versus 234
typed nodes) and one operational error was reported. No input hash changed.
`assertion-cache-v2/EFFECTFUL-REPLAY.json` and its log preserve the result.
It is a separate case for the eventual fix, not a passing regression.

The effectful declaration's owned typed trees contain four nodes in the
disabled model and five in the enabled model. In the former, the call is kept
under a statement wrapper and has no result type; in the latter, it is the
right side of an assignment and carries the function-pointer result type.
Both identify the same called symbol in this fixture. The exact nodes and
input hashes are retained in `assertion-cache-v2/EFFECTFUL-OWNED-TREES.json`.
Consequently a correct general comparison needs to prove the call and its
arguments/effects equivalent while accounting for discarded-result typing;
merely dropping an assignment wrapper or comparing raw node payloads is not
sufficient.

A separate safe runnable fixture now confirms the effect boundary: with
assertions disabled the initializer increments the counter once; with
assertions enabled the initializer and assertion target produce a count of
11. The pinned private producer compiled both objects, the installed
FreeBASIC toolchain linked them, both executables ran successfully, and the
fixture passed strict source-only lint with zero warnings. The receipt is
`assertion-cache-v2/INITIALIZER-EFFECTS-RUNTIME.json`. Direct linking by the
private compiler selected an incompatible linker-script path; that failed log
is retained, and this focused runtime check does not claim the private
compiler can directly link executables in the current environment.

The direct-link boundary was then narrowed: the staged producer expects a
`lib/freebasic/win64` prefix layout and, from its staging location, originally
found the unrelated UCRT linker on PATH. A private prefix containing directory
links to the installed FreeBASIC include, bin and Win64 library directories,
with the installed Win64 tools first on PATH, allowed the same producer to
compile and link the safe fixture directly. Both assertion modes ran and again
returned 1 and 11. `assertion-cache-v2/PRIVATE-DIRECT-LINK.json` records the
compiler, fixture and key toolchain hashes. This is a bounded workaround and
focused link test, not a change to the installed compiler or a full producer
release qualification.

After memory was freed, the queued atomic-pointer build began but stopped at
its existing 4 GiB physical-memory floor after 90 seconds; source pins did not
drift and no executable was produced. Its receipt and logs are retained as
`atomic-pointer/RESOURCE-STOP-*`, and only its three owned temporary compiler
outputs were removed. A new guarded attempt started after available memory
recovered to roughly 9.4 GiB. Its process-aware pointer and full-qualification
watchers are attached; their results remain pending.

The subsequent guarded build completed with all pinned inputs unchanged;
candidate SHA-256 is
`D71345D0FB8D7C4D51777EFFED73E9742D36784142351B31F81C4242B1606AAD`.
The reverse pointer-refusal check now passes with zero partial findings. The
first storage-boundary runner used Windows PowerShell with an incompatible
module environment; a second invocation used the wrong working directory for
the worker's relative bundle paths. Both stopped receipts are preserved. With
the available PowerShell 7 and `C:\fblint` as working directory, all seven
storage-boundary cases passed. The pinned pointer watcher subsequently passed,
and the chained record-depth controls passed; the worker oracle and maintained
suites remain in progress. No installation or corpus acceptance follows from
these focused checks alone.

The 17-case SizeOf worker oracle and all 21 maintained SizeOf cases have now
passed on candidate `D71345D0...` and the pinned private producer; the six
record-depth/ABI controls also passed. The maintained null-pointer suite is
running next under the same controller. `--list-checks` confirms that the new
combined pointer provider is registered. The executable still identifies as
ruleset `2026.10.280`, so the candidate is distinguished by hash rather than
its version label.

The maintained null-pointer suite subsequently passed all 26 cases and 18
exact expected sites on that candidate and producer, including both missing
typed-expression/operand-graph refusal cases. The chained controller finished
`focused-integration-checks-passed` with unchanged inputs. This closes the
focused pointer and SizeOf check chain only; the forward-rule, assertion replay,
full compiler-root and installation gates remain open.

Forward-declaration namespace qualification was repeated on `D71345D0...`:
the six target/dialect saved bundles, five encoding bundles, two damaged-model
refusals, four live single-root controls and three root-order/job-count checks
all passed with pinned inputs. Rule discovery, explanation, provider listing
and refusal without semantic data also passed. Receipts are under
`atomic-pointer/forward-current`. The upstream inventory is not promoted
until the combined release and real-source gates are satisfied.

The cross-pointer (`FBL-PTR-054`, 17 cases) and redundant String
(`FBL-STR-042`, 19 cases) worker suites subsequently passed on candidate
`D71345D0...` and the pinned standalone-call producer. Separate staged copies
of the small test sources were used; the worker artifacts were not changed.
The controller pinned its inputs and reports no drift in
`atomic-pointer/HANDOFF-QUALIFICATION.json`. The effectful assertion replay
control was also rechecked on this candidate: it still refuses the non-assertion
frame mismatch with one operational error, recorded in
`atomic-pointer/EFFECTFUL-REPLAY.json`. This remains a release blocker.

The same candidate and private producer passed the process-path exact-site
oracle (67 Win64 and 24 Linux sites), all eight tagged-union target/ABI cases,
and four boxed-local target/source controls. A fresh 4,148-input compiler-tree
snapshot was unchanged across each test, and the individual fixture, tool and
candidate hashes are recorded in `atomic-pointer/other-handoffs`. The snapshot
only bounds these runs; it does not establish that the previously built private
compiler matches the newer shared compiler tree. The other compiler worker's
latest turn ended in a system error, with no explicit shared-file handoff.

Return-copy qualification also passed on `D71345D0...` and the pinned private
producer: the worker oracle's exact 16 probe sites and five shape sites matched
on both Win64 and Linux. Compiler-tree snapshot 05 and the candidate, producer,
controller, fixtures and oracle hashes were unchanged across the run. The
receipt is `atomic-pointer/RETURN-COPY-CURRENT.json`; it is focused evidence,
not a full compiler-root or release result.

The current read-only Make query, bounded by compiler snapshot 05 before and
after, selected 224 compiler roots, with no roots added or removed and four
source hashes changed since manifest 03. A candidate-specific map in
`atomic-pointer/CANDIDATE-COVERAGE.json` records all 224 as not run for
`D71345D0...`. Older candidate receipts are retained only as historical
references and are not counted toward this candidate's acceptance. The latest
compiler worker turn ended in a system error and did not provide a handoff,
so no shared compiler source or build-slot ownership has been assumed.

The generated check-registry gate found a remaining integration defect in
candidate `D71345D0...`: its dispatch combines the two pointer providers but
its compiled check-count constant still says 416 rather than 415, and the
source policy still names the old providers. A private registry preview now
updates the policy to the combined provider and regenerates the catalog;
`generate_check_registry.py` passes with 415 checks. The generated dispatch,
rule-engine CSV and input-requirements outputs otherwise match their prior
versions. `atomic-pointer/registry-preview/REGISTRY-COMPARISON.json` records
the hashes. The qualified candidate and its pinned source remain unchanged;
the corrected metadata must be composed into a later build and requalified.
The preview now has its own 762-source manifest
(`8B70DDFB...00706E7`) and pinned metadata. Against that exact graph, both the
415-check registry guard and the generated rule-catalog check (865 rule IDs)
pass. These generated IDs are not a count of completed upstream rulesets.
The old candidate has not been overwritten or reclassified as release-ready.
`registry-preview/verify-generated.py` now verifies every pinned source and
metadata hash before and after running both generators. It passed both checks
with zero drift. A separate guarded build controller for this preview is
prepared with that gate and staged-include verification; it has not been
started, so the registry repair can be combined with any further necessary
source fix rather than immediately rebuilding for the count alone.

After the eight-file source adoption, the corrected registry graph was built
with its generated-source guard. Compilation exited zero and all 762 pinned
inputs were unchanged. The initial include guard reported failure because one
shared include appeared as `src\fb_linter_taint_storage_rules.bi` relative to
the `C:\fblint` build directory, rather than as an absolute path. A separate
reconciliation verified that exact include trace, its resolved path and hash,
the successful compiler exit, binary hash, and byte-for-byte equality of all
762 compiled inputs with current shared source. The original guard receipt is
preserved. `registry-preview/BUILD-RECONCILED.json` records candidate
`F1009A88BE1ADFF024894DF881F3EA633BF8526B9867EC1D34647ADB98612B64`;
focused pointer and SizeOf qualification is running. This does not resolve
the assertion replay failure or authorize installation.

The qualified pointer coordinator and regenerated policy/catalog have now
been adopted into shared linter source as a bounded five-file transaction.
Exact preimages and postimage hashes are retained in
`atomic-pointer/pointer-source-adoption/ADOPTION.json`; the transaction checks
for drift and has a conflict-aware rollback. After adoption, both the shared
415-check registry guard and the generated 865-rule catalog guard passed.
The four adopted FreeBASIC includes also passed strict source-only lint with
zero errors and warnings. The installed linter remains SHA-256
`5C5C1AF1FCC4A7A0384142C8C25CA5ECC90EF335E806B81A2C49F0CF5F2400FA`.
Return-copy and SizeOf source changes, a build from the resulting shared
graph, the assertion replay fix and the full-root qualification remain open;
this is source adoption, not installation.

The return-copy entry point and rule module, plus the native record-pointer
SizeOf correction, were subsequently adopted into shared linter source as a
second guarded three-file transaction. The preserved baseline hashes matched
before replacement; exact preimages and postimages are in
`atomic-pointer/return-size-source-adoption/ADOPTION.json`. The shared registry
and rule-catalog generators still pass. Strict source-only lint reported zero
errors in all three files, with two warnings in `fb_linter.bas` and none in
the two rule modules. The installed executable remains `5C5C1AF1...`. A build
of this exact adopted graph, assertion replay repair, whole-root qualification
and installation are still required.

After the user explicitly authorized taking over the compiler interfaces,
the older 35-file semantic adoption plan was checked against the current tree.
Sixteen planned files are new and two existing preimages had drifted. Their
recorded bases were located in Git, and isolated three-way previews were
resolved: the semantic-model result is byte-identical to the later tested
private producer source, while the symbol procedure result is identical to
its tested source after normalizing line endings. A 38-file private composition
now includes that plan plus the later return-copy and standalone-call parser
changes. Each existing target is pinned to current snapshot 06 and each staged
input is hashed. `compiler-integration-preview/COMPOSITION.json` records the
mapping. This is preparation only: no shared compiler file has been changed,
no current-tree compiler has been built, and the separate C-backend work is
left untouched.

The first private compiler unit-check admission stopped before creating any
build output: E: had 2,378,641,408 bytes free, below the 3 GiB start threshold.
`compiler-integration-preview/UNIT-CHECK-ADMISSION.json` records the refusal.
The user was asked to free space on E:, as requested for build outputs. No
resource floor was lowered and no shared compiler source was changed.

After the user freed space, the guarded private unit check completed. Both
the reconciled `semantic-model.bas` and `symb-proc.bas` compiled successfully;
all 4,148 compiler inputs matched snapshot 06 after each unit, and staged
inputs remained pinned. `compiler-integration-preview/UNIT-CHECK.json` records
the two object hashes and commands. Outputs are in
`E:/fblint-compiler-composition-units-20261101`. This is a unit check, not a
linked compiler build or shared-source adoption.

The other 17 staged `.bas` compiler units subsequently compiled successfully
into the same E: output area. After every unit the 4,148-file compiler input
snapshot and staged source hashes remained unchanged. Commands and object
hashes are recorded in `compiler-integration-preview/REMAINING-UNIT-CHECK.json`.
Together with the earlier two units, this covers all 19 `.bas` files in the
private 38-file composition; it does not qualify unmodified units or a link.

The current Make graph was recaptured under snapshot 06: it still selects 224
compiler roots, with two root contents changed from the previous capture.
All 224 roots were compiled in private staging (reusing the 19 pinned unit
objects), then linked successfully. The private compiler SHA-256 is
`CFFE7762934F4B70A1A46EAFD5E1E47A96B496C28661FD7A61531A10CEB46496`.
The earlier private runtime directory was no longer present, so the link uses
the hashed installed Win64 runtime instead. The complete commands, object
hashes, source guards and runtime pins are in
`compiler-integration-preview/FULL-COMPILER-BUILD.json`. A version query runs;
semantic/runtime qualification and full linter qualification are still open.
The new private compiler and F100 linter candidate also passed the four
return-copy oracle cases (probe and shapes on Win64 and Linux), with all input
pins and snapshot 06 unchanged. See
`return-copy-consumer/atomic-pointer/registry-preview/RETURN-COPY-COMPOSED-CURRENT.json`.
This focused result is not whole-tree or installation qualification.
The composed compiler and F100 linter also passed the process-path oracle
(67 Win64 and 24 Linux sites), eight tagged-union target/ABI cases, and the
boxed-local integration controls. Their guarded run is recorded in
`other-handoffs/COMPOSED-HANDOFF-QUALIFICATION.json` under registry-preview.
The effectful assertion initializer still fails closed with this exact pair;
`atomic-pointer/EFFECTFUL-REPLAY-COMPOSED.json` records the failure. These
focused results do not resolve that blocker or establish whole-tree coverage.

The F100 registry candidate subsequently passed the return-copy oracle using
the previously pinned private compiler: 16 expected probe sites and 5 expected
shape sites on each of Win64 and Linux. The compiler-input snapshot 06 and
pinned inputs remained unchanged across the run. See
`return-copy-consumer/atomic-pointer/registry-preview/RETURN-COPY-06-CURRENT.json`
and `RETURN-COPY-06-DETAIL.json` in the integration staging directory. This is
focused candidate evidence, not a build or qualification of the current shared
compiler tree.

The previously invalidated boxed-local candidate check was repeated against
the same private compiler with snapshot 06 guarded. It passed Windows and
Linux probe sites, physical include locations, the union control, and the
source-only refusal. Its receipt is `other-handoffs/BOXED-LOCAL-06-CURRENT.json`
under the registry-preview staging directory; this does not qualify the shared
compiler or replace whole-tree testing.

The effectful assertion initializer was replayed on the exact F100 candidate
and pinned private compiler. It still exits with an operational error because
the Boolean replay counts differ, with pinned inputs unchanged. See
`atomic-pointer/EFFECTFUL-REPLAY-F100.json` and its log. The assertion rule
remains a release blocker; the earlier result on a different candidate is not
being used as proof for F100.
Follow-up identified the C backend unused-scalar-store pass as the source of
the mismatch: it rewrites the tree before pre-load semantic capture based on
whether the disabled assertion references the variable. A debug-mode trial
was inconclusive because `-g` itself enables assertions. In a private backend
copy, that one pass was disabled only while full semantic facts are requested;
ordinary compilation keeps the existing pass. Reusing the pinned composed
compiler objects produced experimental compiler SHA-256
`8F0F1C19C947CA4D059471873F840852FF04588B900C9952CAAB8202D3787DF3`.
Both the pure and effectful initializer replay controls then exited cleanly;
the effectful case reported its expected FBL-TEST-001 finding at line 82 with
zero operational errors. See `compiler-integration-preview/SEMANTIC-PRESERVE-BUILD.json`
and `atomic-pointer/{PURE,EFFECTFUL}-REPLAY-PRESERVE.json`. This is a private
experiment requiring semantic and native regression qualification; shared C
backend files and the installed compiler have not been changed.
The first experiment passed nine maintained assertion cases before an array
descriptor rewrite caused another frame mismatch. The second private variant
also preserves automatic descriptors and comparison trees during full semantic
capture. It was compiled against snapshot 07 after the separate C-backend task
changed `c-integer-abs.bi`; include logs showed that only the recompiled
`ir-hlc` object depended on that changed file. Experimental compiler SHA-256:
`0B888EA2ADB373D54F7433FAF31FBF526EBACE99AF559EA56BAF4AF82F2E8EDF`.
It passed all 17 maintained assertion side-effect cases with snapshot and input
pins unchanged (`compiler-integration-preview/ASSERTION-PRESERVE-V2-SUITE.json`).
For one Win64 source without semantic capture, its generated C was byte-identical
to the prior composed compiler (`compiler-integration-preview/NORMAL-C-CONTROL.json`).
Broader native and semantic regressions, shared-source adoption, whole-tree
coverage and installation remain open.
After the observed C audit completed, its task continued with another backend
batch and changed shared `backend/c/ir-hlc.bas`. Snapshot 07 verification
refused a proposed separate assertion-policy suite before any compiler or
linter ran. The preserve-v2 compiler and its focused results remain valid for
their pinned earlier inputs, but they are no longer a candidate for the exact
current shared tree. Its backend change must be reconciled with the newer
shared file and rebuilt after that task's current work is released; do not
overwrite the newer file or run the old adoption transaction.
A private v3 backend preview reapplies the three semantic-preservation anchors
to the newer shared backend without removing its intervening changes. Its
shared preimage and private postimage hashes are in
`compiler-integration-preview/SEMANTIC-PRESERVE-V3-PREVIEW.json`. This preview
has not been compiled or qualified and may need to be regenerated if the
other task changes the backend again.
The v3 preview was then compiled and linked privately against snapshot 08.
Relative to the original full build, the only changed shared inputs were
`ir-hlc.bas` and its `c-integer-abs.bi` include; both are owned by the rebuilt
backend unit. The candidate SHA-256 is
`8D01889112BC64AFAC77A93F35301D6B931645095473CD091F15742BB6508810`.
Both reduced initializer controls and all 17 maintained assertion side-effect
cases passed, with snapshot 08 and test inputs unchanged. The build and suite
receipts are `SEMANTIC-PRESERVE-V3-BUILD.json` and
`ASSERTION-PRESERVE-V3-SUITE.json` in compiler-integration-preview. Other
handoff tests, native regression checks and whole-tree qualification remain.
The separate assertion-policy suite refused before executing because its
existing scratch guard requires 5 GiB free on E:, where only about 3.4 GiB
was available. Its guard was not lowered. With the exact v3 compiler and F100
linter, process-path, tagged-union, boxed-local and the four return-copy
oracle cases all passed with snapshot 08 unchanged. Receipts are
`other-handoffs/PRESERVE-V3-HANDOFF-QUALIFICATION.json` and
`registry-preview/RETURN-COPY-PRESERVE-V3-CURRENT.json`. The refused suite,
broader native checks, shared adoption and whole-tree campaign remain open.
After the user freed E: space, the original assertion-policy suite ran and
failed its `missing-argument-receipt` expectation: the malformed model is
rejected as `semantic_unavailable`, and optional semantics exits 0. Replaying
that exact retained damaged model with `--require-semantic` exits 2 with one
operational error and no findings, as documented in README. A private test
preview makes required semantics explicit for the two damaged-receipt cases
and accepts its explicit unavailable/operational-error report as well as the
other atomic-error form. All 38 cases then passed with snapshot 08 and input
pins unchanged (`ASSERTION-POLICIES-V3D.json` in compiler-integration-preview).
The original suite remains unmodified and its failed result is retained in
`ASSERTION-POLICIES-V3B.json`; the test correction has not been adopted.
The maintained `test_compiler_assertions.ps1` was subsequently corrected to
test both documented paths: optional invalid models report unavailable with
no findings or operational error, while required invalid models exit 2 with
an explicit unavailable/operational-error report and no findings. The two
damaged-receipt cases use required semantics. All 39 maintained cases passed
against the F100/v3 pair, with snapshot 08 and pinned test inputs unchanged;
see `compiler-integration-preview/ASSERTION-POLICIES-V3E.json` and its detail.
The earlier V3B failure remains recorded and is not rewritten as a pass.
The v3/F100 pair also passed four live forward-declaration controls and three
two-root order/job-count controls. The exact expected finding locations and
suppression behavior matched; snapshot 08 and pinned tools stayed unchanged.
The Make graph was recaptured for snapshot 08: 224 roots, with one changed
root since snapshot 07. The v3 coverage map records all 224 as not run and
binds them to the F100/v3 pair. Corresponding v3 adoption and serial campaign
scripts use the reconciled backend and snapshot. Their checks refused the
non-adopted tree and the active C-backend audit; neither shared adoption nor
the corpus campaign was started.
The v4 private compiler compiled two existing native C-backend regression
fixtures, covering unused scalar stores and automatic array descriptors, both
with and without full semantic capture. All four resulting programs ran with
exit 0; the objects were linked by the installed `fbc64.exe` and snapshot 10
remained unchanged. `BACKEND-RUNTIME-V4B.json` records the hashes and cases.
The first attempt to link directly with the private compiler failed before
runtime because its selected GCC/SDK path could not open `fbextra.x`; that
linker/toolchain issue remains unqualified and the failure is preserved in
`BACKEND-RUNTIME-V4.json`. The successful fixture runs are not proof that the
private compiler can directly link with its current SDK configuration.
The direct-link failure was traced to layout: the private compiler was built
with the normal `lib/freebasic/win64` layout, while `C:/FreeBASIC` has the
standalone `lib/win64` layout. A small `sdk-layout` under the existing E: build
area uses junctions to the installed `inc` and Win64 library directories; it
does not copy the SDK. With that prefix the private v4 compiler directly
linked and ran both backend fixtures, with and without semantic capture:
four zero-exit programs. The guarded receipt is `BACKEND-RUNTIME-V4C.json`.
The first actual Make-selected compiler root, `ast/ast-gosub.bas`, completed
against the F100 linter and v4 private compiler after interface adoption.
It took 363.71 seconds, reported 113 ordinary warnings, zero errors, one
accepted semantic model, and zero unavailable, skipped, or operational errors.
Snapshot 10 remained unchanged. FBL428 was explicitly excluded for the recorded
incomplete compiler-wide SizeOf coverage. The root receipt is
`E:/fblint-compiler-composition-units-20261101/root-v4-001/RUN.json`; the
exact-pair coverage map is `compiler-integration-preview/COMPILER-COVERAGE-V4.json`:
one accepted with that exclusion, 223 not run. The backend preservation source
remains private, so this is not installed-pair or whole-tree acceptance.
The serial v4 campaign is running under
`E:/fblint-compiler-composition-units-20261101/PRIVATE-ROOT-CAMPAIGN-V4.json`.
It retains the first root and is currently processing root 2, `ast-helper.bas`.
The per-root controller and linter process IDs and elapsed time are in the
campaign state and `root-v4-002/RUN.json`; inspect those live handles before
any retry. The separate `ir-hlc.bas` root remains pending backend adoption.
FBL428 remains explicitly excluded for the recorded incomplete coverage.
At the latest inspection root 2 was still live beyond 690 seconds, with the
last flushed progress line `body-effect-worklist` complete at 244.121 seconds.
The candidate's pinned lock-rule source places the next progress line after
the `LockBalanceBodyEffects` call returns, so the long interval is bounded to
that return/progress boundary only if progress output remains open. Local
debuggers were not available for a stack sample. CPU use alone is not treated
as proof of forward progress; the live run was not interrupted or retried.
This is focused evidence using that explicit SDK prefix, not proof that the
candidate works with the original `C:/FreeBASIC` prefix or every target.
Five subsequent x86 backend inputs changed outside this integration batch.
Snapshot 09 and prior `-showincludes` logs identified seven dependent compiler
units. Those seven were rebuilt and linked with the pinned v3 backend and
remaining verified objects, without duplicating the source tree. The private
v4 compiler SHA-256 is
`A704F7061D9AB938DFA38328CD80B9F2F27C9347740F46C7C96EAECEB22BA379`.
All 17 maintained assertion side-effect cases passed on the F100/v4 pair;
snapshot 09 and test inputs remained unchanged. See
`compiler-integration-preview/SEMANTIC-PRESERVE-V4-BUILD.json` and
`ASSERTION-PRESERVE-V4-SUITE.json`. Other v3 qualification is not credited
to v4 without a fresh run.
The 38 reviewed semantic-interface compiler files were adopted into the
shared tree after snapshot 09 and all preimages matched and the observed
C-backend audit process had exited. The separate `ir-hlc.bas` backend file
was not changed. All 38 shared postimage hashes were verified immediately after
the transaction; small per-file preimages and the journal are recorded in
`compiler-integration-preview/SOURCE-ADOPTION-V4-INTERFACES.json`. This makes
the interface batch shared source; it is not a compiler installation or
whole-tree qualification, and the backend preservation fix remains private.
The installed linter's strict source-only pass subsequently reported zero
errors across all 38 adopted files and two warnings total, one each in
`symb-proc.bas` and `parser-decl-var.bas`; the result and hashes are in
`compiler-integration-preview/SOURCE-ADOPTION-V4-LINT.json`. A new snapshot 10
contains 4,164 inputs and differs from snapshot 09 by exactly the 38 adopted
postimages, with no other changes or removals. The private backend preview
also had zero errors and zero warnings in strict source-only lint.
See `registry-preview/forward-current/FORWARD-V3-CURRENT.json` and its child
receipts. These focused results are not compiler-root coverage.
On the exact F100 linter and preserve-v2 compiler pair, the process-path,
tagged-union and boxed-local handoff checks all passed again; the run is
`other-handoffs/PRESERVE-V2-HANDOFF-QUALIFICATION.json` in registry-preview.
The four Win64/Linux return-copy oracle cases also passed, recorded in
`registry-preview/RETURN-COPY-PRESERVE-V2-CURRENT.json`. Snapshot 07 and
the guarded tool and fixture pins remained unchanged. This does not transfer
older compiler-root scan evidence to this pair.
The current Make graph was recaptured against snapshot 07 with 224 roots and
no root changes from snapshot 06. `registry-preview/PRESERVE-V2-CANDIDATE-COVERAGE.json`
binds those roots to the exact F100 linter and preserve-v2 compiler hashes:
zero accepted and 224 not run. The separate C-backend cleanup is actively
running a compiler corpus audit; no shared compiler adoption or competing
whole-tree campaign was started while that work owns the tree and build slot.
All 38 staged adoption targets still match their recorded preimages.
`compiler-integration-preview/preflight-campaign.py` now checks the exact
candidate pair, all snapshot inputs, all 38 staged postimages and the tested
backend postimage before a shared-source corpus scan can claim coverage.
Its current read-only result is correctly not ready: 16 candidate files are
absent and 23 existing files differ from the candidate, with no extra inputs.
It makes no changes and starts no compiler or linter process.
The guarded adoption script `compiler-integration-preview/adopt-composition.py`
is prepared for the 38 reviewed files plus the private backend fix. It checks
all preimages and staged hashes, preserves small per-file rollback copies on
E:, and avoids overwriting a file that changed during rollback. Its `--check`
preflight correctly refused while the separate C-backend corpus audit was
live. This process check covers the observed audit only; ownership and current
inputs must be rechecked before any actual adoption.
Both the adoption and root-runner guards also recognize processes launched
from the audit's build directory, in addition to its coordinator command.
A subsequent adoption preflight refused with live audit processes and made no
shared changes. This remains a scoped process check, not a general lock.
`compiler-integration-preview/run-compiler-roots.py` is prepared as the serial
224-root runner. It verifies the complete candidate-source preflight before
and after each root, checks the observed C-audit coordinator, monitors memory
and E: space, records elapsed progress and per-root summaries, and stops on
drift or a failed/incomplete root. FBL428 is explicitly excluded for the
previously recorded incomplete SizeOf coverage. A `--check` run refused the
current non-adopted tree and created no campaign directory; no root has been
credited by this runner. The process check is not a general ownership lock.
The trace reports 47 parsed statements in both frames and 233 versus 234
pre-load nodes. The current comparison requires the full typed frames to
match, so treating the extra initializer node as ignorable would weaken the
side-effect check without an equivalent compiler-backed proof.

The initializer observer captures both assignment operands before lowering,
but the existing `hAssignmentTree` marks ordinary calls opaque and does not
serialize their argument subtrees. Thus its closed assignment count and root
identities cannot by themselves prove that two effectful initializers are
equivalent. Any replay repair based on those facts must add a complete,
bounded representation of call targets and arguments, or retain refusal for
that case; changing an existing opaque record to mean complete without a
consumer and compatibility audit would be unsafe.
The current consumer enforces that boundary: in
`fb_linter_semantic_assignment_storage.bi`, a complete CALL is accepted only
for the specifically validated built-in power operation. A generic complete
CALL added to the existing record would therefore invalidate the model for
current consumers. Native CALL nodes also own an indirect-target tree,
argument chain, optional string copy-back list, temporary result, and profiling
trees; ARG nodes carry passing mode and length. An additive replay-specific
contract must account for these or explicitly leave the affected call opaque.
An adversarial control now makes the same effectful initializer call with
argument 1 and argument 2, each with assertions disabled and enabled. All four
models retain an opaque CALL, and its assignment-tree record is identical
between the two arguments within each assertion mode. The called function adds
the argument to shared state, so this is a concrete collision, not merely a
missing theoretical detail. `assertion-cache-v2/INITIALIZER-ARGUMENT-CONTROL.json`
pins the composed compiler and source and records the four model hashes.
The corresponding executable pre-load trees do retain the argument: each
contains an ARG node and a signed constant of 1 or 2, in both assertion modes.
`assertion-cache-v2/INITIALIZER-ARGUMENT-NODES.json` records those owned nodes
and constants. This suggests comparing the actual surviving call subtree may
be possible without changing the existing assignment format, but it is not yet
proof: the enabled tree also has a store and typed return while the disabled
tree discards the result, and all other call properties and effects must match.
An isolated experimental subtree comparison now matches each argument across
assertion modes and distinguishes 1 from 2 in each mode. Its receipt is
`assertion-cache-v2/CALL-SUBTREE-CONTROL.json`. This experiment compares model
IDs literally and omits the discarded call return type; it does not establish
source binding, whole-program equivalence, ID remapping, or safe result
discard. It is not installed or used by the linter.

The staged pointer coordinator passes a second small native control for the
dynamic-array calling convention: a preparation function resizes its caller's
findings array and the caller reads the expected element afterward. Source and
binary hashes are retained in `atomic-pointer/ARRAY-OWNERSHIP-SMOKE.json`.
This checks the refactor's array lifetime but is not a full linter build.

The five staged pointer integration includes also passed the installed
`5C5C1AF1...` linter in strict, source-only mode with zero errors and zero
warnings. `atomic-pointer/STAGED-SOURCE-LINT.json` pins the linter and each
input. The first harness attempt incorrectly required an operational-error
field that this source-only JSON summary omits; that harness refusal is
preserved separately and was not a linter diagnostic. This source-only check
does not replace compilation or semantic qualification.

## Integration qualification, 2026-11-06

Shared-source integration adopted the ready API-051/API-052 consumer changes
and the API-051 compiler changes. The generated rule catalogue and
`docs/RULES.md` now pass the generator check at 867 IDs; the registry check
matches 417 checks. The composed linter candidate is on E: with SHA-256
`18E6EC7F2BADA5909311E51FBC9064E56B67B3A2A67C5D09F1E5F26AE79875E2`.
The companion compiler build is on E: with SHA-256
`B99C37A844D0DA715C28268A08D2B6AFF190A0ABDB1E327C78B3EC5AC0856012`.
Its 765 pinned linter inputs did not change during the rebuild.

The rebuilt pair passed the 14 API-051 method-shadow cases, the API-052
deprecated-argument matrix with 13 findings and accepted semantics, and the
FBL-DECL-035 target, dialect, encoding, refusal, suppression, multi-root,
discovery, generated-artifact, and 15-file source-lint checks. Receipts are in
`E:/fblint-compiler-composition-units-20261101/api051-20261106`.

Promotion is withheld. `test_recurring_rules.ps1` still fails on
`test_recurring_logic.bas`: the expected `FBL-BOOL-012` findings at lines 33
and 34 are absent from the 110-warning result. The blocker receipt pins the
candidate, compiler, fixture, script, and semantic model in
`RECURRENT-RULES-BLOCKER01.json`. The installed default remains SHA-256
`5C5C1AF1FCC4A7A0384142C8C25CA5ECC90EF335E806B81A2C49F0CF5F2400FA`.
This is focused evidence only; no full compiler-root or broad linter-suite
coverage is credited for this candidate.

## Integration continuation, 2026-11-06

FBL-API-053 is now adopted in the shared source from the sealed
build/deprecated-type-work/DEPRECATED-TYPE-READY01.json packet. Its 905
pinned files still match, including the compiled private consumer
A956D074D1205A6A9E91212E72B48C9E16E31A6B922F2681492AC7A5CC6A7B52.
The packet records 90 alias/configuration findings, eight scope checks,
twenty refusal and workflow controls, and no new compiler patch. Nine exact
shared source/document postimages were applied; the generated rule catalog
was regenerated to 868 IDs. The two upstream rows, Pylint W1512 and W4904,
remain deferred and receive no inventory credit.

The recurring suite harness now passes the compiler prefix and include root
to semantic analysis. It separates the intentionally malformed fixture from
semantic-positive fixtures and asserts the ByRef exclusion and conservative
array-write boundary for FBL-BOOL-012 and FBL-ARR-012. With the composed
1.20.5-2 compiler, the logic, boundary, and state fixtures pass their exact
diagnostic comparisons. The run then stops on test_recurring_dialect.bas
with FBL-LINTER ERROR: SizeOf traversal budget exceeded; later
compiler/runtime controls therefore remain unrun. Source-only installed lint
of the three changed BASIC fixtures reports zero errors and warnings.

A new shared-source build was refused before compilation by
test_storage_guard.ps1: C: had 6.75 GiB free against its 10 GiB reserve.
The sealed API-053 consumer was used for focused checks; no new candidate was
built or installed. The installed linter remains SHA-256
5C5C1AF1FCC4A7A0384142C8C25CA5ECC90EF335E806B81A2C49F0CF5F2400FA.
The current inventory remains 3,102 total, 441 open, and 259 partial; no
official disposition changed. No recurring-test temporary directories remain.

<!-- end of integration continuation 2026-11-06 -->

## Integration continuation, 2026-11-06: W0611 / FBL-INC-024

Pylint W0611 (unused-import) remains deferred in the authoritative inventory.
The sealed private packet UNUSED-NAMESPACE-READY01.json has SHA-256
3BE05A1C649A84125A8DBC0667C79EAF904F54A2565E57AA9CBEEE2DF6DAD01D.
Its consumer 9E5CD521 and producer 38715FE1 match their pinned identities.
All 1,045 packet pins still match. The packet records 39 focused cases with
26 findings, 45 malformed-input controls, 12 workflow controls, 61 source-lint
files with zero findings, and the compiler prerequisite's 17 cases plus 18
malformed controls. The candidate remains private and official inventory credit is zero.

The consumer delta was applied to the shared C:\\fblint source after all
non-generated preimages matched. The generated rule-catalog hunk was excluded
because API-053 had already changed the catalog; the catalog was regenerated
to 869 rules and contains FBL-INC-024. All 11 non-generated consumer
postimages match the sealed adoption manifest. The five compiler postimages
also already matched the current fbc source, so that compiler patch was not
replayed. The installed executable remains unchanged at SHA-256
5C5C1AF1FCC4A7A0384142C8C25CA5ECC90EF335E806B81A2C49F0CF5F2400FA.

The private candidate is not current-tree qualified: its receipt records a
peer change to backend/c/c-abi-parameters.bi after producer build, and marks
CurrentCompilerTreeQualified=false. A fresh shared build was not run because
test_storage_guard.ps1 requires 10 GiB free on C: and the latest measurement
was 6.02 GiB. The focused installed-linter check of the nine changed BASIC
files passed with zero errors and warnings using --no-semantic. W0611 remains
deferred, inventory credit remains zero, and the ledger remains 3,102 total,
441 open, and 259 partial. No candidate was installed.

At the last process check, the separate FURB122 / FBL-IO-028 private consumer
build was still active under batched-file-write-work and had not emitted its
READY packet. Its reservation excludes shared integration files and remains
pending until its own sealed handoff is available.

<!-- end of integration continuation 2026-11-06: W0611 / FBL-INC-024 -->

## Integration continuation, 2026-11-06: pending candidate chains

GROUPING-READY01 (FBL-STYLE-001) proposes three partial upstream mappings:
clang-tidy/readability-redundant-parentheses, clippy/double_parens, and
ruff/UP034. Its 12 shared consumer/compiler targets do not match the recorded
before or after hashes. Its parent chain is ENUM-POLICY, NON-ASCII, and
NUMERIC-SPELLING, which in turn depends on MAGIC-COMPARISON. No packet in this
chain was applied during this continuation.

PROCESS-PATH-READY01 proposes Ruff S607 through FBL-SEC-002, with 826 findings
across 13 configurations. It depends on GROUPING-READY01; its receipt also
records ProcessFixturesExecuted=false. Of its 11 consumer targets, three are
already at their packet postimages and eight have diverged; both compiler
targets have diverged. It is not ready for shared adoption or inventory credit.

The FURB122 / FBL-IO-028 private candidate remains unsealed. The latest
FINAL-GATES-PROGRESS01 receipt records qualify_native.py exit 0 and
qualify_origin.py exit 1, with no origin receipt and no READY packet. No live
FURB122 process was present at the latest check. The C: scratch reserve remains
the build blocker: the build script checks the C:\\fblint root at 10 GiB even
when output is on E:, while C: had 6.20 GiB free and E: had 12.81 GiB. Current
free memory was 8.65 GiB. No additional packet or inventory credit was added.

<!-- end of integration continuation, pending candidate chains -->
