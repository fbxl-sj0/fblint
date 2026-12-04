# Missing whitespace after punctuation

Ruleset 2026.10.097 adds explicitly selected `FBL-FMT-021`, a physical
presentation preference for commas, semicolons and colons followed immediately
by another code token. It covers declarations, parenthesized and unparenthesized
calls, initializers, dimensions, built-in operands, PRINT/INPUT separators,
labels, access sections, bitfields and statement separators. The site is the
punctuation itself, using the actual physical UTF-16 column under `#LINE`.

The upstream counterpart is Ruff
[E231](https://docs.astral.sh/ruff/rules/missing-whitespace/). Its
[implementation](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pycodestyle/rules/logical_lines/missing_whitespace.rs)
checks missing gaps independently of multiple spaces or tabs. Python slices,
interpolated strings and assignment-expression exceptions are not FreeBASIC
grammar and are not copied into this policy.

## Native exceptions and evidence

Spaces, tabs, physical endings, comments and discarded continuation tails do
not introduce a missing code-token gap. The shared mask retains a literal's
opening marker, so an adjacent string argument is still checked. Literal and
comment contents are not checked. Native omitted call arguments and adjacent
commas, semicolons and colons are exempt until the next actual operand or
statement begins. A comma immediately before `)` or `]` is also exempt.

An independent fixed-compiler probe accepts omitted optional arguments,
consecutive PRINT separators, repeated statement colons, access sections and
bitfields. It rejected a full array initializer with an extra trailing comma.
That negative result is not repurposed as a native positive control.

Accepted ASM construct ownership is available in the existing semantic model.
The new helper checks the construct's parsed statement closure and mapped LOC
range, verifies fresh FILE size/digest and the cached decoded source view, then
walks raw scalar boundaries into a per-line exclusion mask. Assembly bodies,
including `fs:[rax]`, do not acquire BASIC-separator advice. Following BASIC
statements outside the native range remain checked, including on the END ASM
line. Native decoder columns are not assumed to be UTF-16 columns.

The masks and retained sites belong to one synchronous pass. Memory and work
limits bound source reads, repeated include visits, decoded masks and advice.
No FBC source or binary change is required for this ownership consumer.

## Explicit remaining gaps

E231 remains partial. QB raw DATA values still need precise parser-owned value
and separator ranges. The existing positive Q/CTX/OPT expression-DATA proof
allows fb, fblite and deprecated DATA; unproved raw DATA refuses atomically.
Generated/unmapped ASM ranges and bare ASM in inactive or compilerless source
also refuse rather than guessing assembly grammar. Directive headers and
continued arguments are excluded; written ordinary macro bodies and inactive
BASIC code remain physical presentation subjects.

The complete file is validated before any policy sites are published. NUL,
malformed literals/comments, keyword-table uncertainty and source/work limits
produce operational refusal, not partial advice. The existing `FBL019`, default
profiles, suppression contract and automatic fixes are unchanged. This rule
offers no automatic rewrite. A fresh full aggregate, native Linux execution,
installation and completion of the full upstream audit are separate claims.

## Qualified candidate

The fixed .097 image passed all sixteen affected suites, including 92 dedicated
cases and 36 independent native frontend controls (35 accepted, one deliberately
rejected initializer). The existing punctuation and delimiter suites retain
their 87 and 70 cases. Four changed production roots have zero lint errors and
29 reviewed advisories; the two native source controls have zero errors and
three deliberate-fixture advisories. No new suppressions were added.

Qualification and independent recheck verified 702 pins across 582 unique files
with zero mismatches. The candidate has 120 production inputs and 580 registered
rules. The aggregate contains 96 suites, but only the sixteen affected suites
were freshly run. No installation or native Linux execution is claimed.

The [qualification receipt](UPSTREAM-AUDIT-097-QUALIFICATION.json) records exact
images, source/evidence pins and the unchanged backlog of 816 partial/deferred
entries. Existing strict/style profiles and source bytes remain unchanged.

<!-- end of MISSING-PUNCTUATION-CHECKS.md -->
