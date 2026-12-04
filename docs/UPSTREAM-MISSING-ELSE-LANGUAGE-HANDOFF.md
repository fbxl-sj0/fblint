<!-- Project: fb-linter upstream audit
File: UPSTREAM-MISSING-ELSE-LANGUAGE-HANDOFF.md
Purpose: Record the native applicability review of possible_missing_else.
Responsibilities: Original predicate, paired grammar controls and owner action.
This file intentionally does NOT insert ELSE or claim an inventory transition.
-->

# Missing ELSE formatting language review, 2026-10-15

Ready for owner review: classify Clippy possible_missing_else as not applicable.
The original whitespace-only sibling-expression shape is not legal FreeBASIC.
No additional diagnostic, compiler fact, linter build or installed-tool change
is required. Current inventory is 597 open; this proposed disposition is not
counted closed. The length-API implementation remains a separate handoff.

## Original rule and language distinction

The [original Clippy implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/formatting.rs)
checks neighboring expression statements whose first expression is IF and whose
second is IF or a block. The source gap must contain only whitespace and no
newline. Explicit separators and comments therefore do not match. The rule
does not require proof that the program has a logical mistake.

FreeBASIC requires a colon between same-line independent statements, including
a closed IF followed by another IF or an explicit SCOPE. Removing just that
colon is rejected with error 3, Expected End-of-Line. A newline is also an
explicit statement boundary and falls outside the original formatting matcher.
The tested legal colon form contains a non-whitespace separator, exactly the
kind of gap the original rule excludes. Extending the warning to colon-separated
FB statements would create a different policy rather than implement this one.

Current parser-statement.bas documents and implements the statement list as
colon-separated statements. Its cStmtSeparator accepts colon, EOL or EOF, not
arbitrary whitespace. parser-compound-if.bas handles both END IF and ENDIF
terminators; the statement-separator contract is not a scan for closing words.

## Native acceptance

MISSING-ELSE-LANGUAGE-REVIEW02.json, SHA-256
D40D82CE0CE135064DD0FEF23D8F78BA0DA4DEA8FDE2871B9D91E619C663E0D1,
passes with zero pinned-input drift:

- Eight independently accepted models: Linux and Win64 in FB, QB, deprecated
  and FBLite. Native BLK/BEND ownership proves that the two block IFs are
  siblings and that the closing/opening boundary is on one physical line.
  The exact physical gap is recorded as a colon with surrounding spaces.
- Ten paired grammar controls. Block-IF and single-line-IF boundaries are
  tested in all four dialects; explicit SCOPE boundaries in FB and deprecated.
  Each positive compiles; removing only the boundary colon fails. Unsupported
  SCOPE syntax in QB/FBLite is not used as evidence for the separator finding.
- Four actual native Windows executions, each checking all four combinations
  of the two conditions. Both branches independently contribute to the result,
  including when both conditions are true. Each prints EXPLICIT_COLON_BRANCHES_OK.
- The one authored BASIC fixture passes installed strict static lint with zero
  errors, warnings and informational findings.

Receipt 01 retains a harness correction: native BLK uses the same IF kind for
block and single-line forms. The final ownership assertion selects the two
multi-line controls using their actual BEND lines, not a guessed kind name.
No failed receipt is presented as qualification. Linux evidence is frontend
and model validation, not native Linux execution.

## Stable authored inputs

Under C:\fblint\build\missing-else-review:

| File | SHA-256 |
| --- | --- |
| qualify-missing-else-language.py | 9AEDC987A8E78FABC8000C7330CD376D94C12EA78D827AE3CC7EB72DC66FD62E |
| test_explicit_branch_separator.bas | 4784CABE5307A96423E32AD917D483FD1F268A42B1B14A9F6D57A4BF69E28CE7 |

The receipt pins producer 17C0FE and the native link compiler. Current read-only
grammar references were also inspected:

| Compiler file | SHA-256 |
| --- | --- |
| parser/statements/parser-compound-if.bas | 995A7FE7B790DE352644206A72B340C64651100D931D1597ECF77679D5B3AE09 |
| parser/statements/parser-statement.bas | EA5DEDB1BC0663B49B201654A5956F99B189EE06B25E56C686EF8646EE939F93 |

No compiler or common reader source changed. Qualification temporary models,
objects and executables are removed automatically. Disposable manual probe
outputs are removed after preserving the native receipt.

## Owner action

Update only this row and its durable generator override to not applicable.
Reuse the existing owner NA fresh/stale/already-reviewed reducer controls.
No catalog ID, dispatcher hook, version bump or installed image is needed.

Suggested rationale: Clippy matches whitespace-only, same-line gaps between
sibling IF/block expressions and excludes explicit separators. FreeBASIC
requires a colon between the corresponding same-line statements; paired native
controls in all four dialects reject removing it. Legal colon-separated IFs
are explicit independent statements, not the original rule's suspicious gap.

<!-- end of UPSTREAM-MISSING-ELSE-LANGUAGE-HANDOFF.md -->
