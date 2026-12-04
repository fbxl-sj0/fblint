<!-- Project: fb-linter semantic rule implementation
File: UPSTREAM-SPURIOUS-WAKEUP-HANDOFF.md
Purpose: Hand compiler-backed condition-wait analysis to the dedicated integrator.
Responsibilities: Exact behavior, producer requirements, focused proof and adoption hooks.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Spurious wakeups, 2026-10-15

Ready private implementation of clang-tidy
`bugprone-spuriously-wake-up-functions` and its `cert-con36-c` /
`cert-con54-cpp` aliases, proposed explicit-only warning `FBL-THREAD-003`.
Shared source/compiler/catalogue/version/inventory and combined/installed
qualification remain with the dedicated integration task.

The [original implementation](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/bugprone/SpuriouslyWakeUpFunctionsCheck.cpp)
was downloaded into the private work directory with its license header intact.
The [documentation](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/spuriously-wake-up-functions.html)
describes predicate loops, but the C matcher only selects C11 waits under IF
and exempts particular surrounding-loop syntax. The FreeBASIC policy covers
all selected wait occurrences and uses actual retry cycles and original
condition inputs. It does not copy the C++ std-template name matcher.

## Selected waits and retry evidence

The consumer recognizes compiler-runtime `fb_CondWait` and body-free external
C `cnd_wait`, `cnd_timedwait`, `pthread_cond_wait`, `pthread_cond_timedwait` and
`pthread_cond_clockwait`, with exact selected call kind and ABI shape. Runtime
origin prevents a source alias from impersonating the intrinsic. Imported
functions require a signed four-byte C-int result, the expected pointer/int
formals, no hidden receiver and the ordinary C calling convention. Local
same-alias bodies, wrong signatures and indirect calls remain quiet. Imported
C11/POSIX contracts also apply when their libraries are provided on Windows.

The shared accepted control-flow index resolves labels, cases, exits and
no-return calls. A bounded iterative strongly connected-component pass finds
real recurrence. Merely enclosing a wait in WHILE followed by an unconditional
EXIT does not establish a retry. An unconditional DO, constant WHILE or plain
counted FOR does not establish an application predicate either.

A runtime application condition on a cycle exit establishes a recurring
predicate shape. This includes pre/post-tested loops, explicit conditional
EXIT and resolved GOTO retry loops. A conditional source arm inside a cycle
can also guard its own wait, even when both branches remain in the cycle.
Conditions use original compiler IF/loop expression receipts, not native
operator spelling or a second source parser.

Error/status-only conditions on private scalar locals are excluded. Source
assignment facts propagate pure wait-result copies and arithmetic through a
bounded fixed point. Fields, shared/static/reference/parameter storage and
locals exposed by an address or ByRef argument cannot acquire a pure-status
label: their updates are not confined to one independent local symbol.
Constants add no application input. A later independent assignment removes
the status label, including dependent copies, so a reused variable can hold
application data again. Other storage and calls are application inputs.

This recognizes a rechecked predicate shape. It does not prove the predicate's
logical suitability, which state the mutex protects, mutex ownership, purity
of arbitrary queries or interprocedural wrapper contracts. The advisory asks
for review and provides no automatic rewrite. Unreachable native waits do
not publish findings. Opaque control flow in a selected wait's phase refuses
the root atomically; an unrelated no-wait unit needs no control graph.

Source bindings identify written call tokens. Exact source-call macro
references identify macro invocations without choosing a call by position or
name. Includes and #LINE keep physical source ownership. Source freshness,
honored suppressions and pending publication use the common machinery.

## Producer and private inputs

Directory: `C:\fblint\build\spurious-wakeup-work`.

- `fb_linter_spurious_graph.bi`: successor projection and iterative components.
- `fb_linter_spurious_wakeup.bi`: wait contracts, status flow, predicates and sites.
- `spurious_wakeup.bas`:13 independently marked findings plus guarded and
  identity/value controls. `spurious_wakeup.fbcsem` / `.fbcdia` retain one real
  current full model from the pinned producer, independently accepted by the
  frozen model reader. Earlier exploratory models/C output were removed.
- `spurious_wakeup_storage_edges.bas`: six quiet contexts for distinct object
  instances, shared/static/caller storage and ByRef/pointer-refreshed locals.
- `build_spurious_candidate.py`: structured main/include/dispatch/explanation,
  retention and catalogue hooks. Do not copy generated routing snapshots over
  current shared sources.
- Three focused `qualify_spurious_*.py` controllers accept `--image`,
  `--compiler` and a fresh `--receipt` for combined and installed acceptance.

Primary producer is existing `bin/fbc-audit-types-combined.exe`, SHA-256
`85C5BED244A7FF8B72F15D2E8A816F620DD425AE8771EE0D8B6060517DE1DD29`.
It already exposes capability118, `source-call-macro-references`, plus the
original condition, assignment and control-flow facts. No compiler source
change or compiler rebuild was needed for this rule. Integration must retain
those existing facts in its combined compiler. Installed B73 cannot qualify
the complete wait policy because it lacks118; that boundary is tested.
Legacy full units with no wait can take the complete-native-inventory fast
path without needing unrelated newer facts. Bindings-only input cannot prove
the absence of native waits and is refused.

Private native image `fb_linter_spurious_wakeup_candidate.exe`, SHA-256
`C8E019B3FFE274056D84CB1514357FE6F207F0ACF2FE2641826B6126376C6732`,
was built O0/-exx/-mt with no diagnostics and zero shared/private build drift.
One fixed private image slot is retained. The controllers reuse the already
frozen1.17MB helper set under `build/posix-return-work/model-helpers`; no second
helper copy or source-tree clone was made. Preserve that shared frozen test
dependency until both handoffs are adopted.

## Final acceptance

All23 focused controls pass with unchanged pinned inputs:

- `SPURIOUS-WAKEUP-NATIVE02.json`: ten controls. Exactly13 sites, six quiet
  storage-edge contexts, exact jobs1/4 finding parity, binary transport,
  Windows/Linux, remapped and included
  physical sites, automatic live generation without `--require-semantic`,
  unrelated no-wait assembly and an empty unit.
- `SPURIOUS-WAKEUP-CONTRACTS02.json`: ten controls. Healthy raw-wire rewriting
  preserves the model and13 sites. Missing IF input, loop input, flow edge,
  result type and exact macro call reference refuse with zero partial findings.
  Bindings-only, legacy wait capability and opaque wait-phase boundaries
  refuse. A legacy no-wait full unit remains accepted and quiet.
- `SPURIOUS-WAKEUP-POLICY02.json`: three controls. Unhonored suppressions retain
  all13 sites; honored builtin and nested-macro lines reduce the exact set
  to11. Selecting another rule yields no new-policy findings. These use live
  generation with neither a bundle nor `--require-semantic`.
- `SPURIOUS-WAKEUP-SOURCE-LINT02.json`: four authored files, static source
  review with zero findings.

The initial baseline13-site check passed before the no-wait fast-path
optimization. Storage-edge review then exposed three false positives in the
earlier3E5847B7 image: field identity conflation, shared storage and a local
refreshed through ByRef. The finalC8E019B3 image restricts pure-status labels
to unexposed automatic scalar locals and fixes all three. All final receipts
above use C8E019B3. Subjects were not executed, and no unrelated broad tests
were repeated.

## Integration gates

Adopt both authored includes, both fixtures and focused controllers. Apply the
structured hooks from `spurious-candidate-build.json` to the current main,
contract retention and generated catalogue. Include the consumer after the
existing assertion/helpers surface and dispatch through
`FblintRunContextRule(RunSpuriousWakeupChecks, FilePath)`.

Run the focused controllers against the actual combined candidate and the
installed tool/compiler pair. Preserve compiler118 macro references and the
common graph/condition validators. Only then update the three upstream rows
and durable generator override. This worker claims zero installed inventory
closures and no whole-source or capacity qualification.

`SPURIOUS-WAKEUP-READY01.json` supplies complete current pins. Accepted private
inputs are frozen for adoption; there is no shared-source hold.

<!-- end of UPSTREAM-SPURIOUS-WAKEUP-HANDOFF.md -->
