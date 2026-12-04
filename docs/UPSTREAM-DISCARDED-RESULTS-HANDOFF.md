# Original discarded function results: private integration handoff

Owner: `01a11122-c112-7b00-9ebe-3a57f9e92562`. Packet:
`C:\fblint\build\discarded-results-work`, above macro-enum READY `9E1F0B7A`.
Existing explicit rule: `FBL-DATA-005`. No new rule or default change.
Consumer: `EB50195B73F178D15C1534A7A63EA80FC558D3DFEA34208AF00B02CA34DF6CE5`.
Producer: `053765650A6BAB08FD5A4FC80C60D94EA94448B0B8323E7D6DA45DA46C342E96`.
The final exact pin set is `DISCARDED-RESULTS-READY01.json`.

## Behavior and original reference

The existing private-function policy now closes references across the complete
analyzed translation unit. Header definitions and uses, namespace-private
functions, macro calls, managed String returns, ByRef returns and record returns
participate. It no longer relies on root-file-only binding counts or assumes
that an ignored source call must remain a top-level lowered CALL node.

The parser decides whether a call is used as a statement. That decision is
observed before return-type erasure, removal of a ByRef result dereference and
String cleanup lowering. The cleanup helper's use of a returned descriptor is
not an original source use of that value. SUBs have no result; THROWABLE runtime
results are checked by astIgnoreCallResult and are excluded from the discard
stream. Grammar intrinsics lowered without an original callee reference do not
invent a source function call.

For a private module/namespace function, every selected physical B reference
and every generated MR reference must match a parser discard decision. At least
one reference is required. A consumed argument, condition, return or assignment,
a procedure-address use or an assembler reference prevents advice. Matching
uses are indexed by native reference identity and canonical callee, rather than
name spelling or a line's syntax. Reference sets remain local to the accepted
translation unit; this is not project-wide public API liveness.

Private source definitions retain their original ABI/header observations and
verified physical or macro origins. SDK definitions are excluded. Public,
exported, external, member, explicit-alias and explicitly conventioned functions
remain outside this policy. Other translation units, dynamic host callbacks and
unselected build configurations are not inferred. The warning does not say that
the call has no effects and offers no automatic signature or call removal.

The original Rubberduck implementation, test and license are pinned at
`fae50adab188126a5e7d2a1cefc3328cc18af482` in `upstream/PIN01.json`.
Reference: [FunctionReturnValueAlwaysDiscardedInspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/FunctionReturnValueAlwaysDiscardedInspection.cs).
Its all-reference policy distinguishes statement calls from argument/member/
output uses and ignores assignments to the function's own result. FreeBASIC's
native result-variable binding already separates that last case.

## Additive compiler contract

New capability: `original-discarded-call-results`, available for full facts with
macro provenance. Module-global namespace properties are:

```text
source-discarded-result:<module>:<ordinal> = 1<TAB>callee-symbol<TAB>signed-reference
source-discarded-result-count:<module> = observation-count
```

Occurrence ordinals are dense and module-local. The signed reference is the
positive global B ordinal or the negative native macro-reference occurrence.
Zero is not a source callee reference. These are copied identities with no
retained AST, lexer or symbol pointer. A finite native bound fails publication
before overflow. Observation performs no expansion, evaluation or AST rewrite.

The count is emitted under the capability's full/macro condition independently
of optional builtin facts. A focused minimal-facts test and automatic model
generation caught and qualified that distinction. No existing record grammar,
operator vocabulary or consumer schema version changes.

The consumer closes every occurrence against its exact native B/MR target,
module and canonical procedure. It checks version, canonical integer spelling,
arity, dense order, owner, bounds, uniqueness and module counts. It guards the
signed minimum before negating a macro identity. Unmarked references represent
actual value/address/other uses and prevent the all-discarded proof. Missing or
contradictory required facts refuse atomically. Sources are verified before
classification and again before any pending findings publish. Existing finite
traversal and publication budgets remain in force.

## Qualification and adoption

All 51 focused checks pass on the exact pair: compiler5, direct4, project2,
edges5, controls21, workflows8, native1, neighbors3 and adoption2.

Four Win64 native-text / Win64 stable-v1 binary / Win32 stable-v1 text / Linux
native-text cases each report six exact definition sites. Edges qualify
macro-only calls, macro addresses, native assembler references, three Unicode
source encodings and a call from another procedure. Actual two-root jobs1/2
runs have identical three findings, with one shared-header diagnostic.

Twenty refusal controls plus their baseline cover unavailable capabilities,
wrong version/arity/targets/owners/references, dense-order/count damage,
canonical signed values, missing occurrences/counts, the older producer and a
stale included file. Automatic models, jobs, ignored IDs, no-semantic,
configuration, honored suppression and no-write fixes pass. The native program
observes three retained side effects from ignored scalar, String and ByRef
calls. The neighboring FBL-DATA-002/003 policies have identical two sites on
parent/current consumers using the additive model; their root/header behavior
is unchanged. The new explanation is checked.

Five compiler checks prove generated C and diagnostics unchanged on three
targets, observer-off Win64 C unchanged, and minimal-facts count closure. Old
facts match after mapping only model-local DCL identities and their explicitly
typed references. DCL identities depend on detail-record ordinals and therefore
move when records are added; unrelated numeric values are never normalized.

Strict installed source lint checks 25 BASIC files: errors0,
warnings4, all inherited main-program help/pattern text. The changed
provider/helper and compiler postimages have no findings. The streamed consumer
build retains runtime checks. The SDK/GCC build emits an inherited computed-goto
IS_MATCH initialization warning in the QB parser; an untouched-source compile
with the same headers and flags proves the exact normalized warning. It was
recorded, not suppressed or fixed speculatively.

`discarded-results-consumer-adoption.patch` replays three exact changes over the
sealed macro parent: the private-use provider, a focused native-input helper
and the existing explanation. FBL-DATA-002/003 and registry/default membership
are preserved. `discarded-results-compiler-adoption.patch` replays two logical
changes: the semantic exporter and the parser's statement-call decision hooks.
Both patches pass byte-exact preimage/postimage replay.

The producer rebuilds only semantic-model and parser-proccall over the sealed
macro object graph. Parent AST/error/PP header identities are retained. The
additional parser/runtime header identities are corroborated by the sealed
shared-array producer which rebuilt parser-decl-dim. Current-source adoption
postimages are separate from the private historical exporter baseline; preserve
peer additions when composing the bounded deltas. This producer does not
qualify the evolving current shared compiler source.

Owned generated C, consumer/native objects and the temporary baseline parser
object cleanup freed 112005016 bytes. The two small current producer
objects remain for bounded future links. No tree copy, executable archive or
unrelated broad suite was made or run.

Dedicated integration owns shared composition, combined acceptance, official
inventory mappings, versions and installation. Shared application0, combined
acceptance0, installed0 and inventory credit0 are claimed here. The global
campaign remains active.

<!-- end of UPSTREAM-DISCARDED-RESULTS-HANDOFF.md -->
