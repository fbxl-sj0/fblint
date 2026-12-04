# clang-tidy unnecessary-copy-initialization handoff

Date: 2026-10-16

Owner: hard-rule worker

Integration owner: dedicated integration task

## Result

The private packet implements a compiler-backed FreeBASIC counterpart to
clang-tidy `performance-unnecessary-copy-initialization` under proposed
explicit-only ID `FBL-PERF-001`.

It reports a direct local copy only when the current semantic model proves
that replacing the copied variable with this native spelling preserves every
supported observation:

```freebasic
Dim ByRef As Const SomeType CopyValue = SourceValue
```

The first boundary covers dynamic `String` values and source-defined,
lifetime-trivial UDTs of at least 32 bytes. The advice is diagnostic-only.
No automatic edit is offered.

## Safety proof

The consumer uses original initializer expressions, compiler-bound symbol
identities, exact local storage attributes, declaration ownership, lexical
scope ancestry, complete per-binding access roles, direct-write summaries,
aggregate layout and lifecycle contracts, and opaque-body markers.

A report requires all of the following:

- the source and target are distinct source locals of exactly the same type
- the initializer is a direct variable expression, not a computed value,
  field, dereference, conversion or call result
- both locals have one physical, non-macro declaration
- the source scope is the target scope or one of its ancestors
- both locals belong to the same non-opaque procedure
- every source and target reference has a compiler access role and every role
  is `read`
- neither local has a direct source write, address observation or ByRef escape
- the target has at least one read, so the rule does not replace an unused-copy
  diagnostic
- a UDT has finalized layout, no inheritance, union layout, runtime array,
  managed field, constructor, destructor, copy hook, assignment hook, virtual
  table or user instance method

These restrictions preserve later values, source lifetime, observable object
identity and cleanup behavior for the accepted boundary. Dynamic strings use
the same proof except that their runtime-managed representation is the cost
being avoided. A source write anywhere in the procedure is deliberately
refused, even if a narrower flow proof could show that the write happens only
before the copy.

## Qualified behavior

`unnecessary_copy_boundaries.bas` contains three exact findings at lines 50,
58 and 65:

- a read-only dynamic String copy
- the same copy in a nested scope whose source outlives it
- a 64-byte lifetime-trivial UDT copy

Seventeen controls stay quiet. They cover target and source writes, target and
source ByRef escape, target and source address observation, an unused target,
a ByRef parameter source, a computed initializer, a cheap UDT, a managed UDT,
a UDT with a user method, an escaped large UDT, a macro declaration and an
opaque assembly procedure. The smaller probe supplies equivalent focused
String and UDT checks.

`UNNECESSARY-COPY-QUALIFICATION01.json` records:

- Win64, Win32 and Linux text models with the same ordered findings
- Win64 jobs 1 and 4 parity
- line-local suppression and forced-unsuppressed behavior
- zero source-only semantic findings
- atomic refusal when source-access contracts are unavailable
- one private catalogue occurrence
- a native runtime comparison ending in `UNNECESSARY_COPY_RUNTIME_PASS`

Every successful semantic case accepts schema 27 and has zero operational
errors. Six authored FreeBASIC files pass the installed strict nonsemantic
linter at 0 errors, 0 warnings and 0 info.

## Upstream pin

`UPSTREAM-CLANG-TIDY.json` pins LLVM revision
`87141574f4ad37236410f7534f17f358009e5f1b` and SHA-256 values for the
checker implementation, header, upstream test and rule documentation.

The FreeBASIC adaptation retains the upstream requirements that the copied
type be expensive, that the new local be used only as const, and that a local
initializer remain immutable. It is narrower than clang-tidy's C++ checker:
it does not infer reference-returning calls, configure allowed type lists or
delete unused declarations.

## Integration inputs

Private work directory: `build/unnecessary-copy-work`

Product module:

- `fb_linter_unnecessary_copy_rules.bi`
- SHA-256 `19F78BB411DEC816C908FE0FA75E2B38DB60F420C70EDAB1150011ECF4782B19`

Private candidate:

- `fb_linter_unnecessary_copy_candidate.exe`
- SHA-256 `29B1B49C2E989136BA3965B15AD1761918C7AE081673E7F19857B5B252A9FB1B`

Primary qualification receipt:

- `UNNECESSARY-COPY-QUALIFICATION01.json`
- SHA-256 `76FCB5120DBC267D0BE674E49D8BF21F3D0218DE8321016AE484A687F4565452`

Installed source-lint receipt:

- `INSTALLED-SOURCE-LINT01.json`
- SHA-256 `CEED9C8752074CC48CA737EE6A34EC9E2728838BE27C8CE3176CFF4503432C60`

Upstream pin:

- `UPSTREAM-CLANG-TIDY.json`
- SHA-256 `3A680AD9BB641761D3616DB3129B51166EEE9AE60B9087FC770A5F85A6645B43`

Retained real Win64 model and diagnostics:

- `unnecessary-copy-win64.fbcsem` SHA-256
  `3F1903A1DD196028DC31C8DB9760FDAF827ED5A9DA9CAD55255F591D44F8D86E`
- `unnecessary-copy-win64.fbcdia` SHA-256
  `F0ED398E999AA21AF698DC65E725D302F502C85AA98D59B16B3430609B24D0BB`

The Win32 and Linux models are retained alongside their hashes in the primary
receipt. The private shell and catalogue are mechanically derived from the
frozen array-delete packet. The private catalogue adds only `FBL-PERF-001`.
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
and `FblintRunContextRule(RunUnnecessaryCopyChecks, FilePath)` dispatcher call,
add `FBL-PERF-001` to the generated catalogue and explanation metadata, and
add the selected-rule retention line to `SemanticContractRulesEnabled()`.
Combined qualification must use the integration task's current shared inputs.

Inventory row 519 should remain partial after adoption. This packet does not
cover immutable reference-returning functions, direct copies from fields or
pointers, flow-sensitive writes that occur only before the copy, safe const
ByRef calls, managed UDTs, arrays, cheap aggregates, UString, interprocedural
alias proof, configurable allowed types or automatic removal of unused copies.

Dedicated integration owns shared adoption, combined and installed acceptance,
promotion and inventory credit. No shared adoption or whole-linter claim is
made here.

<!-- end of UPSTREAM-UNNECESSARY-COPY-HANDOFF.md -->
