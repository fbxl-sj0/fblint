<!--
Project: fb-linter upstream rule audit
File: UPSTREAM-STRUCT-PACK-ALIGN-HANDOFF.md
Purpose: Hand the private altera-struct-pack-align implementation to integration.
Responsibilities: Pin scope, inputs, evidence and remaining acceptance gates.
This file intentionally does NOT claim shared adoption or inventory closure.
-->

# Struct packing and alignment handoff

Status: private implementation and predicate qualification are complete.
Shared integration, candidate execution, installation and inventory credit are
still pending. The authoritative inventory remains 590 open at this handoff.

## Upstream behavior and FreeBASIC boundary

LLVM's `altera-struct-pack-align` computes the sum of field widths, compares it
with the compiler record size and recommends packing and a next-power-of-two
record alignment. It also supplies C attribute fix-its. Reference:
<https://clang.llvm.org/extra/doxygen/StructPackAlignCheck_8cpp_source.html>.

FreeBASIC `FIELD = N` only lowers field alignment. It cannot express the
upstream alignment-increase fix. Automatically adding `FIELD`, changing field
order, or changing an externally visible layout can break binary interfaces,
file formats and positional initializers. The proposed `FBL-DESIGN-017` is
therefore explicit-only information. It reports measured padding in a simple
record and offers no fix.

The consumer requires all of the following before it reports:

- schema-27 `aggregate-field-order` capability;
- a finalized, source-owned `Type` with a real declaration site;
- separate canonical natural, effective and requested packing alignment;
- no base, union, anonymous aggregate or explicit `FIELD` request;
- only scalar, non-bitfield, non-array, non-field-aligned source fields;
- declared field ownership and order, monotonic non-overlapping byte ranges;
- exact closure at the compiler's unpadded length;
- bounded canonical decimal sizes and offsets.

An unavailable or contradictory required fact aborts the rule atomically.
Unsupported storage forms stay quiet. The compiler's own target layout is used,
so the consumer does not guess pointer width or platform alignment.

## Frozen private inputs

All paths below are relative to `C:\fblint\build\struct-pack-align-work`.

| File | SHA-256 | Purpose |
| --- | --- | --- |
| `fb_linter_struct_pack_rules.bi` | `9AF951B7F51E81006072D7110B8D9907786D7F59FECC59ECA2E82E36C0E7A409` | FreeBASIC rule implementation |
| `layout_probe.bas` | `E5C7E4A3CD56F6D2DD2024DD847407BAF4D1A34541F722EBCD5FC64344B49A14` | Padded and excluded layout fixture |
| `layout_probe.tsv` | `FD235A948363C46A5C51E4CFC684B67B30CCC97EC05F43242B2ABA1E0474063C` | Real B73 schema-27 text model |
| `qualify_struct_pack_align.py` | `C4AEA793440558FAB630C1E05A39554CF98CC52B9A30275FFC186C2A26883192` | Independent predicate and mutation qualifier |
| `qualify_struct_pack_align_live.py` | `3649308456510909763064FB569B518669A67A4F3973E89F2EEDB21E60D11741` | Integrated candidate controller |
| `compile_check.bas` | `F6F6B4DF9D40DBFD45B839FB607041BABA6A816A1F7F6E92EAB8FE115C3851B7` | Narrow FreeBASIC interface harness |
| `STRUCT-PACK-ALIGN-PREDICATE01.json` | `D2B23801410B86519659DC5032CC83DC553BE8BBD059A6E4263713CE62316E78` | Accepted private receipt |

The producer is `bin/fbc-audit-members.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
No compiler source change or new producer is required.

## Evidence

`STRUCT-PACK-ALIGN-PREDICATE01` reports one exact candidate:

- `PADDEDRECORD`: 24 total bytes, 10 declared scalar bytes, 14 padding bytes.

The following stay quiet: the equivalent `FIELD = 1` record, a naturally
contiguous record, a union, a fixed-array record, a base record and a derived
record. Missing packing facts, leading-zero numeric facts, missing field order,
wrong ownership and an impossible total size are rejected. Overlapping or
unfinished layouts stay quiet rather than producing a speculative finding.

The narrow compile harness passed with exit zero. Installed `.242` source lint
of the private module, fixture and harness passed with zero errors, warnings or
information findings. The two temporary object files were removed after those
checks; no backup or duplicate source tree was retained.

## Shared integration changes

After the dedicated owner finishes `.243`, adopt this target in the next
combined batch:

1. Copy the private module to `src/fb_linter_struct_pack_rules.bi` unchanged.
2. Add its include and `FblintRunContextRule(RunStructPackChecks, FilePath)` to
   `src/fb_linter.bas`.
3. Retain semantic contracts for selected `FBL-DESIGN-017` in
   `SemanticContractRulesEnabled()`.
4. Add the explicit-only summary and generate the catalog/rule documentation;
   do not edit the generated catalog by hand.
5. Move the fixture and controllers to their canonical fixture/audit locations.
6. Build one combined candidate from stable inputs, then run the live controller
   with the candidate and B73. It checks exact bytes, source line, info severity,
   jobs 1/4 identity, default-profile quiet behavior, no-semantic quiet behavior
   and registered explanation text.
7. Run focused damaged-model controls through the integrated reader, source lint
   of changed BASIC inputs, candidate warning comparison and installed smoke.
8. Only after installed acceptance, map the single
   `clang-tidy:altera-struct-pack-align` inventory row to `FBL-DESIGN-017` and
   apply the durable generator override. Do not claim the upstream alignment
   fix or automatic packing.

## Remaining limits

This first implementation deliberately excludes arrays, bitfields, inheritance,
anonymous aggregates, unions, explicit packing and field-specific alignment.
Those forms require separate storage proofs, not relaxed checks. The rule does
not estimate cache behavior, prove that padding is wasteful in a specific use,
or promise that a smaller layout is faster.

<!-- end of UPSTREAM-STRUCT-PACK-ALIGN-HANDOFF.md -->
