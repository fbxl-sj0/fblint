# Module storage scope policy: FBL-DATA-013

Medium implementation worker, 2026-10-16. Dedicated integration owns shared
adoption, combined and installed qualification, promotion and inventory credit.
This packet changes no shared build input or installed tool.

The upstream is Rubberduck `MoveFieldCloserToUsageInspection`, pinned to
revision `fae50adab188126a5e7d2a1cefc3328cc18af482`. The original checker and
embedded examples are retained unchanged under `build/global-scope-work`.
`upstream-sources.json` records the source URL and SHA-256. Independent local
fixture markers determine expected findings rather than semantic row contents.

## Predicate and FreeBASIC interpretation

The original inspection reviews module fields with at least one source
reference when every reference belongs to the same Sub or Function. It excludes
VBA event fields and Rubberduck's own assertion-framework fields. It does not
prove that changing storage duration is safe. FreeBASIC has no corresponding
WithEvents declaration or Rubberduck assertion framework to recognize by name.

The FreeBASIC analogue reviews module-private variables, including namespace
variables, used from one ordinary source Sub or Function. It is an explicit-only
informational finding in category `data-flow`. Storage belongs to a compiler
namespace and has static duration. Explicit Public, Extern, Common, exported or
aliased interfaces and ByRef storage aliases stay quiet. TYPE fields, parameters,
constants, automatic variables and procedure-static locals remain separate.
Default Dim Shared storage is module-local even without a PRIVATE bit. T's
visibility label describes member access and cannot establish external linkage;
the accepted symbol attributes provide the actual boundary.

Every original physical B reference contributes its OWN binding statement's
canonical procedure identity. Every macro MR reference contributes the enclosing
unclosed ST/STE event interval's procedure identity. Nested Scope and branch
blocks retain their enclosing procedure. Macro source coordinates do not invent
ownership. Different overloads, namespace members and methods retain distinct
identities. An unused variable, references from multiple procedures, module-level
execution, properties or special procedures do not meet the predicate. Any opaque
procedure body prevents a closed reference inventory for that translation unit.

Independent original typed expressions cross-check every selected variable/use
scope against the B/MR inventory. This is needed because a dropped macro MR can
otherwise be accepted by the shared reader: it can remove a finding, or make
two procedures look like one. A bounded set of canonical variable/procedure
pairs retains the complete ownership evidence. Native source-binding observations
independently retain selected variable identities, including repaired-count
reference deletion/reordering.

An initialized global has a generated typed destination VAR in its declaration.
The exact compiler assignment-input initializer LHS and declaration identity
distinguish this destination from a module-level source reference. RHS reads
retain their independent reference evidence. Missing initializer inputs do not
silently cause the variable to be skipped. No source-name or line-range inference
is used for these distinctions.

String, scalar, pointer, fixed/dynamic array and managed UDT storage can meet the
scope predicate. Address-taking can remain inside that one source procedure;
the diagnostic makes no claim that the address or value cannot escape through
aliases. It explicitly requires review of persistent state, initialization,
lifetime, aliases and thread behavior, and suggests Static when persistence is
needed. This is advice about declaration visibility, with no automatic move or
claim that an ordinary automatic local preserves behavior. Public references in
separately compiled roots are not merged by spelling or claimed project-wide.

## Implementation and adoption

The owned source is `build/global-scope-work/fb_linter_global_scope.bi`.
`build_scope_candidate.py` records exact private main/catalogue/contract hooks
and all build input hashes. The hooks add the include, call
`RunGlobalScopeChecks`, describe/register `FBL-DATA-013` and retain compiler
contracts when the rule is explicitly selected. Generated private copies of
main, catalogue, semantic dispatcher and contracts are harness material; do not
replace newer shared integration inputs with those whole files.

Canonical B73 already provides every required fact, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
No compiler, reader, RTL or code-generation change or compiler build was needed.
The consumer uses a 64-million-unit traversal/publication work budget, bounded
shared input validators, a conservative 256-MiB scratch/publication bound and
a 100,000-finding limit. Publication is atomic after model/source validation.

## Focused acceptance

`GLOBAL-SCOPE-READY01.json` is the final immutable packet receipt. It pins the
fixed native image, module, five controllers, three fixtures, original checker
and manifest, two retained real full models and diagnostics, producer/SDK and
frozen independent helper identities. Development failures and the intermediate
boundary precheck are retained as development evidence, not final acceptance.

Final controls are `GLOBAL-SCOPE-NATIVE02.json`,
`GLOBAL-SCOPE-CONTRACTS02.json` and `GLOBAL-SCOPE-EDGES03.json`. Native controls
cover exact independently marked sites, jobs1/4, binary/text transport,
Win32/Win64/Linux, macros, includes, physical remaps, live export and an empty
module. Contract controls cover healthy roundtrips, unavailable capabilities,
missing/forged reference owners, selected symbols, repaired-count deletion,
missing macro references, deletion of a second macro use scope, declaration and
initializer inputs, and a reduced bindings model. Boundaries cover initialized,
dynamic and managed storage, linkage/alias contracts, properties, local statics,
renamed identities, suppression, disabled semantics, unchanged fix bytes,
generated declaration names and opaque bodies.

A native executable proves repeated-call persistent values and stable escaped
Static addresses. It also shows ordinary automatic locals resetting instead of
preserving the module variable's value, and prints `GLOBAL_SCOPE_RUNTIME_PASS`.
All four authored FreeBASIC files pass strict source lint with zero errors,
warnings or info; the protocol Print has one documented FBL012 line suppression.
Source-only lint is separate from semantic acceptance. No unrelated broad tests
were repeated.

The final ready receipt supplies the exact control count and hashes. Accepted
packet inputs freeze after it passes. Integration must adopt and qualify this
rule in the combined native tool before promotion or inventory credit.

<!-- end of UPSTREAM-GLOBAL-SCOPE-HANDOFF.md -->
