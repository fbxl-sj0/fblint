# FBL-PTR-024 raw-copy lifetime handoff

Project: fb-linter upstream rule campaign  
File: `UPSTREAM-RAW-COPY-LIFETIME-HANDOFF.md`  
Purpose: Hand the qualified raw-copy extension to dedicated integration.  
Responsibilities: Predicate, evidence, integration steps and remaining limits.  
This file intentionally does not claim combined or installed-tool acceptance.

## Upstream rules

This packet extends the existing semantic warning `FBL-PTR-024` for the
FreeBASIC subset of:

- clang-tidy `bugprone-undefined-memory-manipulation`
- clang-tidy `bugprone-raw-memory-call-on-non-trivial-type`

The exact LLVM revision is `501812264cc260a7569693a43c65cedb7ca9681b`.
The packet retains the checker implementations and tests downloaded from that
revision. LLVM checks `memcpy` and `memmove` destination and source object
types. The older checker accepts statically typed pointer operands. The newer
checker narrows raw-copy matching to direct object addresses and a matching
object-size query.

## FreeBASIC predicate

The qualified FreeBASIC subset reports a source-selected C `memcpy` or
`memmove` call when all of the following are true:

1. The compiler resolves a direct, body-free procedure with C linkage, the
   exact `memcpy` or `memmove` ABI alias, C calling convention and the expected
   three-parameter signature.
2. The compiler supplies complete procedure-linkage, selected-call-argument
   and typed-source-expression capabilities.
3. The source or destination is a direct `@variable` object operand.
4. The object is a dynamic String, UString, UDT with a constructor,
   destructor or virtual table, a UDT containing managed storage, or a UDT
   containing a dynamic array.
5. The compiler does not prove a zero byte count.

One finding is emitted per unsafe call even when both operands are managed.
The diagnostic is placed at the physical call opening and remains compatible
with line suppression. No automatic rewrite is offered because assignment is
not a general replacement for overlapping, partial or representation-level
copies.

Compiler/runtime-internal `FB_MEMCOPY` and `FB_MEMMOVE` calls are excluded.
Those calls can implement ordinary compiler-generated language operations and
are not evidence that the programmer requested a raw copy. A same-named source
routine with a body is also excluded. Trivial UDTs, fixed strings, known
zero-size calls, `Any Ptr` storage, typed pointer aliases, casts, arithmetic
and other indirect object provenance stay quiet.

## Private packet

All implementation and evidence are frozen under
`build/raw-copy-lifetime-work`.

| File | SHA-256 | Purpose |
| --- | --- | --- |
| `fb_linter_memory_raw_rules_private.bi` | `5C7C29817A524D8672534FBB772F2FF8C820B916D5954459019525F8302A385F` | Private rule implementation |
| `fb_linter_raw_copy_private.bas` | `0FCBA8BA41A45D55A74F1622FD60C8EC5920749890B00D00EAF464F0A7027360` | Frozen private dispatcher |
| `fb_linter_raw_copy_candidate.exe` | `537EE148508BE4DB75D174A63475F20D05F96446662843F2F0E1FBCD0CADD57B` | Qualified candidate |
| `raw_copy_lifetime_probe.bas` | `307E70E49F85440640C69473461D84CC01301CE362FD974763B95EED923FA1B1` | Primary positive and boundary fixture |
| `raw_copy_lifetime_probe.fbcsem` | `7A417758EA027832320C11074BF799AA90A2E548EED039238C22888B3508C118` | Retained Win64 text model |
| `raw_copy_lifetime_probe.fbcdia` | `0303F55DC44F516C005FD9B765E59149226191AA14A2094DA825D09C265B9F99` | Retained compiler diagnostics |
| `raw_copy_identity_control.bas` | `39A14845073E16CFD51C3EFE173B2B8FA7F341292FC1E1C600234E024BE9BE77` | Same-name source-body control |
| `raw_copy_suppression_control.bas` | `9A74BB847A996AF56A5983BE56987A600ECC24B82FC87D47683B5676BFACD242` | Physical line-suppression control |
| `qualify_raw_copy_lifetime.py` | `6AB831DEB0877BD25639D2D229A33CEE4B7A23CCD2CC4CAFD564BB9A819EFBC5` | Focused qualification controller |
| `RAW-COPY-LIFETIME-QUALIFICATION02.json` | `1530FC6304C40247DB8A1A8DC9FCD5D2D235CAC5C52F07E09DD558AF8CC42636` | Ten accepted and six refusal cases |
| `INSTALLED-SOURCE-LINT01.jsonl` | `A2D97A889FFA3E27BAB16F07B480BD196898E19E1EBA6B7855670E809925EF4C` | Installed strict source-lint receipt |
| `LLVM-REVISION.txt` | `E8A6241D3740505AAC8EC88FE7148A17412532E0B4904FC2D932C8BC41B821B2` | Exact upstream revision |

The four retained upstream source and test files are hashed by the ready
receipt. The remaining private catalogue, semantic reader/contracts and
array-delete module are frozen build dependencies copied from the qualified
private dispatcher base.

## Qualification result

`RAW-COPY-LIFETIME-QUALIFICATION02.json` records ten accepted cases:

- Win64 text models at jobs 1 and 4
- Win64 binary model at jobs 1
- Win32 and Linux text models at jobs 1
- same-named source implementation control
- exact line suppression
- the existing `test_memory_raw_semantics.bas` clearing regression
- semantic-disabled quiet behavior
- nonwriting `--fix-dry-run` behavior

Each primary target/transport case reports exactly seven `FBL-PTR-024`
findings at lines 55, 56, 59, 60, 63, 67 and 68. The existing clearing fixture
retains exactly its three findings at lines 17, 18 and 19. The same-name source
control and semantic-disabled case are quiet. Suppression removes only the
first of two adjacent findings.

Six independently damaged text models remove one required capability,
linkage, signature or formal-parameter fact. Every damaged model exits 2,
publishes no `FBL-PTR-024` finding and records one operational error. No partial
result escapes model rejection.

The installed `C:\fblint\fb_linter.exe` linted the private module, dispatcher
and three FreeBASIC fixtures with `--no-semantic --profile strict
--target windows --honor-suppressions`. The result is five files, zero errors,
zero warnings and zero info diagnostics.

The packet contains 20 files and 17,932,013 bytes before this handoff and ready
receipt are added. It contains no `.c`, `.o`, `.obj`, `.asm` or `.tmp`
compiler products.

## Shared pins

The shared inputs were not edited. No shared source file changed after the
private candidate was built.

| Shared input | SHA-256 |
| --- | --- |
| `src/fb_linter.bas` | `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998` |
| `src/fb_linter_memory_raw_rules.bi` | `A2095613AB9AE28F636AED2586A0B1E1BBF9CEE3B6ADE9AAFB25CA03177F33AC` |
| `src/fb_linter_semantic.bi` | `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305` |
| `src/fb_linter_semantic_contracts.bi` | `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7` |
| `src/fb_linter_rule_catalog.bi` | `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514` |
| installed `fb_linter.exe` | `BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0` |
| B73 `fbc-semantic.exe` | `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8` |

## Integration steps

Dedicated integration should review and transplant only the raw-copy changes
from `fb_linter_memory_raw_rules_private.bi` into
`src/fb_linter_memory_raw_rules.bi`:

1. Reject non-source procedure origins after the existing runtime `CLEAR`
   identity is accepted.
2. Add the direct-object operand helper.
3. Evaluate both raw-copy operands with `MemorySizeManaged` before publishing
   any result.
4. Stage the raw-copy bit and publish the qualified `FBL-PTR-024` message.
5. Update the public explanation, generated rule catalogue and the two exact
   inventory rationales without upgrading either upstream row beyond
   `partial`.
6. Rebuild and run the dedicated combined/installed acceptance gates.

No compiler, semantic reader or contract change is required. If the shared
raw-memory module has moved, integrate by predicate rather than replacing the
whole file. Preserve all newer shared work.

## Remaining boundary

The implementation does not infer complete-object lifetime through pointer
variables, casts, pointer arithmetic, indexed expressions or unknown aliases.
It does not implement the upstream configurable function-name lists, raw
comparison policy, character-copy APIs or C++ trivial-copy classification.
These limits keep both upstream inventory rows partial. Expanding them needs a
new measured reservation and focused counterexamples.

<!-- end of UPSTREAM-RAW-COPY-LIFETIME-HANDOFF.md -->
