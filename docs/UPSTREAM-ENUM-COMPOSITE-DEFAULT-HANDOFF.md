<!--
Project: fb-linter enum initialization policy
File: UPSTREAM-ENUM-COMPOSITE-DEFAULT-HANDOFF.md
Purpose: Hand off compiler-backed omitted enum initialization coverage.
Responsibilities: Behavior, exact adoption inputs, evidence and limits.
This file intentionally does NOT install tools or award campaign credit.
-->

# Composite enum defaults, 2026-11-08

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562.
Private root: C:/fblint/build/enum-composite-default-work.
Parent: Hungarian notation READY F6886115C74C9E8BE7DCD31EAF863A2012690243C321B822D1AA813271BE10AB.

Existing lint rule FBL-ENUM-004 now follows actual zero-byte ranges through
typed scalar, record, nested-record and fixed-array storage. Native declaration
MEM fills and static TYPEINI padding identify omitted initialization. NT/T,
declared field membership, offsets and array extents identify the affected enum
leaf. A partial initializer `(Started)` therefore identifies the omitted second
enum field; a fully initialized record remains quiet. Array tails and packed
record padding are distinguished by byte intersection, without visiting each
element of a large array. Checked multiplication, interval arithmetic, work and
depth limits bound traversal. The consumer no longer hardcodes dtype20 as a UDT.

The allocating declaration supplies its own source site, rather than an EXTERN
contract. B stream ordinals select physical LOC records; source-context and
exact MR/MI origins cover logical remaps and wholly generated declarations or
fields. Missing required source or type evidence refuses the staged batch.

Named unions and flattened anonymous-union fields remain quiet. Pointers,
runtime-array descriptors, ANY and explicit zero assignments remain quiet.
User constructors are not inferred to be zero initialization. A native clear
inside a synthesized copy constructor is excluded by the actual selected
default-constructor identity. Generated default constructors retain field-site
advice, including macro-produced fields. Member messages name the owning type
to avoid inventing a flattened access path for nested members. No automatic fix.
FreeBASIC permits unnamed enum values; advice does not claim C++ undefined behavior.

Qualified consumer: `153001710D613910DA2F65E6EDFDC66F259DD88D2D2BBADAE5769A3CA3ECDDF8`.
Reused producer: `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`. No compiler, reader grammar or wire-format changes.

Qualification: 31 focused checks.

- 3 target checks each match 20 exact positive sites with quiet controls
  on Win64, Win32 and Linux. Cases include partial records/arrays, nested and
  packed records, field arrays, local/static/shared storage and continuations.
- 11 unavailable/damaged fact controls refuse with zero findings: enum and
  declaration inputs, lowered AST, layout capability, fill properties, padding
  offsets/lengths, field closure, selected types and physical source sites.
- 13 workflow checks cover automatic export, workers, suppression, ignoring,
  stale-source refusal, physical #Line0/macro sites, UTF8 BOM/UTF16LE/UTF16BE,
  binary bundles, GAS64, generated constructor fields and native execution.
  Native code prints ENUM_DEFAULT_NATIVE 55 after checking actual omitted values.
  A custom managed-record constructor and its generated copy remain quiet.
- 3 predecessor/neighbor checks establish 4 old versus 20 new sites
  on the same direct model and preserve all74 NAME022 locations/messages.
- Exact patch replay covers 2 logical edits. Strict installed lint reviews
  13 BASIC files, with 0 errors and 4 advisories.
  Advisories belong to the byte-identical parent main include; changed modules
  and fixtures have no findings.

The final runtime-checked streamed build takes 107.881s, with836 source
graph entries, 894 actual includes, zero diagnostics and no input drift.
One private consumer and one small native executable are retained. Nine existing
archives are reused in place; consumer C/object intermediates were built in a
new owned E scratch directory and removed with exact-path/hash receipts after
qualification. Existing Hungarian E intermediates and peer work remain intact.

Adoption: enum-composite-default-consumer-adoption.patch and exact preimages in
ENUM-COMPOSITE-DEFAULT-ADOPTION-LINT01.json. Logical edits modify only the existing
enum-default provider and add fb_linter_enum_zero_storage.bi; the copied main is
an unchanged include ancestor. Rule IDs, dispatch, engine ownership, registration
and default membership do not change. Compose against exact preimages or review
conflicts with current shared source; this packet does not authorize blind overwrite.

Original clang-tidy checker, tests, documentation and license are retained at
LLVM revision e44fff5decc7889bdf6b15bac4ff36563a6dfdbe under upstream. Its implicit initializers and
array fillers are transferred using FreeBASIC initialization facts. C++-only
type assumptions and std::errc special handling do not apply. The upstream
IgnoredEnums regex option is not added; use existing rule/site suppressions.
Source reference: https://github.com/llvm/llvm-project/blob/e44fff5decc7889bdf6b15bac4ff36563a6dfdbe/clang-tools-extra/clang-tidy/bugprone/InvalidEnumDefaultInitializationCheck.cpp

Unions, opaque/custom construction and inherited layout are outside this advice.
It emits one representative enum leaf per allocating declaration, rather than
every omitted array element. Unknown indirect storage is not inferred from text.
No full language/backend/corpus equivalence is claimed. Shared application,
combined/current-source acceptance, installed promotion and inventory credit
remain zero and belong to the dedicated integration task. The broader goal stays active.

<!-- end of UPSTREAM-ENUM-COMPOSITE-DEFAULT-HANDOFF.md -->
