<!--
    Project: fb-linter
    File: KEYWORD-CONTINUATION-CHECKS.md
    Purpose: Describe the selected compiler-owned compound keyword policy.
    Responsibilities: Native scope, physical ownership and validation boundaries.
    This file intentionally does NOT prescribe a dialect change or automatic repair.
-->

# Compound keyword continuations

FBL-FMT-015 is an explicitly selected formatting preference. Keep the parts of
a compound keyword on one physical line. A continuation here is legal FreeBASIC
syntax, not a correctness defect. Strict and style defaults are unchanged.

```freebasic
Sub Work()
End _
    Sub
```

The warning belongs to the underscore after END. No automatic edit is offered:
the compiler discards everything after a continuation marker, which may include
comments, suppression directives or arbitrary text.

## Accepted native forms

The rule checks END with IF, WHILE, SELECT, SUB, FUNCTION, PROPERTY, OPERATOR,
CONSTRUCTOR, DESTRUCTOR, SCOPE, WITH, NAMESPACE or EXTERN. TYPE, UNION and ENUM
closers and explicit END IF inside a single-line IF use the accepted enclosing
construct ending rather than a fabricated standalone END statement. EXIT supports the actual procedure, loop and SELECT
targets; CONTINUE supports FOR, DO and WHILE. SELECT CASE is checked at its
accepted opening. Continuing a later operand is not the same policy.

Legacy OPTION supports the compiler's BYVAL, DYNAMIC, STATIC, GOSUB, EXPLICIT,
PRIVATE, ESCAPE, BASE, NOKEYWORD and NOGOSUB modes. ON ERROR and ON LOCAL ERROR
require a statement-owned runtime call to the compiler-selected
fb_ErrorSetHandler ABI. This is deliberately independent of merely seeing ON or
ERROR. After OPTION NOKEYWORD ERROR, a variable named Error can be a computed
ON branch and does not prove an error-handler declaration.

The useful counterpart comes from Rubberduck's pinned
[LineContinuationBetweenKeywords inspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ThunderCode/LineContinuationBetweenKeywordsInspection.cs).
FreeBASIC does not acquire VBA PROPERTY GET/LET/SET, OPTION COMPARE or OPTION
PRIVATE MODULE syntax from that reference. The native subset above includes
FreeBASIC's additional END/EXIT forms and CONTINUE and SELECT CASE prefixes.

## Evidence and limits

Accepted schema-27 ST/STE, BLK/BEND, committed OPTION receipts, selected runtime
targets and OWN relationships determine the syntax. Current FILE digests are
verified before any advice is published. The physical gap reader handles nested
block comments and the lexer's discarded continuation tails, including repeated
underscores and quotes. An underscore inside a block comment is not a marker.
Physical UTF-16 reporting columns and raw encoded byte positions are distinct.

Only directly written keyword parts with mapped native source ownership are
in scope. Macro replacement syntax, inactive code and uninvoked macro bodies
are not reparsed. A native macro-attempt name cannot become a written keyword
part merely because its spelling happens to match one. Generated or unmapped
parts are excluded rather than assigned invented invocation coordinates.
This is not an exhaustive policy for every possible line continuation or
multiword intrinsic. END ASM, audio commands and split operands are outside
this rule's compound subset.

The pass validates all retained source encodings and rejects NUL, malformed
declared scalars, source limits and work limits before atomic publication.
The shared limit is 64 MiB of fresh source in at most 4,096 physical files;
scalar/gap work has a 256 MiB-unit budget. Statement, macro and finding counts
are bounded. Model failure or unavailable compiler ownership is an analysis
failure for explicit selection, not a clean result. --no-semantic deliberately
does not guess. Actual root and included-source suppressions are consumed at
the physical marker site, and --fix/--fix-dry-run leave source bytes unchanged.

Every accepted OPTION must own exactly one known native parser receipt in its
module and context. Missing capability declarations, missing receipts, unknown
keyword identities and duplicate or foreign receipts fail the selected pass.
The isolated transport tests select only FBL-FMT-015 so another OPTION rule
cannot hide a fail-open result in this consumer.

The native controls and their hashes are in keyword-continuation-proof-093.csv.
test_keyword_continuations.ps1 owns the exact-site and boundary suite. The
current qualification receipt, once written, records its real terminal result;
this document alone does not qualify an image or claim native Linux execution.

<!-- end of KEYWORD-CONTINUATION-CHECKS.md -->
