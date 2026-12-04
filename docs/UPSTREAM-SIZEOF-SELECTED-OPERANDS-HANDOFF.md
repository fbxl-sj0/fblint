# Selected SizeOf operand semantics: integration handoff

This private FBL428 follow-up completes the demonstrated selected-operand gap
in clang-tidy bugprone-sizeof-expression and its cert-arr39-c alias. It depends
on the sealed sizeof-expression-completion-work consumer packet. Preserve that
packet. Official inventory credit, combined source acceptance and installation
remain dedicated integration-owned; the global migration remains open.

SIZEOF-SELECTED-GAP01.json deliberately records the failing baseline: three
accepted-model misses when a record is implicitly converted to an integer
factor or dividend in a scaled pointer offset. The new consumer reports all
three exact sites. Additional fixtures cover selected pointer conversion in a
pointer difference, enum and 128-bit factors, explicit cast boundaries,
overloaded operators and nested SizeOf. The two fixtures have eight exact sites.

The compiler snapshots the accepted left/right dtype and subtype after builtin
selection and before pointer scaling, constant folding or wide helper lowering.
UDT coercion preserves the original semantic operand handle. Original E/EX
source identities remain intact. The accepted-builtin-operand-types capability
and dense per-module observations carry five integer fields: expression identity,
left dtype/subtype and right dtype/subtype. ACCEPTED-BUILTIN-OPERANDS.md documents
ownership, bounds, ABI handling and closure. No AST pointer is retained.

The native and independent Python readers validate exact subject, module,
ordinal, count, type/subtype domains and closure. Missing or damaged required
facts refuse FBL428 atomically. A valid older model remains usable by unrelated
rules; selecting FBL428 requires the new capability. Explicit source casts and
selected overload boundaries keep their original policy meaning.

Qualified identities:

- Consumer: `7CB6061C1766070F52986D37602E8672C554D5AE5E886F070C54623CEF0F510A`.
- Producer: `2BFB03EED0D17D7F0E3B8923EE63989DB61C3CCAB5328E8EFC8DB271027A9987`.
- Consumer patch: `2B507A64BD976DB46DA41DCFF71F09E956D4860217307938174D5F5057D83377`.
- Compiler patch: `3F25657A842C3B554624AC7BD9ECEB05845DBF7294B5A15CC7D607B086B4C0B0`.
- Independent reader patch: `4539AB437A5EE3B04056AD86B15393BF085057066842E15FEED13C933BF6614D`.

Apply the base size-expression consumer packet first, then
sizeof-selected-adoption.patch. The compiler patch applies to the captured
canonical baseline. Alternatively accepted-builtin-after-ready.patch composes
after the ordered prior READY observers listed in prepare_adoption.py. Choose
one compiler patch. Its UDT source-handle propagation is identical to the
allocation-input packet and must be applied once. Both observation families
remain independent. All 15 bounded adoption checks pass; no combined compiler
build is claimed here. Main, catalogue and dispatch retain the base packet's
359 providers, 807 public IDs and engine ownership.

All 70 focused controls pass: 13 native cases, 31 capability/closure/model
controls, two independent-reader checks, six producer parity cases, 12 public
protocol cases, three old/new-model compatibility cases, and the producer build,
consumer build and strict lint gates. Win64/Win32/Linux source generation retains
byte-identical C and diagnostics versus the baseline in all six parity cases.
The accepted 189-object compiler graph was reproduced after PE metadata
normalization; only three BAS objects were rebuilt with one BI contract change.
No runtime library rebuild was required. Ten affected BASIC files lint at
0 errors, 0 warnings and 0 info. No target runtime or broad-suite claim is made.

SIZEOF-SELECTED-READY01.json pins passing receipts and the bounded artifact
manifest. The intentional baseline failure is evidence, not a passing receipt.
One private consumer and producer are retained; regenerable owned root C/ASM
outputs are removed after terminal qualification. Shared implementation inputs,
installed images, peer reservations and earlier sealed packets were preserved.

<!-- end of UPSTREAM-SIZEOF-SELECTED-OPERANDS-HANDOFF.md -->
