<!--
    Project: fb-linter
    File: NAMESPACE-CHECKS.md
    Purpose: Describe the compiler-owned immediate-parent namespace policy.
    Responsibilities: Scope, source evidence, exclusions and verification.
    This file intentionally does NOT prescribe API renaming or scope flattening.
-->
# Repeated immediate-parent namespace names

FBL-NAME-009 is style-profile or explicitly selected advice. It checks whether
a named source namespace has the same canonical name as its immediate named
namespace parent. FreeBASIC compares identifiers without case sensitivity.

```freebasic
namespace Storage.Storage
end namespace
```

The compiler identifies the two distinct namespaces and their parent relation.
The repeated inner name is reported once for that actual namespace, at its
first verified physical declaration. Reopening the same namespace does not
create another claim. Different namespaces with the same short name remain
independent.

This is the useful FreeBASIC analogue of Clippy's
[module_inception](https://rust-lang.github.io/rust-clippy/stable/index.html#module_inception).
FreeBASIC namespaces do not have Rust's private-module distinction. This rule
does not claim to implement module-name prefixes, enum names or field naming.

## Evidence and exclusions

Canonical compiler symbol classes and T owners establish namespace identity.
B declaration observations are indexed by occurrence, not by symbol ID.
Their separate LOC binding receipts resolve to physical SRC and FILE records.
The current file size and SHA-256 digest must still match the exported bytes.
Report columns are one-based UTF-16 positions, including encoded source and
supplementary characters preceding the namespace on the same line.

The older B physical flag is not sufficient: it is false after #line even
when the compiler independently proves a physical LOC mapping. The rule uses
that verified mapping instead of a logical filename or line number. Explicit
MR binding or declaration-expansion receipts identify generated names. Macro
spelling is not treated as a physical declaration to rewrite.

These cases stay quiet:

- A reopening of an already reported namespace.
- A grandparent name repeated under a differently named immediate parent.
- A prefix or suffix match rather than the same canonical name.
- A type or procedure, even when its name resembles its enclosing namespace.
- An anonymous parent, generated namespace name or inactive source branch.

Aliases do not change canonical namespace naming. A configured alias is not
automatically renamed. Existing narrow rule suppression is honored at the
actual physical source location.

Missing declaration or mapped-location evidence is not successful absence.
Explicitly requested analysis fails with operational exit 2 and publishes no
partial findings. The consumer bounds work to one million steps, verified
source files to 4,096 and aggregate verified bytes to 64 MiB. Cyclic ownership,
stale source and unsupported coordinates also fail closed. Compilerless mode
does not infer namespace structure from source text.

There is no autofix. Flattening a namespace or changing its name can alter
lookup and source compatibility, so the advice requires human review.

## Verification

Ruleset 2026.10.062 passes 51 focused cases. The matrix includes exact root
and included-header sites, qualified nesting and reopenings, aliases, macro
exclusions, renamed fixtures, physical #line remapping, suppression, six source
encodings, Windows and Linux semantic models, all four dialects, native access
and deliberately missing, unverified, stale or cyclic evidence. QB has a quiet
control because it does not support namespace declarations.

Installed smoke reports seven findings with suppression and eight without.
The native fixture still prints 17. The prototype-name suite retains all 66
passing cases. Five affected suites pass the final candidate; Linux x64 and
Win32 frontend compilation also pass without diagnostics. This is not a fresh
full 60-suite aggregate pass or a claim of native Linux execution.

The first unpublished candidate incorrectly skipped a physically written
namespace after #line. Its failed gate remains recorded. The corrected image
uses explicit macro evidence and independent physical LOC mapping; FBC itself
was not changed or rebuilt for this pass.

<!-- end of NAMESPACE-CHECKS.md -->
