# Virtual selected-target validation, 2026-10-15

Integration-owner common reader correction. No upstream rule is reserved or
closed. Installed .234 and its .233 rollback are unchanged.

The exporter defines a virtual CALL by its retained `call.semantic_target` and
always emits one `static-target` H relation. Its raw N symbol is a dispatch
signature. Generated operator CALLs can lack a written source binding, so a
binding-only check cannot establish that their selection survived the model.

The baseline independent reader accepted five contradictory controls. Native
.234 accepted three: missing unbound target, a virtual selection attached to an
indirect CALL, and an extra virtual selection on a direct CALL. The latter
control retains the genuine virtual selection and isolates the extra relation.
Both baselines use genuine compiler models with recomputed record totals.

The corrected readers require:

- each static target belongs to a virtual CALL and names a procedure;
- the CALL, target and relationship belong to the same module;
- the selection is unique, including CALLs without written bindings;
- every virtual CALL has its selection, even without source-binding evidence.

This establishes the selected source method, not the runtime override. It does
not join assignment tickets, operator observations and CALLs by coordinates.
Consumers of overloaded operations still need their exact ticket/operator/CALL
agreement. The separate producer fix for virtual assignment classification is
not promoted by this reader batch. No schema or record layout changes.

The independent reader change is adopted in compiler tests/semantic-sidecar/
sidecar.py. The seven corruption controls and valid dispatch/overload regressions
pass on GCC, Clang and LLVM. Exact binary/text facts and existing full/off/compact
emission checks remain passing. No method or override was executed.

The matching native file is staged at:

`build/virtual-target-owner/fb_linter_semantic_call_inputs.bi`

Its destination is src/fb_linter_semantic_call_inputs.bi after the held source
boundary clears. The original/destination pins are in
VIRTUAL-TARGET-READER-PREPARATION01.json. The planned .235 patch contains this
exact change. Do not apply it blindly over a changed destination.

VIRTUAL-TARGET-READER-BUILD01.json pins an O0 private build with zero source-read
or later drift and no diagnostics. The fixed image reuses
fb_linter_integration_pending_candidate.exe; preserve it while tests use it.
VIRTUAL-TARGET-NATIVE-FIXED01.json passes the genuine text model and all seven
atomic refusal controls. Corrupt input exits 2 with an operational error and
no findings. VIRTUAL-TARGET-NATIVE-BINARY01.json separately accepts the genuine
binary model, with one accepted model and zero unavailable/skipped models or
operational errors. The staged BASIC file has zero strict source-lint warnings.

Six redundant build/reader copies were removed after qualification, reclaiming
1329884 bytes. Only the small native prerequisite remains staged. The Python
implementation and test fixture are in the compiler tree; generated models/C
were temporary and are removed. No peer scratch, installed image or rollback
was deleted.

Integration is queued with the four completed operator-gap rules for .235.
Current nodecap5 PID 25904 and parent 14920 own the shared BASIC root. Preserve
their source and images through termination. COMBINED-235-PREPARATION01.json
and COMBINED-235-PLANNED.patch make the next placement/build concrete. Then run
the actual combined build, focused controllers, public policy checks and
installed smokes before inventory closures. Existing inventory remains
361 mapped and 614 open. E225 belongs to the other worker.

<!-- end of VIRTUAL-TARGET-READER-HANDOFF.md -->
