# Original declaration visibility

Project: fb-linter upstream audit

File: UPSTREAM-EXPLICIT-VISIBILITY-HANDOFF.md

Purpose: Hand off Rubberduck `ImplicitPublicMember`, existing FBL-DECL-019,
using compiler-owned original declarations and aggregate access sections.
This packet does not install tools or change inventory.

## Status and ownership

Easy-worker packet, 2026-10-16, coordination `throughput-handoff-20261010`.
Product inputs are in `build/explicit-visibility-work`. Dedicated integration
owns shared compiler/readers/main/catalogue/inventory, combined qualification,
installed acceptance and promotion. Earlier packets stay frozen. Official
inventory remains590 open:314 deferred and276 partial. This row receives no
closure credit before combined and installed acceptance.

The final manifest is `VISIBILITY-READY01.json`; qualification and retention
receipts are described below. Private images are not installed releases.

## Original predicate and native adaptation

The original checker and tests are retained at Rubberduck revision
`fae50adab188126a5e7d2a1cefc3328cc18af482`. `original-references.json` pins
URLs, Git blobs and SHA-256. The reference license is retained in the frozen
variable-declaration packet as `original-LICENSE`, SHA-256
`8CEB4B9EE5ADEDDE47B31E975C1D90C73AD27B6B165A1DCD80C7C545EB65B903`.

The upstream predicate is implicit accessibility on procedures, functions,
property accessors, enums and UDTs. It is not limited to module Sub/Function
definitions. The replacement retains the explicit-only existing rule ID and
runner while covering the corresponding accepted FreeBASIC constructs:

- Module/namespace Sub and Function definitions without written access.
  EXPORT is explicit intent. External DECLARE prototypes are excluded.
- Instance/static method and property prototypes before the first explicit
  TYPE access section. Out-of-type bodies do not produce duplicate advice.
- Named TYPE, UNION and ENUM declarations at module/namespace scope, and
  nested named aggregates/enums before an explicit parent TYPE section.
- Nested TYPE bodies start independent access-section state. UNION members
  are excluded because UNION does not offer TYPE-style access sections.

Explicit sections of any access kind remain quiet. Fields, constants, aliases,
anonymous enums, enum members, constructors/operators and procedure-local types
are not added to the upstream categories. QB stays quiet because its portable
source syntax does not provide the same explicit choice.

Written omission and effective privacy are different facts. OPTION PRIVATE
and pragma private do not make the written choice explicit; the routine
message does not claim these routines are effectively public. Likewise the
native parser accepts PUBLIC/PRIVATE before TYPE/UNION but does not use those
annotations as module privacy boundaries. Aggregate advice explicitly explains
that namespace/header boundaries determine exposure. No visibility, ABI or
source rewrite is performed, including under actual `--fix`.

## Consumer and producer changes

Replace `src/fb_linter_procedure_type_rules.bi` with the private same-named
module using `visibility-policy.patch`. Relocate its single include after
`fb_linter_formal_name_contracts.bi` using `visibility-main.patch`; the existing
runner stays in place. Update the shared FBL-DECL-019 summary during integration
to describe routine/member/aggregate declarations, not only module procedures.
That documentation-only shared update is left to its owner.

The consumer uses existing procedure typing/ABI/spelling, type spelling,
aggregate access and macro-origin capabilities. It checks complete occurrences,
native source ownership, original S names rather than merged T names, source
freshness and physical/macro name ranges. Compiler-accepted128-character names
are verified against physical spelling without pretending the longer suffix
belongs to symbol identity. Missing, inconsistent or over-budget facts refuse
atomically before publication. No new schema capability or shared reader is
needed.

One demonstrated producer prerequisite is supplied by
`visibility-compiler/aggregate-kind.patch`:

- `parser/declarations/parser-decl-struct.bas` supplies the actual aggregate
  declaration token before the existing TYPE parser-stack push.
- `tooling/semantic-constructs.bas` stores that token in reset, statement-owned
  observer state and uses it to choose the BLK kind.

Public B73 compiles PUBLIC UNION normally but exports its block as TYPE because
it guesses the aggregate kind from the statement's first token, PUBLIC. That
disagrees with selected UNION layout and correctly fails reader validation.
The fix preserves the original PUBLIC/PRIVATE ST token, the shared TYPE stack
identity, layouts, ABI headers and ordinary compilation. It corrects an existing
fact rather than weakening a reader or adding a new capability. The private
producer rebuild replaces only these two objects, borrowing185 pinned shared
objects read-only and no unrelated private macro object.

## Focused evidence

- `VISIBILITY-BUILD02.json`: warning-clean private linter build,484 BASIC pins,
  no input drift, transient generated C removed.
- `VISIBILITY-COMPILER01.json`: two-object producer build with pinned shared
  objects/runtime and zero drift.
- `VISIBILITY-QA02.json`:43 controls,17 atomic refusals and37 model contexts.
  Fourteen exact sites agree across Linux/Win32/Win64, text/binary and jobs1/4.
  Includes, physical #LINE, five BOM encodings, macro declarations, continuations,
  colon statements, defaults, exports, QB/deprecated, disabled/default selection,
  suppression, live invocation and actual nonwriting fix mode are covered.
- `VISIBILITY-EDGES04.json`: six accepted boundaries for static methods,
  getter/setter pairs, nested reset, UNION members, qualified definitions,
  macro sections and native identifier truncation.
- `VISIBILITY-PRODUCER01.json`:24 controls, including full/text/binary/reduced/off
  GCC parity on three targets, Win64 GAS64 parity, expected old-producer UNION
  rejection, old-consumer acceptance and three-module reset. Corrected UNION
  blocks retain original PUBLIC/PRIVATE opening tokens.
- `VISIBILITY-FREEZE02.json`: two durable model/diagnostic replays, exact
  neighboring FBL-DECL-020/029 finding parity, strict nonsemantic source lint,
  three adoption patch dry-runs, final pins and bounded artifact accounting.
  The first freeze stopped on the existing legacy fixture's expected warning28
  (return method mismatch). The final controller checks that exact warning and
  reuses the already retained model pairs; no product rebuild was needed.

These are Windows-hosted target exports/backend parity controls, not native
Linux execution or whole-compiler qualification. No unrelated broad tests ran.

## Earlier type-hint proof supplement

`TYPE-HINT-WIRE-SUPPLEMENT01.json` corrects six mutation controls from the frozen
ObsoleteTypeHint packet. The original controller used backslash tab escapes,
which proved refusal but not the intended payload-domain errors. The supplement
uses FBCSEM percent escaping with decoded roundtrip checks. All six models pass
independent structural/location/freshness validation, then fail atomically at
their exact intended consumer check with zero findings. Earlier packet files,
producer, linter and READY manifest remain unchanged. This improves evidence
only and earns no additional inventory credit.

## Integration order and limits

1. Verify the final manifest and shared preimages. Rebase the two producer
   changes with other pending observer work rather than replacing shared files.
2. Adopt the corrected producer and run its existing reader validation.
3. Adopt the policy and include relocation, update the shared rule summary,
   and qualify the combined image with its selected compiler.
4. Verify installed replay/CLI behavior, then update the original inventory row
   and official count if accepted. Do not count private QA as installation.

No version, public executable, shared catalogue or inventory edit is included.
There is one private linter image and one private producer image, with two
producer objects and no retained generated C/ASM. Failed earlier probe receipts
remain explicitly failed; the numbered final receipts above supersede them.

End of UPSTREAM-EXPLICIT-VISIBILITY-HANDOFF.md.
