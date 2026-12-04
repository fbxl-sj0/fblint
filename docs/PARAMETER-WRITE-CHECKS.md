<!--
    Project: fb-linter input policy
    File: PARAMETER-WRITE-CHECKS.md
    Purpose: Describe compiler-owned assignment to BYVAL input copies.
    Responsibilities: Native policy, semantic proof, exclusions and compatibility.
    This file intentionally does NOT claim alias analysis or propose ABI rewrites.
-->
# Assigned BYVAL parameters

FBL-DATA-004 reports a definition parameter whose accepted BYVAL local copy is
written by the program. It is an advisory input-use policy, enabled by explicit
rule/category selection. Existing programs, defaults and calling conventions
are unchanged. The rule has no autofix and does not recommend automatically
changing a parameter to BYREF.

The underlying inspection checks whether a by-value parameter has an
assignment reference. Its implementation has no private-only or framework
exemption. [Rubberduck's pinned implementation](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/AssignedByValParameterInspection.cs)
provides the source policy, not a parser for FreeBASIC.

## Compiler proof

Original formal-mode receipts identify the actual definition parameter and
its accepted mode. Canonical G/H signature records identify the body variable
after prototype merging; P records establish its real procedure body. This
works for public, private, member, foreign and generated definitions, including
type-dependent modern defaults and OPTION BYVAL in legacy dialects.

Schema 27 adds optional `for-counter-writes` and `direct-source-writes`
capabilities. The latter accompanies explicit `direct-source-write=0/1`
variable properties, including complete no-write observations for live
parameter slots. The flag describes a direct parser-observed destination, not
an occurrence count. A missing property is not interpreted as zero.

Assignments and compound assignments, FOR initialization, SWAP, READ, INPUT,
LINE INPUT, GET destinations and byte-count outputs, MID and LSET/RSET retain
their write observations before runtime or temporary lowering. A runtime
BYREF argument can therefore coexist with a proven language-level write.
Arbitrary application BYREF calls do not establish that proof.

Generated identifiers can have only a logical point. They still contribute
the actual variable write without acquiring a fabricated editable B range.
String parameter copies may use an implicit compiler dereference; that is
distinguished from an explicit write through a pointer. FOR's written counter
is an initialization write. Its incoming value is not read by the generated
loop scaffolding; bounds, steps and written body reads retain their own roles.

## Boundaries

Writing a pointer target, field or indexed element does not replace the
containing parameter variable. Descriptor arrays, BYREF slots, prototypes,
callback signatures, hidden receivers, inactive branches and uninvoked macro
definitions do not become findings. Alias, assembly and external-call effects
are not inferred. FreeBASIC rejects a BYREF variable as a FOR counter; this
grammar remains unchanged and has its own rejection control.

Every accepted model must have the required optional capabilities and
consistent original, canonical and body-slot receipts. Fresh captured FILE
digests are verified even for a no-finding result. Original physical names
or real MR invocation anchors supply the reporting location, including
includes, continuations, logical #Line remapping and supported encodings.
Publication is atomic under the shared identity, work and source-size bounds.
Missing, stale, malformed or unsupported selected evidence fails analysis;
compiler-less execution stays quiet rather than reviving the retired parser.
Narrow source suppression applies at the verified parameter or invocation.

Run `test_parameter_writes.ps1` against both chosen product paths. Native
Windows controls verify unchanged caller values; Linux model tests are
frontend evidence, not native Linux execution. Full aggregate qualification
is a separate gate and is not implied by this focused suite.

<!-- end of PARAMETER-WRITE-CHECKS.md -->
