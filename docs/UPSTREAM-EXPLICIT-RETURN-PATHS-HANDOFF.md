<!--
Project: fb-linter function result policy
File: UPSTREAM-EXPLICIT-RETURN-PATHS-HANDOFF.md
Purpose: Hand off explicit-result control flow and parsed-body graph construction.
Responsibilities: Exact scope, observed gaps, focused evidence and adoption limits.
This file intentionally does NOT install tools or award original inventory credit.
-->

# Explicit function-result paths, 2026-11-07

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private packet:
`C:\fblint\build\explicit-return-paths-work`. Parent C body-bindings READY:
`757C835C3C27A403AE51F1082B30A6EDD6617F78AE2359339C504F79F79CB427`.

FBL-RET-002 previously ran its must-result proof only when a function had
result-variable assignments and no Return expressions. It missed a conditional
`Return 7` followed by an implicit default result, and also missed mixed styles.
It counted program termination as a normal result exit. Its emitted-only phase
search could stop the remaining header traversal at an unused private routine.
Three actual parent target models each report only the old assignment case and
the false-positive terminating case at direct.bas lines 21 and 24. The new
consumer instead reports lines 6, 9 and 21: two new omissions, the preserved
assignment omission and no warning on the terminating alternative.

The existing result-input records identify original Return and assignment
statements before ABI lowering. The expanded proof generates a must-result
fact for either style and checks reachable normal exits. Accepted program-exit
edges and validated root-flow-stop facts distinguish termination. A bounded
source-body summary additionally follows exact direct root calls to routines
that cannot return normally, so the same proof works when a backend does not
export its own nonreturning-call flag. It follows checked CFG edges, caches
acyclic summaries and preserves unknown calls and opaque flow.

The source graph constructor validates an explicit P row against the PH owner,
module and accepted pre-load phase. It requires complete pre-backend procedure,
lowered-AST and root-transfer capabilities. This permits source analysis of
parsed unused private bodies. Existing native graph constructors retain their
original emission boundary and unknown-flow behavior. No accepted graph is
mutated to improve its confidence. Rejection clears a reused graph, and errors
are retained through result publication. P and PH rows are indexed once instead
of repeatedly scanning phases. Compact body/phase/state entries use signed32
row ordinals under the shared row limit. All mutable summaries belong to one
rule invocation and its immutable accepted model.

The runtime-checked consumer SHA256 is
`EB05293BE69D30749FD17B63A6F88820134ECDB915FDFCD9ACB740A64215A85D`.
Reused producer `unused-procedures-work/compiler/fbc-procedure-contexts.exe`
SHA256 is `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The final streamed build completed in 94.766 seconds with zero diagnostics or
input drift, 823 graph inputs and 881 actual includes. Existing facts suffice;
no compiler, semantic format, registry, version or default-membership change.

All 39 focused checks pass:

- Fourteen direct/scope checks cover Win64, Win32 and Linux text plus Linux
  stable-v1 binary; Clang, LLVM, GAS and GAS64; nine marked scalar/String/ByRef,
  loop, Select, early-exit, unused-private, macro and namespace sites; and
  two whole-record/method sites per target. Complete alternatives, explicit
  defaults, infinite alternatives and terminating direct callees stay quiet.
- Ten damaged models refuse atomically. Missing result inputs/counts, phases,
  control edges and stop observations; unavailable result/source-flow
  capabilities; and duplicate procedure phases produce no partial findings.
- Fourteen workflow/native/neighbor checks cover automatic export, jobs 2,
  ignore, no-semantics, unchanged fixes, line suppression, includes, two actual
  roots at jobs 1/2, rejected stale included source and adjacent result rules.
  A Linux indirect-debugger control preserves the native private-body boundary
  while the source result check diagnoses an unused private function.
- The three-file adoption patch passes git apply --check and byte-exact replay.

Native execution prints `RETURN_PATH_NATIVE 7 0 value 0`. It observes a real
integer result of 7 or its implicit 0, and a real String result or its implicit
empty value. This is guidance to supply an intentional default; it does not
claim undefined behavior for those ordinary default results. No terminating,
debugger or missing-ByRef-result fixture is executed. The initial private-flow
and body-row lookup mistakes are retained as small failure receipts; no old
consumer or generated tree was archived.

The original [Ruff RET503 policy](https://docs.astral.sh/ruff/rules/implicit-return/)
reviews implicit fallthrough in functions that also return a value. The
[Pylint R1710 policy](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/inconsistent-return-statements.html)
also considers reachable implicit fallthrough. Their original implementations
and licenses are retained with URLs/content pins under upstream/PIN01.json.
FreeBASIC has fixed result types and default values, so the adaptation uses
actual result writes and normal exits, and supplies no automatic Python-style
rewrite. Dedicated integration should review RET503's mapping to include
FBL-RET-002. R1710's current inapplicability rationale mentions rejected bare
Return syntax but does not address the demonstrated implicit-default path;
that rationale also needs review. No disposition is changed by this worker.

Three logical consumer changes are delivered in
`explicit-return-paths-consumer-adoption.patch`:

- src/fb_linter_result_rules.bi
- src/fb_linter_result_paths.bi
- src/fb_linter_semantic_flow_graph.bi

Other private files are byte-identical include ancestors. Strict installed
lint covers the complete owned/fixture closure and compares it with matching
parent preimages. The final lint and replay receipt is
EXPLICIT-RETURN-PATHS-ADOPTION-LINT01.json. READY pins the exact graph, sources,
tools, models, findings and source-reference files. Generated C and objects are
removed before sealing; one current consumer and a small native checker remain.

Opaque assembly/handlers, unresolved indirect or nested-expression termination,
recursive termination, direct-call proof depths above 64 and result mutations
outside the exported result-input contract remain unproved. Legacy dialects
are not newly qualified here. This packet does not claim whole-upstream
equivalence. Shared application, combined/current-source acceptance,
installation and original-row inventory credit are zero. Dedicated integration
owns those actions. The complete rule campaign remains active.

<!-- end of UPSTREAM-EXPLICIT-RETURN-PATHS-HANDOFF.md -->
