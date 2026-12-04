# Native FOR-step style completion

Project: fb-linter upstream audit

File: UPSTREAM-FOR-STEP-STYLE-HANDOFF.md

Purpose: Hand off the complete useful native adaptations of Rubberduck
`StepOneIsRedundant` and `StepIsNotSpecified`. This packet does not install
tools, edit inventory or qualify the combined release.

## Ownership and status

Easy-worker packet, 2026-10-16, coordination `throughput-handoff-20261010`.
Product inputs under `build/for-step-style-work` are frozen. Dedicated
integration owns canonical adoption, shared main/readers/catalogue/version,
compiler promotion, combined and installed acceptance, and inventory credit.
The official inventory remains 590 open: 314 deferred plus 276 partial.
These two rows remain partial until the owner accepts the combined tool.

Private linter: `D55B10AF7B8309704CBB887D28BC48B1A9086E44FFAA874B5160928B1BFDC8AD`.
Consumer: `2127ED002C9B232ED4B3FEEF25B73329752494555156C605D6E193A64DC63C57`.
Private compiler: `679B346BB9CB3E3F1A3356A7D6C8A08EB9A7A352C1357C5DFFA132B8A7C6761D`.
Compiler patch: `8EF5C7BBE41D535690BB46A583CCADBE113B57EA37FFE64BA6E6D8D550D92432`.
Public .242/B73 and the SDK are unchanged.

## Original policies and native behavior

The pinned Rubberduck revision is
`fae50adab188126a5e7d2a1cefc3328cc18af482`. Original checkers, tests, license,
Git blob identities and hashes are retained in `original-references.json`.
The redundant-step checker examines a STEP expression spelled `1`; the
opposing checker examines actual absence of the STEP clause. Recognition of
a loop alone does not prove either proposition.

Existing FBL-LOOP-014 remains the style-profile/default redundant-step
preference, with explicit selection also supported. It uses the actual
selected constant for built-in numeric, enum and pointer counters. Named,
computed, converted and floating unit values are covered. Dynamic values,
effectful calls and nonunit selected values remain quiet. Pointer selection
is observed after conversion and before pointee-size scaling, including the
Win32 narrowing boundary. It is not inferred from pointer width or spelling.

Existing explicit-only FBL-LOOP-015 examines every accepted native FOR header,
including overloaded UDT iteration. Selecting both policies gives the
explicit-step convention precedence. The message asks users to review the
iteration contract, not to insert an assumed numeric STEP 1. No rewrite is
provided. Runtime proof demonstrates why: omitted and explicit pointer steps
each iterate three times, while deliberately different UDT overloads iterate
two and three times. UDT STEP 1 equivalence is never assumed.

Macro clauses and whole-loop expansions use the shared physical macro-attempt
site provider, not nominal MI logical paths. Continued headers, included
sources, physical #LINE remaps and decoded Unicode columns are supported.
All style sites are collected and publication-planned before reporting. A
missing late macro origin cannot publish a successful early subset.

## Additive compiler facts

Private capability128, `for-step-style-inputs`, is available only for full
models. It adds these symbol-owned K observations, keyed by the exact native
FOR statement identity:

| Property | Value | Coverage |
| --- | --- | --- |
| `for-header-step-explicit:<ST>` | `0` or `1` | Every accepted FOR counter, including constructor-based UDT iteration |
| `for-pointer-step-unit:<ST>` | `0`, `1` or `unknown` | Every pointer FOR, after selected conversion and before scaling |

The parser records explicitness before the numeric/constructor paths divide.
The selected-step observer records pointer constants directly from the
compiler AST; dynamic selections are `unknown`. Existing scalar capability
meanings and numeric/enum observations are unchanged. No AST layout, runtime,
public ABI, sidecar transport or shared reader change is required.

The existing complete FOR-counter provider establishes the independent loop
domain, distinguishing aggregate members named FOR from executable loops.
The consumer requires one header observation per counter and one selection
per pointer counter. Numeric/header explicitness must agree. Missing groups,
invalid values, unowned selections, unavailable capabilities and reduced
models refuse atomically. Disabled semantics remains quiet. Older producers
are not silently treated as complete style analysis.

The new keys deliberately avoid the reserved `for-step-*` scalar namespace.
Four real installed-.242 replays accept the additive facts and retain their
old numeric-only behavior. Schema27 readers therefore remain compatible.

## Qualification receipts

- `FOR-STEP-QA04.json`: all61 focused CLI controls, including18 atomic
  refusals and20 independently accepted native model contexts. Core results
  are10 redundant-step or5 omitted-step sites. Linux/Win64 boundary fixtures
  have6/3 sites; Win32 has7/3 because the wide pointer step narrows to one.
  All six encodings, three legacy dialects, text/binary, jobs1/4, nested loops,
  macros, physical remaps, ordinary live generation without require-semantic,
  opposing/default/ignored selection and nonwriting fix controls pass.
- `FOR-STEP-EDGES02.json`: all10 edge controls, including5 atomic refusals.
  Included physical headers, late pointer macro failure, complete group loss,
  unowned selection, legacy producer refusal, stale sources, actual nonwriting
  fix mode, empty loop domains and five neighboring loop IDs are covered.
  Neighbor diagnostic objects match the installed baseline exactly.
- `FOR-STEP-PRODUCER04.json`: all20 producer controls across Linux/Win64/Win32
  GCC, Win64 GAS64, text/binary, full/expressions/bindings/off. Independent
  readers verify all15 headers and10 pointer observations. Full/reduced/off
  backend hashes agree; public-B73 off emission is also identical. Expected
  Win32 warning25 on the deliberate overflow boundary is recorded, not hidden.
- `FOR-STEP-RUNTIME01.json`: actual warning-clean SDK compile and execution
  prove pointer=3/3 and overloaded=3/2. The overflowing pointer fixture is not
  executed. The generated finite runtime source lints at0/0/0.
- `FOR-STEP-FREEZE01.json`: four fresh durable model replays, independent
  physical/source-freshness checks and strict source lint of all five changed
  product/fixture files at0/0/0. Final linter BUILD05 is warning-clean, with
  zero source-read and current drift across484 conservatively pinned BASIC
  inputs. Two final model/diagnostic pairs remain available for replay.
- `FOR-STEP-BACKCOMPAT01.json`: four successful old-consumer/new-model replays.

Earlier receipts remain explicitly unqualified. Compiler01 failed in the
controller before compilation; Compiler02 used an unsupported K statement
domain; Compiler03 collided with the reserved scalar property namespace.
Compiler04 is the accepted three-object build. QA03 recorded the first domain
rejection; QA04 is final. Producer01 rejected the reserved prefix, Producer02
exposed the expected warning25, and Producer03 used the wrong GAS output
extension; Producer04 is final. Edges01 used the reserved DATA identifier in a
fixture, corrected in Edges02. BUILD01 had a missing optional forward default;
BUILD02/QA02 qualified only the earlier numeric scope. BUILD03/04 are superseded
by BUILD05 and do not establish final-input acceptance.

## Narrow integration steps

1. Adopt the three-file compiler patch on its recorded preimages. Preserve
   real peer capabilities120-127; capability128 is additive and currently
   appended by name after the existing capability loop. Include it once when
   composing the final producer. Do not copy this private image over public FBC.
2. Adopt only `fb_linter_for_semantic_rules.bi` through the prepared consumer
   patch. Its two forward declarations reuse later shared providers, including
   the existing optional macro-site argument default. Keep shared provider
   implementations centralized. Existing dispatch and rule IDs suffice.
3. Update existing rule summaries/rationales to describe built-in pointer
   redundancy and all-header explicitness. No new catalogue ID is needed.
4. Qualify the actual combined producer/consumer together, then installed
   behavior. Preserve existing FBL-LOOP-001/002/010/016/017 behavior. Only then
   change these two partial inventory rows and their generator overrides to
   mapped. Recompute the shared count rather than crediting this private packet.

The private compiler borrows the pinned185-object graph and runtime, replacing
only parser-compound-for, semantic-constructs and semantic-model. Compiler04
records nine pre-existing source differences from that graph's source receipt;
the borrowed object hashes are unchanged, and no shared ABI layout header
changed. This is exact private build provenance, not a claim that all185
objects represent today's canonical sources. Normal code generation parity
and focused facts are tested explicitly. No shared source/object, installed
image, broad corpus, catalogue, inventory or version input was changed.

Only one private compiler and one private linter image slot are used. Transient
backend files and the runtime executable are removed; retained objects, models
and originals are intentional replay/build evidence, not disposable C/ASM.

<!-- end of UPSTREAM-FOR-STEP-STYLE-HANDOFF.md -->
