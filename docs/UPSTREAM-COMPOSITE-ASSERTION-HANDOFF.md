# Native composite assertions handoff

Private rule: FBL-TEST-009, explicit semantic advice for Ruff PT018. The sealed
qualification state is recorded by
`build/composite-assertion-work/COMPOSITE-ASSERTION-READY01.json`.
Full upstream coverage remains open; the inherited disabled-query limits below
must remain visible during integration and inventory review.

## Behavior and native semantics

Select with `--select FBL-TEST-009`. The rule reports compiler-identified builtin
Assert invocations whose original expression consists of independent scalar
Boolean clauses. Separate assertions give a more useful failed-expression
message. There is no automatic rewrite and no default-profile change.

Native AndAlso conjunctions qualify. Bitwise And qualifies only when both
operands are normalized Boolean values. Negated Or/OrElse forms also require
normalized operands: FreeBASIC Not is bitwise for ordinary integers, so a Rust
or Python truthiness rewrite would be incorrect. Grouping and physical line
continuations retain the compiler's original operand structure.

Only direct integral/pointer scalar loads, constants and builtin Boolean
operations establish safe evaluation here. Calls, user operators, arithmetic,
strings, floating inputs, array indexing and pointer dereferences stay quiet.
In particular, the rule does not move destructor-bearing expression temporaries
across assertion boundaries. AssertWarn is excluded because its runtime reports
and continues. User definitions named Assert and outer wrapper macros are also
excluded. Compiler macro identity, rather than spelling, determines the API.

The existing assertion provider owns source verification, macro occurrence
closure, condition ownership and publication. The new focused helper owns
Boolean shape and scalar evaluation checks. Its Boolean result is copied out of
an enabled-assertion query; no row identity survives index restoration. The
classifier clears its own failure text because the existing query carries a
failure label between validation stages. An early private test caught that
distinction; the corrected consumer was rebuilt and qualified.

## Compiler facts and reference

No fbc implementation change was required. Schema 27 already supplies builtin
macro definitions/invocations/arguments, original EX operands, typed E/NT
expressions and statement ownership. Missing or unavailable required evidence
is refused, with no source-text expression fallback.

The unchanged producer is
`build/include-order-work/compiler/fbc-include-order.exe`, SHA-256
`4168AE88B134115D26BC5B9AECCF84E3C1B5F2FA2A12CF22BD665CE2EA620F63`.
The consumer extends the sealed restricted-include READY
`1364467682D0C21387F5C1249DF94220B37454017B42EA591DC5A13CF022E82F`.

Ruff reference commit: `6f86f83bf58cbf80af51536c4b4e9de8697af177`.
The [original checker](https://github.com/astral-sh/ruff/blob/6f86f83bf58cbf80af51536c4b4e9de8697af177/crates/ruff_linter/src/rules/flake8_pytest_style/rules/assertion.rs)
and license are retained under `build/composite-assertion-work/upstream` with
`PIN01.json`. The FreeBASIC adaptation uses its native terminating assertion
contract and does not import pytest behavior or Python Boolean operators.

## Focused evidence

The direct receipt records nine cases with 49 exact findings: eight marked
sites on Win64, Win32 and Linux, text and binary models, fblite and deprecated
language modes, plus the verified small disabled-assertion query. Shadowed names
and wrapper macros remain quiet. Managed/effectful inputs and unsafe bitwise
forms are explicit negative controls.

Eleven damaged-model cases remove or invalidate capabilities, original
operators, operands, native types and macro arguments. Each refuses with zero
findings. A late missing operator proves that earlier advice is not published
partially.

Twelve actual executable checks cover passing conditions, first-clause failure
and second-clause failure in combined and split forms, with assertions enabled
and disabled. Enabled failures terminate with status 1 and identify the expected
expression. Disabled forms skip the conditions and complete. The private
producer compiles each BASIC source to an object; the installed SDK driver links
that actual object to accommodate the private driver's historical library-path
layout. It does not recompile BASIC with the installed parser. One output image
and object are reused throughout the runtime probe.

`COMPOSITE-ASSERTION-WORKFLOW01.json` records automatic requests, no-semantic
silence, advice-only behavior, physical suppression, included source, config
selection, jobs 1/4 parity, cold/warm cache behavior and exact parent assertion
parity. `COMPOSITE-ASSERTION-LINT01.json` records installed strict lint for every
owned BASIC source. Exact counts and image/source digests belong to the READY
manifest and those receipts.

The packet has 45 focused checks (nine direct, eleven damaged-model, twelve
runtime and thirteen workflow), plus two explicitly unaccepted inherited-refusal
controls. Strict source lint covers 23 BASIC files with zero errors and one
reviewed inherited advisory: the existing help text has a 416-character physical
line against a 400-character limit. The consumer build completed without
diagnostics or input drift and used 838 actual includes. Consumer SHA-256:
`D4FE44D7F6A6CBE596B6D5985AE33BEB3DDBC7871DB55C0FBF87C7443E8E4038`.

## Inherited disabled-assertion query limits

The existing provider enables disabled assertions in a secondary compilation
and requires identical selected uses, bindings and non-assertion program.
The small procedure fixture passes this guard. Two larger forms still refuse:
the mixed-body fixture and an assertion using module-scope variables. The parent
consumer reproduces refusals on these forms too. The new rule preserves that
guard and emits zero partial findings.

`PARENT-COMPLEX-DISABLED-REFUSAL01.json`, the workflow's complex-body refusal and
`COMPOSITE-ASSERTION-REPLAY-LIMITS01.json` retain the exact evidence. The latter
explicitly states `CoverageClaimed=false`. These are open compatibility limits,
not successful coverage of disabled assertions in those contexts. Do not mark
PT018 fully mapped from this packet alone. Primary enabled models can still
qualify the supported expression forms independently of that secondary query.

## Adoption boundary

The consumer adoption patch is a delta against the exact sealed parent graph.
The adoption receipt verifies git apply --check, actual scratch application and
all resulting postimage digests. Shared-source changes from other workers must
be preserved when composing that delta. No shared implementation was applied,
installed executable replaced, inventory row changed or coverage credit granted.
Dedicated integration owns composition, broader acceptance and disposition.

<!-- end of UPSTREAM-COMPOSITE-ASSERTION-HANDOFF.md -->
