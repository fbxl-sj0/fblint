<!-- Project: fb-linter integration
File: UPSTREAM-COMBINED-242-HANDOFF.md
Purpose: Record the installed single-use rule and the existing recursion prerequisite.
Responsibilities: Exact completion boundary, qualification and continuing ownership.
This file intentionally does NOT claim whole-audit or whole-source completion.
-->

# Installed .242, 2026-10-15

FBL-DATA-010 implements the explicit-only informational `single_call_fn` policy.
It counts compiler-resolved written procedure references, including addresses
and recursion, while preserving internal-linkage and ABI boundaries. Definition
headers own reporting sites. There is no automatic inlining fix.

The canonical O1/-mt candidate passed 50 focused controls: 32 rule controls and
18 common-reader controls. Build source drift was zero through frontend,
backend and final live checks. The 90 backend warnings match .241, with none
added. Static lint of 15 changed source inputs reported zero findings.
The installed image passed nine controls, including all 14 expected live sites
and automatic compiler discovery without explicit compiler/require-semantic
flags. No unrelated broad tests were repeated.

Installed linter SHA-256:
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`.
One rollback retains .241 A6B2E08A. Compiler B73 and its pointer are unchanged.
The protected Midisoft batch and its parent finished with stable tool hashes
before promotion. Canonical shared-input holds are released.

Catalog: 692 IDs. Inventory: 381 mapped, 314 deferred, 276 partial and 2,131
not applicable, 590 open of 3,102. Exactly one entry closed in this batch.
CSV and the late generator override agree; three fresh/stale/already-mapped
reducer controls pass. `COMBINED-242-QUALIFICATION01.json`,
`COMBINED-242-INVENTORY01.json` and `COMBINED-242-REDUCER01.json` pin this state.

The integration owner continues only the existing CF-013 handoff. Private
compiler 6411AEA0 and the installed native reader qualify exact macro call
provenance, with 14 native controls and the original self-call gap repaired.
The compiler remains private. See `UPSTREAM-MACRO-CALL-PROVENANCE-HANDOFF.md`.

Three small owner modules under `build/recursion-owner-work` preserve the
stronger physical definition-header patch and add exact MR call edges. Their
private O0/-mt build is clean with zero source drift; static lint is clean.
The first native consumer gate refuses four operator definition headers whose
ABI observations have neither LOC nor MR provenance. The independent probe in
`RECURSION-OPERATOR-HEADER-GAP01.json` reproduces all four missing locations.
`parser-proc.bas` initializes the ABI location only for named procedures.
Next capture a separate original header token for special-member ABI inputs,
preserving identifier bindings, then rebuild the private compiler and qualify
the stronger collector. Original hard-worker modules remain unchanged.
Do not promote the weaker logical-body collector or claim recursion credit.

Whole-audit, full-source semantic lint and capacity qualification remain open.

<!-- end of UPSTREAM-COMBINED-242-HANDOFF.md -->
