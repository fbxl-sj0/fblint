<!--
    Project: fb-linter portability policies
    File: FIXED-WIDTH-LONG-CHECKS.md
    Purpose: Explain retirement of an unsupported native-type warning.
    Responsibilities: Native widths, foreign ABI boundaries and regression proof.
    This file intentionally does NOT infer a foreign declaration's C ABI.
-->
# Native Long is not C long

`FBL423` reported a target-ABI concern whenever a declaration's type text
contained `LONG`. That predicate matched native `Long`, `LongInt`, their unsigned
forms, pointer types and unrelated user type names. None of those observations
proves an unsafe ABI assumption.

FreeBASIC specifies [Long](https://www.freebasic.net/wiki/KeyPgLong) as a signed
32-bit integer and [LongInt](https://www.freebasic.net/wiki/KeyPgLongint) as a
signed 64-bit integer on both 32-bit and 64-bit targets. C's platform-dependent
`long` is a different language contract. Merely narrowing the spelling test to
exact `Long` would retain the false claim.

The unsupported diagnostic is retired, including its catalog entry. It has no
inert compatibility implementation. Genuine compiler warnings, narrowing checks
and external-layout policies remain separate checks. A future C-interface width
check would need the actual foreign declaration's expected ABI, not a name that
happens to contain `LONG`.

`test_fixed_width_long.ps1` checks compiler assertions for Win32, Win64,
Linux x86 and Linux x86_64; Windows/Linux lint models with and without semantic
analysis; and native 64-bit execution yielding widths `4,4,8,8`. Aliases,
pointers and unrelated type names are included as false-positive boundaries.
The same test fails against ruleset .058 on its first compiler-less lint case,
after all four target assertions pass. These Linux checks are frontend coverage,
not Linux linking or native execution.

<!-- end of FIXED-WIDTH-LONG-CHECKS.md -->
