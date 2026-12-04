<!-- Project: fb-linter upstream audit
File: UPSTREAM-LATE-ITEM-HANDOFF.md
Purpose: Hand off native block-local item ordering advice.
Responsibilities: Original predicate, language differences and focused proof.
This file intentionally does NOT install tools or close inventory rows.
-->

# Local items after ordinary statements, 2026-10-16

Ready for dedicated-owner combined qualification: Clippy
`items_after_statements`, proposed explicit-only warning `FBL-DECL-033`,
category `decl`. `LATE-ITEM-READY01.json` freezes seven authored inputs under
`C:\fblint\build\late-item-work`. The initial probe is optional evidence,
not a build input. Current inventory remains590 open; this handoff closes no row.

## Original predicate and native mapping

The [original checker](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/items_after_statements.rs)
skips a block's leading item sequence, then reports later non-macro items.
Macro definitions are ignored. A later item's different syntax context stops
that block's remaining item checks; external-crate macro blocks are excluded.
Rust items are available throughout their block, which motivates its message.

The native rule is an explicitly selected layout policy, not a transfer of
Rust visibility semantics. FreeBASIC item declarations are sequential. A real
native test rejects use before a fresh constant declaration, accepts use after
it, and accepts a constant placed after ordinary statements. The late layout
is therefore not presented as a compiler error or unsafe program. There is no
automatic hoist, reorder, insertion or removal.

Accepted CONST, TYPE, UNION, ENUM and prototype declaration statements are
item categories. DIM, VAR, STATIC and other ordinary statements begin the
non-item portion of a block. A native compiler rejects procedure-local
prototypes with error61; no valid function-local prototype is invented to
exercise the rule. Module startup streams, namespace/EXTERN bodies, aggregate
members, enumerators and assembly contents are not runtime statement blocks.
Their nested real procedure bodies remain independently eligible.

IF arms and CASE clauses have independent leading-item sequences. Loop, WITH,
SCOPE and procedure bodies use actual compiler block ownership. A nested block
does not inherit its parent's already-seen statements. A block header itself
is an ordinary statement in its parent. Closers are not new body statements;
the implementation preserves opening statements when a compound declaration
or inline construct also owns its closing observation.

Native CPP expansion identities supply the context comparison. Leading items
do not stop a block even if generated. After an ordinary statement, an item
from a different expansion stops only that block's subsequent checks. Nested
blocks still qualify independently. Items and statements generated within the
same whole-procedure expansion can qualify together. FreeBASIC has no Rust
crate/hygiene boundary: the rule does not guess one from a header's filename.
Normal source/exclusion and suppression policies still control reporting.

## Implementation and integration

`RunLateItemChecks` consumes accepted ST/STE, BLK/BEND, IF arm membership,
SELECT clause and macro-origin observations. Compiler-native declaration
tokens establish item categories; no line parsing, delimiter guesses or
fixture-name matching is used. Sparse bounded state is keyed by native block
or arm rows, rather than allocating per-source-row state for this policy.
Work, state and finding budgets refuse atomically. Fresh FILE fingerprints,
verified opening tokens or real introducing macro invocations provide sites.
Logical `#line` filenames are not fabricated physical locations.

Existing public B73 supplies every required fact. No compiler edit, private
producer, new capability, compiler rebuild or runtime-library change is needed.
`qualify-late-items.py` specifies only these checked private integration hooks:

- include the consumer after the native include module;
- dispatch through `FblintRunContextRule` after existing include checks;
- retain full contracts/constants when DECL-033 is explicitly enabled;
- add the catalogue entry and explanation.

There is no new CLI/configuration option. Explicit rule or `decl` selection
enables the check; ordinary profiles are unchanged. Category tests exclude
existing link-contract rule DECL-013 because those tests deliberately have no
project linker inputs. Other existing declaration advisories remain visible;
this is category routing evidence, not complete link-contract qualification.

## Final focused qualification

All36 final controls pass against nine independently read full native models:

- `LATE-ITEM-QA01.json`:18 controls/five models, nine exact baseline sites.
  Native types, aliases, unions, enums and constants, ordinary storage,
  separate IF/ELSEIF/ELSE and CASE prefixes, macro stop semantics and a wholly
  generated procedure pass. Linux/Windows32/64, text/binary, UTF-16, live models,
  jobs, suppression and fix-without-edit pass. Six damaged capability, arm,
  clause, closer, opening or macro-start contracts refuse atomically.
- `LATE-ITEM-EDGES02.json`:14 controls/three models, eight exact boundary sites.
  FOR/DO/WHILE/WITH, inline IF, nested prefixes, labels and block-local macro
  stops pass. Included/remapped sites, default/group/ignore behavior, dry-run
  no-hoist, actual two-root jobs1/4 finding-object/order parity and all four
  dialects pass. A separate native error61 control proves the prototype boundary.
- `LATE-ITEM-SEMANTICS01.json`:four controls/one model. Fresh-constant visibility
  before/after its declaration and a valid late item are checked by the actual
  compiler. A supplied-model `--fix` check retains exact source bytes and offers
  no edits. Strict source lint is clean across the consumer, two fixtures and
  the generated valid-order example.

The one O0/multithreaded private consumer build has no warnings, source-read
drift or later drift. Final freeze rechecks490 pins, including all480 canonical
linter build inputs. Candidate:
`63629F16F389307CF8B185DCAEDBE63729EAB1B42ECEE59BA352DDAA920A56A4`.
Full module, controller, compiler/public-image and final receipt hashes are in
the ready manifest. Installed linterBD09C9B7 and producerB73CDB58 remain intact.

Failed exploratory receipts are preserved honestly: PROBE01 tried an illegal
function-local prototype; EDGES01 selected the existing link-dependent DECL-013
without its project link inputs; RUNTIME01/02 tried forbidden redeclarations
while exploring shadowing. Neither runtime sample executed. The obsolete
runtime controller was replaced with valid native acceptance/rejection controls;
no runtime-behavior or successful-hoisting claim is derived from those failures.
Final controllers use the same consumer image and unchanged compiler.

Temporary build/probe/test scratch is removed. No shared source, reader, main,
catalogue, version, generator, inventory, object, installed tool or earlier
qualified packet was changed. Whole-source lint, native Unix execution and
runtime execution are not claimed.

## Owner action

Adopt the narrow consumer/hooks, run the focused controllers against the actual
combined and installed pair using owner-owned controller copies, then reconcile
the exact Clippy row and durable generator override. Preserve this frozen worker
packet and keep DECL-013's separate linker prerequisite explicit in group tests.
Do not repeat unrelated broad compiler or source matrices for this layout rule.

<!-- end of UPSTREAM-LATE-ITEM-HANDOFF.md -->
