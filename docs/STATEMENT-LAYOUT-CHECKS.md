# Native statement layout

Ruleset `2026.10.087` replaces the ASCII colon/inline-If approximation for
`FBL-STYLE-004`. It remains enabled by explicit selection or the style profile.
The strict default does not change. There is no automatic statement rewrite.

The meaningful upstream counterparts are [Pylint C0321](https://pylint.readthedocs.io/en/latest/user_guide/messages/convention/multiple-statements.html)
and [Ruff E701](https://docs.astral.sh/ruff/rules/multiple-statements-on-one-line-colon/).
Both inventory entries remain **partial**. Native evidence improves coverage;
it does not remove the four gaps below.

## Ownership and physical sites

The consumer uses accepted schema-27 `ST`, `STE`, `LOC`, `MR`, `MI` and `MA`
records. Parser routes distinguish labels from actual bare procedure calls.
Native opening tokens and consumed-ending boundaries identify written units
on a physical line, including the end of a continued statement. Parent and
child statements sharing an ending token are resolved through native ancestry.
No lowered AST node is counted as a separate written statement.

Labels, enum declarators and assembly instructions are excluded. Their
declarations and block-closing boundaries can still share a line with a real
FreeBASIC statement. Bitfield colons and commas between declarators are not
statement separators merely because they look like punctuation.

An invocation producing several native dispatches is one written macro unit.
Normal expansion ancestry reaches its physical name; compiler-owned argument
fragments retain continued argument lines. A macro operand belongs to its
enclosing statement, not to a second statement. Unused macro bodies and
inactive source are not scanned for statement-like text.

The reader verifies every opened file's bytes and revision digest before
analysis. It projects original byte offsets and native UTF-16 coordinates
through all six supported encodings, without subtracting host-dependent
nominal token widths. `#line` does not change reported physical paths or lines.
Repeated include contexts are analyzed independently and deduplicated by
physical file and line. Included-source suppressions use the real header.

All interval, endpoint and macro indexes belong to this pass. It does not
borrow the schema reader's single-alias slots or change other metric scratch.
Work, source bytes, source lines, intervals and findings are bounded. Findings
are staged until every source context passes validation. Missing accepted
native facts are an analysis failure for explicit selection or the semantic CI
gate. Implicit style review without an accepted compiler model skips this
semantic-only check, preserving optional compiler behavior. Explicit `--no-semantic` disables this
rule instead of falling back to the retired approximation.

## Remaining gaps

`tools/multiple_statement_gaps.bas` compiles natively but currently has four
missed physical layout sites. These are not successful diagnostic tests.

1. A continued compound header puts its final `Then` and body on the same line.
   Opening/ending boundaries alone do not describe the header fragment there.
2. A statement starts with a generated macro token and ends physically on a
   later line, followed by another statement. Its whole-statement `LOC` is
   absent, and the name anchor does not cover its physical ending.
3. A macro-opened type declaration has `End Type` and a following statement on
   one line. The ending token is physical but has no independent `LOC`.
4. A continued macro argument ends before a closing parenthesis on a separate
   line, followed by another statement. The argument `LOC` is not a complete
   invocation range.

The compiler task can close these transport gaps with independent physical
`LOC` receipts for statement ending tokens, compound headers and complete
normal macro invocations. Opening-token receipts must not be promoted into
guessed whole-statement spans. No compiler edit, build or installation belongs
to this batch. See `COMPILER-HANDOFF-087.md` for the evidence and proposed roles.

## Verification

`test_statement_layout.ps1` checks exact sites, native encoding frontends,
continuations, inline branches, labels/calls, bitfields, enum members, block
endings, macro grouping, malformed inactive text, repeated includes,
suppressions, profiles, explicit semantic disabling and unchanged fix bytes.
It also checks the existing legacy `Option Escape` fixture.

The four unresolved probes stay separate from passing-case totals and do not
decrease the audit backlog. Release qualification records the actual tested
image and affected suites; it does not imply a fresh full aggregate run or an
installation over the concurrently edited `C:\fblint` tree.

<!-- end of STATEMENT-LAYOUT-CHECKS.md -->
