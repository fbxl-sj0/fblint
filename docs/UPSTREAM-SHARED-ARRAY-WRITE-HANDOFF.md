# Shared-state array operations: private integration handoff

Owner: `01a11122-c112-7b00-9ebe-3a57f9e92562`. Private packet:
`C:\fblint\build\shared-array-write-work`. This extends explicit-only
`FBL-DATA-014` above shared-state READY `2B71E7C3`; it adds no rule ID,
default, official inventory credit or installed product.

The private consumer is `9D798C05939BF4C9ECCBF3448F41B898F8CF36493EBB0314C8C75562C21D12C9`.
The private producer is `B4BE0618643D151867D30A411C7D9C08AC4C9CD9C2325027C8098A33B1B5A1ED`.
Use `ARRAY-WRITE-READY01.json` for the final receipt and input pins.

## Result and ownership boundary

The policy now consumes actual `REDIM`, `REDIM PRESERVE` and `ERASE` targets.
It reports the first write for each source procedure and module-private global.
The same global can own a direct array, an array field, or a record-array element
whose field is resized or cleared. Fixed and dynamic record-array elements,
permanent record aliases, `WITH`, comma-separated targets and macro invocations
are covered. The existing public/EXTERN/COMMON/EXPORT/linker-alias exclusion
continues to apply.

The immediate dynamic-array receiver belongs to the operation being evaluated.
A saved reference can instead predate a `REDIM`, so the older lifetime guard
remains in alias resolution. Pointer variables, pointer fields, arrays of
pointers and references to pointers supply pointee addresses; changing those
pointees does not establish a write to their shared pointer slots. General
pointer analysis and interprocedural effects remain outside this policy.

## Compiler contract

The new additive capability is `native-array-operation-targets`. It requires
full facts and macro provenance, just as the existing variable-only mutation
journal does. The old capability and every old mutation record remain intact.

Each selected array has a `K symbol <array> native-array-operation:<ordinal>`
property containing eight tab-separated fields:

1. Contract version `1`.
2. Operation `erase`, `redim` or `redim-preserve`.
3. Original statement identity.
4. Original source-context identity.
5. Original receiver snapshot identity, or `0`.
6. Place `variable`, `field` or `indirect`.
7. Macro invocation identity, or `0`.
8. Expanded-token flag, `0` or `1`.

The ordinal is module-local and contiguous. A separately emitted
`native-array-operation-count:<module>` property closes coverage. Each property
has an exact `H` relation, its physical `LOC` where available, and an `MR` origin
when generated. A field relation points to the original native `N` receiver
snapshot, whose independent `array-storage-root`, root owner and statement
must agree. Direct variables additionally close against the older counted
mutation journal and its source-binding proof. Indirect places never claim
shared ownership. Collection completes before publication, so missing or
contradictory inputs refuse atomically.

Field `REDIM` previously bypassed the identifier branch that captured
`semantic_site`. The parser now captures the receiver's original lexer location
before parsing that expression. This preserves physical and macro report sites.
No expression is evaluated again and no runtime operation is rewritten.

## Adoption and qualification

`array-operation-consumer-adoption.patch` changes two consumer files above the
sealed parent: the shared-state collector and the new array-operation reader.
It changes no registry or catalogue. `array-operation-compiler-adoption.patch`
changes three compiler units: semantic model capability publication, the array
observer, and the field `REDIM` location capture. The compiler patch has separate
retained current-source preimages and postimages. Both patches replay exactly;
neither has been applied to shared source by this worker.

The producer reuses the sealed procedure-input producer's native object graph,
replacing only those three units. It retains the exact parent AST and diagnostic
headers because the live headers have since changed. The inherited private
producer boundary documented in `UPSTREAM-ASSERTION-REPLAY-HANDOFF.md` still
applies. These facts do not qualify the evolving shared compiler or C backend.

The consumer retains the parent's exact string-length module from
`RETAINED-PARENT01.json` after detecting a concurrent shared edit. That retained
module is unchanged from the reserved input cut and is absent from the adoption
patch. Preserve the peer's live string-length work during composition.

The focused qualification consists of four target/format checks, eighteen
baseline/damaged-fact/source-integrity checks, eight policy workflows, one
parent-policy comparison, one native execution with ten observations, seven
compiler/compatibility checks and two exact patch replays. The four models use
Win64 native text, Win64 stable-v1 binary, Win32 stable-v1 text and Linux native
text, each with twelve exact sites. Compiler checks compare generated C and
diagnostics with the old producer, verify observer-off neutrality, accept the
new models on the old consumer and refuse the old producer on the new policy.
Installed strict source lint is separately recorded in `ARRAY-WRITE-LINT01.json`.
It checked nineteen BASIC files with zero errors and four inherited warnings
in the unchanged main program: its long help line and sensitive-pattern strings.
Neither changed rule module nor changed compiler unit has a lint finding.

An initial assembly-file build failed with little C: space available. The
streamed build keeps `-exx`, uses the SDK's native GCC flags and passes assembly
directly to the assembler. It explicitly identifies the main module, then links
the resulting object through the SDK. Small failed-build receipts remain;
superseded generated C/object intermediates are removed before sealing.

Dedicated integration owns combined composition, source acceptance, installation
and original-row credit. This packet grants none of those outcomes.

<!-- end of UPSTREAM-SHARED-ARRAY-WRITE-HANDOFF.md -->
