# Inverted guarded subtraction: FBL-NUM-054

Medium implementation worker, 2026-10-16. Dedicated integration owns shared
adoption, combined and installed acceptance, promotion and inventory credit.
This packet changes no shared build input or installed tool.

The upstream is Clippy `inverted_saturating_sub`, pinned to revision
`3bab72760884584f001c58f05cfe63c27db5158b`. The unchanged checker, UI source,
expected diagnostics and fixed UI source are retained under
`build/inverted-subtraction-work`; `upstream-sources.json` records exact URLs
and SHA-256 identities. The checker recognizes an unsigned comparison selecting
smaller-minus-greater subtraction versus zero. Its separate normal-direction
`implicit_saturating_sub` policy is outside this reservation.

## Native predicate

The policy is an explicit-only warning in category `num`. It joins accepted
IF conditions and complete two-arm inventories to same-destination assignments,
value RETURN statements or function-result assignments. A sole explicit SCOPE
wrapper can contain the selected statement. An intervening statement, different
destination, different result-write style, ELSEIF chain or unknown body prevents
this proof. Original IIF input tuples supply the equivalent expression form.

The comparison and subtraction must be compiler-selected builtins. Their
selected operand keys must agree in type, conversion, operation and canonical
binding identity, in the inverted order. Greater/less and inclusive variants,
including subtraction in the ELSE arm, retain their direction. Equal keys are
excluded. The alternative must be a compiler-known pure numeric zero. No source
text matching, identifier-name inference or assumed function purity is used.
Calls, overloads, unknown storage and unsupported native forms remain unknown.

Actual selected arithmetic and destination types determine whether this is
unsigned wrap. Native unsigned subtraction qualifies directly. FreeBASIC can
promote smaller unsigned operands to a wider signed INTEGER. Such subtraction
qualifies only when both original operands are unsigned integers narrower than
the signed arithmetic and the selected destination is unsigned. That width
relation proves the signed intermediate contains every possible difference.
A result that remains signed is quiet. Floating arithmetic, ambiguous domains
and explicit transformations do not become guessed underflow proof.

An assignment/result observation can clone an IIF expression. Its accepted
predecessor relation, identical compiler cache symbol, class and type connect
the destination back to the original IIF tuple; general provenance is never
used as a value-equality rule. A recognized original IIF cache whose result
clone loses that provenance refuses the root atomically. The SDK and B73 runtime controls independently
confirm selected-arm IIF evaluation, signed promotion, narrowing conversion,
64-bit unsigned wrap and the correct-direction comparison control. B73 compiles
its own checked main object; the SDK links it with the installed standalone
runtime layout. This avoids changing the producer installation, whose configured
lib/freebasic layout differs from the SDK layout.

## Instrumented storage reads

Array and pointer instrumentation must not turn stable source reads into opaque
calls. The third module verifies BOUNDCHK/PTRCHK ownership, selected runtime
procedure identity, runtime status, exact alias, result type, every formal
mode/type, complete argument chain and literal diagnostic line/file arguments.
An accepted compiler check returns its left checked value on successful
execution, so its error-reporting call does not redefine that value key.
Ordinary calls receive no exemption. Compiler sequence result edges remain in
the storage key, and all source index values, array bindings, conversions,
offsets and descriptor reads remain subject to the normal pure-key checks.

The supported contracts are `fb_ArrayBoundChkEx`, `fb_ArraySngBoundChkEx`,
`fb_ArrayDimensionChk` and `fb_NullPtrChk`. Three unchanged compiler references
are retained as text and pinned by `checking-contract-sources.json`. The small
contract validator is adapted from the frozen CASE packet, with independent
names and private scratch. No compiler, reader or RTL source was modified.

## Owned files and adoption

Product modules:

* `build/inverted-subtraction-work/fb_linter_inverted_subtraction.bi`
* `build/inverted-subtraction-work/fb_linter_inverted_sub_inputs.bi`
* `build/inverted-subtraction-work/fb_linter_inverted_sub_check_inputs.bi`

`build_inverted_sub_candidate.py` records exact private hooks and consumed build
input hashes. Include the consumer after the existing numeric, expression,
storage and site helpers; dispatch `RunInvertedSubtractionChecks` through the
context-rule wrapper. Register and describe `FBL-NUM-054`. Retain semantic
contracts and numeric arithmetic/type inputs when explicitly selected. The
private constants copy adds the required `SemanticArithmeticRulesEnabled` hook.
Generated main, catalogue, semantic dispatcher, contracts and constants copies
are harness material, as is the stable object-initialization dependency
snapshot. Adopt the three modules and explicit hooks into the current combined
source; do not overwrite newer integration inputs with these snapshots.

Canonical B73 already supplies the required facts, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
Scratch preflight uses a 256-MiB ceiling, work is limited to 64 million units,
keys to 64 KiB and findings to 100,000. Recursive walks have explicit depth
limits. Formal passing-mode and macro-reference capabilities are required explicitly.
Every root stages findings, verifies fresh physical source bytes and
publishes only after its checks complete. Expanded macro guards stay quiet;
a physical comparison with macro operands retains its written operator site.
There is no automatic rewrite.

## Focused acceptance

`INVERTED-SUB-READY01.json` is the final packet receipt when Ready is true.
It pins the fixed private image, three product modules, five controllers,
three fixtures, original Rust sources, compiler references, three retained
real model/diagnostic pairs, producer/SDK and helper identities. Development
receipts and inspect probes are not final acceptance evidence.

Final controllers are `INVERTED-SUB-NATIVE05.json` (11 controls),
`INVERTED-SUB-CONTRACTS04.json` (24) and `INVERTED-SUB-EDGES03.json` (10).
The READY controller adds three retained-model acceptances and strict source
lint, for 49 focused controls. The private image SHA-256 is
`731674282F3E1ED41CCCE260F5816C54A7219EA427CC789FDA7F7C3B96022497`.
Controls
cover six main and eleven boundary sites, signed/unsigned destinations, byte
promotion, selected casts, compound pure operands, fields, arrays, explicit
scopes, grouped guards, result writes, changing reads, different destinations,
calls, equal operands, nonzero alternatives and generated guards. Target and
transport controls cover Win32/Win64/Linux, text/binary, jobs1/4, automatic live
generation, included ownership, physical remaps and macro operands. Fix mode,
source suppression and disabled semantics have focused controls. Damaged
capabilities, branch/result inventories, selected numeric types and checking
contracts must fail without partial findings. Strict source lint covers only
the six authored FreeBASIC files.

No whole-linter, whole-compiler or installed-pair qualification is claimed.
The accepted product files stay frozen for the dedicated integration task.

<!-- end of UPSTREAM-INVERTED-SUB-HANDOFF.md -->
