# FBL-API-032 CFNumber handoff

Date: 2026-10-16

Status: Private packet ready for dedicated integration. No shared source,
compiler, installed image, catalogue, inventory or build input was changed.

## Upstream basis

The FreeBASIC rule is derived from clang Static Analyzer
`clang-analyzer-osx.coreFoundation.CFNumber` at llvm-project commit
`83ee07799c341b60965f07892f7bb3d175da05be`.

- `BasicObjCFoundationChecks.cpp`: `E69D5F66113FF943039760F1F964D0D33C146AAEF349C299783E65F5E9297A8A`
- `CFNumber.c`: `B0B172C54ADD918E597836DBA09703AF4406D76EC364298B3707671D587FA17E`
- LLVM license: `8D85C1057D742E597985C7D4E6320B015A9139385CFF4CBAE06FFC0EBE89AFEE`

The upstream checker accepts only three-argument `CFNumberCreate` and
`CFNumberGetValue` calls. It requires a concrete `CFNumberType`, strips pointer
casts to a typed storage region, and reports only integral or enum storage with
a different bit width. Constants 14 through 16, non-integral storage, unknown
locations and symbolic type values remain quiet. Its message distinguishes
create from get, narrow from wide storage, and overwrite from lost or garbage
bits.

## FreeBASIC contract

`FBL-API-032` is explicit-only. It reports only when all of the following are
compiler proved:

- the selected target is a supported Darwin x86, x86-64 or AArch64 ABI;
- the selected call is a direct bodyless C prototype whose external alias is
  exactly `CFNumberCreate` or `CFNumberGetValue`;
- the prototype has the exact three-formal pointer, target-width signed
  `CFIndex`, pointer shape and the expected pointer or `UByte` result;
- argument two is a completely known supported `CFNumberType` value;
- argument three is a direct address of integral or enum storage, optionally
  behind compiler-recorded grouping or pointer casts;
- the storage width and mapped physical source origin are available.

The width table mirrors LLVM. Fixed values 1 through 9 and 11 through 13 use
their specified 8, 16, 32 or 64 bits. `kCFNumberLongType` uses the selected
Darwin pointer width because Darwin uses the LP32 or LP64 C data model.
`kCFNumberCFIndexType`, `kCFNumberNSIntegerType` and `kCFNumberCGFloatType`
remain quiet, matching the upstream checker's unresolved cases.

The rule does not infer through pointer variables. Any-pointer aliases,
runtime type values, floating and string objects, address-of-pointer storage,
local procedures, wrong signatures, non-Darwin targets and unsupported CPU or
pointer layouts remain quiet. Missing required capabilities or malformed
required facts refuse atomically before findings are published.

Required schema-27 capabilities are `selected-call-argument-inputs`,
`procedure-linkage`, `typed-source-expressions`, `parsed-pointer-addresses`,
`parsed-expression-origins` and `source-call-bindings`.

## Provenance handling

Selected call inputs may retain a type-identical wrapper expression while the
physical address-of receipt belongs to its parsed predecessor. The rule uses a
bounded module-aware predecessor walk and stops at an overload, an explicit
operator, a pointer-address receipt or a dtype/subtype change. Explicit pointer
casts and grouping can then be peeled without treating a typed pointer value as
proof of the object it addresses.

Macro-expanded arguments report at the checked physical macro invocation. The
expanded bytes remain non-editable, and the rule offers no automatic fix.

## Adoption packet

Apply only `build/cfnumber-work/cfnumber-linter.patch` from the `C:\fblint`
root. The patch adds:

- `src/fb_linter_cfnumber.bi`;
- one include and one dispatch hook in `src/fb_linter.bas`;
- one explicit-only catalogue entry;
- one semantic-retention predicate;
- one `--explain` summary.

The patch is dry-run checked with `git apply --check --unsafe-paths`. It does
not change fbc or the semantic reader. Schema 27 producer `1.20.5` already
supplies every required fact.

Patch SHA-256:
`C8AD5003A6879E8810DE48925EED7FF564DED9D1FB686DC67CF87105A438A927`.

## Qualification

`CFNUMBER-QUALIFICATION01.json` records 18 focused controls:

- 23 exact unsuppressed Darwin edge sites plus one suppressible site;
- all 13 supported `CFNumberType` values and both API directions;
- exact parity with the four upstream diagnostic message forms;
- Win64 and Linux target quiet behavior;
- nonwriting `--fix` behavior;
- atomic refusal for each of six missing capabilities;
- live two-root jobs 1 and jobs 4 ordered parity;
- explicit-only default quiet, no-semantic quiet, catalogue and explanation.

The edge controls cover direct address-of, pointer casts, fields, fixed-array
elements, enum storage, alternate source names with the exact external alias,
and macro invocation provenance. Local bodies, wrong return or `CFIndex`
types, opaque pointers, runtime values, floating/string storage and constants
14 through 16 remain quiet.

Qualification receipt SHA-256:
`3DA94ECEE253D55502D83A0F826F471717B823667FAE1465083980A4AF2A3BF3`.

`CFNUMBER-SOURCE-LINT01.json` records strict source lint for three hand-authored
FreeBASIC files with zero errors, warnings and info. Receipt SHA-256:
`43AD32E57288E986F602BE27FF3ACE2712733704D75FA17164F6B1D5C40995BC`.

Private candidate SHA-256:
`663A2E1001AE3BCD16AA14FC593F758A538C49280C6F3008E28D04E901AE294A`.

Consumer module SHA-256:
`88EC1A223C0B0424194887382EE7B969C8935E33F1AE8D803E75C3145D107B45`.

## Shared freeze

The packet and its controllers verify these integration-owned inputs before and
after qualification:

- `src/fb_linter.bas`: `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998`
- `src/fb_linter_rule_catalog.bi`: `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514`
- `src/fb_linter_semantic.bi`: `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305`
- `src/fb_linter_semantic_contracts.bi`: `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7`
- installed linter: `30B217D31A7BE91A6C486B772C6F9630CAD2E6E44FA180C845B85E45B4FFF867`
- semantic compiler: `4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977`

Dedicated integration owns combined build, installation, inventory adoption and
any broader acceptance. This packet claims no official open-count reduction
until those steps pass.
