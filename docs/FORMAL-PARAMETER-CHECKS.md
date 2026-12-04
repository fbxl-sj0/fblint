<!--
    Project: fb-linter declaration presentation policies
    File: FORMAL-PARAMETER-CHECKS.md
    Purpose: Describe compiler-backed advice for individual continued formals.
    Responsibilities: Selection, source ownership, exclusions and compatibility.
    This file intentionally does NOT prescribe signature rewrites or a new parser.
-->
# Individual formal parameter spans

`FBL-STYLE-011` reports one written formal parameter spanning physical source
lines. The style profile or explicit selection enables it; portable and strict
profiles do not enable it implicitly. A list containing several complete,
one-line parameters stays quiet.

```freebasic
Declare Sub ProcessValue( _
    ByVal value As Integer, _
    ByVal scale _
        As Integer)
```

Only `scale` meets this policy. The diagnostic starts at its mode token, not
at the containing procedure or the bound name. This is readability advice,
not a claim that the declaration is invalid. No automatic rewrite is offered.

```powershell
C:\fblint\fb_linter.exe --no-config --require-semantic --select FBL-STYLE-011 program.bas
```

## Compiler receipts

The parameter parser brackets each successful formal parse. Full schema-27
models advertise `CAP <module> formal-parameter-spans available` and emit
`K symbol <parameter> formal-span-kind physical|generated`. A physical formal
has `LOC declaration <occurrence> formal ...`, separate from its existing
declaration-name `range` observation. Name ranges remain unchanged.

The extent includes mode, name, type, array descriptor and default expression.
Nested callback signatures and commas inside defaults are owned by compiler
grammar, not comma splitting in the linter. Unnamed prototypes and variadic
formals have explicit nameless occurrences. An implicit method receiver has
no invented written span.

Anonymous callback signatures can intern a parameter into a canonical type
parameter. The written declaration still belongs to the original parameter
symbol. Validation uses that symbol's parameter class and exact occurrence,
not a canonical type's different name or a guessed ordinal.

Macro-generated or partially expanded formals carry `generated`, not an
editable full extent. Where a physical declaration occurrence exists, its
`formal-generated` location is only the first-token observation. The policy
deliberately excludes these formals. It does not convert a physical name into
proof that a generated type or default had a physical range.

## Source and failure boundaries

Accepted spans must match the declaration's original source occurrence and
contain its unchanged name/first-token observation. Physical coordinates must
be mapped. The actual source file, not a logical `#Line` filename, must still
match its recorded byte length and digest. UTF-16 columns are retained for all
six supported source encodings, including non-BMP text.

The consumer bounds input at 4,096 distinct files, 64 MiB of verified bytes and
one million work units per root. It collects findings before publication. A
missing capability, stale file, malformed ownership or exhausted budget cannot
publish a partly analysed set as a successful result. Explicit selection or
required semantic analysis reports unavailable required facts as operational
failure. Compiler-less analysis stays quiet.

The extension uses the existing extensible `CAP`, `K` and `LOC` records and
does not change schema 27. Older consumers continue reading their existing
name locations. Older producers remain accepted for existing policies; they
cannot satisfy explicit selection of this new policy.

## Upstream scope and verification

The useful FreeBASIC analogue follows Rubberduck's
[MultilineParameter inspection](https://raw.githubusercontent.com/rubberduck-vba/Rubberduck/next/Rubberduck.CodeAnalysis/Inspections/Concrete/MultilineParameterInspection.cs),
which compares one argument's start and end lines rather than the whole list.
FreeBASIC-specific modes, descriptors, defaults, callbacks and variadics are
included when their written extent is proved.

`test_formal_parameter_spans.ps1` covers exact root/header sites, six encodings,
Windows/Linux models, all four dialects, renamed declarations, physical `#Line`
mapping, suppression, default-profile exclusions and damaged transports. It
also executes a native Windows fixture. Linux checks are frontend model
coverage, not native Linux execution.

The compiler contract tests independently verify names, complete extents,
callback interning, unnamed/variadic parameters, macro exclusions, implicit
receivers and forged ownership across supported backend/target combinations.
The export-disabled compatibility fixture emits byte-identical C with the old
and new compiler when using the same output path. No ABI or language change is
intended by these additional observations.

<!-- end of FORMAL-PARAMETER-CHECKS.md -->
