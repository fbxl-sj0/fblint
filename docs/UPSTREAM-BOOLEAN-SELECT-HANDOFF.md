<!-- Project: fb-linter upstream audit
File: UPSTREAM-BOOLEAN-SELECT-HANDOFF.md
Purpose: Hand off the complete native analogue of Clippy match_bool.
Responsibilities: Original policy, frozen implementation, acceptance and adoption hooks.
This file intentionally does NOT install binaries or change inventory dispositions.
-->

# Boolean SELECT readability, 2026-10-15

Ready for combined-owner qualification: Clippy `match_bool`, proposed
explicit-only informational `FBL-BOOL-038`. Five authored inputs are frozen
under `C:\fblint\build\boolean-select-work`. Current inventory remains590
open; private acceptance does not close the target.

## Original policy and native implementation

The [original matcher](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/matches/match_bool.rs)
checks a Boolean selector and exactly two arms, excluding patterns that bind
variables. Those predicates cause the diagnostic independently of whether a
rewrite can be suggested. Literal first-arm patterns, guards and unit-valued
bodies affect the suggestion, not the core diagnostic.

FreeBASIC CASE clauses are not binding patterns. The native analogue is
therefore an original compiler-typed Boolean selector and exactly two source
CASE clauses. Use the complete accepted SELECT grammar index, not the count
of lowered comparisons, CASE alternatives or nested groups. Comma-separated
alternatives remain one clause. Ordinary and AS CONST selections both count.

`RunBooleanSelectChecks` consumes `IndexSelectInputs`, then reads the original
selector through `SemanticExpressionRead`. Native SELECT storage can be
promoted to Integer; that lowered temporary is not the original selector's
type. Boolean variables, casts, calls, arrays, pointer dereferences, fields,
properties and ByRef results all use their original typed expression identity.
Integer masks and integer-valued comparisons are not inferred to be Boolean
from their spelling or possible bit patterns. One- and three-clause groups
stay quiet.

This is readability advice, not proof that a mechanical IF replacement is
equivalent. FreeBASIC CASE expressions can execute work; SELECT evaluates the
selector once, CASE arms own scopes, and EXIT SELECT can target a surrounding
selection. The message explicitly preserves those behaviors and supplies no
fix. The rule does not claim purity, branch equivalence, exhaustiveness or
unreachability. Existing Boolean simplification and dead-CASE policies are
unchanged.

Complete original-expression, macro and SELECT/lowering capabilities are
required for every model module. Source statement ownership establishes the
header. LOC or validated MR/MI expansion ancestry establishes the physical
reporting site, including an outer wrapper macro invocation. Source files
are fingerprint-verified before publication. Bounded root-local scratch and
the shared publication planner ensure that a missing fact or exhausted budget
discards the context's pending findings atomically.

No new compiler capability, compiler edit or compiler rebuild was needed.
The B73 producer already supplies the necessary facts.

## Qualified evidence

All38 focused CLI controls pass against18 independently validated full native
models:

- `BOOLEAN-SELECT-QA02.json`:27 controls,14 models and eight exact baseline
  sites. All four dialects, Linux/Win64/Win32, text/binary transport, six
  encodings, jobs1/4, live compiler export, renamed variables, physical #line
  remapping, honored suppression, ignore and no-semantic behavior pass.
  Dynamic CASE equality, comma alternatives, AS CONST, indexed Boolean
  elements and dereferences retain the original selector's type.
- `BOOLEAN-SELECT-EDGES01.json`:11 controls, four models and nine exact
  boundary sites. Properties, fields, ByRef results, direct/wrapper macros,
  continued headers, nested groups, multi-level EXIT SELECT and a UTF-16
  surrogate-pair column pass. Included remapped headers report their real
  physical file. Live use works without --require-semantic; suppression is
  tested honored and unhonored. Default strict does not enable the rule;
  explicit selection does.
- Nine atomic refusals remove an actually consumed SELECT capability,
  lowering capability, group input, clause, closure, selector type, statement
  location, macro reference or macro invocation location. A healthy wire
  rewrite first proves that corruption tests did not merely break encoding.
- Final installed strict source-only lint of the three authored FreeBASIC
  files is clean:0 errors,0 warnings,0 information. The narrow FBL004 fixture
  suppression documents intentional UTF-8 source used to test columns.

QA01 records rejected test forms, not a product failure or passing gate:
relational/range Boolean CASE forms and an empty SELECT were not accepted by
the compiler. The final fixture uses accepted Boolean array/dereference forms
instead; these checks were corrected before the one private linter build.

`BOOLEAN-SELECT-QA02-BUILD.json` proves an actual O0/-exx/-mt warning-enabled
build with zero warnings, zero frontend/later source drift and one emitted C
file. The five authored inputs, all54 qualified runtime/input pins and all480
compiled canonical source inputs were checked again with zero drift. This is
not a whole-source semantic-lint or capacity gate. Cross-target model exports
are not Linux/Win32 native executable qualification.

## Frozen images and inputs

Private image:
`C:\fblint\fb_linter_boolean_select_candidate.exe`
SHA-256:0F7EDDF5ADCB94DEF8926856C459A27A0781A883F822BBFCD0BD46A701E8C7A9.

| Authored file | SHA-256 |
| --- | --- |
| fb_linter_boolean_select.bi | F83E6C1F4ED6F5FFFCA0CF5D894AB24725A3E3DE1BAC5E1DBDB707CC200D0F54 |
| test_boolean_select.bas | 3325510BF3C9B666EC52FC15E450E7ADAE689880ABE7BB1FEA410B4E0D571004 |
| test_boolean_select_edges.bas | FC4622164E264621CD13B087306B8BB703ED5C571C572E9D89E18C302FE81543 |
| qualify-boolean-select.py | 181B0095C343E8DE933E424B4A9C5968B846A4B9F1A2995F983762AD56CDC850 |
| qualify-boolean-select-edges.py | A52A501AC7CAA9C195F2881F61496D82B9256BA451ACE39853F5BF799DE52524 |

Core receipt:7E02C77BC4B84E1E190A1B6F1955654FE4AF8828D0A3BA27545AA6349EC51FF8.
Edge receipt:DF049CBFF6B7335E672274D7B572D7137FC353A4F354B73E75F0CACAE80D57EA.
Build receipt:D21174BBBDE9B7E643F03B906B0112CEB67ADCE9827B50F3F1FB8A5D27B7A58F.
Original matcher source read during review:
4E560A86528D7D499377D8C7C3625608A320EAEC23DC43D26FD35A8F2B3E9240.

Public linter BD09C9B7 and producer B73CDB58 are unchanged. Native build
compiler D9F46B2C was reused. No common source/catalogue/version/inventory or
installed image was edited. Authored inputs total less than40 KiB; transient
C/ASM/object/models and staged build sources were removed automatically from
the owned scratch directory. Earlier accepted worker handoffs remain frozen.

## Dedicated owner adoption

Do not replace whole main/reader/catalogue files with private staged copies.
Apply only these hooks when the owner's current combined batch permits intake:

1. Copy `fb_linter_boolean_select.bi` into canonical src and include it after
   the existing terminating-continue module, where the shared SELECT types,
   expression facts, source-site and reporting helpers already exist.
2. Dispatch `FblintRunContextRule(RunBooleanSelectChecks, FilePath)` alongside
   the other context rules. Its internal explicit-selection gate must remain.
3. Add FBL-BOOL-038 to the sorted catalogue/count and add its opt-in INFO
   explanation to `RuleSummaryText`; use the exact behavior/message above.
4. Retain contract and constant facts for explicit FBL-BOOL-038 selection in
   `SemanticContractRulesEnabled` and `SemanticConstantRulesEnabled`, with
   the same SelectedRuleCount/RuleIsEnabled guard. No new CLI or config is
   needed; --select/--ignore and ordinary suppression already apply.
5. Run both controllers with `--image <combined candidate> --compiler
   <qualified producer>` and fresh receipts, without --build. Both controllers
   preserve the supplied images and check exact sites and refused contexts.
6. After combined and installed acceptance, map only Clippy `match_bool` to
   FBL-BOOL-038 in the CSV and durable late generator override. Do not credit
   unrelated Boolean simplification rules or count fixture controls as target
   closures. Leave those shared disposition/promotion changes with the owner.

`BOOLEAN-SELECT-READY01.json` pins this packet. STR-028, LOOP-024 and the
public-underscore disposition remain independently ready, not folded into
this private acceptance. The MmapWriteExec prerequisite stays parked and
incomplete; it is not part of this release request.

<!-- end of UPSTREAM-BOOLEAN-SELECT-HANDOFF.md -->
