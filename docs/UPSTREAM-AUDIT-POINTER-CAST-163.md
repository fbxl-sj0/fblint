<!--
    Project: fb-linter upstream audit
    File: UPSTREAM-AUDIT-POINTER-CAST-163.md
    Purpose: Record the useful FreeBASIC pointer-conversion policies and proof.
    Responsibilities: Exact domains, compiler facts, limits and release boundaries.
    This file intentionally does NOT claim pointer safety or approve installation.
-->

# Original pointer-conversion policies, checkpoint .163

Two independent upstream targets are implemented in the canonical `C:\fblint`
tree. Both are enabled by the style profile or explicit selection. Neither
rewrites source or claims that an accepted cast necessarily has undefined behavior.

## FBL-PTR-037: conversion through Any Ptr

An original explicit cast consumes another explicit cast to `Any Ptr`, and
neither the original source nor final result is `Any Ptr`. Native canonical
types recognize aliases and qualifiers, including `Const Any Ptr`. A pointer
to an Any Ptr slot is not the same type as Any Ptr. The inner cast is reported,
including when the final cast produces an integer instead of a pointer.

FreeBASIC sometimes requires this bridge between unrelated UDT pointer types.
The warning asks for review of the representation and pointee/layout contract;
it does not call the bridge redundant or recommend a nonexistent FreeBASIC
`reinterpret_cast`. Already-erased sources, erased final results and a lone
conversion are quiet. Harmless original grouping does not hide a cast chain.

## FBL-PTR-038: nonliteral integer-to-pointer conversion

Native explicit casts and compiler-inserted conversions consume an integral
or enum value instead of an original pointer value. Direct integer literals
are exempt, including nonzero hardware addresses. Native parser observations
and grouping preserve this exemption. Named constants, unary operations and
folded calculations are not relabeled as literals.

Lowered conversion nodes and folded pointer constants cover initializers,
assignments, returns, arguments and optional parameter defaults. Original
pointer arithmetic remains pointer arithmetic even if the backend represents
an address as an integer. Implicit folded null values are null conversions,
not runtime integer-address conversions. A missing original source link is an
analysis failure, not a quiet finding or evidence of safety.

The advice is conditional on C/LLVM optimizer provenance. It does not assert
measured slowdown on GAS or every target. Deliberate integer addresses may be
necessary and can be suppressed with a reason. No pointer reconstruction or
automatic fix is attempted.

## Infrastructure and bounds

The pass reuses schema-27 original expressions, native types, numeric literal
identity, node/source links and verified physical or macro invocation origins.
A native index keeps outer observations instead of earlier literals that share
a folded node. Explicit casts are not reported a second time as implicit casts.
The index is capped at 64 MiB and the transaction at eight million query work
units. Existing source, token and staging limits apply. Handles belong to one
accepted epoch, and every finding is staged before publication. The installed
compiler was reused; no FBC modification or rebuild was needed.

## Qualification

`UPSTREAM-AUDIT-POINTER-CAST-163-QUALIFICATION.json` identifies candidate SHA-256
`76D4C953D7CA3667694D06FDFE5C982ECF3958FDD456709B1A938DD1F2D56A47`.
The source-read boundary had no changes. The focused gate passes 47 cases,
19 independent accepted frontends and two expected native rejections. Four
independent models and four full/off backend emission equalities cover both
Windows and Linux frontends. The explicit fixture has eight erasure bridges,
twelve nonliteral address casts and four literal exemptions; the implicit
fixture has ten conversion sites, one nonzero literal exemption, one optional
default and two original pointer strides. Twelve damaged models refuse without
publishing findings. Selection, configuration, suppressions, non-writing fix
mode, six encodings, includes, macros and four dialects are covered.

The adjacent typed-pointer gate passes all 45 cases on that exact image, and
core CLI passes. Installed lexical review reports zero errors and nine
intentionally unread implicit-fixture results; the production fragment has no
lexical findings. This is not a semantic warning-free claim about test subjects.

The broader default run on the macro-rich fixture encountered the existing
API-expansion invocation-anchor failure. That policy was not changed here.
Default activation is separately proved on a small native cast subject; broad
default/recovery or combined release success is not claimed.

A concurrent worker changed the shared graph reader after this candidate's
source-read boundary. The new cast implementation and its owned shared hooks
still match the tested source pins. Frozen-image qualification is not proof of
the later combined source. Installed images remain unchanged, and native Linux
execution, installation and release are not claimed. The retired E audit tree
remains absent; no replacement tree or binary archive was created.

## Reference designs

LLVM sources and reference tests were reviewed at commit
`590e3356c1cec1d0ef2ede4d2d7211574e97efe4`; immutable source links are in the
qualification receipt. The upstream policies are described in
[casting-through-void](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/casting-through-void.html)
and [no-int-to-ptr](https://clang.llvm.org/extra/clang-tidy/checks/performance/no-int-to-ptr.html).
The implementation uses FreeBASIC facts and advice, not C++ cast spellings or
fixture variable names.

<!-- end of UPSTREAM-AUDIT-POINTER-CAST-163.md -->
