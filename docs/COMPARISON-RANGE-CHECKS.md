<!--
    Project: fb-linter
    File: COMPARISON-RANGE-CHECKS.md
    Purpose: Explain selected comparison bounds and conjunction cycles.
    Responsibilities: Compiler facts, proof domains, coverage and qualification.
    This file intentionally does NOT promise automatic expression rewrites.
-->

# Comparison bounds and cycles

`FBL-BOOL-018` reports a conjunction whose selected comparisons cannot all be
true. `FBL-BOOL-019` reports a bound comparison made redundant by another
comparison of the same stable value. `FBL-BOOL-016` also reviews weak inequality
cycles: `a >= b AndAlso b >= c AndAlso c >= a` requires all three values to
compare equal. Its existing two-value comparison policies remain available.

The implementation reads original `EX` operands and capability-105 comparison
storage forests. Numeric bounds come from the selected operand `K`, `E`, `Y`
and `C` records after compiler conversions. Source expressions and literal
spellings do not supply types, values or storage identities.

## Stable subjects and selected domains

Repeated subjects retain their actual storage, receiver, array index and
conversion tree. Local values, BYVAL parameters, fields, array elements,
repeated casts and supported pure arithmetic can participate. Different
indexes, receivers, casts, numeric widths and selected domains remain separate.
Unknown calls, overloaded operators, external pointee reads, shared/static
storage and BYREF aliases stop a proof that depends on stable repeated reads.

Managed BYVAL STRING parameters need a separate ABI check. Fbc lowers a body
read through a STRING PTR followed by DEREF and marks the body variable with a
native BYREF flag. The exact `G` formal-to-body link supplies the source BYVAL
mode. The linter checks the source STRING symbol, local ownership, native
load shape and canonical identity. An explicit pointer cannot acquire this
proof through a matching name or a similar dereference.

## Integer, IEEE and string bounds

Integer truth sets use signed magnitudes, including the smallest LONGINT and
largest ULONGINT. Strict bounds step within the selected type without wrapping.
The native snapshot reader validates signed 64-bit data separately from its
32-bit ID parser; count and allocation limits retain their original bounds.

Floating truth sets use ordered IEEE representation keys. SINGLE and DOUBLE
retain their actual representable adjacency, both signed zeros compare equal,
and the negative-zero key is excluded as an interval witness. NaN remains an
unordered outcome of `<>`; ordered relations exclude it. A non-NaN total order
is never assumed for a floating variable.

String bounds use compiler-valued bytes or wide units and the runtime's lexical
comparison domain. A wide literal selects the wide comparator even with a
narrow subject, including literals from BOM-marked source. Narrow ASCII bounds
can be promoted without guessing the runtime locale. Other narrow-to-wide
bounds need an exact selected representation and are excluded. ZSTRING bounds
stop at the first zero byte, and wide comparisons stop at the first zero unit.
Managed and fixed STRING bounds retain their explicit lengths, including
embedded zero bytes. These rules come from the selected operand type and the
runtime comparison ABI. The abstract region between two string bounds may be empty in the
runtime domain; retaining it can miss a proof but cannot create a contradiction.

## Conjunction graph

An explicit stack flattens built-in AND/ANDALSO comparisons. Each graph value
includes its selected domain. Constant edges use actual converted values;
no edge assumes that a narrowing conversion preserves the original order.

An edge points from a larger value to a smaller one. A strict edge on a closed
path proves an impossible conjunction. Equality edges and disequality checks
also detect contradictory equality chains. A separate weak graph identifies
cycles consisting solely of `<=` or `>=`. True ordered floating comparisons
exclude NaN, so this reasoning also applies to IEEE inputs.

The graph retains existing two-value findings and detects additional equality
groups in longer conjunctions. A proved impossible parent subsumes its nested
impossible and graph equality-cycle findings. Calls between comparison groups
remain boundaries; a pure contradiction before a later call can still be
reported at its own subexpression.

Each condition is limited to 128 distinct selected values. Fixed byte matrices
use approximately 65 KiB, and the complete pass has a 32-million-unit work
budget. Exceeding a bound produces an operational failure with no staged range
findings. FreeBASIC rejects ordered BOOLEAN comparisons; valid Boolean equality
contradictions are covered instead.

## Validation and upstream projection

The focused fixtures cover integer extrema, IEEE adjacency and special values,
strings, enums, Boolean equality, fields, arrays, casts, macros, continuations,
includes, suppressions, six encodings and two targets. Serial and four-worker
finding order must match. Native Windows oracles exercise integer triples,
IEEE inputs, enum and Boolean values, and managed STRING parameters supplied
with both variables and temporaries. Independent readers and full/off frontend
emission comparisons verify actual producer records.

The pinned Clippy `const_comparisons` implementation and Pylint refactoring
checker and functional tests are retained in
`UPSTREAM-AUDIT-RANGE-186-UPSTREAM.json`. Rust array ordering and arbitrary
PartialOrd implementations do not establish FreeBASIC array or operator laws.
Python comparison-chain syntax is not proposed as a FreeBASIC rewrite.

Qualification receipts use the `UPSTREAM-AUDIT-RANGE-186-` prefix. These checks
close Clippy `impossible_comparisons` and `redundant_comparisons`, and Pylint
`R1739` and `R1738`. The qualification and inventory-parity receipts pin the
actual private image, producer, sources, original upstream implementations and
regression results. The three fixtures have 85 positive sites per target;
native Windows execution supplies 69,464 independent truth observations.

These checks
offer review advice, preserve source bytes, and do not remove operand evaluation
or write fixes. Private Windows execution and cross-target frontend validation
do not constitute native Linux or combined-release qualification.

<!-- end of COMPARISON-RANGE-CHECKS.md -->
