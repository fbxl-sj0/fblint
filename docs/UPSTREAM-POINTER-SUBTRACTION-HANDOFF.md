<!--
Project: fb-linter semantic terminator searches
File: UPSTREAM-POINTER-SUBTRACTION-HANDOFF.md
Purpose: Hand off canonical pointer-subtraction recognition for integration.
Responsibilities: Exact scope, focused evidence, adoption and remaining limits.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Canonical pointer subtraction, 2026-11-07

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:\fblint\build\pointer-subtraction-work`. Parent is the sealed
`pointer-terminator-work/POINTER-TERMINATOR-READY01.json`, SHA256
`1C52138931637A5C9FE594432CCB9AE8F068512E0794395B4D8DD7407E861F16`.
The recursion continuation was already handed off for its compilation-unit
contract. This is a medium-rule implementation continuation.

The FBL-STR-027 pointer matcher accepted `add` and `sub`, but the actual
compiler facts name subtraction `subtract`. Repeated inputs such as
`memchr(source-offset, 0, strlen(source-offset))` consequently failed the
existing semantic identity proof. The one-file change consumes the actual
operation name. Types, operand order, selected symbols, original-expression
links and bounded work accounting retain their existing checks. No source
token matching, capacity estimate or compiler change is required.

The runtime-checked consumer is SHA256
`1058BB72C365B190D26CC344E9E958B284D312A0311AF5D7EAA661B2D8E3F53A`.
The reused producer is
`build/unused-procedures-work/compiler/fbc-procedure-contexts.exe`, SHA256
`C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The streamed build completed in 95.562 seconds with zero diagnostics or input
drift: 821 graph files and 879 actual includes. Nine existing regex archives
are pinned in place; no libraries or compiler trees were copied.

All 20 focused checks pass. Seven newly recognized narrow subtraction sites
and the existing addition site agree on Win64, Win32 and Linux text models
and a Linux stable-v1 binary model. Three wide subtraction sites agree on all
three target models. Coverage includes variable offsets, nested operations,
pointer views and an implicit ByRef source read. Different offsets, addition
versus subtraction, repeated user calls, effectful zero-multiplied offsets,
integer address round trips, nonzero searches and terminator-inclusive counts
remain quiet. The three parent runs each report only the one addition site.

Four damaged models each refuse atomically with zero findings, including the
unaffected addition site placed before the damaged subtraction. Missing
operation operands, offset symbol/expression types and subtraction ownership
are covered. Automatic export, jobs 2, no-semantics mode, line suppression
and an unchanged `--fix` run pass. Two adjacent parent fixtures retain their
exact findings. Safe native execution on initialized narrow and wide buffers
prints `POINTER_SUBTRACTION_NATIVE 1 1`: the terminator is excluded by the
selected length, and included when the count is increased by one.

`POINTER-SUBTRACTION-ADOPTION-LINT01.json` records installed strict lint and
byte-exact `git apply --check` plus patch replay. The only logical change is
`src/fb_linter_terminator_pointer_inputs.bi`; its include ancestors are private
byte-identical overlays. Apply
`pointer-subtraction-consumer-adoption.patch` after the exact sealed parent,
reconciling any shared preimage differences through dedicated integration.
`POINTER-SUBTRACTION-READY01.json` pins the final graph, tools and evidence.
Generated C and object files are removed before sealing; retain one consumer
and the small native checker, without executable or tree archives.

This delta does not perform algebraic normalization, infer aliases or buffer
capacity, prove across statements or offer an automatic rewrite. Remaining
whole-upstream scope stays open. Shared application, combined acceptance,
installation and inventory credit are zero. Dedicated integration owns those
actions; no unrelated broad suite was repeated.

<!-- end of UPSTREAM-POINTER-SUBTRACTION-HANDOFF.md -->
