# Core Foundation CFError Rule Handoff

Date: 2026-10-23

Status: ready for dedicated integration

## Scope

This packet implements the FreeBASIC-applicable parts of LLVM's
`clang-analyzer-osx.coreFoundation.CFError` checker as explicit-only analyzer
rule `FBL-API-047`.

The implementation is in
`build/cferror-work/fb_linter_cferror.bi`. The dry-run-checked integration
patch is `build/cferror-work/cferror-linter.patch`.

## Upstream behavior and FreeBASIC mapping

The pinned LLVM checker has two independent behaviors. It diagnoses a function
definition with a `void` return when a formal is directly spelled through the
`CFErrorRef` typedef as `CFErrorRef *`. Its path-sensitive half diagnoses a
store through that nullable output pointer unless control flow proves the
pointer non-null.

The FreeBASIC mapping preserves those contracts:

- `Sub(ByVal ErrorValue As CFErrorRef Ptr)` receives both the missing-status
  diagnostic and the possible-null store diagnostic.
- A `Function` with that formal receives only the possible-null store
  diagnostic.
- `Sub(ByRef ErrorValue As CFErrorRef)` receives the missing-status diagnostic.
  A native `ByRef` formal cannot itself be passed as a null address through the
  language call contract, so it does not receive the pointer diagnostic.
- An ordinary declaration without a body stays quiet.
- `If ErrorValue`, `ErrorValue <> 0`, `0 <> ErrorValue`, and an early return on
  `ErrorValue = 0` prove the store safe.

The consumer uses compiler symbol identity and a direct selected typedef input.
It does not guess from parameter names. A second typedef layered over
`CFErrorRef`, a differently named typedef with the same representation, a
single `CFErrorRef`, and a pointer merely named like the type stay quiet. The
actual typedef may come from an included header. Macro-expanded stores report
at the physical call site.

## Semantic contract

The rule requires an accepted schema-27 Darwin model with complete formal
passing modes, lowered expressions, direct source writes, parsed pointer
dereferences, selected type-alias inputs, type-alias declaration sites and type
declaration spellings. It also consumes compiler procedure definitions,
physical macro origins, normalized symbols, full control flow and verified
source hashes.

Analysis is bounded. Invalid identities, repeated definitions, missing source
sites, unavailable capabilities, damaged facts and work exhaustion produce one
operational refusal with no partial diagnostic publication.

The packet intentionally does not claim Objective-C `NSError`, non-null
attributes that FreeBASIC does not provide, indirect procedure contracts,
nested typedef equivalence, interprocedural pointer summaries, native Darwin
execution, or automatic fixes.

## Qualification

`build/cferror-work/CFERROR-QUALIFICATION01.json` records eight focused cases:

- Darwin jobs 1 and jobs 4 each produce the same five ordered findings: two
  missing-status findings and three nullable stores.
- win64 and Linux models are quiet.
- physical line suppressions are quiet.
- the explicit rule does not run without selection; unrelated strict-profile
  capability refusals in that narrow control remain recorded separately.
- `--fix` applies zero changes and preserves source hashes.
- a missing pointer-dereference capability refuses atomically with zero
  findings, one operational error and exit 2.

The fixtures also prove declaration-only silence, included typedef identity,
native `ByRef` handling, nested-alias rejection, three guard shapes, macro
physical reporting, wrong aliases, wrong pointer depth and name-only lookalikes.
The installed `.267` linter reports 0 errors, 0 warnings and 0 info findings
across the four authored FreeBASIC files with semantic compilation disabled.
The candidate compiled with `-w all`, exposes 93 analyzer rules with
`FBL-API-047` listed once, and the adoption patch passes `git apply --check`
against the pinned shared inputs.

No compiler change is required. The accepted schema-27 producer already emits
every fact used by this implementation.

## Pinned inputs

- LLVM commit: `58a9fdbe0bc1e90eae0df71992bd2b4ea3223b11`
- installed linter: `640E6F45C1A2BC6789DBB06222CC9A66E3D05FB5869E3E3DDFCBE807F73D2916`
- semantic compiler: `4A9238FDB96C5E5F7FF54F698F64DD5A8C24660C538A9A7CEF15AE93DF413313`
- shared main: `1EB6A869E971CD241D1E6D03E1D820B49345D54353FB2E0202B3C4EB505915B3`
- shared rule catalogue: `49B263F5CFDEC75775505BDAAE1CA39181E8D78631B21583DE8EBADC191CD5C9`
- shared check catalogue: `AFBF7EAA0D3701655C4FE8FEA1137D2900ADD7CEDFF31F3AAE99F09F8B5D2D25`
- shared dispatch: `59E21E603A469C09F5AFB5334737EFD5EDC3C66798502359E0EFB043471F6196`
- shared semantic reader: `C0D36AF1EC2DF65902E998F3CF62633D713D2343ACCD546B4D6B6D8440A3C0BE`
- shared semantic contracts: `2CA799F0508E3DECF9F9C2C605D20AC37B1634C666834538D6D36F27D428888E`
- private consumer: `9C7F607615C6E6661C560EB8E78F1FE248A7283129F1DDAEF979A1690FF39237`
- private candidate: `1003B9499E12676C33082CBA69821032F36259FA1D410040D0358BDE8B10AC96`
- focused qualification: `9435D53B282353A1E9151FCD02779071B19935F6D6FDF767A98F946B3E319DC9`
- source lint: `6CEEF45521BBA85D7DDB494044075523D36C5F9A790163CFACA735E0440CF6B8`
- adoption patch: `2DEE9B78BDCAAACF54A21E4CB468BDF1AB53CA37A11D9FCEE9721C06C26F2C3F`

Official source, test and license hashes are listed in
`build/cferror-work/UPSTREAM-LLVM.json`.

## Integration boundary

The dedicated integration task owns copying the consumer into `src`, applying
or reproducing the shared hooks, reconciling catalogue counts and order against
other packets, rebuilding the combined candidate, broad qualification,
installation and official inventory credit. This packet changes no shared
source, compiler, installed image or inventory row.

<!-- end of UPSTREAM-CFERROR-HANDOFF.md -->
