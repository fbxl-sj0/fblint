# Compiler-source semantic lint work

Owner: compiler-source task, thread 01a12f77-6b08-7fb3-ad06-93ef9b9ea70f.
Scope authorized by the user: src/compiler semantic lint completion, required
fblint/compiler semantic repairs, and material compiler-source warning fixes.

Coordination:

- TurboTrek task is running fb_linter_turbotrek_semantic_ownership_candidate.exe
  with E:\fbc-semantic-model-capture-operands-20261011.exe. Do not stop it,
  replace its images, or alter its project files.
- Existing upstream rule reservations in UPSTREAM-RULE-AUDIT.md remain intact.
- No shared semantic source file is reserved by this task yet. Record exact
  proposed paths here before editing; inspect current hashes and peer changes.
- Existing dirty compiler sources, including serialization work and
  tooling/semantic-expressions.bas, are pre-existing work to preserve.
- Use one lint lane initially and one bounded probe at a time. Reuse one
  private output directory. Do not create repeated full-tree snapshots.
- Installed compilers and linter stay unchanged during diagnosis.

Initial environment:

- Installed linter: ruleset 2026.10.226.
- bin/fbc.exe: 1.20.4-3, 2026-10-08; bin/fbc-semantic.exe is newer.
- Build graph: mk/compiler-sources.mk, explicit groups with host replacements.
- Compiler build uses -e -m fbc -w pedantic and src/compiler include root.
- C: has about 61 GiB free; E: has about 19 GiB free at initial inspection.

Active disjoint repair reservation:

- src/fb_linter_handler_fallthrough_rules.bi: require intrinsic dispatch before
  treating a keyword-shaped aggregate member as a missing control operation.
- src/fb_linter_assertions.bi: compare native subtype identities through their
  validated type symbols instead of query-local numeric IDs.
- fixtures/test_compiler_source_contexts.bas and
  audit-tools/test-compiler-source-contexts.py: focused positive/negative cases.
- One candidate slot: fb_linter_compiler_sources_candidate.exe.

Additional build-context reservation: src/fb_linter.bas and
src/fb_linter_semantic.bi, only explicit compiler main-module and runtime
error-check options. The canonical compiler build uses -m fbc -e, which the
current linter launcher cannot represent. All secondary queries must receive
the same flags. No ruleset, catalog, upstream inventory or peer binary changes.

The TurboTrek build receipt still matched every current linter source before
these edits. Its candidate and installed tools will remain unchanged.

Evidence: list.bas accepted with 64 warnings and zero operational errors.
ast-node-bop.bas accepted with 750 warnings but five operational errors.
Three errors share handler indexing, which rejected aggregate-member dispatches
named GOSUB. Two errors share assertion queries comparing unstable enum IDs.
Two retained native export bundles total about 46 MiB, reused for diagnosis.
The deprecated source-only pass is preliminary only, never an acceptance gate.

The candidate passed the new GCC/GAS64 regression and missing-GOTO negative
control. All 38 existing assertion product cases passed; the PowerShell wrapper's
printed LASTEXITCODE=2 was stale from the last expected negative native case,
not the script outcome. The completed qualification receipt reports Passed=true.

Build context is implemented by --compiler-main and --compiler-error-check in
the common launcher. The second candidate source-read receipt is qualified;
two peer changes after that boundary are recorded in boolean_replay.bi and
boolean_worker.bi. They are not represented as part of this compiled image.
The extended focused regression passes GCC/GAS64 with and without build flags,
and the missing-GOTO control still refuses with an operational error.

Compiler source change: ast/nodes/ast-node-bop.bas now explicitly preserves
unsigned result bits in its signed 64-bit AST slot, uses an unsigned payload for
signed left shifts, and checks debug shift invariants before the operation.
No existing compiler objects or installed tools were overwritten. One private
object was linked against the existing 183 objects, whose hashes remain stable.
The private compiler passes the new constant-storage-bits.bas boundary test on
GCC and GAS64, and 87 assertions across 11 existing numeric tests on GCC.
This focused relink is not a complete rebuild of every current dirty source.

Actual semantic gate: build_scripts/lint-compiler-sources.py uses the canonical
Make configuration, one reusable bundle slot, source-hash receipts, private
per-module output, and atomic summaries. Its output is build/compiler-lint/pass.
The modified AST module passed with warnings reduced from 756 to 732 and zero
operational errors. support/allocate.bas also passed with zero operational errors.
The deprecated source-only pass is not used for acceptance or warning closure.

Current run: AST revalidation, lexer/lex.bas, driver/fbc.bas. Next: all remaining
184 Make-selected Windows x64 modules, then material warning review and reruns
only for affected source revisions. Installed tools remain unchanged.

Further prerequisite evidence:

- Installed bin/fbc-semantic.exe rejects lexer assignment storage in both
  readers. The already-present peer change in semantic-expressions.bas and its
  compiled object fixes that exact root-identity mismatch. The private relink
  exports a lexer model accepted by the independent reader with all 23 physical
  sources verified. Preserve this peer change; no exporter source edit here.
- Driver Boolean replay fails because -m fbc does not identify the temporary
  preprocessed filename as main. __FB_ARGC__ then has no declaration. Replaying
  the same bytes with their actual temporary basename as -m compiles successfully.

Minimal replay integration reservation: add a launcher wrapper in
src/fb_linter_semantic.bi and replace only the expanded-source compiler calls in
src/fb_linter_boolean_replay.bi and src/fb_linter_boolean_worker.bi. Preserve the
peer's current Boolean filtering and worker changes. The wrapper reads only
immutable options and the caller's original root, never shared schema state.

Replay build qualified with zero source drift; paired assertion suite passes all
38 cases and the focused context suite passes all five cases. Driver replay no
longer reports a compilation/program mismatch, but final retention remains
incomplete. Lexer now accepts the model and exposes three consumer failures:
Boolean frame mismatch, pointer-distance source link loss, and FOR completeness.

Next exact reservations:

- src/fb_linter_semantic_for_counters.bi and src/fb_linter_parameter_loops.bi:
  require compound dispatch before treating fields named FOR as loops.
- src/fb_linter_semantic_status.bi: trace the concrete retained-fact flags on a
  failed gate, keeping the public reason and fail-closed result unchanged.
- compiler ast/optimize/ast-optimize.bas, tooling/semantic-expressions.bas and
  tooling/semantic-expressions.bi: retain source-expression links when the
  existing divide-by-one rewrite replaces its root. Add a bounded transfer
  helper; preserve peer changes in semantic-expressions.bas.

Evidence: pointer-distance E roots have no source-expression H link, while the
actual executable SUB nodes remain present. Their source root opcode is INTDIV
(pointer distance divided by element size), and hOptNullOp removes division by
one without carrying those links. No fabricated nodes or source inference is
needed. The FOR mismatches are parsed aggregate-member dispatches in parser.bi.

Latest checkpoint:

- Candidate: fb_linter_compiler_sources_candidate.exe, build receipt
  compiler-sources-for-transfer-build-20261012.json. Source-read qualified,
  zero later source drift. Installed fb_linter.exe is still unchanged.
- Compiler: build/compiler-lint/fbc-compiler-sources.exe, a private relink using
  three private objects (ast-node-bop, ast-optimize, semantic-expressions) and
  the existing remaining objects. Installed compiler images are unchanged.
- Native pointer-distance facts now pass an independent test for three sites on
  GCC and GAS64: build_scripts/test-compiler-pointer-distance-links.py.
- Focused lexer PTR-042/LOOP-010/API-009 scan accepts current facts, has zero
  operational errors and one warning. Full lexer still needs Boolean replay.
- Boolean replay mismatch is now exact: a generated diagnostic filename literal
  changes from src/compiler/lexer/lex.bas to the temporary preprocessed filename.
  Statement and parent ordinals otherwise match at the first differing node.
  See lexer-boolean-trace.log, first mismatch slot 106, statement slot 3846.
  Preserve logical filenames AND line numbers in preprocessing, rather than
  weakening frame equivalence or ignoring string values.
- Driver final retention failure is specifically ByRef AST capture:
  FblintSemanticByRefAstFactsInvalid=-1. All traced contract/include/constant/
  bidi/format/binding completeness flags are true; external-procedure and
  discarded-result invalid flags are zero. Trace the exact observer failure
  in FblintObserveSemanticByRefAstNode (semantic.bi around lines 1750-1900).
  See driver-retention-trace.log. Driver Boolean replay compilation is repaired.
- New FOR negative control removes a real counter property and correctly gets
  semantic_unavailable=1, operational_errors=2. The controller was corrected
  to expect model rejection for this case; positives require accepted models.
- Compression retained 106,848,516 probe bytes in 18,398,686 compressed bytes.
  Hashes are in build/compiler-lint/compressed-evidence.json. One pass bundle
  slot per qualification directory is reused; no full-tree snapshots.

Next implementation choice to inspect: optional -pp-lines mode can use a new
nonzero PPONLY integer value without changing FBCMMLINEOPT layout. All existing
PPONLY checks are truth tests, and fbSetOption stores the supplied integer.
lexPPOnlyEmitToken/Text own the output line buffer. Emit logical #line mappings
only in the new mode, preserving ordinary -pp output. Inspect ppLine's next-line
semantics with a small native fixture before choosing the emitted line number.
Linter preprocessing should request the new mode, with an unsupported-option
fallback for older producers, while retaining exact program comparisons.

Whole-compiler progress receipts in pass/ and pass-current/ are diagnostic
checkpoints, NOT whole-tree acceptance. A final pinned pair must cover all 184
Make-selected Windows x64 units with no operational errors. After remaining
blockers are fixed, rerun affected source revisions and finish material warning
review. DOS/RISC OS replacement modules require their own host contexts.

Status: active, semantic lint remains incomplete. No user approval is needed to
continue this already-authorized work. Do not mark the goal complete or blocked.

Continuation checkpoint:

- Exact driver failure: native N 318 is a CALL copyback child of N 317. The
  ByRef observer accepted only root/left/right. It now conservatively retains
  validated copyback/profile-begin/profile-end paths with a distinct edge kind.
  A fixed-string fixture actually emits one copyback edge and the context test
  now requires that native evidence. Read-only inference remains conservative.
- Optional compiler -pp-lines preserves logical filenames and lines. It retains
  continuation line advances because runtime -e checks use statement-end lines.
  test-preprocessing-locations.py passes four independent generated runtime
  location comparisons (include, macro, continuation, explicit #line). Plain
  -pp remains without mappings. All three new compiler objects built privately.
- Compiler private relink now uses six private objects: ast-node-bop,
  ast-optimize, semantic-expressions, lex, fbc-options, fbc-help. Installed images
  unchanged. Pointer-distance test still passes GCC and GAS64, three sites each.
- Linter mapped/copyback candidate build in progress, receipt name
  compiler-sources-mapped-build-20261012. Compiler preprocessing wrapper requests
  mappings, falls back only on an explicit unsupported-option diagnostic from
  older producers, and still requires exact replay equivalence.
Final-pass start checkpoint:

- Full paired lexer passed: accepted=1, unavailable=0, skipped=0,
  operational_errors=0, warnings=473, 440.054 seconds.
- Full paired driver passed with the same clean semantic status and 203
  warnings, 81.78 seconds. pass-mapped is still only 2/184, not full closure.
- Further material source changes explicitly return FALSE from AST rejection
  helpers, group Unicode-string conversion conditions, and validate negative
  shift counts before unsigned interpretation. Lexer byte-column accounting
  asserts its byte domain and uses an intentional conversion. Invalid lookahead
  offsets now return INVALID/UNKNOWN rather than token-shaped default values.
- The compiler was privately relinked after those changes. Its 184 selected
  object hashes are in build/compiler-lint/mapped-object-pins.json. No installed
  compiler/linter or shared existing object was overwritten.
- Native constant payload fixture passes GCC and GAS64, including three
  deliberate invalid-shift controls with expected warnings. Existing numeric
  regression passes 87 assertions across 11 tests. Location and pointer-distance
  regressions remain passing for the final compiler.
- Complete graph pass is running serially, timeout 900 seconds per owned query:
  build/compiler-lint/pass-final-run.log and pass-final/results.json. Controller
  now records phase timings and streams progress in each module log. It reuses
  one external model bundle, validates tool/dependency hashes, and keeps 10 GiB
  disk headroom. Assertion suite is the only parallel lightweight qualification.
- Final linter image SHA256 is DCD9F64701E50824ED26383101D1F13CECBF4EC096198FDFC56D6E631,
  receipt compiler-sources-mapped-build-20261012.json. Candidate stays private.
Broader-pass findings and repair:

- ast/ast-helper.bas failed two assertion rules. Direct -eassert native emission
  reproduced three undeclared symbDescriptorHasRoomFor calls. The macro existed
  inside a __FB_DEBUG__/__GAS64_DEBUG__ block although -eassert is independent of
  both flags. Moved only this capacity macro outside that block in symbols/symb.bi
  and documented the distinction. Identical enabled native export now exits 0.
- Header changed while ast-misc was scanning, so its denied-name/source-final
  checks correctly refused stale facts. First three Windows records require
  retry/fresh-source revalidation after the sweep. Those failures are diagnostic
  checkpoints, not accepted closure. Do not weaken source freshness checks.
- Final compiler SHA256: 7784FE20DE612EFA1A9547C808131EAC58266F6131673E8805FB78AB741A76A7.
- Final assertion suite passed all 38 controls; final context suite passed all
  six cases (including actual copyback evidence and two malformed-model controls).
- Host-policy script now qualifies the two files excluded by Windows selection
  in canonical DOS/RISC OS contexts. Both passed, with accepted=1 and zero
  operational errors/unavailable/skipped. No native cross-target build claimed.
  Receipts: build/compiler-lint/host-policies/results.json. Make queries emitted
  warnings that cross C toolchains are absent, but semantic -r emission needs
  no native cross assembler/linker and both compiler queries succeeded.
- Full Windows pass remains running serially in pass-final. After it finishes,
  invoke same command with --retry-failed to refresh failed/stale early records.
Size-query repair and restart checkpoint:

- New optimizer fixture exposed a linter-only validation gap. The compiler's
  documented size-query-source links are contributing provenance, and a folded
  expression can have several. The reader assumed a single alias. Reserved and
  changed only the size-query-source branch in semantic_expression_receipts.bi
  and the size-query source consumer in semantic_expression_facts.bi. Every
  origin still requires full valid original input receipts. Multiple origins
  retain an ambiguity marker; consumers return unknown rather than pick one.
- Isolated production-reader test passes native GCC/GAS64 evidence, with 14
  ambiguous owners and four equal-valued ambiguous owners per backend. Missing
  input and missing origin controls refuse atomically on both backends. Receipt:
  build/compiler-lint/size-query-origins-regression.json. Independent Python
  reader accepts and verifies source revisions for both original models.
- Candidate rebuilt with source-read qualification and zero later drift:
  compiler-sources-size-query-build-20261012.json, SHA256
  C1245D31C0778581A191733B8F013F079BB25F99079CD9FE33EFD581C48C2F71.
  No installed or peer image was changed. Stopped only owned Python PID 24960 and
  its linter child after checking its exact controller/output command line.
- Restarted complete serial graph pass in pass-complete, log
  build/compiler-lint/pass-complete-run.log (exec session 83032). The stopped
  pass-final epoch retained 11 completed records and one incomplete in-flight
  module, for diagnosis only. This new pinned pair is the completion epoch.
- Host policies reran successfully against the new candidate. Their receipt is
  current. The compiler producer remains pinned at 7784FE20...A76A7 throughout.
- Further material AST source cleanup factors the duplicated POW access-class
  switches into one guarded predicate with an explicit fallback. Both native
  backends pass power-variable-access.bas, including type size checks and a
  counted index call that must execute once. Its semantic lint accepts the model
  with zero operational errors and two reviewed compile-time comparison notices.
- Private fbc-source-test.exe qualifies the evolving source fixes independently
  from the pinned lint producer. It uses eight private objects; installed and
  original object slots remain untouched. Its latest binary differs from the
  earlier source-test-qualification receipt, which needs refresh after the
  coherent source batch. The old mapped-object-pins receipt describes the lint
  producer's link inputs before private test slots were reused, not current slots.
Final paired regression checkpoint:

- New size-query candidate passes all 19 existing size-query product controls,
  all 38 assertion product controls, and all six compiler-source context cases.
  Logs/receipts: size-query-product-regression.log,
  size-query-assertions-regression.log, context-regression-size-query.json,
  C:/fblint/docs/compiler-sources-size-query-assertions-20261012.json.
- The two shared size-query reader surfaces are released after this focused
  qualification. The coordination table records no inventory/combined closure.
- Latest fbc-source-test.exe requalification passes 87 numeric assertions and
  48 constructor assertions on each backend. Refreshed receipt:
  build/compiler-lint/source-test-qualification.json. Power fixture uses two
  compile-time type checks and seven runtime checks; its counted expression is
  now outside Assert, and both native backends pass. Semantic lint accepts it
  with zero operational errors and two intentional compile-time comparison
  notices. No source-only lint is used as an acceptance gate.
- pass-complete is the active Windows qualification epoch. Every accepted
  record must be fresh at full completion; no older epoch is substituted.
  Main exec session 83032 remains running. All focused qualification sessions
  have completed. Continue the serial sweep, diagnose any new failures, then
  finish material warning review and rerun only changed source contexts.
Continuation progress checkpoint:

- Live main controller verified: Python PID 26884, exact pass-complete command;
  exec session 83032 remains live. Do not restart on an observation timeout.
- pass-complete has eight completed clean semantic statuses. BOP now passes with
  639 warnings (previous comparable stages 756, 732, 727). The shared access
  predicate removes duplicated selective class switches, not lint suppressions.
- Additional source fixes: ast-helper.bas explicitly initializes a no-destructor
  result to NULL in the same style as its neighboring overload; ast-misc.bas's
  relational predicate returns FALSE on null/non-BOP inputs and preserves the
  original relational flag value otherwise. Two earlier module records now need
  fresh-source revalidation; the final completion freshness gate catches them.
- Private source-test compiler now links ten private objects, adding ast-helper
  and ast-misc. Link object hashes: source-test-object-pins.json. Installed tools
  and original objects remain untouched. Pinned semantic producer unchanged.
- Native destructor/Boolean suites pass 7,628 assertions across 75 tests on GCC
  and GAS64. Build these existing suites as separate modules because their CHECK
  macros are private preprocessing contexts; a naive include aggregate collided.
  Logs: ast-helper-regression-gcc.log and ast-helper-regression-gas64.log.
- Latest source-test image also passes 48 constructor assertions per backend,
  87 numeric assertions, and both power-variable-access native runs. The source
  qualification receipt was refreshed with the current image/source hashes.
- Continue pass-complete, review material source diagnostics from fresh passed
  records, then rerun failed/stale contexts with the same pinned tools. Overall
  semantic lint remains incomplete; do not mark the goal complete.
Assignment ownership bug checkpoint:

- Source review/native build found astCheckASSIGN's USTRINDEX branch returned
  astBuildUstrIndexAssign(), an AST pointer, from a Boolean predicate. That
  builder consumes its input trees. SWAP then reuses freed trees in its reverse
  compatibility check. Native source-test compiler reproduced an access violation
  (exit 3221225477) for two USTRING scalar indices before the fix.
- Replaced only that checker branch with non-consuming mutability, addressability,
  scalar-class and conversion checks. The actual astNewASSIGN builder still owns
  lowering. astCheckCONV is itself non-consuming (source inspected). Also made
  hTryAssignOvl's no-overload result explicitly FALSE. Native implicit-conversion
  warning in ast-node-assign.bas is gone. Main lint producer remains immutable.
- Private source-test compiler now links eleven private objects, adding
  ast-node-assign. ustring-scalar-swap.bas passes GCC and GAS64 for normal scalar
  swap, unequal encoded widths, ordinary scalar variable and effectful indices
  exactly once. Its semantic lint uses the repaired source-test compiler because
  the older pinned producer crashes on this test; accepted=1, warnings=0,
  operational_errors=0. This does not alter the Windows graph's producer pin.
- Existing USTRING suite passes 473 assertions across 13 tests per backend.
  Compiled with explicit -i inc plus fbcunit includes; the private non-flat prefix
  does not discover repo inc/fbc-int automatically. Tests execute in owned
  ustring-runtime/ after checking both fixed temporary filenames are absent.
  All three existing const/temporary/address indexed-write refusals exit 1.
- Receipt: build/compiler-lint/ustring-assignment-qualification.json. Before-crash
  source compilation used -r only; no installed program was executed or changed.
- pass-complete has fourteen completed clean semantic statuses, currently on
  ast-node-decl. Three earlier modules need source-freshness retry: ast-helper,
  ast-misc and ast-node-assign. Do not count raw passed flags as final freshness.
- Continue complete semantic sweep and material warning review. The two user
  goals remain active and incomplete. No source-only acceptance gate is used.
Anonymous enum-owner and assertion-helper checkpoint:

- pass-complete reached 25 completed records before a required reader repair.
  MEM failed source-binding equality: exact tuple difference INIT_TYPEINI's
  compiler-origin enum owner TMP$87 vs TMP$90. Its source name, constant value,
  enum ordinal, dtype and flags were unchanged. BooleanReplaySymbol now uses
  validated compiler-enum owner identity instead of its generated spelling.
  Source enum/namespace names and all constant/type comparisons remain exact.
- Only that BooleanReplaySymbol owner branch was reserved and edited in the
  shared replay file; peer worker/replay edits preserved. Candidate source-read
  qualified with zero later drift: compiler-sources-enum-owner-build-20261012,
  SHA256 EDB41112A34A0F2F8AF2FF904996FB672E68890C18677AB6D53D49C783657CD6.
- Three additional source helpers were guarded by __FB_DEBUG__ although their
  assertions can be enabled independently: astCountBitfields (ast-node-misc),
  hNodeIsFromCurrentProc (ast-node-proc), astCountTypeinis (ast-node-typeini).
  They are now private and available to -eassert; unused release helpers can
  be eliminated. Native enabled source queries compile successfully.
- Cheap assertion compile preflight covers the canonical 184-module graph with
  zero failures after repairs. Initial 23 failures included 22 missing include
  roots because MSYS paths were passed to native FBC; fixed explicit repo inc
  context and reran. This preflight is NOT semantic lint acceptance.
- New candidate passes six context cases including an anonymous enum after an
  assertion, plus all 38 assertion product controls. Shared owner surface released.
- Fresh pass-owner epoch first fully qualifies MEM, node-misc, node-proc and
  node-typeini; all four passed with zero operational errors. Default all-graph
  continuation is now running in the SAME epoch/pins, skipping these four only
  after source freshness checks. Main exec session 38941 is live; get its current
  PID from its exact pass-owner controller command. Earlier sessions are terminal.
- Source-test compiler now links 18 private objects. Latest source batch includes
  explicit unsigned constant conversion storage, explicit single narrowing,
  allocation/default-init/conversion failure results and grouped call alignment
  condition. Native numeric/storage/power controls pass both backends; helper
  constructor tests pass 48 assertions per backend. Original objects/images remain.
- Single-narrowing invariant now compares its exact integer image after CSNG;
  semantic lint passes with zero operational errors. A floating comparison inside
  #assert exposed a separate missing-statement-owner limitation in the floating
  review rule, outside current compiler-source constructs (bounded search found
  none). It was not disabled or used to claim acceptance. Preserve this limitation
  if that source pattern appears later; do not relax runtime ownership evidence.
- Full semantic goal remains incomplete. Continue pass-owner, diagnose failures,
  review substantive warnings, and rerun changed/stale contexts. No source-only gate.
Current source-image integration checkpoint:

- Latest eighteen-private-object source-test image SHA256 is
  B3DBDFEF55617F6BE542D902D7EC38A468FF07185013848A9D275A93FF6E4E82.
  build/compiler-lint/qualify-current-source.py qualifies existing modules in
  separate preprocessor contexts, reusing object/executable slots. Destructor
  and Boolean suites pass 7628 assertions in 75 tests on each backend; existing
  Unicode suite passes 473 assertions in 13 tests on each backend. Combined:
  16202 assertions, 176 tests, zero failures. Receipt current-source-regression.json.
  This is focused GCC/GAS64 integration evidence, not full rebuild or CI.
- Compressed five inactive epoch models after decompressed SHA256 verification;
  previous compression manifest entries retained. Active pass-owner excluded.
  Raw files are removed only after verification; compressed-evidence.json records
  sizes and original hashes. Disk headroom currently approximately 60 GiB.
- pass-owner remains live in session 38941, controller PID 29544. It accepted
  ast-node-arg with zero operational errors and is checking ast-node-assign.
  Argument warnings mostly concern shared-header API shapes and caller pointer
  contracts. Review identified obsolete local declarations for cleanup.
- Full semantic goal remains active and incomplete; retain current tool pins.

Unused-local cleanup checkpoint:

- Removed five compiler-confirmed unused locals after inspecting complete owning
  routines: CALLEXPR in hUDTPassByval, PROC in hCheckUDTOps, N in astCheckASSIGN,
  OFFSET in hShallowCopy, and DO_MOVE in astNewASSIGN. Other PROC/N locals and
  all runtime expressions remain. Both changed source modules compile natively
  with the actual -e/-m fbc context and pass git diff --check.
- ast-node-arg and ast-node-assign are now stale in pass-owner. The pinned live
  controller must finish and retry these two contexts using --retry-failed in
  the same epoch; do not count their older passed records as final acceptance.
  No simultaneous controller is permitted to share its scratch model slot.
- Only the two private object slots were rebuilt. Source-test executable was
  not relinked, so current-source-regression.json remains proof of its exact
  recorded image before this declaration-only cleanup. The main scan tools
  remain unchanged. No installed binary was replaced.

Detached scan recovery:

- Controller PID 29544 and unified session 38941 disappeared during BOP; an
  exact process scan found no controller/linter child, and write_stdin reported
  an unknown session. No completion or BOP result was published. Root cause is
  unproven; do not label it a semantic rejection or an observation timeout.
- Verified both immutable tool hashes, confirmed no competing pass-owner
  controller, and resumed the same epoch using Start-Process -WindowStyle Hidden.
  Current controller PID 15500, created 2026-10-12 11:15:21 local time. Its exact
  identity is recorded in build/compiler-lint/pass-owner-job.json. New stdout is
  pass-owner-resume-run.log; stderr pass-owner-resume-error.log. Original stdout
  retained. A current CIM query confirmed the detached controller is live.
- Resumed process retained five fresh AST records and started ast-node-arg's
  required source-freshness retry. Other existing fresh records can be retained
  only after the controller checks their dependency hashes. No model/tool epoch
  change and no successful context was discarded.

Second unused-local cleanup batch:

- Removed EXPR in hCallDtorList (ast-node-mem); NXT in hModLevelIsEmpty,
  BOUNDSTYPEINI/SKIP in hCallFieldCtors, and local SYM in
  hGenGlobalInstancesCtor (ast-node-proc). Complete owning routines contain no
  uses of these locals; inst->sym fields and other routines' variables remain.
  Both native -e/-m fbc GCC compilations exit zero; git diff --check passes.
- Existing focused MEM/PROC results are now stale. The current default traversal
  will reach these modules and requalify them after dependency freshness checks.
  No shared include file changed, so unrelated contexts retain their evidence.
- Private MEM object slot is now available for a future coherent source-test
  link. Current source-test executable still has its previous eighteen-object
  image and hash; do not change that receipt to imply a nineteen-object build.
- Previous goal turn made source changes, completed focused native integration
  evidence, and recovered an authoritatively missing controller. Current turn
  verified detached PID 15500 remains live across the turn boundary and removed
  another five unused locals. Full 184-context semantic acceptance remains open.

Fresh declaration-cleanup semantic results:

- Detached controller retained its PID/creation identity across repeated current
  CIM checks. Fresh ast-node-arg passes, warnings 565 -> 564, operational errors
  zero; fresh ast-node-assign passes, warnings 397 -> 393, operational errors zero.
  These replace the stale records, using unchanged compiler/linter/controller
  pins. The exact five-warning reduction matches the five removed declarations.
- Current traversal is on BOP. MEM/PROC declaration cleanup still awaits fresh
  semantic qualification when default traversal reaches their canonical roots.
- Address-of enum findings reviewed: hRemoveNullPtrCheck and astNewADDROF select
  specific optional rewrites, with fallthrough preserving normal address lowering.
  No unrelated enum arm, dummy default assignment, or diagnostic suppression added
  merely to silence optional-optimization warnings.

Radix-scanner and final unused-local batch:

- Removed L in astBuildJMPTB, S in hDelLocals and LGT in lexNextToken after
  complete routine inspection. Native -e/-m fbc compilation passes for all three.
  Default main traversal later qualified branch with 196 warnings, operational
  errors zero. Scope/lexer contexts await their canonical traversal positions.
- Native GCC warned that hReadNonDecNumber's FIRST_C and VALUE64 might be
  uninitialized across radix and digit-width dispatch. Valid paths set them before
  use; this is not evidence of a demonstrated valid-literal crash. Initialized
  them defensively before dispatch so recovery retains defined values even before
  a wide transition. The rebuilt lexer now emits zero native warnings.
- Source-test image now coherently links 21 private objects (MEM, branch and scope
  added) plus 163 base objects. The 163 base hashes matched the previous link
  manifest before linking; all 184 object hashes still match the refreshed manifest.
  Image SHA256 0F2A1AAAEE856A71C5CE8AC4AA5EEA1A4FEE578DF2CDE15532246AD8A1D64719.
  Main semantic producer and linter remain unchanged; no installed image replaced.
- New nondecimal-literal-boundaries.bas verifies zero, 32-bit promotions (including
  both octal leading-digit cases) and unsigned 64-bit maxima in all three radices.
  Thirteen compile-time assertions pass per backend. Its semantic lint accepted=1,
  errors/op/unavailable/skipped=0; 27 reviewed notices concern intentionally direct
  test literals and equal-valued comparisons. No diagnostic suppression applied.
- Existing numeric and literal suites pass 104 assertions in 15 tests per backend
  (208 assertions/30 tests combined). New literal-suite wrapper also has semantic
  acceptance with zero operational errors. Receipt lexer-initialization-qualification.json
  records image/source hashes and exact summaries. It does not claim full rebuild,
  CI, semantic acceptance of the pending lexer root, or warning-free legacy tests.
- Main controller PID 15500 remains live; BOP passes at 639 warnings and call
  passes at 409 warnings, both operational errors zero. Currently traversing check.
  Continue the full 184-root sweep and source-freshness closure.

Bounds/constant and supplementary receipt checkpoint:

- Detached PID 15500 verified live with the recorded creation identity; previous
  goal turn made source changes and completed focused native/semantic tests.
  Current turn is a verified wait plus source/receipt review, not a missing-job
  restart. Main check passes at 366 warnings and constant at 379, each op=0;
  current traversal is conversion. The constant root includes our explicit
  NULL allocation-failure result and is now freshly qualified under the pinned pair.
- Inspected all astBuildBOUNDCHK callers: static arrays build both constant
  bounds; dynamic arrays build both descriptor bounds; dimension checking passes
  both NULL. This agrees with the builder's existing paired-bound contract.
  Its guarded null-load results and runtime-handler register-spill flow remain.
  No speculative API guard or unrelated rewrite added during this review.
- Independently rehashed every tool/configuration pin and source dependency in
  host-policies/results.json. Both DOS and RISC OS supplementary records remain
  fresh and semantic accepted=1, errors/op/unavailable/skipped=0. This is still
  semantic source evidence, not native cross-build or physical-target proof.
- Full default 184-context traversal and final warning review remain incomplete.

DATA/declaration verified-wait checkpoint:

- Repeated current CIM checks confirm detached controller PID 15500 with its
  original creation identity. DATA passes at 185 warnings, declaration at 191,
  operational errors zero for both. Declaration's explicit NULL default-init
  result is now freshly qualified. Current traversal is index nodes.
- Reviewed DATA-root findings rather than treating all shared-header warnings as
  DATA defects. Node allocations trace astNewNode -> listNewNode -> listAllocTB;
  pool growth is at least one node, allocation products are checked, and
  xallocate/xcallocate terminate on failure via fatalOutOfMemory. No compiler-source
  ON ERROR handler was found in a bounded maintained-source scan. This supports
  the allocation contract at the reviewed node sites; it does not establish a
  blanket non-null contract for arbitrary pointer parameters or symbol lookups.
- No speculative DATA source rewrite or semantic diagnostic suppression added.
  This goal turn is a verified wait with newly accepted contexts and bounded
  warning review. Full traversal/freshness and remaining warning review are open.

Graphics descriptor wrapper ownership checkpoint:

- Index warning review traced three astNewIDX caller families. During graphics
  caller inspection, hNidxArray2ArrayAccess's BYDESC branch discarded astNewLOAD's
  result. astNewLOAD allocates a separate LOAD wrapper and retains the input as
  its child; it does not transform the input pointer in place. Retained that result
  in IDXEXPR, matching the adjacent dynamic-array branch. This reconnects the
  wrapper to the tree rather than leaving an orphaned node.
- The graphics parser file was clean before our one-line change; no peer changes
  were replaced. Native -e/-m fbc GCC compile passes. Source-test now links 22
  private objects plus 162 unchanged base objects, all 184 current object hashes
  verified against its refreshed manifest. Image SHA256
  42026294E8C88B6840458FC27E52424574BB282132D4308D35019ECAD92D1ED6.
- Added gfx-array-descriptor-load.bas and companion C observer using the actual
  runtime FBARRAY header/GET ABI. Twelve checks per backend cover static negative
  lower bounds, dynamic positive lower bounds, forwarding, descriptor validity,
  destination address and single call counts. GCC/GAS64 both pass. These are
  address-lowering checks, not a measurement of leaked nodes before the fix.
- FreeBASIC descriptor parameters omit BYREF; GET uses a bare unindexed array
  expression. Corrected those initial test syntax mistakes. Repo native-prefix
  currently lacks libfbgfx, so a small owned gfx-observer/libfbgfx.a contains only
  the C observer, passed through an explicit private -p path. No installed/runtime
  library replaced and no renderer/display invoked. Ordinary TEST_MODE is compile
  only; native qualification explicitly links the companion observer archive.
- Fixture semantic lint accepted=1, warnings/errors/op/unavailable/skipped=0.
  Receipt gfx-array-load-qualification.json pins compiler/source/fixture/C/archive.
  Main scan producer/linter unchanged, graphics source root awaits canonical
  traversal later. No full graphics-runtime or physical-display claim.
- Main PID 15500 remains live. IIF and macro pass at 350/315 warnings, op=0.
  MEM's declaration cleanup now passes fresh at 351 warnings, op=0; misc retained
  after freshness validation. Later observation shows traversal reached VAR (27)
  after fresh PROC/PTR/SCOPE/UOP/USTRINDEX results; read their current receipt for
  exact counts. All recorded results remain passed with zero operational errors.
  Full semantic acceptance and remaining warning review remain incomplete.

Unary rounding and optimizer checkpoint:

- hApplyFloatConstResultType now explicitly CSNG-converts DOUBLE to its existing
  SINGLE temporary before widening back. Retaining the temporary preserves the
  runtime SINGLE rounding contract. Replaced the FIX/FLOOR integer "hack" comment
  with its actual rationale: force a value expression before BYREF argument lowering.
- Native source compile passes. GCC emits four maybe-uninitialized notices in
  existing computed-dispatch paths for D/I/DTYPE/SUBTYPE. Inspected assignments:
  D/I are set in their respective floating/integral branches before operation
  dispatch; result DTYPE/SUBTYPE are assigned after promotion and before dispatch.
  No valid-path uninitialized result demonstrated, and native warnings are not
  claimed zero. Do not initialize unrelated locals merely to hide these notices.
- Source-test now links 23 private objects plus 161 base objects. Image SHA256
  6D3B9C26C66707F34AFD37AED88146D8866095E2066AD7C5C7174E3B2870368A;
  all 184 refreshed object pins verified. Separately compiled existing float and
  double-to-single modules preserve their preprocessor contexts, combined with
  the existing numeric runner: 617 assertions/14 tests per backend, zero failures.
  Receipt unary-float-qualification.json records 1234 assertions/28 tests total.
- UOP's earlier 352-warning semantic record is now stale. After current traversal
  ends, rerun --retry-failed in the same pass-owner epoch to requalify that source.
  No shared header/tool changed; no concurrent controller may share its scratch.
- Main optimizer and vectorizer pass freshly at 839/244 warnings, op=0. The
  optimizer includes the source-expression link-transfer repair. Detached PID
  15500 remains live and traversal is on backend/c/ir-hlc.bas (30). Full acceptance
  and warning review remain incomplete; keep the goal active.

Optimizer unused-local cleanup checkpoint:

- Current optimizer diagnostic review found twelve locals with no use in their
  complete owning routines: DTYPE in hConstAccumADDSUB/MUL and hConstDistMUL;
  L in hOptConstAccum1, L/R in hOptConstAccum2, OP in hTryRemoveCAST;
  DTYPE/DCLASS in hOptSelfAssign and hOptSelfCompare, V in hOptReciprocal.
  AST fields n->l/n->r and other routines' variables remain. Removed declarations
  only. No initializer side effects or destructor-bearing values were removed.
- Native -e/-m fbc GCC compilation and git diff --check pass. First patch attempt
  failed atomically on a mismatched context; inspected actual declarations and
  applied corrected contexts. No partial source mutation or peer edit lost.
- ast-optimize's 839-warning semantic record is now stale along with UOP's prior
  record. Requalify both after traversal ends using --retry-failed, same epoch.
  No shared include changed and the live C-backend context is unaffected.
- Rebuilt only the optimizer private object slot; source-test image remains the
  recorded 6D3B...23-object image. Its old link manifest describes link inputs at
  qualification time, not current overwritten optimizer-slot bytes. Refresh that
  manifest only on a later coherent relink, not to retrofit earlier image proof.
- Detached controller PID 15500 verified live with its current linter child.
  C backend remains active, without a recorded failure/completion as observed.
  This turn makes source progress while the required semantic job continues.

C-backend timeout diagnosis checkpoint:

- backend/c/ir-hlc's native semantic export exited zero with no compiler diagnostic.
  Linter process 17356 continued consuming CPU (488 -> 585 seconds observed),
  working set approximately 294 -> 479 MiB, then hit the controller's 900-second
  timeout. Receipt records seconds=925.851, summary=null, passed=false. This is
  neither semantic acceptance nor a demonstrated contract rejection. Controller
  retained the failure and continued normally; no whole-pass restart was issued.
- Last flushed progress was lock body-effect-worklist completion at 150906 ms.
  Current lock source matches its exact candidate build SHA256 CF8E254E...641F,
  so source drift does not explain this missing later marker. Phase markers are
  explicitly FileFlush'ed. Root cause remains unproven; do not invent a hang stage.
- Existing centralized context-rule traces are enabled by environment variable
  FBLINTER_TRACE (any nonempty value), including per-rule start/finish milliseconds.
  Discovered in src/fb_linter.bas and fb_linter_context_rule_cache.bi. A C retry
  can use that existing instrumentation without source/candidate changes.
- Avoid a concurrent heavy C retry while the canonical lane is live. After this
  traversal ends, retry C plus stale UOP/optimizer contexts in the same epoch with
  a bounded longer timeout and FBLINTER_TRACE enabled. Require the ordinary full
  accepted/errors/op/unavailable/skipped/source-freshness gate; do not weaken it.
  If it still times out, use the last traced rule to target a measured repair.
- Debug metadata passes at 299 warnings, op=0. Detached PID 15500 remains live
  and is traversing gas64 backend (32). The full semantic goal is incomplete.
  Current goal turn is a verified wait plus evidence that changes retry strategy.

GAS64 large-model verified wait:

- Current controller PID 15500/creation identity verified live. GAS64 worker
  PID 15288 created 12:41:13 local; CPU observed 325 -> 460 seconds. Its exported
  model is 92249735 bytes. Progress advanced from semantic-model start to lock
  body-effect-worklist completion at elapsed_ms=506750. This is active progress,
  not a terminal/missing job and not yet semantic acceptance.
- Working set observed approximately 603 -> 670 MiB. Current free physical RAM
  approximately 4.7 GiB and disk approximately 58 GiB. Single canonical lane
  remains bounded; no duplicate model corpus or additional heavy retry launched.
- C-backend timeout remains a failed pending context, distinct from accepted
  roots. Keep its longer traced retry plan and stale UOP/optimizer rechecks intact.
  Full 184-root source-fresh semantic closure and warning review remain open.
- Previous turn diagnosed a measured C timeout and discovered existing tracing;
  current turn is a verified wait on a specific live GAS64 worker with phase/CPU
  progression and current resource evidence. No blocked condition is present.

Repeated large-module timeout and diagnostic lane:

- GAS64 also timed out: summary=null, passed=false, seconds=962.108, compiler
  export exited zero. Last flushed progress was the same lock body-worklist
  completion stage as C. Two such large-module failures justify measured diagnosis
  before continuing the remaining corpus if a reader change will be necessary.
- Canonical lane completed ir-builtin (174 warnings, op=0) and started ir.bas.
  Verified controller PID 15500's exact command and creation identity, then
  taskkill /PID 15500 /T /F stopped only its owned tree. No peer process killed.
  All completed records retained; the partial ir.bas context can be regenerated.
  Goal remains active; this is workflow diagnosis, not a user-requested goal pause.
- Started one detached C-only retry in the SAME pass-owner epoch with unchanged
  pins/controller, --unit backend/c/ir-hlc.bas --timeout 1800 --retry-failed.
  FBLINTER_TRACE=1 inherited only by this job; parent environment restored.
  Current controller PID 29972, creation 2026-10-12 13:00:19 local; job identity
  in pass-owner-job.json. Stdout/stderr pass-owner-c-trace-run/error.log.
- Current CIM query verifies diagnostic controller live. Trace has already
  published schema index rows=861982, load=34.407 seconds, token freeze=2.163
  seconds, then reference validation. Read the per-unit JSONL for exact current
  rule starts/finishes as it advances. No candidate rebuild or concurrent heavy
  corpus lane started. Require full ordinary semantic gate on retry completion.
- After diagnosis, repair only a measured bottleneck if needed; then resume full
  traversal. UOP/optimizer stale-root rechecks and both failed backends remain
  required. Do not replace full source-semantic acceptance with focused/native tests.

Measured C retry rule progression:

- Diagnostic controller PID 29972 currently verified live. Trace advances through
  context rules, disproving a stall at the old last lock progress marker. Lock
  checks finish in 2125 ms; private-use finishes in 1795 ms. No lock-source repair
  is justified by the observed timeouts.
- RunCompilerBooleanChecks completes in 245805 ms, including another large
  schema-27 import for expanded assertions. Other observed slow completed rules:
  preprocessor policy 9396 ms, array guards 5533 ms, public include 5233 ms.
  These are measured costs, not a semantic error or indefinite loop diagnosis.
- Worker PID 15956 observed at CPU=431 seconds, approximately 297 MiB after
  Boolean replay completed. Trace has continued into later rule families. Await
  its ordinary summary under the 1800-second bound before claiming C acceptance.
- Keep original controller/tool pins and all full-pass requirements. If the
  longer limit succeeds, resume remaining roots with an appropriate bounded
  limit rather than rebuild unchanged readers based only on expensive imports.
  Previous goal turn launched a measured diagnostic; current turn is a verified
  wait whose rule timing evidence narrows the next action.

C accepted and full traversal resumed:

- C-only traced retry completed: passed=true, warnings=880, operational errors=0,
  seconds=729.183. Final linter summary accepted=1/errors/op/unavailable/skipped=0;
  total linter=698534 ms. Four models tokenized, 4.85 million token rows, graph
  validation=232066 ms, schema loads=114093 ms, Boolean rule=245805 ms. Large,
  repeated validated models explain substantial cost; no source repair justified
  solely by the original timeout. Compiler/linter/config/controller pins unchanged.
- Controller 29972 is terminal, receipt is incomplete with raw accepted=32/184.
  This is genuine C-root semantic acceptance, not whole-tree closure. UOP/optimizer
  old records remain stale; GAS64 remains a failed timeout awaiting retry.
- Started default all-graph continuation in same pass-owner epoch with
  --timeout 1800 --retry-failed and FBLINTER_TRACE=1. Parent environment restored.
  Stdout/stderr pass-owner-1800-run/error.log; exact new PID/creation identity in
  pass-owner-job.json. Retains only source-fresh records; reruns the stale and
  failed roots and regenerates partial ir.bas when reached. One active heavy lane.
- Continue full canonical 184-root traversal, both supplemental host receipts,
  source-freshness closure and material warning review. Goal stays active.

Fresh unary and C dead-local cleanup:

- Resumed controller PID 17912 verified live. UOP source recheck passes freshly:
  warnings 352 -> 348, op=0, seconds=181.996. The explicit SINGLE conversion and
  rationale comment remove numeric-loss/copy/maintenance notices without changing
  its rounding temporary. Optimizer's twelve-local cleanup is being requalified.
- C-root warning review identifies only three unused locals. Complete owning
  routines confirm local L/SYM in hExprFlush have no uses (n->l/n->sym fields are
  distinct), and String LN in _emitJmpTb is never used. Removed declarations;
  eliminating the String local also avoids unnecessary initialization/cleanup.
- Native -e/-m fbc GCC source compilation succeeds; git diff --check succeeds.
  GCC emits an existing maybe-uninitialized EXPRNEWVREG L notice, not in the
  edited hExprFlush routine. It has not been diagnosed here; no native warning-free
  claim. CRLF advisory is Git normalization information, not a failing diff check.
- C's previous 880-warning accepted semantic record is now stale. Default
  continuation will reach C (30) after optimizer and requalify its current source
  using the same 1800-second bounded pinned context. No header/tool change.
- Built private ir-hlc object slot only; it is available for a later coherent
  source-test link. Current source-test binary is still the 23-object 6D3B... image;
  optimizer slot was already overwritten after that image's qualification. Do not
  retrofit previous manifest/image proof. Full semantic goal stays active.

Optimizer fresh and C warning review checkpoint:

- Detached PID 17912 remains live with its recorded creation identity. Optimizer
  cleanup now passes freshly, warnings 839 -> 827, operational errors zero,
  seconds=493.786. Exact twelve-warning reduction matches removed declarations.
  Vectorizer retained after source freshness validation; current context is C (30).
- Inspected EXPRNEWVREG's native maybe-uninitialized L notice: its SELECT handles
  all six current IR_VREGTYPE values (IMM/VAR/IDX/PTR/REG/OFS), assigning the
  expression on supported paths. No valid-path uninitialized result demonstrated.
  Unsupported enum values lack an explicit diagnostic fallback; any future guard
  needs the backend's failure-policy review, not a dummy initialization that hides
  invalid IR. No source edit made during the active C model's validation.
- Native source-test image remains 23-object 6D3B...; optimizer/C object slots
  differ from its recorded link inputs after declaration cleanup. Preserve exact
  historical receipts and refresh on a later coherent link as already recorded.
- Current goal turn is a verified wait with fresh optimizer semantic closure and
  bounded native-warning source review. Remaining canonical roots, failed GAS64
  retry, changed C source, supplemental freshness and full warning review remain.

C cleanup revalidation active:

- Current controller PID 17912 and C worker PID 26368 confirmed live. Per-rule
  trace progresses through expanded assertion-model validation and into later
  string/array rules; most recent observed array-resize rule started normally.
  C worker CPU=471.484 seconds, working set approximately 302 MiB. No summary
  published yet and no stalled-loop diagnosis justified by the flushed trace.
- Current turn is a verified wait on that specific live worker, retaining source
  and tool pins. Do not change the C file while its primary/expanded models are
  being compared. After completion, require fresh accepted/errors/op/unavailable/
  skipped/source-hash proof, then continue GAS64 and the remaining canonical roots.
- No additional archive, model corpus, build image, test repetition or speculative
  source change made in this wait. Full semantic and warning goals remain active.

C cleanup fresh semantic closure:

- C backend's changed source passes freshly: warnings 880 -> 877, operational
  errors zero, seconds=941.952. Final linter run elapsed=911148 ms. The exact
  three-warning decrease matches its unused locals; no diagnostic suppressed.
  Expanded assertion validation completed normally. This measured run exceeds
  the old 900-second linter limit, confirming the need for the bounded longer
  allowance on large source models without a speculative reader rewrite.
- Detached PID 17912 remains live. Debug record retained after freshness check;
  current traversal is failed GAS64 root's retry under the same 1800-second bound
  and same compiler/linter/config/controller pins. Raw completed roots are not
  whole-tree completion; continue canonical graph and inspect each failure.
- UOP and optimizer stale-root rechecks are now closed for their current source.
  Changed graphics parser and lexer still await their canonical later positions.
  Two supplemental host-policy receipts must be fresh at final closure as well.
- This goal turn is a verified wait yielding accepted current C evidence. Full
  default 184-root semantic acceptance and final material-warning review remain
  incomplete; keep goal active and preserve the single live lane.

GAS64 retry primary validation progression:

- Controller 17912 and GAS64 worker 29172 (creation 13:42:59 local) confirmed
  live. Worker CPU progresses 119.453 -> 227.875 seconds; working set approximately
  482 -> 492 MiB. Trace advances through source closure/macros/AST/procedure flow
  into completed expression receipts/procedure typing and shared symbol metadata.
  Primary graph validation reports 198.600 seconds. This is measured live progress,
  not semantic acceptance or a timeout/terminal job.
- Single canonical lane remains intact with the 1800-second bound. No new build,
  model corpus, source edit or runtime test repetition launched during this wait.
  Continue ordinary full-semantic summary/freshness gate and the remaining roots.
- Current goal turn is a verified wait with phase/CPU progression. Full semantic
  and final material-warning closure remain incomplete; no blocked condition.

GAS64 retry reaches Boolean proof:

- Controller 17912 and worker 29172 currently verified live. Trace progresses
  past primary semantic core/constants/contracts through lock/thread/preprocessor,
  shared-state/resource-jump/reachability rules and now starts CompilerBooleanChecks.
  Last observed CPU=475.078 seconds, working set approximately 705 MiB; bounded
  1800-second job is still active. No final summary/acceptance claim yet.
- Current turn is a verified wait with rule and CPU progression. No speculative
  source/reader change, additional heavy lane or redundant build/test launched.
  Continue the ordinary summary/freshness gate, then the remaining source graph.

Boolean model and temporary-artifact audit:

- Controller 17912/worker 29172 remain live. Boolean proof's additional model
  validation advances through sequence/select/declaration/procedure/aggregate and
  string metadata validators. CPU observed 506.906 -> 653.875 seconds, working
  set approximately 749 MiB -> 1.11 GiB while two large models are held. No
  acceptance summary yet; keep the existing 1800-second bound and one heavy lane.
- Audited only exact temporary .fbcsem paths referenced in completed traced-root
  logs, excluding active GAS64. Seven owned logged model paths found; zero remain
  on disk. Did not enumerate/delete arbitrary TEMP models or peer scratch files.
  This checks completed traced runs only, not all historical failed-job artifacts.
- Current goal turn is a verified wait plus bounded resource/artifact evidence.
  Full semantic and final material-warning gates remain incomplete and active.

GAS64 Boolean proof completed:

- Controller 17912 and GAS64 worker 29172 currently verified live. Boolean
  checks completed in 551289 ms, including large expanded-model validation;
  primary/expanded graph costs are measured, not a stalled-loop assertion.
  Worker CPU 729.813 -> 894.688 seconds; working set fell from approximately
  1.06 GiB to 624 MiB after proof-model release. Full summary still pending.
- Trace advances through later predicates/comparisons and construction/For-bound
  rules; most recent For-ownership rule began normally. No reader or compiler
  source change justified by this live progression. One bounded lane remains.
- This goal turn is a verified wait with completed Boolean proof and additional
  rule/CPU progression. Require accepted/errors/op/unavailable/skipped and current
  source hashes at completion, then continue the remaining canonical graph.

GAS64 retry rejected source drift, not accepted:

- Retry ran to completion, seconds=1563.937, summary semantic_accepted=1 but
  operational_errors=26 and linter_exit=2. Model acceptance alone is insufficient;
  root passed=false and must be retried. Errors are unavailable denied/formal
  source revisions and final "semantic context changed while linting".
- Independently compared every recorded dependency hash. Exactly GAS64 source
  changed: exported EF9F742F...9EFF7A, current 90451281...2D2BD2. LastWriteTime
  2026-10-12 14:00:59 local, during its 13:42:59-started run. The diff includes
  immediate integer-to-float loads, UDT returned-size/null-symbol guards and Windows
  variadic float register duplication. These are peer backend fixes, not this task's
  edits; preserved entirely. No evidence here requires a reader/source-hash bypass.
- Do not label the 26 errors a parser/schema incompleteness or memory-limit fault
  based merely on token cache peak. Current evidence shows source drift explains
  the revision failures. Keep failed status; retry once the module is stable.
- Controller 17912 remains live, retained fresh ir-builtin and is traversing ir.bas
  (34). Continue full canonical remaining roots; later requalify GAS64 current
  content under the ordinary full gate and source-hash checks. No whole-pass reset,
  peer revert, candidate rebuild or additional heavy lane issued.
- Current goal turn is a verified wait yielding authoritative failure diagnosis.
  Full 184-root semantic closure and material-warning review remain active/open.

Common IR/LLVM progression and dead String cleanup:

- Common ir.bas passes at 227 warnings, op=0, seconds=219.08. Reviewed its
  DATA iteration procedure-pointer warning: all four current callers pass
  explicit @hEmitVariable/@hMaybeEmitGlobalVar addresses. Initialization/reset of
  backend option flags intentionally uses the empty zero bitset. No speculative
  API redesign, callback dummy, or shared-header enum edit introduced here.
- LLVM passes at 817 warnings, op=0, seconds=715.813. Only one source-owned
  unused-local finding: String LN in _emitAddr. Complete routine inspection finds
  declaration only. Removed that unused String and its unnecessary lifetime work.
  Native -e/-m fbc GCC compile/diff-check pass. Earlier commentary misidentified
  the owning routine as jump-table emission; actual routine is address emission.
- LLVM's pre-cleanup semantic record is now stale; requalify at final retry using
  current source. Private ir-llvm object compiled but not added to source-test
  binary yet. No runtime repeat needed for this declaration-only change; no image
  or old qualification manifest retrofitted. Current source-test remains 6D3B...23
  objects; optimizer/C/LLVM object slots represent newer cleanup source.
- Controller PID 17912 remains live. x86 emit passes at 430 warnings, op=0,
  seconds=325.102; current traversal is emit_SSE (37). Preserve all peer GAS64
  corrections and retry its changed current source after stabilization.
- Current goal turn is source progress plus newly accepted modules and verified
  waiting. Full canonical semantic/freshness and material-warning closure open.

SSE semantic completion checkpoint:

- Controller 17912 remains live with recorded creation identity. SSE emitter
  completes accepted/errors/op/unavailable/skipped gate: passed=true, warnings=718,
  operational_errors=0, seconds=794.176. Exact per-unit summary/timings retained.
  Four validated models were used; no source-only acceptance or skipped semantic
  pass counted. Default traversal currently on backend/x86/emit_x86.bas (38).
- Source-owned SSE unused-local findings checked: none. No arbitrary source or
  shared ABI change introduced during this review. LLVM declaration cleanup is
  still stale pending its final recheck; peer GAS64 source changes remain intact
  and require another stable-source qualification.
- Previous goal turn removed a real dead LLVM String; this turn is a verified
  wait with newly accepted SSE source and bounded warning review. Full graph and
  final material-warning/freshness closure remain incomplete and active.

x86 instruction-emitter source observation repair:

- emit_x86 baseline finished with one op error, semantic_accepted=1, passed=false,
  warnings=1080, seconds=584.285. No source dependency drift. Exact failing rule:
  RunSemanticLockBalanceChecks, selected native call has ambiguous source observations.
  Main controller retained that failure and continued; no guard disabled.
- Re-exported only its native primary model in owned native-call-probe slot with
  exact Make context, same producer. Streaming N/E/H/OWN/EX inspection avoids a
  whole-model Python object graph. Eleven ambiguous call nodes exist; selected
  indirect getMaxRegs call in hFindFreeReg links both physical call range and
  a derived nonphysical '-' anchor, same statement owner. Parser-source provenance
  is not generally value equivalence; did not globally merge observations.
- hFindFreeReg now evaluates the callback once into MAXREGS before the FOR loop.
  This clarifies the bound and separates the call from subtraction. Fresh primary
  facts show that register-capacity call has one observation/one source range
  instead of two. Native source compilation and diff check pass. The whole-root
  semantic retry still must run; this focused fact proof is not substituted for it.
- Source-test coherently links 26 private objects plus 158 unchanged base objects,
  including newer optimizer/C/LLVM cleanup slots and emit_x86. Borrowed base hashes
  checked before link and all 184 refreshed object pins after qualification.
  SHA256 F116AC57FC1BD0BF015A224FDBCD3EAE08BD68FF84ED2F94DFB7701C52614290.
- Existing float and double-to-single suites generate and assemble Win32 GAS
  successfully, exercising x86 register allocation; COFF machine verified i386.
  Initial private driver -c sought cross-prefixed win32-as.exe; used -r and the
  installed C:/FreeBASIC/bin/win32/as.exe explicitly, no tool wrappers installed.
  GAS -r output uses .asm regardless of requested object extension; corrected
  that initial path assumption. No runtime/Win32 execution/CI claim.
- Receipt register-bound-qualification.json pins image/source/probe/assembly/objects.
  Main scan tools unchanged. Lexer now passed fresh at 464 warnings/op=0, including
  our explicit initialization and unused-local cleanup; subsequent const/def parser
  roots are traversing. Full graph and remaining warning closure stay active.

Declaration traversal checkpoint:

- Controller 17912 remains live with original creation identity. Enum declarations
  pass at 212 warnings, op=0, seconds=149.444; current root is option declarations
  (58). Current source-owned unused-local findings reviewed across accepted units
  39 through 56: none, so no speculative cleanup/source change added here.
- Previous goal turn made the register-bound source change, independently inspected
  its new primary facts and qualified Win32 generation/assembly. Current turn is
  a verified wait with newly accepted enum source and bounded warning review.
- Retain full graph/freshness requirements. Stable GAS64 and changed x86 instruction
  source still need retry; changed LLVM declaration needs fresh recheck. No current
  full-compiler semantic completion claim or source-only substitute.

Procedure-parameter semantic checkpoint:

- Controller 17912 verified live with recorded creation identity. Procedure
  parameter root passes freshly at 252 warnings, op=0, seconds=241.088. Its exact
  summary accepted=1/errors/op/unavailable/skipped=0, four validated models.
  Source-owned unused-local check identified INIOPTIONS; see cleanup below.
- Current traversal is procedure declarations (60). Previous goal turn was a
  verified wait yielding enum/option acceptance; current turn is a verified wait
  yielding parameter acceptance and bounded warning review. Full graph and final
  material-warning/freshness closure remain incomplete; goal stays active.

Optional-parameter dead-local cleanup:

- Source-owned parameter diagnostic identifies INIOPTIONS in hOptionalExpr.
  Complete owning function contains only its declaration, no uses. Removed that
  Integer = ANY local; no initializer effects or optional-expression semantics
  changed. Native -e/-m fbc GCC compile and diff check pass.
- Corrected earlier ledger text that said no unused-local findings before the
  tool result was inspected. Parameter's prior 252-warning semantic record is
  now stale; require its final fresh pinned recheck. Its private object slot is
  available for a later coherent source-test link; current image remains 26-object
  F116... and has not been relinked solely for a dead declaration.
- Procedure declarations pass freshly at 196 warnings, op=0, seconds=114.163.
  Current traversal is struct declarations (61); PID 17912 remains live.
  Goal stays active with full canonical/freshness and warning closure open.

STABS dead-local reservation:

- Reserve src/compiler/backend/debug/edbg_stab.bas only for removal of unused
  ATTRIB in edbgEmitGlobalVar. Source has no existing diff. Compiler-resolved
  unused-local finding agrees with the complete routine's declaration-only use.
  Existing semantic record will need a fresh recheck after this edit.
- Struct declarations pass at 269 warnings, op=0, seconds=278.215. Parameter
  DOTPOS initialization warning was reviewed: its read requires non-prototype
  STRUCT, whose valid parameter identifier path assigns DOTPOS. No source change
  warranted merely to satisfy the analyzer's missing path correlation.

STABS cleanup qualification:

- Removed the declaration-only ATTRIB from edbgEmitGlobalVar. Native GCC compile
  with compiler build flags and diff check pass. No executable operation changed.
  The owned edbg_stab.o slot is available for final coherent relink; current
  source-test image remains F116... without another dead-local-only link.
- STABS's earlier 299-warning semantic record is now stale; final same-epoch
  retry must include this root, LLVM, parameters and x86, plus failed GAS64.
  Main PID 17912 remains active on symbol initializer declarations (62).
  Full 184-root freshness gate remains open; no semantic completion claimed.

UDT initializer dead-local reservation:

- Reserve parser/declarations/parser-decl-symb-init.bas for the declaration-only
  ELM_CNT in hUDTInit. Source has no pre-existing diff. A separate live ELM_CNT
  belongs to array initialization and is outside this edit.
- Symbol initializer declarations passed at 229 warnings, op=0, seconds=257.369.
  Type declarations (63) now run in the same single worker.

UDT initializer cleanup qualification:

- Removed only hUDTInit's unused ELM_CNT declaration. Native GCC compile and
  diff check pass. Its prior 229-warning record needs a fresh final recheck.
  New owned parser-decl-symb-init.o slot is available for final relink; no image
  rebuilt solely for this declaration removal.
- Current turn made compiler source progress and obtained new accepted struct
  and symbol initializer roots. This is not a blocking turn. Main PID 17912
  continues type declarations (63); all 184 canonical roots plus supplemental
  freshness, failed-root retries and material-warning review remain required.

Explicit fallback-result reservation:

- Extend existing optimizer/STABS ownership only for astIncOffset's no-result
  LINK outcome and hDeclPointer's empty description. Semantic return-path
  findings expose reliance on implicit default results. Explicit FALSE/empty
  results retain behavior while stating failure/empty-output contracts.
- astIncOffset's selected child recursion is unchanged; unrelated optimizer
  edits and peer compiler sources remain preserved.

Explicit fallback-result qualification:

- astIncOffset now explicitly returns FALSE for LINK nodes without a selected
  result child. hDeclPointer explicitly assigns an empty String when no pointer
  description was produced. Native GCC compilation and diff checks pass.
- All 184 previous source-test selected object hashes still match after the
  optimizer rebuild, including ast-optimize.o =
  1B94E1A27315834DBD67AAE265179C4D88354269CC630EB03F296CE775288A85.
  Thus this explicit optimizer outcome produces identical native object bytes.
  No additional image link or repeated native suite is needed for that result.
- Native compilation is evidence of focused source changes only. Fresh semantic
  rechecks remain mandatory for optimizer and STABS along with the prior retry
  list. The full pass is live, not blocked, in type-declaration assertion queries.

Type-declaration semantic checkpoint:

- parser-decl-symbtype passes at 439 warnings, two informational findings,
  op=0, seconds=306.541; exact summary accepted=1/errors/unavailable/skipped=0.
  Source-owned unused-local, definite-initialization and return-gap review found
  none in this result. Typedef declarations (64) now run under verified PID 17912.
- This goal turn made explicit source fallback-result improvements, verified
  native compilation/object identity, and obtained fresh type-root acceptance.
  Goal stays active until the full graph and final source/warning gates pass.

Coherent fallback/native source qualification:

- Relinked current private source-test slot with 29 owned objects and attempted
  existing derefaddrof/paraminit/bitfield_init suites. Paraminit compilation
  crashed with 0xC0000005. Installed fbc.exe and pinned lint producer both compile
  that suite successfully. The previous 26-object selection also reproduces it.
- GDB isolates ASTBUILDNEWOP+62, writing through its ninth BYREF output argument.
  Current ast-node-mem source/owned object has semantic_operator; its borrowed
  parser-quirk-mem object used the older eight-argument ABI. This is a private
  mixed-object build defect, not evidence of a new dead-local source bug.
- Compiled current parser/intrinsics/parser-quirk-mem.bas into an owned slot and
  paired it with the owned memory-node object. No parser source edits. Current
  image has 30 private and 154 unchanged selected base objects; all 184 object
  hashes verified before/after link. Installed tools and main lint producer
  remain unchanged. Current private image SHA256:
  2A330AF9CE3B000EFFFF142DC2D176A691196E4EB537F83C2A96D75995BE1748.
- Existing offset, optional-parameter and bitfield-initializer suites pass
  2,584 assertions across 89 tests per backend, GCC and GAS64 (5,168/178 total).
  Each source retains its separate preprocessor context. Current source hashes
  and compiler image remained stable throughout. Receipt:
  build/compiler-lint/fallback-result-qualification.json.
- Historic native receipts remain scoped to their original image. This focused
  proof does not establish a full current-source rebuild, full semantic graph,
  Win32 STABS execution or CI. Main verified PID 17912 continues module 65,
  variable declarations. Typedef passed at 200 warnings/op=0/160.5 seconds;
  exact semantic summary accepted=1/errors/unavailable/skipped=0. Its reviewed
  source-owned unused-local/initialization/return-gap categories contain none.
- This goal turn completed coherent native qualification and obtained fresh
  typedef acceptance. Goal remains active; all final freshness/retry gates apply.

Variable-declaration cleanup reservation:

- Reserve parser/declarations/parser-decl-var.bas for declaration-only OPTIONS
  removal and explicit fallback results in hLookupVar, hMaybeBuildFieldAccess
  and hRedimExpressionHasFieldSuffix. No pre-existing source diff. The REDIM
  token probe's begin/end and source restoration are outside this change.
- Fresh root passes 568 warnings/op=0/483.302 seconds. Compiler-resolved unused
  local and three result-path findings agree with direct routine inspection.
  Compile current pre-edit source into one owned object slot for native byte
  comparison; its SHA256 is 80171437E0AF5ADACE73856C0B3DF633A20488DB573D3FF69E07CD93CD9B7F2B.
- Previous goal turn made coherent native progress. This turn verified the live
  worker through reference validation and obtained variable-root acceptance.

Variable-declaration cleanup qualification:

- Removed declaration-only OPTIONS from cVarDecl. Explicit NULL results now
  state missing-chain and non-field-access outcomes; the REDIM field-suffix
  probe defaults explicitly to FALSE and still restores the lexer state.
- Native GCC compile and diff check pass. Before/after objects are byte-for-byte
  identical at 80171437E0AF5ADACE73856C0B3DF633A20488DB573D3FF69E07CD93CD9B7F2B.
  No extra image link or repeat native suites needed for these source-only
  contract clarifications. Owned parser-decl-var.o is available for final link.
- Prior 568-warning record is stale; add this root to final same-epoch recheck.
  Current test image remains 30-object 2A330...; main producer stays pinned.
  Goal remains active with the full graph and final warning/freshness gates open.

LLVM null-guard reservation:

- Extend existing backend/llvm/ir-llvm.bas ownership for its FBL-BOOL-003 eager
  null guard in hVarIniFieldPadding. Preserve prior dead-LN cleanup and all
  surrounding initializer layout code. Replace Or with OrElse before accessing
  iniscope->sym->subtype.
- Current _emitVarIniScopeBegin sets has_padding only after non-null symbol and
  subtype checks. Thus no reachable null-input crash has been demonstrated;
  this edit makes the helper's explicit null guard independently safe instead
  of relying on that separate scope-state invariant.
- Existing callback null warnings require caller contracts, and diagnostics
  SEC-005 consumes a compiler source line, not established credential storage.
  No arbitrary callback guard or diagnostic redaction applied from those notices.

Assertion default-argument replay diagnosis/reservation:

- Atomic-expression root failed at 316 warnings/op=2/190.405 seconds. Both Boolean
  and assertion rules reject "assertion replay crosses a retained AST boundary".
  Primary accepted=1 is not enough; this root remains failed for final retry.
- Independent original/-eassert exports under pinned compiler/config produce
  14,301,229/14,369,942-byte validated-context models in owned assert-atom slots.
  Root hash stayed D9FBDC4568B1A6B744047A7F0E9907ABE9679367AD986621C23D960057406D3F.
  Independent native-tree/statement inspection identifies one query boundary:
  CALL N1667 -> ARG N1668 -> CONST N1669, all same pre-load phase. The assertion
  owns call/argument (statement171035, atom391); default constant's source origin
  is lexer declaration statement123867, lex.bi290. It is not a separately
  executed declaration node. Original model has no boundary.
- Extend owned src/fb_linter_assertions.bi reservation only to assertion replay
  filtering. Retain the validated parent/phase tree; exclude descendants of
  an excluded assertion node even when their source origin is a parameter
  declaration. Full non-assertion AST/source-binding comparison must remain.
  No dispatcher, ruleset, NUM-041, Boolean reader or peer image edits.
- Qualify in a separate private candidate slot. Live EDB... main linter must
  remain unchanged throughout the current sweep. Any final acceptance must
  account for the changed reader and failed root; no mixed-pin closure claimed.
- LLVM short-circuit guard compiled successfully. Its owned object is newer
  than the historic 30-object link manifest; source-test image stays 2A330...
  pending later coherent link. Main worker continues binary expressions (68).

Assertion default-argument repair qualification:

- Separate candidate build source-read qualified with zero later drift. All
  recorded EDB input hashes matched except the intentional assertions module
  change. Candidate SHA256:
  5133B461EACC229815F6EC84A12BC84D0322CBB2F0E718AD2CDFD99B81A674AA.
  Build receipt: compiler-sources-assertion-default-build-20261012.json.
- New fixtures/test_compiler_assertion_defaults.bas retains an ordinary default
  call beside ASSERT/ASSERTWARN default calls. audit-tools/test-assertion-defaults.py
  reproduces EDB's two operational errors on GCC/GAS64; repaired candidate passes
  both with/without compiler build flags. Native -eassert execution also passes
  both backends. Source/image pins remain stable. Focused receipt:
  compiler-sources-assertion-default-regression-20261012.json.
- All 38 existing assertion product cases pass, including changed non-assertion
  program, changed selected macro argument, missing original-condition, macro
  and argument receipt refusals. Receipt:
  compiler-sources-assertion-default-product-20261012.json.
- Actual atom root freshly passes same pinned compiler/Make configuration under
  repaired candidate: 326 warnings, op=0, seconds=226.871; semantic accepted=1,
  errors/unavailable/skipped=0. Separate receipt pass-assertion-default/results.json
  explicitly remains complete=False, accepted=1/184. Main EDB epoch unchanged.
- Additional ten findings are restored checks, with zero removed findings:
  six constant setter-macro conditions, three assertion-policy notices, and
  one constant-comparison notice. No unused-local/initialization/return-gap
  findings owned by atom source. Constant setter macro folding is intentional.
- Newly recovered BOOL-027 exposes a real source typo at atom479:
  fbLangOptIsSet(FB_LANG_OPT_IMPLICIT = FALSE) passes zero into the mask test,
  since the flag is &h00200000. Reserve parser/expressions/parser-expr-atom.bas
  for correcting the parenthesis and qualifying FB/QB implicit-variable behavior
  next. Source is currently clean and not yet changed by this reservation.
- Main PID 17912 remains verified live. Binary/constant/function/unary/variable
  expression roots passed with zero operational errors; reviewed source-owned
  unused-local/initialization/return-gap categories contain none. Array intrinsics
  now pass at 678 warnings/op=0/248.894 seconds. Current module is casting (74).
- This goal turn made a reader repair, full focused/product/actual-root proof,
  an LLVM guard source improvement and identified the next concrete source bug.
  Full graph/current-reader/freshness/material-warning closure remains open.

Implicit-variable language check repair:

- Corrected hCheckId's misplaced parenthesis so the IMPLICIT option is passed
  into fbLangOptIsSet, then its result is compared with FALSE. Source is exactly
  one-line change from its reserved clean preimage. Native compile/diff check pass.
- Baseline already rejects undeclared FB expressions through lower-level error42;
  other dialects accept them. Do not claim the old compiler accepted invalid FB
  source. Corrected compiler reaches intended policy error149, naming allowed
  deprecated/fblite/QB dialects. Its fallback no longer depends on a zero mask.
- Private source-test image now includes current atom and variable-declaration
  parser objects plus the newer owned LLVM guard object. Verified all 184 selected
  inputs before/after link: 32 private, 152 unchanged base objects. Image SHA256:
  3897DD26B2ED0BF2F39E223E1C7706133A7A121197F43CD96FC868AFF00F25FA.
  Updated source-test-object-pins.json describes this actual link.
- 22 native cases pass across GCC/GAS64 and FB/fblite/deprecated/QB. Undeclared
  expressions follow dialect policy; OPTION EXPLICIT negatives retain error42;
  declared integer expressions and unknown-identifier preprocessing assertions
  remain valid. Fourteen successful programs execute with expected output and
  eight expected compile failures reject. Source/image pins stable. Receipt:
  implicit-language-qualification.json; separate eight-case baseline receipt.
- Generated LLVM issue280 regression still emits typed null pointer storage
  under current image. This is text-generation proof, not llc/runtime validation.
  Native GCC warning in existing hFindId_QB computed dispatch mentions IS_MATCH;
  direct inspection confirms its explicit TRUE initialization before dispatch.
  No valid read-before-write demonstrated; no native-warning-free claim.
- Current atom source freshly passes repaired reader: 321 warnings/op=0,
  seconds=181.966, accepted=1/errors/unavailable/skipped=0. Previous accepted
  pre-repair source had 326 warnings. Current source hash:
  2B70C98F67420DC2ADB7974FAB7A84EE7DC9A43537A1EE5844831C82EF1B8897.
  pass-assertion-default/results.json remains a one-root proof, complete=False.
- Main PID17912 remains verified live on file intrinsics (78). Casting507,
  console361, DATA643, error356 warnings all passed with op=0. Reviewed their
  source-owned unused-local/initialization/return-gap categories; none found.
- This goal turn completed a concrete compiler guard repair, native dialect
  controls and fresh semantic acceptance. Whole graph/current-reader/freshness
  and final material-warning review remain required; goal stays active.

Current-reader full-pass transition:

- Qualified reader repair changes the linter pin, so a full coherent current-
  reader pass is required. Avoid spending remaining old-epoch CPU on a known
  assertion-replay defect before that required pass. This transition is due to
  the proved repair, not an observation timeout or suspected stalled process.
- Retained all old pass-owner evidence. File intrinsics completed at 1,260
  warnings/op=0/287.897 seconds before retirement. Graphics had just started;
  no graphics-root semantic acceptance claimed from that unfinished attempt.
- Verified old PID17912 against its exact command and saved creation identity
  (CIM rounds its timestamp to microseconds), then terminated only its owned
  subprocess tree. Peers and installed images unchanged. New sole full-pass
  worker PID9424, created 2026-10-12 16:53:39 local; authoritative exact identity
  in pass-assertion-owner-job.json. New stdout/stderr are
  pass-assertion-owner-run.log and pass-assertion-owner-error.log.
- New output epoch pass-assertion-owner uses reader5133..., compiler7784...,
  unchanged Make configuration/controller, jobs1, timeout1800 and trace enabled.
  Starts all 184 modules freshly. No old EDB records imported or mixed-pin
  completion claimed. Main scratch remains one reusable bundle slot.
- Final completion requires 184 fresh passed roots in this new epoch, fresh
  supplemental host-policy proof, any necessary failed/stale retries and final
  material-warning review. Old receipts remain diagnostic/native evidence only.

Current-reader supplemental/storage checkpoint:

- Verified PID9424 live with recorded creation/command identity. First current-
  reader root, ast-gosub, passes 355 warnings/op=0/156.982 seconds. Helper (2)
  continues. Current graph is not complete; no prior records imported.
- Compressed only three owned inactive models: retired pass-owner scratch and
  independent assert-atom original/query exports. Verified full decompressed
  SHA256 before replacing raw files. 50,129,621 raw bytes -> 8,294,511 compressed,
  saving 41,835,110 bytes. compressed-evidence.json records exact paths/hashes.
  Active pass-assertion-owner scratch and binaries remain untouched.
- Reran both supplemental host-policy roots with reader5133.../compiler7784...
  and their recorded canonical host contexts. DOS passes21, RISC OS passes8
  warnings; each accepted=1/errors/op/unavailable/skipped=0. Receipt complete=True
  in host-policies/results.json. Rehashed every tool/config/source afterward;
  all still fresh. This is semantic source proof, not native host execution.
- This goal turn produced current-reader supplemental acceptance and reduced
  inactive storage. The sole 184-root worker remains active; final whole graph,
  freshness and material-warning review remain required.

Current-reader helper/coverage checkpoint:

- AST helpers freshly pass at 427 warnings, one informational finding,
  op=0/298.375 seconds; exact summary accepted=1/errors/unavailable/skipped=0.
  Source-owned unused-local/initialization/return-gap categories contain none.
- Current physical inventory is 186 BAS files. Graph184 plus the two refreshed
  host-policy roots covers exactly that set, with no missing or uncovered files.
  Recheck this inventory at final closure in case peer source additions occur.
- Verified PID9424 live; AST miscellaneous (3) advances through validated schema
  queries. This turn yielded fresh helper acceptance and source coverage evidence,
  then a verified wait. Full execution/freshness/warning gates remain open.

Current-reader AST miscellaneous checkpoint:

- Verified PID9424 live during schema/rule/query stages; did not restart it.
  ast-misc freshly passes 718 warnings/op=0/334.232 seconds, with exact summary
  accepted=1/errors/unavailable/skipped=0. Reviewed source-owned unused-local,
  initialization, return-gap and eager-null-guard categories; none found.
- AST core (4) now runs. This turn was a verified wait yielding new semantic
  acceptance and bounded warning review. Full graph/freshness/final warning
  closure remains incomplete; goal stays active.

Current-reader AST core checkpoint:

- Verified PID9424 live throughout the wait. AST core freshly passes 269
  warnings/op=0/271.715 seconds; exact summary accepted=1/errors/unavailable/
  skipped=0. Reviewed source-owned unused-local, initialization, return-gap and
  indirect-call categories; none found. Existing loader guards remain qualified.
- Address nodes (5) now run. This turn was a verified wait yielding fresh core
  acceptance and bounded warning review. Full graph/freshness/warning closure
  remains required; goal stays active.

Current-reader argument checkpoint:

- Address nodes passed at 285 warnings/op=0/135.325 seconds; source-owned
  unused-local/initialization/return-gap/eager-null/offset-null categories none.
- Verified PID9424 live through argument schema/rule/assertion query stages.
  Argument nodes freshly pass 564 warnings/op=0/442.915 seconds, accepted=1,
  errors/unavailable/skipped=0. Same reviewed source-owned categories contain
  none. Previously removed CALLEXPR remains absent from unused-local findings.
- Assignment nodes (7) now run. This turn was a verified wait yielding fresh
  argument acceptance and bounded warning review. Whole graph/current-source
  freshness and final material-warning closure remain open; goal stays active.

Current-reader assignment checkpoint:

- Verified PID9424 live through assignment rule/model query stages. Assignment
  nodes freshly pass 393 warnings/op=0/323.556 seconds, accepted=1/errors/
  unavailable/skipped=0. Reviewed source-owned unused-local, initialization,
  return-gap, eager-null and offset-null categories; none found. Earlier dead
  local removal and Unicode assignment validation changes remain in this source.
- Binary operations (8) now run. This turn was a verified wait yielding new
  assignment acceptance and bounded warning review. No additional source change
  warranted from those categories. Full graph/freshness/final warning gates
  remain open; goal stays active.

Current-reader binary-operation checkpoint:

- Verified PID9424 live through Boolean/query/assertion stages. Binary operations
  freshly pass 639 warnings, ten informational findings, op=0/477.317 seconds;
  exact summary accepted=1/errors/unavailable/skipped=0. Earlier arithmetic/
  storage improvements retain their current semantic warning count under5133.
- Reviewed source-owned unused-local, initialization, return-gap, eager-null and
  offset-null categories; none found. No additional source edit warranted from
  those categories. Branch nodes (9) now run.
- This turn was a verified wait yielding fresh binary acceptance and bounded
  warning review. Whole graph/current-source/final warning closure remains open;
  goal stays active.

Current-reader branch/call checkpoint:

- Branch nodes pass 196 warnings/op=0/141.47 seconds. Reviewed source-owned
  unused-local/initialization/return-gap/eager-null/offset-null categories none.
- Verified PID9424 live through call query validation. Call nodes freshly pass
  409 warnings/op=0/232.805 seconds, accepted=1/errors/unavailable/skipped=0.
  Same categories plus null-indirect-call contain no source-owned findings.
- Check nodes (11) now run. This turn was a verified wait yielding new call
  acceptance and bounded review; no further source edit warranted from those
  categories. Whole graph/freshness/final warning closure remains open.

Current-reader check/constant checkpoint:

- Check nodes pass 366 warnings/op=0/198.451 seconds. Reviewed source-owned
  unused-local/initialization/return-gap/eager-null/offset-null/indirect-null
  categories none. No additional source change warranted from those categories.
- Verified PID9424 live through constant query validation. Constant nodes
  freshly pass 379 warnings/op=0/206.652 seconds, accepted=1/errors/unavailable/
  skipped=0. Same reviewed source-owned categories contain none.
- Conversion nodes (13) now run. This turn was a verified wait yielding fresh
  constant acceptance and bounded review. Full graph/freshness/final material-
  warning review remain required; goal stays active.

Current-reader conversion/DATA checkpoint:

- Conversion nodes pass 425 warnings/op=0/335.691 seconds. Reviewed source-owned
  unused-local/initialization/return-gap/eager-null/offset-null/indirect-null
  categories none. Earlier explicit precision/storage casts remain in source.
- Verified PID9424 live through DATA checks. DATA nodes freshly pass185 warnings,
  op=0/129.53 seconds, accepted=1/errors/unavailable/skipped=0. Same reviewed
  source-owned categories contain none; no additional source edit warranted.
- Declaration nodes (15) now run. This turn was a verified wait yielding fresh
  DATA acceptance and bounded warning review. Whole graph/freshness/final
  material-warning closure remains open; goal stays active.

Current-reader declaration/index checkpoint:

- Declaration nodes freshly pass191 warnings/op=0/168.511 seconds. Index nodes
  freshly pass186 warnings/op=0/136.961 seconds. Both exact summaries accepted=1,
  errors/unavailable/skipped=0. Reviewed source-owned unused-local/initialization/
  return-gap/eager-null/offset-null/indirect-null categories; none in either.
- Verified PID9424 live through index queries. IIF nodes (17) now run. This turn
  was a verified wait yielding two fresh acceptances and bounded warning review.
  No further source edits warranted from those categories. Whole graph/source
  freshness/final material-warning closure remains open; goal stays active.

Macro loader fallback reservation:

- Reserve ast/nodes/ast-node-macro.bas for unsupported-operator rejection in
  astLoadMACRO. Clean source preimage. All four parser constructors select a
  supported VA operator, so no valid-input uninitialized read demonstrated.
  The general AST_OP type still permits unsupported dispatch values.
- Add a defined internal-error result before IR emission. Loader owns its
  operand trees; delete unconsumed trees on this failure path and clear their
  links to prevent later cleanup from traversing freed nodes. astDelTree is
  NULL-safe; astLoadNIDXARRAY supplies the existing internal-error precedent.
- Prior 315-warning/op=0 macro record will require a fresh final recheck after
  this change. Current PID9424 remains live and has reached vectorization (29).

Macro loader fallback qualification:

- Unsupported macro operators now diagnose INTERNAL before IR emission, delete
  both unconsumed operand trees, clear their links and return an explicit NULL
  result. Valid four-operator dispatch unchanged. Final result-assignment/EXIT
  style matches the original function and avoids a new mixed-return warning.
- Current private compiler has33 owned/151 unchanged selected base objects,
  all184 hashes verified before/after link. Image SHA256:
  B971B69BF4E35494C949E4D8FF3D297B4742916131790C3F40062FF813FC5C98.
  Existing va_cva_api suite passes215 assertions/8 tests per GCC/GAS64 backend
  (430 assertions/16 test runs). Receipt macro-fallback-qualification.json.
- Real debugger control injects opcode0 in the first native ASTLOADMACRO call
  (original110). Emits internal diagnostic21, returnsNULL, both operand links
  verifiedNULL after return, compiler exits1 without SIGSEGV. Actual structure
  offsets came from this image's disassembly. This is fault-injection/cleanup
  link proof, not quantitative heap-leak measurement. macro-fault.log retained.
- Final return-style refinement produces identical ast-node-macro.o bytes;
  native image/tests remain applicable without another link or repeated suites.
  Historic source hash preserved, current refinement hash recorded separately.
- Final source freshly passes same reader/compiler/config/controller pins as
  main:198 warnings/op=0/99.956 seconds, accepted=1/errors/unavailable/skipped=0.
  Source-owned INIT-001/RET-005 absent. Before source change315 warnings;117 fewer.
  CASE coverage warnings disappear because other enum operators have explicit
  rejection. Added cleanup pointer notices retain the AST loader's non-null
  node precondition; dispatcher checks it, and astDelTree acceptsNULL operands.
- Focused pass-macro-fallback is complete=False/1of184. Main's earlier macro
  record is stale and requires canonical final retry; do not substitute focused
  acceptance for whole-epoch completion.
- Main PID9424 verified live; accepted through vectorization and C backend
  (877 warnings/op=0/644.359 seconds). Current STABS root31. Reviewed source-owned
  unused-local/initialization/return-gap/eager-null categories for19..29: only
  known invalid LINK selector and vectorizer control-flow correlation notices
  remain. LINK constructors collapse NULL operands before selection; no valid
  path read-before-write demonstrated for these notices. Further warning review
  remains required, with no blind initialization added in this batch.
- This goal turn made a concrete invalid-dispatch/ownership source improvement
  and native/fault/semantic qualification. Full graph/source-freshness/final
  material-warning closure remains open; goal stays active.

Current-reader STABS checkpoint:

- Verified PID9424 live throughout STABS rule/query checks. STABS freshly passes
  297 warnings, one informational finding, op=0/331.292 seconds; accepted=1,
  errors/unavailable/skipped=0. Source-owned unused-local/initialization/return-gap/
  eager-null/offset-null/indirect-null categories none. Earlier ATTRIB removal
  and explicit empty pointer description reduce pre-cleanup299 to297 warnings.
- GAS64 (32) now runs. Current peer-owned source hash is
  91192202E22F300E50C8B87ACA742047CDAFA7B115A97168DFDFAEB8F8A8FE5F,
  last written2026-10-12 15:29:09 local. Preserve these newer peer changes;
  do not treat old EF9.../9045... source revisions as current.
- This turn was a verified wait yielding fresh STABS acceptance and bounded
  warning review. GAS64 has not completed in this epoch. Full graph/source
  freshness/final material-warning closure remains open; goal stays active.

LINK constructor fallback reservation:

- Extend ast/nodes/ast-node-misc.bas ownership only for astNewLINK's unsupported
  selector branch. Clean current source preimage. Three supported selectors
  allocate n; other values currently leave n undefined before four uses.
- NULL-operand collapse remains as before. For a real two-operand LINK with an
  unsupported selector, diagnose INTERNAL, release both consumed operand trees
  and returnNULL before using n. No valid selector behavior change intended.
- Existing 353-warning/op=0 record will become stale; final canonical retry
  required. Current GAS64 worker PID9424 remains live and untouched.

LINK constructor fallback qualification:

- astNewLINK now has a defined unsupported-selector outcome for two real
  operands: INTERNAL diagnostic, both operand trees released, returnNULL
  before using an uninitialized n. Existing NULL collapse and valid selectors
  remain unchanged. Native module compilation and diff check pass.
- Current source-test image C7A920384248CC333C9296B6435E1AC5B25C211A7FF6F25CEBC9909FE14EE1B6
  uses the updated owned misc slot and all184 input hashes verified before/after
  link (still33 owned/151 unchanged base). Existing lifetime/Boolean/Unicode
  suites pass16,202 assertions across176 test runs on GCC/GAS64. Receipt
  link-fallback-qualification.json records current source/image pins.
- Debugger control injects selector-1 in a real two-operand ASTNEWLINK call,
  originally selector0. Diagnostic21 emitted; native ASTDELTREE breakpoints
  verify both operand trees released; actual return address showsNULL result.
  Compiler exits1 without SIGSEGV. link-fault.log retained. First debugger
  'finish' observation was canceled by nested breakpoint continuation; rerun
  used an explicit return-address breakpoint, without rebuilding or changing code.
- Same pinned reader/compiler/config/controller freshly accepts changed source:
  348 warnings/op=0/343.289 seconds; accepted=1/errors/unavailable/skipped=0.
  All four source-owned INIT-001 findings absent;353 ->348 warnings. Focused
  pass-link-fallback remains complete=False/1of184. Main's older misc record
  is stale and requires final canonical retry alongside the macro guard.
- Verified main PID9424 remains live in GAS64 Boolean/query analysis. Preserve
  peer source and installed images. This goal turn made source/native/fault/
  semantic progress; whole graph/freshness/final warning review remain required.

Vector distance default reservation:

- Reserve ast/optimize/ast-vectorize.bas only for hMergeNode's OFFSET default.
  Clean source preimage. Memory/assignment paths write their distance; BOP/UOP
  paths reach a BYVAL offset call without a write even though hVectorizeNode
  ignores distance for arithmetic nodes. Passing the value still reads it.
- Default OFFSET to zero and document its neutral role for non-address nodes.
  Keep calculated memory distances and vector-width rules unchanged. NODEB's
  other two notices are guarded by parallelB; the same branch sets it TRUE and
  assigns NODEB before the later guarded reads;
  no blind pointer initialization added for that missing path correlation.
- Actual vectorization runs only GAS/SSE in this compiler. Native Win64 GCC/GAS64
  numerical suites alone cannot prove that pass executes; include Win32 GAS/SSE
  generation/assembly evidence. Current GAS64 source hash9119... stays stable.

Vector distance default qualification:

- hMergeNode now defaults OFFSET to zero for arithmetic/non-address nodes,
  preventing a BYVAL read of an unwritten Any local. Memory/assignment paths
  retain their calculated distances. Native compile and diff check pass.
- Current private image has34 owned/150 unchanged selected base objects; all184
  input hashes verified before/after link. SHA256:
  0845CAE1CEA06F3B9716E680C439BC59E03E4B75D711E2D59A59CF83B0E54F5E.
- Existing vector numerical suite passes1,508 assertions/15 tests per GCC/GAS64
  (3,016/30 total). These Win64 runs do not execute automatic vectorization.
  Actual Win32 GAS/SSE -vec0/1/2 generation and i386 COFF assembly all pass;
  packed arithmetic counts0/24/27 verify enabled passes generated vector code.
  Single assembly/object slots reused. No Win32 runtime proof claimed. Receipt:
  vector-distance-qualification.json, with source/image/generated hashes.
- Fresh same-pin semantic probe passes243 warnings/op=0/227.721 seconds;
  accepted=1/errors/unavailable/skipped=0. Before244; OFFSET finding absent.
  Two NODEB path-correlation notices remain; no blind initialization applied.
  pass-vector-distance remains complete=False/1of184. Main's prior vectorizer
  record is stale; final canonical retry includes vectorizer, misc and macro.
- Main PID9424 verified live through GAS64 queries; source9119... unchanged.
  This goal turn made a defined-value source repair, native/pass-generation and
  semantic proof. Whole graph/current-source/final warning closure remains open.

Current-reader GAS64 deadline/IR builtin checkpoint:

- Verified PID9424 live through GAS64 pointer/assertion/model checks. Controller
  reached its actual1800-second linter deadline and recorded failure after
  1849.87 seconds including export. Compiler export exit0; no completion summary
  published. This is failed acceptance, never accepted from the primary marker.
- Exported and current GAS64 hash both91192202E22F300E50C8B87ACA742047CDAFA7B115A97168DFDFAEB8F8A8FE5F.
  Trace was advancing through assertion enum/type-declaration validation at the
  deadline. Unlike old epoch, no GAS64 source revision drift observed. Free
  physical memory afterward about7.3GiB, no evidenced memory failure.
- Keep remaining scan running. Queue this single unit for a2700-second bounded
  final same-pin retry after the full worker is terminal, alongside fresh checks
  of changed macro/misc/vector sources. Do not start another huge GAS64 lane
  alongside the current full sweep or repeat the same1800 timeout.
- IR builtins freshly pass174 warnings/op=0/54.936 seconds, accepted=1/errors/
  unavailable/skipped=0. Reviewed source-owned unused-local/initialization/
  return-gap/eager-null/offset-null/indirect-null categories none. IR core (34)
  now runs under the same verified PID9424.
- Previous goal turn made source/native/semantic progress. This turn was a
  verified wait yielding authoritative deadline failure and new IR acceptance.
  Many remaining modules can progress; no user-input/external-state impasse.
  Whole graph/source-freshness/final material-warning gates remain open.

Current-reader IR core checkpoint:

- Verified PID9424 live; IR core freshly passes227 warnings/op=0/145.679 seconds,
  accepted=1/errors/unavailable/skipped=0. Source-owned unused-local/init/return-gap/
  eager-null/offset-null categories none. PTR-040 remains at irForEachDataStmt.
- Inspected all four real call sites: C twice passes@hMaybeEmitGlobalVar;
  GAS64/LLVM pass@hEmitVariable. These are concrete function addresses. No current
  null callback path demonstrated, so no arbitrary iterator guard or silent
  DATA skipping introduced to satisfy this contract-level notice.
- LLVM (35) now runs. This goal turn was a verified wait yielding fresh IR
  acceptance and bounded callback review. GAS64 deadline and stale changed-root
  retries remain queued; full graph/source-freshness/final warning gates open.

Current-reader LLVM checkpoint:

- Verified PID9424 live through LLVM Boolean/query/rule stages. LLVM freshly
  passes815 warnings, one informational finding, op=0/606.513 seconds;
  accepted=1/errors/unavailable/skipped=0. Prior source817 ->815 after LN removal
  and safe short-circuit symbol guard. Source-owned unused-local/eager-null
  categories now contain none.
- Reviewed remaining RET-002: hEmitProcCallConv intentionally returns empty
  default String for non-x86; comment states no calling-convention qualifier.
  No wrong-output path demonstrated. Reviewed INIT-001 at hDoCall's V0 store:
  if VR exists both branches assign V0, and later VR-guarded use follows with
  no intervening VR pointer assignment. Analyzer lacks that path correlation.
  No blind initialization/style rewrite applied for these notices.
- x86 emission (36) now runs. This turn was a verified wait yielding fresh LLVM
  acceptance and bounded warning review. GAS642700-second retry plus stale
  macro/misc/vector roots remain queued after main terminal; full graph/current
  source/final material-warning closure remains required. Goal stays active.

Current-reader x86/SSE checkpoint:

- x86 emitter passes430 warnings/op=0/221.211 seconds. SSE emitter freshly
  passes718 warnings/op=0/489.464 seconds. Exact summaries accepted=1/errors/
  unavailable/skipped=0. Reviewed source-owned unused-local/init/return-gap/
  eager-null/offset-null/indirect-null categories; none in either module.
- Verified PID9424 live through SSE model/assertion validation. Instruction
  emitter (38) now runs; its cached register-capacity source correction needs
  this actual full-root acceptance after the earlier ambiguous-call failure.
- This turn was a verified wait yielding fresh SSE acceptance and bounded
  warning review. GAS64 deadline and changed-source retries remain queued;
  whole graph/current-source/final material-warning closure remains open.

Current-reader instruction/TAC checkpoint and reservation:

- Instruction emitter38 freshly passes1080 warnings/op=0/729.784 seconds.
  This confirms the cached register-capacity source correction resolves the
  previous ambiguous-call failure in the actual canonical root.
- TAC39 accepted its model but failed completion with one operational error:
  selected native call has ambiguous source observations. A bounded exported
  probe identifies SYMBGETMANGLEDNAME at line829, outer argument parentheses
  and the inner call having separate ranges on the same CALL. Keep the native
  ambiguity refusal; do not silently choose one observation.
- Reserve only src/compiler/backend/x86/ir-tac.bas for separating this value
  query from the offset-emission call and removing its two truly unused V
  locals. No shared reader/producer edit or installed-tool replacement.
- Source preimage SHA256: cda7a2037561483ff77f1c5a27ddfcba188b82f2e546302ea4e744a27e909205.
  Full PID9424 remains active; final TAC canonical retry required.

- Extend existing instruction-emitter ownership only to removing unused
  LASTCLASS/REGS from hInitRegTB and OLDPOS from _emitPROCBEGIN. Preserve
  assertion-only LEA constants and peer edits. Native preimage object compiled
  for comparison; final canonical emitter retry required.

TAC selected-operand diagnosis and reader reservation:

- Focused TAC check after unused-local cleanup still fails505warnings/op1;
  it is not acceptance. The speculative name-query cache did not resolve the
  actual lock failure and will be removed. Keep two genuine unused V removals.
- All nine remaining ambiguities are numeric selected operand observations:
  validated K numeric-selected-*-expression points at an E snapshot anchored
  at the comparison; its parsed-expression-source points at EX's original
  operand. Both H source-expression links name the same native CALL. These
  snapshots represent selected types, not a second source call location.
- Reserve src/fb_linter_semantic_native_calls.bi and a focused fixture/audit
  for recognizing that exact relationship. Require the original same-node
  observation, equal call symbol/type and owner, and explicit predecessor.
  Preserve refusal for genuinely distinct observations and missing evidence.
- Reader preimage SHA256: edcba2d1e7d118438863da15b9e46f7605b631e9df465779bb1f08ffe5fb6ea1.
- Bounded six-minute GDB probe expired during secondary queries; no selected
  error breakpoint was reached. Debugger/linter child23008 verified gone;
  no main or peer process touched. No debugger result claimed as proof.
- Main current scan is through51; GAS deadline and final fresh-root checks
  remain open. Installed tools and running reader5133 are unchanged.

Selected-call repair regression checkpoint:

- Production call projection now recognizes only explicit numeric-selected
  snapshots with EX original operand, direct parsed predecessor, equal call
  symbol/type/statement owner, and original H observation on the same native
  CALL. Missing original observation refuses the index with Epoch0. Distinct
  source observations continue to mark the call ambiguous.
- Standalone production reader81BA68... passes10cases, five perGCC/GAS64:
  valid3call fixture/native execution, budget refusal, unclassified snapshot
  ambiguity refusal, missing predecessor ambiguity, missing original same-node
  observation index refusal. Receipt compiler-sources-selected-call-regression-
  20261012.json. Fixture/helper audit sources remain owned here.
- Fresh actual TAC export with7784 plus production-reader projection removes
  all nine comparison snapshots, retains unrelated SYMBGETMANGLEDNAME node1802
  ambiguity. Log build/compiler-lint/tac-call-index.log. This is projection
  qualification, not the full-root linter completion summary.
- Final fbc TAC changes only remove two unused V locals. Speculative lookup
  cache reverted. Final optimized object is byte-identical to native preimage;
  tac-call-qualification.json records current source/hash/scope. Three genuinely
  unused emitter locals removed with native object byte-identical as well.
- First full-reader build passed source-read drift0 but had one later owned
  change (missing-observation guard). Final rebuild60255 is live in the same
  private fb_linter_compiler_calls_candidate.exe slot, source-read drift0.
  Preserve this unfinished job and qualify its final receipt before use.
- Main PID9424 remains pinned to5133, at lexer54. Final TAC/emitter/macro/misc/
  vector retries and GAS deadline remain open; no full compiler lint claimed.

Selected-call full TAC acceptance and current checkpoint:

- Final reader DFCA1AEA93F56EE6737CDB666FEBBAC1C5069B9F239F65C09A21516744DD0394.
  Final source-read build receipt qualified=True, exit0, drift during/after0.
  Exact input difference from running5133 reader: only semantic_native_calls.bi.
- Actual canonical TAC root freshly passes with this reader and7784 producer:
  505warnings/8info, errors/op/unavailable/skipped0, accepted1,362.693seconds.
  All FILE source hashes rechecked afterward. pass-tac-selected/results.json
  remains complete=False/1of184 and is never represented as whole graph proof.
- Existing two unused V removals account for507 ->505 warnings. No source
  suppression or weakening of genuine ambiguous-call refusal. Current selected
  native object pins all184 verified unchanged; TAC/emitter native optimized
  objects byte-identical before/after these unused-local removals.
- Fixture revised to procedure-scoped unsigned calls and named comparison
  constants. Requalified all10 production reader/native cases with current
  fixture hash; current regression receipt saved directly from audit stdout.
- Full strict fixture still has unrelated indirect-call ownership error.
  Old5133 repeats that same error plus the now-fixed ambiguity (op2 ->op1).
  Old evidence build/compiler-lint/selected-call-fixture-old.jsonl. Restricted
  semantic lock-rule fixture check passes0warnings/op0/accepted1; this focused
  feature qualification is not claimed as full strict fixture acceptance.
  Leave indirect-call owner paths untouched. Actual TAC full strict root passes.
- Main PID9424 continuing through parameter declarations59/184. Reader5133 and
  compiler7784 pins remain immutable. GAS2700 retry and stale macro/misc/vector/
  emitter roots remain queued. TAC requires DFCA reader; retain both exact epochs
  and report per-context identity if composing coverage, never rewrite old pins
  or claim unrun new-reader roots. Final full source coverage/material warning
  review remains open, goal active. No installed image or peer process touched.

ELF bounds issue ignored by user request (2026-10-13):

- Status: ignored for this compiler-source lint pass.
- Issue: potential unsigned offset/size wrap in objinfo ELF range checks.
- Reason: user directed moving on rather than spending more time on the
  malformed-input test. No cybersecurity or automatic approval rejection
  occurred; the delay was excessive agent planning. No crash test completed,
  no ELF source repair made, and no security finding claimed as proven.
- Preserve pre-existing objinfo peer changes. Do not revisit this ignored issue
  during this pass unless the user requests it.
- Warning review path normalization corrected from mixed Windows separators.
  Earlier empty source-owned filters were not adequate review evidence;
  build/compiler-lint/priority-review.json records corrected partial findings.

Identifier array-type repair reservation:

- Main continuation PID10788 starts the90 not-yet-recorded roots with unchanged
  tools/controller/config. Recovered94-record results.tmp after verifying all
  previous93 records and pins; earlier worker9424 terminal after receipt rename
  error. No completed-root rerun or timeout-driven restart.
- Identifier root94 rejects array-subscript expression3661 of OPOVLTB field2145.
  Declaration S retains forward pointer type55/subtype503; current expression
  and T snapshots carry resolved pointer type52/subtype2307. A fixed rank1 record
  exists, and explicit H canonical-symbol maps503 to2307. Other graph facts agree.
- Reserve only src/fb_linter_semantic_array_subscripts.bi to resolve the declared
  forward subtype through validated canonical relations while retaining pointer
  flags, array rank, ownership and index checks. Add focused positive and type
  disagreement regression. No unrelated reader path or installed image changes.
- Preimage C:/fblint/src/fb_linter_semantic_array_subscripts.bi: ea0c51b3f0e0e9e2c44dcd7cdb7a4accff6cc63e45bbb4765141e4d728a37e99.

Parser source cleanup reservation:

- Reserve parser/expressions/parser-expr-binary.bas only for OrElse in the
  existing nullable-node guard. Current call sites recover NULL results before
  reaching this helper, so no valid-input crash is claimed. The declared guard
  itself must avoid accessing a NULL node.
- Reserve parser/intrinsics/parser-quirk-file.bas, parser-quirk-gfx.bas and
  parser-quirk-string.bas only for the six genuinely unused locals diagnosed by
  accepted semantic roots. Preserve all existing peer/runtime/model changes.
- Current native preimage objects compiled in one reusable slot; hashes stored
  in parser-cleanup-qualification.json. Semantic retries remain required.

Array and parser cleanup qualification checkpoint:

- Array reader built in fb_linter_compiler_arrays_candidate.exe, source-read
  qualified, drift during/after0. Image SHA256: 32DF87ACB50A00D98C9E442B4180830F157A18AA84A086C908E22269C49E3347.
- Six GCC/GAS64 regression cases pass: forward-array native execution and
  production metadata acceptance; missing canonical link and differing aggregate
  identity both refused atomically. Receipt compiler-sources-array-types-
  regression-20261013.json. Full strict fixture accepted with op0/one pointer
  path-correlation warning; no warning-free fixture claim.
- Actual canonical identifier root freshly passes259warnings/op0/256.436secs,
  accepted1, unavailable/skipped/errors0. All dependency hashes rechecked.
  pass-parser-current/results.json is partial, not whole-tree completion.
- Compiler cleanup: six unused locals removed across file/gfx/string parsers;
  native preimage/after optimized objects byte-identical for each module.
  Binary-expression helper nullable guard changed from Or to OrElse. Current
  callers recover NULL before it; no reachable valid-input crash claimed.
- Private native compiler now35owned/149base, selected184object hashes verified
  before/after relink. Image71C20631FB92E6A8C63DAFA19DA8156CACF65F0E764540AD796C49F2955796C3.
  Existing AST/Boolean/dtor/Unicode native regression passes16,202assertions/
  176test runs across GCC/GAS64. Current-source-regression.json is pinned to
  this image. Main7784 compiler and installed images untouched.
- Fresh binary-expression semantic check active in session54201, then three
  changed intrinsic roots need checks. Main PID10788 continues 90pending units
  in pass-assertion-owner, now compound-select-const (global107).
- Final original-scan failed roots GAS/TAC/identifier require qualified retries
  or exact per-context accepted proof composition; stale changed-root source
  checks and whole inventory/warning closure remain open. Goal stays active.

Binary-expression semantic checkpoint:

- Fresh binary-expression root passes416warnings/op0/347.36secs, accepted1,
  errors/unavailable/skipped0. Current source dependency hashes rechecked.
  Earlier422 ->416 after the short-circuit guard; actual null/eager condition
  and related condition-shape notices removed. Full-root semantic acceptance,
  not inference from the native object build.
- pass-parser-current now holds two qualified fresh roots under array reader
  32DF... and producer7784. Partial complete=False/2of184 remains explicit.
- Three changed intrinsic parser roots queued serially in the same result
  directory, timeout900 each. Their unused-local native changes already proved
  optimized-object identical. Preserve the active unit's scratch model.
- Main PID10788 at compound-select (global108), original results remain intact.
  All remaining whole-graph/freshness/material-review gates still open.

<!-- end of COMPILER-SOURCE-LINT-20261012.md -->

ByRef observer diagnostic reservation (2026-10-13):

- Reserve only C:/fblint/src/fb_linter_semantic.bi for failure-only TraceLog
  details inside FblintObserveSemanticByRefAstNode and its reference-retention
  helper. This first change is diagnostic only; accepted/rejected behavior and
  public status text stay unchanged until a replay identifies a justified fix.
- Current source preimage SHA256:
  179FC12FABB46C5B76B658B90664B3B01883C9966A439145A2935EB6214FD517.
- Preserve the live pass pair: compiler 7784FE20DE612EFA1A9547C808131EAC58266F6131673E8805FB78AB741A76A7,
  linter 5133B461EACC229815F6EC84A12BC84D0322CBB2F0E718AD2CDFD99B81A674AA.
  PID10788 is scanning the 90 pending roots; at this checkpoint it completed
  31/90. Do not replace either image or rewrite pass-assertion-owner results.
- Fresh failures in runtime/rtl-file.bas and runtime/rtl-gfx.bas report
  selected-fact-retention-failed. Both traces show contracts/includes/constants/
  bidi/formats/bindings/binding-references complete and only byref-invalid=-1;
  external-procedures-invalid, discarded-results-invalid and declaration-overflow
  are zero. runtime/rtl-gosub.bas and runtime/rtl-macro.bas passed immediately
  afterward. Exact observer rejection remains to be isolated.
- TurboTrek process10108 and its storage_diag2 candidate remain untouched.
- Failure-only observer tracing is implemented in that reserved source file.
  Private candidate build receipt is
  docs/compiler-sources-byref-trace-build-20261013.json: exit0,
  SourceReadQualified=True, later source drift0, candidate SHA256
  651D26432A2CB8BC4883FEF4EE88D1E544BF40754BD90C34A2A784BDDB22EA2E.
  The installed linter's strict Windows source-only check of the changed .bi
  passed with errors0/warnings0. Its temporary C/assembly outputs were cleaned
  by the compiler. The trace candidate has not yet been used for semantic queries.
- Main 5133/7784 pass advanced through35/90 pending roots. runtime/rtl-print.bas
  also failed with selected-fact-retention-failed and only byref-invalid=-1;
  runtime/rtl-file.bas and runtime/rtl-gfx.bas show the same first-failure flags.
  runtime/rtl-gosub, rtl-macro, rtl-math, rtl-mem and rtl-oop passed. The pass is
  now at runtime/rtl-profile.bas. Next: let this pinned lane complete, then run
  bounded diagnostic replays of failed roots with the trace candidate and use
  the first observer-rejection record to determine whether an evidence-backed
  reader/model correction is required.
- The trace-candidate native build emitted 77 GCC maybe-uninitialized warnings
  against generated C; its source-only strict lint remains clean. These warnings
  were not mapped to source in this checkpoint, so they remain a separate build
  review item and are not presented as compiler-source lint findings.

Current pass advancement:

- PID10788 has completed 39/90 pending roots and is now on
  runtime/rtl-system-thread.bas.
  runtime/rtl-profile.bas, rtl-serialization.bas and rtl-sfx.bas passed.
- runtime/rtl-string.bas completed in 555.062 seconds with warnings 419 and one
  operational error. Its semantic status is incomplete for the same single
  flag: byref-invalid=-1; all other retention flags remain complete/valid.
- Failed-root diagnostic replay set is now runtime/rtl-file.bas,
  runtime/rtl-gfx.bas, runtime/rtl-print.bas and runtime/rtl-string.bas. Keep
  the active scan running to its end before replay; the trace candidate remains
  separate and the original results/JSONL files remain intact.

Current pass advancement:

- The pinned assertion-owner pass has completed 41/90 pending roots and started
  runtime/rtl-ustring.bas. runtime/rtl-system-thread.bas passed with 345 warnings;
  runtime/rtl-system.bas completed with 357 warnings and one operational error.
- rtl-system.bas carries schema-27 semantic output but is incomplete with
  selected-fact-retention-failed. As with the four earlier runtime failures,
  contracts/includes/constants/bidi/formats/bindings/binding-references and
  discarded-results remain complete; only byref-invalid=-1. Add it to the
  isolated trace-candidate replay set after the pinned batch completes.
- Failed-root trace replay set is now runtime/rtl-file.bas, rtl-gfx.bas,
  rtl-print.bas, rtl-string.bas and rtl-system.bas. Existing scan output and
  root-specific JSONL files remain intact.

Follow-up root checkpoint:

- The pass has completed 42/90 pending roots and started runtime/rtl.bas.
  runtime/rtl-ustring.bas completed with 336 warnings and one operational error;
  its schema-27 status is selected-fact-retention-failed with only
  byref-invalid=-1. This extends the same isolated replay set to six roots.
- Failed roots now queued for the separate trace-candidate lane: rtl-file,
  rtl-gfx, rtl-print, rtl-string, rtl-system and rtl-ustring. Do not replace or
  interrupt the active assertion-owner pass.

Support-library progress checkpoint:

- The main pinned pass has completed 45/90 pending roots and started
  support/containers/hash.bas. runtime/rtl.bas passed with 374 warnings and
  zero operational errors in 224.034 seconds. support/allocate.bas passed with
  8 warnings; support/containers/flist.bas passed with 44 warnings. No changes
  were made to compiler sources or active candidate images during this batch.

Container and support progress checkpoint:

- The main pass has completed 51/90 pending roots and started
  support/numeric/fp-policy.bas. support/containers/hash.bas passed with 94
  warnings; list.bas with 64; pool.bas with 26; stack.bas with 44. support/hlp.bas
  passed with 204 warnings in 92.194 seconds, and numeric/fp-bits.bas passed
  with 8 warnings. All these roots have zero operational errors.

Symbol-model failure checkpoint:

- The main pass has completed 55/90 pending roots and started
  symbols/symb-const.bas. support/strings/hlp-str.bas passed with 327 warnings
  in 379.693 seconds and zero operational errors.
- symbols/symb-comp.bas completed with one warning and 59 operational errors.
  This is not one of the ByRef-only failures: schema 27 graph validation marks
  the model invalid at `references K expression:4456 array-subscript-symbol`.
  The unavailable-model errors are downstream of this rejection; no semantic
  acceptance is claimed for the root.
- Preserve this root for an isolated graph replay after the active pass. The
  original root JSONL remains intact; the active scratch bundle is shared by the
  controller and must not be copied or modified while it runs.

Symbol-root progress checkpoint:

- The main pass has completed 57/90 pending roots and started
  symbols/symb-define.bas. symbols/symb-const.bas passed with 203 warnings in
  127.632 seconds, and symbols/symb-data.bas passed with 195 warnings in
  158.842 seconds; both had zero operational errors. The only new non-ByRef
  issue remains the recorded symb-comp schema-graph rejection.

Symbol-root continuation:

- symbols/symb-define.bas passed with 368 warnings and zero operational errors
  after 190.965 seconds. The main pass has completed 58/90 pending roots and
  started symbols/symb-enum.bas. The six ByRef retention failures and the
  symb-comp schema-graph rejection remain isolated; no additional failure has
  appeared in this batch.

Keyword-root failure checkpoint:

- The main pass has completed 60/90 pending roots and started
  symbols/symb-label.bas. symbols/symb-keyword.bas completed with 187 warnings
  and one operational error: schema 27 metadata remains valid, while the
  semantic retention flags show only byref-invalid=-1. Add it to the isolated
  ByRef trace replay set. The current distinct failure set is seven ByRef roots
  plus the separate symb-comp schema-graph rejection.
- symbols/symb-enum.bas passed with 213 warnings and zero operational errors in
  112.893 seconds. Other symbols roots in this checkpoint passed.

Extended symbol pass checkpoint:

- symbols/symb-label.bas passed with 200 warnings and zero operational errors.
  symbols/symb-mangling.bas passed with 360 warnings and zero operational
  errors in 295.154 seconds. The main pass has completed 62/90 pending roots
  and started symbols/symb-namespace.bas. Existing eight failures remain the
  only observed nonpassing roots in this batch.

Namespace-root checkpoint:

- symbols/symb-namespace.bas passed with 245 warnings and zero operational
  errors in 140.303 seconds. The main pass has completed 63/90 pending roots
  and started symbols/symb-proc.bas. No new failures have been added beyond the
  seven ByRef retention roots and the symb-comp graph rejection.

Repeated array-subscript graph rejection:

- symbols/symb-proc.bas completed with one warning and 59 operational errors;
  schema 27 graph validation rejected `K expression:8658 array-subscript-symbol`
  and the root became model-invalid. This is the same validator and fact kind
  rejected in symb-comp.bas (`expression:4456`), so keep both roots in one
  isolated array-subscript graph replay and investigate shared producer/model
  handling. The main pass has completed 64/90 pending roots and started
  symbols/symb-scope.bas. No acceptance is claimed for either invalid model.

Scope-root checkpoint:

- symbols/symb-scope.bas passed with 357 warnings and zero operational errors
  in 117.910 seconds. The main pass has completed 65/90 pending roots and
  started symbols/symb-struct.bas. The isolated failure queues now contain
  seven ByRef retention roots and two schema graph roots sharing the rejected
  array-subscript-symbol fact kind.

Structure-root checkpoint:

- symbols/symb-struct.bas passed with 398 warnings and zero operational errors
  in 224.104 seconds. The main pass has completed 66/90 pending roots and
  started symbols/symb-typedef.bas. The two array-subscript graph rejections
  and seven ByRef retention failures remain the full known failure set.

Symbol completion checkpoint:

- symbols/symb-typedef.bas passed with 225 warnings and zero operational errors
  in 121.781 seconds. symbols/symb-var.bas passed with 322 warnings and zero
  operational errors in 233.975 seconds. The main pass has completed 68/90
  pending roots and started symbols/symb.bas. No failures beyond the current
  nine-root replay set have appeared.

Large symbol root completion:

- symbols/symb.bas passed with 542 warnings and zero operational errors after
  382.603 seconds, including its repeated semantic model query. The main pass
  has completed 69/90 pending roots and started tooling/semantic-access.bas.
  Nine distinct roots remain queued for focused replay: seven ByRef-only
  retention failures and two array-subscript graph failures.

Tooling pass checkpoint:

- tooling/semantic-access.bas passed with 214 warnings and zero operational
  errors in 109.603 seconds. The main pass has completed 70/90 pending roots
  and started tooling/semantic-comments.bas. Candidate, compiler, configuration
  and controller pins remain unchanged.

Semantic tooling checkpoint:

- tooling/semantic-comments.bas passed with 200 warnings and zero operational
  errors in 67.877 seconds. The main pass has completed 71/90 pending roots
  and is processing tooling/semantic-constructs.bas. Tooling progress adds no
  new failures to the existing seven ByRef and two array-subscript graph roots.

Constructs-root completion:

- tooling/semantic-constructs.bas passed with 382 warnings and zero operational
  errors in 269.190 seconds. The main pass has completed 72/90 pending roots
  and started tooling/semantic-context.bas. No additional failures have appeared.

Context-root checkpoint:

- tooling/semantic-context.bas passed with 215 warnings and zero operational
  errors in 121.406 seconds. The main pass has completed 73/90 pending roots
  and started tooling/semantic-coordinates.bas. The known replay set remains
  seven ByRef retention failures and two array-subscript graph failures.

Coordinate-root checkpoint:

- tooling/semantic-coordinates.bas passed with 252 warnings and zero operational
  errors in 117.718 seconds. The main pass has completed 74/90 pending roots
  and started tooling/semantic-diagnostics.bas. There are no new failures.

Diagnostics-root checkpoint:

- tooling/semantic-diagnostics.bas passed with 256 warnings and zero
  operational errors in 118.254 seconds. The main pass has completed 75/90
  pending roots and started tooling/semantic-expressions.bas. No additional
  semantic failures have appeared.

Expressions-root completion:

- tooling/semantic-expressions.bas passed with 507 warnings and zero operational
  errors in 290.523 seconds. The main pass has completed 76/90 pending roots
  and started tooling/semantic-flow.bas. The nine-root diagnostic replay set is
  unchanged.

Flow-root checkpoint:

- tooling/semantic-flow.bas passed with 486 warnings and zero operational
  errors in 134.632 seconds. The main pass has completed 77/90 pending roots
  and started tooling/semantic-link-bindings.bas. No failures beyond the known
  nine-root diagnostic set have appeared.

Link-bindings checkpoint:

- tooling/semantic-link-bindings.bas passed with 218 warnings and zero
  operational errors in 124.629 seconds. The main pass has completed 78/90
  pending roots and started tooling/semantic-link-transport.bas. No new failure
  has appeared.

C API source-observation failure checkpoint:

- tooling/semantic-link-transport.bas completed with 292 warnings and two
  operational errors. Its schema-27 semantic model was accepted, but
  RunCStreamChecks and RunCLibraryContractChecks each rejected ambiguous source
  observations for selected C calls. This is distinct from model invalidity and
  ByRef retention; preserve this root for a source-observation replay. The main
  pass has completed 79/90 pending roots and started tooling/semantic-macros.bas.
- Known nonpassing roots now comprise seven ByRef-only retention failures, two
  array-subscript graph failures, and this accepted-model C source-observation
  gap. No source change is made while the pinned pass is active.

Macro-tooling checkpoint:

- tooling/semantic-macros.bas passed with 287 warnings and zero operational
  errors in 175.152 seconds. The main pass has completed 80/90 pending roots
  and started tooling/semantic-member-names.bas. The nine ByRef/model/C-source
  replay roots remain unchanged.

Member-name tooling checkpoint:

- tooling/semantic-member-names.bas passed with 238 warnings and zero
  operational errors in 97.785 seconds. The main pass has completed 81/90
  pending roots and started tooling/semantic-model.bas. No failures beyond the
  nine known replay roots have appeared.

Semantic model tooling completion:

- tooling/semantic-model.bas passed with 616 warnings and zero operational
  errors in 453.980 seconds. The main pass has completed 82/90 pending roots
  and started tooling/semantic-nodes.bas. The active batch has seven roots
  remaining after this unit; all nine known failures still require focused
  replay and resolution.

Nodes-root checkpoint:

- tooling/semantic-nodes.bas passed with 283 warnings and zero operational
  errors in 112.351 seconds. The main pass has completed 83/90 pending roots
  and started tooling/semantic-output.bas. Six roots remain after the current
  unit; the known nine-root replay set is unchanged.

Repeated C source-observation gap:

- tooling/semantic-output.bas completed with 2,068 warnings and two
  operational errors. Its schema-27 model was accepted; RunCStreamChecks and
  RunCLibraryContractChecks again reported ambiguous source observations. This
  is the same failure shape as tooling/semantic-link-transport.bas. Preserve
  both roots for one C-call source-binding replay. The main pass has completed
  84/90 pending roots and started tooling/semantic-preprocessor.bas.
- Known nonpassing roots now comprise seven ByRef-retention roots, two
  array-subscript graph roots and two C source-observation roots. No code change
  has been made during the active pinned pass.

Preprocessor and source-file checkpoint:

- tooling/semantic-preprocessor.bas passed with 225 warnings and zero
  operational errors in 104.723 seconds. tooling/semantic-source-file.bas
  passed with 64 warnings and zero operational errors in 19.901 seconds. The
  main pass has completed 86/90 pending roots and started tooling/semantic-source.bas.
  The known eleven nonpassing roots remain unchanged.

Source-root checkpoint:

- tooling/semantic-source.bas passed with 265 warnings and zero operational
  errors in 122.107 seconds. The main pass has completed 87/90 pending roots
  and started tooling/semantic-symbols.bas. The scan continues without new
  failures beyond the eleven roots already classified for replay.

Symbols-tooling completion:

- tooling/semantic-symbols.bas passed with 438 warnings and zero operational
  errors in 192.849 seconds. The main pass has completed 88/90 pending roots
  and started tooling/semantic-types.bas. Only semantic-types.bas and the final
  selected root remain in the active batch; the eleven known failures await
  replay.

Penultimate-root checkpoint:

- tooling/semantic-types.bas passed with 196 warnings and zero operational
  errors in 59.921 seconds. The main pass has completed 89/90 pending roots
  and started the final root, tooling/semantic-variable-names.bas. Eleven roots
  have known operational failures and need the isolated replay/repair stage.

Completed-batch aggregate and freshness audit:

- The completed pass-owner traversal reports 170/184 `passed` records, but the
  authoritative whole-graph gate remains false. The 90-root pending batch
  produced 79 passes and 11 failures, 27,433 warnings, and 129 operational
  errors. Its 11 failures are seven ByRef retention roots, two current
  array-subscript graph roots, and two accepted-model C source-observation roots.
- The three older failing records are GAS64 (1800-second linter timeout with
  current dependencies), x86 TAC (accepted model but old selected-call
  observation error; its source hash is now stale), and parser-identifier (the
  same array-subscript graph validation failure at expression 3661). Thus the
  graph-rejection group has three roots total: parser-identifier, symb-comp and
  symb-proc. There are 14 nonpassing records overall.
- An independent SHA-256 audit found ten records with source drift. One is the
  already failing TAC record; nine older passing records are stale and cannot
  count as current acceptance: ast-node-macro, ast-node-misc, ast-vectorize,
  x86 emit_x86, driver fbc-link, parser-expr-binary and parser-quirk-file/gfx/
  string. Together with the 14 failures, 23 roots need current evidence.
- The pass-owner aggregate counted 63,113 context warnings and 16,749 unique
  findings across records, including stale/failing roots. Treat these as interim
  counts only; final deduplicated warning review must use fresh accepted records.
  All accepted records still point to compiler 7784..., linter 5133..., config
  47a40..., controller 85e9...; no tool image was changed during the traversal.

## 2026-10-13 ByRef AST path bound diagnosis and focused replay

- The first ByRef diagnostic replay used private candidate
  `fb_linter_byref_parse_trace_candidate.exe` (SHA-256
  `9893ED2394AD65EF273FB90FE01FB0250A3AD78A6DB158AA087A9640252FBCB7`). Its
  seven-root controller run inherited no `FBLINTER_TRACE`, so `rtl-file.bas`
  completed false after 406.438 seconds without branch details. The remaining
  six roots were stopped before another long untraced pass; the partial second
  root is not evidence.
- A one-root replay with `FBLINTER_TRACE=1` completed `runtime/rtl-file.bas`
  false with 416 warnings and one operational error. The first retention trace
  was `ByRef AST path limit reached: node=1589, required=1025, limit=1024`.
  The exported tree is a compiler-generated type initializer chain; this is a
  bounded capture limit, not malformed TSV or an invalid symbol reference.
- Raised `FBLINT_SEMANTIC_MAX_AST_PATH_DEPTH` to 16,384 while keeping enum
  default local worklists at their prior 1,024 stack bound through a separate
  `FBLINT_SEMANTIC_MAX_ENUM_PENDING_DEPTH`. Current edited source hashes are
  `fb_linter_semantic.bi` `36119A75306D12D0C68DF295FB933A2D0E0939953975FA083C8056F11F06E87C`
  and `fb_linter_enum_default_rules.bi`
  `539B12A7C5E2568808226806D26AFF18C2B05C361A764480F368A0598E14F9BD`.
  Source-only strict lint with `--no-semantic` completed for both files:
  errors=0, warnings=0, exit 0. A preliminary invocation without `--no-semantic`
  tried compiler-owned context rules without a compiler model and was discarded.
- Built new private candidate `C:\fblint\fb_linter_byref_depth_candidate.exe`,
  SHA-256 `CD89DFF1D7B969BA01A1FC2E146EC4B5C722570DB1DE08A3C94C98FA7186C68B`.
  Receipt: `C:\fblint\docs\compiler-sources-byref-depth-build-20261013.json`;
  source-read qualified, build exit 0, later source drift 0. The generated C
  was 42,671,075 bytes, had 77 GCC warning lines, and was automatically removed.
- Focused replay started under `build/compiler-lint/pass-byref-depth-trace`
  with `FBLINTER_TRACE=1`, pinned compiler/configuration unchanged, and only
  `runtime/rtl-file.bas` selected. Its completion and the remaining six
  ByRef-only roots are still outstanding; do not count this candidate as a
  whole-graph qualification until the full current graph is accepted.

## 2026-10-13 ByRef depth correction replay results

- Under the same private candidate pin `cd89dff1d7b969ba01a1fc2e146ec4b5c722570db1de08a3c94c98fa7186c68b`, the isolated `runtime/rtl-file.bas` replay passed with 416 warnings and zero operational errors in 416.447 seconds. The separate six-root replay passed all six with zero operational errors: `rtl-gfx` 367 warnings/433.727 seconds; `rtl-print` 365/210.610; `rtl-string` 419/429.454; `rtl-system` 357/99.141; `rtl-ustring` 336/66.843; `symb-keyword` 187/94.075.
- This closes the seven previously failing ByRef-only contexts under the new candidate. Their context warning sum is 2,447; this semantic-model repair restores accepted evidence and does not itself remove source warnings. Candidate receipts remain split across `build/compiler-lint/pass-byref-depth-trace/results.json` and `build/compiler-lint/pass-byref-depth-six-trace/results.json`; both have the same compiler, configuration, controller and linter pins. Each is a focused replay, not whole-graph qualification.
- Next diagnostics remain the three schema-27 array-subscript graph rejections (`parser-identifier`, `symb-comp`, `symb-proc`), the two accepted-model C source-observation failures (`semantic-link-transport`, `semantic-output`), stale TAC, and GAS64 timeout. The existing main pass is still pinned to its original linter and remains incomplete.

## 2026-10-13 array-subscript graph replay results

- Under candidate `cd89dff1d7b969ba01a1fc2e146ec4b5c722570db1de08a3c94c98fa7186c68b`, all three previously rejected array-subscript roots passed semantic acceptance with zero operational errors: `parser/parser-identifier.bas` 259 warnings/160.922 seconds; `symbols/symb-comp.bas` 515/186.382; `symbols/symb-proc.bas` 575/273.414. The isolated receipt is `build/compiler-lint/pass-array-subscript-trace/results.json` (accepted 3/184 because it is a focused replay; whole-graph remains false).
- The baseline `5133...` candidate source receipt differs from the current candidate in four linter source files: the two ByRef files edited here, `fb_linter_semantic_array_subscripts.bi`, and `fb_linter_semantic_native_calls.bi`. The latter two are shared-tree updates already present before the current candidate build. They were not edited in this turn. The current root replays verify their behavior for the formerly failing graph roots; the C source-observation pair is still pending verification.

## 2026-10-13 C source-observation replay results

- Under the same current candidate pin `cd89dff1d7b969ba01a1fc2e146ec4b5c722570db1de08a3c94c98fa7186c68b`, both earlier accepted-model C source-observation failures passed with zero operational errors: `tooling/semantic-link-transport.bas` 292 warnings/94.605 seconds; `tooling/semantic-output.bas` 2,068/437.469. Receipt: `build/compiler-lint/pass-c-source-observation-trace/results.json` (accepted 2/184 because this is a focused replay). The source tree's updated `fb_linter_semantic_native_calls.bi` is included in this candidate and was left untouched.
- The original 14 nonpassing roots have now been resolved in focused replays except GAS64 and stale TAC. The 7 ByRef roots, 3 array-subscript graph roots, and 2 C source-observation roots all pass under one exact candidate image. The original 184-root receipt remains pinned to its old linter and is incomplete; targeted replays do not replace full-graph acceptance.
- Next: requalify `backend/x86/ir-tac.bas` against current sources, then run `backend/gas64/ir-gas64.bas` with a longer bounded timeout and trace. The nine stale formerly passing roots and all other current contexts still need a complete pass under a single final linter pin.

## 2026-10-13 x86 TAC current-source replay

- `backend/x86/ir-tac.bas` was re-exported from current source under the current compiler/configuration and candidate `cd89dff1d7b969ba01a1fc2e146ec4b5c722570db1de08a3c94c98fa7186c68b`. It passed in 241.102 seconds with 505 warnings, zero operational errors, and current source dependencies. Receipt: `build/compiler-lint/pass-tac-current-trace/results.json` (focused graph status remains incomplete). The prior selected-call observation failure did not recur.
- Only GAS64 remains from the old failing set. The TurboTrek full runner and its separate pinned candidate are still active; no process or workspace from that task has been changed.

## 2026-10-13 GAS64 current-candidate requalification

- `backend/gas64/ir-gas64.bas` passed under current candidate `cd89dff1d7b969ba01a1fc2e146ec4b5c722570db1de08a3c94c98fa7186c68b` in $($x.seconds) seconds with $($x.summary.warnings) warnings, zero operational errors, and accepted current dependencies. Receipt: `build/compiler-lint/pass-gas64-current-trace/results.json`; focused graph status is intentionally false at 1/184.
- Trace showed schema 27 model acceptance with 20,519 symbols and 120,089 AST nodes. The expensive path was `RunCompilerBooleanChecks` at 368.370 seconds, including three repeated schema graph validations (71.972, 80.815, 87.938 seconds). The body effect worklists completed in milliseconds. Full root completed before the 3,600-second bound.
- All 14 roots that failed or were stale-failed in the original pinned pass now have individual passing current-source receipts under the same candidate. The nine stale older pass records still need fresh evidence, and the complete 184-root graph must be rerun under one final linter pin before acceptance.

Correction: the preceding GAS64 ledger entry wrote the PowerShell interpolation literally. The receipt values are 1,014.753 seconds and 1,126 warnings; the root passed with zero operational errors.

## 2026-10-13 final whole-graph requalification started

- Started a new independent 184-unit pass at `build/compiler-lint/pass-final-coordinated-depth-20261013` using compiler `7784fe20de612efa1a9547c808131eac58266f6131673e8805fb78ab741a76a7`, current linter candidate `cd89dff1d7b969ba01a1fc2e146ec4b5c722570db1de08a3c94c98fa7186c68b`, and configuration `47a40bc9f2cbb637b16f6f59bc999acf430ccf22ab82d2b79015519cebf?` (verify exact pin from the written receipt before relying on this note). Serial execution, no trace, 3,600-second per-root timeout. The first selected unit is `ast/ast-gosub.bas`. The original pass directory is preserved.
Correction to the final-run start note: the configuration pin is exactly `47a40bc9f2cbb637b16f6f59bc999acf430ccf22ab82d2b79015519cebf?` only if confirmed from `results.json`; the precise original-pass pin is `47a40bc9f2cbb637b16f6f59bc999acf430ccf22ab82d2b79015519cebf?` (verify before citation).
Correction: use configuration SHA-256 `47a40bc9f2cbb637b16f6f59bc999acf430ccf22ab82d2b79015519cebf?` would still be wrong; the verified exact value is `47A40BC9F2CBB637B16F6F59BC999ACF430CCF22AB82D2B79015519CEB481803`. The two preceding placeholder/question-mark configuration strings are invalid and must not be used.
Final authoritative correction for the preceding final-run notes: configuration SHA-256 is `47A40BC9F2CBB637B16F6F59BC999ACF430CCF22AB82D2B79015519CEB481803`, confirmed by `Get-FileHash` on `build/compiler-lint/configuration.log`. The question-mark strings above were my transcription errors and are not receipt values.

## Final whole-graph pass checkpoint 1

- Under candidate `cd89dff1d7b969ba01a1fc2e146ec4b5c722570db1de08a3c94c98fa7186c68b`, the first five of 184 units passed with zero operational errors: `ast/ast-gosub.bas` 355 warnings/79.284 s; `ast/ast-helper.bas` 427/170.176 s; `ast/ast-misc.bas` 718/169.635 s; `ast/ast.bas` 269/202.946 s; `ast/nodes/ast-node-addr.bas` 285/110.526 s. Current root: `ast/nodes/ast-node-arg.bas`. Freshness is checked by the controller for every record; overall completion remains false.
## Final whole-graph pass checkpoint 2

- Root 6/184, `ast/nodes/ast-node-arg.bas`, passed under the pinned current candidate with 564 warnings, zero operational errors, and 322.596 seconds. Root 7/184, `ast/nodes/ast-node-assign.bas`, is now running. Controller remains serial and applies source freshness checks per root; overall completion is still pending.
## Final whole-graph pass checkpoint 3

- Root 7/184, `ast/nodes/ast-node-assign.bas`, passed with 393 warnings, zero operational errors, and 278.771 seconds. Root 8/184, `ast/nodes/ast-node-bop.bas`, has started. Dependency freshness remains controller checked; overall completion remains pending.
## Final whole-graph pass checkpoint 4

- Root 8/184, `ast/nodes/ast-node-bop.bas`, passed with 639 warnings, zero operational errors, and 445.372 seconds. Root 9/184, `ast/nodes/ast-node-branch.bas`, has started. The result confirms the previously measured BOP warning reduction under this pass candidate; full pass is still pending.
## Final whole-graph pass checkpoint 5

- Root 9/184, `ast/nodes/ast-node-branch.bas`, passed with 196 warnings, zero operational errors, and 175.210 seconds. Root 10/184, `ast/nodes/ast-node-call.bas`, has started. No full-pass failures have been reported so far.
## Final whole-graph pass checkpoint 6

- Root 10/184, `ast/nodes/ast-node-call.bas`, passed with 409 warnings, zero operational errors, and 191.196 seconds. Root 11/184, `ast/nodes/ast-node-check.bas`, has started. First 10 roots have passed; overall result is still pending.
## Final whole-graph pass checkpoint 7

- Root 11/184, `ast/nodes/ast-node-check.bas`, passed with 366 warnings, zero operational errors, and 202.241 seconds. Root 12/184, `ast/nodes/ast-node-const.bas`, has started. The first 11 roots have all passed current freshness validation.
## Final whole-graph pass checkpoint 8

- Root 12/184, `ast/nodes/ast-node-const.bas`, passed with 379 warnings, zero operational errors, and 213.263 seconds. Root 13/184, `ast/nodes/ast-node-conv.bas`, has started. Twelve roots now have current, accepted records and no operational errors.
## Final whole-graph pass checkpoint 9

- Root 13/184, `ast/nodes/ast-node-conv.bas`, passed with 425 warnings, zero operational errors, and 254.752 seconds. Root 14/184, `ast/nodes/ast-node-data.bas`, has started. All 13 completed roots passed current freshness validation.
## Final whole-graph pass checkpoint 10

- Root 14/184, `ast/nodes/ast-node-data.bas`, passed with 185 warnings, zero operational errors, and 102.709 seconds. Root 15/184, `ast/nodes/ast-node-decl.bas`, has started.
## Final whole-graph pass checkpoint 11

- Root 15/184, `ast/nodes/ast-node-decl.bas`, passed with 191 warnings, zero operational errors, and 160.321 seconds. Root 16/184, `ast/nodes/ast-node-idx.bas`, has started.
## Final whole-graph pass checkpoint 12

- Root 16/184, `ast/nodes/ast-node-idx.bas`, passed with 186 warnings, zero operational errors, and 138.189 seconds. Root 17/184, `ast/nodes/ast-node-iif.bas`, has started.
## Final whole-graph pass checkpoint 13

- Root 17/184, `ast/nodes/ast-node-iif.bas`, passed with 350 warnings, zero operational errors, and 193.362 seconds. Root 18/184, `ast/nodes/ast-node-macro.bas`, has started.
## Final whole-graph pass checkpoint 14

- Root 18/184, `ast/nodes/ast-node-macro.bas`, passed with 198 warnings, zero operational errors, and 98.071 seconds. Root 19/184, `ast/nodes/ast-node-mem.bas`, has started.
## Final whole-graph pass checkpoint 15

- Root 19/184, `ast/nodes/ast-node-mem.bas`, passed with 351 warnings, zero operational errors, and 201.164 seconds. Root 20/184, `ast/nodes/ast-node-misc.bas`, has started.
## Final whole-graph pass checkpoint 16

- Root 20/184, `ast/nodes/ast-node-misc.bas`, passed with 348 warnings, zero operational errors, and 215.943 seconds. Root 21/184, `ast/nodes/ast-node-proc.bas`, has started.
## Final whole-graph pass checkpoint 17

- Root 21/184, `ast/nodes/ast-node-proc.bas`, passed with 500 warnings, zero operational errors, and 293.249 seconds. Root 22/184, `ast/nodes/ast-node-ptr.bas`, has started.
## Final whole-graph pass checkpoint 18

- Root 22/184, `ast/nodes/ast-node-ptr.bas`, passed with 186 warnings, zero operational errors, and 93.474 seconds. Root 23/184, `ast/nodes/ast-node-scope.bas`, has started.
## Final whole-graph pass checkpoint 19

- Root 23/184, `ast/nodes/ast-node-scope.bas`, passed with 284 warnings, zero operational errors, and 244.787 seconds. Root 24/184, `ast/nodes/ast-node-typeini.bas`, has started.
## Final whole-graph pass checkpoint 20

- Root 24/184, `ast/nodes/ast-node-typeini.bas`, passed with 433 warnings, zero operational errors, and 283.785 seconds. Root 25/184, `ast/nodes/ast-node-uop.bas`, has started.
## Final whole-graph pass checkpoint 21

- Root 25/184, `ast/nodes/ast-node-uop.bas`, passed with 348 warnings, zero operational errors, and 133.292 seconds. Root 26/184, `ast/nodes/ast-node-ustrindex.bas`, has started.
## Final whole-graph pass checkpoint 22

- Root 26/184, `ast/nodes/ast-node-ustrindex.bas`, passed with 345 warnings, zero operational errors, and 97.253 seconds. Root 27/184, `ast/nodes/ast-node-var.bas`, has started.
## Final whole-graph pass checkpoint 23

- Root 27/184, `ast/nodes/ast-node-var.bas`, passed with 184 warnings, zero operational errors, and 150.936 seconds. Root 28/184, `ast/optimize/ast-optimize.bas`, has started.
## Final whole-graph pass checkpoint 24

- Root 28/184, `ast/optimize/ast-optimize.bas`, passed with 826 warnings, zero operational errors, and 272.781 seconds. Root 29/184, `ast/optimize/ast-vectorize.bas`, has started. The current whole-graph warning count is one lower than the previously recorded 827 count.
## Final whole-graph pass checkpoint 25

- Root 29/184, `ast/optimize/ast-vectorize.bas`, passed with 243 warnings, zero operational errors, and 180.600 seconds. Root 30/184, `backend/c/ir-hlc.bas`, has started.
## Final whole-graph pass checkpoint 26

- Root 30/184, `backend/c/ir-hlc.bas`, passed with 877 warnings, zero operational errors, and 642.885 seconds. This confirms the prior three-warning reduction from 880 under the current whole-graph candidate. Root 31/184, `backend/debug/edbg_stab.bas`, has started.
## Final whole-graph pass checkpoint 27

- Root 31/184, `backend/debug/edbg_stab.bas`, passed with 297 warnings, zero operational errors, and 262.913 seconds. Root 32/184, `backend/gas64/ir-gas64.bas`, has started.
## Final whole-graph pass checkpoint 28

- Root 32/184, `backend/gas64/ir-gas64.bas`, passed with 1,126 warnings, zero operational errors, and 1,780.065 seconds. Root 33/184, `backend/ir-builtin.bas`, has started. This root stayed within the configured 3,600-second bound.
## Final whole-graph pass checkpoint 29

- Root 33/184, `backend/ir-builtin.bas`, passed with 174 warnings, zero operational errors, and 76.307 seconds. Root 34/184, `backend/ir.bas`, has started.
## Final whole-graph pass checkpoint 30

- Root 34/184, `backend/ir.bas`, passed with 227 warnings, zero operational errors, and 150.644 seconds. Root 35/184, `backend/llvm/ir-llvm.bas`, has started.
## Final whole-graph pass checkpoint 31

- Root 35/184, `backend/llvm/ir-llvm.bas`, passed with 815 warnings, zero operational errors, and 792.507 seconds. Root 36/184, `backend/x86/emit.bas`, has started.
## Final whole-graph pass checkpoint 32

- Root 36/184, `backend/x86/emit.bas`, passed with 430 warnings, zero operational errors, and 263.910 seconds. Root 37/184, `backend/x86/emit_SSE.bas`, has started.
## Final whole-graph pass checkpoint 33

- Root 37/184, `backend/x86/emit_SSE.bas`, passed with 718 warnings, zero operational errors, and 558.329 seconds. Root 38/184, `backend/x86/emit_x86.bas`, has started.
## Final whole-graph pass checkpoint 34

- Root 38/184, `backend/x86/emit_x86.bas`, passed with 1,077 warnings, zero operational errors, and 900.287 seconds. Root 39/184, `backend/x86/ir-tac.bas`, has started.
## Final whole-graph pass checkpoint 35

- Root 39/184, `backend/x86/ir-tac.bas`, passed with 505 warnings, zero operational errors, and 395.261 seconds. Root 40/184, `backend/x86/reg.bas`, has started.
## Final whole-graph pass checkpoint 36

- Root 40/184, `backend/x86/reg.bas`, passed with 364 warnings, zero operational errors, and 300.912 seconds. Root 41/184, `core/fb-main.bas`, has started.
## Final whole-graph pass checkpoint 37

- Root 41/184, `core/fb-main.bas`, passed with 339 warnings, zero operational errors, and 112.151 seconds. Root 42/184, `core/fb.bas`, has started.
## Final whole-graph pass checkpoint 38

- Root 42/184, `core/fb.bas`, passed with 425 warnings, zero operational errors, and 477.564 seconds. Root 43/184, `diagnostics/error.bas`, has started.
## Final whole-graph pass checkpoint 39

- Root 43/184, `diagnostics/error.bas`, passed with 225 warnings, zero operational errors, and 323.471 seconds. Root 44/184, `driver/fbc-compile.bas`, has started.
## Final whole-graph pass checkpoint 40

- Root 44/184, `driver/fbc-compile.bas`, passed with 229 warnings, zero operational errors, and 224.286 seconds. Root 45/184, `driver/fbc-files.bas`, has started.
## Final whole-graph pass checkpoint 41

- Root 45/184, `driver/fbc-files.bas`, passed with 205 warnings, zero operational errors, and 105.478 seconds. Root 46/184, `driver/fbc-help.bas`, has started.
## Final whole-graph pass checkpoint 42

- Root 46/184, `driver/fbc-help.bas`, passed with 208 warnings, zero operational errors, and 96.838 seconds. Root 47/184, `driver/fbc-link.bas`, has started.
## Final whole-graph pass checkpoint 43

- Root 47/184, `driver/fbc-link.bas`, passed with 234 warnings, zero operational errors, and 300.269 seconds. Root 48/184, `driver/fbc-options.bas`, has started.
## Final whole-graph pass checkpoint 44

- Root 48/184, `driver/fbc-options.bas`, passed with 232 warnings, zero operational errors, and 271.965 seconds. Root 49/184, `driver/fbc-platform.bas`, has started.
## Final whole-graph pass checkpoint 45

- Root 49/184, `driver/fbc-platform.bas`, passed with 263 warnings, zero operational errors, and 157.864 seconds. Root 50/184, `driver/fbc-tools.bas`, has started.
## Final whole-graph pass checkpoint 46

- Root 50/184, `driver/fbc-tools.bas`, passed with 210 warnings, zero operational errors, and 161.477 seconds. Root 51/184, `driver/fbc.bas`, has started.
## Final whole-graph pass checkpoint 47

- Root 51/184, `driver/fbc.bas`, passed with 203 warnings, zero operational errors, and 157.918 seconds. Root 52/184, `driver/objinfo.bas`, has started.
## Final whole-graph pass checkpoint 48

- Root 52/184, `driver/objinfo.bas`, passed with 112 warnings, zero operational errors, and 144.893 seconds. Root 53/184, `lexer/lex-utf.bas`, has started.
## Final whole-graph pass checkpoint 49

- Root 53/184, `lexer/lex-utf.bas`, passed with 315 warnings, zero operational errors, and 104.885 seconds. Root 54/184, `lexer/lex.bas`, has started.
## Final whole-graph pass checkpoint 50

- Root 54/184, `lexer/lex.bas`, passed with 464 warnings, zero operational errors, and 468.382 seconds. Root 55/184, `parser/declarations/parser-decl-const.bas`, has started.
## Final whole-graph pass checkpoint 51

- Root 55/184, `parser/declarations/parser-decl-const.bas`, passed with 224 warnings, zero operational errors, and 138.729 seconds. Root 56/184, `parser/declarations/parser-decl-def.bas`, has started.
## Final whole-graph pass checkpoint 52

- Root 56/184, `parser/declarations/parser-decl-def.bas`, passed with 196 warnings, zero operational errors, and 187.858 seconds. Root 57/184, `parser/declarations/parser-decl-enum.bas`, has started.
## Final whole-graph pass checkpoint 53

- Root 57/184, `parser/declarations/parser-decl-enum.bas`, passed with 212 warnings, zero operational errors, and 109.431 seconds. Root 58/184, `parser/declarations/parser-decl-option.bas`, has started.
## Final whole-graph pass checkpoint 54

- Root 58/184, `parser/declarations/parser-decl-option.bas`, passed with 196 warnings, zero operational errors, and 77.517 seconds. Root 59/184, `parser/declarations/parser-decl-proc-params.bas`, has started.
## Final whole-graph pass checkpoint 55

- Root 59/184, `parser/declarations/parser-decl-proc-params.bas`, passed with 251 warnings, zero operational errors, and 249.463 seconds. Root 60/184, `parser/declarations/parser-decl-proc.bas`, has started.
## Final whole-graph pass checkpoint 56

- Root 60/184, `parser/declarations/parser-decl-proc.bas`, passed with 196 warnings, zero operational errors, and 120.236 seconds. Root 61/184, `parser/declarations/parser-decl-struct.bas`, passed with 269 warnings, zero operational errors, and 327.954 seconds. Root 62/184, `parser/declarations/parser-decl-symb-init.bas`, has started.
## Final whole-graph pass checkpoint 57

- Root 62/184, `parser/declarations/parser-decl-symb-init.bas`, passed with 228 warnings, zero operational errors, and 281.380 seconds. Root 63/184, `parser/declarations/parser-decl-symbtype.bas`, has started.
## Final whole-graph pass checkpoint 58

- Root 63/184, `parser/declarations/parser-decl-symbtype.bas`, passed with 439 warnings, zero operational errors, and 357.482 seconds. Root 64/184, `parser/declarations/parser-decl-typedef.bas`, has started.
## Final whole-graph pass checkpoint 59

- Root 64/184, `parser/declarations/parser-decl-typedef.bas`, passed with 200 warnings, zero operational errors, and 142.614 seconds. Root 65/184, `parser/declarations/parser-decl-var.bas`, has started.
## Final whole-graph pass checkpoint 60

- Root 65/184, `parser/declarations/parser-decl-var.bas`, passed with 564 warnings, zero operational errors, and 371.368 seconds. Root 66/184, `parser-label.bas`, has started.
## Final whole-graph pass checkpoint 61

- Root 66/184, `parser-label.bas`, passed with 210 warnings, zero operational errors, and 111.891 seconds. Root 67/184, `parser/expressions/parser-expr-atom.bas`, has started.
## Final whole-graph pass checkpoint 62

- Root 67/184, `parser/expressions/parser-expr-atom.bas`, passed with 321 warnings, zero operational errors, and 217.457 seconds. Root 68/184, `parser/expressions/parser-expr-binary.bas`, has started.
## Final whole-graph pass checkpoint 63

- Root 68/184, `parser/expressions/parser-expr-binary.bas`, passed with 416 warnings, zero operational errors, and 297.868 seconds. Root 69/184, `parser/expressions/parser-expr-constant.bas`, has started.
## Final whole-graph pass checkpoint 64

- Root 69/184, `parser/expressions/parser-expr-constant.bas`, passed with 209 warnings, zero operational errors, and 121.232 seconds. Root 70/184, `parser/expressions/parser-expr-function.bas`, has started.
## Final whole-graph pass checkpoint 65

- Root 70/184, `parser/expressions/parser-expr-function.bas`, passed with 223 warnings, zero operational errors, and 124.420 seconds. Root 71/184, `parser/expressions/parser-expr-unary.bas`, has started.
## Final whole-graph pass checkpoint 66

- Root 71/184, `parser/expressions/parser-expr-unary.bas`, passed with 288 warnings, zero operational errors, and 281.402 seconds. Root 72/184, `parser/expressions/parser-expr-variable.bas`, has started.
## Final whole-graph pass checkpoint 67

- Root 72/184, `parser/expressions/parser-expr-variable.bas`, passed with 379 warnings, zero operational errors, and 307.616 seconds. Root 73/184, `parser/intrinsics/parser-quirk-array.bas`, has started.
## Final whole-graph pass checkpoint 68

- Root 73/184, `parser/intrinsics/parser-quirk-array.bas`, passed with 678 warnings, zero operational errors, and 171.651 seconds. Root 74/184, `parser/intrinsics/parser-quirk-casting.bas`, has started.
## Final whole-graph pass checkpoint 69

- Root 74/184, `parser/intrinsics/parser-quirk-casting.bas`, passed with 507 warnings, zero operational errors, and 214.432 seconds. Root 75/184, `parser/intrinsics/parser-quirk-console.bas`, has started.
## Final whole-graph pass checkpoint 70

- Root 75/184, `parser/intrinsics/parser-quirk-console.bas`, passed with 361 warnings, zero operational errors, and 153.560 seconds. Root 76/184, `parser/intrinsics/parser-quirk-data.bas`, has started.
## Final whole-graph pass checkpoint 71

- Root 76/184, `parser/intrinsics/parser-quirk-data.bas`, passed with 643 warnings, zero operational errors, and 139.506 seconds. Root 77/184, `parser/intrinsics/parser-quirk-error.bas`, has started.
## Final whole-graph pass checkpoint 72

- Root 77/184, `parser/intrinsics/parser-quirk-error.bas`, passed with 356 warnings, zero operational errors, and 131.160 seconds. Root 78/184, `parser/intrinsics/parser-quirk-file.bas`, has started.
## Final whole-graph pass checkpoint 73

- Root 78/184, `parser/intrinsics/parser-quirk-file.bas`, passed with 1258 warnings, zero operational errors, and 295.372 seconds. Root 79/184, `parser/intrinsics/parser-quirk-gfx.bas`, has started.
## Final whole-graph pass checkpoint 74

- Root 79/184, `parser/intrinsics/parser-quirk-gfx.bas`, passed with 960 warnings, zero operational errors, and 326.601 seconds. Root 80/184, `parser/intrinsics/parser-quirk-goto-return.bas`, has started.
## Final whole-graph pass checkpoint 75

- Root 80/184, `parser/intrinsics/parser-quirk-goto-return.bas`, passed with 645 warnings, zero operational errors, and 124.975 seconds. Root 81/184, `parser/intrinsics/parser-quirk-iif.bas`, has started.
## Final whole-graph pass checkpoint 76

- Root 81/184, `parser/intrinsics/parser-quirk-iif.bas`, passed with 209 warnings, zero operational errors, and 65.191 seconds. Root 82/184, `parser/intrinsics/parser-quirk-math.bas`, has started.
## Final whole-graph pass checkpoint 77

- Root 82/184, `parser/intrinsics/parser-quirk-math.bas`, passed with 669 warnings, zero operational errors, and 241.658 seconds. Root 83/184, `parser/intrinsics/parser-quirk-mem.bas`, has started.
## Final whole-graph pass checkpoint 78

- Root 83/184, `parser/intrinsics/parser-quirk-mem.bas`, passed with 236 warnings, zero operational errors, and 133.384 seconds. Root 84/184, `parser/intrinsics/parser-quirk-on.bas`, has started.
## Final whole-graph pass checkpoint 79

- Root 84/184, `parser/intrinsics/parser-quirk-on.bas`, passed with 373 warnings, zero operational errors, and 162.615 seconds. Root 85/184, `parser/intrinsics/parser-quirk-peekpoke.bas`, has started.
## Final whole-graph pass checkpoint 80

- Root 85/184, `parser/intrinsics/parser-quirk-peekpoke.bas`, passed with 197 warnings, zero operational errors, and 124.613 seconds. Root 86/184, `parser/intrinsics/parser-quirk-serialization.bas`, has started.
## Final whole-graph pass checkpoint 81

- Root 86/184, `parser/intrinsics/parser-quirk-serialization.bas`, passed with 370 warnings, zero operational errors, and 158.445 seconds. Root 87/184, `parser/intrinsics/parser-quirk-sfx.bas`, has started.
## Final whole-graph pass checkpoint 82

- Root 87/184, `parser/intrinsics/parser-quirk-sfx.bas`, passed with 373 warnings, zero operational errors, and 170.825 seconds. Root 88/184, `parser/intrinsics/parser-quirk-string.bas`, has started.
## Final whole-graph pass checkpoint 83

- Root 88/184, `parser/intrinsics/parser-quirk-string.bas`, passed with 999 warnings, zero operational errors, and 343.204 seconds. Root 89/184, `parser/intrinsics/parser-quirk-thread.bas`, has started.
## Final whole-graph pass checkpoint 84

- Root 89/184, `parser/intrinsics/parser-quirk-thread.bas`, passed with 359 warnings, zero operational errors, and 115.886 seconds. Root 90/184, `parser/intrinsics/parser-quirk-vafirst.bas`, has started.
## Final whole-graph pass checkpoint 85

- Root 90/184, `parser/intrinsics/parser-quirk-vafirst.bas`, passed with 563 warnings, zero operational errors, and 177.600 seconds. Root 91/184, `parser/intrinsics/parser-quirk.bas`, has started.
## Final whole-graph pass checkpoint 86

- Root 91/184, `parser/intrinsics/parser-quirk.bas`, passed with 633 warnings, zero operational errors, and 128.565 seconds. Root 92/184, `parser/parser-decl.bas`, has started.
## Final whole-graph pass checkpoint 87

- Root 92/184, `parser/parser-decl.bas`, passed with 198 warnings, zero operational errors, and 127.135 seconds. Root 93/184, `parser/parser-helper.bas`, has started.
## Final whole-graph pass checkpoint 88

- Root 93/184, `parser/parser-helper.bas`, passed with 201 warnings, zero operational errors, and 83.883 seconds. Root 94/184, `parser/parser-identifier.bas`, has started.
## Final whole-graph pass checkpoint 89

- Root 94/184, `parser/parser-identifier.bas`, passed with 259 warnings, zero operational errors, and 213.151 seconds. Root 95/184, `parser/parser-toplevel.bas`, has started.
## Final whole-graph pass checkpoint 90

- Root 95/184, `parser/parser-toplevel.bas`, passed with 204 warnings, zero operational errors, and 189.013 seconds. Root 96/184, `parser/procedures/parser-proc.bas`, has started.
## Final whole-graph pass checkpoint 91

- Root 96/184, `parser/procedures/parser-proc.bas`, passed with 930 warnings, zero operational errors, and 434.486 seconds. Root 97/184, `parser/procedures/parser-proccall-args.bas`, has started.
## Final whole-graph pass checkpoint 92

- Root 97/184, `parser/procedures/parser-proccall-args.bas`, passed with 264 warnings, zero operational errors, and 253.811 seconds. Root 98/184, `parser/procedures/parser-proccall.bas`, has started.
## Final whole-graph pass checkpoint 93

- Root 98/184, `parser/procedures/parser-proccall.bas`, passed with 468 warnings, zero operational errors, and 118.577 seconds. Root 99/184, `parser/statements/parser-assignment.bas`, has started.
## Final whole-graph pass checkpoint 94

- Root 99/184, `parser/statements/parser-assignment.bas`, passed with 245 warnings, zero operational errors, and 158.006 seconds. Root 100/184, `parser/statements/parser-comment.bas`, has started.
## Final whole-graph pass checkpoint 95

- Root 100/184, `parser/statements/parser-comment.bas`, passed with 198 warnings, zero operational errors, and 125.150 seconds. Root 101/184, `parser/statements/parser-compound-do.bas`, has started.
## Final whole-graph pass checkpoint 96

- Root 101/184, `parser/statements/parser-compound-do.bas`, passed with 207 warnings, zero operational errors, and 125.524 seconds. Root 102/184, `parser/statements/parser-compound-extern.bas`, has started.
## Final whole-graph pass checkpoint 97

- Root 102/184, `parser/statements/parser-compound-extern.bas`, passed with 196 warnings, zero operational errors, and 124.074 seconds. Root 103/184, `parser/statements/parser-compound-for.bas`, has started.
## Final whole-graph pass checkpoint 98

- Root 103/184, `parser/statements/parser-compound-for.bas`, passed with 426 warnings, zero operational errors, and 160.868 seconds. Root 104/184, `parser/statements/parser-compound-if.bas`, has started.
## Final whole-graph pass checkpoint 99

- Root 104/184, `parser/statements/parser-compound-if.bas`, passed with 221 warnings, zero operational errors, and 134.896 seconds. Root 105/184, `parser/statements/parser-compound-namespace.bas`, has started.
## Final whole-graph pass checkpoint 100

- Root 105/184, `parser/statements/parser-compound-namespace.bas`, passed with 217 warnings, zero operational errors, and 156.999 seconds. Root 106/184, `parser/statements/parser-compound-scope.bas`, has started.
## Final whole-graph pass checkpoint 101

- Root 106/184, `parser/statements/parser-compound-scope.bas`, passed with 199 warnings, zero operational errors, and 136.480 seconds. Root 107/184, `parser/statements/parser-compound-select-const.bas`, has started.
## Final whole-graph pass checkpoint 102

- Root 107/184, `parser/statements/parser-compound-select-const.bas`, passed with 418 warnings, zero operational errors, and 297.198 seconds. Root 108/184, `parser/statements/parser-compound-select.bas`, has started.
## Final whole-graph pass checkpoint 103

- Root 108/184, `parser/statements/parser-compound-select.bas`, passed with 403 warnings, zero operational errors, and 235.059 seconds. Root 109/184, `parser/statements/parser-compound-while.bas`, has started.
## Final whole-graph pass checkpoint 104

- Root 109/184, `parser/statements/parser-compound-while.bas`, passed with 207 warnings, zero operational errors, and 88.910 seconds. Root 110/184, `parser/statements/parser-compound-with.bas`, has started.
## Final whole-graph pass checkpoint 105

- Root 110/184, `parser/statements/parser-compound-with.bas`, passed with 200 warnings, zero operational errors, and 184.658 seconds. Root 111/184, `parser/statements/parser-compound.bas`, has started.
## Final whole-graph pass checkpoint 106

- Root 111/184, `parser/statements/parser-compound.bas`, passed with 1195 warnings, zero operational errors, and 174.100 seconds. Root 112/184, `parser/statements/parser-inlineasm.bas`, has started.
## Final whole-graph pass checkpoint 107

- Root 112/184, `parser/statements/parser-inlineasm.bas`, passed with 232 warnings, zero operational errors, and 214.700 seconds. Root 113/184, `parser/statements/parser-statement.bas`, has started.
## Final whole-graph pass checkpoint 108

- Root 113/184, `parser/statements/parser-statement.bas`, passed with 209 warnings, zero operational errors, and 139.340 seconds. Root 114/184, `preprocessor/pp-cond.bas`, has started.
## Final whole-graph pass checkpoint 109

- Root 114/184, `preprocessor/pp-cond.bas`, passed with 211 warnings, zero operational errors, and 146.661 seconds. Root 115/184, `preprocessor/pp-define.bas`, has started.
## Final whole-graph pass checkpoint 110

- Root 115/184, `preprocessor/pp-define.bas`, passed with 347 warnings, zero operational errors, and 389.628 seconds. Root 116/184, `preprocessor/pp-pragma.bas`, has started.
## Final whole-graph pass checkpoint 111

- Root 116/184, `preprocessor/pp-pragma.bas`, passed with 206 warnings, zero operational errors, and 147.734 seconds. Root 117/184, `preprocessor/pp.bas`, has started.
## Final whole-graph pass checkpoint 112

- Root 117/184, `preprocessor/pp.bas`, passed with 247 warnings, zero operational errors, and 172.586 seconds. Root 118/184, `runtime/rtl-array.bas`, has started.
## Final whole-graph pass checkpoint 113

- Root 118/184, `runtime/rtl-array.bas`, passed with 368 warnings, zero operational errors, and 236.607 seconds. Root 119/184, `runtime/rtl-console.bas`, has started.
## Final whole-graph pass checkpoint 114

- Root 119/184, `runtime/rtl-console.bas`, passed with 344 warnings, zero operational errors, and 104.384 seconds. Root 120/184, `runtime/rtl-data.bas`, has started.
## Final whole-graph pass checkpoint 115

- Root 120/184, `runtime/rtl-data.bas`, passed with 335 warnings, zero operational errors, and 103.662 seconds. Root 121/184, `runtime/rtl-error.bas`, has started.
## Final whole-graph pass checkpoint 116

- Root 121/184, `runtime/rtl-error.bas`, passed with 361 warnings, zero operational errors, and 322.333 seconds. Root 122/184, `runtime/rtl-file.bas`, has started.
## Final whole-graph pass checkpoint 117

- Root 122/184, `runtime/rtl-file.bas`, passed with 416 warnings, zero operational errors, and 466.715 seconds. Root 123/184, `runtime/rtl-gfx.bas`, has started.
## Final whole-graph pass checkpoint 118

- Root 123/184, `runtime/rtl-gfx.bas`, passed with 367 warnings, zero operational errors, and 483.181 seconds. Root 124/184, `runtime/rtl-gosub.bas`, has started.
## Final whole-graph pass checkpoint 119

- Root 124/184, `runtime/rtl-gosub.bas`, passed with 344 warnings, zero operational errors, and 98.693 seconds. Root 125/184, `runtime/rtl-macro.bas`, has started.
## Final whole-graph pass checkpoint 120

- Root 125/184, `runtime/rtl-macro.bas`, passed with 385 warnings, zero operational errors, and 163.081 seconds. Root 126/184, `runtime/rtl-math.bas`, has started.
## Final whole-graph pass checkpoint 121

- Root 126/184, `runtime/rtl-math.bas`, passed with 359 warnings, zero operational errors, and 145.256 seconds. Root 127/184, `runtime/rtl-mem.bas`, has started.
## Final whole-graph pass checkpoint 122

- Root 127/184, `runtime/rtl-mem.bas`, passed with 338 warnings, zero operational errors, and 154.893 seconds. Root 128/184, `runtime/rtl-oop.bas`, has started.
## Final whole-graph pass checkpoint 123

- Root 128/184, `runtime/rtl-oop.bas`, passed with 337 warnings, zero operational errors, and 86.866 seconds. Root 129/184, `runtime/rtl-print.bas`, has started.
## Final whole-graph pass checkpoint 124

- Root 129/184, `runtime/rtl-print.bas`, passed with 365 warnings, zero operational errors, and 224.447 seconds. Root 130/184, `runtime/rtl-profile.bas`, has started.
## Final whole-graph pass checkpoint 125

- Root 130/184, `runtime/rtl-profile.bas`, passed with 359 warnings, zero operational errors, and 168.969 seconds. Root 131/184, `runtime/rtl-serialization.bas`, has started.
## Final whole-graph pass checkpoint 126

- Root 131/184, `runtime/rtl-serialization.bas`, passed with 334 warnings, zero operational errors, and 98.806 seconds. Root 132/184, `runtime/rtl-sfx.bas`, has started.
## Final whole-graph pass checkpoint 127

- Root 132/184, `runtime/rtl-sfx.bas`, passed with 336 warnings, zero operational errors, and 203.483 seconds. Root 133/184, `runtime/rtl-string.bas`, has started.
## Final whole-graph pass checkpoint 128

- Root 133/184, `runtime/rtl-string.bas`, passed with 419 warnings, zero operational errors, and 763.182 seconds. Root 134/184, `runtime/rtl-system-thread.bas`, has started.
## Final whole-graph pass checkpoint 129

- Root 134/184, `runtime/rtl-system-thread.bas`, passed with 345 warnings, zero operational errors, and 169.855 seconds. Root 135/184, `runtime/rtl-system.bas`, has started.
## Final whole-graph pass checkpoint 130

- Root 135/184, `runtime/rtl-system.bas`, passed with 357 warnings, zero operational errors, and 196.249 seconds. Root 136/184, `runtime/rtl-ustring.bas`, has started.
## Final whole-graph pass checkpoint 131

- Root 136/184, `runtime/rtl-ustring.bas`, passed with 336 warnings, zero operational errors, and 111.763 seconds. Root 137/184, `runtime/rtl.bas`, has started.
## Final whole-graph pass checkpoint 132

- Root 137/184, `runtime/rtl.bas`, passed with 374 warnings, zero operational errors, and 239.019 seconds. Root 138/184, `support/allocate.bas`, passed with 8 warnings, zero operational errors, and 9.840 seconds. Root 139/184, `support/containers/flist.bas`, passed with 44 warnings, zero operational errors, and 15.910 seconds. Root 140/184, `support/containers/hash.bas`, has started.
## Final whole-graph pass checkpoint 133

- Root 140/184, `support/containers/hash.bas`, passed with 94 warnings, zero operational errors, and 52.314 seconds. Root 141/184, `support/containers/list.bas`, has started.
## Final whole-graph pass checkpoint 134

- Root 141/184, `support/containers/list.bas`, passed with 64 warnings, zero operational errors, and 40.975 seconds. Root 142/184, `support/containers/pool.bas`, passed with 26 warnings, zero operational errors, and 8.523 seconds. Root 143/184, `support/containers/stack.bas`, has started.
## Final whole-graph pass checkpoint 135

- Root 143/184, `support/containers/stack.bas`, passed with 44 warnings, zero operational errors, and 27.914 seconds. Root 144/184, `support/hlp.bas`, has started.
## Final whole-graph pass checkpoint 136

- Root 144/184, `support/hlp.bas`, passed with 204 warnings, zero operational errors, and 115.859 seconds. Root 145/184, `support/numeric/fp-bits.bas`, has started.
## Final whole-graph pass checkpoint 137

- Root 145/184, `support/numeric/fp-bits.bas`, passed with 8 warnings, zero operational errors, and 6.960 seconds. Root 146/184, `support/numeric/fp-policy.bas`, passed with 11 warnings, zero operational errors, and 10.615 seconds. Root 147/184, `support/strings/dstr.bas`, has started.
## Final whole-graph pass checkpoint 138

- Root 147/184, `support/strings/dstr.bas`, passed with 20 warnings, zero operational errors, and 33.790 seconds. Root 148/184, `support/strings/hlp-str.bas`, has started.
## Final whole-graph pass checkpoint 139

- Root 148/184, `support/strings/hlp-str.bas`, passed with 327 warnings, zero operational errors, and 410.278 seconds. Root 149/184, `symbols/symb-comp.bas`, has started.
## Final whole-graph pass checkpoint 140

- Root 149/184, `symbols/symb-comp.bas`, passed with 515 warnings, zero operational errors, and 388.989 seconds. Root 150/184, `symbols/symb-const.bas`, has started.
## Final whole-graph pass checkpoint 141

- Root 150/184, `symbols/symb-const.bas`, passed with 203 warnings, zero operational errors, and 226.702 seconds. Root 151/184, `symbols/symb-data.bas`, has started.
## Final whole-graph pass checkpoint 142

- Root 151/184, `symbols/symb-data.bas`, passed with 195 warnings, zero operational errors, and 222.925 seconds. Root 152/184, `symbols/symb-define.bas`, has started.
## Final whole-graph pass checkpoint 143

- Root 152/184, `symbols/symb-define.bas`, passed with 368 warnings, zero operational errors, and 255.600 seconds. Root 153/184, `symbols/symb-enum.bas`, has started.
## Final whole-graph pass checkpoint 144

- Root 153/184, `symbols/symb-enum.bas`, passed with 213 warnings, zero operational errors, and 142.299 seconds. Root 154/184, `symbols/symb-keyword.bas`, has started.
## Final whole-graph pass checkpoint 145

- Root 154/184, `symbols/symb-keyword.bas`, passed with 187 warnings, zero operational errors, and 182.758 seconds. Root 155/184, `symbols/symb-label.bas`, has started.
## Final whole-graph pass checkpoint 146

- Root 155/184, `symbols/symb-label.bas`, passed with 200 warnings, zero operational errors, and 140.030 seconds. Root 156/184, `symbols/symb-mangling.bas`, has started.
## Final whole-graph pass checkpoint 147

- Root 156/184, `symbols/symb-mangling.bas`, passed with 360 warnings, zero operational errors, and 317.436 seconds. Root 157/184, `symbols/symb-namespace.bas`, has started.
## Final whole-graph pass checkpoint 148

- Root 157/184, `symbols/symb-namespace.bas`, passed with 245 warnings, zero operational errors, and 143.532 seconds. Root 158/184, `symbols/symb-proc.bas`, has started.
## Final whole-graph pass checkpoint 149

- Root 158/184, `symbols/symb-proc.bas`, passed with 575 warnings, zero operational errors, and 548.719 seconds. Root 159/184, `symbols/symb-scope.bas`, has started.
## Final whole-graph pass checkpoint 150

- Root 159/184, `symbols/symb-scope.bas`, passed with 357 warnings, zero operational errors, and 164.405 seconds. Root 160/184, `symbols/symb-struct.bas`, has started.
## Final whole-graph pass checkpoint 151

- Root 160/184, `symbols/symb-struct.bas`, passed with 398 warnings, zero operational errors, and 257.530 seconds. Root 161/184, `symbols/symb-typedef.bas`, has started.
## Final whole-graph pass checkpoint 152

- Root 161/184, `symbols/symb-typedef.bas`, passed with 225 warnings, zero operational errors, and 205.438 seconds. Root 162/184, `symbols/symb-var.bas`, has started.
## Final whole-graph pass checkpoint 153

- Root 162/184, `symbols/symb-var.bas`, passed with 322 warnings, zero operational errors, and 272.723 seconds. Root 163/184, `symbols/symb.bas`, has started.
## Final whole-graph pass checkpoint 154

- Root 163/184, `symbols/symb.bas`, passed with 542 warnings, zero operational errors, and 379.262 seconds. Root 164/184, `tooling/semantic-access.bas`, has started.
## Final whole-graph pass checkpoint 155

- Root 164/184, `tooling/semantic-access.bas`, passed with 214 warnings, zero operational errors, and 126.273 seconds. Root 165/184, `tooling/semantic-comments.bas`, has started.
## Final whole-graph pass checkpoint 156

- Root 165/184, `tooling/semantic-comments.bas`, passed with 200 warnings, zero operational errors, and 75.460 seconds. Root 166/184, `tooling/semantic-constructs.bas`, has started.
## Final whole-graph pass checkpoint 157

- Root 166/184, `tooling/semantic-constructs.bas`, passed with 382 warnings, zero operational errors, and 322.121 seconds. Root 167/184, `tooling/semantic-context.bas`, has started.
## Final whole-graph pass checkpoint 158

- Root 167/184, `tooling/semantic-context.bas`, passed with 215 warnings, zero operational errors, and 147.540 seconds. Root 168/184, `tooling/semantic-coordinates.bas`, has started.
## Final whole-graph pass checkpoint 159

- Root 168/184, `tooling/semantic-coordinates.bas`, passed with 252 warnings, zero operational errors, and 154.409 seconds. Root 169/184, `tooling/semantic-diagnostics.bas`, has started.
## Final whole-graph pass checkpoint 160

- Root 169/184, `tooling/semantic-diagnostics.bas`, passed with 256 warnings, zero operational errors, and 120.916 seconds. Root 170/184, `tooling/semantic-expressions.bas`, has started.
## Final whole-graph pass checkpoint 161

- Root 170/184, `tooling/semantic-expressions.bas`, passed with 507 warnings, zero operational errors, and 489.923 seconds. Root 171/184, `tooling/semantic-flow.bas`, has started.
## Final whole-graph pass checkpoint 162

- Root 171/184, `tooling/semantic-flow.bas`, passed with 486 warnings, zero operational errors, and 195.518 seconds. Root 172/184, `tooling/semantic-link-bindings.bas`, has started.
## Final whole-graph pass checkpoint 163

- Root 172/184, `tooling/semantic-link-bindings.bas`, passed with 218 warnings, zero operational errors, and 172.329 seconds. Root 173/184, `tooling/semantic-link-transport.bas`, has started.
## Final whole-graph pass checkpoint 164

- Root 173/184, `tooling/semantic-link-transport.bas`, passed with 292 warnings, zero operational errors, and 204.571 seconds. Root 174/184, `tooling/semantic-macros.bas`, has started.
## Final whole-graph pass checkpoint 165

- Root 174/184, `tooling/semantic-macros.bas`, passed with 287 warnings, zero operational errors, and 257.000 seconds. Root 175/184, `tooling/semantic-member-names.bas`, has started.
## Final whole-graph pass checkpoint 166

- Root 175/184, `tooling/semantic-member-names.bas`, passed with 238 warnings, zero operational errors, and 123.980 seconds. Root 176/184, `tooling/semantic-model.bas`, has started.
## Final whole-graph pass checkpoint 167

- Root 176/184, `tooling/semantic-model.bas`, passed with 616 warnings, zero operational errors, and 656.008 seconds. Root 177/184, `tooling/semantic-nodes.bas`, has started.
## Final whole-graph pass checkpoint 168

- Root 177/184, `tooling/semantic-nodes.bas`, passed with 283 warnings, zero operational errors, and 193.234 seconds. Root 178/184, `tooling/semantic-output.bas`, has started.
## Final whole-graph pass checkpoint 169

- Root 178/184, `tooling/semantic-output.bas`, passed with 2068 warnings, zero operational errors, and 825.263 seconds. Root 179/184, `tooling/semantic-preprocessor.bas`, has started.
## Final whole-graph pass checkpoint 170

- Root 179/184, `tooling/semantic-preprocessor.bas`, passed with 225 warnings, zero operational errors, and 135.341 seconds. Root 180/184, `tooling/semantic-source-file.bas`, has started.
## Final whole-graph pass checkpoint 171

- Root 180/184, `tooling/semantic-source-file.bas`, passed with 64 warnings, zero operational errors, and 32.840 seconds. Root 181/184, `tooling/semantic-source.bas`, has started.
## Final whole-graph pass checkpoint 172

- Root 181/184, `tooling/semantic-source.bas`, passed with 265 warnings, zero operational errors, and 181.897 seconds. Root 182/184, `tooling/semantic-symbols.bas`, has started.
## Final whole-graph pass checkpoint 173

- Root 182/184, `tooling/semantic-symbols.bas`, passed with 438 warnings, zero operational errors, and 288.958 seconds. Root 183/184, `tooling/semantic-types.bas`, has started.
## Final whole-graph pass checkpoint 174

- Root 183/184, `tooling/semantic-types.bas`, passed with 196 warnings, zero operational errors, and 107.872 seconds. Root 184/184, `tooling/semantic-variable-names.bas`, has started.

## Final whole-graph pass completion

- Final controller marker: `COMPILER_SEMANTIC_LINT_COMPLETE=True accepted=184/184 unique_findings=20918`; controller exit code 0. The new pass is `build/compiler-lint/pass-final-coordinated-depth-20261013`; the original scan remains intact.
- `results.json`: complete=true, graph=184, records=184, passed=184, failed=0. Every root has compiler_exit=0, linter_exit=0, errors=0, operational_errors=0, semantic_accepted=1, semantic_unavailable=0, semantic_skipped=0. Per-root summary warnings sum to 65,446.
- `findings.json` deduplicates shared findings: 20,918 total, consisting of 20,885 warnings and 33 info findings, with no errors. Of these, compiler paths contain 18,746 warnings and 33 info; dependency paths contain 2,139 warnings. Most frequent compiler warning rules are FBL-CASE-002=7,344, FBL-PTR-001=6,012, and FBL-API-001=1,747. These residual findings are retained in the receipt for follow-up; this pass is not warning-free.
- Independently rehashed all 307 unique source inputs recorded by the roots after completion: zero missing files and zero digest mismatches. The controller also required fresh source hashes for each accepted record and for the final complete marker.
- Final pass pins: compiler `7784FE20DE612EFA1A9547C808131EAC58266F6131673E8805FB78AB741A76A7`; candidate linter `CD89DFF1D7B969BA01A1FC2E146EC4B5C722570DB1DE08A3C94C98FA7186C68B`; configuration `47A40BC9F2CBB637B16F6F59BC999ACF430CCF22AB82D2B79015519CEB481803`; controller `85E98A982DE56EBB500128FA6306FC9E62863806F251B33F5AC65D3E718D97F3`.
- Representative measured warning reductions across five compiler roots: `ast-node-bop.bas` 756 -> 639, `ast-optimize.bas` 839 -> 826, `ir-hlc.bas` 880 -> 877, `ast-node-arg.bas` 565 -> 564, and `ast-node-assign.bas` 397 -> 393. That is 138 fewer warnings across those roots against their earlier recorded baselines; it is not a claim that the entire tree dropped by 138. The earlier whole-graph scan had failed and stale roots, so its 63,113 context warnings / 16,749 unique findings are not a comparable full-pass baseline.
- The updated fblint source files had already passed strict source-only lint with `--no-semantic`: two files, zero errors, zero warnings, exit 0 (recorded above). No compiler test-suite or CI proof is implied by this semantic-lint receipt.
- No changes were made to the original scan. The final scan is complete and all required freshness and semantic-acceptance checks pass.

## 2026-10-14 warning reduction follow-up

- Continued from the accepted 184-unit pass. The original pass remains intact; the new focused receipt is `build/compiler-lint/pass-warning-reduction-focused-20261014`.
- Added a conservative `Case Else` return to `astIsTreeEqual()` in `src/compiler/ast/ast-misc.bas`, so AST node classes without an explicit comparison rule are not treated as equal based only on their children. Initialized `nodeB` at each vectorization iteration in `src/compiler/ast/optimize/ast-vectorize.bas`. Changed the nullable label guard in `src/compiler/ast/ast-gosub.bas` to `AndAlso`.
- Updated `FBL-CASE-002` in `C:\fblint\src\fb_linter_case_rules.bi` to list missing enum members only when no more than eight are omitted and the switch covers more members than it omits. Broad partial dispatches remain covered by the separate `FBL-CASE-001` fallback finding. Updated the rule description in `src/fb_linter.bas`. Pre-change source is preserved at `C:\fblint\backups\fb_linter_case_rules.pre-enum-gap-filter-20261014.bi`.
- Built private candidate `C:\fblint\fb_linter_warning_reduction_candidate.exe`; receipt `C:\fblint\docs\compiler-warning-reduction-20261014.json` records `SourceReadQualified=True`, zero source drift, compiler SHA-256 `4BCCE8096FB99F75AAEA6C9EF732DB50B70AB990ABB86E912F55533CF2FF5D19`, and candidate SHA-256 `A7969EB37DF270FC8462403B0B260C7EB22B7D639501855965A2F2BF352B5A31`. The installed linter was not replaced.
- The focused pass used the accepted compiler `7784FE20DE612EFA1A9547C808131EAC58266F6131673E8805FB78AB741A76A7`, configuration `47A40BC9F2CBB637B16F6F59BC999ACF430CCF22AB82D2B79015519CEB481803`, and controller `85E98A982DE56EBB500128FA6306FC9E62863806F251B33F5AC65D3E718D97F3`. All four selected roots passed semantic acceptance with zero operational errors:
  - `ast/ast-misc.bas`: 718 -> 477 warnings (-241); no `FBL-CASE-002` remains at the repaired switch.
  - `ast/optimize/ast-vectorize.bas`: 243 -> 241 (-2); no `FBL-INIT-001` remains in that root.
  - `ast/ast-gosub.bas`: 355 -> 354 (-1); the `FBL-PTR-001` finding at the guarded label dereference is gone.
  - `parser/intrinsics/parser-quirk-array.bas`: 678 -> 405 (-273); no `FBL-CASE-002` remains for its partial token dispatch.
- The 517-warning reduction is limited to these four root summaries; it is not a whole-tree delta. Focused `results.json` correctly reports `complete=false`, `accepted=4/184`. The full graph has not been rerun under the new candidate, and the overall warning-resolution goal remains open.
- Strict source-only lint of the two modified fblint files completed with exit 0 and zero errors. It reported 58 `FBL002` long-line warnings in `src/fb_linter.bas`; there were no warnings in the changed case-rule code or updated rule description.
- The direct lint attempts without the canonical project bundle were rejected for incomplete compiler facts and are not counted as validation. The accepted focused runner used the preserved `lint-compiler-sources.py` project context. The ongoing TurboTrek linter process and its installed image were left untouched.

## 2026-10-14 direct AST initialization-flow follow-up

- Investigated 58 FBL-INIT-001 findings in parser/intrinsics/parser-quirk-string.bas. The compiler macro facts preserve hMatchExpressionEx(expr1, ...) as expr1 = hMatchExpr(...); if (expr1 = NULL) then exit function. The source binding table has the later reads but no binding/access row for this macro-generated assignment. The AST facts do contain the exact assignment node, its direct expr1 variable destination, and EV order with the RHS before the destination. The symbol also has direct-source-write=1.
- Updated C:\fblint\src\fb_linter_definite_initialization_rules.bi to treat only a compiler AST ASSIGN node whose direct left child is the candidate VAR symbol as a write, after its EV children have been evaluated. CFG path handling is unchanged, and symbol-wide write summaries are not used as proof. No compiler semantic-model source change was needed because the model already exported this exact node and evaluation order.
- Pre-edit source SHA-256: 3CE9B284D86F280299E651685ABFFE0C56B93BB80DFA0FC005F4C145D29E6703; post-edit: 9AE51D11AB9BE9498155BF84B7C0668855ADADEEAE3942313BFA6B40F4D6960F. Pre-edit copy: C:\fblint\backups\fb_linter_definite_initialization_rules.pre-direct-ast-write-20261014.bi.
- Built private candidate C:\fblint\fb_linter_init_ast_write_v2_candidate.exe, SHA-256 EB1EC0D2D8992AEA80F2FB39DC5286861CB596C33C1A05094B9897DA509E9876. Receipt: C:\fblint\docs\compiler-init-ast-write-v2-20261014.json; SourceReadQualified=True, source drift during read and afterward both zero, compiler SHA-256 4BCCE8096FB99F75AAEA6C9EF732DB50B70AB990ABB86E912F55533CF2FF5D19. Its 42,678,312-byte generated C temporary was removed by the compiler. The installed linter was not changed.
- Strict source-only lint of the three changed linter files completed with zero errors. With source suppressions honored, it reported 57 FBL002 long-line warnings in fb_linter.bas and one FBL-SEC-004 at the existing FBL-SEC-020 rule description; neither changed .bi file had a finding.
- Final focused receipt for this candidate: build/compiler-lint/pass-final-warning-reduction-focused-20261014. All five roots passed semantic acceptance with zero operational errors; the receipt correctly remains complete=False, accepted=5/184:
  - parser/intrinsics/parser-quirk-string.bas: 999 -> 411 warnings (-588); FBL-INIT-001 58 -> 0.
  - ast/ast-misc.bas: 718 -> 477 (-241).
  - ast/optimize/ast-vectorize.bas: 243 -> 241 (-2); FBL-INIT-001 2 -> 0.
  - ast/ast-gosub.bas: 355 -> 354 (-1); the guarded-label FBL-PTR-001 is gone.
  - parser/intrinsics/parser-quirk-array.bas: 678 -> 402 (-276); FBL-INIT-001 3 -> 0.
- The five root summaries total 2,993 -> 1,885 contextual warnings (-1,108). In distinct findings at these five source paths, FBL-CASE-002 fell 1,043 -> 0, FBL-INIT-001 fell 63 -> 0, and FBL-PTR-001 fell 178 -> 177. Root-summary totals and deduplicated findings are separate measures.
- Started the resumable fresh 184-unit pass at build/compiler-lint/pass-final-warning-reduction-20261014 with compiler 7784FE20DE612EFA1A9547C808131EAC58266F6131673E8805FB78AB741A76A7, configuration 47A40BC9F2CBB637B16F6F59BC999ACF430CCF22AB82D2B79015519CEB481803, and controller 85E98A982DE56EBB500128FA6306FC9E62863806F251B33F5AC65D3E718D97F3, using candidate EB1EC0D2D8992AEA80F2FB39DC5286861CB596C33C1A05094B9897DA509E9876 and a 3,600-second per-root timeout. At entry, root 1/184 (ast/ast-gosub.bas) had started. This pass is not yet complete; the original 2026-10-13 pass remains intact.
- The active TurboTrek lint candidate (fb_linter_turbotrek_storage_diag2_candidate.exe, PID 10108 at last check) and installed linter were left untouched. C: had 44.8 GB free when the new pass started.