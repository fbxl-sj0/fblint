# Clippy zombie-process rule handoff

Date: 2026-10-16

Owner: hard-rule worker

Integration owner: dedicated integration task

## Result

The private packet implements a compiler-backed FreeBASIC counterpart to
Clippy `zombie_processes` under proposed explicit-only ID `FBL-PROC-001`.
It reports an assigned POSIX `fork` or `vfork` result when a possible parent
path can reach procedure exit without a blocking `waitpid` on that PID.

The consumer uses exact bodyless C aliases, compiler-selected calls and
formals, native assignments, local symbol ownership, integer constants,
physical call locations and accepted control-flow edges. It does not infer an
API from source spelling.

## Qualified behavior

The path state retains three return partitions independently:

- negative: process creation failed and no child is owned
- zero: execution is in the child and must not wait on itself
- positive: execution is in the parent and owns an unreaped child

Comparisons with zero refine those partitions on both CFG successors. The
analysis follows local PID copies, clears overwritten aliases without erasing
the outstanding ownership obligation, joins bounded branch states, and checks
every procedure-exit edge. A blocking `waitpid(pid, ..., 0)` discharges only
the matching PID. `kill` does not discharge it. An exact `exit`, `_exit` or
`abort` call ends the relevant ownership path. Passing the PID to an unknown
callee is treated as an ownership transfer, matching Clippy's preference for
false negatives over false positives when another function may wait.

The main fixture has eight exact findings at lines 18, 52, 72, 80, 99, 107,
115 and 129. It also contains quiet controls for direct and aliased waits,
both-arm waits, child and failure exits, an unknown-callee transfer and an
unconditional process exit. The identity fixture keeps a same-named source
body, an unrelated alias and a wrong-signature C alias quiet. The suppression
fixture leaves only line 22 visible.

`PROCESS-WAIT-QUALIFICATION01.json` records eleven passing cases:

- Win64 text with jobs 1 and 4
- Win64 binary transport
- Win32 text and Linux text
- exact identity and suppression controls
- semantic-disabled behavior
- non-writing fix dry-run
- unavailable-capability and truncated-model atomic refusals

Every successful main variant returns the same eight ordered findings with an
accepted schema-27 model and zero operational errors. Both damaged inputs
publish no partial finding. The four authored FreeBASIC files pass the
installed strict nonsemantic linter at 0 errors, 0 warnings and 0 info.

## Upstream pin

`UPSTREAM-CLIPPY.json` pins rust-lang/rust-clippy revision
`aa80f9e2cf8e01661a1b679f65d3831b05b58c16` and the SHA-256 values for:

- `clippy_lints/src/zombie_processes.rs`
- `tests/ui/zombie_processes.rs`
- `tests/ui/zombie_processes.stderr`

The adaptation retains the upstream rule's all-parent-path requirement,
early-return behavior, unconditional-process-exit exception and conservative
unknown-use policy.

## Integration inputs

Private work directory: `build/zombie-process-work`

Product module:

- `fb_linter_process_wait_rules.bi`
- SHA-256 `89FE038B4C3B9D62860ABE3CBB78F7029F4E70AAB4FBD893F4153A253CF66AC4`

Private candidate:

- `fb_linter_process_wait_candidate.exe`
- SHA-256 `F4A50004C8854D0E31C3B6B8F6683CEFCD59E1C6DC72B6E1F28C40F292D3D750`

Retained real model and diagnostics:

- `process_wait_probe.fbcsem` SHA-256 `A70D82C2197611EF9BD483128646FD549BAF262DEE4E2A9B53A4591FA2407EB5`
- `process_wait_probe.fbcdia` SHA-256 `68876EC337DAA9BCBE67A51DE9698F08CF0930DAE4DA0410BFC3A024AE323CA3`

The candidate uses a mechanically prepared copy of the frozen array-delete
shell. Its private catalogue adds only `FBL-PROC-001`, and its private semantic
contract copy adds only the retention gate for that selected rule.

## Shared-input proof

The following shared hashes were unchanged before and after qualification:

- `src/fb_linter.bas`: `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998`
- `src/fb_linter_semantic.bi`: `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305`
- `src/fb_linter_semantic_contracts.bi`: `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7`
- `src/fb_linter_rule_catalog.bi`: `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514`
- installed `fb_linter.exe`: `BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`
- semantic compiler: `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`

No FBC change is required. Schema 27 already supplies every fact used by the
qualified boundary.

## Remaining boundary

The inventory disposition should remain partial. This packet does not cover
unassigned process creation followed by generic `wait`, `waitid`,
`posix_spawn` output parameters, Windows `PROCESS_INFORMATION` handles,
interprocedural proof after conservative transfer, field or pointer aliases,
or nonzero `waitpid` option values. Nonzero options stay unproved because they
may include `WNOHANG`, which can return without reaping the child.

Dedicated integration owns shared include and dispatcher placement, catalogue
and explanation entries, combined and installed qualification, promotion and
inventory credit. No shared adoption or whole-linter claim is made here.

<!-- end of UPSTREAM-ZOMBIE-PROCESS-HANDOFF.md -->
