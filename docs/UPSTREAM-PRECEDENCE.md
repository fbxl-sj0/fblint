<!--
    Project: fb-linter upstream audit
    File: UPSTREAM-PRECEDENCE.md
    Purpose: Document complete native precedence readability policies.
    Responsibilities: Original design, compiler facts, compatibility and proof limits.
    This file intentionally does NOT authorize expression rewrites or installation.
-->

# Original operator relationships

Checkpoint `.195` completes the useful FreeBASIC behavior of Clippy `precedence`
and `precedence_bits`. Both retain the established FBL-STYLE-006 diagnostic and
its style-profile or explicit-selection policy. No new selector is required.

The original [Clippy implementation](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/clippy_lints/src/precedence.rs)
uses the early syntax tree, not an integer-only optimized representation. Its
[original tests](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/tests/ui/precedence.rs)
include folded constants, macro exclusions and closure-method syntax. FreeBASIC
has no corresponding Rust closure syntax. That difference does not narrow the
applicable arithmetic, shift and bit-combining operator checks.

## Native behavior

FBL-STYLE-006 reviews a direct relationship between two compiler-parsed binary
operators from different families:

- Arithmetic: `+`, `-`, `*`, `/`, `\`, `Mod`, `^`.
- Shifts: `Shl`, `Shr`, including the QB keyword aliases.
- Combining or masking: `And`, `Or`, `Xor`, `Eqv`, `Imp`.

FreeBASIC shifts bind more tightly than addition. Rust shifts do not. The rule
therefore follows FBC's actual parent/child identities in either direction,
without copying Rust's binding table. The native integer-division, power, Eqv
and Imp operators extend the same readability policy to accepted FB syntax.

Original `EX` inputs and `NT` identities retain folded constants, floating,
Boolean and enum results, small/wide integer values and overloaded operations.
Calls, members, indexes, continued lines and unevaluated `SizeOf` inputs do not
lose their original operator relationships when FBC lowers or folds their ASTs.

Explicit groups and conversions are boundaries. A mixed relationship inside a
group, call or conversion is still reviewed independently. A same-family chain
is quiet. Logical short-circuit operators are not bit-combining operators.
Inactive text, comments, literal text and macro-generated operators are quiet.
A physically written relationship can still use an atomic macro operand.

Compound assignment requires special care. FBC can lower `And=` to an ordinary
binary `And`. Complete source-assignment receipts identify the original left
and right operands, so the manufactured parent is excluded without suppressing
mixed relationships inside its right-hand expression. This is not a source
search for assignment punctuation.

## Reporting and compatibility

Fresh physical operator ranges supply exact file, line and column, including
includes, logical `#line` mappings, source encodings and suppressions. Generated
expansion ranges are not presented as editable physical source. Staging is
bounded and atomic: missing capabilities, types, operands, source identity or
operator origins refuse analysis before a partial set of findings is emitted.

The rule advises adding parentheses that express the existing binding order.
It does not change evaluation order, conversions or overload calls and offers
no automatic rewrite. The limited older-producer physical-range lane remains
for compatibility; current complete models do not also publish that older
single-line integer approximation.

The installed linter and compiler remain untouched. The reused audit compiler
is `fbc-audit-self-comparisons.exe`, SHA-256
`38B137B475A13E6F0CDD697AA1AA0B0B2DCAF159C2F39A3937B1F3ABC874526D`.
No compiler source change or rebuild was needed for this target.

## Qualification

`UPSTREAM-AUDIT-PRECEDENCE-195-QUALIFICATION.json` records the final gate. The
dedicated controller covers all 118 cross-family operator orderings, 236 grouped
controls, 118 compound-assignment controls and mixed compound RHS behavior.
Four independently read full models report 142 exact sites and preserve
byte-equal output with semantic export disabled: Win32 GCC, Win64 GCC, Linux
GCC and Win64 gas64. Other controls cover five additional encodings, QB/FBLite,
includes, remapping, suppression, ordered jobs parity and atomic refusals.

The existing six-site fixture, full construct controller, core product CLI and
changed-source static lint are checked. The revised fixture now includes the
previously omitted overloaded expression. Static advice on intentionally unsafe
macro examples is not treated as a new defect.

These are target-specific receipts, not whole-tree, native Linux execution or
release qualification. A later shared build failed in the concurrently edited
repeated-value module; the preceding qualified private image remained intact.
Its exact source-read pins remain authoritative. Current .195-owned modules and
main hooks are checked separately, and later shared-source differences remain
explicitly outside that image's qualification.

The concurrent FBL-NUM-021 consumer requires new format-input facts absent from
the frozen audit producer. Only that unrelated rule is ignored for the
default/style-profile precedence-gating controls. The unmodified full default
profile failed with that missing-fact refusal and is not credited as passing.
The combined release remains unqualified and no installed image is promoted.

All implementation, fixtures, controllers and receipts reside in `C:\fblint`.
The retired `E:\fblint-audit-active` tree remains absent.

<!-- end of UPSTREAM-PRECEDENCE.md -->
