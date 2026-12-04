# Nonzero enum Boolean conversions: integration handoff

The existing strict/selected lint `FBL-ENUM-005` now implements the original
`bugprone-non-zero-enum-to-bool-conversion` conversion policy. This packet is
ready for dedicated integration under `build/nonzero-enum-bool-work`. The
original inventory row remains partial until owner acceptance; no credit is
claimed here and the global goal stays open.

The matcher, header, both original tests, documentation, license and matcher
helper definitions are pinned at `adfd81be40d889d9bf44c0bcaea61b52fc52cbd3`. An exact complete
canonical enum member set determines whether a zero enumerator exists. Actual
Boolean destinations, selected formals, returns, defaults, pointer destinations,
IIf expressions, short-circuit conditions and casts supply conversion roles.
Source text and nearby declarations do not choose types or bindings.

Direct enum member references remain exempt. Const aliases and explicit enum
casts are distinct, even when folded to a known value. The upstream direct
reference exemption preserves surrounding groups; the separate bitwise exclusion
ignores groups. Overloaded bitwise results stay quiet, while other selected
operators returning an enum remain eligible. Unevaluated Boolean casts are
reviewed, matching the original matcher; FreeBASIC preprocessor assertions are
not a C++ StaticAssertDecl. Diagnostics name the canonical enum at the conversion
site and keep the native single-site finding format.

`enum-truth-ignore-list` implements the original EnumIgnoreList policy as a
semicolon-separated POSIX ERE list. No colon matches the enum identifier; a
colon selects its qualified name, and leading : or ^: includes the global ::
prefix. :: denotes semantic scopes and BASIC identifier case is insignificant.
Typedef aliases do not replace the canonical enum identity. Empty configuration
or CLI `;` clears the list. Invalid/oversized lists refuse without partial findings.

FreeBASIC permits unnamed zero values. Advice therefore describes declared
states and explicitly preserves this limit, rather than claiming that every
possible runtime value is true. There is no automatic rewrite.

Compiler dependency: `C:\fblint\build\bool-literals-work\BOOL-LITERALS-READY01.json` (`88EE4ED20D32D03844A3C6C5169CC6AA725779867B838D1B86E6B4A9D704DBD2`). Reuse its
two-unit constant-initializer observer patch and capability; do not copy or
rebuild another producer for this packet. The consumer requires complete
constant-initializer targets so typed Boolean constants cannot silently disappear.
That packet documents its SDK relink, optional-fact defaults and bounded baseline
parity. Those limits are inherited; no installed-pair or whole-compiler claim.
This packet changes no compiler source or runtime library.

Qualified identities:

- Consumer: `1EE06C231F45BB4C679BE99B2AEEC95E4809FEBE30C054A3C41C384F06D3B131` (BUILD04).
- Reused producer: `DAD121D8A5F0C750E7E5CFDF6C0292E4E984CFE69CB260A4C5E8DD256DB6548A`.
- Consumer patch: `C0BA449A9F1226E799C013277E2DE37F4A01A95E88B5E43056CAD2EE5A74BC20`.

All 14 native controls pass: 25 exact baseline sites agree
on Win64, Win32, Linux, GAS64 and binary models; original ignore-list modes,
case handling and canonical-alias exclusions agree. Two shape controls pass
eight exact sites each on Win64 and Linux, including scoped enums, fields,
arrays, dereferences, unevaluated casts and selected overloaded operators.
All 18 completeness/staleness/reduced-packet controls
refuse atomically. All 18 configuration, CLI, engine,
profile, include, suppression, physical remap, no-fix and actual two-root jobs1/4
controls pass. Default and configured ignore policies have identical ordered
results at jobs1/4. Four affected BASIC files pass installed strict source lint
0/0/0. The scoped patch currently passes nonmutating applicability checks.
There are 54 focused controls in total, counting lint and patch acceptance.

The patch changes the existing provider, its options/help/explanation and one
documentation row. It moves the provider include after its existing physical
range validator definition; dispatch order, registry, engine ownership, public
IDs and ruleset version do not change. No shared source is replaced by the
private snapshot. BUILD01-03, NATIVE01 and LINT01-02 are superseded prototypes.
The prototype invocation error was a missing-row sentinel treated as a macro
identity; the final code requires a positive expansion ID. Original reference
files and final receipts remain pinned in ENUM-TRUTH-READY01.json.

Dedicated integration owns application with the compiler dependency, combined
build/qualification, installation and inventory credit. Shared implementation
inputs, installed images, peer reservations and earlier READY packets remain
untouched. No unrelated broad suite was run.

<!-- end of UPSTREAM-NONZERO-ENUM-BOOL-HANDOFF.md -->
