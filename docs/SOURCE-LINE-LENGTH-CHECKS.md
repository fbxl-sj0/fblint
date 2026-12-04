# Physical line-length policies

Ruleset 2026.10.085 separates three useful policies. They operate on actual
physical source, not expanded statements or runtime string lengths.

| Rule | Measurement | Configuration | Default scope |
| --- | --- | --- | --- |
| FBL002 | Unicode scalar characters after exemptions and trailing-whitespace removal | `max-line-length`, `ignore-long-lines`, `ignore-pattern-in-long-lines` | Existing application policy, 400 characters |
| FBL-FMT-011 | Display width, including ordinary trailing whitespace | `max-display-line-length`, `line-tab-width` | Explicit selection, width 88 |
| FBL-FMT-012 | Same display width, but only actual comment-only lines | `max-doc-line-length`, `line-tab-width` | Explicit selection; zero disables the documentation budget |

Every finding has its real physical line. Character findings use column one;
display findings use the UTF-16 column at the upstream over-limit range start.
Width itself is not a source coordinate. A final wide character can cross the
budget with that range starting at the end of the line, as in Ruff.

The existing external-binding exclusion remains for default application checks.
Explicit selection owns every supplied source, including an external-looking
binding path. No wrapping or automatic line-length repair is provided. Wide
source fixes remain refused by the existing general repair policy.

## Characters and display columns

FBL002 counts each Unicode scalar once. A tab is one character. Trailing Unicode
White_Space and U+001C through U+001F do not count, following Pylint's `rstrip`.
Recognized native linter pragmas are excluded, but markers in strings or malformed
commands are not. Default URL-only lines accept native apostrophe/REM comments;
ordinary prose ending in a URL is not that whole-line exemption.

The display policies use **unicode-width 0.2.2**, the dependency pinned by Ruff,
with non-CJK `UnicodeWidthChar::width`, not grapheme/string-ligature width. Wide
characters can occupy two columns, combining characters zero, and U+17D8 three.
Controls with no defined width occupy zero. Tabs advance configurable scalar
column stops, independently of the accumulated display width, exactly as Ruff's
`LineWidthBuilder` does. `line-tab-width` accepts 1 through 255; the default is 4.
Width accumulation uses 64-bit values even on a 32-bit target.

Single whitespace-delimited words, terminal URLs whose prefix width fits the
budget, native comment-only SPDX license/copyright declarations, and actual
trailing pragmas have the display exemptions. Preceding prose before an embedded
pragma is retained. Task comments count unless `ignore-overlong-task-comments`
is true. `line-length-task-tags` is a comma-separated, case-sensitive prefix list,
defaulting to `TODO,FIXME,XXX`; CLI `--no-ignore-overlong-task-comments` can restore
measurement after a project setting. These switches do not change FBL002.

FBL-FMT-012 uses the shared native lexer for apostrophe, REM and nested block
comments. A line with actual code, including a trailing comment or a string
value, is not documentation. Comment-only continuation/interior block lines are
documentation. Python docstrings are not invented in FreeBASIC.

## Native regex policy

`ignore-long-lines` is a whole-line exemption **search**, not a full-match
requirement. Its shipped native URL pattern is shown by `--show-settings`;
an empty configuration string disables that exemption.
`ignore-pattern-in-long-lines` removes every non-overlapping match before the
character count. It does not change display budgets. Both use TRE POSIX extended
regexes, with optional leading `(?i)` for case-insensitive matching. This is a
native policy adaptation, not Python regular-expression compatibility.

On Windows, the new regex and task-tag CLI values read the native UTF-16 argv
and convert it to UTF-8, rather than accepting the lossy ANSI `Command()` view.
Supplementary characters and quoted values retain their actual text. Shell32's
argument allocation is released with `LocalFree` on every path. This narrow
option conversion does not change general filename/path encoding or rebuild FBC.

Patterns are NUL-free, at most 1024 bytes, and validated before scanning. Matching
uses explicit-length inputs, so a source NUL does not truncate a line. Regexes
operate on UTF-8 bytes; literal Unicode sequences are supported. A part match
which splits a valid UTF-8 scalar is refused rather than removing half a
character. Zero-width matches advance a complete scalar and preserve it. A
128-million-unit per-file regex work budget bounds repeated matching. Unsupported
matches, exhausted work, malformed declared encodings and source-view bounds
fail analysis without publishing partial line-length findings.

For example:

```toml
select = ["FBL002", "FBL-FMT-011", "FBL-FMT-012"]
max-line-length = 100
max-display-line-length = 88
max-doc-line-length = 72
line-tab-width = 4
ignore-long-lines = "^' Generated:"
ignore-pattern-in-long-lines = "BUILD_ID=[A-Za-z0-9]+"
ignore-overlong-task-comments = true
line-length-task-tags = "TODO,FIXME,XXX"
```

## Verification and provenance

`test_source_line_length.ps1` checks independent rules, native comment/string
boundaries, exact widths/sites, suppression consumption, defaults, CLI/config
precedence, six source encodings, physical endings, malformed input, source NUL,
legacy bytes, dense findings, resource bounds and unchanged fix/dry-run source.
The compiler is used for native source acceptance, not rebuilt for this policy.

`tools/source_width_oracle.rs` mechanically generates the compact range table
from the pinned crate. `docs/prove_source_width_085.ps1` extracts the actual
production lookup and compares all 1,112,064 valid Unicode scalars against the
independent Rust dependency. The proof records dependency, source, table and
compiler hashes. The generated data retains its upstream MIT attribution and
license in `UNICODE-WIDTH-LICENSE-MIT.txt`.

Primary contracts: [Pylint format checker](https://github.com/pylint-dev/pylint/blob/main/pylint/checkers/format.py),
[Ruff overlong policies](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pycodestyle/overlong.rs),
[Ruff line-width builder](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/line_width.rs),
[Ruff documentation-line rule](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pycodestyle/rules/doc_line_too_long.rs),
[Ruff dependency lock](https://github.com/astral-sh/ruff/blob/main/Cargo.lock),
and [unicode-width 0.2.2](https://github.com/unicode-rs/unicode-width/tree/v0.2.2).

<!-- end of SOURCE-LINE-LENGTH-CHECKS.md -->
