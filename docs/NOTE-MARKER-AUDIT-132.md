<!--
    Project: fb-linter
    File: NOTE-MARKER-AUDIT-132.md
    Purpose: Record independent release markers and configurable prefix notes.
    Responsibilities: Policy semantics, settings, runtime dependencies and evidence.
    This file intentionally does NOT claim a complete audit or installed release.
-->

# Comment marker policies

The qualified private ruleset 2026.10.132 completes five catalog reviews with
five independently selected diagnostics. The audit moves from 735 to 730 open:
421 deferred and 309 partial. FBC and the installed linter are unchanged.

## Independent policies

| Upstream entry | Fblint rule | Policy |
| --- | --- | --- |
| Ruff FIX001 | FBL-DOC-FIX-001 | FIXME release marker |
| Ruff FIX002 | FBL-DOC-FIX-002 | TODO release marker |
| Ruff FIX003 | FBL-DOC-FIX-003 | XXX release marker |
| Ruff FIX004 | FBL-DOC-FIX-004 | HACK release marker |
| Pylint W0511 | FBL-DOC-NOTE-001 | Configurable comment-prefix notes |

Release-marker checks do not infer resolution from an issue link, owner or
tracking annotation. They remain distinct from FBL006 unresolved maintenance
debt and the existing TODO attribution and link conventions. Default profiles
are unchanged; select the new rules or their documentation category explicitly.

The Ruff counterparts recognize the first directive at a real comment start
or after a `#`-delimited section. Matching is case-insensitive, with Unicode
Alphabetic/numeric word boundaries. A recognized first directive consumes the
comment even when its specific diagnostic is not selected. Arbitrary occurrences
inside prose do not become directives. These boundaries follow
[Ruff's directive parser](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/directives.rs).
The rule numbers follow the published
[TODO](https://docs.astral.sh/ruff/rules/line-contains-todo/),
[XXX](https://docs.astral.sh/ruff/rules/line-contains-xxx/) and
[HACK](https://docs.astral.sh/ruff/rules/line-contains-hack/) policies.

Prefix notes begin after comment-leading whitespace and must end before a
colon, whitespace or the end of the comment. The original comment tail, tag
case and physical tag location are retained. Defaults are `FIXME,XXX,TODO`.
Literal tag configuration is escaped rather than interpreted as a regex.
These are the useful native-comment semantics of
[Pylint W0511](https://raw.githubusercontent.com/pylint-dev/pylint/main/pylint/checkers/misc.py).
FreeBASIC has no Python docstring grammar; ordinary string literals remain quiet.

## Settings and regex dependency

`--notes <csv>` or the TOML string `notes` sets literal tags. `--notes-rgx`
or `notes-rgx` adds a prefix regex. CLI values override configuration.
`--no-notes`, or an empty `notes` setting, disables the prefix-note policy even
if a regex is present; the four release-marker checks remain independent.

Tags must be valid UTF-8: at most 64 nonempty tags, 128 bytes per tag and 2,048
bytes total. Regexes are limited to 2,048 bytes. Invalid configuration is an
operational error rather than a silent fallback.

Prefix regexes use PCRE2 UTF/UCP and case-insensitive matching, including
lookarounds and backreferences. This is the documented FreeBASIC regex dialect,
not a claim of identical Python regex grammar. Existing TRE-based settings keep
their existing engine and semantics. Regex nesting is limited to 64, matching
work to 100,000 and recursion to 256. Each scan owns and releases its compiled
pattern, match data and context. See the
[PCRE2 matching limit](https://www.pcre.org/current/doc/html/pcre2_set_match_limit.html).

The Windows build links the supplied `pcre2.bi` and `libpcre2-8.dll.a` and needs
`libpcre2-8-0.dll` at runtime, in addition to the existing `libtre-5.dll`.
Distribution must include those runtime libraries or provide them through the
toolchain path. Linux builds need the PCRE2-8 development and runtime libraries
as well as TRE. The candidate is not a standalone executable.

## Source boundaries and verification

The shared physical lexer identifies apostrophe, REM and nested block comments.
Strings and discarded continuation tails are excluded. Decoded byte/UTF-8,
UTF-16 and UTF-32 views use physical lines and UTF-16 columns. Compiler-confirmed
modern syntax and keyword-state receipts resolve accepted lexical settings;
ambiguous legacy, indirect or macro keyword changes refuse analysis.

Source work is limited to 128 MiB and staged findings to 65,536 per file. A late
boundary, regex or budget failure discards all staged note findings. Nothing is
rewritten automatically, and existing suppression handling remains independent.

One fixed private image passes all 66 product cases and ten affected suites.
Cases include independent selection, tracking controls, six encodings, Unicode
CLI arguments, regex features and limits, continued keyword changes, suppression
and atomic refusal. A suite-specific product receipt prevents another suite's
legacy generic receipt from replacing the note evidence.

The source-only snapshot pins 179 production inputs, 4,993,871 bytes, 605 rules
and 127 registered suites. This qualification is not a fresh full aggregate,
native Linux run or installation. The build reports zero FreeBASIC errors and
22 GCC advisories, the same count as the preceding receiver-policy build.
Supplementary installed-linter advice covers six FreeBASIC files, with zero
errors and 53 warnings. Four new-module print advisories are retained because
they identify required CLI validation errors, not optional debugging output.

The two disposable native probe artifacts were removed, recovering 107,985
bytes. They can be regenerated from retained sources. The candidate, frozen
source inputs and all older rejected cleanup targets were retained.

See the [fixed-image qualification](UPSTREAM-AUDIT-NOTE-MARKERS-132-QUALIFICATION.json),
[mapping decisions](note-marker-mappings-132.csv) and
[authoritative progress ledger](audit-progress.json).

<!-- end of NOTE-MARKER-AUDIT-132.md -->
