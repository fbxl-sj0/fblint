<!-- Project: fb-linter; File: ASSEMBLER-PORTABILITY-CHECKS.md -->

# Selected inline-assembly policy

`FBL-PORT-001` reports accepted inline assembly when explicitly selected. It is
off in every default profile, including portable. Use `--select FBL-PORT-001`
or the `portability` category for a project that restricts assembly. Valid
systems code can intentionally use assembly; this is a policy warning, not a
compiler error or a claim that the instructions are unsafe.

The counterpart to
[clang-tidy portability-no-assembler](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/portability/NoAssemblerCheck.cpp)
uses actual parser-owned `assembly` constructs and accepted dispatches. It
covers inline, multiline and empty assembly at module or routine scope,
including nested statements, continuations and used macro expansions. Strings,
comments, inactive code and unused definitions do not establish eligibility.
Multiple constructs generated at one invocation share one physical finding.

Native opening-token ranges or normal macro ancestry identify the reporting
site. Source digests, decoded spelling and byte/UTF-16 boundary checks verify
the current physical source. The small physical-range decoder is shared with
the literal source consumer; it does not turn a text match into an assembly
classification. Six encodings, supplementary columns, user includes and
`#line` remapping use the same physical-site and suppression conventions.

QB uses `__Asm` for the compiler extension. Bare `Asm` can be an ordinary QB
variable and must stay quiet. QB raw DATA containing assembly-like text is
also not an assembly construct. Native linkage `Alias` is not assembly or a
register binding; the C++ assembler-label attribute check is not imported as
a ban on legitimate FreeBASIC external names.

Every accepted assembly dispatch must have its corresponding construct. Missing
sites, macro origins, coverage, fresh bytes or complete native transport fail
an explicitly requested analysis with exit two. Findings are staged before
publication, so a damaged later construct cannot leave a partial policy result.
`--no-semantic` disables this check without a text approximation. Fix and dry-run
modes leave source bytes unchanged. No instruction parser, instruction execution,
automatic rewrite or FBC change is involved.

`test_assembler_policy.ps1` independently specifies expected numeric sites and
checks native acceptance, configuration, decoded suppressions, defaults and
damaged transports. `UPSTREAM-AUDIT-102-QUALIFICATION.json` records the completed
gate, if qualified. Source implementation or proposed inventory counts alone
are not a passed gate or a shared installation.

<!-- end of ASSEMBLER-PORTABILITY-CHECKS.md -->
