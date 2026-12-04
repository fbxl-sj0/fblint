# clang-tidy unnecessary-value-param handoff

Date: 2026-10-16

Owner: hard-rule worker

Integration owner: dedicated integration task

## Result

The private packet implements a compiler-backed FreeBASIC counterpart to
clang-tidy `performance-unnecessary-value-param` under proposed explicit-only
ID `FBL-PERF-002`.

It reports an expensive explicit `ByVal` formal only when the accepted model
proves that this native spelling is a safe interface recommendation:

```freebasic
ByRef ValueText As Const String
```

The first boundary covers dynamic `String` values and source-defined,
lifetime-trivial UDTs of at least 32 bytes. The advice is diagnostic-only.
No declaration or call site is edited.

## Safety proof

The consumer uses compiler-owned procedure and formal identities, original
declaration spans, declaration-kind counts, formal passing modes, exact
procedure attributes, complete binding access roles, direct-write summaries,
call nodes, source-call bindings, procedure-object references, aggregate
layout and lifecycle contracts, and opaque-body markers.

A report requires all of the following:

- one private source `Sub` or `Function` definition and no prototype
- an explicit physical `ByVal` formal with one definition and at least one read
- no public, external, exported, overloaded, operator, property, virtual,
  abstract or instance-method surface
- no procedure-address or other non-call reference to the procedure
- no parameter write, read-write, address observation or ByRef escape
- no source storage write in the procedure body
- no nested call except the compiler-resolved, zero-copyback `fb_StrLen`
  query used to read a dynamic String length
- no opaque assembly or literal backend code
- a dynamic String, or a finalized source UDT of at least 32 bytes with no
  inheritance, union layout, runtime array, managed field, constructor,
  destructor, copy hook, assignment hook, virtual table or instance method

These restrictions retain the original ABI boundary outside one closed private
procedure, preserve overload and callback behavior, and prevent a const alias
from observing caller storage after a nested effect. Exact `fb_StrLen` identity
comes from the compiler model, not source spelling. Every other runtime,
intrinsic, direct or indirect call is conservatively refused.

## Qualified behavior

`unnecessary_value_param_boundaries.bas` contains three exact findings at
lines 44, 48 and 52:

- a read-only private dynamic String function parameter
- a read-only private dynamic String subroutine parameter
- a 64-byte lifetime-trivial UDT parameter

The remaining controls stay quiet. They cover direct mutation, ByRef escape,
address observation, an unused formal, public ABI, nested source and runtime
calls, procedure-address use, prototypes, overloads, methods, optional
formals, cheap and pointer values, managed and behavioral UDTs, macro-generated
declarations and opaque assembly.

`UNNECESSARY-VALUE-PARAM-QUALIFICATION01.json` records:

- Win64, Win32 and Linux text models with the same ordered findings
- Win64 jobs 1 and 4 parity
- line-local suppression and forced-unsuppressed behavior
- zero source-only semantic findings
- atomic refusal when source-access contracts are unavailable
- one private catalogue occurrence
- native ByVal and const-ByRef result parity ending in
  `UNNECESSARY_VALUE_PARAM_RUNTIME_PASS`

Every successful semantic case accepts schema 27 and has zero operational
errors. Five authored FreeBASIC files pass the installed strict nonsemantic
linter at 0 errors, 0 warnings and 0 info.

## Upstream pin

`UPSTREAM-CLANG-TIDY.json` pins LLVM revision
`87141574f4ad37236410f7534f17f358009e5f1b` and SHA-256 values for the
checker implementation, header, upstream test and rule documentation.

The FreeBASIC adaptation retains the upstream expensive-type and immutable-use
requirements. It is intentionally narrower than clang-tidy's C++ checker: it
does not suggest moves, rewrite redeclarations, accept public interfaces,
maintain an allowed-type option, or infer safety across arbitrary calls.

## Integration inputs

Private work directory: `build/unnecessary-value-param-work`

Product module:

- `fb_linter_unnecessary_value_param_rules.bi`
- SHA-256 `0454A92BAD2E3DE24FDC8E2C03A7A97698D364F7A2229DD69DBE8D235502AB89`

Private candidate:

- `fb_linter_unnecessary_value_param_candidate.exe`
- SHA-256 `D8B84D5148B7DBE0269C071512C440254051B3E9AAD7F86A313221B03BDB4BAE`

Primary qualification receipt:

- `UNNECESSARY-VALUE-PARAM-QUALIFICATION01.json`
- SHA-256 `2505A8B8C2B19A346478EACFC4D353BBAB786636D561FFC6B98B9D30D8B5BBC3`

Installed source-lint receipt:

- `INSTALLED-SOURCE-LINT01.json`
- SHA-256 `95B08E09EA09DB1D7E11A7A47FC4EDF1532705FA33964CAA05A470D0FD2E6932`

Upstream pin:

- `UPSTREAM-CLANG-TIDY.json`
- SHA-256 `5E8EF802F239971C473F0A40244A8780392936C417294059343851B6A1D3AE41`

Retained real Win64 model and diagnostics:

- `unnecessary-value-param-win64.fbcsem` SHA-256
  `592F355449DCAE5437C8276D4CEE6CB0C72FC18C4DC5DFE1E7F636F02F15394F`
- `unnecessary-value-param-win64.fbcdia` SHA-256
  `4DA81CACD0F6A2AF604ACA6D4DC001132387C1BB4334978553AF16D3B06E290A`

The Win32 and Linux models are retained alongside their hashes in the primary
receipt. The private shell and catalogue are mechanically derived from the
frozen array-delete packet. The private catalogue adds only `FBL-PERF-002`.
The private contract reader adds only its selected-rule retention gate.

## Shared-input proof

The following shared hashes were unchanged after qualification:

- `src/fb_linter.bas`: `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998`
- `src/fb_linter_semantic.bi`: `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305`
- `src/fb_linter_semantic_contracts.bi`: `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7`
- `src/fb_linter_rule_catalog.bi`: `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514`
- installed `fb_linter.exe`: `BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`
- semantic compiler: `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`

Schema 27 already supplies every required fact. No FBC, semantic producer,
shared reader, shared linter or installed-image change is justified.

## Integration notes and remaining boundary

Dedicated integration should copy the product module to `src`, add its include
and `FblintRunContextRule(RunUnnecessaryValueParamChecks, FilePath)` dispatcher
call, add `FBL-PERF-002` to the generated catalogue and explanation metadata,
and add the selected-rule retention line to
`SemanticContractRulesEnabled()`. The module explicitly includes the formal
span and parameter API index dependencies. Combined qualification must use the
integration task's current shared inputs.

The detailed inventory did not yet contain a
`performance-unnecessary-value-param` row when this packet was reserved.
Dedicated integration should add the exact pinned rule and disposition instead
of crediting an unrelated row.

The initial disposition should remain partial after adoption. This packet does
not cover public APIs, prototypes, methods, overload sets, callbacks, functions
with arbitrary nested calls, asynchronous caller mutation, managed UDTs,
arrays, cheap aggregates, UString, configurable allowed types, move suggestions
or automatic signature and call-site edits.

Dedicated integration owns shared adoption, combined and installed acceptance,
promotion and inventory credit. No shared adoption or whole-linter claim is
made here.

<!-- end of UPSTREAM-UNNECESSARY-VALUE-PARAM-HANDOFF.md -->
