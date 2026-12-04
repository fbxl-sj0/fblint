<!--
    Project: fb-linter
    File: EXPLICIT-CAST-POLICY.md
    Purpose: Document the independent all-explicit-cast restriction policy.
    Responsibilities: Upstream scope, compiler facts, reporting and qualification.
    This file intentionally does NOT claim that every cast is unsafe.
-->

# Explicit cast review

`FBL-NUM-047` is opt-in. It reports every accepted C* numeric cast, `CAST`
or `CPTR` represented by the compiler's original cast-input receipts.
It does not extend `FBL-NUM-024`: possible numeric loss and a project's
restriction on explicit conversions are independent policies.

The original Clippy
[as_conversions implementation](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/clippy_lints/src/as_conversions.rs)
reviews casts even when lossless or harmless. Its
[tests](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/tests/ui/as_conversions.rs)
include nested pointer casts and external procedural-macro exclusions.
FreeBASIC has no Rust procedural macros. Accepted BASIC macro expansions
use the real invocation name as their reporting site, including definitions
in included source. Several casts in one invocation share one advice site;
that site is not an editable expansion range.

## Independent source policy

Same-type, widening, narrowing, Boolean, enum, data-pointer and
procedure-pointer conversions all participate. Selected user conversions
are included because the rule reviews explicit syntax, not built-in loss.
Calls, fields, array indexes, dereferences, constant expressions, nested and
sized casts retain their original typed input identities. Casts in
unevaluated `SIZEOF` or `TYPEOF` operands still count as written casts.
Implicit conversions, inactive source, string formatting intrinsics and
ordinary functions with cast-like names do not acquire an EX cast receipt.

Example:

```text
fb_linter.exe --select FBL-NUM-047 --require-semantic source.bas
```

Use project suppressions to document deliberate conversion boundaries.
The diagnostic makes no overflow, alias-safety or conversion-removal claim,
and does not offer an automatic repair. Default profiles remain unchanged.

## Complete facts and honest sites

The consumer requires complete explicit-cast and parsed expression/macro
coverage, exact original/result E and NT facts, fresh FILE bytes and
validated physical LOC ranges. The compiler supplies eligibility; the
small physical keyword check only verifies reporting consistency.
QB's actual intrinsic aliases and the target's type widths are retained.

All findings are staged before publication. Missing capabilities, damaged
types or origins, stale source, reduced exports and exceeded work bounds
produce an operational failure without partial cast findings.
Scratch is per-root and synchronous. It never modifies the shared model,
and publication keeps the ordinary source-local suppression contract.

The shared expression-origin helper also uses a mapped invocation-name LOC
to stop macro ancestry. `#line` can clear MI's legacy physical flag while
the actual invocation still has validated physical bytes. Discarding that
invocation was a consumer bug, not a missing compiler fact. No compiler
change or rebuild was needed.

## Qualification

Checkpoint `.192` uses one private candidate and the already-qualified
`.189` producer. `UPSTREAM-AUDIT-EXPLICIT-CAST-192-QUALIFICATION.json` is the
completion gate, with exact image/source hashes and linked receipts.
The focused controller checks Windows 32/64-bit and Linux frontends,
GCC and GAS64 emission equality, original cast coverage, atomic refusals,
source encodings, compatibility dialects, includes, `#line`, suppressions
and unchanged numeric-loss/same-type/pointer neighbors. The existing full
rounding controller, core CLI and installed static linter are separate gates.

The final exact image passes 29 focused controls, including nine damaged or
reduced-model refusals. Each of the four independently read frontend models
contains 43 original casts and 42 reporting sites, with full/off emission
equality. Both compatibility dialects report ten sites. All 23 neighboring
numeric-loss/same-type findings are unchanged. The existing full rounding
controller passes 79 cases and 43 independently accepted native frontends.
Core CLI and seven-file static lint pass with zero errors and 83 reviewed
advisories: 77 in the existing main module, four in the shared contract module,
one in shared constant state and one QB module-policy advisory.

Installed binaries are preserved. This is focused product qualification,
not native Linux execution, whole-tree CI or a combined installed release.

<!-- end of EXPLICIT-CAST-POLICY.md -->
