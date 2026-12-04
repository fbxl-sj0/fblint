# Native integer spelling handoff: STYLE-003 and STYLE-005

Private READY, 2026-10-30. Parent: NUM-009 READY2545D236. Dedicated integration
owns composition, combined qualification, installation and upstream credit.
This packet takes zero official credit and leaves the global goal active.

## Rule implementation

Existing FBL-STYLE-003 and FBL-STYLE-005 now consume counted original numeric
parser identities and `literal-token-source` locations. They retain native
integer values and inspect only each verified original token for presentation.
Folded expressions, named uses and incidental source words cannot establish
literal identity. Both physical-line diagnostic paths have been removed;
`--no-semantic` does not approximate either rule.

STYLE-003 checks mixed A-F/a-f hexadecimal digits, excluding prefix and type
suffix. STYLE-005 checks nonzero padded decimal integer tokens. Zero, floating
and explicit-radix values retain their established exemptions. Local consumed
macro definitions, nested/forwarded/duplicated arguments, continued macro bodies,
includes, physical #Line mappings and native 128-bit values have exact sites.
Repeated use of one definition reports that source token once. Unused macro
bodies and generated/pasted tokens without an original literal are outside this
written-token policy. QB raw DATA strings and numeric labels are not inferred
to be numeric expressions. SDK sources remain excluded; no rewrite is offered.

Source spelling still matters to a spelling rule, but source text no longer
decides its type, configuration, ownership or value. Native input count closure,
required token origins and duplicate/foreign-origin checks precede atomic
publication. Current producer capabilities are mandatory even when compiler
version strings match. Style/explicit-selection gates remain unchanged.

## Compiler repair

The focused legacy-byte probe exposed a real coordinate inconsistency:
`lexAdvanceByteColumn` accepts unmarked legacy bytes and valid UTF-8, while
`semantic-coordinates.bas` required strict UTF-8 for that same input. Numeric
tokens following a quoted legacy byte consequently had unverified locations.

One private replacement module now projects unmarked-byte coordinates through
the existing lexer routine. Only completed, unambiguous boundaries are mapped;
uncertain partial sequences remain unverified. The compiler's opened source
handle, revision and line cache remain authoritative. Declared Unicode paths are
unchanged. This adds no schema field, pathname reopen or runtime rebuild.
The parent's native literal origins and independent-reader bridge remain
prerequisites; no new reader patch is needed.

## Qualification

- Thirteen configurations pass 32 exact sites each, 416 observations total:
  Win64/Win32/Linux exports, GCC/Clang/LLVM, binary sidecars, six physical source
  encodings and FB/FBLite/Deprecated contexts. A supplementary Unicode character
  before the numeric tokens verifies UTF-16 diagnostic columns.
- Seven further scope cases cover five include/#Line sites, QB raw DATA and
  labels, physical suppressions, the repaired legacy-byte sites, four preserved
  NUM-009 sites and real two-root jobs1/4 parity. QB supplies the fourth dialect.
- Twelve malformed native fact families refuse atomically. Eleven execution
  controls cover selection, ignore, fix/source preservation, jobs, live export,
  disabled semantics and an older producer.
- Before/after evidence reproduces the old byte-coordinate refusal and proves
  the repaired model. Four generated-C/diagnostic comparisons are byte-identical
  on ordinary/macro and legacy-byte programs with metadata off/on. These exports
  do not claim target linking or program execution.
- Six genuine models pass the inherited independent reader, with 81 import
  inputs pinned. Ten affected production BASIC files lint with zero findings.
  Thirteen deliberate fixtures retain five reviewed installed advisories:
  FBL004 for intentional byte/Unicode text and old PP-001 hex-atom false positives.
  Those fixtures and the parent's separately qualified PP-001 migration are
  preserved; production warnings were corrected.
- The actual consumer build reads 750 includes, with zero input drift and zero
  frontend/backend diagnostics. Four exact/whitespace-tolerant patch checks pass.

## Adoption

`build/numeric-spelling-work/NUMERIC-SPELLING-ADOPTION01.json` records five
consumer changes and one compiler unit, all with exact preimages. Apply after
the NUM-009 parent chain. The current canonical main file is
`C:/fblint/src/fb_linter.bas`; adapt older parent patch placement to that current
layout using the recorded preimages and actual compiled source graphs.
Unchanged private include ancestors are placement witnesses, not extra changes.
Fresh combined-source acceptance remains integration-owned. No shared production
source or installed tool was changed by this worker.

Producer SHA256: `52A1F58D3798718A4EFA9E922CA8C2C4D69863C1781B554F5903A3BB0658C5AF`.

Consumer SHA256: `037AC36DAEF6E2D7B285753FBC4D1DE5D9FEF605573E377458FCA7C99F77937F`.

Upstream code and MIT license are pinned at Clippy commit
`e4608a25c2e20116fbc1e97a51a73f094a1db7a1` in UPSTREAM-CLIPPY.json and upstream/.
The dispatcher confirms the nonzero exemption; both actual check functions
were read. Native &H/&O prefixes and native suffixes replace Rust syntax.

<!-- end of UPSTREAM-NUMERIC-SPELLING-HANDOFF.md -->
