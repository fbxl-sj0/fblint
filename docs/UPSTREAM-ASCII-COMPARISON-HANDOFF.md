# Manual ASCII comparison handoff, 2026-10-15

Integration-owner acceptance, 2026-10-15: installed in the qualified shared-source
.232 pair. The combined controller, native-width regressions and installed
smokes pass. The corresponding CSV row and durable generator override are
mapped. Current inventory: 616 open. See COMBINED-232-COMPLETION01.json.
The shared prerequisite is applied; original private scope below is historical.

Owner: easy-target worker, thread 01a0bc48-9b9c-71a0-9738-620bf268bba2.
Target: Clippy `manual_ignore_case_cmp`. Proposed opt-in ID: FBL-STR-024.
Status: privately qualified across String, WString and UString, WITH the
unapplied shared string-width prerequisite already queued for SIM112.
Not installed or mapped. No compiler executable was rebuilt or changed.

The [Clippy implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/manual_ignore_case_cmp.rs)
recognizes ASCII folding used for equality/inequality. The FreeBASIC consumer
uses actual runtime bindings and selected mode values, not function names.
It offers no automatic rewrite. Default/locale/Unicode folding is not ASCII
mode, and an arbitrary opposite constant is not necessarily canonical.

## Files now in their normal folders

These inputs were moved, not copied, after the owner released the .231
frontend hold. All four byte hashes match their qualified draft inputs.

- `src/fb_linter_ascii_comparison.bi`:
  `30DB2A7368225929C6F6EA8F73876F648BA0E45A9B9BEC1F99C03843BB491A34`.
- `fixtures/test_ascii_comparison.bas`:
  `44EFD10819B4CD82246A1C90BC691EFEE09FE36F3A608EE9BDD7CC2C513BA63C`.
- `fixtures/test_ascii_comparison_runtime.bas`:
  `52ADCB844C8015E40E8EFE6D8E7E15976604D3194EBAB64546031E7B8E776BD6`.
- `audit-tools/qualify-ascii-comparison.py`:
  `79983D1F6A394A9FFC955BFABEC6DADFA1AF868E3DD76974AE47055CC13DE819`.

Include after the existing operator-spacing/native-query helpers; the private
main uses the later `fb_linter_default_call_rules.bi` boundary. Dispatch
`FblintRunContextRule(RunAsciiComparisonChecks, FilePath)` in the context pass.
Keep FBL-STR-024 explicit-selection only. Common catalog, main, version,
inventory/generator and promotion changes remain the integration owner's work.

## Native facts and behavior

Require complete ownership, parsed-expression-origins, parsed-macro-expressions,
selected-call-argument-inputs and procedure-linkage. Original builtin equality
and inequality select operands. Parsed grouping is transparent; overloaded
comparisons and user procedures with UCase/LCase-like names are not intrinsics.
Only actual runtime aliases are accepted:

- fb_StrUcase2 / fb_StrLcase2, narrow descriptor strings;
- fb_WstrUcase2 / fb_WstrLcase2, zero-terminated wide strings;
- fb_UStrUcase / fb_UStrLcase, Unicode strings with FBSTRING descriptor ABI.

The selected native mode must be fully known as 1. Unknown, default, zero and
other modes are not assumed ASCII. Two folded operands must have the same
direction AND string domain. Mixed byte/wide/Unicode folding is not equated.
A single folded operand requires a known opposite string whose relevant units
are already canonical. A lowercase byte after embedded NUL still disqualifies
a narrow uppercase constant; wide strings terminate at NUL. Constructor,
named/computed mode, macro and source-remapped controls use native receipts.
An erased/unevaluated application without a surviving call does not establish
runtime allocation; SizeOf is explicitly quiet.

The wide runtime returns a wchar pointer. Native E has value dtype 7 (wstring),
N has ABI dtype 39 (7 plus the one-pointer 0x20 flag), and the exact F return
dtype is 39. The source-expression H relation binds that application. A local
bridge admits only these two declared runtime aliases and this exact type
relationship; it does not match arbitrary casts or user pointer-return calls.
UString's distinct source type instead consumes a String descriptor formal.
These facts suffice without a compiler extension. The bridge is a possible
future common-query improvement, not permission to broaden unrelated readers.

Fresh source hashes, checked physical operators, mapped macro anchors and
preflighted atomic publication protect reporting. Scratch is root-local and
bounded to 32 million steps and 250,000 sites. No expression is reparsed from
source text, and no generic purity/effect equivalence is invented.

## Compatibility and guidance

The previously missing replacement now ships: C:/FreeBASIC/inc/string.bi
declares StrComp and fbTextCompare, and its actual installed runtime links.
The runtime fixture checks all 65,536 byte pairs with both upper/lower folding
plus three embedded-NUL/length cases: 131,075 value checks pass on Windows.
That is narrow-string value evidence, not native execution proof for other
targets, wide/Unicode replacements, effects, allocation failure or locale.

StrComp takes descriptors by reference and sets Err. Removing copied operands
can also change snapshots/evaluation interactions. Diagnostics explicitly
retain those review obligations. They recommend comparison in the ORIGINAL
string domain; they do not suggest converting WString/UString into narrow
strings merely to use StrComp, nor promise a standard wide replacement API.

BOM-marked literals really change type. The discriminating frontend run
independently accepted its model and emitted fb_WstrCompare for those literals,
versus fb_StrCompare for byte-string comparisons. The controller therefore
marks five byte-literal positives separately. Baseline has 16 sites; the
BOM variants have 11. This is a compiler-confirmed semantic distinction, not
an expectation changed to conceal a consumer failure.

## Required common reader change

The shared string reader still reads optional legacy ConstantNumericTypeBytes(7)
for constructors and constant payloads. Under explicit selection that array
can be empty even though native Y is complete. Use the two module-specific
Y queries from `ENVIRONMENT-CASING-STRING-WIDTH-PREREQUISITE.patch`.
Its dry-run still passes against the current header. Do not force legacy
captures or rebuild the compiler for this consumer-query correction.

Current shared reader SHA256:
`7FB83F293391C576DF6CEC21952F11B6D1192E08E55B85D088894097001B7AAD`.
Private preloaded reader with only those two query replacements:
`A0ED27C1EB5A97DAC0B483F326E1EF217A3D0F7F7BAEE28A8811A085E5F3DC11`.
The header has four newer documentation lines than the original SIM112
snapshot; that explains the different full-file hash. The common header was
not changed by this worker.

## Passing evidence and next owner action

Private candidate `fb_linter_ascii_comparison_candidate.exe`:
`E94632A06743FEA6A674C1AB86E8C3C52C0BF6892D255260FA3AD9B19D834EE3`.
`ASCII-COMPARISON-DRAFT-QUALIFICATION06.json`:
`9235BA827E24A53B23B1CB146C3D24D0CFB7AF45B1E4817F85EF82B1BB44ED76`.
`ASCII-COMPARISON-DRAFT-QUALIFICATION06-BUILD.json`:
`A1E1D0881B0BB10EE195954842B3842F07FC73B19037D8754C4D5B21F02882B1`.

All 18 CLI controls pass with 13 independently accepted native models.
Coverage includes all three domains, canonical/noncanonical constants,
opposite directions, modes, macros, fake procedures, SizeOf, NULs, mixed-domain
negatives, exact jobs 1/4 parity, Linux/Win32/Win64/FreeBSD/DOS facts, three BOM
encodings, renaming, #Line, suppression, included-file ownership, no automatic
fixes, compilerless quiet behavior and atomic capability/operand refusals.
All 52 focused pins matched before placement. The four moved inputs retain
identical hashes at their new paths; the other 48 pins remain at the original
locations. A second post-placement check verifies all 52 hashes using exactly
those four old-to-new path remaps, with zero drift. Three authored BASIC files pass installed static lint with zero
warnings, including after placement. That is not substituted for semantic tests.

The successful warning-enabled build has no diagnostics or source drift. Its
main/catalog and patched reader were private immutable generated inputs, not
a current combined-source qualification. Earlier raw receipts are historical:
01 exposed wide literals, 02 qualified only the narrow subset, 03 exposed the
Unicode descriptor ABI, 04 captured an unrelated shared-catalog drift, and 05
exposed the wide pointer/value projection. None is used as full acceptance.
The raw catalog-drift flag was preserved; no unchanged image was rebuilt just
to clear it. The final build contains the actual pointer/value bridge fix.

Owner: apply/review the queued common reader fix, register this module, then
run the controller at its current audit-tools path against the actual combined
candidate WITHOUT --draft or --native-string-widths. Reuse the normal paired
qualification/promotion procedure. CLI generation needs C:/FreeBASIC/inc as
an include root; -prefix alone did not supply this optional header here.
No unrelated broad matrix is requested. Keep the passing private image until
combined acceptance. The old narrower intermediate image and regenerable
probes were removed only after this full gate passed, reclaiming 18,107,977
bytes plus the one-off 2,280-byte inspection script. No archive was created.
The now-empty owned draft directory was also removed without recursion.

At the final observation the owner has promoted .230, SHA256
`678EA81E4D6E80178B71109E3A9895D0025D0B65700C740498154FD10C487210`.
The permission-notation target is mapped. Formal open count: 623, comprising
350 deferred and 273 partial. This worker made no inventory or installed-tool
change. FBL-STR-024 remains pending combined acceptance, not falsely mapped.

<!-- end of UPSTREAM-ASCII-COMPARISON-HANDOFF.md -->
