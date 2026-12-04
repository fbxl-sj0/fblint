# Ignored parameter documentation policies

Private READY, 2026-10-30. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`. Shared composition, acceptance,
inventory credit and installation belong to the dedicated integration task.
This packet proposes two explicit rules and does not change the installed pair.

## Policy and source contract

- FBL-DOC-029 is the native counterpart of Pylint W9019, useless-param-doc.
  It reviews parameter description entries whose actual written formal names
  match the existing `ignored-argument-names` policy.
- FBL-DOC-030 is the counterpart of W9020, useless-type-doc. It reviews explicit
  comment type entries for those formals. Compiler type annotations alone never
  supply a comment type entry.

The existing case-insensitive POSIX extended naming policy is reused, including
its bounds and validation. The default is `^(_.*|ignored_|unused_)`. This is a
configured naming review, not proof that a value is unused. Even a parameter
read by the implementation can match this policy. Public ABI documentation may
be intentional, so both messages ask for review and neither offers removal.
An empty configuration pattern disables advice; an empty CLI argument retains
the existing argument-validation rejection.

Actual procedure-header identities, original parameter names/modes/ordinals,
accepted comment markers and block spans, native source locations and container
owners govern findings. Prototypes and definitions keep their own written
names. Unnamed slots, varargs and hidden THIS receivers cannot acquire invented
names from prose. Type-level constructor entries bind through the declared API
signature, with a same-ordinal definition fallback only for unnamed slots.
Constructor receiver subtype and owner identity must agree independently.

Field, Google and NumPy entries preserve separate description/type roles. Code
examples, file metadata, stale labels, body-local comments and member names
that are not constructor formals do not supply matches. All source freshness,
capability and closure checks complete before findings are published.

## Implementation and adoption

The parent is `build/constructor-doc-work/CTOR-DOC-READY01.json`, SHA256
`9340508F87A0A19362BB42E503887ECF5C80D7BFE17EDBE270531DBFC14D36BB`.
Use the exact postimages and before hashes in
`build/ignored-doc-work/IGNORED-DOC-ADOPTION01.json` and the adjacent
`ignored-doc-consumer.patch`. Thirteen consumer postimages include registry,
explicit selection, automatic hints/declarators requests and dispatch wiring.
The parser adds explicit Google/NumPy type-entry capture without changing the
existing constructor parameter-name coverage.

The subject helper's override exclusion now applies only to the private
missing-documentation policy. An explicit entry written on an override remains
eligible for these naming policies. Default private-documentation behavior and
constructor policy output are separately checked unchanged.

No new compiler, schema or reader patch is required. The immutable reused
producer is `build/parameter-doc-work/compiler/fbc-parameter-doc.exe`, SHA256
`AE86DD5B0AECB269B098A3EE364BC123A4049D0DF64E34BB357250DD59385B00`.
Its header snapshots and comment ownership facts are already sufficient.

The official W9020 not-applicable rationale needs correction during acceptance:
native structured comment type entries now exist, independently of mandatory
source type annotations. W9019 is also proposed for acceptance. This worker
does not edit the official inventory or award either mapping credit.

## Qualification receipts

- Thirty source cases across fourteen configurations produce 408 exact findings.
  The matrix covers six encodings, Win64/Win32/Linux64, text/binary models,
  GCC/Clang/LLVM and FB/FBLite/Deprecated/QB source modes.
- Fifteen scope checks cover explicit overrides, anonymous declarations and
  constructors, implicit receivers, varargs, accepted block comments, include
  ownership, physical remapping, suppression, Unicode and legacy comments,
  two roots with jobs 1/4, and unchanged DOC028/DOC025 corpora at 13/19 findings.
- Thirty-six controls prove missing/unavailable capabilities and incomplete or
  contradictory native evidence refuse publication atomically. Independent
  selection, ignored rules, report-only fixes, automatic facts, source freshness,
  disabled patterns and regex bounds are checked directly.
- Seven cache checks prove default cold/warm hits 0/1, changed-pattern hits 0/1,
  reuse of the original pattern at 1, and no-match hits 0/1. Findings follow the
  actual selected names and entry roles.
- The 770-include native build has no input drift or compiler diagnostics. Two
  patch checks pass. Ten changed production BASIC files lint clean; 24 fixture
  files retain only two reviewed encoding advisories.

The READY manifest pins the consumer, producer, source closure, upstream source,
models, expectations, receipts and this handoff. Parent packets remain sealed.
No shared source composition or installed promotion is claimed.

## Upstream reference

Pinned Pylint commit `278fc1bec30e8dba13b073e2b43dbb98daacc8cd` supplies
`docparams.py` and `_check_docs_utils.py` under `build/ignored-doc-work/upstream`.
Original notices are retained. `UPSTREAM01.json` records exact URLs and hashes.
The corresponding upstream explanations are
[W9019](https://pylint.readthedocs.io/en/latest/user_guide/messages/warning/useless-param-doc.html)
and
[W9020](https://pylint.readthedocs.io/en/latest/user_guide/messages/warning/useless-type-doc.html).
