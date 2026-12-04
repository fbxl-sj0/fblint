# Direct string indexing: private integration handoff

Qualified string implementation, 2026-10-29, medium worker
01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
C:\fblint\build\simplify-string-subscript-work.
Shared composition, compiler/reader interfaces, inventory, acceptance and
installation remain integration-owned. No shared production input is changed.

## Behavior and proof

Proposed explicit informational lint FBL-STR-037 adapts clang-tidy's
[readability-simplify-subscript-expr](https://clang.llvm.org/extra/clang-tidy/checks/readability/simplify-subscript-expr.html)
to immediate builtin StrPtr element accesses that admit direct string indexing.
It recognizes narrow dynamic, fixed and terminated storage, native wide storage,
fields, arrays of strings, literals, grouping, original pointer conversions,
macro invocations and numeric reads/writes. The selected element domain must
match the receiver's actual character-unit width and signedness. Qualification
must agree. Source tokens supply diagnostic locations only.

StrPtr returns a ZString/WString pointer. Its subscript therefore is not always
a numeric code: string contexts can consume a suffix, and explicit C* conversion
can parse the pointed-to text. Original source result type alone does not prove
a scalar character conversion. An experimental source-cast extension failed a
native counterexample and was removed before qualification. The final rule uses
actual native scalar consumers for bare StrPtr indexing. A numeric element
pointer conversion can establish the scalar domain directly. Changed pointer
width/signedness, changed qualification, pointer arithmetic, UString byte versus
scalar indexing, text parsing and substring contexts remain quiet.

Original address receipts prove the builtin, original storage type and absence
of temporary storage. The rule follows only grouping, same-type provenance and
builtin scalar-pointer conversions; it does not follow arbitrary integer or
nominal pointer conversions. Original pointer-index groups retain the index.
The compiler uses hCheckIntegerIndex for both pointer and native string paths.
Actual target Y facts supply code-unit widths/signedness. There is no inferred
encoding from a variable name or an assumed fixed Windows wchar size.

The rule requires seven complete capabilities, including original pointer
addresses, original pointer indexing and pointer-index lvalues. It stages every
site after source freshness and physical-location checks, then publishes
atomically. It offers no automatic fix and explicitly preserves receiver/index
evaluation, code units, bounds/null-check behavior and storage lifetime.
Unevaluated queries and uses without a proven scalar contract remain quiet.

## Inputs and adoption

Consumer: build/simplify-string-subscript-work/fb_linter.exe, SHA256
BD5D0955196D914772F1895536F972169D64DBE9A460A5D0BB54B3BE6598EE00.
Producer: build/floating-angle-work/compiler/fbc-label-scope.exe, SHA256
C66B3B9158C014F33E8A2816EB25F2D30F46A2593D6D9EF57FCDA6B766FD4809.

simplify-string-subscript-adoption.patch, SHA256
C304D0D25EE872DC97C471A9ED3BA9B751200301790EF613FB2F3261E9405B70,
contains one new implementation module, eight source/policy wiring or generated
files, and two generated CSV documents. It applies above the sealed
INTEGER-ABS-READY01 parent and its five floating prerequisites. The main include,
retention selection, explicit model requirement, lint ownership, catalogue and
explanation are wired privately. The resolved 664-source graph reuses all
unchanged source files in place. No complete source tree was copied.

Four adoption checks prove captured preimages, patch application, exact
postimages and idempotent registry generation. Integration must compose current
shared changes before combined acceptance. No new compiler or schema fact was
needed; the preceding angle producer's lifetime repair remains a dependency.

UPSTREAM-LLVM.json retains five original checker/test/documentation/license
files at LLVM revision 6097412457a14310a3ca58e9f9e009e253643472. Only 22433 bytes
were downloaded. These are primary reference sources, not implementation code
copied into the linter.

## Focused qualification

- BUILD01: warning-free O0 private build with stable captured inputs.
- NATIVE01: nine analyses across Win64, Win32 and Linux semantic targets.
  All 45 expected rule/line/column sites match, 15 per target; refusal fixtures
  remain quiet. Wide reinterpretation controls distinguish the actual 16-bit
  Windows and 32-bit Linux character domains.
- CONTROLS01: 23 cases cover missing capabilities and pointer receipts,
  atomic stale-source refusal, no fix, suppressions, physical include/#Line
  locations, binary transport, disabled semantics, analyzer exclusion,
  UTF-8 BOM/UTF-16 LE and independent-root jobs 1/4.
- RUNTIME01: 198404 comparisons with actual Windows execution and checks enabled.
  Every byte and every UTF-16 storage unit is covered, including zero and
  surrogates. Writes, explicit byte projections and single evaluation of an
  effectful index agree. Separate suffix and text-parsing counterexamples prove
  why the quiet cases cannot receive the same recommendation. This is Windows
  execution evidence; the model targets are not three native OS executions.
- NEIGHBOR01: all 29 preceding integer-magnitude findings match the sealed
  parent's exact findings on one existing bundle. No unrelated family or
  whole-source suite was repeated.
- LINT01: installed strict source lint accepts twelve changed/generated or
  fixture BASIC files with zero diagnostics. Only the harness's single stdout
  acceptance line has a documented narrow FBL012 suppression.
- ADOPTION01: four application/registry checks; applied=false, inventory=0.

One small runtime image uses the repaired producer, the existing SDK archive and
the preceding packet's tiny sealed prefix files. No runtime archive is rebuilt
or copied. Candidate builds overwrite one image; unpinned backend/debug scratch
is removed locally before sealing.

## Remaining family work

This packet establishes native string advice. The upstream reservation remains
with this worker while array-buffer and configurable container forms are
assessed and implemented where meaningful. FreeBASIC has overloaded subscript
operators; a custom type's data method must not be assumed equivalent by name.
Those forms need an explicit semantic/configuration contract. They are not
silently counted as completed here. CompleteTargets is empty, InventoryCredit
is zero and no original-row closure or installed acceptance is claimed.

End of UPSTREAM-STRING-SUBSCRIPT-HANDOFF.md.
