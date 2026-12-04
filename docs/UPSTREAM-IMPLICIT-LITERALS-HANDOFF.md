# ISC001 and ISC002 completion

Ruff ISC001 and ISC002 are privately qualified under the existing
`FBL-STYLE-007` and `FBL-STYLE-008` IDs. `IMPLICIT-LITERALS-READY01.json`
freezes the packet under `build/implicit-literals-work`.

This is not combined or installed acceptance. The authoritative inventory
remains590 open,314 deferred and276 partial. These are two completion candidates,
not two credited closures. ISC003/STYLE-009 and ISC004/STR-018 are unchanged and
receive no completion credit here.

## Policy

The [original same-line rule](https://docs.astral.sh/ruff/rules/single-line-implicit-string-concatenation/)
and [continued-string rule](https://docs.astral.sh/ruff/rules/multi-line-implicit-string-concatenation/)
review implicit literal joining. The actual checker and its common/syntax-error
fixtures are retained with immutable Git blob and SHA-256 pins in
`original-checkers.json`. Checker blob:
`eddda42d25d6cdbea5bc56862c268986b5e74541`.

The native implementation reports every original join boundary, not just the
first join in a run. A three-part literal yields two findings. Classification
uses the immediate preceding token and current token, not the start of the
whole run. Thus a run with same-line and continued portions can produce both
rule IDs at their actual independent sites.

FreeBASIC's explicit continuation and multiline block-comment behavior replaces
Python's parenthesized/nonlogical-newline distinction. No Python-only setting
or fix is invented. All accepted literal modes and native byte/wide lowering
are preserved. Removing a boundary can extend a numeric escape and change its
value, so there is no automatic literal merger or concatenation rewrite.

The existing policy selection remains intact:

- strict/default runs do not turn on these style preferences;
- the style profile and explicit selection enable the appropriate IDs;
- explicit STYLE-009 preference still takes precedence over STYLE-007/008;
- initializer STR-018 behavior is preserved independently;
- ignore, suppression, disabled semantics and nonwriting fix mode retain their
  established meanings.

## Compiler evidence and provenance

The consumer reuses the frozen capability126
`string-literal-adjacency-inputs` implementation and reader from the RUF039
packet. Compiler `232C257F8EB87BF3DF8F70DA7EAA49FDB085F9AB64813B07C093ED928060CCBB`
is unchanged. There was no compiler rebuild, source edit, object change or new
wire contract in this batch.

Original parsed token IDs, counted module closure and independent K/H adjacency
edges establish joins. Fresh physical bytes and lexer modes validate their
sites. Constants, globals, default arguments, DATA, active conditionals,
parenthesized inputs, calls, initializer elements and folded intrinsics are
handled through those actual inputs rather than a source-range approximation.
Inactive strings, explicit operators and nonliteral values cannot manufacture
an implicit boundary.

Macro-derived tokens use their verified invocation sites. A pair inside one
invocation reports STYLE-007 there; a boundary between invocations/physical
tokens on different lines reports STYLE-008. This is an explicit native macro
adaptation, not a claim that the invocation name contains adjacent quotes.
The reader does not guess token columns inside an expansion. Source includes,
logical remapping and UTF-8/16/32 physical coordinates remain verified.

The consumer additionally classifies original pooled string expressions before
publication. Removing every join and resetting the module count to zero must
not disguise an unclassified folded literal as clean absence. Ordinary known
tokens/groups and actual nonliteral origins remain valid; this preflight does
not demand unrelated optional predecessor rows when the other facts already
classify a value. A bounded predecessor walk stops at each validated token or
group instead of repeatedly traversing all prefixes of a long run.

All source and structural validation precedes publication. Missing facts,
cycles, inconsistent ownership, duplicate independent edges, missing macro
provenance, reduced models and stale sources refuse atomically.

## Integration

Final module `fb_linter_implicit_literal_inputs.bi` is
`552851E79718D5764B2F060B4E5FFE25D1A3401997431782084E5A7C7624F857`.
Final candidate `fb_linter_implicit_candidate.exe` is
`D251E621F3739A8A5C40C2FE288864279AFAD377C1FA635B170EEBF2F823F056`.

Adopt the module after the literal/quote/adjacency helpers, replacing its private
absolute adjacency include with the owner's canonical relative include. Add
`FblintRunContextRule(RunImplicitLiteralChecks, FilePath)` to root-context
dispatch and retain full contract/constant inputs for both IDs under the style
profile or explicit selection. Update their explanations. No catalogue ID or
count changes are needed.

Inside legacy `RunStringLiteralRuleChecks`, after the existing options call,
disable **only** its `CheckSameLine` and `CheckContinued` branches and return if
neither initializer nor explicit checks remain. Do not disable the shared
`StringLiteralRuleOptions` function: the new consumer reuses its established
selection and precedence. Preserve STYLE-009 and STR-018 logic. The mechanical
private staging is in `qualify-implicit.py`.

No shared main, catalogue, semantic reader, consumer, version, inventory,
generator or installed image was edited. The final actual-source private build
is warning-clean and has zero frontend/later drift.496 current qualification
pins include480 canonical build inputs. Two private linter builds used the same
fixed image slot; the second removes repeated preflight work. There are no
old-image archives or copied compiler trees.

## Final accepted evidence

There are61 focused controls and29 independently read native full models,
including two retained model/diagnostic pairs. All positive controls have zero
operational errors. Fifteen expected atomic refusals publish no findings.

- `IMPLICIT-LITERALS-QA02.json`:19 controls;21 exact primary boundaries on
  Linux, Win32 and Win64; live/bundle, binary transport, independent selection,
  jobs4, ignore, disabled semantics, unchanged fix bytes and damaged contracts.
- `IMPLICIT-LITERALS-BOUNDARIES02.json`:27 controls/20 models; all dialects,
  three Option Escape contexts, generated/physical macro boundaries, nested
  calls/expressions, mixed-line runs, includes/remap, five BOM-marked encoded
  source modes, suppression, real jobs1/4 finding-object equality, stale source
  refusal and actual native value assertions. Existing public/private
  STYLE-009 and STR-018 sites agree, including explicit-preference precedence.
- `IMPLICIT-LITERALS-CONTRACTS03.json`:12 controls/three models; healthy wire,
  complete group stripping/count reset, cycles, ownership, duplicate edges,
  macro provenance, correctly optional predecessor rows, reduced modes, actual
  unselected strict/style profile behavior and genuine empty join coverage.
- `IMPLICIT-LITERALS-SCALE01.json`:one accepted native512-part run has all511
  exact boundaries. The2,074-byte source yields a1,144,952-byte disposable text
  model; compile, independent read and exact lint complete in12.801 seconds
  under concurrent focused qualification. This is bounded evidence, not a
  comparative performance benchmark.
- `IMPLICIT-LITERALS-READY01.json`:two retained-model controls, including all
  three joins in the executed runtime fixture, current pins and strict clean
  lint for all three authored FB source files.23 generated boundary/runtime
  source files also lint cleanly.
- `IMPLICIT-LITERALS-QA02-BUILD.json`:accepted actual-source build provenance.
  Earlier receipt failures were a wire-controller footer insertion and an
  incorrect demand for unused predecessor rows; neither is a final gate.

The native runtime reports `IMPLICIT_RUNTIME_PASS` after four assertion sites,
including preserved numeric-escape boundaries and wide units. Full source
qualification, native Unix execution and combined/installed proof are not
claimed. Both installed images remain linterBD09C9B7/compilerB73CDB58.

Dedicated integration should adopt both complete consumers, qualify the actual
combined and installed pair, then update the exact two inventory rows and
durable generator overrides. All earlier packets and peer reservations remain
frozen. Disposable C, assembly, models and executable probes are removed by the
owning temporary-directory controllers; only the small retained models and the
single fixed candidate remain with source and receipts.

<!-- end of UPSTREAM-IMPLICIT-LITERALS-HANDOFF.md -->
