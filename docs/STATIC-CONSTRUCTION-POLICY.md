<!--
    Project: fb-linter upstream audit
    File: STATIC-CONSTRUCTION-POLICY.md
    Purpose: Record the global construction policy and its compiler prerequisites.
    Responsibilities: Scope, native facts, compatibility and qualification limits.
    This file intentionally does NOT claim installation or whole-tree qualification.
-->

# Static object construction

`FBL-GLOB-011` implements the useful FreeBASIC scope of clang-tidy's
[`fuchsia-statically-constructed-objects`](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/fuchsia/StaticallyConstructedObjectsCheck.cpp).
It is an optional `udt` policy, enabled by explicit selection or the style
profile. It does not offer an automatic fix.

The rule reports accepted objects with global static storage whose initializer
actually selects a constructor. That includes explicit, copy, default and
compiler-generated nontrivial construction, arrays, namespace objects,
out-of-type static-member definitions, and inferred `VAR` declarations.
Primitive and constructor-free objects, `ANY` initialization, pointers,
reference bindings, automatic locals and procedure-local or lexical-scope
statics are not findings.

`PUBLIC DIM` and `PUBLIC VAR` without `SHARED` can still have native global
storage. Their construction can occur in the main body. The policy concerns
storage lifetime, not a claim that every constructor runs before main.
Ordinary module-level `DIM` and `VAR` without persistent storage remain quiet.
FreeBASIC has no constexpr constructor exemption. Its rejection of global
pointer `NEW` initializers and `COMMON` objects with constructors is retained;
invalid syntax is not counted as supported policy coverage.

## Compiler facts added

The full schema-27 model advertises `implicit-construction-inputs`. A selected
construction writes a `K symbol <owner> construction-observation:<ordinal>`
record. The ordinal is module-local; the payload has six tab-separated fields:

| Field | Compiler fact |
| --- | --- |
| 1 | Selected constructor symbol identity |
| 2 | Constructed native type identity |
| 3 | Default, initializer, new, argument or return constructor kind |
| 4 | Original statement identity |
| 5 | Physical source-context identity |
| 6 | Macro invocation identity, or zero |

Each module closes with
`K symbol <global namespace> construction-observation-count:<module>`.
The exporter captures owner relationships before the legacy `I` path checks
physical coordinates. Expanded declarations therefore retain their variable
owner without inventing a replacement-token binding range. Reduced models do
not claim the full capability or publish these observations.

In `cAutoVarDecl`, accepted variables now export their actual declaration
binding, source origin and `var` grammar group. Each member has written type
`inferred` and initializer kind `2`; an accepted `VAR` cannot omit its
initializer. The two private initializer helpers export the native selected
constructor before TYPEINI lowering loses the variable/call relationship.
Reference declarations retain their separate binding behavior.

The independent reader and linter declaration reader accept this explicit
grammar kind. Native keyword `309` is `VAR`; missing VAR groups are rejected
even when the remaining stream counts have been rebalanced. Inferred typing
is not legacy implicit `DIM` typing. The existing `FBL-DECL-016` VAR exclusion
is preserved, so new compiler facts do not silently widen that older policy.

Compiler source changes are limited to
`src/compiler/tooling/semantic-model.bas` and the inferred-declaration path in
`src/compiler/parser/declarations/parser-decl-var.bas`. The native regression
fixture is `tests/semantic-sidecar/inferred-construction.bas`, exercised by
`test_inferred_declarations_keep_source_and_constructor_ownership`.
These changes and the consumer reader updates must travel together when the
compiler improvements are propagated to another checkout.

## Validation and operating limits

Native constructor flags, canonical symbol owners, storage, statement and
source ownership establish findings. Variable and type spellings are not
recognition predicates. Physical declaration openings are used; only a macro
that expands the opening itself moves the diagnostic to its invocation.
Included files, logical `#line` remapping and decoded UTF-8/16/32 ranges retain
their real physical sites. Shared header findings are deduplicated.

The consumer grows from actual bounded observations, not advertised counts.
Module closure, independent legacy selections and macro references detect
omissions. Unavailable, malformed, contradictory, stale or excessive evidence
refuses before publishing a partial batch. A zero-finding model must also
have fresh source bytes. Suppression consumption and unchanged fix bytes are
tested.

The final scoped receipt is
`UPSTREAM-AUDIT-STATIC-CONSTRUCTION-151-QUALIFICATION.json`. Its gates use one
pinned linter image and the private `fbc-audit-construction.exe` producer:
58 focused policy cases, 29 independent fact checks, five native compiler
contracts, product CLI and the adjacent default/declaration suites.
Generated program bytes match full export, disabled export and the earlier
compiler across GCC, Clang, LLVM and GAS64 for Windows and Linux frontends,
including inferred declarations. Existing typed-declaration `I` selections
are unchanged; VAR adds previously missing selections.

The installed compiler and linter are not replaced. Linux evidence is
frontend/emission qualification, not native Linux execution. Source-read pins
and any later shared-source drift are recorded separately. Neither this
target nor the migration proves whole-tree or combined-release qualification.
Qualification scratch is bounded and removed; no alternate source tree or SDK
copy is used. Nine earlier owned probe outputs remain in `audit-tools` because
the tool rejected their guarded deletion before executing it. They total
3,815,011 bytes and are generated data, not source or required qualification
inputs. Do not claim they were removed or retry through another mechanism.

<!-- end of STATIC-CONSTRUCTION-POLICY.md -->
