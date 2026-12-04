<!--
Project: fb-linter declaration naming policy
File: UPSTREAM-HUNGARIAN-NOTATION-HANDOFF.md
Purpose: Hand off an explicit analyzer for Systems Hungarian naming.
Responsibilities: Original policy, compiler ownership, qualification and adoption.
This file intentionally does NOT install tools or award inventory credit.
-->

# Hungarian notation, 2026-11-08

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:/fblint/build/hungarian-notation-work`. Parent empty-routine effects READY
`35C5C1D37480D8CCB2DDCB6295B2D1C34F0BB34F4E19626CBB549BC8ABEFF0F2`.

New explicit analyzer FBL-NAME-022 implements Rubberduck's HungarianNotation
spelling policy. The pinned helper supplies 56 unique prefixes and requires
an ASCII uppercase letter or digit immediately after a lowercase prefix.
Ordinary lowercase words, uppercase prefixes, prefix-only names and underscore
boundaries stay quiet. The actual helper is authoritative, including its
fnlngGetFoo counterexample despite the broader upstream example text.

Compiler-owned declaration inventories supply actual kinds, canonical identities,
original case and physical positions. Variables, fields, constants, enums,
types/aliases, namespaces, routines and formals participate. Prototypes and
definitions retain their own written names. Foreign/library/alias interfaces
and overrides retain the shared naming exemptions. Macro definitions have their
own naming policy; declarations produced by macros retain this declaration check.
No VBA GUI component or project-module role is guessed from FreeBASIC types.

Prefixes remain an explicit spelling policy. They never prove an actual type;
strExample As Long receives advice just as the original intBar As Long does.
Existing allowed-names and allowed-name-patterns CLI/config settings provide
project exceptions. Advice requires preserving interfaces/external references
and supplies no automatic rename. The analyzer rejects --no-semantic and --fix
as existing product usage contracts; no source-only approximation is introduced.

All source bytes and original sites, including quiet/exempt declarations, are
validated. Missing spellings, types/owners or site observations refuse atomically.
Findings are staged after a second freshness pass. Source work, input count,
regex resources and scratch storage use the existing naming infrastructure's
bounds. The same immutable inventories serve NAME020 without changing its policy.

Qualification: 48 focused checks on consumer `FB17A3C1CEEC5F417CCF6BC32913744E1C003218401159C8FF3C70F1BB5556D1` and reused producer
`C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.

- 18 direct checks cover all 56 prefixes and 74 exact sites across
  Win64/Win32/Linux; one- and three-letter prefixes, digits, all declaration
  families, original case, foreign declarations and override interfaces.
  Macro arguments, grouped/continued/colon declarations, physical #Line,
  six source encodings, stable-v1 binary, fblite/QB and Clang/LLVM/GAS64/GAS pass.
- 10 unavailable/damaged models refuse with zero findings, including
  original variable/type spellings, formal names and a quiet declaration's site.
- 16 checks cover automatic export, jobs, exact/pattern/config allowlists,
  suppression, default nonactivation, unchanged source under rejected fixes,
  no-semantic usage refusal and stale clean/dirty roots/headers. Two roots
  sharing a header deduplicate at jobs1/2. Native code executes the actual
  production matcher against 459 independently generated vectors from the pinned
  upstream regex. A linked FreeBASIC example retains its result, printing
  HUNGARIAN_NATIVE 459 7.
- 3 comparisons preserve all81 NAME020 locations/messages against the
  sealed parent and compose both policies into155 expected findings.
- One adoption check replays 7 logical edits byte-exactly. Strict installed
  lint covers 38 BASIC files: 0 errors and
  10 matching baseline advisories.

The streamed runtime-checked build took 115.993 seconds, with835 graph
inputs, 893 actual includes, zero diagnostics and no input drift. Registry
discovery verifies895 IDs/446 providers,146 analyzer IDs and120 model-required
IDs. NAME022 is explicit only. Existing defaults and NAME020/021 remain intact.
Compiler, reader and wire-format changes are zero; nine archives are reused
in place. Four original Rubberduck checker/helper/test/license files are pinned
at fae50adab188126a5e7d2a1cefc3328cc18af482 under upstream.

Adoption uses hungarian-notation-consumer-adoption.patch and its exact preimages.
Seven logical edits add the provider, main include/explanation, rule/check
catalogs, analyzer dispatch and input/contract gates. Nine physical overlays
include two unchanged ancestors. Merge REGISTRATION01.json into reviewed policy
and regenerate the combined registry/dispatch/input tables and CHECK-ENGINES.csv.
Preserve peer registrations and current default membership.

C: exhausted its free space during early exports. Those failures were semantic
output writes, not a demonstrated compiler semantic defect. Automatic approval
review rejected deleting generated intermediates as "blocked by policy". Moving
them intact to E:/fblint-hungarian-intermediates-20261108 restored about108MiB.
EXTERNAL-INTERMEDIATES01.json records two preserved C/object files totaling
114220203 bytes. Sources, models, installed tools and peer trees were not moved.
STORAGE-RECOVERY01.json links the subsequent successful unchanged-compiler checks.
The external intermediates remain intact; no deletion retry through another API
is performed. Current generated model/native intermediates are removed at sealing.

Shared source application, combined/current-source acceptance, installation and
inventory credit are zero. Dedicated integration owns those actions. This is
FreeBASIC declaration naming, not a claim of VBA component-role equivalence or
automatic safe renaming. Sealed parents and peer work remain intact. No unrelated
broad tests ran; the full upstream-rule campaign remains active.

<!-- end of UPSTREAM-HUNGARIAN-NOTATION-HANDOFF.md -->
