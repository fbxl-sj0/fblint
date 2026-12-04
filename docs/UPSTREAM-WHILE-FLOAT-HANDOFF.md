# Selected floating loop tests: integration handoff

Clippy while_float is completed privately through existing lint FBL-LOOP-016.
The old original-type walk produces six extra probe findings and misses the
Boolean-wrapped floating comparison. The new consumer recognizes actual
selected floating comparison domains and FreeBASIC direct floating truth,
preserves integer conversion barriers and skips proved unevaluated operands.
The 18 authored warning sites agree on Win64, Win32 and Linux. The official
inventory row remains partial until dedicated integration accepts the combined
tool. This packet awards no inventory credit and does not complete the global
migration. Its medium-worker reservation is released.

Apply while-float-adoption.patch (578FB0C1A602386765E1643559AB36C87B9B092048E61472517DC75E137047DB).
It changes fb_linter_loop_condition_rules.bi, adds
fb_linter_floating_conditions.bi and corrects the native comment-location
check in fb_linter_semantic_schema27_graphs.bi. The predicate consumes accepted
EX, original parser predecessors, selected numeric operands, target primitive
types and unevaluated-expression observations. Floating arguments do not imply
a floating call result. Calls, member receivers and indices are not traversed
to guess a result domain. Root scalar truth and AndAlso/OrElse operand truth
are recognized; eager integer operations do not inherit that truth context.
Required facts, unique loop witnesses and physical sites are staged before
publication. Damage or bounded-work exhaustion refuses the root atomically.
No increment analysis, termination proof or automatic rewrite is offered.
Neighbor FBL-LOOP-017 behavior and its older-producer compatibility are unchanged.

Prerequisite: reuse misplaced-widening-work/WIDENING-READY01.json
(389D22A2D6F365AFC44242A6460867243B080454E27CB099F7EC30B8A5D9B9E9),
its enum-selected-operands compiler patch and native-reader.patch. The
inherited expression receipt reader delta is present in this frozen consumer,
but is deliberately absent from this packet's three-file consumer patch.
Do not overwrite an already adopted dependency. The installed A3F40241 producer
lacks selected enum comparison facts. Floating checks explicitly refuse that
missing promise; immutable-condition checks remain compatible.

Apply compiler/proved-coordinate-prefix.patch
(F1AC9D48FA2BF214150DD01D56CF66887CEA0C8D65193563863A1FEE3F4F615C) to FBC
src/compiler/tooling/semantic-coordinates.bas. A requested boundary is proven
by its prefix, so a later unknown byte must not invalidate an earlier ASCII
WHILE keyword. The final patch preserves the existing canonical lexer column
convention. Only this coordinate observer object was rebuilt against the
sealed enum producer graph. The unchanged baseline relink reproduces the
qualified dependency after PE timestamp/checksum normalization. No runtime,
parser, lexer or code generator was rebuilt or changed.

The native reader previously rejected an honestly unverified comment marker
although the independent reader accepted it. The corrected comment branch
retains generic LOC bounds, negative byte sentinels, source ownership, marker
role and exact one/three-column width checks. It accepts unverified markers
without granting edit coordinates. Floating report sites still require mapped
LOC records. The archived reader-gap models and observed rejection summary
are historical evidence from consumer 764EA589, which is not retained. The
later shapes-reader-trace.txt is a subsequent trace, not the original failure.

Physical reports use accepted opening-token LOC/SRC/FILE records and bounded
outward macro name provenance. Includes, continuations, expression and full
statement macros, colon statements and physical #LINE attribution are tested.
shapes.bas intentionally retains the actual captured unmarked legacy E9 byte
inside its literal. Its old source comment says UTF-8, but the bytes are not
UTF-8; the fixture is qualified as unmarked legacy bytes. The keyword before
that byte is mapped and the later comment marker remains honestly unverified.
Separate explicitly encoded UTF-8, UTF-8 BOM, UTF-16 LE/BE and UTF-32 LE/BE
fixtures prove exact byte offsets and UTF-16 columns after a non-ASCII prefix.
All six full native-ABI models pass the pinned independent reader as well.

Official original checker, loop registration, UI fixture, expected diagnostics
and both licences are retained under upstream at Clippy revision
aa80f9e2cf8e01661a1b679f65d3831b05b58c16. Exact source URLs and hashes are in
upstream-sources.json. The FreeBASIC rule additionally handles native scalar
truth tests and Boolean wrappers while respecting selected integer operations.

Qualified consumer: F3BD6DEA7805911404F0052A51FCD77F48610E781520D348F47C6F7E268E1AF8.
Qualified producer: BAFF2EF2264AE6E6B74C63CB426F62ED7BCD5AF429F7720C04EA9BD6677B7CE2.
The private graph freezes 647 shared inputs plus one new helper. No shared
compiler/consumer source, main, catalogue, dispatch, inventory or installed
image was modified. Both patches pass check/application against captured
preimages and application checks against current shared sources. Current
registry generation is identical before/after this packet. The generator
itself gained model-input output after this graph was frozen, so its new
empty model-requirement declarations were not written into this compiled
snapshot. Integration owns regeneration for its actual combined graph.

All 48 focused target/transport, contract, neighbor, compatibility, coordinate
and code-generation checks and five adoption checks pass. The baseline gap,
private consumer build, one-object producer build and inherited dependency
identities are pinned separately. Text/binary transport, live compiler,
jobs 1/4, explicit engine ownership, disabled semantics, suppression and
non-writing fix behavior are covered. Fourteen damaged/unavailable/stale
model controls refuse atomically. Seven affected source units and fixtures
lint at 0 errors, 0 warnings, 0 info. The six encoding fixtures lint with one
expected FBL004 on the unmarked UTF-8 spelling, and no other diagnostics.
Both source fixtures emit byte-identical C and structured/console diagnostics
before/after the coordinate-only compiler change on all three targets.
No unrelated broad suite, native Linux execution or installation was done.

WHILE-FLOAT-READY01.json pins the consumer graph, producer inputs, patches,
controllers, upstream references and receipts. Only private regenerable C,
ASM, object files and damaged-model copies are removed after all processes
finish. Healthy models and historical gap models remain. One private producer
and one consumer image are retained. Dedicated integration owns composition,
source/cache version handling, combined acceptance, promotion and inventory.
Every peer reservation and earlier READY packet remains preserved.

<!-- end of UPSTREAM-WHILE-FLOAT-HANDOFF.md -->
