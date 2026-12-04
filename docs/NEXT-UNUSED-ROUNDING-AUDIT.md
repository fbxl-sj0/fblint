<!-- Project: fb-linter audit; File: NEXT-UNUSED-ROUNDING-AUDIT.md -->

# Next small arithmetic candidate

This preparation has been implemented as the explicitly selected FBL-NUM-041
in the .106 candidate. See [literal rounding checks](UNUSED-ROUNDING-CHECKS.md)
and its qualification receipt for current scope and results. Its primary
[implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/unused_rounding.rs)
checks direct floating literal receivers for `ceil`, `floor` or `round`, not
arbitrary folded constant expressions. It parses the written literal as f64
and tests a zero fractional part. A variable, named constant, user wrapper or
integer literal alone does not establish that proposition.

FreeBASIC `Int` and `Fix` are useful candidate counterparts. `CInt` also changes
type and must not be treated as a removable floor operation. Negative values,
negative zero, target precision, overflowing and nonfinite literals need explicit
controls. An actual Single value that rounded to a whole number does not prove
that the written floating literal was whole in the upstream reader.

The pinned compiler E/EX/NT/C observations established actual operator and
direct literal ownership for physical calls. Missing macro ownership remains
recorded as a partial mapping.
Do not implement a spelling search for an identifier named Int or Fix.
Reuse exact physical token decoding from the numeric spelling reader, but do not
equate its integer ownership with float or intrinsic ownership.

Neither the preparation nor implementation changes FBC or completes this
inventory entry. Another task owns compiler edits and shared installations.

## Native preproof

`probe_unused_rounding_105.ps1` accepted all eight dialect/target controls.
The physical calls retain `EX intrinsic-unary floor` for `Int` and `truncate`
for `Fix`, with the direct child identity. Named constants, parentheses,
negation and arithmetic retain distinct operand shapes. `1.00000001F` is
already narrowed to 1.0 in C facts, confirming that stored value alone would
produce a broader check than the upstream spelling rule. `CInt` has a distinct
`convert-to-integer` operator. Macro operands retain a generated parent E/MR
but no direct literal child EX, and the whole macro-generated rounding call
has no E observation. These are evidence gaps, not tested lint findings.
The proof source also passed compiler-less FBL104 review with zero findings.

<!-- end of NEXT-UNUSED-ROUNDING-AUDIT.md -->
