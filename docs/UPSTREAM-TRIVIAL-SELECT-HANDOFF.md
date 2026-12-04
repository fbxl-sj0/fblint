<!-- Project: fb-linter upstream audit
File: UPSTREAM-TRIVIAL-SELECT-HANDOFF.md
Purpose: Hand off the native readability-trivial-switch implementation.
Responsibilities: Original policy, exact label counts, macro option and qualification.
This file intentionally does NOT install tools or change inventory dispositions.
-->

# Trivial SELECT structure, 2026-10-15

Ready for dedicated-owner combined qualification: clang-tidy
`readability-trivial-switch`, proposed explicit-only informational
`FBL-CF-015`, category `cf`. Five authored inputs under
`C:\fblint\build\trivial-select-work` are frozen. Current inventory is590
open; this private acceptance closes no row.

## Original predicate and native mapping

The [original matcher](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/readability/TrivialSwitchCheck.cpp)
counts switch labels and tracks the presence of a default. It diagnoses
zero labels, one default only, one ordinary label, or two labels including
default. It supplies no fix-it. `IgnoreMacros` defaults true and concerns
the switch opening, not every expansion inside the construct.

FreeBASIC requires a CASE clause: the native zero-label rejection is qualified
separately rather than creating a warning on invalid input. For valid SELECT
statements the exact applicable cases are:

| Native label structure | Advice class |
| --- | --- |
| CASE ELSE only | Review whether a scoped body would be clearer |
| One ordinary alternative, no ELSE | Consider IF |
| One ordinary alternative plus CASE ELSE | Consider IF/ELSE |
| Two ordinary alternatives, with or without a shared body | Quiet |
| Three or more labels including ELSE | Quiet |

Each comma alternative counts as a label. A range is one alternative, not one
label per value. CASE ELSE counts once. Ordinary and AS CONST selections use
the same source grammar counts, not the number of lowered comparisons or
jump-table slots. Nested groups are counted independently.

`RunTrivialSelectChecks` reuses `IndexSelectInputs` for complete group,
clause, alternative and lowering closure. Its bounded label accumulator
therefore handles numeric, floating, Boolean and string domains without
source parsing, literal/name heuristics or assumptions about pure operands.
Three distinct messages identify the actual structure. The advice preserves
selector/CASE evaluation, comparisons, arm scopes, labels, cleanup and EXIT
SELECT behavior; there is no automatic rewrite or no-effects claim.

Complete SELECT/original-expression/macro capabilities are required for every
model module. Physical LOC or validated MR/MI ancestry anchors the opening;
source fingerprints are verified before atomic staged publication. Native
MR on the SELECT opening controls macro exclusion. A macro used only by a
selector, CASE label, body or END SELECT does not exclude a physical opening.

The actual CLI/config/settings/help paths expose:

- `--trivial-select-ignore-macros` and
  `--no-trivial-select-ignore-macros`;
- `trivial-select-ignore-macros = true`, the default;
- CLI override of configuration, effective --show-settings output and the
  rule's opt-in/non-fixing explanation.

Existing B73 facts suffice. No compiler edit, capability addition, compiler
rebuild or shared source mutation was needed.

## Final qualification

All48 focused controls pass against18 independent full native models:

- `TRIVIAL-SELECT-QA03.json`:27 controls,14 independently validated models
  and nine exact baseline sites. Numeric/string/floating selectors, effectful
  selector calls, range/IS labels, AS CONST and comma-list quiet controls pass.
  Linux/Win64/Win32, all four dialects, six encodings, text/binary transport,
  jobs1/4, live models, renamed variables, physical #line anchors, honored
  suppression, ignore and no-semantic behavior pass.
- `TRIVIAL-SELECT-EDGES02.json`:21 controls and four models, with eight
  default and eleven macro-inclusive exact sites. Direct/wrapped macros,
  expanded SELECT keywords, selector/label/closer-only macros, continuation,
  nested groups, multi-level EXIT SELECT, scoped managed-string bodies and
  a surrogate-pair column pass. Included remapped headers retain real paths.
  Live use without --require-semantic, honored/unhonored suppression, default
  opt-in behavior, actual --select cf and --ignore cf are qualified. Four
  startup controls cover settings, CLI, help and explanation. Configuration
  and CLI precedence are checked through actual parsing, not test globals.
- Nine damaged-evidence contexts refuse atomically: missing SELECT/lowering
  capabilities, original group, clause, alternative, closure, statement
  location, macro reference or invocation location. A healthy wire rewrite
  independently precedes corruption. The separate zero-label syntax control
  produces the expected compiler rejection and is not counted as a refusal
  of an otherwise healthy model.
- Installed strict source-only lint of the three authored FB files is clean:
  zero errors, warnings and information. The UTF-8 fixture has one narrow
  documented FBL004 suppression for its deliberate column test.

The corrected image's real O0/-exx/-mt warning-enabled build has zero warnings,
zero frontend/later source drift and one emitted C file. All54 qualified
input pins and480 compiled canonical source inputs were rechecked with zero
drift. No unrelated broad suite, whole-source semantic lint, capacity gate or
native Linux executable test is claimed.

QA01 records a test-oracle substring ambiguity, corrected before building.
The earlier QA02/EDGES01 runs were deliberately stopped before final receipts
to correct the private category from control-flow to the established cf.
`TRIVIAL-SELECT-INTERRUPTED02.md` records those exact process boundaries and
partial observations. They are not added to the final totals. QA03/EDGES02
independently qualify the corrected image, including actual category behavior.

## Frozen inputs and resource boundary

Private image: `C:\fblint\fb_linter_trivial_select_candidate.exe`
SHA-256:B6ACEC029BFEBFE04FD8A246B4FF446EEC3121ABE5E3087694E2BCE14EB68AFB.

| File | SHA-256 |
| --- | --- |
| fb_linter_trivial_select.bi | A7E3B2121A0AFE33BF370EB220B03BC86BB0C5021E0A8D672E7D6742593D059C |
| test_trivial_select.bas | 071CD84971F3CAAD70A5893AE26776D56069C4D0364977413560B5904DDCB4E4 |
| test_trivial_select_edges.bas | F73B32280AD44A9A7181A64DD710E0BBD6A30BC82601FDCF8385EE1ED64989D2 |
| qualify-trivial-select.py | 15C26AF538C2DAB32FD4E9DD7C3F329D40A8EDDF9553BB2AD925E22E52A60062 |
| qualify-trivial-select-edges.py | A5FB58B3D4299C92E252E651A27594419377DC2914AC75F470BD3710A3E876B2 |

Final core receipt:
795510A8C89B8666FC647E409A756ABDA9A7EE0088C57803CDA5AD37D6B04534.
Final edge receipt:
2D24F1BC62D08C56AA7AE24235564EA1D69063D97437D1AA1A6F8700E1EFFD57.
Final build receipt:
4AB74D955AC43E127B2210AE9085873E2EC24534B892D2AF7FC8B715E9CC95D7.
Reviewed upstream source:
ED8DD6A0FA341277DAA49FC01BA8F299435663939C9F9D4AEBEB2C597AAEE570.

Public BD09C9B7/B73 images and the existing native build compiler D9F46B2C
are unchanged. No installed, SDK, shared reader/main/catalogue/version or
inventory files were edited. Authored inputs total less than44 KiB and
contain no generated C/ASM/object/model files. Successful final-run scratch
directories were removed automatically.

There is one explicit cleanup limitation: tool policy rejected both bounded
cleanup commands for the interrupted QA02/EDGES01 scratch. Two terminal,
non-authored directories remain,25771266 bytes total:
`build/trivial-select-2jlh3bqs` and
`build/trivial-select-edges-wkpaecsz`. Their exact sizes and stopped processes
are in INTERRUPTED02. No alternate deletion mechanism was used after the
literal-path rejection. These are not accepted inputs or a new worktree.

## Dedicated integration action

Keep the current combined qualification stable. When intake is available:

1. Copy only the consumer into canonical src; include and dispatch
   `RunTrivialSelectChecks` at the ordinary context-rule boundary. The shared
   SELECT/source-site/publication types are already available there.
2. Add FBL-CF-015 to the sorted catalogue/count and its explicit-only INFO
   explanation. Use category cf consistently in rule/reporting/retention.
3. Add `TrivialSelectIgnoreMacros As Integer` to Options, initialize it true,
   and adopt the exact paired CLI, config Boolean, settings and help hooks
   present in the private controller's staged main. Keep CLI precedence and
   default-true behavior; do not replace whole main files with staged copies.
4. Retain contract and constant facts for explicitly enabled FBL-CF-015 in
   `SemanticContractRulesEnabled` and `SemanticConstantRulesEnabled` using
   SelectedRuleCount and RuleIsEnabled(..., "cf").
5. Run both unchanged controllers with --image and --compiler set to the
   qualified combined pair, fresh receipts and no --build. They preserve the
   supplied images and check exact classifications, policy and refusals.
6. Only after combined and installed acceptance, map the one exact clang-tidy
   readability-trivial-switch row to FBL-CF-015 and add the durable late
   generator override. Do not credit Clippy single_match/single_match_else;
   their body/pattern predicates are different and remain open.

`TRIVIAL-SELECT-READY01.json` pins this packet. Earlier worker packets remain
frozen. Preserve the additional FBL-BOOL-038 category adoption requirement in
UPSTREAM-BOOLEAN-SELECT-CATEGORY-NOTE.md; its original exact-ID gate did not
prove the bool category. The MmapWriteExec prerequisite stays parked and
incomplete. No new target is reserved by this handoff.

<!-- end of UPSTREAM-TRIVIAL-SELECT-HANDOFF.md -->
