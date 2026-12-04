<!--
    Project: fb-linter declaration naming
    File: DENIED-NAME-CHECKS.md
    Purpose: Describe the compiler-owned FBL-NAME-008 policy.
    Responsibilities: Declaration scope, configuration, source proofs and tests.
    This file intentionally does NOT promise automatic API renaming.
-->
# Configured denied names

FBL-NAME-008 is style or explicit-selection advice. Strict and portable profiles
do not enable it automatically. It uses actual selected-build compiler identities,
not fixture names, declaration-looking text or a second FreeBASIC parser.

## Configuration

`disallowed-names` defaults to `foo;baz;quux`. The other three settings default
to empty. CLI options have the same names with a `--` prefix:

- `disallowed-names`: exact case-insensitive names.
- `disallowed-name-patterns`: case-insensitive POSIX extended regular expressions.
- `allowed-names`: exact exemptions.
- `allowed-name-patterns`: regular-expression exemptions.

Allowances take precedence over both denied lists. A CLI list replaces its
configured counterpart, rather than appending. Lists are semicolon-separated;
empty items are ignored and `;` clears a list. BASIC type suffixes are normalized.
Accepted legacy dotted variable names remain distinct names.

Patterns must match at the beginning of a name, not at an arbitrary substring.
For example, `bad` matches `badOne`, but not `notbadOne`; `bad$` requires the
complete name. TRE supplies POSIX extended syntax, not Python's regex syntax.
Each pattern list is bounded to 128 entries and 16,384 input characters.
Malformed syntax or oversized configuration is an operational error, not a
quietly ignored policy. Compiled patterns are released after each scan.

## Declaration scope

Source-owned variables, constants, fields, namespaces, types, type aliases,
enums, enum constants, ordinary procedures, properties and macro declarations
are checked. Actual body-formal variables are checked using G slot identity and
original DCL parameter-definition receipts. Prototype/callback parameter names
alone are not body bindings. Canonical H relations prevent replaced identities
from being reported twice; namespace reopening likewise does not multiply advice.

Compiler temporaries, hidden storage, implicit receivers and inherited method
names/parameters are excluded. Source-owned foreign aliases, EXTERN and exported
interfaces impose an external naming contract on their descendants. A compiler-
generated module initializer alias does not make ordinary source locals foreign.
Locals inside an override are still project-owned names and can be checked.
Inactive source and expansion-only declaration spellings stay quiet.

This is a naming convention, not a claim that a name breaks the program. No fix
renames a declaration, changes linkage or rewrites references.

## Source evidence and failure behavior

Physical names require LOC, SRC and fresh FILE bytes/digests. Binding occurrence
ordinals, not symbol IDs, identify B locations. Original unnamed/prototype slots
are not substituted for actual definition names. Decoding preserves UTF-16 editor
columns across UTF-8, UTF-16 and UTF-32 files, including supplementary characters.
Independent LOC mapping handles physical source after `#line`.

Generated or implicit names without a physical declaration retain the existing
honest fallback: a real compiler-bound use, an owning source header/body, or an
explicitly unlocated root finding. Such an anchor is not a fabricated name span.
Macro replay receipts exclude expansion-only physical spellings.

Ownership, source verification and publication share bounded work. Cyclic owners,
missing required spans and stale bytes fail before this family's findings are
published. Source verification permits at most 4,096 files and 64 MiB of bytes.
Explicit selection or required semantics fails with exit 2 when its required
model is unavailable; disabling semantics does not invent source-text findings.

## Qualification

Ruleset 2026.10.063 passes 75 focused cases and all 238 existing symbol-policy
cases. The seven-suite pinned gate also covers 66 prototype-name, 51 namespace,
24 suppression cases, CLI behavior and semantic status. Native fixture output
remains 31. Installed smoke reports 19/20 sites with/without suppression.
The suite includes both target models, six encodings, headers, renamed controls,
all dialects, regex/exemption precedence, configuration bounds and damaged models.

Native runtime-checked compilation, Linux x64 and Win32 frontend checks pass
without diagnostics. Linux checks are not native Linux execution. FBC was not
rebuilt. The aggregate now contains 61 suites; a fresh full rerun is not claimed.
See `UPSTREAM-AUDIT-063-INSTALL.json` for immutable hashes and qualification logs.

<!-- end of DENIED-NAME-CHECKS.md -->
