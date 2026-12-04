<!--
    Project: fb-linter
    File: PARAMETER-MODE-CHECKS.md
    Purpose: Describe original formal passing-mode policy and compatibility.
    Responsibilities: Evidence, intentional exclusions and failure behavior.
    This file intentionally does NOT prescribe ABI changes or header parsing.
-->
# Explicit parameter passing modes

FBL-API-002 is opt-in advice for omitted BYVAL/BYREF words on accepted
procedure definitions. The finding states the mode the compiler actually
accepted. Modern FreeBASIC defaults depend on type; legacy defaults can
change through OPTION BYVAL. Advice never assumes VBA's universal ByRef
default and does not change the accepted mode automatically.
It adapts the explicit-mechanism intent of [Rubberduck's inspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ImplicitByRefModifierInspection.cs)
to actual FreeBASIC definitions.

The schema-27 `formal-passing-modes` capability supplies four optional K
properties on each original parser parameter, before canonical signature
merging or callback interning:

| Property | Meaning |
| --- | --- |
| formal-accepted-mode | 1 BYVAL, 2 BYREF, 3 BYDESC, 4 VARARG |
| formal-written-mode | 0 absent, 1 BYVAL, 2 BYREF |
| formal-declaration | Original DCL identity, or 0 when generated and unlocated |
| formal-role | prototype or definition |

Existing formal-span-kind independently marks written parameter membership.
A hidden receiver has no written formal. The declaration reference retains
its actual original parameter, not a replacement canonical G slot. Generated
names retain MR symbol/formal-name invocation origins instead of fictitious
name extents. Physical names with expanded types remain physical observations.
FILE revision verification and LOC bytes take precedence over logical #line
coordinates. Multiple formals on one physical line keep their own columns.
Canonical G/H modes and actual P body ownership independently cross-check
the original receipts before any finding is published.

Prototypes, nested callback signatures, descriptor arrays and ellipses stay
quiet. BYVAL/BYREF are illegal on descriptor-array syntax. Property and override
definition formals follow actual FreeBASIC rules, which differ from VBA's
special property-RHS and event/interface framework behavior. The useful
native adaptation is explicit accepted-mode documentation, not a VBA repair.

No compiler-less approximation or warning-15 line bitset remains. Selected
analysis on an old producer without the capability fails explicitly; a
default unselected run does not require it. Incomplete membership, invalid
modes/owners/occurrences, missing origins and stale source revisions reject
the family atomically. Source verification, work, identity and publication
budgets are shared with the existing compiler-backed policies. Suppressions
are ordinary narrow rule suppressions and there is no automatic fix.

<!-- end of PARAMETER-MODE-CHECKS.md -->
