# FBLint 2026.11.281 integration qualification

Status: **blocked; not installed**. The installed default remains ruleset 2026.10.280, SHA-256 `5C5C1AF1FCC4A7A0384142C8C25CA5ECC90EF335E806B81A2C49F0CF5F2400FA`.

The combined candidate was built from 774 pinned linter inputs. `fb_linter.bas` is `FC9861DD292EAAC48C77D45794B8D0E63E35D1B7094FEF830F0017B9799E2E48`; all three product entry points have SHA-256 `A800DE6A0A98A9CE2B5C27EB36A10E02B166CA7A518B2FC2BCECF1D7CAA964C7` and report ruleset 2026.11.281. The accompanying compiler is `37D44B994E27BC2B3E2189964157E1493A76883DEF9899A5F4EEB61D10963B4B`. Its Make-selected Windows x86_64 input manifest records 224 unique roots, root digest `394E7AB23C524C4BAFACA3BE986C08C092E88F38B221C03AB93F254EF449A157`, and manifest SHA-256 `D3F5FAFAD582D9F9B7A7F4DA5BFF914CA96E7B97978DC6BF61755606CFE710F7`.

The namespace-order batch and the authorized five-file compiler namespace patch were combined. Catalog generation and check-registry consistency passed. The focused candidate run passed schema-27 (468 cases), product CLI, network/graphics (44 TCP option, 55 transfer, and 32 graphics cases), semantic core cache, declaration-policy adoption, and semantic bundles. The earlier concurrency run passed 64 unique reservation cases and 24 parallel processes. Those focused passes do not constitute the 224-root linter qualification.

The corrected combined batch completed 13 suites: 6 passed and 7 did not. The unresolved gates are:

- `proposed_rules`: expected one FBL-SEC-006 finding, got zero. The same fixture gets zero from installed .280, candidate .281, and both compiler versions tested.
- `include_identity_rules`: expected 15, got 21 from installed .280 and candidate .281. Two extra findings are on the fixture explicitly intended to be safe; the expected count was not relaxed.
- `semantic_status`: the 32-bit Win32 source build fails at `fb_linter_member_const.bi(351)` with a `SiteLine` parameter type mismatch.
- `semantic_metadata` and `secondary_semantic_query`: their reader stubs do not declare current linter state and timing fields, so those checks fail during test compilation.
- `declaration_policies`: the signed-byte fixture's actual FBL-NUM-053 sites differ from its expected sites.
- `hardcoded_credentials` and `semantic_concurrency`: the combined rerun used the candidate compiler as `LinkCompilerPath`; the older-producer control consequently used the wrong compiler, and the concurrency helper could not find `windows.bi`. The older-producer control independently returned its expected exit 2 with the installed older compiler. The earlier concurrency run passed with the installed link compiler.

The TCP timeout fixture was corrected: the initialized positive timeout at line 64 is no longer marked as an expected warning, and the suite count is five. The installed linter reports the five remaining expected FBL704 sites; strict lint of the edited fixture completed with zero errors and ten warnings.

The historical compiler receipts remain non-current: the documented 184/184 baseline pins compiler `7784FE20...` and linter `CD89DFF1...`; the 2026-10-14 warning-reduction run records 157 accepted and 27 unrecorded roots and is incomplete. Their referenced result directories were not present at the checked locations. No full-source run was launched because the focused gates remain open. No audit inventory credit or installation was made.

Evidence archive: `INTEGRATION-281-EVIDENCE-20261106.zip`. It contains the candidate input manifest, compiler root manifest and build log, focused receipts/logs, build wrappers, and namespace patch application receipt. Cleanup of the `.281` candidate, compiler objects, and test scratch under `E:\codex-build-temp\fblint-acceptance-20261106` was attempted after path and process checks, but automatic command review rejected recursive deletion as blocked by policy. As of 2026-11-07, that E: root still contains 149.1 MiB across 3,015 files; no alternate deletion route was used. The prior `candidate-semantic-report-fix` directory is retained because current records reference it. The separate `C:\fblint\build` work directories were left intact because they contain other worker candidates and shared inputs; this integration batch created no compiler build output there.
