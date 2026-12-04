# Environment key casing and native string-width handoff

Integration-owner acceptance, 2026-10-15: installed in the qualified shared-source
.232 pair. The combined controller, native-width regressions and installed
smokes pass. The corresponding CSV row and durable generator override are
mapped. Current inventory: 616 open. See COMBINED-232-COMPLETION01.json.
The shared prerequisite is applied; original private scope below is historical.

Worker: 01a0bc48-9b9c-71a0-9738-620bf268bba2. Date: 2026-10-15.
Status: privately qualified and now placed in normal folders, with a tested
shared-query prerequisite still pending owner acceptance. The .231 frontend
hold is released. The owner retains the shared reader fix, catalog/dispatch
and release authority. No product logic, compiler or installed tool was changed
by this placement; all four authored-file byte hashes below are unchanged.

Current paths: src/fb_linter_environment_casing.bi,
fixtures/test_environment_casing.bas, fixtures/width-smoke.bas and
audit-tools/qualify-environment-casing.py. Draft paths no longer exist.
Five-file static lint of this handoff plus the enum handoff passes with zero
warnings. The earlier 15-case/width-smoke evidence remains historical private
proof, not a new current-source combined gate. Current dependency revalidation
finds later owner changes in qualify-permission-modes.py,
fb_linter_semantic_string_values.bi and fb_linter_semantic_native_calls.bi.
Keep those edits; qualify the next actual combined image rather than repeating
the old private build or claiming all historical dependency pins still match.

## Target and behavior

Ruff SIM112 (`uncapitalized-environment-variables`), proposed explicit-selection
FBL-STYLE-014. [Reference implementation](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/flake8_simplify/rules/ast_expr.rs).

The rule checks actual compiler-owned ENVIRON/SETENVIRON identities and
compatible resolved C aliases, not source function names. Supported C aliases:
getenv, secure_getenv, setenv, unsetenv, putenv, _putenv, _putenv_s, _wgetenv,
_wputenv and _wputenv_s. Microsoft underscored interfaces require a native
Windows target. C APIs require bodyless compatible external linkage, argument
roles and return types; the FreeBASIC interfaces require runtime identity.

Compiler-owned constant payloads cover literal/constant/folded/macro keys,
constructors, grouping, continuations and available selected optional defaults.
Runtime values remain unknown. ASCII lowercase is an opt-in naming convention,
not proof that a variable is missing or erroneous. The exact lowercase proxy
exceptions are http_proxy, https_proxy and no_proxy. Setter NAME=VALUE inputs
check only NAME. All supported runtime interfaces use C termination, including
ENVIRON's FBSTRING wrapper, so lowercase after NUL is not mistaken for key text.
Wide Microsoft names use their UTF-16 contract. No locale-sensitive conversion
or environment existence is guessed, and there is no uppercase autofix.

Source hashes, decoded coordinates and include ownership use existing checked
queries. Sites are staged and published atomically. Work is bounded at
32,000,000 steps and retained sites at 250,000, with geometric storage growth.
No environment query/setter is linked or executed by these parser-only tests.

## Actual prerequisite, not a compiler gap

The first image passed the four Linux controls, then correctly refused the
whole Windows batch: "string value source wchar width is unavailable". The
model was accepted with zero ordinary lint errors. The shared string reader
looked up the optional legacy ConstantNumericTypeBytes array, which this rule
does not load. The accepted module already has the authoritative Y width.

`ENVIRONMENT-CASING-STRING-WIDTH-PREREQUISITE.patch` replaces two legacy reads
in src/fb_linter_semantic_string_values.bi with the current expression module's
native Y record: one in WCHR construction, one in wide constant payloads.
It does not change parsing, add compiler facts or mutate global capture state.
The patch passes a non-mutating git apply --check against the current file.
At the original private qualification the shared file had SHA-256
D2204E727D19630AAC5D15716C6A6E91868F0EE9B40F8F5E76DB40BC7614E03D.
Later owner header documentation changed that file hash. The two-query patch
still passes git apply --check, and remains unapplied. The newer ASCII-comparison
handoff records the current header and private-preload hashes for the same fix.

The second private build preloads an exact patched header before existing
consumers, using its ordinary include guard. Simply placing an override in an
include directory is insufficient because nested includes resolve beside the
shared source. The controller explicitly records the preloaded file's hash:
98A0E6BD40D09D0609D4CB8E945C36D9A380203190C6CD4BA12E4FF22596CAB4.
This is a private prerequisite, NOT evidence that the shared reader was fixed.

## Qualification

ENVIRONMENT-CASING-DRAFT-QUALIFICATION02.json passes 15 focused cases with
10 independently read native models. Linux/FreeBSD have exactly 19 sites;
Windows 32/64 have 24 including wide CRT calls. Other controls cover plain UTF-8
and BOM UTF-8/UTF-16BE/UTF-32LE, #Line, identifier renaming, worker 1/4 exact
parity, suppression, no autofix and compilerless no-guess behavior. A reduced
linkage contract is independently accepted before product refusal; a damaged
string payload is independently rejected, with no partial findings.

ENVIRONMENT-CASING-WIDTH-SMOKE01.json additionally exercises WCHR values with
embedded NUL, forcing the constructor's second prerequisite query. Its model
independently accepts 16,382 rows; the product accepts one model, reports only
10:31, and leaves uppercase PATH plus NUL/lowercase tail quiet. No operational
error occurs. Together the suite and smoke exercise both changed width queries.

Both private warning-enabled/-exx/-mt builds exited zero without diagnostics
or recorded source drift. The fixed slot holds only the final image. The first
receipt is historical failure evidence, not a current passing gate. The
controller captured the complete source snapshot before/after building, but
does not observe the independent frontend read boundary or claim whole-tree
qualification. All 46 final focused pins were rechecked with zero drift.

Installed static lint of the draft module, main fixture and width smoke passes:
3 files, zero errors/warnings, --no-config --no-semantic --profile strict
--target windows --honor-suppressions. Native fixture compiles are warning-free.

## Stable staged files

These qualified files have now been moved to the current paths above. Their
bytes are unchanged and they remain unlinked until the owner adds the hooks:

| File | SHA-256 |
| --- | --- |
| fb_linter_environment_casing.bi | 471D6D852C9087C93FADC62DF9DC0F111294FBC232290494B5A715846A17B700 |
| test_environment_casing.bas | 3454683307797E2FC7657C701EAF39D168B6C24FC13E48B0FEEAD0D5D88E8A70 |
| qualify-environment-casing.py | 5D5D84B9A792E95D201AA39EDD0948A266547F461A82047EC2453089EBC15243 |
| width-smoke.bas | E741D09DF9DC28C8F3BC01B96E3E4C51F153D1AA9D09BF0DC0F15F9FDCA2A8E7 |

Other pins:

| File | SHA-256 |
| --- | --- |
| fb_linter_environment_casing_candidate.exe | CA986EDF559BA464FD20763AF041FCAB4F4605DF9CEB3CDDC8442FCC162D4F0E |
| docs/ENVIRONMENT-CASING-DRAFT-QUALIFICATION02.json | 2D9705193E3E71FD0A864DA329F12949F5CF37640DBA991C05BB0CAC275BEBE9 |
| docs/ENVIRONMENT-CASING-DRAFT-QUALIFICATION02-BUILD.json | 77CDC81C25C3CCF6102E042603FDC07345DF179F441849C9E89105ECB8F80242 |
| docs/ENVIRONMENT-CASING-STRING-WIDTH-PREREQUISITE.patch | 315DE5B561FE5C898734A2A11BC3794877393360D72CA598B3A311F9BA6E8703 |

The standard semantic producer remains unchanged. No compiler build was needed.
The formal controller removed both temporary build/test directories. Following
placement, nine regenerable probe outputs (2,937,042 bytes) and the one-off
1,790-byte query script were removed. Authored fixtures and passing image were
preserved. The empty draft directory was removed without recursion.

## Exact next integration actions

1. With the frontend hold released, apply/review the two-query shared
   reader patch. Preserve unrelated reader edits and use native module Y facts,
   not a selection workaround that forces all legacy constant captures.
2. Placement is complete, with exactly one source copy and preserved hashes.
   Use the controller's normal paths, not --draft. A follow-up process check
   found whole-src scan PID 23596 started before the two new src modules were
   placed. Its owner must reconcile the scan's selected-file manifest before
   claiming current whole-src coverage. The worker preserved that job and
   recorded the overlap in UPSTREAM-RULE-AUDIT.md; no further source addition
   is being made during that scan.
3. Include fb_linter_environment_casing.bi after fb_linter_default_call_rules.bi
   in main and add FblintRunContextRule(RunEnvironmentCasingChecks, FilePath)
   after the default-call context dispatch. Register STYLE-014, explanation and
   ruleset version. Keep explicit selection only; no legacy loader hook.
4. Qualify the coherent combined image with the controller's --linter and a
   fresh receipt, without --build or --native-string-widths. The latter switch
   is only for the private prerequisite experiment, not product integration.
   The unchanged private image can also be reused after placement by supplying
   its BUILD receipt; placement alone does not require a product rebuild.
5. Retain focused wide-string checks for existing shared-reader consumers when
   accepting the prerequisite. Do not substitute an unrelated broad matrix.
   Update SIM112's CSV and durable generator override together after acceptance
   under the owner's promotion procedure; neither was modified by this worker.

Private reproduction before integration:

```powershell
& C:\freebasic-js\toolchain\ucrt64\bin\python.exe C:\fblint\audit-tools\qualify-environment-casing.py --build-evidence C:\fblint\docs\ENVIRONMENT-CASING-DRAFT-QUALIFICATION02-BUILD.json --receipt C:\fblint\docs\ENVIRONMENT-CASING-DRAFT-NEXT.json
```

Current audit count: 619 formally open after owner .231 promotion. This privately qualified target still
needs the shared prerequisite and combined acceptance; placement is complete.
It is not another installed or closed row.

<!-- end of UPSTREAM-ENVIRONMENT-CASING-HANDOFF.md -->
