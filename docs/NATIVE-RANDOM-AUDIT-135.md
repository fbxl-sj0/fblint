<!--
    Project: fb-linter upstream audit
    File: NATIVE-RANDOM-AUDIT-135.md
    Purpose: Record the native predictable-generator policy.
    Responsibilities: API identity, selected CRT mode, review limits and qualification.
    This file intentionally does NOT infer security intent or certify a generator.
-->

# Native predictable generator policy

Ruleset 2026.10.135 adds opt-in `FBL-NUM-045` for actual C `rand` calls
and explicit FreeBASIC CRT-generator selection. One generator-quality policy
and its two CERT aliases close three catalog reviews: 722 to 719 open.
Seed choice is an independent question; its three reviews remain partial.

[Clang's predictable-rand check](https://clang.llvm.org/extra/clang-tidy/checks/misc/predictable-rand.html)
reviews use of `std::rand` and corresponds to CERT MSC30-C and MSC50-CPP.
FreeBASIC exposes the corresponding C function through native imports. The
diagnostic reviews statistical quality and predictable output without claiming
that a game needs cryptographic randomness or that all FreeBASIC generators
use C `rand`.

## Required compiler evidence

An imported `rand` call requires a body-free C binding, a compatible calling
convention, no hidden receiver or indirect target, no arguments and a signed
32-bit C int result. Renamed imports retain their actual native alias.
Same-name local routines, wrong signatures and C++ aliases stay quiet.

The `Randomize` counterpart requires the compiler-owned runtime intrinsic
bound to `fb_Randomize`, with its actual Double seed and C int algorithm
formals. A user import with that alias is not treated as the intrinsic.
The selected, converted algorithm must be proven equal to `FB_RND_CRT`,
value 1. Named and folded constants, macros, continuations and narrowing
conversions can supply that evidence.

AUTO, other algorithms and runtime-unknown modes do not establish a finding.
The linked main module owns the automatic runtime default, so the linter
does not use an included module's dialect to guess the global `Rnd` state.
It does not recommend REAL mode as an unconditional cryptographic guarantee.
The rule is disabled in the default profile and never rewrites source.

## Source ownership and publication

The check shares the accepted native-call index, bounded work, verified
physical source locations, staged publication and narrow suppression handling.
Repeated calls, macro invocation sites, included bodies, continuation lines
and UTF-16 editor columns retain their own locations. Missing linkage,
argument, origin or statement evidence refuses publication atomically.

## Qualified checkpoint

The fixed private candidate contains 608 registered rules and was compiled
from 183 pinned production inputs totaling 5,028,231 bytes. Current and frozen
source pins match. All 35 product cases and all 15 affected suites pass in
`suite-run-59114de893314896bac25102986b319c/result.json`. The proposed-rule
suite used its `native_random` section. The affected gate also checks the
existing native security and thread policies and the 32-bit Windows and Linux
production source frontends.

The matrix covers real CRT/runtime headers, local and indirect lookalikes,
wrong ABIs, imported runtime impostors, defaults, macros, converted modes,
physical included bodies, suppression controls, six encodings, four dialects,
seven cross-target profiles and five damaged-evidence controls.
These are compiler frontend and linter tests, not native target execution or
a fresh complete 130-suite aggregate. FBC and shared installations are unchanged.

Installed-linter advice covered all 12 changed FreeBASIC inputs: zero errors
and 54 reviewed warnings. Existing SDK cycles, shared-state and size/formatting
advice, explanatory security text and the intentionally unguarded included
test body remain intact. The new random-policy helper has no advice findings.
Six generated backend C files were removed after the gate; source snapshots
and the useful seed probe's semantic evidence were retained.

## Remaining seed review

`FBL-NUM-034` still uses a literal-seed approximation. Exact `Randomize -1`
requests a timer-derived seed and must not be treated as fixed seeding.
That repair needs the selected Double payload and the selected algorithm's
actual seed use. Configurable disallowed seed types and default initialization
also remain open; erased typedef names must not be guessed from identifiers.
This batch does not close bugprone-random-generator-seed, cert-msc32-c or
cert-msc51-cpp.

The [qualification receipt](UPSTREAM-AUDIT-NATIVE-RANDOM-135-QUALIFICATION.json)
pins the image, inputs and exact tests. The [progress ledger](audit-progress.json)
remains the authority for counts.

<!-- end of NATIVE-RANDOM-AUDIT-135.md -->
