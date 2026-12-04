# Clippy approx_constant / FBL-NUM-062 catalogue extension

One additional upstream counterpart is privately qualified through the existing
explicit FBL-NUM-062. No new ID, shared acceptance, installed promotion or official
inventory credit is claimed. The dedicated integration task owns those steps.

- Root: `C:\fblint\build\math-catalog-work`.
- READY: `MATH-CATALOG-READY01.json`, SHA256
  `D028FE2631B7E49CDCEC650B8C8A7B5510A7EBFAFA76530F0E7C3E886DE75C01`.
- Consumer: `fb_linter.exe`, SHA256
  `716B8EF2C5BC2DB5BAF9F0E8CA80097DBEB3F077C2848AB5C4CEBB41B7CAEC57`.
- Producer: `compiler\fbc-math-catalog.exe`, SHA256
  `7BF101A4107E405ED57CAA48EADEB3465F3A2E7B0CE0480CF4F46E468B3F27B3`.
- Parent mathematical READY:
  `BE43C15AC2BDE166DC3147FD819F24D78A0B4224C5EE2F85C176AD6E98115338`.

The catalogue covers Clippy's 21 constant families. Thirteen names actually exist
in the installed CRT binding, and the inherited rule can express tau through pi.
Other catalogue names qualify only when real canonical project macros are active.
The complete reference fixture explicitly defines those missing aliases; the
SDK-only fixture leaves them absent. The existing not-applicable inventory
rationale therefore needs review, while official row credit stays integration-owned.

The compiler adds `visible-math-catalog-inputs`, preserving the old three-entry
snapshot and its exact shared entries. A second snapshot carries active MD
identities, schema datatypes and native scalar bits for all catalogue entries,
closed by the same per-module observation count. Only compiler-selected active
definitions supply alternatives; missing or noncanonical values cannot do so.

Clippy's width predicate also required one missing lexer fact. Capability
`original-float-width-inputs` exports `original-float-leading-zeros`, which the
lexer already tracked but omitted from the model. Both native and independent
Python readers validate this capability-gated property and retain old-model
acceptance. The policy restores written zeros from facts, then performs exact
binary64 decimal rounding and width checks without rescanning source lines or
depending on a host float formatter. The optional integer zero in FreeBASIC's
`.70711` spelling is handled. Single/Double distinctions remain intact.

FBL-NUM-062 combines the upstream predicates: the existing Ruff-only warning on
`2.71` and its Single coalescing behavior remain. They are identified as preserved
results rather than counted as Clippy positives. Deliberately rounded constants
can have different semantics, so there is no automatic rewrite.

Qualification uses all 52 pinned Clippy fixture literals: 31 upstream positives,
plus the preserved Ruff-only site. Four complete-catalogue cases have 32 findings
each; four SDK-only cases have 23 each. This adds 23 distinct reference sites with
the complete catalogue and 14 with the installed CRT. Win64/Win32/Linux text and
Win64 binary are covered. Literal numeric separators are adapted to FreeBASIC.

Boundary, inherited, ordinary full-model and live-export checks bring the total
to 310 exact sites in seventeen policy analyses. Twelve CLI/damage controls,
seven independent-reader acceptance/refusal checks, seventeen preserved NUM-058
sites on an old bundle, and six exact generated-C/console comparisons pass.
Original unit recompilation and normalized baseline relink pass. Strict installed
text/style lint is clean on all twenty-one BASIC files. No Rust/Clippy execution,
runtime numerical equivalence or whole-tree acceptance is claimed.

Apply `math-catalog-adoption.patch`, `compiler\math-catalog.patch` and
`math-catalog-reference.patch` above their recorded preimages. Six exact replay
checks and five unchanged registry outputs pass. Seven consumer overlays contain
six changed inputs, including two new helper/data modules and reader wiring.
Three compiler units are recompiled; two source units and one existing header
change, and two headers are new. RTL is unchanged. The reference reader extends
the inherited private index-cast reader. Actual include tracing verifies 746
includes against 685 candidates, with two inherited unused candidates unchanged.

Promotion requires a coherent new pair: older strict readers reject the new
original-float property. Matching compiler version strings are insufficient.
Current source, SDK and artifact pins all verify: 3,649 unique pins. The packet
retains 51,202,027 bytes before READY metadata; 1,923,627 bytes of export scratch
were removed. No shared source, installed tool, sibling packet or peer reservation
was modified.

Reservation is released. The broader medium-worker goal remains active.

<!-- end of UPSTREAM-MATH-CATALOG-HANDOFF.md -->
