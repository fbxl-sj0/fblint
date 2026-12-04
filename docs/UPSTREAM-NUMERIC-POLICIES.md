<!--
    Project: fb-linter
    File: UPSTREAM-NUMERIC-POLICIES.md
    Purpose: Document the four completed native upstream numeric policies.
    Responsibilities: Typed behavior, source ownership, evidence and limits.
    This file intentionally does NOT claim automatic rewrites or release qualification.
-->

# Upstream numeric policies

Checkpoint `.188` completes four applicable Clippy targets. These are explicitly
selected review policies, not additional default-profile warnings.

| Upstream target | FreeBASIC rule | Native behavior |
| --- | --- | --- |
| `neg_multiply` | `FBL-NUM-036` | Built-in signed or floating multiplication by compiler-valued negative one. |
| `integer_division` | `FBL-NUM-027` | Built-in integer division using backslash. |
| `integer_division_remainder_used` | `FBL-NUM-039` | Built-in integer division and `Mod`. |
| `zero_divided_by_zero` | `FBL-NUM-032` | Built-in floating division whose two original operands have compiler-valued zero. |

The original implementations and UI tests were reviewed at Clippy commit
`932444c1ed6d3060d80d432dbaa7a67dcfae5a55`. Eight URL, length, hash and behavior
receipts are retained in `UPSTREAM-AUDIT-NUMERIC-POLICIES-188-REFERENCES.json`.
The relevant primary implementations are [negative multiplication](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/clippy_lints/src/neg_multiply.rs),
[integer division](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/clippy_lints/src/operators/integer_division.rs),
[division/remainder restrictions](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/clippy_lints/src/operators/integer_division_remainder_used.rs),
and [zero divided by zero](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/clippy_lints/src/zero_div_zero.rs).

## Compiler facts and selected arithmetic

The policies consume original schema-27 `E`/`EX` operands, selected numeric
types and compiler constants. They do not reparse source arithmetic or infer
constant values from variable initializers. Folding does not erase a written
operation. Original unevaluated `SizeOf` inputs are excluded, as are inactive
branches and user-defined operator overloads.

Negative multiplication now includes Single and Double results. Both operand
orders, named and computed constants, casts, calls, properties, fields, array
elements and pointer reads participate. Result types come from the compiler.
For example, a Single operand combined with a Double literal can select Double;
a ULong operand combined with a signed 64-bit literal can select signed 64-bit
arithmetic. The legacy fixture has five Windows-32 sites and six Linux-64 sites
because of the latter promotion. A genuinely unsigned selected result remains
outside this negation advice.

The suggestion requires the same result type and one operand evaluation. It is
not an automatic edit. Signed-minimum overflow needs review. Floating multiply
and negation can differ for signaling NaNs, exception flags and NaN representation;
intentional multiplication should be retained in those cases. Finite values and
signed zero were checked natively; exceptional floating behavior is not claimed
to be equivalent.

Backslash and `Mod` are selected native integer operations, including required
integer conversions and exact compound destinations. Win32 LongInt helper
lowering does not hide the original operation. Floating `/` and overloaded
operators do not produce either integer-operation policy. The restriction is
advice about source operations, not proof of a timing leak or constant-time
safety. Optimization can remove an operation.

The zero/zero policy requires two compiler-valued zero operands, including
signed zero, named/computed constants and fully folded expressions. A mutable
variable initialized to zero or a call returning zero is not treated as a
constant. Infinity construction remains separate. NaN construction can be
intentional, so this rule also has no automatic rewrite.

## Physical source ownership and failure behavior

All four policies resolve their finding sites through compiler-owned
`LOC`/`SRC`/`FILE` records. A `#line` logical filename is not substituted for the
physical source. Direct operations require an operator location. Macro-owned
operators may use their original invocation range only when an `MR` operator
receipt establishes that ownership. Missing physical locations are not replaced
with guessed start columns.

Selected sites are staged before this family publishes findings. Missing or
contradictory required facts fail atomically. Reduced expression-only and
binding-only models cannot silently certify an explicitly requested policy.
Deliberately disabling semantic analysis still disables these rules, rather than
inventing a source-text fallback. No compiler facts or shared reporting helpers
were changed for this batch.

## Qualification

`UPSTREAM-AUDIT-NUMERIC-POLICIES-188-QUALIFICATION.json` binds the exact private
image to these completed receipts:

- `SOURCE03`: 36 controls, with 70 ordinary and 13 legacy authored positive sites.
  Windows/Linux-selected models, six encodings, each rule's independent selector,
  physical includes, remapping, QB/FBLite/deprecated dialects, suppression,
  non-writing `--fix`, disabled semantics and ordered one/four-worker parity pass.
- `FACTS02`: 21 controls. Four independently read Win32/Win64/Linux and GCC/gas64
  models have unchanged full/off emitted code. Twelve damaged models refuse with
  zero findings; two reduced modes also refuse. Mapped direct and macro anchors
  are verified separately. Two Windows native backends pass 262 observations,
  including typed negation, division/remainder identities and exactly-once
  compound destination evaluation.
- `NEIGHBORS02`: 12 existing numeric controls pass. Unmodified policy advice
  matches the prior qualified `.185` image on both selected targets.
- `LINT02`: seven changed FreeBASIC files have zero static lint errors and 82
  reviewed advisories. Seventy-six are existing main-module advice; the remaining
  six concern compile-only fixture reads, QB module policy and the single-threaded
  native observation counter. This is not a warning-free/full semantic-tree claim.
- `CLI01`: the core product CLI regression completes. Optional semantic CLI
  cases are not included in this gate.

The image is `C:\fblint\fb_linter_numeric_policy_candidate.exe`, SHA-256
`309402931F966B2282A03EE3B3775E840ED34D6C8653D366676ACBD15CA81C9F`.
It reuses the qualified `.182` producer without changing or rebuilding FBC.
Installed tools, previous qualified images and the migration preimage archive
are unchanged. Later externally owned range/call-message source changes are
recorded separately from this exact-image qualification. Native Linux execution,
default-profile integration, full-tree and combined-release qualification remain
separate. No installation or automatic rewrite was performed.

Four whole targets close, not four partial subfeatures. The batch started with
650 shared open entries. The concurrent `.186` batch closed four independently;
these four closures reduce the subsequent shared count from 646 to 642. The
other worker's closures are not credited here. Durable inventory overrides
preserve these mappings across catalog regeneration.
All work is in `C:\fblint`; the retired `E:\fblint-audit-active` tree is absent.
The gate controllers removed their temporary directories. A separate seven-file
diagnostic probe directory (813,710 bytes) remains because the execution policy
rejected deletion before running it. Its exact path and failed cleanup are
recorded in `UPSTREAM-AUDIT-NUMERIC-POLICIES-188-CLEANUP.json`.

<!-- end of UPSTREAM-NUMERIC-POLICIES.md -->
