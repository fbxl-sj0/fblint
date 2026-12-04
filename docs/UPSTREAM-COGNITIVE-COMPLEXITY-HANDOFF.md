# clang-tidy cognitive complexity handoff

Date: 2026-10-16

Status: ready for dedicated integration

Owner lane: hard worker

Proposed rule: `FBL-DESIGN-023`

Upstream rule: clang-tidy `readability-function-cognitive-complexity`

Private work directory: `C:\fblint\build\cognitive-complexity-work`

## Result

The private candidate implements an explicit-only, compiler-backed cognitive
complexity check for FreeBASIC routines. Existing schema-27 facts are
sufficient. No compiler source, compiler object, shared reader, installed
binary, inventory row or shared product source was changed.

The accepted metric is separate from `FBL111`, which is the existing branch
score, and `FBL114`, which limits structured nesting depth. `FBL-DESIGN-023`
implements the SonarSource-derived B1, B2 and B3 model used by the pinned
clang-tidy checker.

## Pinned upstream

LLVM main revision:
`7673a14a1c84b07d2c489006310dccbbce4a607d`

`UPSTREAM-CLANG-TIDY.json` pins the checker source, header, documentation,
three upstream tests and the LLVM license. Its SHA-256 is
`D1CB5D2C23EADA2623CF68EC35E025AD7E4DA3B70A1706BABC36DE1019316248`.

The pinned checker defaults to a threshold of 25 and counts:

- `if`, `else if` and `else`
- conditional operators
- switch statements
- structured loops
- catch statements
- direct and indirect goto statements
- changes in logical AND/OR sequences
- nesting penalties for structured control flow

It explicitly does not implement recursion-cycle or preprocessor-conditional
increments. Function calls reset logical-operator sequences; parentheses do
not. Its `IgnoreMacros` default is false.

## FreeBASIC mapping

| Upstream construct | FreeBASIC implementation |
| --- | --- |
| `if`, `else if`, `else` | compiler `BLK` and validated `if-arm-inputs` |
| conditional operator | original compiler `IIf` inputs, including nested parsed-source aliases |
| switch | `Select Case`; individual `Case` arms do not add increments |
| structured loops | `For`, `While` and all compiler-selected `Do` forms |
| logical sequences | original `logical-and` and `logical-or` expression trees |
| direct/indirect goto | `GoTo` and `On ... GoTo` statement operations |
| language-native labeled subroutine jumps | `GoSub` and `On ... GoSub`; `Return` does not increment |
| macro option | compiler macro-reference origins and ignored semantic subtrees |

FreeBASIC has no nested procedure definitions or C++ catch statement. Those
constructs are therefore not mapped. `DescribeBasicIncrements` is not exposed
because fb-linter has no diagnostic-note channel; the primary finding reports
the exact routine total and configured limit without emitting duplicate
warnings.

## User interface

The adoption patch adds:

- explicit-only `FBL-DESIGN-023`
- `--max-cognitive-complexity <n>`, default 25, with a non-negative bound
- `--cognitive-complexity-ignore-macros` and its `--no-` form, default false
- matching configuration keys and `--show-settings` output
- catalogue and `--explain` entries

No automatic fix is offered.

## Semantic contract

Publication requires all of these capabilities for every accepted module:

- `if-arm-inputs`
- `statement-control-operations`
- `original-logical-storage-trees`
- `original-iif-inputs`
- `macro-reference-origins`

The consumer also requires the current authoritative schema-27 producer,
complete symbol contracts and validated block/expression ownership. Missing
capabilities fail atomically with no partial findings.

## Exact reference scores

The independent boundary fixture qualifies these totals on Win64, Win32 and
Linux in jobs 1 and jobs 4 modes:

| Routine | Score |
| --- | ---: |
| `SingleIf` | 1 |
| `IfElse` | 2 |
| `ElseIfChain` | 3 |
| `NestedControls` | 15 |
| `NestedIif` | 3 |
| `LogicalGroups` | 4 |
| `CallResetsLogicalSequence` | 4 |
| `WrittenJumps` | 2 |
| `ExitAndContinue` | 3 |
| `MacroTree` | 5 |
| `IncludedComplexity` | 3 |

The broader measurement routine scores 34: 23 structured-control and arm
points, six logical-sequence points, one `IIf` point and four jump points. The
fblite `Option Gosub` routine scores 3: one `If`, one direct `GoSub` and one
computed `On ... GoSub`.

## Qualification

`COGNITIVE-COMPLEXITY-QUALIFICATION01.json` records 27 passing cases:

- exact Win64, Win32 and Linux scores with jobs 1/4 parity
- inclusive and strict threshold boundaries
- nested `IIf` source-alias nesting
- function-call logical-sequence resets
- macro subtree inclusion and exclusion
- direct/computed `GoTo`, direct/computed `GoSub`, and non-counted exits
- included-file physical reporting
- explicit suppression on/off behavior
- five independent damaged-capability refusals
- actual non-writing `--fix`
- live two-root jobs 1/4 ordered-output parity
- selected `--no-semantic` quiet behavior
- catalogue, explanation and invalid-option behavior

The receipt SHA-256 is
`9E7ED5EB0F423524F88A18B1A369057DC247ADF00C640DDD2A8FDB7748632CEA`.
The private candidate SHA-256 is
`F0D4999AE550D822F6AEBE9EC05DDA6041DEFB2FF5FA626CB7AF120D68D08AC5`.
The policy module SHA-256 is
`A63A6BB390E808D8DF50A2D0D91EA2E9561131CE8C117986A0D25960DD944372`.

`COGNITIVE-COMPLEXITY-SOURCE-LINT01.json` records strict installed `.244`
source lint for all seven authored FreeBASIC files: seven files, zero errors,
zero warnings and zero information findings. Its installed linter hash is
`30B217D31A7BE91A6C486B772C6F9630CAD2E6E44FA180C845B85E45B4FFF867`.

## Integration material

`cognitive-complexity-linter.patch`, SHA-256
`DBE83BD8E161B4CE7D58806B4BFD6F4B63470A766D27EDF149F7425F5ACD3E4B`,
contains the new module plus the private main, catalogue and semantic-contract
deltas. `git apply --check` passes against the pinned shared source. The
unchanged private `fb_linter_semantic.bi` exists only to route the build to the
private semantic-contract copy and must not be adopted as a source change.

Shared source pins at final qualification:

- `src/fb_linter.bas`: `85F152F7...`
- `src/fb_linter_rule_catalog.bi`: `3B893003...`
- `src/fb_linter_semantic.bi`: `7D33F31A...`
- `src/fb_linter_semantic_contracts.bi`: `793CA6F7...`
- semantic producer: `4B11C854...`

Dedicated integration owns patch adoption, any reconciliation with later
packets, combined build and installed acceptance, inventory credit, rollback
and installation. Recheck the full hashes in the ready receipt before using
the patch. Do not copy the private product wholesale over newer integration
work.

## Limits

This packet does not claim recursion-cycle or preprocessor-conditional
increments, matching the pinned upstream implementation. It does not infer
catch statements or nested procedures that FreeBASIC cannot express. It does
not change fbc because measurement showed no missing semantic contract.

<!-- end of UPSTREAM-COGNITIVE-COMPLEXITY-HANDOFF.md -->
