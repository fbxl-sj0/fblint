<!--
Project: fb-linter numeric policies
File: INTEGRATION-272-NUMERIC-CONVERSIONS.md
Purpose: Record native numeric conversion repairs and their qualification limits.
Responsibilities: Compiler facts, counterpart predicates and exact test evidence.
This file intentionally does NOT claim complete numeric parity or speed parity.
-->

# Numeric conversion boundaries, 2026.10.272

Ruleset .272 is installed. Both registered numeric suites passed on image
`891359F4113DA09F9A427E0B033909FD1F9A8F67B4D1BEE7D2E5E2BEE8BFA170`: eight new cases with 60 findings and 27 existing numeric semantics cases.
Eight actual public product controls pass, including automatic compiler discovery,
legacy narrowing, source-only silence and analyzer exclusion. The compiler and
its discovery pointer are unchanged; one .271 rollback core is retained.

The original backlog remains 128 complete and 458 open out of 586 entries.
This batch repairs existing native providers. It adds no diagnostic ID,
provider, compiler observation, packet format or runtime implementation.

The old numeric visitor applied its conversion policy to assignment-target
receipts. Those already included declarations, stores and function results,
but omitted original call arguments. The visitor now indexes native formal
modes once, then uses each argument's selected formal identity and original
input receipt. Direct calls, indirect calls and Cdecl argument order use those
identities. ByDesc and untyped variadic arguments establish no scalar target.
The same policy handles both stores and selected scalar formals.

FBL-NUM-002 also descended through explicit casts, duplicating the separate
misplaced-widening policy. It now stops at an explicit conversion. A cast of
an operand before multiplication remains a quiet control. Parser predecessor
links preserve the first expression of a parenthesized call with multiple
arguments. Following that checked link recovers its original operands without
matching source text or guessing from lowered node locations.

FBL-NUM-018 now reviews implicit integer destinations as well as explicit
numeric casts. Generic `Cast(...)` and named conversions share the predicate.
Its integer destination check uses the compiler's type table directly, so
signed and unsigned 128-bit destinations do not depend on the separate
64-bit magnitude helpers. Floating inputs still require the compiler-owned
addition and exact half value. An explicit nested cast owns its own report;
an outer destination does not publish it again.

FreeBASIC converts these floating values by rounding to even. It does not use
the truncation behavior motivating the C/C++ diagnostic. A safe native run
observed `0.5` converting to zero directly and to one after adding half;
`2.5` similarly changed from two to three. The warning therefore asks callers
to review their intended rounding rule and offers no automatic rewrite.

The evidence retains 36 files covering five LLVM predicates, headers and
tests at revision `d9123f24a98a57362cd94ba7610920794fd47514`. In particular,
[implicit widening](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/implicit-widening-of-multiplication-result.html)
accepts explicit widening as an acknowledgement, while
[misplaced widening](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/misplaced-widening-cast.html)
owns the separate late-cast policy. The real misplaced-widening matcher covers
left shifts and bitwise complement; integer division and bitwise And are not
additional missing cases of that matcher. The initial broad probe's two
expectations are uncredited.

Eight maintained cases are registered as `numeric_conversion_contexts` in
`test_all.ps1`. Their four pinned subjects cover stores, returns, selected
arguments, overload selection, ByRef temporaries, indirect calls, Cdecl order,
exact constants, explicit acknowledgements and 128-bit rounding destinations.
Subjects containing unsafe input arithmetic are compiled for facts and never
executed. The separate native behavior example executes only finite values
within the destination range.

The first private core passed the existing 27-case numeric semantics suite.
The broader numeric policy suite failed its first case on both the installed
.271 core and that private core, with the same 19 actual sites. Its existing
expectations include additional FBL-NUM-022 and FBL-NUM-028 sites. That suite
is not credited as passing, and its oracles have not been weakened here.

The upstream entries stay open. A further accepted-model probe confirms four missing half-addition warnings
inside builtin And, Not, integer division and shift inputs. Pointer-offset
widening, broader numeric options and 128-bit range policies also still need
review and direct qualification. These context repairs establish
neither complete LLVM correspondence nor a cross-platform runtime claim.
No elapsed-speed comparison with clang-tidy or Clang Static Analyzer is made.

Evidence is retained under
`build/backlog-20261021/stage27-numeric-coverage/`. Its continuation ledger
distinguishes completed runs, corrected setup errors and live build handles.

<!-- end of INTEGRATION-272-NUMERIC-CONVERSIONS.md -->
