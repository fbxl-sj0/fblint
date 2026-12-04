# needless_continue ELSE restructuring / FBL-CF-011

Private extension above PRINT-USING-READY01.json, SHA256
02FB74679F60DAD43220D16247BD01718CC06482C55CF6E153E7857E5A5D058D.
The dedicated integration task owns shared composition, current-source and
installed acceptance, and official upstream inventory credit.

Packet: `C:\fblint\build\continue-else-work`
READY: `CONTINUE-ELSE-READY01.json`
Consumer: `5DD1F47EC17615F7B4404BCA6DFB4A05CBE4FD79B430E13BD5FAE26058032633`
Producer: `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`

## Remaining behavior implemented

The inventory's Clippy `needless_continue` row explicitly left ELSE restructuring
open. Existing CF010/CF011 already handle alternatives after transfers and
terminal transfers. This extension detects an ELSE whose first executable
action continues the same enclosing loop while ordinary work follows the IF.
It advises grouping that work with the THEN arm while retaining original
scopes, labels and cleanup. It performs no source rewrite.

Accepted compiler arm scopes partition inline and multiline IFs. The observed
native graph supplies the unique structural prefix and actual CONTINUE label.
The label's source owner must match this exact loop's opening/closing statement;
CONTINUE targeting an outer loop is excluded. Source CONTINUE statements must
each have their emitted native transfer and complete scope-exit relation.
Existing terminal cases retain their original findings without a duplicate.

FOR, pre/post-tested DO, WHILE, nested loops, explicit scopes, inline arms,
compile-only declarations and unreachable statements after CONTINUE are covered.
Source labels in the ELSE, opaque prefix flow, intervening executable work,
conditional transfers, nested conditional regions and ELSEIF chains do not
establish this direct loop-body pattern. No condition inversion is generated.

## Cleanup contract

A compiler-inserted destructor call can carry the procedure's closing statement
as OWN. It must not be mistaken for a user call before CONTINUE or guessed from
a destructor-like name. The existing native cleanup identities establish that
the call belongs to this exact scope exit. No new compiler facts were needed.
The consumer checks native-lexical-cleanup capability and cleanup-node count
closure, then the cleanup insertion, exit identity, source procedure/statement
and selected label. Missing own contracts cause an operational refusal.

The compiler's payload layouts, emitted by tooling/semantic-blocks.bas, are:

| Property | Payload fields, in order |
| --- | --- |
| native-block-counts | procedure, scope, scope-exit and cleanup counts |
| native-block-provenance-counts | scope-origin and cleanup-node counts |
| native-exit-cleanup | scope-exit identity, one-based ordinal, variable symbol, lexical owner |
| native-cleanup-insertion | whether a native cleanup root was inserted |
| native-scope-exit | procedure, lexical owner, target label, scope depth, statement counter, logical line, source statement |
| native-scope-exit-end | final cleanup count for the exit |

These are decoded tab-separated K-property payloads. Module namespace ownership
and per-node native-exit-cleanup/native-scope-exit links keep identities separate.
Cleanup operations are retained in all advice. Moving following work into a THEN
scope can extend local lifetimes or change name binding, so scopes must be
preserved explicitly when applying the recommendation.

The pinned original [Clippy implementation](https://github.com/rust-lang/rust-clippy/blob/64329b08d6be3e6b5a56c0676a8b03243227adc3/clippy_lints/src/needless_continue.rs)
and its tests/licenses are under `upstream/UPSTREAM01.json`.

## Qualification and adoption

- 23 named direct cases on Win64, Win32 and Linux: 13 new findings per target,
  two original CF011 findings preserved byte-for-byte.
- Seven general refusal controls plus four cleanup-contract controls publish
  zero speculative findings. A broken CFG is independently refused by both
  providers, producing two operational errors; own missing contracts produce one.
- 20 workflows: fresh export, workers, suppression/ignore, stale source, five
  encodings, binary/gas64 models, macro and #Line 0 origins, opaque prefixes,
  source-only mode, no-rewrite fixing and shared-header deduplication.
- Listing/explanation pass. CF011 retains its existing lint-engine ownership,
  rule IDs, explicit selection and default membership.
- Managed-local semantic check passes; real native Windows execution confirms
  12 destructor calls and four following-work executions in the expected order.
- All 20 previous PRINT USING findings and the related CF010 finding remain
  byte-identical on their frozen models.
- Four logical linter edits, five physical overlays, graph844/includes902.
- Exact patch replay passes; strict lint checks 23 owned BASIC
  files, with zero errors and no new production advice. Inherited advisories
  remain recorded in the lint receipt.

Adoption: `CONTINUE-ELSE-ADOPTION-LINT01.json` and
`continue-else-consumer-adoption.patch`. This is incremental above the qualified
PRINT USING packet and reuses its link archives in place. No new native
dependency, compiler change, reader grammar change or installed change occurs.
Subject qualification is semantic Win64/Win32/Linux; physical execution here
is Windows only. This is not whole-corpus or installed-pair acceptance.

The rejected intermediate private build is retained in
`CONSUMER-REJECTED-DRIFT01.json`: its hash guard detected a cleanup input changed
during compilation. It is not qualified evidence. The final build and every
current receipt bind the exact image above; no shared build input was changed.

Reproduce with `prepare_consumer.py`, `build_consumer.py`,
`run_qualification.py`. Generated C/object/model files are retained compressed
under this packet and its one owned E scratch directory. No peer tree was removed.

Shared source applied: no. Installed: no. Shared/current acceptance: no.
Official inventory credit: zero. The full rule implementation goal remains active.
