# PIE796: native duplicate enum values

Coordination: throughput-handoff-20261010, easy-worker, 2026-10-16.

This is a qualification-only completion of Ruff PIE796, using existing opt-in
`FBL-ENUM-003` on the installed .242/B73 pair. No product patch, compiler build,
linter build, installation or shared build-input change is required. The current
inventory rationale predates the parser-owned declaration receipts and reporting
paths already present in the installed tool.

The sole integration/inventory owner should review `ENUM-DUPLICATES-READY01.json`
and change this one target from partial to mapped. This packet does not claim
that change has happened. The official inventory remains 590 open. Accepting
this target alone would reduce it to 589 without rebuilding either tool.

## Policy and native boundaries

The original [Ruff checker](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/flake8_pie/rules/non_unique_enums.rs)
recognizes bound Python `enum.Enum` bases and compares original assignment
expressions, excluding `enum.auto` and unknown stub values. The small original
checker and fixture are retained with Git blob/SHA-256 metadata and the MIT
license in `build/enum-duplicates-work`. No upstream tree was copied.

FreeBASIC's native enum members have integral compiler-defined values. Python
string/object/tuple enum values, Enum subclass decorators and unknown stub
ellipsis values are not native enum forms. The native implementation intentionally
uses actual folded target-width values instead of copying Python expression
equality. It consequently also catches computed aliases and repeated implicit
successors. Implicit members that remain unique stay quiet.

The existing member receipts establish exact enum ownership and source order.
Complete U/C member values are compared at the selected enum storage width.
An ordinary enum-typed Const or typedef alias outside the body is not another
member. Separate enums, including equally named groups in different namespaces,
do not collide. Repeated aliases name the first member of that value group.
Public API aliases remain legal: this is opt-in/style warning advice, not a
compiler error, and there is no automatic renumbering or source rewrite.

Physical declaration bindings supply precise locations, including comma-separated
members, continuations, included declarations and Unicode comments before the
name. Columns use the compiler's UTF-16 units, including supplementary scalars.
Generated declarations use compiler-owned nested macro invocation provenance.
When `#line` removes a physical reporting range, the tool still reports every
duplicate at the real root path, line zero, with an explicit explanatory suffix.
It does not invent a logical-file position or silently discard the finding.

## Focused proof

Final acceptance is `ENUM-DUPLICATES-QA08.json`,
`ENUM-DUPLICATES-EDGES01.json` and `ENUM-DUPLICATES-READY01.json`.

The focused controls cover exact native values and first-member identity;
computed/implicit/hex/negative values; anonymous, EXTERN, public/private,
namespace and nested enums; ordinary aliases; inactive declarations; included
ownership; commas and continuations; macro values and nested invocations;
renaming; all six declared source encodings; supplementary-character columns;
explicit mapped reporting; declaration/invocation suppressions; strict-default
silence and style activation; explicit ignore; disabled semantics; worker parity;
and a no-renumber dry run.

Actual native exports cover Linux, Win64, Win32, FreeBSD and DOS targets.
The storage-boundary fixture distinguishes two 64-bit duplicates from four
32-bit duplicates and contains native constant assertions. Live compilation of
two roots reports a shared included alias only once and preserves distinct
private declarations, also with reversed root order and four workers. Small
native fixtures qualify deprecated, fblite and QB syntax rather than assuming
modern qualified identifiers work in those dialects.

Eight expected atomic refusals cover missing member/group receipts, invalid
ordinal, contradictory member count, unavailable native member capability,
out-of-range wire constant, bindings-only and expressions-only models.
Unavailable evidence is never treated as a clean successful analysis.

QA03 stopped at an ambiguous test-harness lookup for mapped declarations with
the same member name in different enums. Its 18 preceding passing controls are
explicitly reused after every original source/image/reader pin is checked.
The final qualifier also confirms that its fresh baseline model has the exact
same hash. The 34 passing controls completed in QA06 are then reused for the
last two transport controls: its independent reader had incorrectly requested
full mode for a binary reduced export. The small finish controller supplies the
actual bindings/expressions mode, verifies the model independently, and tests
the installed consumer's refusal. No failed control or whole failed receipt is
labelled passing.
Earlier receipts additionally preserve corrected harness assumptions about
optional summary fields, UTF-16 columns, suppression annotations and legacy
qualified-name grammar. These were fixture/controller corrections, not changes
to the compiler or rule. Reuse avoids repeating the accepted prefix.

A separate output-stem probe confirms that changing the backend filename only
changes FBC's generated module-constructor aliases. The retained full export
preserves the accepted `baseline.c` basename, and its complete model hash must
match the original baseline. `ENUM-DUPLICATES-MODEL-IDENTITY01.json` records the
measured difference; no compiler change is made for this expected behavior.

`enum_duplicates.bas` plus `retained-native.fbcsem/.fbcdia/.jsonl`, and
`enum_duplicates_macro.bas` plus
`retained-current-macro.fbcsem/.fbcdia/.jsonl`, are two durable native evidence
sets. READY replays both through the installed CLI and requires identical
diagnostic objects, fresh retained source identities and successful semantics.
Other exploratory models and backend outputs are discarded by exact owned
paths. Authored fixtures and the six retained early probe sources are linted;
READY records the exact summaries and any findings.

## Owner action and limits

Keep `FBL-ENUM-003`, enum/warning, existing explicit/style activation and
suppression behavior unchanged. Update only the Ruff PIE796 inventory rationale
and its durable generator override through the owner's normal reducer. The new
rationale should describe full native member/value coverage, invocation-backed
generated reports and explicit file-level reporting when physical coordinates
are unavailable. Python-only enum representations are language differences,
not outstanding native implementation work.

The four current canonical enum/reporting dependencies match their recorded
inputs in `COMBINED-242-BUILD01.json`; the actual installed image and semantic
producer remain pinned throughout. This does not qualify the integration
owner's newer combined source, other policy packets, a native Linux linter
build, the compiler corpus or any full-tree lint. Preserve the owner's .244
repair and all peer work. No broad test is requested for this disposition-only
completion.

<!-- end of UPSTREAM-ENUM-DUPLICATES-HANDOFF.md -->
