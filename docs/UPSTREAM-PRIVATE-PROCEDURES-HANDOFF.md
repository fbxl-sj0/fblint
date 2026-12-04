# Complete private procedure references: private integration handoff

Owner: `01a11122-c112-7b00-9ebe-3a57f9e92562`. Packet:
`C:\fblint\build\unused-procedures-work`, above discarded-results READY `BB552975`.
Existing explicit rule: `FBL-DATA-003`. No new rule or default change.
Consumer: `8ADF667A5D36C0F889E881BBC9342E355616B0AA1578FF604D7DE8F51C78AEC5`.
Producer: `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The final exact pin set is `PRIVATE-PROCEDURES-READY01.json`.

## Behavior and upstream reference

The private module/namespace procedure policy now uses complete original
reference ownership across the accepted translation unit. It no longer depends
on root-file line-to-procedure lookup, rejects all non-root references as an
undifferentiated use, or excludes every consumed macro reference.

No references, or references only from the procedure's own scope, qualify as
unused. A selected call, address or assembler reference from another procedure
or module body keeps the target in use. Names and physical line proximity do
not establish that relationship. This includes self recursion inside included
files and macro argument/replacement transport. Macro-generated private
definitions retain their verified invocation report sites. Included and
namespace-private definitions have original declaration sites too.

The parser's live procedure owner is copied when it exports the original B or
MR reference. A zero owner is an explicit unknown/outside use and never proves
self reference. Canonical targets and owners preserve overload/forward identity.
For physical bindings, the context is corroborated against the native owning
statement when both owners are available. Every selected procedure reference
must have one context; missing contexts refuse even if an observation count
has been adjusted to hide the omission.

Native startup constructors/destructors are exempt using accepted final T
status flags from symb.bi, since their list-driven invocation has no ordinary
source call. A selected DEFINED probe retains the declaration on which its
preprocessor decision depends. SDK sources, public/exported/member/foreign
interfaces, explicit aliases and explicit conventions remain excluded. Host
string callbacks, inactive configurations and other translation units are not
inferred. This is reference-based advice, not transitive dead-code analysis or
permission for automatic deletion.

The original Rubberduck checker, test and license are pinned at
`fae50adab188126a5e7d2a1cefc3328cc18af482` in `upstream/PIN01.json`.
Reference: [ProcedureNotUsedInspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ProcedureNotUsedInspection.cs).
Its own-scope exclusion motivates the copied owner context here. FreeBASIC
startup status and private linkage provide its relevant entry-point boundaries;
VBA host/event naming conventions are not guessed from FreeBASIC names.

## Additive compiler contract

New capability: `procedure-reference-contexts`, available for full facts with
macro provenance. Module-global namespace properties are:

```text
procedure-reference-context:<module>:<ordinal> = 1<TAB>target<TAB>signed-reference<TAB>owner
procedure-reference-context-count:<module> = observation-count
```

The positive signed reference is a global B ordinal; a negative value is the
native macro-reference occurrence. Declarations are excluded. The target is the
selected procedure, and owner is the current parser procedure or zero when
genuinely absent. Occurrence ordinals are dense and module-local. A finite
native count bound fails publication before overflow. Only copied numeric
identities are retained; there is no new parser pass, macro expansion, value
evaluation, AST rewrite or code-generation change. Count emission is independent
of optional builtin facts.

The consumer checks version, arity, canonical signed values, target/owner
classes, B/MR identity, source module, dense order, uniqueness, counts and the
complete procedure-reference set. It guards the signed minimum before negating
a macro identity. Unknown property vocabulary, missing capabilities, orphaned
or contradictory contexts and exhausted work refuse before advice. Sources
are checked before analysis and again before pending findings publish. Existing
finite traversal/publication budgets remain in force.

## Qualification and adoption

All 57 focused checks pass on the exact pair: compiler5, direct4, project2,
edges4, controls27, workflows8, native1, neighbors4 and adoption2.

Four Win64 native-text / Win64 stable-v1 binary / Win32 stable-v1 text / Linux
native-text cases each report eight exact definition sites. Controls distinguish
ordinary unused procedures, self references, macro self references, selected
overloads, forward declarations, headers/namespaces, called/addressed/assembler
uses, startup/shutdown entry points, selected DEFINED dependencies and public/
alias boundaries. Edge checks cover include-owned self recursion, parameter
macros, macro-generated definitions and three source encodings.

The 27 controls comprise a positive baseline, an accepted unknown-owner
exclusion, and 25 atomic refusal cases, including adjusted-count missing B/MR
contexts, duplicate references, bad scope ownership and stale includes. Actual
two-root jobs1/2 runs have identical three findings with shared-header
deduplication. Eight automatic-model, worker, ignore, no-semantic, configuration,
suppression and no-write-fix workflows pass. The native program executes its
startup constructor, explicit call, procedure pointer and shutdown destructor;
three observed transitions complete without calling either reported body.

Five compiler checks preserve generated C/diagnostics on three targets,
observer-off Win64 C and minimal-facts context closure. Existing facts match
after mapping only model-local DCL identities and their typed references;
detail insertion shifts those ordinals without changing their meaning.
Neighbor checks retain the same FBL-DATA-002/005 sites on parent/current
consumers with the additive model. The current consumer also accepts their
older producer when FBL-DATA-003 is not selected, proving independent feature
demand. The explanation is checked.

Strict installed source lint checks 25 BASIC files: errors0,
warnings4, all inherited main-program help/pattern text. New provider/
helper and compiler postimages have no findings. The streamed consumer build
retains runtime checks. Owned generated C and consumer/native objects were
removed, freeing 112060856 bytes. The one small current producer
object remains for bounded future links. No tree copy or executable archive
was made, and no unrelated broad suite was run.

`private-procedures-consumer-adoption.patch` replays three exact changes over
the sealed discarded-results parent: the private-use provider, its focused
context helper and the existing explanation. FBL-DATA-002/005 behavior and
registry/default membership are preserved. `procedure-contexts-compiler-adoption.patch`
replays one logical semantic-model change. Both patches pass byte-exact
preimage/postimage replay. The producer rebuilds just that one unit over the
sealed native object graph, retaining its AST/error/PP header identities.

Current-source compiler adoption postimages are separate from the private
historical exporter baseline. Preserve peer additions when composing the
bounded delta. This producer does not qualify the evolving shared compiler.
Dedicated integration owns shared composition, combined acceptance, official
inventory mappings, versions and installation. Shared application0, combined
acceptance0, installed0 and inventory credit0 are claimed here. The global
campaign remains active.

<!-- end of UPSTREAM-PRIVATE-PROCEDURES-HANDOFF.md -->
