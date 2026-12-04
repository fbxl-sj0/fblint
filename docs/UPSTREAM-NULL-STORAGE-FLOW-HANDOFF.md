# Null pointer storage and call flow: integration handoff

The existing analyzer rules `FBL-PTR-001`, `FBL-PTR-002` and `FBL-PTR-035`
now have a private, qualified supplement for the FreeBASIC-applicable storage
and call-flow portions of:

- `clang-analyzer-core.NullDereference`
- `clang-analyzer-core.NullPointerArithm`

This packet is ready for dedicated integration. It does not claim application,
installation or inventory credit. The two official inventory rows remain
partial until the integration owner applies the bounded changes, rebuilds the
combined tool and updates the generated inventory.

## What is implemented

The supplement identifies pointer storage by compiler symbol and validated byte
range. It does not reconstruct fields, elements or aliases from source text.

Supported record storage is an explicit local of a finalized source UDT with no
union layout, base type, bit field, constructor, destructor, assignment
operator or virtual table. Pointer leaves may be nested through other accepted
records. The compiler's declared-field order, field offsets and sizes are
validated before a leaf is tracked.

Supported arrays are explicit fixed local arrays of pointer elements. The
compiler's flattened element count and byte offsets are authoritative. One
array is bounded to 256 elements and one model to 4096 tracked storage targets.
A constant subscript identifies one element. A symbolic read joins every
possible element. A symbolic write joins into each possible element and never
becomes a definite replacement of one element.

A direct source `ByRef` local initializer may bind to one exact scalar, record
field or fixed-array element. The alias retains that compiler-proven target for
reads, writes, guards, dereferences and arithmetic. Alias chains, ambiguous
targets and pointer-pointee aliases remain unclaimed.

The existing compiler CFG, evaluation order, conditional edges and no-return
facts are reused. Pointer state distinguishes definite null, definite non-null,
nullable raw allocation, legitimate unknown input and opaque mutation. Opaque
mutation is not treated as a possible null value. It suppresses proof until an
exact later write establishes a new state.

Bounded function-result summaries cover exact null constants, addresses,
same-formal pass-through, same-type IIf arms and multiple return statements.
Arms and returns join safely. A result that cannot be classified becomes
opaque at its caller.

Bounded direct-call summaries cover one compiler-proven pointer `ByRef` formal.
The callee effect is accepted only when every exit has one definite null,
non-null or nullable-allocation state. Conditional, indirect, unresolved and
contradictory effects stay opaque. Calls require available compiler linkage,
source-call binding, selected-argument and result-input capabilities before any
call-flow finding can be published.

The diagnostics remain unchanged:

- `FBL-PTR-001`: `compiler control flow permits a null local pointer value at this dereference.`
- `FBL-PTR-002`: `compiler control flow permits a null raw allocation result at this dereference.`
- `FBL-PTR-035`: `compiler control flow permits pointer arithmetic with a null local base and a nonzero or unknown offset; no valid array element can be addressed.`

Strict mode retains the existing `FBL800` companion for `FBL-PTR-002`. No new
public rule, catalogue row or configuration key is required.

## Deliberate boundaries

This packet does not claim dynamic arrays, unions, bit fields, field arrays,
records with lifecycle methods, arrays larger than the bounded limit,
alias-to-alias initialization, pointer-pointee aliases, indirect calls,
arbitrary external effects or cross-unit summaries. Unknown mutable calls make
the affected place opaque. FreeBASIC pointer-pointer subtraction remains
outside `FBL-PTR-035` because the compiler lowers it to integer address
arithmetic rather than pointer-base arithmetic.

These exclusions prevent false positives. They should remain explicit in the
inventory rationale after integration.

## Upstream contract

The authoritative Clang checker documentation was read on 2026-10-23:

- https://clang.llvm.org/docs/analyzer/checkers.html#core-nulldereference
- https://clang.llvm.org/docs/analyzer/checkers.html#core-nullpointerarithm

The upstream contract reports dereference of null pointers and null-base
pointer arithmetic with a nonzero or unknown offset. The FreeBASIC adaptation
uses compiler-proven native storage and call identities. It retains
`FBL-PTR-002` for FreeBASIC raw allocation results because allocation failure is
a distinct nullable state in this linter.

No LLVM checkout was required. The existing semantic packet already contained
all storage, layout, expression, CFG, call-target, formal and result facts used
by the implementation.

## Qualified evidence

The final private consumer is:

`build/null-storage-flow-work/candidate/fb_linter-null-storage.exe`

SHA256:

`4A04B51836C41ADD08510A2270B7B3C957107AF283D89B22E3607DAAED979151`

The existing semantic producer is reused unchanged:

`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`

SHA256:

`A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`

No compiler, runtime or independent reader source changed. The installed
linter was not replaced. Its sealing-time SHA256 was
`891359F4113DA09F9A427E0B033909FD1F9A8F67B4D1BEE7D2E5E2BEE8BFA170`.

Eighteen final controls pass:

- one optimized private consumer build;
- five exact-site behavior cases: the storage fixture and the legacy scalar
  fixture in combined and analyzer modes, plus non-writing fix mode;
- one retained text schema-27 transport with 18 exact findings;
- seven fail-closed mutations: assignment, array and result capability
  contradictions reject the model atomically; unavailable linkage,
  source-call binding and selected-call inputs stop the analysis with no
  partial findings; one valid not-loaded caller phase suppresses only its five
  findings;
- two strict installed-linter source-only checks covering the new module and
  fixture with zero errors, warnings or informational findings;
- two PowerShell parser checks for the qualification controllers.

The combined and analyzer matrices each report 36 exact sites: 18 storage and
call-flow sites plus 18 sites in the original scalar fixture. The scalar total
contains three intentional completion findings beyond the former 15-site
oracle: fixed-array default-null arithmetic, a callee-proven `ByRef` null write
and a constant-null function result. Shared fixtures were not edited.

The retained text packet reports the same 18 storage and call-flow sites with
one accepted schema-27 model and zero operational errors. The fixture covers
nested record fields, fixed pointer arrays, symbolic array reads and writes,
direct field and element aliases, pointer arithmetic, exact guards, nullable
allocation, direct results, pass-through results, IIf and multiple-return
joins, definite and conditional `ByRef` effects, opaque calls and the dynamic
array boundary.

One full candidate-root semantic self-lint attempt was not repeated. The
semantic producer ran for fourteen minutes and returned `compiler-failed`
before producing a model. The private consumer compiled successfully at O0 and
O2, every behavior run accepted a fresh or retained semantic model, and both
changed FreeBASIC files pass strict source-only lint. This bounded environment
limit is not promoted to a whole-root semantic-lint pass.

The O2 compiler emitted inherited generated-C uninitialized-local warnings in
unrelated copied modules. None named
`fb_linter_null_storage_flow_rules.bi`. Dedicated integration owns evaluation
of those shared warnings on its current source graph.

## Bounded adoption

Do not copy the staged `fb_linter.bas` or
`fb_linter_check_dispatch.bi` over the live tree. They predate concurrent
integration work. Apply only these operations to the integration owner's
current sources:

1. Copy
   `build/null-storage-flow-work/candidate/src/fb_linter_null_storage_flow_rules.bi`
   to `src/fb_linter_null_storage_flow_rules.bi`. The required SHA256 is
   `3F52F88A7B59FA86BC6305716FEC2F047332673F52D7D36BAFF4F268A4B5BB2C`.
2. Include the new module immediately after
   `fb_linter_pointer_flow_rules.bi` in `fb_linter.bas`.
3. Dispatch `RunNullStorageFlowChecks` immediately after
   `RunPointerFlowChecks` with `FBLINT_ENGINE_ANALYZE`.
4. Keep the existing `FBL-PTR-001`, `FBL-PTR-002`, `FBL-PTR-035` and `FBL800`
   catalogue and engine ownership.
5. Update only the two existing partial inventory rationales after combined
   acceptance. Do not claim full coverage while the deliberate boundaries
   remain.

At sealing time, the live main, dispatch and original pointer-flow hashes were:

- `src/fb_linter.bas`: `FF5D7EC378508D5B30E2DF597E1E2E7EBE919A128E23548AED82B22BB7B51420`
- `src/fb_linter_check_dispatch.bi`: `59E21E603A469C09F5AFB5334737EFD5EDC3C66798502359E0EFB043471F6196`
- `src/fb_linter_pointer_flow_rules.bi`: `F7E5AB58E2C8682572176CB22E8AA2CC5396BB14F1FB2573DAB35F14493292F5`

They contain concurrent integration work and are anchors, not replacement
payloads.

Dedicated integration owns patch application, combined acceptance, build,
installation and official inventory credit. The global upstream audit remains
open. No unrelated broad suite was run by this worker.

<!-- end of UPSTREAM-NULL-STORAGE-FLOW-HANDOFF.md -->
