# Native declaration separation

Project: fb-linter upstream audit

File: UPSTREAM-DECLARATION-SPACING-HANDOFF.md

Purpose: Hand off Ruff E301/E302/E305 adaptations using native declaration
boundaries. This packet does not install tools or modify the inventory.

## Status and ownership

Easy-worker packet, 2026-10-16, coordination `throughput-handoff-20261010`.
Work is under `build/declaration-spacing-work`. Dedicated integration owns
shared source, compiler/readers/main/catalogue, combined qualification,
installed acceptance and inventory credit. Current590 open remains314 deferred
and276 partial. A passing private image is not an installed release.

The final receipt is `SPACING-READY01.json`, with its exact pinned inputs and
acceptance limits. Earlier packets remain frozen. No compiler source, producer
image, version, shared catalogue or installed executable changed in this batch.

## Original policy and native meaning

`original-references.json` and `original-test-references.json` retain the Ruff
checker, license, four first-line examples and mixed E30 source/stub/import
fixtures at revision `c4d0597b5c5b3e532fe8be7a129e307bef70147d`. The original
checker is `crates/ruff_linter/src/rules/pycodestyle/rules/blank_lines.rs`.

The three explicit-only IDs are:

- FBL-FMT-037, E301: one blank line before actual native member definitions.
- FBL-FMT-038, E302: two blank lines before module/namespace routine and named
  TYPE/UNION definitions when there is a preceding native sibling unit.
- FBL-FMT-039, E305: two blank lines between a completed routine/aggregate and
  the next ordinary sibling statement.

These are optional presentation conventions, not compiler correctness rules.
FreeBASIC methods are defined outside their TYPE, so native owner identity,
not indentation or a Python class-body shape, selects the one-line convention.
Static methods, property accessors, constructors and destructors share that
definition rule. Prototypes are not definitions; adjacent DECLARE statements,
including TYPE member prototypes, remain quiet. A first definition in a native
scope is quiet. TYPE internals, procedure-local types, enum entries and aliases
are not mistaken for top-level classes. Namespace/extern scope comes from
BLK ancestry, not leading whitespace. Compact `NAMESPACE A.B` headers can own
several native blocks and use their outermost sibling extent correctly.

The upstream maximum consecutive blank run is retained across attached comments;
two isolated one-line gaps do not add up to two lines. Block-comment prose and
continued logical statements do not create separation. Adjacent written
one-line definitions may remain grouped. Macro-generated multiline bodies are
not treated as written one-liners merely because their invocation fits on one
physical line. EOF has no following boundary and produces no after-definition
warning. No automatic fix or profile-default warning is added.

## Implementation and prerequisites

`fb_linter_declaration_spacing.bi` uses existing complete procedure/type input
readers, native ST/STE/BLK/BEND, macro origins and verified physical LOC ranges.
The shared statement-layout interval sweep independently checks endpoints
against exact source bytes before this pass publishes anything. Source hashes,
decoding, nested comments, keyword-table changes and publication budgets retain
their existing fail-closed checks.

The measured first candidate had two real defects, retained in QA01 and
EDGE-PROBE01: it exempted multiline macro definitions as one-liners and parsed
an invalid string inside an inactive conditional. The corrected candidate uses
MR evidence for the written-one-line decision and native PPS/PPD/MAP receipts
for inactive ranges. It never evaluates a conditional or guesses activity from
`#If` text. MAP's physical LOC establishes the compiler's logical/physical line
delta; repeated logical filename/line changes are handled in observation order.
Each source occurrence has its own state, including repeated include contexts.
Skipped contents are opaque code barriers, not accepted comments. Missing skip
evidence on the malformed inactive control refuses atomically with no findings.

Source units are sorted by source occurrence, native sibling scope and physical
position using bounded merge sort. Source views are processed by occurrence,
without the initial file-by-unit cross-product scan. Limits are250000 units,
the shared250000 physical-line maximum and268435456 work units. Native source
revision and shared statement-layout budgets still apply.

No compiler extension or producer rebuild was needed. The tested producer is
the unchanged public B73 image. Full/reduced model handling is checked through
the actual consumer rather than assumed from a zero compiler exit.

## Focused qualification

- `SPACING-BUILD03.json`: warning-clean private image,486 BASIC source pins,
  zero frontend drift. The transient45 MB generated C was removed by the normal
  compiler cleanup; it is not retained as a backup.
- `SPACING-QA03.json`:46 controls, including8 atomic refusals. Eight exact main
  sites agree across Linux/Win32/Win64, text/binary and jobs1/4. Live compiler
  invocation, five BOM encodings, physical #LINE, included bodies, comments,
  block prose, continuations, one-line groups, compact namespaces, prototypes,
  macro bodies, all four dialects, suppressions, default/disabled selection,
  actual nonwriting fix mode and stale/missing/reduced contracts are covered.
  Remapped and repeatedly remapped inactive malformed strings accept correctly.
- `SPACING-MEMBERS02.json`: five additional controls, including static methods,
  getters/setters, constructors/destructors, nested types, prototype groups,
  one-line members and after-definition comment attachment.
- `SPACING-FREEZE04.json`: retained main/inactive model pairs, exact FBL010 and
  FBL-STYLE-004 neighboring behavior, catalogue uniqueness/order, three rule
  explanations, strict source lint of eight BASIC files at0/0/0 and the adoption
  patch dry-run. All seven replay/neighbor/explanation controls pass.

The first freeze exposed an existing FBL010 refusal on the inactive invalid
string. Both old and candidate images have the same zero-finding operational
refusal when that neighboring rule is selected. The final freeze verifies that
unchanged baseline explicitly, rather than claiming to fix FBL010 or weakening
its check. New FMT037/038/039 selection accepts the same source and reports its
one real boundary. Both retained models are reused, not regenerated. A future
shared source-formatting integration can reuse the native skipped-range logic
for FBL010; that separate repair is not hidden inside this policy packet.
The second freeze then exposed a controller-only catalogue parsing assumption:
the existing CLI prints literal backslash-t separators, not whitespace cells.
The final controller reads the actual rule-ID grammar. Product inputs and the
candidate binary did not change for those controller corrections. Catalogue
review then showed four already staged shared IDs beyond installed .242, and
the private three-ID addition had not incremented its display-count constant.
The final preparation derives the count from the canonical source and adds
three. The final gate compares IDs/order to that actual shared preimage,
reports the four preexisting pending IDs separately, and checks that the CLI
header count agrees with all699 listed IDs. BUILD03 and the final QA/member
receipts qualify the corrected image, not the old count-mismatched candidate.

The separate edge-probe receipts are measurements, not extra accepted-rule
controls. Their raw QB DATA example is rejected by the native compiler as an
unterminated block comment; it is not counted as a successful lint program.
Target exports are Windows-hosted frontend checks, not native Linux execution
or whole-project qualification. No unrelated broad suite ran.

## Adoption and limits

`declaration-spacing.patch` adds the new include and three catalogue IDs,
connects the existing semantic dispatch and semantic-request gate, and supplies
the standalone policy module. It also adds the actual CLI rule explanations.
It does not replace shared readers or the statement-layout policy. The staged
main/contracts/catalogue copies exist only to build the bounded private image.
Use the patch hunks, not whole-file replacement, when combining other workers.

The pass requires complete physical unit boundaries. It refuses inconsistent
or unavailable endpoints, cross-physical-source unit extents, unsupported
partial-line skipped ranges and resource exhaustion instead of fabricating a
blank-line claim. It does not invent a Python decorator, notebook, import-sort,
or `.pyi` policy for FreeBASIC. `.bi` files are not categorically typing stubs:
their actual definitions are checked while declaration-only groups stay quiet.

Integration must qualify its combined source against the selected producer,
promote and verify installed behavior, then decide the inventory dispositions
and update the durable reducer. Private qualification earns zero inventory
credit. Public .242/B73 and the SDK are unchanged; one private linter slot and
no private compiler image, object files or generated C/ASM are retained.

End of UPSTREAM-DECLARATION-SPACING-HANDOFF.md.
