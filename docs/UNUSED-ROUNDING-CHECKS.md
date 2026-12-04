<!-- Project: fb-linter; File: UNUSED-ROUNDING-CHECKS.md -->

# Whole floating-literal rounding

FBL-NUM-041 is an explicitly selected advisory. It is off in every default
profile and has no automatic rewrite.

```powershell
& '.\fb_linter.exe' --select FBL-NUM-041 --compiler 'C:\FreeBASIC\fbc.exe' 'program.bas'
```

The native compiler must identify an actual built-in `Int` or `Fix` operation
and its direct literal operand. The linter checks both the written floating
literal and the compiler's stored value, then requires the result to preserve
the operand's exact native type and binary64 value. `Int` is floor and `Fix`
truncates toward zero. Neither is an integer conversion such as `CInt`.

This is the useful FreeBASIC counterpart to Clippy's
[unused_rounding implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/unused_rounding.rs),
which checks direct floating literals at written f64 precision. For example,
`Int(1.0)` is eligible, but `Int(1.00000001F)` is not. The latter becomes 1.0
after Single narrowing, although its written Double value has a fraction.
Finite values beyond the integer range are tested through IEEE fraction bits,
not an overflowing floating-to-integer conversion. Zero after Double
underflow is treated consistently with the written-f64 check. Infinity and
NaN are not whole values for this policy.

Named constants, variables, calls, computed expressions and unary signs,
integer literals and integer conversions are excluded. An eligible nested
literal operation may still be reported without reporting its enclosing call.
Comments, strings, inactive branches and unused macro definitions are not
searched for operation spellings.

## Source ownership and limits

The accepted schema-27 EX graph selects the operation and child identity.
E, C and NT establish literal class, exact value and type. FILE/SRC/LOC
identify fresh physical source bytes and UTF-16 reporting coordinates,
independently of logical `#line` names. The source word only cross-checks
the already selected operation; a name resembling `Int` proves nothing.
The exact dtype guard uses E field 12 and the subtype guard uses field 14;
field 13 identifies a referenced symbol and is not a subtype.

Byte, UTF-8 BOM, UTF-16 and UTF-32 source views share the existing decoder.
Decoded line suppressions and physical-site deduplication are used for
included occurrences. Work, files, token bytes and findings are bounded.
Publication is deferred until the complete pass succeeds, so damaged or stale
evidence cannot leak a partial set of findings. Missing native evidence does
not activate a compiler-less approximation. Explicit `--no-semantic` disables
the check.

## Parsed receipts and older producers

The .106 fixed producer lacked direct literal ownership for macro operands
and could omit a whole expanded rounding call. Its physical-only compatibility
path is retained. In .107, newer compiler receipts and the shared expression
query layer distinguish actual numeric atoms from named/folded constants.
Grouping, macro-provided literals and macro-generated calls are now supported
when the producer supplies those facts. Diagnostics use verified physical
operators or real invocation-name anchors; expansion bytes are not editable.
Replacement text is not parsed by the linter. Incomplete canonical literal
text cannot prove written precision and remains excluded. The upstream mapping
stays partial rather than treating this infrastructure as completed coverage.
See [shared expression infrastructure](SEMANTIC-EXPRESSION-INFRASTRUCTURE.md).

Ruff's similarly named
[unnecessary-round implementation](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/ruff/rules/unnecessary_round.rs)
checks integer-typed inputs, including suitable inferred bindings. It is a
different proposition and is not counted as implemented by this floating
literal rule.

## Validation

`test_unused_rounding.ps1` contains independent native frontend checks and
exact marked lint sites, including renamed fixtures, all four dialects,
Windows/Linux targets, encoded sources, physical line maps, suppressions,
included occurrences and damaged transports. Fixture bodies are not executed.
Linux evidence is compiler/frontend coverage, not a native Linux linter run.
The .106 qualification receipt records the completed tests and pinned bytes.
It distinguishes the nineteen-suite baseline from the seven-suite final-image
retest after the native subtype-field correction. Twelve unaffected baseline
suites are reused, not reported as a fresh final-image nineteen-suite run.

The first test run exposed an invalid QB fixture initializer. A separate
assignment repairs that fixture; it is not evidence of a compiler defect.
Damaged-evidence tests also exposed a valid numeric prefix accepted from a
shortened byte range. The reader now cross-checks the decoded end coordinate,
and absent values or types cause atomic operational refusal.
Shared compiler and linter installations remain owned by another task.

<!-- end of UNUSED-ROUNDING-CHECKS.md -->
