<!--
    Project: fb-linter
    File: REPEATED-OPERATIONS.md
    Purpose: Explain repeated-operand review from compiler-owned values.
    Responsibilities: Operator scope, storage identity, effects and qualification.
    This file intentionally does NOT authorize automatic simplification.
-->

# Repeated operations

Clippy's `eq_op` policy reviews built-in operators whose two operands denote
the same value. `FBL-NUM-048` covers subtraction, floating and integer division,
bitwise AND/OR/XOR, and short-circuit AndAlso/OrElse. The six comparison operators
remain under `FBL-NUM-021`, with one finding per comparison. Addition,
multiplication, shifts and remainder are not themselves repeated-operand
warnings. They can still occur inside operands being compared.

The original operator predicate and expression-equivalence helpers are pinned
to [Clippy commit 932444c](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/clippy_lints/src/operators/eq_op.rs).
The upstream source receipts retain the implementation, regression fixtures
and selected helper excerpts. Rust tuple/array value equality and diagnostic
identities for Rust assertion macros have no direct FreeBASIC counterpart.
FreeBASIC macro expansions use their actual parsed operations and physical
invocation sites; a procedure or macro name does not establish a test exemption.
Reporting uses fresh physical LOC origins, including remapped operators and
mapped macro names beneath `#line`. Each rule collects its complete site list
before publishing findings; logical filenames do not replace physical identity.

Original EX operands, selected numeric domains and canonical storage establish
equivalence. Grouping is transparent. Primitive addition, multiplication,
bitwise operations, equality and short-circuit operations can commute;
reversed ordering comparisons retain the corresponding inverse operator.
String concatenation, subtraction, division, shifts and remainder retain order.
Selected casts preserve type, width, signedness and conversion structure.
The native conditional-expression counterpart is IIf. Its original condition,
true arm and false arm retain order, selected result type and named subjects.
Every input must be pure; the rule preserves lazy evaluation and stops at an
unknown or effectful arm. Rust statement blocks, loops, matches and closures
are not FreeBASIC expression forms.

Stable local and BYVAL scalar values, owned fields, nested records, static and
dynamic arrays, and arrays inside records participate. A field retains the final
selected symbol and native owner/offset even when lowering merges earlier
member accesses. Array-field receivers use the compiler's native address
snapshot. Original subscript links retain named indices before byte scaling
and constant folding, including arrays of records and nested array fields.

Named constants preserve their identities. Equal-valued different names, or a
name and an unnamed literal, do not establish the same intended operand.
Unnamed constant expressions can compare by their compiler-selected values
once their original inputs are proved pure. Existing selected LEN and STR
contracts retain their argument and storage boundaries.

Shared/static reads, reference aliases, explicit pointees, unknown calls,
properties, overloaded operations and unsupported native paths stop the
affected stability proof. Unevaluated expressions and inactive source do not
publish findings. Missing required capabilities, malformed contracts and
exhausted work budgets refuse analysis before pending findings are published.
Unary equivalence accepts only negation, unary plus and NOT. New compiler
prefix facts therefore do not turn a dereference into a stable value operation.

Findings ask the developer to review the intended operand. Division still
requires its original zero-divisor behavior. Floating advice explicitly
preserves NaN, infinity and signed zero; a repeated floating operand does not
establish a constant result. Neither rule offers an automatic rewrite.

Qualification is recorded in
`UPSTREAM-AUDIT-REPEATED-OPERATIONS-191-QUALIFICATION.json` when all gates pass.
Windows and Linux frontend checks exercise target-specific selected types;
native execution checks run on Windows. Focused private-image evidence does
not qualify an installed or combined release.

<!-- end of REPEATED-OPERATIONS.md -->
