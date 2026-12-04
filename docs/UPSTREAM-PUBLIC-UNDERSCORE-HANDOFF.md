<!-- Project: fb-linter upstream audit
File: UPSTREAM-PUBLIC-UNDERSCORE-HANDOFF.md
Purpose: Resolve the applicability of Rubberduck's public underscore inspection.
Responsibilities: Original predicate, native proof and an owner-only disposition.
This file intentionally does NOT add a naming rule or change shared inventory.
-->

# Public underscored members, 2026-10-15

Ready for owner review: classify Rubberduck
`UnderscoreInPublicClassModuleMember` as not applicable to native FreeBASIC.
One target is ready, not closed. The authoritative inventory is still590 open.
There is no new diagnostic ID and no tool rebuild or installation.

## The original failure is not a generic naming preference

The [pinned original inspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/UnderscoreInPublicClassModuleMemberInspection.cs)
selects public or implicitly public class-module members containing an
underscore. It excludes event handlers and interface implementations. Its
reason is a VBA interface implementation restriction: an underscored member
can prevent another class from implementing that public interface. A
PascalCase preference is the suggested remedy, not independent evidence of
a naming defect in every language.

The existing deferred rationale describes a convention and requests a
configurable analogue. That does not capture the upstream compatibility
failure. A configurable ban on underscores would be a separate style policy;
it is not required to complete this target.

FreeBASIC's current lexer accepts underscores as ordinary identifier
characters. `symbols/symb-proc.bas` resolves a derived method by the exact
base-member name and compatible signature, then reuses its virtual-table
slot. It does not split an interface-prefixed implementation name on an
underscore. The accepted fixture demonstrates this for a public abstract
subroutine, two function overloads and both property accessors. A public
underscored field is also accessed successfully.

`IMPLEMENTS` is reserved in `symbols/symb-keyword.bas`; do not confuse this
with a working VBA implementation statement. The native refusal control
tries the statement inside the derived type and verifies its rejection.
Supported native abstract-base implementation and actual polymorphic
execution are the positive controls, not that syntax rejection alone.

This disposition does not claim that foreign consumers have no naming
constraints. A project exporting a COM/type-library interface for VBA clients
can have additional external contracts. Such a contract must be established
explicitly; an ordinary public FreeBASIC TYPE member is not evidence of VBA
class-module exposure. No existing external-ABI or identifier rule changes.

## Focused evidence

`PUBLIC-UNDERSCORE-REVIEW03.json` passes eight focused controls:

- Three independently validated full native models: Linux, Win64 and Win32.
  Each preserves both underscored type identities and ten distinct canonical
  member identities, including overload and getter/setter pairs. Repeated
  prototype/definition observations are deduplicated by symbol identity.
- One warning-enabled, runtime-checked native Win64 build and real execution
  using existing `C:\FreeBASIC\fbc64.exe`. Six value/status checks exercise
  the abstract-base pointer, both function overloads, both property accessors
  and concrete-field visibility. It prints PUBLIC_UNDERSCORE_NATIVE_OK and
  exits zero. Linux/Win32 model export is not native execution on those OSes.
- Two negative compiler controls change the derived member's name or
  overload signature. Both diagnose that no virtual method is overridden.
  This demonstrates that the positive fixture really depends on correct
  implementation binding.
- One native rejection of the VBA `Implements` statement.
- One installed strict source-only lint of the authored fixture: one file,
  zero errors, zero warnings, zero informational findings. This is not a full
  semantic lint of the linter source.

REVIEW01 records an initial harness error that counted repeated T observations
as separate declarations. REVIEW02 accepted all three models but could not
link with the semantic producer's distribution layout: it sought the runtime
linker script under lib/freebasic/win64 rather than the installed lib/win64.
Those attempts are not passing qualification. REVIEW03 uses the already
working native build compiler for executable proof; no unrelated installation
or compiler rebuild was attempted to repair the layout.

All47 final qualified input pins were checked again with zero drift. The
installed linter BD09C9B7 and semantic producer B73CDB58 remain unchanged.
Only the two small authored inputs below remain in the review directory;
temporary C, object, model, diagnostic and executable files were removed
automatically from the controller's owned scratch directory.

## Frozen inputs and owner action

Under `C:\fblint\build\public-underscore-review`:

| File | SHA-256 |
| --- | --- |
| test_public_underscore.bas | 7C85445AFD107ED199E9D2FDF7572CE95EF68FD4338E434B29A90EBA4EC6A5B1 |
| qualify-public-underscore.py | 4D0142319173AECE4251D69EA79F4B07C10905B34524A168D114F4DD3A9342F8 |

Final receipt SHA-256:
C300E9FFA21A7CD26EC667F9F5B46BB37974F4F32FE005FC1F2A81A9CE4F4C4A.
Pinned upstream source SHA-256:
D5CDA27AC1B6E357763F10166E9129154AF054840BF508622DAA6F404A7D8F6B.

The reusable controller accepts `--compiler`, `--native` and `--image` so the
owner can use the combined qualified pair without rebuilding any tool. It
never builds or replaces the supplied linter image.

After accepting the disposition, change only the exact Rubberduck inventory
row and add the durable late `Add-ReviewedUpstreamDisposition` override with
`-RefreshDisposition`. Keep FblintRule empty. Use this rationale:

> Rubberduck prevents VBA public class-member underscores from making an
> interface unimplementable. Native FreeBASIC accepts these identifiers and
> resolves abstract/virtual overrides by exact member name and signature;
> qualified function, subroutine and property dispatch succeeds. There is no
> corresponding VBA interface-name transformation in native TYPE inheritance.
> A configurable underscore ban would be a distinct style policy, not this
> inspection. Foreign ABI naming constraints require a separate contract.

`PUBLIC-UNDERSCORE-READY01.json` supplies the exact target identity for the
existing `audit-tools/check-reviewed-inventory.ps1` fresh/stale/already-mapped
reducer controls. Pass an empty mapping value and not-applicable disposition
for `Rubberduck:UnderscoreInPublicClassModuleMember`. The owner alone applies
that inventory/generator update. It would reduce590 to589, not by the number
of tests, and requires no binary promotion. STR-028/LOOP-024 handoffs and the
current combined qualification inputs stay frozen and unchanged.

<!-- end of UPSTREAM-PUBLIC-UNDERSCORE-HANDOFF.md -->
