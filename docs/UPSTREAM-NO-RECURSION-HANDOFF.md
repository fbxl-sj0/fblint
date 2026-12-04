# No-recursion handoff

Packet state: qualified private producer and consumer, ready for dedicated
integration.

Upstream rule: `clang-tidy misc-no-recursion`.

FreeBASIC rule: proposed explicit-only analyzer `FBL-CF-013`, category
`control-flow`.

## Scope and policy

The rule builds one project procedure graph from all selected compile roots and
reports every source definition in a strongly connected component. A direct
self-call is cyclic. Mutual and longer recursion are cyclic when every member
can reach every other member. Each reported component carries one deterministic
example chain.

The graph includes these compiler-proven FreeBASIC edges:

- explicit direct calls and compiler-selected static targets for virtual calls;
- source macro call applications at their physical invocation sites;
- scalar and array `New` and `Delete` applications, including applications
  erased from the lowered tree;
- default-argument and field-initializer expressions replayed only at proven
  runtime use sites;
- compiler-selected named, temporary and `Redim` constructions;
- overloaded assignment, index, binary and copy-construction applications.

Procedure-value references such as `@Procedure` and `ProcPtr` are not calls.
Indirect procedure-pointer targets remain excluded because the current model
does not prove the runtime target set. Implicit destructor calls also remain
excluded until their complete source occurrence and selected-target relation is
available. The rule never guesses either edge. No automatic rewrite is offered.

The implementation uses iterative graph traversal rather than the process
stack. Nodes and edges are sorted before SCC discovery, duplicate edges are
coalesced, work and graph sizes are bounded, and malformed or incomplete facts
fail atomically without partial findings. Source digests and sizes are checked
when a root is staged and again immediately before publication.

## Project identity contract

Per-root semantic IDs are intentionally not compared across compiler runs.
FBCLNK schema 3 adds the local semantic procedure ID and an explicit
`external` or `module-local` linkage domain to each procedure observation. The
consumer joins external declarations and definitions only by the compiler's
exact observed object symbol. Module-local and unobserved identities remain
root-local. Names are never used as a cross-root fallback.

FBL-CF-013 requests object-only compiler emission. That preserves the exact
native symbol observations while allowing one root to declare a definition
provided by another root. Requiring each root to link as a standalone program
would reject ordinary multi-root projects before the project graph could be
formed.

Unresolved external declarations are omitted from the final graph. A caller
without a source definition, an empty identity, inconsistent source revision or
two source definitions for the same external identity is an operational error.
Semantic prefetch and result caching are disabled for this explicit project
rule so independently scanned roots cannot silently reuse an incomplete
single-root result.

## Upstream reference

`build/no-recursion-work/UPSTREAM-LLVM.json`, SHA-256
`D8E43E904381F71D132EB910878C8C05E60C967D524E8EE57AB00533250D98A2`,
pins LLVM commit `e6c542019c0dc0c9a1a390c9064a3db2f0ea2ee5`, the official
checker implementation and header, and the focused upstream test. The three
remote files total 16,280 bytes and their individual SHA-256 values are pinned.
They were read for qualification but were not retained as duplicate local
copies.

The adaptation retains the upstream call-graph SCC policy, reports each member
of a recursive component and supplies an example cycle. It strengthens the
upstream arbitrary witness selection by making node, edge, component and
witness order deterministic. FreeBASIC-specific implicit operations and
multi-root linkage are added only where the compiler proves their identity and
source application.

## Qualified behavior

`build/no-recursion-work/NO-RECURSION-CURRENT-QUALIFICATION01.json`,
SHA-256
`703E4CA12CDB5B6C940DE39B408106E64044826C1248EDD405374D236521A262`,
records a focused PASS for nine accepted edge families, jobs 1 and 4 parity,
installed-reader compatibility, sixteen independent damaged semantic controls,
the explicit no-semantic control and the rule explanation.

The accepted cases cover direct self-recursion, mutual recursion, recursive
functions, static virtual calls, all four `New` and `Delete` forms, default and
field replay, erased memory applications, named/temporary/`Redim`
construction, source macros, assignment/index/binary operators and copy
construction. The repaired damage bundles all include valid schema-3 linkage
companions, so their atomic failures exercise the intended missing, duplicate,
reordered, invalid-owner, invalid-source, invalid-context and lowered-target
semantic invariants rather than an earlier missing-file guard.

`build/no-recursion-work/NO-RECURSION-CROSS-ROOT-QUALIFICATION01.json`,
SHA-256
`82699B40E41D406F517FDC8AF8391D595C2BCCB062EBD34ED87DC1E8515B32D0`,
records four live private-compiler cases:

- two separately compiled roots form `CROSSLEFT -> CROSSRIGHT -> CROSSLEFT`;
- jobs 1 and 4 report the same two definitions and the same witness;
- a one-way cross-root edge reports nothing;
- duplicate external definitions exit 2 with one operational error and no
  partial warnings.

Both cycle roots report accepted schema-27 models. The qualifier pins private
compiler SHA-256
`9B96C731C9018487B53FF9C1D82D62CA255DAFFF0AF047C61D0EB094591C5F97`
and records zero shared-source drift.

`build/no-recursion-work/NO-RECURSION-SOURCE-LINT01.json`, SHA-256
`6FE4D28526569BE8984BDCBEE7846D777605E004021C5AC3AA2EAA4650E6B652`,
records installed strict no-semantic lint for all 22 authored FreeBASIC modules
and fixtures: zero errors, zero warnings and zero informational findings.

The qualified multithreaded candidate is
`build/no-recursion-work/fb_linter_no_recursion_candidate.exe`, SHA-256
`0A92907B37D234B729198CB15CFD217D36AFA2055DA694EF9C9B45308CA6D057`.
Its guarded build receipt is
`NO-RECURSION-CANDIDATE-BUILD01.json`, SHA-256
`77FF0D64FD46FF89EF68D56F62D410DBACDE71595CF0FDDFEDD4452470158FF2`.
The build pins every shared source input before and after and records no drift.

## Compiler prerequisite

`build/no-recursion-work/fbclnk-schema3-fbc.patch`, SHA-256
`3A0E82F13BA39C99BAE0B990461BDA8ADF652F5CD4AF98B11AA637914EB4B0C7`,
updates six compiler/test files. Schema 1 and 2 output remains unchanged.
Schema 3 publishes exact semantic IDs and linkage domains and retains
constructors, destructors and operators whose ordinary identifier is absent by
using the compiler's full procedure spelling.

The private compiler is
`build/no-recursion-work/fbc-schema3-private.exe`, SHA-256
`9B96C731C9018487B53FF9C1D82D62CA255DAFFF0AF047C61D0EB094591C5F97`.
`NO-RECURSION-SCHEMA3-COMPILER-BUILD01.json`, SHA-256
`09BC6A55708B26C95050A1EE5B5966BA8D3ECE9A5336B21CB45A10DEA923262D`,
pins the isolated compiler object inventory, three rebuilt staged translation
units, final executable and unchanged shared compiler inputs.

The Python/native FBCLNK reader matrix passes 11 cases through both readers,
22 checks total. It covers schema 1 and 2 compatibility, schema 3 acceptance,
semantic identity, linkage domain, duplicates, invalid domains, missing fields
and count/footer damage. Both prerequisite patches pass `git apply --check`.

## Adoption inputs

The complete consumer patch is
`build/no-recursion-work/no-recursion-fblint.patch`, SHA-256
`BCC4F59A3B4117324409139641D6DE2ABAEC73851CB65481CAAF670B2D33E411`.
It contains the schema-3 reader update, seven new focused recursion modules and
the bounded main/catalog/dispatch/semantic integration. It changes 15 files,
with 2,858 insertions and 16 deletions, and passes `git apply --check` against
the pinned current shared preimage.

`NO-RECURSION-ADOPTION01.json`, SHA-256
`4BC9736F735C255152ADD9221022982AEE42778DD3D16216CDC628FB3CB28319`,
pins every updated preimage and every staged result. The separate
`fbclnk-schema3-fblint.patch` is only a standalone prerequisite view; its
reader change is already present in `no-recursion-fblint.patch` and must not be
applied twice.

The installed linter remained unchanged during final focused qualification at
SHA-256
`74E637F1A256908CACC3621FA641F1797C911E4B56F8F6EA1B9EA516A78A7172`.
No shared implementation source, compiler binary, installed linter or official
inventory was modified by this worker. No unrelated broad suite was run.

## Integration sequence

1. Confirm that no newer FBL-CF-013 packet exists and verify the pinned
   preimages in both patch receipts.
2. Apply or merge `fbclnk-schema3-fbc.patch` in the compiler tree and rebuild
   the combined production compiler.
3. Apply or merge `no-recursion-fblint.patch` once, preserving integration's
   current combined counts, ruleset identity and peer changes.
4. Build the combined multithreaded linter against the promoted schema-3
   compiler.
5. Re-run the schema reader matrix, the nine-family qualifier and the four
   live cross-root cases against the combined images.
6. Run the integration task's combined qualification once, then update the
   official upstream inventory and release metadata.

Dedicated integration owns patch application, combined build and acceptance,
installation, official inventory credit and release qualification. This packet
does not claim any of those actions.

<!-- end of UPSTREAM-NO-RECURSION-HANDOFF.md -->
