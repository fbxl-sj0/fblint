<!--
    Project: fb-linter
    File: FLOAT-LITERAL-CHECKS.md
    Purpose: Track complete native floating-literal review and required facts.
    Responsibilities: Upstream policy, measured types, values and open work.
    This file intentionally does NOT claim a combined release or native Linux execution.
-->

# Floating literal review

Checkpoint `.199` qualifies Clippy `lossy_float_literal` and
`excessive_precision`. Both useful native policies are mapped. `FBL-NUM-023` checks
whole decimal loss; `FBL-NUM-049` distinguishes excess
precision. Decimal-mask policy and repeated-operand rules remain outside
this batch.

The official implementation, six regression files and configuration are pinned to Clippy
commit `932444c1ed6d3060d80d432dbaa7a67dcfae5a55` in
`UPSTREAM-AUDIT-FLOAT-LITERALS-199-UPSTREAM.json`. Whole-number loss uses the
selected floating result, excludes infinities and has a different policy for
exponent notation. Excess precision compares significant digit counts with
the shortest decimal representation that round-trips to the selected float.
It preserves the configurable exception for highly specified constant/static
initializers. The two policies must not produce duplicate findings for one
literal.

The first independent semantic probe accepts 66 literal observations across
Windows/Linux and FB/FBLite/QB. QB uses separate assignments because it rejects
declaration initializers. Compiler dtype 15 identifies Single and dtype 16
identifies Double in these models. Their float64-bit containers hold the actual
selected values: Single inputs are already rounded before export. For example,
`16777217.0!` stores `16777216`, and `0.99999999999999!` stores `1`. The probe
also covers module variables, named constants, expression operands, exponent
notation and an infinite Single result. These are frontend observations, not
native execution qualification.

`numeric-literal-text` is a canonical compiler payload. Its leading zero,
suffix and exponent-marker normalization means consumers must use the actual
dtype and source origins rather than reconstructing type from that text.
The measured legacy payload truncates at 64 characters and does not identify
initializer storage. The additive `original-float-literal-inputs` capability
now exports original normalized input (up to 1024 characters), completeness,
significant digit count, exponent presence, initializer kind and accepted
symbol. Both readers require the whole group and validate symbol ownership.
The parser associates AUTO/VAR after accepting the actual symbol: a main-scope
VAR can have automatic storage and must not gain the static exemption merely
because it is written outside a source procedure.

The decimal helper computes the shortest significant digit count from exact
IEEE rounding intervals. Its native Windows test matches Rust's formatter
on 342 Single/Double values, including subnormals, powers, extrema and zero.
It never converts through a host float or formats a proposed replacement.

`FBL-NUM-049` is style or explicitly selected. It uses Single's six or Double's
fifteen decimal precision digits and requires that a shorter representation
round-trips to the actual selected literal value. Highly specified CONST and
static-storage initializers are exempt at `const-literal-digits-threshold`,
whose upstream default is 30; zero exempts all such initializers. Ordinary
automatic locals and main-procedure VARs receive no exemption. Native literal
typing precedes assignment; it is not Rust's contextual float inference.

Explicit `FBL-NUM-023` catches fractions that round to a different whole
integral part, retains exact whole-value loss in exponent notation and retains
accepted floating-destination narrowing. Exact IEEE integer comparison is a
deliberate extension beyond Rust's shortest whole-number display, which can
hide integer loss at very large magnitudes. Precision advice excludes infinite
results; NUM-023 preserves its existing exact-whole literal overflow warning.
A whole result without an exponent belongs only to the loss branch.
One literal receives at most one of the two warnings, and neither offers a fix.

The consumers stage all physical sites before publishing. Inactive and
unevaluated expressions are excluded. Missing inputs, dirty native Single
payloads, unusable source origins and exhausted work budgets refuse analysis.
An exponent whole-value loss proof needing more than the 1024-character input
bound also refuses rather than treating a truncated prefix as exact input.

Qualification: `UPSTREAM-AUDIT-FLOAT-LITERALS-199-QUALIFICATION.json` joins 34
focused cases with 24 sites per target, 18 dialect/mapping/threshold/long-input
cases, eleven replay/refusal cases, nineteen dual-reader controls and 66
independently read observations. Four full/off frontend emissions are equal;
both native Windows backends pass six independent literal-value checks each.
The 342 Rust formatter oracle cases, product CLI, 23 legacy numeric cases,
30 repeated-operation cases and 17-file lexical lint with zero errors pass.
The installed legacy linter's two new-helper advisories concern implicit FOR
counter use; no dummy reads were added to satisfy that textual observation.
Six fresh/stale/already-mapped reducer controls verify the durable inventory.

The qualified private linter is `fb_linter_middle_candidate.exe`, SHA-256
`CA436231BEEA9489F5C1BBACE98061DCEC2D3EFA113623B71EA6C1D02351BCF5`.
Compiler receipt `COMPILER03` pins the additive producer and all compiler inputs.
Later shared main, operator-policy, catalog and selector edits retain our owned
hooks but are outside this frozen image's proof. The independent reader was
retested after the concurrent procedure-header repair, with its complete Python
module set pinned. Installed tools are unchanged. Controllers remove temporary
models and emitted files. This is scoped qualification, not a combined release
or native Linux execution claim.

<!-- end of FLOAT-LITERAL-CHECKS.md -->
