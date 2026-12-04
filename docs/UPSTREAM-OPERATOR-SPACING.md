<!--
    Project: fb-linter upstream audit
    File: UPSTREAM-OPERATOR-SPACING.md
    Purpose: Record the native operator-spacing policies and prefix facts.
    Responsibilities: Whole-target scope, qualification evidence and limits.
    This file intentionally does NOT claim a combined release or propose edits.
-->

# Operator spacing, checkpoint .196

This checkpoint completes the applicable behavior of Clippy
`suspicious_assignment_formatting` and `suspicious_unary_op_formatting`.
The existing FBL-ASSIGN-006 policy retains its style/explicit-selection gate
and informational severity. FBL-FMT-022 is a separate informational policy
with the same gate. Neither policy changes source or suggests replacing an
operator with a different one.

The reference implementation is the pinned
[Clippy early formatting pass](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/clippy_lints/src/formatting.rs),
with its
[unary spacing controls](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/tests/ui/suspicious_unary_op_formatting.rs)
and [assignment controls](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/tests/ui/formatting.rs).
The reader does not adopt Rust's precedence or infer FreeBASIC expression
structure from names or physical-line patterns.

## Native predicates

FBL-ASSIGN-006 requires an accepted assignment whose `=` directly touches
the original unary prefix of its RHS. It covers minus, dereference and the
native plus/NOT counterparts. Typed ordinary, field, array, indexed pointer,
grouped BYREF-call, overloaded LET, destructuring, function-result and
selected indexed/virtual property-setter paths establish assignment context.
Declaration initializers are not assignments for this policy. Compound
assignment parents, `=>`, explicit RHS groups/casts and macro-generated
inputs/operators do not satisfy the predicate. For example, an ordinary
unparenthesized optional BYREF call can parse its `=` as an argument comparison;
recognizing the function's name cannot turn that into an assignment.

FBL-FMT-022 requires an original binary operator with an original unary RHS,
no byte gap between those operators, and an ASCII space immediately before
the unary operator's immediate operand. Tabs, comments and continuations are
read unchanged. A space after a comment can qualify even without a space
immediately after the unary token. The next token of a dereference chain is
the immediate operand boundary, not the final pointer's name. All accepted
native binary/unary combinations participate regardless of selected type,
constant folding or overloading. Joined keyword operators that form a single
identifier are not valid positive cases. Address-of and IS/type syntax are
not invented as Rust unary/binary operands.

Existing parser EX, assignment closure, result-write and selected ARG/formal
facts establish those relationships. Explicit groups, casts and calls remain
boundaries. Manufactured compound-assignment parents are excluded without
excluding checks inside their RHS. Suppression, category selection and ignored
rules use the existing reporting path.

## Compiler infrastructure

The private compiler records the original dereference input before
`astBuildMultiDeref` consumes it or selects an overload. Its unary EX has the
original typed input and written operator location. The `unary-input` LOC/MR
records the token immediately following the first star, including a second
star, a group or an address prefix. `parsed-unary-prefixes` advertises complete
full-model coverage. Pointer-only access facts retain their previous meaning.

The change annotates semantic observations; it does not reorder expressions,
replace builders, alter evaluation, change an ABI or install a compiler.
Readers add the dereference unary vocabulary and check its required coverage
and token boundaries. These new facts require the updated reader. Older
producers can still supply existing rule facts but cannot certify this new
full semantic policy. The old no-semantic FBL-ASSIGN-006 spelling advice is
retained and remains intentionally limited.

## Qualification

`UPSTREAM-AUDIT-OPERATOR-SPACING-196-QUALIFICATION.json` joins the exact private
BUILD06 image, COMPILER02 producer, focused controls, product CLI, source lint
and construct-suite evidence. Four independently read full models cover
Win32/GCC, Win64/GCC, Linux/GCC and Win64/GAS64. Each has 128 exact sites,
including 78 binary/unary matrix cases, with full/off generated-output parity.
The matrix also supplies 234 grouped/separated/compact negative controls.
Folded numeric and SIZEOF contexts, floating/Boolean/enum/string values,
all unary overloads, pointer cancellation/chains and complex destinations
are included.

Eleven refusal controls require zero target findings before reporting failure:
missing coverage, inputs, types or operator locations; a damaged late positive
operator; stale source; and both reduced model modes. Five additional encodings
pass, as do physical includes, logical remapping, independent selections,
default/style gates, real inline suppression and ordered jobs 1/4 output.
The existing no-semantic assignment sites match the prior qualified image.
Eight additional controls cover FB/FBLite/QB, exact columns after multibyte
and supplementary Unicode characters in three encodings, and independent
reader rejection of missing dereference input/operator locations. QB uses
its native `__Ptr` extension spelling. Those reader controls leave the
older unary facts intact so the new dereference closure is tested directly.
Product CLI and all 34 construct cases pass. Nine-file static lint has zero
errors and 100 reviewed advisories: existing shared-state, naming, size and
branch guidance, deliberately ungrouped test macros, an unused test variable,
a loop-counter approximation, and unchanged sensitive-text/deallocation
advice in shared source. Those are not reported as warning-free validation.

The installed linter/compiler and prior qualified images are unchanged.
Temporary model and generated linter C output are removed. Only C:\fblint is
maintained; E:\fblint-audit-active remains absent. Linux evidence is frontend
and emission proof, not native execution. No whole-tree, full proposed-rule
suite, combined-release or installation qualification is claimed.

<!-- end of UPSTREAM-OPERATOR-SPACING.md -->
