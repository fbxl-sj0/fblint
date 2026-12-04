# FBL-SEC-031 vfork child-state handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-VFORK-HANDOFF.md`

Purpose: Freeze the private implementation and qualification evidence for
Clang Static Analyzer `unix.Vfork` and its clang-tidy alias.

Responsibilities: Record the upstream predicate, the FreeBASIC semantic
mapping, conservative refusal boundaries, exact inputs and integration gates.

This file intentionally does not claim shared adoption, installed-tool
qualification, inventory closure or release acceptance.

## Upstream rule

The implementation is pinned to LLVM revision
`7f0b1efb8ad6fc81ae6d8958c747c22d934aa259` and these authoritative inputs:

- [Clang Static Analyzer unix.Vfork documentation](https://clang.llvm.org/docs/analyzer/checkers.html#unix-vfork-c)
- [pinned VforkChecker source](https://github.com/llvm/llvm-project/blob/7f0b1efb8ad6fc81ae6d8958c747c22d934aa259/clang/lib/StaticAnalyzer/Checkers/VforkChecker.cpp)
- [pinned checker tests](https://github.com/llvm/llvm-project/blob/7f0b1efb8ad6fc81ae6d8958c747c22d934aa259/clang/test/Analysis/vfork.c)
- [clang-tidy alias documentation](https://clang.llvm.org/extra/clang-tidy/checks/clang-analyzer/unix.Vfork.html)

The upstream checker splits state after a selected C library `vfork` call.
The nonzero state remains the parent. The zero state is the child and retains
the memory region that received the return value, if any. In the child it
reports writes outside that region, procedure returns and calls outside this
allowlist: `_Exit`, `_exit`, `execl`, `execle`, `execlp`, `execv`, `execve`,
`execvp`, and `execvpe`. Each report creates an error node, so the rejected
path does not continue and produce cascaded findings.

The proposed FreeBASIC mapping is the explicit-only warning `FBL-SEC-031`,
category `sec`. Existing `FBL-SEC-021` remains the separate occurrence review
for a selected `vfork` call. The new rule does not duplicate that finding.

## FreeBASIC implementation

`fb_linter_vfork_child.bi` uses only accepted schema-27 compiler facts. It
does not infer C identities from FreeBASIC names or source text. A start call
must resolve to external alias `vfork` with C linkage and the exact zero-formal
signature. `_Exit`, `_exit`, and every `exec` family member likewise require
their exact selected alias and fixed or variadic signature. A local procedure
named `Vfork` does not start child state. A local `Execve`, a wrong-arity
`execve`, and a wrong-arity `_exit` remain prohibited ordinary calls.

The consumer builds the compiler-owned native control graph and tracks parent
plus valid-result and invalidated-result child states for every vfork origin.
It recognizes direct result comparisons with zero, reversed comparisons,
truth tests, unary `Not`, simple `SELECT CASE 0`, unbound calls, inline calls,
multiple origins, loops and ordinary joins. A write to the exact local scalar
receiving the result remains allowed, but invalidates later return-value
refinement. The child state itself remains active.

Source assignment receipts cover declarations, ordinary and compound writes,
pointer destinations, arrays and fields. Win32 live compilation can lower a
compound assignment as a binary root while retaining exact assignment
operator and destination receipts. The consumer uses the unique compiler-owned
statement root for that case. An absent or ambiguous root refuses analysis.

Procedure `Return` and explicit `Exit Function` or `Exit Sub` operations are
prohibited in child state. `_Exit` and `_exit` terminate the tracked path.
An `exec` call does not terminate it because the call can return on failure;
a later return is still reported. A prohibited call or write sinks only its
current child path, matching Clang's error-node behavior.

Statement calls normally use exact binding ownership and physical ranges.
Macro-expanded calls have no ordinary binding, so the consumer validates the
compiler's `MR` statement and selected-symbol relations, walks at most 64
macro parents, and reports the first mapped physical invocation. The included
macro control reports `vfork_child_include.bi:14:9`.

The rule requires these capabilities for every module:

- `procedure-linkage`
- `selected-call-argument-inputs`
- `parsed-expression-origins`
- `source-assignment-targets`
- `source-assignment-inputs`
- `if-condition-inputs`
- `select-case-inputs`
- `statement-control-operations`
- `procedure-exit-inputs`

Publication is atomic. Missing facts, incomplete locations, inconsistent
bindings, exhausted work or state bounds, compiler-marked opaque control flow
around a vfork, and unsupported relevant `SELECT` routing produce an analysis
failure with no partial findings. An unrelated opaque procedure stays quiet.
No automatic rewrite is offered.

Existing compiler B73 supplies all required facts. No compiler source or
compiler binary change is part of this handoff.

## Frozen private inputs

All work is contained in `build/vfork-child-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_vfork_child.bi` | `F9527A3A7EC7EB4CDC42B0A28BC1D8F8C459D4C09588ED11F407C509B28CD990` |
| `fb_linter_vfork_private.bas` | `61529ECB561A01FF852FF89244DA369A203305B65EE48B6D36A3763D98E144C0` |
| `compile_vfork_child.bas` | `9B8DE5DE502AFD665E0BC62A67AB43620F72BF14A247BD2A1F989D71C7913A2C` |
| `vfork_child_probe.bas` | `D029EF7F48AD00D9ECC53A99F2006FA4C36B428013ACA27728082FAF7186A474` |
| `vfork_child_edges.bas` | `E97D6073ECE002C5E1F435C939EB29E952770D7CD52574D105ABC30EF4D00441` |
| `vfork_child_include.bi` | `EBA287F7248899E26452B1B841430B318AEB892B544F457D1F04207E85009601` |
| `vfork_child_lookalikes.bas` | `06B7309CA1EB40C869EE7439E37474ADB2EE0F7946C5584670F95CAC9D850637` |
| `vfork_child_opaque.bas` | `D55047D2240A488728777B26A54BE04AD7AA9B4BC663FDDBDD0E01C2BF1C535C` |
| `vfork_child_select_refusal.bas` | `7B87C0B76526411B6C70A6F9C135C1507B32F047EA980A32A2FCCFB45DBEBA57` |
| `vfork_child_probe.fbcsem` | `DE3CB19C34D99F04A2007498EB69F84BE738B66A9266AB16ED4A8414ED5C1B77` |
| `vfork_child_probe.fbcdia` | `2B3DF99C7D1280ED8DBC54A05E00D1CD2893E6747D16164926FA85402C209115` |
| `vfork_child_edges.fbcsem` | `85152BD50487CC9A00307F02DEC2C6161D2CE5448C47084CA6B06FF0A9BEA60C` |
| `vfork_child_edges.fbcdia` | `120C92F49F32CE3A5A9F4675E2EF84A3FCBBB18C799BFDB3482C884DB0394377` |
| `vfork_child_lookalikes.fbcsem` | `36F48A61252DF461E30D446418585E6FCDF0105A7649614456823A147C7A2B9F` |
| `vfork_child_lookalikes.fbcdia` | `CDFF12EB89A2DF4033991A27FF2910C8C69A117F149751CCD424BDB49B5A0B49` |
| `qualify_vfork_live.py` | `E032DE0019BDDE06871EAB0437E874078180669EF7D6E26D8A44A0172C5123B9` |
| `qualify_vfork_malformed.py` | `663BB8877DB1754A37181FA0800D2F75BF3A4A3910ED6102F732AE74B8876B74` |
| `qualify_vfork_transport.py` | `F720D77A28FDD05AADD7E28DA93AF5616F203E9821660843FD001E561B81B8F7` |
| `prepare_vfork_handoff.py` | `1A6953450800102E0CA516B1CEE4687B3277A03B0131499726E80E69BB9406B9` |

Focused receipts and the evidence-only candidate are frozen:

| File | SHA-256 |
| --- | --- |
| `VFORK-CHILD-LIVE01.json` | `57BEACF487DD145720D85B8EACE34DC9AEDC1FD3E28410488072F900B0B0135B` |
| `VFORK-CHILD-MALFORMED01.json` | `05B8CD98A0A29C09060125D6480E6C163E23CD33143FB422E6EFA7F8835FFCCF` |
| `VFORK-CHILD-TRANSPORT01.json` | `C36F1E1633CC7AD43785AD47E4CBE8261A609CE83195526B4DE8FE1770624F6C` |
| `VFORK-CHILD-READY01.json` | `63EA74DDA9F8B7C9B2CC02FBB43BBCFF9041078EDDBA0631278FB59EF870E3FA` |
| `fb_linter_vfork_candidate.exe` | `1D3713090945DA37BE48CF4C07AA626867E10046901C9AF6C4137020A432E6D5` |

The compiler is
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
The installed linter remained SHA-256
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`.

## Focused qualification

`VFORK-CHILD-LIVE01.json` records these positive controls:

- ten exact baseline findings at lines 27, 36, 44, 52, 61, 69, 99, 106,
  121 and 128;
- fourteen expanded main-file findings plus the physical included macro site;
- all nine exact allowed calls, exact result writes, parent branches and
  terminating paths quiet;
- three lookalike findings, while the local `Vfork` and wrong-signature
  `vfork` declarations do not start child state;
- exact jobs 1 and 4 parity;
- Win32, Win64 and Linux exact parity;
- explicit-only activation, no-semantic quiet and suppression behavior;
- atomic refusal for compiler-marked opaque flow and unsupported relevant
  `SELECT` routing.

The expanded controls cover all allowed aliases, a failed `exec` followed by
return, inline and unbound results, indirect calls, pointer/array/field writes,
compound writes to the result, truth and reversed comparisons, unary `Not`,
explicit procedure exit, `SELECT CASE 0`, multiple vfork origins and macro
physical ownership.

`VFORK-CHILD-MALFORMED01.json` records 16 atomic refusals: nine missing
capability families, missing completion footer, call-expression link, control
edge, mapped binding location, return operation, macro statement relation and
macro invocation location. Every case published zero findings.

`VFORK-CHILD-TRANSPORT01.json` records exact binary and text transport parity
for all ten baseline findings. `VFORK-CHILD-READY01.json` records the narrow
consumer compile, byte-for-byte reproduction of all three positive models and
diagnostics, zero-finding source lint for nine authored FreeBASIC files,
unchanged shared inputs and removal of its temporary outputs.

Model reproduction must retain each `*.generated.c` basename. FreeBASIC
includes the output basename in its compiler-created module constructor, so an
arbitrary basename is not a byte-identical reproduction.

No shared source, compiler source, semantic reader, main, catalogue, version,
inventory, build input or installed image was changed.

## Dedicated integration steps

The dedicated integration task is the sole owner of these actions:

1. Recheck every frozen hash, then copy only `fb_linter_vfork_child.bi` to
   `src/fb_linter_vfork_child.bi`.
2. Include it after `fb_linter_native_security_calls.bi` and call
   `RunVforkChildChecks` immediately after `RunNativeSecurityCallChecks` on an
   accepted semantic context.
3. Activate `FBL-SEC-031` in the semantic-contract selection gate.
4. Register `FBL-SEC-031` as an explicit-only `sec` warning. Its explanation
   must distinguish the child-state restriction from occurrence-only
   `FBL-SEC-021`, name the allowed exit and exec calls, state that `exec` can
   return on failure, and say that no automatic rewrite is available.
5. Map `clang-analyzer-unix.Vfork` and `unix.Vfork` to `FBL-SEC-031` in the
   migration inventory. Do not change the mapping or behavior of
   `FBL-SEC-021`.
6. Build one combined candidate without changing B73 or any frozen worker
   handoff.
7. Run `qualify_vfork_live.py`, `qualify_vfork_malformed.py` and
   `qualify_vfork_transport.py` against the combined candidate. For a combined
   image, remove the private `FBL-PTR-046` alias define or parameterize the
   controllers to select and expect `FBL-SEC-031`.
8. Run the normal combined and installed acceptance gates. Reconcile the
   authoritative inventory count only after both succeed.

No inventory credit is claimed by this handoff. The authoritative open count
remains 590 until the dedicated integration task records accepted adoption.

<!-- end of UPSTREAM-VFORK-HANDOFF.md -->
