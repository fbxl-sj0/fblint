<!--
Project: fb-linter function result policy
File: UPSTREAM-NO-RESULT-EXITS-HANDOFF.md
Purpose: Hand off normal-exit qualification for missing function results.
Responsibilities: Exact scope, parent differences, evidence and adoption limits.
This file intentionally does NOT install tools or grant original inventory credit.
-->

# Missing results and normal exits, 2026-11-07

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private packet:
`C:\fblint\build\no-result-exits-work`. Parent explicit-result READY SHA256:
`D4527D53340967078A868F78E97B947038BCD908464262C1DF5020FF67BD2F6B`.

FBL-RET-001 counted original result writes but did not check whether the
function could return normally. It therefore warned on unconditional End,
infinite loops, terminating direct source-call chains and an unused private
terminating function. Three actual parent models each report all eleven marked
functions in direct.bas. The new consumer preserves seven missing-result
findings and removes four termination false positives per model.

The rule now reuses the parent's qualified source CFG and direct-callee
termination summaries. It excludes a function only when every reachable path
cannot return normally. A stop-like name, a merely present End, partial
termination or an unknown external call does not establish that proof. A jump
which bypasses an End still reports. Required facts and source identity remain
atomic gates. No new compiler fact, graph API, model format, registry or default
membership is needed. The explanation describes the same bounded policy.

The consumer SHA256 is
`34494D41993E9048B689D44133AE172F40DBDEDF04B40C50A9FAD5917527B895`.
Reused producer `unused-procedures-work/compiler/fbc-procedure-contexts.exe`
SHA256 is `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
One streamed runtime-checked build completed in 96.281 seconds with zero
diagnostics or input drift, 823 graph inputs and 881 actual includes. Nine
existing regex archives are pinned in place and reverified after linking.

All 36 focused checks pass:

- Eleven direct/scope checks cover seven normal-return sites and four removed
  false positives on Win64, Win32 and Linux text; Linux stable-v1 binary;
  Clang, LLVM, GAS and GAS64. Four further String, record, method and namespace
  sites agree on three target models. Macro termination and terminating
  alternatives stay quiet; a normal Exit Function alternative still reports.
- Ten controls include one healthy baseline and nine atomic refusals: missing
  result counts, phases, edges and stop observations; unavailable result/source
  capabilities; and a compiler-rejected unset-ByRef-result bundle.
- Fourteen workflow/native/neighbor checks cover automatic export, jobs 2,
  ignore, no-semantics, unchanged fixes, suppression, two actual roots with
  shared-header deduplication at jobs 1/2, stale source and adjacent policies.
- The two-file adoption patch passes git apply --check and byte-exact replay.

Native execution prints `NO_RESULT_NATIVE 0 0`, observing a real implicit
integer zero and empty String result. These are missing-intent review warnings,
not claims of undefined behavior for those ordinary default values. The
compiler rejects a completely unset ByRef result with diagnostic 316, even
when its body contains End; that invalid input is retained as a refusal control.
Valid explicit reference results remain quiet. Terminating and incomplete
reference fixtures are not executed.

The expanded RET002 parent fixtures preserve their exact findings. Existing
RET005/006 findings and all three property-result RET012 findings also match
the parent. The separate property policy is unchanged and receives no duplicate
diagnostic from this function-only change.

The original [Rubberduck NonReturningFunction inspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/NonReturningFunctionInspection.cs)
was reviewed; its source and license are retained with URL/content pins under
upstream/PIN01.json. Its assignment-based VBA behavior is a policy reference.
The FreeBASIC adaptation additionally excludes proven nonreturning execution;
this packet does not claim whole-inspection equivalence or resolve its remaining
indirect result-write and aggregate-member scope.

Two logical changes are delivered in
`no-result-exits-consumer-adoption.patch`: src/fb_linter_result_rules.bi and
src/fb_linter.bas. Exact preimages and replay are recorded in
NO-RESULT-EXITS-ADOPTION-LINT01.json. Strict installed lint covers every owned
and fixture BASIC file and compares findings with matching parent preimages.
READY pins the final graph, sources, tools, models and receipts. Generated C
and objects are removed before sealing; one current consumer and a small native
checker remain, without compiler, tree or executable archives.

The parent's source termination limits remain: unresolved indirect/nested
calls, recursive summaries, call depths above 64 and opaque control flow are
not promoted to termination proofs. Legacy dialects are not newly qualified.
Shared application, combined/current-source acceptance, installation and
original-row credit are zero. Dedicated integration owns those actions. The
complete rule campaign remains active.

<!-- end of UPSTREAM-NO-RESULT-EXITS-HANDOFF.md -->
