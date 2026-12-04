<!--
Project: fb-linter
File: EMPTY-COMMENTS.md
Purpose: Explain independently selected compiler-backed empty-comment policies.
Responsibilities: Activation, accepted evidence, group exceptions and limits.
This file intentionally does NOT authorize automatic comment deletion.
-->

# Empty line comments

Both policies require explicit selection. Normal strict, portable and style
profiles preserve engineering separators.

`FBL-DOC-EMPTY-001` implements Pylint's all-empty-comment convention.
`FBL-DOC-EMPTY-002` implements Ruff's convention: aligned, contiguous own-line
comment groups containing text retain their empty separators. Inline comments,
isolated empty comments and entirely empty groups still warn. Column changes,
intervening source lines and different include occurrences split groups.

Select either ID with `--select`. Ordinary source-local suppression applies;
an empty comment itself cannot carry a suppression without becoming nonempty,
so use `disable-next-line` on the preceding comment for an inline empty marker.

The compiler observes actual accepted apostrophe and REM markers, including
preprocessing directives and definitions. The reader checks capability 100,
unique observation identities, configuration/module/source relationships,
physical marker width and a final per-module observation count. Even a quiet
model requires a fresh source revision. The rule verifies the original marker
bytes and examines decoded presentation whitespace, using the shared scalar
reader rather than reconstructing escape or keyword state from text.

Removed REM keywords, typed QB REM identifiers, quoted markers and nested
block-comment contents are not mistaken for accepted line comments. Unparsed
inactive text and synthetic macro replacement characters have no accepted
physical marker and are excluded. Included files retain their own coordinates;
repeated observations are deduplicated. Logical `#Line` names do not replace
physical source paths.

No fix is offered. Deleting a FreeBASIC comment can affect continuation,
preprocessing and legacy metacommands. The optional policy reports advice,
including when `--fix` is present, without changing source bytes.

The additive compiler export requires the matching updated schema-27 consumer.
Older producers remain accepted for other rules; these policies refuse missing
capability rather than guessing. The installed compiler and linter have not
been replaced by the audit candidates.

Two neighboring limitations are recorded separately: the preserved compiler
already refuses a QB REM% assignment with `invalid source assignment input
context`, while export-off compilation succeeds; the optional semantic CLI
suite expects an older unresolved-name message. Neither is a successful gate
or evidence that the new comment policies support source-only fallback.

Reference implementations reviewed:

- [Pylint empty-comment](https://github.com/pylint-dev/pylint/blob/86808dc60f5a2e4aeb44bc215af99be0de0d9a3e/pylint/extensions/empty_comment.py).
- [Ruff empty-comment](https://github.com/astral-sh/ruff/blob/874539b0b411239b07743a6bac2092e283227f02/crates/ruff_linter/src/rules/pylint/rules/empty_comment.rs) and its [comment group reader](https://github.com/astral-sh/ruff/blob/874539b0b411239b07743a6bac2092e283227f02/crates/ruff_python_trivia/src/comment_ranges.rs).

<!-- end of EMPTY-COMMENTS.md -->
