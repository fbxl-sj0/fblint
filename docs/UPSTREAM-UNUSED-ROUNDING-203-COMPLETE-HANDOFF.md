# Complete NUM-041 worker handoff after .226

Project: fb-linter upstream audit
File: UPSTREAM-UNUSED-ROUNDING-203-COMPLETE-HANDOFF.md
Purpose: Hand the completed reserved rounding implementation to integration.
Responsibilities: Current source/tool identity, focused acceptance and limits.
This file intentionally does not change shared catalog/version or install tools.

Worker: 01a0bc48-9b9c-71a0-9738-620bf268bba2.
Integration/common-contract owner: 01a11122-c112-7b00-9ebe-3a57f9e92562.
Coordination: throughput-handoff-20261010.

## Implementation and compatibility

Existing FBL-NUM-041 now consumes the qualified `macro-numeric-payloads` and
`original-float-provenance` contract. Complete source or transported payloads
discharge the old generated-prefix uncertainty, including a 63-character
payload equal in length to its canonical spelling. Honest incomplete payloads
refuse even when their re-lexed canonical prefix appears complete. Generated
long prefixes and older producers without captured provenance retain atomic
refusal; complete short token pastes remain usable.

The compound provenance's expansion, replacement-unit offset, capability and
module ownership are validated by the qualified common reader. This rule
consumes that fact instead of parsing macro replacement text. The requirement
applies to decimal floating literals only: floating radix operands keep their
existing canonical/value contract. Native finite whole-value, original operand,
scalar/result-type, physical freshness and pending-publication checks remain.

The C adapter remains unchanged: exact floor/ceil/round/trunc C aliases and
their Single variants, applicable external ABI and scalar prototype, direct
literal/group ownership before ABI conversion. Defaults, indirect callbacks,
custom bodies, wrong aliases/signatures, integer operands, explicit casts,
calculations and written fractional Single inputs stay quiet. No automatic
rewrite is supplied, including for external calls with observable effects.

Primary reference: [Clippy unused_rounding implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/unused_rounding.rs).
Its relevant predicate is a written whole floating literal, not the narrowed
runtime value of a fractional spelling. FreeBASIC adaptation retains Int/Fix
and the equivalent scalar C math entry points without altering source behavior.

## Qualified evidence

`UNUSED-ROUNDING-203-BUILD06.json` has native exit zero,
SourceReadQualified=true and zero drift during/after source read. All 446
source pins still match after focused qualification. SHA256:
`80685B62125F8E6CE04B36A51B894FF2AEC3FB5D8D9038A689B224E138B429B9`.

The single private candidate is
`C:\fblint\fb_linter_unused_rounding_complete_candidate.exe`, SHA256
`9C51E6E5BDA483C23857E92C45E60FBAC9496D06958B00A5E804F1B7BA5932F1`.
BUILD05 is historical to the subsequent decimal/radix scope correction. Its
same private image slot was reused; it is not current qualification evidence.

`UNUSED-ROUNDING-203-QUALIFICATION02.json` passes 26 cases. SHA256:
`9DABDA60B7EDEF5BD9362467C080C6EFE7EA60499CFE491F97C933E2025837D6`.
All 42 current qualification pins match. Coverage:

- 21 main-fixture findings and 10 macro findings, including multiplicity for
  two independent calls at one macro invocation; exact ordered jobs 1/4 parity.
- Accepted-bundle replay and Windows/Linux compiler facts for both fixtures.
- Definitions, arguments, aliases, nesting, grouping, repeated parameters,
  genuinely generated short pastes and equal-length transported payloads.
- All six supported source encodings and identifier-renaming independence.
- Accepted-model rule refusals for honest incomplete transport, ambiguous
  generated clipping, and reduced older-capability models. Each retains zero
  findings, including already staged intrinsic/C findings.
- Five damaged provenance controls and four existing footer/formal/original
  operand/spelling controls refuse atomically through the common reader.
- Independent physical-source validation: main 24,142 rows, macro 17,622 rows.

One initial controller run exposed an incorrect expected multiplicity for the
two-call macro. Its marker was corrected to expect both independent findings;
the rule and compiled image were unchanged. No diagnostic was suppressed to
make the test pass.

The existing `test_unused_rounding.ps1 -BoundaryOnly` also passes: 30 cases,
nine independently accepted native frontends, native exit zero. It was invoked
once on this candidate with the installed semantic producer and fbc64 linker.
It covers root/include deduplication, renamed identifiers, 512 sites, continued
and commented operands, line endings, configuration, source-preserving fix
modes, transport failures, damaged ranges/values/types/source identity and rule
explanation. Controller SHA256:
`E54499BF2670D757D38A565FE4A1F412364A4239600F9238368B6CC4D8DF2FFD`.

Installed static lint on both headers and both fixtures: four files, zero
errors, two long-line fixture advisories, native exit zero. Both changed rule
headers are warning-free. The 627/633-character literal-limit lines are
intentional; shortening them would erase the tested boundary. Native fixture
parsing has four intentional warning 8 controls in the main fixture and two
in the macro fixture, with no callback ABI warnings.

## Stable reserved inputs

| File | SHA256 |
| --- | --- |
| src/fb_linter_unused_rounding.bi | 740A222324CBBA58096B584CD99829155F524408A7D56DF444ADD791A22BBAB1 |
| src/fb_linter_unused_rounding_calls.bi | 8A7C9FABBA1052868C432DC96625D04B3EF48CB10B63DBA4ACC38EB6CDB9DF34 |
| fixtures/test_unused_rounding_complete.bas | ADB7AF40C87ACFFDFEC2283543EF914F30CD50EF4A0D69B8B34965F0DB8170E7 |
| fixtures/test_unused_rounding_macro_payloads.bas | 9E249E5B5A169ECE285DBB8764853778AF12A33C762FFB3175D458245EC8F89A |
| audit-tools/qualify-unused-rounding-complete.py | 89093474BF3F669CA234E7555ECD1100246E2DC00ACA53F67B3C02236529E19D |

## Integration boundary

The reserved worker inputs are now stable. No compiler source, common reader,
shared dispatcher/catalog/version, inventory or installed image was changed.
Installed `.226` linter SHA256 remains
`64FAD58F20842489050B9178FA6512F6A73A29786D7DC0141156CA68EE172DE2`;
paired `.224` semantic compiler remains
`E8930592CBA7C9A3B1DA295175A81FBC0D7E32C16C75418130A5DE2CDF15D209`.

No new target is reserved. This completes the worker's existing NUM-041
implementation/qualification prerequisite. The owner should accept these
pins, preserve the installed pair, qualify the coherent combined build and
installed smokes, then update the existing Clippy row and durable generator
override if full acceptance passes. No worker-side row closure is claimed;
the authoritative inventory still has 626 open targets.

Native Linux execution, unrelated broad matrices and whole-audit completion
are not claimed. The installed .226 release's existing absolute timing-ceiling
limitation remains separately recorded by its owner; this worker did not run
a performance loop or weaken that gate.

Both roughly 42 MB generated C build inputs were already removed by the build
toolchain. This worker removed its exact 1,584-byte generated macro probe C
after a hash check; it is reproducible from the retained source and compiler.
Temporary qualification/model mutation trees were automatically cleaned.
No duplicate tree, additional binary archive or compiler rebuild was made.

## Installed .228 refresh, 2026-10-14

The private BUILD06 image has since been removed and the installed tools have
changed. The NUM-041 source still has the exact qualified hash above. Do not
treat the earlier private receipt's compiler/reader pins as current runtime
qualification. The current qualifier's added `-semantic-model-text` flags were
preserved; its SHA256 is
`5C30857DE0941BD40F717C029FCD7CE3A51DFAAEB6922DD94D2D671257F951FB`.

One fresh qualification against the actual installed `.228` linter and current
semantic compiler passes all 26 cases, retaining 21 main and 10 macro findings,
ordered worker parity, Windows/Linux compiler facts, all six encodings and
atomic refusals. Independent physical validation covers 24,243 main rows and
17,723 macro rows. All 43 current receipt pins match. No source was edited,
compiler/linter rebuilt or installed image replaced for this refresh.

Current tool hashes:

| Tool | SHA256 |
| --- | --- |
| Installed fb_linter.exe, ruleset 2026.10.228 | C43428BBD0B01ADEA3CDC18FDA5BE2CB03F57CFA905BCC938C62F3763608D39A |
| Installed bin/fbc-semantic.exe | 17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C |

Receipt: `UNUSED-ROUNDING-203-INSTALLED-20261014.json`, SHA256
`872F61ADB3C77404238CE6FA0DCAFFE4F887DE2366EAF9CE23F032FF3175191B`.

A second worker began the same installed qualifier after this run was already
under way, writing a separate `UNUSED-ROUNDING-228-INSTALLED-ACCEPTANCE01.json`
receipt. This worker queues no further qualification or broad performance test.
The earlier 30-case boundary result is historical; it was not rerun here.
Native Linux execution and whole-tool combined qualification are not inferred
from these selected-rule tests. Inventory still has 352 deferred plus 274
partial rows, or 626 open; NUM-041's partial rationale predates the completed
implementation. The integration owner retains metadata/generator authority.

### Peer .228 boundary and default-output evidence

The peer's installed boundary controller has now completed. Its raw
`migration-test-logs/UNUSED-ROUNDING-228-BOUNDARY01.log` ends with all 30
cases and nine independent native frontends passing. No boundary test was
launched by this worker during this installed refresh.

`UNUSED-ROUNDING-228-DEFAULT01.json` records native exit zero, all 247 findings
in exact baseline order, accepted semantics and zero operational errors. This
worker independently matches the full ordered finding objects against the
pinned .226 baseline and verifies all seven input pins plus both log hashes.
The model was retained, not regenerated. Receipt SHA256:
`4B9FF1AFAF6B881B28226F9BD3BFEB2F945E0C66779F31B60A3B206455614546`.

The gate takes 79.208680 seconds and explicitly fails the historical 30-second
ceiling. `Passed=true` here means default-output acceptance only, not a passing
timing gate. Other build/lint work was observed running; that is not enough to
attribute the timing increase or claim a regression has been excluded. No
performance retry, unrelated tuning or weakened ceiling is authorized by this
observation. The owner retains the release/metadata decision. No new audit
closure or next-role authorization is inferred from these passing rule checks.

### Owner metadata reconciliation

`UNUSED-ROUNDING-228-INVENTORY01.json` now records correction of the stale
NUM-041 rationale in both the CSV and durable generator override. Three
fresh/stale controls pass without executing the generator; 3,102 identities
and dispositions are unchanged, with 626 open targets and zero new closures.
The current CSV hash matches the receipt. Its rationale explicitly records the
adapter and compiler-fact prerequisite as complete, retaining `partial` solely
pending coherent current-source integration qualification after shared edits.
This is an integration boundary, not an additional missing worker semantic fact.

The metadata refers to `UNUSED-ROUNDING-228-HANDOFF-ACCEPTANCE01.json`, which
was not yet present when inspected. Do not infer formal owner release closure
from that reference alone. The installed focused/default-output evidence above
is present and independently verified. No source, shared inventory/generator,
installed tool or further test was changed by this worker's status correction.

### Formal owner acceptance and worker reservation closure

The owner's `UNUSED-ROUNDING-228-HANDOFF-ACCEPTANCE01.json` is now present,
SHA256 `F9917583FAF194D7B97E1421C716C9771CF355EC894F13864AD31F6BF82E4DF0`.
It records WorkerImplementationAccepted=true, all 26 focused and 30 legacy
cases passing, native boundary exit zero and warning-free rule headers. No
worker semantic prerequisite remains. CombinedCurrentSourceQualified=false,
CurrentSourceBuildPending=true and zero inventory closures are explicit.

The latest shared build has subsequent changes in constant-rules and public-
include rules. Installed selected-rule checks cannot qualify that newer whole
source snapshot. The next action belongs to the integration owner: obtain
stable shared inputs, freeze/build/qualify the coherent source and complete
promotion before changing the inventory disposition. The 79.2-second timing
limitation remains recorded without performance qualification.

This worker closes its completed implementation reservation and hands its
unchanged inputs to the owner's integration boundary. No source, tool or
inventory was changed; no further test is queued and no new target is reserved.
The next-role question remains pending. Overall audit count remains 626 open.

<!-- end of UPSTREAM-UNUSED-ROUNDING-203-COMPLETE-HANDOFF.md -->
