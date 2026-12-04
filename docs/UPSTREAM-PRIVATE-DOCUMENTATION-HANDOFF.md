# Private item documentation

Private READY, 2026-10-30. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

The canonical linter remains `C:/fblint/src/fb_linter.bas`. This private packet is
`C:/fblint/build/private-doc-work`. The dedicated integration task owns shared
composition, acceptance, upstream inventory credit and installation.

## Rule and reference

Explicit, report-only **FBL-DOC-025** provides the meaningful native counterpart
of Clippy `missing_docs_in_private_items`. It reviews non-public module and
aggregate items that have no associated nonempty documentation comment.

The reference implementation is pinned at Clippy commit
`3d20cbf587bb94680118993343e4c0ebc431c70a`:
[missing_doc.rs](https://github.com/rust-lang/rust-clippy/blob/3d20cbf587bb94680118993343e4c0ebc431c70a/clippy_lints/src/missing_doc.rs).
The upstream rule uses effective visibility, excludes body-local items,
generated expansions and trait implementations, and distinguishes private-item
documentation from public documentation. The FreeBASIC policy uses actual native
visibility, excludes procedure-local declarations and generated items, and
exempts overrides whose signatures implement another declaration's contract.
Rust attributes and crate/re-export rules have no direct language counterpart.

## Compiler evidence and responsibility

No compiler or reader change is added. Reuse the sealed DOC-021 producer
`build/parameter-doc-work/compiler/fbc-parameter-doc.exe`, SHA256
`AE86DD5B0AECB269B098A3EE364BC123A4049D0DF64E34BB357250DD59385B00`.
The parent is `build/parameter-doc-policy-work/DOC-POLICY-READY01.json`, SHA256
`5EB6AFD7F8ABAB9ACB50A599CE17B980F04FD3E529FBB25A875D137AEA0C063B`.

`fb_linter_identifier_hint_inputs.bi` extracts the existing closed identifier
validator from `fb_linter_type_hint_rules.bi`. It preserves module counters,
binding/token ownership, macro provenance, original spellings and selected
binding checks. The original suffix policy and the new documentation policy use
the same validator. Storage grows with actual inputs; the binding ordinal uses
the existing closure map instead of adding another row-sized array.

`fb_linter_private_doc_inputs.bi` selects documentable native symbols, follows
effective visibility through owners, rejects locals, validates original name
tokens, and joins source statements and procedure occurrences. Non-public
constants, storage, enum types/members, fields, methods and special members are
covered. Public declarations remain outside the policy. Typedef/aggregate items
qualify only when the compiler actually reports them as non-public. In the pinned
producer, some written `Private Type`/alias forms retain public native metadata;
the source keyword is not treated as evidence of privacy.

Procedure declarations and definitions share one native symbol's documentation
coverage, so an implementation comment can document its prototype. Overloads and
same-spelled items in different namespaces retain distinct identities. Native
procedure ABI origins exclude expanded headers without pretending a missing
physical range is an ordinary source declaration.

## Comment convention

`fb_linter_private_doc_groups.bi` adapts the qualified comment grouping convention
to containers. Native enum/aggregate statement envelopes include their bodies;
standalone body comments therefore belong to the following declaration. They do
not document the containing type. A trailing comment on the native declaration
name's line can document the container itself. Ordinary non-container declaration
headers retain their native span and trailing-comment behavior.

Independent block markup, file/function subjects, source occurrences, fresh byte
revisions, and physical coordinates reuse the qualified parameter documentation
inputs. Ordinary nonempty associated comments count as documentation; FreeBASIC
has no Rustdoc attribute category. Documentation content and prose quality are
not inferred. Code examples can be documentation. A bare `fblint:` control is
metadata, so suppression still requires the normal publication setting.

`fb_linter_private_docs.bi` aggregates coverage per symbol, emits at most one
finding per undocumented item and publishes only after all validation and budget
checks pass. No comment insertion, visibility edit or signature change is offered.

Required capabilities are `identifier-type-hints`, `procedure-typing-inputs`,
`procedure-callback-inputs`, `declaration-typing-inputs`,
`accepted-line-comment-markers`, `accepted-block-comment-spans` and
`statement-opening-tokens`. Automatic export explicitly requests both `hints`
and `declarators`; an all-facts external bundle alone does not prove that path.
Missing or incomplete native facts refuse analysis atomically. No-semantic mode
does not fall back to source-name or keyword guesses.

## Qualification and adoption

- 13 configurations and 231 exact observations pass: 19 modern-language sites
  and 11 in each legacy dialect. The matrix includes six source encodings,
  Win64/Win32/Linux, text/binary models and GCC/Clang/LLVM.
- The common identifier refactor retains exactly 35 old-consumer type-suffix
  findings on each of three targets, for 105 unchanged diagnostic observations.
- 39 refusal/policy controls, ten scope checks, two cold/warm cache checks and
  two patch checks pass. Automatic exports request the actual required facts.
  Cold/warm scans retain 19 findings with result-cache hits 0/1.
- All 12 changed production BASIC files lint clean. The 21 deliberate fixtures
  retain two reviewed encoding advisories; no suppression was added for them.
- The actual 763-include build has zero drift and no compiler diagnostics.
  Fifteen consumer inputs/generated outputs have exact adoption postimages.
  No new compiler source, schema, reader patch or installed promotion is included.

The READY receipt supplies final measurements, exact image identities and pins.
The 28-case fixture covers private/public declarations, enum and member ownership,
multiple declarations, prototype/body documentation, constructors/destructors,
overrides, generated declarations and local-item exclusions. Focused scope cases
add physical include remapping, namespace identity, Unicode/legacy columns,
overloads, body comments, genuine suppression and jobs 1/4. The common identifier
refactor is compared against the sealed old consumer on the original suffix
fixture across three targets.

`private-doc-consumer.patch` and `PRIVATE-DOC-ADOPTION01.json` contain exact
preimages/postimages against the parent, including generated registry outputs.
Compose the parent chain before applying this consumer patch. There is no new
compiler patch, schema change or reader patch. The producer's prior emission and
independent-reader receipts remain inherited evidence. No unrelated broad compiler
suite, combined-source acceptance or installed promotion is claimed here.

<!-- end of UPSTREAM-PRIVATE-DOCUMENTATION-HANDOFF.md -->
