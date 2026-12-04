<!--
    Project: fb-linter namespace audit
    File: ANONYMOUS-NAMESPACE-COUNTEREXAMPLES-092.md
    Purpose: Retain native counterexamples to an incomplete namespace classifier.
    Responsibilities: Declaration evidence, macro boundaries and producer handoff.
    This file intentionally does NOT implement a rule or change FBC.
-->
# Native namespace declaration counterexamples

The fixed .091 compiler image was used unchanged for 16 additional namespace
controls. All native frontends exited zero. The source controls lint with zero
errors and zero warnings using the installed .085 linter without semantics.
The CSV receipt is `namespace-binding-proof-092.csv`; sources and models are
under `docs/namespace-binding-probe-092`.

Missing declaration bindings do not establish an anonymous namespace. Named
namespaces created by a name macro, a whole-statement macro or a nested name
macro have no namespace declaration B record owned by their opening ST. Their
selected named symbols are instead retained by MR symbol-declaration origins.
The empty-name controls also have no such binding. A missing-binding classifier
would report the named controls incorrectly and has not been implemented.

Ordinary anonymous declarations retain the actual NAMESPACE keyword as their
last consumed token in STE. Named declarations consume a name instead, including
continued names. This provides useful physical evidence, but a generated opening
and ending can have identical invocation points for both named and anonymous
declarations. Statement endpoints alone therefore cannot cover every expansion.

The current namespace BLK records identify the parser scope and opening statement,
but not the selected namespace symbol or whether a name was written. A useful
producer extension would retain an explicit anonymous/named namespace occurrence
and its selected symbol on the actual opening statement. The linter should not
infer that distinction from LABEL prefixes, binding absence or record ordering.
This task does not modify or rebuild FBC; another task owns compiler changes.

The four anonymous-header aliases remain deferred, not four completed checks.
The previous native linkage evidence remains in
[the .091 evidence note](ANONYMOUS-HEADER-EVIDENCE-091.md). No namespace policy,
fresh Linux execution, linter installation or cleanup retry is claimed here.

<!-- end of ANONYMOUS-NAMESPACE-COUNTEREXAMPLES-092.md -->
