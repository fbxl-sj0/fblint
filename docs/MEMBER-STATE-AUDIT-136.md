<!--
    Project: fb-linter upstream audit
    File: MEMBER-STATE-AUDIT-136.md
    Purpose: Describe independent member-state and written virtual-default policies.
    Responsibilities: Policy boundaries, configuration and qualification evidence.
    This file intentionally does NOT prescribe layout changes or infer getter callability.
-->

# Member state and virtual defaults

Ruleset 2026.10.136 separates four API-design claims that need different
compiler evidence. Each policy is opt-in or enabled by the style profile.
None changes visibility, object layout, defaults or property interfaces.

| Rule | Compiler evidence and policy |
| --- | --- |
| FBL-DECL-028 | A non-private instance field belongs to a non-union Type with a user-declared instance method. Const-qualified, pointer, array, bitfield and promoted fields are included. Plain records, static-only utilities, private fields and static members are excluded. |
| FBL-DECL-032 | Public storage is exposed directly: public fields, public static members and exported module variables. Plain records, unions and read-only variables are included. Constants, private/protected storage, hidden module variables and locals are excluded. |
| FBL-API-013 | An original parameter declaration writes an initializer on a virtual, abstract or overriding method. Original prototype/body facts retain writing that canonical merging discards. Nonvirtual and nested callback defaults, inherited unwritten defaults and descriptor `ANY` are excluded. |
| FBL-API-024 | A public setter has no getter of the same name in its owning Type. Any getter satisfies existence, including private, protected and differently indexed getters. Setter overloads produce one finding. |

A variable named `PrivateValue` is not private unless its compiler-owned
access actually says so. Conversely, a private static member definition may
need public linker visibility without becoming a public source member.
Ordinary module and local variables can also have `public` visibility text
without the `PUBLIC` linkage bit. The storage policy handles these cases
separately rather than applying one visibility predicate to all symbols.

FBL-API-024 does not replace FBL-API-019. Getter existence and public read
callability are independent: a private or differently indexed getter can
satisfy the former while failing the latter. FBL-DESIGN-012 similarly remains
the explicit restriction on all written defaults, independently of virtual
dispatch.

## Field exemptions

The instance-field policy supports both
[upstream configuration options](https://clang.llvm.org/extra/clang-tidy/checks/misc/non-private-member-variables-in-classes.html):

- `--exposed-fields-ignore-public` exempts public fields but not protected fields.
- `--exposed-fields-ignore-all-public` exempts Types whose instance fields are all public.
- Both default to false and have corresponding `--no-...` switches.
- Config keys are `exposed-fields-ignore-public` and `exposed-fields-ignore-all-public`.

These exemptions affect only FBL-DECL-028. They do not suppress the independent
public-storage policy. Complete declared-field membership is required before
an all-public Type can be established.

## Source ownership and safety

Native declaration bindings and original formal spans supply physical sites.
Includes retain their physical paths, `#line` does not become an editor path,
and generated declarations use their introducing macro invocation. An
unlocated original formal is reported honestly instead of inventing a token.
Decoded source verification retains UTF-16 editor columns across supported
file encodings and shares the established suppression handling.

Identity, work and source-size limits bound analysis. Field-membership and
accessor-owner checks precede publication; incomplete selected evidence is an
analysis failure rather than a clean result. The policies do not offer
automatic API edits.

The [LLVM matcher](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/misc/NonPrivateMemberVariablesInClassesCheck.cpp)
does not exempt const fields. Its cppcoreguidelines check is an alias of the
same policy. The
[virtual-default matcher](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/google/DefaultArgumentsCheck.cpp)
and Rubberduck's pinned
[public-storage](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/EncapsulatePublicFieldInspection.cs)
and [getter-existence](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/WriteOnlyPropertyInspection.cs)
predicates establish the four separate review boundaries. FreeBASIC has no
intrinsic VBA form-control declaration class to exempt.

## Qualified checkpoint

The [qualification receipt](UPSTREAM-AUDIT-MEMBER-STATE-136-QUALIFICATION.json)
records **719 to 714 open**, with 415 deferred, 299 partial and 261 mapped
entries. Five complete catalog reviews correspond to four independent
policies; the cppcoreguidelines alias is not another analysis. No entry was
reclassified as inapplicable.

All 62 product cases and 16 affected suites pass on the same private image,
including Windows/Linux profiles, six encodings and native 32-bit Windows and
Linux frontend models. These are compiler/frontend checks, not native Linux
execution or a fresh complete 131-suite aggregate. FBC and the shared linter
installation are unchanged. One source-only snapshot and one linter build
cover the production changes; expectation, configuration and suppression
harness corrections did not require another build.

The installed lint skill checked all 13 changed FreeBASIC inputs: zero errors
and 58 warnings. Retained advice covers SDK include cycles, existing large
dispatch/parser routines and long description lines, shared contract tables,
intentional fixture storage, a sensitive-text example in help, and the branch
counts in the two guarded policy consumers. Their validation and publication
sections remain together to keep refusal boundaries visible. These warnings
do not justify changing correct API behavior or weakening the checks.

Five reproducible frontend C files were removed, totaling 9,299 bytes.
Source, semantic models and the qualified binary remain available.

<!-- end of MEMBER-STATE-AUDIT-136.md -->
