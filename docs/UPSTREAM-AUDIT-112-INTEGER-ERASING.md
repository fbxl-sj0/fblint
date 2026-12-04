# Native integer erasing operations

File: UPSTREAM-AUDIT-112-INTEGER-ERASING.md

Batch .112 replaces FBL-NUM-031's simple-variable and literal-zero helper.
It also extracts native scalar-value comparisons and shares the identity
rule's bounded, decoded-origin reporting pass. No compiler change is needed.

The useful proposition is that the defined result cannot be nonzero.
Multiplication and And accept a selected native integral zero on either
side. Integer division accepts a zero numerator, not a zero divisor. This
scope follows [Clippy's erasing operation policy](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/operators/erasing_op.rs).
The [operator dispatcher](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/operators/mod.rs)
applies that upstream policy to binary expressions, not compound assignments.
FreeBASIC macro operations additionally receive verified invocation anchors.

The selected value comes from FBC, including its integer-division rounding
and target-specific promotions. The selected operand must be a native scalar
CONST with a complete C payload. Missing constant records reject the model
before reporting; original and selected snapshots are checked together. A
parent's folded result alone, a mutable variable initialized to zero, or a
guessed source spelling is not sufficient. Floating multiplication
is excluded because NaN and infinity break the zero-result claim. Nominal
operators, pointers, real division, powers and shifts are not this proposition.

The diagnostic deliberately does not authorize replacing the expression with
zero. Neither operand is assumed removable because a selected value is known.
This value-only policy does not require the identity rule's distinct proof of
constant-only evaluation. Either original operand can call, read storage, convert
or fault. Integer division still requires a nonzero divisor. Required ByRef
temporaries and enclosing overload selection must remain untouched. There is
no automatic edit, including with --fix or --fix-dry-run.

FBL-NUM-031 remains enabled in its existing profiles. An optional default
pass with an older producer skips the native policy. Explicit selection or
required semantics reports unavailable evidence; --no-semantic reports no
FBL-NUM-031 findings. The retired source-range helper is not a compatibility
fallback. This intentionally changes older-producer coverage, not FBC behavior.

The fixed image passes 21 native matrix cases, 58 product cases including
10 damaged models, 16 scalar/API guards and 76 actual Windows runtime checks
with three retained call evaluations. Identity's 53 cases and rounding's 47
cases pass against the same image. Six fresh compatibility suites also pass.
Eighteen created or modified FreeBASIC files lint with zero errors and 56
reviewed warnings. The installed source linter was observed at ruleset .093,
with its executable pinned before and after each review; it was not installed
or overwritten by this batch. The candidate itself is not installed.

[The .112 qualification](UPSTREAM-AUDIT-112-QUALIFICATION.json) verifies all
receipts and pins before accepting Clippy erasing_op. That closure takes the
ledger from 809 to 808: 431 deferred and 377 partial. There is one new mapped
entry, no reopening and no inapplicability reclassification. Counts track
qualified propositions, not equal-sized tasks. No reliable ETA is claimed.
FBC was not changed or rebuilt, the full 108-suite aggregate was not rerun,
and no Linux executable was run here. Linux coverage is native frontend work.

One new GCC -Wmaybe-uninitialized warning names PendingCount in the shared
reporter. The emitted -exx C explicitly clears that counter before constructing
scratch and entering the expression pass. Early capability failures return
without publication. The initialization review is retained in
integer-erasing-112/build-warning-review.json. This warning is reviewed as new,
not silently counted among the 13 inherited build warnings.

<!-- end of UPSTREAM-AUDIT-112-INTEGER-ERASING.md -->
