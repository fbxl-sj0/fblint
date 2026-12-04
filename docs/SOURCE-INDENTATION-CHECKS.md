<!--
    Project: fb-linter physical source checks
    File: SOURCE-INDENTATION-CHECKS.md
    Purpose: Define independent physical indentation-prefix conventions.
    Responsibilities: Prefix characters, actual sites and unchanged project scope.
    This file intentionally does NOT prescribe native block depth or rewrite tabs.
-->
# Physical indentation prefixes

Explicit selection enables two independent presentation policies:

- FBL-FMT-009 reports a prefix containing both ASCII spaces and tabs at its
  physical line, column one. Pure spaces and pure tabs do not prove mixing.
- FBL-FMT-010 reports a prefix containing a tab at its first tab column.
  Spaces before the first tab count toward that actual UTF-16 column.

The prefix ends at the first character other than ASCII space, tab or form
feed. Form feed is neutral: it is neither a space nor a tab in the mixing
predicate. Non-ASCII White_Space does not become native indentation merely
because another presentation rule recognizes it. Interior tabs in string
values or following comment text are not indentation prefixes.

Byte/UTF-8 sources and BOM-declared UTF-16/32 in both byte orders use actual
physical lines. The first BOM is not an indentation character. Both checks
apply to continuations, comment/inactive text and whitespace-only prefixes,
including a final unterminated blank prefix. They do not infer executable
block nesting or follow `#line` logical coordinates. Supplying an external-
looking header explicitly still audits its physical prefixes.

The retained cache range and existing 64 MiB / 250,000-line limits are
validated. Small candidate arrays defer publication until declared encoding
is valid for the entire unit. A malformed late UTF-8 line cannot leave early
prefix findings. Legacy bytes and source NUL remain data, not invented
Unicode indentation. Real findings consume their own suppressions; selectors,
ignores and configured selection stay independent for the two propositions.

## Existing project conventions

Default behavior is unchanged. FBL003 with `--strict-tabs` remains the broad
all-tabs project policy, including tabs inside string/comment contents.
FBL009 remains the style-profile statement-indentation policy that permits
explicit continuation alignment. These are meaningful different preferences,
not recognition evidence for either new prefix check. Their explanations and
the inventory now identify their actual scope. The new checks require explicit
selection, including a configured `select` array, and do not change default
or style-profile output.

No source-safe tab conversion is asserted or offered. Fix/dry-run leave the
bytes unchanged for these selections. Wide-source fix retains the existing
exit-2 encoding refusal. Neither new check relies on a semantic sidecar.

## Upstream contracts

Ruff E101 tests its actual physical space/tab prefix; its documentation's
different-line example does not change that implementation. W191 independently
tests tabs in indentation, not tabs anywhere in a file. Its Python indexer
excludes multiline strings. Native FreeBASIC physical literal fragments do
not become Python triple-quoted-string ranges. Blank prefixes are treated
consistently even at unterminated EOF, an explicit native presentation
adaptation rather than a synthetic terminator dependency.

Neither check implements automatic tab conversion. Primary sources are
[Ruff mixed spaces/tabs](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pycodestyle/rules/mixed_spaces_and_tabs.rs),
[Ruff tab indentation](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pycodestyle/rules/tab_indentation.rs)
and [the shared prefix definition](https://github.com/astral-sh/ruff/blob/main/crates/ruff_python_trivia/src/whitespace.rs).

test_source_indentation.ps1 passes 114 cases covering independent predicates, exact sites,
six encodings, CR/LF/CRLF, native acceptance, continuation and blank prefixes,
form feed, interior-tab negatives, suppression consumption, configured/default
scope, malformed source, limits, dense inputs and unchanged repair bytes.
Qualification and installed evidence are recorded separately. These cases
do not claim native Linux execution or a fresh entire aggregate pass.

prove_prior_indent_scope_084.ps1 also pins .083/.084 and compares five
existing policy cases: strict interior tabs, mixed statement indentation,
continuation alignment and the default strict/style profiles. All findings
and exit codes match, the source bytes stay unchanged and neither new policy
leaks into those old scopes. The proof retains hashes and results, not an
executable archive.

<!-- end of SOURCE-INDENTATION-CHECKS.md -->
