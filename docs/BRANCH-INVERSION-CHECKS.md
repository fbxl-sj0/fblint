<!--
    Project: fb-linter conditional presentation
    File: BRANCH-INVERSION-CHECKS.md
    Purpose: Explain compiler-owned positive-test If/Else advice.
    Responsibilities: Typed truth, real alternatives, source proofs and tests.
    This file intentionally does NOT promise automatic branch rewrites.
-->
# Positive-test If/Else advice

FBL-BOOL-035 is style or explicit-selection advice. It adapts
[Clippy if_not_else](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/if_not_else.rs)
to actual FreeBASIC conditions. It does not add a strict/portable default warning.

An accepted two-arm If can be clearer with its positive test first. The
suggestion is to remove a proven Boolean Not, or change a built-in `<>` to `=`,
and exchange the two bodies. Both bodies, their local scopes, comments and labels
must remain intact. The condition and its operands still evaluate once in their
original order. This is not a purity claim or an automatic fix.

## Structural and type evidence

Accepted ST/STE and BLK/BEND records establish actual If and Else arms, including
inline and continued forms. The opening header must own the block. ElseIf shares
that block but does not open it, and a three-arm chain is not a two-arm candidate.
Empty Else bodies are still actual alternatives. No indentation or fixture-name
predicate supplies this proof.

EX retains the written operator and operand order before destructive AST lowering.
NT retains each observed operand's type. Built-in Not is eligible only on actual
Boolean or compiler-proved comparison/logical -1/0 truth. Integer Not is bitwise:
`Not 1` is true, so removing it and exchanging the bodies can change behavior.

Built-in inequality on primitive numeric, string and pointer operands is eligible.
Original UDT operands and selected overloaded operations stay quiet, even when
later lowering casts a UDT to an integer. Equality and inequality are complements
for unordered IEEE values too; negated ordered comparisons are handled by removing
Not and swapping bodies, not by incorrectly suggesting an inverse ordered operator.

The conventional right-hand integer-zero test stays quiet. C and NT identify named
and folded zeros; EX preserves which side was actually written when the AST
reorders a constant. Floating zero is not the integer-zero convention.

## Source ownership and bounded publication

Explicit MR receipts exclude generated headers and test operators. A macro in a
result body does not turn a physical condition into generated code. Missing
macro-only operand observations are not replaced with source parsing. Selecting
this policy alone does not request a preprocessing replay that cannot contribute
inversion findings; other policies retain their own replay requirements.

Mapped LOC, SRC and fresh FILE bytes/digests verify the physical If head and exact
operator token, including source after `#line`. A statement range includes the
condition and possibly an inline body: it is not an exact two-character If span.
The checker verifies the prefix and identifier boundary there, while requiring an
exact Not/inequality operator extent. Each token is at most three ASCII code units.
Source decoding preserves UTF-16 editor columns after supplementary characters.

The shared conditional source cache has independent limits of 5,000 files and
16 MiB. Expression ungrouping shares a one-million-lookup limit; branch ownership
and publication share bounded work. Missing required operands, locations or types,
stale files and damaged ownership fail the staged Boolean family before findings
are published. Disabling semantics does not invent a source-only diagnostic.

## Verification

The focused runner passes 40 cases: 23 core and 17 boundaries. Independently
marked root/header sites cover both target models, six encodings, renamed symbols,
continuations, inline forms, physical line remapping and suppression. Counterexamples
cover bitwise Not, masks, overloads, post-UDT casts, right-hand integer zero,
ElseIf, absent alternatives, inactive source and generated tests.

The runtime-checked native oracle proves one Boolean evaluation, comparison/string
equivalence, unordered Double behavior and the integer-Not counterexample. It prints
`branch-inversion-native-pass`. Native linter compilation and Linux x64/Win32
frontend checks have no diagnostics. Linux checks are not native Linux execution.
Neither compiler was changed or rebuilt.

Installed ruleset 2026.10.064 has SHA-256
`C40098BE2A90C7EAD20697DB4A1E7908D18BDFD02AC1F2EFEA817AD8855E4B30`.
All 90 production inputs match it. Installed smoke gives 19/20 sites with/without
suppression. Fifteen affected suites pass across two pinned runs. The initial
wider gate uncovered two missing parameter-class dependencies in standalone
reader fixtures; six readers now share the test declaration. Their successful
repair run and native-source hash pins do not change the production image or
turn the initial failed gate into a passing run. The aggregate contains 62
suites, without a fresh full-rerun claim. Installation details are in
[the release receipt](UPSTREAM-AUDIT-064-INSTALL.json).
A full upstream-audit completion requires separate evidence.

<!-- end of BRANCH-INVERSION-CHECKS.md -->
