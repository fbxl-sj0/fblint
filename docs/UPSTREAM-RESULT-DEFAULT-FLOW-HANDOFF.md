<!--
Project: fb-linter function result policy
File: UPSTREAM-RESULT-DEFAULT-FLOW-HANDOFF.md
Purpose: Hand off the FBL-RET-005 initial-default semantic proof.
Responsibilities: Exact implementation, focused evidence and integration limits.
This file intentionally does NOT install tools or award original inventory credit.
-->

# Result default flow, 2026-11-07

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private packet:
`C:\fblint\build\result-default-flow-work`. Parent self-recursion READY:
`F13BDD6D570A70889BD6FB48F1F44203A26FFDB340A38F750970DAE013B7482C`.

FBL-RET-005 already counted accepted result assignments and Return inputs, but
its initial-default exemption guessed execution from parser row order and the
absence of an earlier IF/SELECT. It incorrectly exempted assignments bypassed
by Goto or repeated inside a loop, and warned on defaults that always execute
after an unrelated branch or on the normal paths after an End guard.

The rule now uses the accepted source-body graph. For a single result write,
the last native root belonging to its accepted statement is the completion
checkpoint. It must be reachable, outside a native graph cycle, and dominate
every reachable normal exit. Program termination is excluded from normal exits.
An opaque graph or unavailable checkpoint is undecided and produces no
speculative single-default finding. Parser order and branch-kind shortcuts,
the private conditional-statement scanner and their cached fields are removed.
The mixed-style policy and the one-default limit remain unchanged.

The existing immutable graph is reused. No second global graph projection or
writable global cache is introduced. In particular, embedded conditional
expressions remain opaque to this query; it does not impose a new evaluation
proof on unrelated module expressions. Original result input ownership, parsed
private bodies, fresh source bytes, bounded work and atomic publication remain
in force. No compiler, graph API, reader grammar, catalogue or default change.

Consumer SHA256: `8F80A2BE5428B0B8425DB4B9D6888F4BA2A1601C5C44C945E991AB90246313C3`.
Reused producer: `unused-procedures-work/compiler/fbc-procedure-contexts.exe`,
SHA256 `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
Final runtime-checked streamed build: 100.573 seconds, 824 graph inputs,
882 actual includes, zero diagnostics and zero input drift. Nine existing regex
archives are pinned and reverified in place without copies.

All 35 focused checks pass:

- Eight direct target/backend/transport checks cover Win64, Win32 and Linux
  text, Linux stable-v1 binary, Clang, LLVM, GAS64 and GAS. Each reports six
  intended sites. Relative to the parent, three legitimate findings remain,
  three omissions are detected and three false positives are removed. The
  parent reports lines 16,28,32,37,54,67; the successor reports 10,21,28,32,37,77.
- Three scope checks preserve namespace, method, overload, record, ByRef,
  macro and unused private behavior across Win64, Win32 and Linux. Two marked
  method/overload mixed-style sites report; valid defaults remain quiet.
- Nine controls include eight atomic refusals for missing required capabilities,
  control edges/blocks, phases or result operations. Removing optional EV rows
  leaves the same six findings, demonstrating this proof's independence from
  expression-evaluation receipts.
- Fourteen workflow/native/neighbor checks cover automatic export, jobs2,
  ignore, no-semantics, unchanged fixes, suppression, two roots with a shared
  header at jobs1/2, ordinary default CLI use, stale source and exact preserved
  RET001/002/006 findings. Safe native execution observes
  `RESULT_DEFAULT_FLOW_NATIVE 0 7 0 7` on both normally executed default idioms.
- One adoption check applies and replays the patch byte-exactly. Strict installed
  lint covers 12 BASIC files with zero errors and four inherited advisories,
  identical to matching parent preimages.

`result-default-flow-consumer-adoption.patch` changes three logical files:
`src/fb_linter_result_rules.bi`, `src/fb_linter_result_paths.bi` and
`src/fb_linter.bas`. Generated backend text and objects are removed during
sealing. There is one current consumer and a small native checker, with no
executable or source-tree archives.

This is a structural proof over possible native graph paths. It adds no scalar
range refinement, general indirect-call reasoning, expression-purity proof or
source rewrite. Opaque evaluation and new legacy dialect qualification remain
outside this packet. No whole-upstream-inspection equivalence is claimed.
Shared application, combined/current-source acceptance, installation and
original-row credit are zero. Dedicated integration owns those actions; the
complete rule campaign remains active. The recursion packet and all peer
reservations remain intact.

<!-- end of UPSTREAM-RESULT-DEFAULT-FLOW-HANDOFF.md -->
