<!--
    Project: fb-linter
    File: SUPPRESSION-SYNTAX-AUDIT-133.md
    Purpose: Record native directive syntax, selector validation and audit evidence.
    Responsibilities: Independent policies, accepted grammar, settings and remaining gaps.
    This file intentionally does NOT claim complete suppression usage or an installed release.
-->

# Suppression command and selector validation

Qualified private ruleset 2026.10.133 separates command recognition, selector
validation and malformed syntax. Four completed catalog reviews move the audit
from 730 to 726 open: 421 deferred and 305 partial, with 249 mapped and 2,127
not applicable out of 3,102. The two suppression-use reviews remain partial.
FBC and the installed linter are unchanged.

## Diagnostic policies

| Upstream entry | Native rule | Evidence required |
| --- | --- | --- |
| Pylint E0011 | FBL-DOC-SUP-006 | An owned directive has an unknown command |
| Pylint W0012 | FBL-DOC-SUP-007 | An explicit value is neither a catalog ID, wildcard nor configured foreign code |
| Ruff RUF102 | FBL-DOC-SUP-007 | The same complete code validation, including non-FBL values |
| Ruff RUF103 | FBL-DOC-SUP-006, FBL-DOC-SUP-007, FBL-DOC-SUP-009 | Command, code or structural syntax is invalid |

These diagnostics remain opt-in. Select the individual IDs or `doc-sup`.
Selecting only one diagnostic does not enable the others. Validation reports
cannot be hidden by the invalid directive they explain.

The useful command/value distinction follows
[Pylint E0011](https://pylint.readthedocs.io/en/latest/user_guide/messages/error/unrecognized-inline-option.html)
and [Pylint W0012](https://pylint.readthedocs.io/en/latest/user_guide/messages/warning/unknown-option-value.html).
Unknown-code validation and malformed comments follow the corresponding
[Ruff code](https://docs.astral.sh/ruff/rules/invalid-rule-code/)
and [syntax](https://docs.astral.sh/ruff/rules/invalid-suppression-comment/)
policies, applied to FreeBASIC's own directive grammar rather than Python
pragma spellings or message aliases.

## Accepted directive grammar

Only real apostrophe or REM line comments can declare an active suppression.
Block-comment examples and string values are not directives. Native markers,
commands and list separators use ASCII spaces or tabs; matching is
case-insensitive.

```freebasic
' FBLINT: DISABLE-NEXT-LINE FBL001 REASON: preserve generated layout
Dim As Long ValueText
' FB-LINTER: NOQA(FBL001,FBL002) REASON: narrow accepted exceptions
' NOLINT(FBL001) # other comment policies retain this section
```

The existing line, next-line and file aliases are recognized. File-level
suppression application remains unsupported and is diagnosed by
`FBL-DOC-SUP-002`; this batch does not enable it. Empty accepted lists and
explicit `ALL` or `*` retain their native wildcard meaning, with the separate
blanket-suppression advice available as `FBL-DOC-SUP-008`.

Parenthesized selector lists and command envelopes are accepted. Leading,
repeated or trailing commas, unclosed lists/envelopes, unexpected nesting and
text after a closed list are structural errors. A standalone tool marker
followed by a recognizable command without its adjacent colon is also invalid.
A tool name used in ordinary prose is not sufficient evidence of a directive.

Unknown commands are owned when the native marker begins the comment. Known
embedded directives retain compatibility with existing engineering comments.
Legacy NOLINT is owned only for bare/empty lists, wildcards or an FBL-first
list; foreign forms such as `NOLINT(clang-check)` remain quiet. An owned leading
NOLINT cannot be displaced by a marker quoted in its reason or a later section.

`REASON:` is an independent field. A second `#`-delimited comment section does
not donate selectors or a reason to the preceding directive. A hash embedded
inside a selector, such as `FBL001#ALL`, is not a separator or wildcard.

Every selector of a recognized command is retained for validation. Application uses a separate
projection containing only exact catalog IDs and explicit wildcards. Unknown,
foreign-only, malformed or delimiter-injected values cannot silently become
`ALL`, and mixed lists retain only their valid native IDs.

## Foreign code configuration

Declare literal prefixes owned by another checker with repeatable
`--external-suppression-prefix XYZ` options, or:

```toml
external-suppression-prefixes = ["XYZ", "clang-"]
```

The first CLI prefix replaces the configured list; repeated CLI options append
to that replacement. Matching is case-insensitive. Prefixes contain 1 through
128 ASCII letters, digits, underscores or hyphens, with at most 4,096 entries.
Empty prefixes, globs and list delimiters are configuration errors with exit 2.

Foreign prefixes excuse unknown-code validation only. They never resolve a
native ID or disable a native finding. A known native rule continues to have
its catalog meaning even when its spelling shares a configured prefix.

## Source boundaries and limits

Checks use complete decoded views of submitted physical BAS/BI files, including
UTF-8 and BOM-declared UTF-16LE/BE and UTF-32LE/BE. Findings use original
physical lines and UTF-16 editor columns, not decoded UTF-8 byte positions.
Compiler includes are not automatically treated as extra submitted files.

The parser permits at most 4,096 selectors, 128 bytes per command/selector and
65,536 bytes of selector payload. Each source pass bounds decoded/mask work to
128 MiB and stages at most 65,536 findings. Malformed source boundaries,
unterminated blocks, unavailable keyword state and exhausted budgets fail
analysis with exit 2. Earlier staged validation findings are not published
from an incomplete source view.

## Suppression usage still open

`FBL-DOC-SUP-004` now tracks use per resolved selector rather than treating one
used code as proof that every code in the directive was useful. Invalid values
belong to `FBL-DOC-SUP-007`, not unused-code reporting.

Pylint I0021 and Ruff RUF100 remain partial. File/range application, complete
usage accounting across included-source consumers and duplicate-selector
policy still need implementation. The line-use improvement is not an
additional catalog closure. Ruff likewise keeps
[unknown codes separate from unused-code analysis](https://docs.astral.sh/ruff/rules/unused-noqa/).

## Verification

The native parser passes 100 assertions, including legacy comment sections,
quoted markers, malformed forms, ownership boundaries and delimiter injection.
All 67 product cases and 15 affected suites pass on the same fixed executable.
Five product cases use accepted Linux-target compiler facts; these are frontend
checks, not native Linux execution. The proposed-rule suite used its focused
`suppression_validation` section, including the previously failed explanation
assertion. This is not a fresh complete 128-suite aggregate run.

Candidate SHA256:
`93E0A5D227D079DCCC7B59DDC9601924E4133F1C05E14365AFF2583229494E07`.
The build contains 181 source inputs totaling 5,015,822 bytes and 606 registered
rules. Its 22 GCC advisories remain recorded in the build log. Independent
installed-linter advice on five changed FreeBASIC inputs reports zero errors
and 35 warnings. Parser complexity and native test-helper usage warnings are
reviewed advice; no working code was changed to satisfy false positives.

Evidence is recorded in
[the qualification receipt](UPSTREAM-AUDIT-SUPPRESSION-SYNTAX-133-QUALIFICATION.json),
[the six individual review decisions](suppression-syntax-mappings-133.csv) and
[the authoritative progress ledger](audit-progress.json). The final gate is
`suite-run-1e7b7a59c7994e7f94ff164f6a41bff8`; its suite-specific
`suppression_policy.receipt.json` prevents another suite from replacing the
directive matrix's receipt.

The first gate exposed a real legacy `NOLINT(...) # ...` regression, a missing
toolchain prefix in native repair controls and an obsolete method-explanation
assertion. All three were repaired before qualification. The first gate is
retained as failed evidence; its proposed-rule worker finished naturally and
no processes were stopped. Source/code repairs and harness repairs are not
additional catalog closures.

The private build uses one overwritten candidate and one source-only snapshot,
with scratch on E:. FBC and the installed linter remain unchanged. Qualification
requires current source, executable, test and runtime-dependency hashes, not
just a successful build or a historical suite receipt.

<!-- end of SUPPRESSION-SYNTAX-AUDIT-133.md -->
