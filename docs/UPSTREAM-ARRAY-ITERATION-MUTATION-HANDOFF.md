# Pylint modified iteration handoff

Date: 2026-10-16

Status: ready for dedicated integration

Owner lane: hard worker

Proposed rule: `FBL-ARR-015`

Upstream rule: Pylint `W4701 modified-iterating-list`

Private work directory: `C:\fblint\build\array-iteration-mutation-work`

## Result

The private candidate implements an explicit-only, compiler-backed check for
dynamic arrays resized or erased while an active scalar `FOR` traversal
depends on the same array's bounds. Existing schema-27 facts are sufficient.
No compiler source, compiler object, shared reader, installed binary,
inventory row or shared product source was changed.

The check uses exact compiler symbol identity. It does not compare source
names. Descriptor aliases selected by the compiler are resolved back to the
source array before a mutation is associated with a loop bound.

## Pinned upstream

Pylint revision:
`2fc059187cdd6e9eb332f7b6747c183f111599c5`

`UPSTREAM-PYLINT.json`, SHA-256
`D9FF02B894C8BAC3F1D4CB7A61BD9C08B67A4203F7981E55222C41AAE188FAC3`,
pins the checker, functional fixture and expected output, documentation
examples and project license.

The pinned checker recursively examines a Python `for` body and warns when
the iterated list is changed by its selected modifier methods. Its examples
distinguish mutation of the iterated list from mutation of a copy or a
different collection. The same checker also owns separate dictionary and set
messages; those are not claimed by this packet.

## FreeBASIC mapping

FreeBASIC does not have Python's native list iterator. The corresponding
native hazard is a scalar `FOR` whose initial or final expression reads
`LBound` or `UBound` from a dynamic array. FreeBASIC captures the loop limits
when the loop is entered. Resizing or erasing that array inside the active
loop can therefore skip elements or leave a captured index outside the new
shape.

| Upstream concept | FreeBASIC implementation |
| --- | --- |
| iterated list identity | exact source-array symbol from `array-bound-symbol` |
| nested loop-body scan | compiler `BLK` ancestry, including inner blocks owned by an outer loop |
| structural mutation | selected `fb_ArrayRedimEx`, `fb_ArrayRedimPresvEx`, object variants, and erase helpers |
| copied or different list | different compiler array identity remains quiet |
| executable body only | compiler CFG reachability and no-return refinement |
| source report site | validated physical location, promoted to the outer macro invocation |

The erase ABI is intentionally documented in the matcher. Resize helpers are
`cdecl`; `fb_ArrayErase`, `fb_ArrayStrErase`, and `fb_ArrayEraseObj` are
`stdcall`. Exact runtime origin, helper alias and explicit arity establish
erase identity without imposing the resize calling convention. Object erase
has three explicit parameters; plain and string erase have one.

## Semantic contract

Publication requires these capabilities for every accepted module:

- `array-bound-query-inputs`
- `scalar-for-bound-inputs`
- `selected-call-argument-inputs`

The consumer also requires the current authoritative schema-27 producer,
complete symbol contracts, descriptor-owner mappings, parsed expression
provenance, validated statement/block ownership, CFG reachability and
physical source locations. Missing declared capabilities fail atomically with
no partial findings.

No fbc change is required. Measurement established all required facts on
Win64, Win32 and Linux before the consumer was implemented.

## Qualified behavior

The boundary fixture contains 11 unsuppressed positive sites:

- lower-bound-only and upper-bound-only loops
- bound queries nested inside arithmetic expressions
- plain and preserving resize
- plain, string and object array erase
- outer-loop ownership through nested loops
- independent inner and outer array mutations
- multidimensional arrays
- dynamic array parameters
- macro-expanded mutation reported at the invocation

It also proves quiet behavior for a different array, constant loop bounds,
element assignment, unreachable mutation after `Exit For`, selected
no-semantic mode, and one explicitly suppressed site.

`ARRAY-ITERATION-MUTATION-QUALIFICATION01.json`, SHA-256
`846D6197416CEFFCFBF486A3BE9498D5B893FB4B6E73EDFA8071F1D12068CBEB`,
records 13 passing cases:

- exact Win64, Win32 and Linux sites
- suppression enabled and disabled
- actual non-writing `--fix`
- three independent damaged-capability refusals
- live two-root jobs 1 and jobs 4 ordered-output parity
- selected no-semantic quiet behavior
- catalogue and explanation behavior

The private threaded candidate SHA-256 is
`9EDBCFBAA69EE68DF3F59D0F6A38329BD2FA3B0668B95558ED48B7C903994830`.
The policy module SHA-256 is
`11314098736E239785057F644B0F651C8499C612BEF0CE1E46EC669297B19E39`.

`ARRAY-ITERATION-MUTATION-SOURCE-LINT01.json`, SHA-256
`47A1C7C8D47A77B0DB18EA9ED838E6FA45D0175E4645609F96446B52E2A3B995`,
records strict installed `.244` source lint for all seven private FreeBASIC
inputs: seven files, zero errors, zero warnings and zero information findings.
Its installed linter hash is
`30B217D31A7BE91A6C486B772C6F9630CAD2E6E44FA180C845B85E45B4FFF867`.

## Integration material

`array-iteration-mutation-linter.patch`, SHA-256
`6D3CE6ECD3D41A8567B83DDEC06003791D57FE9A7F54EDF91D3D8453E63646F1`,
contains the new module plus the private main, catalogue and semantic-contract
deltas. `git apply --check --unsafe-paths` passes against the pinned shared
source. The unchanged private `fb_linter_semantic.bi` exists only to route the
private build to its private semantic-contract copy and must not be adopted as
a source change.

Shared source pins at final qualification:

- `src/fb_linter.bas`: `85F152F7...`
- `src/fb_linter_rule_catalog.bi`: `3B893003...`
- `src/fb_linter_semantic.bi`: `7D33F31A...`
- `src/fb_linter_semantic_contracts.bi`: `793CA6F7...`
- semantic producer: `4B11C854...`
- installed linter: `30B217D3...`

Dedicated integration owns patch adoption, reconciliation with later
packets, combined build and installed acceptance, inventory disposition,
rollback and installation. Recheck the full hashes in the ready receipt
before using the patch. Do not copy the private product wholesale over newer
integration work.

## Limits

This packet does not infer user-defined collection mutation, bounds copied
into an ordinary variable before the loop, or mutations hidden behind a
user-defined procedure or opaque statement. It does not warn for a resize of
a different array or for loops with constant bounds. These are deliberate
proof boundaries, not source-name heuristics.

The rule offers no automatic fix. A safe rewrite depends on whether the
program should iterate an original snapshot, traverse backwards, defer the
mutation, or recompute its algorithm.

<!-- end of UPSTREAM-ARRAY-ITERATION-MUTATION-HANDOFF.md -->
