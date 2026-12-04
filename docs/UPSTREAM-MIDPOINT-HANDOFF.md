# Manual midpoint: FBL-NUM-055

Medium implementation worker, 2026-10-16. Dedicated integration owns shared
adoption, combined/installed acceptance, promotion and inventory credit.
This packet changes no shared build input or installed tool.

Clippy `manual_midpoint` is pinned to revision
`3bab72760884584f001c58f05cfe63c27db5158b`. The original checker, UI source,
expected diagnostics and fixed source remain unchanged under
`build/manual-midpoint-work`. `upstream-sources.json` records their URLs and
SHA-256 identities. The checker recognizes an addition divided by two,
multiplied by one-half on either side, or shifted right by one for unsigned
operands. It excludes nested additions, integer literal-one ceiling patterns
and expansions supplying the sum or scale. Signed support in Rust depends on
its library version; FreeBASIC has no corresponding midpoint intrinsic.

## FreeBASIC predicate

`FBL-NUM-055` is an explicit-only `num` warning. It recognizes the native forms
above, including both `/` and integer `\`, then warns only when the actual
selected addition domain permits overflow after conservative operand bounds.
There is no invented library API and no source rewrite. The advice asks for
review of an overflow-safe average while preserving operand evaluation, integer
rounding and floating special values.

FreeBASIC promotion is part of the predicate. Two ULong operands have a safe
signed 64-bit sum on Win64 but an unsigned 32-bit sum on Win32. Byte/short
promotions and explicit widening can likewise make the sum safe. A division
returning Double cannot repair an integer or Single addition that already
overflowed. Conversely, widening before the addition can avoid overflow.
Source spelling is never used to select widths, numeric types or bindings.

The consumer uses original EX groups and operands, compiler-selected converted
operands, target Y widths, exact constant payloads, original literal receipts
and checked physical/macro origins. Selected operand types must agree.
Overloaded arithmetic, enums, pointers and unclassified numeric domains do not
become builtin midpoint proof. Scale constants must be original literals;
named constants and folded calculations are distinct source propositions.
Parentheses and decimal/hex integer literal spelling do not change the test.

Integer bounds retain signed magnitudes and guard every addition before doing
it in the linter. Full original type ranges, pure exact constants and casts
whose result domain contains both endpoints refine the selected operand range.
Narrowing or signed reinterpretation keeps the full selected domain. The
endpoint sums are tested against that selected addition type. This is domain
advice, not a path-reachability or interprocedural range claim.

Floating bounds use exact IEEE finite maxima for Single/Double and pure known
constants. Widening integer/Single operands can establish a safe Double sum.
Known NaN/Infinity is not presented as newly overflowing finite arithmetic.
The linter subtracts finite bounds instead of adding near DBL_MAX itself.
Signed SHR is excluded: its rounding and representation are not substituted
for integer division. Upstream nested-addition and literal-one exclusions are
retained. Macros wholly inside addition operands remain eligible; a generated
sum or scale is excluded. Includes and #Line retain physical reporting sites.

Unlike Rust's API-style recommendation, safe constant averages and safe
promoted sums have no useful replacement intrinsic in FreeBASIC and stay quiet.
The native proposition is the risky selected addition, not the existence of
Rust's `midpoint` method. No claim is made that blindly splitting into halves
or using a bit formula preserves all signed/floating behavior.

## Owned files and adoption

Product modules:

* `build/manual-midpoint-work/fb_linter_manual_midpoint.bi`
* `build/manual-midpoint-work/fb_linter_midpoint_ranges.bi`

`build_midpoint_candidate.py` records exact private hooks and consumed build
input hashes. Include the consumer after the numeric, expression, constant,
storage and reporting helpers; dispatch `RunManualMidpointChecks` through the
context-rule wrapper. Register and describe `FBL-NUM-055`. Retain semantic
contracts and numeric arithmetic/type inputs when explicitly selected. The
private constants copy adds the `SemanticArithmeticRulesEnabled` retention hook.

Generated main, catalogue, semantic dispatcher, contracts/constants copies and
the stable object-initialization snapshot are harness material. Adopt the two
authored modules and explicit hooks into the current combined source; do not
replace newer integration files with these snapshots.

Canonical B73 already supplies the required facts, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
No compiler or reader change/rebuild is needed. Scratch preflight has a
256-MiB ceiling; work is limited to 64 million units, findings to 100,000 and
recursive range walks to the shared numeric depth limit. Every root stages
findings, verifies fresh physical source bytes and publishes atomically.
Required facts are selected numeric operands, parsed numeric literals,
expression origins, parsed macro expressions and macro-reference origins.

## Focused acceptance

`MIDPOINT-READY01.json` is the final packet receipt when Ready is true.
It pins the private image, two product modules, five controllers, three
fixtures, original upstream sources, three retained real model/diagnostic
pairs and producer/SDK/helper identities. Failed development receipts and
inspect probes are not final acceptance evidence.

Final suites are `MIDPOINT-NATIVE02.json` (ten controls),
`MIDPOINT-CONTRACTS02.json` (fourteen) and `MIDPOINT-EDGES02.json` (ten).
The READY controller adds three retained-model acceptances and strict source
lint, for 38 focused controls. The image SHA-256 is
`A937D0C585945BC90A812306EF587BAFAD3E0D9542EDB3BBABBE41F37B6A8072`.

Six main and ten boundary sites are expected on Win64/Linux; Win32 has one
additional risky ULong site in each fixture. Controls cover text/binary,
jobs1/4, all three targets, checked models, automatic live generation, includes,
physical remaps, macros, renamed identifiers, suppression, nonwriting fix mode
and disabled semantics. Boundaries distinguish named/computed scales, three
addends, alternate operations, zero offsets, widening casts, narrow integer
inputs, signed shift, fields, arrays and calls. Single overflow and pre-addition
widening have both semantic and independent runtime controls.

Fourteen contract cases cover healthy wire transport, the five required
capabilities, missing selected operands/types and literal payloads, inconsistent
selected types, a missing original group and reduced bindings. Failures publish
no partial findings. All five authored FreeBASIC files must pass strict source
lint with zero diagnostics in the final receipt.

SDK runtime and B73-generated checked main-object controls establish unsigned
wrap, safe byte/ULong promotions, signed division truncation, Single and Double
addition overflow, safe widening, signed zero and subnormal loss from the naive
split-halves rewrite. No overflowing signed integer sum is executed. The SDK
links B73's object with its standalone runtime layout, avoiding changes to the
producer installation's different lib/freebasic layout.

No whole-linter, whole-compiler or installed-pair qualification is claimed.
Accepted product inputs stay frozen for dedicated integration.

<!-- end of UPSTREAM-MIDPOINT-HANDOFF.md -->
