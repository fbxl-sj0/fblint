# Core Foundation container bounds handoff

Packet state: qualified private candidate, ready for dedicated integration.

Upstream rule: `clang-analyzer-osx.coreFoundation.containers.OutOfBounds`

FreeBASIC rule: `FBL-API-048`, explicit-only analyzer, category `api`.

## Scope and policy

The checker recognizes compiler-selected, bodyless C declarations for
`CFArrayCreate`, `CFArrayGetCount`, and `CFArrayGetValueAtIndex` on Darwin
models. It follows local collection aliases and count identities through the
compiler control-flow graph. It reports only when a reachable local path proves
that the selected index is negative or is not less than the collection count.

The state separates negative and upper-bound facts so an independent guard
cannot erase an earlier proof. It retains size information through const
`CFArrayRef` calls and stops tracking after mutable or unproved escapes,
nonlocal stores, unknown flow, missing facts, or a work-limit failure. It does
not infer mutation behavior, heap aliases, callback effects, or interprocedural
contracts. No automatic fix is offered.

No compiler change was required. The existing schema 27 packet supplies exact
call bindings, selected arguments, original source assignments, typedef
constness, procedure linkage, physical locations, and statement control flow.

## Upstream reference

The pinned LLVM commit is `58a9fdbe0bc1e90eae0df71992bd2b4ea3223b11`.
`build/cf-container-bounds-work/UPSTREAM-LLVM.json` records the official checker,
test, license, URLs, byte counts, and SHA-256 values. The FreeBASIC adaptation
preserves the upstream half-open range policy and pointer-escape boundary, then
adds exact ABI checks needed to reject local or incompatible name lookalikes.

## Qualified behavior

`CF-CONTAINER-BOUNDS-QUALIFICATION01.json` has SHA-256
`236A01DD46F0B0A45388B19A724EEB7E83F419D105465B11E73F4455DF449678`.
It records all of the following:

- Darwin jobs 1 and 4 produce the same ten findings in the same order.
- Constant, symbolic, count-derived, false-guard, local-alias, and independent
  lower/upper-bound paths are covered.
- Reassigned aliases and mutable escapes stop tracking.
- Immutable `CFArrayRef` calls retain the collection count.
- Linux and Windows models are quiet.
- Local names and wrong external prototypes are quiet.
- Physical suppression is honored when requested.
- `--fix-dry-run` plans and applies no changes.
- Removing `typed-source-expressions` causes one operational refusal and no
  partial findings.
- The analyzer registry contains 93 rules and lists `FBL-API-048` exactly once.

The five authored FreeBASIC files pass strict no-semantic lint with zero errors,
warnings, or informational findings. The receipt is
`CF-CONTAINER-BOUNDS-SOURCE-LINT01.json`, SHA-256
`D843366FE51DD0AF4714E16F10EBF1B0C37B3601C672CCDA58CAA0E40A615D09`.

## Adoption inputs

The private consumer is
`build/cf-container-bounds-work/fb_linter_cf_container_bounds.bi`, SHA-256
`C4A3D89A25EE835BD552B2FCAAAF5F8A1699E9D9ADFC92E04BA3E857481C5DB5`.

The multithreaded candidate is
`build/cf-container-bounds-work/fb_linter_cf_container_bounds_candidate.exe`,
SHA-256
`91F2540653461F476E550BD7439E0F6D5A36D797D02A73B95446BB2BA1D8CCB2`.
It reports ruleset `2026.10.268`, built `2026-10-23 08:26:41`.

The adoption patch is
`build/cf-container-bounds-work/cf-container-bounds-linter.patch`, SHA-256
`8C912DEA46D418DF026F454AFABC20788AC21ACCDCBB4F9E3FE5B2B03AE4F94D`.
`git apply --check` passes against the pinned shared source. The patch adds the
consumer, include, help text, explicit/analyzer registration, dispatch entry,
and contract-demand hook. It does not modify the compiler or inventory.

The patch was prepared against these shared hashes:

- `fb_linter.bas`: `1EB6A869E971CD241D1E6D03E1D820B49345D54353FB2E0202B3C4EB505915B3`
- `fb_linter_rule_catalog.bi`: `49B263F5CFDEC75775505BDAAE1CA39181E8D78631B21583DE8EBADC191CD5C9`
- `fb_linter_check_catalog.bi`: `AFBF7EAA0D3701655C4FE8FEA1137D2900ADD7CEDFF31F3AAE99F09F8B5D2D25`
- `fb_linter_check_dispatch.bi`: `59E21E603A469C09F5AFB5334737EFD5EDC3C66798502359E0EFB043471F6196`
- `fb_linter_semantic_contracts.bi`: `2CA799F09F9C2C605D20AC37B1634C666834538D6D36F27D428888E`

The final semantic-contract hash above must be verified from the patch's
recorded base before adoption. If another packet has changed shared counts or
routing, integrate the logical additions rather than forcing the patch. The
dedicated integration task owns the combined build, installation, full
qualification, audit inventory credit, and released ruleset counts.

## Integration sequence

1. Run the READY guard and confirm no newer `FBL-API-048` packet exists.
2. Verify the shared base hashes. If they drift, merge the six bounded logical
   additions and retain the current combined counts.
3. Build the combined linter with the production multithreaded options.
4. Rerun `qualify_cf_container_bounds.py` against the combined executable or
   reproduce its focused cases with equivalent pinned inputs.
5. Run the integration task's combined qualification once, then update
   `UPSTREAM-RULE-INVENTORY.tsv` and release metadata.

Do not run an unrelated broad suite for this packet alone.

<!-- end of UPSTREAM-CF-CONTAINER-BOUNDS-HANDOFF.md -->
