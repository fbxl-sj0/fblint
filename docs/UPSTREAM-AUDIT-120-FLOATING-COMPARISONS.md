<!--
    Project: fb-linter upstream rule audit
    File: UPSTREAM-AUDIT-120-FLOATING-COMPARISONS.md
    Purpose: Describe native scalar comparison views and floating equality policies.
    Responsibilities: Evidence contracts, separate propositions and qualification.
    This file intentionally does NOT claim general initialization or purity analysis.
-->

# Native floating comparisons

Ruleset `2026.10.120` replaces the same-line floating equality approximation.
The verified open count belongs to [the progress ledger](audit-progress.json).
Implementation and infrastructure do not count as closures before qualification.

## Two different policies

[Clippy's float comparison implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/0f3b7915f18d9b142055bfe36c49a3ec9ad731a3/clippy_lints/src/operators/float_cmp.rs)
distinguishes ordinary floating comparisons from comparisons involving named
nonlocal constants. Its conventions exempt known zero/infinity, signum results
and specific equality/NaN routine names. FreeBASIC's local and nonlocal named
constants require the same review here; `FBL-NUM-013` covers both using the
actual compiler operand values, without labelling a variable as a constant.

The ordinary policy exempts only names `EQ`, `NE`, `IS_NAN`, `EQ_*` and `*_EQ`,
using native statement ownership and procedure symbols. A name merely containing
`EQ`, such as `Sequence` or `CompareEqualValues`, is not an equality contract.
FreeBASIC operator definitions are not Rust's `PartialEq` protocol: their bodies
are reviewed, while calls bound to overloaded EQ/NE operators are not mistaken
for built-in floating comparisons.

[Ruff's broader floating comparison review](https://docs.astral.sh/ruff/rules/float-equality-comparison/)
does not share those exemptions. New opt-in `FBL-NUM-044` therefore reports the
same native floating EQ/NE sites even for zero/infinity, SGN values and named
equality routines. It is a separate policy, not another label for the ordinary
policy's subset. The legacy `FBL407` ID uses the native ordinary policy only
when `FBL-NUM-013` is disabled; it no longer runs a decimal-looking text scanner.

Optional default analysis remains compatible with unavailable or older native
receipts: it does not invent a fallback floating claim. An explicitly selected
floating rule or `--require-semantic` refuses that missing coverage instead.

Neither policy promises that every exact comparison is erroneous. Advice asks
the author to review the intent and choose any tolerance according to the
application. NaN constants receive distinct unordered-value advice. No rewrite
duplicates operands, removes calls or changes the selected conversions.

## Reusable operand infrastructure

`fb_linter_semantic_native_comparisons.bi` adds an owned reverse index from
parsed expressions through H `source-expression` receipts to native N children.
This recovers actual selected operands for implicit enum and UDT conversions,
which the producer's primitive-input selected-numeric snapshots do not cover.
Calls, fields, indexes, properties, pointers to floating values and aliases
are read as typed compiler expressions, without textual operand parsing.

The comparison query accepts native EQ/NE observations, including a condition
lowered using the complementary branch operator. It exposes operand views only,
not the source expression's truth, evaluation order or execution guarantees.
Multiple observations must agree; an absent native comparison is unknown.
Complete folded enum/floating constants retain positive original operand and
built-in folding evidence even after the lowered BOP disappears. These original
values are never presented as fabricated selected-numeric snapshots.

Scalar views check their E/N owner, NT type and target Y **size** field. Alignment
is not used as a size. Native floating C payloads use binary64 bits, including
the already-rounded Single value widened to Double. Zero, finite nonzero,
infinity and NaN are classified using integer masks, without evaluating a
signaling NaN, locale-sensitive number parsing or host floating arithmetic.
Selected constant classes and floating promotions must agree with the original
receipts. Null pointers to Single/Double remain pointer comparisons, not floating
operands.

SGN's result type differs between GCC and assembly backends. The rule follows
that native type. Direct floating SGN has the ordinary signum convention; the
integral SGN image stays exact through checked signed integral/Single/Double
casts, grouping and negation. An unsigned intervening conversion or a user
function with the same name does not receive that proof.

## Bounds and reporting

Indexes and scalar handles belong to one synchronous accepted model epoch.
Reset, rejection, suspension and restoration invalidate them. The reader must
not be reset concurrently with a query. The index owns and releases its arrays;
it never stores pointers into the reader's row allocation.

Consumer limits are 2,097,152 rows, 131,072 native nodes and 524,288 provenance
links. Each build and query charges the checked shared work budget. Invalid,
stale, exhausted or inconsistent queries refuse without usable partial output.
SGN wrapper traversal is iterative and bounded at 128.

Reporting verifies source hashes and decoded operator locations. Multiline,
non-ASCII, included and `#line`-remapped sources retain physical locations.
Macro findings use the verified invocation anchor instead of guessing a column
inside expanded text. Publication is staged and budgeted before any finding is
added. Suppressions, ignored IDs and source-preserving fix modes are tested.

## Qualification boundary

The fixed image closes `Clippy:float_cmp`, `Clippy:float_cmp_const` and
`Ruff:RUF069`: 801 to 798 open entries, with 429 deferred and 369 partial.
The operand bridge does not receive another closure credit. This is thirteen
fewer open entries than the initial 811, not an estimate of time remaining.

The [qualification record](UPSTREAM-AUDIT-120-QUALIFICATION.json) binds 159
production inputs, 42 product cases and all ten selected regression suites.
The native matrix covers 32 dialect/target/backend combinations, 840 comparison
observations, 320 API guards and 640 payload checks. The linked Windows runtime
fixture passes 29 assertions. Seven damaged models refuse atomically and four
progress-report controls pass. No automatic floating rewrite is offered.

The earlier selected gate's single failure was a test-marker omission: three
correctly reported locations had `EXPECT` rather than `EXPECT: FBL-NUM-013`
comments. Only those comments changed; the same image passed the final gate.
Fourteen FreeBASIC inputs have zero source-advice errors and 54 reviewed
warnings. The build has zero FreeBASIC warnings and 18 inherited GCC advisories.
The runtime fixture has two intentional Single-overflow boundary warnings.

The qualification record gives exact native observations, product cases,
runtime assertions, source advice, byte pins and selected regression results.
Native target coverage is frontend coverage, including both GCC and assembly
models. It is not Linux or DOS runtime execution, a full aggregate rerun, compiler
source qualification, shared installation or a commit.

The complex fixture is qualified with the floating policies selected. A full
default strict run currently refuses its separate Boolean-expansion round trip.
The opt-in/default registration checks use a small native floating fixture;
this does not claim that the Boolean-expansion provider has been repaired.

<!-- end of UPSTREAM-AUDIT-120-FLOATING-COMPARISONS.md -->
