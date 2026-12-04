# Native character-set trimming patterns

Ruleset 2026.10.123 replaces the old printable-ASCII source scan for
`FBL-STR-016` with original compiler intrinsic arguments and constant values.
The shared string-value query reads accepted byte or wide-unit payloads. It
does not implement another literal parser or depend on a fixture's names.

The policy applies to compiler-resolved `Trim`, `LTrim` and `RTrim` calls using
`Any`. Repeated units in that character set are redundant and can indicate
that an exact prefix or suffix was intended. Unique multi-character sets are
valid. Exact-pattern trimming, ordinary functions with runtime-looking aliases,
and comments or string text that resemble calls are not this proposition.
Duplicates may be intentional, so there is no automatic rewrite.

Original native values cover escapes, raw literals, adjacent literals, folded
concatenation, named constants and grouping. Findings retain physical columns
for continued and colon-separated calls. Macro findings name their invocation;
includes and `#line` remapping retain checked physical ownership. Publication
is atomic after the family has checked its evidence and source digests. Missing
receipts from a capable producer are failures, not a fallback source guess.
The rule remains opt-in, and `--no-semantic` makes no duplicate-pattern claim.

A macro invocation after `#line` exposes a separate producer defect. Both the
old producer and the newly qualified credential producer fail to export the
original literal's expression identity for that otherwise valid program. This
batch verifies an explicit `compiler-failed` refusal with no partial findings;
it does not claim that the combination works. The defect is recorded separately
and no compiler source or executable is changed here.

## Character units and runtime boundaries

Narrow `String` patterns have explicit lengths, including embedded NUL bytes.
Wide patterns terminate at the first NUL. A shared bounded hash set compares
the units that the selected native intrinsic actually consumes. It does not
confuse a duplicate source escape spelling with a duplicate character.

FBC deliberately leaves `Chr` and `WChr` constructors containing NUL as runtime
calls rather than folded literal values. Their original, compiler-typed constant
integer arguments still determine their units. The query accepts only the
registered intrinsic and its complete argument receipts. Runtime `Chr` truncates
to bytes; runtime `WChr` truncates to the target wide unit. Folded constructors
use the producer's value receipt instead, since the constant folder has a
different narrow-character clamping policy. There was no missing-value compiler
bug in the runtime-constructor observations.

DOS uses one-byte `WString` units and byte-preserving narrow/wide conversions.
Native DOS metadata and generated backend code confirm that wide literal units
are truncated before use. A character truncated to NUL terminates the pattern.
Windows and Linux use their own accepted two- or four-byte wide layouts.
Non-ASCII locale-dependent narrow/wide conversion is not guessed. Ambiguous
producer-host surrogate payloads for a four-byte target remain unknown rather
than being treated as proven target units. Runtime variables and constructors
without constant integer arguments remain unknown too.

The payload and hash storage have explicit limits. Work is charged to the
family budget, native handles cannot cross a semantic-reader epoch, and the
publisher does not allocate an array indexed by sparse compiler identities.
The old ASCII recognizer and its separate built-in-symbol globals are removed.

## Upstream mapping and verification

The shared useful proposition is documented by
[Pylint bad-str-strip-call](https://pylint.pycqa.org/en/latest/user_guide/messages/error/bad-str-strip-call.html),
[Ruff strip-with-multi-characters](https://docs.astral.sh/ruff/rules/strip-with-multi-characters/)
and [Ruff bad-str-strip-call](https://docs.astral.sh/ruff/rules/bad-str-strip-call/).
These are three catalog entries, not three independent implementations.

The final fixed-image checks and remaining count are recorded in
[the qualification receipt](UPSTREAM-AUDIT-TRIM-PATTERNS-123-QUALIFICATION.json).
All 46 trim product cases, 79 full rounding regression cases and fourteen
selected suites passed on the same final private image. Exactly these three
upstream entries close. The authoritative count changes from 791 to 788,
preserving the concurrent credential-family closures. It comprises 426 deferred
and 362 partial entries, with 190 mapped and 2,124 not applicable out of 3,102.
The full audit remains unfinished.
The independent native fixtures cover expected physical sites, decoded source
encodings, dialect/target combinations, suppressions, unchanged fix bytes,
runtime constructor boundaries and damaged evidence. Dedicated DOS controls
test truncation, NUL termination and byte-preserving conversions. A custom
function with the `fb_TrimAny` alias does not acquire intrinsic status.

Focused legacy verification runs the same trimming assertions as the full
proposed-rule suite. The complete aggregate still requires every section.
FBC, the shared root candidate and installed executables are not rebuilt or
replaced by this batch. The private linter is compiled from one bounded
source-only snapshot, reusing one candidate slot. Native Linux or DOS execution
and a fresh full aggregate run are not claimed.

## Regression setup and evidence checks

The wider check found an omitted source fixture in the private snapshot and
stale rounding expectations. The previous qualified linter independently
reported the same six grouped or macro literal sites missing from those
expectations. They now have explicit physical-column markers. A renamed macro
keeps the original token width so unrelated column expectations remain valid.
No positive or malformed-evidence assertion was removed.

The native-literal rounding path also bypassed two checks present in its older
path. A supplied physical range must agree with decoded coordinates, and an
intrinsic result must preserve its floating operand type. Contradictions now
refuse the family atomically. These repairs are not additional upstream entries.

The private snapshot contains 1,127 pinned source and test inputs, totaling
8,026,639 bytes, with 167 production inputs. Builds reuse one candidate slot.
Generated backend observations are retained in a small evidence record. Exact
cleanup of nine generated C files and three failed test directories was denied
before execution. Those 63 regenerable files total 118,847 bytes and remain;
the denied operation was not retried through another mechanism.

<!-- end of TRIM-PATTERN-AUDIT-123.md -->
