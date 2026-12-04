# `performance-for-range-copy` FreeBASIC handoff

Date: 2026-10-16

Proposed rule: `FBL-PERF-003`

Status: private hard-rule implementation and product-backed qualification are
complete. Adoption, combined qualification, installation and inventory credit
remain owned by the dedicated integration task.

## Pinned upstream behavior

The LLVM implementation, header, documentation, test and license are pinned at
revision `015c205e01138984c9c46a92d5584eee426c4299` under
`build/for-range-copy-work/upstream`. `UPSTREAM-CLANG-TIDY.json` records their
paths and hashes.

- <https://github.com/llvm/llvm-project/blob/015c205e01138984c9c46a92d5584eee426c4299/clang-tools-extra/clang-tidy/performance/ForRangeCopyCheck.cpp>
- <https://github.com/llvm/llvm-project/blob/015c205e01138984c9c46a92d5584eee426c4299/clang-tools-extra/docs/clang-tidy/checks/performance/for-range-copy.rst>
- <https://github.com/llvm/llvm-project/blob/015c205e01138984c9c46a92d5584eee426c4299/clang-tools-extra/test/clang-tidy/checkers/performance/for-range-copy.cpp>

The upstream C++ check reviews range-based loops. It warns about expensive
copies when the loop variable can be a const reference, and supports
`WarnOnAllAutoCopies` and `AllowedTypes`. It excludes references, pointers,
cheap types, non-copy construction, mutation, unused variables, value-returning
iterators and macro-generated declarations.

FreeBASIC does not have the same range-loop or iterator model. The corresponding
safe opportunity is an iteration-local value initialized from the current
element of an indexed array traversal. The FreeBASIC policy is intentionally
narrower than the C++ checker.

## FreeBASIC contract

`FBL-PERF-003` is an explicit-only performance warning with no automatic fix.
It reports only when all of the following are compiler-proved:

- the source is a fixed, local, rank-one array;
- the target is a distinct loop-local scalar declared by an initializer;
- the initializer is the exact element `ArrayName(Counter)`;
- the loop walks exactly `LBound(ArrayName)` through `UBound(ArrayName)` with
  step 1, or the exact reverse traversal with step -1;
- the source array outlives the target and both have the same nonopaque
  procedure owner;
- source and target types match exactly;
- the copied type is a dynamic `String`, or a source UDT of at least 32 bytes
  with finalized layout and only recursively plain fields;
- the target has one declaration, is read at least once, is only read, and all
  of its references remain in the same loop;
- the array is neither address-exposed nor passed ByRef, and no array reference
  in the loop writes, read-writes or destroys its storage; and
- the target declaration, statement and initializer have physical nonmacro
  locations.

Plain UDT proof rejects unions, inheritance, vtables, user instance methods,
constructors, destructors, copy or assignment hooks, runtime array fields and
managed fields. The array index includes repeated fixed-bound records as shape
confirmation but rejects any runtime or multidimensional record.

`ERASE` needs special care because its source binding is classified as a read.
The consumer therefore indexes compiler-lowered calls to the five FreeBASIC
array destruction helpers and associates each call with its compiler-owned
statement. An array read in such a statement is destructive and makes the
candidate quiet. This is based on lowered call identity, not source spelling.

The diagnostic is:

> loop-local 'NAME' copies an element of 'ARRAY' on each iteration but is only
> read; bind it ByRef As Const to avoid the copy.

The consumer validates eleven required capabilities before analysis, uses
bounded symbol, binding, header and finding indexes, applies a global work
budget, stages all findings and publishes only after the complete root passes.
Missing, invalid or conflicting observations therefore produce an operational
failure and no `FBL-PERF-003` findings.

## Conservative exclusions

The rule deliberately stays quiet for dynamic, shared, static, referenced and
multidimensional arrays; partial, literal-bound, offset and strided ranges;
mutated counters; target mutation or escape; unused targets; source mutation,
escape or `ERASE`; preexisting aliases; fields and getters; cheap or managed
UDTs; UDTs with methods or lifecycle hooks; and macro-generated declarations.

Post-loop writes remain eligible because the proposed alias is scoped to one
iteration. `EXIT FOR` also remains eligible because it cannot extend that
lifetime. A macro that supplies the exact `LBound` query remains eligible, but
a macro-generated declaration does not have a safe physical edit site and is
excluded.

No `WarnOnAllAutoCopies` or type allowlist option is imported. The FreeBASIC
rule has a single conservative cost policy and must be explicitly selected.

## Semantic measurement

`for_range_copy_measurement.bas` and `measurement-win64.fbcsem` prove that the
current schema-27 producer already supplies every required fact:

- original array-element initializer and selected subscript identity;
- array rank, fixed/runtime shape and bound-query identities;
- selected FOR counter, start, limit and step expressions;
- block and statement ownership;
- declaration and binding locations with macro origins;
- source access roles and direct writes; and
- aggregate layout, field order and lifecycle identities.

The retained measurement model is SHA-256
`C893B8C3817DC048CD57E72FB07CAFE1267CB6B97325013B120272091AB235E8`.
No fbc source, observation schema or compiler image change was required.

## Frozen implementation and evidence

All files are relative to `build/for-range-copy-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_for_range_copy_rules.bi` | `9A5242DA4A45CBD252951250126ED1B7A87F1894C63CF660CF32CF8445274164` |
| `fb_linter_for_range_copy_product.bas` | `E83C1580EB3A238B64C4EE2CAF143F7BBD47017111EA3598D161DAD2C43947EF` |
| `fb_linter_semantic_contracts.bi` | `472547BA0115B609A39CB0BBD214EDDF3F45590EC1DEE435795A3AB31D818F54` |
| `fb_linter_rule_catalog.bi` | `087AF35879CA2484207200E2801AE515145747AB6E32BC7326E57E37B5C5018A` |
| `fb_linter_for_range_copy_candidate.exe` | `9A5246383D386F50A65EB6E777DAEA28750C7DC1704C2F96E666CBD13E322B94` |
| `for_range_copy_boundaries.bas` | `86922D163CD98BA26E5303B8EA89D04A331D9358D7FB48EC495CF62EE5B941AC` |
| `for_range_copy_measurement.bas` | `7256D268239EFDD746E3D0535B35825BA2914453E7CBBD91D06FE167427E2EF9` |
| `for_range_copy_suppression.bas` | `8FC6E8DC1FE2AA5D8691580E94EC1DACF3D89A4CE96AD2ADB781F0EA53322F3C` |
| `for_range_copy_runtime.bas` | `24867887A67AB91E8B259AEC2BAC1A58D51D9198B681DA004336268E3FD6C8B5` |
| `qualify_for_range_copy.py` | `AC32BB567AB1CE7CBCE392A75BF9F3F8A433EBD2254BA699A0EB3453022750F0` |
| `UPSTREAM-CLANG-TIDY.json` | `21433E12B08766FBBA7AC3FFEFB89AF5608D4AFE9815222046486FDA113A5B6A` |
| `FOR-RANGE-COPY-QUALIFICATION01.json` | `AA9D358E635FF32EC834C7B8C4D923CB4C4EDFED7904C3AE72EBB112B87E4F79` |
| `FOR-RANGE-COPY-SOURCE-LINT01.json` | `9EF915948A99AE0C08946E716DF057B796B861AF84C311F2E41856C0B2543C72` |
| `for-range-copy-win64.fbcsem` | `A2714D3B71A2EF022CF5F98B84E0D7069DBAE72B13545F9EEFFEC5D281EAB38D` |
| `for-range-copy-win32.fbcsem` | `1B5864948DCB66686F4B6C21786BA202C15FEC95F8EE0B4917A4D0103BF395A9` |
| `for-range-copy-linux.fbcsem` | `466A60142DC9D807175543072D3CAEA123BE4980CBBFD9A52577814BF019F878` |
| `for-range-copy-suppression-win64.fbcsem` | `2CDF79A656BA29B57B586A99394BEA4548062886DD384A2BA96162B258B8552C` |

The private product was built from these unchanged shared snapshots:

| Shared input | SHA-256 |
| --- | --- |
| `src/fb_linter.bas` | `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998` |
| `src/fb_linter_rule_catalog.bi` | `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514` |
| `src/fb_linter_semantic.bi` | `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305` |
| `src/fb_linter_semantic_contracts.bi` | `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7` |

The current schema-27 producer is `1.20.5`, SHA-256
`4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977`.
The installed compiler used for the runtime check is SHA-256
`4BCCE8096FB99F75AAEA6C9EF732DB50B70AB990ABB86E912F55533CF2FF5D19`.

## Qualification result

`FOR-RANGE-COPY-QUALIFICATION01.json` is a product-backed pass:

- Win64, Win32 and Linux each report the same exact eight warning sites;
- jobs 1 and jobs 4 produce identical records on all three targets;
- 24 negative procedures stay quiet, covering mutations, aliasing, escape,
  destruction, storage classes, range shapes, dimensions, cost and lifecycle;
- the default profile and `--no-semantic` do not guess;
- line-local suppression removes the warning and `--no-suppressions` restores
  it;
- `--fix --show-fixes` leaves the source hash unchanged;
- changing `array-subscript-inputs` or `scalar-for-bound-inputs` to unavailable
  yields exit 2, `model-invalid`, `accepted=false` and zero findings;
- changing the valid partial `source-access-roles` contract to unavailable
  yields exit 2, one operational error and zero findings before publication;
- the explanation and one 697-entry catalogue registration are present;
- copy and `ByRef As Const` versions produce the same checked `String` total 14
  and large plain UDT total 33; and
- the shared input hashes are identical before and after qualification.

The installed `.244` linter reports `files=5 errors=0 warnings=0 info=0` for
the authored consumer and fixtures under strict source lint with suppressions
explicitly honored. Transient generated C, object, assembly, runtime and
damaged-model files are absent. One candidate image, three target models, one
suppression model and the smaller measurement model are retained.

## Integration sequence

The dedicated integration task should use `FOR-RANGE-COPY-READY01.json` as its
entry manifest and make only these changes in the current combined checkpoint:

1. Reverify the READY manifest and current shared-input hashes.
2. Copy `fb_linter_for_range_copy_rules.bi` into `src` unchanged.
3. Include it immediately after `fb_linter_array_base_rules.bi`.
4. Dispatch `RunForRangeCopyChecks` immediately after `RunArrayBaseChecks` for
   each accepted semantic root.
5. Register `FBL-PERF-003` in category `performance`, warning severity and
   explicit-only activation.
6. Add the explanation from the private product snapshot.
7. Add the `FBL-PERF-` family name only if another integrated performance
   packet has not already done so.
8. Add `FBL-PERF-003` to `SemanticContractRulesEnabled` under the
   `SelectedRuleCount > 0` gate.
9. Do not copy the private main, catalogue, semantic reader or contract
   snapshots wholesale. They are proof scaffolding against the pinned base and
   would discard concurrent integration work.
10. Rerun `qualify_for_range_copy.py` against the combined candidate, then run
    the combined and installed acceptance owned by integration.
11. Update the upstream inventory only after combined and installed acceptance.
    This private packet claims no closure credit.

## Shared-state disposition

This lane changed no shared linter source, compiler source, reader, catalogue,
inventory, build input or installed image. Only its coordination reservation,
private packet and this handoff were updated. The dedicated integration task
retains exclusive ownership of promotion.

<!-- end of UPSTREAM-FOR-RANGE-COPY-HANDOFF.md -->
