<!-- Project: fb-linter semantic namespace policy
File: UPSTREAM-UNUSED-NAMESPACE-HANDOFF.md
Purpose: Hand the completed private unused-USING rule to integration.
Responsibilities: Rule/compiler contract, exact qualified identities and source boundaries.
This file intentionally does NOT claim combined-source acceptance or installation.
-->

# Unused namespace imports: private READY

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562.
Upstream target: Pylint W0611 unused-import.
Native rule: explicit-only analyzer FBL-INC-024, category include, no automatic fix.
Private root: C:\fblint\build\unused-namespace-work.
The reservation is released. No successor target is reserved in this handoff.

UNUSED-NAMESPACE-READY01.json SHA256:
3BE05A1C649A84125A8DBC0667C79EAF904F54A2565E57AA9CBEEE2DF6DAD01D.

Qualified consumer SHA256:
9E5CD521E975F5B44795460286411888AB9C166FB3655F365E89CF68D36B953C.
Qualified compiler SHA256:
38715FE1837745B2DDB697337D4902B60FC1193B7855768F558E3F6A3974841B.

The parent consumer is deprecated-type READY7AF50301. The compiler retains the
method-interface observer from producer04249936. Keep the sealed parents intact.
The official upstream inventory remains unchanged; this packet grants zero
inventory credit and does not install either executable.

## Resulting behavior

The rule diagnoses accepted USING operands that supply no viable native name
lookup path within their compilation unit. Bare names, procedure calls, type
references, constants, enum members, inherited members and nested namespace
prefixes use compiler identities. Duplicate directives that introduce no new
relationship can be reported even when another directive supplies the names.

The actual native lookup receiver controls visibility. A lookup in one scope
does not keep an unrelated namespace's import alive. Inherited members retain
their immediate UDT owner instead of being flattened into a BASIC namespace.
Unqualified lookup can see lexical ancestors; qualified lookup starts at its
specified receiver. Transitive namespace exports remain part of viable paths.
All viable routes remain conservative when several imports can supply the same
candidate, including cyclic import graphs. Later overload selection does not
turn a real candidate into an unused-import guess.

Included/header imports at namespace or translation-unit scope can deliberately
export names and remain quiet. Local procedure and SCOPE imports in the same
header are reviewed. The existing global-import-header-extensions setting also
classifies root headers; its effect is covered by measured cache invalidation.
This is a namespace import policy, not an unused #Include policy.

Written operands report at the final compiler-bound namespace name. Expanded
operands use the physical opening keyword or the bounded native macro invocation
when no direct operand range exists. Qualified names and comments are never
parsed to infer bindings. Every declared source is checked against the compiler
FILE digest before proof and again before publication, including quiet results.
A missing capability, incomplete count, contradictory native result, stale source
or late-module failure refuses the complete publication with no partial findings.

## Compiler and reader contract

applied-namespace-lookup-inputs is a full-model capability. The five-file compiler
patch observes parser requests through lexGetSymChain, explicit symbLookupAt
results and the source constant-name lookup that bypasses the cached getter.
It copies chain identities/import flags without allocating native chain slots
or changing the returned pointer. Native lookup IDs provide independent result
agreement. A counted namespace event journal retains import creation/removal
and source observations in native detail order.

The consumer charges a use at its linked native lookup result, before any later
scope exit, rather than assuming cached-token application time is lookup time.
Bidirectional bounded graph walks connect the real receiver to the exact owner.
The input reader owns counters, immutable occurrence validation and graph state;
the rule module owns header policy, current physical sites and atomic reporting.
All state belongs to one synchronous accepted-model epoch.

Properties on the global namespace symbol:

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

Kinds are parser-token, qualified and constant-name. The existing independent
namespace-import and native-lookup families close the proof. Reduced binding
and expression models mark the new capability unavailable and omit its rows.
No AST layout, runtime library or backend generation policy was changed.

## Qualified evidence

All final runtime gates use the consumer9E5CD521 and compiler38715FE1 above.

- 39 focused native cases, 26 exact findings: original proof cases, receiver
  visibility, headers/local header scopes, macros, continuations, comma lists,
  remapped locations, suppression and five BOM/Unicode encodings.
- 45 independently damaged native models refuse with zero findings. The import
  relation control removes every repeated snapshot of its semantic H edge.
- One real two-module model publishes its expected finding; removing required
  closures from the late module atomically refuses the earlier staged finding.
- Twelve CLI/worker controls include binary/text models, Win32/Linux frontends,
  live producer requests, no heuristic fallback, nonwriting --fix, ignore,
  jobs1/4 parity, cache-enabled operation and stale-source refusal.
- Five measured result-cache controls prove cold0/warm1, changed header-policy
  cold0/warm1 and original-policy reuse1 through actual timing counters.
- Exact parent parity retains seven API-053 findings and two API-051 findings.
- An independent Python graph implementation agrees on 21 native/reference cases.
- Installed strict source lint is clean on all61 authored/overlaid BASIC files.
- Both12-file consumer patches apply in scratch and match their exact postimages.
- The compiler prerequisite passes17 cases,18 independent malformed controls,
  GCC/Clang/LLVM full/off emission parity and two reduced modes. Its five-file
  patch applies to all exact qualified preimages; its23-file source lint is clean.

The final compiled closure contains825 includes. All consumer source/tool pins
and all five owned compiler patch preimages still match. The READY pins1045
artifacts; the private directory retains approximately126MB and one current
consumer image. Earlier failed/intermediate receipts are retained as history;
none substitutes for final-image runtime gates.

## Current shared compiler boundary

One unrelated shared header changed after the private producer was built:

    C:\Nextcloud\games\FreeBASIC_packages\fbc\src\compiler\backend\c\c-abi-parameters.bi
    qualified: AEAF4CB0F2046E8D412490CAF3D604111CAC54068AB7ADEDCA313F20C1AC445E
    observed:  A2B728D931A2642434EAA860511B3C27F8678F849720D1CBBEC2C6B40F2CDC3A

COMPILER-SOURCE-BOUNDARY01.json records this peer-owned change. It was preserved;
no shared implementation input was edited by this worker. The qualified private
producer remains the pinned executable, not a claim about the changed current
compiler tree. Its original build had zero input drift. The five patch preimages
remain exact; current-tree composition and requalification belong to integration.

## Integration steps

Review unused-namespace-delta.patch against deprecated-type READY7AF50301, or
merge the corresponding changes from unused-namespace-combined.patch. The latter
also carries any parent implementation not yet in the canonical shared source.
Do not copy captured main/reader postimages over concurrent shared changes.

Adopt the two new BASIC modules, original-source retention, explicit analyzer
policy, dispatcher/catalog/explanation and immutable occurrence guards. Regenerate
registry outputs from the actual composed source. The source-only compiler patch
is applied-namespace-compiler.patch; its semantic-model preimage includes API-051.
Rebuild all affected compiler getter callers and the observation units, or let
the shared dependency build choose the required modules. Reuse no mixed ABI input
set from the old private link after the peer header change.

Then qualify the combined current compiler/linter pair, promote safely, run
installed acceptance and update the inventory only after that actual acceptance.
The broad upstream goal remains active. No unrelated broad suite was repeated.

The pinned original reference is Pylint v3.3.8 variables.py, retained under
upstream with its SHA256 pin. Its import-use and export exemptions were reviewed:
https://github.com/pylint-dev/pylint/blob/v3.3.8/pylint/checkers/variables.py

<!-- end of UPSTREAM-UNUSED-NAMESPACE-HANDOFF.md -->
