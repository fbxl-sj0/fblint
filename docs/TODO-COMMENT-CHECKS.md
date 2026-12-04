<!--
    Project: fb-linter comment policies
    File: TODO-COMMENT-CHECKS.md
    Purpose: Define independently selected maintenance-comment conventions.
    Responsibilities: Native syntax, reporting, exclusions and upstream scope.
    This file intentionally does NOT define program correctness or autofixes.
-->
# TODO comment policies

These eight conventions are enabled only by explicit rule, family or category
selection. None is imposed by the default, strict, portable or style profile.
They share real comment boundaries, not one predicate standing in for eight
independent propositions.

| Rule | Convention | Upstream |
| --- | --- | --- |
| FBL-DOC-TODO-001 | Author attribution syntax is present. | Ruff TD002 |
| FBL-DOC-TODO-002 | A colon immediately follows the tag or attribution. | Ruff TD004 |
| FBL-DOC-TODO-003 | The TODO tag is uppercase. | Ruff TD006 |
| FBL-DOC-TODO-004 | Whitespace follows a nonterminal colon. | Ruff TD007 |
| FBL-DOC-TODO-005 | FIXME/XXX are replaced by the canonical TODO convention. | Ruff TD001 |
| FBL-DOC-TODO-006 | A non-whitespace description follows the tag/attribution. | Ruff TD005 |
| FBL-DOC-TODO-007 | A same-line or following adjacent comment supplies an issue link. | Ruff TD003 |
| FBL-DOC-TODO-008 | TODO attribution has a nonblank closed owner or `: owner - details` form. | clang-tidy google-readability-todo |

For example, select FBL-DOC-TODO-003 to check capitalization without requiring
an author or a colon. Select FBL-DOC-TODO to enable the complete family. Normal
ignore lists, line and next-line suppression, and configuration selectors
remain available. Existing FBL006/FBL011 tracking and actionable-description
policies are unchanged; these new rules do not borrow those IDs or predicates.

## Comment and marker boundaries

The shared source lexer identifies apostrophe, REM and nested block comments,
preserving physical positions. Ordinary, escaped and raw string literals are
not comments. Native REM: is recognized, and punctuation or an unmatched
quote after the REM keyword remains comment text, not a source literal.
Each physical block-comment fragment can carry a task marker.
The first word of a comment, or of an explicit # fragment, can be TODO, FIXME
or XXX, ignoring case. HACK is excluded, matching the upstream family. Prose
that merely mentions TODO and words such as TODO2 are quiet. ASCII marker
names are separate from adjacent non-ASCII words, not prefixes inside them.

Source comments in inactive branches are still source-maintenance text. This
is deliberately a lexical policy, not a claim about accepted runtime code.
Each source file supplied to the linter is checked; textual includes are not
silently expanded into a project-wide comment audit. No fixture names, type
names or compiler-private AST codes participate.

## Attribution and whitespace

Both TODO(author): and TODO @author: are recognized. Attribution checks its
written syntax, not account existence or ownership. As in the upstream
parser, parenthesized attribution is present even if empty; an unfinished
parenthesis instead lacks the subsequent colon and description. A bare
@author at end of line lacks the separator required by the upstream syntax.
Whitespace between the tag and author is permitted. Whitespace between a
parenthesized/terminated author and the colon is not an immediate colon.

FBL-DOC-TODO-008 adds the native Google-style owner form separately from the
Ruff-style author-presence check. It accepts a nonblank, closed parenthesized
owner or a colon followed by an owner, a whitespace-separated dash, and details.
The first whitespace-separated dash ends the owner, so a hyphen inside a
name does not create attribution. This checks written syntax only; it does not
verify that a person or issue exists. FBL-DOC-TODO-006 separately checks for a
non-whitespace description, and FIXME/XXX/HACK do not receive this TODO-only
owner requirement.

Unicode White_Space is recognized in comment text. The description policy
also rejects whitespace-only text, rather than considering trailing blanks
an issue description. A colon at end of line belongs to the description
policy, not the spacing policy. Capitalization applies to TODO, while the
canonical-tag policy separately applies to FIXME and XXX.

## Source safety

UTF-8 with/without BOM and BOM-declared UTF-16/32 in either byte order retain
physical line and UTF-16 column locations. A cursor advances once per line,
including lines containing many inline block fragments. Unmarked legacy
bytes retain one column per undecodable byte. Root reporting uses ordinary
suppression-consumption accounting.

All source boundaries are checked before publication. Invalid wide encoding,
embedded source NUL, unterminated/ambiguous literals, unterminated blocks or
an unsupported legacy OPTION NOKEYWORD change fail selected analysis rather
than fabricate comment boundaries. The existing source-view limits are
64 MiB and 250,000 lines. OPTION ESCAPE follows the shared lexer; complete
modern compiler evidence can establish the no-escape grammar. This family
does not require a sidecar and does not rewrite comments, names or code.

## Issue-link association

FBL-DOC-TODO-007 is independent of attribution, description and capitalization.
After the task tag, a lowercase http:// or https:// prefix, or # immediately
followed by a Unicode decimal digit, provides an inline syntax receipt. The
rule does not contact a server or assert that a tracker, URL or person exists.
A bare inline 003 or ABC-003 is not the documented inline link form.

Following comments can supply a URL at the start of their body, an entire
numeric code, or an uppercase ASCII tracker prefix with an optional hyphen
and a numeric suffix, such as ABC003 or ABC-003. Leading Unicode whitespace
is allowed. Numeric/tracker bodies must otherwise occupy the whole comment;
prose and trailing whitespace do not match that upstream form. A leading #
on a following native comment body is not the own-comment numeric form.
Decimal digits follow Unicode 17.0 General_Category=Nd, not superscripts,
Roman numerals or every character with a numeric value.

Only physical whitespace between comments preserves the association. Blank
lines and ordinary explanatory comments are allowed. Code, string literals,
preprocessor directives and inline punctuation terminate it. A later task
marker, including the otherwise excluded HACK marker, owns its own link and
cannot satisfy an earlier task. Links preceding a task do not satisfy it.

Each physical native block fragment follows the existing comment convention;
apostrophe, REM, adjacent inline blocks and multiline/nested block text use
the same stream. This is the explicit FreeBASIC adaptation of Python comment
ranges. One pending task location is sufficient, so a long continuation or
many inline tasks has linear work and bounded association state. Deferred
publication still uses the original task line's suppression, not the line
where the association ended. Complete boundary preflight remains atomic.

## Sources and tests

The native policy follows the primary [Ruff author](https://docs.astral.sh/ruff/rules/missing-todo-author/),
[colon](https://docs.astral.sh/ruff/rules/missing-todo-colon/),
[capitalization](https://docs.astral.sh/ruff/rules/invalid-todo-capitalization/)
and [spacing](https://docs.astral.sh/ruff/rules/missing-space-after-todo-colon/)
contracts. The [upstream implementation](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/flake8_todos/rules/todos.rs)
separates canonical tags and descriptions from those four checks. Native
comment syntax, non-whitespace descriptions and unavailable-boundary handling
are explicit adaptations, not Python grammar claims. The separate
[issue-link contract](https://docs.astral.sh/ruff/rules/missing-todo-link/)
and upstream regex/adjacency implementation define FBL-DOC-TODO-007.
Decimal ranges come from the versioned
[Unicode 17.0 category data](https://www.unicode.org/Public/17.0.0/ucd/extracted/DerivedGeneralCategory.txt).

test_todo_comments.ps1 supplies 41 cases: independent selections, default
profile controls, suppression consumption, unchanged autofix/dry-run bytes,
six encodings, actual Unicode columns, dense inline fragments, malformed
boundaries and native compiler acceptance. Full regression qualification is
recorded separately; this document does not imply a fresh full aggregate run.
test_todo_links.ps1 adds exact forward-association cases, native acceptance,
six encodings, Unicode digits/columns, thousands of directives/continuations,
deferred suppression consumption and unknown-boundary failure.

The broader checks exposed a pre-existing GAS64 array-descriptor forwarding
defect: a fixed local array loses its dimensions after two procedure calls.
The small case_descriptor_probe_078.bas reproduces it with both the installed
.077 compiler and its .076 predecessor, while GCC passes. This batch uses a
GCC linter build with runtime checking. It does not claim a compiler fix;
case-descriptor-proof-078.json records the three native controls.

<!-- end of TODO-COMMENT-CHECKS.md -->
