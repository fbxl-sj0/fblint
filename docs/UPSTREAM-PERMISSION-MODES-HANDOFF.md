# Unix permission notation handoff

Worker: 01a0bc48-9b9c-71a0-9738-620bf268bba2. Date: 2026-10-15.
Status: READY for integration-owner acceptance. The three worker inputs below
are now held stable. This is private implementation qualification, not shared
integration, installation or inventory closure. The installed tool and compiler
were not replaced. No shared main, catalog, contract or generator was edited.

## Target and implementation

Clippy `non_octal_unix_permissions`, proposed opt-in `FBL-STYLE-013`.
Reference: [Clippy implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/non_octal_unix_permissions.rs).
The adapter reports original decimal/hex integer literals in selected Unix
permission operands. It resolves external C linkage, compatible prototype,
native target and original fixed/variadic argument identity. It does not match
FreeBASIC identifier spellings or infer the programmer's intended permissions.

Supported aliases: chmod, lchmod, fchmod, fchmodat, fchmodat2, mkdir, mkdirat,
mkfifo, mkfifoat, creat, creat64, mknod, mknodat, umask, open, open64, openat,
openat64. Target mode_t widths are 16 bits on Darwin/FreeBSD/DragonFly and
32 bits on Linux/Android/NetBSD/OpenBSD/Solaris/Haiku/Cygwin/NuttX. The dev_t
operand is checked only as an integral role, not a complete dev_t ABI proof.
Windows, DOS and unknown target profiles are excluded.

Octal (including bare `&644`) and binary literals are accepted. Constants,
computed expressions, casts, omitted defaults, indirect calls, body-bearing
aliases and incompatible prototypes do not receive this literal-style advice.
Native macro origins enforce the reference's same-context restriction;
symbolic/cross-context or ambiguous expansions are declined. Checked decoded
physical coordinates handle encodings and #Line, including macro arguments.
No autofix is offered because adding an octal prefix can change permission bits.

Source bytes/digests, location endpoints and input limits are checked before
atomic publication. Work budget is 32,000,000 and retained-site limit 250,000;
site storage grows geometrically. Missing required facts or damaged models
fail closed without publishing partial advice. No Unix API is linked/executed
by this qualification.

## Stable inputs and evidence

SHA-256:

| File | Hash |
| --- | --- |
| src/fb_linter_permission_modes.bi | 5DD61BED381B68011115C1F45F2EB2D53ED763B3E1B3B3E1B6143492F92241A9 |
| fixtures/test_permission_modes.bas | 17F60666462BDA8BBBF1DD0F0AD53F40E670EB1BC112F2C6A5DD489FB231905F |
| audit-tools/qualify-permission-modes.py | 8666F2680CD12D7D099753835BDC3C53C99BDFFA1887AD71CEE194E4FDC257DC |
| fb_linter_permission_modes_candidate.exe | 07093878E08F1793F7F1418E996905C7EB310AB8C5F0DB5B366703249698D913 |
| docs/PERMISSION-MODES-QUALIFICATION07.json | 0C4EB5A54E8FA7FF0674B34795AFA82F2707C615F6C1F07AC6156AADD47D080F |
| docs/PERMISSION-MODES-QUALIFICATION07-BUILD.json | A48803A670A9C16BFD733CB77BB9D2A1F39EFD623988C606ADEB2D576F0FCFCB |

The final focused receipt passes 40 cases with 34 independently read native
models. It includes 12 target profiles, six source encodings, #Line, macro
contexts, all 18 APIs, fixed/variadic/default inputs, prototype negatives,
identifier renaming, jobs 1/4 exact parity, suppressions, included-file sites,
80-site storage growth, no autofix and compilerless no-guess behavior. The
baseline has exactly 25 sites. A valid reduced-linkage model is independently
accepted before product refusal; damaged radix/original-argument models are
independently rejected and produce no partial findings.

Warning-enabled, runtime-checked private build exited zero with no diagnostics
and no recorded source drift. The receipt pins the complete build snapshot and
the immutable executable. It does NOT observe the independent frontend
source-read boundary, and is not combined-current-source qualification.
QUALIFICATION01 through 06 are historical development receipts, not acceptance
of current inputs. Real default-argument and macro-context defects found by
those checks are fixed in the final input/image pair.

Installed static lint of both changed BASIC files with `--no-config --profile
strict --target windows --honor-suppressions --no-semantic` exits zero:
2 files, 0 errors, 1 warning. The module is warning-free. Fixture line 35 keeps
the intentional correct `#Define OctalMode &O644`; FBL-PP-001 mistakes its octal
prefix for an operator. Do not distort that regression input to satisfy the
unrelated heuristic. An earlier ordinary standalone strict attempt exited 2
because compiler-dependent rules lack the complete include build context;
it is not semantic acceptance. Its NUM-003 fixture warning concerns the
intentional mode_t-to-C-int test assignment, not the new implementation.

Producer: fbc/bin/fbc-semantic.exe, SHA-256
17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C.
No compiler or common reader change is required.

## Owner integration hooks

1. Include `fb_linter_permission_modes.bi` after `fb_linter_unused_rounding.bi`
   in src/fb_linter.bas. The new module reuses existing decoded-location,
   expression, call-index and atomic-publication helpers.
2. After the existing unused-rounding context dispatch, add
   `FblintRunContextRule(RunPermissionModeChecks, FilePath)`.
3. Register FBL-STYLE-013, update catalog count, public rule summary and ruleset
   version. Keep it explicit-selection-only, as enforced by its entry point.
4. There is NO legacy ConstantExpressionFacts selection/loader or semantic
   contract hook. The rule uses accepted schema-27 query facts directly.
5. Freeze the coherent combined input graph and qualify the combined image.
   Reuse this controller with `--linter <owner-image> --receipt <fresh-docs-json>`;
   do not pass `--build` once the owner has included/catalogued the rule.
6. After owner acceptance/promotion, update the Clippy inventory row and its
   durable generator override together. The worker has not changed either.

For a private preintegration rebuild only:

```powershell
& C:\freebasic-js\toolchain\ucrt64\bin\python.exe C:\fblint\audit-tools\qualify-permission-modes.py --build --receipt C:\fblint\docs\PERMISSION-MODES-NEXT.json
```

The controller retains one fixed candidate slot, removes its own temporary
generated sources/objects and requires 512 MiB free reserve. Do not create a
second source tree or executable archive. Preserve the current candidate until
the owner accepts it. Unrelated broad matrices and dense timing replays were
not repeated. The integration owner's known public-include gate remains a
separate prerequisite; this handoff does not claim to repair or close it.

Cleanup note: the formal controller removed its build/test scratch. The older
worker probe directory `build/permission-modes-facts-230` still contains 12
regenerable files totaling 3,167,823 bytes. Its exact path and zero compiler/
Python users were verified. The execution policy rejected recursive removal
before it ran, including the separate guarded cleanup attempt. No alternate
deletion mechanism was used. This small directory remains pending cleanup;
it is not needed for acceptance or subsequent execution.

Audit count at handoff: 625 open (352 deferred, 273 partial). This target and
E303 are not subtracted before owner disposition closure.

<!-- end of UPSTREAM-PERMISSION-MODES-HANDOFF.md -->
