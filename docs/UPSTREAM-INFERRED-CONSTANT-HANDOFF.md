# Inferred constant typing completion

Project: fb-linter upstream audit

File: UPSTREAM-INFERRED-CONSTANT-HANDOFF.md

Purpose: Complete the useful native adaptation of Rubberduck
`ImplicitlyTypedConst`, existing explicit-only FBL-DECL-018. This packet does
not install tools, edit inventory or qualify the combined release.

## Ownership and status

Easy-worker packet, 2026-10-16, coordination `throughput-handoff-20261010`.
Product inputs under `build/inferred-const-work` are frozen. Dedicated
integration owns canonical adoption, shared hooks/readers/catalogue/version,
combined and installed acceptance, producer promotion and inventory credit.
The official inventory remains 590 open. The one upstream row remains partial
until the owner accepts the actual combined producer/consumer.

Private linter: `D8ECA6A718EE15709F15690AC499ED1D8B23503722C0F44E68D259F7911A3B68`.
New consumer: `D38AF39A669327700F084360330F63DD618B8898B7A9D9956EA419DFDB5394F8`.
Private compiler: `411E9584D8777023D38411644B0B756E109D8FE5C894EDED2593D86F31C6280E`.
Compiler patch: `FF7CC9F08B0D9AA57DDBA8A16623A20F8AD6047E3166183B11F28C8D3F2B4B9C`.
Public .242/B73 and the SDK are unchanged. Earlier packets, including the
FOR-step packet and its capability128, remain untouched.

## Original predicate and native facts

Original checker, abstract base, tests and license are retained at revision
`fae50adab188126a5e7d2a1cefc3328cc18af482`. The base asks whether the actual
constant declaration specifies a type. A suffix on the initializer is not an
annotation on the declaration. The original tests distinguish those cases.
`original-references.json` records checker/test Git blobs, URLs and hashes;
the base is retained as `original-ImplicitTypeInspectionBase.cs` at the same
revision under `Rubberduck.CodeAnalysis/Inspections/Abstract/`.

The native predicate uses complete declaration-typing groups and their
accepted `inferred`, `as` and `suffix` choices. It does not parse source
declarators, count commas or guess types from values. Multi-symbol, continued,
colon-separated, repeated, included, namespace, local and TYPE-member Const
declarations are covered. Enum members and preprocessor definitions are not
mistaken for Const declarations. Every reported constant retains its actual
compiler identity.

QB legitimately accepts constant suffix annotations even though its Const
grammar has no AS clause. The blanket QB exclusion is removed. Modern FB
ignores a declaration suffix with native warning44, leaving inference active;
the rule follows that real compiler choice rather than treating the suffix
spelling as an effective type. That deliberate warning is recorded in the
native controls, not suppressed. No type or source rewrite is offered.

The old generic message deduplicated separate constants emitted at the same
macro invocation. The new message identifies the actual constant, preserving
both findings. Physical locations use decoded LOC receipts and the shared
macro-attempt provider. All candidate locations and publication resources are
validated before reporting. Missing late origins cannot publish an early
subset. Ordinary profiles remain quiet unless FBL-DECL-018 is selected.

## Compiler prerequisite

B73 already exports the necessary grammar decisions, but its macro recorder
has a measured origin-loss bug. It deduplicates every symbol role beginning
`declaration-` by subject and expansion. Two distinct
`declaration-type-input:<group>:<ordinal>` roles share their group owner and
expansion, so the second loses its MR receipt. The initial retained main
model and `INFERRED-CONST-PROBE01.json` establish the gap.

The one-file repair deduplicates only the exact generic
`declaration-<expansion>` binding role. Distinct grammar-input roles each keep
their own origin. Existing schema27 records and capability meanings are
unchanged; no new capability, structure layout, public ABI, reader or runtime
change is required. The new consumer refuses a genuinely incomplete old model
before publication rather than inventing a location. An older installed
consumer also accepts the repaired model with its existing behavior.

The private compiler replaces only semantic-macros.o in the pinned185-object
graph. Borrowed objects and runtime hashes match the existing qualified graph.
No shared compiler source/object or installed image is modified. The receipt
records every input and exact preimage. This is a private link, not a claim
that all borrowed objects represent today's canonical source tree.

## Accepted qualification

- `INFERRED-CONST-QA03.json`: all32 focused CLI controls, including10 atomic
  refusals and18 independently accepted model contexts. The main source has16
  exact findings versus15 installed; the existing QB exclusion also missed
  genuine inferred constants. Linux/Win32/Win64, binary/text, all six encodings,
  jobs1/4, macros, physical remaps, renamed bindings, all legacy dialects,
  initializer suffixes, suppression, defaults, ordinary live generation,
  nonwriting fixes, missing whole groups, lost closures/origins, unavailable
  capabilities and reduced models are covered.
- `INFERRED-CONST-EDGES01.json`: all5 edge controls pass. Included physical
  macro/name sites, stale roots, enum/preprocessor exclusions and genuine
  legacy origin loss are checked. Six neighboring declaration IDs have exact
  diagnostic-object parity with the installed baseline.
- `INFERRED-CONST-PRODUCER01.json`: all20 producer controls pass across
  Linux/Win64/Win32 GCC and Win64 GAS64. Full/binary/reduced/off backend hashes
  agree, including public-B73 off emission. Independent readers verify all20
  declaration inputs and exactly one physical location or macro origin for
  each. Old-consumer/new-producer compatibility also passes.
- `INFERRED-CONST-FREEZE01.json`: two fresh durable main/QB model pairs replay
  with16/1 findings. Physical mappings and source hashes are independently
  validated. All five changed product/fixture files pass strict source lint
  at0/0/0. Warning-clean BUILD03 has zero source-read/current drift across485
  conservatively pinned BASIC inputs. Both adoption patches pass dry-run.

Earlier failures remain unqualified: BUILD01 exposed the reserved INPUT
identifier in the new helper, corrected before BUILD02. QA01 exposed the
missing second origin; the one-object producer repair addressed that fact
loss. QA02 exposed an omitted macro-capability guard; BUILD03 and QA03 include
both required macro guards. The initial raw QB probe was subsequently given
a proper header/footer; its stale disposable model pair was removed in favor
of the fresh durable-qb pair. PROBE01 remains historical measurement, not final
replay evidence. No source warning is silently relabeled as a clean result.

## Narrow integration

1. Adopt `macro-compiler/declaration-macro-origins.patch` on its recorded
   preimage, preserving all peer compiler changes and capability assignments.
   Its generic-origin fix also benefits future declaration consumers.
2. Adopt the new `fb_linter_inferred_constant_rules.bi` after the existing
   declaration-input and denied-API providers. Add its distinct context runner.
   The private harness demonstrates both minimal seams after unused-rounding.
3. Apply `declaration-type-removal.patch` to remove only the old FBL-DECL-018
   arm and QB exclusion. Other declaration rules remain unchanged. Do not copy
   the entire private harness over the main program or replace another
   worker's declaration module without merging their independent changes.
4. Update the existing rule summary to describe all accepted constants and
   QB suffixes. No new rule ID is needed. Qualify the actual combined tool,
   then installed behavior. Only then map the one partial row and its late
   generator override; recompute the shared count from current inventory.

There is one private compiler and one private linter image, one intentional
replacement object, retained originals and bounded replay models. Transient
C/ASM products are removed. No unrelated broad test or install was run.

<!-- end of UPSTREAM-INFERRED-CONSTANT-HANDOFF.md -->
