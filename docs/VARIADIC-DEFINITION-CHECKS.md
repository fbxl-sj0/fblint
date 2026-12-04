<!--
    Project: fb-linter interface policies
    File: VARIADIC-DEFINITION-CHECKS.md
    Purpose: Describe the compiler-backed policy for defined variadic interfaces.
    Responsibilities: Selection, linkage, source evidence and deliberate controls.
    This file intentionally does NOT recommend an automatic ABI migration.
-->
# Defined variadic interfaces

FBL-API-023 is a style or explicitly selected review policy. It warns when a
source-owned Sub or Function actually has a body and its final compiler parameter
slot is the untyped `...` marker. Strict and portable defaults stay quiet.

```text
fb_linter.exe --select FBL-API-023 --require-semantic project.bas
```

The advice is to review typed overloads or an explicit array contract. Neither
is an automatic replacement for a variadic ABI. Intentional APIs can use the
ordinary narrow rule suppression. There is no signature edit or autofix.

## Linkage is not calling convention

`CDecl` controls calls, but does not establish an `Extern "C"` interface. An
explicit `Alias` does not prove foreign language linkage either. An ordinary
BASIC definition using either still belongs to this policy.

The compiler supplies its accepted symbol linkage through an optional schema-27
`K symbol <id> procedure-linkage <value>` fact and per-module `procedure-linkage`
capability. Values are `basic`, `c`, `windows`, `windows-ms`, `c++`, `pascal` and
`rtlib`. This observes the canonical declaration, including a prototype whose
later body is written outside its Extern block. It does not reparse Extern text.

C, Windows, Windows-ms and rtlib interfaces are deliberately exempt. Ordinary
BASIC, C++ and Pascal linkage remains eligible. Prototype-only imports, callback
signatures and fixed typed or array contracts are not defined variadic routines.
Inactive source, comments and strings do not establish a definition.

Automatic style advice is skipped when the compiler or the optional linkage
capability is unavailable. Explicitly selecting this rule, or requiring semantic
analysis, reports that missing evidence as an operational failure. Damaged
accepted facts still fail atomically rather than producing partial advice.

## Evidence and bounds

P body records, F signatures, G slots, canonical H identities and actual T owners
establish the candidate. The rule stages all findings before publication. Missing
or contradictory linkage, damaged identities, incomplete slots, missing source
receipts, changed files and cyclic ownership fail the family without publishing
partial findings.

Mapped LOC declaration ranges provide physical header anchors. They are not
claims that the entire header is one editable token. A wholly generated header
may have no DCL range; its actual MR declaration origin follows real MI ancestry
to a verified physical macro invocation. Names are never fabricated from P's
logical debug filename or a later `#Line` value.

The shared source receipt limit is 4,096 files and 64 MiB. Canonical traversal,
slot walks, matching and publication share an eight-million-unit work budget.
The new compiler fact is optional within schema 27; older clients still accept
it, while this rule refuses an old producer that cannot establish the distinction.

The implementation corresponds to the useful FreeBASIC behavior of
[modernize-avoid-variadic-functions](https://clang.llvm.org/extra/clang-tidy/checks/modernize/avoid-variadic-functions.html)
and its [cert-dcl50-cpp alias](https://clang.llvm.org/extra/clang-tidy/checks/cert/dcl50-cpp.html).
C++ parameter-pack advice is not transferred to FreeBASIC.

<!-- end of VARIADIC-DEFINITION-CHECKS.md -->
