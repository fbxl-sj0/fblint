<!--
    Project: fb-linter upstream audit
    File: UPSTREAM-NUMERIC-REVIEW.md
    Purpose: Record the complete native decimal-mask and modulo review policies.
    Responsibilities: Original-source scope, compiler facts and measured limits.
    This file intentionally does NOT claim native Linux or release qualification.
-->

# Decimal masks and remainder portability

Checkpoint `.190` implements two independent opt-in policies in `C:\fblint`.
Both complete useful native targets are qualified and mapped. The shared count
is **638 open**: concurrent `.189` work reduced 642 to 640, and these two
closures reduce 640 to 638. Other workers' closures are not credited here.

## Decimal bitwise operands: FBL-NUM-029

Review each original decimal integer literal above nine used by built-in
`And`, `Or` or `Xor`. Powers of two and one less than a power of two are exempt,
including the maximum 64-bit all-ones mask. Both operands, chained expressions,
groups, casts, unary sign/Not wrappers and compound updates participate.
Findings point at each literal, not one operator for an entire expression.

The compiler's canonical token payload establishes magnitude. Its typed value
must have the same native-width bit pattern. This matters for signed decimal
suffixes: `2147483649L` stores a negative Long, but its written magnitude is not
a power of two. No source-line evaluation, fixture-name test or automatic radix
rewrite is used. Calls and complex destinations retain all their effects.

Named/computed constants, radix-prefixed and floating literals, arithmetic,
overloads, inactive/unevaluated expressions and macro-owned literals/operators
stay quiet. Parser groups distinguish literal leaves from computations.
Accepted constant-reference bindings distinguish a named CONST from a missing
literal-record group; CONST AST nodes themselves do not keep the symbol pointer.
The fallback binding scan is bounded and does not mutate global indexes during
ordered source-rule work. This analysis stays off when its rule is disabled.

Rust block-tail and numeric reference wrappers have no corresponding FreeBASIC
expression syntax. Taking a pointer address does not establish an integer mask
literal. These language-only forms are not simulated.

## Modulo arithmetic: FBL-NUM-015

Review built-in `Mod` when both compiler-valued operands have opposite signs,
or when an operand is unknown in the selected signed integer domain. Two
negative constants and two nonnegative constants stay quiet. Selected unsigned
arithmetic is exempt. Named/folded constants, calls, fields, arrays, dereferences,
compound updates, macros and continuations retain their original operations.

FreeBASIC `Mod` is integer remainder even with written floating operands.
The rule uses the compiler's actual selected integer values and conversions,
not a floating-percent approximation. Original enum inputs lack primitive
selected-input receipts in the reused producer. Their accepted built-in result
still states the signed/unsigned integer domain. Unknown enum values need no
guessed conversion; known values must fit that result domain before their signs
can establish an exemption.

Direct equality/inequality to compiler-valued zero is exempt by default,
including groups, either operand order, folded/named zero and native floating
zero comparisons. Ordered comparisons, explicit casts, unary negation and
intervening arithmetic are not that direct-parent exemption. Set
`allow-modulo-comparison-to-zero=false`, or use
`--no-allow-modulo-comparison-to-zero`, to review these sites too.
`--allow-modulo-comparison-to-zero` restores the default and overrides config.
The setting is included in help and `--show-settings`.

This is portability advice, not a timing-leak proof. There is no automatic
rewrite: evaluation, conversions, overflow behavior and effects are retained.

## Evidence and release limits

Eight original implementation/test/configuration references are pinned to
Clippy revision `932444c1ed6d3060d80d432dbaa7a67dcfae5a55`, with hashes and
behavior landmarks. No upstream source archive or Rust installation is kept.
See `UPSTREAM-AUDIT-NUMERIC-REVIEW-190-REFERENCES.json`.

The private candidate reuses the qualified `.182` semantic producer. FBC is
not changed or rebuilt. Each rule family stages its own sites before publishing:
missing required facts or physical locations cause operational refusal, not a
quiet clean certificate. Valid findings from a different family are not erased
when a later family refuses analysis. Reduced models cannot certify either rule.

The gate covers Win32/Win64 GCC, Linux GCC and Win64 gas64 frontend models,
full/off generated-code parity, six encodings, physical includes, mapped
`#line` locations, QB arithmetic, individual selection, ignore/suppression,
config precedence, jobs 1/4, non-writing advice, native Windows observations
and parity with the previous numeric-policy image. The 56 focused controls,
14 affected-family/reduced refusals, four independently read full/off-equal
frontend models and 1,812 native Windows observations pass. Ordinary input
provides 57 exact sites, or 62 with the zero-comparison exemption disabled.
The QB fixture provides four/five sites and mapped input provides four.

The existing numeric-literal fixture retains three positive magic-number and
four positive whole-float-loss sites across 23 focused controls. Its old 255/127
masks are all ones and now correctly exempt; only those mask expectations
change. The runner's normal default-profile tests remain intact. An explicit
literal-only audit mode isolates this family while both the `.188` baseline
and `.190` candidate reproduce the API-expansion physical-anchor failure with
the reused `.182` producer. This is recorded as failed default-profile evidence,
not claimed as a successful skipped test or a failure of a newly built producer.

Core CLI passes. Installed static lint covers seven changed FB files with zero
errors and 79 reviewed advisories: 76 existing main-module findings, one
assigned-only overload fixture, one QB module policy and the native test's
single-threaded shared counters. No source edits are applied by lint.

Exact image: `fb_linter_numeric_review_candidate.exe`, SHA-256
`A9F9DC3C89BDD977680085701A7701068DAB9989BB2A5F3FD2203AE2101C11AE`.
See `UPSTREAM-AUDIT-NUMERIC-REVIEW-190-QUALIFICATION.json`. Six fresh/stale/
already-mapped in-memory reducer controls prove durable inventory overrides;
no catalog regeneration or network-driven inventory rewrite is performed.

The `BUILD03` link attempt failed because a controller briefly held the candidate
image open while the linker ran. That run is not qualified. Subsequent tests
start only after a completed build receipt. Intermediate generated compiler
files are not backed up, and this batch uses one private candidate image.

Installed tools, previous qualified images and the small migration recovery
archive remain protected. All test scratch directories were removed. Later
externally owned routine-policy/call-message source changes are recorded
separately from exact-image qualification. Native Linux execution, default-profile integration,
full-tree and combined-release qualification remain separate. All work is in
`C:\fblint`; `E:\fblint-audit-active` remains absent.

<!-- end of UPSTREAM-NUMERIC-REVIEW.md -->
