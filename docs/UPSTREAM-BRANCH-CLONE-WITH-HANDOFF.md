# Branch clone WITH receivers: integration handoff

The accepted WITH miss in the immutable branch-body packet is closed privately
through existing FBL-BOOL-009 for clang-tidy bugprone-branch-clone and Clippy
if_same_then_else. Both official rows remain partial pending dedicated
integration acceptance. No inventory credit, installed update or global task
completion is claimed. The earlier branch-body READY packet remains unchanged.

Apply its branch-clone-adoption.patch first, then this packet's six-file
with-receiver-adoption.patch. The follow-up changes the body and native
comparers, schema duplicate policy and reader graph, and adds
fb_linter_branch_clone_with.bi plus fb_linter_semantic_with_receivers.bi.
It needs no further main, catalogue, dispatch or public-ID change.

The compiler observer captures the original expression ID immediately after
cExpression and the selected base/reference/scope after the parser completes
WITH lowering, before entering its body. It exports all ordered header locals
before body declarations can enter the scope. This includes promoted call,
aggregate, constructor and IIf results. WITH deliberately clears TEMP while
extending their lifetime. The consumer uses these explicit roles rather than
generated names, source spelling or a later TEMP guess. No AST or symbol
pointer escapes the observer callback. Native selected header operations,
ordered body operations and closing cleanup remain in each comparison key.
Locals, scope symbols and IIf labels acquire transactional correspondence;
source destinations and externally selected storage retain identity.

The schema27 full-model extension is with-receiver-inputs. Namespace properties
with-receiver-input-count:<module> and with-receiver-local-count:<module> close
independent totals. Owner properties with-receiver-input:<BLK> contain five
escaped TSV integers: original E, selected base S, pointer flag, lexical scope
S and local count. Dense with-receiver-local:<BLK>:<ordinal> properties identify
header locals. Independent H relationships witness the original expression and
each local. Both readers validate exact parsed WITH ownership, record types,
lexical ancestry, module boundaries, unique scopes, dense roles and witnesses.
Reduced exports advertise unavailable and emit no WITH family. Older full
models remain readable for unrelated rules; FBL-BOOL-009 requires the new fact.

Compiler source changes are three BAS files and one BI file, supplied in
compiler/with-receiver-inputs.patch against canonical captured preimages. The
producer build reproduces the accepted compiler baseline before rebuilding
three objects; no runtime is rebuilt. compiler/reference-reader.patch extends
the independent Python reader. Its native record ABI uses primitive22;
the product reader's stable record ABI uses primitive20.

compiler/with-receiver-after-ready.patch is the alternative delta after the
nine observer patches listed and pinned by WITH-RECEIVER-ADOPTION01.json. It
preserves their existing changes to semantic-model.bas. Apply either compiler
delta, not both. Those bounded overlap checks are source-application proof;
this packet does not claim a combined compiler build or installed acceptance.
Shared integration owns final composition, version/cache handling, combined
qualification and installation. The original checker references and licences
remain pinned in the prerequisite branch-body READY packet.

Qualified consumer: 3C521C961966C5AF53B7A02E2496D0B25E7A61A32623BBEBCEA2F3C8D55AB25B.
Qualified producer: 2C9B39AB0B9F2AEB89224275D2BA6A58D52F4C7848CA76AA1C9C499FDF75E01C.
Consumer delta: CD47A23E6674CAACEE74A4813D909CF09A53CE1491837F20BF4528284D00BCD5.
All 65 focused controls and 15 adoption checks pass. Nine new authored
sites match exactly on Win32, Win64 and Linux semantic targets: plain receiver,
pointer dereference, field, array/IIf index, returned aggregate, TYPE initializer,
constructor/destructor result, ByRef return and nested WITH. Changed direct
receivers and different call arguments remain quiet. The prior 17 core sites
and 13 legacy sites remain exact on Win64. Six observer-only code-generation
checks produce byte-identical C with the accepted compiler. Live compiler,
text/binary model, jobs1/4, engine ownership, disabled semantics, suppression,
non-writing fix, physical include and #LINE attribution controls pass.
Twelve damaged model variants are refused atomically by both readers. All
12 changed BASIC inputs pass installed strict source lint at0/0/0.

Explicit qualification limit: the existing independent reader rejects both
old and new reduced bindings/expressions models with Statement lacks
configuration. The reduced checks prove identical baseline behavior, unavailable
WITH coverage and native consumer refusal. They do not claim reduced-model
acceptance by that independent reader. Full native models are accepted and
all malformed WITH variants are rejected. No unrelated broad suite or native
Linux execution was repeated.

The READY manifest pins this private source graph, compiler overlay, reader,
controllers and evidence. WITH-RECEIVER-READER01.json supersedes the preparation
receipt's pre-correction pins. Regenerable C, ASM and compiler objects are
removed after terminal qualification; one compiler and one consumer remain.
No shared implementation/build inputs, installed images, peer reservations or
sealed READY packets were modified. The global migration remains open.

<!-- end of UPSTREAM-BRANCH-CLONE-WITH-HANDOFF.md -->
