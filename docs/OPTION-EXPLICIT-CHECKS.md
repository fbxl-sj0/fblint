<!--
    Project: fb-linter
    File: OPTION-EXPLICIT-CHECKS.md
    Purpose: Document accepted legacy module defaults and policy boundaries.
    Responsibilities: Native adaptation, compiler evidence and compatibility.
    This file intentionally does NOT prescribe a rewrite of legacy applications.
-->
# Explicit-variable module policy

`FBL300` advises a nonempty compiler-selected legacy `.bas` module whose
effective defaults still allow implicit variables. The qb-compat profile
enables it by default; explicit selection works with other profiles.
Modern fb already disallows implicit declarations and stays quiet.

The upstream [Rubberduck inspection](https://raw.githubusercontent.com/rubberduck-vba/Rubberduck/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/OptionExplicitInspection.cs)
checks missing explicit-variable policy on modules with a body. The native
adaptation counts accepted FreeBASIC declarations and executable statements,
including labels and include bodies. FreeBASIC permits executable module-level
code and declaration initializers; it does not share VBA's declaration/body
partition or Variant/Empty typing. Empty, separator-only, inactive-only and
macro-definition-only modules, plus OPTION-only configuration modules, are
excluded. A real empty procedure is still module content.

Full schema-27 CTX/OPT snapshots provide actual dialect and explicit-variable
state. The last observed context is authoritative. The existing committed
OPTION capability and per-statement receipt prove that an option at EOF is
not lost. Command-line selection, source override, forced language, includes,
continuations, macro operands and active expansions follow the compiler.
Comments, strings, inactive options and uninvoked macros cannot enable checking.
No compiler-less directive approximation remains in this rule.

An accepted late OPTION EXPLICIT satisfies the policy. That does not imply
retroactive checking of earlier implicit declarations. Advice remains optional,
warning-level and without an automatic edit: existing programs may intentionally
depend on those declarations. The tests preserve that native behavior and
independently prove that enabling explicit checking rejects an undeclared name.

All contexts and accepted OPTION membership are checked before publication.
Missing capability, option receipt, context fields, accepted endings, invalid
flags, or stale source revisions fail selected/required analysis atomically.
An optional older producer without committed OPTION receipts stays quiet.
Existing 250,000-statement, 4,096-file, 64-MiB source and bounded work limits
apply. A finding uses the fresh physical module's `(1,1)` policy site, not a
fabricated location for a missing directive. Narrow source suppression and
suppression accounting remain available.

<!-- end of OPTION-EXPLICIT-CHECKS.md -->
