# Ruff E271-E274: native keyword spacing

Status: ready for dedicated integration. All 78 focused controls pass on the
final pair. `build/keyword-gap-work/KEYWORD-READY01.json` seals the receipts and
source pins; verify that receipt before adoption.
Dedicated integration owns shared adoption, combined acceptance, installation
and inventory credit. All four inventory rows remain deferred. Official open:
586, consisting of 310 deferred and 276 partial. No private closure is claimed.

## Targets and original reference

| Upstream target | Explicit-only native rule |
| --- | --- |
| Ruff E271, multiple spaces after keyword | FBL-FMT-040 |
| Ruff E272, multiple spaces before keyword | FBL-FMT-041 |
| Ruff E273, tab after keyword | FBL-FMT-042 |
| Ruff E274, tab before keyword | FBL-FMT-043 |

The pinned original [checker](https://github.com/astral-sh/ruff/blob/c4d0597b5c5b3e532fe8be7a129e307bef70147d/crates/ruff_linter/src/rules/pycodestyle/rules/logical_lines/whitespace_around_keywords.rs)
and E27 fixture are retained with the original license in
`build/keyword-gap-work/reference`. Upstream treats spaces and tabs separately,
gives tabs priority in a mixed gap, excludes singleton constants, and attributes
a gap between consecutive keywords to the preceding keyword. The FreeBASIC
adaptation keeps those independent policies, without copying Python grammar or
adding formatting rules to existing profiles. No automatic fix is supplied.

## Compiler prerequisite

`keyword-compiler/consumed-keywords-adoption.patch` adds observation-only hooks to
`lexer/lex.bas` and `tooling/semantic-model.bas`. No parser choice, symbol
resolution, AST lowering, runtime or executable emission is changed.

The full model advertises `consumed-lexical-keywords`. Committed `lexSkipToken`
consumption records actual alphabetic keyword, quirk-keyword and word-operator
tokens. PP recursion, inactive input, detached probes and macro replacement
origins do not establish physical keyword spacing. Lookahead itself emits no
receipt. Raw QB DATA and assembly interiors retain their native lexical roles.

The additive schema-27 records use existing K and LOC transports:

```
K symbol GLOBAL consumed-keyword:MODULE:ORDINAL PAYLOAD
K symbol GLOBAL consumed-keyword-count:MODULE COUNT
LOC source-context SOURCE consumed-keyword:MODULE:ORDINAL ...
```

Payload fields, colon-separated, are source occurrence, raw start line, raw
decoder column, raw end line, raw decoder end column, native lexical class,
native token ID and original spelling. LOC supplies authoritative physical byte
ranges and editor UTF-16 columns. Decoder columns must not be mistaken for
editor columns after a non-BMP scalar on a byte-wide Windows WSTRING host.
The consumer checks token widths, physical lines and original byte spelling;
it uses LOC for reporting. Empty modules publish a zero count. Reduced modes
advertise unavailable and do not emit the receipts. The module counter is
bounded at one million; existing transactional byte/detail limits also apply.

The private producer is based on the exact installed .244 4B11C854 link graph.
Only the lexer and observation object are rebuilt. `sources.json` records the
qualified baseline, current pending revisions and the two private overlays.
One frozen primitive-types header preserves that baseline ABI and is NOT an
adoption replacement. The other owner's E: receipts/archive are read-only
inputs, not another worker tree. All new work is under C:\fblint.

Private producer SHA-256:
`8B8D5B4EC344EEAD9BE2D8E98724901B8957DEEF5A68E151B98011EEC44BAFEE`.

## Consumer and atomicity

`fb_linter_keyword_gaps.bi` uses counted receipts and exact source revisions,
not a keyword dictionary, keyword-looking text or fixture identifier names.
Native binding ranges exclude accepted identifier uses such as plain TYPE
fields named PRINT or NAME. Native source occurrences distinguish includes
and physical #LINE origins. Source byte order and BOMs are handled directly.

Only horizontal program-token gaps are considered. Indentation is excluded;
tabs win over spaces; a preceding keyword owns a shared gap even if its after
rule is not selected. Compiler-accepted comment markers and block-comment
delimiters protect comment separation. Strings, inactive code, raw DATA,
assembly interior text, removed keywords and replacement-generated text are
not reinterpreted as written keyword syntax. Continuations retain physical
gap ownership rather than turning next-line indentation into a warning.

Missing capabilities, counts, receipts or locations, invalid classes, wrong
spelling and duplicate receipt identities refuse the context with zero rule
findings. The shared reader delta only makes these receipt identities
immutable. Source reads, lookup chains, token counts and publication are
bounded. Findings are staged until the context and publication plan succeed.

Private consumer SHA-256:
`E98707EF0606549B56C4F43D471F51CC1D2E59E66B6A0DC5C4A3EB6938939D1D`.

## Focused acceptance gate

The final gate consists of 78 controls on one final consumer/producer pair:

- `KEYWORD-GAS01.json`: four GAS64 emission/transport controls.
- `KEYWORD-QA03.json`: 38 controls, including three targets, text/binary,
  supplied-model jobs1/4, ten exact sites, independent rule selections, five
  BOMs, live compilation, reduced/old-producer refusal and eight malformed
  contracts after a healthy percent-escaped rewrite.
- `KEYWORD-PROTOCOLS02.json`: 27 controls covering first-line BOM indentation,
  non-BMP columns, #LINE, includes, legacy DATA, OPTION NOKEYWORD, discarded
  macro arguments, generated replacements, ASM, continuations, REM/block
  comments, actual nonwriting --fix, defaults, suppressions, empty modules and
  actual two-root jobs1/4.
- `KEYWORD-FREEZE03.json`: seven controls covering positive installed/candidate
  operator-rule parity, coexistence, 700 unique catalog IDs and four compiled
  explanations, strict source lint, both adoption dry-runs and 488 BASIC pins.
- `KEYWORD-ADOPTION01.json`: two controls proving the production delta differs
  only by empty-comment whitespace, dry-runs cleanly and gives zero findings
  when the normalized compiler source is linted.

The matrix also compares GCC emission byte-for-byte with full/off, text/binary,
reduced modes and the installed producer on Linux, Win32 and Win64. GAS64 uses
an identical output stem across full/off and installed-producer comparisons.
No output normalization masks a difference. Builds are warning-clean, with
zero BASIC source-read drift. Earlier images/receipts are historical, not final
acceptance, and superseded private images are removed instead of archived.

Strict nonsemantic lint covers seven changed/fixture BASIC files. Product and
fixture files have no findings. There is one retained FBL001 presentation-only
warning on an empty comment in the exact built private compiler overlay, line
557. Its bytes are frozen during qualification; this is not a semantic defect
or a new product-rule warning. The receipt records the advice explicitly.
The production adoption delta removes that one space without changing any
qualified input or image. The normalized compiler source lints at 0/0/0.

## Adoption and limits

Apply the minimal `keyword-compiler/consumed-keywords-adoption.patch` and
`keyword-gaps.patch`, not complete frozen compiler files or dependency-routing
copies. Both patches must dry-run against the live shared sources. The private
include router preserves include order and explicitly routes all ancestors of
an override, avoiding canonical nested headers bypassing private copies.
Absolute routing paths are build-only and are absent from adoption hunks.
The original `consumed-keywords.patch` remains frozen solely for the exact
private producer build receipt. Do not apply it instead of the normalized
production delta. `KEYWORD-ADOPTION01.json` pins and checks the sole comment
whitespace difference between them.

The probe C and two intermediate objects were removed, recovering 341,138
bytes. Their sources and rebuild commands remain. Cleanup's first wrapper
completed deletion but failed before receipt persistence; the recovery receipt
records the previously read sizes and explicitly does not claim removed-file
hashes. No source or installed image was deleted. Final staging contains one
consumer, one necessary producer, and no generated C/ASM/object files.

No shared compiler, readers, main, catalog, inventory, build input or installed
image was changed by this worker. The installed pair remains 30B217D3/4B11C854.
The owner must merge this additive prerequisite with the other pending compiler
revisions, rebuild once, and qualify the combined and installed pair before
granting the four deferred rows credit. No whole-tree, CI or runtime-target
qualification is claimed. The rules review written presentation, not expanded
replacement text, and intentionally offer no source rewrite.

<!-- end of UPSTREAM-KEYWORD-SPACING-HANDOFF.md -->
