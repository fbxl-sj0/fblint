# Unsafe Unix permission masks handoff

Integration-owner acceptance, 2026-10-15: installed in qualified .231. The
combined focused controller passes, installed smokes pass, and the corresponding
CSV rows plus durable generator overrides are mapped. See COMBINED-231-COMPLETION01.json.
The private evidence and original worker scope below are historical.

Worker: 01a0bc48-9b9c-71a0-9738-620bf268bba2. Date: 2026-10-15.
Status: READY for integration-owner acceptance. The module, fixture and
controller below are now stable. No shared main, catalog, contract, generator,
compiler or installed binary was changed by this worker.

## Rule and policy

Ruff S103 (`bad-file-permissions`), proposed opt-in FBL-SEC-027.
[Official implementation](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/flake8_bandit/rules/bad_file_permissions.rs).

The adapter applies the stable S103 mask &O12: world-write (&O2) and
group-execute (&O10). It also reports proven bits outside &O7777, giving invalid
bits priority over permissive bits. It does not silently adopt Ruff's preview/
Bandit &O33 policy. Group execute can be intentional, particularly on
directories; advice requests review rather than claiming an exploit.

The stable permission-mode module supplies target widths and resolved C ABI
roles. This check accepts chmod, lchmod, fchmod, fchmodat and fchmodat2. Creation
APIs are excluded because umask affects their effective access; umask itself
removes rather than grants the supplied bits. Windows/DOS/unknown profiles
are excluded. The earlier binding qualification remains separate dependency
evidence: PERMISSION-MODES-QUALIFICATION07.json covers 18 APIs, 12 profiles,
prototype negatives and alias identity. None of those ready inputs changed.

The existing SemanticNativeKnownBits query inspects the actual ARG value after
compiler-selected conversions. This covers constants and computed constants,
named masks, partial bitwise AND/OR/XOR/NOT/EQV/IMP, casts and optional defaults.
Variables and unresolved values contribute no invented bits. High bits lost
in a narrow conversion are not misreported as effective access. No new
expression evaluator, compiler fact or heuristic name scanner was introduced.

Original argument locations or the default's caller-owned site are checked
against source bytes and decoded coordinates before staged atomic publication.
Macro values are security-relevant even when the literal-style policy exempts
their spelling. No automatic permission rewrite or filesystem execution occurs.
Existing bounded queries provide depth/work limits; the publication pass uses
the permission module's 32,000,000 work and 250,000 retained-site limits.

## Evidence and stable pins

UNSAFE-PERMISSIONS-QUALIFICATION02.json passes all 14 focused cases with nine
independently read native models. The baseline has exactly 23 sites. Controls
cover Linux/FreeBSD/Windows targets, 32/16-bit mode_t, plain UTF-8 plus BOM
UTF-8/UTF-16LE/UTF-32BE, #Line, macros, named/computed/partial masks, converted
high bits, all five APIs, optional defaults including a nested call whose result
is discarded, user bodies, unrelated API roles, worker 1/4 exact parity,
suppression, no autofix and compilerless no-guess behavior. Reduced linkage is
independently accepted before atomic product refusal. An oversized native
constant is independently rejected; no partial finding escapes.

The warning-enabled, -exx/-mt private build exited zero with no diagnostics or
recorded source drift. QUALIFICATION01 stopped only on an intentionally
overflowing fixture conversion. That fixture was replaced with a runtime-mask
narrowing control, then the unchanged executable was reused with its exact
BUILD receipt. There was one product build, not a compiler rebuild or repeated
full linter build. The build receipt captures sources before/after compilation,
not an independently observed frontend source-read boundary. This focused
private proof is not combined-current-source qualification or installation.

Installed static lint of both changed BASIC files passes with zero errors and
zero warnings: --no-config --no-semantic --profile strict --target windows
--honor-suppressions. The native fixture compiles are also warning-free.

SHA-256:

| File | Hash |
| --- | --- |
| src/fb_linter_unsafe_permissions.bi | 817D0DB514B0B5B1FA61F01675DCBAFC020E13288B1A84054D5907D82EF0834C |
| fixtures/test_unsafe_permissions.bas | D46BDC3796D10B47E1EAED4F89A7B09E99AF217ED0CFED463C135A8C02E097F1 |
| audit-tools/qualify-unsafe-permissions.py | 7FEEBF105BC0D6B3B9DA3315AC3840382C7F3D3D8842F78F624D0B34DAC6770A |
| fb_linter_unsafe_permissions_candidate.exe | 5675E9F21C6C614295019F283891807D20E150F2DA44F5C0438603159FABF990 |
| docs/UNSAFE-PERMISSIONS-QUALIFICATION02.json | 8FE26A126550E0790B2927FAB3766E1D74413B9EC1FF407D39F5542B8AB9E526 |
| docs/UNSAFE-PERMISSIONS-QUALIFICATION01-BUILD.json | 8EE8DC18C5DA74AEAD80C671ACE103EBE198BFEA3803A6F05B21A01B12721336 |

The controller reuses the stable permission qualifier's bounded subprocess and
independent model-reader helpers. Its receipts pin those dependencies and the
existing known-bits implementation. Source work remains entirely in C:\fblint.
The fixed candidate slot is retained; its temporary build/test directory has
been removed by the controller, with no generated C/ASM/object archive.

## Owner hooks and closure

1. Include fb_linter_unsafe_permissions.bi after fb_linter_default_call_rules.bi
   in src/fb_linter.bas. Its Include Once dependencies also bring in the ready
   permission-mode helper module. If that module is already directly included
   for FBL-STYLE-013, it will not be included twice.
2. Add FblintRunContextRule(RunUnsafePermissionChecks, FilePath) after the
   default-argument context dispatch. Keep it explicit-selection-only.
3. Register FBL-SEC-027, public explanation and ruleset version in the owner
   catalog/main. There is no ConstantExpressionFacts/legacy loader hook.
4. Freeze and qualify the combined image. Reuse this controller with
   --linter <owner-image> --receipt <fresh-docs-json>, without --build. Consider
   a joint STYLE-013/SEC-027 smoke when integrating both permission policies.
5. Update Ruff S103 in the CSV and durable generator override together only
   after acceptance under the owner's release procedure. No row was closed by
   this worker and no broad matrix or dense timeout was replayed.

Audit count at handoff: 625 open (352 deferred, 273 partial). S103, the
permission-notation rule and E303 are completed implementation/qualification
work awaiting their respective owner integration/disposition steps, not three
already-subtracted inventory closures.

<!-- end of UPSTREAM-UNSAFE-PERMISSIONS-HANDOFF.md -->
