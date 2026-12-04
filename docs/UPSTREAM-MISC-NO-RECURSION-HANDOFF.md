# `misc-no-recursion` private handoff

Status: producer-qualified and private-consumer-qualified handoff; not
integrated or installed.

Owner: throughput hard lane, thread
`01a12059-7847-7660-bb09-0cb14f222bf9`.

Proposed private rule: `FBL-CF-013`, family `control-flow`, explicit selection
only, no automatic fix.

## Scope of this handoff

This handoff contains the deterministic procedure graph, explicit source-call
collector, and selected scalar/array `New` and `Delete` application collector.
It does not claim the full clang-tidy target complete. Constructor, destructor,
iterator, implicit copy, `Erase`, `Redim`, generated dynamic-field and other
compiler-created call families remain separate reviewed batches.

The memory collector intentionally improves on LLVM's accidental omission of
delete-expression edges. A selected user `Operator Delete` or
`Operator Delete[]` is a procedure call. An implicit destructor run by `Delete`
is not added by this batch.

## Stable private inputs

| Input | SHA-256 |
|---|---|
| `build/hard-recursion-work/fb_linter_recursion_graph.bi` | `5AC5F29D81650FBA69D8A4E68A91050A9B9948B0E4195DEDA9509DCFC5DB56CE` |
| `build/hard-recursion-work/fb_linter_recursion_source_calls.bi` | `C8200B4D1552F4C2953708372F8FB714F9E5C02D752826482305D2AC81FCFB22` |
| `build/hard-recursion-work/fb_linter_recursion_memory_calls.bi` | `544BB840F48B3D6CB395B9EB59096B6EE5EA4DAB4CE6652B0DAB36C27B78ABCC` |
| `build/hard-recursion-work/source-memory-producer-current.patch` | `7F445E570B599597D09762D11175AD5E5828B0AB3F5378C2E0FD5B99C172879D` |
| `build/hard-recursion-work/build_recursion_memory_candidate.py` | `A627C8CF5D7EC898EB3554FA177EAEE174BAF91B28569B23238497506A79B540` |
| `build/hard-recursion-work/qualify_memory_recursion.py` | `782058FC73CA81D479E44DEE1ECFAE7E10BCB5BA0D0A486727B3118360921C95` |
| `audit-tools/qualify-source-memory-native.py` | `D7D6A8566A56B27E37EEE75882EA120B2E6872B1256F2F94E509F6931CFB5BEF` |

The producer patch is retained only as the original hard-lane handoff artifact.
The integration owner reviewed and refined it in the live fbc tree, including
macro anchors and physical source identity. Do not apply the historical patch
over the qualified producer inputs below.

## Producer contract

Every full module publishes `source-memory-applications=available`, one module
count and contiguous stable application ordinals. Reduced models mark the
capability unavailable.

```text
K symbol <global> source-memory-application-count <N>
O <role> overloaded <target> <physical> <path> <range>
K symbol <global> source-memory-application:<ordinal> \
    <role>\t<statement>\t<source-context>\t<macro-id>\t<context-kind>
H symbol <global> symbol <target> source-memory-target <ordinal>
LOC source-context <source-context> source-memory-application:<ordinal> <range>
```

`role` is `allocate`, `allocate-array`, `deallocate` or `deallocate-array`.
`context-kind` is `direct`, `formal-default` or `field-initializer`. The latter
two add exactly one `source-memory-default-formal` or `source-memory-field`
relation. Direct applications have neither relation.

The parser context stack is bounded to 64 entries and must balance before a
module commits. Placement `New` has no selected allocation operator and is not
published. The source occurrence survives an unevaluated or folded expression
even when lowering erases the call.

Current producer seams are:

| fbc input | Current SHA-256 |
|---|---|
| `src/compiler/parser/intrinsics/parser-quirk-mem.bas` | `5471BC7CEB261E6E6AD58C27F7C88CD074C1B6DC8B8D813161E4E141B3EBFCFC` |
| `src/compiler/tooling/semantic-model.bas` | `A7C331BEB6F745BD6C41B1B1B019D9FF4D7B24F8166E697CD48F0514580E5537` |
| `src/compiler/tooling/semantic-hooks.bi` | `257CA492CCAE9459502DBEFC69426D2C1029A3B55B440890405AF5F6EF2A3895` |
| `src/compiler/tooling/semantic-source.bas` | `E2F9BC16FA90D9E59EC35BD4BE58E51E1C9D1C5565AF24581D48C24364AB51B4` |
| `src/compiler/tooling/semantic-source.bi` | `1284EF7643A6CA60E9B94B6556FE8AF87506507774A4A81ECBA1626679EB4AF8` |
| `src/compiler/parser/declarations/parser-decl-proc-params.bas` | `8E9B7B40D9E1BBEFF02EAC270970DC0832CF9E9EB4FE0A21C9D9ED3D1AC796FB` |
| `src/compiler/parser/declarations/parser-decl-struct.bas` | `B2A6279F1D3AE1FAF99B454EE64B354304CD9BF56CE3A5C58D4AD5D83B9FD769` |

`SOURCE-MEMORY-COMPILER04.json` and `SOURCE-MEMORY-PRODUCER-QA03.json`
qualify this producer across gcc, clang and llvm backends, 45 invalid controls,
and zero input drift. Compact mode continues to omit the capability by design.

## Consumer behavior

The consumer validates the entire occurrence family before publishing a
finding. It requires exact owner, count, ordinal, role, target operator role,
statement, source context, macro identity, context relation, adjacent selected
operation, path and coordinate agreement. It never resolves a call from a
procedure name or nearby coordinate.

Direct applications use the statement's validated procedure owner. Optional
defaults replay only at retained omitted-argument nodes. Field initializers
replay only at complete implicit-construction observations. Non-executable
formal and field templates are excluded. A lowered call in a generated
constructor must still agree with its field's exact statement, selected target,
role and owning type.

Surviving lowered calls are coalesced with their source application. An erased
source application remains one graph edge. Module-level applications do not
invent a caller. Only accepted source procedure definitions become graph
nodes. Strongly connected components and example chains are deterministic.

Any damage causes one operational refusal and zero `FBL-CF-013` findings.
There is no partial publication.

## Integration hooks owned by the common owner

1. Move the three private `.bi` modules into `src` without changing their
   content.
2. Include `fb_linter_recursion_memory_calls.bi` after the static-construction
   module is available. It includes the explicit-call and graph modules.
3. Dispatch `RunRecursionSourceMemoryChecks` as a context rule.
4. Enable `FBL-CF-013` in `SemanticContractRulesEnabled`.
5. Add the rule to the generated catalog in established ID order and provide
   the staged explanation from
   `build/hard-recursion-work/memory-candidate/fb_linter_recursion_memory_harness.bas`.
6. Preserve compiler04 and the qualified producer contract while integrating
   the consumer into one coherent compiler and linter pair. Do not reapply the
   historical producer patch.
7. Update the clang-tidy `misc-no-recursion` inventory row only after combined
   and installed acceptance. Do not close the row while the residual call
   families above remain unimplemented; use the project's partial disposition
   if integration stops at this batch.

## Focused evidence

`docs/MISC-NO-RECURSION-GRAPH-CORE01.json` and
`docs/MISC-NO-RECURSION-EXPLICIT-CALLS01.json` qualify the graph and explicit
call batch.

`docs/MISC-NO-RECURSION-MEMORY-CALLS01.json`, hash
`033DFD5F67D7775182F8BB987734FE966C51A1FB93B970FF47496EFE8B471251`,
records the original synthesized-model memory qualification. Installed `.237`, hash
`AA000BF904288986FF350E9B8AE1501F659AE8788E3C5FAF82447270BA82182A`,
accepts all five additive models and stayed byte-stable throughout the gate.
Sixteen independently damaged contracts refuse atomically. Shared-source drift
is empty. The graph core passes, and installed `.237` reports zero diagnostics
for the nine focused FreeBASIC inputs.

`docs/SOURCE-MEMORY-NATIVE-QUALIFICATION02.json`, hash
`6CEADD3E61C9B2F0FA7029E6C7F05B704B42E25E9B437D5A6D3CB0BB9318F66C`,
is the native producer-to-consumer acceptance. Private candidate
`fb_linter_recursion_memory_candidate_next.exe`, hash
`DF5C12E16CBC5E4198252DE10D6E47B194CFDB66CCC637FEBC6F7DBC4A8A4216`,
was built with zero shared-source drift at the time of that receipt. All seven direct, default, erased,
field, empty, macro and file-wide `#Line` macro-remap fixtures pass at jobs 1
and 4 for 14 cases. The remap case proves that physical module ownership
controls publication while the compiler's logical definition path remains the
diagnostic location. The receipt records `Passed=true`, subject not executed,
compiler not promoted, rule not installed and zero inventory closures.

The integration owner subsequently replaced that path with candidate
`4010667CCB66800CABBA42ECE0B57A606BD36BE974966A6BC9EB7475CA90EE60`.
`SOURCE-MEMORY-OWNER-CONSUMER-BUILD01.json`, hash
`F531AD50E0F9D3F8A35A414B2E4EB351646035CD67C5025EA649C857465030E6`,
records the zero-drift build. Its explicit collector uses verified original
definition-header locations, including macro invocation fallback, rather than
logical body paths. `SOURCE-MEMORY-OWNER-DEFINITION-LOCATIONS01.json`, hash
`FE7B99F5A47E9DBA121C98404D1DD975625FAB1B3EEC5565A8EDE84692576B4C`,
proves that boundary at jobs 1 and 4 with the exact physical invocation path.
It also records the remaining producer gap: a call generated wholly inside a
macro has a direct-call node but no source-call-binding relation, so no edge is
published. The earlier native02 result does not qualify the changed owner
collector. Run the existing seven-fixture native gate once on `4010667` before
integration; do not claim full macro-generated call coverage.

The owner then restored the canonical hard-handoff modules. Current private
candidate `fb_linter_recursion_memory_candidate_next.exe` is
`50BB37476AFA84D99E059523CC6F49CDC88F7282298737EAC097C77D994B7A7D`;
`SOURCE-MEMORY-HANDOFF-RESTORE01.json`, hash
`3C1869AC6068F915C895C8371C345D581DCEB1FBA1B6A6B1CBF4095199FECC4D`,
records its zero-drift build. The strengthened collector is preserved but not
applied in `build/hard-recursion-work/owner-definition-locations.patch`, hash
`D052DAF4B18E9A8E8038B71BD1886BB0E277F602F13F7B28A44C50796E57DEAA`.
It passes `git apply --check` against source-call collector
`C8200B4D1552F4C2953708372F8FB714F9E5C02D752826482305D2AC81FCFB22`.
`SOURCE-MEMORY-OWNER-PATCH-PRESERVATION01.json`, hash
`D9480F0A084F6086D4AB442D1D72F75D983AD126D7B1A673AE55645CF60882AA`,
pins both alternatives. Before integration, choose one collector and run the
existing native controller exactly once against the chosen changed candidate.

The owner chose the restored canonical collector. Receipt
`SOURCE-MEMORY-NATIVE-QUALIFICATION03.json`, hash
`D1DA8074988339476093F9D5BFCD3928E7E8E83BE247292FA07E8A617A14A6DB`,
passes all 14 existing native cases at jobs 1 and 4 on candidate `50BB3747`.
`SOURCE-MEMORY-OWNER-ACCEPTANCE01.json`, hash
`053FDA2A609DF6F1C06413403ECC67F0D30905514A0964F70A190237AD0AE85E`,
accepts the producer and private consumer batch, releases source holds and
retains explicit limits: compiler not promoted, rule not installed, zero
inventory closures and whole recursion rule incomplete. The optional owner
definition-location patch remains unapplied future evidence.

`docs/MISC-NO-RECURSION-REMAP-SOURCE-LINT01.json` records the installed `.237`
source lint of the three changed private modules: three files, zero errors,
zero warnings and zero informational findings.

Do not use the earlier drifted candidate hashes
`3DD35702C39145BFC0D2CCA57FFB5FA4C4A05626A165ABF851659C6467131B2D`
or `A8AE8DDD030304590471D09181325C801C54F60F81D47B43A7545A73AD983233`
or `97E8D46B44580976FB4783BCF457EB9E82EA82239A61449405102B7ECA4B47AA`.

The final focused commands were:

```powershell
python C:\fblint\build\hard-recursion-work\build_recursion_memory_candidate.py
python C:\fblint\audit-tools\qualify-source-memory-native.py `
  --compiler C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-audit-integration.exe `
  --linter C:\fblint\fb_linter_recursion_memory_candidate_next.exe `
  --receipt C:\fblint\docs\SOURCE-MEMORY-NATIVE-QUALIFICATION02.json
```

The build hashes every shared linter input before and after its run. The native
qualification pins the compiler, private candidate, installed combined image,
controller and fixture inputs. Any drift makes the batch fail. Do not repeat
these gates unless an input changes.

<!-- end of UPSTREAM-MISC-NO-RECURSION-HANDOFF.md -->
