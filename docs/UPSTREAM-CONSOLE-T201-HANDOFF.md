<!-- Project: fb-linter upstream audit
File: UPSTREAM-CONSOLE-T201-HANDOFF.md
Purpose: Record installed evidence for the Ruff T201 console-policy adaptation.
Responsibilities: Upstream comparison, exact consumer, tests and durable mapping.
This file intentionally does NOT claim new code, portable stderr or inventory closure.
-->

# Ruff T201: existing installed console policy

Owner acceptance, 2026-10-15: primary-source comparison and all three source/
fixture pins were verified. Nine focused cases pass again on installed .237,
SHA-256 AA000BF904288986FF350E9B8AE1501F659AE8788E3C5FAF82447270BA82182A,
in COMBINED-237-INSTALLED-T20101.json. The inventory row and durable generator
override now map Ruff T201 to existing FBL-IO-021, with three reducer controls
passing for this target. No new consumer or rule ID was added. The controller
is preserved at audit-tools/qualify-console-policy-review.py. The historical
.236 proof and native adaptation below remain applicable.

Ready for owner inventory acceptance, 2026-10-15. Target `Ruff:T201` maps to
existing explicit-only `FBL-IO-021`; no additional consumer, rule ID, build,
compiler change or image promotion is required. This closes an outdated
inventory assessment, not a newly implemented feature. The owner retains the
shared inventory and generator writes.

## Upstream comparison and native boundary

[Ruff's implementation](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/flake8_print/rules/print_call.rs)
checks resolved builtin print calls. It exempts nonstandard file targets;
omitted/None and qualified sys.stdout/sys.stderr targets remain selected.
It does not prove the call was debugging, and deletion is an unsafe optional
fix. The [rule description](https://docs.astral.sh/ruff/rules/print/) explicitly
notes legitimate command-line output.

The useful FreeBASIC counterpart is the existing selected direct console
restriction, not a default Print ban. Native PRINT, ?, WRITE and USING output
with compiler-confirmed logical stream zero is selected, including constant
zero expressions. Numbered files, printer output and unknown streams are not
selected. Runtime identity and canonical formal ownership distinguish output
from similarly named source functions. Exact parser statement/macro ownership
provides the site, not the generated helper name or printed text.

FreeBASIC has no builtin sys.stdout/sys.stderr object pair. Stream zero is its
screen/console abstraction, not portable OS stdout or stderr identity. Handles
opened on CONS/ERR remain explicit numbered streams outside this direct policy,
just as opening a file/device is not a qualified Python sys stream object.
This mapping does not close Clippy print_stderr or add destination-flow analysis.
The existing policy also covers WRITE as a native alternative to console PRINT.
It offers no automatic deletion because argument evaluation can have effects.

## Installed evidence

`CONSOLE-POLICY-T201-REVIEW02.json` passes nine focused cases and two independently
accepted native models. The real installed image is .236, SHA-256
`79011CBC8379B71A0FDEB00D823CA75437FA03E67B52D44556F1EFDB81B038A2`.
Producer SHA-256 is unchanged
`17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C`.

- Linux and Win64 supplied models: 20 exact findings each, equal jobs 1/4
  findings, independently checked physical locations.
- Suppression disabled: 21 sites; ordinary selection honors the one suppressed
  site. Included bodies, nested macros, separate colon statements, USING,
  typed output and runtime/source alias controls are in the fixture.
- Fix dry-run: 20 findings, zero planned/applied fixes.
- Default profile: zero console-policy findings, accepted semantic context.
- Semantic disabled: zero console-policy findings; no guessed Print matching.
- Live selected-only jobs 4: no supplied model or semantic cache, 20 findings,
  accepted=1, unavailable/skipped/operational_errors=0.

The eight semantic cases have one accepted context each and no unavailable,
skipped or operational errors. Subjects are compiled to native models, never
executed. REVIEW01 is a historical harness failure: its first seven cases
passed, then it incorrectly required semantic counters in disabled-semantic
output. REVIEW02 corrects that assertion, not the product.

Pinned source files already exist in their final locations:

| File | SHA-256 |
| --- | --- |
| src/fb_linter_console_output.bi | CDF06E76B7B99F4D59AFDE9EB9F7A9EC7E8ABB517708F9961C8BB4D0BB49FDAB |
| fixtures/console_output/test_console_output.bas | E891B431894FACFDAB1402233FC9C4288B6A31CF18391B28FE27B96A084429CE |
| fixtures/console_output/test_console_output.bi | 5AA9724D176EEE2B729975345C7B6BC1436382DD2AC28DC9A8B6A5F3E8CE5E52 |

New small qualification controller:
`build/console-policy-review/qualify-console-policy-review.py`, SHA-256
`E7F362BFC228E5B1420FE8C35A6290745227AE7A72B18616CD5E97E71B06CEF5`.
It writes one receipt and removes its bounded temporary native outputs. No
private executable, source-tree copy or retained models were created.

## Owner acceptance

No source hooks are missing: FBL-IO-021 is already registered and dispatched
on the installed image. After accepting the native adaptation above, change
only Ruff T201 from deferred to mapped, retaining ID/name/catalog identity and
mapping FblintRule to FBL-IO-021. Add a late
`Add-ReviewedUpstreamDisposition 'Ruff' 'T201' 'mapped'` generator override with
`-RefreshDisposition` and the identical rationale, before the final reducer.
Use `audit-tools/check-reviewed-inventory.ps1` with qualification name
`CONSOLE-POLICY-T201-REVIEW02` and a fresh receipt name to test fresh, stale and
already-mapped rows. The qualification supplies the required Targets/Rules.

Proposed rationale:

> Installed .236 FBL-IO-021 implements an explicitly selected direct console
> output restriction using compiler-bound runtime PRINT, ?, WRITE and USING
> identities and canonical constant-zero stream arguments. Exact native
> statement or macro sites, suppression, no-fix behavior, source lookalikes,
> numbered file/printer/unknown stream exclusion and default opt-out are
> qualified on the installed image. Ruff T201 resolves builtin print and
> exempts nonstandard file targets; the FreeBASIC adaptation uses logical
> screen/console zero, not a claim of OS stdout/stderr identity. Numbered
> CONS/ERR handles, arbitrary C output and wrapper/transitive output are not
> this direct policy. Nine focused cases, two independent native models and
> live no-bundle/no-cache generation pass in CONSOLE-POLICY-T201-REVIEW02.json.

Official open count remains 609 until the owner accepts the row. This target
alone would make 608. Along with the separately ready no-malloc contribution,
both accepted targets would make 607; do not subtract either twice.

<!-- end of UPSTREAM-CONSOLE-T201-HANDOFF.md -->
