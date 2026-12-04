# Native enum portability handoff

Integration-owner acceptance, 2026-10-15: installed in the qualified shared-source
.232 pair. The combined controller, native-width regressions and installed
smokes pass. The corresponding CSV row and durable generator override are
mapped. Current inventory: 616 open. See COMBINED-232-COMPLETION01.json.
The shared prerequisite is applied; original private scope below is historical.

Worker: 01a0bc48-9b9c-71a0-9738-620bf268bba2. Date: 2026-10-15.
Status: privately qualified and now placed in normal folders after the owner's
.231 frontend hold release. No common reader/compiler prerequisite is required.
No shared main, catalog, generator, ready peer input or installed tool was edited.
Current paths: src/fb_linter_enum_portability.bi,
fixtures/test_enum_portability.bas and audit-tools/qualify-enum-portability.py.
All three qualified byte hashes below are unchanged; no duplicate source copy
remains. Five-file installed static lint of this and the environment handoff
passes with zero warnings. Later owner changes in fb_linter_enum_inputs.bi and
fb_linter_integral_domains.bi mean the historical 46-pin proof is not a fresh
current-source qualification. Preserve those edits and qualify the next actual
combined image; do not rebuild an unchanged old private image just for placement.

## Target and native adaptation

Clippy `enum_clike_unportable_variant`, proposed opt-in FBL-ENUM-007.
[Official implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/enum_clike.rs).

The compiler's symbols/symb-data.bas symbDataInit explicitly assigns eight-byte
enum storage on 64-bit targets and four-byte storage otherwise. This is not
Rust's arbitrary repr model, but the actual native-width portability issue
transfers directly. A native 64-bit enum member outside the inclusive signed
32-bit domain [-2147483648, 2147483647] cannot retain its value on a 32-bit
FreeBASIC target. Foreign C linkage or guessed intent is not a prerequisite.

The implementation uses IndexEnumDeclarations for actual complete membership,
native Y for each module's signed enum width and C/symbol for exact values.
It does not infer members from enum subtypes, names, literal spelling or host
Integer size. Named constants and enum-typed CONST aliases remain unrelated.
Signed-magnitude/modular helpers interpret full-width initializer bit patterns
without negating the signed minimum or converting through floating point.
All-one unsigned bits become the actual signed enum value -1, not a spurious
huge positive portability finding. Implicit increments are checked too.

On 32-bit targets this policy is quiet; existing compiler/range diagnostics
retain ownership of values already outside the current target's domain.
The check is explicit-selection-only and never renumbers values or asserts
foreign ABI equivalence. Namespace, anonymous and macro enums are included.

Mapped declaration-binding LOCs provide precise member sites, including #Line.
Generated member statements use checked macro invocation origins. All source
bytes/digests and decoded endpoints are verified before atomic publication.
The rule uses bounded enum indexing, a 32,000,000-step local work budget and
250,000 retained-site limit with geometric growth. No legacy enum-value or
constant capture selection hook is needed.

## Qualification and build provenance

ENUM-PORTABILITY-DRAFT-QUALIFICATION02.json passes all 18 focused cases with
13 independently accepted native models. The 64-bit fixture has exactly 12
sites; Win32 and DOS controls have none. The five target profiles are Linux,
Win64, Win32, FreeBSD and DOS. Plain UTF-8 and BOM UTF-8/UTF-16LE/UTF-32BE,
#Line, macros, computed/named values, exact signed endpoints, signed 64-bit
extremes, full-width bit patterns, implicit increments, namespace/anonymous
membership and non-member aliases are covered. Other controls verify worker
1/4 exact parity, included-file ownership, suppression, no autofix and
compilerless no guessing. A valid no-enum model with unavailable membership
capability is independently accepted before product refusal. Damaged member
payloads are independently rejected; no partial finding is published.

There was one warning-enabled, -exx/-mt product build and no compiler rebuild.
It exited zero with no diagnostics. The original BUILD receipt flags later
drift in src/fb_linter.bas only. That shared file was copied into a generated
private harness before compilation; it was not the actual compiler input.
The compiled private main SHA-256 is
BA4510B9EAC7F3AB06D695FA55E5C276F87869CBDF242850B57C20A5914F00B4.
All included-header and private-module build pins stayed stable, and a direct
include check found no header importing the shared main. QUALIFICATION02
explicitly names the exclusion while retaining the raw original rejection.
The unchanged image was reused, not rebuilt. No independent frontend-read
boundary or current combined-source qualification is claimed. All 46 final
focused runtime pins match. The installed module/fixture static lint check
passes with zero errors/warnings under --no-config --no-semantic --profile
strict --target windows --honor-suppressions. Native fixture compiles are also
warning-free.

## Stable staged inputs

The three authored inputs now reside at the normal paths above, with exactly
the bytes previously qualified in build/enum-portability-work:

| File | SHA-256 |
| --- | --- |
| fb_linter_enum_portability.bi | 6696B0C80F6A725D5B6085A002FBDAB25CFC24B5FB0E665346C9146426985B9E |
| test_enum_portability.bas | 73CE10C77148E41180DE07CC9903C0587920323F937FAAC0E4590C715FB69F71 |
| qualify-enum-portability.py | 2CB052616F9DCD86BD27E965C526B061C65BCE4FAB7DF903F5279B0691677F3A |

Evidence/artifact pins:

| File | SHA-256 |
| --- | --- |
| fb_linter_enum_portability_candidate.exe | DC62F427C6F7795FA98C56FDED96C3252C79A898D924C3A7E00690B85EB37EED |
| docs/ENUM-PORTABILITY-DRAFT-QUALIFICATION02.json | 8EFED1F0A20E9B9A2AF71BB8482E4D5B7061FDDEB36C4393E160C031236E8DC4 |
| docs/ENUM-PORTABILITY-DRAFT-QUALIFICATION01-BUILD.json | 65BEEEC8C001C5EA23DFC77764682AB6D5833745A2D11FF0ED083D1121CCA482 |

The formal controller removed its temporary build/test directories and keeps
one fixed private image slot. Source work is entirely within C:\fblint.
The three superseded probe outputs (C, sidecar and diagnostics, 749,883 bytes)
were removed with exact file paths after qualification. They can be regenerated
from the retained fixture; the staged directory now contains only authored
module, fixture and controller inputs. Those three authored inputs have now
been moved once; the empty draft directory was removed without recursion.

## Owner placement and integration

1. Placement is complete. Default controller paths select the normal folders;
   do not use --draft. A follow-up process check found whole-src scan PID 23596
   had started before these two new src modules were placed. Its owner must
   reconcile the selected-file manifest before claiming current full-source
   coverage. The scan was preserved and the overlap is in the ledger. A move alone does not require
   recompiling the unchanged product: the controller can validate its image
   against the existing BUILD receipt using --build-evidence.
2. Include fb_linter_enum_portability.bi after fb_linter_default_call_rules.bi
   in main and add FblintRunContextRule(RunEnumPortabilityChecks, FilePath)
   after the default-call context dispatch. Register ENUM-007, public text and
   ruleset version. Preserve explicit selection only.
3. Freeze and qualify the combined image with --linter <owner-image> and a
   fresh docs receipt, without --build. No compiler/common-reader change or
   legacy selection/loader hook is required.
4. After acceptance under the owner's release procedure, update the Clippy
   inventory row and durable generator override together. Its current
   C-boundary/intent rationale is obsolete for this native value-stability
   check. No inventory or generator was edited by this worker.

Private reproduction before integration:

```powershell
& C:\freebasic-js\toolchain\ucrt64\bin\python.exe C:\fblint\audit-tools\qualify-enum-portability.py --build-evidence C:\fblint\docs\ENUM-PORTABILITY-DRAFT-QUALIFICATION01-BUILD.json --receipt C:\fblint\docs\ENUM-PORTABILITY-DRAFT-NEXT.json
```

Current formal audit count is 619 open after owner .231 promotion. This
completed private implementation is not a shared installation or closed row.
SIM112's separate shared string-width prerequisite remains with the owner;
none of its stable inputs was changed while implementing this target.

<!-- end of UPSTREAM-ENUM-PORTABILITY-HANDOFF.md -->
