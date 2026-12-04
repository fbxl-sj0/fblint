<!--
    Project: fb-linter
    File: PARAMETER-BYVAL-POLICY.md
    Purpose: Explain the compiler-backed scalar input-parameter recommendation.
    Responsibilities: Selection, native proof, exclusions and qualification limits.
    This file intentionally does NOT promise that changing an interface preserves callers.
-->

# Scalar input parameters

Select `FBL-API-026` to review scalar `ByRef` parameters that have only observed
value reads. The rule is advisory and disabled in ordinary profiles. It offers
no automatic fix. Changing `ByRef` to `ByVal` changes an interface and can replace
a live view of caller storage with a snapshot, so callers require review.

The implementation uses actual defining formal and body-variable identities,
compiler-selected argument modes, complete binding and macro-reference records,
and native operand ownership. Direct and compound writes use the compiler's
explicit source-write observation, which survives lowering into self-modifying
operators. A native value read first dereferences the caller's parameter slot;
direct forwarding of that slot to another `ByRef` formal does not qualify.

Numeric, Boolean, enum and pointer inputs qualify. A pointer value may be used
to write its pointee: that does not replace the pointer parameter. An unused
scalar input also qualifies. Unknown uses, parameter-address escapes, reference
aliases, `ByRef` returns and forwarding to any `ByRef` formal remain quiet.
Source-level and native reference totals must agree, so erased or unevaluated
references cannot produce an unsupported recommendation.

Arrays, strings and aggregates are excluded. Their value-copy behavior needs a
separate cost and representation policy. External/exported, virtual, overriding,
address-exposed and opaque-body procedures are excluded because their interface
or effects cannot be justified by this body-local review.

Missing write observations, required capabilities, invalid contracts or stale
physical sources prevent publication. Work and publication limits are bounded,
and findings are staged before publication to avoid a partial result on failure.
Suppression, ignore, includes and source encodings use the normal finding path.

The upstream reference is Rubberduck's
[ParameterCanBeByVal implementation](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ParameterCanBeByValInspection.cs).
This FreeBASIC analogue remains a partial inventory entry: string inputs,
coordinated related interfaces and non-native reference cases need further
implementation before the whole useful target can be counted complete.

Checkpoint `.164` records focused rules, independent native facts, saved-model
refusals and serial/four-job ordered parity. Disabling context caching preserves
the same complete findings but changes their grouping in a root-plus-header run.
The shared FBL310 recovery regression also prevents a combined release claim.
The installed executables are unchanged.

<!-- end of PARAMETER-BYVAL-POLICY.md -->
