# FreeBASIC unused RAII feasibility handoff

Status: not applicable to direct FreeBASIC construction. The private
`FBL-LIFE-003` proposal is withdrawn and the hard-worker reservation is
released. No linter rule or compiler extension is justified.

Upstream rule: clang-tidy `bugprone-unused-raii` at LLVM revision
`5d85b8770a6d322645b982948a10ba99f79d759d`.

## Upstream predicate

The pinned checker matches a `CXXConstructExpr` or
`CXXUnresolvedConstructExpr` whose direct parent is a compound statement and
whose constructed record has a non-trivial destructor. It ignores macro
expansions and the final expression in the surrounding compound statement.
The proposed repair gives the constructed object a name so that its lifetime
extends to the block exit.

The original LLVM test contains `Foo f();` followed by `f();` as a deliberate
quiet control. A discarded Function result is therefore outside this rule,
even when the returned object is destroyed at the end of the statement.

Pinned upstream UTF-8 content hashes are:

- `UnusedRaiiCheck.cpp`:
  `6A3C2D19A9A86DD68350A0BB3E06577EECF32E1CA0D0C460123911661096FB47`;
- `UnusedRaiiCheck.h`:
  `76FCBC9DD69998CE8B2B8BB32B39EAC8F666995CD246B8695EDD07673FDCC7D4`;
- `unused-raii.cpp`:
  `DDA11562D20F7D0EC1FB6EB1F0C9CE7463640D1DA0F523E794AC5169244D7A07`.

## FreeBASIC language boundary

Modern FreeBASIC accepts explicit UDT construction only where the constructed
value is consumed. A direct construction cannot be used as a discarded
statement. The native compiler and the current B73 semantic compiler both
reject all of these forms with error 24, `Invalid data types`:

```freebasic
ProbeGuard("bare-type")
Type<ProbeGuard>("generic-type")
(ProbeGuard("parenthesized"))
ProbeGuard()
Type<ProbeGuard>()
```

The accepted controls prove the distinction:

- a discarded `MakeGuard()` Function result is constructed and destroyed
  before the next statement;
- a member Sub call, `With` value, argument temporary and member read consume
  the temporary and destroy it after that consuming statement;
- a named object remains alive through the following statement and is
  destroyed at scope exit.

The B73 model for discarded `MakeGuard()` contains exactly one explicit
temporary-construction observation, at the `Return ProbeGuard(...)` inside the
Function. It does not mislabel the discarded call site as direct construction.
This matches the compiler grammar and LLVM's explicit `f();` negative.

## Focused evidence

`build/unused-raii-work/qualify_unused_raii_feasibility.py`, hash
`B382FEB405DB47F69CD6141DA41FC616B033AAB58315C293563550013F9C4725`,
reproduces the matrix in one bounded temporary directory. It passes 20 native
compile/runtime cases across O0 and O3 plus six semantic cases. Runtime output
proves immediate versus scope-exit destruction order. Temporary products are
removed by the controller.

The controller receipt is
`build/unused-raii-work/UNUSED-RAII-FEASIBILITY01.json`, hash
`D2A76C4FE316F9D4CDC98B5E111DA620B316558C5AA0ABDD263F5F883FFCCE42`.
The primary matrix source is
`build/unused-raii-work/unused_raii_syntax_matrix.bas`, hash
`2BD7553C3A18DEECF9317EB425B5CFAC87D82F1D1E5E9B810C7A22A0FC58DC9A`.

An earlier independent peer probe named `raii_probe.bas` was already present
in the private directory and was not modified. A guarded cleanup of my ad hoc
manual compiler products was rejected before execution by command policy. The
retained products are under one MiB and are not build inputs.

## Disposition

Do not add `FBL-LIFE-003`, a catalogue entry, dispatcher hook, compiler fact or
automatic rewrite for `bugprone-unused-raii`. Mapping the legal discarded
Function-result form would contradict the upstream test and would create a
different FreeBASIC policy. That separate proposition may be audited later
under its own identity if real code demonstrates value, but it must not be
counted as this clang-tidy rule.

Dedicated integration owns the inventory and generator disposition. This
handoff claims no inventory closure, combined-tool acceptance, installation or
release credit. No shared linter, compiler, reader, catalogue, version, build
or installed input changed.

<!-- end of UPSTREAM-UNUSED-RAII-FEASIBILITY.md -->
