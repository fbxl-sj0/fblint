# FBL-PERF-004 boxed local allocation handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-BOXED-LOCAL-HANDOFF.md`

Purpose: Freeze the private FreeBASIC implementation and qualification evidence
for Clippy `boxed_local`.

Responsibilities: Record the upstream predicate, the conservative FreeBASIC
mapping, exact evidence, refusal boundaries and dedicated integration steps.

This file intentionally does not claim shared adoption, installed-tool
acceptance, upstream inventory credit or completion of the broader audit.

## Upstream rule

The reference checkout is pinned to rust-clippy revision
`4e2a51faef383650d36a282d0b04b86c83e9d773`:

- [boxed_local implementation](https://github.com/rust-lang/rust-clippy/blob/4e2a51faef383650d36a282d0b04b86c83e9d773/clippy_lints/src/escape.rs)
- [boxed_local UI controls](https://github.com/rust-lang/rust-clippy/blob/4e2a51faef383650d36a282d0b04b86c83e9d773/tests/ui/boxed_local.rs)
- [expected diagnostics](https://github.com/rust-lang/rust-clippy/blob/4e2a51faef383650d36a282d0b04b86c83e9d773/tests/ui/boxed_local.stderr)
- [too-large-for-stack configuration](https://github.com/rust-lang/rust-clippy/blob/4e2a51faef383650d36a282d0b04b86c83e9d773/clippy_config/src/conf.rs#L795)

`UPSTREAM-CLIPPY.json` pins the local sparse checkout, file hashes, Apache and
MIT license texts, and copyright notice.

Clippy starts with simple `Box<T>` parameters whose pointee is not a trait
object and whose layout is no larger than the configured stack threshold. The
default threshold is 200 bytes. Its expression-use visitor removes candidates
when the box itself is moved or borrowed. It excludes closures, non-Rust ABI
procedures and trait implementations where a signature change is not locally
owned.

FreeBASIC has raw pointers rather than Rust ownership-bearing `Box<T>`
parameters. Treating arbitrary pointer parameters as boxes would therefore be
unsound. The proposed FreeBASIC rule is the explicit-only warning
`FBL-PERF-004`, category `performance`. It reviews a declaration-time scalar
`New` only when the compiler model proves one local owner, pointee-only use and
exact scalar cleanup without escape.

## FreeBASIC implementation

`fb_linter_boxed_local.bi` consumes accepted schema-27 compiler facts. It does
not parse source text to infer allocation, type, ownership, escape or release.
The candidate must satisfy all of these conditions:

- the source local is a non-array, non-reference, non-parameter automatic
  variable with no direct source writes after its initializer;
- its initializer is the exact compiler-selected result of scalar `New`;
- the allocation has one element, normal zero initialization and no placement
  operand;
- pointer depth, primitive dtype and canonical subtype exactly match the
  allocated pointee;
- the pointee is a supported primitive or finalized non-union UDT with a
  compiler-proven size no larger than 200 bytes;
- recursive native lifetime analysis proves the pointee compiler-trivial;
- every owner use is an exact zero-offset dereference followed only by a value
  operation, field/index access, non-pointer conversion, assignment or a
  compiler-proven ByVal call argument;
- heap lifetime analysis proves no leak, no mismatched release, at least one
  reachable scalar `Delete`, and no raw owner escape.

Raw pointer identity tests, pointer arithmetic, pointer aliases, address
escape, mutable ByRef exposure, raw calls, array `New`, placement construction,
managed or otherwise nontrivial UDTs, large or incomplete pointees, opaque
procedure bodies, globals, statics and ownership transfer remain quiet.

The rule stages findings and publishes them only after the entire model has
passed capability, relation, work-budget and physical-location checks. Missing
required facts therefore cannot leak partial diagnostics. Macro-created locals
are deliberately quiet because the compiler provides no physical declaration
boundary for a safe source-level recommendation. Root and included-file
declarations retain their exact physical paths.

The message explicitly requires review of initialization, allocation failure,
scope and release timing. No automatic rewrite is offered. Replacing heap
storage can change all four even when the ordinary value flow is equivalent.

The implementation reuses the compiler control-flow, heap-lifetime, pointer
flow, stable primitive ABI, finalized aggregate layout and native lifetime
contracts already present in fb-linter. No compiler source, semantic producer,
binary reader or schema change is required. The private semantic reader copy
only adds `FBL-PERF-004` to the existing `macro-access` request gate so a live
compiler invocation asks for the same facts used by replayed models.

## Focused qualification

`BOXED-LOCAL-QUALIFICATION01.json` records 19 passing cases against optimized
candidate SHA-256
`C676FCB1CFEF22459600596B1F78ABFA93DC6047E9CCF1B149A18A35703D0559`.

The seven exact positive controls cover primitive `Long`, `Double`, enum and
plain-record pointees, compiler-proven ByVal use, branch use and two-branch
release. The negative controls cover returned ownership, leak, global escape,
raw call, pointer alias, null identity, nonzero pointer arithmetic, array
allocation, managed lifetime, a 256-byte record, mutable ByRef, a pointee
reference alias, address escape and a conditional leak.

The physical-source case emits exactly two findings: one in the root `.bas`
and one in the included `.bi`. The macro-created local is quiet. The exact same
seven probe sites pass under:

- Win64 text transport with `lint` jobs 1 and jobs 4;
- Win64 text transport with engine `all`;
- Win32 text transport with jobs 4;
- Linux text transport with engine `all`;
- Win64 binary transport with engine `all` and jobs 4;
- a live Win64 compiler invocation without a supplied semantic bundle.

The selected rule produces no finding under engine `analyze`, and strict
default selection produces no `FBL-PERF-004` finding. `--fix` leaves the probe
byte-identical. A missing required capability and a missing symbol property
both produce one operational failure and zero findings. The latter damaged
model is rejected by the semantic reader before rule execution.

`--list-rules` and `--explain FBL-PERF-004` pass. The installed linter reports
zero source-only errors, warnings and information findings for the authored
consumer and three fixtures. No unrelated broad suite was repeated.

## Frozen private inputs

All implementation and test work is under `build/boxed-local-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_boxed_local.bi` | `D472DDB485E4FAB9ACFCCE352EF0DA67A5927A31A853747FCD84210D9681F18A` |
| `fb_linter_boxed_local_product.bas` | `5D3E57BEF6BD50A44EFCCAFD6D1EBBD8896518FB80311CF54DA10E30DE8DB176` |
| `fb_linter_rule_catalog.bi` | `0B6ED2160017C8E63E917664C989DB612DEC5F0D9B054AF1592FD560DCEBABA3` |
| `fb_linter_check_catalog.bi` | `FFC5C2497453E4450ABF14A1DB035FF4C19994FE3D7CB3C154EE85DCE47A6D7A` |
| `fb_linter_check_dispatch.bi` | `5F00A79C15620AF2ABF858E7C08C8016F8F7CE4352028CB16B218458836283BD` |
| `fb_linter_semantic_contracts.bi` | `A99460047341782C98364F949BDD0FFE57701780D87F702C2B6CCD94667376F8` |
| `fb_linter_semantic.bi` | `8A71840E783DD9146A792DDFB5309287FFBB966A473DE36BE4DC2596D55C4AA3` |
| `fb_linter_engine_policy.json` | `4D635B8D75AB93A03BCA7DD04BF6A476E32B307D2D214344FDB9ED27698DB89F` |
| `boxed_local_probe.bas` | `79C54FDD4BE5E3DC9AB48A9501E4D72A899E97CA9737A4B1932AF701DDEB62A2` |
| `boxed_local_include.bi` | `6CA38FF0BD5901D5DDAAFA57090C0ACB2D2CCA9528125D8C88639FD70032AB4F` |
| `boxed_local_physical.bas` | `EFC335B83A657AA8E7E1439E9393FB6FFDE4375BFC90C3E66997728F59FEB701` |
| `qualify_boxed_local.ps1` | `109B1D215B51590D900D2B460EE68AB7C8CDB4FD0EF735681459259546B02426` |
| `BOXED-LOCAL-QUALIFICATION01.json` | `F74FB2FE2C46F1E6BF7D1E8E2D0EF04979E1D2B0D9BD23A034163838DF6C0FC8` |
| `UPSTREAM-CLIPPY.json` | `3AAA092580309BCF667EF3C3153A7E49F665E5392D1420DA8FF29C35D23D76AD` |
| `fb_linter_boxed_local_candidate.exe` | `C676FCB1CFEF22459600596B1F78ABFA93DC6047E9CCF1B149A18A35703D0559` |

The text and binary bundle hashes are pinned inside
`BOXED-LOCAL-QUALIFICATION01.json`. The compiler is SHA-256
`A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`.
The installed linter used for final source-only lint is SHA-256
`6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`.
That installed image was changed by the dedicated integration lane before the
final qualification began; this hard-worker packet did not change it.

## Integration sequence

The dedicated integration task should use the READY manifest as its entry
point and make only these changes in its current combined checkpoint:

1. Reverify the READY manifest and current shared-input hashes.
2. Copy `fb_linter_boxed_local.bi` into `src` unchanged.
3. Include it immediately after `fb_linter_heap_lifetime_rules.bi`.
4. Dispatch `RunBoxedLocalChecks` in the lint engine immediately after
   `RunForRangeCopyChecks`.
5. Register `FBL-PERF-004` in category `performance`, warning severity and the
   explicit-only rule set, and register its provider as
   `lint:model-or-explicit-source`.
6. Add the frozen explanation to `RuleSummaryText`.
7. Retain semantic contracts when `FBL-PERF-004` is explicitly selected.
8. Add `FBL-PERF-004` to the existing `macro-access` request group in
   `FblintRequestedSourceFacts`.
9. Regenerate any canonical catalogues from their reviewed policy source. Do
   not copy the private main, catalogues, dispatch, semantic reader, contracts
   or engine-policy snapshots wholesale because doing so would discard
   concurrent integration work.
10. Run `qualify_boxed_local.ps1 -LinterPath <combined-candidate>` and then the
    combined build/install acceptance owned by the integration task.
11. Update `docs/UPSTREAM-RULE-INVENTORY.csv` only after combined and installed
    acceptance. This private packet claims zero inventory credit.

The private snapshots differ from their pinned shared anchors only by the
listed registration edits. At final qualification, those anchors were:

| Shared input | SHA-256 |
| --- | --- |
| `src/fb_linter.bas` | `280A4320880625055306D929F609322E06098FCAC83797F2527564ABFC1AF197` |
| `src/fb_linter_rule_catalog.bi` | `49B263F5CFDEC75775505BDAAE1CA39181E8D78631B21583DE8EBADC191CD5C9` |
| `src/fb_linter_check_catalog.bi` | `AFBF7EAA0D3701655C4FE8FEA1137D2900ADD7CEDFF31F3AAE99F09F8B5D2D25` |
| `src/fb_linter_check_dispatch.bi` | `59E21E603A469C09F5AFB5334737EFD5EDC3C66798502359E0EFB043471F6196` |
| `src/fb_linter_semantic_contracts.bi` | `2CA799F0508E3DECF9F9C2C605D20AC37B1634C666834538D6D36F27D428888E` |
| `src/fb_linter_semantic.bi` | `96F4687FA452D260693828CF7E30C955B37DA414A64470A41D5EBF9539AA76FE` |
| `src/fb_linter_engine_policy.json` | `D0B6D800EF3B3061FCE3D87F8877DB803D2EA8EDF7E9B9C8BEE3A3BF292A1327` |

## Known conservative limits

The rule intentionally remains quiet for field-array aggregates, including the
200-byte exact-limit record control. The compiler-trivial field-array proof is
not yet strong enough to distinguish every lifetime and indexing case. Dynamic
arrays, unions, bit fields, class instances, lifecycle methods, opaque calls,
indirect calls, alias chains, placement construction, cross-unit ownership and
pointer identity are also outside this packet. These are false-negative
boundaries, not permissions to recommend a rewrite.

## Shared-state disposition

This lane changed no shared linter source, compiler source, binary reader,
catalogue, engine policy, inventory, build input or installed executable. It
changed only its private packet, this handoff, and its coordination entry in
`UPSTREAM-RULE-AUDIT.md`. The dedicated integration task retains exclusive
ownership of promotion and installed acceptance.

<!-- end of UPSTREAM-BOXED-LOCAL-HANDOFF.md -->
