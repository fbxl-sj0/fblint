# `bugprone-unhandled-code-paths` FreeBASIC handoff

Date: 2026-10-16

Proposed rules:

- `FBL-CASE-015` for the check's default missing-`CASE ELSE` behavior
- `FBL-CF-016` for the check's optional `WarnOnMissingElse` behavior

Status: private hard-rule implementation and product-backed qualification are
complete. Adoption, combined qualification, installation and inventory credit
remain owned by the dedicated integration task.

## Inventory correction

The current upstream inventory maps this clang-tidy rule to `FBL-RET-001` and
describes function-result path coverage. That is not the pinned upstream
behavior. `FBL-RET-001` should not be treated as this rule's implementation.

The default upstream check reviews non-enum integral `switch` statements with
more than one label, no `default`, and fewer labels than the selector's value
domain. The independently configured `WarnOnMissingElse` option reviews an
`if`/`else if` chain whose final `else if` has no `else`. This packet keeps the
two upstream behaviors independently selectable.

## Pinned upstream behavior

The exact LLVM inputs are pinned at revision
`612f6ded5b7a359d041afcb3f6ffe415fc97b1c1` in
`build/unhandled-code-paths-work/upstream`. `UPSTREAM-CLANG-TIDY.json` records
their URLs and hashes.

- <https://github.com/llvm/llvm-project/blob/612f6ded5b7a359d041afcb3f6ffe415fc97b1c1/clang-tools-extra/clang-tidy/bugprone/UnhandledCodePathsCheck.cpp>
- <https://clang.llvm.org/extra/clang-tidy/checks/bugprone/unhandled-code-paths.html>
- <https://github.com/llvm/llvm-project/blob/612f6ded5b7a359d041afcb3f6ffe415fc97b1c1/clang-tools-extra/test/clang-tidy/checkers/bugprone/unhandled-code-paths.cpp>
- <https://github.com/llvm/llvm-project/blob/612f6ded5b7a359d041afcb3f6ffe415fc97b1c1/clang-tools-extra/test/clang-tidy/checkers/bugprone/unhandled-code-paths-else.cpp>

Upstream counts C/C++ labels because duplicate labels and source ranges are not
valid there. FreeBASIC permits `CASE` ranges and distinct spellings that select
the same Boolean value. Counting alternatives would therefore both warn on a
complete range and miss duplicated Boolean values. `FBL-CASE-015` instead uses
the existing compiler-selected interval engine to ask whether the actual
selector domain is covered.

## FreeBASIC contracts

Both rules are explicit-only warnings and offer no automatic rewrite.

`FBL-CASE-015` reports a physical, direct non-enum integer variable selector
only when it has more than one explicit alternative, no `CASE ELSE`, a complete
accepted comparison model, and at least one value outside the union of selected
`CASE` intervals. It supports value alternatives, `TO` ranges and `IS`
relations using target-selected widths, signedness and Boolean representation.
It does not guess about strings, floating point, enums, calls, members,
generated selectors, unknown constants or incomplete lowering.

The diagnostic is:

> Integer Select Case leaves compiler-proved selector values uncovered; add an
> explicit Case Else fallback.

`FBL-CF-016` reports the final physical `ELSEIF` header of a block chain with
at least two arms and no final `ELSE`. Simple `IF`, inline `IF`, complete nested
chains and macro-generated arms stay quiet. The complete compiler-owned arm
index prevents an inner chain from being confused with its outer owner.

The diagnostic is:

> If/ElseIf chain has no final Else path; add an explicit Else branch, which may
> be empty with an intent comment.

The consumer validates all required capabilities before analysis, bounds its
indexes and interval work, stages findings, resolves every physical report site
before publication, and publishes only after the whole root fits the finding
budget. Missing or malformed contracts therefore produce an operational
failure and zero rule findings.

## Frozen implementation and evidence

All files are relative to `build/unhandled-code-paths-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_unhandled_code_paths.bi` | `47B74935C881587CFE216AFDB53D10099DEDB380C6835AE3AE7B3D9DAB2FD1C1` |
| `fb_linter_unhandled_paths_product.bas` | `B5B37DFC78D92BE7D47732AFBCDF6B0E9F4B4C18980A0F163B845B22D6C2192A` |
| `fb_linter_semantic.bi` | `235FCE7A7A0AF80D56B9BB66076FC5CBCE295AF01297CD866295747A66DFA0F7` |
| `fb_linter_semantic_contracts.bi` | `1F13A79D7FD146AFE2773EB0EA1B57CBED7A740BAB97D2F69F262CE4D2A75F09` |
| `fb_linter_rule_catalog.bi` | `606058BBF6F906C5BC161B88B1EBF78E9896F61CE5B109D3C14C1E4A4E13FB17` |
| `fb_linter_unhandled_paths_candidate.exe` | `63C1EC34CD8823C23B6DBFFA34EA7DCCD749D98E3771FA423CCE9BAC3F19FDFE` |
| `unhandled_code_paths_probe.bas` | `2AA53B235C7E70585882CD819276F6B06718875C0D748E0369C46ABE33A56178` |
| `unhandled_code_paths_suppression.bas` | `AA5B09E6CF7B35F64C9CF8DD5C239B04FF32F20C7CC3FF3036BA7FC738A1CA7E` |
| `qualify_unhandled_code_paths.py` | `2FF735DD615F16CE427E9974F77327D50A7003A57C5BF41A4FBC1A6702C8EBD1` |
| `UNHANDLED-CODE-PATHS-QUALIFICATION01.json` | `42B674FB7250F031AA580DF8F40EA864104CDD3194377312B726BDB52C21155E` |
| `UNHANDLED-CODE-PATHS-SOURCE-LINT01.json` | `DFF193C81C3451C2146079CC35A99E97D56C17D3E87C1BCF81AC2F815FEA1C8A` |
| `unhandled-code-paths-win64.fbcsem` | `A3E4D467A6554F5E746A26FC5BD9CA443B5CC78CB9B977F9A78778D009880959` |
| `unhandled-code-paths-win32.fbcsem` | `B895213DDF27A8E23299A8DC2ACC2843C6E769C7E311FE248887D28DFD8C5467` |
| `unhandled-code-paths-linux.fbcsem` | `9C3111931923875A6BC3404A4CE340174DD3DFDC707959C745A9553F80A1CE1C` |
| `unhandled-code-paths-suppression-win64.fbcsem` | `9778680FA971D098E9A91B92ACE5C48378FAE0B1DE7A69CE14D8332D3EEDA80D` |
| `UPSTREAM-CLANG-TIDY.json` | `150B89B4DECFA0EEEF0DA76323A24A1FEA515A188874DCFF24C4E35049AAF20F` |

The actual private product image uses these exact unchanged shared snapshots:

| Shared input | SHA-256 |
| --- | --- |
| `src/fb_linter.bas` | `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998` |
| `src/fb_linter_rule_catalog.bi` | `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514` |
| `src/fb_linter_semantic.bi` | `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305` |
| `src/fb_linter_semantic_contracts.bi` | `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7` |

The current semantic compiler is producer `1.20.5`, SHA-256
`4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977`.
It already exports complete SELECT inputs, selected comparison lowering,
target numeric widths, bound selector symbols, IF arms, physical locations and
macro origins. Measurement found no missing compiler fact, so no fbc source or
compiler image change was made.

## Qualification result

`UNHANDLED-CODE-PATHS-QUALIFICATION01.json` is a product-backed pass:

- Win64, Win32 and Linux each report exactly three `FBL-CASE-015` and two
  `FBL-CF-016` warnings;
- jobs 1 and jobs 4 produce identical records on all three targets;
- the 15 negative constructs stay quiet, including complete integer and
  Boolean domains, complete `UBYTE` ranges, signed `IS` partitions, explicit
  fallbacks, single alternatives, enums, strings, calls, members, inline IF,
  nested ownership and macro-generated SELECT/IF structures;
- duplicate Boolean spellings do not fake complete coverage;
- each rule works when selected alone;
- the default profile and `--no-semantic` do not guess;
- line-local suppression works for both rules and `--no-suppressions` restores
  both findings;
- independently changing `select-case-inputs` or `if-arm-inputs` to unavailable
  yields exit 2, `model-invalid`, `accepted=false` and zero findings;
- both explanations are registered; and
- the probe compiles with the installed compiler and prints `23`.

The installed `.244` linter reports `files=3 errors=0 warnings=0 info=0` for
the authored consumer and two fixtures. No unrelated broad test was repeated.
Transient generated C, object, assembly, runtime and damaged-model files were
removed. The three target models and one suppression model are the only large
retained qualification artifacts.

## Integration sequence

The dedicated integration task should use `UNHANDLED-CODE-PATHS-READY01.json`
as the entry manifest and perform only these shared changes in its current
combined checkpoint:

1. Reverify the manifest and current shared-input hashes before adoption.
2. Copy `fb_linter_unhandled_code_paths.bi` into `src` unchanged.
3. Include it immediately after `fb_linter_case_rules.bi`.
4. Dispatch `RunUnhandledCodePathChecks` immediately after
   `RunCaseRuleChecks` for each accepted semantic root.
5. Register `FBL-CASE-015` in category `case` and `FBL-CF-016` in category
   `control-flow`, both warning severity and explicit-only activation.
6. Add the two explanations from the private product snapshot.
7. Add both IDs to `SemanticContractRulesEnabled` under the
   `SelectedRuleCount > 0` gate.
8. Add only `FBL-CASE-015` to `SemanticConstantRulesEnabled`; the IF rule does
   not consume numeric constant facts.
9. Do not copy the private main, catalogue, semantic reader or contract
   snapshots wholesale. They are proof scaffolding against the pinned base and
   would discard concurrent integration work.
10. Rerun `qualify_unhandled_code_paths.py` against the combined candidate,
    then run the combined and installed acceptance owned by integration.
11. Correct the clang-tidy inventory mapping only after combined and installed
    acceptance. This private packet claims no closure credit.

## Shared-state disposition

This lane changed no shared linter source, compiler source, reader, catalogue,
inventory, build input or installed image. Only the coordination ledger and
this private packet were updated. The dedicated integration task retains
exclusive ownership of promotion.

<!-- end of UPSTREAM-UNHANDLED-CODE-PATHS-HANDOFF.md -->
