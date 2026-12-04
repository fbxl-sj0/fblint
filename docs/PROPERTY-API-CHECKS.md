<!--
    Project: fb-linter API policies
    File: PROPERTY-API-CHECKS.md
    Purpose: Document the compiler-owned public property read-interface check.
    Responsibilities: Evidence, language adaptation, safe controls and limits.
    This file intentionally does NOT prescribe automatic public API changes.
-->
# Public property read interfaces

`FBL-API-019` is an opt-in API design warning. Select it explicitly or use the
style profile. It checks public setters, not private/protected implementation
helpers. Neither the portable nor strict profile enables it by default.

The rule uses canonical schema-27 procedure ownership, accessor kind,
visibility and caller-supplied parameter slots. A setter's final parameter is
the value; preceding parameters describe the index. Hidden receivers do not
count. Prototype/body observations share one identity, and setter overloads
with the same index contract produce one warning rather than one per value
type. Only a property getter can satisfy the read interface: an ordinary
function or another property with a nearby name is not a getter.

Public getters must belong to the same actual property group. FreeBASIC does
not automatically combine a derived setter with its base property's getter.
The native fixture observes reads through an unchanged inherited property
and through an explicit base view. A direct read through the child that
declares only a setter fails with the compiler's missing-getter error. An
unmodified inherited write-only property is diagnosed at its defining owner,
not repeatedly for every child.

Scalar and indexed accessors are separate read interfaces. A scalar getter
does not satisfy an indexed setter. An integer-index setter and a string-index
getter are not interchangeable; the regression also asks the real compiler
to reject that client read. Actual parameter modes, canonical types and
descriptor information are retained, not parsed from declaration text.

## Safe controls

The setter value type and getter return type may deliberately differ. Such a
conversion property is not declared write-only. Builtin numeric index
conversions, string-family conversions, BYVAL/BYREF scalar forms and BYREF
returns are not automatically treated as mismatched read interfaces.

Private/protected getters do not provide a public read interface. Private
setters and getter-only properties are outside this policy. Preprocessing,
included declarations and expanded interfaces use actual accepted compiler
symbols; inactive declarations do not count.

The original validated declaration binding anchors a warning, preferably at
the prototype rather than a later body. No ASCII name extraction is required,
so encoded headers and non-ASCII prefixes keep their coordinates. An expanded
setter without a declaration site uses its owning type, explicitly noted in
the message, or an honest root line/column-zero finding if neither site exists.
Source-local suppressions use decoded lines and included findings are deduped.

No property, type, conversion or public signature is rewritten. An intentionally
action-like API may be left as-is with a justified local suppression. Whether
to expose a getter or use a named method remains the author's decision.

## Coverage limits

This is a conservative API policy, not a complete hypothetical-call resolver.
Non-identical UDT, pointer, callback and other complex index signatures can
involve conversions, inheritance, access rules or overload ambiguity. When
those facts do not prove a missing public read interface, the rule stays quiet.
The current compiler also accepts some descriptor-index declarations whose
ordinary property invocation is rejected; declaration metadata alone does
not prove those calls usable. Full index callability needs a compiler-owned
lookup/conversion receipt before these gaps can be closed.

Consequently the Rubberduck `WriteOnlyProperty` adaptation is recorded as
partial, not mapped. The implementation covers the proven useful FreeBASIC
cases without claiming every overload/conversion outcome. A matching getter
is not a promise that every expression can call it.

Validated schema-27 contracts from the known producer are required. Optional
style checks remain quiet when the compiler is unavailable. An explicitly
selected enabled API check fails operationally when its facts are unavailable;
`--no-semantic` intentionally disables it. Missing, malformed, legacy,
unknown-producer and nonzero-exit transports are tested without invented APIs.

`test_property_api.ps1` checks exact sites and counts, six root/header encodings,
Windows/Linux frontend models, suppression use and observed native behavior.
The upstream policy comes from the [Rubberduck inspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/WriteOnlyPropertyInspection.cs).
FreeBASIC-specific ownership, visibility, overload and conversion behavior
comes from the local compiler and real fixtures, not a VBA syntax translation.

<!-- end of PROPERTY-API-CHECKS.md -->
