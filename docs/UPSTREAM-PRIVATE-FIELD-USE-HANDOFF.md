<!--
Project: fb-linter private field policy
File: UPSTREAM-PRIVATE-FIELD-USE-HANDOFF.md
Purpose: Hand off complete compiler-backed private field use review.
Responsibilities: Source proof, exact regression evidence and bounded adoption.
This file intentionally does NOT install tools or award inventory credit.
-->

# Semantic private field use, 2026-11-07

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:\fblint\build\private-field-use-work`. Parent array-element alias READY
`81B5B8B9413A03D8727ACF45A32427BA2960E5818FFFD4F89EA123E982747273`.

Existing opt-in FBL-DATA-007 now has one dedicated semantic provider. The old
ParserReportUnusedPrivateFields function and both parser call sites are removed
privately. Root-file ASCII line scans no longer own field diagnostics. No new
rule ID or change to the existing selection behavior is introduced.

Candidate fields are actual source FIELD symbols with compiler-private
visibility and an actual source aggregate owner. Ordered declared-field counts
and membership establish source fields independently of generated descriptors.
Complete original member-name receipts establish accepted declaration spelling,
statement ownership and physical/macro origins. Canonical symbol identities
join those declarations to independently counted selected-member observations.
Every physical B and generated MR field reference must have its matching
selection role, receiver and module closure. Neither similar names nor native
layout offsets are identities.

Any recorded use prevents the observation: reads, writes, addresses, ByRef
passing, type/SizeOf/offset queries and uses inside parsed private bodies count.
Macro selections retain their own occurrences. Implicit native initialization
or synthesized aggregate copying does not invent an explicit source use.
Missing required capabilities, declarations, membership or selections refuse
atomically. Fresh bytes for every accepted source file are checked before
physical sites are staged. The existing compiler-supplied declaration locations
support included headers, mapped expansions and encoded source. All traversals,
allocations and publication have finite limits, with no mutable global cache.

The message reports no compiler-resolved source member use in the accepted
translation unit. It asks users to verify external, serialization and layout
uses before removing storage. It does not promise that the field or its
initialization is dispensable. No source deletion, rename, layout change or
other rewrite is offered. Write-only fields deliberately remain quiet.

All 44 focused checks pass on the frozen consumer:

- 18 direct cases cover Win64/Win32/Linux text, stable-v1 binary and
  Clang/LLVM/GAS64/GAS exports. Exact line and column sites cover scalar,
  dynamic String, array, pointer, bitfield and aggregate fields, namespaces,
  same-named unrelated members, property backing fields, un-emitted private
  method bodies, macro declarations and nested macro uses. Public/protected
  fields and every directly used private field stay quiet. UTF-8, UTF-8 BOM,
  UTF-16 LE/BE and UTF-32 LE/BE retain exact columns.
- 11 damaged capability/use/count/field/declaration models refuse with
  zero findings. Adjusting the use count after omitting a selection still
  fails independent B coverage. Adjusting declaration totals after removing
  one spelling still fails the retained field declaration coverage.
- 11 CLI/native cases cover automatic exports, worker jobs, ignore,
  no-semantics, unchanged fixes, suppression, default silence and stale roots.
  Two real roots sharing a header report one physical field at jobs 1 and 2.
  Native execution prints PRIVATE_FIELD_NATIVE 7 16: the used value and full
  two-Integer layout remain intact while the unused field is diagnosed.
- 1 additional actual-export check refuses a modified included header
  with no finding. A fresh root alone cannot establish field-use absence.
- 2 exact predecessor comparisons demonstrate concrete repairs. The sealed
  predecessor misses a private field whose declaration line has a Unicode
  comment; the new provider reports it. The predecessor falsely reports
  macroUsed, which is referenced only through nested macros, and misses the
  generated macroUnused declaration. The new provider reports macroUnused
  alone. Both tools consume the same retained compiler bundles.
- One adoption check replays all 7 logical changes byte-exactly.
  Strict installed lint covers 31 BASIC files with
  0 errors and 9 baseline-matching advisories. Seven belong to inherited
  source; two are intentional non-ASCII encoding fixtures. The new module adds
  no advisory. Registry discovery retains 893 IDs and exposes 444 providers,
  including exactly one new lint provider; analyzer ownership is unchanged.

Consumer SHA256 `FCF8AF7A6ADC8B8D33ED08036C065461CAC6E9C53D194A0C3742152FB0A1D03E`. Reused producer
`unused-procedures-work/compiler/fbc-procedure-contexts.exe` SHA256
`C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`. Existing compiler facts suffice:
compiler, reader grammar and wire-format changes are zero. The final checked
streamed build takes 99.511 seconds, with 831 pinned source graph inputs,
889 actual includes, zero diagnostics and zero input drift. Nine existing
regex archives are reverified in place without copies.

`private-field-use-consumer-adoption.patch` contains one new provider and six
existing parser/include/explanation/registration/input edits. Two unchanged
include ancestors preserve exact overlay lookup. Use exact preimages from the
adoption receipt when composing concurrent shared work. REGISTRATION01.json
supplies the reviewed lint model-check addition. Merge it into the shared
engine policy and regenerate the combined registry, dispatch, input requirements
and CHECK-ENGINES.csv. Keep one semantic publisher and remove both old parser
calls. The rule's existing opt-in runtime guard is retained.

The official LLVM checker, test and Apache-2.0-with-LLVM-exception license are
retained under upstream at revision `8d49c64fa27977071ced0ef2bac3f38ac244276f`;
UPSTREAM01.json pins each byte hash. The original checker counts private ivar
references in implementation methods, nested blocks and associated property
implementations. The native FreeBASIC policy uses actual private instance fields
and complete compiler-selected source references, without pretending to model
Objective-C synthesized properties, outlets or language-specific annotations.
Pylint W0238 is broader, including other private-member kinds handled separately.

Public-field and whole-program unused-member claims, external consumers,
serialization/layout removal proofs and new legacy-dialect qualification remain
open. Shared application, combined/current-source acceptance, installation and
inventory credit are zero. Dedicated integration owns those actions. Sealing
removes generated C/objects and retains one current consumer plus the small
native checker. All sealed parents and peer reservations remain intact. No
unrelated broad tests ran; the full campaign remains open.

<!-- end of UPSTREAM-PRIVATE-FIELD-USE-HANDOFF.md -->
