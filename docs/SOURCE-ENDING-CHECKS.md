<!--
    Project: fb-linter physical source checks
    File: SOURCE-ENDING-CHECKS.md
    Purpose: Define encoding-safe EOF, mixed-ending and preferred-ending coverage.
    Responsibilities: Physical units, reporting, exclusions and native policy.
    This file intentionally does NOT define automatic newline normalization.
-->
# Physical source endings

FBL-FMT-001 reports a missing final line terminator. FBL-FMT-002 separately
reports superfluous blank tails. FBL-FMT-003 reports the first physical line
whose ending differs from the first observed ending. They remain independent
existing rule IDs, not three claims inferred from one file-recognition test.

FBL-FMT-008 independently enforces `--expected-line-ending any|lf|crlf|cr` or
the TOML string `expected-line-ending`. The default `any` imposes no preference,
even when the rule is selected. CLI settings override discovered or explicitly
selected configuration, and `--show-settings` prints the effective value.
A uniform CRLF file can violate an LF preference without having mixed endings.
Each mismatching physical terminator reports on its own line at column one;
suppressing one line does not hide another mismatch. An unterminated final
line is not an invented terminator and belongs to FBL-FMT-001 instead.

Byte sources, UTF-8 with/without BOM and BOM-declared UTF-16/32 in either byte
order use the same physical source policy. A CRLF pair is one terminator;
lone CR and LF are also accepted native endings. A missing terminator is not
another ending style. Unicode next-line and line/paragraph separators are
not silently converted into FreeBASIC physical line breaks.

## Decoded facts and diagnostics

The shared source cache retains decoded wide text independently of the
ordinary byte view used by older consumers. Wide CR/LF/CRLF facts are captured
before the cache discards each temporary ending slice. Encoded zero bytes
are not NUL source characters or terminators. When a preference is active,
one compact byte per physical line retains CR, LF, CRLF or absent termination;
the native rule never searches encoded bytes for newline characters. This
extra bounded view is not allocated for the default `any` policy.
Missing-newline reporting uses
the actual last physical line and UTF-16 end column, including supplementary
characters. Unmarked legacy bytes keep one column per undecodable byte.

A final blank physical line is presentation-only Unicode White_Space. An
unterminated blank tail can independently lack a newline and be superfluous.
Empty and BOM-only sources are quiet; one ordinary terminating newline does
not create a synthetic blank line. Source comments, literals, inactive text
and directives remain physical file contents, not evaluated program values.
Only files supplied to the linter are checked; includes are not silently
expanded into a different source unit.

Normal ignore and suppression selectors remain available. AddFinding owns
suppression consumption at each actual physical site, including findings
published after scanning. No FBC symbol receipt or sidecar is required.
The cache's byte view and semantic binding coordinates are not replaced.
Malformed declared wide encoding, unavailable ranges and the existing 64 MiB
or 250,000-line source-view limits fail selected ending analysis. Raw source
NUL is not a newline; the separate security policy can report it independently.

## Upstream scope and compatibility

The useful native behavior covers Pylint C0304/C0305/C0327 and Ruff W292/W391.
Native lone-CR support, Unicode blank-tail classification and an unterminated
blank tail are explicit FreeBASIC presentation adaptations. Python's token
grammar and notebook-cell units do not transfer literally. C0327 detects
mixed endings; requiring a particular otherwise uniform ending is the
separate C0328 policy implemented as FBL-FMT-008 in ruleset .081. Native lone-CR
preferences are the FreeBASIC adaptation of Pylint's LF/CRLF configuration.

The rules do not insert, remove or normalize bytes automatically. Existing
repair rules keep their own encoding-preservation contracts. Neither FBC,
the semantic schema nor code generation changes for this batch.

Primary references are the [Pylint format implementation](https://github.com/pylint-dev/pylint/blob/main/pylint/checkers/format.py),
[missing newline](https://docs.astral.sh/ruff/rules/missing-newline-at-end-of-file/)
and [extra newline](https://docs.astral.sh/ruff/rules/too-many-newlines-at-end-of-file/)
contracts. These describe presentation checks, not runtime correctness.

## Tests

test_source_endings.ps1 passes 125 cases, including all six encodings,
CR/LF/CRLF controls, Unicode end columns and blank tails, independent
selection, real suppression consumption, byte-identical fix/dry-run passes,
legacy bytes, malformed declared encodings, line limits and six actual native
compiler frontends. Long blank tails use bounded work. Broader regression,
source lint and installed hashes are recorded separately; this document does
not claim native Linux execution or a fresh full aggregate run.

test_uniform_endings.ps1 separately exercises every preferred/actual pairing
in six encodings, all mismatching sites, default and empty controls, genuine
unused-suppression reporting, CLI/config precedence and discovery, malformed
encoding and source limits. Fix and dry-run cases preserve exact input bytes,
including the existing repair pipeline's exit-2 refusal of wide sources.
The source-ending and configured-preference suites are independently registered
in the aggregate runner. Installed verification receipts hold final counts.

<!-- end of SOURCE-ENDING-CHECKS.md -->
