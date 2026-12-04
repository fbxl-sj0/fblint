<!-- Project: fb-linter upstream audit
File: UPSTREAM-LENGTH-API-HANDOFF.md
Purpose: Hand off the qualified native length API shape consumer.
Responsibilities: Exact inputs, compiler facts, integration hooks and limits.
This file intentionally does NOT claim combined installation or inventory closure.
-->

# Public length API handoff, 2026-10-15

Ready for integration: Clippy `len_without_is_empty`, proposed explicit-only
informational FBL-DESIGN-016. Installed .238 and compiler 17C0FE are unchanged.
Official inventory is 597 open. This one target would make 596 only after
combined/installed acceptance and an owner-controlled durable mapping.

## Policy and native facts

The [original Clippy matcher](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/len_without_is_empty.rs)
checks an exported receiver-only integer length method and the availability,
visibility and signature of its emptiness companion. It does not first prove
that the type is a collection. The old deferred rationale added a requirement
the original policy does not impose.

The FreeBASIC adaptation checks public zero-explicit-argument instance LEN
functions and properties, and the actual global unary Operator Len with a UDT
input. The native operator code is `length`, not the source keyword LEN.
Native T/F/G contracts establish the selected owner, integer result, implicit
or operator receiver, explicit arity and receiver CONST contract. BOOLEAN,
ENUM, pointer and ByRef length results are excluded. Private/protected APIs
and privately nested owners stay quiet.

A public zero-argument Boolean instance IsEmpty or is_empty function/property
satisfies the convention. Both spellings are accepted case-insensitively.
ByRef results, static members, extra parameters including optional ones,
private/protected companions and incompatible mutable receivers do not.
A CONST length receiver needs a CONST companion; a mutable receiver accepts
either. Any compatible own overload suffices. Native member lists and the
single base chain implement FB's own-name-before-inherited-name lookup;
an own unsuitable member hides the same spelling in a base type. The two
companion spellings are looked up independently.

One finding uses the canonical API prototype, not another finding at its
definition. Verified opening-keyword or macro-invocation locations preserve
includes, remapping and Unicode columns. Every source is checked against its
FILE identity. Findings are staged and publication is budgeted atomically.

This is explicitly selected API convention advice, not proof of a collection,
purity, a performance defect, equivalence or permission to generate a method.
No fix is offered. Rust traits, async functions and standard Option/Result
types have no direct FB language counterpart; no similarly named FB UDT is
invented as an equivalent. Native controls reject UDT methods in QB,
deprecated and FBLite; accepted scalar controls in those modes remain quiet.

## Quiet-fact consistency

LengthApiNativeSignature checks receiver presence and ownership for original
headers and cross-checks ordinary integer/Boolean value results with their
selected ABI signature. Three damaged controls are accepted by the independent
reader but must be refused by this consumer: a missing receiver G record,
an inconsistent Boolean F result and a receiver T subtype detached from its
owner. This closes a real quiet-coverage gap without editing common readers.

F contains the lowered ABI result, whereas T retains the source result.
The actual symbProcRecalcRealType implementation changes STRING, ByRef and
some UDT returns. The consumer deliberately does not compare those ABI types
as though they were identical source types. Native return-reference flags
are checked separately. The common owner may reuse these bounded receiver
and scalar-signature checks in broader API validation; that is not required
for this consumer's acceptance and no shared refactor is claimed here.

## Stable inputs

All eight inputs are under `C:\fblint\build\length-api-work`.

| File | SHA-256 |
| --- | --- |
| fb_linter_length_api.bi | 8BC4867A4E574BEA0AA237B418BF0F10618F98DEEFE043AF55C856F356E6134A |
| test_length_api.bas | 568D80044570E0FDEC378AD2F8FB62052C312171586B37B95A0AA604D7EB5164 |
| test_length_api_edges.bas | 217C12DEC4420D1FE5F2FD88DF5FD4BABE98C6F118997119CF29A9D83A2F2B12 |
| qualify-length-api.py | CB8FCD95A42976E52C1AC86B10D6833DEE3E38B07A645AB62141F4C724C71520 |
| qualify-length-api-edges.py | 7AB96AF86226779E09B2A5800E952A45A7168F107E5FFC1E4F744A6C86136242 |
| qualify-length-api-contract.py | D24EB375B426E4BE35269D70AFD3788EED6627562CFCE544B94F2CD2A87C751B |
| qualify-length-api-live.py | 36B7251BF4F2BC671390DA2A20A8DF7C6B602BD4217BFF907E70DBA1A14ACD27 |
| qualify-length-api-policy.py | CA5565C26B9AD05E4CA162ED79D1D41434CA21C88848BC72E9A569BF0AD3B85B |

The single fixed private image is `C:\fblint\fb_linter_length_api_candidate.exe`,
SHA-256 `993D359033A581BDA70E572CBC38EC6F115F6F9058F83208FE1B4E413AF39EE3`.
It uses existing producer `bin/fbc-semantic.exe`, SHA-256
`17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C`.
No compiler rebuild or new exporter/reader contract was required.

## Acceptance evidence

- LENGTH-API-QA04-BUILD.json: warning-enabled fixed-slot build, one pinned
  emitted C, observed GCC source-read boundary and zero source-read/later drift.
  Receipt SHA-256 328B2ACD9FFC3A480E34B0DD2CAB56AEA1B1365909DF0967817FADCF12940448.
- LENGTH-API-QA05.json: all 24 CLI controls and 19 independent native models.
  Ten exact baseline sites, ordered jobs 1/4 parity, no fix, no semantic guesses,
  Linux/Win64/Win32/FreeBSD/DOS frontend contexts, five BOM encodings, three
  legacy quiet controls, renamed fields, #LINE, suppression, physical include,
  empty input and three atomic coverage/result/source-identity refusals.
  Receipt SHA-256 8D28E5401BB7D2532966C3AC35CBC8AD0285D291FA0879C981F46099B3BC2D70.
- LENGTH-API-EDGES03.json: seven additional exact sites with a non-BMP prefix,
  reference/pointer/enum results, overloaded LEN, private/incompatible inherited
  companions, own-name hiding, aliases and both companion spellings.
  Receipt SHA-256 F3DE25D2D1DCE42EF16AB9F0D43B7EADB47B438DC9DDC2BD8A2E6CD79E8CBFAF.
- LENGTH-API-CONTRACT05.json: seven atomic damaged-fact refusals and three actual
  legacy method grammar rejections. Three corruptions are independently accepted
  and explicitly refused by the consumer, not misrepresented as reader failures.
  Receipt SHA-256 236CB4ED215FFA8B9C55C4FE5FBCEB18963EDB87B58EF06059E971A0B3F262F2.
- LENGTH-API-POLICY01.json: five controls for the exact 688-ID private catalog,
  explanation, joint selection with installed CF-014, style-default silence and
  a fresh compiler run. Receipt SHA-256
  32123A861130537E7040FA971BC713B504870C3A385DF88BCF85DA5605DD840C.
- LENGTH-API-LIVE01.json: both full fixtures invoke the real compiler without
  a supplied bundle or semantic cache, reproducing ten and seven sites.
- LENGTH-API-SOURCE-LINT01.json: three authored BASIC inputs, zero errors and one
  intentional FBL004 warning for the non-BMP encoding fixture.

Successful semantic controls have accepted 1, unavailable/skipped/operational
errors 0 and planned/applied fixes 0. No subject program is executed. These
are focused consumer gates, not full-source qualification or native execution
on the cross-target platforms.

Earlier failed receipts remain historical. They expose the wrong native
operator mnemonic, legitimate ABI lowering, the missing quiet-fact guards
and test corrections. The final main gate reuses the unchanged QA04-built
image: its damaged-signature control now changes every F snapshot, not an
early row superseded by a later valid snapshot. Legacy rejection diagnostics
are recorded as the compiler's actual 'Only valid in -lang fb'. No extra
compiler or linter rebuild was done for test-only corrections.

## Owner integration

Move the consumer to src/, the two fixtures to fixtures/ and five controllers
to audit-tools/. Main qualification already supports canonical placement
without --draft. Adjust sibling fixture resolution in the edge/live/contract
controllers when placing them; the edge controller also accepts --source.
The two small inspection scripts are historical probe/ABI diagnosis support,
not integration inputs.

Include fb_linter_length_api.bi after fb_linter_default_call_rules.bi.
Dispatch FblintRunContextRule(RunLengthApiChecks, FilePath) after
RunDefaultArgumentCallChecks. Add this guarded selector at the start of
SemanticContractRulesEnabled:

    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-DESIGN-016", "design") Then Return -1

Register DESIGN-016 in numeric catalog order and increment the catalog count
by one. DESIGN-015 remains the separate union checkpoint; do not replace it.
Add this RuleSummaryText:

> Explicit selection: review a public integer length API without a compatible Boolean IsEmpty/is_empty instance companion. Native ownership and signatures only; no automatic implementation or rewrite.

Document the opt-in/no-fix convention and the exact FB boundaries above in
RULES.md. The private builder uses only temporary semantic/contract selector
overrides; do not copy those large generated files into shared source.

Only after actual-source combined qualification and installed acceptance,
map Clippy len_without_is_empty to DESIGN-016 and add a durable generator
override replacing the old collection-inference rationale. Run the existing
fresh/stale/already-mapped reducer controls. One row closes, not one row per
finding, platform, method form or receiver case. Existing .238, rollback,
compiler, main, catalog and inventory have not been changed by this worker.

<!-- end of UPSTREAM-LENGTH-API-HANDOFF.md -->

