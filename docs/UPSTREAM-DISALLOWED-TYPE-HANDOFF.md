<!-- Project: fb-linter upstream audit
File: UPSTREAM-DISALLOWED-TYPE-HANDOFF.md
Purpose: Hand off the complete configured named/primitive type policy.
Responsibilities: Frozen inputs, native evidence, semantics and combined gates.
This file intentionally does NOT claim installed acceptance or inventory closure.
-->

# Configured type policy handoff, 2026-10-15

Ready for actual combined qualification: Clippy `disallowed_types`, proposed
configured warning FBL-API-030. This supersedes the incomplete named-only
checkpoint. The installed .242 inventory is 590 open: 314 deferred and
276 partial. This target remains deferred until combined and installed
acceptance; accepting it would make 589 open.

## Policy

The [original Clippy matcher](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/disallowed_types.rs)
supports configured named and primitive type restrictions with reasons,
replacement advice and allow-invalid entries. The FreeBASIC implementation
uses actual compiler-bound occurrences, not matching arbitrary text or
guessing types from variable names.

The existing denylist format is reused:

```text
--disallowed-types "Forbidden.RecordType|Reason|Allowed.RecordType;Optional.Type|||allow-invalid"
disallowed-types="Forbidden.RecordType|Reason|Allowed.RecordType"
```

No policy means no findings. A configured policy works with default selection
as well as explicit selection. Unknown paths and values used as type names
refuse unless allow-invalid was requested. Replacements are advice only;
there is no automatic rewrite or ABI change.

ENUM, UDT and TYPEDEF uses match exact qualified compiler identities. Same
leaf names in other namespaces stay distinct. A typedef retains its own
identity; its explicit underlying type can still be a separate use. Type
declarations themselves are not references. Constructor definition qualifiers,
allocation and constructor expressions do contain real type references and
are covered by their native B records.

Primitive entries name the accepted source keyword family. CONST and pointer
qualifiers do not hide that family. INTEGER<bits> remains an INTEGER-family
occurrence, while its selected width is validated rather than guessed.
UNSIGNED uses the compiler-selected unsigned family. Alias uses, inferred
values and intrinsic conversions are not invented primitive type occurrences.
A declared type which shadows a disabled keyword retains its actual named
identity. These distinctions are tested, not inferred from fixture names.

All 18 primitive keywords are supported, including USTRING and ANY prototypes.
Native QB extension keyword spellings retain their __ source prefix while
matching the corresponding configured family. Original physical or macro
sites and source revisions are verified before atomic publication.

## Producer and reader contract

Capability119 `accepted-primitive-type-inputs` requires full output and macro
provenance. The observer publishes successful cSymbolType selections, original
keyword IDs, selected dtype, statement/source/module ownership, globally unique
detail IDs, contiguous per-module ordinals and a separate module closure,
including empty modules. LOC/MR retain independent source openings.

The consumer validates canonical decimal text, signed32 wire bounds, complete
closures, ordinals, native keyword/dtype compatibility, legal dtype flags and
pointer depth, source ownership and every independent opening. Missing or
contradictory facts refuse with zero findings. Older public B73 still supports
named policies; an explicitly requested primitive policy correctly refuses
there instead of reporting a misleading clean result.

Work, source bytes, configuration, inputs and publication are bounded. Nothing
reparses a type from source text. Preprocessor queries without a program ST
owner and speculative lexer probes are outside the observed program family.

## Frozen pair and inputs

The private linter is `C:\fblint\fb_linter_disallowed_types_candidate.exe`:
`37F1D24C5CCC267E8532485C28DD39C6714D235FB6D6D23EBF5590F4F7FF155C`.
The private producer is `bin/fbc-audit-type-policy.exe`:
`532EE4073700F2462E955B272F59EE232368BCD7D0D1E4244D75C7C266D9A32B`.

Under `build/disallowed-type-work`, the two final linter modules are:

| File | SHA-256 |
| --- | --- |
| fb_linter_denied_types.bi | 97FE57B5B64932F1BF5C573B3CB88E792D25B4DBD52379388921B90C17F8DFFC |
| fb_linter_primitive_type_inputs.bi | 629EF0DF41488AEC6AD09DC152304B3E847C1B18C5EFAC9D382A8E0DC013509E |

DISALLOWED-TYPE-HANDOFF-VERIFY01.json pins every authored input and final
receipt. Its SHA-256 is
`23B8F538A5BA876F6CA3747EEE414C9D8CB362A51E683CBB0E1A333C17F319A8`.
The two modules, seven fixtures and five qualification controllers are frozen.
Historical inspection/frontend-only files are evidence, not integration inputs.

The native compiler was built from the actual 185-unit Make-selected graph,
with only two patched source units and the observer in a private overlay.
Shared sources, shared objects, installed images and RTL were not changed by
this worker. Private objects occupy 4,121,653 bytes, not a copied source tree.
Scratch models and backend output are removed automatically.

The owner has since adopted the observer/header/lifecycle/capability119 and is
building fbc-audit-types-combined.exe. Do not apply the producer patch again:
PRIMITIVE-TYPE-COMPLETE-PATCH02 confirms reverse --check succeeds. The private
producer is qualified for its captured snapshot, not the later live tree.
Later compiler drift is recorded in core/fb.bas, parser-decl-symbtype.bas,
parser-proc.bas, semantic-model.bas and mk/tests.mk. No compiler rebuild was
repeated merely to follow these peer changes. Final linter source drift is zero.

## Final focused proof

All 68 controls pass with zero final receipt-pin drift:

| Receipt | Controls | Evidence |
| --- | ---: | --- |
| DISALLOWED-TYPE-QA04 | 20 | 16 independent models, 14 named sites; jobs 1/4, live/text, no fix, compilerless quiet, five target frontends, four dialects, five BOM encodings, rename, #LINE and suppression |
| DISALLOWED-TYPE-POLICY06 | 14 | Real CLI/config, default/unconfigured/empty policies, aliases, allow-invalid, stale input, includes, unavailable facts and legacy producer refusal |
| PRIMITIVE-TYPE-CONSUMER-QA03 | 17 | 13 exact primitive sites, live binary auto-selection without --require-semantic, and 15 atomic refusals including balanced deletion and signed32/canonical-number mutations |
| PRIMITIVE-TYPE-PRODUCER-QA04 | 10 | Actual gcc/clang/llvm, Linux/Win64, every primitive keyword, all dialects, remapped include and empty/inactive contexts; exact full/off backend equality |
| DISALLOWED-TYPE-EDGES03 | 1 | Six named allocation, construction, definition-qualifier, cast and query sites |
| PRIMITIVE-KEYWORDS-QA02 | 1 | 18 keyword sites |
| PRIMITIVE-QB-QA02 | 1 | Two native extension-keyword sites |
| TYPE-KEYWORD-SHADOW02 | 1 | Real typedef identity after OPTION NOKEYWORD |
| PRIMITIVE-IDENTITY-QA03 | 1 | Two LONG-family sites; sized INTEGER, aliases and inferred conversion controls stay distinct |
| PRIMITIVE-UTF16-QA02 / PRIMITIVE-UTF32-QA02 | 2 | 13 exact sites in each encoding |

The final warning-enabled O0/-exx/-mt linter build is clean and has zero
frontend/later/live source drift. Eleven BASIC inputs lint clean, including
the final numeric helper edit. Cross-target checks stop at backend emission;
no native Linux execution, broad source scan or whole-project gate is claimed.

## Integration owner actions

1. Adopt the two linter modules and seven fixtures without modifying these
   frozen originals. Include denied_types after denied_api; dispatch
   RunDisallowedTypeChecks through FblintRunContextRule after the API checks.
2. Adopt the exact CLI/config/settings/help/retention/catalog/explanation
   changes implemented by qualify-disallowed-types.py. In particular, retain
   ConfigStringValue before parsing the config option, and pin the new reader
   helper as a build input. Add API-030 to the generated catalog.
3. Qualify the actual combined O1 tool against the owner's combined producer,
   retaining capability118 and the special-header repair. Include named and
   primitive sites, binary live/default selection, canonical-number bounds,
   balanced deletion, QB, shadowing and source identities. Do not rebuild
   this already-qualified private compiler merely to duplicate its matrix.
4. Keep installed/public scan pins stable until their parent batches finish.
   Only after combined and installed acceptance, map Clippy disallowed_types
   and add its durable inventory override. No other target is claimed.

<!-- end of UPSTREAM-DISALLOWED-TYPE-HANDOFF.md -->
