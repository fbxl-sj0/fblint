<!-- Project: fb-linter inherited method policy
File: UPSTREAM-PARENT-DELEGATION-HANDOFF.md
Purpose: Hand over compiler-proven parent method forwarding advice.
Responsibilities: Predicate, language differences, adoption hooks and evidence.
This file intentionally does NOT install tools or close inventory.
-->

# Parent method delegation, 2026-10-16

Proposed explicit-only warning `FBL-METH-008`, category `method`, adapts
Pylint [`W0246 useless-parent-delegation`](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/useless-parent-delegation.html).
The exact original checker and dedicated tests are retained unchanged under
`build/parent-delegation-work`. `upstream-sources.json` pins Pylint revision
`8c7809729ade859eec77b75356ebb9ab95ca9c83` and each URL/hash. No Python/Pylint
executable differential test is claimed. The retired W0235 alias adds no second
rule or inventory credit.

## Predicate and source lookup

An ordinary source instance Sub or Function must have a complete body containing
exactly one original statement and its normal procedure end. Native statement
tokens, ST/STE closure, actual owner identities and block kind establish this
shape. Comments do not become statements. Extra declarations, folded work,
branches, exits and other statements do not disappear merely because the
preferred native phase looks simple.

The statement must directly call the same named inherited method on the same
instance. Compiler-confirmed non-field member roles supply the actual lookup
receiver, selected method and binding/macro occurrence. That receiver must be
the immediate parent of the current class. The selected implementation can
itself be inherited from an earlier ancestor. An explicit cast to the immediate
parent can qualify; spelling BASE is not required or parsed.

This distinction is necessary. A cast that deliberately bypasses a nearer
implementation keeps meaningful behavior even when the native receiver is the
same THIS address. The three-level negative control and runtime probe establish
that boundary. Member role/receiver facts, not method names or pointer offsets
alone, select the parent lookup. Canonical Extends ancestry must also reach the
selected declaration owner. Macro references belong to their observed parser
statement event interval, without physical-line ownership guesses.

## Forwarded contract, values and lifetime work

Method kind, logical return type/subtype, ByRef result mode, access, calling
convention, formal count, modes, ranks and parameter types must agree. The exact
selected override parent and virtual slot are retained. FBC can accept an
override without repeating the written VIRTUAL bit; an actual OverrideId carries
that virtual contract. A new virtual interface, virtual redispatch, different
access, parameter mode, result behavior or optional default remains meaningful.

Receiver formals and body storage must belong to their exact methods and retain
the native instance/reference attributes. Every explicit actual must be the
corresponding formal's body variable, in ordinal order, with its unchanged
original type. Only grouping is transparent. A folded Amount+0, conversion,
reordered argument, field, unrelated receiver or omitted argument does not
become direct forwarding from its lowered VAR shape. Descriptor inputs use
their original expression symbol when no scalar bound-value property exists.

Optional defaults require both original default inputs and native initializer
storage. Target-converted constant keys are compared where available; typed
literal payloads or identical static-storage identities cover other proven
defaults. Unknown constructor/calculation defaults are not assumed equal.

Functions must forward the selected result. Both RETURN and FreeBASIC's single
FUNCTION= result assignment are supported. A ByRef result additionally requires
the actual result-address assignment to use that selected call directly. A
discarded function result does not qualify. Independent F result flags and T
procedure attributes must agree.

Every actual PH/NP call phase participates, including pre-load; detached parsed
snapshots do not become executed body calls. Additional constructor, destructor,
string assignment/delete, copyback, indirect or other calls disqualify the
wrapper. Trivial aggregate ByVal forwarding can qualify; managed ByVal UDT and
String wrappers in the boundary fixture perform additional lifetime work and
stay quiet. There is no presumption that an unknown callee is pure. The parent's
own opaque body need not be reinterpreted: its exact call is preserved.

Constructors, destructors, operators, properties, static methods, naked/abstract
bodies, explicit alias/library/convention headers and exported method symbols
are excluded. FreeBASIC's automatic base lifetime rules differ from Python
constructors, while property declarations and foreign boundaries can carry
separate contracts. Python decorators, keyword argument packs, MRO diamonds and
the __eq__/__hash__ special-name relationship have no corresponding operation
in this FreeBASIC policy. C ellipses cannot be forwarded as Python argument
packs and remain outside the predicate.

The recommendation remains advisory. A wrapper can preserve a public symbol,
documentation boundary, breakpoint, vtable entry or function-address identity.
There is no automatic deletion or ABI rewrite.

## Adoption and ownership

Modules are `fb_linter_parent_delegation.bi` and
`fb_linter_parent_delegation_inputs.bi`. They reuse the accepted interface,
native-call, source verification, definition-site and publication helpers.
All state belongs to one synchronous accepted root. Bounded source/native
indexes, depth/work/edge storage and pending findings are checked before atomic
publication. Optional diagnostics use the existing FBLINTER_TRACE system.

`build_delegation_candidate.py` records exact private include, dispatch,
catalogue/explanation and complete-contract retention hooks. Fixed image:
`D2C727709A777B6744819B61081A31B4FADE00FB248626475E0A0EF72A453337`.
The private build is warning-clean with zero drift. Existing B73 supplies all
required facts, including selected-nonfield-member-roles; no compiler, reader
or RTL extension/build is required.

Dedicated integration owns shared adoption, combined/installed acceptance,
promotion and inventory/generator credit. Shared compiler, objects, main,
readers, catalogue, version and installed tools are unchanged. Earlier medium
packets stay frozen. No unrelated broad-test or inventory credit is claimed.

## Focused acceptance

`PARENT-DELEGATION-READY02.json` combines46 final controls:
`PARENT-DELEGATION-NATIVE03.json` (ten),
`PARENT-DELEGATION-CONTRACTS02.json` (twenty-four),
`PARENT-DELEGATION-EDGES03.json` (nine), and three retained-model/source-lint
controls. Only final receipts count.

- Six exact main sites cover Sub/Function, scalar ByVal/ByRef, descriptor
  mutation, ByRef results, numeric/string defaults and FUNCTION= forwarding.
  Five boundary sites cover virtual overrides, multiple formals, trivial UDT
  copies, inherited parent implementations and an explicit immediate-parent
  cast. Win32, Win64 and Linux agree.
- Changed defaults/modes/access/results, extra statements, argument reorder,
  virtual self-dispatch, another instance, properties, managed copies, dropped
  results and deliberate grandparent bypasses stay quiet.
- Jobs1/4, binary/text, includes, body macros, generated definition names,
  physical remapping, live/empty units, renamed identities, source suppression,
  unchanged fix bytes and disabled semantics pass.
- Healthy raw wire rewrite, eleven unavailable required capabilities,
  missing/wrong receiver and formal storage, missing original/native defaults,
  contradictory result modes, missing native phase, selected parent lookup,
  result input, statement closure and bindings-only models cover atomic
  acceptance/refusal.
- A native executable with assertions enabled prints
  `PARENT_DELEGATION_RUNTIME_PASS`. It verifies returned values and aliases,
  descriptor mutation, additional managed copy/destructor effects and the
  behavioral difference of bypassing a nearer implementation.
- Two retained real full models validate independently and reproduce the
  marked findings. All five authored FreeBASIC files have clean strict source
  lint. The required runtime success marker has one documented FBL012 line
  suppression because it is protocol output. The boundary fixture intentionally
  elicits compiler warning13 for its discarded function result; that negative
  control is not a warning-clean compiler-input claim.

Exploratory receipts/traces preserve the descriptor sentinel, inherited virtual
attribute and parent-lookup corrections. They are superseded rather than extra
final controls. Accepted private inputs freeze after the ready receipt.

<!-- end of UPSTREAM-PARENT-DELEGATION-HANDOFF.md -->
