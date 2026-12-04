<!--
    Project: fb-linter upstream rule audit
    File: UPSTREAM-CALL-AND-MESSAGE.md
    Purpose: Describe the FreeBASIC adaptation of LLVM CallAndMessage checks.
    Responsibilities: Record semantics, conservative boundaries and evidence.
    This file intentionally does NOT claim installation or full-tree release.
-->

# LLVM CallAndMessage adaptation

Checkpoint `.187` adapts the useful native-language behavior of LLVM's
`clang-analyzer-core.CallAndMessage` checker to compiler-owned FreeBASIC facts.
The reviewed source is pinned at LLVM commit
`35a10827d093d5890948c9ac362ac546464a67bc`.

## Implemented behavior

`FBL-PTR-040` handles the upstream `FunctionPointer` and `ParameterCount`
checks. It reports an indirect call when path-sensitive compiler control flow
permits a null or explicitly uninitialized procedure pointer, or when an exact
cast target requires more arguments than the call supplies. Required versus
optional parameters come from compiler ABI records. Assignments, branch joins,
loops, guards, `IIf` values, no-return edges, raw zeroing, macros and included
sources are handled without guessing source names.

The existing `FBL-PTR-001` rule now covers the native portion of
`CXXThisMethodCall`. Direct method calls carry an implicit receiver that does
not appear as an ordinary dereference in the executable tree. The new receiver
flow follows that hidden argument and reports a compiler-proven null local at
the physical call site. Virtual calls remain covered by the established
pointer-dereference path.

The existing `FBL-INIT-001` rule now covers scalar `CXXDeallocationArg`,
`ArgInitializedness` and `ArgPointeeInitializedness` behavior. It detects an
explicit `Any` local read by `Delete` or `Delete[]`, a scalar passed by value, a
const reference, or a pointer-to-const input. Mutable output arguments remain
opaque because the callee may initialize them.

`FBL-INIT-003` provides field-sensitive initializedness for plain records
passed by value or to const inputs. It expands compiler-declared field order,
tracks scalar leaves through branches, loops, assignments, whole-record copies,
`IIf`, `Clear`, `memset`, `memcpy` and `memmove`, then names the first field
whose `Any` data can reach the call.

Pointee checking also recognizes one deliberately narrow local alias form:
one pointer initialization from `@target`, one dominated call use, an exact
compatible base type and no copy, comparison, reassignment, mutable call or
ByRef escape. This covers ordinary immutable local aliases without turning an
address-taken variable into a generally safe value. Scalar and plain-record
targets use the same initializedness engines as direct arguments.

Objective-C message behavior has no FreeBASIC equivalent and is not mapped.

## Conservative boundaries

The checks require current schema-27 compiler identities, bindings, source
locations, control-flow edges and formal ABI records. Missing or contradictory
evidence produces an operational refusal, never a source-spelling fallback.

Procedure-pointer analysis is limited to exact local scalar identities.
Aggregate-held callbacks, unknown aliases and integer-erased targets are left
opaque. Arity checking requires an exact procedure target with a compatible
compiler signature.

Pointee aliases outside the single-definition, single-use local form are also
opaque. Dominance must be established from compiler control flow. A second use,
copy, comparison, reassignment, unknown transfer or mutable escape deliberately
ends the proof.

Record analysis accepts only finalized plain-record layouts. Unions, arrays,
inheritance, bitfields, virtual or managed layouts, special lifecycle behavior
and address escapes are excluded. Expansion is bounded to 64 scalar leaves per
type and 4096 leaves for one analysis. Invalid field order, owner, offset,
extent or overlap evidence refuses the record rule atomically.

None of these diagnostics offers an automatic rewrite. A safe replacement
depends on program ownership, initialization policy and ABI intent.

## Qualification

`test_indirect_call_semantics.ps1` passed 54 cases on private candidate
`C6DE7378A7C33C0F1CEDBAAF1F5915354C7CDBE4ED0A374597BDBC5D563FC3B2`:

- 65 exact focused sites across ten fixtures;
- five portable sites on Windows gas, Windows gcc and Linux x86-64 gcc;
- scalar and record pointee-alias positives plus initialized, copied,
  compared, reassigned, mutable, repeated-use and ByRef controls;
- all six supported source encodings on both Windows and Linux;
- independent selection of all four participating rule IDs;
- ignore, line suppression, semantic-off and non-writing dry-run behavior;
- byte-identical ordered CSV output with one and four workers;
- unchanged frontend output with semantic export enabled and disabled;
- independent Python reads of three portable models and one macro model;
- genuine model replay and 13 compiler, transport, damaged-fact or truncation
  refusals, with no partial findings for the affected rule.

The same candidate passes 23 definite-initialization cases with 18 exact sites,
26 null-pointer-flow cases with 15 exact sites, 35 heap-lifetime cases and 48
legacy memory cases. Strict no-semantic self-lint of both implementation
modules plus the portable, pointee-alias and initializedness fixtures reports
zero errors and zero warnings.

Checkpoint `.193` also restores the shared product gate around this candidate.
With audit compiler
`38B137B475A13E6F0CDD697AA1AA0B0B2DCAF159C2F39A3937B1F3ABC874526D`,
the product CLI accepts structured diagnostics and publishes one FBL310 at the
compiler-owned line and column with `MISSINGSEMANTICNAME` in its message. The
stale installed compiler has no physical point for that record, so the linter
now returns an explicit analysis failure instead of a false clean result. The
isolated rule contract passes eight valid, malformed and selection-boundary
cases. The compiler producer regression passes 24 cases and its independent
reader mutation gate passes 110 cases.

The evidence is stored in
`UPSTREAM-AUDIT-CALL-AND-MESSAGE-187-QUALIFICATION.json`. This work did not
replace the normal `fb_linter.exe`, the installed compiler or the audit
compiler. It also made no compiler-source edit; the current dirty fbc tree
already contained the qualified physical-location export and its producer
regression. Shared integration and combined release qualification remain open
while other workers own overlapping dispatcher, catalog and inventory
surfaces.

<!-- end of UPSTREAM-CALL-AND-MESSAGE.md -->
