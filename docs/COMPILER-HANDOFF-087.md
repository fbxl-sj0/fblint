# Statement layout transport follow-up

This audit batch changes only the isolated linter tree. The other task owns
compiler changes. These requests are optional additive source facts, not a
request to change FreeBASIC grammar, generated code or the sidecar version.

Pinned test producer: `E:\fblint-audit-active\fbc.semantic.candidate.exe`, SHA256
`83166DEAB34BAB87AE9538ADA337FAE61B1C652BED53ECD355675EF5C6D30160`.
The current compiler source tree is not qualified by these fixed-image probes.

## Native evidence

`tools/multiple_statement_gaps.bas` is accepted by the native GCC frontend.
Its desired layout sites are physical lines 9, 12, 16 and 20. The new consumer
currently emits none. The captured model is `tools/statement-gaps.tsv`.
This is a four-gap proof, not a four-case success claim.

The existing producer already records `ST`/`STE` boundaries and macro origins.
`tooling/semantic-constructs.bas` correctly warns consumers not to fabricate a
whole-statement range from an opening-only receipt when macro provenance makes
the other endpoint nonphysical. The missing physical endpoints should be
exported independently instead.

## Suggested additive facts

- `LOC statement <ST identity> ending-token`: export the final consumed
  `LEX_LOCATION` independently, even if the opening came from a macro. Keep
  matching `MR statement ... end` for generated endings.
- `LOC statement <ST identity> header`: preserve the actual compound header
  before a nested body dispatch, including a continued header's final `Then`.
  Use a declared capability or operation/keyword role so a client cannot
  confuse incomplete header coverage with complete coverage.
- `LOC macro-attempt <MI identity> invocation`: retain the whole physical name
  and argument/closing-parenthesis extent of a normal expansion. This is
  separate from the name anchor and individual `MA` argument fragments.

Keep older roles and identities unchanged. The existing reader already accepts
additional `LOC` roles, subject to its source, subject and range validation.
The linter will still need completeness checks and malformed/provenance tests
before either upstream layout entry can be counted complete.

Use the native context to preserve source identity, raw bytes, UTF-16 columns
and `#line` remapping. Avoid deriving physical widths from nominal `STE`
columns: byte-sized host wide buffers can use a different decoder domain.

The earlier numeric-suffix handoff and preprocess suffix round-trip defect in
`COMPILER-HANDOFF-086.md` remain separate and unresolved by this batch.

<!-- end of COMPILER-HANDOFF-087.md -->
