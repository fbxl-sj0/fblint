<!-- Project: fb-linter; File: STRING-CAST-OUTPUT-CHECKS.md -->

# Console output inside string conversions

FBL-METH-007 reviews direct console output inside an actual source
`Operator Cast()` returning String or UString. It is enabled by the strict
profile or explicit selection. A conversion normally supplies text to its
caller; printing that text separately can produce unexpected or duplicate
output. This is a suspicious side effect, not proof that deliberate logging is
incorrect.

```powershell
& '.\fb_linter.exe' --select FBL-METH-007 --require-semantic --honor-suppressions program.bas
```

The check needs two independent proofs:

| Question | Required compiler evidence |
| --- | --- |
| Is this a text conversion body? | Canonical AST procedure owner, source operator/cast contract, real UDT receiver and native String/UString result type |
| Does it write to the console? | Selected runtime CALL identity, complete canonical formal signature and compiler-confirmed constant-zero logical stream |

String aliases, UString and ByRef String results are included. Numeric casts,
ZString/WString pointer casts and ordinary functions or properties are not
that dynamic-text contract. Methods named `fmt`, `format` or `toString` do not
establish a conversion. The native frontend rejects implicit PRINT of UDTs
with only ZString/WString pointer casts, while accepting the dynamic-text
forms. Pointer-returning casts remain useful for other purposes.

```freebasic
Type TextValue
    value As Integer
    Declare Operator Cast() As String
End Type
Operator TextValue.Cast() As String
    Print "converting"           ' review this side effect
    Print #1, "file trace"        ' not logical console stream zero
    Return Str(value)
End Operator
```

Direct PRINT, `?`, WRITE and PRINT USING share the validated runtime ABI with
FBL-IO-021. A local stream variable initialized to zero is not a constant-flow
proof. Printer streams, files and unknown streams are excluded. Source APIs
with runtime-looking aliases, wrappers, procedure-pointer calls and transitive
output are not mistaken for direct compiler-selected output.

There is one review site per accepted statement, not per lowered runtime call.
The parser's physical opening token or real generating macro invocation is
used, including included bodies and whole-body macros. Source hashes,
encoding-aware physical UTF-16 columns and decoded suppression comments are
checked before publication. Missing required body, result, receiver, call,
stream or site evidence refuses the selected analysis atomically.

Intentional output uses an explicit site suppression:

```freebasic
' FB-LINTER: DISABLE-NEXT-LINE FBL-METH-007
Print "intentional conversion trace"
```

FBL-METH-007 and the explicitly selected all-console restriction FBL-IO-021
have independent selections, ignores and suppressions. Suppressing one does
not suppress the other. Style and portable profiles do not enable the cast
check by default; explicit selection works in every profile. `--no-semantic`
does not substitute a source-name approximation. No automatic fix is offered:
replacing PRINT with RETURN can alter the surrounding control flow.

As with the existing semantic STOP check, an optional unavailable compiler
does not turn a default-profile run into a new operational failure. Explicit
selection and required semantics still refuse unavailable evidence. An
accepted authoritative model with incomplete required contracts is not an
optional-unavailable result and must not silently produce a clean verdict.

The native analogue is based on Clippy's
[resolved formatting-trait check](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/format_impl.rs)
and [native tests](https://github.com/rust-lang/rust-clippy/blob/master/tests/ui/print_in_format_impl.rs).
FreeBASIC has no Rust Formatter trait. This rule does not claim portable
stderr detection, CONS/ERR handle tracking or recursive-format analysis.

## Verification

`test_string_cast_output.ps1` compares independently marked exact sites with
the fixed native compiler. It covers Windows-hosted Windows/Linux target
frontends, String aliases, UString, Const receivers, ByRef results, numeric
and pointer casts, ordinary formatting-named members, includes, macros,
six encodings, physical remapping, continuations, dense output, configuration,
independent selections and deliberately damaged copies of genuine models.

Native controls compile only; no conversion or output body is executed.
Windows-hosted Linux-target frontends are not native Linux execution.
The .099 qualification receipt records the actual completed gate, source
checks, immutable input hashes and remaining audit backlog. The candidate
stays isolated until concurrent work is coordinated. FBC and shared installed
tools are not changed by this batch.

The final unchanged .099 image passed 77 dedicated cases, 30 accepted native
frontends and one expected pointer-conversion rejection. Twenty affected
suites are qualified across the base gate's 19 passing suites and the focused
retest. The only changed base input was the failed suite's test expectation;
production sources, images, fixtures and other suite scripts were unchanged.
This is not a fresh full 98-suite aggregate run. Source review found zero
errors, with 62 production-context and three deliberate native-control
advisories. All intermediate failed trials are retained in the working ledger.

<!-- end of STRING-CAST-OUTPUT-CHECKS.md -->
