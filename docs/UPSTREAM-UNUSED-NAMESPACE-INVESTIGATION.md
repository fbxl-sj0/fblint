<!-- Project: fb-linter semantic namespace policies
File: UPSTREAM-UNUSED-NAMESPACE-INVESTIGATION.md
Purpose: Preserve the active unused-USING implementation checkpoint.
Responsibilities: Compiler fact contract, focused evidence and remaining consumer work.
This file intentionally does NOT grant integration readiness or inventory credit.
-->

# Unused namespace imports: historical prerequisite

Completed private rule handoff: UPSTREAM-UNUSED-NAMESPACE-HANDOFF.md.
The earlier pending implementation notes below are superseded by that READY packet.

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562, medium rule worker.
Reserved upstream target: Pylint W0611 unused-import.
Proposed native rule: explicit FBL-INC-024.
Private root: C:\fblint\build\unused-namespace-work.

The recursion continuation is already source-complete in
UPSTREAM-RECURSION-CALLBACK-HANDOFF.md. Its 37 surviving source/receipt pins
verify, but the historical root-level callbacks candidate executable is absent.
This worker did not rebuild it or claim installed acceptance. The dedicated
integration task owns combined adoption and promotion.

## Implemented compiler prerequisite

Cached lexer lookup results alone cannot prove an import was used. A lexer
may find an imported Item while reading Facts.Item, even though the parser
then selects Item directly from Facts. The initial nine-case probe records
that distinction in LOOKUP-COVERAGE01.json.

The private compiler now observes chains requested through lexGetSymChain,
explicit symbLookupAt results, and the source constant-name lookup that bypasses
the cached getter. Every application retains the original native lookup ID,
complete copied candidate IDs/import flags and a counted request closure.
The observer returns the original chain pointer and allocates no chain slots.
A counted namespace event journal orders import creation/removal, USING inputs
and applied chains within the compiler's serial module transaction. Consumers
can therefore prove scope lifetime without inferring source order from text.

Capability: applied-namespace-lookup-inputs. It is available only in full mode.
Reduced bindings/expression models omit the new observations.

Wire properties on the global namespace symbol:

    namespace-applied-chain:N
        kind, native-lookup-ID, statement-ID, source-ID, compound-ID, count
    namespace-applied-candidate:N:I
        symbol-ID, native-is-import
    namespace-applied-count:module-ID
        request-count, candidate-count
    namespace-event:N
        exact namespace property key
    namespace-event-count:module-ID
        event-count

Kinds are parser-token, qualified and constant-name. Candidate flags and order
must agree with the independently exported native lookup results. Candidate
presence is deliberately conservative when later overload selection or several
active imports can supply the same name. A namespace symbol is a member of its
containing namespace; its own identity is not the supplying namespace.

Compiler image SHA256:
38715FE1837745B2DDB697337D4902B60FC1193B7855768F558E3F6A3974841B.
It is layered over the sealed API-051 producer 04249936. The five-file patch is
applied-namespace-compiler.patch. Its semantic-model preimage is that parent's
private observation source. Do not overwrite newer shared source with captured
postimages. Fourteen getter/lookup observation units and the additional constant
parser unit were replaced; all other native objects and runtime libraries were
reused. The final additional build compiled only the constant parser unit.

## Focused evidence

APPLIED-LOOKUP-PREREQUISITE01.json, SHA256
6C620DE07F29DAF7F00F2D9B0925F8D06239A59A01EFD57DF94F235474391779,
pins the producer, patch, scripts, source fixtures and current receipts.

- 17 native cases: used/unused, qualified-only, distinct identities, transitive
  imports, local lifetimes, duplicates, macros, procedures, types, constants,
  enum members, nested namespace prefixes and reopened namespaces.
- All 17 generated C outputs equal the parent compiler's corresponding output.
- 18 independently damaged observation controls refuse the proof.
- GCC, Clang and LLVM emission agrees between parent/new producer and semantics
  on/off: 12 generations, plus two reduced-mode controls.
- Five compiler postimages and 18 probes pass installed strict source lint:
  23 files, zero errors, warnings or informational findings.
- The sealed parent native consumer accepts the new model and retains its seven
  expected FBL-API-053 findings. The compiler patch applies to all five exact
  preimages. Shared compiler inputs have zero drift at the checkpoint.

The independent Python proof is a qualification reference. FBL-INC-024 is not
yet implemented in the BASIC linter, and this is not a READY rule packet.
Inventory credit remains zero. No installed image or shared BASIC/compiler
build input was modified. Private artifacts total approximately 57 MB.

## Next implementation step

Port the ordered import-lifetime proof to a bounded BASIC consumer, retaining
strict agreement with native lookup results. Add explicit dispatch/retention,
immutable observation keys, complete source freshness checks and atomic finding
publication. Preserve intentional included/header exports and conservative
ambiguity. Diagnose actual unused directives at their native operand or macro
sites; offer no automatic removal. Qualify real native reader refusals and
CLI/worker transport before handing the complete rule to integration.

The reservation remains active. Combined builds, source adoption, installation
and inventory disposition remain with the dedicated integration task.

<!-- end of UPSTREAM-UNUSED-NAMESPACE-INVESTIGATION.md -->

