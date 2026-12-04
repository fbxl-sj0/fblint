# Native duplicate constructor documentation

Private READY, 2026-10-30. Owner: medium worker
01a11122-c112-7b00-9ebe-3a57f9e92562. Shared composition, combined acceptance,
official inventory credit and installation remain integration-owned.

## Rule and native contract

Explicit FBL-DOC-028 reviews parameter entries repeated on a FreeBASIC aggregate
and its constructor. It implements Pylint W9005's documentation ownership intent
using native aggregate/procedure identities and original source parameter slots.

The constructor owner must agree with its actual hidden THIS formal and normalized
receiver type. Per-header source snapshots preserve written parameter names and
ordinals. Type-level entries bind through the declared constructor signature;
definition entries bind through the definition's own names. A renamed parameter
can still be the same slot. Equal names at different positions do not establish
duplication. An anonymous declaration can use the named definition at that same
position for type-level binding, without inventing anonymous declaration labels.

FreeBASIC has overloaded constructors, so an entry must overlap on a real native
slot. Disjoint real parameters, stale labels, ordinary methods and type-only
fields do not trigger this policy. This is a deliberate native distinction from
Pylint's broad test for any parameter documentation in both Python docstrings.
One finding identifies each affected constructor, preferring its definition site.
There is no automatic deletion or claim that two descriptions say the same thing.

## Comments and source scope

Compiler-accepted line markers/block spans, physical declarations and identifier
bindings determine ownership. A type body cannot supply its containing type's
documentation. Doxygen/Epytext/Sphinx parameter fields and Google/NumPy parameter
sections are supported. Numbered source slots handle prototype/body renaming;
native identities keep unrelated same-named types and overloads separate.

File-level units, fenced/Doxygen examples, body-local comments and stale labels
do not acquire duplicate claims. Separate native block-comment units retain
independent file/example state. Source freshness, SDK filtering, real suppression
and ordered atomic publication apply. Constructor syntax is FB-only: minimal
FBLite/Deprecated/QB probes receive compiler error146 and are not model acceptance.

## Shared helper and adoption

- 28 source cases across 11 configurations produce 143 exact observations.
  Six source encodings, Win64/Win32/Linux64, text/binary models and
  GCC/Clang/LLVM are covered. Constructor syntax is rejected with error146
  in three minimal legacy-language probes; no legacy model is counted accepted.
- Twelve scope checks cover included declarations, physical line remapping,
  distinct same-named type owners, private constructors, disjoint real slots,
  body comments, anonymous declarations, suppression, encodings, two roots and
  unchanged private-doc behavior. The original private-only corpus retains19
  findings. A separate two-constructor swapped-name test produces exactly one
  finding; it caught and corrected the initial union-of-labels false positive.
- All30 refusal/policy controls, two cold/warm cache checks and two adoption
  patch checks pass. Automatic exports request hints and declarators. Cache
  hits are0/1 with13 findings each. All ten changed production BASIC files lint
  clean;22 intentional fixture files retain two reviewed encoding advisories.
- The actual769-include build has zero input drift or compiler diagnostics.
  Thirteen consumer postimages include the optional subject privacy filter.
  No new compiler/schema/reader patch or installed promotion is included.

The existing native declaration documentation collector gains an optional privacy
filter. Its default remains private-only. This policy reuses the same checks for
source origin, local/generated exclusions, exact bindings and container ranges
while admitting public aggregates and constructors. The old private-doc corpus
retains its19 findings on the candidate.

The packet is `C:\fblint\build\constructor-doc-work`, above sealed return-doc
READY BEBD8733. Producer AE86DD5B is reused; existing semantics supply all required
ownership, receiver, signature and comment information. No new compiler/schema/
reader patch is included. Apply exact consumer postimages through the integration
composition process, regenerate the registry from the composed source and qualify
that actual combined pair. The unapplied patch is relative to the complete sealed
parent chain, not the concurrently edited canonical source. Nothing is installed.

## Bounds and upstream reference

This checks explicit parameter entries in source-owned mapped declarations.
Compiler-generated constructors and external documentation references do not
supply guessed local entries. Documentation correctness and references are separate
policies; this diagnostic does not infer semantic equivalence of prose.

Pylint source is pinned at commit278fc1bec30e8dba13b073e2b43dbb98daacc8cd in
UPSTREAM01.json. The upstream reference is
[W9005](https://pylint.readthedocs.io/en/latest/user_guide/messages/warning/multiple-constructor-doc.html).

End of UPSTREAM-CONSTRUCTOR-DOCUMENTATION-HANDOFF.md.
