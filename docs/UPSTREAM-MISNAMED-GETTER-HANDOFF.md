# Misnamed getters: Clippy

Private packet: `C:\fblint\build\misnamed-getter-work`.
Status: qualified for dedicated integration, not installed acceptance.
Official inventory remains **586 open**, including this target.

## Behavior and original reference

The original Clippy checker, two upstream fixture files and Apache/MIT licenses
are retained with exact revision/URL/SHA256 identities in `reference-pins.json`.
The rule concerns an instance method taking only self, with a single field-valued
body expression, where a different same-named field really exists and has the
same type. It is not a general getter-prefix convention or an all-path analysis.

The explicit-only FreeBASIC counterpart is **FBL-GET-001**. It accepts ordinary
instance functions and property getters, Return and Function/Property result
assignment, value and ByRef results, grouping, and proved @field/VarPtr(field).
It requires one actual source result statement. Module/static functions,
arguments, extra statements, computed values, casts, IIf, absent alternatives,
different field types and array-element expressions remain quiet.

Names follow native case-insensitive identity while reports retain original
written spelling. No get-prefix inference is added. Rust-only unsafe and mutable
self suffix conventions have no corresponding FreeBASIC syntax and are not
stripped. FreeBASIC has no first-class array return value; array-element reads
are not treated as an array-valued field getter. Scalar fields accessed through
an indexed record receiver remain ordinary field selections.

The alternative is resolved in the **actual selected receiver**, including its
native base chain. Hiding methods/constants prevent inventing a hidden base
field alternative. Native datatype, subtype, field descriptor rank and storage
length distinguish same-width different types, fixed-string lengths, pointee
constness, distinct records and genuine aliases. Source field ownership alone
cannot establish the actual inherited receiver.

This is review advice, not proof of a wrong result. There is no automatic field
replacement, rename or source edit.

## Native association infrastructure

Capability: `expression-member-selections`, available only in full models.
Property: `K expression <E identity> bound-member-reference <signed occurrence>`.

Positive occurrences are existing B ordinals. Negative occurrences identify an
exact existing MR `reference-N` record. Existing counted selected-member roles
then supply the field's actual receiver and expression/type role. Zero explicitly
means no usable source member occurrence. In particular, lowered array-storage
FIELD nodes can inherit a containing storage access tag; the producer emits
unknown for them instead of falsely associating a different symbol.

This observation belongs to the semantic tooling layer, not a lint-specific
compiler interface. It also lets other consumers connect an expression to its
precise physical or generated member occurrence. No AST layout change, new
global state, language behavior or backend algorithm is introduced.

The producer combines the frozen include-scope and macro-access prerequisites
on the exact `.244` baseline. Six private observation objects are involved. After
the array counterexample, only semantic-expressions was recompiled; five exact
unchanged private objects were hash-pinned and reused. `GETTER-COMPILER02.json`
records one actual compile plus link. Earlier producer and consumer prototypes
are historical, not final acceptance evidence.

The consumer reuses original expression operators, IIf counts, grouping,
pointer-address operands, declaration spellings, native field/rank contracts
and counted member selections. A parser predecessor can describe a receiver
rather than the full field expression. Exact occurrence tags distinguish that
case even for same-typed recursive pointers; provenance is not substituted for
value or expression-shape proof. All quiet FIELD associations are validated
before any finding is published. Missing/duplicate/wrong references, bad actual
receivers, missing result writes, unavailable source shape, old/reduced models
and stale sources refuse atomically.

## Qualification

All **53 focused controls pass**: 23 semantic/refusal controls, 14 encoding/
identity/suppression/binary/default/coexistence/live-lane controls, ten producer
controls, product/fixture source lint and four adoption contexts.

All **29 product files and 19 fixture files** lint with zero errors, warnings
and info. All final functional suites used `GETTER-BUILD04.json`: exit0, silent,
no timeout and zero BASIC-source drift. Both real live roots have jobs1/4 ordered
parity, two accepted models and zero operational errors.

Native generation matches the installed baseline for Win64/Win32/Linux GCC
off/full and Win64 GAS64 full. Reduced bindings/expressions explicitly lack the
new capability. One real serial process exports associations in its first module
and none in the empty second module. These are focused generation checks, not
native Linux execution or whole-compiler regression acceptance.

The combined consumer has **700 unique catalogue IDs**, including the three
preceding include policies. Only misnamed_getters/FBL-GET-001 is new inventory
credit from this packet. Shared compiler, readers, main, catalogue, inventory,
build inputs and installed tools remain dedicated integration-owned and unchanged.

## Exact artifacts and adoption

| Artifact | SHA256 |
| --- | --- |
| Consumer | `C33F5E557404D957E7C1252E6C0221812AE5F6FFEDEC75138AFD49B107D7150B` |
| Producer | `DAF6F6B40755A8B05AD6CA63817C096D726B3A21EF9ACA7A15ADD9225AA0DFA2` |
| Policy | `217606DBA55637D9198876674256914EB45DA7473134482E0135F44A67D19A42` |
| Input helpers | `C6698D4348CBADCEA0F6BF842DF29441A670DF97FB479BF46E48D1D5C5ED6362` |
| Own consumer patch | `2F6A99BD6E9633F50FBC28C006CF12BBEB418FC859C1366296D5C46A0A2CDAE1` |
| Combined consumer patch | `F3CA1592E7024C6126E918C8E8590F233B699ACA286BEE4C6AC87C08A839E4E2` |
| Own compiler patch | `07BBC214E96CA568E10362637426AB5C9885856C1ECDA1EBCAF09EC7A64A1DC9` |
| Combined compiler patch | `2CF9564A93975A4E968DEB622FABEBB183C3071687E1E46072230E532F5491F9` |

`GETTER-FREEZE01.json`:
`01F00070FE9B352EF6C34DD62B3A0381833CF822616BF76DBACD16FE86B632D5`.

Own consumer adoption is after the qualified include-placement packet. The
combined consumer patch checks against current shared sources. Own compiler
adoption requires the combined include-scope and macro-role observations; the
combined compiler patch checks against the exact frozen `.244` compiler source.
Later compiler revisions remain preserved and require integration-owner porting.
All four contexts pass nonmutating adoption checks.

`GETTER-READY01.json` pins retained source, tools and evidence after cleanup.
`GETTER-STORAGE01.json` preserves hashes and sizes of removed regenerable inputs;
the ready seal separately retains their verified historical link identities.
One consumer and one producer remain, with no generated C/ASM/objects or owned
lane cache. `rebuild-getter-compiler.py` rebuilds all six private observation
objects after cleanup under the same guarded source/header/SDK assumptions.

No heuristic-backed ID was replaced, no unrelated broad test was run, and earlier
packets remain frozen. The dedicated owner must qualify the actual combined
installed pair before changing the official disposition/count.

<!-- end of UPSTREAM-MISNAMED-GETTER-HANDOFF.md -->
