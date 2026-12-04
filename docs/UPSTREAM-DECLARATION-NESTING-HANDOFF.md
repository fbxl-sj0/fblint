# Combined source nesting: FBL-DESIGN-026

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

`FBL-DESIGN-026` fills the combined namespace/procedure/control-block gap in
Clippy `excessive_nesting`. Explicitly select it with a positive `--max-nesting`
threshold. Zero disables it. There is no new option, default-profile change or
automatic rewrite. It belongs to the lint engine and requires an accepted model
when the threshold is positive.

`FBL114` remains the independent routine-only metric used by the existing Ruff
and Pylint mappings. Its values, thresholds, messages and report sites remain
unchanged. Selecting both policies can produce different findings because one
measures combined lexical depth and the other measures control depth within
each routine.

## Original reference and FreeBASIC behavior

The retained [Clippy checker](https://github.com/rust-lang/rust-clippy/blob/cc7cd2775187b6bef8e97737e96eee17432fbb00/clippy_lints/src/excessive_nesting.rs)
is pinned at `cc7cd2775187b6bef8e97737e96eee17432fbb00`, with licenses and hashes
under `C:\fblint\build\declaration-nesting-work\upstream\PIN01.json`.
Its visitor combines inline-module, implementation and ordinary block depth,
skips expanded subtrees, and stops descending after the first excessive block.

The FreeBASIC policy counts written namespace headers, procedure bodies and
`If`, `For`, `Do`, `While`, `Select`, `With` and `Scope` blocks together. Each
adds one level. ElseIf and Case siblings do not introduce another level.
Type/Union/Enum containers, foreign declaration blocks and assembly are neutral;
there is no literal Rust trait/implementation syntax to emulate. Out-of-line
methods use their actual lexical parent, not inferred type-owner nesting.

For a limit of two, two nested namespaces are allowed; a procedure inside them
is the first excessive block. A procedure inside one namespace is allowed, but
an `If` inside that procedure is excessive. A top-level procedure with one `If`
is depth two, while `FBL114` measures that routine's control depth as one.

`Namespace A.B.C` creates three compiler scope records sharing one declaration
statement. That compiler identity makes the written header one level; separate
nested namespace statements add separate levels. Reopening an existing namespace
does not inherit an earlier declaration's lexical depth. This metric is distinct
from qualified-name depth policy and does not parse identifier spelling.

Macro-generated block subtrees are skipped, as in the original restriction.
Textual includes retain their native lexical parent, including across physical
files. Separate compiled modules start from their own root. A finding prunes
its subtree, while sibling branches remain independently eligible.

## Semantic evidence and closure

The compiler already provides every needed fact. No fbc change is required.
The provider uses accepted `BLK` parent edges and opening `ST` identities,
current producer status, native parser validity counters, macro origins,
checked physical `LOC` records and verified source revisions. Indentation and
source keyword searches do not establish nesting.

The compiler's independent statement/compound begin/end totals must match the
actual `ST`, `STE`, `BLK` and `BEND` inventories for every module. Open parser
stacks and parser errors refuse analysis. This detects missing whole families
and incomplete models beyond simple balanced-parent checks. Quiet models and
pruned subtrees still require complete closure and fresh source files.

Depth and pruning use bounded per-pass scratch, without altering shared model
rows. All sites are validated and publication is planned before any finding is
emitted. An unavailable capability, missing count, bad parent or missing physical
opening refuses with zero findings, including failures in a later module.

## Qualified artifacts

Root: `C:\fblint\build\declaration-nesting-work`.

| Artifact | SHA-256 |
| --- | --- |
| Private `fb_linter.exe` | `059C16486F2517B5DD193BE58BA7D1AE5FB10AEB0C5A1B5F66DA68502163F367` |
| Reused `assertion-replay-work\compiler\fbc-procedure-inputs.exe` | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent `PROCESS-TERMINATION-READY01.json` | `90944DDE3A65D12EC2BA203CA31551E0C0643525653CC38EFB751994F7EC5902` |

The consumer build records 783 source entries and 841 actual includes with no
compiler diagnostics or input drift. Private registration regenerates all five
registry outputs. `DECLARATION-NESTING-READY01.json` pins the exact source graph,
actual includes, reference, scripts, raw results, receipts and this handoff.

All 44 focused checks pass:

- `DIRECT01`: four target/transport cases with 24 exact findings. Win64
  text/binary, Win32 and Linux cover namespace/procedure/control composition,
  siblings, first-excess pruning, dotted/reopened namespaces, inactive code,
  macro subtrees and neutral declaration containers.
- `THRESHOLDS01`: seven cases at thresholds zero through six on an independently
  specified six-level fixture.
- `SCOPE01`: seven cases covering actual include parents and physical `#Line`
  locations, three encodings, FBLite, Deprecated and QB source.
- `CONTROLS01`: eight unavailable/damaged controls for capabilities, independent
  parser totals, parser errors, missing blocks, cycles and opening locations.
  Counter mutations assert the provider's own boundary-refusal reason.
- `WORKFLOW01`: 15 cases for automatic models, disabled semantics, non-writing
  fix, ignore, lint-engine routing, configuration, suppression, worker parity,
  cache, exact positive/quiet parent `FBL114` parity and metric coexistence.
- `MULTI01`: a real two-unit export plus late-module capability and parser-total
  refusals. No partial module-one findings are published.
- `LINT01` separately records installed strict source review of all 19 owned
  BASIC sources and fixtures: zero errors and one inherited 416-character help
  warning, with hashes and the advisory retained.

This is a read-only structural policy; no runtime transformation is proposed.
Target models do not claim native Win32/Linux execution. The reused producer's
current-source acceptance boundary remains documented in the
[assertion replay handoff](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md).

## Integration action

Review `declaration-nesting-consumer-adoption.patch` and
`DECLARATION-NESTING-ADOPTION01.json`. The delta is replayed against exact sealed
parent preimages in bounded scratch before READY. When composing over newer
shared source, preserve peer work and regenerate shared registries normally.

Dedicated integration owns shared application, current-source compiler builds,
combined qualification, installation and upstream disposition/credit. All are
unclaimed by this private packet. The new combined policy does not replace the
existing routine-only mapping or certify unrelated upstream coverage. The full
upstream goal remains active.

<!-- end of UPSTREAM-DECLARATION-NESTING-HANDOFF.md -->
