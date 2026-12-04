<!-- Project: fb-linter conditional initialization
File: UPSTREAM-CONDITIONAL-INIT-HANDOFF.md
Purpose: Transfer the qualified immediate conditional-default policy.
Responsibilities: Original predicate, native differences, producer facts and adoption.
This file intentionally does NOT install tools or close inventory rows.
-->

# Immediate conditional initialization

This medium-worker packet implements the explicit-default portion of Clippy
`useless_let_if_seq` as explicit-only warning `FBL-DECL-035`. Existing
`FBL-DECL-034`, the frozen `needless_late_init` packet, covers the overlapping
uninitialized-declaration cases. Work is private under
`C:\fblint\build\conditional-init-work`. Dedicated integration owns shared
adoption, combined qualification, installation and inventory credit. Earlier
READY packets remain unchanged.

The original [Clippy checker](https://github.com/rust-lang/rust-clippy/blob/aa80f9e2cf8e01661a1b679f65d3831b05b58c16/clippy_lints/src/let_if_seq.rs),
UI source/expected diagnostics and MIT/Apache licenses are retained with URLs
and SHA-256 identities in `upstream-sources.json`. It recognizes adjacent let
and IF constructs, excludes condition/then-value self-uses and interior-mutable
types, and provides placeholder suggestions for multi-statement arms. Native
FreeBASIC requires different conversion, alias and lifetime proofs.

## Native predicate

A source-local DIM or inferred VAR with a written initializer qualifies when
the next accepted statement is an IF that replaces the same variable. A sole
assignment, including a sole assignment inside SCOPE, must supply each nonempty
arm. ELSEIF chains, explicit ELSE, implicit default paths, empty ELSE and inline
IF forms are supported. Only the last declarator of a grouped declaration may
qualify, preserving earlier initializer/condition order. Ordinary numeric,
floating, pointer, fixed/dynamic string, WSTRING, USTRING and proven trivial POD
storage retain their native types.

The original default must be a completed constant/literal or a same-typed,
initialized, unescaped local/by-value value. Unknown/default calls, potentially
trapping arithmetic, reference/ANY values and nontrivial object operations keep
their staging. A condition can change rounding or locale state without changing
a local's stored value, so variable defaults requiring a conversion are not
moved. Narrow/wide literal conversion is accepted only for invariant ordinary
ASCII text. Inferred declarations retain their original inferred destination
type in the advisory; a naive IIF common type can change it.

Every candidate reference in the selected construct must be one of its exact
assignment destinations. Written bindings and complete pre-load VAR uses are
independent witnesses, including macro-hidden reads and actual arguments.
Trivial aggregate literals can lower directly into several destination field
stores; the consumer distinguishes those stores from RHS/condition reads.
Compiler memory clears/copies consume addresses without retaining them and
are distinct from actual address escape. Unknown access/aliasing, static/shared/
reference/array/result storage, user construction/copy/assignment/destruction,
unproved layouts and unstructured/error control stay quiet.

Source IF destroys condition temporaries before entering an arm. Native IIF can
retain them through its selected value. Actual selected destructor/managed
cleanup calls and statement ownership prevent moving such a condition into
the declaration. Multi-statement arms and SELECT CASE have no corresponding
native value block and are not called needless. Generated declarations without
an exact physical name site remain quiet; hidden uses still count. Includes
and #LINE use physical source ownership, not inferred line nesting.

There is no automatic rewrite. Preserve the destination type/conversions,
default evaluation, scope and cleanup. The inventory's older claim that native
IIF eagerly evaluates both values is incorrect: actual checked executions show
branch selection. Conversion and temporary lifetime are the relevant hazards.
Integration should replace that rationale when accepting the upstream row.

## Shared consumer foundation

The two frozen late-init modules are copied as a prerequisite and refactored
privately. `RunLocalInitializationPolicy` shares declaration, arm, assignment,
binding, scope, transfer and cleanup indexing. Its initialized mode calls the
new focused `fb_linter_conditional_initialization.bi`; its uninitialized mode
retains FBL-DECL-034 behavior. USTRING value support is enabled only for the new
mode. Native USTRING cleanup also joins the existing condition-lifetime guard.
Two old native roots retain their exact findings, and simultaneous 034/035
selection demonstrates distinct initialized/uninitialized advice.

Required inventories and capabilities are validated before atomic publication.
Scratch, depth, work and findings are bounded per model context. The additional
default index requires even quiet candidates' original initializer facts.
Missing/duplicate/wrong default identities, unavailable observations, incomplete
arms/assignments, reduced models, stale source and the old producer refuse
analysis without partial findings. Types, bindings, values and control flow are
not reconstructed from source text.

## Compiler observation

The installed producer exposes a scalar VAR initializer assignment pair but
does not expose the general original initializer-to-destination association.
That pair does not cover aggregate inference. The private producer captures the
original cAutoVarDecl expression before inference repair/TYPEINI consumption,
then emits the existing typed `source-assignment-symbol/kind` contract once the
actual destination exists. Reference declarations remain storage bindings,
rather than copy initializers. `inferred-initializer-targets` is available only
in full/provenance models; no wire layout, existing capability number, runtime
or generated subject code changes.

The private compiler reuses installed 4B11C854's pinned object graph with two
observation objects. Frozen baseline sources and the primitive-type ABI header
are build prerequisites, not adoption rollbacks. Nine later shared compiler
revisions remain preserved and pending integration. This packet does not
qualify that newer combined source graph.

## Evidence and adoption

`CONDITIONAL-READY01.json` pins the final consumer FF5892D3 and producer4C2C388C,
all489 consumer build inputs, patches, source, models and receipts. Only
CONDITIONAL-BUILD05 and INFERRED-COMPILER01 identify final images. Earlier
prototype receipts, stopped BUILD03 and incomplete expectations are historical.
They are not acceptance evidence. BUILD03 was deliberately stopped before the
inferred-declaration scope addition; no shared process was stopped.

The final 73 focused controls are:

- CONDITIONAL-NATIVE02: ten target, text/binary, instrumented, live, empty,
  include and physical-remapping controls over52 deliberate cases, with26
  expected findings and26 refusals.
- CONDITIONAL-CONTRACTS02: 28 healthy, capability, default/arm/assignment,
  reduced-model and stale-source controls, including erased quiet defaults.
- INFERRED-CONTRACTS01: four healthy/erased/duplicate inferred-target and
  old-producer controls.
- CONDITIONAL-REGRESSION01: exact old two-root findings and distinct combined
  034/035 selection.
- CONDITIONAL-PROTOCOL01: six explanation, source-preserving fix, actual
  two-root jobs1/4 ordered parity, no heuristic fallback and suppression controls.
- CONDITIONAL-RUNTIME03: two actual checked SDK/private-compiler executions.
  Selecting initializers preserve safe results/order; effectful defaults,
  changing snapshots, first-declarator ordering, temporary cleanup and mixed
  ULongInt/Double joins demonstrate real counterexamples. POD and USTRING joins
  also execute successfully.
- INFERRED-PRODUCER01: twelve off/full/bindings comparisons across Win64/Win32/
  Linux GCC and Win64 GAS64, one actual serial module reset, and three composite
  full-model/code-generation comparisons. Nonhost comparisons are not native
  execution claims.
- CONDITIONAL-LINT02: installed strict source-only lint of all16 private BASIC
  product, harness, fixture and compiler inputs, with zero findings.
- CONDITIONAL-ADOPTION01: four nonmutating patch-context checks.

If FBL-DECL-034 is already adopted, use `conditional-own.patch`. Otherwise use
`conditional-combined.patch`, which includes its frozen prerequisite.
`conditional-prerequisite.patch` records that baseline separately. The private
combined catalogue has698 unique IDs; this packet contributes one new upstream
candidate. Adopt `inferred-compiler/inferred-initializers.patch` in fbc. All four
contexts pass `git apply --check`; shared sources remain unchanged. Reconcile
rule IDs/catalogue counts with later owner batches and rerun the focused gates
on the eventual combined pair before inventory credit.

CHARACTER and all earlier READY packets are frozen. Official inventory remains
385 mapped, 310 deferred, 276 partial, 2131 not applicable, 586 open of3102;
installed catalogue696. No heuristic-backed ID conversion, broad unrelated
test or installed-tool replacement is claimed.

CONDITIONAL-STORAGE01 and CONDITIONAL-READY01 record terminal cleanup, retained
hashes and read-only sealing. One consumer and one producer image remain.
Owned generated C/ASM/objects and Python caches are removed; source, minimal
adoption patches, qualified models and receipts remain.

<!-- end of UPSTREAM-CONDITIONAL-INIT-HANDOFF.md -->
