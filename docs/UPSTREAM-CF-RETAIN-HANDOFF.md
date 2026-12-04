# Core Foundation Retain/Release Rule Handoff

Date: 2026-10-17

Status: ready for dedicated integration

## Scope

This packet implements the FreeBASIC-applicable portions of LLVM's
`clang-analyzer-osx.cocoa.RetainCount` and
`clang-analyzer-osx.coreFoundation.CFRetainRelease` checks as two explicit-only
rules:

- `FBL-LIFE-004`: path-sensitive Core Foundation ownership balance, unowned
  release, repeated release, and use after final release.
- `FBL-API-034`: null paths reaching `CFRetain`, `CFRelease`,
  `CFMakeCollectable`, or `CFAutorelease`.

The implementation is in
`build/cf-retain-work/fb_linter_cf_retain.bi`. The dry-run-checked integration
patch is `build/cf-retain-work/cf-retain-linter.patch`.

## Contract

The consumer requires accepted schema-27 facts, exact compiler-selected
bodyless C identities, compatible pointer signatures, source assignment
targets, selected original arguments, source bindings, complete procedure
flow, and an exact compiler target in the `darwin` family. It does not infer an
API from source spelling.

Create/Copy-style CF, CG, and CV pointer-returning functions start at ownership
count 1. Other pointer-returning functions in those families start borrowed.
The bounded state machine follows local scalar pointer aliases, zero guards,
retain/release count transitions, branch joins, procedure exits, and exact
physical call locations. Nonlocal stores and unknown external ownership
contracts stop local tracking. `CFAutorelease` transfers responsibility beyond
the modeled local pool boundary. Opaque flow, ambiguous sites, missing
capabilities, excessive aliases, counts, paths, or work budgets refuse without
partial publication.

The packet intentionally does not claim Objective-C messages, ARC, global or
field aliasing, callback ownership, autorelease-pool drain ordering, or native
Darwin execution. No automatic fix is offered.

## Qualification

`build/cf-retain-work/CF-RETAIN-QUALIFICATION01.json` records eight focused
cases:

- lifetime-only Darwin: 5 exact findings;
- null-only Darwin: 14 exact findings;
- combined Darwin: 19 exact findings;
- win64 and Linux models: quiet;
- body and ABI identity control: quiet;
- honored physical suppressions: quiet;
- malformed required capability: zero findings, one operational error, exit 2.

The fixtures cover balanced ownership, a direct leak, a conditional leak,
double release, use after release, borrowed release, retained borrowed values,
local aliases, direct null arguments, a literal-zero alias, and null guards.
The installed `.244` linter reports zero source findings across the consumer
and three FreeBASIC fixtures with semantic compilation disabled. The candidate
compiled with `-w all` and the adoption patch passes `git apply --check` against
the pinned shared inputs.

No compiler change is required. The existing accepted model contains every
fact used by the implementation.

## Pinned inputs

- LLVM commit: `58a9fdbe0bc1e90eae0df71992bd2b4ea3223b11`
- installed linter: `30B217D31A7BE91A6C486B772C6F9630CAD2E6E44FA180C845B85E45B4FFF867`
- semantic compiler: `4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977`
- shared main: `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998`
- shared catalogue: `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514`
- shared semantic reader: `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305`
- shared semantic contracts: `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7`
- private consumer: `D198D4DD197AD8C3D6C525D72737871EB8E5A65E84B700ED8B396A05491B378F`
- private candidate: `480291912E2F25BA8F05AC08402D7AB7137E705E62DD1FA10B4DE577636828D5`
- adoption patch: `58E051769D0EC9249B0A136E3BEC2A7F1C034A14C7D0563723FA06BCB14BF1C0`

The official reference files and their hashes are listed in
`build/cf-retain-work/UPSTREAM-LLVM.json`.

## Integration boundary

The dedicated integration task owns copying the consumer into `src`, applying
or reproducing the three small shared hooks, resolving catalogue count/order
against other packets, rebuilding the combined candidate, broad qualification,
inventory credit, and installation. This packet changes none of those shared
surfaces and claims no inventory closure before that work succeeds.

<!-- end of UPSTREAM-CF-RETAIN-HANDOFF.md -->
