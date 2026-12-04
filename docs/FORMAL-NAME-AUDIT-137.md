<!--
    Project: fb-linter upstream audit
    File: FORMAL-NAME-AUDIT-137.md
    Purpose: Document original declaration and override parameter-name policies.
    Responsibilities: Independent comparisons, configuration and evidence boundaries.
    This file intentionally does NOT prescribe automatic API renaming.
-->

# Original formal name contracts

FBL-API-012 and FBL-API-015 now compare names supplied by the compiler's
original declaration records. Canonical slots establish identity, while
original names and roles preserve what each prototype or definition wrote.
Neither check scans a header to reconstruct its signature or guesses an
override from spelling.

## Declaration consistency

FBL-API-012 compares original declarations of the same compiler-defined
formal. A named definition supplies the reference name when available;
otherwise a named prototype does. Findings identify the differing original
declaration, so a prototype is normally reported when it disagrees with a
definition.

The [LLVM policy](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/readability/InconsistentDeclarationParameterNameCheck.cpp)
permits complete-name prefixes and suffixes by default and supports strict
matching and macro exemptions. The FreeBASIC counterpart provides:

- `--declaration-names-strict` requires equal names rather than permitting prefixes or suffixes.
- `--declaration-names-ignore-macros` defaults true. Its negative switch includes generated names.
- Both booleans have matching config keys and explicit negative CLI switches.
- BASIC case differences remain equivalent in both modes.
- Unnamed slots and keyword-shaped prototype names are exempt. The latter cannot be written as body parameter identifiers.

## Inherited interface consistency

FBL-API-015 compares original interface names once per inherited formal slot.
A named FreeBASIC prototype describes that interface; a definition supplies
the name when no named prototype exists. FBL-API-012 independently reviews
the prototype/definition split. Native override and virtual-slot identities
exclude unrelated overloads and hidden receivers.

The [Pylint comparison](https://github.com/pylint-dev/pylint/blob/main/pylint/checkers/classes/class_checker.py)
exempts dummy names on either side. `--override-dummy-names-rgx` supplies an
initial-match PCRE2 expression, with the same config key. Its default is:

```text
_+$|(_[a-zA-Z0-9_]*[a-zA-Z0-9]+?$)|dummy|^ignored_|^unused_
```

Matching follows BASIC's case-insensitive names. `(?!)` disables exemptions;
an empty expression exempts every name. Unnamed and keyword-shaped interfaces
remain exempt. Unlike Python, FreeBASIC calls these formals positionally, so
this finding identifies documentation drift, not a keyword-call failure.

## Locations and failure behavior

Compiler-owned ranges retain included files, physical locations under
`#line`, continuation lines and decoded editor columns. Generated names use
their introducing macro invocation. Positive macro identities are distinct
from the negative sentinel used when a macro record is absent.

Source hashes, original receipt membership, canonical ownership and inherited
slots are validated before publication. Missing original role/name/span
evidence refuses selected analysis rather than returning a clean result.
Work and identity budgets bound collection; regex nesting, match and depth
limits bound project configuration. Each root owns and releases its regex
handles. No automatic rename changes API spelling or implementation uses.

## Qualified checkpoint

The [qualification receipt](UPSTREAM-AUDIT-FORMAL-NAMES-137-QUALIFICATION.json)
records **714 to 712 open**, with 415 deferred, 297 partial and 263 mapped
entries. These are two independent complete reviews, not aliases or
inapplicability decisions.

All 61 product cases and 16 affected suites pass on the same private image.
The product matrix includes six encodings, legacy dialects and 32-bit Windows
and Linux frontend models. The original selected gate retains one failed
unnamed-parameter fixture: its semicolon suppression was invalid on both the
previous qualified image and this image. The corrected fixture uses the
supported reason syntax. Only its affected suite was rerun; the other fifteen
passing results were retained. This is not native Linux execution or a fresh
complete 132-suite aggregate.

The installed lint skill reviewed all ten changed FreeBASIC inputs: zero
errors and 39 warnings. Retained advice concerns existing include cycles and
shared contract caches, large dispatch routines, long explanation strings,
an intentional Unicode fixture, deliberate test suppressions checked by an
external controller, an unguarded fixture header and the guarded contract
consumer's branch count. Its validation and atomic publication remain in one
routine so refusal boundaries remain visible.

Three builds reused one source-only snapshot and one candidate path; there
is no executable backup chain. Three reproducible frontend C artifacts were
removed, totaling 11,017 bytes. Source, models and the qualified candidate
remain. FBC and the shared linter installation are unchanged.

<!-- end of FORMAL-NAME-AUDIT-137.md -->
