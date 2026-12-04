<!-- Project: fb-linter upstream audit; File: NEXT-STRING-CAST-AUDIT.md -->

# Next related semantic check

This records the historical .098 preparation, when the check was deferred.
Ruleset .099 now implements and qualifies FBL-METH-007; see
[the completed native check](STRING-CAST-OUTPUT-CHECKS.md) and its
[qualification receipt](UPSTREAM-AUDIT-099-QUALIFICATION.json).

The [primary implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/format_impl.rs)
identifies the real `fmt` method of the resolved Display/Debug trait, then
checks actual std printing macro identities inside it. Its
[native test](https://github.com/rust-lang/rust-clippy/blob/master/tests/ui/print_in_format_impl.rs)
distinguishes direct/nested printing from formatter writes and outside calls.
An unrelated method named `fmt` would not supply that evidence.

FreeBASIC has no Formatter trait. The useful candidate is console output
inside the actual string conversion operator, where the converted text should
be returned rather than printed. The isolated fixed compiler accepted
`string_cast_native_probe_098.bas` using a compile-only GCC frontend.

The genuine model distinguishes:

| Native body | Compiler-owned facts |
| --- | --- |
| `Operator TextValue.Cast() As String` | source procedure, operator, cast, dynamic String type code 17 |
| `Operator TextValue.Cast() As Double` | source procedure, operator, cast, Double type code 16 |
| `Sub formatText()` | ordinary Sub, not an operator contract |

Those symbolic relationships, not the observed numeric symbol IDs or names,
should select the owner. The existing contract capture retains return type,
procedure kind/operator and each AST node's canonical procedure owner. The
.098 console consumer supplies runtime and stream evidence independently.

Before implementing the next rule, cover aliases of String, included and macro
bodies, generic ordinary functions, non-String casts, nonzero/unknown streams,
source lookalikes, independent selections, suppressions and lost owner evidence.
Do not assert stderr coverage or formatting intent from filenames. Do not
rewrite a PRINT into a RETURN: the surrounding control flow can differ.

This preparation changed no production inputs or compiler files. Its source
lint passed with zero errors and zero advisories. No cast body was executed.

<!-- end of NEXT-STRING-CAST-AUDIT.md -->
