<!--
Project: fb-linter
File: MANUAL-SWAP-CHECKS.md
Purpose: Describe compiler-owned manual exchange advice.
Responsibilities: Supported operations, evidence requirements and review limits.
This file intentionally does NOT promise alias analysis or automatic rewriting.
-->

# Manual exchange advice

`FBL-ASSIGN-002` recognizes adjacent built-in assignments of the form
`t = a: a = b: b = t`, including a declaration which initializes `t` from `a`.
It also recognizes three reciprocal integral XOR updates, with compound,
ordinary or mixed assignment spelling. The finding is informational and has
no automatic fix.

The implementation follows the useful behavior of Clippy's
[manual_swap](https://rust-lang.github.io/rust-clippy/stable/index.html#manual_swap)
and its [swap implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/swap.rs).
FreeBASIC's built-in `SWAP` supplies the suggested operation. Rust borrowing,
ownership and const-version restrictions are not FreeBASIC rules.

## Compiler evidence

Original assignment inputs identify selected built-in copies and operators.
Their private storage trees retain canonical symbols, field identities, index
expressions, dereferences, exact conversions and target-selected types before
compiler lowering. Actual statement ownership and IF-arm identities prevent
sequences from crossing branches, compounds or intervening statements.
Comments and source continuations do not introduce evaluated statements.

Matching operands include numeric values, Boolean values, enums, pointers,
dynamic strings, UString, equal-capacity fixed string buffers and records
without construction, destruction or assignment hooks. Pure field, array and
dereference paths are supported. Dynamic array descriptor and bound
temporaries can participate in address keys; they cannot become user swap
temporaries. The other consumers of the shared key builder retain their
existing behavior.

A copy temporary must be a local or ByVal parameter with no other compiler-bound
source references. Initializers and ordinary assignments have different
reference counts. Static, shared, ByRef, descriptor and escaped or subsequently
observed temporaries remain quiet. A wider integral temporary may preserve the
operands' value domain; Boolean normalization, floating narrowing and unequal
buffer capacities do not establish that guarantee. Bitfield value widths are
checked separately from the compiler's target-selected access width.

XOR exchanges require matching integral value domains. Benign integer operand
promotions are retained, while mixed domains, self-XOR, different field widths
and unrelated operators remain quiet. Both forms reject effectful storage
paths and addresses which depend directly on a place changed by the exchange.

## Publication and limits

Findings use verified physical destination locations or the originating macro
invocation. Source revisions, storage-tree closure, native identities and
required capabilities must be complete. Missing or damaged required evidence
causes an analysis failure before findings from that analysis are published.
Traversal, storage and publication use the existing bounded semantic budgets.

The message requires review of aliasing and any required temporary value.
Canonical expression equality is not a whole-program alias proof. Overloaded
assignment and lifetime-bearing record copies are excluded because replacing
them with raw record exchange can change observable behavior. This rule offers
no source-only fallback and never edits the source.

Qualification is recorded in `UPSTREAM-AUDIT-SWAP-171-QUALIFICATION.json` after
the focused, native and refusal gates pass. The private candidate does not
replace the installed linter or qualify a combined release.

<!-- end of MANUAL-SWAP-CHECKS.md -->
