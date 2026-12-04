<!-- Project: fb-linter native file transfers
File: UPSTREAM-BATCHED-FILE-WRITE-HANDOFF.md
Purpose: Transfer the qualified contiguous PUT policy to integration.
Responsibilities: Rule boundary, semantic contract, evidence and adoption.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Contiguous file-write loops

Private-ready proposed explicit analyzer `FBL-IO-028`, the FreeBASIC analogue of
Ruff [FURB122](https://docs.astral.sh/ruff/rules/for-loop-writes/).
Owner: medium lane, 01a11122-c112-7b00-9ebe-3a57f9e92562.
The dedicated integration task owns composition, combined acceptance and promotion.

The original Ruff 0.12.0 checker and MIT license are retained with hashes in
`build/batched-file-write-work/upstream/PIN01.json`. Ruff recognizes a sole file
write in a synchronous loop and recommends writelines. FreeBASIC has a counted
raw PUT operation for contiguous storage. PRINT/WRITE formatting and arrays of
managed strings have no equivalent bulk formatting contract in this packet.

## Native implementation

`fb_linter_batched_file_write.bi` joins selected runtime calls to original
file-transfer operands, exact local fixed array identities, declared extents,
affine original index trees and scalar FOR identities. Start, limit and selected
step are constant-only original trees. Forward unit steps must reach at least
two elements, every intermediate index must fit its type, the final counter
update must fit, the complete region must be in bounds and its byte count must
fit target size_t. Native data storage and element-byte arguments independently
agree with the selected original array. No source spelling establishes a fact.

The complete loop body must contain just the scalar PUT, with current-position
offset zero. Original assignment receipts exclude consumed/stored PUT results
even if optimization removes the store. Native and original address evidence
exclude escaped arrays and units, including erased pointer expressions and
BYDESC descriptor exposure. Selected data-pointer formals and compiler array
initialization are recognized precisely. Integer, floating and plain-record
storage qualify because PUT passes an address without assigning the elements.

Typed unit identity and the existing native unique-predecessor proof associate
the unchanged unit with a preceding binary OPEN request. OPEN success is not
inferred. Random access, input-only access, intervening unknown calls, changed
or closed units, explicit nonzero positions, reverse/strided loops, extra work,
runtime-sized storage and managed-string writes stay quiet. The message asks
the developer to preserve final counter state, failure handling and synchronization.
There is no automatic rewrite or added allocation.

Compiler-generated -exx bound checks are accepted only alongside the complete
region proof. The original operand tree still excludes user calls and effects.
The exact OPEN error island uses selected calls and canonical retry/next labels
for a local unit-association proof. Local error-control procedures stay quiet;
shared CFG opacity is preserved.
File-transfer occurrence rows are immutable so refresh cannot replace a
contradictory original input. Every module must supply the complete capability
closure before publication. Declared sources are digest-verified before proof
and again before publishing, including quiet results. Traversal, scratch and
site counts are bounded. All findings publish atomically at native physical
FOR sites, including macro operands and included headers.

## Exact private pair and qualification

Consumer: `66AE68C4CF5D58749989E38648EE6676CB379ADD5FFA9545A178C9E43E05FA51`.

Producer: `38715FE1837745B2DDB697337D4902B60FC1193B7855768F558E3F6A3974841B`. This reuses the namespace packet's qualified producer;
no new compiler fact or compiler source change was needed. Its source-cut
boundary remains the parent's boundary. These results do not qualify a fresh
compiler rebuilt against the currently changing shared C ABI inputs.

READY: `build/batched-file-write-work/BATCHED-FILE-WRITE-READY01.json`,
SHA-256 `279401981340A26644C759D4D0C4B5284E07C2326A1FBBC36BCC302D0BB68C0D`. The READY manifest pins source graphs, actual includes,
the native pair, original references, fixtures, models, scripts and receipts.

The final native matrix checks 45 independent cases together in one compiler
input, with exactly 15 findings at the written expected sites. This replaces
the stopped, unaccepted sequence of separate exports. Expectations were retained.
The final actual image also passed error-checking, decoded-source and header
origins, text/binary and target transport, automatic producer requests, workers,
measured cold/warm cache, nonwriting fix, ignore and source-freshness controls.
Damaged native contracts refuse with zero partial findings, including a late
gap in a real two-module export. Real runtime execution compares scalar and
counted PUT bytes, stream positions and the original final counter. Closest
parent namespace and neighboring contiguous-copy outputs match exactly.
Installed strict source review covers 70 authored/overlaid
BASIC files. See the individual pinned receipts for exact counts and summaries.

Earlier failed attempt receipts and the stopped export-controller record remain
historical; they are not final acceptance. One current consumer executable is
retained. No compiler tree, runtime library or full source tree was copied.

## Integration

`batched-file-write-consumer.patch` is an exact, replay-checked delta from the
sealed unused-namespace consumer. `BATCHED-FILE-WRITE-ADOPTION01.json` records
preimages and postimages. Compose its small hooks into the current common tree:
include after bulk-copy inputs; register IO-028; dispatch RunBatchedFileWriteChecks
as an explicit analyzer; retain original sources; add the file-transfer duplicate
guard; explain the rule; regenerate the five registry outputs from engine policy.
Preserve concurrent common-tree changes rather than replacing old parent main,
reader or catalog snapshots. No compiler patch is required.

Then build and qualify the actual combined source through the integration owner.
Shared acceptance, installation and upstream inventory credit remain pending.
This reservation is READY/released; no successor target is reserved here.

<!-- end of UPSTREAM-BATCHED-FILE-WRITE-HANDOFF.md -->
