<!--
    Project: fb-linter
    File: POINTER-IDENTITY-CHECKS.md
    Purpose: Document compiler-owned address/dereference cancellation advice.
    Responsibilities: Type proofs, native contexts, reporting and exclusions.
    This file intentionally does NOT promise automatic pointer rewrites.
-->

# Pointer identity checks

`FBL-PTR-031` reviews a built-in dereference of an original address, such as
`*(@place)` or `*VarPtr(place)`. `FBL-PTR-039` reviews the inverse operation,
such as `@(*pointer)` or `VarPtr(*pointer)`. Remove the cancelling pair while
keeping parentheses required by precedence and every remaining dereference.
For example, `**(@p)` becomes `*p`, and `@(**pp)` becomes `*pp`.

Both checks consume original compiler address and dereference receipts, typed
expression identities and independently validated pointer-input origins.
Only original grouping and same-type parser snapshots can connect the pair.
Explicit casts between the two operations remain barriers. A cast inside the
retained pointer expression is preserved, so `@(*CPtr(Long Ptr, p))` can match.
The complete selected dtype retains qualifiers, pointer levels and mangling;
nominal subtype identities remain distinct. Address overloads, string-buffer
queries, procedure addresses and temporary addressed storage are excluded.

Scalar types, Boolean, enums, strings, records, unions, fields, fixed/dynamic
array elements, array parameters and BYREF storage use the same proof. A call
inside an index or a BYREF result still evaluates exactly once after removing
the pair. The advice does not prove that a pointer is valid. FBC itself folds
`@(*p)` to the original pointer, including its actual BYREF argument and nested
address behavior; native tests check those contexts rather than importing
Rust borrowing restrictions into FreeBASIC.

Unevaluated `SizeOf` and `TypeOf` operands are excluded. A dynamic string's
`Len` operand is evaluated and can contain an ordinary redundant pair.
Physical expressions report their original operator site. A VarPtr result
without a complete physical prefix uses its accepted owning statement site.
Includes, encodings, source revisions and suppressions use the shared source
contract. Neither check edits source, including under `--fix-dry-run`.

FBC allows eight pointer levels in declarations. Addressing an eight-level
pointer creates a valid ninth-level temporary; dereferencing it nine times is
also accepted. The exporter and both readers retain that expression boundary
without changing declaration grammar. Greater depths and counts, malformed
qualifiers, missing typed inputs and incompatible origins are refused.

Missing required capabilities or an exhausted work budget cause an operational
failure before either family publishes findings. Ordinary compiler-less runs
remain quiet. Selecting the rules or requiring semantics makes capability
absence explicit. A full accepted model still describes only the selected
build configuration.

The upstream references are Clippy's
[deref_addrof implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/reference.rs)
and [borrow_deref_ref implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/borrow_deref_ref.rs).
Their trait, borrow lifetime and Rust-specific union adjustments have no
corresponding FreeBASIC requirement; the useful analogue is a built-in typed
pointer/storage identity.

<!-- end of POINTER-IDENTITY-CHECKS.md -->
