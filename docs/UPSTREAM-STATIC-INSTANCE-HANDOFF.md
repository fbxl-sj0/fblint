<!-- Project: fb-linter semantic rule implementation
File: UPSTREAM-STATIC-INSTANCE-HANDOFF.md
Purpose: Hand static-member instance access advice to the dedicated integrator.
Responsibilities: Semantic predicate, native behavior, focused receipts and adoption hooks.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Static members accessed through instances, 2026-10-15

Ready private implementation of clang-tidy
`readability-static-accessed-through-instance`, proposed explicit-only
informational rule `FBL-DESIGN-019`. Shared compiler, readers, main, catalogue,
version, inventory, combined qualification and installation remain with the
dedicated integrator.

The [original checker](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/readability/StaticAccessedThroughInstanceCheck.cpp)
was read and retained unchanged under `build/static-instance-work`. Its
[documented rule](https://clang.llvm.org/extra/clang-tidy/checks/readability/static-accessed-through-instance.html)
covers static variables, methods and enum constants selected through an object.
The FreeBASIC implementation preserves that predicate using native identities.

## Semantic predicate and language behavior

Capability117, `selected-nonfield-member-roles`, distinguishes `expression`
receiver selections from `type` and unqualified `symbol` occurrences. Each
observation identifies the exact selected symbol and receiver aggregate, and
links to one physical binding or one compiler macro reference. Common coverage
validation requires all retained member references and the module closure.
An absent observation cannot silently become an empty successful scan.

Eligible symbols are static/shared VAR members, CONST members including nested
enum constants, and selected PROC members without the native METHOD attribute.
The exact overload matters: a type may declare both static and instance
overloads with the same spelling. The selected procedure prototype must exist.
FIELDs and selected instance procedures remain quiet. Native enum owners,
promoted anonymous owners and receiver-to-declaration inheritance are followed
with bounded work. An unrelated receiver refuses atomically. An anonymous
receiver aggregate is excluded using the native ISANON option bit.

No source dot parsing, spelling-based overload choice or address/offset guess
participates in the predicate. Physical binding ranges and compiler macro
origins provide sites, including nested macros, includes and #LINE remapping.
Unlike the upstream checker's macro exclusion, this consumer can safely report
at a compiler-proven invocation site. Sources and suppressions use the common
publication helpers; all findings are staged before publication.

FreeBASIC differs from C++ receiver evaluation. The current parser deletes the
instance expression tree for a static variable, constant or selected static
procedure. The current semantic compiler's native runtime probe independently
confirms three discarded factory receivers and one evaluated instance-method
receiver. The rule advises type qualification but never removes a receiver or
promises equivalent temporary lifetime behavior. The upstream nesting option
only controls its fix and has no purpose in this advice-only implementation.

## Private inputs and exact build

Directory: `C:\fblint\build\static-instance-work`.

- `fb_linter_static_instance.bi`: predicate, native ancestry, physical/macro
  sites and atomic informational publication.
- `static_instance.bas`:18 independently marked sites, plus quiet type,
  unqualified, field and selected instance-overload controls.
- `static_receiver.bas`: deliberately executed bounded receiver behavior probe.
- `static_instance.fbcsem` / `.fbcdia`: one retained real Win64 full model.
- `build_static_candidate.py`: exact include, dispatch, explanation, retention
  and catalogue hooks. Generated routing snapshots must not replace shared files.
- Four `qualify_static_*.py` controllers: native, damaged contracts, live policy
  and source/runtime checks, with image/compiler/receipt overrides.
- `StaticAccessedThroughInstanceCheck.cpp`: unchanged licensed reference.

Existing `bin/fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`,
already supplies every required fact. No compiler change or rebuild was needed.
Bindings-only models cannot qualify this full native rule.

Private image `fb_linter_static_instance_candidate.exe`, SHA-256
`7C95030BDBDCB145B278A5AC768B41A97050502511B55C387BF049F6472ED8F0`,
was built O0/-exx/-mt with zero diagnostics and zero input drift. One fixed
private image is retained; controllers reuse the frozen POSIX helper pool.
The runtime probe uses the compiler checkout prefix for its matching runtime
library layout. Export-only controllers use the existing SDK prefix.

## Focused acceptance

All23 controls pass on unchanged pinned inputs:

- `STATIC-INSTANCE-NATIVE01.json`: nine controls. Exact18-site baseline,
  exact jobs1/4 parity, binary transport, Win32/Win64/Linux, physical remapped
  and included sites, automatic live generation and an empty unit.
- `STATIC-INSTANCE-CONTRACTS01.json`: nine controls. Healthy raw-wire
  roundtrip preserves all18 sites. Missing occurrence, coverage closure,
  macro selection or physical location, invalid role, unrelated native receiver,
  unavailable capability and bindings-only evidence all refuse without findings.
- `STATIC-INSTANCE-POLICY01.json`: three live controls without a supplied
  bundle or `--require-semantic`. Unhonored suppression keeps18 sites; honored
  physical/nested-macro suppressions yield the exact16-site set. Selecting
  another rule produces zero policy findings.
- `STATIC-INSTANCE-SOURCE01.json`: two controls. The current compiler builds
  and runs the receiver probe with the expected result. Installed strict source
  lint covers all three authored FB files with zero findings.

The earlier baseline-only receipt is exploratory and not counted again.
No unrelated broad suite or full compiler build was repeated.

## Integration gates

Adopt the authored consumer, fixtures and controllers. Apply the structured
hooks from `static-candidate-build.json` to the current shared main and
contract-retention function, and add the ID through the catalogue generator.
Include after the assertions/helper surface and dispatch through
`FblintRunContextRule(RunStaticInstanceChecks, FilePath)`.

Qualify the actual combined candidate and installed tool/compiler pair using
these controllers. Preserve capability117 coverage, native aggregate ownership
and physical macro origins. Only then update the upstream inventory row and
durable generator override. This worker claims zero installed closures and no
whole-source or capacity proof.

`STATIC-INSTANCE-READY01.json` pins the accepted inputs. They are frozen for
adoption; there is no shared-source hold.

<!-- end of UPSTREAM-STATIC-INSTANCE-HANDOFF.md -->
