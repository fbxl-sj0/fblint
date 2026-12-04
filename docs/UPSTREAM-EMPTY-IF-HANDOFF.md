<!-- Project: fb-linter upstream audit
File: UPSTREAM-EMPTY-IF-HANDOFF.md
Purpose: Hand off the privately qualified bare-empty-IF consumer.
Responsibilities: Exact inputs, integration hooks, native facts and limits.
This file intentionally does NOT claim combined installation or inventory closure.
-->

# Bare empty IF handoff, 2026-10-15

Ready for owner integration: Ruff RUF050, proposed explicit-only informational
FBL-CF-014. Installed .237 and compiler 17C0FE are untouched. Official inventory
remains 607 open until actual combined/installed acceptance; one accepted target
would make 606. FBL-CF-013 remains the hard worker's separate recursion target.

## Stable inputs

All ten authored inputs remain under `C:\fblint\build\empty-if-work`.

| File | SHA-256 |
| --- | --- |
| fb_linter_empty_if.bi | 2D2F22A15E5F385821FA37AFD890A7A2C105547B5B92AA3849F3B42ACF54BE8F |
| test_empty_if.bas | 32A1A6DEA1CA10B9612BD7AA2774E3BC6DDCA92C7434E292E49B70BBF553B253 |
| test_empty_if_edges.bas | F89143D157FCED55FC0574363569B24D379EB2B9ADD60D2BD0C11D6B85E400A0 |
| test_empty_if_qb_data.bas | 9FDFB2535DE30DDA2290E4AF698275C185836BBB8E444FDCE5F4178A0685D83B |
| test_empty_if_macro.bas | A77491EEFEC95C064C0A9518394AB5BBED5F9237E866BC44B8946316369445AC |
| test_empty_if_pairs.bas | 94C3104300D9AC777EA6D5C44F3117753A244A08A86D20E35252B25B6B57F526 |
| qualify-empty-if.py | A6BAEEBE1C82FDAA5985488B5FD7AD4F636EF3C4112AB4E5DC924F554EFB6831 |
| qualify-empty-if-edges.py | 9A4C495AEEE481B6E088139A8F7CBB87D4C8C8FD220A8F1F8A15B740F00A9952 |
| qualify-empty-if-live.py | 1F523CCCC404FA19D82863126CFED6D898F480E05DEF0D547EE615DE0DF2ACD8 |
| qualify-empty-if-policy.py | 05AA06295B0F98045BDB4B95F9A4E42F6030A176AAD57845DB19E76F687307B4 |

The single fixed private image is `C:\fblint\fb_linter_empty_if_candidate.exe`,
SHA-256 `3359C9C2061BF5D9305FCBCC9F649F5D5192D0790FDBE9EBB6527F057AD1632B`.
It uses existing installed producer `bin/fbc-semantic.exe`, SHA-256
`17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C`.
No compiler rebuild or new exporter/reader contract was required.

## Owner hooks

Move the consumer to src/, five fixtures to fixtures/, and four controllers to
audit-tools/ when shared-input placement is safe. The main qualifier already
supports canonical module/fixture placement without `--draft`. Adjust sibling
fixture resolution in the edge/live controllers on placement, preserving bytes.

Include `fb_linter_empty_if.bi` after `fb_linter_default_call_rules.bi` in main.
Dispatch `FblintRunContextRule(RunBareEmptyIfChecks, FilePath)` after
`RunDefaultArgumentCallChecks`. Register CF-014 in numeric catalog order,
increment the catalog count by one, and add this RuleSummaryText:

> Explicit selection: review bare compiler-owned empty IF without alternatives or comments; retain condition effects and cleanup. No automatic deletion.

The private catalog has exactly 687 IDs against .237. If CF-013 is integrated
first, retain both IDs in order rather than replacing that reservation. Document
the advisory/no-fix policy in RULES.md. Only after combined/installed acceptance,
map Ruff RUF050 and add the matching late durable generator override. The owner
retains version, registration, inventory and promotion.

## Native analysis and source boundary

[Ruff's original implementation](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/ruff/rules/unnecessary_if.rs)
checks bare empty Ifs without alternatives and excludes comments. It can remove
the If or extract an effectful condition. This adaptation retains the warning
proposition but never assumes purity or offers deletion in FreeBASIC.

Existing ST/BLK/BEND and the serialized native empty-body collector establish
arms and content. The collector's existing row scratch is used synchronously;
returned candidates are copied into root-local indexes before source queries.
Exactly one arm is required. Additional native statements, including labels,
constants, storage declarations and nested control statements, prevent a bare
empty-stub finding. Conditions, selected casts and temporary cleanup remain
unchanged, whether or not they have side effects.

Required capabilities are statement-opening-tokens and macro-reference-origins,
plus the existing complete native ownership gate and keyword reflections.
Fresh FILE hashes are checked before original source is used. Comment queries
start at compiler-provided statement/definition extents rather than lexing
unrelated QB raw DATA. Existing Unicode decoding and the shared source lexer
preserve actual comment/string boundaries and physical UTF-16 columns.

Source comments on the header, body or closing line exclude a stub. Native
macro ancestry checks verified original definitions and physical invocations;
definition comment decisions are cached by actual MD identity. A generating
macro with comments is treated as intentional rather than inventing an editable
IF range. Directive-only source bodies and macro interiors are deliberate
compile-time content, not empty stubs. Source-defined macros, nested contexts
and physical #Line mappings retain original reporting sites.

Every candidate is staged before publication. Missing origins, unsupported
comment boundaries, changed keyword state, cross-file block endpoints or work
limits refuse analysis atomically. They are not apparently clean results.
No fix is offered; no condition evaluation or cleanup is changed.

## Qualification

- EMPTY-IF-QA03-BUILD.json: clean build, one pinned emitted C, observed GCC
  boundary, zero source-read and later BASIC-input drift.
- EMPTY-IF-QA04.json: 23 passing actual CLI cases, 18 independently accepted
  native models and five exact baseline sites. Linux/Win64/Win32/FreeBSD/DOS,
  six encodings, four dialects, jobs 1/4 identity, no-fix/no-semantic, rename,
  physical remapping, suppressions, include ownership, empty input and atomic
  unavailable-capability/damaged-block controls are covered.
- EMPTY-IF-EDGES02.json: eight exact sites, including supplementary-character
  columns, literals containing apostrophes, continued headers, repeated same-line
  statements, preceding closed comments and intentional macro exclusions.
- EMPTY-IF-QB-DATA01.json: independently accepted QB raw DATA with unmatched
  quote/comment-like text does not affect the following empty IF finding.
- EMPTY-IF-POLICY01.json: five passing controls, exact catalog/explanation,
  joint CF-014/FMT-031 findings, style-default exclusion and real compiler use.
- EMPTY-IF-LIVE01.json: CF-014 alone, jobs 4, no supplied bundle/cache. All five
  fixtures reproduce 5/8/1/1/2 findings. Each context is accepted with no
  unavailable/skipped/operational errors, and no fixes.
- Static lint: six authored BASIC inputs, zero errors, one justified FBL004
  warning on the deliberate non-ASCII source-coordinate fixture.

QA01 caught a reserved identifier before code generation. QA02 exposed treating
the missing-lookup value -1 as a macro ID. QA03's build is valid, but its test
phase refused a changed independent sidecar.py before any CLI case. QA04 reused
the unchanged image with fresh reader pins instead of rebuilding it. Historical
failed receipts remain; none is silently counted as acceptance.

Cross-target evidence is frontend/model acceptance, not native runtime execution.
Subjects were not executed. Bounded temporary qualification directories are
removed on exit, with no source-tree copy or per-build executable archive.
The five one-use native probe outputs and their inspector were removed after
qualification. The earlier incomplete union private image was also retired
after its hash and process-use checks; its source and evidence are preserved.

<!-- end of UPSTREAM-EMPTY-IF-HANDOFF.md -->
