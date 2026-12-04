<!-- Project: fb-linter small immutable reference policy
File: UPSTREAM-SMALL-BYREF-HANDOFF.md
Purpose: Hand over the private target-sized copyable reference review.
Responsibilities: Copy/lifetime predicate, configuration and focused evidence.
This file intentionally does NOT install tools or close inventory.
-->

# Small trivial Const references, 2026-10-16

Proposed explicit-only warning `FBL-API-038`, category `api`, adapts Clippy
[`trivially_copy_pass_by_ref`](https://rust-lang.github.io/rust-clippy/stable/index.html#trivially_copy_pass_by_ref).
The shared original checker is retained unchanged as
`build/large-byval-work/pass_by_ref_or_value.rs`; its dedicated small-reference
tests and a URL/hash manifest are under `build/small-byref-work`. No differential
Rust/Clippy executable test is claimed. The accepted API-037 packet is unchanged.

## Predicate and target policy

The explicit source formal must be ByRef with Const protecting the value itself.
Its logical referenced value must be compiler-copyable and no larger than the
configured limit. The default is the actual target pointer width in bytes,
matching the pinned original implementation. Primitive numeric/Boolean/enum
values, function/pointer values and trivial UDTs use target Q/Y/T layout facts.
Managed strings, buffer types without equivalent ByVal syntax, nontrivial UDTs
and array descriptors are excluded. Implicit THIS has fixed FreeBASIC reference
ABI and receives no parameter-passing suggestion.

UDT copyability uses the actual symbCompIsTrivial predicate: no selected copy
constructor, destructor or RTTI. Finalized positive layout and body value size
must agree. The native body must be the exact source Const-reference variable;
source passing modes and logical G refreshes are validated independently.
Unused immutable inputs remain eligible.

Existing avoid-breaking-exported-api defaults to true. Only actual PRIVATE
linkage permits default module-local advice; UDT PRIVATE access alone does not.
The opt-out permits ordinary public/member formals for manual review. Foreign
alias/library/explicit convention headers, virtual/override/abstract contracts,
Naked/opaque bodies and mutable references remain outside the policy.

## Reference identity and lifetime proof

FreeBASIC has no Rust lifetime parameters. A bounded graph traces reference
storage through readonly aliases and selected reference-returning calls.
Destinations depend on the addresses supplying them. An address that leaves
through a result, mutable operation or exposed storage makes all contributing
inputs unsafe for advice. A value read through a reference does not itself
escape that reference. Index values do not become the storage of the selected
array element.

Known nonopaque bodies have reference-result summaries. A fixed point removes
claimed independence when a result can borrow an input. This preserves aliases,
call chains and cycles, while allowing results proven to reference independent
globals. Unknown/external/indirect reference results conservatively retain
possible dependencies on their ByRef actuals. There is no assumption that a
Const call is pure or that its reference result has unrelated lifetime.

All actual PH/NP body phases participate, including pre-load. Detached parsed
snapshots do not become native body uses. Native reference bindings, function
result storage, selected argument modes and exact source/procedure identities
supply the proof. The independent T procedure attribute and F ByRef-result flag
must agree. A contradictory reference-result contract refuses before publishing
any warning.

The upstream function-wide raw-pointer exclusion is retained, including
unrelated pointers. Source variables/expressions, pointer casts and explicit
address/procedure-address origins distinguish real pointers from ABI-shaped
ByRef addresses. Bare pointer-returning calls and compiler memory-new facts
also count. A raw allocation does not need a named source pointer variable.
Raw-pointer or opaque callees cannot establish independent result summaries.

The recommendation is advisory. Passing by value can change aliasing, lifetimes,
argument effects, callbacks and public interfaces, and it need not improve a
particular backend. No automatic passing-mode change is supplied.

## Configuration and adoption

New CLI/config key `trivial-copy-size-limit` accepts non-negative signed64-bit
byte counts or `auto`. It defaults to auto; CLI auto can reset a configured
number. Config also accepts quoted auto. Zero, exact and maximum limits do not
overflow. Existing avoid-breaking-exported-api and its CLI override are reused.
Settings and help expose the selected policy.

Modules are `fb_linter_small_byref.bi` and `fb_linter_small_byref_graph.bi`.
`build_small_candidate.py` records exact include, dispatch, catalogue,
full-native retention and option/prototype/default/config/settings/help/CLI
hooks. Private generated main/readers/catalogue and one fixed executable stay
in `build/small-byref-work`. The fixed image SHA-256 is `7332E0222833E535F73A6F88F9488757347A2EC5E2A5780E2EE038BEFD0BFF26`.
Existing B73 supplies all facts; no compiler/reader/RTL extension or build.

## Focused acceptance

`SMALL-BYREF-READY01.json` combines52 final controls:
`SMALL-BYREF-NATIVE02.json` (ten), `SMALL-BYREF-CONTRACTS02.json` (sixteen),
`SMALL-BYREF-EDGES03.json` (twenty-three), plus three retained-model/source-lint
controls.

- Nine main sites on Win64/Linux and eight on Win32 cover scalar/enum/UDT and
  unused inputs, readonly aliases/calls, consumed reference results and
  independent global references. Five boundary sites cover known global-result
  callees, global aliases, transitive reference calls and array index values.
  Returned input/field/alias/unknown-call references, mutable or managed values,
  large values, raw pointers/allocations and ABI contracts stay quiet.
- Jobs1/4, binary Win64, Win32/Linux frontends, physical remap, include/macro
  inputs, generated formals, renamed identities, declaration suppression,
  unchanged fix bytes, automatic live models, empty units and disabled
  semantics pass.
- Missing/wrong logical reference storage, required modes/ABI/call/native/
  pointer/binding/write contracts, finalized layout and native phase membership
  refuse atomically. Invalid target width, contradictory reference-result
  metadata and bindings-only models also refuse.
- Target auto/default, explicit4-byte, zero and maximum byte limits, public API
  opt-out, config/CLI precedence, settings/help and four invalid values pass.
  A bounded native executable compares reference/value reads with unchanged
  caller storage; no performance benchmark is claimed.
- Both retained real full models pass the independent frozen model helper and
  reproduce marked findings. The separate heap exclusion runs through the
  actual native live-model validator. The older frozen Python helper rejects
  a valid scalar-New assignment shape, so that helper is not claimed for the
  heap case. No helper or compiler fact is fabricated to obtain acceptance.
- All six authored FreeBASIC files have clean strict source lint. Source
  fingerprints, explicit work/storage/edge/finding bounds and atomic publication
  precede warnings.

Exploratory receipts preserve the returned-reference consistency gap and
portable pointer-cast/enum-width harness corrections. They are superseded,
not extra final controls. The private build is warning-clean and accepted
hashes have zero drift. Accepted private inputs freeze after the ready receipt.

Dedicated integration owns shared adoption, combined/installed qualification,
promotion and inventory/generator credit. No shared compiler, objects, RTL,
reader, main, catalogue, version or installed image changed. No broad-test or
inventory credit is claimed.

<!-- end of UPSTREAM-SMALL-BYREF-HANDOFF.md -->
