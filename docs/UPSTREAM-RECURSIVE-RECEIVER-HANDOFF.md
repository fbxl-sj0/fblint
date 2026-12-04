<!-- Project: fb-linter recursive receiver data flow
File: UPSTREAM-RECURSIVE-RECEIVER-HANDOFF.md
Purpose: Hand over the shared recursive parameter and implicit receiver consumer.
Responsibilities: Exact upstream boundary, extraction hooks and focused evidence.
This file intentionally does NOT install tools or close inventory.
-->

# Recursive-only receivers, 2026-10-16

Proposed explicit-only warning `FBL-API-036`, category `api`, adapts Clippy
[`self_only_used_in_recursion`](https://rust-lang.github.io/rust-clippy/master/index.html#self_only_used_in_recursion).
The reviewed original [only_used_in_recursion.rs](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/only_used_in_recursion.rs)
contains both receiver and ordinary parameter checks. Its immutable source is
retained in `build/recursive-param-work`. No differential Rust/Clippy executable
test is claimed. Existing `FBL-METH-002` handles an unused receiver; this new
rule requires an actual recursive use.

## Predicate

A source ordinary Sub/Function must have the compiler's exact implicit THIS
formal and body storage. All relevant receiver values must contribute only to
selected direct self-call argument slots, including the implicit receiver,
explicit arguments and dependent local values. Direct recursion uses canonical
procedure identity. Another overload, indirect dispatch or another procedure
cannot establish self-recursion.

The qualified parameter graph is shared: destination variables/slots depend on
their supplying values; meaningful uses and unused/underscore destination slots
propagate liveness backwards. Cross-slot cycles and native nested-scope owners
are retained. The receiver must have recursive use and no meaningful use after
propagation. Names and textual call spelling never establish this property.

The implicit receiver is borrowed. Upstream excludes fields accessed through
an automatic receiver dereference. Native member-use flags therefore propagate
through local aliases and mark the supplying THIS meaningful. Reading a field
only inside a recursive argument still stays quiet. Pure field flow from a
ByVal aggregate retains API-035's separate eligibility. Observable writes,
escaping addresses, non-self calls, results and unclassified references also
keep the receiver live. A local pointer which only forwards @This into a
recursive receiver remains eligible.

Virtual/abstract methods, overrides, reused virtual slots, NAKED/opaque bodies,
constructors, destructors and properties do not receive this diagnostic.
Nonvirtual methods in a type with a virtual base remain ordinary methods;
the actual selected method/slot controls eligibility. The rule does not claim
that an existing ABI or callback type can be changed. There is no automatic
STATIC conversion, receiver removal or deletion of caller argument effects.

## Shared implementation and source sites

`fb_linter_recursive_value_flow.bi` owns one analysis pass for both API-035 and
API-036. `fb_linter_recursive_param.bi` is the compatible dispatch wrapper.
`fb_linter_recursive_param_graph.bi` retains the bounded source/value graph,
with an additional native member-use flag and occurrence ownership through
original pointer address/dereference receipts. Taking @This can leave both an
original dereference and a selected pointer value; their explicit receipt
connects that same occurrence without merging another use of the variable.
Function-result stores are observations, not ordinary local assignments.

This extraction is private under `build/recursive-receiver-work`. The accepted
`build/recursive-param-work` source, image, controllers and models are unchanged.
The new three-module packet supersedes the old two consumer modules for shared
adoption. Copy the new common module, graph and wrapper together. Keep exactly
one `RunRecursiveParamChecks` dispatch hook; it selects both rules and builds
one graph. There is no separate receiver pass. Register API-036 and retain full
native contracts for either selected rule. If API-035 has already been adopted,
retain its registration instead of adding it again. The private builder records
the complete two-rule include/dispatch/description/catalogue/retention hooks.

Definition headers select the actual method name binding by native statement
identity. A prototype cannot become the reporting site. Generated definitions
use their real introducing macro invocation. Included and #Line-remapped code
retain physical sites. Source fingerprints and a complete publication plan
precede diagnostics. Missing/inconsistent receiver G identities, headers or
required source inputs refuse atomically.

Existing frozen B73 `bin/fbc-semantic.exe` supplies all required facts. No
compiler, reader or RTL extension/build is needed. The fixed private pair image
SHA-256 is `7033C633717CB50E8E36A986C5E9D56481D1227C430765ABB115539B7DD96936`.

## Focused acceptance

`RECURSIVE-RECEIVER-READY01.json` combines69 final current-image controls:

- `RECURSIVE-RECEIVER-NATIVE03.json`: ten controls, four exact main sites,
  jobs1/4 parity, binary Win64, Win32/Linux text, remap/include/macro inputs,
  automatic live models and an empty unit.
- `RECURSIVE-RECEIVER-CONTRACTS03.json`: sixteen healthy/damaged/reduced
  controls. Logical receiver/body storage loss or wrong ownership, a missing
  implicit slot, method definition header, selected argument, counted operator,
  original address input, invalid bound storage, unavailable capabilities and
  reduced models refuse atomically. Redundant refreshed G rows are not mistaken
  for independent mandatory signatures.
- `RECURSIVE-RECEIVER-EDGES04.json`: eight controls. Three exact boundary sites
  cover namespace methods, nonvirtual methods of virtual types and derived
  methods. Field reads through THIS and aliases, mutation/escape, unused slots,
  other overloads, virtual/override/opaque bodies and ordinary constructor/
  destructor bodies remain valid quiet controls. Selecting both rules produces
  four receiver findings and one parameter finding in the same context.
  Generated method origins, renamed types, line suppression, unchanged fix bytes
  and disabled semantics pass. A bounded native executable compares instance
  recursion with an actual STATIC counterpart while distinct object fields
  remain unchanged.
- `RECURSIVE-RECEIVER-API035-REGRESSIONS02.json` executes the three original
  immutable controllers against this new pair image: ten native, twelve
  contract and seven boundary/runtime controls. Its three child receipts have
  suffix02. No old executable result substitutes for current-image testing.
- Four retained-model controls recheck both new real full models and both
  unchanged original parameter models. Six newly authored FreeBASIC files and
  all five frozen original files have clean strict source lint, supplying two
  further controls. These finish API-035's original32 and the new rule's37.

Earlier receipts preserve the observed local-address occurrence gap and the
borrowed receiver field distinction. They are superseded, not additional final
controls. The fixed private build is warning-clean and accepted hashes have
zero drift. No alternate executable backups or compiler object trees were made.

Dedicated integration owns actual shared adoption, combined/installed
acceptance, promotion and inventory/generator credit. No shared compiler,
objects, RTL, reader, main, catalogue, version or installed image changed.
No whole-source or inventory credit is claimed. Accepted private inputs are
frozen after the ready receipt succeeds.

<!-- end of UPSTREAM-RECURSIVE-RECEIVER-HANDOFF.md -->
