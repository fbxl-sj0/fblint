<!-- Project: fb-linter upstream audit
File: UPSTREAM-SINGLE-USE-HANDOFF.md
Purpose: Hand off the qualified internal-procedure source-use policy.
Responsibilities: Scope, stable inputs, focused evidence and integration hooks.
This file intentionally does NOT claim installed acceptance or inventory closure.
-->

# Single-use procedure handoff, 2026-10-15

Ready for combined integration: Clippy `single_call_fn`, proposed explicit-only
informational FBL-DATA-010. Installed .241 has 591 open: 315 deferred and
276 partial. This target remains deferred until combined and installed
acceptance; accepting it would make 590 open.

## Policy and native evidence

The [original Clippy matcher](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/single_call_fn.rs)
counts resolved expression paths to local functions, not runtime invocation
frequency. It excludes exported APIs by default and procedures without bodies,
and acknowledges the readability and signature value of named helpers.
The FB policy preserves that advisory boundary and offers no fix.

Count accepted B references plus MR symbol-reference occurrences through
canonical identities, saturating at two. Prototypes are not uses, overloads
remain separate, and function-result assignments are not calls. Addresses,
recursion and unevaluated queries count. One callback address can execute
repeatedly without becoming multiple written uses.

Candidates require source SUB/FUNCTION bodies and actual internal linkage.
PRIVATE bit 0x40 is not UDT private accessibility bit 0x200000: private-access
members can still be externally linkable. Public, exported, external, alias
and library interfaces are excluded. Opaque assembly/backend text makes the
context quiet because it can name symbols outside B/MR. Test names have no
special meaning.

The existing native call index supplies an independent original-call lower
bound, accounting for selected snapshots and ambiguity. Lowered calls without
original expression mappings cannot add to that bound and do not invalidate
otherwise complete bindings, including recursive SUB calls. Original OFFSET
expressions cover addresses even when folding removes their lowered nodes.
Group/cast observations are not counted again. Contradictions refuse atomically.

Sites come from ABI definition headers and matching declarations, not forward
prototypes. Generated definitions retain the macro invocation site. FILE
identities are verified; capabilities, traversal, sites and publication are
bounded. There is no source-only fallback.

The owner's SOURCE-CALL-MACRO-CURRENT-PROBE01 records a separate missing
call-to-binding relation in B73. This rule does not use it. EDGES04 explicitly
checks macro-defined recursive helpers' B/MR totals of one and two. These
are source-use facts, not call-graph closure. Preserve the owner's reservation.

## Frozen inputs

Six inputs under `C:\fblint\build\single-use-work`:

| File | SHA-256 |
| --- | --- |
| fb_linter_single_use.bi | 28D4A30F55D7C647BBEA8A82EEA7FF9F0FDB6AAC8F878F654345231A4E64FDC1 |
| test_single_use.bas | B576CDF880B9F6D23A43A1E93962C4341DBFFBEAE8F993AAB3912B5FC642A0D7 |
| test_single_use_edges.bas | FF8C7309A56E2A66F0A7DDABDD0F37FB81193AA58DFB5416B26106D515208A94 |
| qualify-single-use.py | 9B5DB87FDFFC34DEB9110F7ACEA4FF7D46693F78944B142A820B5B9BA0A553B4 |
| qualify-single-use-edges.py | 3E01B649913BB1E3BED7F999E2B786E3343E2015DBF2CD7002D7F930E3D70029 |
| qualify-single-use-policy.py | 2878B1663E7193F5C04CB549CB065E291065C5194D216DF137587293517406AE |

Fixed private `fb_linter_single_use_candidate.exe` SHA-256:
`4BE5BAE75FB7028F3B7AD875172B0283E40448E86CAD353DDC5F4332C24FEAC2`.
Existing `bin/fbc-semantic.exe` SHA-256:
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
No compiler, shared reader/main/catalog/version or installed image changed.
Historical inspect-single-use.py is not an integration input. All temporary
scratch directories were removed automatically; one candidate image remains.

## Focused qualification

All 32 controls pass against that image with zero final receipt-pin drift:

- SINGLE-USE-QA05.json: 20 CLI controls, 16 independent models, eight baseline
  sites. Jobs 1/4, no fix, compilerless quiet, live compiler, Linux/Win64/Win32/
  FreeBSD/DOS frontend contexts, four dialects, five BOM encodings, renaming,
  #LINE and suppression.
  SHA-256 5BFF1093C4AF049F5507EC02B372A7CAA5B9C6B6293554B1397C569369839209.
- SINGLE-USE-EDGES04.json: six exact definition sites and four atomic refusals.
  Prototypes, namespaces, callbacks, address wrappers, generated definitions,
  macro recursion, folded addresses, externally linkable members and imported
  aliases. Deleted macro/address references, missing ABI policy and unavailable
  ABI capability refuse without findings.
  SHA-256 F4A67D37A54ED8BF417F1CBBEB301E5141D628805381FA4C88EDE48D457BA1FA.
- SINGLE-USE-POLICY01.json: seven explanation, default opt-in, physical include,
  empty, unavailable-capability, opaque assembly and stale-source controls.
  SHA-256 802A3B4926693B24A9AACBCFD4F01DD220FB1B2DAABBA4804DF1BC176E597CAA.
- SINGLE-USE-QA05-BUILD.json: clean warning-enabled O0/-exx/-mt build and zero
  frontend, later and final live shared-source drift.
  SHA-256 3258D1B1BB11F7C6018FE79C1F2093549825AB40CB22AFDEE0AB6F1161C6B21B.

Strict static lint of all three BASIC inputs has zero findings. An earlier
semantic run reported intentional empty stubs and deliberately repeated macro
calls in fixtures. Cross-target checks stop at backend-source emission, not
native execution. No broad, full-source or installed acceptance is claimed.

## Integration owner actions

1. Adopt the module and fixtures without altering frozen originals.
2. Include after default-call rules; dispatch RunSingleUseChecks through
   FblintRunContextRule after RunDefaultArgumentCallChecks.
3. Enable explicit FBL-DATA-010/data-flow in SemanticContractRulesEnabled.
4. Add the catalog ID and staged explanation from qualify-single-use.py.
   Retain informational severity and no fix.
5. Qualify the actual combined O1 tool, including explicit/default selection,
   six edge sites and missing-reference refusals. Canonical controllers should
   default to the owner's candidate and never build over an installed image.
6. Only after combined and installed acceptance, map Clippy single_call_fn
   and add its durable inventory override. No other target is claimed.

<!-- end of UPSTREAM-SINGLE-USE-HANDOFF.md -->
