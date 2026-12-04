<!--
    Project: fb-linter
    File: INLINE-COMMENT-CHECKS.md
    Purpose: Document independent native inline-comment spacing policies.
    Responsibilities: Source boundaries, selected rules, encodings and exclusions.
    This file intentionally does NOT prescribe comment prose or rewrite source.
-->
# Inline-comment spacing

FBL-FMT-013 checks for at least two horizontal whitespace characters between
code and an inline apostrophe or REM comment. FBL-FMT-014 checks for one ASCII
space before nonempty inline comment text. They are separate, explicitly
selected formatting policies. Neither changes the strict or style defaults.

```text
fb_linter --select FBL-FMT-013,FBL-FMT-014 program.bas
```

Two tabs count as two separating characters, not as their expanded display
width. Empty comment bodies do not need a following space. Repeated apostrophes
are native documentation markers: `'' text` is accepted, while `''text` is not.
Standalone comments and block-comment contents are outside these rules. They
do not acquire Python's hash-prefix or block-comment conventions.

The shared source lexer distinguishes strings, escaped strings, nested block
comments, whole REM keywords and typed REM identifiers. The preceding code
must remain visible after comment masking; a block comment followed by another
comment is not an inline code comment. Findings point to the physical marker
using UTF-16 columns, including supplementary Unicode before it and physical
lines remapped by #LINE. Decoding follows the file's declared native encoding,
not an assumption that every legacy byte file is UTF-8.

The native inline-assembly parser stops at the same apostrophe and REM comment
tokens. These physical presentation policies also check assembly comments,
inactive source and literal macro definitions. They do not guess whether an
ASM token opens a live scope or expand macro output a second time. A compiler
model is not required for these two source-only policies.

Every source line is validated before this rule family publishes any findings.
The source view shares the 64 MiB and 250,000-line consumer limits; the two
linear scans have a 128 MiB work bound. Embedded NUL, malformed declared Unicode
or unavailable boundaries cause analysis failure, not a partial spacing report.
These are resource limits, not language limits.

Each rule can be independently selected, ignored or suppressed at its real
physical site. Fix and dry-run do not change comment bytes. Existing global
wide-source fix limitations still apply.

The meaningful policy was checked against Ruff's primary
[E261 documentation](https://docs.astral.sh/ruff/rules/too-few-spaces-before-inline-comment/),
[E262 documentation](https://docs.astral.sh/ruff/rules/no-space-after-inline-comment/)
and [implementation](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pycodestyle/rules/logical_lines/whitespace_before_comment.rs).
FreeBASIC token and assembly boundaries follow its own lexer and parser.

<!-- end of INLINE-COMMENT-CHECKS.md -->
