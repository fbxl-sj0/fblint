# FBL-STR-027 not-null-terminated-result handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-NOT-NULL-TERMINATED-HANDOFF.md`

Purpose: Freeze the private implementation and qualification evidence for
clang-tidy `bugprone-not-null-terminated-result`.

Responsibilities: Record upstream semantics, the FreeBASIC boundary, exact
inputs, focused results and the remaining integration gates.

This file intentionally does not claim shared adoption, installed-tool
qualification, inventory closure or release acceptance.

## Upstream rule

The implementation is pinned to the current LLVM documentation and checker:

- [bugprone-not-null-terminated-result documentation](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/not-null-terminated-result.html)
- [pinned checker source](https://github.com/llvm/llvm-project/blob/14f8ac90350a8a1c5238beb24e4e6286d560a250/clang-tools-extra/clang-tidy/bugprone/NotNullTerminatedResultCheck.cpp)
- [current checker tests](https://github.com/llvm/llvm-project/tree/main/clang-tools-extra/test/clang-tidy/checkers/bugprone)

LLVM matches `memcpy`, `memcpy_s`, `memchr`, `memmove`, `memmove_s`,
`strerror_s`, `strncmp` and `strxfrm`, together with their supported wide
forms. It diagnoses lengths that omit a required terminator, a zero search
whose range stops before the terminator, and bounded comparisons whose range
includes a terminator. The checker can also offer C or C++ rewrites.

The FreeBASIC implementation retains the call and length predicates but does
not copy LLVM's source-text capacity guesses or emit edits. Fixed compiler
storage is required before a result-producing call is diagnosed.

## FreeBASIC boundary

The proposed explicit-only warning is `FBL-STR-027`, category `string`.

`fb_linter_not_null_terminated.bi` uses accepted schema-27 facts and the
already qualified C string graph helpers. It:

- selects only direct, reachable, bodyless C procedures with exact external
  aliases and target-selected signatures;
- checks `memcpy`, `memcpy_s`, `memmove`, `memmove_s`, `memchr`, `strlen`,
  `strncmp`, `strxfrm`, `strerror_s`, `wmemcpy`, `wmemcpy_s`, `wmemmove`,
  `wmemmove_s`, `wcslen`, `wcsncmp` and `wcsxfrm`;
- uses the compiler's original call-argument bindings instead of source commas
  or lowered argument order;
- requires a direct `strlen` or `wcslen` call over the same fixed source
  storage as the selected memory or transformation call;
- requires a distinct fixed destination before diagnosing copy, move or
  transformation results;
- diagnoses `memchr` only when the searched value is the proved integer zero;
- diagnoses `strncmp` or `wcsncmp` only for an exact compiler-owned `add`
  expression containing literal one and the direct length of either operand;
- diagnoses `strerror_s` only with fixed destination storage and a direct
  narrow length call as its capacity;
- stages all findings and publishes only after the complete rule succeeds.

The implementation intentionally does not infer an API from source spelling,
guess pointer capacity, choose an indirect target, follow arbitrary length
variables, or offer automatic fixes. `wmemchr` is intentionally excluded: its
second formal is target-sized `wchar_t`, and FreeBASIC has no single portable
scalar declaration that is exact on both two-byte and four-byte targets. A
future compiler-owned C ABI type contract can close that one API without
weakening signature checks.

## Frozen private inputs

The work is contained in `build/not-null-terminated-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_not_null_terminated.bi` | `5BAE43E6D19958515569BBB02DB07CEDCFB4DED5E7AEE3DFADAA4F49E9269A30` |
| `compile_not_null_terminated.bas` | `AB118A7E3CD3F78EDD2550AC6EAEC9702CAC2025BA12DE78E57ABA1768BA1590` |
| `not_null_terminated_probe.bas` | `C7B9A8D000203FBCC419E6F8A42AF759957DD5A24737166531DB2DC0FE8F96F0` |
| `not_null_terminated_probe.fbcsem` | `D5BD0741026EAED40010E663D28EE0ED4D4FE4E3E6E152CC4B741A2BEE45668B` |
| `not_null_terminated_probe.fbcdia` | `FFE4578AB589E8FB8ED41E16B44F1EE1974473273A30382F88486BC465981551` |
| `qualify_not_null_terminated.py` | `6A47DE63B26D163080961DD69B5DF47E928FD5575155CCE1B98258D5A27D07A2` |
| `qualify_not_null_terminated_malformed.py` | `1878FA3D411926055BFAA02C65FE0A72A8CA1E43AD61242C79B01BFAA71ED812` |
| `qualify_not_null_terminated_private.py` | `F13F52EEC7C6B1C3957EA8C1A4FA9EF969BF88934F45CA70A6B4D4236ABDE0D8` |
| `qualify_not_null_terminated_live.py` | `540F4836A236CC4F85D5B671EB997105C1C5467BC025F0998C8F3FDA7823EA72` |

The compiler was
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
The installed linter remained SHA-256
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`.

## Focused qualification

`NOT-NULL-TERMINATED-PRIVATE01.json` records a zero-exit narrow consumer
compile, byte-for-byte model and diagnostics reproduction, clean source-only
lint of the consumer, harness and fixture, unchanged shared binaries, and
automatic removal of temporary outputs.

`NOT-NULL-TERMINATED-PREDICATE01.json` records 14 exact warning sites:

- narrow `memcpy`, `memmove`, `memcpy_s` and `memmove_s` calls whose copy count
  equals the direct source length;
- narrow zero `memchr`, `strxfrm`, `strerror_s` and `strncmp` cases;
- wide `wmemcpy`, `wmemmove`, `wmemcpy_s`, `wmemmove_s`, `wcsxfrm` and
  `wcsncmp` cases.

The quiet controls cover copy and safe-copy counts that include the
terminator, shortened move counts, nonzero and terminator-inclusive searches,
normal bounded compares, fixed counts, identical source and destination,
wrong external aliases, local bodies and their wide counterparts.

`NOT-NULL-TERMINATED-MALFORMED01.json` records eight fail-closed mutations:
wrong schema, missing capability, missing completion, changed external
identity, broken original argument, conflicting subscript owner, missing call
source link and a changed plus-one operator.

All Python syntax checks passed. Temporary objects, generated C and Python
bytecode were removed. No shared source, compiler source, catalog, version,
inventory, build input or installed image was changed. The installed linter
currently rejects `--explain FBL-STR-027` as unknown, so the live gate remains
properly pending on the dedicated integration candidate.

## Dedicated integration steps

The integration task is the sole owner of these actions:

1. Recheck the frozen hashes before copying the consumer to `src`.
2. Include the consumer after `fb_linter_c_string_rules.bi`, then call
   `RunNotNullTerminatedChecks` only after a semantic model is accepted.
3. Register `FBL-STR-027` as an explicit-only `string` warning and document
   `bugprone-not-null-terminated-result` in its explanation.
4. Build the combined candidate without changing the shared compiler or other
   worker handoffs.
5. Run `qualify_not_null_terminated_live.py` against that candidate with B73
   and `C:\Nextcloud\games\FreeBASIC_packages\fbc\inc`. It checks 14 exact
   sites, all quiet controls, jobs 1 and 4 parity, explicit-only activation and
   no-semantic quiet.
6. Reconcile the matching inventory row only after combined and installed
   acceptance pass.

No inventory credit is claimed by this handoff. The authoritative open count
remains 590 until the dedicated integration task records an accepted result.

<!-- end of UPSTREAM-NOT-NULL-TERMINATED-HANDOFF.md -->
