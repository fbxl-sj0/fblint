<!--
    Project: fb-linter compiler-owned method policies
    File: OVERRIDE-MARKER-CHECKS.md
    Purpose: Explain missing-OVERRIDE advice and its compiler evidence.
    Responsibilities: Marker receipts, reporting sites, policy and exclusions.
    This file intentionally does NOT prescribe an automatic API rewrite.
-->
# Explicit override checks

`FBL-METH-006` is enabled by the style profile or explicit selection. It advises
adding `OVERRIDE` to a TYPE declaration that actually overrides a base method
but did not contain the contextual marker after macro expansion.

The resolved base-method identity and the written marker are independent
compiler facts. Schema 27's extensible `K symbol <id> written-override <0|1>`
receipt comes from the declaration parser. A macro alias expanding to OVERRIDE
counts as written; an empty macro does not. The linter never searches a header
for that word or treats recognition of a method as evidence for all policies.

Implicit overrides, abstract prototypes, property getters/setters, operators,
private/protected methods and overriding destructors are checked. Constructors,
new/static methods, unrelated overloads and generated compiler procedures are
excluded. `--override-ignore-destructors` and TOML
`override-ignore-destructors = true` skip destructors; the default is false.
`--no-override-ignore-destructors` restores them. This is independent of the
visibility policy's `override-check-destructors` setting.

Findings use compiler-bound names in prototype occurrences, not body names.
OVERRIDE belongs in the TYPE declaration, not an out-of-line implementation.
An expanded/nonphysical name uses an explicitly described owning-type anchor
or an unlocated root if no physical type declaration exists. Included headers,
decoded suppressions, Unicode columns and all six supported encodings retain
their real declaration sites.

Older exporters may omit the receipt. Absence means unknown, not false. The
optional style check stays quiet for incomplete coverage; explicit selection
reports analysis failure and emits no partial root findings. Invalid flags,
foreign/nonprocedure subjects and contradictory duplicates invalidate evidence.

No API is changed automatically. In particular, VIRTUAL is preserved because
the C++ transformation that removes it is not a valid FreeBASIC adaptation.
The FreeBASIC equivalent covers clang-tidy's modernize-use-override and its
cppcoreguidelines-explicit-virtual-functions alias, not C++ final or multiple
inheritance behavior absent from this language.

The regression suite checks parser receipts, overloads, macros, native dispatch,
Windows/Linux models, suppression, configuration and malformed transports.
Native compiler tests also keep declaration initializers out of body phases.

<!-- end of OVERRIDE-MARKER-CHECKS.md -->
