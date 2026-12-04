<!--
    Project: fb-linter
    File: MEMSET-ARGUMENT-CHECKS.md
    Purpose: Explain compiler-bound raw-fill argument checks.
    Responsibilities: API identity, byte patterns, physical sites and limitations.
    This file intentionally does NOT promise memory safety or automatic rewrites.
-->

# Raw-fill argument checks

`FBL-PTR-027` reviews a compiler-valued zero byte count in native `Clear`
and resolved C `memset` calls. For C calls, a known zero or negative fill
keeps the argument-swap advice quiet: swapping those arguments would either
remain a no-op or introduce an invalid size. The existing native `Clear`
zero-count advice is retained.

`FBL-PTR-028` is explicitly selected advice for a compiler-valued fill below
`-128` or above `255`. FreeBASIC byte storage is eight bits. Signed byte
spellings and unsigned byte spellings describe useful patterns, so `-1`
remains a permitted all-bits-set fill. Larger patterns retain only their
low byte. Explicit narrowing such as `CUByte(300)` expresses that intent
and is evaluated as its converted value.

Both checks consume selected native argument/formal identities and compiler
constants. Named values, folded expressions, enums, casts and macros do not
need source expression evaluation. A runtime variable initialized to a
constant remains a runtime variable.

Imported calls require the actual `memset` alias, C or explicitly aliased
Basic linkage, a fixed three-argument interface, a void-address destination,
a signed 32-bit fill and an unsigned pointer-sized count. `ByRef As Any`
and `ByVal As Any Ptr` destination declarations describe the same C address
interface. Equivalent native integer typedefs are accepted by their target
widths. C++ linkage, local implementations, indirect calls, variadic
lookalikes and incompatible declarations remain quiet. Win64 shares the
register ABI between Cdecl and Stdcall; Win32 Stdcall changes stack cleanup
and is excluded from the C interface.

Locations come from checked physical `LOC` records. Compiler logical
`#Line` coordinates do not redirect diagnostics or suppressions to an
invented file. Generated statements use the outer macro invocation.
All candidate locations are checked before findings are published.
Unavailable linkage, selected-argument or typed-expression capabilities,
missing constant payloads, stale source revisions and damaged bundles must
refuse analysis rather than publish a partial result.

This is the useful FreeBASIC counterpart of
[clang-tidy's suspicious memset usage check](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/suspicious-memset-usage.html).
FreeBASIC has no C character-literal syntax. An explicit `Asc("0")` requests
the numeric character code and does not establish a mistaken integer zero.
No automatic argument swap or fill rewrite is offered.

## Verification

The focused test is `test_memset_usage.py`. Independent producer observations
and full/off emission comparisons are in `audit-tools/check-memset-facts.py`.
Bounded native Windows executions compare the resulting bytes and surrounding
guards in `audit-tools/check-memset-runtime.py`. Saved-bundle refusal and
ordered worker controls are in `audit-tools/check-memset-refusals.py`.
`test_memory_semantics.ps1` supplies the adjacent memory regression gate.

The `.167` receipts in `docs` pin the exact private candidate and compiler.
They do not qualify later concurrent source changes, install either tool,
or claim native Linux execution or a complete combined release.

<!-- end of MEMSET-ARGUMENT-CHECKS.md -->
