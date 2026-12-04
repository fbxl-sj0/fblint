# E303 physical blank-line adapter handoff

File: UPSTREAM-BLANK-LINES-HANDOFF.md

Owner: easy worker, thread 01a0bc48-9b9c-71a0-9738-620bf268bba2.
Integration owner: thread 01a11122-c112-7b00-9ebe-3a57f9e92562.
Coordination: throughput-handoff-20261010. Recorded 2026-10-15.

## Implementation and native policy

Ruff E303 is adapted through existing FBL010, not a second diagnostic ID.
The old file-wide excessive-blank aggregate is replaced by one finding at
each following nonblank physical line. Allow two blank lines before an
unindented line, one before an indented line. Indentation is a presentation
policy, not a claim about FreeBASIC block membership. Unindented procedure
bodies remain valid and use the unindented limit. `.bi` files are ordinary
FreeBASIC source, not Python typing stubs.

Reference: [Ruff's primary blank-line implementation](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pycodestyle/rules/blank_lines.rs).
Its E303 limit selection uses the following logical line's presentation
indentation. Python import-sort configuration does not apply to FreeBASIC
textual includes. No upstream source was copied into the implementation.

Nested block-comment contents and unfinished explicitly continued statements
are excluded. Nonempty comments break blank runs and can own a following-line
finding. Blank-only files and trailing EOF blank runs are left to FBL-FMT-002.
Only native horizontal separators make an empty line; Unicode space inside
otherwise nonempty source is not reclassified as a native blank line.
The shared decoded cache preserves CR, LF and CRLF line identities and BOM
UTF-8/16/32 input. No automatic removal or encoding rewrite is offered.

The pass stages all sites and publishes only after validating the complete
source. Invalid encoding, NULs, unterminated or ambiguous literals/comments,
changed or indirectly unknown keyword state, raw DATA uncertainty and budget
exhaustion refuse without early findings. Native context/OPTION facts allow
proven modern macro and expression-DATA source. No compiler change or new
semantic capability was required. Compilerless legacy ambiguity is not guessed.

Work is bounded by the existing source-cache limits, 128 MiB of lexical work
and 250,000 retained sites. Site storage grows geometrically from 256 entries.
Publication stays on the main thread after the source workers join and uses
the existing physical-site suppression consumer.

## Files and current identities

| File | SHA256 |
| --- | --- |
| src/fb_linter_blank_lines.bi | 851C446ED4EA30F48BB7BA9DE2BFE40190226BABEBE83A38EE8A046C915DFCBF |
| fixtures/test_blank_lines.bas | 447DFDCF4B554BF77CC86E6F1942CD6DE0F744776871F12F699B5FE4F388BB33 |
| audit-tools/qualify-blank-lines.py | 55FEC6D584531FFE24169A2B7A40F4A8BB261B3C3BA79508BF1AF577FA3916D2 |
| private fb_linter_blank_lines_candidate.exe | BAAAED61DF00B47FE144237D1CE3929B1B4C5660040E29B6813370B77CBBD37F |

The worker changed no shared main, catalog, generator, inventory, version,
installed tool or compiler. The owner has since applied the shared hooks and
explanation for `.229`, removing the now-unused old blank-run counters.
The module belongs after the delimiter-spacing include; its call belongs
after RunDelimiterSpacingChecks in the ordinary FreeBASIC source pass.
The prior file-wide FBL010 publication must stay removed.

## Focused evidence

`BLANK-LINES-QUALIFICATION02.json`, SHA256
`5D7418EC5ECE26FF3DADBEC4F32A93DC082F20EA5BB27C65F24B1A49A32EF909`,
passes 52 cases with 458 matching pins. Tests cover exact thresholds/sites,
leading and EOF runs, comments, strings, tabs/formfeeds, typed REM identifiers,
incomplete editor buffers, late malformed-source refusal, suppression ownership,
300-site storage growth, ordered jobs 1/4 parity, six encodings across three
line endings, accepted modern macro/DATA facts and accepted Windows/Linux-target
models for the valid main fixture. Native Linux execution is not claimed.

`BLANK-LINES-POLICY02.json`, SHA256
`F160426111F166D3F0988093FAF679F0E50CCD983ECE09ABA66811AE867DA219`,
passes three additional controls: no FBL010 under strict default, exactly five
physical FBL010 findings under style default, and zero automatic fix plans.
Installed static lint of the new header returns zero errors/warnings/info.

The private image was built once with warnings, runtime checking and worker
support. It used a temporary generated main with only the proposed integration
hooks. All generated BASIC/C/ASM/object scratch files were removed automatically;
only the fixed 14.6 MB candidate remains. The qualification receipt pins the
current source but is runtime evidence for that private harness image, not a
source-read receipt or qualification of the owner's different candidate.

QUALIFICATION01 and POLICY01 are historical. An extra native check exposed
compiler-invalid blank physical lines immediately after `_` in the first main
fixture. Three continued expression lines now replace those blanks without
moving expected sites. The current controller separately labels incomplete
editor buffers and requires actual semantic acceptance for compiler-backed
cases; the valid main fixture now has accepted Windows and Linux-target models.

## Owner boundary and next action

All worker inputs above are held stable. FREEZE01 for `.229` pins the old fixture
and controller. Refresh those two test pins before candidate qualification;
there is zero frozen product-source drift, so this does not require restarting
the active product build. Preserve the original freeze and historical receipts.
Run the current qualifier against the owner's actual candidate, then the focused
profile/fix/explanation checks and normal owner promotion smoke. Do not repeat
unrelated rule suites or dense default timing just to test physical blank runs.

Example, using the already-built owner image:

```powershell
& C:\freebasic-js\toolchain\ucrt64\bin\python.exe `
  C:\fblint\audit-tools\qualify-blank-lines.py `
  --linter C:\fblint\fb_linter_integration_release_candidate.exe `
  --receipt C:\fblint\docs\BLANK-LINES-INTEGRATION-229-FOCUSED01.json
```

The controller's `--build` mode is the preintegration private harness helper.
It deliberately refuses main files whose integration hooks already changed.
After integration, use the normal build-candidate helper and `--linter` mode.

The integration owner updates the Ruff E303 CSV row and durable generator
override together after its combined gate. The worker claims no closure:
625 targets remain open at this handoff. Installed `.228` and its unchanged
semantic compiler stay intact until owner qualification/promotion.

End of UPSTREAM-BLANK-LINES-HANDOFF.md.
