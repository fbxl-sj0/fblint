# Selected REDIM construction facts, 2026-10-15

Integration-owner common-contract work, not another upstream rule reservation.
Installed .234 includes the native reader prerequisite. The producer is private;
installed producer 17C0FE is unchanged. This batch closes no upstream rule by
itself. E211 is a separate completed consumer handoff in .234.

Private producer `bin/fbc-audit-integration.exe`:
`6690C2F147A6A9ED926FF2662EF3CC49473F5295A7FA2AC5EB3529A5B02F344D`.
`REDIM-CONSTRUCTION-COMPILER02.json` pins its 260 compiler inputs and a
zero-drift incremental build. Preserve this image while a consumer uses it.

The runtime lowering helper `rtlArrayRedim` has an optional selected-constructor
output. It returns the actual callback chosen by `hGetCtorDtorForRedim`, only
after building a non-null checked runtime tree. `hEmitVarDecl` records that
selection as `redim-constructor`. Generated dynamic-field initialization uses
the null default and creates no extra written REDIM. `rtlArrayRedimTo` is
unchanged. Existing source edits in the parser and exporter were preserved.

The additive schema-27 `I` kind carries the existing exact owner, procedure,
element type and signature. Construction K observations carry the statement,
source context, optional macro invocation and module closure count. Statement
and source must be nonzero and agree. Native readers accept the new I kind
only in schema 27 and validate construction identities before publication.
The static-construction policy still reports only default/initializer kinds.

For exhaustive REDIM coverage, consumers must require both
`implicit-construction-inputs` and `redim-constructor-selections` to be
available. The latter is new: older producers advertise the former without
REDIM coverage. Compact modes mark the new capability unavailable. No schema
number or binary record layout changes. A selection is not an execution count
or proof of successful allocation. Empty bounds, PRESERVE and conditional
operations retain their callback selection.

Focused proof:

- Old installed producer compiles the fixture but emits zero REDIM observations.
- The private producer emits all 12 reviewed selections: runtime declarations,
  local STATIC, ordinary/PRESERVE/empty-bound operations, fields, BYDESC,
  macros and remapped same-line occurrences. Scalar, destructor-only and
  generated-field controls create no extra constructor observations.
- `REDIM-CONSTRUCTION-CONTRACT04.err.log` passes both focused tests on GCC,
  Clang and LLVM: exact binary/text facts, full/off/compact emitted-code parity
  and 30 independently rejected damaged groups.
- `REDIM-CONSTRUCTION-NATIVE04.json` passes four real producer/transport
  controls and ten native refusal controls through the actual .234 executable.
  The valid models preserve the same one existing global-construction finding;
  corrupt owner/target/type/kind/statement/source/macro/ordinal/closure or a
  missing selection produces an operational error and no partial findings.
  All four emitted C inputs match the installed producer byte for byte.
- `REDIM-CONSTRUCTION-CONTRACT03.err.log` also passes lifetime, selected-argument,
  inferred-declaration and virtual selected-operation regressions. The final
  producer adds only capability advertisement to that tested compiler source;
  `REDIM-CONSTRUCTION-CAPABILITY-DELTA01.json` verifies this in memory against
  the earlier source hash. No source program or constructor was executed.

The native producer/reader code, fixtures and documentation were checked with
the installed linter. See the source-lint logs and .234 qualification receipt;
all 12 unique changed BASIC files have zero source-lint warnings. The .234
backend build retains the same 90 advisory messages as .233 after generated
temporary IDs are normalized; it is not a clean-backend-warning claim.

Do not promote this private compiler alone. It also includes the earlier
virtual selected-operation fix and peer capacity changes. The separate
460-file scan accepted zero models, with 460 unavailable and 460 operational
errors. That is not large-model acceptance. No broad scan was repeated for
this batch. Qualify the producer/consumer capacity boundary before replacing
installed 17C0FE. Keep the four post-build consumer edits listed in
`COMBINED-234-QUALIFICATION01.json` for their completed handoff and next batch.

<!-- end of REDIM-CONSTRUCTION-FACTS-HANDOFF.md -->
