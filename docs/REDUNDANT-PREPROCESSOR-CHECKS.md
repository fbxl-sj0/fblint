# Redundant preprocessor guards

Ruleset `2026.10.105` adds explicitly selected `FBL-PP-006`. It is off in
default profiles and never deletes a guard or its contents.

```text
fb_linter --compiler <compiler> --select FBL-PP-006 source.bas
```

The starting point is clang-tidy's
[readability-redundant-preprocessor](https://clang.llvm.org/extra/clang-tidy/checks/readability/redundant-preprocessor.html)
check. Its [implementation](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/readability/RedundantPreprocessorCheck.cpp)
compares spelling against stored opening directives. FreeBASIC requires more
care: `#Ifdef` can resolve an ordinary language symbol, not just a macro.

## Evidence required

The accepted schema-27 `PPB`/`PPD` records provide actual branch ancestry and
compiler decisions. The check does not reconstruct a conditional stack from
source text. An ancestor must have been evaluated, true and selected. An
`#Else` branch does not inherit its group's original opening condition.

For evaluated `#If` and `#ElseIf`, the final parser expression in the native
decision interval supplies the condition endpoint. A macro-leading fold can
also use its terminal physical operand when that endpoint agrees with the
final expression and consumed decision token. For defined-name guards,
the actual `PPT` lookup supplies the endpoint, resolved symbol and presence.
Fresh `FILE` hashes, matching source occurrence/configuration and mapped
`LOC` ranges are required before publication.

Original condition spelling is read from the directive's physical end to
that native endpoint. The shared source reader handles nested comments and
continuations. It preserves literal contents and case inside literals.
Different strings are not equated merely because both expressions folded
to true. Resolved references, defined-name probes and ordinary macro
definition/result identities must also match.

A same-kind match implies a true guard inside the selected ancestor.
Opposite `#Ifdef`/`#Ifndef` kinds with the same lookup imply a false guard.
The native child decision must agree with that relation.

## Mutation barriers and scope

Between the ancestor decision and child directive, any `ML`, `MI`, `PPS`,
new source occurrence, or symbol declaration stops the proof. These are
conservative barriers, including unrelated definitions. Inactive source is
important: the compiler does not emit a mutation event for a skipped
`#Undef`. No conclusion is drawn through that skipped span.

Callback macro conditions are excluded because they can inspect source
position, counters or compiler state. Generated conditional directives and
macro expressions whose physical final endpoint was lost also stay quiet.
An inactive parent has no evaluated condition to compare. This is advice
about the selected compiler build, not an exhaustive configuration analysis.

The upstream entry remains partial. Lost macro endpoints and conservative
barriers still prevent some useful reports. They are not treated as complete
coverage or replaced with a physical-line approximation.

## Safety and verification

Analysis is synchronous and model records are read-only. Per-run indexes
are bounded to one million rows and 250,000 branches. Source slices and
length-prefixed condition identities are limited to 64 KiB, with a shared
268,435,456-unit work budget. A detected operational failure discards the
whole pending finding set.

Reports use physical UTF-16 coordinates, including `#Line` remapping and
BOM-declared UTF-8/16/32 sources. Shared decoded suppressions and finding
deduplication apply. `--fix` and `--fix-dry-run` cannot rewrite this rule.

The fixed compiler is used only to build and test the linter. FBC source,
compiler images and shared installations are not modified. Qualification
results and exact regression counts belong in the `.105` qualification
receipt; this document is not a passing receipt. The dedicated suite passed
79 cases and 45 independent native frontends. Eight additional dialect/target
controls verify 64 exact true/false relations for defined-name ElseIf forms.
All 15 affected suites passed. These were Windows/Linux frontends, not a
native Linux linter execution or a full 104-suite aggregate run.

<!-- end of REDUNDANT-PREPROCESSOR-CHECKS.md -->
