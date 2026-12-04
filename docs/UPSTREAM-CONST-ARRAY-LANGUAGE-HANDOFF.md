<!-- Project: fb-linter upstream audit
File: UPSTREAM-CONST-ARRAY-LANGUAGE-HANDOFF.md
Purpose: Record the native applicability review of Clippy large_const_arrays.
Responsibilities: Original rule proposition, language evidence and owner action.
This file intentionally does NOT claim inventory closure or a new diagnostic.
-->

# Clippy large_const_arrays language review, 2026-10-15

Ready for owner review: change the deferred row to not applicable. No new
diagnostic, compiler fact, compiler build or linter build is required. Official
inventory shows 600 open after the owner's seven historical mappings; this
disposition is not included. Acceptance would close one row, independently of
the ready RUF050 implementation handoff.

## Original proposition and FreeBASIC boundary

The [original Clippy implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/large_const_arrays.rs)
selects non-generic, non-macro Rust const items whose value contains large
arrays. Its storage recommendation depends on const values being inlined at
use sites, unlike a static item with one address. It also examines arrays
nested in aggregates, so an array-declarator rejection alone is insufficient.

FreeBASIC CONST has neither array-valued items nor UDT-valued items. The actual
CONST parser accepts an identifier, optional scalar type and constant expression;
it has no array declarator and rejects STRUCT types. Both distinctions are
confirmed by native compiler rejection controls in all four dialects.

DIM AS CONST arrays are variables with readonly elements, not Rust const items.
Accepted semantic models identify them as variable symbols with ordinary array
bounds and storage duration. Emitted C gives each array one backing declaration,
not a new element-array value at each read. Native Windows execution checks
repeated address identity and reads. Converting automatic local storage to
STATIC would change lifetime and reentrancy rather than implement this rule.
Pointers to arrays and textual preprocessor expansions do not create an
array-valued CONST item either; the original rule excludes macro items.

## Qualified evidence

`CONST-ARRAY-LANGUAGE-REVIEW05.json`, SHA-256
`47E8CD35A68BDA72C060D90EAB8F4F41850CCEA3DF069C19C390E4457888E59A`,
passes with zero pinned-input drift:

- Eight independently accepted models: Linux and Win64 for FB, QB, deprecated
  and FBLite. Six models establish readonly array variables; the two QB models
  are explicitly scalar-CONST positive controls, not readonly-array evidence.
- Eight expected grammar rejections: array-valued CONST and aggregate-valued
  CONST in each dialect. One additional QB control rejects readonly arrays
  without initializers. No invalid negative fixture is claimed to compile.
- Four successful native Windows executions. FB and deprecated exercise shared
  and automatic-local 32,768-byte arrays. FBLite uses shared and static-local
  arrays because its automatic-local initializer form is rejected. QB executes
  the valid scalar-CONST control. Linux evidence is frontend/codegen only.
- Three source fixtures previously passed focused installed static lint with
  zero errors, warnings and informational findings. This is not a whole-tree
  semantic gate and does not replace the native negative grammar controls.

Earlier receipts 01 through 04 retain the harness and dialect discoveries;
only receipt 05 qualifies the final controls. Source symbol length is element
size (four bytes), not total array size. Bounds establish 8,192 elements.

## Stable authored inputs

All four inputs remain under `C:\fblint\build\const-array-review`:

| File | SHA-256 |
| --- | --- |
| qualify-const-array-language.py | 4A7F4A754C6A4CCCA732D6547FCADA7633C156A57D600B8C721996D40EC22411 |
| test_readonly_arrays.bas | EEB9E0B20083588AD3657DBC19333CCEB80D3562E74D0706E740A9E3E5B0B394 |
| test_const_array_rejected.bas | 73C55012513B6916EEBD473FF461A6DE2F883F9DEB288BD9A65A05B98CB8017E |
| test_const_aggregate_rejected.bas | DBE371366E6FAFA8D4412EFC836DD89C9E5EDEB01D7961599B0B47AEB0E6AA3C |

The receipt also pins producer 17C0FE, the native link compiler and
`parser-decl-const.bas`. No shared compiler or linter source changed.
Qualification temporary models and executables are automatically removed.

## Owner action

Update this one inventory row and its durable generator override to not
applicable with the tested language/storage rationale above. Verify disposition
reducer behavior for a fresh deferred row, a stale row and an already reviewed
row. The existing mapped-only checker must not be used as proof of an NA
transition without an appropriate owner-controlled adaptation. No catalog,
dispatcher, version increment or installed-tool replacement is needed.

Suggested rationale: FreeBASIC CONST cannot declare array or UDT values;
native controls reject both in all four dialects. DIM AS CONST arrays are
stored variables, not Rust-style const items inlined at use sites. Replacing
local storage with STATIC changes lifetime and is not an equivalent fix.

<!-- end of UPSTREAM-CONST-ARRAY-LANGUAGE-HANDOFF.md -->
