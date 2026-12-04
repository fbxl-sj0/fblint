# clang-tidy easily-swappable-parameters handoff

Date: 2026-10-16

Owner: hard-rule worker

Integration owner: dedicated integration task

## Result

The private packet extends `FBL-API-001` into a conservative FreeBASIC
counterpart to clang-tidy `bugprone-easily-swappable-parameters`.

It reviews maximal adjacent formal-parameter ranges using compiler-owned
procedure identities, ordered formals, exact resolved types, passing modes and
body-use facts. A diagnostic recommends a small wrapper type or an options
record. It does not offer an automatic rewrite because changing a public
procedure signature and every caller is not a safe local edit.

## Safety proof

The implementation consumes schema-27 symbols, procedure declarations,
ordered parameters, body variables, lowered AST parents, selected call targets
and argument ordinals, receiver identities, field identities and result
assignments. It does not parse signatures or match calls by spelling.

Two adjacent parameters are compatible when both have the same exact
compiler-resolved type and passing mode. Primitive numeric `ByVal` parameters
are also compatible when FreeBASIC supports conversion in both directions.
That conversion policy deliberately excludes Boolean values, subtypes,
pointers, descriptors, strings, aggregates and writable aliases.

The analysis reports one finding for each maximal compatible range. It
suppresses ranges whose names indicate established order or conventional
roles, including iterator, begin/end, first/last and lhs/rhs pairs. A
one-character prefix or suffix distinction such as `Text1` and `Text2` is also
treated as meaningful order. Existing `FBL-API-001` behavior for generic
ordinal names such as `Arg1` and `Arg2` remains enabled.

Body relatedness is proven from exact compiler facts. A pair is quiet when its
parameters occur in the same strict expression, are passed to the same formal
of the same selected callee, are receivers of the same selected instance
method, select the same field, or are returned by separate `Return`
statements. Prototypes, opaque bodies and overloaded operators are quiet.
Definitions retain their exact overload and calling-convention identity.

Parent walks, symbols, candidates, ranges, findings and publication are
bounded. All required semantic capabilities are checked before analysis. A
missing capability, inconsistent identity or exhausted budget refuses the rule
atomically before findings are published. Multiline definition locations use
the compiler's source mapping.

## Qualified behavior

`easily_swappable_boundaries.bas` has seven exact findings at lines 26, 29,
32, 35, 39, 42 and 46. They cover a meaningful exact-type pair, a generic
ordinal pair, a bidirectionally convertible numeric pair, a three-parameter
range, exact pointers, exact aggregates and a multiline definition.

Quiet controls cover parameters used in the same expression, the same
selected callee slot, the same field and the same instance method, plus
separate returns, order-bearing names, lhs/rhs, Boolean pairs, differing
`ByRef` numeric types, incompatible string/integer pairs, descriptor arrays,
inline assembly and prototypes.

`EASILY-SWAPPABLE-QUALIFICATION01.json` records:

- identical ordered findings for Win64, Win32 and Linux text models
- Win64 jobs 1 and 4 parity
- line-local suppression and forced-unsuppressed behavior
- zero source-only findings
- atomic refusal when `procedure-typing-inputs` is unavailable
- one private catalogue occurrence
- a native runtime ending in `EASILY_SWAPPABLE_RUNTIME_PASS`

The runtime compiles and executes the accepted parameter patterns. Six
authored FreeBASIC files pass the installed strict nonsemantic linter with zero
errors, warnings and informational findings.

## Upstream pin

`UPSTREAM-CLANG-TIDY.json` pins LLVM revision
`7a2aab649d573107536c2d0b4defa6c6c484cc68` and SHA-256 values for the
checker, header, documentation and focused C/C++ tests. The original sources
are retained in the private packet.

The adaptation preserves clang-tidy's adjacent-range model, compatible-type
screening, meaningful-name exclusions and body-relatedness suppression. Clang
AST matchers are replaced with exact FreeBASIC compiler contracts. The fixed
FreeBASIC policy is intentionally narrower than clang-tidy's configurable
implicit-conversion and qualifier-mixing modes.

## Integration inputs

Private work directory: `build/easily-swappable-work`

New product module:

- `fb_linter_parameter_api_swappable.bi`
- SHA-256 `60C3925FA42FC0DA44977C968B928532CA7803E5E20DF2ECE216ABD7ECC5663D`

Updated parameter API integration module:

- `fb_linter_parameter_api_rules.bi`
- SHA-256 `0DF9BE521EB217151A8A118E2529E523E92DE68C0EF4B0B772F05033C138CB2F`

Private candidate:

- `fb_linter_easily_swappable_candidate.exe`
- SHA-256 `C8882AF13AF605CAD51456CFA4C4D93C5F1DA1160FE1FC0EFA6872DCC2D44294`

Primary qualification receipt:

- `EASILY-SWAPPABLE-QUALIFICATION01.json`
- SHA-256 `4FC0446D18CCC0113D95A3150E9569C55E525AFA3126196B5A8DAC2986AB4CD3`

Installed source-lint receipt:

- `INSTALLED-SOURCE-LINT01.json`
- SHA-256 `7DCED40A59B8C63E21B241AA550FB4068403735192B50DC415D66E407F093512`

Upstream pin:

- `UPSTREAM-CLANG-TIDY.json`
- SHA-256 `A7F9F7B11CD0AE262E4199EB14A3000702C24CDCF5DEF6E51830BA82364A19A3`

Retained real Win64 model and diagnostics:

- `easily-swappable-boundaries-win64.fbcsem` SHA-256
  `31B6BB88EFE5F1FD2972C9F4507C2CF1C0C205FF5264C15E8FC8CA0134AA9DA2`
- `easily-swappable-boundaries-win64.fbcdia` SHA-256
  `8B1D4914AC0B8F67EDE30F43D1E8B7A16420422F7CE0EE3343FAC64D9B8E6A8A`

Win32 and Linux model hashes are in the primary receipt. The private shell,
catalogue and retained semantic products are qualification copies only.

## Shared-input proof

The qualification checked all 480 shared `.bas` and `.bi` inputs before and
after the run. Their combined manifest remained
`5F794B4B47F557D0481A24611E49CB2AC27F9B19539667B0E22C65AAC6CA9A9E`.

The following current shared identities also remained unchanged across the
final run:

- `C:\FreeBASIC\fbc.exe`: `4BCCE8096FB99F75AAEA6C9EF732DB50B70AB990ABB86E912F55533CF2FF5D19`
- installed `fb_linter.exe`: `30B217D31A7BE91A6C486B772C6F9630CAD2E6E44FA180C845B85E45B4FFF867`
- semantic compiler: `4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977`
- `src/fb_linter.bas`: `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998`
- `src/fb_linter_rule_catalog.bi`: `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514`
- `src/fb_linter_semantic.bi`: `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305`
- `src/fb_linter_semantic_contracts.bi`: `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7`

Schema 27 already supplies every required semantic fact. No fbc, compiler
sidecar or shared semantic-reader extension is justified by this packet.

## Integration instructions and remaining boundary

Dedicated integration should:

1. copy `fb_linter_parameter_api_swappable.bi` into `src`
2. replace `src/fb_linter_parameter_api_rules.bi` with the qualified private
   integration module, or apply its focused diff
3. preserve the existing `RunParameterApiChecks` dispatch position
4. retain `FBL-API-001` at the existing semantic contract-retention gate
5. run combined and installed acceptance before promotion

The clang-tidy inventory row should remain partial. Remaining coverage
includes managed-string, pointer-qualifier and user-defined implicit
conversions; configurable minimum range length, ignored type suffixes,
qualifier mixing, implicit-conversion policy and name-similarity threshold;
constructor-specific focused qualification; and callback signatures without
definitions. Automatic fixing remains inappropriate for this API-wide change.

Dedicated integration owns shared adoption, inventory edits, combined
qualification, installation, promotion and inventory credit. No shared
adoption or whole-linter claim is made by this packet.

<!-- end of UPSTREAM-EASILY-SWAPPABLE-HANDOFF.md -->
