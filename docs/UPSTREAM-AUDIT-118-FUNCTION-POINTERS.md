<!--
    Project: fb-linter upstream audit
    File: UPSTREAM-AUDIT-118-FUNCTION-POINTERS.md
    Purpose: Record the native callback conversion contract and qualification.
    Responsibilities: Independent policies, reporting boundaries and audit counts.
    This file intentionally does NOT claim complete flow analysis or a finished audit.
-->

# Native callback-to-integer casts, ruleset .118

Two whole Clippy entries close after qualification: `fn_to_numeric_cast`
and `fn_to_numeric_cast_any`. The authoritative count changes from 804 to
802 open: 429 deferred and 373 partial. There are 176 mapped entries and
2,124 not applicable entries across all 3,102 records. Infrastructure alone
does not close entries, and entry counts do not provide a reliable ETA.

## Independent propositions

`FBL-PTR-029` is an explicitly selected audit of every integral conversion
whose original operand is a native callback value. It includes the native
unsigned address type. `FBL-PTR-030` independently warns when the destination
is not the resolved pointer-sized unsigned `UInteger` type. An alias of
`UInteger` retains that exemption; an equal-width fixed integer does not.
Native integral enums are covered. The style check does not take ownership
of the width mismatch errors that FBC already rejects.

The upstream behavior was checked against the primary Clippy implementations
at commit `0f3b7915f18d9b142055bfe36c49a3ec9ad731a3`:
[style implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/0f3b7915f18d9b142055bfe36c49a3ec9ad731a3/clippy_lints/src/casts/fn_to_numeric_cast.rs)
and [integer audit implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/0f3b7915f18d9b142055bfe36c49a3ec9ad731a3/clippy_lints/src/casts/fn_to_numeric_cast_any.rs).
The FreeBASIC policies use FBC's original expression and native type records,
not Rust syntax or assumptions about FreeBASIC integer widths.

## Native evidence and reporting

The source must have exactly one pointer level over the native `function`
base and a compiler-owned procedure subtype. This is a callback VALUE, not
a pointer to a callback slot, unindexed array address, or erased `Any Ptr`.
An invoked callback's integer result is not itself a callback address.
Procedure subtype records do not require an independently emitted `P` row.
Native facts prove the type, not pointer provenance, validity, purity or
physical load order.

The old `CompPtrProcedureAddressIntegerCast` line scanner is removed. Native
queries now cover stored and returned callbacks, BYREF values, fields,
indices, dereferences, methods and properties, foreign signatures, aliases,
initializers, returns, calls, nested casts, continuations and type queries.
Only cast attribution examines the already-verified operator token.

The publisher verifies source freshness and stages both policy flags before
publication. Physical include ownership, macro invocation anchors and
compiler-mapped `#Line` origins are retained. Repeated generated casts at one
macro invocation deduplicate by rule and physical anchor. Source suppressions
remain independently consumable. Neither rule performs an automatic repair.
Unavailable or incomplete explicitly selected semantic evidence produces an
operational error without partially publishing these policies. Explicit
`--no-semantic` does not guess, and an older optional producer skips them.

The selected rules must request constant-expression retention as well as
the shared contract index. Product tests caught and repaired that dependency;
the native query driver alone cannot prove product integration.

## Qualification

The fixed candidate is SHA256
`EE511EC310F401EAE0014630D37CBD955B6ED618DA716D8E2EE7F5A99CA20DF5`.
The [qualification receipt](UPSTREAM-AUDIT-118-QUALIFICATION.json) binds the
153 production inputs and compiled rule catalog to these results:

- 72 dialect/target/encoding models, 2,322 independent raw-wire cast comparisons
  and 864 API/budget/stale-handle guards;
- 18 boundary cases: 15 actual compiler type rejections and three foreign
  signature/native-enum cases;
- 53 product cases, including eight damaged-model refusals, all four dialects,
  six encodings, six profiles and 256 independently marked dense sites;
- 50 adjacent unnecessary-cast product cases and six selected regression suites;
- ten final source inputs linted with zero errors and 54 reviewed warnings;
- zero FreeBASIC build warnings, 15 inherited GCC advisories and one reviewed
  publisher advisory. Its retained generated excerpt shows the zero initializer
  before ordinary use; runtime-check computed jumps cause conservative GCC
  analysis. No dummy code or diagnostic suppression was added.

QB tests use the actual `CInt` conversion keyword. On the default Win32
backend, `__CInt` can instead be parsed as an identifier in a comparison;
successful compilation is not proof that the intended cast was parsed.
Original native facts and independently marked product sites both matter.

The query driver has twelve actual compiled inputs. Its earlier broad source
manifest also listed unrelated publisher modules that subsequently changed;
the unchanged compilation closure was checked against that original manifest.
The driver was not relinked merely to change unrelated hashes or timestamps.

The permanent product suite is registered in the 112-suite aggregate. This
batch does not claim a fresh full aggregate, native Linux execution, execution
of fixture callbacks, an installation, a commit, any FBC change, or a complete
initialization/reaching-definitions provider. The existing 429 deferred entries
and remaining 373 partial entries stay open.

<!-- end of UPSTREAM-AUDIT-118-FUNCTION-POINTERS.md -->
