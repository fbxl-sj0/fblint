# Default-argument evidence for the separate compiler task

FBC is not edited or rebuilt by this linter batch. All evidence uses the fixed
E: producer SHA256
`83166DEAB34BAB87AE9538ADA337FAE61B1C652BED53ECD355675EF5C6D30160`.
The current compiler source tree is being edited independently and is not
qualified by these fixed-image results.

`tools/default-arguments-probe.bas` demonstrates three independent facts:

1. G optional flags describe the merged callable contract. A default written
   only on a body can be discarded when an earlier required prototype exists.
2. H default-initializer relationships preserve that original body parameter,
   so a written-default restriction must use original ownership, not just G.
3. K node default-argument and CAP argument-default-origin retain actual
   omitted arguments independently of their lowered value and passing mode.
   An explicit value equal to the default remains non-defaulted.

The linter's new declaration rule uses the existing original relationships;
no sidecar extension is required for that implementation. BYDESC `= Any` does
not make the descriptor optional. Trying to omit it is rejected natively.

For the separate, still unfinished call policy, ordinary Sub call nodes in
this probe lack H source-expression links and a directly owned physical call
site. NP associates the node with a procedure phase, not a particular written
call. B reference records cannot safely be zipped to AST calls by order, because
references also include procedure addresses, nested calls and lowered helpers.

A useful additive extension would retain the parser-observed call origin on
the call node itself, including statement-form calls, explicit empty positions,
implicit constructor calls and normal macro ancestry. That origin should be
preserved through cloning without marking generated runtime helpers as authored
calls. Existing default-argument flags must stay independent of source location
quality. Do not infer omission by comparing the argument's value with a default.

Previous suffix, statement-layout and wholly generated unary gaps remain open
for the fixed producer used here. This handoff does not infer the status of
parallel compiler work or claim that those issues have been fixed.

<!-- end of COMPILER-HANDOFF-090.md -->
