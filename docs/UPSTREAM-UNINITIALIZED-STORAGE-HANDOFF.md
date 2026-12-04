# Uninitialized storage flow: integration handoff

The existing analyzer rule `FBL-INIT-001` now has a private, qualified
storage-place supplement for the applicable parts of these clang Static
Analyzer checks:

- `clang-analyzer-core.UndefinedBinaryOperatorResult`
- `clang-analyzer-core.uninitialized.ArraySubscript`
- `clang-analyzer-core.uninitialized.Assign`
- `clang-analyzer-core.uninitialized.Branch`
- `clang-analyzer-core.uninitialized.NewArraySize`
- `clang-analyzer-core.uninitialized.UndefReturn`

This packet is ready for dedicated integration. It does not claim application,
installation or inventory credit. The six official inventory rows remain
partial until the integration owner applies the bounded changes, rebuilds the
combined tool and updates the generated inventory.

## What is implemented

The supplement identifies storage by compiler symbol and validated byte range.
It never reconstructs a field, element or alias from source spelling.

Supported record storage is an explicit `Any` local of a finalized source UDT
with no union layout, base type, bit field, constructor, destructor, assignment
operator or virtual table. Scalar leaves may be nested through other accepted
records. The compiler's declared-field order, field offsets and sizes are
validated before any leaf is tracked.

Supported arrays are explicit `Any` fixed local arrays of intrinsic scalar or
pointer elements. The compiler's flattened element count and byte offsets are
authoritative. One array is bounded to 256 elements and one model to 4096
storage targets. Constant subscripts identify one element. A symbolic subscript
read joins every possible element; a symbolic write cannot definitely initialize
any one element.

A direct source `ByRef` local initializer may bind to one exact scalar, field or
fixed-array element. The alias retains that compiler-proven target through
deref reads and writes. The original scalar engine excludes an exactly aliased
root so it cannot misread the alias initializer as a value read or miss a later
write through the alias. Unknown, conflicting and opaque aliases remain
unclaimed.

The existing compiler CFG, evaluation-order graph, conditional edges, no-return
facts and bounded convergence are reused. Reads report only while an
uninitialized path remains. Exact writes initialize the matching byte range.
Unknown address or mutable call escapes become a distinct opaque state rather
than an invented read or write. A compiler-selected direct Const input is a
read. Missing read links reduce coverage; a missing write, read-write or escape
link rejects every candidate root it could invalidate.

The diagnostic ID, category and message are unchanged:

`compiler control flow reaches this read of an explicit Any local before any definite write.`

No new public rule, catalogue row or configuration key is required.

## Deliberate boundaries

This packet does not claim dynamic arrays, unions, bit fields, field arrays,
records with lifecycle methods, arrays larger than the bounded limit,
alias-to-alias initialization, pointer-pointee initialization or opaque callee
effects. Mutable calls make the affected place opaque unless another existing
provider has a compiler-proven call effect. `FBL-INIT-002`, `FBL-INIT-003`, the
call-message modules and unrelated initialization policies are unchanged.

These exclusions avoid false positives. They should remain explicit in the
inventory rationale after integration.

## Upstream reference

The official LLVM source was read at commit
`5f4b94d324ce95d2f1ba1c570fa55d6c2d5657fe`. The retained files under
`build/uninitialized-storage-work/original-llvm` include all six checker
implementations, `Checkers.td` and `LICENSE.TXT`. Their hashes are pinned in
`UNINITIALIZED-STORAGE-READY01.json`.

The upstream checks establish the sink contexts. The FreeBASIC implementation
uses compiler-proven storage identity and native control flow rather than
attempting to reproduce Clang's C/C++ region model.

## Qualified evidence

The final private consumer is
`build/uninitialized-storage-work/candidate/fb_linter-uninitialized-storage.exe`
with SHA256
`413A73CB997AFE9B32A8DB2A1F4CC1E8AC97DD2E891BDB319ED6ECBF801EFFF3`.

The existing semantic producer is reused unchanged:

`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`

SHA256
`A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`.

No compiler, runtime or independent reader source changed. The installed linter
was not replaced. The final installed source-lint image was
`EAB6F8C58A064644AEE6F3894F379B992547EF4757483C7603720F3608C3F100`.

Sixteen focused controls pass:

- one private consumer build;
- eight exact-site cases: storage, all six upstream contexts, direct-call
  controls and the original scalar regression, each in combined and analyzer
  engine modes;
- one retained text schema-27 transport with nine exact storage findings;
- four fail-closed mutations: contradictory assignment capability, array
  capability and record layout packets reject atomically, while one valid
  not-loaded procedure suppresses only its two findings;
- two installed strict source-lint groups covering seven unique FreeBASIC files
  with zero errors, warnings or informational findings.

The combined/analyzer matrix reports 34 exact sites in each engine: nine storage
sites, six upstream-context sites, one selected direct-call site and the
unchanged 18-site scalar fixture. The retained text packet reports the same nine
storage sites as the compiler's normal binary packet. Every run accepts one
schema-27 model with zero operational errors.

## Bounded adoption

Do not copy the staged `fb_linter.bas` or `fb_linter_check_dispatch.bi` over the
live tree. They were captured before concurrent integration work. Apply only
these operations to the integration owner's current sources:

1. Copy
   `build/uninitialized-storage-work/candidate/src/fb_linter_uninitialized_storage_rules.bi`
   to `src/fb_linter_uninitialized_storage_rules.bi`. The required hash is
   `EDB4D02BB1AC418734F6ABDF878C32A928F32835C6FD880BE1B4DD341E15896B`.
2. Apply the focused alias-exclusion hunk from the staged
   `fb_linter_definite_initialization_rules.bi`. Its qualified source preimage
   is the current shared hash
   `6A6B6F566599DBEFAC79A7B687F4EA53D7798489A654F44BEF4A3EEEF1CB1ECA`;
   the staged result is
   `6DBE6FDB59FBADD94742FF515EBE6165DF8214B27189F9232A6CE2B95D413FB6`.
3. Include the new module immediately after
   `fb_linter_definite_initialization_rules.bi` in `fb_linter.bas`.
4. Dispatch `RunUninitializedStorageChecks` immediately after
   `RunDefiniteInitializationChecks` with `FBLINT_ENGINE_ANALYZE`.
5. Keep existing `FBL-INIT-001` catalogue and engine ownership. Update only the
   six reserved inventory rationales after combined acceptance.

At sealing time, the live main and dispatch hashes were respectively
`AEA4963EE551E4A3834C9D5AD7AFB661AFD0722B69242A9A532044519B98E129`
and `59E21E603A469C09F5AFB5334737EFD5EDC3C66798502359E0EFB043471F6196`.
They contain concurrent integration work and are anchors, not replacement
payloads.

Dedicated integration owns patch application, combined acceptance, build and
installation, and official inventory credit. The global upstream audit remains
open. No unrelated broad suite was run by this worker.

<!-- end of UPSTREAM-UNINITIALIZED-STORAGE-HANDOFF.md -->
