<!-- Project: fb-linter upstream audit
File: UPSTREAM-UNION-POLICY-HANDOFF.md
Purpose: Hand off the completed native union object-member consumer.
Responsibilities: Exact policy, input pins, accepted evidence and promotion limits.
This file intentionally does NOT claim installed union support or inventory credit.
-->

# Whole union-access policy handoff, 2026-10-15

Ready for combined integration: clang-tidy
cppcoreguidelines-pro-type-union-access, proposed explicit-only informational
FBL-DESIGN-015. This supersedes the remaining non-field prerequisite in
UPSTREAM-UNION-POLICY-CHECKPOINT.md. Its historical field-only limitations
and old binary retirement remain historical evidence, not current blockers.

The [upstream matcher](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/cppcoreguidelines/ProTypeUnionAccessCheck.cpp)
selects a member expression whose object has union type. It does not restrict
the member declaration to a field. The consumer now handles both native
selected-member and selected-nonfield occurrence groups, requiring expression
role rather than inferring a role from the declaration owner or spelling.

Field access, instance/static methods, overloads, static data and folded
constants are covered. Native nested ENUM ownership is followed without
inventing an object step. Implicit instance calls, WITH, pointer selection,
SizeOf/TypeOf expression queries and nested mixed object/type macros are
covered. Type-only and symbol-only references remain quiet, including a
constant or static member selected both ways in one macro. Ordinary record
access stays quiet. Existing named/anonymous storage ownership and builtin
OffsetOf versus source-redefined macro behavior are preserved.

Selected-member-roles, selected-nonfield-member-roles and macro-reference-origins
must all be available. Both native coverage validators run even when the
context should be quiet. Missing observations, wrong receivers, incorrect
closure counts and unavailable coverage are refused atomically. Publication
uses verified FILE identities, physical member/macro locations and bounded
finding staging. Loop-local Expansion, LocationRow and Coordinates are
explicitly initialized so earlier macro or coordinate state cannot leak into
the next member selection.

This is an explicit union-encapsulation policy, not an assertion that FB union
access is undefined, that a particular field is inactive or that intentional
binary layouts should change. There is no automatic fix or default warning.

## Required compiler and stable inputs

The required producer is the owner's already-qualified private
`bin/fbc-audit-members.exe`, SHA-256
B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8.
NONFIELD-MEMBER-PRODUCER-QA03.json is the accepted original prerequisite:
four tests, three backends and 42 corruptions. It was not rebuilt or its
producer matrix repeated by this worker. The additive common reader is
already installed in .239. The stock producer 17C0FE does not supply the new
capability; do not silently fall back to field-only coverage with it.

Five integration inputs are under `C:\fblint\build\union-policy-work`:

| File | SHA-256 |
| --- | --- |
| fb_linter_union_policy.bi | 70DB5083245FA05288757FCA52153C8854299903A3EAA663C0DEBB103ADB835A |
| test_union_policy.bas | 9FE75A559DD89A14B72F65FB859B81253D8F2535B023603CC35845D7D2D6905D |
| test_union_members.bas | 7A22F835CFD8FADD9A9C2013784EDD20D16ABB67ED335338D1E8185DC0179F65 |
| qualify-union-policy.py | CA73E660902AE6396F227111B63589DA16243818B723726B4696FB41562CDE2B |
| qualify-union-members.py | AB7632FD27F652D4D4E36D1136DE01772DF3C1BD4D67E46E1F21EAE1DF503278 |

The owner's consumer, fixtures and main-controller copies in
build/nonfield-member-work are byte-identical to these corresponding inputs.
The historical inspect/prerequisite controllers are not integration inputs.
The one private image is `C:\fblint\fb_linter_union_policy_candidate.exe`,
SHA-256 92CB7A10FAB59AE0B55AB8140DDAE18F38727F21B02811C0F630791FE52A26F1.

## Accepted focused evidence

- The owner's UNION-COMPLETE-QA01.json passes 23 CLI controls and 18 independent
  models against this exact module. Fourteen field sites; jobs 1/4 parity,
  no fix, compilerless quiet behavior, five targets, five BOM encodings, all
  four dialects, renamed members, #LINE, suppression, include ownership,
  empty input and atomic unavailable/damaged field roles.
  SHA-256 0A31AE5E4EEB63652FF2400C58D35E4B74D428C1E14130F0F4597B704B761F4E.
- UNION-COMPLETE-QA01-BUILD.json records the owner's clean warning-enabled
  build, one emitted C, observed GCC boundary and zero source-read/later drift.
  SHA-256 0F88072B3D7CCEE60C1D79663D7286E7BFC7E87708AEED1410B30F2BEC785917.
- UNION-MEMBERS-QA01.json adds eight passing controls against that same image.
  Its independent model contains 34 non-field observations: 20 expression,
  seven symbol and seven type roles. Supplied and fresh compiler contexts
  reproduce all 18 annotated report sites; a mixed-data macro's two object
  selections share one physical invocation finding. Type-only and ordinary
  record controls stay quiet. Default style is opt-in. Five atomic refusals
  cover missing binding/macro observations, absent receiver, closure mismatch
  and unavailable non-field capability. The unavailable-capability model is
  independently accepted but refused by the selected consumer. All input pins
  still match after qualification.
  SHA-256 73FA83C9BE97EEDFE3F92C59EF44570B854A37C45DCA2A9CCB763249CE05C0B3.

That is 31 focused CLI controls, not a combined installed release. Installed
strict static lint of the module and both fixtures reports three files and
zero errors, warnings or informational findings. Subject programs were not
executed. Cross-target frontend acceptance is not native runtime proof.

## Collision resolution and storage

Two controllers briefly targeted the same fixed image. This worker verified
its complete process ancestry and stopped only its own compiler 32624 and
descendants before publication. Its parent finished and removed its temporary
tree. UNION-POLICY-QA02 and its build receipt deliberately record interruption,
not acceptance. The owner's controller 28684 and build were left untouched.
The member gate then reused the owner's qualified image after checking its
hash and build receipt. No replacement build or duplicate image was created.

## Owner integration

Place the consumer in src/, both fixtures in fixtures/ and both controllers
in audit-tools/. Main qualification supports canonical placement without
--draft. Adjust the member controller's sibling fixture path on placement.
Include fb_linter_union_policy.bi after fb_linter_default_call_rules.bi and
dispatch FblintRunContextRule(RunUnionPolicyChecks, FilePath) after
RunDefaultArgumentCallChecks. Add DESIGN-015 after DESIGN-014 in catalog order,
increment the catalog count and document the explicit-only/no-fix policy.
The main qualifier supplies the RuleSummaryText and exact temporary hooks;
it does not require a new ContractRules selector because this consumer reads
the accepted schema index, not ContractNodes.

Qualify the actual combined compiler/reader/linter snapshot and installed live
dispatch before mapping the upstream row or promoting compiler B73CDB58. Preserve
active installed-image and private model-loading jobs. Use the existing durable
inventory override/reducer controls only after owner acceptance. The inventory
was still 595 open at this handoff; no row was closed by this worker.

<!-- end of UPSTREAM-UNION-POLICY-HANDOFF.md -->
