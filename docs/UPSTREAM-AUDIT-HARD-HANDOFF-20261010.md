<!--
    Project: fb-linter upstream rule audit
    File: UPSTREAM-AUDIT-HARD-HANDOFF-20261010.md
    Purpose: Transfer the hard-rule private work to the sole integration owner.
    Responsibilities: Record exact artifacts, semantic requirements, qualification
                      boundaries, missing shared hooks, and parked work.
    This file intentionally does NOT qualify a combined product, close inventory
    rows, authorize installation, or replace the integration owner's receipts.
-->

# Hard-rule throughput handoff, 2026-10-10

Coordination ID: `throughput-handoff-20261010`

Hard worker: thread `01a12059-7847-7660-bb09-0cb14f222bf9`

Integration owner: thread `01a11122-c112-7b00-9ebe-3a57f9e92562`

Recorded at `2026-10-10T19:03:31.1997428Z`.

## Current status revalidation, 2026-10-15

Ruleset `.237` is the current installed product, SHA-256
`AA000BF904288986FF350E9B8AE1501F659AE8788E3C5FAF82447270BA82182A`.
All nine implementation modules from checkpoints `.174`, `.175`, `.178`,
`.183`, `.187`, `.194`, `.197` and `.202` remain present. Their nine includes
and nine context dispatchers occur exactly once. All eleven associated catalog
rows, semantic selectors and explanation cases also occur exactly once, and
the installed image returns exit zero for all eleven explanations.

The current inventory maps `clang-analyzer-security.PutenvStackArray` to
`FBL-PTR-043`. The other ten upstream rows still have their historical
`deferred` dispositions even though their implementations are installed. They
must be reviewed against the residual policy boundaries below and updated by
the sole integration owner's inventory generator as mapped or partial where
warranted. This revalidation does not close them.

`HARD-HANDOFF-CURRENT-STATUS-237.json`, SHA-256
`A308FB280F4A475F33C2D40435B0A37297ED93DE3733A889AB2CAE90742E1E45`,
pins the installed image, current shared files, all module hashes, exact hook
counts, eleven explanation exits and the ten-row inventory discrepancy. No
broad matrix was repeated and no source, inventory or installed tool changed.

`HARD-HANDOFF-INVENTORY-DISPOSITIONS-237.md`, SHA-256
`902C7028582988BC46F39988B15CB67CF4FFE2F9C0DE9540EFCFC87B951245F0`,
provides the owner-ready inventory decisions. It recommends whole useful
mappings for Stream, the four CString rows, CallAndMessage and PointerSub, and
partial dispositions for StdCLibraryFunctions, Errno and InvalidPtr. Putenv
remains mapped. The owner should apply these through durable
`-RefreshDisposition` overrides and the narrow inventory reducer controls.

The owner applied those decisions on 2026-10-15. Receipt
`HARD-HANDOFF-OWNER-INVENTORY-237-01.json`, SHA-256
`F11F1EE3BF29A2F0C713AD4B94A4FA1C6C0BE59E3755E8CECF612617004D4DA7`,
records seven mapped closures, three partial dispositions and open count 600
of 3102 while retaining installed `.237`. Receipt
`HARD-HANDOFF-OWNER-REDUCER-237-01.json`, SHA-256
`D709A016580CA91538C71B7F66259E4971CF888F08DC3CCCD66B0873A3FDF315`,
passes fresh, stale and already-mapped controls for all ten targets without a
full generator run. This closes the historical inventory-status discrepancy.

The later CF-013 source-memory batch is accepted only as a private handoff.
`SOURCE-MEMORY-OWNER-ACCEPTANCE01.json`, SHA-256
`053FDA2A609DF6F1C06413403ECC67F0D30905514A0964F70A190237AD0AE85E`,
records three producer backends, 45 corruption controls and 14 native consumer
controls on the restored canonical candidate. The compiler and rule are not
installed, and whole `misc-no-recursion` remains incomplete.

## Current status revalidation, 2026-10-11

The original handoff below is retained as a historical pre-integration record.
It is superseded by the following current facts:

- Checkpoints `.174`, `.175`, `.178`, `.183`, `.187`, `.194` and `.197` are
  included in the shared source and retained through installed ruleset `.226`. Each module include
  and each context dispatcher entry occurs exactly once. The shared semantic
  selector covers all ten associated rule IDs.
- Installed `.221` explains `FBL-IO-023`, `FBL-API-027`, `FBL-API-028`,
  `FBL-API-029`, `FBL-STR-023`, `FBL-MEM-004`, `FBL-PTR-040`, `FBL-INIT-003`,
  `FBL-PTR-041` and `FBL-PTR-042` with native exit zero.
- `INTEGRATION-RELEASE-221-QUALIFICATION.json` records a passing combined gate
  with 247 ordered findings, 242 selected findings, 459 schema cases, 306 cases
  across eight affected controllers, 23 coverage cases, 86 callback cases, 25
  ABI cases, 70 declaration-name cases, atomic controls and zero input drift.
  `INTEGRATION-RELEASE-221-INSTALL.json` records the installed image SHA-256
  `2577B8C01D9B652F0AA0D743D2C9DEB31E3BC4C1D86A77067AC04183D88F10C2`
  and producer SHA-256
  `75F28ED3E7AEAE9F8FDD9F2B72E0F7EBE4BDFC7F22DDFBDD488EBEB38B276BD4`.
- Those earlier upstream inventory rows remain `deferred`. This is intentional:
  `.221` recorded zero inventory closures, so product integration must not be
  confused with an audited row closure.
- The live shared source is now `.226`. The C errno module is currently
  `1396E08471C1FA871EFC223E1CC9B1CB0433A273F1CED1AAE338111ACA86FE24`
  and the pointer-subtraction module is
  `58A8B9C8C150CD0BD592CA4AA80915F08B676285EC0EFE3894E8162D6FB3ED69`.
  Those hashes supersede their private checkpoints after owner repairs and
  coherent integration. The other listed implementation-module hashes still
  match the private handoff.
- Checkpoint `.202` qualified, integrated, promoted and mapped `FBL-PTR-043` in
  `.223`. Its coherent qualification retained all 18 exact sites and the 247-
  finding ordered default baseline in 23.860337 seconds with zero input drift.
  `INTEGRATION-RELEASE-223-QUALIFICATION.json` and
  `INTEGRATION-RELEASE-223-INSTALL.json` are the authoritative product receipts.
- Installed `.226` retains the unchanged Putenv module, fixture and controller
  hashes. Its include, dispatcher, semantic selector, catalog row and explanation
  are present, and `--explain FBL-PTR-043` exits zero. The upstream row is mapped
  to `FBL-PTR-043`; the open count moved from 627 to 626 in `.223`.
- The isolated `.202` reservation is released. Shared product source remains
  under the integration owner's current boundary, and the hard worker has not
  reserved another target.

No broad matrix was repeated for this revalidation. It used exact hashes, hook
counts, inventory identities, installed explanations and existing `.221`
qualification and installation receipts.

## Original handoff decision

Checkpoints `.174`, `.175`, `.178`, `.183`, `.187`, `.194`, and `.197`
remain private-qualified. Their rule modules are not connected to the shared
product. Checkpoint `.202` is parked at a compiled private module and measured
schema-27 probe. It is not qualified and is not proposed for this integration
release.

No linter, compiler, catalog, dispatcher, semantic contract, ruleset version,
or inventory build input was changed for this handoff. Verification was limited
to hashes, receipt contents, exact hook searches, inventory rows, and process
identity. No broad test matrix was repeated.

The malformed `.202` probe process was stopped by exact image path and PID after
its command line was shown to contain an empty `--semantic-bundle` argument. It
had consumed more than 196 CPU-seconds, had no compiler child, and could not
produce qualification evidence. No other fblint or relevant FBC process was
present after it exited.

## Shared snapshot observed before the integration freeze

These hashes are an observation for drift detection. The integration owner must
name and freeze the actual release snapshot.

| File | Bytes | SHA-256 |
| --- | ---: | --- |
| `src/fb_linter.bas` | 478881 | `45F6165C6410B9B5D95092AD7C163C6981AFD6FC94C7FC5D91A8014AEC8A8269` |
| `src/fb_linter_semantic.bi` | 484232 | `D27DFFD68AE1578C7392BA401F1A562F796EE6BCC8B64175D12C36C658EEEFBC` |
| `src/fb_linter_semantic_contracts.bi` | 72758 | `0A9CBEC2AC509B433243B0A9F9E1B288422298AF678FD80782C1590B8F625BAD` |
| `src/fb_linter_rule_catalog.bi` | 16531 | `C4B2CFCF67FD73CF5CECF252E128B3B278F778F87F0E1DDB1314BF94A5398937` |
| `docs/UPSTREAM-RULE-INVENTORY.csv` | 1570489 | `014A456480657AD27D588D9CD2421EA469A8CFFDA978F6111448F3ED2BAEF0C6` |
| `fb_linter.exe` | 6252428 | `B43A6BAFE74F9B7A0FB3DD6980EDA152E6561E1AF61D36317DD49309DFE49F13` |

The observed source ruleset is `2026.10.180`. The installed linter remains the
older `1.0.0` / `2026.10.099` image identified above.

## Compiler and reader boundary

The following exact tools produced the retained evidence:

| Role | File | Bytes | SHA-256 |
| --- | --- | ---: | --- |
| Private-product build compiler | `C:\FreeBASIC\fbc.exe` | 3027012 | `4BCCE8096FB99F75AAEA6C9EF732DB50B70AB990ABB86E912F55533CF2FF5D19` |
| Additional qualified frontend | `C:\FreeBASIC\fbc64.exe` | 2864266 | `D9F46B2CB3138DC2956F5C4BCCEAC483512BED145C78A830B95E19B614C4125E` |
| Later schema-27 producer used by `.194/.197` | `C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-audit-repeated-operations.exe` | 3140558 | `0A8EB20916F89B291E0351854B27DA609B6A5C752310DA91FB4E5EC7F145462D` |
| Current independent reader | `C:\Nextcloud\games\FreeBASIC_packages\fbc\tests\semantic-sidecar\sidecar.py` | 208599 | `0CC15BC71F24603CBE7D0FB6226178905CCB71D7EDDFD9D9335115A711335003` |

The `.183` and `.187` receipts pinned the earlier reader hash
`F4471EF2A056E1C147FD6D398887DE351CC850CB70EFF39642720EA3C08CD71E`.
Every other local pin in those receipts still matches. Their rule evidence is
preserved, but combined qualification must exercise those contracts with the
current reader rather than carrying forward the old reader result.

All retained rules require complete schema-27 transport, exact physical or
macro source origins, and atomic refusal when their selected facts are missing
or damaged. The narrower requirements are recorded below and in the receipts.

## Private-qualified checkpoints

### `.174`: C stream state

- Upstream target: `clang-analyzer-unix.Stream`
- Rule ID: `FBL-IO-023`
- Module: `src/fb_linter_c_stream_rules.bi`, SHA-256
  `263AAD678797413D74318233279638171490AC6E08044B012193316C5864525B`
- Fixtures: `fixtures/test_c_stream_semantics.bas`,
  `fixtures/test_c_stream_comparisons.bas`,
  `fixtures/test_c_stream_control_flow.bas`, and
  `fixtures/test_c_stream_transitions.bas`
- Controller: `test_c_stream_semantics.ps1`, SHA-256
  `E9BF7F08560CE4F40B1F83FEF516E1292E9049C669C2BA35C8C7DDA8DEB2FC2C`
- Candidate: `build/c_stream_work/c_stream_private_candidate.exe`, SHA-256
  `E134A3E6D86678B498B54DA32B245D323A1ECE95555D918B7DB3B886218B0973`
- Focused receipt: `build/c_stream_work/c_stream_receipt.json`, SHA-256
  `4F0A426AB41368DE3479126748AD14CD78C7C82985C9712DFAEDB8CB227742AC`
- Audit receipt: `docs/UPSTREAM-AUDIT-STREAM-174-PRIVATE-QUALIFICATION.json`,
  SHA-256 `E5802EB3C082F5BC21BDC11066BD46ED5A57331C06222940ABDD38F8A1167093`
- Evidence: 45 focused cases, 19 main exact sites, three frontend models,
  150 selected calls and 34 operations per model, plus eight atomic refusals.
- Required facts: exact bodyless C linkage and signature, original call
  arguments and results, typed pointer storage, local ownership and aliases,
  statement control flow, and exact reporting origins.
- Residual boundary: escaped, aggregate, static, shared, and interprocedural
  ownership stays conservative. Native Linux execution was not performed.

The focused receipt has nine pins, and all nine current files match.

### `.175`: portable C library preconditions

- Upstream target: `clang-analyzer-unix.StdCLibraryFunctions`
- Rule ID: `FBL-API-027`
- Module: `src/fb_linter_c_library_contract_rules.bi`, SHA-256
  `C68DC697AEAD2A980A268DD78CE03CEE4E0117A8728A95F64020D8D4C738E1EB`
- Fixtures: `fixtures/test_c_library_contracts.bas`,
  `fixtures/test_c_library_contract_buffers.bas`,
  `fixtures/test_c_library_contract_control_flow.bas`, and
  `fixtures/test_c_library_contract_include.bi`
- Controller: `test_c_library_contracts.ps1`, SHA-256
  `5C06C4F93A70D94EF333B6619E4E5C29B71D2747F9F4C24F797121A8B38BC857`
- Candidate: `build/c_library_contract_work/c_library_contract_private_candidate.exe`,
  SHA-256 `6CBBC47E1C641B5E0D85B1AA97824B5E978CC61550830EB2287F57E47660C356`
- Focused receipt: `build/c_library_contract_work/c_library_contract_receipt.json`,
  SHA-256 `DDD4381A5F84FD0FEACA7D26673559F5347CE7501ECE26D934CA210B1438500E`
- Audit receipt: `docs/UPSTREAM-AUDIT-C-LIBRARY-CONTRACTS-175-PRIVATE-QUALIFICATION.json`,
  SHA-256 `62284C94D0758F14B6686232F6D1CA88779B89488C974C1A2B0E5247D82CCEEF`
- Evidence: 35 cases and 41 exact sites across Windows gas, Windows gcc,
  and Linux gcc models, twelve target and encoding runs, ordered worker parity,
  five transport refusals, and three damaged-model refusals.
- Required capabilities: `procedure-linkage`,
  `selected-call-argument-inputs`, `parsed-expression-origins`,
  `parsed-pointer-addresses`, and `array-subscript-inputs`.
- Residual boundary: general symbolic ranges, dynamic allocation extents,
  interprocedural buffer provenance, and platform-conditioned extensions remain
  outside the diagnostic policy. Postconditions and errno effects are support
  facts only.

The focused receipt has twelve pins, and all twelve current files match.

### `.178`: C errno protocol

- Upstream target: `clang-analyzer-unix.Errno`
- Rule ID: `FBL-API-028`
- Module: `src/fb_linter_c_errno_rules.bi`, SHA-256
  `A72C5F73CFE2DAF10A0B196BC230163F0A79AF8621B96784E18C4A6F9F4C61DB`
- Fixtures: `fixtures/test_c_errno_semantics.bas`,
  `fixtures/test_c_errno_global.bas`, `fixtures/test_c_errno_include.bi`, and
  `fixtures/test_c_errno_probe.bas`
- Controller: `test_c_errno_semantics.ps1`, SHA-256
  `FF7F1E5BD84A13CA638A20B2DE15BB4A15111C6BB774F2F076E1733E0C4CCE47`
- Candidate: `build/c_errno_work/c_errno_private_candidate_o1.exe`, SHA-256
  `0CE7B1858933CFAE2150743F2932F5AD0BDCBD1E9A2C1841A360E2F53C4A3CCB`
- Focused receipt: `build/c_errno_work/private-qualification-o1.json`, SHA-256
  `B11627EB42C5BD2BCFB88268ADA7E6837E14CA40E7AE953877445DCE9EAD8819`
- Audit receipt: `docs/UPSTREAM-AUDIT-C-ERRNO-178-PRIVATE-QUALIFICATION.json`,
  SHA-256 `BC28C5447238E9EAA1869E9ECFA0FA9D68B4763FAF54F9A458B1F159A925BFF1`
- Evidence: 37 cases and 25 exact sites over six fact sets, twelve target
  and encoding runs, ordered worker parity, five transport refusals, and five
  damaged-model refusals.
- Required capabilities: `procedure-linkage`,
  `selected-call-argument-inputs`, `parsed-expression-origins`,
  `parsed-pointer-addresses`, and `parsed-pointer-dereferences`.
- Residual boundary: general symbolic arithmetic, arbitrary interprocedural
  pointer provenance, and target extensions remain outside definite facts.
  FreeBASIC `Err` is intentionally unrelated.

The focused receipt has fifteen pins, and all fifteen current files match.

### `.183`: C string and memory contracts

- Upstream targets: `clang-analyzer-unix.cstring.BadSizeArg`,
  `.NotNullTerminated`, `.NullArg`, and `.UninitializedRead`
- Rule IDs: `FBL-API-029`, `FBL-STR-023`, and `FBL-MEM-004`
- Module: `src/fb_linter_c_string_rules.bi`, SHA-256
  `4147F9C1560479580D95EAD4B07FCA014AFB2923C21EFAD2B1A453095F4EC436`
- Fixtures: `fixtures/test_c_string_static.bas`,
  `fixtures/test_c_string_null_flow.bas`,
  `fixtures/test_c_string_uninitialized.bas`,
  `fixtures/test_c_string_probe.bas`, `fixtures/test_c_string_macros.bas`,
  `fixtures/test_c_string_include_root.bas`, and
  `fixtures/test_c_string_include.bi`
- Controller: `test_c_string_semantics.ps1`, SHA-256
  `8B8E6A0FA1994B0E38EF630D0A2C6DF24430AEA5A358C38A19802C638A135E06`
- Candidate: `build/c_string_work/c_string_private_candidate.exe`, SHA-256
  `058DF5822F4492A9AAEB6F8A04D01C118762EE1AB9AA119D4AEA507F9757E26D`
- Audit receipt: `docs/UPSTREAM-AUDIT-C-STRING-183-PRIVATE-QUALIFICATION.json`,
  SHA-256 `529C363D3A444EC0AD3964AEE17536FBCDFF9841F31CADB79DD3731FDE1F15BE`
- Evidence: 44 controller cases, 54 focused exact sites, eleven portable
  sites, twelve target and encoding cases, worker parity, genuine replay, five
  transport refusals, and five damaged-fact refusals.
- Required facts: exact C call identity and original arguments, pointer,
  address, and dereference inputs, fixed storage and array extents, converted
  size values, byte initialization state, NUL termination, control flow, and
  exact reporting origins.
- Residual boundary: dynamic and ambiguous extents remain quiet. The old
  independent-reader result must not be carried into the combined release
  because `sidecar.py` has changed.

All local receipt pins match except the explicitly identified reader hash.

### `.187`: CallAndMessage

- Upstream target: `clang-analyzer-core.CallAndMessage`
- Rule IDs: `FBL-PTR-040`, existing `FBL-PTR-001`, existing `FBL-INIT-001`,
  and `FBL-INIT-003`
- Modules: `src/fb_linter_indirect_call_rules.bi`, SHA-256
  `C3215AD79A4E75C58760A2C0F77D3149F2D06463903200742B010561DB9FC821`,
  and `src/fb_linter_call_message_rules.bi`, SHA-256
  `6FEAC0387111F8C93F14BAA9C540C7573652AA58339A568CC0E3D2459876C006`
- Fixtures: `fixtures/test_indirect_call_semantics.bas`,
  `fixtures/test_indirect_call_arity.bas`,
  `fixtures/test_indirect_call_macros.bas`,
  `fixtures/test_indirect_call_include_root.bas`,
  `fixtures/test_indirect_call_include.bi`,
  `fixtures/test_call_message_initializedness.bas`,
  `fixtures/test_call_message_records.bas`,
  `fixtures/test_call_message_pointee_aliases.bas`,
  `fixtures/test_call_message_receivers.bas`,
  `fixtures/test_call_message_macros.bas`,
  `fixtures/test_call_message_include_root.bas`,
  `fixtures/test_call_message_include.bi`, and
  `fixtures/test_call_message_portable.bas`
- Controller: `test_indirect_call_semantics.ps1`, SHA-256
  `1964DCD2374811ECE8E086A542DC1DBCD4A0780DEF3EFECFEC87D6642241D962`
- Candidate: `build/indirect_call_work/indirect_call_private_candidate.exe`,
  SHA-256 `C6DE7378A7C33C0F1CEDBAAF1F5915354C7CDBE4ED0A374597BDBC5D563FC3B2`
- Audit receipt: `docs/UPSTREAM-AUDIT-CALL-AND-MESSAGE-187-QUALIFICATION.json`,
  SHA-256 `C33CB8FA67D68983C7F36A52E4828B0A28E0C93B6912F4CA95DE381998B66171`
- Evidence: 54 controller cases, 65 exact sites, five portable sites,
  both frontend targets, six encodings, worker parity, four independent models,
  genuine replay, and thirteen atomic refusals.
- Required facts: exact procedure linkage, argument and formal bindings,
  procedure-pointer value state, exact ABI arity, receiver and delete inputs,
  field-sensitive plain-record initialization, and the qualified single-use
  local pointee alias relationship.
- Residual boundary: broader aliases, unsupported aggregates, integer-erased
  targets, and missing ownership remain opaque. Objective-C-only behavior is
  not applicable. The current reader must be requalified as noted above.

All local receipt pins match except the explicitly identified reader hash.

### `.194`: invalid environment pointers

- Upstream target: `clang-analyzer-security.cert.env.InvalidPtr`
- Rule ID: `FBL-PTR-041`
- Module: `src/fb_linter_environment_pointer_rules.bi`, SHA-256
  `17305EF28E7BAFCACDD99D097CF39216FB4BCD80C3354F69AEA303C6933FB9B7`
- Fixture: `fixtures/test_environment_pointer_semantics.bas`, SHA-256
  `0F1FB85A049B20948066B3061919E0C0BC83093228F71615A3644437E09A4E8E`
- Controller: `test_environment_pointer_semantics.ps1`, SHA-256
  `5FE9C6A8C1AF6B8B66B2AA872C65FB723DB8AFEF6C24533FA54CFBCB438B6B00`
- Candidate: `build/environment_pointer_work/environment_pointer_private_candidate.exe`,
  SHA-256 `BC357F741080C69541550D16E6C67F5A657A0A1E252706050B88A9A9FBFDA3B8`
- Focused receipt: `build/environment_pointer_work/private-qualification-o1.json`,
  SHA-256 `1D2077103ED261CBFBF34BFB37EDB471866423704D1B32725D4EA9194FFDFA1B`
- Audit receipt: `docs/UPSTREAM-AUDIT-ENVIRONMENT-POINTER-194-PRIVATE-QUALIFICATION.json`,
  SHA-256 `7C97B4212B365BBB2F9275B7DF9942B694521F2D1D4CF71770CC63D2C65CDD3B`
- Evidence: 31 cases and 19 exact sites across Windows and Linux models,
  twelve encoding runs, worker parity, four damaged-contract refusals, an
  accepted independent read of 31,598 rows, and four adjacent pointer suites.
- Required capabilities: `parsed-pointer-dereferences`,
  `parsed-pointer-indexes`, `selected-call-argument-inputs`,
  `procedure-linkage`, `unevaluated-query-inputs`,
  `bound-expression-symbols`, `parsed-expression-origins`, and
  `source-assignment-targets`.
- Residual boundary: C `main` `envp`, `putenv` stack escape, arbitrary
  interprocedural aliases, and optional invalidating `getenv` behavior remain
  outside this rule.

The focused receipt has twelve pins, and all twelve current files match.

### `.197`: pointer subtraction provenance

- Upstream target: `clang-analyzer-security.PointerSub`
- Rule ID: `FBL-PTR-042`
- Module: `src/fb_linter_pointer_subtraction_rules.bi`, SHA-256
  `DD5FD4C2B6D6D8262B60DC351986600C57CE5D0C042BC8158BC0C6ACA8AF4D1A`
- Fixture: `fixtures/test_pointer_subtraction_semantics.bas`, SHA-256
  `A08D35F791BC3A667B2FA124B5754215AA04ED06D200DF56036BFB36A942B5CE`
- Controller: `test_pointer_subtraction_semantics.ps1`, SHA-256
  `A094C2490F5266AE54F0BE7484E0113B83C936012D714CC02962DA2E9274DD85`
- Candidate: `build/pointer_subtraction_work/fb_linter_pointer_subtraction_candidate.exe`,
  SHA-256 `6A710FB8EB31E1A3D87C19221663C3D88623246EF66E47E930BDFFC0FF574AD6`
- Focused receipt: `build/pointer_subtraction_work/private-qualification-o1.json`,
  SHA-256 `048880E856A6E3A02D01090CB2BDE154D688CF1FAF927AB52A6A3BE9CFC6626E`
- Audit receipt: `docs/UPSTREAM-AUDIT-POINTER-SUBTRACTION-197-PRIVATE-QUALIFICATION.json`,
  SHA-256 `B235B40FE1836A2F7C312A539B871A617B1C347DEF2B7FBFF0E17EA117365607`
- Evidence: 33 focused cases and 16 exact sites across Windows and Linux
  models, twelve encoding runs, worker parity, five damaged-contract refusals,
  33 pointer subtractions and 62 address receipts per model, plus four adjacent
  pointer suites and the product CLI.
- Required capabilities: `typed-source-expressions`, `lowered-ast`,
  `parsed-pointer-addresses`, `parsed-pointer-dereferences`,
  `parsed-expression-origins`, `bound-expression-symbols`,
  `array-storage-inputs`, and `unevaluated-query-inputs`. The required
  relationships are `expression-node-links` and `source-operand-graph`.
- Residual boundary: heap instances, integer-erased addresses, escaped and
  arbitrary interprocedural aliases, and multi-origin joins remain opaque.
  This is an element-distance meaningfulness diagnostic, not a claim of C
  undefined behavior.

The focused receipt has ten pins, and all ten current files match.

## Shared integration work originally required

This section records the work that was absent at the original handoff. The
current-status section above is authoritative: `.174` through `.197` received
these hooks in qualified and installed `.221`; only accepted `.202` still needs
its owner-controlled `.223` hooks and combined qualification.

The shared catalog currently contains all eleven relevant IDs:
`FBL-IO-023`, `FBL-API-027`, `FBL-API-028`, `FBL-API-029`, `FBL-STR-023`,
`FBL-MEM-004`, `FBL-PTR-040`, `FBL-INIT-003`, `FBL-PTR-041`, `FBL-PTR-042`,
and parked `FBL-PTR-043`. Catalog presence is not executable integration.

For every qualified batch, the following shared hooks are absent:

1. The module include or includes in `src/fb_linter.bas`.
2. The `FblintRunContextRule` dispatcher call or calls in
   `src/fb_linter.bas`.
3. The matching `RuleIsEnabled` semantic selector in
   `src/fb_linter_semantic_contracts.bi`.
4. The `--explain` cases in `src/fb_linter.bas`.
5. A mapped or partial inventory row naming the rule ID and qualified limits.
6. A coherent ruleset-version bump, shared rebuild, combined qualification,
   and any separately authorized promotion.

Exact entry points are:

| Checkpoint | Entry point |
| --- | --- |
| `.174` | `RunCStreamChecks` |
| `.175` | `RunCLibraryContractChecks` |
| `.178` | `RunCErrnoChecks` |
| `.183` | `RunCStringChecks` |
| `.187` | `RunIndirectCallChecks` and `RunCallMessageChecks` |
| `.194` | `RunEnvironmentPointerChecks` |
| `.197` | `RunPointerSubtractionChecks` |

All corresponding upstream inventory rows are still `deferred` with no
`FblintRule` value. They must not be counted closed before the combined image
passes and the inventory is regenerated from the accepted dispositions.

The isolated private-product generators in each `build/*_work` directory show
the proven include, selector, semantic include redirection, and dispatcher
placement. They are evidence and integration references, not shared inputs to
copy wholesale.

## Private-qualified `.202`: PutenvStackArray

- Upstream target: `clang-analyzer-security.PutenvStackArray`
- Proposed rule ID: `FBL-PTR-043`
- Pinned LLVM commit: `35a10827d093d5890948c9ac362ac546464a67bc`
- Upstream checker: `build/putenv_stack_work/upstream_PutenvStackArrayChecker.cpp`,
  SHA-256 `074038929A8C922DB85708B5E1CEE01850845EB968C218C943256F4EF77929D7`
- Upstream test: `build/putenv_stack_work/upstream_putenv-stack-array.c`,
  SHA-256 `0A26E29328C2B34D5544CB901089FD5F6CE1E09B19D7228207D387923E9A3260`
- Module: `src/fb_linter_putenv_stack_rules.bi`, 67240 bytes, SHA-256
  `D1BB5772441FE6F04328A2C1AE33DD5E196FD7AEC66D591A63BF70FD6D4B93EF`
- Fixture: `fixtures/test_putenv_stack_semantics.bas`, 6716 bytes, SHA-256
  `1C75D0A48D69B1C2D30256BDF9B654F8A1AC4F9A439CF75F44F985A43808534E`
- Controller: `test_putenv_stack_semantics.ps1`, 31259 bytes, SHA-256
  `0515C3E34D3E7E65AF9D0F29D7D8D201DA5A7B33F6F14501D3A6C76460DC317E`
- Private generator: `build/putenv_stack_work/make_putenv_stack_private_product.ps1`,
  SHA-256 `D4338F4ABFF6325F21971FB9EA18654940B6C4E752BDE6C5242C92FD469D2509`
- Compiled private image:
  `build/putenv_stack_work/fb_linter_putenv_stack_fixed3_candidate.exe`,
  9556284 bytes, SHA-256
  `485C4A91D05B15C8863B3EE7CB5F3027AB7B0DE4EE6AC14C61D393BE11026423`
- Focused receipt: `build/putenv_stack_work/full-controller-receipt.json`,
  150622 bytes, SHA-256
  `A80EA0C1A49F5835893FCD9550ABF2291F9DE54A0B396B1792D7400A4E372F03`
- Policy and evidence:
  `docs/UPSTREAM-AUDIT-PUTENV-STACK-202.md` and
  `docs/UPSTREAM-AUDIT-PUTENV-STACK-202-PRIVATE-QUALIFICATION.json`
- Probe source: `build/putenv_stack_work/probe_putenv_stack.bas`, SHA-256
  `427379C638CF0D90F68CE10BE34F36A6CD827F98CB02E7C68893163538CC50CF`
- Probe model: `build/putenv_stack_work/probe.fbcsem`, 869296 bytes,
  SHA-256 `B26E00586B4B6FD0D9183D3AFE567EC034B41DD0E4DBF86E86BD737602EFCC7D`
- Diagnostic sidecar: `build/putenv_stack_work/probe.fbcdia`, SHA-256
  `89D8C4021FFD337D671B87314CFECEE2EE0B60CF56C2772B4F48271C7F7E7B5A`

The probe and final fixture models advertise every capability requested by the module:
`typed-source-expressions`, `lowered-ast`,
`selected-call-argument-inputs`, `procedure-linkage`,
`parsed-pointer-addresses`, `parsed-expression-origins`,
`bound-expression-symbols`, `unevaluated-query-inputs`, and
`source-assignment-targets`. The measured rows expose exact local array,
field, subarray, offset, pointer-alias, conditional, helper-formal, static,
shared, heap, literal, compiler-temporary, module-level and unknown-storage
boundaries. No FBC addition was necessary.

All seven original residual items are resolved in the isolated module and
focused controller:

1. The final candidate replays the pinned bundle with exactly nine findings at
   lines 40, 41, 42, 43, 44, 47, 53, 56 and 69, native exit zero and no
   operational error.
2. The checked-in fixture, controller, policy and machine-readable receipt cover
   33 cases and 18 exact fixture sites.
3. Finding storage uses an explicit bounded resize path. Installed `.221`
   self-lint reports zero errors and zero warnings on the module and fixture.
4. Owner-chain work exhaustion now sets an explicit failure reason.
5. Every summary-edge deduplication comparison spends work.
6. The closure queue accepts all `UBound + 1` allocated slots, and state, call,
   edge, finding and work limit products all refuse atomically.
7. The exact shared hooks remain intentionally absent for the sole integration
   owner: one include after `fb_linter_string_borrow_rules.bi`, one dispatcher
   call after `RunStringBorrowChecks`, a semantic-selector entry in
   `SemanticContractRulesEnabled`, the catalog/explanation entry, ruleset bump
   and one durable inventory mapping.

The private candidate reports `.222`, but that number now belongs to the
owner's grouping release. It must not be promoted. A coherent shared integration
must use `.223` or a later owner-selected ruleset and rebuild from the live
shared sources after the `.203` handoff.

## Integration acceptance boundary

The integration owner can accept this handoff without rerunning the old private
matrices. For the combined candidate, the minimum relevant proof is:

1. Freeze one exact source, compiler, and reader snapshot after all handoffs.
2. Add only the selected qualified checkpoints and their complete hook sets.
3. Build one coherent candidate and verify its catalog, `--explain`, selection,
   semantic requirement, and ruleset identity.
4. Run each integrated checkpoint's focused controller against that one image.
5. Re-run independent-reader checks for `.183` and `.187` because their pinned
   reader changed.
6. Run the affected common-contract matrices and the final combined-release
   matrix once. Do not repeat unrelated broad suites per rule.
7. Include `.202` only from the exact private-qualified source and run its
   focused controller against the coherent combined image before closure.

The installed linter remains unchanged. This handoff grants no installation or
promotion authority.

## Post-handoff `.204` CallAndMessage observation

The owner-controlled combined qualification exposed one compiler-contract
blocker in the `.187` current-reader check. This was a read-only investigation;
no frozen build input, compiler source, generated catalog, candidate, installed
tool, fixture, or qualification controller changed.

The rejected full model is
`build/dense-loading-20261010-diagnostic/indirect204.fbcsem`, SHA-256
`D06ADD29CAFA31F12FD6ACD9FFE9823549187D1D4E5A85672617C9FA0F6E79FB`.
The fixture SHA-256 is
`5E855FDE589FDCF1414033599DD74FD0B4AB009F60BE312E140D8FECBF60ED23`.
The rejecting current `sidecar.py` remains at frozen SHA-256
`0CC15BC71F24603CBE7D0FB6226178905CCB71D7EDDFD9D9335115A711335003`.
The first rejection is recorded in
`INTEGRATION-RELEASE-204-IF-ARM-BLOCKER.json`.

All 30 direct IF-arm members were inspected in the raw model. Exactly four
valid indirect SUB calls have `STE ... unmatched unmatched`; every one owns
exactly one root call node whose compiler property is `call-kind=indirect`.
No unmatched IF-arm member lacks that native call proof.

| Statement | Source line | Arm receipt | Root call node |
| --- | --- | --- | --- |
| 1662 | 68, `Action(3)` | construct 1613, arm 2, item 1 | 268 |
| 1799 | 73, `Action(4)` | construct 1793, arm 1, item 1 | 280 |
| 1938 | 78, `Action(5)` | construct 1932, arm 1, item 1 | 293 |
| 3822 | 140, `Action(11)` | construct 3816, arm 1, item 1 | 503 |

This scopes the defect but does not authorize a reader exception. The
integration owner's boundary remains authoritative: preserve the parser's
successful indirect SUB-call status in fbc, emit consistent accepted statement
and arm ownership, create a new owner-controlled compiler snapshot, then require
both readers, the 54-case CallAndMessage controller, and damaged unmatched or
recovered arm refusals to pass.

The frozen candidate's `--explain FBL-PTR-001` output also remains the generic
`pointer safety diagnostic.` fallback. The repaired `FBL-API-029`,
`FBL-STR-023`, and `FBL-MEM-004` explanations are specific. This explanation
gap is separate from the compiler-contract blocker and still requires an
owner-controlled source change and rebuild after the freeze is released.

## Exact parser status-loss boundary

A second read-only trace found the exact compiler-side loss of successful
status. `cStatement()` initializes the route to `unmatched` and changes it only
when a grammar dispatcher returns true. For a variable-form procedure-pointer
call, the path is:

1. `cProcCallOrAssign()` enters `hAssignOrCall()`.
2. The variable branch calls
   `hAssignOrPtrCall(cVariableEx(chain_, TRUE), iscall)`.
3. `cFuncPtrOrMemberDeref()` recognizes the procedure-pointer type and calls
   `cProcCall(NULL, subtype, expr)`.
4. `cProcCall()` consumes and emits a valid `SUB` call, then intentionally
   returns `NULL` because a `SUB` has no expression result.
5. `cVariableEx()` propagates that `NULL`, so `hAssignOrPtrCall()` exits false.
6. The later statement dispatchers see the already-consumed end of line and
   also return false. `fbSemanticModelStatementEnd()` therefore emits
   `STE ... unmatched unmatched`.

Direct procedure calls do not lose this status. `hProcSymbol()` invokes
`cProcCall()` and then returns true unconditionally, whether the accepted call
has a value result or is a `SUB`.

The repair must not reinterpret an arbitrary `NULL` expression as success.
The narrow invariant is to preserve an explicit "accepted indirect SUB call"
status at the point where `cFuncPtrOrMemberDeref()` selects `cProcCall()` for a
void procedure-pointer subtype. That status can be returned through the parser
call chain, or stored as statement-local semantic route evidence and consumed
only when the outer route remains `unmatched`. In either design, the final
statement outcome must still come from the existing error-count delta. A
damaged call may therefore carry the recognized route, but it must remain
`recovered` so both readers refuse the affected arm atomically.

`fbSemanticModelStatementOperation()` is not sufficient by itself. It appends
an `SOP` provenance row immediately and retains no statement-local route state
for `fbSemanticModelStatementEnd()`. No compiler source was changed during this
trace.

## Full-model failure scope

The complete rejected model was measured again by joining native `K node ...
call-kind indirect`, `OWN node`, `NT node`, `ST`, and `STE` rows. It contains
26 compiler-confirmed indirect call nodes with complete statement ownership:

- All five value-returning calls have native `integer` result types and end as
  `call-or-assignment/parsed`. They are fixture lines 34, 35, 36, 37 and 40.
- All 21 void calls have native `any` result types and end as
  `unmatched/unmatched`. They are fixture lines 49, 50, 51, 52, 56, 61, 68,
  73, 78, 84, 90, 96, 106, 111, 116, 121, 130, 139, 140, 145 and 150.

The 21 failures include ordinary callback variables, loop bodies, multiline
and single-line IF arms, a callback field (`Holder.Action(12)`), guarded calls,
joined flow and static storage. The four direct IF-arm failures reported above
are only the subset for which accepted arm ownership makes the contradiction
immediately fatal to the readers. The exact 21-to-5 split proves that the defect
tracks the intentional no-result return from an indirect `SUB`, rather than IF
syntax, nullness, flow state or source layout. The owner repair and regression
must cover all void indirect calls, not special-case the first failing arm.

This measurement used the already pinned model
`D06ADD29CAFA31F12FD6ACD9FFE9823549187D1D4E5A85672617C9FA0F6E79FB`.
It changed no source, model, reader, fixture, candidate or receipt.

### Route-only reader simulation

A bounded derived-model simulation changed only the 21 affected `STE` rows
from `unmatched/unmatched` to `call-or-assignment/parsed`. No fact, owner,
source location, call node, control edge or footer count changed. The derived
model SHA-256 was
`C06B3EE8876CE31AA0C34764A53BAC8D2E7BC8D438252C4533F3F80D86172513`.

The current independent `sidecar.py` accepted that model with 27,294 rows, one
module and 145 statements. The frozen combined candidate's internal reader also
accepted it and produced the exact 14 expected `FBL-PTR-040` findings for
`test_indirect_call_semantics.bas`: exit 0, `semantic_accepted=1`, zero source
or operational errors, and unchanged fixture bytes.

A second derived model changed only statement 1662 from the corrected
`call-or-assignment/parsed` ending to `call-or-assignment/recovered`; its
SHA-256 was
`5AEB5B5EA7185F52EFDF6289905BCE2C20A2E0D4EC6FB9EAE6DBF1A174DB6A9B`.
The independent reader rejected it with `IF statement has no accepted direct
arm ownership`. The combined candidate exited 2 with `reason=model-invalid`,
`semantic_accepted=0`, one operational error and zero partial findings.

This proves, for the pinned full model, that correcting the parser-selected
statement route is sufficient for both readers and the intended linter result.
It also proves that retaining the existing error-count outcome preserves the
atomic recovered-arm refusal. This was a derived-model design check, not a new
compiler build, genuine-emission proof, 54-case controller run or qualification.
Its temporary compiler and models were not release artifacts.

## Narrow repair recommendation

The statement observation stack is the smallest recursion-safe status channel.
An output flag threaded only through `cVariableEx()` would miss the other valid
entry paths through implicit or `With` members and `cVarOrDeref()`. A single
unstacked parser flag would also need special save/restore handling because
single-line IF parsing recursively invokes `cStatement()`.

The owner-controlled repair can remain limited to these points:

1. Add one initialized Boolean to `SEMANTIC_SOURCE_STATEMENT` recording that the
   current grammar recognized an indirect `SUB` call.
2. Expose one setter and one query through `semantic-constructs.bi`. Both must
   remain inert when semantic export is disabled and must validate the current
   statement stack before touching it.
3. In the void-procedure branch of `cFuncPtrOrMemberDeref()`, set that status
   only when `fbGetIsExpression()` is false and the parser is about to invoke
   `cProcCall(NULL, subtype, expr)`. Do not set it for a failed type lookup or
   for the expression-context error-recovery branch.
4. In `cStatement()`, after a false `cProcCallOrAssign()` result, use the status
   to select `call-or-assignment` before trying unrelated routes. After a false
   `cAssignmentOrPtrCall()` result, use the same status to select
   `pointer-or-assignment`. The nested statement stack prevents the status from
   leaking across inline IF arms or colon-separated statements.
5. Keep `fbSemanticModelStatementEnd()`'s existing error-count calculation.
   Valid calls become `parsed`; malformed calls recognized through the same
   route remain `recovered`; truly unrecognized syntax remains `unmatched`.

This preserves the top-level parser-selected route without treating every
`NULL` AST result as success. It covers simple callback variables, callback
fields, implicit/`With` fields and explicit pointer-dereference call syntax.
Focused acceptance should include each form, a nested single-line IF, a
colon-following statement that proves no status leakage, and malformed argument
and parenthesis cases that remain recovered and are rejected by both readers.

The missing `FBL-PTR-001` explanation must describe both of its qualified
consumers, not only the new receiver case. Its exact scope is a compiler-selected
dereference or instance-method call whose stable local or ByVal pointer can be
null along compiler control flow. Exact bindings, access/receiver ownership,
guards, joins, loops and no-return paths establish the state. Allocation failure
remains `FBL-PTR-002`; fields, arrays, unstable aliases, escapes, opaque calls
and interprocedural state remain quiet. No automatic rewrite is offered.

This recommendation changes no frozen compiler, reader, linter, fixture,
catalog or candidate input.

## Live owner-patch review

At 2026-10-10 19:55 UTC, the integration owner's in-progress parser patch was
reviewed without changing it. Its `cStatement()` save, clear and restore around
`parser.stmt.call_parsed` is recursion-safe. The initial static review also
concluded that the setter in `cMaybeIgnoreCallResult()` would be bypassed by the
documented early NULL return for a `SUB`. The emitted `.206` regression later
disproved that conclusion: these indirect calls reach the helper, set the
status and then intentionally return a NULL expression. That earlier
setter-location concern is superseded and must not be used as a reason for a
second status setter.

A follow-up route audit found that the current `hVarSymbol()` change cannot
repair the `#lang "fb"` fixture even after moving the setter. `hVarSymbol()` has
one call site, at line 694, inside `hAssignOrCall_QB()`. The non-QB
`hAssignOrCall()` path sends variables and implicit fields through
`hAssignOrPtrCall()` at lines 751 and 754. That helper exits false on a NULL
expression at lines 708-709 and does not query `call_parsed`. Thus the current
patch's only flag consumer is outside the failing fixture's language path.

The required correction was therefore limited to consuming the already-set
status after both modern NULL-result paths. `.206` made
`hAssignOrPtrCall()` and `cAssignmentOrPtrCall()` return the scoped flag and
covered the `With` member branch. The existing error delta still decides
`parsed` versus `recovered`. No owner-controlled source or qualification input
was modified during this review.

## Observed `.205` focused result

The owner built `bin/fbc-audit-integration.exe` successfully at 20:02:44 UTC,
SHA-256
`AEC42A023210767C42172939305653F7978C2E80D0BCCB35AA80CE6343C6C175`.
The matching candidate build also completed with source-read qualification and
zero changed inputs, SHA-256
`79F1C511E9CCE33BF359AF8A4F16489BCC54F0A25334CECDEC0060622257C8A3`.
Those build results do not qualify the pair.

The new focused IF-arm test failed for both gcc and gas64 before its route
assertions. The independent reader reported `Array storage expression lacks
accepted ownership` for the generated void-call model. The test intentionally
places `actions(0)(3)` and `actions(0)(8)` in accepted IF arms; with the modern
dispatcher still returning false for the consumed NULL result, array-storage
validation is the first reader check to observe the same unmatched-statement
ownership defect. This does not supersede the original failure; it exposes the
same missing modern route earlier in validation order.

Evidence is
`migration-test-logs/INTEGRATION-RELEASE-205-IF-ARMS.log`, SHA-256
`D7541C66A3B11B2BC9E24B737FA1DE0B73B4E150A5AFD6EAE6EAEE9808169E31`.
The run executed five selected tests in 56.467 seconds; the four unchanged
IF-arm tests passed and the new void-pointer test errored on both backends. It
must not be reported as a passing compiler regression.

`INTEGRATION-RELEASE-205-FREEZE01.json` was written before the new producer was
built and contains an empty `ProducerSHA256`. It is therefore a source-input
checkpoint, not a complete paired-image freeze. After correcting both modern
NULL-result routes, the owner must build a new producer, rerun this one focused
test, and establish a fresh freeze with the actual producer hash before reusing
any matching evidence. No hard-worker source, fixture, binary or test process
was changed or launched while observing this result.

## Observed `.206` correction and focused qualification

The owner added the missing modern flag consumers and established coherent
`INTEGRATION-RELEASE-206-FREEZE02.json`, SHA-256
`AD33C2F89EC8F10DD88C1E018CDAD960C3E5A844574EC7DA62DCC3BD7D072391`.
Its producer hash is
`FF2C925BE2939EDBF17604B3A775A10DC3D74603E1823569CEB584A95B7EA43A`;
all 258 producer-source pins and all 511 linter/input pins matched during the
hard-worker check. The paired candidate is
`C4C6909BE67B11CC3CD9D1C1718C9BA3BDE05EFC61FF806F348EAC930638F009`.

The corrected void-pointer IF-arm test passed on gcc and gas64 in 2.604
seconds. Its log is
`migration-test-logs/INTEGRATION-RELEASE-206-VOID-CALLS.log`, SHA-256
`6A49977F6CA3DA69F85CABF8672C17A05B07CC4108915F8F09C87CE672B54BEB`.
The call-message controller then passed all 54 cases, 65 focused exact sites,
five portable exact sites, 12 encoding cases and 13 atomic refusal cases. Its
receipt is `INTEGRATION-RELEASE-206-CALL-MESSAGE.json`, SHA-256
`7883556732CBC095379094270BC2D578D4099671DC8B69A1912983848E128DCB`.
These results supersede the earlier setter-location hypothesis above: the
setter is reached, and the modern consumers were the missing repair.

The other six hard-family controllers then passed on the same pair: C stream
45 cases/19 sites, C library 35/41, C errno 37/25, CString 44/54 plus 11
portable sites, environment pointers 28/19 and pointer subtraction 29/16.
Together with CallAndMessage, `.206` has 272 focused cases, 239 focused exact
sites and 16 portable exact sites. Every receipt pin matched during the
hard-worker audit. The producer image and all 258 producer-source plus 511
linter/input `FREEZE02` pins also matched. Receipt SHA-256 values are C stream
`58A947D3484270411AEDDF745DAF0B9B6ABCB637B88767D964310A19CDA8D3A8`,
C library
`F97B4CAF97BD12F9C0BD6EEDA2F63435C8EDC8B3FF11ED61941F047A1D82E2B4`,
C errno
`0B7AD6A6D6FCCBE5D0C2985D3420ACE7CDB065B3505D396D7B95F952D4EE1522`,
CString
`CF97EBC545B311E5A09C6517EAE4381A0C0C711DF44AC4B0622A753110DE11A1`,
CallAndMessage
`7883556732CBC095379094270BC2D578D4099671DC8B69A1912983848E128DCB`,
environment pointers
`AD834D48C3AACA120033B9DC56ED87179C3D2CBAFE89AF8D6621B9C342CF3A30`
and pointer subtraction
`CF225D798E8610F59E02122AB85D6DD247670702DF238634061ADD51A2F93F41`.

This is focused proof for the repaired `.187` contract. It does not by itself
qualify the full all-default combined tool or authorize installation.

## Dense policy-phase discriminator

The owner's one bounded `.206` dispatch diagnostic completed semantic loading
at 17.150 seconds, source-rule workers at 20.226 seconds and Boolean replay at
30.325 seconds. It then remained inside `RunFilePolicyChecks` until the 61.071
second diagnostic timeout. The receipt is
`INTEGRATION-RELEASE-206-DISPATCH-DIAGNOSTIC.json`, SHA-256
`6C0F73FA1D3CD44D21551776764D5851B48893C5AE88930FBAA43119A48A72C2`.
This is a bottleneck measurement, not default qualification.

### Boolean replay ownership discriminator

The frozen source repeats part of the original-model work before it reaches
the measured secondary-model validation. `FblintStartCompilerBooleanReplay()`
builds the Boolean expression scratch, the complete statement/node replay
frame and the prepared statement set on the main thread before it starts the
compiler worker. Those local arrays are then discarded. When
`RunCompilerBooleanChecks()` runs, it builds the same three products again.
The expression scratch has a bounded nonce-owned cache, but the statement/node
frame and prepared statement set do not.

Retaining that original frame under the exact model digest, schema index nonce,
root path and rule-selection key would remove duplicate main-thread scans. It
would not, by itself, satisfy the 30-second gate. The nested trace attributes
14.848 seconds of the 18.829-second Boolean interval to loading and validating
the expanded model after the compiler worker completes. Original-frame reuse
must therefore be paired with either qualified background analysis of the
expanded model or a compiler contract that makes replay unnecessary. Skipping
the expanded-model proof is not an acceptable optimization.

The dense input is not an empty Boolean-macro case. Its model contains 20 `ME`
expansions, including macro-provided `And`, `Or` and `Xor` operators, plus nine
statement macro-range records. A raw-source keyword preflight cannot prove that
replay is unnecessary. Any narrowed query must use the validated expansion and
typed-expression evidence and must retain the complete path for an uncertain
case.

The focused acceptance boundary is output parity for `test_boolean_rules.ps1`,
`test_boolean_algebra.ps1`, `test_comparison_rules.ps1`,
`test_conditional_results.ps1`, `test_nested_conditionals.ps1` and
`test_branch_structure.ps1`, including their macro, include, encoding and
damaged-model refusals. The exact dense case must then complete within the
existing 30-second gate. This discriminator used only the saved receipt and
frozen source/model. It did not launch another linter or compiler process.

### Original-graph coverage prerequisite

A bounded producer and independent-reader probe now narrows the safe replay
boundary further. The current `.206` producer supplies sufficient original
graph evidence for every existing macro fixture class reviewed: nonphysical
comparison expressions with operands and comparison storage, nonphysical
logical expressions with their operands and logical storage, `original-iif-inputs`
for nested conditional results, and parsed statement ownership for whole
statement macros. The exact dense model likewise already owns its macro-provided
`And` and `Or` expressions, both operand expressions and the containing
statement. Its only physical `IIf` is unrelated to macro replay.

The four focused probe models and the exact dense model were accepted by the
independent schema-27 reader with current source revisions. Exact model,
fixture, producer and reader pins are in
`THROUGHPUT-BOOLEAN-ORIGINAL-COVERAGE-20261010.json`, SHA-256
`D9D8E4AFC01B0E08D96C02C29A8C073EF3EF063A4BDF07A4326D610F8D88EEF0`.
This probe changed no shared compiler or linter input and ran no linter or broad
test suite.

The smallest safe owner change is therefore an enabled-family, per-statement
original-coverage proof in `PrepareBooleanReplayStatements()`. A statement may
leave the replay set only when every enabled Boolean family has the required
validated `H`/`E`/`EX`/`K`/`MR`/`ST` ownership and storage evidence in the
original model. Any missing link, older producer, exhausted validation budget
or uncertainty must retain the existing replay path. The established
`ComparisonOriginalReplaySlots()` check is the conservative precedent; raw
source spelling is not negative evidence. This makes the secondary model a
fallback for genuine evidence gaps instead of a cost paid for every macro
statement. The focused parity set above and the exact dense 30-second gate are
unchanged.

### `.207` control-flow cache second review

The integration owner has started a bounded shared control-flow cache instead
of adding another rule family. The pre-change timing receipt is
`INTEGRATION-RELEASE-207-CONTROL-BASELINE.json`, SHA-256
`97DB92AE5AEA500DD051F4288F3C8EFF4354AEB2C520B951D46676CA8189A37D`.
It measures 30 uncached index passes in 4.505 seconds and must remain a baseline,
not post-change qualification.

A hard-worker read-only review found the cache ownership boundary conservative.
The cache is keyed by the schema-27 index nonce, model row count, control-block
count and fixed byte budget. Corruption budgets run before a hit; an undersized
cache falls back to the complete indexer; managed block strings are copied; and
the owner nonce is published only after all blocks and scratch rows are saved.
The `N`, `CB`, `CE`, `J`, label `T` and SELECT `BLK` masks cover every scratch
field written by `IndexCompilerControlFlow()` and its closures. Fresh loads get
a new nonce, while `Schema27SuspendIndex()` and `Schema27ResumeIndex()` restore
the exact saved rows, aliases and original nonce, so resumed original-model
ownership is valid.

The reviewed cache module is SHA-256
`D2D4E88F922CED16A32482CE0DA86E3894C4E7E0277CBAE6C6D82C9E341E20A9`;
the including control-flow module is
`BAE16A47FA6214FE0760AC8897317D98F4ABE975350EFEBC728B4DA2525327B9`.
The current focused reader source is
`5E9852CFA9A0D85498157D633E42D26C3580AE720A557A3AA22F5561C7EB23CC`
and its rebuilt executable is
`FCD450A6E0B447EFC8AFEE3CD211CDB91DA2B8D89460FC308F0AC8EBD92E01CE`.
The owner's focused cache receipt is
`INTEGRATION-RELEASE-207-CONTROL-CACHE.json`, SHA-256
`E9E60CFA03322D7D4325C5C7A8A54FB7949BB2EA16A771A7532AB2A034AA41AE`.
It passes win64 GCC, win64 GAS64 and win32 GAS readers, including cold/hot field
equality, all-row scratch replay, caller string independence, alias preservation,
budget-before-hit refusal, tiny-budget fallback and replacement-nonce misses.
Thirty repeated indexes improve from 4.505 to 0.219 seconds. The coherent
candidate build also exits zero with source-read qualification; its image is
SHA-256 `575B8A540015618E54585A81AE8AF2D67EE879ADAF10D52E3831DAD32C6CA515`.
The two existing consumers pass 38 file-policy and 34 string/file-policy cases.

The cache does not complete the release gate. The corrected saved dense trace
reaches semantic-model completion at 17.598 seconds, finishes 45 context rules
in 6.495 seconds, starts `RunCompilerBooleanChecks` at 21.002 seconds and does
not finish that rule before the 30-second ceiling. It produces no final summary.
The owner receipt is `INTEGRATION-RELEASE-207-DENSE.json`, SHA-256
`3E020D045C65CD0929EADD573BC59467F940A150B04CCF60ABD41FC1EEE78B39`.
All 514 frozen linter inputs and 258 producer sources were rehashed afterward
with zero drift. Exact log pins, focused consumer pins and the unchanged Boolean
prerequisite are recorded in
`THROUGHPUT-207-DENSE-TRACE-REVIEW-20261010.json`, SHA-256
`15B06FCE399D4991B575F64A66D9509C2263DEC534971FE0AF3BBF8946D47539`.
No shared source was edited and no dense or broad test was repeated by this
review.

A read-only independent-reader inspection of the exact pinned model found
165,028 rows, 5,468 nodes, 6,927 expressions and 85 runtime-call nodes. The
only runtime aliases were `pow` (83), `fb_PrintString` (1) and
`fb_StrAllocTempDescZEx` (1). There were zero calls relevant to FBL760,
FBL762, FBL763 or FBL517. The source likewise contains no OPEN, INPUT, WRITE,
GET, PUT, SEEK, LOC or LOF statement. Despite that empty rule domain,
`RunFilePolicyChecks` constructs control-flow, reachability, file-mode,
expression-provenance and file-position indexes before it can finish.

This enabled-rule-aware runtime call preflight remains a safe secondary
optimization after the Boolean gate. The `.207` dense trace stops inside
`RunCompilerBooleanChecks`, before file-policy dispatch, so this preflight must
not displace the original-coverage prerequisite above. Place it after the
existing capability checks and before
`IndexCompilerControlFlow()`. It should scan `ContractNodes` once through
`FileCallRuntime()` and continue only when an enabled rule has a matching
runtime family:

- FBL760: `fb_FileOpen`, `fb_FileOpenEncod` or `fb_FileOpenShort`;
- FBL762: the five aliases accepted by `FilePolicyTextUnit()`;
- FBL763: `fb_FileSize`, `fb_FileTell` or `fb_FileLocation`;
- FBL517: `fb_FileInput` or an `fb_Write` family call.

The preflight must remain after schema/capability validation so a missing
semantic contract still fails under `--require-semantic`. It must require an
actual runtime-origin call, not merely a similarly named source symbol. A
positive preflight must retain the complete existing analysis unchanged. The
acceptance check is both existing controllers,
`test_file_policy_semantics.ps1` for FBL760/FBL762/FBL763 and
`test_string_file_policy_semantics.ps1` for FBL517, plus the exact pinned dense
case: identical findings, per-rule selection, suppression and encoding behavior
for the focused controllers, and a completed default summary inside the
30-second ceiling. No extra dense run was launched and no shared source or
frozen input was changed to obtain this diagnosis.

### Boolean original-coverage contract review

The original-model probe proves that all macro-origin operators currently
present in the reviewed models have useful operands, storage and ownership.
It does not yet prove that the set is complete. `macro-input-unit` identifies
only the first invocation token, while `MR token-*` records describe tokens the
expansion actually consumed. The `parsed-macro-expressions` and
`macro-expression-token-inputs` capabilities, the independent sidecar and the
fblint reader all validate positive links, but none publishes or verifies an
expected macro source-operator count. A missing producer record therefore
cannot presently be distinguished from a macro expansion with no relevant
operator. Raw macro spelling cannot close that gap.

The exact dense model has 20 expanded macros across 12 active statement
identities. It contains 28 direct macro-origin operators, and every present
operator has complete `EX`, operand and statement-owner evidence. Three are the
`And`, `Or` and `Xor` operators in statement 9810. This confirms that the
existing evidence is useful; it is not deletion-detecting closure. Exact model,
source, producer, independent-reader and controller pins are in
`THROUGHPUT-BOOLEAN-COVERAGE-CONTRACT-20261010.json`, SHA-256
`1380A47C78E655A464E7CA03B5A04613F1F9B2A90A7672405FCE473D69E6637E`.

Before `PrepareBooleanReplayStatements()` clears replay for macro statements,
the producer must add an independently derived expected count and ordinal for
each parser-captured macro source operator, and both readers must require exact
coverage of the corresponding expansion, operator, `EX`, operands and accepted
statement ownership. Deletion and corruption controls must fail closed. The
linter may then clear only the enabled family whose per-statement evidence is
complete; absent capability, count mismatch, validation-budget exhaustion or
uncertain ownership retains the current expanded-model replay. This is the
smallest safe prerequisite for the owner. It changes no current build input,
runs no linter or broad suite, and does not weaken the exact dense 30-second
acceptance gate.

### `.208` parsed-expression coverage review

The integration owner's in-progress `.208` producer now provides capability
111, `parsed-expression-input-coverage`. It counts parser operand captures
before folding separately from successful final `EX` bindings and publishes
per-statement `parsed-operand-count` and `parsed-expression-inputs` receipts.
Both readers require an exact match with statement-owned `EX` rows. This
supersedes the preceding `.207` expected-operator prerequisite for those `EX`
graphs without weakening the fail-closed replay requirement.

The owner's exact dense inspection was independently accepted. It reports
166,347 original rows, 6,927 expressions, 1,658 `EX` operands, 659 statements,
11 macro statements, zero macro-statement gaps and zero original/expanded
operator differences. Boolean macro statement 9971 has 38 expressions and all
seven expected multiply, add, And, Or, divide, subtract and Xor operators with
coverage `available`. The model is SHA-256
`EEC582BEAFFEBCE469544F6B2B184989DEECC41AC7446AB37D4E652E6F6BC98D`;
the inspection is
`556426E8086A05B462D618039C4841F2E6D83733CD5E1D9A11B2F1583BDA5D1B`.

The review found one narrower conditional-expression gap. A built-in `IIf`
is identified by a matched `H parsed-iif` marker and
`K original-iif-inputs` receipt, not an `EX` row. Both current IIf validators
prove only the pairs that remain. In an in-memory discriminator, removing both
rows for dense expression 502 and repairing the generic END detail total from
148661 to 148659 was accepted by the independent `.208` reader. Statement 7013
still advertised parsed-expression coverage `available` and its two `EX` rows
were unchanged. The existing producer controller has one-sided deletion and
corruption cases but no paired deletion with a repaired total. Unlike original
IF conditions, no statement grammar inventory independently requires the IIf
pair.

The owner must therefore retain expanded-model replay whenever an enabled
family can depend on IIf evidence until a parser-side per-statement occurrence
count, or equivalent independent grammar inventory, is enforced against
complete H/K pairs by both readers. Add a paired-deletion control with repaired
generic totals. Default Boolean constant checks enable conditional-expression
analysis, so this boundary applies to the exact all-default gate. Exact source
pins, the no-file discriminator and the unchanged focused/dense acceptance are
in `THROUGHPUT-208-EXPRESSION-COVERAGE-REVIEW-20261010.json`. This review made
no shared build-input change and ran no compiler, linter, dense gate or broad
suite. The final receipt SHA-256 is
`2D430D959648991A0F23805EED24BF1647C8DE4ECF2E02E2316EB444AE4C0AF1`.

At 17:24:42 the live `.208` consumer began skipping both `ME` and `MR` handling
whenever `Schema27ParsedExpressionInputs()` is true. That check runs before any
IIf-family closure. The paired-deletion discriminator is therefore a focused
qualification blocker for the current default and conditional-expression path,
not only a prospective contract improvement. EX-only selections can still use
capability 111 when their remaining family contracts are complete.

The owner's first focused runs expose a separate reporting regression. The
Boolean algebra controller keeps all 117 findings but moves seven macro sites
on lines 165-171 from statement column 5 to invocation column 14. The shared
Boolean controller keeps all 40 findings but moves five macro sites from
column 5 to columns 8, 19 or 27. In replay mode the collectors deliberately use
the saved `BooleanReplayStatement.Site*`; after the new skip, `IsReplay = 0`
selects `BooleanExpressionSite()`, whose `MR`/`MI` fallback reports the macro
invocation token. Preserve the pre-skip macro reporting anchor independently
of `NeedsEager` and use the old statement site for findings supplied by the
original model. The reviewed expectations are the compatibility contract.

The later live source adds `OriginalReplaySites` and uses it in the direct
Boolean, algebra, comparison, metric and conditional-expression reporters.
That is the correct presentation-only shape, but it is not yet a frozen or
tested correction. One related reporter was missed. `CollectNestedConditionalOperands()`
still selects its saved statement anchor and appends the expanded-anchor message
only when `IsReplay` is nonzero. The accepted nested-conditional model maps the
owning assignment on line 11 at column 5 and the nested `Choice` expression at
column 32. After the new replay skip, `FBL-STYLE-010` would use column 32 and
omit the message that the existing controller explicitly requires. Resolve the
owning statement slot before that branch and treat `OriginalReplaySites` like
replay for both the site and message. Keep the mapped nested site for ordinary
non-macro original analysis. This conclusion comes from pinned source, accepted
model and existing-controller inspection; no new linter or compiler run was
made.

The owner-run exact default gate also times out at 32.034 seconds without a
summary. The selected 242-site grouping control reaches semantic-model
completion at 29.154 seconds and then times out at 30.383 seconds without a
summary. The damaged-footer refusal passes; the stale control also times out.
These are failed `.208` acceptance results, not qualification. Do not repeat
the same dense or grouping gates until the IIf closure, complete site-preservation
correction and measured model-load regression have a corrective change.

### `.208` first-pass graph profile review

The owner's completed first-pass reader profile accounts for every graph
validator in production order. On the exact 166,347-row dense model, load takes
1.888 seconds, token freeze 0.098, graph validation 5.539 and shared identity
0.696. The measured graph children total 5.538 seconds, leaving only 0.001
seconds outside the named validators. `Schema27ValidateReferences()` is the
largest graph phase at 1.615 seconds. Assignment storage takes 0.547 and the
existing expression-receipt validator takes 0.391.

`Schema27ValidateParsedExpressionInputs()` takes 0.146 seconds, 2.63 percent of
graph validation and 1.77 percent of the four named metadata phases. It is not
the cause of the earlier 15.405-second saved graph interval. The profile rules
out one hidden dominant graph phase in that run, but it does not isolate the
cause of the cross-run timing difference. This reader profile does not exercise
rule dispatch and does not satisfy the 30-second all-default gate.

Exact input pins, arithmetic and the qualification boundary are recorded in
`THROUGHPUT-208-GRAPH-PROFILE-REVIEW-20261010.json`. The review used saved
owner evidence only. It launched no compiler, linter, dense gate or broad suite
and changed no source, build input or installed tool. The next useful owner
step remains the IIf deletion contract and complete macro-site parity fix,
followed by the bounded affected controllers and one exact frozen acceptance.

The later owner-labeled `GRAPH-PROFILE-MT` run uses the same 166,347-row model
and accepted metadata path. Its four named phases total 14.195 seconds versus
8.221 in `PROFILE03`: load is 1.79 times slower, graph validation 1.65 times
slower and shared identity 1.93 times slower. The graph children again account
for the whole interval within 0.002 seconds. The cost increase is distributed:
references rise to 2.640 seconds, assignment storage to 0.993 and expression
receipts to 0.900. Parsed-expression coverage rises only to 0.164 seconds and
is 1.79 percent of graph time.

This strengthens the conclusion that capability 111 validation is not the
hotspot. The product build documents `-mt` because `--jobs` above one requires
it, but the saved profile build log abbreviates the compiler invocation. Treat
the runtime-mode identity as owner-labeled until the exact command is pinned in
a receipt. Do not optimize the new validator from these timings. First preserve
the required contract and location fixes; if throughput still fails, compare
the coherent release flags with a self-contained command record. No new build
or test was run for this review.

Static review identifies one bounded candidate if the corrected combined tool
still misses its time gate. `Schema27ValidateReferences()` calls
`Schema27Fields()` before its tag switch for all 166,347 rows. Its cases consume
18 tags containing 127,672 rows. The other 38,675 rows, 23.25 percent, contain
396,331 fields, 32.11 percent of every field decoded by that pass. The loader
has already decoded and validated those records through `Schema20Fields()`,
`Schema27ValidateSourceRecord()` and `Schema27Add()` before graph validation.

A low-risk implementation can build a temporary `UByte` membership array from
the existing 18 tag chains, retain the current global row-order loop, and skip
`Schema27Fields()` only when membership is zero. The dense array is 166,348
bytes; the schema row limit bounds it at 16,777,217 bytes. Allocation failure,
an out-of-range chain or a missing case must fail closed. This is a candidate,
not a measured correction: accepted and damaged reader parity plus the exact
default gate remain required. It was not implemented because the integration
owner owns shared inputs and the IIf and location defects come first.

### Live Boolean checkpoint after profiling

At 17:51 the integration owner changed the Boolean worker, replay and rule
modules. The worker preflight now calls `IndexBooleanReplayFrame()` with node
capture disabled. The actual rule indexes typed nodes only when `NeedsReplay`
is nonzero. This removes the discarded preflight node payload identified in
the `.206` review while retaining the typed-node equivalence proof before an
expanded model can publish findings. The current pins are:

- `fb_linter_boolean_replay.bi`: `55155FDE9B9D796178680F90D666791FA52EAA5BFC453BE65D7AF2A81BD6850E`
- `fb_linter_boolean_worker.bi`: `0F11FC13A13502FDB1C8B227ABC9F7617C9CF42CA5D45F1074CDA166E95E4818`
- `fb_linter_boolean_rules.bi`: `A4C59917A2AEBFFAE113B9F3C633CB9C44F73234A0705EDBB89EE4D7C29EA5CA`

This is not yet a correctness checkpoint. Both `ME` and `MR` branches still
skip replay solely on `Schema27ParsedExpressionInputs()`, before deletion-proof
IIf closure. `fb_linter_nested_conditionals.bi` is unchanged at
`949EA75D9131AFC64BCB6B8395D9AACC9C87C8A4A93EC6804E714953713AFB00`,
so its site and explanation branches still ignore `OriginalReplaySites`. No
build or controller receipt exists after these source timestamps. Do not name a
new freeze from this live state until both defects and bounded parity controls
are complete.

### Implementation-ready IIf coverage contract

The smallest compatible repair extends capability 111 rather than introducing
another capability or replay heuristic. For every `ST` in a module whose
`parsed-expression-input-coverage` capability is `available`, require exactly
one additional statement-owned property:

`K symbol <statement-owner> parsed-iif-count:<statement-id> <export-count>`

The row must be present even when the count is zero. The statement owner,
statement suffix, module and uniqueness rules must match the existing
`parsed-operand-count` and `parsed-expression-inputs` rows. The count is the
number of completed `H parsed-iif` plus `K original-iif-inputs` pairs exported
for that statement, not the number of IIf tokens guessed from source text.

The producer implementation has four bounded hooks:

1. Add `iif_capture_count` and `iif_export_count` to
   `SEMANTIC_SOURCE_STATEMENT`, initialize both in
   `fbSemanticModelStatementBegin()`, and declare statement IIf capture/export
   helpers beside the operand helpers in `semantic-constructs.bi`.
2. In `cIIFFunct()`, after saving the three pre-fold expression identities and
   before `astNewIIF()` can consume them, record one parser capture. Mark it
   complete only when all three identities are positive and strictly ordered.
   A failed constructor therefore leaves capture greater than export and makes
   the owning statement unavailable.
3. In `fbSemanticModelIifInputs()`, increment the export count only after the
   result identity and module owner have passed their checks and both the H and
   K rows have been appended. Nested IIf calls naturally contribute one inner
   and one outer occurrence to the same current statement.
4. In `fbSemanticModelStatementEnd()`, require both capture/export equalities,
   the existing missing-input flag and a parsed outcome before publishing
   `available`. Publish `parsed-iif-count:<statement-id>` from the actual export
   count beside the existing operand count and coverage status.

The native reader can preserve its current validation order. After
`ExpressionReceiptsValidate()` has proved every IIf K row has one valid marker,
valid ordered operands and one accepted statement owner,
`Schema27ValidateParsedExpressionInputs()` should count those validated IIf
identities by their result expression's `OWN` statement. It must require the
new count row for every capability-111 statement and compare its bounded
nonnegative value with the observed total. Add the new prefix to the same
domain, owner, suffix, capability and duplicate checks as the two existing
coverage properties. Use the new count row's `WorkCount`; do not mix it with
the EX count row's scratch value.

The Python reader may count `original-iif-inputs` properties by result
expression ownership inside `validate_parsed_expression_inputs()`. The later
`validate_iif_inputs()` call already rejects every missing, duplicate,
unmatched, foreign or corrupt H/K side, so the whole reader accepts only fully
paired occurrences. Add `parsed-iif-count:` to the protected property-prefix
set and require it for every capability-111 statement. Keeping the two checks
separate avoids moving the established node and receipt validation order.

The focused damage matrix must include wrong, missing and duplicate IIf counts;
wrong owner and wrong statement suffix; and removal of both an H marker and its
K input receipt while `write_rows()` repairs the generic END totals. That last
case is the exact discriminator which the current readers accept. The positive
fixture must check zero-count statements, the single conditional statement and
the nested-IIf aggregate. Compact bindings/expressions modes must continue to
advertise capability 111 as unavailable and emit none of the three coverage
properties. Run the existing parsed-expression and IIf compiler controllers on
their bounded backends, the native reader control, the affected Boolean,
algebra, comparison, metric, conditional and nested-conditional controllers,
then one frozen dense acceptance. No unrelated suite is needed.

The reviewed pre-change pins are:

- `parser-quirk-iif.bas`: `6B70E1E5FE27091EC41F4B8C6206E6DAF72EF2EF774C4A88DBEC0F41303FBB73`
- `semantic-constructs.bas`: `B8EE3C4F3613A95CC4B66C884DAB949F8144CE82A6985022E3DDBDEB7B7A0582`
- `semantic-constructs.bi`: `DDB67D885A68ED6C211BCA38D3D0F884D3ACD4E3AADC3BD19531BFB69E53E260`
- `semantic-expressions.bas`: `F3E3F3A7849B6B2BF2B6DD070D7EAA3AF9D9E2206B3DCA16B4B0E5822396676A`
- `sidecar.py`: `3F1BCE1D2BFDED3727B036097438B351218204CB19D16F7D965996A3BF69301F`
- `semantic_iif.py`: `C0EF66C30A0E224D3674758C3CE09339D3697D375FE62026723B6EE612A6AE5D`
- `parsed_expression_coverage.py`: `D21534AA4DAE06AB9E4284A92223D77CAA00EFC7C4FE7335BDE0B09F67D374D0`
- `fb_linter_semantic_expression_receipts.bi`: `F2F5E4C47596031563B11B382893FE1AE83E77D9927B5C48804E6A292594413F`
- `fb_linter_semantic_expression_coverage.bi`: `7FD8A67076D82B08C74691A0ED33AFB4CA4F2FF14C02B17A670CAECB46A4850F`

This is a read-only implementation handoff. It changed no compiler, reader,
catalog, build input or installed tool and launched no compiler, linter, dense
gate or broad suite. The integration owner retains the coherent implementation,
freeze, qualification and promotion boundary.

### Read-only review of the owner's `.209` checkpoint

The owner subsequently implemented a compatibility-safe variant of the count
contract. New capability 112, `parsed-iif-input-counts`, gates the new
`parsed-iif-count:<statement>` row independently from capability 111. This is
preferable to retroactively making an older capability-111 model invalid: an
older model still loads, but `Schema27ParsedExpressionInputs()` returns false
and therefore retains expanded replay.

The producer increments one statement-owned count when the successful IIf AST
enters `fbSemanticModelIifInputs()`, before validating or appending the H/K
payload. Both readers count statement-owned `H parsed-iif` occurrences after
their existing whole-model pair validation and require exact equality. This
closes the demonstrated repaired-footer paired-deletion case. The narrower
claim matters: `parser-quirk-iif.bas` remains unchanged, so this is an
exporter-entry capture after `astNewIIF()`, not the stronger pre-constructor
syntax capture described above. Failed/recovered IIf construction is excluded
by statement outcome, but producer-call omission is not independently counted.

The compiler build receipt `INTEGRATION-RELEASE-209-COMPILER01.json` exits zero,
reports no changed source during build and pins private compiler
`fbc-audit-integration.exe` at
`75F28ED3E7AEAE9F8FDD9F2B72E0F7EBE4BDFC7F22DDFBDD488EBEB38B276BD4`.
Receipt SHA-256 is
`F9A675A1D03BFAB61EC3DE5753DA9FDBAFE67D818E98F188D9FA95165911E8A5`.
This is a compiler build qualification only.

The updated positive fixture covers zero-count statements, one direct IIf, two
nested IIf occurrences and one macro-provided IIf. Its independent reader run
passes both selected tests in 38.539 seconds. The native controller passes all
23 cases, including the exact paired deletion, missing/wrong/duplicate count,
wrong owner, missing/unavailable capability, legacy and legacy-EX-only fallbacks.
The native original has 152 complete statements; both legacy shapes report
zero and therefore cannot suppress replay. Evidence pins are:

- `parsed_expression_coverage.py`: `CF430C1B48744B8C190448DA80710646937533CB764CA93F97FF9A1758737E16`
- independent log: `63BCFD74501E68D4B096EE05650A5115585437EFFDDD465BF009593316399C0B`
- native build log: `4712AC3EF458000C26228E3F1E66BBF885C983BA0C1456631F5A97FA35AD7875`
- native 23-case log: `367B924147CB746D19D183799DB144D361760F699501B3A35DD8D46C36237692`
- native reader: `521E4A62E85078B45D925A9E3D71934FC104C94FF25D6AE649C8FB19DD5E850B`

The live source pins reviewed after those runs are:

- `semantic-constructs.bas`: `3A9507A1EFFF791E4EBB7F007279C22391FBAACF0409DCF12E5F9BC09EBB6AD9`
- `semantic-constructs.bi`: `3E5B942A86DFFD6AB1B95A0BB8B7EB0393536B360D8CCAF80CC40DCD357309C7`
- `semantic-expressions.bas`: `3D49FEA96A684B16AD1B8B5B9110345118F6D9FCCFC9A03CACE47CF10ED37BD2`
- `semantic-model.bas`: `F9E0A3F10F1DDFCC00E506CFAAF04F455A811A5723971172D2A840F2085DDA66`
- `sidecar.py`: `CFA81C7CB957361CEAB2EF11F8EEC89374772065D7265A92E5910334C2D5CCC0`
- `fb_linter_semantic_expression_coverage.bi`: `5D29C5CF046ED424134ED19BBD877ECC12DF84AD81FC0D41E210B9471D5677E1`
- `fb_linter_nested_conditionals.bi`: `57B5945E64BA1AFA7DE80EF351125E46E37E30E316747F40F338F8669A667E39`

The nested reporter now applies `OriginalReplaySites` to both its statement
anchor and explanation branch, which resolves the static `FBL-STYLE-010` gap.
No combined linter build, affected Boolean-controller receipt, frozen dense
acceptance, installation or promotion was present at this checkpoint. Do not
promote or close rows from the compiler and reader receipts alone.

The hard worker then ran one bounded independent-reader check against the
already-generated genuine dense `.209` model. It was not another linter run or
family controller. `Model.read()` accepted all 659 statements, found exactly
659 required `parsed-iif-count` rows, observed one IIf occurrence, and reported
both `parsed-expression-input-coverage` and `parsed-iif-input-counts` as
`available`. The process exited zero in 5.3 seconds. Pins are:

- dense model: `40724BD3906331BBFD85D6D41D2D73F7EDF0E185A21CC14DFA092854823369A9`
- independent reader: `CFA81C7CB957361CEAB2EF11F8EEC89374772065D7265A92E5910334C2D5CCC0`
- read-only controller: `54C986BDF560FFC338EF9615CEBD82B5B344D591C129946B02FB05BDC5F03F9C`

This proves dense model integrity for the new count contract. It does not prove
the combined linter's findings, output sites, elapsed time or promotion safety.
The next owner gate remains the coherent linter build, bounded affected
controllers and one frozen all-default acceptance.

### Read-only review of the frozen `.209` combined candidate

The owner froze ruleset `2026.10.209` in
`INTEGRATION-RELEASE-209-FREEZE01.json`, SHA-256
`08CAF9BE74B7132DAB5D064B62A9B80DDAB6E331D1C7A64F3D23A2EDEA156CD4`.
The freeze covers 522 inputs and explicitly excludes the parked `.201`, `.202`
and `.203` work. The paired linter build exits zero, observes no input change
during or after its source-read interval, and produces
`fb_linter_middle_candidate.exe` at
`A1F119BC3B70CF298547704AB6AEED5C7C81B2D14A7ED4E8B18017310B566278`.
Build receipt `INTEGRATION-RELEASE-209-BUILD01.json` has SHA-256
`BEB773A4D332BDC8821C1B700B90BD8DBDAB4559AE772931F9A2AF957DA4DD5E`.
This is a coherent build, not yet a qualified or promoted tool.

The independent and native dense-reader evidence is recorded in
`THROUGHPUT-209-DENSE-READER-REVIEW-20261010.json`, SHA-256
`02BA0E04F140691719FDD94290D5020B74FD6E78C2BA11392DF3C99C94E09F64`.
Both readers accept the pinned genuine model. The native graph profile spends
0.124740 seconds in parsed-expression coverage, so the new count validation is
not the dominant phase. This review did not dispatch linter rules.

The frozen all-default acceptance still fails its unwaived 30-second ceiling.
`INTEGRATION-RELEASE-209-DENSE.json`, SHA-256
`359F4F8A33C57C5389D48EB099D0F826922EED31BAEF1A13A9798729996BB613`,
records a timeout after 31.167 seconds with no summary and no input drift. The
semantic-model phase completes at 15.642 seconds and source-rule workers at
17.442 seconds. The trace then completes 104 context rules whose reported
times total 11.881 seconds before `RunArrayStorageChecks` begins. No completed
rule dominates that tail: the slowest is `RunSemanticPreprocessorPolicyChecks`
at 683 milliseconds, followed by `RunCompilerBooleanChecks` at 642 milliseconds.
The selected grouping control remains healthy: 242 exact sites in 19.584
seconds. Damaged and stale semantic controls both refuse analysis correctly.

The first two affected controllers do not show six semantic-rule regressions.
The `.209` generated fixtures appended `fblint: disable-line` after a lone
continuation underscore at `FBL-DESIGN-002` line 32 and five algebra sites.
FBC discards that physical tail, so these are not real comments and must not
suppress findings. The preserved artifacts and independent COM observations
confirm this boundary. The initial hard-worker diagnosis above was therefore
wrong: production `SuppressionCommentText()` and the general source lexer must
continue to reject these discarded-tail spellings.

The owner corrected both controllers after the `.209` receipt. Positive cases
now put `fblint: disable-next-line` on a real preceding comment, while the old
underscore-tail spelling remains a negative control. The corrected policy
sections pass on the unchanged `.209` pair. No production suppression repair is
needed. This correction does not waive the six original failures; it fixes the
test contract and retains the compiler boundary that exposed them. No shared
source, candidate or installed image was changed by the hard-worker review.

### Dense `.209` consumer-relationship discriminator

The owner's completed phase receipt records two additional operational errors
before the timeout: pointer-subtraction operand relationships and taint indexing.
One read-only pass over the already accepted dense model isolates a shared
consumer mistake. Both passes select candidates from lowered `E` class/operator
fields before proving that the row has the matching original `EX` operation.

For pointer subtraction, 134 lowered built-in subtract rows enter the current
predicate. Thirty-two have no `EX`, 24 have a non-binary or non-subtract `EX`,
and 78 are genuine original binary subtractions. None of those 78 has two
pointer operands. The rule therefore raises an operational error on an internal
or group-wrapper row before it can reach its pointer-type qualification.

For taint divisor indexing, the current predicate accepts 304 source-expression
mappings and finds 93 native nodes more than once. Requiring a matching
`EX binary` integer-divide or modulo operation leaves 167 mappings and zero
duplicate nodes. The first discriminator is native node 443 at source line 104:
expression 634 is the original integer division, while expression 636 is an
internal row with no `EX`. The trace's runtime string call at node 595 is the
last logged classified call, not the failed relationship.

Implementation and acceptance details are pinned in
`THROUGHPUT-209-DENSE-CONSUMER-RELATIONSHIP-REVIEW-20261010.json`, SHA-256
`20D1BED43626A3D0547363042B0D83E96B62BBB5240AF0BE2C43CF2F3F6C979E`.
The direct-BOP consumers should require complete original-input coverage and a
matching original `EX` before applying their existing lowered/native checks.
The taint pass must retain its separate 32-bit runtime-helper path, and both
passes must still fail closed if two independently qualified original
operations map to one native node. This is static evidence only. No source,
build, controller, candidate or installed image changed.

### Read-only review of the frozen `.210` pointer repair

The owner froze `.210` at `2026-10-10T22:25:48.4429259Z`. The pinned pointer
module is SHA-256
`E3BD22A4B49B738BB87E656A9708CCC37C03B90B1132153D986DDD180957B6E2`.
Its new branch at `PointerSubtractionIndexSites()` handles an absent `EX` row:
complete parsed-expression coverage makes that generated row a clean negative,
while legacy or incomplete input still refuses the relationship.

The branch does not yet handle the other half of the saved discriminator. The
accepted `.209` dense model has 24 lowered built-in subtract `E` rows whose
`EX` row exists but is not `binary subtract`, mostly group or internal wrapper
expressions. Lines 534 through 543 of the frozen module still report
`pointer subtraction operand relationship is incomplete` for every such row.
Only a matching `EX binary subtract` is a written pointer-subtraction
candidate. With complete parsed-expression coverage, a nonmatching original
family/operator must be excluded just like a missing original operation;
without that proof the existing fail-closed behavior must remain. Operand
range and semantic-operation agreement checks still apply after a matching
candidate is established.

Acceptance should exercise both generated forms, not only scalar normalization
with no `EX`: one focused control must produce a lowered subtract row whose
original `EX` is a group or another non-subtract family. The unchanged dense
model must then complete pointer indexing with zero sites and no operational
error. This review occurred after the `.210` freeze and made no frozen-input,
build, test, candidate or installed-image change.

### Focused frozen `.210` consumer result

After the owner process ended, two selected-rule commands exercised the frozen
candidate on the unchanged dense bundle. This was the narrow acceptance split
requested by the static review, not another all-default or broad-suite run.

`FBL-PTR-042` accepts the schema-27 model but exits 2 after 20.942 seconds with
`pointer subtraction operand relationship is incomplete`, zero findings and
one operational error. This confirms that the existing nonmatching `EX` rows
still reach lines 534 through 543. `FBL-SEC-026` accepts the same model and
exits 0 after 21.507 seconds with zero findings and zero operational errors, so
the taint divisor repair resolves its dense relationship failure independently.

The exact candidate, producer, model, module and freeze pins plus commands,
results and acceptance are in
`THROUGHPUT-210-DENSE-CONSUMER-CHECK-20261010.json`, SHA-256
`1E77550E61C9FB64AD4B29758C223C505200515E78A0AA3ED7502AF0B05453C1`.
All frozen inputs and all compiler-source pins still match. The next coherent
source change belongs only to the pointer candidate filter described above;
taint does not need another relationship redesign. No installed executable was
stopped or replaced.

### Existing focused control for the remaining pointer branch

No new fixture is needed for the nonmatching-`EX` case. The frozen pointer
fixture already contains `LeftValue * (MidValue - RightValue)` at line 168.
The same source shape occurs at line 199 of the pinned dense source, where
expression 1585 has lowered `E subtract builtin` metadata but its original row
is `EX group parentheses`. The saved owner controller stops in its first
`windows-direct` case with the same incomplete-operand error. Its log is
`migration-test-logs/INTEGRATION-RELEASE-210-POINTER.log`, SHA-256
`E37DACC2D4EED0D273E763C9944990249C7245384377D7A9368D6E9791A9A347`.

The narrow implementation order is therefore:

1. Find the candidate expression's `EX` row and owning statement.
2. If `EX` is absent or is not `binary subtract`, skip only when
   `Schema27ParsedExpressionInputs()` certifies that statement; otherwise keep
   the existing incomplete-operand refusal.
3. Once `EX binary subtract` matches, validate both operand identities and the
   existing `SemanticExpressionGetOperation()` agreement exactly as before.

The existing first-case controller failure and the selected dense failure are
the two positive discriminators. After the owner refreezes, both must exit zero
with accepted semantics and no operational error, while the current damaged
operand and legacy/incomplete-coverage refusals must remain. This observation
ran no compiler or linter and changed no shared build input.

### Read-only review of the owner's numeric accessor control

After `.210` ended, the owner began the next measured source phase. The current
pointer branch implements the corrected order above. The simultaneous schema
change adds a bounded raw-span fast path for `Schema27Number()`, and the
control-flow reader exercises signed, encoded, malformed, empty and range-edge
fields plus every field in the pinned dense model.

The first owner run accepts 1,237,635 cached fields and the same number after
forcing the cache budget to zero. Its 200,000-read sample reports 0.2011374
seconds for decoded reads and 0.0244613 seconds for direct reads. The log is
`migration-test-logs/INTEGRATION-RELEASE-211-NUMERIC-PROFILE.log`, SHA-256
`5DC50E1DE17D4B2369395E3D9B0316B557686A17C11D86651BC56A19E388A2E2`.

One controller proof gap remains before refreeze. `ReaderReferenceNumber()`
currently calls `Schema27Value()`. In cached mode that reference and the direct
span parser share `Schema27FieldCacheStarts`, so the comparison cannot detect a
wrong cached boundary that feeds both paths the same wrong field. Use
`Schema27UncachedValue()` for the reference. Rebuild only this bounded reader
and repeat `number-profile`; cached and forced-uncached counts must still match
the same 1,237,635 raw fields. This is a controller correction, not a production
redesign or reason to repeat a broad suite.

Exact reviewed pins and the remaining acceptance are in
`THROUGHPUT-211-NUMERIC-READER-REVIEW-20261010.json`. The source phase was not
frozen during this observation. The hard worker ran no compiler or linter,
changed no build input and claims no combined qualification.

The owner then corrected both reviewed source points. The reader's independent
oracle now calls `Schema27UncachedValue()`, while its separate timing helper
retains the previous cached decoded getter. The pointer filter now requires
`Schema27ParsedExpressionInputs()` before excluding either a missing `EX` or a
non-`binary subtract` `EX`, preserving legacy and incomplete-model refusal.
Current unbuilt source pins are:

- `test_control_flow_reader.bas`:
  `A46EB454A8895E85DFA0C980B7A3365D50F776CC985403D978DB22E2A5EB7F8D`
- `fb_linter_pointer_subtraction_rules.bi`:
  `58A8B9C8C150CD0BD592CA4AA80915F08B676285EC0EFE3894E8162D6FB3ED69`
- `fb_linter_semantic_schema27.bi`:
  `25ED7A97B81F28206F62DC0F1B5ABAD06997C68F4F3CD9D8DA65098200CFDA20`

Before those controller-only source corrections, the owner completed the
bounded native coverage matrix against the same schema source. All 23 cases
pass: the original model certifies 152 complete statements, 19 damaged count,
status, owner, operation, operand, capability and IIf variants exit 2, the
unavailable statement leaves 151 complete statements, and both legacy shapes
certify zero. Log SHA-256 is
`DE9D1B30961FC936B32A9BE6E1C3C1B2CB11335A61360024097A7E3CC4BC026B`.

That result qualifies the unchanged schema coverage behavior, not the later
reader source or pointer source. The next minimal owner action is to rebuild
the bounded reader, repeat only `number-profile` with the independent oracle,
then run the existing pointer controller and corrected 81-marker taint
controller before the coherent freeze. Repeating the 23-case coverage matrix
or an unrelated broad suite is unnecessary unless a production reader input
changes.

### Corrected `.211` bounded reader results

The owner rebuilt the bounded reader after separating the numeric oracle from
the cached boundary map. The saved `number-profile` run matches all 1,237,635
numeric fields with the cache enabled and after forcing its budget to zero.
The 200,000-read sample takes 0.3620425 seconds through the decoded reference
and 0.0662604 seconds through the raw-span path. Its log is
`migration-test-logs/INTEGRATION-RELEASE-211-NUMERIC-INDEPENDENT.log`, SHA-256
`9AFF114FD8C493248D1F88EC338A01ED5ECA52E94E4ACF8134614A2F6EC3D650`.

Because the bounded native reader changed, the owner also reran its 23-case
coverage matrix. It passes on reader SHA-256
`B5F118B8EC345F16CE8D77015374E7B678BF5481A50F414D330BBC205A34A7F6`:
the original model certifies 152 statements, all 19 damaged models refuse,
the unavailable model certifies 151, and both legacy shapes certify zero. The
log is `migration-test-logs/INTEGRATION-RELEASE-211-COVERAGE-NATIVE-QUALIFIED.log`,
SHA-256
`0C7AE127919D23DF560E21FAE5FE68269FA0DC4BA3CA39A21C8685D73AFB7840`.

The hard worker independently ran one read-only `number-profile` before the
owner's saved run began. It also exits zero with 1,237,635 cached and uncached
matches; preflight and postflight hashes match. Exact source, binary, model,
log and measurement pins are in
`THROUGHPUT-211-CORRECTED-READER-CHECK-20261010.json`. These bounded controls
close the numeric-controller review, not product or combined qualification.
No production source, shared build input, candidate or installed executable
was changed by the hard worker.

The next minimal owner work is now the existing pointer controller, followed
by the corrected 81-marker taint controller, then a coherent source/compiler
freeze and product qualification. Do not repeat `number-profile`, the native
coverage matrix or an unrelated broad suite unless one of their pinned inputs
changes.

### Frozen `.211` hard-controller result

The owner froze ruleset `2026.10.211` and built candidate SHA-256
`C608894C6A829096AB27903A2DCA152DD604560F769ACBC3232A3A999DB54979`.
BUILD01 exits zero, is source-read qualified and records no source drift. The
pointer controller now passes all 29 cases with 16 exact sites, including the
existing parsed-group discriminator, two native fact sets, ordered-output
parity and damaged-evidence refusals. Receipt SHA-256 is
`36CBD82AD89668C50EB129D0493F6E26A02C0474123161A447366F4C79A52ACD`.

The corrected taint controller reaches its terminal pass marker with 36 cases
and all 81 exact sites. Its log SHA-256 is
`7CEDFFFE24F88CCAB347E1231FFCB82CF910581107170EED1B95D352767216FF`.
Grouping independently retains 242 exact sites, while damaged and stale models
still refuse. These results close the remaining hard-rule controller work for
this snapshot. Exact frozen, build, controller and combined-control pins are in
`THROUGHPUT-211-HARD-CONTROLLERS-20261010.json`.

The snapshot is not combined-qualified. Its all-default run times out after
31.713 seconds against the 30-second ceiling, after starting
`RunSemanticLockBalanceChecks`; no summary is emitted. The remaining action
belongs to the integration owner: make one measured common-throughput
correction, refreeze and rebuild, then rerun affected combined acceptance. The
Boolean, BooleanAlgebra, Comparison, ConditionalResults, NestedConditionals
and BranchStructure controllers also remain required before promotion. Do not
repeat the passing hard controllers unless one of their pinned inputs changes.
The owner records the complete stopping point in
`INTEGRATION-RELEASE-211-QUALIFICATION.json`, SHA-256
`74592C34F85D1A941E4FDC242850A6607570CAF47E30DE1D3639B15E30056F67`.
The hard worker changed no production source, frozen input, candidate or
installed image and launched no unrelated broad suite.

### Read-only `.211` reference-validator review

The hard worker reviewed the measured 12.471-second graph-validation interval
without changing the frozen `.211` source. `Schema27ValidateReferences()`
decodes every row before selecting the 18 reference-bearing tags. On the pinned
167,007-row dense model, those tags account for 128,331 rows and 841,300 fields.
The remaining 38,676 rows and 396,335 fields are ignored after decoding, which
is 23.158311 percent of rows and 32.023577 percent of fields.

The bounded fallback is a local one-byte membership map built by walking the
18 tag chains. The existing global row-order loop remains authoritative, but
it skips `Schema27Fields()` for unmarked rows. Construction must reject invalid
tag ordinals, out-of-range links, duplicate or cyclic membership and marked
counts that disagree with `Schema27Count()`. Focused controls must supplement
the dense model's absent `ASM`, `DI` and `PPT` rows and preserve every existing
failure string and damaged-model refusal.

Exact counts, pins, guards and acceptance are in
`THROUGHPUT-211-REFERENCE-VALIDATOR-REVIEW-20261010.json`, SHA-256
`9912AD244B481DC7E635C8BBC6E5799743AF056A4DCDF3104B3D7522FD2F5EC1`.
The owner selected a different `.212` byte-scan and key-hash optimization. Do
not implement this membership-map fallback unless the frozen `.212` profile
still misses the unchanged product gate. The review ran no compiler, linter or
product gate and changed no shared input.

### `.212` qualification-adapter repair and controller discriminator

The owner's first schema-controller launch failed before its first independent
comparison because Python 3.14 dataclass decoration could not resolve the
dynamically loaded sidecar module. The hard worker changed only
`test_semantic_schema27_oracle.py`: the adapter now registers the module in
`sys.modules` before `exec_module()`, matching normal import behavior. The
adapter SHA-256 is
`EC16D2D2C6CC081416CC420182765FC7398973AE490766EDF354671076B81F4B`.
One replay of the retained original case exited zero. Exact failure, source and
replay pins are in
`THROUGHPUT-212-SCHEMA-ORACLE-COMPATIBILITY-20261010.json`, SHA-256
`99811119C4E84CA7032DD4C9B1C0FF84FAADEE3805A3A991718D7A6D1298E6FE`.

The next owner retry reached `repeated-symbol-snapshot` and both native and
independent readers rejected it. This was not a production-reader regression.
The controller's footer recount omitted six `COM` detail rows: the baseline
footer recorded 15,963 details while the old tag list summed 15,957; after one
duplicated `T` snapshot, the controller wrote 15,958 instead of 15,964. The
reference reader reported `Metadata total does not match records`.

The owner added `COM` to the controller's detail-tag list before freezing
`.212`. Freeze receipt `INTEGRATION-RELEASE-212-FREEZE01.json` has SHA-256
`500DB324C2BB4174B76F060EEF732DABB3AD057BEDC19C21E9CAEA56663896D1`.
The source-read-qualified build exits zero with no changed-after-read inputs;
candidate SHA-256 is
`24DA436B314FC4D505740D4F2DAD426C85C0A393F844FF379AF6CB819EC508A0`.
The corrected final native and independent schema matrix passes all 459 cases,
including `repeated-symbol-snapshot`; its log SHA-256 is
`AE93D6CCF5DF28C23DC9244BB0428B79FC0B9A4578640704CE4CF7256D07FAB3`.

These results qualify the build boundary and schema-controller matrix only.
Combined product timing, the six affected Boolean and conditional controllers,
promotion and inventory closure remain with the integration owner. The hard
worker did not modify production source, rebuild a product, run the unchanged
timeout or touch the installed linter.

### Frozen `.212` first combined gate

The owner's first frozen `.212` all-default run still misses the unchanged
30-second acceptance ceiling. It is terminated after 31.051 seconds without a
summary, after 161 context rules finish and `RunAssignmentRuleChecks` starts.
The receipt is `INTEGRATION-RELEASE-212-DENSE.json`, SHA-256
`365C5A14E42666A30F7B7A12D2EA90CF2442904BDAFC68797E69A029D225964A`.

The saved trace does prove the intended common-loader improvement. Semantic
model completion moves from `.211`'s 24.066 seconds to 12.605 seconds. Within
that interval, schema load is 2.438 seconds, reference validation 1.995,
complete graph validation 6.640, identity validation 0.921 and semantic-core
import 0.682. Source-rule workers complete at 14.312 seconds. This is measured
progress, not acceptance: more than 70 context-rule calls plus recurring checks
remain after the cutoff point in the current dispatcher order.

The same frozen candidate retains the focused product controls. Grouping exits
zero in 15.848 seconds with 242 exact sites. The damaged model exits 2 in 3.072
seconds and the stale model exits 2 in 13.224 seconds, both with semantic
refusal and operational errors rather than partial findings. The aggregate
receipt is `INTEGRATION-RELEASE-212-GROUPING-CONTROLS.json`, SHA-256
`EC94D7CAED412AE8EBCC406C51DBB067A13DB9F97529D1FBBA5FB264CFCD6AE4`.

The membership-map review above is now eligible for owner consideration, but
its entire measured reference subphase is only 1.995 seconds. It must not be
assumed to close a gate that still has a substantial undispatched tail. Use the
saved `.212` trace to measure the assignment boundary or another common
dispatcher cost before making a further production change. Do not repeat the
same all-default timeout until a pinned input changes. No promotion is claimed.

### Frozen `.212` assignment boundary diagnosis

The hard worker completed one selected, read-only trace against the unchanged
`.212` candidate and dense bundle. `FBL-ASSIGN-001` through
`FBL-ASSIGN-005` exit zero in 20.18 seconds with all 228 context wrappers
finished, one `FBL-ASSIGN-003` information finding, accepted semantic evidence
and no operational error. `RunAssignmentRuleChecks` consumes 3.816 seconds,
which is 92.196183 percent of the 4.139-second comprehensive phase. The output
and error log SHA-256 values are
`5B1215F3B4B125D9969627E89A2191361A7A0758CEFC41B932E35045FC4B12DC`
and `6FC848F9D284AECBADF504B0546B6A718E805A8CA366BDBC386FAF26DE3E0A3D`.

The source review identifies repeated immutable index construction as the
common correction candidate. Self-assignment, numeric assignment, reciprocal
assignment and manual-swap checks each call `IndexAssignmentStorage()`.
Numeric assignment also builds default logical and string storage before its
assignment index. Each assignment build owns row-sized slot and marker arrays
and rescans the accepted model; each logical mode owns another row-sized slot
array and two K-row passes. This is a source-backed hypothesis, not separate
timing attribution among the four subconsumers.

The owner should first time the four subcalls, then consider one bounded,
immutable assignment index owned by `Schema27IndexNonce`, with exact
structural parity and the current builder as the allocation, budget and
eligibility fallback. Model replacement, suspended secondary validation and
resume, nonce exhaustion and damaged evidence must not expose stale arrays.
Selected rules must retain findings, order, refusal text and exit status both
together and individually. If shared logical or string storage changes, rerun
the six affected Boolean and conditional controllers before one exact
all-default gate.

The complete pins, excluded PowerShell wrapper failure, measurements, source
hashes, guards and acceptance plan are in
`THROUGHPUT-212-ASSIGNMENT-DIAGNOSTIC-20261010.json`, SHA-256
`595072036E4020FB64ACEF432B441C4CEEB99FB29D5A69C4A37D7AB9EB5A65F0`.
The integration owner independently produced its own selected assignment
receipt at the same boundary, so the hard worker launched no further replay.
No production source, shared build input, compiler, candidate or installed
image changed, and no all-default or unrelated broad test was run.

### Frozen `.212` assignment subcall attribution

One follow-up split the assignment dispatcher into its four enabled consumer
groups without changing the frozen inputs. Self-assignment takes 945 ms,
numeric assignment 1,148 ms, reciprocal assignment 912 ms and manual swap
974 ms. Every run accepts the semantic model, finishes all 228 context
wrappers and emits a complete summary with no error, warning or operational
failure. Numeric assignment retains the one established `FBL-ASSIGN-003`
information finding; the other groups have no findings. The launcher did not
retain native exit codes, so these measurements are diagnostic evidence and
not qualification.

The independent subcall times total 3.979 seconds, 163 ms above the prior
3.816-second combined trace. All four consumers contribute material cost; no
single rule dominates. The three assignment-only cases average 943.667 ms.
Numeric assignment is only 204.333 ms above that mean even though it also
performs two K-row passes for each of logical and string storage. The pinned
model contains 42,112 K rows, 624 assignment stores and 3,917 assignment-tree
nodes, but no logical or string storage-tree rows.

This narrows the first owner correction to `IndexAssignmentStorage()` only.
Keep its interface and deep-copy an exact-sized, module-private cached result
into caller-owned arrays on a hit; publish the cache owner nonce only after
all arrays and counts are complete. The estimated exact-sized Win64 payload is
90,672 bytes, subject to a compiler `SizeOf` assertion in the focused cache
controller. Retain the current builder for zero/exhausted nonce, incomplete or
non-authoritative models, row/version/budget mismatch, allocation failure and
work-budget or validation failure. Defer logical and string storage caching;
their likely gain is smaller here and they would widen the affected-controller
surface.

The exact commands, hashes, summaries, model counts, design constraints and
acceptance matrix are in
`THROUGHPUT-212-ASSIGNMENT-SUBCALL-ATTRIBUTION-20261010.json`, SHA-256
`452B42ABAB9B1455AAB1CDC8DB14489889FB4F0E1FEFAF4F437CD9A8D1EE26CE`.
No source, catalog, inventory, build input, compiler, candidate or installed
image changed. The all-default gate and unrelated broad suites were not run.

### `.212` assignment-cache caller correction

A final read-only caller audit corrects the initial four-consumer scope.
`IndexAssignmentStorage()` has seven production consumers. In the default
strict route, LET destination and unused-LET checks call it immediately before
the four assignment consumers, so the same index can be built six times.
Overwritten-value analysis is the seventh consumer, but runs only under
explicit selection. `RunLetRuleChecks` is called directly rather than through
`FblintRunContextRule`, so its two builds are absent from the saved sum of
completed context-rule milliseconds.

The first cache build can therefore occur in LET destination. LET unused and
all four assignment consumers should then see hits. The owner must also retain
the native work-budget refusal: `test_assignment_storage_reader.bas` warms or
repeats the reader, and its `budget` mode calls `IndexAssignmentStorage()` with
zero. A nonce-only cache would incorrectly accept that call. The safest first
contract is to replay and publish only when `WorkBudget` equals the production
default, using the unchanged builder for every other value.

Exact callers, dispatcher order, source pins, cache keys and the amended warm
cache acceptance are in
`THROUGHPUT-212-ASSIGNMENT-CACHE-CALLER-REVIEW-20261010.json`, SHA-256
`6870856FC2EE22BC9AC3A37A7FB5F2407681E4A43B2236F65EC7793559689F4E`.
The correction ran no compiler, linter or test and changed no production
source, build input, candidate or installed image. It does not delay or claim
the integration owner's implementation.

<!-- end of UPSTREAM-AUDIT-HARD-HANDOFF-20261010.md -->
