<!--
    Project: fb-linter upstream policies
    File: ESCAPE-SPELLING-POLICY.md
    Purpose: Explain independent numeric and unknown escape advice.
    Responsibilities: FreeBASIC adaptation, compiler facts, limits and evidence.
    This file intentionally does NOT claim installation or whole-tree qualification.
-->
# Escape spelling policies

Select these rules explicitly. Both inspect ordinary compiler-accepted string
value tokens, not arbitrary source lines or guesses about path/regex usage.
They do not change FreeBASIC's accepted language and never rewrite source.

`FBL-STR-021` adapts [Clippy octal_escapes](https://rust-lang.github.io/rust-clippy/master/index.html#octal_escapes).
A bare numeric escape starting with zero followed by another octal digit can
be ported C notation. FreeBASIC reads decimal digits: `!"\033"` produces 33,
whereas `!"\&o33"` produces 27. Even all-zero spellings can conceal intent.
Explicit octal, unambiguous decimal, a lone `\0`, `\09`, raw/plain forms and
escaped backslashes stay quiet. This is a suspicious spelling, not proof that
the author wanted an octal value. No guessed value-preserving fix is offered.

`FBL-STR-022` adapts [Ruff W605](https://docs.astral.sh/ruff/rules/invalid-escape-sequence/)
and [Pylint W1401](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/anomalous-backslash-in-string.html).
Both upstream targets describe the same unrecognized-escape proposition, so
they share this tested implementation rather than duplicating diagnostics.
Unknown escapes are accepted by FreeBASIC, but their backslash disappears.
For example, `!"\q\.\_"` becomes `q._`. This opt-in policy advises reviewing
that loss, preserving legitimate raw/plain literals. Named escapes are case
sensitive; `\n` and `\l` are known, while `\N` and `\L` are not. Slash and
both quote escapes are recognized. Decimal, hex, explicit octal/binary and
Unicode introducers are distinct; unknown `\&` base letters also warn.
Malformed payloads following recognized numeric or Unicode introducers remain
the compiler's responsibility, not an invented Python invalid-program rule.

## Native observations and source identity

The unchanged qualified `.156` private compiler supplies Schema 27 CAP91
`string-literal-inputs` and CAP95 `string-literal-lexemes`. Each original
accepted token retains its mode, byte/wide lexer units and statement owner
before adjacent literals fold. Numeric consumption follows the actual lexer
kind: narrow decimal/hex/octal/binary limits are 3/2/3/8 digits, wide limits
are 5/4/6/16. Unicode payloads have their own 4/8-digit boundaries. A resulting
WString value does not imply that its original token used the wide lexer.
These checks do not emulate value conversion or macro expansion.

Fresh FILE/SRC/LOC bytes independently corroborate direct token delimiters,
mode, slash receipts, the complete ASCII spelling projection and each policy
result. Non-ASCII runs collapse only in that projection to bridge UTF-8 bytes
and host wchar units; no non-ASCII value can narrow into a false slash/digit.
Both the native and physical grammar observations are bounded. Actual MR
ancestry selects a verified physical invocation for expanded tokens, including
nested and argument macros. Logical `#Line` does not replace physical identity.

Each policy emits at most one finding per token or macro invocation. One token
can legitimately receive both findings; selecting, ignoring or suppressing one
policy does not change the other. Complete per-statement input and lexeme
closure is checked before either publishes. Missing/old producers, truncated
tokens, corrupted facts, stale sources and exceeded bounds refuse atomically.
Even a clean root must prove source freshness. Inactive code, comment text and
unused macro definitions do not create inputs. Raw preprocessing strings and
QB DATA are separate compiler grammar routes, not missing ordinary literals.

## Qualification

Checkpoint `.157` reuses compiler
`6E057409634DD6FE1CD3F886E27D01EE3A8EF6ADAEE046A431B4058B6ACC99DB`;
no FBC source, compiler build or installed SDK is changed by this batch.
The easy candidate is the shared ruleset `.158`, retaining the other worker's
newer version. The source-read-qualified image is
`A91947D8AC489712ACB0E05D6EC8B6C62933252DB1026FB89F818104516442C5`.
All 58 focused cases, 24 independently accepted native frontends and four
actual Windows executions pass. The runtime controls separately prove narrow
and BOM-encoded wide decimal/hex/octal/binary widths on GCC and GAS64.
All 69 unknown printable ASCII introducers and one-to-twelve slash runs have
independent positive/negative sites. Explicit/OPTION modes, raw literals,
adjacency, continuations, nested/argument macros, includes, four dialects,
six encodings, non-ASCII introducers, #Line, independent selection, ignore,
suppression consumption, no-fix and complete atomic refusals are covered.
The fresh zero-finding source control refuses a changed source revision.
The exact qualification is `UPSTREAM-AUDIT-ESCAPE-SPELLING-157-QUALIFICATION.json`.

Eleven independent full models already pass across four backends, Win32/Linux
x86-64 and five marked encodings. Each retains 20 literal inputs, two macro
inputs, seven numeric-policy sites and nine unknown-policy sites. The marked
sources have 20 wide lexer inputs; unmarked sources have 20 byte inputs.
The independent regex-boundary reference never invokes the linter. Five
corrupt native contracts per model are rejected, and six full/off backend
emissions match. Native Linux execution is not claimed.

The adjacent unnecessary-apostrophe and literal-concatenation suites both pass
on the same image. Core product CLI also passes. Full current CLI still fails
to recover the expected MISSINGSEMANTICNAME diagnostic; frozen `.147` passes
with the same producer. The failed case selects FBL310 only, so neither new
policy runs. Missing-compiler default controls fail equally with the new rules
ignored and on `.147`, with zero new-rule findings. Those shared release issues
are retained, not counted as successful qualification or taken from their
owner. Later main-source writes remain outside frozen-image proof. Installed
and other pinned images are unchanged; no combined release is claimed.

The initial site-marker error was verified against written token columns and
corrected without changing diagnostic expectations. The first runtime attempt
failed in the private compiler's Windows linker-prefix path; SDK-linked
executions replace that failed harness route, not its failure record.
No executable archive or secondary audit tree is created. Successful test
scratch is removed by guarded test-owned cleanup. Older tool-policy-blocked
probe cleanup remains documented separately, without a deletion bypass.

Strict installed-linter lexical review covers six explicit changed inputs with
standalone compiler-context FBL310 excluded: zero errors and 62 advisories.
One is the new transaction preflight's branch-complexity count of 36 against
the default 32. Its independent ownership/freshness guards are retained.
The fixture's unparenthesized literal macro and late OPTION controls are
intentional. Old FBL-OPT-005/006 approximations also warn on raw or decimal
non-null spellings; they belong to the separate heuristic-conversion lane.
Shared source and included SDK advice is retained. This is lexical review,
not semantic self-lint or a warning-free claim.

<!-- end of ESCAPE-SPELLING-POLICY.md -->
