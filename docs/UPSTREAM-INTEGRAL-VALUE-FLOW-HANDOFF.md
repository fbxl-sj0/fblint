<!--
Project: fb-linter upstream audit
File: UPSTREAM-INTEGRAL-VALUE-FLOW-HANDOFF.md
Purpose: Preserve the qualified automatic-integer value-flow prerequisite.
Responsibilities: Record interface, proof, limits and integration ownership.
This file intentionally does NOT claim whole-tree acceptance or close inventory.
-->

# Native automatic-integer value flow

Historical0CB snapshot: superseded by
[UPSTREAM-INTEGRAL-VALUE-ARITHMETIC-HANDOFF.md](UPSTREAM-INTEGRAL-VALUE-ARITHMETIC-HANDOFF.md).
The hashes and references to current bytes below describe that older snapshot,
not the subsequently extended live private files. No whole-target acceptance
was claimed by either component checkpoint.

Private implementation and focused qualification are complete. This extends
the existing MmapWriteExec / proposed FBL-SEC-028 lane, not another rule ID.
The dedicated integration owner retains shared adoption, actual combined
qualification, installation and inventory disposition. There are still590
open entries:314 deferred and276 partial. No public image changed.

## Implemented facts

`build/write-exec-work/fb_linter_integral_value_flow.bi` queries integer bits
at an executable call point using the accepted compiler CFG. It uses native
assignments, symbol storage, selected types and bitwise expression trees,
not initializer text, source line order or variable names.

The provider tracks automatic source scalars. Entry values are unknown;
executable assignments establish values. Copies, bitwise self-updates and
integer width/sign conversions participate. Joins intersect known-one and
known-zero bits across reachable predecessors. A separate unreachable marker
prevents mistaking an unseen loop predecessor for an unknown entry value.
The fixed point retains bits common to every loop iteration and the zero-trip
path. Both overwrites and branches can remove knowledge.

Address-exposed variables, reference/parameter aliases, arrays, static/shared
storage, temporaries and result slots are not assumed stable. Native OFFSET
address forms and retyped/offset VAR snapshots also exclude a scalar.
Unmodelled calls, memory writes and conditional expression effects discard
state. Opaque graphs do not supply value facts. The call query requires a
direct root call or a direct scalar result assignment with effect-free
arguments; it does not invent argument evaluation order.

`IntegralFlowBuild` returns zero on fact/budget failure. Success with `Ready=0`
means no program-point facts are available, not a proved scalar value.
`IntegralFlowCallArgument` retains the original expression-only query in that
case. Both snapshots must belong to the live model epoch. No shared cache or
borrowed array ownership is introduced.

Bounds are1024 variables,131072 cells per state vector, recursion depth64 and
the caller's charged work budget. The two cell vectors occupy at most
`2 * 131072 * SizeOf(SemanticKnownBits)` bytes, in addition to bounded native
graph/index storage. No fbc change or build was required.

## Actual proof

`WRITE-EXEC-VALUE-FLOW03-BUILD.json` records the actual O0/-exx/-mt private
build: no compiler output/warnings, no source-read drift and no later drift
at build completion. The fixed image slot is:

| Input | SHA-256 |
| --- | --- |
| `fb_linter_write_exec_candidate.exe` | `0CB9F8F73E541A43793252483676BC0F23B5BAA29D8B77309C079BB69228D496` |
| `fb_linter_write_exec.bi` | `186B52D236430A6EB476FDA0EC8D4D28A30DB7E10BEC5BE3C6179EFD891AEE5F` |
| compiled `fb_linter_integral_value_flow.bi` | `341ABF013256ECA634507E6B586209BA46B19927F0D5CE8439E070FDCA42B284` |
| current helper, one corrected comment | `F4563A28BAC545503B59D097FBC7B58A6D3F1EAA5B2152E7082217C5531B2E13` |
| unchanged producer `fbc-semantic.exe` | `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8` |

After qualification, one memory-size comment was corrected without changing
its line count. Replacing the current line:

```text
' Two cell vectors own at most 2 * CELL_LIMIT * SizeOf(SemanticKnownBits) bytes.
```

with the original line:

```text
' Two bounded cell vectors use at most six MiB with the current 24-byte domain.
```

reconstructs the compiled helper's exact SHA-256 above. This was checked on
the actual bytes. No executable statement changed, so no rebuild was spent
on this correction. The original24-byte assumption was incorrect for the
64-bit host's native-sized Integer fields.

`WRITE-EXEC-VALUE-COMPLETE01.json` passes all54 focused controls with36
independently validated native models and zero focused-input drift. Its
SHA-256 is `A6F08BCBD5F8DBE3D429C2D2B1334C3443031104519A68A53992E9D6E70BFDAA`.

The twelve new value-flow controls include Linux32, FreeBSD, jobs1/4, binary
transport, live compiler discovery and a healthy wire rewrite. Missing actual
CFG-root, reaching-constant and local-type records refuse atomically. The
new fixtures contain ten expected findings and fifteen quiet call sites,
covering copies, forced bits, sign extension, conflicting branches, loop
joins, unknown writes, aliases, nested effects and nonautomatic storage.

The same image also passes all existing direct/default/C-reference argument,
interposition, incompatible/variadic ABI, platform, grammar, encoding, physical
remap, policy and required-fact controls. Nine authored BASIC inputs pass
installed strict source-only lint with zero errors/warnings/information.
This is not semantic self-lint or full-tree qualification.

Keep the earlier failures intact: VALUE-FLOW01 stopped before GCC on a reserved
identifier; VALUE-MATRIX01 passed eleven controls but exposed a missing local
NT record being treated as unknown. The current guard fixes that actual
consumer defect; COMPLETE01 independently rechecks all twelve value controls.
LOCAL-VALUE-GAP01 remains the original three-missed-finding reproduction.

Final read-only source comparison finds one later canonical change in
`src/fb_linter_semantic_macro_calls.bi`. Preserve the owner's edit. The private
image qualifies its recorded build snapshot, not that later shared source.
Do not rebuild this unchanged private component to chase integration drift.

## Remaining boundaries and adoption

The original expression-only assigned-local gap is fixed. Arbitrary symbolic
arithmetic, condition refinements, field/pointer aliases, global value state
and callee effects are not inferred by this provider. They remain unknown;
the receipt is not a claim of equivalence to Clang's whole state engine.
Do not credit an expression/value-flow component as whole-target acceptance.

For integration, copy the two private modules and seven fixtures only after
the owner selects this intake. Include the rule after
`fb_linter_c_library_contract_rules.bi`; the rule includes its value provider.
The existing qualifier stages the exact catalog, explanation, dispatcher and
both retention hooks without changing common source. Its matrix can be rerun
against a selected combined candidate after adapting the fixed image slot.
No common reader, generator, catalog, inventory or installed image was edited
by this worker. Keep the type and SELECT handoffs frozen.

The provider is a reusable prerequisite for later rules, but a new consumer
must define its own effect boundary and diagnostic predicate. Do not silently
extend these facts to aliased storage or treat unknown bits as zero.

All owned handles are terminal. Disposable C/ASM/object/model outputs were
removed by the controllers; the authored private directory contains no such
artifacts. There is one fixed private image, not an executable archive chain.

<!-- end of UPSTREAM-INTEGRAL-VALUE-FLOW-HANDOFF.md -->
