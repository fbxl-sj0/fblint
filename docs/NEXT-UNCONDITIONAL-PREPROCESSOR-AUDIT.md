<!-- Project: fb-linter audit; File: NEXT-UNCONDITIONAL-PREPROCESSOR-AUDIT.md -->

# Next small preprocessor candidate

Historical preparation, completed in ruleset .103. FBL-PP-005 is qualified in
the isolated candidate. See UPSTREAM-AUDIT-103-QUALIFICATION.json for 79 dedicated
cases, 46 accepted native frontends and the fresh 14-suite affected gate. The
following notes describe the evidence needed before implementation, not an
outstanding producer change. NEXT-NUMERIC-LITERAL-AUDIT.md records the next work.

The [primary LLVM callback](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/readability/AvoidUnconditionalPreprocessorIfCheck.cpp)
checks evaluated `#if` conditions whose original tokens are immutable. It
accepts literal values and operators, not just the exact strings `0` and `1`.
Identifiers other than language Boolean literals and macro-origin conditions
are excluded. A condition skipped under an inactive parent does not warn.

Inspect native PPB/PPD/PPT/PPS observations and physical condition ownership
before implementing the FreeBASIC counterpart. A folded PPD result alone is
not enough: build flags, target macros and configured names can fold to the
same value without being unconditional source. Preserve inactive-parent and
macro distinctions, FreeBASIC literal/dialect differences, original token
roles, comments, continuations and source revisions. Do not import C character
literal syntax, and do not automatically delete guarded code.

Start with compile-only literal/operator, named constant, command-line define,
target-macro and inactive-parent controls. Prove condition-token completeness
before selecting a consumer. Continue using the fixed E: compiler while the
other task owns FBC. The assembler policy is qualified separately; the
bottom-tested-loop gap remains documented, not reimplemented by approximation.

<!-- end of NEXT-UNCONDITIONAL-PREPROCESSOR-AUDIT.md -->
