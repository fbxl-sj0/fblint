# Core Foundation pointer-sized values handoff

Packet state: qualified private candidate, ready for dedicated integration.

Upstream rule:
`clang-analyzer-osx.coreFoundation.containers.PointerSizedValues`

FreeBASIC rule: `FBL-API-049`, explicit-only analyzer, category `api`.

## Scope and policy

The checker recognizes compiler-selected, bodyless C declarations for
`CFArrayCreate`, `CFDictionaryCreate`, and `CFSetCreate` in Darwin semantic
models. It ignores parenthesized and built-in cast wrappers, recovers the
original array element or pointer pointee type, and compares its proved byte
width with the selected target pointer width. For dictionaries, the keys are
checked before the values and only the first bad buffer is reported.

Null constants and incomplete or deliberately opaque element types remain
quiet. Local name lookalikes, wrong prototypes, wrong calling conventions,
non-Darwin targets, and unresolved calls do not qualify. Required compiler
capabilities are checked before findings are collected, and a missing fact
causes one operational refusal without partial diagnostics. Work, predecessor
depth, and finding storage are bounded. No automatic fix is offered.

No compiler change was required. Schema 27 already supplies selected call
bindings, original arguments, cast inputs, pointer-address operands, accepted
primitive layouts, procedure linkage, physical locations, and target ABI
widths.

## Upstream reference

The pinned LLVM commit is `58a9fdbe0bc1e90eae0df71992bd2b4ea3223b11`.
`build/cf-pointer-sized-values-work/UPSTREAM-LLVM.json`, SHA-256
`3D84A697467640632FF90B64583178913B306025288BC55BC18CE6CE3A24A0FE`,
records the official checker, tests, license, URLs, byte counts, and hashes.
The copied files have these SHA-256 values:

- `ObjCContainersASTChecker.cpp`: `A43491046BD78A7E23DB16E16AA9AACB06844AE07F74BDF8020478F6DF25CE75`
- `CFContainers.mm`: `9099927B3255E39F2B592BBC53C14FF292D1016D111D45A8463FC866D25F8E7E`
- `CFContainers-invalid.c`: `17CCD3596BA4D1B6D66F444517E657C98CD30430378C6A1E3501108CB17D6D90`
- `LICENSE.TXT`: `EBCD9BBF783A73D05C53BA4D586B8D5813DCDF3BBEC50265860CCC885E606F47`

The FreeBASIC adaptation preserves LLVM's exact arities, argument order,
cast stripping, pointer-width equality, null and incomplete-type treatment,
and first-error dictionary behavior. It adds exact FreeBASIC C ABI checks to
avoid matching incompatible or locally implemented procedures.

## Qualified behavior

`CF-POINTER-VALUES-QUALIFICATION01.json` has SHA-256
`F014CFC32CC9DAD4390D67B45D25AAE3223D716F6DE482D034670D44335A7B64`.
It records all of the following:

- Darwin jobs 1 and 4 produce the same five findings, in the same order, at
  physical lines 30, 47, 62, 64, and 66.
- Narrow arrays, narrow pointers, both dictionary buffer positions, and the
  dictionary first-error order are covered.
- Pointer arrays, pointer-width scalars and records, null, and opaque pointees
  remain quiet.
- A macro invocation reports once at its physical line 14.
- Linux and Win64 semantic models are accepted and quiet.
- Local names and incompatible external prototypes are quiet.
- Physical suppression is honored when requested.
- `--fix-dry-run` plans and applies no changes.
- Removing `explicit-cast-inputs` causes one operational refusal and no partial
  findings.
- The analyzer registry contains 93 rules and lists `FBL-API-049` exactly once.
- All six authored FreeBASIC packet files pass strict no-semantic source lint
  with zero errors, warnings, and informational findings.

The source-lint proof uses installed ruleset `2026.10.267`, SHA-256
`640E6F45C1A2BC6789DBB06222CC9A66E3D05FB5869E3E3DDFCBE807F73D2916`,
and is embedded as the `strict-source-lint` case in the qualification receipt.

## Adoption inputs

The private consumer is
`build/cf-pointer-sized-values-work/fb_linter_cf_pointer_values.bi`, SHA-256
`17165151582D13646C01BDA491EFDE77DF4FEAA7219183F4C6F48D1D34207745`.

The multithreaded production candidate is
`build/cf-pointer-sized-values-work/fb_linter_cf_pointer_values_candidate.exe`,
SHA-256
`0876EA6F81777A847FA381CE0523DDD1C0BF0A6BDEF8B8AD948F7B5000CB2171`.
It reports ruleset `2026.10.268`, built `2026-10-23 09:27:56`.

The adoption patch is
`build/cf-pointer-sized-values-work/cf-pointer-values-linter.patch`, SHA-256
`3439C8001E1812DD15C8328290E82C80E5B3E0F3B58E14E7E9D017317ECECFF5`.
`git apply --check` passes against the pinned shared source. The patch adds the
consumer, include, explanation text, explicit/analyzer registration, dispatch
entry, and contract-retention hook. It does not modify the compiler or official
inventory.

The patch was prepared against these shared hashes:

- `fb_linter.bas`: `1EB6A869E971CD241D1E6D03E1D820B49345D54353FB2E0202B3C4EB505915B3`
- `fb_linter_rule_catalog.bi`: `49B263F5CFDEC75775505BDAAE1CA39181E8D78631B21583DE8EBADC191CD5C9`
- `fb_linter_check_catalog.bi`: `AFBF7EAA0D3701655C4FE8FEA1137D2900ADD7CEDFF31F3AAE99F09F8B5D2D25`
- `fb_linter_check_dispatch.bi`: `59E21E603A469C09F5AFB5334737EFD5EDC3C66798502359E0EFB043471F6196`
- `fb_linter_semantic_contracts.bi`: `2CA799F0508E3DECF9F9C2C605D20AC37B1634C666834538D6D36F27D428888E`

The unchanged private copies of `fb_linter_engines.bi` and
`fb_linter_semantic.bi` are evidence that this packet does not alter those
shared surfaces. If another packet changes shared counts or routing, integrate
the logical additions rather than forcing the patch. The dedicated integration
task owns the combined build, installation, full qualification, official
inventory credit, and released ruleset counts.

## Integration sequence

1. Run the READY guard and confirm no newer `FBL-API-049` packet exists.
2. Verify the shared base hashes. If they drift, merge the bounded logical
   additions and retain the current combined counts.
3. Build the combined linter with the production multithreaded options.
4. Rerun `qualify_cf_pointer_values.py` against the combined executable, or
   reproduce its focused cases with equivalent pinned inputs.
5. Run the integration task's combined qualification once, then update
   `UPSTREAM-RULE-INVENTORY.tsv` and release metadata.

Do not run an unrelated broad suite for this packet alone.

<!-- end of UPSTREAM-CF-POINTER-VALUES-HANDOFF.md -->
