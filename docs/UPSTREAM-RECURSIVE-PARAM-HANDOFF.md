<!-- Project: fb-linter recursive parameter data flow
File: UPSTREAM-RECURSIVE-PARAM-HANDOFF.md
Purpose: Hand over the private recursive-only parameter consumer.
Responsibilities: Semantic predicate, exact adoption hooks and focused evidence.
This file intentionally does NOT install tools or close inventory.
-->

# Recursive-only parameters, 2026-10-16

Proposed explicit-only warning `FBL-API-035`, category `api`, adapts Clippy
[`only_used_in_recursion`](https://rust-lang.github.io/rust-clippy/master/index.html#only_used_in_recursion).
The original [only_used_in_recursion.rs](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/only_used_in_recursion.rs)
is retained under `build/recursive-param-work`. The original source was
reviewed; no differential Rust compiler/Clippy executable test is claimed.
The separately named `self_only_used_in_recursion` is outside this reservation.

## Predicate and value graph

The parameter must have an actual source procedure/body-variable identity.
Every meaningful reference must contribute only to compiler-selected direct
self-call argument slots, optionally through primitive operations, field
values, addresses and dependent locals. Call recursion uses canonical selected
procedure identities. Same spelling, another overload, an indirect function
pointer or a virtual call cannot establish recursion.

Native block-scope owners resolve through their lexical scope chain to the
actual source procedure. Namespace and UDT storage do not become locals.
Directed dependencies run from each destination variable or argument slot to
the source variables supplying its value. Worklist propagation handles local
chains, cross-slot swaps and cycles. Conditions, results, external calls,
observable writes and unclassified source references make their inputs live.
Live status propagates through those same dependencies. Unused or underscore
formal slots also seed liveness, preserving upstream dependent-slot pruning.
The implicit THIS slot participates in dependencies for calls through another
instance, but never receives this parameter rule's diagnostic.

ByRef mutations, aliased writes, globals, static storage, pointer/index/member
stores through external storage and actual UDT copy/destructor effects disable
the review. Pure ByVal local updates remain eligible. Array descriptor symbols
resolve to their actual source array storage. Opaque bodies remain quiet.
This is a bounded, conservative value-use graph, not an interprocedural effect
analysis. A non-self call remains meaningful even when a human could prove it
pure. Unknown source uses keep a value live.

Original expressions restore references which native folding erased, including
`Carry * 0`. Immutable selected-operand snapshots share the exact occurrence's
compiler provenance; a second occurrence of the same variable is not merged by
its name. Independent assignment and selected-call contracts own real source
inputs even where generic EX coverage is unavailable for an accepted call or
indexed write. Lowered references supply field, descriptor and ABI ownership.

The warning requests review. Removing a parameter can alter checked arithmetic,
argument effects, callbacks, public declarations and ABI contracts. No automatic
parameter removal or side-effect-free transformation is promised. The executed
runtime proof uses bounded integer inputs with no overflow.

## Contracts and publication

Existing frozen `bin/fbc-semantic.exe` B73 supplies all required facts. No
compiler, reader or RTL extension/build is needed. Required capabilities cover
native trees, source expression origins, original variable bindings,
assignments, selected call arguments, pointer origins, counted expressions,
IIF counts and macro origins. Named source formals with missing body storage,
wrong procedure ownership or colliding body identities refuse the entire
context. Deleting only a redundant refreshed G row is not logical corruption.

Indexes and queues belong to the current context and have explicit work,
storage, edge and finding limits. Physical source fingerprints and a complete
publication plan precede diagnostics. Included and #Line-remapped code retain
physical sites. Generated parameter declarations report the actual macro
invocation. No partial findings are published after a failed contract.

## Adoption and qualification

The two authored modules are `fb_linter_recursive_param.bi` and
`fb_linter_recursive_param_graph.bi`. `build_recursive_candidate.py` records
exact private include, dispatcher, description, catalogue and full-native
retention hooks. There are no new options. Its fixed image SHA-256 is
`AA297A02095D8FE2322B35F1FAC49AEFB4312662697BCCCF4DECE8D83ED2B523`.

`RECURSIVE-PARAM-READY01.json` combines32 final focused controls:
`RECURSIVE-PARAM-NATIVE05.json` (ten), `RECURSIVE-PARAM-CONTRACTS04.json`
(twelve), `RECURSIVE-PARAM-EDGES06.json` (seven) and three retained-model/
source-lint controls. The gates cover:

- Seven exact main and nine boundary sites: direct slots, primitive and nested-scope local
  chains, folded source uses, ByVal updates, trivial fields, cross-slot cycles,
  ByRef forwarding, namespaces, methods, instance receivers, pointers and arrays.
- Meaningful conditions/results/calls, unused and underscore slot propagation,
  ByRef/global/alias/pointer writes, virtual/indirect/different-overload calls,
  object lifetime effects and opaque bodies remain quiet.
- Jobs1/4, Win64 binary, Win32/Linux text, includes, remapped physical sites,
  generated arguments/formals, automatic live models and empty units pass.
- Logical G storage loss/wrong ownership, unavailable capabilities, missing
  selected argument/countable operator and invalid bound storage identities,
  plus bindings-only models, refuse atomically.
- Renaming, live line suppression, unchanged fix bytes and disabled semantics
  pass. A native executable compares finite recursive results before and after
  removing an unused carry for depths0 through12.
- Both retained real full models reproduce their marked sites. All five
  authored FreeBASIC files have clean strict source lint.

Earlier exploratory receipts document source snapshot, receiver, generated-formal eligibility, nested-scope ownership and harness
corrections. They are superseded, not additional final controls. The private
build is warning-clean; accepted source/image/controller/model hashes have
zero drift. The accepted private inputs are frozen after the ready receipt.

Dedicated integration owns actual shared adoption, combined/installed
acceptance, promotion and inventory/generator credit. No shared compiler,
objects, RTL, reader, main, catalogue, version or installed image was changed.
No whole-source or inventory credit is claimed.

<!-- end of UPSTREAM-RECURSIVE-PARAM-HANDOFF.md -->
