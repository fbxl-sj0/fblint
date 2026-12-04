<!--
Project: fb-linter upstream rule audit
File: UPSTREAM-CRITICAL-SECTION-HANDOFF.md
Purpose: Hand the private blocking-in-critical-section rule to integration.
Responsibilities: Pin behavior, inputs, qualification and remaining limits.
This file intentionally does NOT claim shared adoption or inventory closure.
-->

# Blocking in critical sections handoff

Status: private implementation and focused qualification are complete. Shared
adoption, combined qualification, installation and inventory disposition remain
owned by the dedicated integration task.

## Upstream behavior and FreeBASIC policy

LLVM revision `5d85b8770a6d` tracks active mutex regions and reports `sleep`,
`getc`, `fgets`, `read`, or `recv` reached while at least one region remains
locked. It recognizes pthread and C11 mutex APIs, nesting, and suppresses
`read`/`recv` when the descriptor is `-1` or is produced by `open` with the
active `O_NONBLOCK` macro. The pinned source URL is recorded in
`build/critical-section-work/REVISION.txt`.

Proposed explicit-only warning `FBL-THREAD-005` transfers that policy to
FreeBASIC. It also treats compiler-selected `MutexLock`/`MutexUnlock` and
blocking `Sleep` as the native language analogue. The rule requires:

- a complete schema-27 model and accepted executable control-flow phase;
- exact selected C aliases, C linkage, cdecl ABI, parameter count and pointer
  positions, or exact FreeBASIC runtime identities;
- a stable mutex identity from `@sourceVariable`, or the existing native
  pointer-key contract;
- a reachable path state where that exact mutex still has positive depth;
- mapped source coordinates for the blocking call;
- for nonblocking suppression, a direct exact `open` descriptor producer and
  the active module's nonzero object-like `O_NONBLOCK` definition.

Wrong-mutex unlocks do not clear another mutex. Nested acquisitions retain
depth. Branches and joins preserve both held and released alternatives. A
write to the mutex object, an indirect call, a source-level callee with unknown
effects, an unproved pointer alias, ambiguous call ordering, or damaged facts
ends the affected proof instead of producing a speculative warning. Findings
are staged and published only after the complete analysis succeeds. No rewrite
is offered because moving I/O or changing synchronization can alter behavior.

## Frozen private inputs

All packet paths below are relative to `C:\fblint\build\critical-section-work`.

| File | SHA-256 | Purpose |
| --- | --- | --- |
| `fb_linter_critical_section.bi` | `0751F424507EA69156FC13230D8BCCB4362E2F863E339B450B68B770DFE9C7F3` | Rule implementation |
| `fb_linter_critical_section_private.bas` | `57665444DCA718C0485E4F6365515D0C4A6CC84A6E82E7FB1C3D207FACD1260F` | Frozen private dispatcher |
| `fb_linter_critical_section_candidate.exe` | `C98F6B952ADD520C15001C1D71CB8D6E36AFD81E7014516B2A9A36E1EB5D6818` | Warning-clean private candidate |
| `critical_section_probe.bas` | `4DDA26821327375CFFCCCA6817668B9035DEAABDF89336DF0A3C10E338AD3A80` | C API and path fixture |
| `critical_section_probe.fbcsem` | `765F186338593D3B69E876F61823A3695CA66A8D96D3CD146990C269DFDDE0DA` | Retained real text model |
| `critical_section_probe.fbcdia` | `B9C3FADC53F6595450B25FFF3C207814D078F73E8366F54B5FAA21F96BAD205F` | Retained diagnostics sidecar |
| `critical_section_native_control.bas` | `0ACA6C7FEB3133DBEDB66418B4F2BB49885D31BC0E6AEAD62BE478DFBBC8AD2F` | Native mutex/Sleep control |
| `critical_section_signature_control.bas` | `5D6F7C047C6DD0C5E402320BEEDB3F3E70231AF52FBDE99771864C601E0F5225` | Lookalike and alias exclusions |
| `critical_section_suppression_control.bas` | `78D5C4E1114889224B60B8CD41D8D15DD896EB223000F6006B3F706E7CC7C2CF` | Suppression control |
| `qualify_critical_section.py` | `AC3F3A319F59912C39FD3785E196AF4BD5D33AF6E402A037CEE2156EDA171B1E` | Native/target controller |
| `qualify_critical_section_contracts.py` | `25B05E306396249E01394F53E8D8C18F61D9F64D73F4056DA2F0731343B9EFAB` | Contract/control qualifier |
| `CRITICAL-SECTION-NATIVE01.json` | `7522D42A0B5019F51034E56F2E9935F0E103F64E79EC55C66CD6E164A505DEEA` | Nine-case native receipt |
| `CRITICAL-SECTION-CONTRACTS01.json` | `C244F5463A68D8E1E16AE0F823688F84583865A4D9BEB4D1475BDAC9BE3707FC` | Eight-case contract receipt |
| `REVISION.txt` | `05021CBB9005BA349EC2F1D60FC1072BAA90160EBFB3D4AFE68DB45A1387D66F` | Upstream revision pin |

The compiler is `bin/fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
Schema 27 already supplies every fact used by this packet. No compiler or
reader change was made.

## Focused evidence

`CRITICAL-SECTION-NATIVE01` passes nine cases:

- retained Win64 text and jobs-4 parity;
- a dry-run proving there is no rewrite;
- semantic-disabled quiet behavior;
- a native `MutexLock`/`Sleep` control;
- fresh Win64 text, Win64 binary, Win32 text and Linux text models.

Every C-model run reports the same ten exact lines. These cover all five
blocking C functions, pthread and C11 locks, try/timed lock identities, nesting,
branch-held and join-held paths, wrong-mutex unlock, and a blocking `open`
descriptor. The direct `O_NONBLOCK` descriptor and descriptor `-1` stay quiet.

`CRITICAL-SECTION-CONTRACTS01` passes eight cases. Wrong signatures, local
bodies, source-spelling lookalikes, pointer aliases and an honored suppression
stay quiet. Future schema, missing linkage capability, missing source-call
binding capability, missing call kind, invalid native node and truncated model
each exit with one operational error and zero findings. This proves atomic
refusal rather than partial publication.

The installed linter, SHA-256
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`,
reports zero errors, warnings or information findings under strict,
suppression-aware, nonsemantic lint of all six authored FreeBASIC files.

## Integration steps

1. Copy the private module unchanged to `src/fb_linter_critical_section.bi`.
2. Include it after the existing lock-balance infrastructure and dispatch
   `RunCriticalSectionChecks` through the ordinary context-rule wrapper.
3. Add `FBL-THREAD-005` to the semantic contract gate and generated catalogue
   as an explicit-only warning in category `threads`. Do not retain the private
   `FBL-PTR-046` alias.
4. Move the three controls, primary fixture and two controllers to canonical
   test/audit locations without changing their predicates.
5. Build one combined candidate from stable shared inputs. Repeat both focused
   controllers, changed-source lint, warning comparison, registered explanation,
   combined smoke and installed smoke.
6. Update `clang-analyzer-unix.BlockInCriticalSection` only after installed
   acceptance. Preserve a partial disposition unless integration separately
   qualifies pointer-alias and interprocedural external-lock effects.

## Remaining boundary

The current producer advertises alias analysis as unavailable. The packet
therefore refuses mutex pointers whose pointee identity is not represented by a
direct address, and it stops at unknown source/external effects. It recognizes
only direct `open` descriptor provenance for the nonblocking exception. Those
are deliberate false-negative boundaries. Closing them requires measured
points-to and descriptor-origin facts, not source-name inference. C++ RAII lock
types in the upstream checker have no direct FreeBASIC language counterpart.

<!-- end of UPSTREAM-CRITICAL-SECTION-HANDOFF.md -->
