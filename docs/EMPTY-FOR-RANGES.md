<!--
    Project: fb-linter scalar FOR checks
    File: EMPTY-FOR-RANGES.md
    Purpose: Explain compiler-selected empty ranges and their proof boundaries.
    Responsibilities: Entry semantics, physical locations and qualification.
    This file intentionally does NOT prescribe loop deletion or bound rewrites.
-->
# Empty FOR ranges

`FBL-LOOP-003` reports a built-in numeric or enum FOR whose compiler-selected
initial comparison skips its body. It runs in the strict profile and under
explicit selection. This is the FreeBASIC analogue of Clippy's
[`reversed_empty_ranges`](https://rust-lang.github.io/rust-clippy/master/index.html#reversed_empty_ranges).
FreeBASIC's `TO` is inclusive: equal converted endpoints enter the body, and a
negative selected step permits descending iteration.

FBC converts the initial value and limit to the counter type, converts STEP
using the counter width and the step input's signedness, and selects the
initial `<=` or `>=` comparison. When all three inputs are constant, the parser
folds that comparison before it emits the first branch. The linter consumes
that exact decision rather than repeating casts, rounding or comparison rules.

For example, `For value As Byte = 257 To 0` starts at the converted value 1 and
skips its body. `For value As Single = 16777217 To 16777216` has equal rounded
endpoints and enters. `For value As UByte = 1 To 3 Step 255` selects the signed
byte step -1 and skips; writing `255u` selects an unsigned positive step and
enters. The original expression's signedness matters even for unsigned counters.

The producer capability `scalar-for-entry-results` adds one symbol property
per accepted scalar FOR, `for-entry-result:<statement-id>`. Its value is `skip`,
`enter` or `unknown`. Runtime tests are always unknown. Readers validate the
accepted FOR/counter association, module identity, legal values and complete
coverage. A known result requires constant start, limit and selected-step
receipts; a constant triple cannot claim to be unknown.

Integer, unsigned, enum, Single and Double constants are covered, including
named/folded expressions, narrowing, step wrapping, zero steps, signed zero,
infinity and NaN. A zero step can still skip the initial body; termination
advice remains the independent `FBL-LOOP-002` rule. `FBL-LOOP-011` retains its
separate policy for dynamic narrow-counter limits.

Locations come from checked physical opening-token records. Macro headers
report at the outer invocation; `#Line` does not replace their physical file,
line or column. Includes, continuations, colon statements, supported encodings
and suppression comments use those same physical coordinates. All planned
locations are validated before any finding is published.

Dynamic inputs, pointer counters and overloaded iteration have no constant
built-in numeric entry proof here. The warning describes the FOR entry test,
not arbitrary jumps into its body or whole-program reachability. Counter
initialization and surrounding effects still occur. No automatic deletion or
rewrite is provided.

Qualification uses `test_for_entry_semantics.py`,
`audit-tools/check-for-entry-refusals.py`, the unchanged scalar FOR regression
suite and private compiler/linter images. Four independently read target/backend
models must match ordinary emitted code. Bounded native Windows runs enter each
body at most once and observe the actual entry decision on both native backends.
The private checks do not establish a combined release or native Linux execution.

<!-- end of EMPTY-FOR-RANGES.md -->
