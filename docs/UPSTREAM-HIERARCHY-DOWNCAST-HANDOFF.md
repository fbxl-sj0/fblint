<!-- Project: fb-linter hierarchy downcast policy
File: UPSTREAM-HIERARCHY-DOWNCAST-HANDOFF.md
Purpose: Hand over the original unchecked hierarchy cast review.
Responsibilities: Predicate, strict mode, source virtual interface and evidence.
This file intentionally does NOT install tools or close inventory.
-->

# Hierarchy pointer downcasts, 2026-10-16

Proposed explicit-only warning `FBL-PTR-052`, category `ptr`, adapts clang-tidy
[`cppcoreguidelines-pro-type-static-cast-downcast`](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/pro-type-static-cast-downcast.html).
The exact checker, header, dedicated test and notes are retained under
`build/hierarchy-downcast-work`. `upstream-sources.json` pins LLVM revision
`bcce4d782c876c77883801886c8d7d05f91c3ccb` and each URL/hash. No Clang executable
differential test is claimed.

## Predicate and language boundary

An original EX cast receipt must select one-level UDT pointers for both operand
and result. The destination's complete canonical Extends ancestry must contain
the source as a proper base. Same-type casts, upcasts, unrelated types, erased
Any Ptr bridges, non-pointer operations and extra pointer levels stay quiet.
Aliases and Const qualifiers retain their actual nominal identities. CPTR and
pointer-valued CAST are covered, including address expressions, selected call
results, nested casts and typed nulls folded by the compiler.

Only compiler-owned type, layout and original expression identities establish
this relationship. Finalized positive UDT storage, a U ancestry receipt at
every visited level, bounded depth and work, and coherent original operand/
result ownership are required. No source Extends keyword, type-name pattern,
pointer offset or presumed runtime object type supplies evidence.

New CLI/config boolean `downcast-strict-mode` preserves upstream StrictMode:
default true reviews all qualifying downcasts; false reviews only polymorphic
source interfaces. Actual inherited virtual methods count. Methods introduced
only by the destination do not make the source polymorphic. FBC's two RTTI
header slots do not themselves constitute virtual source methods, so an
Object-derived type with no virtual interface stays outside non-strict mode.
CLI positive/negative flags override configuration. Settings/help expose policy.

The type's advertised table size is checked against independently retained
procedure F virtual slots and inherited table requirements. Missing or
contradictory ancestry/interface facts refuse before any warning. In particular,
shrinking a table cannot suppress non-strict advice while leaving a method slot
outside that table.

FreeBASIC's value casts support aggregate upcasts, not C++ base-to-derived
reference conversion syntax. Reference access formed through `*CPtr(...)` is
covered at its actual pointer cast. There is no FreeBASIC dynamic_cast intrinsic
to substitute. For RTTI-capable objects, advice identifies a manual non-null
IS-checked boundary when the dynamic type is uncertain. For plain hierarchies,
an explicit construction or ownership invariant is needed. No automatic edit
is supplied. An already checked or known-derived source still contains the
selected unchecked cast operation and can require a narrow suppression under
this style policy; the rule does not claim that every warning is a bad object.

## Adoption and ownership

`fb_linter_hierarchy_downcast.bi` reuses original-expression queries,
`ExplicitCastStage`, verified source fingerprints and the shared reporter.
Its bounded per-type virtual-slot index and pending findings belong to one
synchronous accepted model. Complete staging and publication work reservation
precede warnings. No new global mutable cache or source rewriting is added.

`build_downcast_candidate.py` records exact private include, dispatch,
catalogue/explanation, complete-contract retention and option/default/config/
settings/help/CLI hooks. Fixed image SHA-256: `3650988252D02367E32D8CDB44CB94C28F48110D1135284733685862413E4877`.
The private build is warning-clean with zero drift. Existing B73 provides every
required fact. No compiler, reader or RTL extension/build is required.

Dedicated integration owns shared adoption, combined/installed acceptance,
promotion and inventory/generator credit. Shared compiler, objects, main,
readers, catalogue, version and installed images are unchanged. Earlier medium
packets remain frozen. No unrelated broad-test or inventory credit is claimed.

## Focused acceptance

`HIERARCHY-DOWNCAST-READY01.json` combines40 final controls:
`HIERARCHY-DOWNCAST-NATIVE02.json` (ten),
`HIERARCHY-DOWNCAST-CONTRACTS02.json` (twelve),
`HIERARCHY-DOWNCAST-EDGES02.json` (fifteen), plus three retained-model/source-lint
controls. Only final receipts count.

- Nine exact main sites agree on Win32, Win64 and Linux. Direct/transitive
  ancestry, CAST/CPTR, qualifiers, aliases, typed nulls and inherited virtual
  interfaces are covered. Non-strict mode retains exactly two main sites.
- Seven boundary sites per target cover array/ByRef addresses, call results,
  reference aliases, inherited methods and explicit IS guards. Non-strict mode
  retains six; the source with no virtual methods stays quiet even though its
  destination introduces one.
- Jobs1/4, binary/text models, includes, macros, physical remapping, live/empty
  units, renamed identities, suppression, unchanged fix bytes and disabled
  semantics pass. Config/CLI precedence, true default, settings/help and invalid
  boolean configuration pass.
- Healthy raw wire rewrite, unavailable cast/origin/macro capabilities,
  missing finalized/U ancestry, cyclic ancestry, missing virtual interface,
  direct/inherited slots outside the advertised table, missing original cast
  inputs and bindings-only models exercise atomic acceptance/refusal.
- A native executable built with assertions enabled prints
  `HIERARCHY_DOWNCAST_RUNTIME_PASS`. It rejects null and base-only objects and
  reads an actual child's field only after the non-null IS check.
- Both retained real full models validate independently and reproduce marked
  native findings. All four authored FreeBASIC files have clean strict source
  lint. No invalid converted address is accessed by qualification.

The initial contract receipt exposed the virtual-slot/table contradiction.
The independent method-slot and inherited-interface validation closes it;
earlier receipts remain exploratory evidence. Accepted private inputs freeze
after the ready receipt.

<!-- end of UPSTREAM-HIERARCHY-DOWNCAST-HANDOFF.md -->
