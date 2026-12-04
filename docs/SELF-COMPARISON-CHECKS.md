<!--
    Project: fb-linter
    File: SELF-COMPARISON-CHECKS.md
    Purpose: Explain semantic repeated-value comparison advice.
    Responsibilities: Proof domains, pure runtime contracts and qualification.
    This file intentionally does NOT promise automatic operand removal.
-->

# Self comparisons

`FBL-NUM-021` reviews a built-in comparison that repeats the same stable
compiler-selected value. Pylint `R0124` and Ruff `PLR0124` supply the original
policies. Pylint also checks attributes and equal constants; Ruff checks names
and selected pure one-argument built-ins. Python identity and membership syntax
does not define FreeBASIC comparison operators.

Original capability-105 comparison forests preserve the actual operands before
folding or string lowering. Canonical symbol identities, selected domains,
receivers, indexes and conversion trees establish repeated values. Local and
BYVAL scalar values, Boolean equality, enums, pointers, strings, fields, arrays
and pure arithmetic can participate. Integer widths and conversions retain the
selected target's type facts. Different fields, owners, indexes and narrowing
conversions remain different values.

Floating findings explicitly preserve IEEE behavior. Equality and inequality
can intentionally test NaN; ordered comparisons remain unordered for NaN. The
rule does not claim that every floating self comparison has a constant result.
It offers review advice and never removes an operand evaluation.

Managed BYVAL STRING reads retain an exact source formal-to-body `G` link.
Their native descriptor pointer does not establish ownership for an explicit
user pointer. Shared/static storage, BYREF aliases, external pointee reads,
properties, overloaded operators and unknown calls remain outside stable
repeated-read proofs. Unevaluated queries and inactive source are excluded.

Pure built-in equivalents use actual runtime identities and native arguments.
LEN must retain its parser-owned size-query receipt, and STR must select a
compiler runtime formatter. Every formal argument, native conversion and
constant size/format parameter contributes to the key. An application function
with an identical alias has no runtime origin and cannot acquire this proof.
QB formatter variants keep their separate selected identities. A BYVAL pointer
is not treated as owned string data. Python `id` has the useful address-of
analogue; Python object type/repr/bytes behavior has no general FreeBASIC
conversion law for arbitrary user objects.

The full pass stages findings until original forests and work bounds validate.
Incomplete models, missing calls/arguments or missing formal-body evidence are
refused before staged self-comparison findings are published. Repeated identical
formal records remain valid facts; deleting one duplicate is different from
removing the complete ownership evidence.

The two fixtures supply 43 general and five effect-boundary positive sites per
target, with exact quiet controls. Both selected targets, six encodings,
includes, macros, individual selection, ignored/suppressed rules, non-writing
dry runs and ordered jobs 1/4 output are checked. Eight independent full/off
frontend emission comparisons cover gcc/gas on Win32 and gcc/gas64 on Linux.
Native Windows runs on both backends exercise 8,712 truth observations,
including IEEE extrema, zeros, NaNs, embedded-NUL strings and pure runtime calls.

Evidence uses the `UPSTREAM-AUDIT-SELF-COMPARISON-189-` prefix. Pinned original
implementations and cases are stored in the UPSTREAM receipt. These private
checks do not constitute native Linux or combined-release qualification.

The original numeric-comparison controller now expects the two additional
floating and pointer sites, preserving its four original self-comparison sites.
All 35 cases pass, including the default-rule cases. All 26 neighboring cases
and the product CLI controller also pass.

The wider test found a routine-size consumer failure: a written assignment may
end inside a macro replacement without having a macro at its opening token.
The compiler now exports the full written invocation as a separate
`LOC macro-attempt invocation` span, using its saved name and result endpoints.
The routine metric combines the actual statement opening with that invocation
extent under the same captured source owner. Wholly generated statements use
the invocation extent. These metric extents do not authorize statement edits.
Missing invocation evidence refuses the staged routine findings atomically.
All 41 routine cases and nine producer/refusal cases pass, including four
additional full/off frontend equalities. The earlier LEGACY-FAILURE receipt is
historical failure evidence; its issue is resolved by the qualified tools.

[The qualification](UPSTREAM-AUDIT-SELF-COMPARISON-189-QUALIFICATION.json)
closes Pylint R0124 and Ruff PLR0124 and records exact images, seven source-lint
inputs, original upstream implementations and the persistent inventory proof.
Installed tools remain unchanged.

Checkpoint `.191` corrects a named-constant boundary found in the original
Clippy controls. Different named constants remain different subjects even
when folding produces equal values. Their parser identities participate in
arithmetic, casts, array indexes and pure built-in argument keys. Equal
unnamed literals still compare by their selected value.

STR folding also required an additional compiler observation. STR/WSTR now
retain their original arguments in the existing string-intrinsic contract,
including a separate QB formatting kind. These receipts do not assert purity;
the existing selected-call and storage proofs still supply that requirement.
Self comparisons require the `parsed-string-format-inputs` capability, so an
older producer cannot silently lose named arguments during formatting.

The `.189` qualification is historical image evidence. The
[current correction](UPSTREAM-AUDIT-REPEATED-OPERATIONS-191-NAMED-QUALIFICATION.json)
passes the 26 new named-constant cases, 52 prior fixture cases, 26 neighboring
cases, ten existing contract cases, 18 formatter producer/replay/refusal cases,
the 35-case numeric controller, the semantic product CLI and the older-producer
refusal. Six changed FB files lint with zero errors and reviewed advice.
That earlier correction left Clippy `eq_op` partial. The
[complete repeated-operation implementation](REPEATED-OPERATIONS.md) now
qualifies its useful native scope through `FBL-NUM-021` and `FBL-NUM-048`.
It includes original aggregate receivers and indices, pure IIf inputs,
primitive commutation, reversed comparisons and physical reporting beneath
`#line`. Explicit pointees stay opaque with both the earlier compiler and the
new unary-prefix producer; negation, unary plus and NOT retain value proofs.
The [full qualification](UPSTREAM-AUDIT-REPEATED-OPERATIONS-191-QUALIFICATION.json)
records the private image, exact dependencies and later concurrent source
changes. The
[inventory checks](UPSTREAM-AUDIT-REPEATED-OPERATIONS-191-INVENTORY.json) verify
the durable mapping against fresh, stale and already-mapped prior rows.
Installed tools remain unchanged; native Linux and a combined release remain
outside this qualification.

<!-- end of SELF-COMPARISON-CHECKS.md -->
