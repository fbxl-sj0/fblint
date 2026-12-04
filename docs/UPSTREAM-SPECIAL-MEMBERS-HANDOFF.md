# Special member interface policy: FBL-DESIGN-021

Medium implementation worker, 2026-10-16. Dedicated integration owns shared
adoption, combined and installed qualification, promotion and inventory credit.
No shared build input or installed tool is changed by this packet.

The upstream is clang-tidy `cppcoreguidelines-special-member-functions`, pinned
to LLVM revision `bcce4d782c876c77883801886c8d7d05f91c3ccb`. The original checker,
header, test and documentation are retained unchanged under
`build/special-members-work`; `upstream-sources.json` pins URLs and SHA-256.
The upstream applies the rule of three in languages without C++11 move support.
FreeBASIC has copy constructors, copy assignment and destructors, with no C++
move-member, deleted-member or explicitly defaulted-member syntax to emulate.

## Predicate

An explicit-only warning in category `design` reviews a source-defined TYPE
that declares some but not all of a copy constructor, copy assignment operator
and complete destructor. It reports the type's original declaration name and
lists the declared and missing operations. It does not claim that an omitted
member is illegal, that a type owns resources, or that generated copying is
incorrect. It offers no automatic member implementation or ABI change.

All six incomplete combinations are covered. Ordinary/default constructors,
non-copy Let overloads and types with no source-declared special members stay
quiet. Complete explicit interfaces stay quiet. Const/non-Const overloads are
one copy category. Private members and declarations without definitions count
as user declarations. Inherited and compiler-generated members retain their
actual ownership and cannot complete a derived type's explicit interface.
An opaque source body still has a known written declaration; effects are not
part of this policy's predicate.

Canonical T/F/G procedure kind, method attributes, formal mode and self subtype
independently classify declarations. A copy constructor or Let takes one
explicit ByRef self parameter. Retained forward subtypes must resolve through
actual canonical links. Compiler-selected H lifecycle relations must agree
with these signatures and identities, including Const roles. The independent
signature inventory prevents deletion of a selected relation from masquerading
as an absent member. Source origin cannot contradict the internal/default-member
attribute. A generated default destructor is distinct from a written empty
destructor, and the latter participates in the rule.

FreeBASIC rejects a ByVal self argument on cloning operators with compiler
error 271. The controller verifies that language boundary instead of inventing
a C++ by-value copy signature in the FreeBASIC policy.

Original type-spelling receipts, complete aggregate blocks and finalized
definitions establish the declaration site and absence boundary. Macro origin
and fresh physical source checks remain mandatory. Missing or contradictory
required metadata refuses atomically before publication.

## Macro option

The new boolean `special-member-ignore-macros` defaults true, following the
original `IgnoreMacros` default. It skips a type only when both aggregate
endpoints have observed construct macro origins. Expanding a type name alone
does not meet this exemption. `--special-member-ignore-macros` and
`--no-special-member-ignore-macros` override configuration. Settings/help and
invalid boolean configuration are checked. This is the relevant upstream option;
the other upstream options concern C++ move/deleted/explicit-default syntax.

## Adoption and proof

The owned module is `build/special-members-work/fb_linter_special_members.bi`.
`build_members_candidate.py` records exact private include/dispatch/description,
catalogue, contract-retention and option/config/help/settings/CLI hooks, with
source/SDK hashes. Generated copies of shared main, catalogue, semantic dispatcher
and contracts are harness material. Apply the recorded changes to current
integration inputs rather than copying those whole files over newer work.

Canonical B73 already provides every required fact, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
No compiler, reader, RTL or code-generation extension or compiler build was
needed. The consumer has a 64-million-unit traversal/publication budget,
bounded shared validators, a conservative 256-MiB scratch/publication bound
and 100,000-finding limit.

`SPECIAL-MEMBERS-READY01.json` is the final immutable packet receipt. It pins
one fixed native image, module, five controllers, three fixtures, original
upstream files, two retained real full models/diagnostics, SDK/producer and
frozen independent helper identities. Final control receipts are
`SPECIAL-MEMBERS-NATIVE02.json`, `SPECIAL-MEMBERS-CONTRACTS01.json` and
`SPECIAL-MEMBERS-EDGES02.json`.

Native controls cover the independently marked six main sites, jobs1/4,
binary/text, Win32/Win64/Linux, include/macro/remap origins, live export and an
empty module. Boundaries cover six sites by default and seven with whole macro
records enabled, both copy qualifiers, private and declaration-only members,
inherited generated operations, canonical aliases, source opaque bodies,
renamed identities, generated type names, suppression, unchanged fix bytes and
disabled semantics. Macro settings/defaults, configuration/CLI precedence and
invalid configuration have focused proof. Thirteen healthy/damaged/reduced
contract controls cover selected member removal/forgery, wrong Const roles,
forged generated origin, type spelling/layout, formal counts and capabilities.

A native executable independently checks explicit copy and Let calls, distinct
object values, destructor counts and legal generated managed-String copying,
and prints `SPECIAL_MEMBERS_RUNTIME_PASS`. All four authored FreeBASIC files
pass strict source lint with zero errors, warnings or info. A single documented
FBL012 line suppression preserves the runtime protocol marker. Source-only lint
is separate from compiler-backed semantic acceptance.

The existing hard-worker pointer-body Operator Let model still reproduces the
shared reader prerequisite under unrelated FBL001 selection. It is not used as
acceptance evidence for this packet. The complete scalar Let bodies in this
packet are accepted by the shared reader and are qualified through the native
tool; that does not resolve or claim acceptance of the separate pointer-body
case. The dedicated integration owner retains that prerequisite.

The ready receipt supplies the exact final count and hashes. Accepted packet
inputs freeze after it passes. No unrelated broad tests were repeated. Combined
and installed acceptance, promotion and inventory credit remain integration
gates; the overall upstream rule campaign remains open.

<!-- end of UPSTREAM-SPECIAL-MEMBERS-HANDOFF.md -->
