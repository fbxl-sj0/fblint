# Original identifier type hints

Project: fb-linter upstream audit

File: UPSTREAM-TYPE-HINT-HANDOFF.md

Purpose: Hand off complete native coverage of Rubberduck `ObsoleteTypeHint`,
existing FBL-DECL-002. This packet does not install tools or change inventory.

## Status and ownership

Easy-worker packet, 2026-10-16, coordination `throughput-handoff-20261010`.
Product inputs under `build/type-hint-work` are frozen for dedicated integration.
The authoritative final manifest is `TYPE-HINT-READY01.json`. Shared compiler,
readers, main, catalogue, version, build/install and combined acceptance remain
owned by integration. Official inventory remains590 open:314 deferred and276
partial. This upstream row remains partial until combined/installed acceptance.

Private linter: `68DF7EF7387F0EB8B3151FD2D1390ACDA4967E62424693F4DEFDFF0756CD4718`.
Private compiler: `D8481EB73104F0F352247597DA3935C6D270025F3377EA0C5AD794F7B38F244A`.
Policy: `494F865CBBE17A79E6DCD7AFEA4E82B66B58A6DCE848D06690138BA1B429ED97`.
Compiler patch: `6D03AB0320F6D6EFB811104C7D780B1A845CFB05589538735E223C86F70AF0E7`.

## Original predicate and native behavior

The original checker and tests are retained at Rubberduck revision
`fae50adab188126a5e7d2a1cefc3328cc18af482`; `original-references.json` records
their URLs, Git blobs and SHA-256 hashes. The GPL reference license is retained
in the frozen variable-declaration packet as `original-LICENSE`, SHA-256
`8CEB4B9EE5ADEDDE47B31E975C1D90C73AD27B6B165A1DCD80C7C545EB65B903`.

The original predicate includes declarations with type hints and references
with type hints to user-defined declarations. It is not a DIM-only convention.
Native `%`, `&`, `!`, `#` and `$` observations now cover accepted storage forms,
arrays, constants, prototypes, definitions, original parameters, nested callable
parameters, function-result-name assignments and other selected user references.
Included files, continuations, colon statements, namespaces, field references,
macro expansions, physical #LINE remaps and supported source encodings use the
same compiler facts. Implicit declaration/reference receipts for one lexical
token produce one finding. Distinct tokens inside one expansion remain distinct
inputs; normal publication deduplication still applies at the physical macro
invocation. Runtime builtins such as LEFT$ are not user-defined references.

This is a spelling policy, not a deduction from a symbol's resulting type.
Ignored suffixes on modern declarations or field uses remain observable and can
be reviewed. Native accepted identifier truncation retains the actual suffix
while checking the compiler's128-character identity. Literals, comments, string
contents and the address operator `@` are not type-hint identifiers. VBA's `@`
Decimal suffix is not imposed on FreeBASIC. QB has no EXTERN variable declaration;
the QB control uses valid native grammar rather than requiring that construct.

Existing selection/profile behavior and warning ID are retained. There is no
fix-it, ABI rewrite, dialect conversion or assumption that QB `%` means the same
width as modern INTEGER. Missing or inconsistent required facts refuse atomically;
disabled semantics is quiet. Actual `--fix` is verified nonwriting.

## Additive compiler facts

Private capability131, `identifier-type-hints`, extends schema27 through existing
K/LOC/MR/CAP mechanisms. No public record layout, ABI header or token/AST structure
changes are required. Three overlays are supplied:

- `lexer/lex.bas` observes original identifier tokens when locations are captured.
- `parser/procedures/parser-proccall.bas` observes a selected result-name assignment.
- `tooling/semantic-model.bas` owns bounded token snapshots and complete input closure.

Snapshots are keyed by source occurrence and physical token or macro replacement
unit. They retain strings and scalar identities, not lexer or AST pointers. The
module limit is262144 captured tokens; reset frees owned strings between modules.
Each selected input carries a first-input token identity, allowing duplicate
bindings of one actual token to be distinguished from separate generated tokens.

The symbol-owned `identifier-type-hint:<id>` payload is:

```
binding-role TAB suffix-code TAB original-name TAB source-id TAB module-id TAB token-id
```

Suffix codes are ASCII33 `!`,35 `#`,36 `$`,37 `%`,38 `&`;0 means no suffix and
-1 explicitly means an unavailable snapshot, not a proved absence. Input names
are checked against original S/K identities, not merged definition names in T.
Source-context LOC and symbol MR roles use the complete input key.

`identifier-hint-binding:<B-ordinal>` links each ordinary binding to its input.
`identifier-hint-reference:<detail>` closes generated reference MR identities.
`identifier-hint-result:<input-id>` identifies its owning statement and procedure.
`identifier-hint-count:<module>` is independently namespace-owned module closure.
Generic generated declaration MR receipts also require a matching input. Their
coverage is indexed in one pass rather than searched quadratically.

Result-name assignments deliberately do NOT add B/procedure references. An early
ordinary-B attempt hid the existing discarded-return warning. The dedicated
result receipt restores exact old-reader FBL-DATA-003/005 behavior and leaves
ordinary binding/reference counts intact. Retain this separation during adoption.

## Accepted evidence

- `TYPE-HINT-BUILD06.json`: actual warning-clean O0/exx/mt CLI build;484 BASIC
  inputs and zero frontend/final drift. The compiler was not rebuilt for this
  final consumer/index change.
- `TYPE-HINT-COMPILER05.json`: three private observation objects, frozen macro
  repair object and the pinned185-object Make graph/runtime. No shared object
  or installed compiler changed. This is not a whole-current-source compiler build.
- `TYPE-HINT-QA10.json`:46 focused controls,18 atomic refusals and40 independently
  accepted model contexts, including13 deliberately damaged custom contracts.
  Baseline35 exact sites agree across Linux/Win32/Win64, text/binary and jobs1/4.
  QB has34 because EXTERN is unavailable. Unicode encodings, includes, macros,
  callbacks, implicit variables, native truncation, ignored suffixes, suppression,
  actual live compilation and nonwriting fix behavior are covered.
- `TYPE-HINT-PRODUCER02.json`:21 producer controls. Linux/Win32/Win64 GCC and
  Win64 GAS64 backend bytes agree with semantic export off. Full/binary/reduced
  modes preserve code; public-producer off output also agrees. A real three-module
  compilation resets input counts41 ->2 ->0.
- `TYPE-HINT-COMPATIBILITY03.json`: old-consumer/new-model acceptance, six exact
  neighboring declaration-rule comparisons and two result-reference regressions.
- `TYPE-HINT-SOURCE-LINT03.json`: installed strict nonsemantic lint, six files,
  zero errors/warnings/info.
- `TYPE-HINT-SCALE03.json`:1400 generated declarations in a32857-byte source,
 138568 independently validated rows, accepted without warnings or operational
  errors at the unchanged work budget. SCALE02 preserves the prior quadratic
  refusal. Timings are not a controlled performance benchmark.
- `TYPE-HINT-FREEZE01.json`: final replay, early-contract refusal, patch checks,
  exact source/public-tool pins and bounded retained storage.

Earlier numbered receipts are development checkpoints, not final acceptance.
They retain the initial retention-table mistake, runtime-origin index correction,
ordinary-result-binding regression, implicit-token duplication and fixture
assumptions about QB EXTERN or expected warning44. The last QA correction retains
the generic reader's refusal of contradictory old typing capability/fact data;
it does not weaken that reader to manufacture independent-policy acceptance.

## Integration

1. Adopt `fb_linter_type_hint_rules.bi`. Apply or merge
   `type-hint-policy-removal.patch`, preserving other workers'001/016/018/021/023
   work. The selected-only old-runner guard avoids an unnecessary old index pass.
2. Include the new module after `fb_linter_formal_name_contracts.bi`; dispatch
   `FblintRunContextRule(RunTypeHintChecks, FilePath)` after the rounding runner.
   The private harness records the exact hooks. No catalogue ID is added.
3. Merge `hint-compiler/identifier-type-hints.patch` and the observer fragment.
   Preserve all other private/adopted capabilities, including120-130. Do not copy
   a stale whole semantic-model overlay over newer integration work.
4. Keep the frozen inferred-constant macro-origin repair. Its object is borrowed
   only for private qualification; rebuild the current combined producer normally.
5. Qualify the combined pair, old readers, neighboring rules, retention/cache,
   default discovery and installed behavior before inventory credit. The private
   image and generated backend checks are not native Linux execution, an installed
   release, or a whole-linter/compiler source acceptance claim.

Public .242/B73, the SDK, shared sources and earlier handoffs remain unchanged.

<!-- end of UPSTREAM-TYPE-HINT-HANDOFF.md -->
