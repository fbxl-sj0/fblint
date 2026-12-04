# Repeated built-in unary signs

FBL-NUM-040 is selected explicitly with `--select FBL-NUM-040`. Strict and
other profiles do not enable it by default. It reports nested built-in unary
plus or minus, including spaces, grouping, physical continuations and folded
constants. This is the FreeBASIC counterpart of
[Ruff B002](https://docs.astral.sh/ruff/rules/unary-prefix-increment-decrement/).

```freebasic
Print ++counter
Print -(-counter)
```

These are expressions, not prefix increment or decrement statements. If
mutation is intended, use a separate `counter += 1` or `counter -= 1`
statement. Removing signs is not an automatic fix: native integer promotion,
unsigned negation and possible overflow can affect type and value. Operand
calls still execute, including their side effects.

The check uses EX source operand edges and E operator classification. It
unwraps compiler-owned grouping, not textual parentheses. Overloaded unary
operators return CALL nodes and are excluded. Folded built-in negation may
instead have a constant E with no operator kind; the native EX unary edge
and constant result retain the necessary distinction. No AST opcode or
punctuation-only shortcut supplies ownership. When a macro operand prevents
an inner EX edge, the inner E operation or its native O dispatch receipt can
still prove the operator. Logical O coordinates are matched to the actual
inner E opening token; conflicting include-context receipts are rejected.
Logical unary O receipts remain usable after `#line`; only the separate
mapped LOC supplies the physical reporting position. Their legacy physical
flag is not treated as a negative observation about native dispatch.

Each operator site comes from mapped LOC coordinates. FILE length and digest
are rechecked, and the actual one-scalar sign bytes must match the declared
source encoding. Columns are physical UTF-16 positions, including when
`#line` remaps logical coordinates. Included project sources use their own
suppressions; repeated contexts do not duplicate the same physical finding.
External SDK includes are excluded. All six supported source encodings are
handled without depending on the host code page.

An available MR operator origin projects a generated outer sign to its normal
macro invocation. The invocation name is validated against the verified
physical bytes. This is a reporting anchor, not an editable generated token.

The pass has a shared 16-million-step work budget, at most 4096 verified files,
64 MiB of aggregate source input, and 250,000 staged findings. Publication is
deferred until the complete pass succeeds and its deduplication budget is
checked. Compiler failures do not publish partial findings. `--no-semantic`
disables this rule without falling back to a local expression parser. Source
bytes are unchanged by normal, fix and fix-dry-run modes.

## Remaining native transport gap

The pinned producer emits no E/EX unary operand graph for the wholly generated
pair on line 10 of `tools/unary-sign-gaps.bas`. The same native control's
mixed generated/physical pair and physical signs with expanded operands on
lines 11 through 13 are detected using retained E/O/MR observations. Its
compiler acceptance and accepted linter model do not constitute successful
coverage of line 10. Definition scanning, macro-name matching and
preprocessed-token guessing are not substitutes for typed native unary
ownership. B002 remains partial in the upstream inventory.

The compiler task owns closing this gap. See COMPILER-HANDOFF-088.md for the
additive facts requested; this linter batch does not modify or rebuild FBC.

<!-- end of UNARY-SIGN-CHECKS.md -->
