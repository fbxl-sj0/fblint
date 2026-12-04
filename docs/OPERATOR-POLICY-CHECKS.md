# Operator-overload restriction

FBL-DESIGN-011 is enabled only by explicit selection. It applies a project
restriction to source-defined `Operator` overloads in the accepted translation
unit. An overload is valid FreeBASIC; this warning does not assert a defect.

```powershell
fb_linter.exe --select FBL-DESIGN-011 --require-semantic program.bas
```

The compiler supplies canonical procedure identities, procedure kind, operator
kind, origin, parameter slots and resolved types. A prototype and its body count
once. Distinct overloads remain distinct. Visibility and include files do not
exempt an API: selecting this restriction means reviewing included declarations
as well as locally implemented ones. Default, strict and style profiles are
unchanged.

Same-type UDT `Operator Let` copies are exempt, including const parameters and
resolved type aliases. A `Let` accepting a different type or a pointer is not a
copy exception. A `BYDESC` array retains its element type, but is not a scalar
copy and is not exempt. Compiler-created operators, constructors, destructors, ordinary
overloaded functions and built-in operator uses are not candidates.

This adapts [clang-tidy's fuchsia-overloaded-operator check](https://clang.llvm.org/extra/clang-tidy/checks/fuchsia/overloaded-operator.html).
Its copy/move assignment exception becomes FreeBASIC's same-type `Let` copy
exception; FreeBASIC has no separate move-assignment operator. `New`, `New[]`,
`Delete` and `Delete[]` are not blanket exceptions. The FreeBASIC policy also
includes `Operator Cast` and iterator operators because these are explicit
operator declarations in this language. No overload is automatically rewritten
to a named routine.

## Locations and safety

Fresh, compiler-mapped declaration keywords are preferred. When a wholly
generated body has no declaration extent, its compiler-owned procedure block
and macro ancestry supply the physical invocation anchor. Source files are
checked against their exported byte length and digest, and spelling is checked
using the source's declared encoding. Reporting columns count UTF-16 code units,
not UTF-8 bytes or host-wide characters.

A wholly generated prototype may have a canonical operator contract but no
exported declaration or body anchor. It still produces a warning at line and
column zero, explicitly stating that its location is unavailable. Its
model-local identity distinguishes otherwise indistinguishable unlocated
overloads. The root path identifies the analyzed translation unit, not a claimed
declaration file. Such findings cannot consume a line suppression; use a global
rule exception or supply a compiler export with an actual declaration site.

All findings are staged before publication. Source verification, ownership,
work-limit or retention failures produce an analysis failure, not a successful
empty result. Disabling semantic analysis explicitly disables the rule. The
pass owns its arrays and does not reuse shared alias or metric scratch tables.
The current compiler's `compiler` origin label can also mean that a generated
declaration has no usable extent. It is not treated as proof of synthesis.
The pinned compiler synthesizes only same-type `Let` operator contracts, which
are excluded by their resolved copy signature; runtime-owned contracts are
excluded independently. This distinction prevents nested macros from being
silently omitted.
Six source encodings and Windows/Linux frontends are covered by the dedicated
tests. A cross-target frontend test is not execution of a Linux binary.

<!-- end of OPERATOR-POLICY-CHECKS.md -->
