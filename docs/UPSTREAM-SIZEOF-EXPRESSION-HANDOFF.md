# SizeOf expression semantic completion: integration handoff

Existing lint FBL428 implements the applicable default policy of clang-tidy
bugprone-sizeof-expression and its cert-arr39-c pointer-scaling alias. This
private packet is ready for dedicated integration. Official inventory credit,
combined acceptance and installation remain integration-owned. The global
rule migration stays open.

Original LLVM checker, header, tests, documentation and license are pinned at
`adfd81be40d889d9bf44c0bcaea61b52fc52cbd3` in upstream-sources.json. The checker source sets the
suspicious comparison threshold to 0x80000 (524288), which this policy follows.
Optional integer-returning-call advice stays disabled as in the upstream default.
The native preexisting pointer-variable advice is retained.

Original compiler operands identify integer literal/unary/binary constant
queries, nested queries through the original bounded cast/unary/binary tree,
size multiplication, invalid ratios, suspicious comparisons and array size
queries used in loop predicates. Calls, named constants and explicit integer
casts retain their distinct source identities. Direct zero and the nested
SizeOf(SizeOf(0)) size-type idiom stay quiet. Pointer queries include selected
record-pointer expressions; explicit dereferences and literal-zero subscripts
retain their intentional boundaries. Nonzero pointer and array indexes remain
eligible. Written casts and compiler-selected overloads are not stripped away.

Size ratios distinguish nonmultiples, same canonical types, pointer/pointee
storage and pointer/pointer storage. FreeBASIC SizeOf(array) returns one
element's bytes, so a C-style SizeOf(array)/SizeOf(element) count receives
native advice. One actual Win64 execution prints 8, 8, 4 for Integer bytes,
array SizeOf and the element count, and exits zero. Loop checks preserve
negated, cast, call-argument, post-test and native FOR-limit predicate ancestry
using original compiler call arguments, without interpreting the callee body.
Missing required ancestry refuses atomically.

Pointer arithmetic covers direct, multiplied, divided, commuted and compound
size offsets. Pointees of one byte are excluded. Pointer differences already
measure elements, so an additional matching SizeOf scale is reviewed. Native
OffsetOf is an RTL macro rather than a parser query: the selected MD/MI/MR
definition, integer result and compiler-owned T provenance identify its
generated outer cast. Both OFFSETOF and QB's __OFFSETOF are included. User
redefinitions with the same name and even the same replacement body stay quiet;
nested wrapper macros retain the builtin binding. A written outer integer cast
remains an intentional boundary. FreeBASIC has no corresponding comma-expression,
public alignof or pointer-to-array type syntax. This policy does not guess custom
macros or functions from names. No automatic rewrite is offered.

All facts were already available. No compiler, runtime, schema or independent
reader implementation change was required, and no compiler or runtime library
was rebuilt. Full capabilities and parsed-expression receipts are required.
Both readers preserve valid idempotent receipts and reject conflicting or
incomplete query groups. The early RunSizeQueryChecks wrapper retains its
explicit FBL428 gate and forwards to the late included semantic policy, keeping
existing dispatch and engine ownership unchanged.

Qualified identities:

- Consumer BUILD01: `208A9492EA0A311673FF5E5F0F869DC866F286F284CF599C02F30BB77431231F`.
- Reused producer: `A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`.
- Consumer adoption: `3748D22ED4A7744299C209D461C39AFF7D78BFB18A2C3642AE2E568EBE981932`.

Apply sizeof-expression-adoption.patch to the captured/current consumer graph.
Three bounded adoption checks pass. The patch touches only main's include and
explanation, the existing narrow wrapper, the new policy module and its RULES
row. Dedicated integration combines adjacent late-include hunks with prior READY
packets and owns build/install acceptance. No installed-pair claim is made here.

Documentation integration note: RULES.md's third column is Safe fix. It remains
blank here. Earlier medium-worker adoption rows used selected/default lint
labels in that column; normalize those labels to blank when adopting those
nonrewriting policies. Their sealed packets were not modified.

All 67 focused controls pass. Seventeen native cases verify 30 main sites,
13 type/index sites, four builtin OffsetOf sites, six nested-loop sites and
three QB OffsetOf sites across Win64/Win32/Linux, plus GAS64 and binary packets.
Both readers' query-group mutations, missing capabilities/value, stale source
and reduced models prove atomic refusal. Four additional dialect controls cover
fb, fblite, deprecated and QB's explicit __Ptr/__SizeOf extensions. Public checks
cover explanation, no-semantic mode, lint/analyzer ownership, non-writing fix,
includes/suppression, physical #LINE, macro/continuation/colon, BOM and actual
two-root jobs1/4 behavior. Existing FBL-MEM-003 and FBL-STR-030 findings are
unchanged. Nine affected BASIC files and four generated dialect files pass
installed strict source lint at 0 errors, 0 warnings and 0 info. Registry remains
359 providers and 807 public IDs with unchanged engine ownership. No unrelated
broad suite or target runtime qualification was repeated.

SIZEOF-EXPRESSION-READY01.json pins the final receipts and bounded artifact
manifest. One private consumer is retained and the existing producer is reused.
Owned regenerable C/ASM outputs are removed only after terminal qualification.
Shared source, installed images, peer reservations and prior READY packets were
not modified by this packet.

<!-- end of UPSTREAM-SIZEOF-EXPRESSION-HANDOFF.md -->
