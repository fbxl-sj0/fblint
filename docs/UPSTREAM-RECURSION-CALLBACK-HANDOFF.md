<!-- Project: fb-linter semantic recursion
File: UPSTREAM-RECURSION-CALLBACK-HANDOFF.md
Purpose: Describe the private continuation after shared integration ownership transfer.
Responsibilities: Exact callback contract, bounded ownership and current acceptance evidence.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Recursion continuation, 2026-10-15

The user assigned this worker to finish recursion, then return to medium rules.
The dedicated integration task owns all shared compiler/reader/main/catalogue
inputs and promotion. This continuation changes only
`C:\fblint\build\recursion-owner-work`, private images and focused evidence.

## Rule boundary from the original implementation

The upstream [NoRecursionCheck.cpp](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/misc/NoRecursionCheck.cpp)
builds one translation-unit graph and diagnoses every source function in a
cyclic strongly connected component. Its
[CallGraph.cpp](https://github.com/llvm/llvm-project/blob/main/clang/lib/Analysis/CallGraph.cpp)
uses selected direct callees, constructors, NEW operators, instantiated default
arguments and field initializers. Arbitrary procedure-pointer resolution and
joining separately compiled units are outside that implementation. This is
source inspection of upstream main on 2026-10-15, not a differential executable
test against clang-tidy. The FreeBASIC adaptation also includes actual cleanup
and synchronous array runtime callbacks.

Cross-root linker analysis is therefore a separate extension, rather than a
prerequisite for equivalence to this upstream rule. Keep module identities
separate and do not join procedures by their spelling or alias. An invocation
may contain several roots; each root retains its compilation-unit boundary.

## New compiler facts

Private compiler `bin/fbc-audit-recursion-callbacks.exe`, SHA-256
`409972BEB6C02B0381F15547B12826123CCD52ABDA5722A594A18C846C1DE0EA`,
is qualified by `RECURSION-CALLBACK-COMPILER01.json`. It recompiles only three
private replacement objects and reuses the qualified 185-object Make graph.
Shared source/object drift is zero. No RTL rebuild or tree copy was made.

Reviewable patch:
`build/recursion-owner-work/callback-compiler/runtime-array-callbacks.patch`.
It passes `git apply --check` against the current compiler. Do not apply it
while another common compiler integration is in progress. The three overlays
are `runtime/rtl.bas`, `tooling/semantic-nodes.bas` and
`tooling/semantic-model.bas`; no AST layout or code-generation change is made.

Proposed capability120 is `runtime-array-callback-inputs`, full-model only.
Every runtime CALL independently requires exactly these immutable properties:

```text
K node <call> runtime-array-callback-policy <policy>
K node <call> runtime-array-constructor <selected-procedure-or-zero>
K node <call> runtime-array-destructor <selected-procedure-or-zero>
```

Policies are `none`, `clear`, `erase`, `destruct`, `redim`, `preserve` and
`redim-to`. The runtime module compares cached intrinsic symbol pointers;
it never creates a symbol or recognizes an intrinsic from text. The exporter
finds actual ARGs by their selected formal symbols, then reads only null or
an exact, unadjusted procedure address. It validates callback coverage before
publication. Every runtime node is an independent closure anchor, including
unrelated intrinsics with policy `none`; reduced models omit all three fields.

The private independent validator is `runtime_array_callbacks.py`. The native
consumer is `fb_linter_recursion_runtime_callbacks.bi`. Both check canonical
signed32 targets, exact procedure kind/formal/argument agreement, full node
coverage, same-module ownership, immutable keys and capability availability.
The native reader additionally rejects unknown keys under the family prefix.
The common reader has not yet adopted this family.

## Consumer continuation

The graph preserves compiler-generated procedure vertices so field setup,
copies and cleanup can connect written routines. Generated procedures never
become diagnostic publication sites. Written constructors/destructors use
their accepted physical ABI header; names come from the selected owning type.

The lowered collector adds exact direct/static-virtual CALL edges by AST root
owner and selected target. REDIM uses the complete construction observation
when the runtime allocator owns the constructor invocation. Array callbacks
are added only after complete contract validation. For ERASE, exact
descriptor-to-array relations and compiler storage attributes suppress the
constructor edge for known dynamic storage. A BYDESC formal can still refer
to fixed storage, so its constructor callback remains conditional. Merely
passing a procedure address to an ordinary user routine creates no call edge.

The latest site repair follows a macro-generated statement's exact opening MR
and bounded MI ancestry if it has no physical opening LOC. It does not infer
sites from neighboring statements, logical filenames or source spelling.

## Evidence and remaining batch gates

`RECURSION-CALLBACK-PRODUCER06.json` is the current producer matrix, including
GCC/Clang/LLVM, text/binary, full/off emitted-output parity, reduced modes and
two modules. Earlier producer01 contained six passing backend controls but
an incomplete fixture-coverage assertion; producer02-04 exposed controller
option/reader-mode mistakes. Producer05 accepted the corrected reduced-mode
checks. Use06 for final current-validator acceptance.

`RECURSION-IMPLICIT-NATIVE03.json` accepted16 exact written procedures, jobs1/4,
including constructors/destructors, copy, generated field setup, iterators,
REDIM and ERASE, with a quiet known-dynamic ERASE negative control.
`RECURSION-CALLBACK-CONTRACTS01.json` passed a healthy raw-wire roundtrip,
11 isolated malformed controls and a legacy capability refusal, each atomically.
The extended fixture now also tests generated dynamic-field destruction and
an unknown BYDESC descriptor that may be fixed, for20 expected written sites.
Those extensions and the macro-site repair still need the successor native gate.

The earlier private image `fb_linter_recursion_implicit_candidate.exe8244136A`
is pinned by another session's Midisoft scan PID9624/parent15780, started15:07
local. Preserve it through
`build/midisoft-semantic-recursion-implicit-20261015/run.json` and final hashes.
A replacement attempt failed safely at linking because Windows held that image.
The fixed successor slot is `fb_linter_recursion_callbacks_candidate.exe`;
leave that slot and this private lane stable until its focused tests finish.

## Completed private handoff

`RECURSION-CALLBACK-READY01.json` now records `ReadyForCombinedIntegration=true`
and pins all authored inputs. The successor native image is SHA-256
`06519486D0E6CE73E4A7E7DBCE86E553FDA5C9BC450FC6DDB57441E3CE578201`.
`build/recursion-owner-work/implicit-candidate-build.json` reports a clean
O0/-exx/-mt build, no backend diagnostics and zero shared/private input drift.

`RECURSION-IMPLICIT-NATIVE05.json` passes all eight20-site controls: text,
binary, macro and remapped macro at jobs1/4, exact output parity per variant,
quiet known-dynamic negative and exact physical macro invocation sites.
It covers the generated dynamic-field cleanup and conditional BYDESC cases.
The independent validator now enumerates actual M records rather than an
empty zero capability bucket created by another validator's defaultdict query.
The exact older producer06 validator is preserved as the small
`callback-producer06-validator.py` snapshot; no compiler change was needed.

`RECURSION-CALLBACK-CONTRACTS02.json` passes13 current-image controls: one
healthy raw-wire roundtrip,11 isolated malformed contracts and one legacy
capability refusal. Every refusal has one operational error and zero findings.
`RECURSION-ROOT-BOUNDARY01.json` passes included-header publication and both
orders of separate compiler units. `RECURSION-VIRTUAL-NATIVE01.json` verifies
the current selected virtual-call targets and excludes the acyclic method.
`RECURSION-IMPLICIT-REGRESSION02.json` passes the remaining six macro controls
on06519486. The first ten physical/default/erased/field/empty controls passed
on8244136A before the macro-site-only repair in regression01. No graph algorithm
changed: the graph core differs from its original qualified source only by
the Generated data flag, as checked by the ready-handoff reducer.

The ten-file final static source review is recorded in
`RECURSION-CALLBACK-SOURCE-LINT01.json`. This is source review, not whole-source
semantic/capacity acceptance. No broad scan was launched by this worker.

Integration steps: adopt the five current recursion modules from owner-work;
include the memory collector after static-construction inputs are available;
dispatch `RunRecursionSourceMemoryChecks` as an explicit-only context rule;
enable CF-013 contract retention; register/explain CF-013 and regenerate the
current catalogue. Do not copy the older private main/catalogue/semantic
snapshots over shared sources. Adopt the three-unit compiler patch and the
strict independent callback validator through the common owner. Ensure the
native common reader also treats runtime-array properties as immutable;
the consumer currently enforces that complete contract locally. Then qualify
the actual combined source, promote safely, run installed controls and only
then update the upstream inventory and durable generator override.

Suggested explanation: compiler-selected direct and static-virtual calls,
construction/copy, cleanup, iterators and synchronous array callbacks form a
cycle within a compilation unit. Generated bodies participate without becoming
diagnostic sites. Every written procedure in a cyclic component is reported
at its original definition header with a deterministic example. An unresolved
procedure-pointer value creates no direct edge. There is no automatic rewrite.

The recursion implementation lane is complete for this compilation-unit
contract and ready for the dedicated integrator's combined acceptance. No
recursion inventory credit or installed-tool change has occurred. This worker
will now resume medium-difficulty implementations, as directed by the user.

<!-- end of UPSTREAM-RECURSION-CALLBACK-HANDOFF.md -->
