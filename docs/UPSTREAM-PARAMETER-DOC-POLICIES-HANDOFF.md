# Parameter documentation entry policies

Private READY, 2026-10-30. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

Canonical source remains `C:/fblint/src/fb_linter.bas`. The implementation and
receipts are in `C:/fblint/build/parameter-doc-policy-work`. Shared composition,
acceptance, inventory credit and installation belong to the dedicated integration
task. This packet claims no installed promotion or official upstream credit.

## Rules and upstream behavior

| Explicit rule | Proposed mapping | Behavior |
| --- | --- | --- |
| FBL-DOC-022 | Pylint W9018 | A type-documentation entry names no formal in its native procedure header. |
| FBL-DOC-023 | Pylint W9015, retired W9003 alias | Some structured parameter/type entries exist, but named required parameters lack parameter entries. |
| FBL-DOC-024 | Pylint W9021, native convention | A documented header with required named arguments has no parameter or parameter-type entries. |

All three rules are explicit policies and report only. DOC-021 remains the
existing extra parameter-description label check. Missing type prose, prose
quality and type-value equivalence are outside these policies. FreeBASIC already
declares formal types; the completeness policies count explicit documentation
fields, independently of those native types.

The inventory's existing W9018 rationale is stale. Pylint compares the parameter
**names attached to type entries**, not documented type values with native
signature types. The reference source is pinned at commit
`278fc1bec30e8dba13b073e2b43dbb98daacc8cd`:
[docparams.py](https://github.com/pylint-dev/pylint/blob/278fc1bec30e8dba13b073e2b43dbb98daacc8cd/pylint/extensions/docparams.py)
and [_check_docs_utils.py](https://github.com/pylint-dev/pylint/blob/278fc1bec30e8dba13b073e2b43dbb98daacc8cd/pylint/extensions/_check_docs_utils.py).
`UPSTREAM01.json` pins the already sealed local copies and exact download URLs.
The integration owner should reconsider that inventory row using this evidence.

## Native inputs and provider ownership

No compiler changes are added by this packet. Reuse the sealed DOC-021 producer
`build/parameter-doc-work/compiler/fbc-parameter-doc.exe`, SHA256
`AE86DD5B0AECB269B098A3EE364BC123A4049D0DF64E34BB357250DD59385B00`.
The required full-model capabilities remain `procedure-typing-inputs`,
`procedure-header-parameter-inputs`, `accepted-line-comment-markers`,
`accepted-block-comment-spans` and `statement-opening-tokens`.

Formal names are compiler snapshots for each written header. Prototype/body
renaming, anonymous slots, implicit THIS, variadics, nested callback formals and
source occurrence ownership use that native data. Raw source is read only inside
compiler-proven comment spans. Physical header ranges and fresh source hashes are
required; BASIC declarations are never reparsed from source text.

`fb_linter_parameter_docs.bi` owns the single selected provider and entry parser.
`fb_linter_parameter_doc_coverage.bi` owns coverage sets, explicit references,
ignored-argument matching and completeness summaries. Publication remains atomic
after all native input, coordinate, budget and publication-plan checks pass.

## Supported convention and boundaries

The parser accepts Doxygen-style `@`/backslash parameter fields, Epytext-style
fields and Sphinx colon fields. Parameter aliases include `param`, `parameter`,
`arg`, `argument`, `key` and `keyword`. `type` fields and braced/inline parameter
types contribute type-entry names; type values stay opaque. Field presence counts
even when its description or type value is empty. This is a supported structured
field subset, not a complete documentation generator or prose parser.

Names compare with FreeBASIC case folding. Array suffixes normalize consistently
with DOC-021. Anonymous slots prevent disproving arbitrary extra labels, while
implicit THIS and variadic placeholders never create missing named entries.
Configured `ignored-argument-names` exempts actual formals from completeness;
it does not excuse an unknown extra documentation label.

No associated nonempty documentation means no completeness finding. Independent
native comment groups aggregate only after file/subject and example exclusions.
Explicit `@copydoc`, `@copydetails`, `@inheritdoc`, or the supported normalized
phrase `For the [other] parameters, see` tolerates missing entries. These express
documentation intent; their targets are not resolved or verified. Extra-label
checks still run. Markdown/Doxygen examples and file/page/function subjects keep
their existing ownership exclusions.

## Qualification and adoption

- 13 configurations and 273 exact observations pass, including 247 new-policy
  observations. All 204 original DOC-021 observations remain unchanged across
  its 13 parent configurations.
- 45 refusal/policy controls, five scope checks and two cold/warm cache checks
  pass. Cold/warm scans retain 19 new-policy findings with result-cache hits 0/1.
- All eight changed production BASIC files lint clean. The 13 deliberate
  fixtures retain 18 exact whitespace and four encoding advisories, reviewed
  without adding suppressions for those cases.
- The actual 759-include build has zero drift and no compiler diagnostics.
  Eleven consumer inputs/generated outputs have exact adoption postimages;
  both exact and whitespace-tolerant patch checks pass. No new compiler source,
  schema, reader patch or installed promotion is included.

The READY receipt records final measurements and pins. The focused fixture has
31 cases. Its matrix covers UTF-8/BOM, UTF-16/32 endian variants, Win64/Win32/Linux,
text/binary models, GCC/Clang/LLVM and FB/FBLite/Deprecated dialects. Separate
controls cover selection, defaults, automatic fact requests, ignored names,
report-only fixes, malformed native snapshots and capability refusals. Scope
checks cover native receiver/body identity, nested signatures, arrays/variadics,
physical include coordinates, line suppression and jobs 1/4. Exact parent DOC-021
observations are compared against its sealed models.

`parameter-doc-policy-consumer.patch` and `DOC-POLICY-ADOPTION01.json` contain
exact preimages/postimages against the sealed DOC-021 parent, including generated
registry outputs. There is no new compiler patch or reader/schema change.
Preserve the parent packet and compose its compiler facts before adopting this
consumer patch. The producer's prior emission and independent-reader receipts
remain inherited evidence; no unrelated broad compiler suite was repeated.

<!-- end of UPSTREAM-PARAMETER-DOC-POLICIES-HANDOFF.md -->
