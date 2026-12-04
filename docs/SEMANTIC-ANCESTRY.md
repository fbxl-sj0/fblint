<!--
    Project: fb-linter design policies
    File: SEMANTIC-ANCESTRY.md
    Purpose: Document the compiler-owned ancestor budget and framework policy.
    Responsibilities: Counting boundaries, configuration, reporting and limits.
    This file intentionally does NOT recommend automatic inheritance changes.
-->
# Ancestor budget

`FBL-DESIGN-006` is an opt-in design warning, enabled by the style profile or
explicit rule selection. It follows canonical compiler base-type identities,
not the spelling of an `Extends` clause. The default maximum is seven source
ancestors; zero disables the check. FreeBASIC has single inheritance, so no
Python multiple-inheritance or MRO policy is imported.

Compiler-provided roots do not count. A source type named `Object` still counts:
the compiler's origin field makes that distinction. Aliases, namespaces,
nested/local types and string-compatible inheritance retain their real bases.

## Framework roots

```toml
[tool.fblint]
max-ancestors = 7
ignored-parents = "Framework.Component; Other.Root"
```

The equivalent command-line option is `--ignored-parents "Framework.Component,
Other.Root"`. Commas and semicolons separate names; outer item whitespace is
trimmed. Matching is exact and case-insensitive, like FreeBASIC names. These
are qualified type names, not regular expressions, short-name wildcards,
linker aliases or typedef names. The policy follows canonical namespace/type
owners. A local type can be qualified by its written procedure; unnamed
lexical scopes and the generated main routine add no name component.

When a parent matches, that parent and all its ancestors stop contributing
to the descendant's count. The matching type's own count is unchanged. For
example, ignoring `Framework.Root` makes an immediate child have zero counted
ancestors, and that child's child have one. Another namespace's `Root` is
unaffected. An alias that resolves to the ignored type crosses the same
boundary, even though the alias name itself is not a matchable parent identity.

CLI configuration replaces the TOML list. The default list is empty;
`--show-settings` exposes its normalized form. A separator-only CLI list
clears a configured list. The list is bounded to 16,384 characters, and
ownership traversal has a bounded work budget. An unavailable or damaged
identity graph is not treated as a zero count.

## Declaration sites and safety

Validated compiler `B` declaration spans supply the finding's location,
including wide-encoded source and non-ASCII prefixes. Source text is not
reparsed to prove a type name. A wholly expanded type may have no physical
declaration span; it is reported at root line/column zero with that limitation
and the compiler's type name in the message. This is not an editable range.

Root and included-source suppression comments use decoded source lines.
Identical included declarations are deduplicated across independently
compiled roots. No type layout, base class, dispatch or public API is rewritten.

Every base edge is validated even when a parent is ignored. A cycle or missing
base invalidates its dependents, not an independent valid chain. Required
semantic analysis fails on such damage instead of reporting success after
silently applying an exclusion. Without usable compiler facts the rule keeps
its existing quiet optional behavior; callers that need a semantic quality
gate should pass `--require-semantic`.

Regression coverage is in `test_ancestor_depth_rules.ps1` and
`test_ancestor_policy.ps1`. It distinguishes native Windows execution from
Linux frontend-model checks. Neither suite installs a compiler or keeps
successful scratch.

<!-- end of SEMANTIC-ANCESTRY.md -->
