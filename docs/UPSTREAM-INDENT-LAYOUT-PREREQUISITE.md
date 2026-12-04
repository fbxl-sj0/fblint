# Native layout prerequisite for E111

Project: fb-linter upstream audit

File: UPSTREAM-INDENT-LAYOUT-PREREQUISITE.md

Purpose: Record an independently accepted compiler counterexample before
inventing an indentation rule from broad parser statement spans.

The 2026-10-16 easy-worker E111 reservation is released. Proposed FBL-FMT-036
is withdrawn, not implemented. FBL015/FBL016 and the official 590-open
inventory remain unchanged. No shared source, compiler or installed image was
changed or rebuilt. This is a measured prerequisite, not a ready rule packet.

`build/indent-multiple-work/INDENT-LAYOUT-GAP01.json` independently accepts two
B73 native models with fresh source digests. The first covers nested members,
enum elements, continued inline IF, a continued statement followed by another
colon-separated statement, macro statements and ASM. A native ST can own an
entire TYPE/ENUM/ASM body, not just one logical line. Conversely, several STs
can begin inside the physical continuation of one logical line.

The second source contains a legal closing header at physical lines 10-11:
three spaces before `End _`, then eight spaces before `Type`. Its enclosing
ST begins on line 8 and ends at the TYPE token on line 11. No statement
opening-token receipt identifies line 10. Using the last token would test
eight spaces and miss the actual three-space logical closing indentation.
The mixed `FINISH Type` macro/physical closer is accepted too.

The original [Ruff indentation checker](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/checkers/logical_lines.rs)
uses logical-line starts and expands tab stops. Its
[E111 predicate](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/pycodestyle/rules/logical_lines/indentation.rs)
is distinct from comment-only E114 and Python block-depth errors. Configurable
native widths and skipping comment-only lines are not, by themselves, missing
E111 coverage. Current native tabs, wide-source and aggregate-site limitations
are real, but cannot be fixed completely by counting prefixes at ST/STE ends.

A future common provider should retain accepted logical-line starts and
closing-header introducers, their original physical source/expansion identities
and continuation ownership. Include explicit coverage/count receipts so lost
observations refuse atomically. A complete token-stream dump is not required
and would unnecessarily enlarge real-source models. Dedicated integration owns
any common compiler/reader interface adoption. Until that prerequisite exists,
do not claim full E111 coverage from a smaller physical-prefix subset.

The two authored fixtures are native-accepted parser probes, not runtime
executions. Their generated C was removed after recording the results. The
retained sources/models and verification controller are small evidence, not an
executable archive or alternate source checkout.

<!-- end of UPSTREAM-INDENT-LAYOUT-PREREQUISITE.md -->
