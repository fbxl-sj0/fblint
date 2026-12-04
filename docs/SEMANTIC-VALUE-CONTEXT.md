# Semantic value context

File: SEMANTIC-VALUE-CONTEXT.md

`src/fb_linter_semantic_value_context.bi` owns the shared storage guard for
expression simplification. It does not decide whether an operation is an
algebraic identity, prove discarded evaluation harmless, or rewrite code.

`SemanticValueReferenceUses` indexes original arguments at actual selected
ByRef formals. It cross-checks parser and native formal modes, distinguishes
synthetic runtime arguments and rejects missing original user-call inputs.
The bitset uses row indexes, not an assumption of dense expression IDs.
Its epoch is published only after the complete bounded pass succeeds.

Reference relevance follows grouping and transparent casts. FBC's native
scalar conversion rules retain storage for same-class, same-size casts,
including signedness changes. A changed scalar size, integer/floating class
or Boolean representation computes a value. Original expression operands
and target-selected NT facts supply these distinctions. Equal widths alone
are not a proof of exact type equivalence; callers must prove that separately.
Pointer and nominal conversions do not receive a materialization proof.

`SemanticValueIsMaterialized` distinguishes native values and owned result
temporaries from variables, dereferences, fields, indexing and no-conversion
casts. ByRef-returning calls expose a dereference, whereas ordinary value
calls preserve their original evaluation. Unknown categories prove nothing.

`SemanticValueReplacementPreservesContext` protects the selected replacement
when the parent supplies a required ByRef copy. It checks epoch, ownership
and both bounds of the caller-owned bitset. The original expression chain
must descend in identity and share module ownership. All traversal consumes
the caller's work budget and runs synchronously with the immutable reader.

The first consumer is FBL-NUM-042. A native counterexample reopened its .109
mapping: `CInt(Int(variable))` hides a necessary copy barrier, while
`CShort(Int(variable))` still makes a value after the rounding is removed.
The .110 consumer uses shared guards instead of a direct-argument-only test.
See [the counterexample](UPSTREAM-AUDIT-110-VALUE-CONTEXT.md).

FBL-NUM-028 is the next consumer in ruleset .111, with separate exact-type,
neutral-value and constant-evaluation proofs. The .112 erasing and .113
unit-remainder advice separately retains evaluation and reference temporaries.
Infrastructure alone does not close an upstream entry.
The shared work-budget helper now checks before subtraction, including a
signed-minimum entry; it cannot wrap an exhausted budget into usable work.

The .114 cast consumer uses SemanticValueCastPreservesStorage. Exact native
type, subtype and qualifier equality plus original class/symbol/value equality
distinguish a redundant cast from a conversion that creates or changes a value.
FBC's same-type conversion returns the original node, so an exact scalar,
same-enum or pointer cast retains storage even when passed ByRef. A value call
still produces its temporary and executes once. This is not permission to
erase an arithmetic copy inside the cast. Native Cast/CPtr wrappers can have
no E operator concept after elimination; original EX ownership, not source
spelling, permits reference traversal through them. User conversions stop it.

Original expression-use membership is a separate positive query in
fb_linter_semantic_expression_uses.bi. It follows genuine same-module native
node roots and original expression edges, not unevaluated size-query inputs.
Absence is unknown rather than a dead-code proof. NUM-037 does not require
runtime membership: an exact cast in a scalar type query or initializer can
also preserve the operand's type/value/storage. See
[native cast qualification and limitations](UPSTREAM-AUDIT-114-NATIVE-CASTS.md).

Verification separates fixed-image product tests, native frontend cases,
API guards and actual Windows runtime controls. Linux frontend acceptance
is not a claim of native Linux execution. The remaining count and reopenings
are derived in [the progress ledger](audit-progress.json).

<!-- end of SEMANTIC-VALUE-CONTEXT.md -->
