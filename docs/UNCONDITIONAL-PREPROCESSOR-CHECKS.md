<!-- Project: fb-linter; File: UNCONDITIONAL-PREPROCESSOR-CHECKS.md -->

# Literal preprocessing guards

Select `FBL-PP-005` to review evaluated `#If` guards made entirely from original
literal values and operators. It is off in every default profile. A deliberate
`#If 0` debugging block is valid FreeBASIC, not a compiler error.

The [LLVM check](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/readability/AvoidUnconditionalPreprocessorIfCheck.cpp)
reviews immutable original tokens, not every expression that folds to a constant.
This counterpart likewise leaves named constants, command-line definitions,
target probes, `Defined(...)`, condition macro expansions and skipped parents
quiet. It checks `#If`, not `#ElseIf`, `#Ifdef`, `#Ifndef` or `#Assert`.

FBC supplies accepted PPB/PPD decisions and expression observations. PPD's
location is only the last consumed token. The consumer requires the final native
E/LOC range in the PPB-to-PPD interval, verifies its decision endpoint, and reads
from the physical directive's end through that expression's end. Original
spelling is checked with the shared comment, continuation, literal and numeric
readers. No condition is evaluated again by the linter.

Numeric and string literals, punctuation operators and FreeBASIC word operators
are supported. Built-in True/False need actual compiler-owned Boolean bindings;
QB uses __True/__False and __Shl/__Shr. A redefined Boolean name is configurable,
not a language literal. Intrinsic calls, casts, type queries and other identifiers
are not immutable tokens under this policy. FreeBASIC has no C character-literal
syntax.

Native macro observations are restricted to the condition interval. Expanding a
macro in a selected branch's body does not suppress advice on its literal guard.
Included occurrences deduplicate at their real physical sites. Fresh FILE hashes,
bounded decoded ranges and UTF-16 coordinates are required, including under
`#line`. Six supported source encodings share the same suppression handling.
Unavailable, damaged or stale required evidence refuses analysis before any
family findings are published. `--no-semantic` does not substitute a regex rule.

Review whether the guard and contents should stay. The rule never deletes code,
rewrites directives or changes the compiler. Windows/Linux testing here means
native frontend acceptance, not execution of Linux binaries.

<!-- end of UNCONDITIONAL-PREPROCESSOR-CHECKS.md -->
