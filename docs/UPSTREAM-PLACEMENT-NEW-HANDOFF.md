# FBL-PTR-044 placement New handoff

Date: 2026-10-16

Status: Private packet ready for dedicated integration. No shared source,
compiler, installed image, catalogue, inventory or build input was changed.

## Upstream basis

The FreeBASIC rule is derived from clang Static Analyzer
`clang-analyzer-cplusplus.PlacementNew` at llvm-project commit
`53c4b612c003de85e209958ace56c2f90fc4760e`.

- `CheckPlacementNew.cpp`: `00728A01BD5FC86660DBD289B1F3E125BC41167A38F984A84063F4C0364FD3E0`
- `placement-new.cpp`: `62CA71989DC1E46268EAB31D0C35C4AD65ACFD0BB3C80BCB34E3A8683CA4C51E`
- `placement-new-user-defined.cpp`: `35FA1C492D14BF4AEB5D97FE88D59CE4B2C51CA7213E5A0F1FC66FF7FAAF4F7B`
- LLVM license: `8D85C1057D742E597985C7D4E6320B015A9139385CFF4CBAE06FFC0EBE89AFEE`

The upstream checker compares the allocated extent before alignment and checks
only the reserved placement operator. Its tests cover scalar and array
construction, element offsets, heap storage, nested arrays and field alignment.
The FreeBASIC analogue keeps capacity precedence and considers only compiler-
identified placement `New` operations. FreeBASIC does not expose a distinct
user-defined placement operator form, so no procedure-name approximation is
used.

## FreeBASIC contract

`FBL-PTR-044` is explicit-only. It reports when all of the following are
compiler proved:

- a placement `New` operation and selected target type;
- fixed scalar or fixed-array backing storage;
- the placement operand, base symbol and physical source location;
- target ABI size and alignment;
- a bounded byte offset and remaining storage extent.

Capacity is checked first. Alignment is checked only when the proved remaining
extent is large enough. Heap extents, dynamic bounds, symbolic indexes,
unknown aliases, unsupported scalar-field pointer arithmetic and unfinished
layout remain quiet.

The rule requires schema-27 capabilities `typed-source-expressions`,
`lowered-ast`, `parsed-storage-families`, `parsed-pointer-addresses` and
`array-storage-inputs`. A missing required capability or malformed required
fact refuses the rule atomically, so no partial findings are published.

## Retained implementation repairs

The retained four-site prototype was not accepted unchanged. Private
qualification found and repaired these consumer defects:

1. Primitive `Y` layout rows are keyed by module ordinal and type ID. The old
   global lookup silently dropped every primitive backing store.
2. Generic parser provenance could cross from a selected member into its
   aggregate receiver. The rule now uses a bounded, module-aware walk that
   stops at the last expression with the same dtype and subtype.
3. Lowered source-node offsets may describe either the base selection or a
   later pointer-arithmetic stage. The rule independently reconstructs scaled
   source arithmetic, requires the lowered offset to match a proved stage, and
   uses the final parsed offset for capacity and alignment.
4. Nested field receivers, multidimensional row-major indexes, pointer casts,
   negative offsets, vector element counts and integer overflow are bounded and
   cross-checked.

## Adoption packet

Apply only `build/placement-new-work/placement-new-linter.patch` from the
`C:\fblint` root. Patch SHA-256:
`A5EDC26DDA85E3732E8CE223E4A02F6A1598C0ECB27625FC9EFD855E5D681388`.

The patch adds:

- `src/fb_linter_placement_new.bi`;
- one include and one dispatch hook in `src/fb_linter.bas`;
- one explicit-only catalogue entry;
- one semantic-retention predicate;
- one `--explain` summary.

The patch passed `git apply --check --unsafe-paths`. It does not change fbc or
the semantic reader. Schema 27 producer `1.20.5` already supplies every fact
used by the rule.

## Qualification

`PLACEMENT-NEW-QUALIFICATION01.json` records 19 focused controls:

- exact hard-edge findings on Win64, Win32 and Linux;
- the retained original four findings;
- suppression enabled and disabled;
- nonwriting `--fix` behavior;
- refusal for each of five missing capabilities;
- refusal for a missing target type, missing lowered source links and
  conflicting fixed-array bounds;
- live two-root jobs 1 and jobs 4 ordered parity;
- default-profile quiet, no-semantic quiet and registered explanation.

The accepted hard-edge fixture has eight unsuppressed findings and one
suppressed finding. Proved-safe aligned nested storage, an exact vector extent,
an aligned typed offset and an unknown pointer extent remain quiet.

Receipt SHA-256:
`CF485CDC6C9F81ED9519D698D9BA7A4C65E4A78BDEBD577CAA8527C9CB0FF413`.

`PLACEMENT-NEW-SOURCE-LINT01.json` records strict source lint for four
hand-authored FreeBASIC files with zero errors, warnings and info. Receipt
SHA-256:
`6BDF16DAB767D3141126AF5D74B8C0EB2313F92239C23F50DC5963C4542DF1FE`.

Private candidate SHA-256:
`C7D7B00896D613549F9B43F02B47F9FC3127D8622898CDBD16CFFBA52BDCD399`.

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
