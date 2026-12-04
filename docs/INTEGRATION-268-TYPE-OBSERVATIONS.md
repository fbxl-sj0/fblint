# Type observations, 2026.10.268

Installed .268 acceptance is 125 complete and 461 open out of the original 586
entries. Two entries close; late initialization remains partial. The goal is active.

| Upstream rule | Native rule | Accepted disposition |
| --- | --- | --- |
| Clippy host_endian_bytes | FBL-IO-025 | mapped |
| Clippy type_complexity | FBL-DESIGN-024 | mapped |
| Clippy needless_late_init | FBL-DECL-034 | partial |

Byte-order advice covers parser-selected packing and string decoding, including
folded constants and checked macro invocation anchors. Numeric reinterpretations
and source procedures remain distinct. The type visitor counts written syntax
without expanding aliases. A physical parent counts generated children; only a
root supplied wholly by a macro is excluded. Direct local Clippy comparison
exposed that distinction. The compiler now supplies a first-keyword anchor when
a generated result prevents a contiguous range, with an explicit root-origin
capability. Scores and policy stay in the linter; these are reporting anchors,
not editable macro expansion text.

Late initialization covers direct first assignments and complete IF paths with
binding and cleanup-order guards, including native 128-bit integers and UString.
SELECT CASE and diverging-arm applicability still need review. FreeBASIC zero
initialization is preserved; no automatic rewrite is offered.

The final core and producer pass 191 retained controls, fourteen maintained cases
with 91 distinct sites and 97 findings across modes, six source-freshness controls,
and strict review of forty BASIC files. The formal-span fixture's intentional
emoji produces one portability warning; there are no unexpected findings.

The producer passes 48 width controls, three canonical regressions across GCC,
Clang and gas64 with native/stable models, and the native 468-case reader.
Unsupported CVI/MKI widths now fail normally; ordinary 128-bit types remain valid.
Runtime libraries are unchanged. One compiler object was rebuilt for the final
root-anchor repair and 188 were reused after a matching normalized baseline link.

Sixteen broader suites passed on the preceding core. The final change touches
only two type-provider files; twelve paired default-behavior executions match
exactly. The full sixteen-suite run was not repeated on the last core image.
Five generic paired replacement/restoration scenarios and 45 installed discovery
and ownership controls pass. The first restoration timeout, an oracle directory
argument error and obsolete property/macro expectations are retained separately
and receive no qualification credit. Baseline property controls distinguish
optional acquisition from required model failure, with healthy positive controls.

The graph has 647 source inputs, 807 IDs (715 lint, 92 analyzer), 359 providers
(304 lint, 51 analyzer, four shared), and 237 registered suites. Optional request
gating for the two new fact families remains a performance follow-up. No whole
suite, native Linux runtime or Clang elapsed-speed parity is claimed.

Core SHA256: `EB61912540EF1A85C1C965A57B2C02922B02FB56DE617DBA1DC67F45BCEE8A96`.
Producer SHA256: `414057217B5F1785CEDC5CD40CBBDBDF3216ECF46F13D6427275CCCDC15B9FC3`.

The discovery pointer is unchanged. One .267 core and its producer are retained
for paired rollback. Evidence is in `build/backlog-20261021/stage23-type-observations`:
`rule-qualification.json`, `installation.json`, `installed-controls.json`,
`inventory-acceptance.json`, `inventory-reducer-controls.json`, and `final-audit.json`.

## Current late-initialization boundary review — 2026-12-03

`FBL-DECL-034` remains limited to direct first assignments and complete IF
assignment arms. FreeBASIC `SELECT CASE` is a statement, not a value expression
that can initialize a declaration; a diverging arm likewise cannot supply an
`IIF` value. The checker intentionally keeps both forms outside its claim rather
than treating every complete control-flow join as a declaration initializer.
Its upstream mapping remains partial because the source rule's match and
diverging-expression cases have no equivalent declaration-value form. See
Clippy's [`needless_late_init`](https://rust-lang.github.io/rust-clippy/stable/index.html#needless_late_init)
for the source predicate.

<!-- end of INTEGRATION-268-TYPE-OBSERVATIONS.md -->
