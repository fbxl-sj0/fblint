# Original procedure inputs for assertion queries

Private follow-up to PT018 / FBL-TEST-009. The sealed state is recorded in
`build/assertion-replay-work/ASSERTION-REPLAY-READY01.json`. No new rule ID or
inventory credit is claimed. Both previously documented disabled-query refusals
are recovered on the private pair.

## Cause and correction

The old procedure export runs after C header emission. That header performs
storage liveness rewrites. A variable used only by an enabled assertion keeps
its initializer; the disabled compilation replaces the same initializer with a
NOP. Replay therefore compares six versus twelve retained nodes in the small
module case, and 77 versus 90 in the mixed-body case, despite equal retained
statement counts. The baseline trace and node projection preserve this evidence.

The compiler now observes the parsed procedure before C/Clang header rewrites.
The semantic module owns a per-symbol `procedure_exported` flag, initialized for
each new symbol, so later error-owner export requests retain the first snapshot
instead of appending another procedure body. Other backends keep their existing
post-allocation observation point, preserving native stack offsets.

A new full-model capability, `pre-backend-procedure-inputs`, identifies the
corrected contract. The consumer requires it in both the retained primary model
and the enabled-assertion query. Enabled primary assertions do not require that
secondary-query contract. Old or unavailable query inputs refuse explicitly.

No initializer is discarded by the linter's equivalence check. Exact statement,
typed AST, selected-use and source-binding comparisons remain in place. A
forged marker on an old optimized frame still fails the structural comparison.
Changing an unused initializer fails the non-assertion-program check; changing
an unused constant fails the independent source-binding check. Each refusal
publishes zero findings.

## Qualified private pair

Consumer SHA-256:
`195A33E043158E18E2CCB6F53CC44BBAF233708183534CE46492A55565CFA3EB`.

Producer SHA-256:
`5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC`.

The two old refusals now produce the expected nine findings: one in the module
fixture and eight in the mixed-body fixture. The PT018 direct matrix retains
49 exact observations across text/binary models, Win64/Win32/Linux, fblite,
deprecated, shadows, wrappers and a disabled query. Neighboring assertion
policies, QB mode and destructor-bearing temporary exclusions are checked.

Additional cases cover previously unemitted private bodies, default arguments,
error owners, and two translation units. Each procedure has one snapshot, and
module-owned state resets correctly. Workflow receipts cover the formerly
failing module and mixed-body automatic queries, physical suppression, included
source, config, jobs 1/4 parity, cold/warm caches and parent assertion parity.

Representative C output is byte-identical between the sealed old producer,
the new producer with model export off, and the new producer with full export.
The cases include assertions enabled/disabled, temporaries, default arguments,
private bodies and error owners. Gas64 assembly and complete symbol-storage
records also match the old producer, verifying preservation of allocated native
offset observations. These are focused checks, not a whole-compiler release.

Exact source-lint counts, reviewed advisories, commands, native statuses,
model/code hashes and case totals are in the READY manifest and its receipts.
The final pair passes 53 focused cases across the producer, direct rule,
refusal, neighboring-family, advanced ownership, workflow, code-generation and
native-layout receipts. Installed strict source lint covers 27 BASIC files with
zero errors and one inherited advisory for the unchanged 416-character help
line against a 400-character limit.

## Native build and integration boundary

The private producer replaces two units over the sealed include-order producer's
object set. It does not rebuild the C backend or runtime. The live AST unit has
newer error-owner hooks whose implementations are absent from that sealed object
set. The private native preimage excludes four such hunks while retaining the
address/reachability interface required by the inherited objects. The exact
exclusions and all actual compilation inputs are retained. No successful build
of the current live error-owner combination is claimed here.

The integration compiler patch is separate. It is based on retained current
source preimages and preserves all those newer error-owner changes. Native and
integration compiler deltas each change `ast/nodes/ast-node-proc.bas` and
`tooling/semantic-model.bas`; the consumer delta changes only
`fb_linter_assertions.bi`. Patch receipts prove actual scratch application and
exact resulting bytes. Current-source integration postimages remain uncompiled
by this worker and require the integration owner's combined build and acceptance.

The previous PT018 READY packet and all its historical refusal evidence remain
unchanged. This follow-up supersedes those two private query limitations; it does
not grant current-pair mapping, installed acceptance, broad release qualification
or completion of the full upstream-rule goal. Shared source and installed tools
were not changed. Dedicated integration owns composition, disposition and release.

<!-- end of UPSTREAM-ASSERTION-REPLAY-HANDOFF.md -->
