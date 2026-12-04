# Native return documentation

Private READY, 2026-10-30. Owner: medium worker
01a11122-c112-7b00-9ebe-3a57f9e92562. Integration owns shared composition,
combined acceptance, official inventory credit and installation.

## Rules

- FBL-DOC-026 requires a structured result description for a native procedure
  that produces a value. It is the FreeBASIC counterpart of Pylint W9011 and its
  retired W9007 alias with missing-return documentation explicitly enabled.
- FBL-DOC-027 reviews return or return-type documentation on procedures that
  produce no value, corresponding to Pylint W9008.

The declared native result determines the distinction. FreeBASIC functions can
supply a result through assignment or an implicit result slot, so searching for
Return statements would be wrong. Native Sub/void operator/setter and constructor
or destructor identities prevent treating output parameters and lifecycle work
as a returned value. ByRef results still produce a result for documentation.

## Grammar and ownership

Accepted comment markers and block spans come from the compiler. Closed original
procedure/header snapshots provide their owners. Prototype and definition
comments join through the actual procedure symbol; overloads stay independent.
A missing-description site prefers the definition. Fresh physical ranges cover
includes, line remapping, source encodings and normal suppression semantics.
SDK inputs are quiet unless selected directly as the current input.

The explicit grammar accepts Doxygen/Epytext/Sphinx return and return-type fields,
Google Returns sections and NumPy underlined Returns sections. Indented field
continuations can include blank paragraphs. A first-line Google type/description
summary is recognized only on an actual property getter. Section titles take
precedence over type labels; parameter documentation is not return documentation.
Native block-comment units retain independent file/example state.

Return-type text alone does not satisfy the description requirement. Empty
return fields need a description as well. This is a deliberate native quality
requirement, stronger than Pylint's marker-presence test for some field styles.
Fenced and Doxygen code/verbatim/UML examples, file-level documentation, comment
strings in code and fblint control metadata cannot supply a result description.
Ordinary prose is not guessed to be structured return documentation.

## Qualification and adoption

- 35 source cases across 14 configurations yield 285 exact observations:
  21 modern-language findings and 18 in each of FBLite, Deprecated and QB.
  Six source encodings, Win64/Win32/Linux64, text/binary models and
  GCC/Clang/LLVM are covered.
- Eleven scope checks cover include/line-remap locations, joined declarations,
  separate overloads, value/void operators, getter summaries, parameter sections,
  REM/block comments, actual suppression, ByRef results, encodings and two roots
  under jobs1/4. Three additional legacy models prove six suffix/DEF typing sites.
- All 24 refusal/policy controls, 24 independent parser cases, two cold/warm
  cache checks and two adoption patch checks pass. Automatic export requests
  the actual declarator facts. Result-cache hits are0/1 with21 findings each.
- All nine changed production BASIC files lint clean. The25 deliberate fixture
  files retain two reviewed encoding advisories. The actual767-include build
  has zero drift and no compiler diagnostics. Twelve consumer postimages are
  relative to the sealed parent; no compiler/schema/reader patch is included.

The packet is `C:\fblint\build\return-doc-work`, based on the sealed translation
parent READY 2D9FC65B. It reuses producer AE86DD5B from the sealed DOC-021 chain.
No new compiler/schema/reader patch is needed. Existing native facts supply the
procedure kind, result and accepted comment/header ownership.

Apply exact consumer postimages to the captured parent chain through integration,
regenerate the registry from the composed source and qualify that actual combined
pair. The private adoption patch is not an application against the concurrently
edited canonical source. This worker changes no shared BASIC/compiler build
input and installs no executable.

## Bounds

This is an explicit structured-documentation policy, not an assessment of prose
accuracy or a rendered Markdown/link resolver. Only written procedure headers
with native mapped ownership supply advice; compiler-generated procedures have
no source documentation requirement. Documentation references outside the joined
native headers are not inferred to contain a return description. No generated
prose, automatic removal or body-flow claim is supplied.

Pylint source and its documentation helpers are pinned at commit
278fc1bec30e8dba13b073e2b43dbb98daacc8cd in UPSTREAM01.json. Public references:
[W9011](https://pylint.readthedocs.io/en/latest/user_guide/messages/warning/missing-return-doc.html)
and [W9008](https://pylint.readthedocs.io/en/latest/user_guide/messages/warning/redundant-returns-doc.html).

End of UPSTREAM-RETURN-DOCUMENTATION-HANDOFF.md.
