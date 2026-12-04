<!-- Project: fb-linter native array use
File: UPSTREAM-COLLECTION-READ-HANDOFF.md
Purpose: Transfer the qualified unqueried-array implementation to integration.
Responsibilities: Upstream intent, native facts, exact scope and adoption hooks.
This file intentionally does NOT install tools or close inventory entries.
-->

# Mutated collections without a query

This medium-worker packet implements the FreeBASIC native-array analogue of
Clippy `collection_is_never_read`, proposed explicit-only informational rule
`FBL-ARR-016`. The original
[checker](https://github.com/rust-lang/rust-clippy/blob/aa80f9e2cf8e01661a1b679f65d3831b05b58c16/clippy_lints/src/collection_is_never_read.rs),
UI tests, expected diagnostics and both licenses are retained and hashed in
`build/collection-read-work/upstream-sources.json`.

Clippy asks whether a local collection has an access but no meaningful read.
It exempts selected standard-library mutations with discarded results, while
queries, escapes and unknown methods are uses. It does not report a completely
unused declaration. Its Rust container allowlist and method names are not
FreeBASIC contracts. The native analogue instead uses actual array storage,
original assignment selections and parser-owned resize/clear observations.

The packet is private under `C:\fblint\build\collection-read-work`. The
dedicated integration task owns shared inputs, combined acceptance, promotion
and inventory. Earlier ready packets remain frozen.

## Consumer

Two product modules implement the rule:

- `fb_linter_collection_inputs.bi`: selected storage paths, bounded source-use
  groups and strict native mutation-family closure.
- `fb_linter_collection_reads.bi`: complete binding joins and atomic findings.

Ordinary source-local fixed and dynamic arrays qualify, including strings,
pointers and inline record fields. Nested scope ownership follows native SCOPE
symbols to the owning source procedure. Builtin element stores, compound
updates, REDIM, REDIM PRESERVE and ERASE are mutations. Initialization by itself
does not supply the required subsequent access.

An indexed value read, bounds or size query, address escape, descriptor use,
ByDesc argument, unknown operation or opaque owner prevents a finding. Every
source binding is accounted for. Independent original subscript and value
observations prevent a lost binding from turning a read into permission to
report. Multiple occurrences of one array in one statement are conservatively
queries, including explicit self-indexing and read/modify/write expressions.

Storage evaluation distinguishes an inline record field from a pointer loaded
from an array and then dereferenced. Writing the latter queries the collection.
Field-owned arrays, shared/static/parameter storage, generated uses and
arbitrary user-defined collection APIs stay quiet. No purity, successful
allocation, dead-store elimination or deletion rewrite is claimed. The advice
explicitly preserves bounds, indices, values, allocation and cleanup effects.

## Missing compiler facts and additive prerequisite

The baseline probe demonstrated that source ERASE has no original array-storage
selection receipt, and typeless REDIM has no declaration-typing group. Existing
lowered calls are insufficient to assign those source uses a mutation role.
The private compiler therefore adds exact direct-variable parser observations.

`array-compiler/native-array-erase.patch` changes only three observation units:
`tooling/semantic-model.bas`, `parser/intrinsics/parser-quirk-array.bas` and
`parser/declarations/parser-decl-var.bas`. The filename reflects the first
prerequisite; the final patch covers both ERASE and REDIM. No symbol/AST layout,
public compiler header, runtime behavior or code generation is changed.

Full models with macro provenance publish the named capability
`native-array-variable-mutation-inputs`. Other modes mark it unavailable and
omit the family. Each module publishes one zero/nonzero count:

```text
K symbol <global-namespace> native-array-mutation-count:<module> <count>
K symbol <selected-array> native-array-mutation:<ordinal> <payload>
H symbol <selected-array> symbol <selected-array> native-array-mutation:<ordinal> 0
```

The five decoded payload fields are operation kind (`erase`, `redim` or
`redim-preserve`), original statement, source context, place kind (`variable` or
`expanded`) and first-token macro identity or zero. Physical source targets
have exact source-context LOC rows. A real first-token macro has an MR row;
the lexer independently marks an interior expansion as `expanded` even when
the opening and closing tokens are physical. Expanded places never authorize
a finding. This family deliberately enumerates direct variable targets only;
receiver expressions remain ordinary source uses.

Counts reset between compiler roots. The consumer validates canonical keys,
contiguous ordinals, complete counts, same-module targets, native array kinds,
parsed statement ownership, unique relations and origins, and agreement with
the actual source binding inside the observed target range. Unknown keys,
duplicate or missing facts and unavailable prerequisites refuse atomically.
The matching independent reader is `array_erase_validator.py`.

The producer reuses the exact installed 4B11C854 object graph and frozen ABI
header, recompiling three private observation objects. Current shared compiler
changes are preserved. The candidate consumer is built from a pinned shared
snapshot with only recorded private hooks. Both build receipts report zero
input drift and no diagnostics.

## Qualification and adoption

`COLLECTION-READ-READY01.json` seals the current image hashes, compiler patch,
minimal linter adoption delta, authored inputs, original upstream files,
retained three-target models and focused receipts. The accepted controls are:

- 13 producer controls: three GCC targets, GAS64, full/reduced/off output parity
  against installed 4B11C854 and two-module counter reset.
- 10 native consumer controls: seven independently marked sites, jobs1/4,
  text/binary, Win64/Win32/Linux, instrumented compilation, physical remapping,
  included ownership, live export and empty-module acceptance.
- 22 contract controls: one genuine wire roundtrip and 21 atomic refusals,
  including erased right-hand binding, consistent but wrong mutation target,
  duplicate relation, reduced model and legacy compiler.
- Five protocol controls: explanation, nonwriting fix, two actual roots at
  jobs1/4 and no source-heuristic fallback.
- Three additional target/transport controls with six independently marked
  sites: multidimensional and nested-field stores, multiple ERASE targets,
  new REDIM declarations, folded queries and expanded ERASE.

The total is 53 focused controls. Earlier failing native01/native02 and the
initial producer-controller error remain historical, not acceptance evidence.
No unrelated broad test was run.

Integration should add the two product modules and apply
`collection-read-adoption.patch` through normal shared-source review. That
delta adds the explicit-only dispatch, catalogue/explanation, contract-retention
hook and immutable-key duplicate guard. Apply the three-unit producer patch
alongside other pending additive observations, retain the independent family
validator and merge its immutable-key guard into the common reader. Do not
copy private main/reader/catalogue snapshots over current shared sources.

Then qualify the combined source and installed compiler/linter pair before
changing inventory. This packet grants zero inventory closures. Existing
FBL311 remains the separate unused-local policy; this rule requires a mutation
and treats compound element updates as collection mutation, rather than as
evidence that its values are queried outside the update.

<!-- end of UPSTREAM-COLLECTION-READ-HANDOFF.md -->
