# Compiler-owned branch bodies: integration handoff

Existing lint FBL-BOOL-009 now compares nested compiler-owned bodies instead
of stopping at direct call/assignment sequences. This is a qualified coverage
batch for clang-tidy bugprone-branch-clone and Clippy if_same_then_else. Both
upstream rows remain partial: the accepted WITH-body counterexample described
below is still missed. No inventory credit or global completion is claimed.
Dedicated integration owns application, combined acceptance and installation.

The original LLVM and Clippy checker implementations, tests and documentation
are retained with their exact pinned revisions in upstream-sources.json, plus
their licences. The former branch-clone READY packet is preserved unchanged.

Accepted IF/ELSEIF/ELSE membership, SELECT clauses, original conditions and
native pre-load trees establish complete ordered bodies. Nested IF, SELECT,
WHILE, DO, FOR and SCOPE structures retain their original predicates, case
alternatives, bounds, selected steps, native operations and targets. IF chains
compare repeated bodies; SELECT compares adjacent arms, preserving natural
case order. IIf alternatives and a stable first repeated inner IF are covered.
Unevaluated IIf inside SizeOf remains quiet.

Local declarations acquire explicit lexical roles only after compiler-owned
declaration/type/cleanup validation. Role paths distinguish shadowed storage;
external, shared, static and reference storage retain canonical identity.
Fixed and dynamic arrays keep their dimension records and selected descriptor
correspondence. Duplicate array observations are idempotent and empty runtime
extents are valid. Descriptor initialization, resize calls and accesses retain
actual selected native operands. Unknown native trees remain quiet. The rule
does not infer bindings or types from identifier text or source punctuation.

The native index is specific to structural comparison. It preserves pre-load
ownership without importing escape-analysis assumptions about variadic RTL
formals. Selected argument modes, converted values and defaults remain part
of each native key. Missing required inputs refuse atomically. Work, scratch
memory and key sizes are bounded. Iterative merging restores source order.
Independent IF-arm LOC markers retain the later inline ELSE coordinate even
when both arms share one ST record. No automatic control-flow edit is offered.

Qualified identities:

- Consumer: `4FD6C6EEEF48C81DD4E6277A6C89A56E17290CD64E7EDEAE63E135EA97FDC0ED`.
- Reused semantic producer: `A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`.
- Four-unit adoption patch: `E4081BEF8D7912E2FEBF7C941977FAEAC4D00508A5D197E5543632EE33A41199`.

All 40 focused controls and four adoption checks pass on that consumer:
15 native target cases, 11 model/capability/staleness controls, 11 public CLI
controls, the legacy regression, the private build and strict source lint.
Five new fixtures have 17 authored sites on Win64, Win32 and Linux semantic
targets. The legacy fixture retains all nine earlier sites and gains four
reviewed declaration/EXIT/nested/colon sites, for 13 exact ordered findings.
Binary and live compiler transport, jobs1/4, lint/analyzer ownership, no-semantic
mode, non-writing fix, suppression, physical include and #LINE attribution,
and UTF-8 BOM behavior pass. Ten affected BASIC files lint at 0/0/0.
No unrelated broad suite or native Linux runtime qualification was run.

Apply branch-clone-adoption.patch to the captured/current consumer source.
Captured check/application, current shared-source check and registry guard
all pass. Main changes only its include graph; the existing provider remains
the dispatcher and source-site helper. Six AST constants used by the existing
shared comparer are retained. The registry remains 359 providers and 807 public
IDs; FBL-BOOL-009 remains lint-owned. No compiler or reader change/rebuild was
needed for this batch. Shared implementation inputs and installed images were
not modified. Integration owns source-version/cache acceptance on its combined
tool and the final inventory rationale.

Remaining required work: with_probe.bas contains identical WITH receivers and
bodies, expected at 19:5. BRANCH-CLONE-WITH-GAP01.json records an accepted fresh
model, zero findings and no operational error against this exact consumer.
The current parser preserves temporary-destructor provenance for WITH, but
does not export the original receiver role, selected WITH base/reference and
promoted receiver-temporary correspondence. Do not infer those roles from a
single nearby E row, source text, generated names or TEMP flags: the parser
deliberately clears TEMP when extending receiver lifetimes. The medium worker
retains this reservation for compiler facts and the remaining semantic consumer.
The two upstream dispositions must remain partial until that work and combined
acceptance are complete. The intentional gap receipt is excluded from the
passing receipt list and remains evidence in the bounded manifest.

BRANCH-CLONE-BODIES-READY01.json pins this immutable batch. The source graph
was frozen from 647 shared inputs before private changes; later integration
edits to shared files do not change the compiled private graph. One private
consumer is retained and the installed producer is reused. Owned regenerable
C/ASM/object outputs are removed after terminal qualification. Peer reservations,
shared build inputs and earlier sealed READY packets remain preserved.

<!-- end of UPSTREAM-BRANCH-CLONE-BODIES-HANDOFF.md -->
