# FBL-SEC-034 chroot confinement handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-CHROOT-HANDOFF.md`

Purpose: Freeze the private implementation and focused qualification evidence
for Clang Static Analyzer `unix.Chroot`.

Responsibilities: Record the upstream state machine, FreeBASIC semantic
mapping, refusal boundaries, exact inputs and dedicated integration gates.

This file intentionally does not claim shared adoption, installed-tool
qualification, inventory closure or release acceptance.

## Upstream rule

The implementation is pinned to LLVM revision
`2c0d9a6a800787f04e0bac5049f44c6abaed12e3` and these authoritative inputs:

- [pinned checker implementation](https://github.com/llvm/llvm-project/blob/2c0d9a6a800787f04e0bac5049f44c6abaed12e3/clang/lib/StaticAnalyzer/Checkers/ChrootChecker.cpp)
- [pinned checker tests](https://github.com/llvm/llvm-project/blob/2c0d9a6a800787f04e0bac5049f44c6abaed12e3/clang/test/Analysis/chroot.c)

The checker has four conceptual states: no chroot, root changed, root change
failed and jail entered. `chroot(path)` produces a success path with return
zero and a failure path with return negative one. Exact `chdir("/")` changes
either post-chroot state to jail entered. Other `chdir` calls neither warn nor
complete the jail. A later call other than `chroot` or `chdir` warns only on a
root-changed path. The upstream message says "immediately", but the
implementation permits intervening non-call statements and diagnoses only
when the next ordinary call is reached.

The proposed FreeBASIC mapping is the explicit-only warning `FBL-SEC-034`,
category `sec`. It is guidance rather than an automatic repair. FreeBASIC has
no portable source transformation that can decide whether entering the new
root is intended, where error handling belongs, or whether a different
working directory is required.

## FreeBASIC implementation

`fb_linter_chroot.bi` uses accepted schema-27 facts only. `chroot` and `chdir`
must be body-free, compiler-selected external C functions with their exact C
aliases, one character-pointer parameter and a four-byte signed integer
result. Local lookalikes, methods, wrong-signature aliases and indirect calls
cannot change checker state. Once the state is root changed, those real source
calls are ordinary calls and can be report sites, matching the upstream
pre-call boundary.

Only an original parsed string literal whose decoded byte value is exactly
`2F` completes the jail. The rule follows checked expression predecessors
from the selected C argument back to the parser literal receipt. A variable,
named constant, folded string intrinsic, `"/usr"`, `"../"` or a computed value
does not acquire literal status from its final value. This preserves the
upstream `StringLiteral` test rather than inventing a path-value policy.

Native `EV` receipts order nested evaluations. A call such as
`ValueCall(chroot("/jail"))` first splits the chroot result and then diagnoses
the outer call on the success path. Source calls without expression receipts
use exact compiler bindings; macro-only calls use their mapped invocation
chain. Runtime helpers without a source expression, binding or macro
reference remain invisible. Includes and macro invocations therefore report
their physical files and columns.

The procedure flow graph propagates a bounded set of root-changed states.
Every chroot origin has a success state and a failure-safe state. Direct tests
such as `chroot(path) = 0`, stored-result tests such as `result = -1`, both
operand orders and the six integer comparison relations refine the successful
state onto the compiler's actual branch edge. An assignment to, or address
escape of, the tracked local result invalidates only the routing proof; it
does not erase the successful root change. This distinction was specifically
qualified after a scalar-overwrite control exposed that the general memory
helper was pointer-only.

Exact root `chdir` clears the state. Non-root `chdir` preserves it without
reporting at its own site. Each later ordinary call is reported because the
upstream error node is nonfatal. A second chroot creates a new success/failure
split even after an earlier completed jail. Procedure exits and paths with no
later ordinary call remain quiet. Joins, early exits, loops and repeated calls
use native control edges; source line order is never substituted for flow.

The rule requires these capabilities in every module:

- `procedure-linkage`
- `selected-call-argument-inputs`
- `parsed-expression-origins`
- `source-assignment-targets`
- `if-condition-inputs`
- `statement-control-operations`
- `string-literal-inputs`

Call, evaluation, literal, assignment, condition and flow indexes are built
once under bounded work, state and recursion limits. Missing capabilities,
damaged evaluation order, incomplete call arguments, ambiguous source calls,
unmapped physical locations, relevant opaque flow, cycles and exhausted
budgets record an analysis failure. Findings are staged and validated before
atomic publication.

The current compiler marks procedures containing source `IIf` evaluation as
opaque to the statement flow reader. Both the ordinary-call-arm and
state-changing-arm fixtures therefore refuse atomically with zero findings.
The evaluator validates the compiler's equal true/false arm ordinals and can
distinguish state-changing arms, but it does not bypass the flow opacity
contract. Dedicated integration must preserve this refusal unless a separately
qualified expression-path graph removes the opacity. Flattening both arms or
continuing with unknown flow is not acceptable.

Existing compiler B73 supplies every required fact. No compiler source or
compiler binary change is part of this handoff.

## Frozen private inputs

All work is contained in `build/chroot-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_chroot.bi` | `724FCD7BDA2F7F078C3008187AB46FDC8F12FE3C094F5A6DAE81198D97B3DA0F` |
| `fb_linter_chroot_private.bas` | `AFB521ED42B95F11F6606E431AFDAB63714261C2FBE8FF71CFD8931643AB3CC1` |
| `chroot_probe.bas` | `FF5ACE65D5625D90ADD261A460056237ECC7FB080C812F10B1B4DE35FE82D47D` |
| `chroot_edges.bas` | `A2255DF5D4F650F8A810BA1FFD7170D501942D5601E35EF354221E9B98B9CFFC` |
| `chroot_include.bi` | `D81452CAD77E9CA03ADA928686156F5121F9D4ADD5BA42477C32F9C3B812EFC0` |
| `chroot_iif_other.bas` | `173B6B2C6CA59E95B39E9839B15425309E4511D84D99AA5079CD86E4A211C2D9` |
| `chroot_iif_state.bas` | `9837287D29B89E668DA714D85E75E604F385150ED47890DC815E92AA616F3D3D` |
| `qualify_chroot.py` | `B8712E0F9D42317AAB274A7FA309BF8D5A62B0FEC4ED24DBB1959B333BD09CF8` |
| `chroot_probe.fbcsem` | `C6F0F91D581A28FB3A0A34F12A30635FDBBD1D9B5A42460BDFB7B67DB594BBBE` |
| `chroot_probe.fbcdia` | `413122883FCF62DD6E69961C897D3E6DB6E6FE7A459ADCDCCF4C64290E436D00` |
| `CHROOT-READY01.json` | `B518D6CD6DA96CBA5CF0ABE1BE7CC6291BE59D3FE2430722429B89A226AA3095` |
| `fb_linter_chroot_candidate.exe` | `2EDC08591DA8B6CEC6D23A16C0C516822F34C4FE4D1E01E643999D7A42D00755` |

The compiler is
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
The installed linter remained SHA-256
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`.

## Focused qualification

`CHROOT-READY01.json` records 20 exact findings:

- nine core findings covering unchecked and non-root chdir paths, direct and
  stored result routing, literal provenance, repeat chroot and nested call
  evaluation;
- ten edge findings covering joins, early exits, loops, scalar-result
  invalidation, repeated reports, wrong signatures and indirect calls;
- one physical include/macro finding.

Failed chroot paths, exact root chdir, no-later-call paths, local lookalikes,
wrong-signature start calls, completed joins and computed root values stay
quiet. Win32, Win64 and Linux frontend results are identical. Jobs 1 and 4,
binary and text transport, selection, no-semantic and live suppression
controls pass with semantic acceptance 1 and operational errors 0. The frozen
probe model and diagnostics reproduce byte-for-byte.

Twelve damaged contracts refuse atomically with zero findings: all seven
required capabilities, completion footer, evaluation edge, control edge,
selected call argument and mapped binding location. Both conditional-
expression fixtures also refuse atomically because of the documented flow
opacity. All seven authored FreeBASIC files have zero source-lint findings.

The private shell reuses catalogue ID `FBL-PTR-046` only as a dispatcher hook.
The receipt records that alias. Dedicated integration must select and expect
`FBL-SEC-034` on the combined image.

No shared compiler, reader, main, catalogue, version, inventory, build input
or installed image changed. The guarded shared hashes in the ready receipt
match their pre-qualification values exactly.

## Dedicated integration steps

The dedicated integration task is the sole owner of these actions:

1. Recheck every frozen hash, then copy only `fb_linter_chroot.bi` to
   `src/fb_linter_chroot.bi`.
2. Include it with the semantic context rules and dispatch `RunChrootChecks`
   through `FblintRunContextRule` after an accepted model is active. Do not
   reuse the private array-delete shell.
3. Activate `FBL-SEC-034` in the semantic-contract selection gate.
4. Register `FBL-SEC-034` as an explicit-only `sec` warning. Explain the
   success-path requirement, exact literal `chdir("/")` boundary, ordinary
   call report site and absence of an automatic repair.
5. Map `clang-analyzer-unix.Chroot` to `FBL-SEC-034` in the migration
   inventory.
6. Build one combined candidate without changing B73 or another frozen worker
   handoff.
7. Run `qualify_chroot.py` against the combined candidate after changing its
   expected selected ID from the private alias to `FBL-SEC-034`. Do not use the
   private candidate as the combined image.
8. Add a combined-image control proving `FBL-SEC-034` is quiet by default and
   active only under explicit selection.
9. Run the normal combined and installed acceptance gates. Reconcile the
   authoritative inventory count only after both succeed.

No inventory credit is claimed by this handoff. The authoritative open count
remains 590 until the dedicated integration task records accepted adoption.

<!-- end of UPSTREAM-CHROOT-HANDOFF.md -->
