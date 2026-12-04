<!--
Project: fb-linter shared check core
File: FACT-INPUT-CONTRACTS.md
Purpose: Explain the reviewed numeric input contracts and their release scope.
Responsibilities: CLI behavior, source-domain safety, registry ownership and proof boundaries.
This file intentionally does not accept upstream inventory dispositions.
-->

# Numeric checks and their compiler inputs

An explicitly selected typed check needs an accepted compiler model even when
it belongs to the lint engine. Previously the shared dispatch gate skipped
those providers when the compiler was missing. Their own failure paths never
ran, and the command could return success with no findings.

The reviewed `model_checks` declarations now give seven numeric providers an
input contract independent of their engine ownership. The generated startup
query uses the existing `RuleIsEnabled` decisions, including categories,
ignored selectors and engine masks. The declarations cover 20 diagnostic IDs;
[CHECK-INPUT-REQUIREMENTS.csv](CHECK-INPUT-REQUIREMENTS.csv) lists each one.
Other providers still need their own input-contract review.

With normal semantic analysis enabled, selecting one of these checks makes a
missing, unsuitable or rejected model an operational failure with exit 2.
Text reports include an explicit error. JSONL and GitHub retain their structured
semantic status. Required roots are counted once.

Source-only selections, ignored typed selections and an explicit
`--no-semantic` retain their existing behavior. Default scans keep their existing
optional-semantic policy. The analyzer engine's existing mandatory model
requirement is unchanged. Settings and version discovery do not launch a
compiler merely because a typed check was selected.

## Constant facts used by an IIf range proof

The local conversion proof already required matching fresh class, type and
compiler result-temporary identity. It now also requires each original constant
arm to fit both the selected source domain and the destination domain.

A retained adversarial model described an original arm as signed Integer32 but
gave it unsigned value 4294967295. The old proof accepted that value because it
fit the unsigned destination, suppressing the warning at source line 21.
The new proof withholds the exemption. The wire reader can still accept the
structural model; contradictory value evidence cannot establish a safe range.

This uses the existing conversion-value helper. No additional constant parser,
source-spelling inference or surrounding-code range scan was added. The helper
still carries 64-bit magnitudes; this change does not establish full-width
128-bit constant evaluation.

## Registry maintenance

The reviewed policy names the implementation source, registered provider and
rule/category pairs. The generator rejects unknown or duplicate providers,
changed source ownership, diagnostic/model contract conflicts, missing rules,
category mismatches and incomplete coverage of a reviewed source module.
Several providers in one module share a reviewed rule union.

The generator can read the exact parent build manifest and a bounded overlay.
Private qualification therefore needs no source-tree copy. Source references
check declaration completeness after an edit; they do not infer compiler-input
requirements or prove a diagnostic's behavior.

The compiled engine partition remains 359 providers and 92 analyzer rule IDs.
No diagnostic moved between products in this change.

## Verification and adoption

The private `.276` candidate has one 649-file build manifest. Its functional
checks cover all 20 reviewed missing-compiler selections, source-only and opt-out
controls, root/header/stdin boundaries, structured reporting, the retained
constant-domain poison, genuine truth/range cases and legacy aliases.

The maintained numeric test adapter changes the two unavailable-model probes
from optional success to required failure for explicit typed selections. The
finding, encoding, target, suppression, alias and no-semantic oracles remain
unchanged. The cache fixture adapter requests the conversion stream needed by
its full-default retained models; cache parity, transport parity, jobs 1/4,
memory limits and model-replacement assertions remain unchanged. Both original
failed transcripts are retained.

The compiler and native wire reader are unchanged from stage31. Their exact
hashes and the earlier 468-case wire suite, 38 reader controls and eight backend
emission controls are retained as scoped evidence rather than rerun.

Canonical source integration, documentation synchronization and optimized
artifact qualification remain before installation or inventory acceptance.
No native Linux execution, hosted CI or comparative speed-parity result is
claimed by this functional batch.

<!-- end of FACT-INPUT-CONTRACTS.md -->
