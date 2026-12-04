<!--
    Project: fb-linter upstream rule audit
    File: UPSTREAM-AUDIT-POINTER-SUBTRACTION-197.md
    Purpose: Record the proof boundary and private qualification of the
             FreeBASIC adaptation of clang-analyzer-security.PointerSub.
    Responsibilities: Source pins, language boundary, storage identity,
                      pointer flow, semantic requirements, limits and evidence.
    This file intentionally does NOT claim shared integration, installation,
    native Linux execution or C undefined-behavior semantics for FreeBASIC.
-->

# Pointer subtraction provenance, checkpoint .197

## Status

`FBL-PTR-042` is privately qualified on a warning-enabled O1 candidate. The
shared include, selector, dispatcher, explanation, version and installed
product remain outside this isolated checkpoint while other workers own
overlapping shared files. A concurrent catalog regeneration already retained
the rule identifier, but it did not integrate or enable this module. The
private candidate was not installed.

The inventory target remains `deferred`, not counted closed. The useful
FreeBASIC subset is implemented and tested, but shared product integration is
still pending and several deliberately opaque provenance classes remain quiet.

## Pinned upstream reference

The implementation was checked against llvm-project commit
`35a10827d093d5890948c9ac362ac546464a67bc`.

| Upstream file | Local pinned copy | SHA-256 |
| --- | --- | --- |
| `clang/lib/StaticAnalyzer/Checkers/PointerSubChecker.cpp` | `build/pointer_subtraction_work/upstream_PointerSubChecker.cpp` | `6417BF7A414433E79FA46179E901C367C55389C2BAF8F06E0E5A676D4AEE69B3` |
| `clang/test/Analysis/pointer-sub.c` | `build/pointer_subtraction_work/upstream_pointer-sub.c` | `6C65426AC5619753021FCB7DE5C5827C68BC2F954D7C134927FC160F42A44AA4` |
| `clang/test/Analysis/pointer-sub-notes.c` | `build/pointer_subtraction_work/upstream_pointer-sub-notes.c` | `01E33EC0A7177E55EC869507466B43212E2749A1282F37E572EEA773C0D88DE8` |

The upstream checker examines binary subtraction, ignores non-region and
symbolic operands, permits identical regions and element regions with a common
super-region, and reports distinct concrete regions. It associates the policy
with CWE-469 and can add declaration notes when both declarations are known.

## FreeBASIC language boundary

This rule does not import the C diagnostic that the operation is undefined.
FreeBASIC accepts subtraction of pointers with the same pointed-to type. In
`src/compiler/ast/nodes/ast-node-bop.bas`, lines 676 through 695, FBC converts
both pointers to the target `Integer` address type, subtracts them, and divides
the result by the pointed-to object length. The result is therefore an element
distance under FreeBASIC's pointer-arithmetic rules.

The diagnostic instead identifies an engineering error: an element distance
between independently allocated or declared storage objects has no stable
meaning for ordinary program logic. Its exact message is:

> compiler flow proves these pointers originate from different storage
> objects; their element distance is not meaningful.

Only a compiler-selected built-in subtraction whose two original operands are
pointers of exactly the same semantic type is eligible. Integer subtraction,
integer-erased addresses, overloaded operators, unevaluated expressions and
subtractions with missing original operands are excluded.

## Storage identity model

The rule assigns a positive identity only when compiler facts establish one
concrete source storage path. Base identities use canonical source-variable
symbols. Aggregate subobjects append canonical field symbols. All elements of
one array share its array-storage identity, while sibling fields, sibling
arrays and independently declared objects remain distinct.

A containing object and one of its subobjects are conservatively treated as
compatible. This keeps parent/subobject casts quiet rather than claiming the
finer C region distinction used by some upstream cases. Byte-address casts and
pointer-preserving arithmetic retain the original backing object only while
the compiler's original operand graph remains available.

External, ByRef, descriptor-backed, temporary, function-result and implicit
instance symbols do not become concrete origins. Heap allocations are also
left opaque because this checkpoint does not establish allocation-instance
identity. Similar source spelling is never used as provenance.

## Pointer flow

Each tracked local pointer carries one of four effective states:

| State | Meaning |
| --- | --- |
| Empty | No retained pointer origin has reached the local yet. |
| Exact positive identity | Every retained path names the same concrete storage object. |
| Multiple | Retained paths name different concrete objects. |
| Unknown | At least one retained path has opaque or invalidated provenance. |

Assignments propagate exact origins through groups, pointer-to-pointer casts,
pointer-preserving addition or subtraction and compiler-lowered `IIf`
expressions. Branches and loops use bounded control-flow joins. Two equal exact
origins remain exact; different exact origins become `Multiple`; `Unknown`
dominates a join. Neither `Multiple` nor `Unknown` can produce a finding.

Passing a tracked pointer through a writable ByRef argument invalidates its
origin after incoming argument evaluation. Unknown function results,
interprocedural aliases, integer round trips and escaped values likewise stay
quiet. This makes a finding a proof of disjoint storage rather than an
inference from incomplete data.

## Semantic contract and atomic publication

Every eligible subtraction requires:

- exact original `EX` binary operands and matching compiler types;
- a unique link from the source expression to its executed native node;
- a valid statement phase in complete compiler control flow;
- complete address-of or `VarPtr` operand and temporary receipts;
- exact variable, array-storage and field bindings;
- a verified physical operator location or macro invocation location.

The required schema-27 capabilities are `typed-source-expressions`,
`lowered-ast`, `parsed-pointer-addresses`, `parsed-pointer-dereferences`,
`parsed-expression-origins`, `bound-expression-symbols`,
`array-storage-inputs` and `unevaluated-query-inputs`. Native
`expression-node-links` and `source-operand-graph` relationships must also be
available or explicitly partial.

All prospective sites are analyzed, staged and deduplicated before the first
diagnostic is published. A damaged relationship or exhausted proof budget
therefore causes an analysis failure with zero partial findings.

## Resource limits

| Resource | Limit |
| --- | ---: |
| Concrete storage origins | 4,096 |
| Pointer-subtraction sites | 4,096 |
| Sparse control-flow state cells | 262,144 |
| One storage path | 4,096 characters |
| Work units | 64 times the semantic identity ceiling |

The focused controller compiles separate low-limit candidates for origins,
sites, state cells and total work, then proves that every boundary refuses
atomically with exit 2 and zero findings. The temporary limit executables are
deleted after their cases pass.

## Private qualification

The exact O1 candidate is
`6A710FB8EB31E1A3D87C19221663C3D88623246EF66E47E930BDFFC0FF574AD6`
and is 8,866,525 bytes. It was built with `-w all -exx -O 1` from private
product SHA-256
`2704F05FBB184C6894CCCCA94C6E3B7C1B587C6C4BE36A86ABB84BF58E7E8B08`.
The final build output was intentionally suppressed after an earlier verbose
build flooded the session; source-quality results are recorded separately
instead of inventing a whole-product warning count.

`test_pointer_subtraction_semantics.ps1` passed 33 cases and all 16 exact
sites:

- Windows and Linux frontend direct runs agree with genuine bundle replays;
- all six supported physical encodings pass for each frontend target;
- physical includes, macro sites, suppression, ignore, semantic-disabled and
  non-writing fix behavior pass;
- one-worker and four-worker CSV output is byte-identical;
- full semantic export and export-disabled generated C are byte-identical for
  each frontend target;
- damaged capability, original operand, source link, control flow and address
  evidence refuses atomically;
- origin, site, state-cell and work ceilings refuse atomically.

Twenty-one cases contain the complete 16-finding set, the suppression case
contains 15 findings, two successful disabled cases contain no findings, and
nine refusal cases exit 2 with no findings. The direct, replay, non-writing and
ordered-worker controls share CSV SHA-256
`6DDB8F7422258842C76A8C4BB4EB46DAE88FC6B2F297F728CA35E500AF160887`.

The controller receipt is
`build/pointer_subtraction_work/private-qualification-o1.json`, SHA-256
`048880E856A6E3A02D01090CB2BDE154D688CF1FAF927AB52A6A3BE9CFC6626E`.
It is 101,243 bytes, pins ten dependencies and records two independently
inspected native fact sets.

The Windows model has 34,535 rows, 33 same-typed pointer subtractions, 62
address receipts, 130 control edges and two macro rows. The Linux frontend
model has 34,579 rows with the same semantic counts. Their model SHA-256 values
are `1316AFF59C4A3782C88E1F00CF86D6C338EEC00564E46868D1C17F9B5FB4DEF8`
and `750713A21EF4BD176A9BF4CA3AFA7E51E09B577C7F37B039577FA45FCC8C6AEA`.

The installed linter reviewed the owned module and fixture with semantic
analysis disabled: 2 files, 0 errors, 68 warnings and 0 information findings.
The module has 67 expected `FBL310` missing-includer-context warnings and no
other diagnostic. The fixture has one intentional `FBL301` warning for the two
shared variables used to cover global-storage identities. Both files remained
byte-identical.

Adjacent regressions also pass with the same final O1 candidate:

- general pointer semantics: 97 cases;
- null-pointer-flow semantics: 26 cases and 15 exact sites;
- heap-lifetime semantics: 35 cases;
- general memory semantics: 48 cases;
- product CLI contracts: passed.

The machine-readable audit record is
`docs/UPSTREAM-AUDIT-POINTER-SUBTRACTION-197-PRIVATE-QUALIFICATION.json`.

## Remaining limits

- Shared include, selection, dispatch, explanation and installed-product
  integration remain pending.
- The analysis is intraprocedural and does not infer arbitrary aliases through
  calls, shared pointer variables or unknown memory.
- Heap allocation instances and pointers derived through integer addresses are
  deliberately opaque.
- A join of more than one concrete origin remains quiet even when every member
  would be disjoint from the other operand.
- Parent/subobject paths remain compatible, a conservative difference from
  the finer upstream C region policy.
- Declaration notes and automatic repairs are not emitted.
- Linux frontend facts are qualified, but native Linux execution was not
  performed.
- This checkpoint required no FreeBASIC compiler source or binary change.

<!-- end of UPSTREAM-AUDIT-POINTER-SUBTRACTION-197.md -->
