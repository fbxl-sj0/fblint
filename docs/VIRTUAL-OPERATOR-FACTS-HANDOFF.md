# Virtual selected-operation compiler facts

Integration owner, 2026-10-15. The compiler source correction is implemented and
focused-qualified. No upstream rule is reserved or counted closed. The installed
pair remains `.232` with producer `17C0FE...`.

The installed producer misclassifies virtual `LET` and `+=` assignment selections
as built-in operations with target zero. Its lowered CALL already records the
statically selected source operator through `call.semantic_target`; `node.sym`
instead identifies a generated dispatch variable. The common operation exporter
now selects `semantic_target` when present, falls back to `node.sym`, and checks
that the selected symbol is a procedure and operator. Dispatch and generated
program code are unchanged. This source identity does not predict which runtime
override executes.

Private compiler: `bin/fbc-audit-integration.exe`, SHA-256
`2DC74FE2C451067FE213AD9E09AABF24F30A382D3AA56CD8DEAC7DADFDB35D69`.
It reuses the existing incremental compiler object directory and fixed image
slot. The build exits zero with zero source drift. No source tree was copied.

Evidence in `VIRTUAL-OPERATOR-FACTS-QUALIFICATION01.json`:

- The new regression fails against the installed producer at the incorrect
  built-in selection, proving the original defect.
- The corrected virtual test passes on GCC, Clang and LLVM: six virtual
  assignments and a direct fallback per backend; macros, physical remapping,
  same-line statements, binary/text fact parity and full/off/compact emission
  parity are checked independently.
- A clean five-method GCC assignment suite passes, including existing direct
  selections, all assignment forms, malformed groups and cross-module rejection.
- Four installed-linter controls independently read native models. Old producer
  text and binary models make FBL-ASSIGN-005 report both an effectful virtual
  self-assignment at 25:5 and a genuine scalar self-copy at 26:5. Fixed-producer
  models report only 26:5. All four models are accepted with zero operational
  errors. No source program is linked or run.
- The changed compiler module passes installed static lint without warnings.

The initial mixed contract run preserves a test expectation error: assignment
inputs normalize the compound code to `add`, while O uses `add-assign`. This
fixture has four physical O observations; its two macro assignments have no
separate O range but retain complete assignment tickets and virtual CALL/static
target relations. The corrected test checks those distinct contracts. The old
failed logs remain historical; CONTRACT02 and VIRTUAL02 are passing receipts.

The working compiler source has two later peer changes relative to this private
image: the node ceiling rose from 1310720 to 1572864 and the detail ceiling from
20971520 to 25165824. Reversing exactly those constants reproduces the compiled
source hash; the corrected helper is unchanged. Its normalized function SHA-256
is `A0BE04AC03A5FCCD0E3FBE7033F08F99AC0D7CBE615F44B75EB386312F1E7E90`.
Other preexisting binary, volatile-input and limit changes are preserved.

Promotion still needs coherent producer/reader capacity acceptance. The existing
nodecap2 root trace failed at exactly 1310720 nodes, with zero accepted models,
one unavailable model and one operational error. This private image has the same
ceiling, so repeating that giant export for this fact would add no useful proof.
The peer capacity investigation is using the later limits. Carry the already
applied helper into that next combined compiler snapshot, retain the focused
fact/consumer checks, then qualify and promote the coherent pair at a safe process
boundary. Do not install this private compiler from the focused receipt alone.

This repairs an existing self-assignment false positive and supplies a fact
needed by future recursion consumers. It does not implement `misc-no-recursion`,
resolve arbitrary procedure pointers, add construction facts, or prove cross-row
CALL/assignment equivalence for a future consumer. Those consumers still need
their own complete ownership, target and occurrence validation.

Inventory remains 359 mapped and 616 open. No whole-audit completion is claimed.

<!-- end of VIRTUAL-OPERATOR-FACTS-HANDOFF.md -->
