# Owner acceptance, 2026-10-15

Installed qualified .234 maps E211 to FBL-FMT-026. The four unchanged staged inputs were moved to src/, fixtures/ and audit-tools/ after the prior whole-src job and parent terminated. Actual combined qualification passes 24 cases with 19 independent models. Four policy checks and five installed controls pass, including all 27 Windows fixture sites with jobs 4; installed accepted=3, unavailable=0, skipped=0, operational_errors=0. The inventory and durable generator override agree, with fresh/stale/already-mapped reducer controls passing. See COMBINED-234-COMPLETION01.json. Installed compiler 17C0FE is unchanged. Four later peer edits are preserved outside this build snapshot and recorded for the next batch. The original private worker handoff below is historical.

# Application spacing handoff, 2026-10-15

Owner: easy-target worker, thread 01a0bc48-9b9c-71a0-9738-620bf268bba2.
Target: Ruff E211, proposed explicitly selected FBL-FMT-026.
Status: privately qualified; stable staging awaits the live whole-src scan.
Not installed or mapped. Do not mutate the held source tree to place this batch.
No fbc source/executable or shared linter input was changed for this target.

The [Ruff implementation](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/pycodestyle/rules/logical_lines/whitespace_before_parameters.rs)
checks whitespace between a name/closing postfix and an application delimiter.
The FreeBASIC adaptation uses native bindings and original parsed expressions,
not a whole-source identifier-parenthesis search. Parentheses and square-bracket
indexes both participate. The policy is advisory and off by default.

## Inputs and owner hooks

Four isolated inputs currently live under `build/call-spacing-work`:

- `fb_linter_call_spacing.bi`, final destination src/;
- `test_call_spacing.bas`, final destination fixtures/;
- `test_call_spacing_qb.bas`, final destination fixtures/;
- `qualify-call-spacing.py`, final destination audit-tools/.

Include the module after `fb_linter_default_call_rules.bi`. Dispatch
`FblintRunContextRule(RunCallSpacingChecks, FilePath)` in the context pass.
Register FBL-FMT-026 in the format family, severity info, explicit selection
only. The controller supplies that surface through immutable private main and
catalog copies. Shared registration, version, inventory and installation remain
the sole integration owner's work. STR-025 inputs are preserved unchanged.

## Native proof and presentation boundaries

Native B/LOC bindings own named procedures, variables, fields, constants and
parameters. They cover calls, named declarations, array bounds/descriptor forms
and indexing. Original E/LOC ranges additionally retain folded Len, SizeOf,
casts, primary applications and chained postfixes that have no surviving runtime
call. Grouping, strings, comments, inactive source and unary NOT/placement NEW
prefixes do not become calls from textual resemblance. A verified mapped LOC
is stronger than E's old physical flag, which #Line clears independently.

Sized CInt/CUInt conversions use the native EX cast operand's original location
to identify the actual application parenthesis. The width expression is not
reparsed or evaluated by the linter. Named bindings preserve suffixes and do
not impose modern INTEGER widths on QB. Ordinary type/control keywords are not
mistaken for a named application. Intervening declaration attributes are not
treated as part of an adjacent name-delimiter gap.

Macro MD/MI facts distinguish function-like invocations, including the explicit
zero-argument isargless flag, from object-like definitions. Original resolved
call/index/cast facts can prove object macros used as application aliases.
Report the real physical invocation, never a fabricated source site in generated
replacement text. Macro replacement bodies are not independently reparsed.

Only spaces/tabs and native underscore continuations form the checked gap.
Comments and bare line breaks delimit it. A standalone underscore discards its
whole physical tail; a suppression written there is not an active comment.
The gate tests that discarded directive separately from a real preceding
disable-next-line directive. No automatic rewrite can delete a comment, macro
boundary or discarded continuation tail.

Fresh opened-source hashes and encoding-aware scalar cursors preserve physical
UTF-16 reporting coordinates. Each root stages findings before checked atomic
publication. Hash deduplication collapses repeated expression/binding observations.
Work is bounded to 32 million steps and 250000 sites, each scanned gap/prefix
to the shared source-range bound; hash buckets use bounded root-local heap
storage rather than adding a half-megabyte stack frame.

## Qualification and remaining integration gate

Candidate `fb_linter_call_spacing_candidate.exe`:
`65F42F5FF25EBCE424959208F348FC721F447CEBE204456572F58E38382A90CC`.
Installed semantic producer stays
`17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C`.

- `CALL-SPACING-QA05.json`:
  `4FB4C1B0496126CB60C9DC5BBE6B78013E4223C3F73458D9D1B28A054AF61195`.
- `CALL-SPACING-QA04-BUILD.json`:
  `07F6BBF9C7EF69964E6D525BC55B8C2B81306E750AD5AD7B71CE75D92D51E44C`.

All 24 CLI cases pass, with 19 independently accepted native models and 27
baseline physical sites. They cover direct/indirect/chained calls, array and
pointer brackets, declarations and parameter arrays, folded Len/SizeOf/casts,
sized conversions and macro aliases, real versus discarded suppressions,
comments/grouping/inactive/unary/New negatives, jobs 1/4 exact parity, no fixes,
compilerless quiet, Windows/Linux/FreeBSD/DOS frontend facts, all six physical
source encodings, fb/qb/deprecated/fblite dialects, renaming, physical #Line and
included ownership, empty sources and atomic capability/location refusals.
Successful semantic cases require zero unavailable/skipped models and zero
operational errors. Refusal controls require an error and no partial findings.

The warning-enabled O0 build has zero diagnostics and zero observed source hash
drift. Its generated main/catalog are private immutable copies, not current
combined-source qualification. All 45 focused pins match at completion. Three
authored BASIC files pass installed static lint with zero warnings.

Unchanged staged input hashes:

- module: `4ADA04A5C4DD4758512D2E2281CEA4FD967FEAD257309BB360082C8DA3E54A9E`;
- fb fixture: `02A46FEA8FC9F54F0C1E2C81BA2A75C55917953F7203F7B13FEAA39DDF04C767`;
- qb fixture: `837A36D54EEBE2055ADB5F65812BC7A0960C86FD3688D969F4771E133088D2CC`;
- controller: `EE63B76D5A0306D44D0A9EB9CE2AE35A78DBBEF7BB0011F8CA7E015711AE1AE4`.

QA01 found a test-annotation ambiguity; that was corrected without rebuilding
the unchanged image. QA02 exposed parameter and zero-argument macro omissions.
QA03 exposed the remapping flag/LOC distinction. Those consumer defects required
real product changes. QA04 passed encodings/dialects/remapping and exposed an
incorrect suppression expectation for discarded continuation text; QA05 reuses
that exact executable and corrects only tests. Earlier partial receipts are not
full acceptance.

One narrow FBL-PP-001 fixture suppression is intentional: ToNumber expands to a
conversion prefix, not a value expression that can be wrapped in parentheses.
The compiler accepts the alias and actual application tests consume it. No
unrelated preprocessor-rule implementation is changed.

Placement check found live peer PID 8400, parent 8352, created
2026-10-15T09:03:31.958Z, running the release candidate against ALL C:/fblint/src
with nodecap4 and jobs 2. Preserve this identity, its image and its parent.
The declared JSONL output was not yet created when checked; that is NOT evidence
of termination. All four inputs remain in their small existing staging directory
instead of changing the scan's file inventory. Eight owned generated probes
(1832941 bytes) and the one stale probe controller were removed. Qualification
scratch was removed automatically; no peer files or process were touched.

The current formal count is 615 open after installed .233 closed STR-025; no
E211 inventory credit is claimed here. Owner: once the actual scan boundary is
clear, move the four unchanged inputs to their final folders, register the module,
run the controller against the actual combined
candidate without --draft or --build, qualify selection/default policy and
installed smokes, then update the upstream row and durable override together.
There is no pending compiler or common reader prerequisite for this consumer.

<!-- end of UPSTREAM-CALL-SPACING-HANDOFF.md -->
