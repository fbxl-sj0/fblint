<!-- Project: fb-linter upstream audit
File: UPSTREAM-CONST-PARAMETER-LANGUAGE-HANDOFF.md
Purpose: Record the native applicability review of declaration-only CONST.
Responsibilities: Original policy, exact native evidence and owner action.
This file intentionally does NOT claim an inventory transition or installation.
-->

# Prototype CONST language review, 2026-10-15

Ready for owner review: classify clang-tidy
`readability-avoid-const-params-in-decls` as not applicable. The tested C++
redundancy does not hold in FreeBASIC. No new diagnostic or shared input change
is required. Current inventory is 600 open, excluding this proposed disposition.

## Original policy and native distinction

The [original LLVM implementation](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/readability/AvoidConstParamsInDeclsCheck.cpp)
selects top-level const-qualified parameters in non-definition declarations.
Its advice rests on that qualifier having an effect only in definitions.
The [upstream tests](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/test/clang-tidy/checkers/readability/avoid-const-params-in-decls.cpp)
distinguish top-level qualification from pointee and reference qualification
and exclude definitions. A textual search for CONST cannot implement this.

FreeBASIC's native hCheckPrototype compares each parameter's full type to the
retained prototype type. Removing CONST from just the prototype or just the
definition is rejected with error 58, parameter type mismatch. This includes
scalar BYVAL and const-pointer BYVAL, not merely reference/pointee contracts.
Keeping matching qualifiers also causes native body writes to be rejected with
error 119. Advising prototype-only removal would therefore break valid programs.

Overload discrimination has a different responsibility and deliberately ignores
some outer qualification. Do not confuse that behavior with prototype/body
equivalence. This review does not claim that CONST always creates an overload.
It also does not invent a new rule for incompatible declarations; the compiler
already rejects them.

## Focused acceptance

`CONST-PARAMETER-LANGUAGE-REVIEW04.json`, SHA-256
`ACD949F869F6A63BBEF44E4AEEE24AB3257B7751C656E055EC36DA2422AA15D3`,
passes with zero pinned-input drift:

- Eight independently accepted models: Linux and Win64 in FB, QB, deprecated
  and FBLite. Native parameter symbols retain qualified dtype masks 523, 555
  and 1067, covering scalar, pointer and reference controls.
- Forty-eight expected rejections. Each dialect tests eight mismatched headers
  (four parameter forms, removal from either declaration or definition) and
  four writes rejected under matching CONST contracts.
- Four native Windows executions verify all four valid calls return 37 through
  explicit failure branches. Linux is frontend/model evidence, not execution.
- The authored fixture passes installed strict static lint: one file, zero
  errors, warnings and informational findings.

Receipts 01 through 03 preserve harness corrections: formal symbol names retain
source case, and native diagnostic wording is Type mismatch and Cannot modify
a constant. These failed harness runs are not hidden or counted as acceptance.

## Stable inputs

Under `C:\fblint\build\const-param-review`:

| File | SHA-256 |
| --- | --- |
| qualify-const-parameter-language.py | 4D7D0E35CD54A201374B225344E0DAA4EDDECDAEFF3CBC1A32CDB44849EB1766 |
| test_const_parameter_contract.bas | 95ACC50AB3BEB47AB83184D8587CEBBBD5AFFF1730F2914CB0295F7B1EBEA720 |

The receipt pins existing producer 17C0FE, the native link compiler, actual
`parser-proc.bas` and `symb-proc.bas`. Qualification scratch files are removed
automatically. Shared compiler/reader/linter inputs and installed images remain
unchanged. No compiler rebuild was performed.

## Owner action

Update this single row and its durable generator override to not applicable.
Use fresh, stale and already-reviewed reducer controls appropriate to an NA
transition. No catalog entry, version change or installed image is necessary.
The disposition is independent of the const-array review and RUF050 handoff.

Suggested rationale: FreeBASIC requires parameter CONST to match between a
prototype and definition, including top-level BYVAL qualification. Native
controls in all four dialects reject removal from either header and reject
writes under matching CONST contracts. C++ declaration-only qualifier erasure
and the resulting removal advice do not apply.

<!-- end of UPSTREAM-CONST-PARAMETER-LANGUAGE-HANDOFF.md -->
