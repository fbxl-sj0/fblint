# Native string spelling handoff: STR-019

Private READY, 2026-10-30. Parent: integer-spelling READY1BFE7B3F.
Dedicated integration owns composition, combined qualification, installation and
official upstream credit. This packet takes zero credit; the global goal stays active.

## Behavior

Existing opt-in FBL-STR-019 now uses counted parser string inputs and retained
original token locations. Local consumed macro definitions, nested, forwarded
and duplicated arguments, adjacent/continued literals, included definitions and
physical #Line mappings participate. Repeated expansion of one original token
reports that physical token once. Source encodings retain exact UTF-16 columns.

QB raw DATA is accepted by a separate grammar branch, which consumes an entire
item as string data without expression lookup. New native item observations
cover quoted and unquoted items, multiple tokens in one item, empty fields,
numeric-looking strings and colon-separated statements. The consumer does not
reparse DATA delimiters or infer its string ownership from source text.

Both root-wide macro/DATA refusals are removed. Complete input counts and exact
origin roles are required before atomic publication. Missing, duplicated,
contradictory or foreign facts refuse instead of publishing a partial result.
ASCII escape spelling remains quiet regardless of the decoded value. Comments,
inactive source and named constant uses are not inferred to be string tokens.
Unused macro bodies and generated/pasted tokens without an original literal are
outside the written-token policy. FreeBASIC has no separate character-literal
syntax. SDK exclusions and physical suppressions remain; no rewrite is offered.

## Compiler facts and reader

Three private compiler units extend the existing observation path, without an
AST, runtime, public ABI or schema change:

- `parsed-string-input-closure` capability; global namespace K properties
  `parsed-string-total:<module>` and `qb-data-literal-total:<module>` close whole
  input families. Existing statement string counts retain their grammar inputs.
- `qb-raw-data-inputs` capability; K properties on the ST owner
  `qb-data-literal-input:<statement>:<ordinal>` carry `source`, `empty` or
  `unavailable`. Every ST has `qb-data-literal-count:<statement>`, including zero.
- Physical items have LOC `statement <id> qb-data-literal:<ordinal>` with native
  half-open byte ranges and UTF-16 coordinates. The parser captures its first
  and last non-whitespace token before advancing. Empty/generated items have
  no invented physical range. Coordinates use the already-open source revision.

One independent-reader bridge recognizes these item locations before STE.
It requires a positive bounded ordinal, active DATA statement, matching source
occurrence/module and the capability. Ordinary statement extent rules remain.
Native consumer validation additionally checks the counted input families and
macro supplier/direct occurrence links. The parent literal-source facts and
legacy-byte coordinate repair remain prerequisites.

## Evidence

- 24 configurations / 248 exact diagnostic observations pass: Win64, Win32,
  Linux exports; GCC, Clang, LLVM; binary/text models; unmarked, UTF-8 BOM,
  UTF-16 LE/BE, UTF-32 LE/BE, legacy bytes; FB, FBLite, Deprecated and QB.
- 30 malformed-model/execution controls pass, including whole-family loss,
  missing/duplicate counters, missing/contradictory token origins, false macro
  supplier claims, source preservation under --fix, ignore, jobs1/4, live export,
  disabled semantics and atomic refusal of an older same-version producer.
- Eight scope cases pass: closed include definitions/#Line, definition/argument
  suppression, raw DATA suppression, default/OPTION ESCAPE, generated paste,
  actual two-root jobs1/4 parity and 32 preserved integer-spelling findings.
- Both old macro/DATA refusals were reproduced. Eight old/new generated-C,
  stdout and stderr comparisons are identical, with metadata off/on, on normal,
  macro, raw DATA, UTF-16 DATA and legacy-byte inputs. No target execution or
  broad compiler-suite claim follows from these exports.
- Seven genuine models pass the independent reader with 81 imported inputs
  pinned; four malformed location attachments refuse. Six changed production
  BASIC files lint clean. Twenty-one deliberate fixtures retain 14 reviewed
  installed advisories: intentional non-ASCII encoding advice and PP-001 advice
  on the deliberately unparenthesized repeated-parameter test macro.
- Actual 750-include consumer build has zero input drift and no compiler
  diagnostics. Six exact/whitespace-tolerant source patch checks pass.

## Adoption

`build/non-ascii-work/NON-ASCII-ADOPTION01.json` records three consumer changes,
three compiler units and one reader bridge with exact preimages. Apply after
the integer-spelling parent chain. Canonical main remains
`C:/fblint/src/fb_linter.bas`; adapt older parent patch placement using its exact
preimages and source graph. Unchanged private ancestor copies are include
placement witnesses. Fresh combined acceptance remains integration-owned.
No shared production source or installed binary was changed by this worker.

Producer SHA256: `5506F042D7952F3FC31C2B6D0CDE8B17ED8DAC01446C9D0F2C752455750FE524`.

Consumer SHA256: `9BBBF8951ABCE39B8E2CB81DEB9166B6C816B8A62F2E741F10C5541C107C0DF8`.

Clippy `clippy_lints/src/unicode.rs` and MIT license are pinned at commit
`e4608a25c2e20116fbc1e97a51a73f094a1db7a1` in UPSTREAM01.json/upstream.
The original rule inspects source spelling rather than decoded Unicode values.
FreeBASIC keeps the restriction opt-in and offers no unsafe generic escape fix.

<!-- end of UPSTREAM-NON-ASCII-HANDOFF.md -->
