# FBL-STR-036 redundant String pointer round trip handoff

Project: fb-linter upstream rule audit

File: `UPSTREAM-REDUNDANT-STRING-CSTR-HANDOFF.md`

Purpose: Transfer the private hard-rule implementation of clang-tidy
`readability-redundant-string-cstr` to the dedicated integration task.

Responsibilities: Define the proven FreeBASIC analogue, safety boundary,
artifacts, qualification evidence and conflict-safe adoption procedure.

This file intentionally does not adopt shared source, install a binary, claim
combined qualification or expand the rule to assignments and operators.

## Result

Private explicit analyzer rule `FBL-STR-036` is ready under
`C:\fblint\build\redundant-string-cstr-work`.

The rule reports a physical actual argument of the form `*StrPtr(Value)` or
`*SAdd(Value)` only when the compiler selected a source-defined BASIC procedure
body and a native dynamic `String` formal. It proves:

- the selected direct callee and exact formal ordinal;
- a source-owned `ByVal` or `ByRef` dynamic `String` formal;
- the original written argument rather than a lowered argument temporary;
- one unary pointer dereference;
- a compiler-recorded `strptr` address operation;
- the exact dynamic `String` descriptor expression and bound symbol;
- matching dtype, subtype, statement, module and physical source ranges;
- a physical source call with no source-call macro reference.

The rule stays quiet for direct String arguments, pointer formals, fixed String,
ZString and WString storage, pointer arithmetic, explicit pointer casts,
assignment-only round trips, bodyless C declarations, generated arguments,
generated whole calls, suppressions and incomplete links.

## FreeBASIC safety difference

A FreeBASIC dynamic `String` carries an explicit length and can contain embedded
NUL bytes. Dereferencing `StrPtr` or `SAdd` reconstructs a ZString value, so a
subsequent conversion back to `String` can truncate at the first embedded NUL.
The diagnostic therefore says to pass the original String to preserve its full
length. No automatic rewrite is registered.

This differs from clang-tidy's C++ fix path. The implementation deliberately
keeps the useful review while refusing to perform a source edit whose behavior
could differ on embedded-NUL data.

## Compiler facts

Existing schema 27 facts are sufficient:

- `procedure-linkage`
- `formal-passing-modes`
- `procedure-typing-inputs`
- `selected-call-argument-inputs`
- `source-call-bindings`
- `source-call-macro-references`
- `parsed-pointer-addresses`
- `parsed-pointer-dereferences`
- `parsed-expression-origins`
- `bound-expression-symbols`

No FBC source or compiler binary changed. The qualified semantic producer is
`A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`.

## Upstream reference

The pinned LLVM revision is
`dc3e2624849a453d7961384d9dd2cb07a38e29dd`. The local reference set includes
the checker source/header, four upstream test files, rule documentation and
LLVM license. `UPSTREAM-REVISION.json` has SHA-256
`9402A89EF5475189B9640E18255BECFAAAAA5D77DD3EEDC0A43F6279FEA3CA71`.

The checker source hash is
`9D6DAAB68CDF64B2B0B52535BC99DFD1B381C3EF8D7BFEEFD0E164C9FA400415`.

## Private candidate

- executable:
  `compile\fb_linter-redundant-string-cstr.exe`
- executable SHA-256:
  `DF7E5B5263AD7E7EC1B46C83845B91F7A5DFE707CC7968A1DD58856713DFE0B5`
- implementation:
  `candidate\src\fb_linter_redundant_string_cstr.bi`
- implementation SHA-256:
  `67AAEE6AD926320A59B3DAD0CECD7965D615978D1C0A3DF49B0AF9F728583D7C`

The installed linter remained unchanged at
`6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`.

## Qualification

`QUALIFICATION.json` records 23 passing focused cases and has SHA-256
`2DD18CA16F419612706B7980B8EBADD53B2950B4A13BB9CEE698F74CCC980AFF`.

Covered cases:

- four exact ByRef/Const/formal/field positives;
- both `StrPtr` and `SAdd` with a `ByVal String` formal;
- the complete negative-control set;
- macro exclusion and line suppression;
- exact physical include attribution;
- Win64, Win32/i686 and Linux semantic models;
- a real two-root `--jobs 4` run;
- combined-engine success and lint-engine isolation;
- explicit default-off behavior;
- `--fix` byte preservation;
- semantic-disabled and damaged-capability atomic refusal;
- binary and text schema 27 transports;
- rule, check and explanation discovery;
- rule-catalog and check-registry guards;
- unchanged positive and quiet output for neighboring `FBL-STR-033`;
- installed source lint of eight authored FreeBASIC files at 0 errors,
  0 warnings and 0 info.

No broad unrelated suite was run. Shared-source drift was zero at every focused
case and at packet sealing.

## Adoption packet

`ADOPTION-MANIFEST.json` has SHA-256
`64B406F3F5C35E14B2FBEC07E838F1727E28CD963CFB43DC04FF23DDA8FF4C45`.
It records 12 paths and confirms every shared preimage matched at sealing.

- patch: `FBL-STR-036-redundant-string-cstr.patch`
- patch SHA-256:
  `9D18ABC0C7F45DCA7D013335D5F0752778A5491580CFF4233C29A640D20F6F03`
- exact overlay: `FBL-STR-036-redundant-string-cstr-overlay.zip`
- overlay SHA-256:
  `A2228EE43B024CA4F6F4D5F4F547E9FE48D87F28320384BE0F41993175B18FF8`

The root-relative patch was replayed against the sealed preimages with
`git apply --ignore-space-change`. All 12 normalized result hashes matched the
sealed after-images. The option is required because the shared preimages use
CRLF while generated private files use mixed preserved line endings.

## Integration instructions

The dedicated integration task owns adoption and combined qualification.

1. Preserve the active `manual_str_repeat` reservation and all sealed READY
   packets.
2. Copy the new implementation module first.
3. Merge the include, dispatch, semantic-contract, policy and summary additions
   into the current combined source. Do not overwrite newer `FBL-STR-034` or
   `FBL-STR-035` integration with the frozen overlay.
4. Register `FBL-STR-036` as an explicit analyzer and accepted-model-required
   String rule.
5. Regenerate the rule catalog, rule documentation, check catalog, input
   requirements and check-engine inventories from the combined source.
6. Run the dedicated combined qualified tool after composing all READY packets.
7. Install only after combined acceptance. The private candidate is evidence,
   not the install image.

The generated files in the packet are exact expected outputs for the frozen
base. When the shared tree has advanced, regeneration from merged authoritative
inputs takes precedence over copying those generated files.

<!-- end of UPSTREAM-REDUNDANT-STRING-CSTR-HANDOFF.md -->
