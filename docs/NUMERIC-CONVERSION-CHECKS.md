<!--
    Project: fb-linter
    File: NUMERIC-CONVERSION-CHECKS.md
    Purpose: Document compiler-backed numeric conversion policy.
    Responsibilities: Type evidence, exact values, source coverage and limits.
    This file intentionally does NOT claim general range or pointer analysis.
-->

# Numeric conversion checks

The semantic migration replaces the remaining source cast parser with a
consumer of validated schema-27 original operands. FBC now advertises explicit
cast coverage and retains complete unevaluated TYPEOF/SIZEOF input intervals.

## Independent policies

`FBL-NUM-024` is opt-in. It compares the complete source and result numeric
types and reports possible range, sign, precision or fractional-value loss.
Integer widths and signedness come from the analyzed compiler's Y records,
not the machine running the linter. Single and Double precision are 24 and 53
significant bits. Conversion to Boolean deliberately normalizes truth and is
not a lossy numeric cast under this policy. FreeBASIC Boolean source values
are zero and minus one, so conversion from Boolean to unsigned can lose sign.

Compiler C values prevent warnings on exactly representable constants. This
includes computed constants, signed minima, unsigned maxima and large powers
of two that are exactly representable as floating point. Decimal magnitudes
are checked before multiplication; floating values are decoded from their
binary64 bit patterns without locale-dependent parsing. Integer upper bounds
are exclusive when represented as floating point, avoiding a rounded 2^64
being mistaken for the ULongInt maximum. NaN and infinity are not integers.

`FBL-NUM-037` reports a conversion whose operand has the same primitive type
and subtype identity as its result. It covers already-integral results from
Len and user functions as well as storage and arithmetic expressions.
Distinct enum types are not interchangeable merely because they have the same
width. Fix and Int retain floating types for floating operands, so their
integer conversions remain meaningful. Sgn is checked using its actual
exported result type, which depends on the target/backend lowering.
No automatic repair is supplied:
removing a wrapper must retain the operand and its side effects.

The default policy follows the useful distinction between Clippy's opt-in
[numeric cast checks](https://rust-lang.github.io/rust-clippy/stable/index.html#cast_possible_truncation)
and redundant conversions. Ruff's
[RUF046](https://docs.astral.sh/ruff/rules/unnecessary-cast-to-int/)
checks values that are already integers. FreeBASIC's actual return types,
rather than an upstream function-name list, determine that analogue.

## Compiler evidence and source coverage

The consumer requires complete compiler capabilities for explicit cast inputs,
size queries and unevaluated query intervals. EX identifies a selected built-in
cast and its original operand before folding. E supplies the source and result
types, Y supplies target widths and C supplies any known original value.
User-defined functions and overloaded conversions do not acquire this built-in
cast relationship. No physical token or source operand parser establishes it.

Operands can be calculations, calls, properties, fields, array elements,
pointer dereferences or nested casts. Sized CInt/CUInt forms can contain a
compiler constant expression for the width. TypeOf in a CAST type is handled
as type syntax. Casts inside unevaluated SizeOf/TypeOf queries and inactive code
remain outside runtime cast advice. Macro casts retain the compiler's logical
invocation location and can produce findings there.

The compiler handles literal modes, nested comments, continuations and source
encodings. The linter uses source text for reporting and narrow suppressions.
Headers share the normal suppression policy; the same header site is reported
only once across roots.

Locations match the compiler's lexer columns, not UTF-8 byte counts. A
Windows-hosted FBC uses UTF-16 units even when analyzing a Linux target, so a
supplementary scalar occupies two columns. The linter and provider must use
the same host character-unit convention. Target WSTRING size does not prove
the producer's column units. Other source-security rules document their own
coordinate convention separately.

## Analysis bounds and remaining scope

The pass uses the shared four-million-unit graph work budget. Findings are
staged for the complete root before publication. A required capability or work
budget failure produces an operational error and no partial cast findings for
that root. Operational errors exit with status 2 independently of warning
policy. Long comments and many accepted casts no longer encounter the former
physical-statement scan limits.

This is type-domain and exact-constant analysis, not general value-range
propagation. It does not prove a variable's range from guards, bit masks,
shifts or the declared member set of an enum. Pointer conversions and general
bit reinterpretation are separate policies. Implicit narrowing in assignment,
arguments and arithmetic is not repaired by this explicit-cast consumer.
Missing compiler facts never revive the removed source parser. These limits
keep the broader Clippy mappings partial.

## Verification

Run `test_conversion_rules.ps1 -LinterPath <candidate>` for exact findings and
deliberate controls. The runner contains two independently derived 144-pair
target matrices, six source encodings, enum/Boolean/overload controls, QB
Integer width, included-header suppression and duplicate-site checks. It
also checks opt-in policy, missing/rejected semantic providers, warning and
operational exit behavior, and accepted files beyond the former scan limits.
A separate runtime-checked native driver verifies 179 policy cases.
The migrated consumer passed 60 cases, including two 144-pair target matrices.

`test_all.ps1` includes this runner. Cross-target frontend checks run on the
Windows host; they are not proof of native Linux runtime execution.

An independent opt-in [explicit-cast policy](EXPLICIT-CAST-POLICY.md),
`FBL-NUM-047`, reviews all accepted source casts, not just possible numeric
loss. Its checkpoint `.192` does not change either policy above.

<!-- end of NUMERIC-CONVERSION-CHECKS.md -->
