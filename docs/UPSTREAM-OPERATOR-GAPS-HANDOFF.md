# Owner installed acceptance, 2026-10-15

Qualified .235 installs all four rules as FBL-FMT-027/028/029/030. Four unchanged inputs were moved to their final src/, fixtures/ and audit-tools/ locations after nodecap5 job 25904 and parent 14920 terminated. Actual combined qualification passes 27 cases and 18 independent models. Seven policy controls and nine installed controls pass, including all 45 Windows jobs-4 fixture sites. Installed accepted=4, unavailable=0, skipped=0, operational_errors=0. Inventory now has 365 mapped and 610 open; all four rows and durable overrides agree, with twelve reducer controls passing. The private worker image is removed after combined acceptance as requested below. Five later source edits are preserved outside the qualified snapshot. Compiler 17C0FE is unchanged. See COMBINED-235-COMPLETION01.json. The original private handoff below is historical.

# Operator gap batch handoff, 2026-10-15

Owner: easy-target worker, thread 01a0bc48-9b9c-71a0-9738-620bf268bba2.
Targets: Ruff E221/E222/E223/E224, proposed opt-in FBL-FMT-027/028/029/030.
Status: all four rules are privately qualified and ready for owner integration.
No inventory closure or installed-tool replacement is claimed.
Installed .234 and the qualified E211 inputs remain untouched by this worker.

The [Ruff implementation](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/pycodestyle/rules/logical_lines/space_around_operator.rs)
defines four independent gap policies, gives tabs precedence over multiple
spaces, and assigns a gap between adjacent operators to the preceding operator.
The FreeBASIC adaptation keeps those distinctions and uses actual parsed roles.

## Isolated files and owner hooks

Inputs are under `build/operator-gap-work`:

- `fb_linter_operator_gaps.bi`, final destination src/;
- `test_operator_gaps.bas`, final destination fixtures/;
- `qualify-operator-gaps.py`, final destination audit-tools/.
- `build-operator-gaps.ps1`, final destination audit-tools/.

Include the consumer after `fb_linter_default_call_rules.bi` and dispatch
`FblintRunContextRule(RunOperatorGapChecks, FilePath)` in the context pass.
Register all four format IDs, severity info and explicit-selection only. The
controller's generated main/catalog supply these hooks privately. The owner
retains shared registration, compiler/reader, version, inventory and promotion.

## Native roles and independent policy evidence

Original EX unary/binary operators retain their physical spelling before
constant folding and UDT overload lowering. Actual compound-assignment receipts
prevent manufacturing a second binary operator from the lowered assignment.
Their separately consumed '=' is coalesced only when physically adjacent to
the first token. Native pointer-address kind and repeated-dereference count
receipts cover @ and each explicit * prefix, without mistaking VarPtr for @.

Native source-assignment coordinates may describe an initializer's DIM token,
so location alone never proves '='. Independently retained original values
also establish a bounded backwards equality boundary. It handles const/enum
values, defaults, declaration initialization and result/property writes, without
scanning an entire statement for guessed operators. Comparisons and compound
tokens are not split into a spurious standalone '='. All source bytes are fresh
and hash-checked, and operator spelling is checked against the native role.

Operator tokens are deduplicated before gap checks. A second index by token end
assigns adjacent-operator gaps consistently even when only one policy is selected.
Each side is classified separately; a mixed space/tab run belongs to the tab
policy, not both policies. Leading indentation is excluded. Whitespace into a
comment belongs to comment layout; only the immediate actual gap is reviewed.
Generated macro operators do not acquire invented caller spelling. Physical
#Line maps remain valid independently of old expression physical flags.

Native binding does not imply a recommendation to change evaluation. Findings
are advisory and have no automatic fix. Original comments, continuations,
language widths, overload resolution and program bytes are not changed.
Root-local heap indexes, source/file limits, 32-million-step work bounds and
250000-site limits protect traversal and publication. No mutable semantic
scratch is shared with another rule or root.

## Qualification history and integration boundary

The independently accepted initial probe contains 19026 rows. The expanded
fixture compiles with all warnings enabled. QA01 matched 42 of 43 expected gaps;
the missing @ had a dedicated native receipt, not an EX row. The corrected
consumer includes that receipt and repeated * counts, with new controls.

QA02 compiled without diagnostics but detected four shared-source changes in
ASCII comparison, enum portability, environment casing and no-effect replacement.
The raw drift is preserved, not cleared or treated as a coherent source gate.
Their current headers have additional documentation. QA03 had zero build drift
and matched 43 of 45 sites. The dedicated pointer prefixes lacked a physical
filename; the corrected consumer sets it and rejects a missing physical source.
QA04 compiled without diagnostics but detected a changed semantic reader.
Neither drifted build is accepted as a coherent source gate. No body-equivalence
inference is substituted for missing pre-edit snapshots.

The full-src scan PID 8400, parent 8352, is terminal according to the integration
owner's ledger. It did not establish whole-source acceptance. New hooks and
placement remain owner-controlled, not automatic consequences of scan exit.
This worker did not edit the changed shared paths or interrupt a peer process.

QA05 uses the same source-read boundary as audit-tools/build-candidate.ps1:
once the owned FBC starts GCC, hash the emitted C and recheck every BASIC input.
Later source drift is retained separately and cannot alter that emitted C.
An unobserved boundary, changed parsing input, timeout or compiler diagnostic
still rejects the build. No source tree copy or retained generated-C archive is
introduced. This avoids repeating a monolithic build for edits after parsing.

## Completed focused gate

OPERATOR-GAPS-QA05.json passes 27 actual CLI cases, 18 independently accepted
native models and all 45 annotated baseline sites. Cases cover jobs 1/4 exact
finding parity, four independent selections, no fix, compilerless quiet,
Linux/Win64/Win32/FreeBSD/DOS frontend models, six encodings, four dialects,
renaming, physical #Line maps, suppression, include ownership and empty input.
The unavailable-capability and damaged-operand controls both refuse atomically
with no findings; these expected refusals are not successful semantic acceptance.
Every other semantic CLI case has accepted=1, unavailable=0, skipped=0 and
operational_errors=0. Cross-target native runtime behavior is not claimed.
The two authored BASIC files pass installed .234 strict static lint with zero
errors, warnings or information findings. This is separate from semantic proof.

The QA05 build exits zero with no diagnostics, one pinned emitted C file,
zero source-read drift and zero later source drift. FBC itself is unchanged.

| Qualified input or evidence | SHA-256 |
| --- | --- |
| fb_linter_operator_gaps.bi | F29FBCE01F71727F256F6E71CC028E3148EF7A897824A4566C4E0ABED4B1E422 |
| test_operator_gaps.bas | B7FC685EE7596310254F4856C113CD4743D48629F3C94FA976A07D99F0EC4E7C |
| qualify-operator-gaps.py | FE88FFBDE93150C712814C78F1BF0C85D5E19AC98A46EC3B00B3B74202A20E08 |
| build-operator-gaps.ps1 | A3A034D28116C20C504277896627D32E5CA646A211B56A4E0FCED0F786612FDE |
| fb_linter_operator_gaps_candidate.exe | ABA4591EFFCD476D229021FA31FF72F65FF006F02D4E8A9EE1533B7F8FCAC01F |
| OPERATOR-GAPS-QA05.json | 832DED84B3160D962E736CCCF75C5878B0E50F217230921A2567B753C23E7356 |
| OPERATOR-GAPS-QA05-BUILD.json | B4F926DB2ABFF00F2B73E380C3BF7B6244B1740F59A09EAE04407E00D755FD5A |
| native semantic producer | 17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C |

The full receipt pins all imported independent validators and native build tools.
No current-source combined or installed acceptance is inferred from this private
image. The inventory is 614 open (341 deferred plus 273 partial), 361 mapped,
2127 not applicable from 3102 rows. All four rows remain deferred until owner
acceptance. Installing all four would reduce the open total to 610, absent other
inventory changes. No compiler/common reader prerequisite is pending here.

At the final check, new whole-src nodecap5 scan PID 25904 selected C:/fblint/src
and semantic root src/fb_linter.bas. Keep these four staged inputs stable and
do not add the consumer to src while that scan owns its source boundary. Its
owner must record the actual outcome. This worker did not interrupt that scan.

After that boundary clears, the integration owner can place the four files,
add the hooks above and run the same gate against the combined image without
rebuilding a private image. Before placement use --draft; after placement omit
it. Use --linter with the combined image and a fresh --receipt under docs.
Do not pass the private --build-evidence receipt for a different combined image.
Retain the candidate until combined acceptance, then remove the fixed private
image slot. Disposable owned probe C/sidecar files and the one-use inspector
are removed; the source inputs and pinned QA history remain. Cleanup removed
seven regenerable C/sidecar files (1823608 bytes) and the one-use inspector
(2148 bytes), all from the owned work directory. No peer artifacts or rollback
images were deleted. The temporary 44 MB emitted C was removed automatically
when the successful gate closed its scratch directory; its SHA-256 remains
in the build receipt. Removed probes can be regenerated from retained inputs.

<!-- end of UPSTREAM-OPERATOR-GAPS-HANDOFF.md -->
