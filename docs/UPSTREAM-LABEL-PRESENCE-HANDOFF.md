# Native label-presence dependencies: private integration handoff

Owner: `01a11122-c112-7b00-9ebe-3a57f9e92562`. Packet:
`C:\fblint\build\label-presence-work`, above private-constants READY `5D79DDF7`.
Existing rule: `FBL-CF-002`. No new rule or profile change.
Consumer: `1F75CFAFB377986C3BECD9005AFD951490B42FB23DD28FA0CBCC8567839698C7`.
Reused producer: `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The final exact pin set is `LABEL-PRESENCE-READY01.json`.

## Concrete gap and behavior

The current control-symbol provider already handles native source label
declarations, header/macro sites and physical/generated/branch references.
This packet preserves that implementation and fixes a concrete remaining use:
a selected DEFINED query depends on a label declaration even when no branch
targets it. The parent consumer incorrectly warns that such a label is unused.

The existing native PPT record supplies the selected symbol. The reference
index now retains that exact source label, checking its bounds and typed target.
An undefined query has no target and does not retain an arbitrary label.
Another symbol class or another same-spelled label is not a use of this label.
No token search, name comparison or source condition evaluation is added.
Missing required preprocessing capability or typed target facts refuse before
publication. The added capability demand applies only when FBL-CF-002 is active.

Source freshness is also checked when label analysis has no pending findings.
Otherwise a stale model in which every label was retained could return a clean
result without exercising the provider's previous finding-only source verifier.
Existing finite traversal/site/publication limits remain in force. There is no
automatic label deletion or removal of statements after a label.

The original Rubberduck checker, test and license are pinned at
`fae50adab188126a5e7d2a1cefc3328cc18af482` in `upstream/PIN01.json`.
Reference: [LineLabelNotUsedInspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/LineLabelNotUsedInspection.cs).
Its no-reference policy requires this FreeBASIC declaration-existence dependency
to be preserved; the original VBA rule supplies no FreeBASIC preprocessor model.

## Qualification and native counterexample

All 35 focused checks pass: direct4, project2, edges6, controls8, workflows8,
native2, neighbors4 and adoption1. Four Win64 native-text / Win64 stable-v1
binary / Win32 stable-v1 text / Linux native-text cases each report three
genuinely unused labels while retaining the selected presence dependencies.
Two procedures with same-named labels prove that only the selected identity is
retained. Header declarations, generated declarations, macro-transported queries,
DATA/RESTORE, backward resolved assembler references and ordinary GOTO remain
controlled. Raw unresolved assembler text is not guessed to be a label binding.

Six edge checks qualify three source encodings, computed GOTO/GOSUB in FBLite,
an error-handler target under native error checking, and existing QB numeric
label behavior. These are focused preservation checks, not a complete new
label or dialect implementation. Actual two-root jobs1/2 runs retain the same
three findings with shared-header deduplication.

Seven atomic refusal cases plus a clean baseline cover missing capability,
missing probe/typed target, orphaned targets/sources, bad source digest and a
stale no-pending-findings analysis. Eight automatic-model, jobs, ignored ID,
no-semantic, configuration, honored suppression and no-write-fix cases pass.
FBL-CF-005/007 have identical two sites on parent/current consumers and still
run with the unused label-only preprocessing capability unavailable. The
explanation is checked.

The retained native program proves this is an observable dependency. With
`presenceLabel:` and its DEFINED query, execution prints value 1. Removing just
that label declaration makes the same conditional choose value 100. The parent
consumer produces two findings on the original model, including the wrong
presence-label warning; the current consumer reports only the genuinely unused
label. Both native variants use the same reused producer and SDK-only link.
They are small counterexamples, not a source rewrite feature.

Strict installed source lint checks 20 BASIC files: errors0,
warnings4, all inherited main-program help/pattern text. The control-symbol
provider has no new lint findings. The streamed consumer build retains runtime
checks. Generated C/consumer/native objects were removed, freeing
112057863 bytes. An exploratory 1437589-byte probe directory was
removed after the durable native counterexample replaced it. No producer copy,
source-tree copy, executable archive or unrelated broad suite was made or run.

## Adoption boundary

`label-presence-consumer-adoption.patch` passes byte-exact replay of two source
changes over the sealed private-constants parent: the control-symbol provider
and its existing explanation. Compiler, runtime, schema/reader grammar,
registry and profile membership are unchanged. Native PPT facts already exist;
no compiler rebuild or adoption patch is needed. The reused producer's prior
historical source/header boundary remains, and does not qualify the evolving
current shared compiler.

Dedicated integration owns shared composition, combined acceptance, official
upstream mappings, versions and installation. Shared application0, combined
acceptance0, installed0 and inventory credit0 are claimed here. The complete
global campaign remains active.

<!-- end of UPSTREAM-LABEL-PRESENCE-HANDOFF.md -->
