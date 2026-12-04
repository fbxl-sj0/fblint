# Original discarded status results

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private packet:
`C:\fblint\build\discarded-status-work`. Parent stack-storage READY
`2ABCB6D49B0E05EB6865083722DCE64A667D971997803BCB28C0FAD3F24C3922`.

FBL-ERR-009 and FBL-RET-008 missed a standalone String-returning FALLIBLE_
function: native lowering wraps it in String cleanup. The retained actual
parent run reports numeric and ByRef calls at lines18/19 of probe.bas, but
misses the String call at17. The current consumer reports all three sites.

Source status calls now use the compiler's original discarded-call decision,
recorded before return-value lowering. Native canonical identities select
source functions with the existing FALLIBLE_ declaration convention. Exact B
and MR identities select physical or macro reporting sites; source text is
used only for validated fresh reporting ranges. Includes, namespaces, methods,
String/ByRef/record returns and consumed-value exclusions are covered.

The shared original-observation validator is factored out of the declaration-
wide all-results-discarded check. Both consumers retain counted module closure,
exact target/reference joins and bounded validation. Macro-origin availability
is required with original observations. Missing/malformed facts refuse without
partial status findings. Declaration-wide FBL-DATA-005 parent parity passes.

Runtime GetMouse, GetJoystick, Shell and ImageCreate policies remain unchanged,
with exact parent/current finding parity. Process/image-only selection does
not require the new source-status observation capability. No new compiler,
capability, reader format, rule IDs, default membership or must-use attributes
were introduced. Arbitrary functions and unresolved indirect callees are not
assigned a must-use contract. No automatic rewrite is provided.

Three logical consumer changes:
- src/fb_linter_discarded_result_inputs.bi: shared original-observation validator.
- src/fb_linter_discarded_status_rules.bi: original source-call classification.
- src/fb_linter.bas: both rule explanations.
The fourth private file is unchanged include routing. Exact adoption patch:
`discarded-status-consumer-adoption.patch`, SHA256
`3FF4706724C2BB8EB07C3E709E4F60A3F5FA715B52CD5649B5E6101AC80B9B37`.
`DISCARDED-STATUS-ADOPTION01.json` records exact parent and postimage identities.
Compose after the parent packet; reconcile intervening shared edits.

Consumer: `C:\fblint\build\discarded-status-work\fb_linter.exe`
SHA256 `E05AC9FB2CD5CDA1E4D2464CB119FA10BAAB9C15F6D3A57B8E5D231CF2B86A42`.
Reused producer: `C:\fblint\build\unused-procedures-work\compiler\fbc-procedure-contexts.exe`
SHA256 `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The streamed runtime-checked build passes with zero source drift, 817 graph
files and 875 actual includes. No producer rebuild or copied source tree.

All50 focused checks pass: direct7, controls20, workflows12, neighbors7,
native1, project2 and byte-exact adoption1. Four target/transport cases each
report14 exact findings across seven intended sites. Controls include native
counts/targets/references, missing origins, signed bounds, malformed payloads,
an older producer and stale included source. Workflows cover automatic export,
workers, independent rule selection, suppression, no-semantic operation,
no-write fixes and three source encodings. Two actual roots with jobs1/2
produce the same six findings with shared-header deduplication.

The executed native String example prints STATUS_NATIVE 1 and then failure.
Its discarded first call reports; the consumed second result stays quiet.
This proves actual evaluation independently of the linter's expected sites.
Installed strict source lint:21 source/routing/fixture files, errors0,
warnings4 inherited in the unchanged main help/pattern material. Generated C
and objects were removed before sealing, freeing112126184 bytes.
One current consumer and one small native control executable remain.

The original clang-tidy implementation was downloaded and reviewed as a policy
reference: [UnusedReturnValueCheck.cpp](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/bugprone/UnusedReturnValueCheck.cpp), retained under
upstream with SHA256 `676BF248374325939C05C533BD9267BF80CC2A0BEE90BA9976665846F2AEF3C8`. Its documented configured target
sets are broader than this existing FreeBASIC naming policy. This packet fixes
the verified lowering gap; it does not claim complete upstream equivalence.
[Upstream check documentation](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/unused-return-value.html).

Dedicated integration owns shared composition, combined acceptance, installation
and official inventory. This packet applies no shared source changes and claims
no installed/current-source acceptance or inventory credit. The global campaign
remains active. Preserve all peer reservations and sealed parent packets.
