<!-- Project: fb-linter; File: EMPTY-OUTPUT-CHECKS.md -->

# Empty text in newline-only output

FBL-IO-019 uses the accepted compiler model to review redundant empty constant
text in PRINT, ?, file PRINT and legacy LPRINT. It replaces the old ASCII-line
pattern. Compiler-less and explicitly disabled semantic runs do not substitute
a source spelling for native evidence.

```freebasic
Print ""                  ' Review: ordinary newline-only output.
Print #stream, ""         ' Review: preserve the stream expression.
Print ""; ""              ' Review: both literals are empty; one final newline.
Print WStr("")            ' Review: retain any required wide-output behavior.
Print "";                 ' No finding: newline is suppressed.
Print "",                 ' No finding: output-zone padding is meaningful.
Print Tab(1); ""          ' No finding: positioning is meaningful.
Print Using "&"; ""       ' No finding: a formatting operation is involved.
Write ""                  ' No finding: WRITE quotes text.
Print mutable_value       ' No finding: no value-flow proof of emptiness.
Print String(0, 65)        ' No finding: this is a runtime call, not a literal.
```

Resolved runtime identities and canonical parameter symbols prove the actual
output family, value and mask. The ARG list is not interpreted as source order.
All direct output in a statement must contain only empty text and exactly one
final newline. Unknown, nonempty, numeric, padded and formatted output blocks
the statement. Already-bare PRINT is not a redundant text argument.

QB sets the numeric append-space flag on string PRINT too. The narrow/wide
string and void runtime paths ignore that flag. Native QB masks 16 and 17
therefore mean suppressed newline and newline respectively for these families.
Numeric output is still excluded, and the extra flag is not accepted under an
unrelated dialect. QB wide intrinsics use their extended `__WStr` spelling.

FBC allocates immutable byte and wide literal pools with shared, literal and
constant attributes. Storage includes one terminating code unit. Exactly one
unit proves empty text without reading a generated name or treating a mutable
initializer as a constant. The wide unit size comes from that model module,
not Windows host assumptions. The compiler descriptor wrapper must also retain
the same literal and a zero payload length. This covers empty escaped/raw
literals, folded concatenation, named constants and macros with no E/C value
receipt. Escaped NUL and ordinary fixed/dynamic/UString variables are not this
literal contract.

The review site is the parser-owned statement opening or the physical outer
macro invocation. Includes, conditional and compound statements, continued
statements, physical #line remapping, six supported encodings and decoded site
suppressions use the existing native source-provenance machinery. Findings
are staged until all relevant contracts, file hashes and sites pass. An
explicitly selected check refuses unavailable or incomplete evidence; an
optional default profile preserves established unavailable-compiler behavior.

There is no automatic edit. Native `Print #handle,` preserves newline syntax,
but removing stream evaluation would not. Wide output uses distinct runtime
hooks, and printer output initializes its own device path. These relationships
must be preserved when making a manual simplification.

This adapts Clippy's [println_empty_string and writeln_empty_string consumer](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/write/empty_string.rs)
to actual FreeBASIC output. It corrects the previous file-output applicability
exclusion. Rust `writeln!` is not FreeBASIC WRITE. This batch does not modify or
rebuild FBC, execute output bodies, or install shared tools. Qualification is
recorded separately in UPSTREAM-AUDIT-100-QUALIFICATION.json when complete.

<!-- end of EMPTY-OUTPUT-CHECKS.md -->
