<!--
    Project: fb-linter source comment policies
    File: REM-COMMENT-CHECKS.md
    Purpose: Explain the explicitly selected native REM-comment preference.
    Responsibilities: Upstream adaptation, lexer boundaries and compatibility limits.
    This file intentionally does NOT call REM obsolete or prescribe a rewrite.
-->
# REM comment marker preference

`FBL-DOC-REM-001` is selected explicitly, either by its rule ID, its prefix or
the documentation category. Strict and style defaults do not enable it.

```text
fb_linter.exe --select FBL-DOC-REM-001 --honor-suppressions source.bas
```

The useful counterpart of Rubberduck's
[ObsoleteCommentSyntax inspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ObsoleteCommentSyntaxInspection.cs)
is a project convention, not a FreeBASIC syntax defect. REM remains supported.
The warning asks whether apostrophe comments better fit the selected convention.
There is no automatic substitution, including under `--fix` or `--fix-dry-run`.

Actual whole REM markers are checked, regardless of capitalization or following
punctuation. Standalone, inline, inactive, physical macro-body and assembly
comments belong to the supplied-file presentation policy. Strings, typed REM
identifiers and prose inside nested block comments do not become REM markers.
An unused macro's written comment is checked at its definition; generated text
is not independently expanded or guessed. Headers are checked when supplied,
not silently pulled into scope from includes.

The shared source lexer supplies the boundaries. Findings keep physical UTF-16
columns under `#line`, including supplementary characters and all six native
source encodings. Existing narrow suppressions are consumed normally. Marker
preference is independent of `FBL-FMT-013` and `FBL-FMT-014` inline spacing.

Every line is validated before findings are published. NUL bytes, invalid or
ambiguous literal boundaries, unterminated block comments and source/work limits
cause analysis failure rather than a partially trusted result. Direct or
continued OPTION NOKEYWORD changes also make the lexical view unavailable.
`#cmdline` is an indirect-state barrier. Includes are a barrier unless the
compiler confirms modern fb, where legacy keyword removal is not permitted.
Legacy plain literals must have the same closing boundary in escaped and plain
mode; an inactive OPTION ESCAPE is not treated as proof of effective state.
Explicit `!` and `$` prefixes retain their own known mode.
Accepted non-BASE OPTION statements with parser-time macro expansions are also
a keyword-state barrier. A macro supplied in place of a written option mode does
not prove that REM remains a keyword. Without current native receipts, a file
combining macro definitions and OPTION is refused. Compiler facts are loaded
before this source policy; a modern include is not refused for missing facts
that have merely not been read yet.
Modern-fb proof comes directly from accepted Q and every CTX/OPT language record,
not the optional expression-value cache. Comment-only modules have no E values;
selecting only this documentation rule must still retain their configuration.
These limits are explicit refusals, not claims that ordinary REM use is unsafe.

`test_rem_comments.ps1` covers marker boundaries, encodings, native acceptance,
selection and suppression, independent spacing, unchanged defaults/source bytes
and atomic boundary refusals. Qualification records the actual run scope.
FBC is not modified, rebuilt or installed for this policy.

<!-- end of REM-COMMENT-CHECKS.md -->
