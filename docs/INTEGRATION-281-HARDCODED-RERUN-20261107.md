<!--
    Project: FBLint integration qualification
    File: INTEGRATION-281-HARDCODED-RERUN-20261107.md
    Purpose: Record the corrected hardcoded-credential suite run for candidate .281.
    Responsibilities: Pin the tested artifacts, arguments, and result.
    This file intentionally does NOT claim combined acceptance or installation.
-->

# Candidate 2026.11.281 hardcoded-credential rerun

The corrected focused run passed all 28 cases with exit code 0. This clears the
earlier receipt failure for this suite: that run supplied the semantic compiler
as the link compiler. The rerun used the candidate semantic compiler for
compiler facts and the installed 64-bit compiler for native fixture linking.

Command:

    C:\fblint\test_hardcoded_credentials.ps1
      -LinterPath E:\codex-build-temp\fblint-acceptance-20261106\combined-20261106-281-namespace-order\fb_linter.exe
      -CompilerPath E:\codex-build-temp\fblint-acceptance-20261106\fbc-current-source\bin\fbc-semantic.exe
      -LinkCompilerPath C:\FreeBASIC\fbc64.exe
      -ScratchRoot $env:TEMP

Pinned inputs:

- Linter: A800DE6A0A98A9CE2B5C27EB36A10E02B166CA7A518B2FC2BCECF1D7CAA964C7
- Semantic compiler: 37D44B994E27BC2B3E2189964157E1493A76883DEF9899A5F4EEB61D10963B4B
- Link compiler: D9F46B2CB3138DC2956F5C4BCCEAC483512BED145C78A830B95E19B614C4125E
- Test script: 7F5A57965605A5E1BB14352F06278D2A0D0392D2F538D2CADE839F59E1D37809
- Fixture: 60166AF52AE3A4D80412095E6F03BD4BE44753E6E6DD0DE6E33A96E14C5847D3

This is one focused gate only. The candidate remains uninstalled; the other
failed suites and full-source qualification remain open.

<!-- end of INTEGRATION-281-HARDCODED-RERUN-20261107.md -->
